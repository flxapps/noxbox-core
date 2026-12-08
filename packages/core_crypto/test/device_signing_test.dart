import 'dart:convert';
import 'dart:typed_data';

import 'package:core_crypto/core_crypto.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  test('a device key signs, its stored seed signs alike, and nothing else '
      'verifies', () {
    final key = DeviceSigningKey.generate(sodium);
    final message = Uint8List.fromList(utf8.encode('ops/a/000000000001'));
    final sig = key.sign(message);
    expect(sig, hasLength(DeviceSigningKey.signatureBytes));
    expect(
      DeviceSigningKey.verify(sodium, message, sig, key.publicKey),
      isTrue,
    );

    // The seed is what the keychain holds; it gives back the same key.
    final seed = key.exportSeed();
    expect(seed, hasLength(DeviceSigningKey.seedBytes));
    final again = DeviceSigningKey.fromSeedBytes(sodium, seed);
    expect(again.publicKey, key.publicKey);
    expect(
      DeviceSigningKey.verify(
        sodium,
        message,
        again.sign(message),
        key.publicKey,
      ),
      isTrue,
    );

    final tampered = Uint8List.fromList(message)..[0] ^= 1;
    expect(
      DeviceSigningKey.verify(sodium, tampered, sig, key.publicKey),
      isFalse,
    );
    final other = DeviceSigningKey.generate(sodium);
    expect(
      DeviceSigningKey.verify(sodium, message, sig, other.publicKey),
      isFalse,
    );
    expect(
      DeviceSigningKey.verify(sodium, message, sig.sublist(1), key.publicKey),
      isFalse,
    );
    expect(
      () => DeviceSigningKey.fromSeedBytes(sodium, Uint8List(31)),
      throwsA(isA<CryptoFailure>()),
    );
    key.dispose();
    again.dispose();
    other.dispose();
  });
}
