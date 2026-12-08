import 'dart:typed_data';

import 'package:sodium/sodium.dart';

import 'errors.dart';

/// One device's Ed25519 key (`crypto_sign`). The private half is a 32-byte
/// seed that the app keeps in the platform keychain with the device's other
/// secrets; the public half goes into the device record, where the other
/// devices pin it the first time they see it.
///
/// The key signs op batches, the device record, snapshot objects and removal
/// notices. It is not derived from the master key: a removed device holds the
/// master key, so anything derived from it would let that device sign as any
/// other.
class DeviceSigningKey {
  DeviceSigningKey._(this._sodium, this._secretKey, this.publicKey);

  /// A new key from fresh randomness.
  factory DeviceSigningKey.generate(Sodium sodium) {
    final seed = sodium.secureRandom(seedBytes);
    try {
      return DeviceSigningKey.fromSeed(sodium, seed);
    } finally {
      seed.dispose();
    }
  }

  /// The key a stored seed stands for. Throws [CryptoFailure] for a seed of
  /// the wrong length.
  factory DeviceSigningKey.fromSeed(Sodium sodium, SecureKey seed) {
    if (seed.length != seedBytes) {
      throw const CryptoFailure('signing seed has the wrong length');
    }
    final pair = sodium.crypto.sign.seedKeyPair(seed);
    return DeviceSigningKey._(sodium, pair.secretKey, pair.publicKey);
  }

  /// [DeviceSigningKey.fromSeed] for seed bytes read from secure storage. The
  /// caller zeroes [bytes] afterwards.
  factory DeviceSigningKey.fromSeedBytes(Sodium sodium, Uint8List bytes) {
    if (bytes.length != seedBytes) {
      throw const CryptoFailure('signing seed has the wrong length');
    }
    final seed = sodium.secureCopy(bytes);
    try {
      return DeviceSigningKey.fromSeed(sodium, seed);
    } finally {
      seed.dispose();
    }
  }

  static const seedBytes = 32;
  static const publicKeyBytes = 32;
  static const signatureBytes = 64;

  final Sodium _sodium;
  final SecureKey _secretKey;

  /// 32 bytes, safe to publish.
  final Uint8List publicKey;

  /// The seed, copied out of guarded memory for secure storage only.
  Uint8List exportSeed() =>
      _secretKey.runUnlockedSync((sk) => Uint8List.fromList(sk.sublist(0, 32)));

  /// Detached signature over [message].
  Uint8List sign(Uint8List message) {
    try {
      return _sodium.crypto.sign.detached(
        message: message,
        secretKey: _secretKey,
      );
    } on SodiumException {
      throw const CryptoFailure('signing failed');
    }
  }

  void dispose() => _secretKey.dispose();

  /// Whether [signature] is [publicKey]'s signature over [message]. Wrong
  /// lengths are a plain no, never an exception.
  static bool verify(
    Sodium sodium,
    Uint8List message,
    Uint8List signature,
    Uint8List publicKey,
  ) {
    if (signature.length != signatureBytes ||
        publicKey.length != publicKeyBytes) {
      return false;
    }
    try {
      return sodium.crypto.sign.verifyDetached(
        message: message,
        signature: signature,
        publicKey: publicKey,
      );
    } on SodiumException {
      return false;
    } on ArgumentError {
      return false;
    }
  }
}
