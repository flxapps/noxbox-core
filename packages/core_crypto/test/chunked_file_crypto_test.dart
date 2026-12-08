import 'dart:io';
import 'dart:typed_data';

import 'package:core_crypto/core_crypto.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  const chunk = 4096;
  const frame = chunk + ChunkedFileCrypto.tagBytes;
  const header = ChunkedHeader.length;
  // Starts with pieces smaller than the header, so the header itself arrives
  // in several events.
  const oddCipherSplit = [1, 7, 13, 100, 3, 4000, 17, 24, 4113, 2];
  const oddPlainSplit = [5, 1, 300, 1023, 2000, 9];

  late SecureKey fileKey;

  setUp(() => fileKey = Keys.random(sodium));
  tearDown(() => fileKey.dispose());

  Future<Uint8List> encrypt(
    Uint8List plain, {
    int chunkSize = chunk,
    bool pad = true,
    SecureKey? key,
  }) => collect(
    ChunkedFileCrypto.encrypt(
      sodium,
      resplit(plain, oddPlainSplit),
      key ?? fileKey,
      chunkSize: chunkSize,
      pad: pad,
    ),
  );

  Future<Uint8List> decrypt(Uint8List cipher, {SecureKey? key}) => collect(
    ChunkedFileCrypto.decrypt(
      sodium,
      resplit(cipher, oddCipherSplit),
      key ?? fileKey,
    ),
  );

  Future<void> expectFailure(Uint8List bytes, {SecureKey? key}) =>
      expectLater(decrypt(bytes, key: key), throwsA(isA<CryptoFailure>()));

  final sizes = [
    0,
    1,
    chunk - 5,
    chunk - 4,
    chunk - 3,
    chunk,
    chunk + 1,
    chunk * 7 ~/ 2,
  ];

  for (final pad in [true, false]) {
    for (final size in sizes) {
      test('round trip for $size bytes, chunk $chunk, pad $pad', () async {
        final plain = randomBytes(size);
        final cipher = await encrypt(plain, pad: pad);
        expect(
          cipher.length,
          ChunkedFileCrypto.encryptedSize(size, chunkSize: chunk, pad: pad),
        );

        final parsed = ChunkedHeader.parse(cipher.sublist(0, header));
        expect(parsed.chunkSize, chunk);
        expect(parsed.padded, pad);
        expect(parsed.encode(), cipher.sublist(0, header));

        // Non-final frames are full; the final frame holds at least the
        // trailer and never more than a full chunk plus the trailer overhang.
        final nonFinal = size ~/ chunk;
        final finalPlain =
            cipher.length -
            header -
            nonFinal * frame -
            ChunkedFileCrypto.tagBytes;
        expect(finalPlain, greaterThanOrEqualTo(4));
        expect(finalPlain, lessThanOrEqualTo(chunk + 3));
        if (pad && finalPlain <= chunk) {
          // Either the 64 KiB multiple was reached or the chunk is full.
          final total = nonFinal * chunk + finalPlain;
          expect(
            total % ChunkedFileCrypto.padMultiple == 0 || finalPlain == chunk,
            isTrue,
          );
        }
        if (!pad) {
          expect(finalPlain, size - nonFinal * chunk + 4);
        }

        expect(await decrypt(cipher), plain);
        final asOne = await collect(
          ChunkedFileCrypto.decrypt(sodium, Stream.value(cipher), fileKey),
        );
        expect(asOne, plain);
      });
    }
  }

  test('default chunk size round trip', () async {
    const size = ChunkedFileCrypto.defaultChunkSize * 5 ~/ 2;
    final plain = randomBytes(size);
    final cipher = await collect(
      ChunkedFileCrypto.encrypt(
        sodium,
        resplit(plain, const [65536, 1, 70000]),
        fileKey,
      ),
    );
    expect(cipher.length, ChunkedFileCrypto.encryptedSize(size));
    // Two full chunks, then half a chunk padded up to the next 64 KiB.
    expect(
      cipher.length,
      24 + 2 * (1048576 + 16) + (524288 + 65536 - 4 + 4 + 16),
    );
    final decrypted = await collect(
      ChunkedFileCrypto.decrypt(
        sodium,
        resplit(cipher, const [65536, 3, 1048593, 999]),
        fileKey,
      ),
    );
    expect(decrypted, plain);
  }, timeout: const Timeout(Duration(minutes: 1)));

  test('encryptedSize', () {
    const size = ChunkedFileCrypto.encryptedSize;
    expect(size(0, chunkSize: chunk, pad: false), 24 + 4 + 16);
    expect(size(1, chunkSize: chunk, pad: false), 24 + 5 + 16);
    expect(size(chunk - 4, chunkSize: chunk, pad: false), 24 + chunk + 16);
    expect(size(chunk - 3, chunkSize: chunk, pad: false), 24 + chunk + 1 + 16);
    expect(size(chunk, chunkSize: chunk, pad: false), 24 + frame + 4 + 16);
    expect(size(chunk + 1, chunkSize: chunk, pad: false), 24 + frame + 5 + 16);
    // With 4 KiB chunks the padding can only fill the final chunk.
    expect(size(0, chunkSize: chunk), 24 + chunk + 16);
    expect(size(chunk - 5, chunkSize: chunk), 24 + chunk + 16);
    expect(size(chunk - 3, chunkSize: chunk), 24 + chunk + 1 + 16);
    expect(size(chunk + 1, chunkSize: chunk), 24 + 2 * frame);
    // With 1 MiB chunks the total plaintext reaches the 64 KiB multiple.
    expect(size(0), 24 + 65536 + 16);
    expect(size(65536 - 4), 24 + 65536 + 16);
    expect(size(65536 - 3), 24 + 2 * 65536 + 16);
    expect(size(1048576 + 1), 24 + (1048576 + 16) + (65536 + 16));
    expect(size(1048576 - 3), 24 + 1048576 + 1 + 16);
    expect(() => size(-1), throwsArgumentError);
    expect(() => size(1, chunkSize: 1000), throwsArgumentError);
    expect(() => size(1, chunkSize: 1 << 25), throwsArgumentError);
  });

  test('truncated, extended, reordered and swapped streams fail', () async {
    final plain = randomBytes(chunk * 3 + 100);
    final cipher = await encrypt(plain);
    expect(cipher.length, header + 4 * frame);

    // Missing last byte, whole final chunk missing, header only, partial
    // header, nothing at all.
    await expectFailure(cipher.sublist(0, cipher.length - 1));
    await expectFailure(cipher.sublist(0, header + 3 * frame));
    await expectFailure(cipher.sublist(0, header));
    await expectFailure(cipher.sublist(0, 10));
    await expectFailure(Uint8List(0));
    // Bytes after the final chunk.
    await expectFailure(Uint8List.fromList([...cipher, 0]));
    await expectFailure(Uint8List.fromList([...cipher, ...cipher]));
    // Two non-final chunks swapped.
    final swapped = Uint8List.fromList(cipher)
      ..setRange(header, header + frame, cipher, header + frame)
      ..setRange(header + frame, header + 2 * frame, cipher, header);
    await expectFailure(swapped);
    // Chunk 1 of another file under the same key in place of chunk 1.
    final otherCipher = await encrypt(randomBytes(chunk * 3 + 100));
    final spliced = Uint8List.fromList(cipher)
      ..setRange(
        header + frame,
        header + 2 * frame,
        otherCipher,
        header + frame,
      );
    await expectFailure(spliced);
    // Flipped byte inside a chunk and inside the header.
    await expectFailure(Uint8List.fromList(cipher)..[header + 5] ^= 1);
    await expectFailure(Uint8List.fromList(cipher)..[3] ^= 1);
    await expectFailure(Uint8List.fromList(cipher)..[6] ^= 1);
    // Wrong key.
    final other = Keys.random(sodium);
    await expectFailure(cipher, key: other);
    other.dispose();
    // Unknown flag and version in the header.
    await expectFailure(Uint8List.fromList(cipher)..[6] |= 2);
    await expectFailure(Uint8List.fromList(cipher)..[4] = 1);
    // Not a chunked file at all: a v1 object.
    final v1 = await collect(
      StreamCrypto.encrypt(sodium, Stream.value(plain), fileKey),
    );
    await expectFailure(v1);
  });

  test('decryptChunk, chunkOffset, chunkCount and locate agree with the '
      'stream', () async {
    final plain = randomBytes(chunk * 7 ~/ 2);
    final cipher = await encrypt(plain);
    final headerBytes = cipher.sublist(0, header);
    expect(ChunkedFileCrypto.chunkCount(headerBytes, cipher.length), 4);
    expect(await decrypt(cipher), plain);

    Uint8List chunkAt(int index, {required bool isFinal}) {
      final start = ChunkedFileCrypto.chunkOffset(headerBytes, index);
      final end = isFinal ? cipher.length : start + frame;
      return ChunkedFileCrypto.decryptChunk(
        sodium,
        headerBytes,
        index,
        cipher.sublist(start, end),
        fileKey,
        isFinal: isFinal,
      );
    }

    expect(ChunkedFileCrypto.chunkOffset(headerBytes, 2), header + 2 * frame);
    expect(chunkAt(2, isFinal: false), plain.sublist(2 * chunk, 3 * chunk));
    expect(chunkAt(3, isFinal: true), plain.sublist(3 * chunk));
    expect(chunkAt(0, isFinal: false), plain.sublist(0, chunk));

    final plainOffset = 2 * chunk + 1234;
    final (index, offsetInChunk) = ChunkedFileCrypto.locate(
      headerBytes,
      plainOffset,
    );
    expect((index, offsetInChunk), (2, 1234));
    expect(chunkAt(index, isFinal: false)[offsetInChunk], plain[plainOffset]);
    expect(ChunkedFileCrypto.locate(headerBytes, 0), (0, 0));
    expect(ChunkedFileCrypto.locate(headerBytes, chunk), (1, 0));
    expect(ChunkedFileCrypto.locate(headerBytes, chunk - 1), (0, chunk - 1));

    // The final flag is bound into nonce and additional data.
    expect(() => chunkAt(2, isFinal: true), throwsA(isA<CryptoFailure>()));
    expect(
      () => ChunkedFileCrypto.decryptChunk(
        sodium,
        headerBytes,
        3,
        cipher.sublist(header + 3 * frame),
        fileKey,
        isFinal: false,
      ),
      throwsA(isA<CryptoFailure>()),
    );
    // So is the index.
    expect(
      () => ChunkedFileCrypto.decryptChunk(
        sodium,
        headerBytes,
        1,
        cipher.sublist(header + 2 * frame, header + 3 * frame),
        fileKey,
        isFinal: false,
      ),
      throwsA(isA<CryptoFailure>()),
    );

    // Lengths no valid object can have.
    expect(
      () => ChunkedFileCrypto.chunkCount(headerBytes, header + 19),
      throwsA(isA<CryptoFailure>()),
    );
    expect(
      () => ChunkedFileCrypto.chunkCount(headerBytes, header + frame + 4),
      throwsA(isA<CryptoFailure>()),
    );
    expect(
      () => ChunkedFileCrypto.chunkCount(headerBytes, header + frame + 19),
      throwsA(isA<CryptoFailure>()),
    );
    expect(ChunkedFileCrypto.chunkCount(headerBytes, header + 20), 1);
    expect(ChunkedFileCrypto.chunkCount(headerBytes, header + frame + 3), 1);
    expect(ChunkedFileCrypto.chunkCount(headerBytes, header + frame + 20), 2);
    expect(
      () => ChunkedFileCrypto.locate(headerBytes, -1),
      throwsArgumentError,
    );
  });

  test('encryptFile round trip, and a failed write leaves no file', () async {
    final dir = await Directory.systemTemp.createTemp('core_crypto_');
    addTearDown(() => dir.delete(recursive: true));
    final plain = randomBytes(3 * 1024 * 1024 + 12345);
    final inPath = '${dir.path}/in.bin';
    final encPath = '${dir.path}/enc.bin';
    await File(inPath).writeAsBytes(plain, flush: true);

    await ChunkedFileCrypto.encryptFile(sodium, inPath, encPath, fileKey);
    expect(
      await File(encPath).length(),
      ChunkedFileCrypto.encryptedSize(plain.length),
    );
    expect(await decrypt(await File(encPath).readAsBytes()), plain);

    Stream<List<int>> failing() async* {
      yield plain;
      throw const FileSystemException('read failed');
    }

    final failedOut = '${dir.path}/failed.bin';
    await expectLater(
      ChunkedFileCrypto.encryptStreamToFile(
        sodium,
        failing(),
        failedOut,
        fileKey,
      ),
      throwsA(isA<FileSystemException>()),
    );
    expect(File(failedOut).existsSync(), isFalse);
  });
}
