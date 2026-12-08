import 'dart:convert';
import 'dart:typed_data';

import 'package:meta/meta.dart';

import 'constants.dart';
import 'errors.dart';
import 'json_util.dart';
import 'kdf_params.dart';
import 'wrapped.dart';

/// Plaintext envelope stored at `keys/bundle.v1`. It holds only wrapped keys,
/// the identity public key and the KDF parameters and salt; nothing in it is
/// usable without the passphrase or the recovery key.
///
/// The master key is wrapped under the passphrase up to twice: once with the
/// parameters in [kdf] and, when [kdfLow] is set, once more with cheaper
/// Argon2id parameters and its own salt, so a device that cannot allocate the
/// memory of the primary derivation still unlocks by passphrase. The three
/// low-memory fields are present together or not at all; older bundles have
/// none of them.
///
/// [generation] goes up with every write of the bundle. A bundle lower than
/// the highest one a device has seen is an old copy put back, which a device
/// must not adopt: it would make an old passphrase work again. Bundles without
/// the field read as generation 0, and it stays out of their JSON until the
/// first write that raises it.
@immutable
class KeyBundleV1 {
  const KeyBundleV1({
    this.v = kKeyFormatVersion,
    required this.libraryId,
    required this.createdAtMs,
    required this.kdf,
    required this.kdfSalt,
    required this.masterKeyByKek,
    required this.masterKeyByRecoveryKey,
    required this.recoveryKeyByMasterKey,
    required this.identityPublicKey,
    required this.identityPrivateKeyByMasterKey,
    this.kdfLow,
    this.kdfSaltLow,
    this.masterKeyByKekLow,
    this.generation = 0,
  }) : assert(
         (kdfLow == null) == (kdfSaltLow == null) &&
             (kdfLow == null) == (masterKeyByKekLow == null),
         'the low-memory wrap needs kdfLow, kdfSaltLow and masterKeyByKekLow',
       );

  /// Parses a decoded bundle object. Besides missing fields this rejects
  /// values whose length cannot be right for key format v1 (16-byte Argon2id
  /// salt, 32-byte public key, 24-byte nonces and 48-byte wrapped keys) and
  /// KDF limits outside libsodium's range, so a corrupt bundle fails here and
  /// not as a wrong passphrase at unlock. The low-memory wrap is optional but
  /// must be complete when any of its fields is present.
  factory KeyBundleV1.fromJson(Map<String, dynamic> json) {
    final v = readField<int>(json, 'v');
    if (v != kKeyFormatVersion) {
      throw CryptoFailure('unsupported key bundle version $v');
    }
    final hasLow = _lowFields.any(json.containsKey);
    if (hasLow && !_lowFields.every(json.containsKey)) {
      throw const CryptoFailure(
        'low-memory wrap of the key bundle is incomplete',
      );
    }
    return KeyBundleV1(
      v: v,
      libraryId: _libraryIdOf(json),
      createdAtMs: readField<int>(json, 'createdAtMs'),
      kdf: KdfParams.fromJson(readObject(json, 'kdf')),
      kdfSalt: _sized(readBase64(json, 'kdfSalt'), saltBytes, 'kdfSalt'),
      masterKeyByKek: _wrappedKey(json, 'masterKeyByKek'),
      masterKeyByRecoveryKey: _wrappedKey(json, 'masterKeyByRecoveryKey'),
      recoveryKeyByMasterKey: _wrappedKey(json, 'recoveryKeyByMasterKey'),
      identityPublicKey: _sized(
        readBase64(json, 'identityPublicKey'),
        publicKeyBytes,
        'identityPublicKey',
      ),
      identityPrivateKeyByMasterKey: _wrappedKey(
        json,
        'identityPrivateKeyByMasterKey',
      ),
      kdfLow: hasLow ? KdfParams.fromJson(readObject(json, 'kdfLow')) : null,
      kdfSaltLow: hasLow
          ? _sized(readBase64(json, 'kdfSaltLow'), saltBytes, 'kdfSaltLow')
          : null,
      masterKeyByKekLow: hasLow ? _wrappedKey(json, 'masterKeyByKekLow') : null,
      generation: _generationOf(json),
    );
  }

  /// `crypto_pwhash_SALTBYTES`.
  static const saltBytes = 16;

  /// `crypto_box_PUBLICKEYBYTES`.
  static const publicKeyBytes = 32;

  /// `crypto_secretbox_NONCEBYTES`.
  static const wrapNonceBytes = 24;

  /// A 32-byte key plus `crypto_secretbox_MACBYTES`.
  static const wrappedKeyBytes = 32 + 16;

  static const _lowFields = ['kdfLow', 'kdfSaltLow', 'masterKeyByKekLow'];

  static final RegExp _libraryIdShape = RegExp(r'^[A-Za-z0-9-]{1,64}$');

  /// The id is no key and nothing in the bundle authenticates it, yet it names
  /// a keychain slot and a file on the device, so it is held to the characters
  /// of a UUID: whoever can write the bucket must not get a path out of it.
  static String _libraryIdOf(Map<String, dynamic> json) {
    final id = readField<String>(json, 'libraryId');
    if (!_libraryIdShape.hasMatch(id)) {
      throw const CryptoFailure('field "libraryId" is not a library id');
    }
    return id;
  }

  static int _generationOf(Map<String, dynamic> json) {
    final value = json['generation'];
    if (value == null) return 0;
    if (value is! int || value < 0) {
      throw const CryptoFailure('field "generation" is not a valid generation');
    }
    return value;
  }

  static Wrapped _wrappedKey(Map<String, dynamic> json, String key) {
    final wrapped = Wrapped.fromJson(readObject(json, key));
    if (wrapped.nonce.length != wrapNonceBytes ||
        wrapped.ciphertext.length != wrappedKeyBytes) {
      throw CryptoFailure('field "$key" has the wrong length');
    }
    return wrapped;
  }

  static Uint8List _sized(Uint8List bytes, int length, String key) {
    if (bytes.length != length) {
      throw CryptoFailure('field "$key" has the wrong length');
    }
    return bytes;
  }

  /// Parses the UTF-8 JSON bytes of a stored bundle.
  static KeyBundleV1 decode(Uint8List bytes) {
    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(bytes));
    } on FormatException {
      throw const CryptoFailure('key bundle is not valid JSON');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const CryptoFailure('key bundle is not a JSON object');
    }
    return KeyBundleV1.fromJson(decoded);
  }

  final int v;
  final String libraryId;
  final int createdAtMs;
  final KdfParams kdf;
  final Uint8List kdfSalt;
  final Wrapped masterKeyByKek;
  final Wrapped masterKeyByRecoveryKey;
  final Wrapped recoveryKeyByMasterKey;
  final Uint8List identityPublicKey;
  final Wrapped identityPrivateKeyByMasterKey;

  /// Parameters of the low-memory wrap, or null when the bundle has none.
  final KdfParams? kdfLow;

  /// Salt of the low-memory wrap, distinct from [kdfSalt].
  final Uint8List? kdfSaltLow;

  /// The master key wrapped under the KEK derived with [kdfLow].
  final Wrapped? masterKeyByKekLow;

  /// Counts the writes of this bundle; see the class comment.
  final int generation;

  /// Whether the bundle carries the low-memory wrap.
  bool get hasLowMemoryWrap => kdfLow != null;

  Map<String, dynamic> toJson() => {
    'v': v,
    'libraryId': libraryId,
    'createdAtMs': createdAtMs,
    'kdf': kdf.toJson(),
    'kdfSalt': base64Encode(kdfSalt),
    'masterKeyByKek': masterKeyByKek.toJson(),
    'masterKeyByRecoveryKey': masterKeyByRecoveryKey.toJson(),
    'recoveryKeyByMasterKey': recoveryKeyByMasterKey.toJson(),
    'identityPublicKey': base64Encode(identityPublicKey),
    'identityPrivateKeyByMasterKey': identityPrivateKeyByMasterKey.toJson(),
    if (kdfLow != null) 'kdfLow': kdfLow!.toJson(),
    if (kdfSaltLow != null) 'kdfSaltLow': base64Encode(kdfSaltLow!),
    if (masterKeyByKekLow != null)
      'masterKeyByKekLow': masterKeyByKekLow!.toJson(),
    if (generation > 0) 'generation': generation,
  };

  /// UTF-8 JSON bytes for the bucket object.
  Uint8List encode() => utf8.encode(jsonEncode(toJson()));

  /// A copy with the passphrase-related fields replaced; everything wrapped
  /// by the master key is carried over unchanged.
  ///
  /// The low-memory wrap is always replaced by the three `Low` arguments,
  /// absent when they are left out: a wrap under the previous passphrase must
  /// not survive a passphrase change, so it is never carried over implicitly.
  KeyBundleV1 copyWith({
    KdfParams? kdf,
    Uint8List? kdfSalt,
    Wrapped? masterKeyByKek,
    KdfParams? kdfLow,
    Uint8List? kdfSaltLow,
    Wrapped? masterKeyByKekLow,
    int? generation,
  }) => KeyBundleV1(
    v: v,
    libraryId: libraryId,
    createdAtMs: createdAtMs,
    kdf: kdf ?? this.kdf,
    kdfSalt: kdfSalt ?? this.kdfSalt,
    masterKeyByKek: masterKeyByKek ?? this.masterKeyByKek,
    masterKeyByRecoveryKey: masterKeyByRecoveryKey,
    recoveryKeyByMasterKey: recoveryKeyByMasterKey,
    identityPublicKey: identityPublicKey,
    identityPrivateKeyByMasterKey: identityPrivateKeyByMasterKey,
    kdfLow: kdfLow,
    kdfSaltLow: kdfSaltLow,
    masterKeyByKekLow: masterKeyByKekLow,
    generation: generation ?? this.generation,
  );
}
