import 'dart:async';

import 'object_store.dart';

/// What one kind of store can do. Callers pick their path from this instead of
/// asking which class they hold, so nothing above [ObjectStore] branches on S3,
/// Dropbox, OneDrive or WebDAV.
class StoreCapabilities {
  const StoreCapabilities({
    required this.conditionalCreate,
    required this.conditionalReplace,
    this.multipartUpload = true,
    this.partSize,
    this.minPartBytes = 5 * 1024 * 1024,
    this.maxParts = 10000,
    this.streamingUpload = false,
    this.maxObjectBytes,
    this.multipartLifetime,
  });

  /// `put(ifNoneMatch: true)` is evaluated by the provider and fails with
  /// [PreconditionFailed] when the key exists. Without it such a put throws
  /// [UnsupportedCondition] and writes nothing.
  final bool conditionalCreate;

  /// `put(ifMatch: etag)` with an [ObjectInfo.etag] from this store is
  /// evaluated by the provider. Without it such a put throws
  /// [UnsupportedCondition] and writes nothing.
  final bool conditionalReplace;

  /// `createMultipartUpload`, `uploadPart`, `completeMultipartUpload` work as
  /// on S3: numbered parts sent in any order and at any time, assembled by
  /// number. Without it those calls throw a [StoreException] with code
  /// `NotImplemented`, and a large object goes through [StreamingWrites].
  final bool multipartUpload;

  /// When set, every part but the last has to be exactly this long and the
  /// last at most this long. When null any part but the last of at least
  /// [minPartBytes] is taken.
  final int? partSize;

  final int minPartBytes;
  final int maxParts;

  /// The store is a [StreamingWrites] and takes an object of known length
  /// from a stream, without holding it in memory.
  final bool streamingUpload;

  /// The largest object the provider stores, when it says.
  final int? maxObjectBytes;

  /// How long after its start the provider keeps an unfinished multipart
  /// upload by itself, null when it keeps one until it is aborted.
  final Duration? multipartLifetime;

  /// What a store that says nothing about itself is taken to have: what
  /// [ObjectStore] promised before stores of other kinds existed.
  static const assumed = StoreCapabilities(
    conditionalCreate: true,
    conditionalReplace: true,
  );

  @override
  String toString() => 'StoreCapabilities(create: $conditionalCreate, '
      'replace: $conditionalReplace, '
      'multipart: $multipartUpload${partSize == null ? '' : ' of $partSize'}, '
      'streaming: $streamingUpload)';
}

/// Room on a store, as its provider reports it. Either value may be missing:
/// some report usage without a limit, and an unlimited plan has no free count.
class StoreSpace {
  const StoreSpace({this.usedBytes, this.freeBytes});

  final int? usedBytes;
  final int? freeBytes;

  @override
  String toString() => 'StoreSpace(used: $usedBytes, free: $freeBytes)';
}

/// A store that says what it can do and how much room it has.
abstract interface class DescribedStore {
  StoreCapabilities get capabilities;

  /// Used and free bytes where the provider says, null where it does not
  /// (S3 has no such call). Throws a [StoreException] when the provider
  /// cannot be asked.
  Future<StoreSpace?> space();
}

/// What [store] can do. A store that does not describe itself gets
/// [StoreCapabilities.assumed].
StoreCapabilities capabilitiesOf(ObjectStore store) =>
    store is DescribedStore
        ? (store as DescribedStore).capabilities
        : StoreCapabilities.assumed;

/// [DescribedStore.space] of [store], null for a store that does not say.
Future<StoreSpace?> spaceOf(ObjectStore store) async =>
    store is DescribedStore ? (store as DescribedStore).space() : null;

/// A store that writes an object of known length from a stream, so a large
/// original never sits in memory whole.
abstract interface class StreamingWrites {
  /// Writes the [length] bytes [open] produces under [key]. [open] is called
  /// with the offset to read from: 0 first, and later the offset a resumable
  /// provider asks for after a broken connection, or 0 again where nothing can
  /// resume. A stream that ends early or runs long fails the write.
  ///
  /// With [ifNoneMatch] the write fails with [PreconditionFailed] when the key
  /// exists, or throws [UnsupportedCondition] without writing where the store
  /// cannot tell. [onSent] hears the bytes as they leave, again from the
  /// offset of every resumed attempt. Throws [WriteAborted] once [abort] fired.
  Future<ObjectInfo> putStream(
    String key,
    int length,
    Stream<List<int>> Function(int start) open, {
    bool ifNoneMatch = false,
    AbortSignal? abort,
    void Function(int bytes)? onSent,
  });
}
