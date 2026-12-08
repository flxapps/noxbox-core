import 'dart:typed_data';

import 'package:bip39/bip39.dart' as bip39;
import 'package:convert/convert.dart';
import 'package:sodium/sodium_sumo.dart';

import 'errors.dart';
import 'kdf_params.dart';
import 'key_bundle.dart';
import 'keys.dart';
import 'library_keys.dart';
import 'wrapped.dart';

/// Creates, unlocks and re-keys the key bundle of a library.
///
/// Needs the sumo variant of libsodium because `crypto_pwhash` lives there
/// (`SodiumSumoInit.init()` in the app, `loadSodiumForTests()` in tests).
class LibrarySetup {
  /// [memLimitCeiling] treats any Argon2id memory limit above that many
  /// bytes as unallocatable without calling libsodium, which lets a caller
  /// cap the derivation below what the process could allocate and lets tests
  /// exercise the low-memory path. [lowMemoryParams] are the parameters of
  /// the secondary wrap and of the fallback derivation.
  LibrarySetup(
    Sodium sodium, {
    this._memLimitCeiling,
    KdfParams lowMemoryParams = KdfParams.lowMemory,
  }) : _sodium = _requireSumo(sodium),
       _low = lowMemoryParams;

  /// Context string of the op-log subkey.
  static const opLogContext = 'obsc_ops';

  /// Subkey id of the op-log key.
  static final BigInt opLogSubkeyId = BigInt.one;

  /// Context string of the local index key.
  static const databaseContext = 'obsc_sql';

  /// Subkey id of the local index key. Id 2 belongs to the search index key
  /// (`indexKeySubkeyId`).
  static final BigInt databaseSubkeyId = BigInt.from(3);

  static const _mnemonicWords = 24;

  final SodiumSumo _sodium;
  final int? _memLimitCeiling;
  final KdfParams _low;

  static SodiumSumo _requireSumo(Sodium sodium) {
    if (sodium is SodiumSumo) return sodium;
    throw const CryptoFailure(
      'Argon2id needs the sumo variant of libsodium (SodiumSumoInit)',
    );
  }

  /// Generates a new master key, recovery key and identity keypair, wraps the
  /// master key under [passphrase] and returns the bundle to upload.
  ///
  /// The master key is wrapped under a KEK derived with [params] and, when
  /// those need more memory than the low-memory params, a second time under
  /// a KEK derived with the low-memory params and a second salt, so a device
  /// that cannot allocate the primary derivation can still unlock. When this
  /// device cannot allocate [params] itself, the low-memory params become the
  /// primary ones and no second wrap is written. The params actually used
  /// are the ones recorded in the bundle. Params that are out of range or
  /// name another algorithm are an error, never a reason to fall back.
  Future<NewLibrary> create(
    String passphrase, {
    KdfParams params = KdfParams.standard,
  }) async {
    final masterKey = Keys.random(_sodium);
    final _PassphraseWraps wraps;
    try {
      wraps = await _wrapAsync(masterKey, passphrase, params);
    } catch (_) {
      masterKey.dispose();
      rethrow;
    }
    final recoveryKey = Keys.random(_sodium);
    final identity = _sodium.crypto.box.keyPair();
    try {
      final bundle = KeyBundleV1(
        libraryId: _uuidV4(),
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
        generation: 1,
        kdf: wraps.kdf,
        kdfSalt: wraps.kdfSalt,
        masterKeyByKek: wraps.masterKeyByKek,
        kdfLow: wraps.kdfLow,
        kdfSaltLow: wraps.kdfSaltLow,
        masterKeyByKekLow: wraps.masterKeyByKekLow,
        masterKeyByRecoveryKey: KeyWrap.wrap(_sodium, masterKey, recoveryKey),
        recoveryKeyByMasterKey: KeyWrap.wrap(_sodium, recoveryKey, masterKey),
        identityPublicKey: identity.publicKey,
        identityPrivateKeyByMasterKey: KeyWrap.wrap(
          _sodium,
          identity.secretKey,
          masterKey,
        ),
      );
      final mnemonic = _mnemonicFor(recoveryKey);
      final keys = LibraryKeys(
        libraryId: bundle.libraryId,
        masterKey: masterKey,
        opLogKey: _deriveOpLogKey(masterKey),
        identityPublicKey: identity.publicKey,
        identityPrivateKey: identity.secretKey,
      );
      return NewLibrary(bundle: bundle, keys: keys, recoveryMnemonic: mnemonic);
    } catch (_) {
      masterKey.dispose();
      identity.dispose();
      rethrow;
    } finally {
      recoveryKey.dispose();
    }
  }

  /// Derives the KEK with the params and salt recorded in [bundle] and
  /// unwraps the master key. Throws [WrongPassphrase] when the unwrap fails.
  ///
  /// When the primary derivation cannot allocate its memory and the bundle
  /// carries a low-memory wrap, that wrap is derived and unwrapped instead;
  /// a wrong passphrase is reported the same way on either path. Without a
  /// low-memory wrap the allocation failure surfaces as
  /// [KdfMemoryUnavailable].
  Future<LibraryKeys> unlockWithPassphrase(
    KeyBundleV1 bundle,
    String passphrase,
  ) async {
    SecureKey kek;
    Wrapped wrap;
    try {
      kek = await _deriveInIsolate(passphrase, bundle.kdfSalt, bundle.kdf);
      wrap = bundle.masterKeyByKek;
    } on KdfMemoryUnavailable {
      final kdfLow = bundle.kdfLow;
      final saltLow = bundle.kdfSaltLow;
      final wrapLow = bundle.masterKeyByKekLow;
      if (kdfLow == null || saltLow == null || wrapLow == null) rethrow;
      kek = await _deriveInIsolate(passphrase, saltLow, kdfLow);
      wrap = wrapLow;
    }
    final SecureKey masterKey;
    try {
      masterKey = KeyWrap.unwrap(_sodium, wrap, kek);
    } on CryptoFailure {
      throw const WrongPassphrase();
    } finally {
      kek.dispose();
    }
    return _keysOwningMasterKey(bundle, masterKey);
  }

  /// Turns the 24-word BIP39 [mnemonic] back into the recovery key and
  /// unwraps the master key with it. Throws [InvalidRecoveryKey] on unknown
  /// words, a bad checksum or a key that belongs to another library.
  Future<LibraryKeys> unlockWithRecoveryKey(
    KeyBundleV1 bundle,
    String mnemonic,
  ) async {
    final recoveryKey = _recoveryKeyFromMnemonic(mnemonic);
    final SecureKey masterKey;
    try {
      masterKey = KeyWrap.unwrap(
        _sodium,
        bundle.masterKeyByRecoveryKey,
        recoveryKey,
      );
    } on CryptoFailure {
      throw const InvalidRecoveryKey();
    } finally {
      recoveryKey.dispose();
    }
    return _keysOwningMasterKey(bundle, masterKey);
  }

  /// Rebuilds the key set from a master key held in platform secure storage.
  /// On success the returned [LibraryKeys] owns [masterKey].
  LibraryKeys keysFromMasterKey(KeyBundleV1 bundle, SecureKey masterKey) {
    if (masterKey.length != Keys.keyBytes) {
      throw const CryptoFailure('master key has the wrong length');
    }
    final SecureKey identityPrivateKey;
    try {
      identityPrivateKey = KeyWrap.unwrap(
        _sodium,
        bundle.identityPrivateKeyByMasterKey,
        masterKey,
      );
    } on CryptoFailure {
      throw const CryptoFailure('master key does not match the key bundle');
    }
    try {
      // The public half sits in the bundle in the clear, so whoever can write
      // the bucket can swap it. The private half only a holder of the master
      // key can wrap, and the two have to be one pair.
      final public = _sodium.crypto.scalarmult.base(n: identityPrivateKey);
      if (!_sameBytes(public, bundle.identityPublicKey)) {
        throw const CryptoFailure('identity key of the bundle is not a pair');
      }
      return LibraryKeys(
        libraryId: bundle.libraryId,
        masterKey: masterKey,
        opLogKey: _deriveOpLogKey(masterKey),
        identityPublicKey: bundle.identityPublicKey,
        identityPrivateKey: identityPrivateKey,
      );
    } catch (_) {
      identityPrivateKey.dispose();
      rethrow;
    }
  }

  /// Whether the recovery key that [keys] unwraps from [bundle] is the one
  /// that wraps the master key there, so the 24 words still open the library.
  /// A device that holds the master key can tell this much about a bundle
  /// without a passphrase; the passphrase wraps it cannot check.
  bool recoveryStillOpens(KeyBundleV1 bundle, LibraryKeys keys) {
    SecureKey? recoveryKey;
    SecureKey? unwrapped;
    try {
      recoveryKey = KeyWrap.unwrap(
        _sodium,
        bundle.recoveryKeyByMasterKey,
        keys.masterKey,
      );
      unwrapped = KeyWrap.unwrap(
        _sodium,
        bundle.masterKeyByRecoveryKey,
        recoveryKey,
      );
      return unwrapped == keys.masterKey;
    } on CryptoFailure {
      return false;
    } finally {
      recoveryKey?.dispose();
      unwrapped?.dispose();
    }
  }

  static bool _sameBytes(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  /// Rewraps the master key under KEKs derived from [newPassphrase] with
  /// fresh salts, following the same two-wrap rule as [create], with the
  /// Argon2id derivations on a worker isolate. Only the passphrase fields
  /// (`kdf`, `kdfSalt`, `masterKeyByKek` and the `Low` trio) change, and the
  /// generation goes up by one from the greater of [bundle]'s and
  /// [seenGeneration], so a rewrite on top of an older copy still ends above
  /// everything the device has seen.
  ///
  /// The wraps are made from a copy of the master key taken on entry, so a
  /// lock that disposes [keys] during the derivations frees nothing under
  /// them.
  Future<KeyBundleV1> changePassphraseAsync(
    KeyBundleV1 bundle,
    LibraryKeys keys,
    String newPassphrase, {
    KdfParams params = KdfParams.standard,
    int seenGeneration = 0,
  }) async {
    final masterKey = keys.masterKey.copy();
    try {
      return (await _wrapAsync(
        masterKey,
        newPassphrase,
        params,
      )).applyTo(bundle, seenGeneration);
    } finally {
      masterKey.dispose();
    }
  }

  /// Re-derives the 24 recovery words from `recoveryKeyByMasterKey`.
  String recoveryMnemonic(KeyBundleV1 bundle, LibraryKeys keys) {
    final recoveryKey = KeyWrap.unwrap(
      _sodium,
      bundle.recoveryKeyByMasterKey,
      keys.masterKey,
    );
    try {
      return _mnemonicFor(recoveryKey);
    } finally {
      recoveryKey.dispose();
    }
  }

  LibraryKeys _keysOwningMasterKey(KeyBundleV1 bundle, SecureKey masterKey) {
    try {
      return keysFromMasterKey(bundle, masterKey);
    } catch (_) {
      masterKey.dispose();
      rethrow;
    }
  }

  SecureKey _deriveOpLogKey(SecureKey masterKey) =>
      _sodium.crypto.kdf.deriveFromKey(
        masterKey: masterKey,
        context: opLogContext,
        subkeyId: opLogSubkeyId,
        subkeyLen: Keys.keyBytes,
      );

  /// Raw 32-byte key of the local index, derived from [masterKey] so it never
  /// equals it and each library's index has its own. The caller zeroes the
  /// returned bytes when done.
  Uint8List deriveDatabaseKey(SecureKey masterKey) {
    final key = _sodium.crypto.kdf.deriveFromKey(
      masterKey: masterKey,
      context: databaseContext,
      subkeyId: databaseSubkeyId,
      subkeyLen: Keys.keyBytes,
    );
    try {
      return Keys.export(key);
    } finally {
      key.dispose();
    }
  }

  Uint8List _newSalt() =>
      _sodium.randombytes.buf(_sodium.crypto.pwhash.saltBytes);

  /// Rejects params the derivation cannot run with. Memory above the ceiling
  /// counts as an allocation failure, the same signal libsodium gives when
  /// the Argon2id buffer cannot be obtained.
  void _checkParams(KdfParams params) {
    if (params.alg != KdfParams.argon2id13) {
      throw const CryptoFailure('unsupported key derivation algorithm');
    }
    final ceiling = _memLimitCeiling;
    if (ceiling != null && params.memLimit > ceiling) {
      throw const KdfMemoryUnavailable();
    }
  }

  /// Argon2id on a worker isolate so the UI isolate keeps rendering. The
  /// derived key comes back through sodium's transferrable key handle without
  /// leaving guarded memory.
  Future<SecureKey> _deriveInIsolate(
    String passphrase,
    Uint8List salt,
    KdfParams params,
  ) async {
    _checkParams(params);
    final sodium = _sodium;
    try {
      return await sodium.runIsolated(
        (_, _) => sodium.crypto.pwhash.callStr(
          outLen: Keys.keyBytes,
          password: passphrase,
          salt: salt,
          opsLimit: params.opsLimit,
          memLimit: params.memLimit,
          alg: CryptoPwhashAlgorithm.argon2id13,
        ),
      );
    } on SodiumException {
      throw const KdfMemoryUnavailable();
    } on ArgumentError {
      throw const CryptoFailure('key derivation parameters out of range');
    }
  }

  /// Whether a fallback from [params] to the low-memory params can help:
  /// only when it actually needs less memory.
  bool _lowIsLighter(KdfParams params) => _low.memLimit < params.memLimit;

  Future<_DerivedKek> _deriveInIsolateWithFallback(
    String passphrase,
    Uint8List salt,
    KdfParams params,
  ) async {
    try {
      return _DerivedKek(
        await _deriveInIsolate(passphrase, salt, params),
        params,
      );
    } on KdfMemoryUnavailable {
      if (!_lowIsLighter(params)) rethrow;
      return _DerivedKek(await _deriveInIsolate(passphrase, salt, _low), _low);
    }
  }

  /// Wraps [masterKey] under [passphrase], the derivations on a worker
  /// isolate: the primary wrap with [params] (or the low-memory params when
  /// those cannot be allocated) and, when the low-memory params are lighter
  /// than the primary ones used, a second wrap with them and a fresh salt.
  Future<_PassphraseWraps> _wrapAsync(
    SecureKey masterKey,
    String passphrase,
    KdfParams params,
  ) async {
    final salt = _newSalt();
    final primary = await _deriveInIsolateWithFallback(
      passphrase,
      salt,
      params,
    );
    try {
      if (!_lowIsLighter(primary.params)) {
        return _PassphraseWraps.primaryOnly(_sodium, masterKey, salt, primary);
      }
      final saltLow = _newSalt();
      final low = await _deriveInIsolate(passphrase, saltLow, _low);
      try {
        return _PassphraseWraps.both(
          _sodium,
          masterKey,
          salt,
          primary,
          saltLow,
          _DerivedKek(low, _low),
        );
      } finally {
        low.dispose();
      }
    } finally {
      primary.key.dispose();
    }
  }

  /// 32 bytes of key entropy as 24 BIP39 words. The hex string is the one
  /// unavoidable plain copy of the key; it lives only for this call.
  String _mnemonicFor(SecureKey recoveryKey) => recoveryKey.runUnlockedSync(
    (bytes) => bip39.entropyToMnemonic(hex.encode(bytes)),
  );

  SecureKey _recoveryKeyFromMnemonic(String mnemonic) {
    final words = mnemonic.trim().toLowerCase().split(RegExp(r'\s+'));
    if (words.length != _mnemonicWords) {
      throw const InvalidRecoveryKey('recovery key must have 24 words');
    }
    final String entropyHex;
    try {
      entropyHex = bip39.mnemonicToEntropy(words.join(' '));
    } on ArgumentError {
      throw const InvalidRecoveryKey('recovery key contains unknown words');
    } on StateError {
      throw const InvalidRecoveryKey('recovery key checksum does not match');
    }
    final bytes = Uint8List.fromList(hex.decode(entropyHex));
    try {
      if (bytes.length != Keys.keyBytes) {
        throw const InvalidRecoveryKey('recovery key has the wrong length');
      }
      return _sodium.secureCopy(bytes);
    } finally {
      bytes.fillRange(0, bytes.length, 0);
    }
  }

  /// RFC 4122 version 4 UUID from libsodium's CSPRNG.
  String _uuidV4() {
    final b = _sodium.randombytes.buf(16);
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    final h = hex.encode(b);
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
        '${h.substring(16, 20)}-${h.substring(20)}';
  }
}

class _DerivedKek {
  const _DerivedKek(this.key, this.params);

  final SecureKey key;
  final KdfParams params;
}

/// The passphrase-dependent fields of a bundle: the primary wrap and, when
/// present, the low-memory wrap. Holds no key material, only wraps.
class _PassphraseWraps {
  _PassphraseWraps.primaryOnly(
    Sodium sodium,
    SecureKey masterKey,
    this.kdfSalt,
    _DerivedKek primary,
  ) : kdf = primary.params,
      masterKeyByKek = KeyWrap.wrap(sodium, masterKey, primary.key),
      kdfLow = null,
      kdfSaltLow = null,
      masterKeyByKekLow = null;

  _PassphraseWraps.both(
    Sodium sodium,
    SecureKey masterKey,
    this.kdfSalt,
    _DerivedKek primary,
    Uint8List saltLow,
    _DerivedKek low,
  ) : kdf = primary.params,
      masterKeyByKek = KeyWrap.wrap(sodium, masterKey, primary.key),
      kdfLow = low.params,
      kdfSaltLow = saltLow,
      masterKeyByKekLow = KeyWrap.wrap(sodium, masterKey, low.key);

  final KdfParams kdf;
  final Uint8List kdfSalt;
  final Wrapped masterKeyByKek;
  final KdfParams? kdfLow;
  final Uint8List? kdfSaltLow;
  final Wrapped? masterKeyByKekLow;

  KeyBundleV1 applyTo(KeyBundleV1 bundle, int seenGeneration) =>
      bundle.copyWith(
        generation:
            (bundle.generation > seenGeneration
                ? bundle.generation
                : seenGeneration) +
            1,
        kdf: kdf,
        kdfSalt: kdfSalt,
        masterKeyByKek: masterKeyByKek,
        kdfLow: kdfLow,
        kdfSaltLow: kdfSaltLow,
        masterKeyByKekLow: masterKeyByKekLow,
      );
}
