import 'dart:async';
import 'dart:typed_data';

import 'object_store.dart';
import 'store_capabilities.dart';

/// Reads from [primary] and, when it cannot answer, from [mirrors]. Every write
/// and every listing goes to [primary] alone.
///
/// Only a missing object or a primary that cannot be reached, no longer
/// accepts its credentials or lost its bucket moves a read on. A provider that
/// ends an account answers 403, which is the case a mirror exists for. Bytes
/// that arrive and fail to decrypt are the caller's error and try nothing
/// else, so damage on the primary stays visible. What a mirror returns goes
/// through the same authenticated decryption as what the primary returns,
/// bound to the same key, so a bad mirror can fail a read and cannot alter
/// one.
///
/// After a transport failure the mirrors are asked first for [cooldown], so a
/// primary outage costs one set of retries and not one per thumbnail.
class FallbackReadStore
    implements ObjectStore, PublicAccessHolder, DescribedStore {
  FallbackReadStore(
    this.primary,
    this.mirrors, {
    this.onFallback,
    this.cooldown = const Duration(seconds: 60),
    int Function()? nowMs,
  }) : _nowMs = nowMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final ObjectStore primary;
  final List<ObjectStore> mirrors;

  /// Runs for every read a mirror answered.
  final void Function()? onFallback;
  final Duration cooldown;
  final int Function() _nowMs;
  int _primaryDownUntilMs = 0;

  bool get _primaryDown => _nowMs() < _primaryDownUntilMs;

  static bool _movesOn(StoreException e) =>
      e is ObjectNotFound ||
      e is StoreAuthFailure ||
      e.retryable ||
      e.code == 'NoSuchBucket';

  List<ObjectStore> get _order =>
      _primaryDown ? [...mirrors, primary] : [primary, ...mirrors];

  /// Runs [read] on each store in turn. Throws what the primary threw when
  /// nothing answered, since that is the error the caller knows about.
  Future<T> _read<T>(Future<T> Function(ObjectStore store) read) async {
    StoreException? primaryError;
    StackTrace? primaryTrace;
    StoreException? other;
    StackTrace? otherTrace;
    for (final store in _order) {
      try {
        final result = await read(store);
        if (identical(store, primary)) {
          _primaryDownUntilMs = 0;
        } else {
          onFallback?.call();
        }
        return result;
      } on StoreException catch (e, st) {
        if (!_movesOn(e)) rethrow;
        if (identical(store, primary)) {
          primaryError = e;
          primaryTrace = st;
          if (e is! ObjectNotFound) {
            _primaryDownUntilMs = _nowMs() + cooldown.inMilliseconds;
          }
        } else {
          other ??= e;
          otherTrace ??= st;
        }
      }
    }
    if (primaryError != null) {
      Error.throwWithStackTrace(primaryError, primaryTrace!);
    }
    Error.throwWithStackTrace(other!, otherTrace!);
  }

  @override
  Future<Uint8List> get(String key, {int? start, int? end}) =>
      _read((s) => s.get(key, start: start, end: end));

  @override
  Future<ObjectData> getWithInfo(String key, {int? start, int? end}) =>
      _read((s) => s.getWithInfo(key, start: start, end: end));

  @override
  Future<ObjectInfo?> head(String key) =>
      _read((s) async {
        final info = await s.head(key);
        if (info == null) throw ObjectNotFound(key);
        return info;
      }).then<ObjectInfo?>(
        (i) => i,
        onError: (Object e, StackTrace st) {
          if (e is ObjectNotFound) return null;
          Error.throwWithStackTrace(e, st);
        },
      );

  /// A body that breaks after its first bytes continues from the next store at
  /// the offset reached, which works because the objects are byte-identical.
  @override
  Future<Stream<List<int>>> getStream(
    String key, {
    int? start,
    int? end,
  }) async {
    late ObjectStore from;
    final body = await _read((s) async {
      final stream = await s.getStream(key, start: start, end: end);
      from = s;
      return stream;
    });
    return _continuing(body, from, key, start, end);
  }

  Stream<List<int>> _continuing(
    Stream<List<int>> body,
    ObjectStore from,
    String key,
    int? start,
    int? end,
  ) async* {
    var received = 0;
    try {
      await for (final chunk in body) {
        received += chunk.length;
        yield chunk;
      }
      return;
    } on StoreException catch (e) {
      if (!e.retryable) rethrow;
      final next = _order.where((s) => !identical(s, from));
      for (final store in next) {
        final Stream<List<int>> rest;
        try {
          rest = await store.getStream(
            key,
            start: (start ?? 0) + received,
            end: end,
          );
        } on StoreException {
          continue;
        }
        if (!identical(store, primary)) onFallback?.call();
        yield* rest;
        return;
      }
      rethrow;
    }
  }

  @override
  Future<ListPage> list({
    required String prefix,
    String? startAfter,
    int maxKeys = 1000,
    String? delimiter,
  }) => primary.list(
    prefix: prefix,
    startAfter: startAfter,
    maxKeys: maxKeys,
    delimiter: delimiter,
  );

  @override
  Future<ObjectInfo> put(
    String key,
    Uint8List bytes, {
    bool ifNoneMatch = false,
    String? ifMatch,
    String contentType = 'application/octet-stream',
    bool publicRead = false,
  }) => primary.put(
    key,
    bytes,
    ifNoneMatch: ifNoneMatch,
    ifMatch: ifMatch,
    contentType: contentType,
    publicRead: publicRead,
  );

  @override
  Future<ObjectInfo> copy(
    String fromKey,
    String toKey, {
    int? size,
    bool publicRead = false,
  }) => primary.copy(fromKey, toKey, size: size, publicRead: publicRead);

  @override
  PublicAccess? get publicAccess => publicAccessOf(primary);

  /// The primary's: every write goes there.
  @override
  StoreCapabilities get capabilities => capabilitiesOf(primary);

  @override
  Future<StoreSpace?> space() => spaceOf(primary);

  @override
  Future<void> delete(String key) => primary.delete(key);

  @override
  Future<void> deleteMany(List<String> keys) => primary.deleteMany(keys);

  @override
  Future<String> createMultipartUpload(String key) =>
      primary.createMultipartUpload(key);

  @override
  Future<PartEtag> uploadPart(
    String key,
    String uploadId,
    int partNumber,
    Uint8List bytes,
  ) => primary.uploadPart(key, uploadId, partNumber, bytes);

  @override
  Future<ObjectInfo> completeMultipartUpload(
    String key,
    String uploadId,
    List<PartEtag> parts,
  ) => primary.completeMultipartUpload(key, uploadId, parts);

  @override
  Future<void> abortMultipartUpload(String key, String uploadId) =>
      primary.abortMultipartUpload(key, uploadId);
}
