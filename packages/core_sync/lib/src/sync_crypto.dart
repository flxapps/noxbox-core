import 'dart:typed_data';

/// Cryptography the sync engine needs, provided by the app (built on
/// core_crypto) or by `PlainSyncCrypto` in tests.
///
/// Wrapped keys are passed as their `{"n": b64, "c": b64}` JSON maps exactly
/// as they travel inside ops; core_sync never interprets them.
abstract interface class SyncCrypto {
  /// AEAD with the op-log key; [ad] is the bucket key of the object.
  Uint8List sealLog(Uint8List plain, {required String ad});

  Uint8List openLog(Uint8List sealed, {required String ad});

  /// Opens a blob encrypted with a file key that is wrapped by a collection
  /// key, which in turn is wrapped by the master key.
  Uint8List openFileBlob(
    Uint8List sealed, {
    required Map<String, dynamic> fileKeyByCollectionKey,
    required Map<String, dynamic> collectionKeyByMasterKey,
    required String ad,
  });

  /// Opens a blob encrypted with a collection key wrapped by the master key.
  Uint8List openCollectionBlob(
    Uint8List sealed, {
    required Map<String, dynamic> collectionKeyByMasterKey,
    required String ad,
  });
}
