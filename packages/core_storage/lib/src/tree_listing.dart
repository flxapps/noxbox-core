import 'dart:async';
import 'dart:collection';

import 'object_store.dart';

/// One entry of a folder as a provider lists it, under its decoded key.
class TreeEntry {
  const TreeEntry.file(this.key, ObjectInfo this.info)
      : folder = false,
        nonEmpty = null;

  /// [key] without a trailing slash. [nonEmpty] is what the provider can say
  /// without another request: true when it knows some file lies below, false
  /// when it knows nothing does, null when it cannot tell.
  const TreeEntry.folder(this.key, {this.nonEmpty})
      : folder = true,
        info = null;

  final String key;
  final bool folder;
  final ObjectInfo? info;
  final bool? nonEmpty;

  String get sortKey => folder ? '$key/' : key;
}

/// The entries directly inside [folderKey] ('' for the store's root), or an
/// empty list when that folder does not exist.
typedef ListChildren = Future<List<TreeEntry>> Function(String folderKey);

/// [ObjectStore.list] for providers that list one folder at a time (WebDAV,
/// OneDrive), with S3's semantics: keys in code point order, `startAfter`,
/// `maxKeys`, and a delimiter whose groups count once.
///
/// A walk visits folders in key order, so it can stop after `maxKeys` and skip
/// every folder that lies wholly before `startAfter`. Folders are what keys
/// imply here, and an emptied one stays behind on these providers: it shows
/// as a common prefix only when a file lies somewhere below it.
///
/// A truncated walk is kept for [resumeFor], so the next page, asked for with
/// the `nextStartAfter` it returned, continues where the walk stopped instead
/// of listing every folder on the way again. Any other `startAfter` lists
/// afresh, so a cursor kept from an earlier round always sees new writes.
class TreeLister {
  TreeLister(
    this._children, {
    this.lookahead = 4,
    this.resumeFor = const Duration(seconds: 60),
  });

  final ListChildren _children;

  /// Folders whose listing is fetched ahead of the walk, in parallel.
  final int lookahead;
  final Duration resumeFor;

  final _stash = <String, _Stashed>{};

  /// What [list] would return.
  Future<ListPage> list({
    required String prefix,
    String? startAfter,
    int maxKeys = 1000,
    String? delimiter,
  }) async {
    if (delimiter == '/') {
      return _listGrouped(prefix, startAfter, maxKeys);
    }
    if (delimiter != null) {
      final all = <ObjectInfo>[];
      final walk = await _start(prefix, startAfter);
      while (true) {
        final next = await walk.next();
        if (next == null) break;
        all.add(next);
      }
      return pageFromSorted(all,
          prefix: prefix,
          startAfter: startAfter,
          maxKeys: maxKeys,
          delimiter: delimiter);
    }
    final token = _token(prefix, startAfter);
    final stashed = startAfter == null ? null : _stash.remove(token);
    final walk = stashed != null && stashed.until.isAfter(DateTime.now())
        ? stashed.walk
        : await _start(prefix, startAfter);
    final objects = <ObjectInfo>[];
    while (objects.length < maxKeys) {
      final next = await walk.next();
      if (next == null) break;
      objects.add(next);
    }
    if (objects.length < maxKeys || !await walk.hasMore()) {
      return ListPage(objects: objects);
    }
    final last = objects.last.key;
    _keep(_token(prefix, last), walk);
    return ListPage(objects: objects, isTruncated: true, nextStartAfter: last);
  }

  String _token(String prefix, String? after) => '$prefix\u0000${after ?? ''}';

  void _keep(String token, _Walk walk) {
    final now = DateTime.now();
    _stash.removeWhere((_, s) => !s.until.isAfter(now));
    while (_stash.length >= 4) {
      _stash.remove(_stash.keys.first);
    }
    _stash[token] = _Stashed(walk, now.add(resumeFor));
  }

  static String _rootOf(String prefix) {
    final slash = prefix.lastIndexOf('/');
    return slash < 0 ? '' : prefix.substring(0, slash);
  }

  Future<_Walk> _start(String prefix, String? startAfter) async {
    final walk = _Walk(this, prefix, startAfter);
    await walk.open(_rootOf(prefix));
    return walk;
  }

  /// Whether every key below folder [key] sorts at or before [after].
  static bool _wholeFolderBefore(String key, String? after) {
    if (after == null) return false;
    final p = '$key/';
    return !after.startsWith(p) && compareObjectKeys(p, after) < 0;
  }

  static bool _qualifies(TreeEntry e, String prefix, String? after) {
    if (e.folder) {
      if (!'${e.key}/'.startsWith(prefix)) return false;
      return !_wholeFolderBefore(e.key, after);
    }
    if (!e.key.startsWith(prefix)) return false;
    return after == null || compareObjectKeys(e.key, after) > 0;
  }

  Future<List<TreeEntry>> _sorted(
    String folder,
    String prefix,
    String? after,
  ) async {
    final entries = await _children(folder);
    // A folder the provider knows to be empty is not listed on the way.
    final kept = [
      for (final e in entries)
        if (e.nonEmpty != false && _qualifies(e, prefix, after)) e,
    ]..sort((a, b) => compareObjectKeys(a.sortKey, b.sortKey));
    return kept;
  }

  /// Whether some file below folder [key] sorts after [after].
  Future<bool> _holdsFileAfter(String key, String? after) async {
    final walk = _Walk(this, '$key/', after);
    await walk.open(key);
    return await walk.next() != null;
  }

  Future<ListPage> _listGrouped(
    String prefix,
    String? startAfter,
    int maxKeys,
  ) async {
    final root = _rootOf(prefix);
    final entries = [
      for (final e in await _children(root))
        if (e.folder ? '${e.key}/'.startsWith(prefix) : e.key.startsWith(prefix))
          e,
    ]..sort((a, b) => compareObjectKeys(a.sortKey, b.sortKey));
    final objects = <ObjectInfo>[];
    final prefixes = <String>[];
    String? last;
    for (final e in entries) {
      final at = e.sortKey;
      final bool take;
      if (!e.folder) {
        take = startAfter == null || compareObjectKeys(at, startAfter) > 0;
      } else if (startAfter != null && startAfter.startsWith(at)) {
        take = await _holdsFileAfter(e.key, startAfter);
      } else if (startAfter != null && compareObjectKeys(at, startAfter) < 0) {
        take = false;
      } else {
        take = e.nonEmpty ?? await _holdsFileAfter(e.key, null);
      }
      if (!take) continue;
      if (objects.length + prefixes.length >= maxKeys) {
        return ListPage(
          objects: objects,
          commonPrefixes: prefixes,
          isTruncated: true,
          nextStartAfter: last,
        );
      }
      if (e.folder) {
        prefixes.add(at);
        // Every key under the group sorts before this, so the next page
        // starts after the whole group.
        last = '$at\u{10FFFF}';
      } else {
        objects.add(e.info!);
        last = e.key;
      }
    }
    return ListPage(objects: objects, commonPrefixes: prefixes);
  }
}

class _Stashed {
  _Stashed(this.walk, this.until);

  final _Walk walk;
  final DateTime until;
}

/// A folder's remaining entries during a walk.
class _Frame {
  _Frame(this.entries);

  final List<TreeEntry> entries;
  int at = 0;

  /// How far ahead folders have been handed to the prefetch.
  int scan = 0;
}

/// A depth-first walk in key order. Folder listings ahead of it are fetched
/// [TreeLister.lookahead] at a time, and an error in one surfaces when the
/// walk reaches that folder.
class _Walk {
  _Walk(this.lister, this.prefix, this.after);

  final TreeLister lister;
  final String prefix;
  final String? after;
  final _stack = <_Frame>[];
  final _ahead = HashMap<String, Future<_Listed>>();

  Future<void> open(String root) async {
    _stack.add(_Frame(await lister._sorted(root, prefix, after)));
  }

  Future<_Listed> _fetch(String folder) =>
      lister._sorted(folder, prefix, after).then(
            _Listed.ok,
            onError: (Object e, StackTrace st) => _Listed.failed(e, st),
          );

  /// Starts listings of the folders after the walk's position while fewer
  /// than [TreeLister.lookahead] are in flight.
  void _prefetch(_Frame frame) {
    if (frame.scan < frame.at + 1) frame.scan = frame.at + 1;
    while (frame.scan < frame.entries.length &&
        _ahead.length < lister.lookahead) {
      final e = frame.entries[frame.scan++];
      if (e.folder) _ahead.putIfAbsent(e.key, () => _fetch(e.key));
    }
  }

  /// The next object in key order, or null at the end.
  Future<ObjectInfo?> next() async {
    while (_stack.isNotEmpty) {
      final frame = _stack.last;
      if (frame.at >= frame.entries.length) {
        _stack.removeLast();
        continue;
      }
      _prefetch(frame);
      final e = frame.entries[frame.at++];
      if (!e.folder) return e.info;
      final listed = await (_ahead.remove(e.key) ?? _fetch(e.key));
      _stack.add(_Frame(listed.unwrap()));
    }
    return null;
  }

  /// Whether [next] would return another object.
  Future<bool> hasMore() async {
    // Peek by walking into folders until a file is next or nothing is left,
    // without taking the file.
    while (_stack.isNotEmpty) {
      final frame = _stack.last;
      if (frame.at >= frame.entries.length) {
        _stack.removeLast();
        continue;
      }
      final e = frame.entries[frame.at];
      if (!e.folder) return true;
      _prefetch(frame);
      frame.at++;
      final listed = await (_ahead.remove(e.key) ?? _fetch(e.key));
      _stack.add(_Frame(listed.unwrap()));
    }
    return false;
  }
}

class _Listed {
  _Listed.ok(List<TreeEntry> this.entries)
      : error = null,
        trace = null;
  _Listed.failed(Object this.error, StackTrace this.trace) : entries = null;

  final List<TreeEntry>? entries;
  final Object? error;
  final StackTrace? trace;

  List<TreeEntry> unwrap() {
    final e = error;
    if (e != null) Error.throwWithStackTrace(e, trace!);
    return entries!;
  }
}

/// One S3 listing page cut from [sorted], every object under the listing's
/// root in [compareObjectKeys] order. For providers that list a whole subtree
/// at once (Dropbox) and for delimiters other than `/`.
ListPage pageFromSorted(
  List<ObjectInfo> sorted, {
  required String prefix,
  String? startAfter,
  int maxKeys = 1000,
  String? delimiter,
}) {
  final objects = <ObjectInfo>[];
  final prefixes = <String>[];
  final seen = <String>{};
  var truncated = false;
  String? lastKey;
  var i = 0;
  if (startAfter != null) {
    i = _firstAfter(sorted, startAfter);
  }
  for (; i < sorted.length; i++) {
    final info = sorted[i];
    final key = info.key;
    if (!key.startsWith(prefix)) continue;
    final full = objects.length + prefixes.length >= maxKeys;
    if (delimiter != null) {
      final rest = key.substring(prefix.length);
      final idx = rest.indexOf(delimiter);
      if (idx >= 0) {
        final common = prefix + rest.substring(0, idx + delimiter.length);
        if (seen.contains(common)) {
          lastKey = key;
          continue;
        }
        if (full) {
          truncated = true;
          break;
        }
        seen.add(common);
        prefixes.add(common);
        lastKey = key;
        continue;
      }
    }
    if (full) {
      truncated = true;
      break;
    }
    objects.add(info);
    lastKey = key;
  }
  return ListPage(
    objects: objects,
    commonPrefixes: prefixes,
    isTruncated: truncated,
    nextStartAfter: truncated ? lastKey : null,
  );
}

/// Index of the first key in [sorted] that sorts after [after].
int _firstAfter(List<ObjectInfo> sorted, String after) {
  var lo = 0;
  var hi = sorted.length;
  while (lo < hi) {
    final mid = (lo + hi) >> 1;
    if (compareObjectKeys(sorted[mid].key, after) <= 0) {
      lo = mid + 1;
    } else {
      hi = mid;
    }
  }
  return lo;
}

/// Keeps the full sorted listing of a subtree for a minute after a page of it
/// was cut short, so the following pages are cut from it instead of listing
/// the subtree again. Keyed like [TreeLister]'s walks: only the
/// `nextStartAfter` a page returned finds it.
class SortedListingStash {
  SortedListingStash({this.keepFor = const Duration(seconds: 60)});

  final Duration keepFor;
  final _kept = <String, (List<ObjectInfo>, DateTime)>{};

  String _token(String prefix, String? delimiter, String after) =>
      '$prefix\u0000${delimiter ?? ''}\u0000$after';

  List<ObjectInfo>? take(String prefix, String? delimiter, String? after) {
    if (after == null) return null;
    final kept = _kept.remove(_token(prefix, delimiter, after));
    if (kept == null || !kept.$2.isAfter(DateTime.now())) return null;
    return kept.$1;
  }

  void keep(
    String prefix,
    String? delimiter,
    ListPage page,
    List<ObjectInfo> sorted,
  ) {
    final after = page.nextStartAfter;
    if (!page.isTruncated || after == null) return;
    final now = DateTime.now();
    _kept.removeWhere((_, v) => !v.$2.isAfter(now));
    while (_kept.length >= 4) {
      _kept.remove(_kept.keys.first);
    }
    _kept[_token(prefix, delimiter, after)] = (sorted, now.add(keepFor));
  }
}
