# core_crypto

The keys of a Noxbox library and everything sealed with them. Pure Dart on
libsodium through `package:sodium`; no primitive is implemented here.

Every entry point takes a `Sodium` instance. `LibrarySetup` needs the sumo
variant, because Argon2id is only in that one.

- `LibrarySetup`: creates a library (`create`), unlocks it by passphrase or
  recovery words, changes the passphrase, and derives the op-log and database
  keys. Its result is `KeyBundleV1`, the plain JSON stored at
  `keys/bundle.v1`, and `LibraryKeys`, the unlocked keys.
- `KdfParams`: the Argon2id parameters a bundle records, and the bounds a
  bundle read from storage has to stay within.
- `KeyWrap` and `Wrapped`: `crypto_secretbox` wrapping of one key under
  another.
- `BlobCrypto`: XChaCha20-Poly1305 for small objects, bound to their bucket key
  as additional data.
- `ChunkedFileCrypto`: originals as independently authenticated 1 MiB chunks,
  padded, readable from any chunk. `StreamCrypto` reads the older
  secretstream format.
- `ContentHash` and `ContentFingerprint`: BLAKE2b of a file's plaintext, and
  the keyed fingerprint kept of content deleted for good.
- `DeviceSigningKey`: a device's Ed25519 key.

The formats are described in `ARCHITECTURE.md` at the root of the repository.

## Tests

```
dart pub get
dart test
```

The tests get libsodium from `package:sodium`'s build hook, or from a system
library through `loadSodiumForTests()` in `package:core_crypto/testing.dart`
(`LIBSODIUM_PATH` picks one). They cover round trips, tampered ciphertext in
every format, and malformed or hostile bundles.
