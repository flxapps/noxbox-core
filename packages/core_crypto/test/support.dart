import 'dart:typed_data';

import 'package:core_crypto/core_crypto.dart';
import 'package:core_crypto/testing.dart';

/// One libsodium instance per test isolate.
final SodiumSumo sodium = loadSodiumForTests();

/// Argon2id at the minimum cost libsodium accepts; only for tests.
const cheapKdf = KdfParams(
  alg: KdfParams.argon2id13,
  opsLimit: 1,
  memLimit: 8 * 1024 * 1024,
);

Uint8List randomBytes(int length) => sodium.randombytes.buf(length);

/// Re-splits [bytes] into events whose sizes cycle through [pattern], so a
/// consumer sees boundaries that never line up with its own framing.
Stream<List<int>> resplit(Uint8List bytes, List<int> pattern) async* {
  var offset = 0;
  var i = 0;
  while (offset < bytes.length) {
    final size = pattern[i % pattern.length];
    i++;
    final end = offset + size > bytes.length ? bytes.length : offset + size;
    yield bytes.sublist(offset, end);
    offset = end;
  }
}

Future<Uint8List> collect(Stream<List<int>> stream) async {
  final builder = BytesBuilder(copy: false);
  await for (final chunk in stream) {
    builder.add(chunk);
  }
  return builder.takeBytes();
}
