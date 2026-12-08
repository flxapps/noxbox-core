import 'dart:typed_data';

import 'package:sodium/sodium.dart';

import 'errors.dart';
import 'wrapped.dart';

/// Helpers for the 32-byte symmetric keys of the key hierarchy.
abstract final class Keys {
  /// Length of every symmetric key in key format v1.
  static const keyBytes = 32;

  /// A fresh random key in guarded memory.
  static SecureKey random(Sodium sodium) => sodium.secureRandom(keyBytes);

  /// Copies exported key bytes (for example from platform secure storage)
  /// into guarded memory. The caller zeroes [bytes] once it no longer needs
  /// them.
  static SecureKey fromBytes(Sodium sodium, Uint8List bytes) {
    if (bytes.length != keyBytes) {
      throw const CryptoFailure('key material has the wrong length');
    }
    return sodium.secureCopy(bytes);
  }

  /// Copies the key out of guarded memory, for secure storage only.
  static Uint8List export(SecureKey key) => key.extractBytes();
}

/// Wraps and unwraps keys with `crypto_secretbox_easy`.
abstract final class KeyWrap {
  /// Encrypts [key] under [wrappingKey] with a fresh random nonce.
  static Wrapped wrap(Sodium sodium, SecureKey key, SecureKey wrappingKey) {
    final box = sodium.crypto.secretBox;
    final nonce = sodium.randombytes.buf(box.nonceBytes);
    try {
      final ciphertext = key.runUnlockedSync(
        (bytes) => box.easy(message: bytes, nonce: nonce, key: wrappingKey),
      );
      return Wrapped(nonce: nonce, ciphertext: ciphertext);
    } on SodiumException {
      throw const CryptoFailure('key wrap failed');
    } on ArgumentError {
      throw const CryptoFailure('key wrap received a malformed key');
    }
  }

  /// Decrypts [wrapped] under [wrappingKey] into guarded memory.
  ///
  /// Throws [CryptoFailure] when the ciphertext does not authenticate, which
  /// is how a wrong wrapping key presents itself.
  static SecureKey unwrap(
    Sodium sodium,
    Wrapped wrapped,
    SecureKey wrappingKey,
  ) {
    final box = sodium.crypto.secretBox;
    if (wrapped.nonce.length != box.nonceBytes ||
        wrapped.ciphertext.length < box.macBytes) {
      throw const CryptoFailure('wrapped key is malformed');
    }
    final Uint8List plain;
    try {
      plain = box.openEasy(
        cipherText: wrapped.ciphertext,
        nonce: wrapped.nonce,
        key: wrappingKey,
      );
    } on SodiumException {
      throw const CryptoFailure('key unwrap failed');
    } on ArgumentError {
      throw const CryptoFailure('key unwrap received a malformed key');
    }
    try {
      return sodium.secureCopy(plain);
    } finally {
      plain.fillRange(0, plain.length, 0);
    }
  }
}
