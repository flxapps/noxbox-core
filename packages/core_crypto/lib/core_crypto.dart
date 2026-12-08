/// Key hierarchy, Argon2id KDF, key wrapping, blob sealing, streaming file
/// encryption and content hashing for the Noxbox photo library.
///
/// Every entry point takes an injected `Sodium`; `LibrarySetup` needs the
/// sumo variant (`SodiumSumoInit.init()` from `sodium_libs` in the app,
/// `loadSodiumForTests()` from `package:core_crypto/testing.dart` in tests).
library;

export 'package:sodium/sodium.dart' show SecureKey, Sodium;
export 'package:sodium/sodium_sumo.dart' show SodiumSumo;

export 'src/blob_crypto.dart';
export 'src/chunked_file_crypto.dart';
export 'src/constants.dart';
export 'src/content_fingerprint.dart';
export 'src/content_hash.dart';
export 'src/device_signing.dart';
export 'src/errors.dart';
export 'src/kdf_params.dart';
export 'src/key_bundle.dart';
export 'src/keys.dart';
export 'src/library_keys.dart';
export 'src/library_setup.dart';
export 'src/stream_crypto.dart';
export 'src/wrapped.dart';
