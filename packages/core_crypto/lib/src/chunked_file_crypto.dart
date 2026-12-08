import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:sodium/sodium.dart';

import 'constants.dart';
import 'errors.dart';

/// The plaintext header that leads every chunked (`kFileEncVersionChunked`)
/// file object.
///
/// Layout, 24 bytes: magic `OBF2` | version u8 = 2 | chunkSizeLog2 u8 |
/// flags u8 (bit 0 = padded) | reserved u8 = 0 | noncePrefix 16 bytes.
/// The header is not encrypted, but every chunk carries it as additional
/// data, so a modified header fails authentication at the first chunk.
class ChunkedHeader {
  ChunkedHeader({
    required this.chunkSizeLog2,
    required this.padded,
    required this.noncePrefix,
  }) {
    checkChunkSizeLog2(chunkSizeLog2);
    if (noncePrefix.length != noncePrefixBytes) {
      throw ArgumentError.value(
        noncePrefix.length,
        'noncePrefix',
        'must be $noncePrefixBytes bytes',
      );
    }
  }

  /// Decodes [bytes], which must be exactly [length] bytes.
  ///
  /// Throws [CryptoFailure] on a wrong magic or version, an unknown flag, a
  /// non-zero reserved byte or a chunk size outside the supported range.
  factory ChunkedHeader.parse(Uint8List bytes) {
    if (bytes.length != length) {
      throw const CryptoFailure('chunked file header has the wrong length');
    }
    for (var i = 0; i < magic.length; i++) {
      if (bytes[i] != magic[i]) {
        throw const CryptoFailure('not a chunked file');
      }
    }
    if (bytes[4] != kFileEncVersionChunked) {
      throw const CryptoFailure('unsupported chunked file version');
    }
    final log2 = bytes[5];
    if (log2 < minChunkSizeLog2 || log2 > maxChunkSizeLog2) {
      throw const CryptoFailure('chunked file has an unsupported chunk size');
    }
    final flags = bytes[6];
    if (flags & ~_flagPadded != 0 || bytes[7] != 0) {
      throw const CryptoFailure('chunked file header has unknown flags');
    }
    return ChunkedHeader(
      chunkSizeLog2: log2,
      padded: flags & _flagPadded != 0,
      noncePrefix: Uint8List.fromList(Uint8List.sublistView(bytes, 8, length)),
    );
  }

  /// Encoded size in bytes.
  static const length = 24;

  /// ASCII `OBF2`.
  static const magic = [0x4f, 0x42, 0x46, 0x32];

  static const noncePrefixBytes = 16;

  /// Smallest chunk the format accepts: 16 bytes.
  static const minChunkSizeLog2 = 4;

  /// Largest chunk the format accepts: 16 MiB. The header is read before
  /// anything is authenticated, so the bound keeps a forged header from
  /// making a reader allocate a gigabyte for its frame buffer.
  static const maxChunkSizeLog2 = 24;

  static const _flagPadded = 1;

  final int chunkSizeLog2;
  final bool padded;
  final Uint8List noncePrefix;

  /// Plaintext bytes in every non-final chunk.
  int get chunkSize => 1 << chunkSizeLog2;

  Uint8List encode() {
    final out = Uint8List(length);
    out.setRange(0, magic.length, magic);
    out[4] = kFileEncVersionChunked;
    out[5] = chunkSizeLog2;
    out[6] = padded ? _flagPadded : 0;
    out[7] = 0;
    out.setRange(8, length, noncePrefix);
    return out;
  }

  /// Throws [ArgumentError] unless [chunkSize] is a power of two inside the
  /// supported range.
  static int log2For(int chunkSize) {
    if (chunkSize > 0 && chunkSize & (chunkSize - 1) == 0) {
      final log2 = chunkSize.bitLength - 1;
      if (log2 >= minChunkSizeLog2 && log2 <= maxChunkSizeLog2) return log2;
    }
    throw ArgumentError.value(
      chunkSize,
      'chunkSize',
      'must be a power of two between 2^$minChunkSizeLog2 and '
          '2^$maxChunkSizeLog2',
    );
  }

  static void checkChunkSizeLog2(int log2) {
    if (log2 < minChunkSizeLog2 || log2 > maxChunkSizeLog2) {
      throw ArgumentError.value(
        log2,
        'chunkSizeLog2',
        'must be between $minChunkSizeLog2 and $maxChunkSizeLog2',
      );
    }
  }
}

/// File encryption as independent AEAD chunks (`kFileEncVersionChunked`),
/// readable at any chunk without the ones before it.
///
/// Wire format: `[ChunkedHeader][chunk]*`. Chunk `i` is
/// `crypto_aead_xchacha20poly1305_ietf` of its plaintext with the file key,
/// nonce `noncePrefix || i u32 LE || chunkFlags u32 LE` and additional data
/// `header || i u32 LE || chunkFlags u32 LE`. `chunkFlags` bit 0 marks the
/// final chunk. Binding the index and the flag into nonce and additional data
/// means a missing, reordered or duplicated chunk, a non-final chunk passed
/// off as final, or a chunk taken from another file with the same key all
/// fail authentication.
///
/// Every non-final chunk holds exactly `chunkSize` plaintext bytes. The final
/// chunk holds the remaining 0 to `chunkSize - 1` data bytes, then zero
/// padding, then the padding length as u32 LE; an empty file is one final
/// chunk holding only that trailer. The final plaintext is between 4 and
/// `chunkSize + 3` bytes: it exceeds `chunkSize` only when the data remainder
/// leaves no room for the trailer, and no padding is added then.
///
/// With the padded flag the final chunk is padded so the whole plaintext
/// including the trailer is a multiple of [padMultiple], capped so the final
/// chunk never grows past `chunkSize`.
abstract final class ChunkedFileCrypto {
  /// Plaintext bytes per chunk unless the caller picks another power of two.
  static const defaultChunkSize = 1 << 20;

  /// Padded files have a total plaintext length (data, padding and trailer)
  /// that is a multiple of this, as far as the chunk size allows.
  static const padMultiple = 64 * 1024;

  /// `crypto_aead_xchacha20poly1305_ietf_ABYTES`: the per-chunk overhead.
  static const tagBytes = 16;

  /// Bytes of the padding-length trailer that ends the final chunk.
  static const trailerBytes = 4;

  static const _flagFinal = 1;

  /// How many bytes beyond `chunkSize` the final plaintext may reach: the
  /// trailer minus the one byte that keeps the data remainder below a full
  /// chunk.
  static const _finalOverhang = trailerBytes - 1;

  /// Encrypts [plain], re-chunking it to [chunkSize] however the incoming
  /// events are sized. The returned stream yields the header first, then one
  /// event per ciphertext chunk.
  static Stream<Uint8List> encrypt(
    Sodium sodium,
    Stream<List<int>> plain,
    SecureKey fileKey, {
    int chunkSize = defaultChunkSize,
    bool pad = true,
  }) async* {
    final header = ChunkedHeader(
      chunkSizeLog2: ChunkedHeader.log2For(chunkSize),
      padded: pad,
      noncePrefix: sodium.randombytes.buf(ChunkedHeader.noncePrefixBytes),
    );
    final headerBytes = header.encode();
    final aead = sodium.crypto.aeadXChaCha20Poly1305IETF;
    _checkLayout(aead);
    yield headerBytes;

    var buffer = Uint8List(chunkSize);
    var filled = 0;
    var index = 0;
    await for (final bytes in plain) {
      var offset = 0;
      while (offset < bytes.length) {
        final take = min(chunkSize - filled, bytes.length - offset);
        buffer.setRange(filled, filled + take, bytes, offset);
        filled += take;
        offset += take;
        if (filled == chunkSize) {
          yield _seal(
            aead,
            headerBytes,
            header,
            index,
            buffer,
            fileKey,
            isFinal: false,
          );
          index++;
          buffer = Uint8List(chunkSize);
          filled = 0;
        }
      }
    }
    final padLen = _padLen(index * chunkSize + filled, chunkSize, pad);
    final finalPlain = Uint8List(filled + padLen + trailerBytes);
    finalPlain.setRange(0, filled, buffer);
    ByteData.sublistView(finalPlain)
        .setUint32(finalPlain.length - trailerBytes, padLen, Endian.little);
    yield _seal(
      aead,
      headerBytes,
      header,
      index,
      finalPlain,
      fileKey,
      isFinal: true,
    );
  }

  /// Decrypts [cipher], which may arrive in events of any size (network
  /// reads do not align with chunks). Yields one event per plaintext chunk,
  /// with the padding and trailer of the final chunk removed.
  ///
  /// Fails with [CryptoFailure] when the header is malformed, a chunk does
  /// not authenticate in its position, the stream ends without a final
  /// chunk, bytes follow the final chunk, or the trailer is out of bounds.
  static Stream<Uint8List> decrypt(
    Sodium sodium,
    Stream<List<int>> cipher,
    SecureKey fileKey,
  ) async* {
    final aead = sodium.crypto.aeadXChaCha20Poly1305IETF;
    _checkLayout(aead);

    // The buffer first collects the header, then one frame plus a lookahead.
    // A frame is non-final as soon as more bytes follow it than the longest
    // final frame could hold; the final frame is the one the stream ends on.
    var buffer = Uint8List(ChunkedHeader.length);
    var filled = 0;
    ChunkedHeader? header;
    Uint8List? headerBytes;
    var frameSize = 0;
    var maxFinalFrame = 0;
    var index = 0;

    await for (final bytes in cipher) {
      var offset = 0;
      while (offset < bytes.length) {
        final take = min(buffer.length - filled, bytes.length - offset);
        buffer.setRange(filled, filled + take, bytes, offset);
        filled += take;
        offset += take;
        if (filled < buffer.length) continue;
        if (header == null) {
          headerBytes = buffer;
          header = ChunkedHeader.parse(buffer);
          frameSize = header.chunkSize + tagBytes;
          maxFinalFrame = frameSize + _finalOverhang;
          buffer = Uint8List(maxFinalFrame + 1);
          filled = 0;
          continue;
        }
        final frame = Uint8List.sublistView(buffer, 0, frameSize);
        yield _open(
          aead,
          headerBytes!,
          header,
          index,
          frame,
          fileKey,
          isFinal: false,
        );
        index = _nextIndex(index);
        final rest = Uint8List(maxFinalFrame + 1);
        rest.setRange(0, filled - frameSize, buffer, frameSize);
        filled -= frameSize;
        buffer = rest;
      }
    }

    if (header == null) {
      throw const CryptoFailure('encrypted stream has no complete header');
    }
    if (filled < tagBytes + trailerBytes) {
      throw const CryptoFailure(
        'encrypted stream ended before its final chunk',
      );
    }
    yield _open(
      aead,
      headerBytes!,
      header,
      index,
      Uint8List.sublistView(buffer, 0, filled),
      fileKey,
      isFinal: true,
    );
  }

  /// Streams [inPath] through [encrypt] into [outPath] with constant memory.
  /// A partial output file is removed when the operation fails.
  static Future<void> encryptFile(
    Sodium sodium,
    String inPath,
    String outPath,
    SecureKey fileKey, {
    int chunkSize = defaultChunkSize,
    bool pad = true,
  }) => _writeStream(
    encrypt(
      sodium,
      File(inPath).openRead(),
      fileKey,
      chunkSize: chunkSize,
      pad: pad,
    ),
    outPath,
  );

  /// [encryptFile] from a stream, for a caller that wants a say between chunks:
  /// an error from [plain] ends it and removes the partial output.
  static Future<void> encryptStreamToFile(
    Sodium sodium,
    Stream<List<int>> plain,
    String outPath,
    SecureKey fileKey, {
    int chunkSize = defaultChunkSize,
    bool pad = true,
  }) => _writeStream(
    encrypt(sodium, plain, fileKey, chunkSize: chunkSize, pad: pad),
    outPath,
  );

  /// Exact ciphertext length for a plaintext of [plainLength] bytes.
  static int encryptedSize(
    int plainLength, {
    int chunkSize = defaultChunkSize,
    bool pad = true,
  }) {
    if (plainLength < 0) {
      throw ArgumentError.value(
        plainLength,
        'plainLength',
        'must not be negative',
      );
    }
    ChunkedHeader.log2For(chunkSize);
    final nonFinal = plainLength ~/ chunkSize;
    final finalPlain =
        plainLength -
        nonFinal * chunkSize +
        _padLen(plainLength, chunkSize, pad) +
        trailerBytes;
    return ChunkedHeader.length +
        nonFinal * (chunkSize + tagBytes) +
        finalPlain +
        tagBytes;
  }

  /// Decrypts one chunk fetched on its own, for example through a range GET
  /// starting at [chunkOffset]. [header] is the raw 24-byte header of the
  /// object. For the final chunk the padding and trailer are stripped.
  ///
  /// Throws [CryptoFailure] when the chunk does not authenticate as chunk
  /// [index] with the given [isFinal] flag, or its length or trailer is out
  /// of bounds.
  static Uint8List decryptChunk(
    Sodium sodium,
    Uint8List header,
    int index,
    Uint8List chunkCipher,
    SecureKey fileKey, {
    required bool isFinal,
  }) {
    final aead = sodium.crypto.aeadXChaCha20Poly1305IETF;
    _checkLayout(aead);
    final parsed = ChunkedHeader.parse(header);
    _checkIndex(index);
    return _open(
      aead,
      header,
      parsed,
      index,
      chunkCipher,
      fileKey,
      isFinal: isFinal,
    );
  }

  /// Byte offset of chunk [index] inside the object.
  static int chunkOffset(Uint8List header, int index) {
    final parsed = ChunkedHeader.parse(header);
    _checkIndex(index);
    return ChunkedHeader.length + index * (parsed.chunkSize + tagBytes);
  }

  /// Number of chunks in an object of [encryptedLength] bytes. The last one
  /// is the final chunk. Throws [CryptoFailure] when no valid object has
  /// that length.
  static int chunkCount(Uint8List header, int encryptedLength) {
    final parsed = ChunkedHeader.parse(header);
    final frameSize = parsed.chunkSize + tagBytes;
    const minFinalFrame = tagBytes + trailerBytes;
    final body = encryptedLength - ChunkedHeader.length;
    if (body < minFinalFrame) {
      throw const CryptoFailure('chunked file is too short');
    }
    final nonFinal = (body - minFinalFrame) ~/ frameSize;
    if (body - nonFinal * frameSize > frameSize + _finalOverhang) {
      throw const CryptoFailure('chunked file length does not fit any layout');
    }
    return nonFinal + 1;
  }

  /// The chunk holding plaintext byte [plainOffset] and the position of that
  /// byte inside the chunk's plaintext.
  static (int chunkIndex, int offsetInChunk) locate(
    Uint8List header,
    int plainOffset,
  ) {
    final parsed = ChunkedHeader.parse(header);
    if (plainOffset < 0) {
      throw ArgumentError.value(
        plainOffset,
        'plainOffset',
        'must not be negative',
      );
    }
    return (
      plainOffset >> parsed.chunkSizeLog2,
      plainOffset & (parsed.chunkSize - 1),
    );
  }

  /// Zero bytes added before the trailer so the whole plaintext is a
  /// multiple of [padMultiple], as far as the final chunk has room.
  static int _padLen(int plainLength, int chunkSize, bool pad) {
    if (!pad) return 0;
    final remainder = plainLength % chunkSize;
    final wanted =
        (padMultiple - (plainLength + trailerBytes) % padMultiple) %
        padMultiple;
    final room = max(0, chunkSize - trailerBytes - remainder);
    return min(wanted, room);
  }

  static Uint8List _seal(
    Aead aead,
    Uint8List headerBytes,
    ChunkedHeader header,
    int index,
    Uint8List plain,
    SecureKey fileKey, {
    required bool isFinal,
  }) {
    _checkIndex(index);
    try {
      return aead.encrypt(
        message: plain,
        nonce: _nonce(header, index, isFinal),
        key: fileKey,
        additionalData: _ad(headerBytes, index, isFinal),
      );
    } on SodiumException {
      throw const CryptoFailure('chunk encryption failed');
    } on ArgumentError {
      throw const CryptoFailure('chunk encryption received a malformed key');
    }
  }

  static Uint8List _open(
    Aead aead,
    Uint8List headerBytes,
    ChunkedHeader header,
    int index,
    Uint8List frame,
    SecureKey fileKey, {
    required bool isFinal,
  }) {
    final chunkSize = header.chunkSize;
    final expectedMax = isFinal ? chunkSize + _finalOverhang : chunkSize;
    final expectedMin = isFinal ? trailerBytes : chunkSize;
    final plainLength = frame.length - tagBytes;
    if (plainLength < expectedMin || plainLength > expectedMax) {
      throw const CryptoFailure('chunk has an impossible length');
    }
    final Uint8List plain;
    try {
      plain = aead.decrypt(
        cipherText: frame,
        nonce: _nonce(header, index, isFinal),
        key: fileKey,
        additionalData: _ad(headerBytes, index, isFinal),
      );
    } on SodiumException {
      throw const CryptoFailure('chunk failed authentication');
    } on ArgumentError {
      throw const CryptoFailure('chunk decryption received a malformed key');
    }
    if (!isFinal) return plain;
    final padLen = ByteData.sublistView(plain)
        .getUint32(plain.length - trailerBytes, Endian.little);
    if (padLen > plain.length - trailerBytes ||
        (!header.padded && padLen != 0)) {
      throw const CryptoFailure('final chunk has an invalid padding trailer');
    }
    return Uint8List.sublistView(
      plain,
      0,
      plain.length - trailerBytes - padLen,
    );
  }

  static Uint8List _nonce(ChunkedHeader header, int index, bool isFinal) {
    final nonce = Uint8List(ChunkedHeader.noncePrefixBytes + 8);
    nonce.setRange(0, ChunkedHeader.noncePrefixBytes, header.noncePrefix);
    _writeSuffix(nonce, ChunkedHeader.noncePrefixBytes, index, isFinal);
    return nonce;
  }

  static Uint8List _ad(Uint8List headerBytes, int index, bool isFinal) {
    final ad = Uint8List(ChunkedHeader.length + 8);
    ad.setRange(0, ChunkedHeader.length, headerBytes);
    _writeSuffix(ad, ChunkedHeader.length, index, isFinal);
    return ad;
  }

  static void _writeSuffix(Uint8List out, int at, int index, bool isFinal) {
    ByteData.sublistView(out)
      ..setUint32(at, index, Endian.little)
      ..setUint32(at + 4, isFinal ? _flagFinal : 0, Endian.little);
  }

  static int _nextIndex(int index) {
    if (index >= 0xffffffff) {
      throw const CryptoFailure('chunked file has too many chunks');
    }
    return index + 1;
  }

  static void _checkIndex(int index) {
    if (index < 0 || index > 0xffffffff) {
      throw ArgumentError.value(index, 'index', 'must fit in 32 bits');
    }
  }

  static Future<void> _writeStream(
    Stream<Uint8List> source,
    String outPath,
  ) async {
    final out = File(outPath);
    final sink = out.openWrite();
    try {
      await sink.addStream(source);
      await sink.flush();
    } catch (_) {
      await _discard(sink, out);
      rethrow;
    }
    await sink.close();
  }

  /// Closes a sink whose `addStream` failed (the file may already be closed
  /// by then) and removes the partial output.
  static Future<void> _discard(IOSink sink, File out) async {
    try {
      await sink.close();
    } on Object {
      // The failed write already closed the file.
    }
    try {
      await out.delete();
    } on FileSystemException {
      // Nothing was written, or it is already gone.
    }
  }

  /// The constants of the format are fixed by the wire layout; a libsodium
  /// build that disagrees with them cannot read or write Noxbox files.
  static void _checkLayout(Aead aead) {
    if (aead.nonceBytes != ChunkedHeader.noncePrefixBytes + 8 ||
        aead.aBytes != tagBytes) {
      throw const CryptoFailure('aead layout mismatch');
    }
  }
}
