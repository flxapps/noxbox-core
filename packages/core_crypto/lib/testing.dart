/// Test-only loader for a system libsodium.
///
/// `package:sodium` 4.x binds its symbols with `@Native`, which the Dart VM
/// resolves through the native-assets mapping when a build hook ran (as
/// `dart test` and Flutter do) and through the process symbol table
/// otherwise. Loading a system libsodium into the process before
/// `SodiumSumoInit.init()` therefore covers runs without build hooks, such as
/// `dart path/to/file.dart`, and is harmless when the hook asset is present.
library;

import 'dart:async';
import 'dart:ffi';
import 'dart:io';

import 'package:sodium/sodium_sumo.dart';

/// Opens libsodium from `$LIBSODIUM_PATH`, else the Homebrew, `/usr/local`
/// and common Linux soname locations, then initialises the sumo API.
///
/// Returns [SodiumSumo], which is a [Sodium], because `LibrarySetup` needs
/// `crypto_pwhash`.
SodiumSumo loadSodiumForTests() {
  final fromEnv = Platform.environment['LIBSODIUM_PATH'];
  final candidates = <String>[
    if (fromEnv != null && fromEnv.isNotEmpty) fromEnv,
    '/opt/homebrew/lib/libsodium.dylib',
    '/usr/local/lib/libsodium.dylib',
    'libsodium.so.26',
    'libsodium.so.23',
  ];
  final failures = <String>[];
  for (final path in candidates) {
    try {
      DynamicLibrary.open(path);
      break;
    } on ArgumentError catch (e) {
      failures.add('$path: ${e.message}');
    }
  }
  final FutureOr<SodiumSumo> sodium;
  try {
    sodium = SodiumSumoInit.init();
  } on Object catch (e) {
    throw StateError(
      'libsodium could not be initialised ($e). Tried: ${failures.join('; ')}',
    );
  }
  // The FFI initialiser is synchronous; only the JS variant returns a Future.
  if (sodium is SodiumSumo) return sodium;
  throw StateError('loadSodiumForTests needs the dart:ffi variant of sodium');
}
