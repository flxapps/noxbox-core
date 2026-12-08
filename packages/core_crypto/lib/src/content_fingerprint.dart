import 'dart:convert';

import 'package:convert/convert.dart';
import 'package:sodium/sodium.dart';

import 'constants.dart';
import 'keys.dart';

/// What the library keeps of content it deleted for good: a keyed BLAKE2b of
/// the content hash, so devices can tell the content again without the hash
/// itself staying in the op log.
///
/// The key is `crypto_kdf_derive_from_key(indexKey, 1, "obsc_dfp")`, the index
/// key being `crypto_kdf_derive_from_key(masterKey, 2, "obsc_mlx")`. The message
/// is the content hash as its 64 lowercase hex characters; the output is 16
/// bytes as 32 hex characters. Without the master key a fingerprint cannot be
/// matched against a guessed photo.
abstract final class ContentFingerprint {
  static const context = 'obsc_dfp';
  static final BigInt subkeyId = BigInt.one;
  static const bytes = 16;

  /// Derived per use and never stored. The caller disposes it.
  static SecureKey key(Sodium sodium, SecureKey masterKey) {
    final index = sodium.crypto.kdf.deriveFromKey(
      masterKey: masterKey,
      context: indexKeyContext,
      subkeyId: indexKeySubkeyId,
      subkeyLen: Keys.keyBytes,
    );
    try {
      return sodium.crypto.kdf.deriveFromKey(
        masterKey: index,
        context: context,
        subkeyId: subkeyId,
        subkeyLen: Keys.keyBytes,
      );
    } finally {
      index.dispose();
    }
  }

  static String withKey(Sodium sodium, SecureKey key, String contentHash) =>
      hex.encode(
        sodium.crypto.genericHash(
          message: utf8.encode(contentHash),
          outLen: bytes,
          key: key,
        ),
      );

  /// One fingerprint, with a key derived for it.
  static String of(Sodium sodium, SecureKey masterKey, String contentHash) {
    final k = key(sodium, masterKey);
    try {
      return withKey(sodium, k, contentHash);
    } finally {
      k.dispose();
    }
  }

  /// Fingerprints of [contentHashes], by hash, under one derived key.
  static Map<String, String> ofAll(
    Sodium sodium,
    SecureKey masterKey,
    Iterable<String> contentHashes,
  ) {
    final k = key(sodium, masterKey);
    try {
      return {for (final h in contentHashes) h: withKey(sodium, k, h)};
    } finally {
      k.dispose();
    }
  }
}
