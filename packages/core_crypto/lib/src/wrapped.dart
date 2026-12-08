import 'dart:convert';
import 'dart:typed_data';

import 'package:meta/meta.dart';

import 'json_util.dart';

/// A key wrapped with `crypto_secretbox_easy`: random 24-byte nonce plus
/// ciphertext (key bytes followed by the 16-byte MAC).
///
/// JSON form: `{"n": base64 nonce, "c": base64 ciphertext}`.
@immutable
class Wrapped {
  const Wrapped({required this.nonce, required this.ciphertext});

  factory Wrapped.fromJson(Map<String, dynamic> json) =>
      Wrapped(nonce: readBase64(json, 'n'), ciphertext: readBase64(json, 'c'));

  final Uint8List nonce;
  final Uint8List ciphertext;

  Map<String, dynamic> toJson() => {
    'n': base64Encode(nonce),
    'c': base64Encode(ciphertext),
  };
}
