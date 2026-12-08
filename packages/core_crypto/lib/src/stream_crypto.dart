import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:sodium/sodium.dart';

import 'errors.dart';

/// Streaming file encryption with `crypto_secretstream_xchacha20poly1305`.
///
/// Wire format (`kFileEncVersion` 1): `[24-byte header][chunk]*`. Every
/// plaintext chunk is [defaultChunkSize] bytes except the last, which may be
/// shorter. Each chunk carries the tag MESSAGE, the last the tag FINAL, and
/// an empty file is one empty FINAL chunk. A ciphertext chunk is 17 bytes
/// longer than its plaintext.
abstract final class StreamCrypto {
  /// Plaintext bytes per chunk. Recorded in the file metadata as the chunk
  /// size the file was written with.
  static const defaultChunkSize = 1024 * 1024;

  /// `crypto_secretstream_xchacha20poly1305_HEADERBYTES`.
  static const headerBytes = 24;

  /// `crypto_secretstream_xchacha20poly1305_ABYTES`: the per-chunk overhead.
  static const tagBytes = 17;

  /// Encrypts [plain], re-chunking it to [chunkSize] however the incoming
  /// events are sized. The returned stream yields the header first, then one
  /// event per ciphertext chunk.
  static Stream<Uint8List> encrypt(
    Sodium sodium,
    Stream<List<int>> plain,
    SecureKey fileKey, {
    int chunkSize = defaultChunkSize,
  }) async* {
    _checkChunkSize(chunkSize);
    final secretStream = sodium.crypto.secretStream;
    _checkLayout(secretStream);
    final cipher = secretStream.pushEx(
      messageStream: _plainChunks(plain, chunkSize),
      key: fileKey,
    );
    try {
      await for (final message in cipher) {
        yield message.message;
      }
    } on SodiumException {
      throw const CryptoFailure('stream encryption failed');
    }
  }

  /// Decrypts [cipher], which may arrive in events of any size (network
  /// reads do not align with chunks). Yields one event per plaintext chunk.
  ///
  /// Fails with [CryptoFailure] when the header is incomplete, a chunk does
  /// not authenticate, the stream ends before the FINAL chunk, or bytes
  /// follow the FINAL chunk.
  static Stream<Uint8List> decrypt(
    Sodium sodium,
    Stream<List<int>> cipher,
    SecureKey fileKey, {
    int chunkSize = defaultChunkSize,
  }) async* {
    _checkChunkSize(chunkSize);
    final secretStream = sodium.crypto.secretStream;
    _checkLayout(secretStream);
    final frameSize = chunkSize + tagBytes;

    // Frames (header, then ciphertext chunks) go into a synchronous
    // controller so the pull transformer decrypts each one before `add`
    // returns and the plaintext lands in `ready` immediately.
    final frames = StreamController<SecretStreamCipherMessage>(sync: true);
    final ready = <Uint8List>[];
    final done = Completer<void>();
    Object? failure;
    var finalSeen = false;
    final subscription = secretStream
        .pullEx(cipherStream: frames.stream, key: fileKey)
        .listen(
          (message) {
            ready.add(message.message);
            if (message.tag == SecretStreamMessageTag.finalPush) {
              finalSeen = true;
            }
          },
          onError: (Object error) => failure ??= error,
          onDone: done.complete,
          cancelOnError: false,
        );

    void raiseFailure() {
      final error = failure;
      if (error == null) return;
      failure = null;
      throw switch (error) {
        CryptoFailure() => error,
        StreamClosedEarlyException() => const CryptoFailure(
          'encrypted stream ended before its final chunk',
        ),
        _ => const CryptoFailure('stream decryption failed'),
      };
    }

    Iterable<Uint8List> drain() {
      final out = List<Uint8List>.of(ready);
      ready.clear();
      return out;
    }

    var frame = Uint8List(headerBytes);
    var filled = 0;
    var headerDone = false;
    try {
      await for (final bytes in cipher) {
        var offset = 0;
        while (offset < bytes.length) {
          if (finalSeen) {
            throw const CryptoFailure('data after the final chunk');
          }
          final take = min(frame.length - filled, bytes.length - offset);
          frame.setRange(filled, filled + take, bytes, offset);
          filled += take;
          offset += take;
          if (filled == frame.length) {
            frames.add(SecretStreamCipherMessage(frame));
            raiseFailure();
            headerDone = true;
            frame = Uint8List(frameSize);
            filled = 0;
          }
        }
        for (final plain in drain()) {
          yield plain;
        }
      }

      if (!headerDone) {
        throw const CryptoFailure('encrypted stream has no complete header');
      }
      if (filled > 0) {
        if (finalSeen) {
          throw const CryptoFailure('data after the final chunk');
        }
        if (filled < tagBytes) {
          throw const CryptoFailure('encrypted stream ends in a partial chunk');
        }
        frames.add(
          SecretStreamCipherMessage(Uint8List.sublistView(frame, 0, filled)),
        );
        raiseFailure();
      }
      await frames.close();
      await done.future;
      raiseFailure();
      if (!finalSeen) {
        throw const CryptoFailure(
          'encrypted stream ended before its final chunk',
        );
      }
      for (final plain in drain()) {
        yield plain;
      }
    } finally {
      await subscription.cancel();
      if (!frames.isClosed) {
        await frames.close();
      }
    }
  }

  /// Exact ciphertext length for a plaintext of [plainSize] bytes.
  static int encryptedSize(int plainSize, {int chunkSize = defaultChunkSize}) {
    if (plainSize < 0) {
      throw ArgumentError.value(plainSize, 'plainSize', 'must not be negative');
    }
    _checkChunkSize(chunkSize);
    final chunks = plainSize == 0
        ? 1
        : (plainSize + chunkSize - 1) ~/ chunkSize;
    return headerBytes + plainSize + chunks * tagBytes;
  }

  /// Re-chunks [plain] into [chunkSize] pieces. A full buffer is only emitted
  /// as MESSAGE once at least one more byte has arrived, so the last piece,
  /// possibly empty, is the one tagged FINAL.
  static Stream<SecretStreamPlainMessage> _plainChunks(
    Stream<List<int>> plain,
    int chunkSize,
  ) async* {
    var buffer = Uint8List(chunkSize);
    var filled = 0;
    await for (final bytes in plain) {
      var offset = 0;
      while (offset < bytes.length) {
        if (filled == chunkSize) {
          yield SecretStreamPlainMessage(buffer);
          buffer = Uint8List(chunkSize);
          filled = 0;
        }
        final take = min(chunkSize - filled, bytes.length - offset);
        buffer.setRange(filled, filled + take, bytes, offset);
        filled += take;
        offset += take;
      }
    }
    yield SecretStreamPlainMessage(
      filled == chunkSize ? buffer : Uint8List.sublistView(buffer, 0, filled),
      tag: SecretStreamMessageTag.finalPush,
    );
  }

  static void _checkChunkSize(int chunkSize) {
    if (chunkSize < 1) {
      throw ArgumentError.value(chunkSize, 'chunkSize', 'must be at least 1');
    }
  }

  /// The constants of the format are fixed by the wire layout; a libsodium
  /// build that disagrees with them cannot read or write Noxbox files.
  static void _checkLayout(SecretStream secretStream) {
    if (secretStream.headerBytes != headerBytes ||
        secretStream.aBytes != tagBytes) {
      throw const CryptoFailure('secretstream layout mismatch');
    }
  }
}
