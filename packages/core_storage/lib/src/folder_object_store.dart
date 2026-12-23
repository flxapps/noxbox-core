import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;

import 'object_store.dart';
import 'store_capabilities.dart';
import 'tree_listing.dart';

/// An [ObjectStore] in a folder on this device, for a library that keeps
/// everything here until it gets a store elsewhere. S3's semantics over plain
/// files: code point order in listings, `If-None-Match` and `If-Match`,
/// multipart uploads, ranges.
///
/// Every object is one file, written to `staging/` and renamed into
/// `objects/`, so a reader never sees half of one and a crash leaves at most a
/// stray file in `staging/`. A file starts with a header of [headerBytes] that
/// holds its ETag, the MD5 of the content as on S3, so a head reads 64 bytes
/// instead of the whole original.
///
/// A key's segments become folders, each spelled with lowercase letters,
/// digits, `.`, `_`, `-` and `%XX` for every other byte, so two keys never meet
/// on a file system that ignores case or normalises Unicode. An object's file
/// ends in `~`, which no spelled segment has, so `a` and `a/b` both fit.
///
/// A change to one key holds a lock file of its own while it compares and
/// renames, so two isolates or processes on one folder cannot both win a
/// conditional write.
class FolderObjectStore
    implements
        ObjectStore,
        DescribedStore,
        StreamingWrites,
        MultipartLister,
        MultipartPartLister,
        ServerClock {
  FolderObjectStore(String root, {this.freeBytes, this.mustExist = false})
    : _root = root {
    _lister = TreeLister(_children);
  }

  final String _root;

  /// Asks the device for its free room, where whoever made the store can.
  final Future<int?> Function()? freeBytes;

  /// The folder is made by whoever sets the store up, never by a client: one
  /// that finds it gone fails with code `NoSuchFolder` instead of starting an
  /// empty store where the library was.
  final bool mustExist;
  late final TreeLister _lister;

  static const headerBytes = 64;
  static const _magic = [0x4E, 0x58, 0x4F, 0x31]; // NXO1

  /// A lock older than this was left by a process that died holding it: every
  /// holder lets go within milliseconds, after a compare and a rename.
  static const _staleLock = Duration(seconds: 30);
  static const _lockWait = Duration(seconds: 60);
  static const _chunk = 256 * 1024;

  String get _objects => '$_root/objects';
  String get _staging => '$_root/staging';
  String get _uploads => '$_root/uploads';
  String get _locks => '$_root/locks';

  Future<void>? _readyOnce;

  Future<void> _ready() => _readyOnce ??= _prepare();

  Future<void> _prepare() async {
    if (mustExist && !await Directory(_root).exists()) {
      _readyOnce = null;
      throw StoreException('the folder is gone', code: 'NoSuchFolder');
    }
    for (final dir in [_objects, _staging, _uploads, _locks]) {
      await Directory(dir).create(recursive: true);
    }
    // What a write that died left in staging, a day on: nothing renames it
    // any more.
    final cutoff = DateTime.now().subtract(const Duration(days: 1));
    await for (final e in Directory(_staging).list(followLinks: false)) {
      try {
        if ((await e.stat()).modified.isBefore(cutoff)) await e.delete();
      } on FileSystemException {
        // Gone already, or in use.
      }
    }
  }

  @override
  StoreCapabilities get capabilities => const StoreCapabilities(
    conditionalCreate: true,
    conditionalReplace: true,
    minPartBytes: 1,
    streamingUpload: true,
  );

  /// The free room of the device, where whoever made the store can ask for it.
  /// What the library takes up is not counted: that would read every file.
  @override
  Future<StoreSpace?> space() async {
    final ask = freeBytes;
    if (ask == null) return null;
    final free = await ask();
    return free == null ? null : StoreSpace(freeBytes: free);
  }

  /// The store is this device, so server time is local time.
  @override
  int? get serverTimeOffsetMs => 0;

  // ------------------------------------------------------------------ paths

  static final Set<int> _plain = {
    for (final c in 'abcdefghijklmnopqrstuvwxyz0123456789._-'.codeUnits) c,
  };

  static String _spell(String segment, String key) {
    if (segment.isEmpty) return '%';
    final out = StringBuffer();
    for (final byte in utf8.encode(segment)) {
      if (_plain.contains(byte)) {
        out.writeCharCode(byte);
      } else {
        out
          ..write('%')
          ..write(byte.toRadixString(16).toUpperCase().padLeft(2, '0'));
      }
    }
    final s = out.toString();
    if (s.length > 254) {
      throw StoreException('key segment too long', code: 'KeyTooLong', key: key);
    }
    return s;
  }

  static String? _unspell(String name) {
    if (name == '%') return '';
    final bytes = <int>[];
    for (var i = 0; i < name.length; i++) {
      final c = name.codeUnitAt(i);
      if (c == 0x25) {
        if (i + 2 >= name.length) return null;
        final v = int.tryParse(name.substring(i + 1, i + 3), radix: 16);
        if (v == null) return null;
        bytes.add(v);
        i += 2;
      } else if (_plain.contains(c)) {
        bytes.add(c);
      } else {
        return null;
      }
    }
    try {
      return utf8.decode(bytes);
    } on FormatException {
      return null;
    }
  }

  String _folderOf(String folderKey) => folderKey.isEmpty
      ? _objects
      : '$_objects/${folderKey.split('/').map((s) => _spell(s, folderKey)).join('/')}';

  File _objectFile(String key) {
    checkObjectKey(key);
    final segments = key.split('/');
    final last = segments.removeLast();
    return File('${_folderOf(segments.join('/'))}/${_spell(last, key)}~');
  }

  static String _nameOf(FileSystemEntity e) =>
      e.path.substring(e.path.lastIndexOf(Platform.pathSeparator) + 1);

  static final Random _random = Random.secure();

  static String _token() =>
      List.generate(16, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();

  File _stagingFile() => File('$_staging/${_token()}');

  // ----------------------------------------------------------------- header

  static Uint8List _header(String etag) {
    final h = Uint8List(headerBytes);
    h.setRange(0, 4, _magic);
    final e = ascii.encode(etag);
    h[4] = e.length;
    h.setRange(5, 5 + e.length, e);
    return h;
  }

  static String _etagOf(Uint8List header, String key) {
    if (header.length < headerBytes ||
        header[0] != _magic[0] ||
        header[1] != _magic[1] ||
        header[2] != _magic[2] ||
        header[3] != _magic[3] ||
        header[4] > headerBytes - 5) {
      throw StoreException('object damaged', code: 'Damaged', key: key);
    }
    return '"${ascii.decode(header.sublist(5, 5 + header[4]))}"';
  }

  /// The ETag and size of the file at [file], null when there is none.
  Future<(String, int, DateTime)?> _describe(File file, String key) async {
    final RandomAccessFile raf;
    try {
      raf = await file.open();
    } on FileSystemException catch (e) {
      if (_missing(e)) return null;
      throw _failure(e, key);
    }
    try {
      final length = await raf.length();
      final etag = _etagOf(await raf.read(headerBytes), key);
      final modified = (await file.lastModified()).toUtc();
      return (etag, length - headerBytes, modified);
    } on FileSystemException catch (e) {
      throw _failure(e, key);
    } finally {
      await raf.close();
    }
  }

  // ----------------------------------------------------------------- errors

  static bool _missing(FileSystemException e) {
    final code = e.osError?.errorCode;
    return code == 2 || e is PathNotFoundException; // ENOENT
  }

  /// Never carries the path, which holds the app's folder and the key.
  static StoreException _failure(FileSystemException e, String key) {
    final code = e.osError?.errorCode;
    if (code == 28) return StoreFull(key); // ENOSPC
    return StoreException(
      'folder ${code == null ? 'error' : 'error $code'}',
      code: 'FolderError',
      key: key,
    );
  }

  Future<T> _io<T>(String key, Future<T> Function() body) async {
    await _ready();
    try {
      return await body();
    } on FileSystemException catch (e) {
      throw _failure(e, key);
    }
  }

  static Future<void> _deleteQuietly(FileSystemEntity e) async {
    try {
      await e.delete(recursive: e is Directory);
    } on FileSystemException {
      // Missing already.
    }
  }

  // ------------------------------------------------------------------ locks

  final Map<String, Future<void>> _held = {};

  static String _lockName(String key) =>
      crypto.md5.convert(utf8.encode(key)).toString();

  Future<T> _locked<T>(String key, Future<T> Function() body) async {
    final before = _held[key];
    final done = Completer<void>();
    _held[key] = done.future;
    try {
      if (before != null) await before;
      final lock = File('$_locks/${_lockName(key)}');
      await _acquire(lock, key);
      try {
        return await body();
      } finally {
        await _deleteQuietly(lock);
      }
    } finally {
      done.complete();
      if (identical(_held[key], done.future)) unawaited(_held.remove(key));
    }
  }

  Future<void> _acquire(File lock, String key) async {
    final started = DateTime.now();
    var wait = 1;
    while (true) {
      if (DateTime.now().difference(started) > _lockWait) {
        throw StoreUnavailable('folder busy', key: key);
      }
      try {
        await lock.create(exclusive: true);
        return;
      } on FileSystemException {
        final stat = await lock.stat();
        if (stat.type == FileSystemEntityType.notFound) {
          // Let go meanwhile, or the folder itself is gone.
          await lock.parent.create(recursive: true);
          continue;
        }
        if (DateTime.now().difference(stat.modified) > _staleLock) {
          await _deleteQuietly(lock);
          continue;
        }
        await Future<void>.delayed(Duration(milliseconds: wait));
        wait = min(wait * 2, 50);
      }
    }
  }

  // ----------------------------------------------------------------- writes

  /// Renames [staged] to [key]'s file once the condition holds. [staged] is
  /// gone afterwards either way.
  Future<ObjectInfo> _publish(
    String key,
    File staged, {
    required String etag,
    required int size,
    bool ifNoneMatch = false,
    String? ifMatch,
  }) async {
    final target = _objectFile(key);
    try {
      return await _locked(key, () async {
        if (ifNoneMatch || ifMatch != null) {
          final now = await _describe(target, key);
          if (ifNoneMatch && now != null) throw PreconditionFailed(key);
          if (ifMatch != null && (now == null || !etagsEqual(now.$1, ifMatch))) {
            throw PreconditionFailed(key);
          }
        }
        await _renameInto(staged, target);
        return ObjectInfo(
          key: key,
          size: size,
          etag: etag,
          lastModified: DateTime.now().toUtc(),
        );
      });
    } finally {
      await _deleteQuietly(staged);
    }
  }

  /// A delete can take away an emptied folder between the creation of the
  /// folder and the rename into it, so the folder is made again then.
  static Future<void> _renameInto(File staged, File target) async {
    for (var attempt = 0; ; attempt++) {
      try {
        await target.parent.create(recursive: true);
        await staged.rename(target.path);
        return;
      } on FileSystemException catch (e) {
        if (!_missing(e) || attempt >= 4) rethrow;
      }
    }
  }

  static String _md5(List<int> bytes) => crypto.md5.convert(bytes).toString();

  Future<File> _stage(Uint8List bytes, String etag) async {
    final staged = _stagingFile();
    final raf = await staged.open(mode: FileMode.write);
    try {
      await raf.writeFrom(_header(etag));
      await raf.writeFrom(bytes);
      await raf.flush();
    } catch (_) {
      await raf.close();
      await _deleteQuietly(staged);
      rethrow;
    }
    await raf.close();
    return staged;
  }

  @override
  Future<ObjectInfo> put(
    String key,
    Uint8List bytes, {
    bool ifNoneMatch = false,
    String? ifMatch,
    String contentType = 'application/octet-stream',
    bool publicRead = false,
  }) async {
    checkObjectKey(key);
    if (publicRead) {
      throw StoreException(
        'a folder on this device has no public objects',
        code: 'NotImplemented',
        key: key,
      );
    }
    return _io(key, () async {
      final etag = _md5(bytes);
      final staged = await _stage(bytes, etag);
      return _publish(
        key,
        staged,
        etag: '"$etag"',
        size: bytes.length,
        ifNoneMatch: ifNoneMatch,
        ifMatch: ifMatch,
      );
    });
  }

  @override
  Future<ObjectInfo> putStream(
    String key,
    int length,
    Stream<List<int>> Function(int start) open, {
    bool ifNoneMatch = false,
    AbortSignal? abort,
    void Function(int bytes)? onSent,
  }) async {
    checkObjectKey(key);
    return _io(key, () async {
      final staged = _stagingFile();
      final raf = await staged.open(mode: FileMode.write);
      final String etag;
      try {
        await raf.writeFrom(Uint8List(headerBytes));
        final digest = _DigestSink();
        final md5 = crypto.md5.startChunkedConversion(digest);
        var got = 0;
        await for (final chunk in open(0)) {
          if (abort != null && abort.aborted) throw const WriteAborted();
          got += chunk.length;
          if (got > length) {
            throw StoreException('body longer than announced', key: key);
          }
          await raf.writeFrom(chunk);
          md5.add(chunk);
          onSent?.call(chunk.length);
        }
        if (got != length) {
          throw StoreException('body shorter than announced', key: key);
        }
        md5.close();
        etag = digest.value.toString();
        await raf.setPosition(0);
        await raf.writeFrom(_header(etag));
        await raf.flush();
      } catch (_) {
        await raf.close();
        await _deleteQuietly(staged);
        rethrow;
      }
      await raf.close();
      return _publish(
        key,
        staged,
        etag: '"$etag"',
        size: length,
        ifNoneMatch: ifNoneMatch,
      );
    });
  }

  @override
  Future<ObjectInfo> copy(
    String fromKey,
    String toKey, {
    int? size,
    bool publicRead = false,
  }) async {
    final source = _objectFile(fromKey);
    checkObjectKey(toKey);
    if (publicRead) {
      throw StoreException(
        'a folder on this device has no public objects',
        code: 'NotImplemented',
        key: toKey,
      );
    }
    return _io(toKey, () async {
      final staged = _stagingFile();
      try {
        await source.copy(staged.path);
      } on FileSystemException catch (e) {
        if (_missing(e)) throw ObjectNotFound(fromKey);
        rethrow;
      }
      final described = await _describe(staged, toKey);
      if (described == null) throw ObjectNotFound(fromKey);
      return _publish(
        toKey,
        staged,
        etag: described.$1,
        size: described.$2,
      );
    });
  }

  // ------------------------------------------------------------------ reads

  /// The open file and what it holds; the caller closes it.
  Future<(RandomAccessFile, String, int, DateTime)> _openObject(String key) async {
    final file = _objectFile(key);
    final RandomAccessFile raf;
    try {
      raf = await file.open();
    } on FileSystemException catch (e) {
      if (_missing(e)) throw ObjectNotFound(key);
      rethrow;
    }
    try {
      final length = await raf.length();
      final etag = _etagOf(await raf.read(headerBytes), key);
      final modified = (await file.lastModified()).toUtc();
      return (raf, etag, length - headerBytes, modified);
    } catch (_) {
      await raf.close();
      rethrow;
    }
  }

  static (int, int) _range(String key, int size, int? start, int? end) {
    if (start == null && end == null) return (0, size - 1);
    final s = start ?? 0;
    final e = end == null ? size - 1 : min(end, size - 1);
    if (s > e || s >= size) {
      throw StoreException('range not satisfiable', statusCode: 416, key: key);
    }
    return (s, e);
  }

  @override
  Future<Uint8List> get(String key, {int? start, int? end}) async =>
      (await getWithInfo(key, start: start, end: end)).bytes;

  @override
  Future<ObjectData> getWithInfo(String key, {int? start, int? end}) async {
    checkObjectKey(key);
    return _io(key, () async {
      final (raf, etag, size, modified) = await _openObject(key);
      try {
        final Uint8List bytes;
        if (size == 0 && start == null && end == null) {
          bytes = Uint8List(0);
        } else {
          final (s, e) = _range(key, size, start, end);
          await raf.setPosition(headerBytes + s);
          bytes = await raf.read(e - s + 1);
        }
        return ObjectData(
          bytes: bytes,
          info: ObjectInfo(
            key: key,
            size: bytes.length,
            etag: etag,
            lastModified: modified,
          ),
        );
      } finally {
        await raf.close();
      }
    });
  }

  @override
  Future<Stream<List<int>>> getStream(String key, {int? start, int? end}) async {
    checkObjectKey(key);
    return _io(key, () async {
      final (raf, _, size, _) = await _openObject(key);
      final int s;
      final int e;
      try {
        if (size == 0 && start == null && end == null) {
          await raf.close();
          return const Stream<List<int>>.empty();
        }
        (s, e) = _range(key, size, start, end);
      } catch (_) {
        await raf.close();
        rethrow;
      }
      // The file stays open from here, so a write that replaces the object
      // meanwhile does not change what this stream reads.
      Stream<List<int>> read() async* {
        try {
          var at = s;
          await raf.setPosition(headerBytes + s);
          while (at <= e) {
            final chunk = await raf.read(min(_chunk, e - at + 1));
            if (chunk.isEmpty) {
              throw StoreException('object shorter than its size', key: key);
            }
            at += chunk.length;
            yield chunk;
          }
        } on FileSystemException catch (x) {
          throw _failure(x, key);
        } finally {
          await raf.close();
        }
      }

      return read();
    });
  }

  @override
  Future<ObjectInfo?> head(String key) async {
    final file = _objectFile(key);
    return _io(key, () async {
      final d = await _describe(file, key);
      if (d == null) return null;
      return ObjectInfo(key: key, size: d.$2, etag: d.$1, lastModified: d.$3);
    });
  }

  @override
  Future<ListPage> list({
    required String prefix,
    String? startAfter,
    int maxKeys = 1000,
    String? delimiter,
  }) => _io(prefix, () => _lister.list(
    prefix: prefix,
    startAfter: startAfter,
    maxKeys: maxKeys,
    delimiter: delimiter,
  ));

  Future<List<TreeEntry>> _children(String folderKey) async {
    final dir = Directory(_folderOf(folderKey));
    final List<FileSystemEntity> entries;
    try {
      entries = await dir.list(followLinks: false).toList();
    } on FileSystemException catch (e) {
      if (_missing(e)) return const [];
      rethrow;
    }
    String keyOf(String segment) =>
        folderKey.isEmpty ? segment : '$folderKey/$segment';
    final out = <TreeEntry>[];
    final files = <(String, File)>[];
    for (final e in entries) {
      final name = _nameOf(e);
      if (e is Directory) {
        final segment = _unspell(name);
        if (segment != null) out.add(TreeEntry.folder(keyOf(segment)));
      } else if (e is File && name.endsWith('~')) {
        final segment = _unspell(name.substring(0, name.length - 1));
        if (segment != null) files.add((keyOf(segment), e));
      }
    }
    for (var at = 0; at < files.length; at += 32) {
      final batch = files.sublist(at, min(at + 32, files.length));
      final described = await Future.wait([
        for (final (key, file) in batch) _describe(file, key),
      ]);
      for (var i = 0; i < batch.length; i++) {
        final d = described[i];
        if (d == null) continue; // Deleted while listed.
        out.add(TreeEntry.file(
          batch[i].$1,
          ObjectInfo(key: batch[i].$1, size: d.$2, etag: d.$1, lastModified: d.$3),
        ));
      }
    }
    return out;
  }

  // ---------------------------------------------------------------- deletes

  @override
  Future<void> delete(String key) async {
    final file = _objectFile(key);
    return _io(key, () async {
      await _locked(key, () => _deleteQuietly(file));
      await _prune(file.parent);
    });
  }

  @override
  Future<void> deleteMany(List<String> keys) async {
    for (final key in keys) {
      await delete(key);
    }
  }

  /// Takes away the folders a delete emptied, up to `objects/`, so a listing
  /// never walks through dead ones.
  Future<void> _prune(Directory dir) async {
    var at = dir;
    while (at.path.length > _objects.length && at.path.startsWith(_objects)) {
      try {
        await at.delete();
      } on FileSystemException {
        return; // Not empty, or gone already.
      }
      at = at.parent;
    }
  }

  // -------------------------------------------------------------- multipart

  Directory _upload(String uploadId) {
    if (!RegExp(r'^[0-9a-f]{32}$').hasMatch(uploadId)) {
      throw StoreException('no such upload', statusCode: 404, code: 'NoSuchUpload');
    }
    return Directory('$_uploads/$uploadId');
  }

  Future<(String, DateTime)?> _uploadOf(Directory dir) async {
    try {
      final j = jsonDecode(await File('${dir.path}/key').readAsString());
      if (j is! Map || j['key'] is! String || j['initiated'] is! int) return null;
      return (
        j['key'] as String,
        DateTime.fromMillisecondsSinceEpoch(j['initiated'] as int, isUtc: true),
      );
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  Future<Directory> _checkUpload(String key, String uploadId) async {
    final dir = _upload(uploadId);
    final up = await _uploadOf(dir);
    if (up == null || up.$1 != key) {
      throw StoreException('no such upload', statusCode: 404, code: 'NoSuchUpload', key: key);
    }
    return dir;
  }

  @override
  Future<String> createMultipartUpload(String key) async {
    checkObjectKey(key);
    return _io(key, () async {
      final id = _token();
      final dir = await Directory('$_uploads/$id').create();
      final staged = _stagingFile();
      await staged.writeAsString(jsonEncode({
        'key': key,
        'initiated': DateTime.now().toUtc().millisecondsSinceEpoch,
      }), flush: true);
      await staged.rename('${dir.path}/key');
      return id;
    });
  }

  @override
  Future<PartEtag> uploadPart(
    String key,
    String uploadId,
    int partNumber,
    Uint8List bytes,
  ) async {
    if (partNumber < 1 || partNumber > 10000) {
      throw StoreException('invalid part number', statusCode: 400, code: 'InvalidArgument', key: key);
    }
    return _io(key, () async {
      final dir = await _checkUpload(key, uploadId);
      final etag = _md5(bytes);
      final staged = await _stage(bytes, etag);
      try {
        await staged.rename('${dir.path}/$partNumber');
      } on FileSystemException catch (e) {
        await _deleteQuietly(staged);
        // Aborted meanwhile.
        if (_missing(e)) {
          throw StoreException('no such upload', statusCode: 404, code: 'NoSuchUpload', key: key);
        }
        rethrow;
      }
      return PartEtag(partNumber, '"$etag"');
    });
  }

  @override
  Future<List<StoredPart>> listParts(String key, String uploadId) =>
      _io(key, () async {
        final dir = await _checkUpload(key, uploadId);
        final parts = <StoredPart>[];
        await for (final e in dir.list(followLinks: false)) {
          if (e is! File) continue;
          final n = int.tryParse(_nameOf(e));
          if (n == null) continue;
          final d = await _describe(e, key);
          if (d != null) parts.add(StoredPart(n, d.$2, d.$1));
        }
        return parts..sort((a, b) => a.partNumber.compareTo(b.partNumber));
      });

  @override
  Future<ObjectInfo> completeMultipartUpload(
    String key,
    String uploadId,
    List<PartEtag> parts,
  ) => _io(key, () async {
    final dir = await _checkUpload(key, uploadId);
    var last = 0;
    for (final p in parts) {
      if (p.partNumber <= last) {
        throw StoreException('parts out of order', statusCode: 400, code: 'InvalidPartOrder', key: key);
      }
      last = p.partNumber;
      final d = await _describe(File('${dir.path}/${p.partNumber}'), key);
      if (d == null || !etagsEqual(d.$1, p.etag)) {
        throw StoreException('invalid part', statusCode: 400, code: 'InvalidPart', key: key);
      }
    }
    final etag = multipartEtagOf(parts) ?? _token();
    final staged = _stagingFile();
    final out = await staged.open(mode: FileMode.write);
    var size = 0;
    try {
      await out.writeFrom(_header(etag));
      for (final p in parts) {
        final part = await File('${dir.path}/${p.partNumber}').open();
        try {
          await part.setPosition(headerBytes);
          while (true) {
            final chunk = await part.read(_chunk);
            if (chunk.isEmpty) break;
            await out.writeFrom(chunk);
            size += chunk.length;
          }
        } finally {
          await part.close();
        }
      }
      await out.flush();
    } catch (_) {
      await out.close();
      await _deleteQuietly(staged);
      rethrow;
    }
    await out.close();
    final info = await _publish(key, staged, etag: '"$etag"', size: size);
    await _deleteQuietly(dir);
    return info;
  });

  @override
  Future<void> abortMultipartUpload(String key, String uploadId) =>
      _io(key, () => _deleteQuietly(_upload(uploadId)));

  @override
  Stream<PendingMultipart> listMultipartUploads({required String prefix}) async* {
    await _ready();
    await for (final e in Directory(_uploads).list(followLinks: false)) {
      if (e is! Directory) continue;
      final up = await _uploadOf(e);
      if (up == null || !up.$1.startsWith(prefix)) continue;
      yield PendingMultipart(
        key: up.$1,
        uploadId: _nameOf(e),
        initiated: up.$2,
      );
    }
  }

  /// Everything this store holds, gone: the library left this device.
  Future<void> destroy() async {
    await _deleteQuietly(Directory(_root));
    _readyOnce = null;
  }
}

class _DigestSink implements Sink<crypto.Digest> {
  late crypto.Digest value;

  @override
  void add(crypto.Digest data) => value = data;

  @override
  void close() {}
}
