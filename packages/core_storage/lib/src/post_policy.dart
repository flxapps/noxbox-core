import 'dart:convert';

import 'package:crypto/crypto.dart';

import 's3_config.dart';
import 'sigv4.dart';

/// A browser upload form, signed by whoever holds the credentials and sent by
/// someone who holds none. S3's POST Object with a SigV4 policy: the policy says
/// what the one request may do, the signature proves the bucket's owner said so.
class PostPolicy {
  const PostPolicy({required this.url, required this.fields});

  /// The bucket's base address in the style the connection uses.
  final Uri url;

  /// `policy`, `x-amz-algorithm`, `x-amz-credential`, `x-amz-date`,
  /// `x-amz-signature` and `Content-Type`, in that order. A sender adds `key`
  /// and then the file, which S3 wants last. No secret is in here: the
  /// credential field names the access key id, which identifies and does not
  /// sign.
  final Map<String, String> fields;
}

abstract final class S3PostPolicy {
  /// Signs a policy that lets one request upload an object under [keyPrefix] of
  /// 1 to [maxBytes] bytes with [contentType], until [expires]. [now] dates the
  /// signing key and should be the bucket's clock. Nothing else is allowed:
  /// every field a sender adds beyond `key` and the file makes S3 refuse it.
  static PostPolicy sign(
    S3Config config, {
    required String keyPrefix,
    required int maxBytes,
    required DateTime expires,
    required DateTime now,
    String contentType = 'application/octet-stream',
  }) {
    if (maxBytes < 1) {
      throw ArgumentError.value(maxBytes, 'maxBytes', 'must be at least 1');
    }
    final utc = now.toUtc();
    final until = DateTime.fromMillisecondsSinceEpoch(
      expires.millisecondsSinceEpoch ~/ 1000 * 1000,
      isUtc: true,
    );
    final date = SigV4.amzDate(utc);
    final credential =
        '${config.accessKey}/${SigV4.credentialScope(utc, config.region, 's3')}';
    final policy = jsonEncode({
      'expiration': expiration(until),
      'conditions': [
        {'bucket': config.bucket},
        ['starts-with', r'$key', keyPrefix],
        ['content-length-range', 1, maxBytes],
        {'Content-Type': contentType},
        {'x-amz-algorithm': SigV4.algorithm},
        {'x-amz-credential': credential},
        {'x-amz-date': date},
      ],
    });
    final encoded = base64Encode(utf8.encode(policy));
    final signature = Hmac(
      sha256,
      SigV4.signingKey(config.secretKey, utc, config.region, 's3'),
    ).convert(utf8.encode(encoded)).toString();
    return PostPolicy(
      url: baseUrl(config),
      fields: {
        'policy': encoded,
        'x-amz-algorithm': SigV4.algorithm,
        'x-amz-credential': credential,
        'x-amz-date': date,
        'x-amz-signature': signature,
        'Content-Type': contentType,
      },
    );
  }

  /// `https://endpoint/bucket` in path style, `https://bucket.endpoint/` with a
  /// virtual host, as the connection addresses the bucket.
  static Uri baseUrl(S3Config config) {
    final e = config.endpoint;
    final basePath = e.path.endsWith('/')
        ? e.path.substring(0, e.path.length - 1)
        : e.path;
    return config.pathStyle
        ? Uri(
            scheme: e.scheme,
            host: e.host,
            port: e.hasPort ? e.port : null,
            path: '$basePath/${config.bucket}',
          )
        : Uri(
            scheme: e.scheme,
            host: '${config.bucket}.${e.host}',
            port: e.hasPort ? e.port : null,
            path: '/',
          );
  }

  /// `2026-11-07T12:00:00.000Z`: the form AWS documents and MinIO parses, with
  /// the milliseconds written out.
  static String expiration(DateTime time) {
    final t = time.toUtc();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${t.year.toString().padLeft(4, '0')}-${two(t.month)}-${two(t.day)}'
        'T${two(t.hour)}:${two(t.minute)}:${two(t.second)}.000Z';
  }
}
