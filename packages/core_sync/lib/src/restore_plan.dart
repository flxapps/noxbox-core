import 'dart:convert';

import 'db/media_rule.dart';
import 'pairing.dart';

/// Folders a restore keeps for itself at the top of the target. An album of one
/// of these names gets a suffix, whatever the run includes, so the same album
/// lands in the same place in every run.
const String kRestoreFilesFolder = 'Files';
const String kRestoreUnsortedFolder = 'Unsorted';
const String kRestoreTrashFolder = 'Trash';
const String kRestoreHiddenFolder = 'Hidden';

/// A name stops here, in bytes, which leaves room below the 255 most file
/// systems allow for ` (12345)` and `.xmp`.
const int kRestoreMaxNameBytes = 200;

enum RestoreScope { library, album, files }

class RestoreOptions {
  const RestoreOptions({
    required this.scope,
    this.albumId,
    this.includeTrash = false,
    this.includeHidden = false,
  });

  final RestoreScope scope;

  /// With [RestoreScope.album], the album whose subtree goes.
  final String? albumId;
  final bool includeTrash;
  final bool includeHidden;
}

/// What the planner needs of a file.
class RestoreFileFacts {
  const RestoreFileFacts({
    required this.id,
    required this.createdHlc,
    required this.fileName,
    required this.sizeBytes,
    required this.kind,
    required this.pairId,
    required this.pairRole,
    required this.hidden,
    required this.trashed,
  });

  final String id;
  final String createdHlc;

  /// Null while the metadata cannot be opened. The file is planned under its
  /// id and fails in the run with a reason, so it is not silently left out.
  final String? fileName;
  final int sizeBytes;
  final String? kind;
  final String? pairId;
  final String? pairRole;
  final bool hidden;
  final bool trashed;
}

/// What the planner needs of a live collection. [parentId] is the parent as
/// `CollectionTree` resolves it.
class RestoreCollectionFacts {
  const RestoreCollectionFacts({
    required this.id,
    required this.kind,
    required this.name,
    required this.createdHlc,
    required this.parentId,
  });

  final String id;
  final String kind;
  final String? name;
  final String createdHlc;
  final String? parentId;
}

class PlannedRestoreItem {
  const PlannedRestoreItem(this.fileId, this.relPath, this.sizeBytes);

  final String fileId;

  /// Relative to the target, with `/`. Never absolute, and no segment is `.` or
  /// `..`.
  final String relPath;
  final int sizeBytes;
}

class RestorePlan {
  const RestorePlan({
    required this.items,
    required this.files,
    required this.bytes,
    required this.extraCopies,
    required this.extraBytes,
    required this.unsorted,
    required this.unreadable,
  });

  final List<PlannedRestoreItem> items;

  /// Distinct library files among [items].
  final int files;
  final int bytes;

  /// Items beyond a file's first place, and what they add to [bytes].
  final int extraCopies;
  final int extraBytes;

  /// Files in no album, written to the Unsorted folder.
  final int unsorted;

  /// Files whose metadata cannot be opened on this device yet.
  final int unreadable;

  /// Each file once, at its first place: all a test restore reads.
  List<PlannedRestoreItem> get distinct {
    final seen = <String>{};
    return [
      for (final item in items)
        if (seen.add(item.fileId)) item,
    ];
  }

  int get distinctBytes => bytes - extraBytes;
}

bool _dropped(int rune) =>
    rune < 0x20 ||
    (rune >= 0x7F && rune <= 0x9F) ||
    (rune >= 0xD800 && rune <= 0xDFFF) ||
    rune == 0xAD ||
    rune == 0xFEFF ||
    (rune >= 0x200B && rune <= 0x200F) ||
    (rune >= 0x202A && rune <= 0x202E) ||
    (rune >= 0x2060 && rune <= 0x2069);

const _replaced = r'\/:*?"<>|';

/// [raw] with what no name may hold taken out: separators, control and
/// direction-changing characters, the characters exFAT refuses, leading and
/// trailing spaces, trailing dots, and whatever goes past
/// [kRestoreMaxNameBytes]. Empty when nothing usable is left.
String _cleanName(String raw) {
  final out = StringBuffer();
  for (final rune in raw.runes) {
    if (_dropped(rune)) continue;
    final char = String.fromCharCode(rune);
    out.write(_replaced.contains(char) ? '_' : char);
  }
  var name = out.toString().trim();
  while (name.endsWith('.') || name.endsWith(' ')) {
    name = name.substring(0, name.length - 1);
  }
  return _cut(name);
}

/// Cut to length at a whole character, keeping a short extension.
String _cut(String name) {
  if (utf8.encode(name).length <= kRestoreMaxNameBytes) return name;
  final (stem, ext) = splitRestoreName(name);
  final keep = utf8.encode(ext).length <= 24 ? ext : '';
  final room = kRestoreMaxNameBytes - utf8.encode(keep).length;
  final out = StringBuffer();
  var used = 0;
  for (final rune in (keep.isEmpty ? name : stem).runes) {
    final char = String.fromCharCode(rune);
    used += utf8.encode(char).length;
    if (used > room) break;
    out.write(char);
  }
  return '${out.toString().trimRight()}$keep';
}

/// `IMG_1.JPG` as `IMG_1` and `.JPG`. A leading dot belongs to the stem.
(String, String) splitRestoreName(String name) {
  final dot = name.lastIndexOf('.');
  if (dot <= 0) return (name, '');
  return (name.substring(0, dot), name.substring(dot));
}

/// [name], then `stem (2).ext`, `stem (3).ext` and so on.
String restoreCandidateName(String name, int attempt) {
  if (attempt <= 1) return name;
  final (stem, ext) = splitRestoreName(name);
  return '$stem ($attempt)$ext';
}

/// A safe last path segment for a file whose name comes from the bucket. Only
/// the part after the last separator counts, so `../../x.jpg` is `x.jpg`.
String safeRestoreFileName(String? raw, {required String fallback}) {
  final last = (raw ?? '').replaceAll(r'\', '/').split('/').last;
  final name = _cleanName(last);
  return name.isEmpty || RegExp(r'^\.+$').hasMatch(name)
      ? _safeFallback(fallback)
      : name;
}

/// A fallback is built from an id, and an id comes from an op like the name
/// does, so it is held to letters, digits, spaces, `_` and `-`.
String _safeFallback(String fallback) {
  final name = fallback.replaceAll(RegExp(r'[^A-Za-z0-9 _-]'), '_').trim();
  return name.isEmpty ? '_' : _cut(name);
}

/// A safe path segment for a folder. A separator in an album's name is part of
/// the name, so it stays as a `_`, and nothing nests.
String safeRestoreFolderName(String? raw, {required String fallback}) {
  final name = _cleanName(raw ?? '');
  return name.isEmpty || RegExp(r'^\.+$').hasMatch(name)
      ? _safeFallback(fallback)
      : name;
}

String _uniqueIn(Set<String> taken, String name) {
  for (var attempt = 1; ; attempt++) {
    final candidate = restoreCandidateName(name, attempt);
    if (taken.add(candidate.toLowerCase())) return candidate;
  }
}

/// The folder of every collection the scope covers, relative to the target.
///
/// Albums and sources nest as the tree says. The Files area sits under `Files`:
/// each device's `file_root` is that folder itself, and `file_folder`s nest in it.
/// Siblings of one name get a suffix, the older keeping the plain name, so that
/// a later album does not move an earlier one.
Map<String, String> restoreFolderPaths(
  List<RestoreCollectionFacts> all,
  RestoreOptions options,
) {
  bool isFile(RestoreCollectionFacts c) =>
      c.kind == kFileFolderCollectionKind || c.kind == kFileRootCollectionKind;
  final known = {for (final c in all) c.id: c};
  final children = <String?, List<RestoreCollectionFacts>>{};
  for (final c in all) {
    final parent = known[c.parentId];
    // A parent on the other side of the media and Files divide does not hold it.
    final attached = parent != null && isFile(parent) == isFile(c);
    (children[attached ? parent.id : null] ??= []).add(c);
  }
  for (final list in children.values) {
    list.sort((a, b) {
      final byAge = a.createdHlc.compareTo(b.createdHlc);
      return byAge != 0 ? byAge : a.id.compareTo(b.id);
    });
  }

  final paths = <String, String>{};
  final taken = <String, Set<String>>{};
  Set<String> takenIn(String folder) => taken[folder] ??= {};
  takenIn('').addAll([
    kRestoreFilesFolder.toLowerCase(),
    kRestoreUnsortedFolder.toLowerCase(),
    kRestoreTrashFolder.toLowerCase(),
    kRestoreHiddenFolder.toLowerCase(),
  ]);

  void walk(RestoreCollectionFacts c, String under) {
    final String path;
    if (c.kind == kFileRootCollectionKind) {
      path = under;
    } else {
      final name = _uniqueIn(
        takenIn(under),
        safeRestoreFolderName(c.name, fallback: 'Album ${_short(c.id)}'),
      );
      path = under.isEmpty ? name : '$under/$name';
    }
    paths[c.id] = path;
    for (final child in children[c.id] ?? const <RestoreCollectionFacts>[]) {
      walk(child, path);
    }
  }

  final roots = children[null] ?? const <RestoreCollectionFacts>[];
  switch (options.scope) {
    case RestoreScope.library:
      for (final c in roots) {
        walk(c, isFile(c) ? kRestoreFilesFolder : '');
      }
    case RestoreScope.files:
      for (final c in roots.where(isFile)) {
        walk(c, kRestoreFilesFolder);
      }
    case RestoreScope.album:
      final album = known[options.albumId];
      if (album != null) walk(album, '');
  }
  return paths;
}

String _short(String id) => id.length > 8 ? id.substring(0, 8) : id;

/// Where every file goes.
///
/// One real copy per album: a file in two albums is written to both, so each
/// folder is complete on its own, and [RestorePlan.extraBytes] says what that
/// costs. A file in no album goes to `Unsorted`, one from the Files area with no
/// folder to `Files`. Trashed and hidden files, when asked for, go flat into
/// `Trash` and `Hidden` and not back among the others, where nothing would tell
/// them apart. A companion goes wherever its still goes and follows its still's
/// flags; a companion with no still left in the library counts as a file itself.
/// A blur fix at full strength stays behind.
/// Two stills of one pair, say a HEIC and its JPEG, bring their clip into a
/// folder once: a second item of one file in one folder would share its
/// `.part` with the first.
///
/// Names are unique within a folder ignoring case, the older file keeping the
/// plain name, and are also kept clear of the folder's subfolders.
RestorePlan planRestore({
  required List<RestoreFileFacts> files,
  required Map<String, List<String>> memberships,
  required Map<String, String> folders,
  required RestoreOptions options,
}) {
  final withStill = <String>{
    for (final f in files)
      if (f.pairRole == null && f.pairId != null) f.pairId!,
  };
  final companions = <String, List<RestoreFileFacts>>{};
  final leading = <RestoreFileFacts>[];
  for (final f in files) {
    // Kept only to set a fix's strength again; the fix that shows comes along.
    if (f.pairRole == PairRole.fixFull) continue;
    if (f.pairRole != null && withStill.contains(f.pairId)) {
      (companions[f.pairId!] ??= []).add(f);
    } else {
      leading.add(f);
    }
  }
  int oldestFirst(RestoreFileFacts a, RestoreFileFacts b) {
    final byAge = a.createdHlc.compareTo(b.createdHlc);
    return byAge != 0 ? byAge : a.id.compareTo(b.id);
  }

  leading.sort(oldestFirst);
  for (final list in companions.values) {
    list.sort(oldestFirst);
  }

  final taken = <String, Set<String>>{};
  Set<String> takenIn(String folder) => taken[folder] ??= {};
  for (final path in folders.values) {
    if (path.isEmpty) continue;
    final segments = path.split('/');
    for (var i = 0; i < segments.length; i++) {
      final parent = segments.take(i).join('/');
      takenIn(parent).add(segments[i].toLowerCase());
    }
  }

  final items = <PlannedRestoreItem>[];
  final seen = <String>{};
  var bytes = 0;
  var extraCopies = 0;
  var extraBytes = 0;
  var unsorted = 0;
  var unreadable = 0;
  final counted = <String>{};
  final placedAlong = <(String, String)>{};

  void place(RestoreFileFacts f, String folder) {
    final name = _uniqueIn(
      takenIn(folder),
      safeRestoreFileName(f.fileName, fallback: f.id),
    );
    items.add(
      PlannedRestoreItem(
        f.id,
        folder.isEmpty ? name : '$folder/$name',
        f.sizeBytes,
      ),
    );
    bytes += f.sizeBytes;
    if (seen.add(f.id)) {
      if (f.fileName == null) unreadable++;
    } else {
      extraCopies++;
      extraBytes += f.sizeBytes;
    }
  }

  for (final f in leading) {
    if (f.trashed && !options.includeTrash) continue;
    if (f.hidden && !options.includeHidden) continue;
    final inScope = {
      for (final id in memberships[f.id] ?? const <String>[]) ?folders[id],
    };
    final isFile = f.kind == 'file';
    final List<String> targets;
    if (f.trashed || f.hidden) {
      final wanted =
          inScope.isNotEmpty ||
          options.scope == RestoreScope.library ||
          (options.scope == RestoreScope.files && isFile);
      if (!wanted) continue;
      targets = [f.trashed ? kRestoreTrashFolder : kRestoreHiddenFolder];
    } else if (inScope.isNotEmpty) {
      targets = inScope.toList()..sort();
    } else if (options.scope == RestoreScope.album ||
        (options.scope == RestoreScope.files && !isFile)) {
      continue;
    } else if (isFile) {
      targets = const [kRestoreFilesFolder];
    } else {
      targets = const [kRestoreUnsortedFolder];
      if (counted.add(f.id)) unsorted++;
    }
    final along = companions[f.pairId] ?? const <RestoreFileFacts>[];
    for (final folder in targets) {
      place(f, folder);
      for (final c in along) {
        if (placedAlong.add((c.id, folder))) place(c, folder);
      }
    }
  }

  return RestorePlan(
    items: items,
    files: seen.length,
    bytes: bytes,
    extraCopies: extraCopies,
    extraBytes: extraBytes,
    unsorted: unsorted,
    unreadable: unreadable,
  );
}
