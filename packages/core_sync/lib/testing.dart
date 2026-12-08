/// Test doubles for core_sync.
library;

import 'dart:typed_data';

import 'src/signing.dart';
import 'src/sync_crypto.dart';

/// Identity [SyncCrypto]: log objects travel as plaintext and sealed blobs
/// are returned unchanged. Only for tests and seed tooling.
class PlainSyncCrypto implements SyncCrypto {
  const PlainSyncCrypto();

  @override
  Uint8List sealLog(Uint8List plain, {required String ad}) => plain;

  @override
  Uint8List openLog(Uint8List sealed, {required String ad}) => sealed;

  @override
  Uint8List openFileBlob(
    Uint8List sealed, {
    required Map<String, dynamic> fileKeyByCollectionKey,
    required Map<String, dynamic> collectionKeyByMasterKey,
    required String ad,
  }) => sealed;

  @override
  Uint8List openCollectionBlob(
    Uint8List sealed, {
    required Map<String, dynamic> collectionKeyByMasterKey,
    required String ad,
  }) => sealed;
}

/// [SyncSigning] for tests: a key derived from [seed], and a keyed checksum
/// in place of Ed25519. Anyone who knows a public key can make its
/// signatures, so it proves the engine's rules, not the cryptography, which
/// core_crypto's own tests cover.
class FakeSyncSigning implements SyncSigning {
  FakeSyncSigning(String seed) : _signer = FakeDeviceSigner(seed);

  final FakeDeviceSigner _signer;

  @override
  Future<DeviceSigner> signer() async => _signer;

  @override
  bool verify(Uint8List message, Uint8List signature, Uint8List publicKey) {
    final expected = FakeDeviceSigner.mac(publicKey, message);
    if (signature.length != expected.length) return false;
    for (var i = 0; i < expected.length; i++) {
      if (signature[i] != expected[i]) return false;
    }
    return true;
  }
}

class FakeDeviceSigner implements DeviceSigner {
  FakeDeviceSigner(String seed)
    : publicKey = Uint8List.fromList([
        for (var i = 0; i < 32; i++) _fnv(seed.codeUnits, i) & 0xff,
      ]);

  @override
  final Uint8List publicKey;

  @override
  Uint8List sign(Uint8List message) => mac(publicKey, message);

  static Uint8List mac(Uint8List key, Uint8List message) {
    final out = ByteData(64);
    for (var lane = 0; lane < 8; lane++) {
      out.setUint64(lane * 8, _fnv([...key, ...message], lane));
    }
    return out.buffer.asUint8List();
  }

  static int _fnv(List<int> bytes, int lane) {
    var h = 0xcbf29ce484222325 ^ (lane * 0x9e3779b97f4a7c15);
    for (final b in bytes) {
      h ^= b & 0xff;
      h = (h * 0x100000001b3) & 0xFFFFFFFFFFFFFFFF;
    }
    return h;
  }
}
