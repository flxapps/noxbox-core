import 'dart:convert';
import 'dart:typed_data';

import 'package:sodium/sodium.dart';

import 'constants.dart';
import 'errors.dart';

/// AEAD sealing for small objects (thumbnails, metadata, op batches,
/// snapshots, device records) with XChaCha20-Poly1305-IETF.
///
/// Wire format v1: `[0x01][24-byte nonce][ciphertext + 16-byte tag]`. The
/// additional data is the UTF-8 of [ad], normally the bucket key of the
/// object, which binds the ciphertext to its slot.
abstract final class BlobCrypto {
  static Uint8List seal(
    Sodium sodium,
    Uint8List plain,
    SecureKey key, {
    required String ad,
  }) {
    final aead = sodium.crypto.aeadXChaCha20Poly1305IETF;
    final nonce = sodium.randombytes.buf(aead.nonceBytes);
    final Uint8List ciphertext;
    try {
      ciphertext = aead.encrypt(
        message: plain,
        nonce: nonce,
        key: key,
        additionalData: utf8.encode(ad),
      );
    } on SodiumException {
      throw const CryptoFailure('blob seal failed');
    } on ArgumentError {
      throw const CryptoFailure('blob seal received a malformed key');
    }
    final out = Uint8List(1 + nonce.length + ciphertext.length);
    out[0] = kBlobEncVersion;
    out.setRange(1, 1 + nonce.length, nonce);
    out.setRange(1 + nonce.length, out.length, ciphertext);
    return out;
  }

  /// Throws [CryptoFailure] on a short input, an unknown version byte, a
  /// different [ad] or any modification of the ciphertext.
  static Uint8List open(
    Sodium sodium,
    Uint8List sealed,
    SecureKey key, {
    required String ad,
  }) {
    final aead = sodium.crypto.aeadXChaCha20Poly1305IETF;
    if (sealed.length < 1 + aead.nonceBytes + aead.aBytes) {
      throw const CryptoFailure('sealed blob is too short');
    }
    if (sealed[0] != kBlobEncVersion) {
      throw const CryptoFailure('unsupported blob version');
    }
    final nonce = Uint8List.sublistView(sealed, 1, 1 + aead.nonceBytes);
    final ciphertext = Uint8List.sublistView(sealed, 1 + aead.nonceBytes);
    try {
      return aead.decrypt(
        cipherText: ciphertext,
        nonce: nonce,
        key: key,
        additionalData: utf8.encode(ad),
      );
    } on SodiumException {
      throw const CryptoFailure('sealed blob failed authentication');
    } on ArgumentError {
      throw const CryptoFailure('blob open received a malformed key');
    }
  }
}
