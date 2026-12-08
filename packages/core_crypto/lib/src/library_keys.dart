import 'dart:typed_data';

import 'package:sodium/sodium.dart';

import 'errors.dart';
import 'key_bundle.dart';

/// The unlocked key material of one library. Owns its [SecureKey]s: calling
/// [dispose] zeroes and frees them, after which the object is unusable.
///
/// Workers read a key at the point of use, and a lock can dispose the keys
/// while one of them is still running. package:sodium does not guard a freed
/// [SecureKey], and using one crashes the process, so the getters throw
/// [LibraryKeysDisposed] after [dispose] instead.
class LibraryKeys {
  LibraryKeys({
    required this.libraryId,
    required this._masterKey,
    required this._opLogKey,
    required this.identityPublicKey,
    required this._identityPrivateKey,
  });

  final String libraryId;
  final SecureKey _masterKey;
  final SecureKey _opLogKey;
  final Uint8List identityPublicKey;
  final SecureKey _identityPrivateKey;

  SecureKey get masterKey => _live(_masterKey);

  /// `crypto_kdf_derive_from_key(masterKey, 1, "obsc_ops")`, used for every
  /// op-log, device and snapshot blob.
  SecureKey get opLogKey => _live(_opLogKey);

  SecureKey get identityPrivateKey => _live(_identityPrivateKey);

  bool _disposed = false;

  bool get isDisposed => _disposed;

  SecureKey _live(SecureKey key) {
    if (_disposed) throw LibraryKeysDisposed();
    return key;
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _masterKey.dispose();
    _opLogKey.dispose();
    _identityPrivateKey.dispose();
  }
}

/// Result of creating a library: the bundle to upload, the unlocked keys and
/// the recovery mnemonic to show the user exactly once.
class NewLibrary {
  const NewLibrary({
    required this.bundle,
    required this.keys,
    required this.recoveryMnemonic,
  });

  final KeyBundleV1 bundle;
  final LibraryKeys keys;
  final String recoveryMnemonic;
}
