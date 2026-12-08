import 'dart:convert';
import 'dart:typed_data';

import 'package:core_crypto/core_crypto.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  const emptyHash =
      '0e5751c026e543b2e8ab2eb06099daa1d1e5df47778f7787faab45cdf12fe3a8';
  const abcHash =
      'bddd813c634239723171ef3fee98579b94964e3bb1cb3e427262c8c068d52319';

  test('known answers for blake2b-256', () async {
    expect(ContentHash.ofBytes(sodium, Uint8List(0)), emptyHash);
    expect(ContentHash.ofBytes(sodium, utf8.encode('abc')), abcHash);
    expect(
      await ContentHash.blake2b256Hex(sodium, const Stream<List<int>>.empty()),
      emptyHash,
    );
    expect(
      await ContentHash.blake2b256Hex(
        sodium,
        Stream.fromIterable([
          [0x61],
          const <int>[],
          [0x62, 0x63],
        ]),
      ),
      abcHash,
    );
  });

  test(
    'streaming hash equals one-shot hash regardless of event sizes',
    () async {
      final data = randomBytes(300000);
      final oneShot = ContentHash.ofBytes(sodium, data);
      expect(
        await ContentHash.blake2b256Hex(
          sodium,
          resplit(data, const [1, 999, 65536, 7]),
        ),
        oneShot,
      );
      expect(oneShot, matches(RegExp(r'^[0-9a-f]{64}$')));
    },
  );
}
