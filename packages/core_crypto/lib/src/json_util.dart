import 'dart:convert';
import 'dart:typed_data';

import 'errors.dart';

/// Reads a required field of type [T] from a decoded JSON object and reports
/// a missing or mistyped value as a [CryptoFailure].
T readField<T>(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is T) return value;
  throw CryptoFailure('field "$key" is missing or has the wrong type');
}

/// Reads a required nested JSON object.
Map<String, dynamic> readObject(Map<String, dynamic> json, String key) =>
    readField<Map<String, dynamic>>(json, key);

/// Reads a required base64 field into bytes. Missing padding and the
/// URL-safe alphabet are accepted; any other deviation is a [CryptoFailure].
Uint8List readBase64(Map<String, dynamic> json, String key) {
  final text = readField<String>(json, key);
  try {
    return base64Decode(base64.normalize(text));
  } on FormatException {
    throw CryptoFailure('field "$key" is not valid base64');
  }
}
