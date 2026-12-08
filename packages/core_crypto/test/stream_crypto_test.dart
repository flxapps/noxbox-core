import 'dart:typed_data';

import 'package:core_crypto/core_crypto.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  const chunk = 1024;
  const oddCipherSplit = [1, 7, 13, 100, 3, 1000, 17, 24, 1041, 2];
  const oddPlainSplit = [5, 1, 300, 1023, 2000, 9];

  late SecureKey fileKey;

  setUp(() => fileKey = Keys.random(sodium));
  tearDown(() => fileKey.dispose());

  for (final size in [0, 1, chunk - 1, chunk, chunk + 1, chunk * 7 ~/ 2]) {
    test(
      'round trip for $size plaintext bytes with chunk size $chunk',
      () async {
        final plain = randomBytes(size);
        final cipher = await collect(
          StreamCrypto.encrypt(
            sodium,
            resplit(plain, oddPlainSplit),
            fileKey,
            chunkSize: chunk,
          ),
        );
        expect(
          cipher.length,
          StreamCrypto.encryptedSize(size, chunkSize: chunk),
        );

        final decrypted = await collect(
          StreamCrypto.decrypt(
            sodium,
            resplit(cipher, oddCipherSplit),
            fileKey,
            chunkSize: chunk,
          ),
        );
        expect(decrypted, plain);

        final asOne = await collect(
          StreamCrypto.decrypt(
            sodium,
            Stream.value(cipher),
            fileKey,
            chunkSize: chunk,
          ),
        );
        expect(asOne, plain);
      },
    );
  }

  test('chunk framing: header, MESSAGE chunks, FINAL chunk', () async {
    final plain = randomBytes(chunk * 2 + 10);
    final events = await StreamCrypto.encrypt(
      sodium,
      Stream.value(plain),
      fileKey,
      chunkSize: chunk,
    ).toList();
    expect(events.map((e) => e.length), [
      StreamCrypto.headerBytes,
      chunk + StreamCrypto.tagBytes,
      chunk + StreamCrypto.tagBytes,
      10 + StreamCrypto.tagBytes,
    ]);

    final emptyEvents = await StreamCrypto.encrypt(
      sodium,
      const Stream<List<int>>.empty(),
      fileKey,
      chunkSize: chunk,
    ).toList();
    expect(emptyEvents.map((e) => e.length), [
      StreamCrypto.headerBytes,
      StreamCrypto.tagBytes,
    ]);
  });

  test('default chunk size round trip', () async {
    const size = StreamCrypto.defaultChunkSize * 5 ~/ 2;
    final plain = randomBytes(size);
    final cipher = await collect(
      StreamCrypto.encrypt(
        sodium,
        resplit(plain, const [65536, 1, 70000]),
        fileKey,
      ),
    );
    expect(cipher.length, StreamCrypto.encryptedSize(size));
    expect(cipher.length, 24 + size + 3 * 17);
    final decrypted = await collect(
      StreamCrypto.decrypt(
        sodium,
        resplit(cipher, const [65536, 3, 1048593, 999]),
        fileKey,
      ),
    );
    expect(decrypted, plain);
  }, timeout: const Timeout(Duration(minutes: 1)));

  test('truncated, extended, tampered and keyless streams fail', () async {
    final plain = randomBytes(chunk * 2 + 100);
    final cipher = await collect(
      StreamCrypto.encrypt(
        sodium,
        Stream.value(plain),
        fileKey,
        chunkSize: chunk,
      ),
    );

    Future<void> expectFailure(Uint8List bytes, {SecureKey? key}) =>
        expectLater(
          collect(
            StreamCrypto.decrypt(
              sodium,
              resplit(bytes, oddCipherSplit),
              key ?? fileKey,
              chunkSize: chunk,
            ),
          ),
          throwsA(isA<CryptoFailure>()),
        );

    // Missing last byte.
    await expectFailure(cipher.sublist(0, cipher.length - 1));
    // Whole final chunk missing: ends exactly on a frame boundary.
    await expectFailure(
      cipher.sublist(0, cipher.length - (100 + StreamCrypto.tagBytes)),
    );
    // Header only, and partial header, and nothing at all.
    await expectFailure(cipher.sublist(0, StreamCrypto.headerBytes));
    await expectFailure(cipher.sublist(0, 10));
    await expectFailure(Uint8List(0));
    // Bytes after the FINAL chunk.
    await expectFailure(Uint8List.fromList([...cipher, 0]));
    await expectFailure(Uint8List.fromList([...cipher, ...cipher]));
    // Flipped byte inside a chunk and inside the header.
    final tampered = Uint8List.fromList(cipher)
      ..[StreamCrypto.headerBytes + 5] ^= 1;
    await expectFailure(tampered);
    final badHeader = Uint8List.fromList(cipher)..[3] ^= 1;
    await expectFailure(badHeader);
    // Wrong key.
    final other = Keys.random(sodium);
    await expectFailure(cipher, key: other);
    other.dispose();
    // Wrong chunk size for a valid stream.
    await expectLater(
      collect(
        StreamCrypto.decrypt(
          sodium,
          Stream.value(cipher),
          fileKey,
          chunkSize: chunk + 1,
        ),
      ),
      throwsA(isA<CryptoFailure>()),
    );
  });

  test('encryptedSize', () {
    expect(StreamCrypto.encryptedSize(0, chunkSize: chunk), 24 + 17);
    expect(StreamCrypto.encryptedSize(1, chunkSize: chunk), 24 + 1 + 17);
    expect(
      StreamCrypto.encryptedSize(chunk, chunkSize: chunk),
      24 + chunk + 17,
    );
    expect(
      StreamCrypto.encryptedSize(chunk + 1, chunkSize: chunk),
      24 + chunk + 1 + 2 * 17,
    );
    expect(
      StreamCrypto.encryptedSize(10 * 1024 * 1024 + 5),
      24 + 10 * 1024 * 1024 + 5 + 11 * 17,
    );
    expect(() => StreamCrypto.encryptedSize(-1), throwsArgumentError);
    expect(
      () => StreamCrypto.encryptedSize(1, chunkSize: 0),
      throwsArgumentError,
    );
  });
}
