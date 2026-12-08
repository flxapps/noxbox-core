/// Failure of a cryptographic operation in this package.
///
/// The message describes the operation that failed and never carries key
/// material, plaintext or object names.
class CryptoFailure implements Exception {
  const CryptoFailure(this.message);

  final String message;

  @override
  String toString() => 'CryptoFailure: $message';
}

/// A key of `LibraryKeys` was read after the keys were disposed: the session
/// was locked, signed out or switched while the caller still held them. Not a
/// [CryptoFailure], so nothing takes it for a damaged object.
class LibraryKeysDisposed extends StateError {
  LibraryKeysDisposed() : super('library keys disposed');
}

/// The passphrase does not unwrap the master key of the bundle.
class WrongPassphrase extends CryptoFailure {
  const WrongPassphrase() : super('passphrase does not unlock the key bundle');
}

/// The recovery mnemonic is malformed or belongs to a different library.
class InvalidRecoveryKey extends CryptoFailure {
  const InvalidRecoveryKey([
    super.message = 'recovery key does not unlock the key bundle',
  ]);
}

/// `crypto_pwhash` could not allocate the Argon2id memory for the parameters
/// it was given, and no wrap with cheaper parameters was available to fall
/// back to. The passphrase itself was never checked; the recovery key or a
/// passphrase change made on another device still unlocks the library.
class KdfMemoryUnavailable extends CryptoFailure {
  const KdfMemoryUnavailable()
    : super('not enough memory for the passphrase key derivation');
}
