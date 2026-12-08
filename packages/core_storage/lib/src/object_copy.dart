import 'dart:async';
import 'dart:math';

import 'object_store.dart';
import 'store_capabilities.dart';

/// Parts and single writes the copy below uses unless the target fixes one.
const int kCopyPartSize = 8 * 1024 * 1024;

/// Largest object read whole into memory when the target has neither parts nor
/// streaming writes.
const int _maxInMemory = 64 * 1024 * 1024;

/// Copied part way and stopped because [go] said so. Nothing stays behind on
/// the target.
class CopyStopped implements Exception {
  const CopyStopped();

  @override
  String toString() => 'CopyStopped';
}

/// Copies the [size] bytes under [key] from [source] to [target] through this
/// device, ciphertext as it is, and returns what the target reports.
///
/// The path follows what the target can do: one write up to a part's size,
/// numbered parts read with ranged GETs where it has multipart (Dropbox's at
/// its fixed size), otherwise one streaming write. Memory stays at about a
/// part. A failure or [go] turning false gives an upload in parts up on the
/// target, so nothing is left behind; it throws what failed, or [CopyStopped].
/// A read that comes back short throws a [StoreException] before anything of
/// it is written.
Future<ObjectInfo> copyObjectAcross({
  required ObjectStore source,
  required ObjectStore target,
  required String key,
  required int size,
  String? toKey,
  int partSize = kCopyPartSize,
  bool Function()? go,
  void Function(int bytes)? onBytes,
}) async {
  final to = toKey ?? key;
  final caps = capabilitiesOf(target);
  final maxObject = caps.maxObjectBytes;
  if (maxObject != null && size > maxObject) {
    throw StoreException(
      'object too large for this store',
      code: 'EntityTooLarge',
      key: to,
    );
  }
  bool going() => go?.call() ?? true;

  if (size <= (caps.partSize ?? partSize)) {
    final bytes = await source.get(key);
    _checkLength(bytes.length, size, key);
    if (!going()) throw const CopyStopped();
    final info = await target.put(to, bytes);
    onBytes?.call(bytes.length);
    return info;
  }

  if (caps.multipartUpload) {
    final part = _partSize(size, caps, partSize);
    final total = (size + part - 1) ~/ part;
    final uploadId = await target.createMultipartUpload(to);
    var sent = 0;
    try {
      final parts = <PartEtag>[];
      for (var n = 1; n <= total; n++) {
        if (!going()) throw const CopyStopped();
        final start = (n - 1) * part;
        final end = min(start + part, size);
        final bytes = await source.get(key, start: start, end: end - 1);
        _checkLength(bytes.length, end - start, key);
        parts.add(await target.uploadPart(to, uploadId, n, bytes));
        sent += bytes.length;
        onBytes?.call(bytes.length);
      }
      final done = await target.completeMultipartUpload(to, uploadId, parts);
      if (done.size != size) {
        throw StoreException('assembled ${done.size} of $size bytes', key: to);
      }
      return done;
    } on Object {
      onBytes?.call(-sent);
      try {
        await target.abortMultipartUpload(to, uploadId);
      } on StoreException {
        // The provider ends abandoned uploads by itself.
      }
      rethrow;
    }
  }

  if (target is StreamingWrites) {
    final abort = AbortSignal();
    var sent = 0;
    Timer? watch;
    if (go != null) {
      watch = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!going()) abort.abort();
      });
    }
    try {
      final info = await (target as StreamingWrites).putStream(
        to,
        size,
        (start) => _streamFrom(source, key, start, size),
        abort: abort,
        onSent: (bytes) {
          sent += bytes;
          onBytes?.call(bytes);
        },
      );
      return info;
    } on WriteAborted {
      onBytes?.call(-sent);
      throw const CopyStopped();
    } on Object {
      onBytes?.call(-sent);
      rethrow;
    } finally {
      watch?.cancel();
    }
  }

  if (size > _maxInMemory) {
    throw StoreException(
      'this store takes no large objects',
      code: 'NotImplemented',
      key: to,
    );
  }
  final bytes = await source.get(key);
  _checkLength(bytes.length, size, key);
  if (!going()) throw const CopyStopped();
  final info = await target.put(to, bytes);
  onBytes?.call(bytes.length);
  return info;
}

/// Each resumed attempt of a streaming write reads on from where it is asked to.
Stream<List<int>> _streamFrom(
  ObjectStore source,
  String key,
  int start,
  int size,
) async* {
  final body = await source.getStream(
    key,
    start: start == 0 ? null : start,
    end: start == 0 ? null : size - 1,
  );
  yield* body;
}

int _partSize(int size, StoreCapabilities caps, int wanted) {
  final fixed = caps.partSize;
  if (fixed != null) {
    if ((size + fixed - 1) ~/ fixed > caps.maxParts) {
      throw StoreException(
        'object too large for this store',
        code: 'EntityTooLarge',
      );
    }
    return fixed;
  }
  final part = max(wanted, caps.minPartBytes);
  final needed = (size / (caps.maxParts * 0.9)).ceil();
  if (needed <= part) return part;
  const mib = 1024 * 1024;
  return (needed / mib).ceil() * mib;
}

void _checkLength(int got, int expected, String key) {
  if (got != expected) {
    throw StoreException('read $got of $expected bytes', key: key);
  }
}

/// Copies, ciphertext as it is, every object under [prefix] that [source]
/// lists and [target] does not, where [include] takes its key. Nothing on
/// [target] is replaced or deleted. Returns how many were copied.
Future<int> copyMissingUnder({
  required ObjectStore source,
  required ObjectStore target,
  required String prefix,
  bool Function(String key)? include,
  bool Function()? go,
}) async {
  final there = <String>{};
  await for (final o in target.listAll(prefix: prefix)) {
    there.add(o.key);
  }
  var copied = 0;
  await for (final o in source.listAll(prefix: prefix)) {
    if (go != null && !go()) throw const CopyStopped();
    // What the target holds under the prefix is all this looked at, so a key
    // the source names from elsewhere would be written over what is there.
    if (!o.key.startsWith(prefix)) {
      throw StoreException('listing outside its prefix');
    }
    if (there.contains(o.key) || !(include?.call(o.key) ?? true)) continue;
    await copyObjectAcross(
      source: source,
      target: target,
      key: o.key,
      size: o.size,
      go: go,
    );
    copied++;
  }
  return copied;
}
