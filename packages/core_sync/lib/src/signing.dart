import 'dart:convert';
import 'dart:typed_data';

/// This process may not make the device's key and none exists yet: a
/// background worker leaves that to the app in front, so two processes never
/// make two keys for one device.
class SigningUnavailable implements Exception {
  const SigningUnavailable();

  @override
  String toString() => 'SigningUnavailable';
}

/// One device's signing key, held by the app (Ed25519 through core_crypto) or
/// by `FakeSyncSigning` in tests.
abstract interface class DeviceSigner {
  /// Published in the device record.
  Uint8List get publicKey;

  Uint8List sign(Uint8List message);
}

/// Signatures the sync engine makes and checks. The engine never sees the
/// private key; [signer] hands out this device's key, made on first use.
abstract interface class SyncSigning {
  /// This device's key. Throws when the keychain cannot be read; a device
  /// that cannot sign does not push.
  Future<DeviceSigner> signer();

  bool verify(Uint8List message, Uint8List signature, Uint8List publicKey);
}

/// A JSON object with a detached signature as its last member:
/// `{...,"sig":"<base64 of 64 bytes>"}`.
///
/// The signed bytes are the object exactly as written without that member,
/// so nothing is canonicalised: a reader cuts the fixed-length suffix off,
/// closes the brace again and has the signed bytes. The result is still one
/// JSON object, so a build that knows nothing of signatures reads the fields
/// as before and ignores `sig`. A reader that checks signatures parses only
/// the signed bytes, so what it acts on is exactly what was signed.
///
/// The message is `noxbox-sig-1`, a newline, the object's bucket key, a
/// newline, then the signed bytes, so a signed object cannot be passed off
/// under another key: a batch as another seq or another device's, a record as
/// another device's.
abstract final class SignedJson {
  static const _prefix = ',"sig":"';
  static const _sigChars = 88;
  static const _suffixLength = _prefix.length + _sigChars + 2;

  static Uint8List message(String key, Uint8List body) {
    final head = utf8.encode('noxbox-sig-1\n$key\n');
    return Uint8List(head.length + body.length)
      ..setAll(0, head)
      ..setAll(head.length, body);
  }

  /// [body] (UTF-8 of a JSON object with at least one member and no `sig`)
  /// with [signature] appended as its last member.
  static Uint8List attach(Uint8List body, Uint8List signature) {
    if (body.length < 3 || body.last != 0x7d) {
      throw ArgumentError.value(body.length, 'body', 'not a JSON object');
    }
    final tail = utf8.encode('$_prefix${base64Encode(signature)}"}');
    if (tail.length != _suffixLength) {
      throw ArgumentError.value(signature.length, 'signature', 'not 64 bytes');
    }
    return Uint8List(body.length - 1 + tail.length)
      ..setAll(0, body.sublist(0, body.length - 1))
      ..setAll(body.length - 1, tail);
  }

  /// Encodes [json], signs it for [key] and attaches the signature.
  static Uint8List sign(
    Map<String, dynamic> json,
    String key,
    DeviceSigner signer,
  ) {
    final body = Uint8List.fromList(utf8.encode(jsonEncode(json)));
    return attach(body, signer.sign(message(key, body)));
  }

  /// The signed bytes and the signature of [plain], or null when it carries
  /// no signature in this form.
  static ({Uint8List body, Uint8List signature})? split(Uint8List plain) {
    if (plain.length < _suffixLength + 2) return null;
    final start = plain.length - _suffixLength;
    final tail = plain.sublist(start);
    if (tail[tail.length - 1] != 0x7d || tail[tail.length - 2] != 0x22) {
      return null;
    }
    for (var i = 0; i < _prefix.length; i++) {
      if (tail[i] != _prefix.codeUnitAt(i)) return null;
    }
    final Uint8List signature;
    try {
      signature = base64Decode(
        ascii.decode(tail.sublist(_prefix.length, _prefix.length + _sigChars)),
      );
    } on FormatException {
      return null;
    }
    if (signature.length != 64) return null;
    final body = Uint8List(start + 1)
      ..setAll(0, plain.sublist(0, start))
      ..[start] = 0x7d;
    return (body: body, signature: signature);
  }

  /// The object in [bytes], or a [FormatException].
  static Map<String, dynamic> decode(Uint8List bytes) {
    final json = jsonDecode(utf8.decode(bytes));
    if (json is! Map) throw const FormatException('not a JSON object');
    return Map<String, dynamic>.from(json);
  }
}
