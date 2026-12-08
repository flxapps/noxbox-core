import 'dart:typed_data';

import 'package:core_crypto/core_crypto.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  test('blob round trip, wire layout and rejection cases', () {
    final key = Keys.random(sodium);
    final plain = randomBytes(5000);
    const ad = 'files/5f2c1a3e-0000-4000-8000-000000000000/thumb_s';

    final sealed = BlobCrypto.seal(sodium, plain, key, ad: ad);
    expect(sealed.length, 1 + 24 + plain.length + 16);
    expect(sealed[0], kBlobEncVersion);
    expect(BlobCrypto.open(sodium, sealed, key, ad: ad), plain);

    final again = BlobCrypto.seal(sodium, plain, key, ad: ad);
    expect(again, isNot(equals(sealed)));

    expect(
      () => BlobCrypto.open(sodium, sealed, key, ad: '$ad/other'),
      throwsA(isA<CryptoFailure>()),
    );

    for (final index in [1, 30, sealed.length - 1]) {
      final flipped = Uint8List.fromList(sealed);
      flipped[index] ^= 0x01;
      expect(
        () => BlobCrypto.open(sodium, flipped, key, ad: ad),
        throwsA(isA<CryptoFailure>()),
      );
    }

    final wrongVersion = Uint8List.fromList(sealed);
    wrongVersion[0] = 2;
    expect(
      () => BlobCrypto.open(sodium, wrongVersion, key, ad: ad),
      throwsA(isA<CryptoFailure>()),
    );

    expect(
      () => BlobCrypto.open(sodium, sealed.sublist(0, 40), key, ad: ad),
      throwsA(isA<CryptoFailure>()),
    );
    expect(
      () => BlobCrypto.open(sodium, Uint8List(0), key, ad: ad),
      throwsA(isA<CryptoFailure>()),
    );

    final otherKey = Keys.random(sodium);
    expect(
      () => BlobCrypto.open(sodium, sealed, otherKey, ad: ad),
      throwsA(isA<CryptoFailure>()),
    );

    final empty = BlobCrypto.seal(sodium, Uint8List(0), key, ad: ad);
    expect(empty.length, 1 + 24 + 16);
    expect(BlobCrypto.open(sodium, empty, key, ad: ad), isEmpty);

    key.dispose();
    otherKey.dispose();
  });
}
