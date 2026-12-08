import 'dart:typed_data';

import 'package:convert/convert.dart';
import 'package:sodium/sodium.dart';

/// BLAKE2b-256 (`crypto_generichash`, 32-byte output, unkeyed) of plaintext
/// content, as lowercase hex. Used for dedup inside the encrypted metadata.
abstract final class ContentHash {
  static const digestBytes = 32;

  /// Hashes [data] incrementally; memory use is independent of its length.
  static Future<String> blake2b256Hex(
    Sodium sodium,
    Stream<List<int>> data,
  ) async {
    final consumer = sodium.crypto.genericHash.createConsumer(
      outLen: digestBytes,
    );
    var closed = false;
    try {
      await for (final chunk in data) {
        consumer.add(chunk is Uint8List ? chunk : Uint8List.fromList(chunk));
      }
      closed = true;
      return hex.encode(await consumer.close());
    } finally {
      if (!closed) {
        await consumer.close();
      }
    }
  }

  static String ofBytes(Sodium sodium, Uint8List bytes) => hex.encode(
    sodium.crypto.genericHash(message: bytes, outLen: digestBytes),
  );
}
