import 'dart:typed_data';

import 'package:core_crypto/core_crypto.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  test('key wrap round trip, JSON form and wrong wrapping key', () {
    final key = Keys.random(sodium);
    final wrappingKey = Keys.random(sodium);

    final wrapped = KeyWrap.wrap(sodium, key, wrappingKey);
    expect(wrapped.nonce, hasLength(24));
    expect(wrapped.ciphertext, hasLength(32 + 16));

    final json = wrapped.toJson();
    expect(json.keys, unorderedEquals(['n', 'c']));
    final restored = Wrapped.fromJson(json);

    final unwrapped = KeyWrap.unwrap(sodium, restored, wrappingKey);
    expect(Keys.export(unwrapped), Keys.export(key));
    unwrapped.dispose();

    final other = Keys.random(sodium);
    expect(
      () => KeyWrap.unwrap(sodium, restored, other),
      throwsA(isA<CryptoFailure>()),
    );

    final tampered = Wrapped(
      nonce: restored.nonce,
      ciphertext: Uint8List.fromList(restored.ciphertext)..[0] ^= 1,
    );
    expect(
      () => KeyWrap.unwrap(sodium, tampered, wrappingKey),
      throwsA(isA<CryptoFailure>()),
    );
    expect(
      () => KeyWrap.unwrap(
        sodium,
        Wrapped(nonce: Uint8List(5), ciphertext: restored.ciphertext),
        wrappingKey,
      ),
      throwsA(isA<CryptoFailure>()),
    );
    expect(
      () => Wrapped.fromJson({'n': 'not base64!', 'c': ''}),
      throwsA(isA<CryptoFailure>()),
    );

    expect(
      () => Keys.fromBytes(sodium, Uint8List(31)),
      throwsA(isA<CryptoFailure>()),
    );

    key.dispose();
    wrappingKey.dispose();
    other.dispose();
  });
}
