import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// AWS Signature Version 4 for S3, header-based authorization.
///
/// Every function is pure: the same inputs produce the same canonical
/// request, string to sign and signature, which makes the whole chain
/// testable against the published AWS vectors.
abstract final class SigV4 {
  static const algorithm = 'AWS4-HMAC-SHA256';

  /// SHA-256 of an empty body, used for GET, HEAD and DELETE.
  static const emptyPayloadHash =
      'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855';

  static const _unreserved =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.~';
  static const _hex = '0123456789ABCDEF';

  /// Percent-encodes [value] the way SigV4 requires (RFC 3986 unreserved
  /// characters pass through, everything else becomes `%XX` of its UTF-8
  /// bytes, upper case). With [encodeSlash] false, `/` is kept.
  static String uriEncode(String value, {bool encodeSlash = true}) {
    final out = StringBuffer();
    for (final byte in utf8.encode(value)) {
      final ch = String.fromCharCode(byte);
      if (byte < 0x80 && _unreserved.contains(ch)) {
        out.write(ch);
      } else if (byte == 0x2F && !encodeSlash) {
        out.write('/');
      } else {
        out
          ..write('%')
          ..write(_hex[byte >> 4])
          ..write(_hex[byte & 0x0F]);
      }
    }
    return out.toString();
  }

  /// Canonical URI for an object key or bucket path: every segment is encoded
  /// once and `/` separators are kept. The result always starts with `/`.
  static String encodePath(String path) {
    final encoded = uriEncode(path, encodeSlash: false);
    return encoded.startsWith('/') ? encoded : '/$encoded';
  }

  /// Canonical query string: parameters encoded and sorted by encoded name,
  /// then by encoded value. An empty value still renders as `name=`.
  static String canonicalQuery(Map<String, String> query) {
    final pairs = query.entries
        .map((e) => MapEntry(uriEncode(e.key), uriEncode(e.value)))
        .toList()
      ..sort((a, b) {
        final c = a.key.compareTo(b.key);
        return c != 0 ? c : a.value.compareTo(b.value);
      });
    return pairs.map((e) => '${e.key}=${e.value}').join('&');
  }

  static String hexSha256(List<int> bytes) => sha256.convert(bytes).toString();

  /// `yyyyMMddTHHmmssZ` in UTC.
  static String amzDate(DateTime time) {
    final t = time.toUtc();
    return '${dateStamp(t)}T${_two(t.hour)}${_two(t.minute)}${_two(t.second)}Z';
  }

  /// `yyyyMMdd` in UTC.
  static String dateStamp(DateTime time) {
    final t = time.toUtc();
    return '${t.year.toString().padLeft(4, '0')}${_two(t.month)}${_two(t.day)}';
  }

  static String _two(int v) => v.toString().padLeft(2, '0');

  /// Lower-cases header names, trims values and collapses runs of spaces.
  static Map<String, String> canonicalHeaders(Map<String, String> headers) {
    final out = <String, String>{};
    for (final e in headers.entries) {
      final name = e.key.trim().toLowerCase();
      final value = e.value.trim().replaceAll(RegExp(r' +'), ' ');
      out[name] = value;
    }
    return out;
  }

  static String credentialScope(DateTime time, String region, String service) =>
      '${dateStamp(time)}/$region/$service/aws4_request';

  /// The derived signing key `kSigning` for one day, region and service.
  static Uint8List signingKey(
    String secretKey,
    DateTime time,
    String region,
    String service,
  ) {
    var key = _hmac(utf8.encode('AWS4$secretKey'), utf8.encode(dateStamp(time)));
    key = _hmac(key, utf8.encode(region));
    key = _hmac(key, utf8.encode(service));
    return _hmac(key, utf8.encode('aws4_request'));
  }

  static Uint8List _hmac(List<int> key, List<int> data) =>
      Uint8List.fromList(Hmac(sha256, key).convert(data).bytes);

  /// Signs one request and returns the headers to send: the canonicalised
  /// input headers plus `host`, `x-amz-date`, `x-amz-content-sha256` and
  /// `authorization`.
  ///
  /// [path] is the already encoded canonical URI (see [encodePath]).
  /// [query] holds the raw, unencoded parameters. [headers] holds every
  /// header that is to be signed besides the three the signer adds itself.
  static SigV4Result sign({
    required String method,
    required String host,
    required String path,
    required Map<String, String> headers,
    required String payloadHash,
    required String accessKey,
    required String secretKey,
    required String region,
    required DateTime time,
    Map<String, String> query = const {},
    String service = 's3',
  }) {
    final utc = time.toUtc();
    final allHeaders = canonicalHeaders(headers)
      ..['host'] = host
      ..['x-amz-content-sha256'] = payloadHash
      ..['x-amz-date'] = amzDate(utc);
    final names = allHeaders.keys.toList()..sort();
    final signedHeaders = names.join(';');
    final canonicalRequest = StringBuffer()
      ..writeln(method.toUpperCase())
      ..writeln(path)
      ..writeln(canonicalQuery(query));
    for (final n in names) {
      canonicalRequest.writeln('$n:${allHeaders[n]}');
    }
    canonicalRequest
      ..writeln()
      ..writeln(signedHeaders)
      ..write(payloadHash);
    final canonical = canonicalRequest.toString();
    final scope = credentialScope(utc, region, service);
    final stringToSign = '$algorithm\n${amzDate(utc)}\n$scope\n'
        '${hexSha256(utf8.encode(canonical))}';
    final signature = Hmac(sha256, signingKey(secretKey, utc, region, service))
        .convert(utf8.encode(stringToSign))
        .toString();
    allHeaders['authorization'] = '$algorithm Credential=$accessKey/$scope, '
        'SignedHeaders=$signedHeaders, Signature=$signature';
    return SigV4Result(
      headers: allHeaders,
      canonicalRequest: canonical,
      stringToSign: stringToSign,
      signature: signature,
    );
  }
}

class SigV4Result {
  const SigV4Result({
    required this.headers,
    required this.canonicalRequest,
    required this.stringToSign,
    required this.signature,
  });

  /// Headers to put on the wire, lower-case names, `authorization` included.
  final Map<String, String> headers;
  final String canonicalRequest;
  final String stringToSign;
  final String signature;
}
