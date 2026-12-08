import 'dart:convert';

import 'package:crypto/crypto.dart';

import 's3_config.dart';
import 'sigv4.dart';

/// A request anyone holding the URL may send once, until [expires]: SigV4 with
/// the signature in the query instead of an `Authorization` header. The host is
/// the only signed header and the body is not signed (`UNSIGNED-PAYLOAD`), so a
/// sender that has nothing but a file and this URL can make the request, the
/// system's background transfers among them.
class PresignedRequest {
  const PresignedRequest({
    required this.method,
    required this.url,
    required this.expires,
  });

  final String method;
  final Uri url;
  final DateTime expires;

  @override
  String toString() => 'PresignedRequest($method, <redacted>)';
}

abstract final class S3Presigner {
  /// The longest a SigV4 query signature lasts, seven days.
  static const maxExpiry = Duration(days: 7);

  static const unsignedPayload = 'UNSIGNED-PAYLOAD';

  /// Signs [method] on [key] (or the bucket itself when null) with the raw
  /// [query] parameters, valid from [now] for [expiresIn]. [now] dates the
  /// signature and should be the bucket's clock.
  static PresignedRequest sign(
    S3Config config, {
    required String method,
    String? key,
    Map<String, String> query = const {},
    required DateTime now,
    Duration expiresIn = maxExpiry,
  }) {
    if (expiresIn <= Duration.zero || expiresIn > maxExpiry) {
      throw ArgumentError.value(expiresIn, 'expiresIn', 'between 1 s and 7 days');
    }
    final endpoint = config.endpoint;
    final scheme = endpoint.scheme;
    final defaultPort = scheme == 'https' ? 443 : 80;
    final port = endpoint.hasPort ? endpoint.port : defaultPort;
    final literalHost =
        endpoint.host.contains(':') ? '[${endpoint.host}]' : endpoint.host;
    final hostName =
        config.pathStyle ? literalHost : '${config.bucket}.$literalHost';
    final host = port == defaultPort ? hostName : '$hostName:$port';
    final basePath = endpoint.path.endsWith('/')
        ? endpoint.path.substring(0, endpoint.path.length - 1)
        : endpoint.path;
    final raw = StringBuffer(config.pathStyle ? basePath : '');
    if (config.pathStyle) raw.write('/${config.bucket}');
    if (key != null) raw.write('/$key');
    var path = SigV4.encodePath(raw.toString());
    if (path.isEmpty) path = '/';
    return signRaw(
      method: method,
      scheme: scheme,
      host: host,
      path: path,
      query: query,
      accessKey: config.accessKey,
      secretKey: config.secretKey,
      region: config.region,
      now: now,
      expiresIn: expiresIn,
    );
  }

  /// The signature itself, for an already encoded canonical [path] on [host]
  /// (with its port when it is not the scheme's own). Pure, so it can be checked
  /// against AWS's published example.
  static PresignedRequest signRaw({
    required String method,
    required String scheme,
    required String host,
    required String path,
    Map<String, String> query = const {},
    required String accessKey,
    required String secretKey,
    required String region,
    required DateTime now,
    required Duration expiresIn,
    String service = 's3',
  }) {
    final utc = now.toUtc();
    final scope = SigV4.credentialScope(utc, region, service);
    final params = <String, String>{
      ...query,
      'X-Amz-Algorithm': SigV4.algorithm,
      'X-Amz-Credential': '$accessKey/$scope',
      'X-Amz-Date': SigV4.amzDate(utc),
      'X-Amz-Expires': '${expiresIn.inSeconds}',
      'X-Amz-SignedHeaders': 'host',
    };
    final canonicalQuery = SigV4.canonicalQuery(params);
    final canonical =
        '${method.toUpperCase()}\n$path\n$canonicalQuery\nhost:$host\n\nhost\n'
        '$unsignedPayload';
    final stringToSign = '${SigV4.algorithm}\n${SigV4.amzDate(utc)}\n$scope\n'
        '${SigV4.hexSha256(utf8.encode(canonical))}';
    final signature = Hmac(sha256, SigV4.signingKey(secretKey, utc, region, service))
        .convert(utf8.encode(stringToSign))
        .toString();
    final url = Uri.parse(
      '$scheme://$host$path?$canonicalQuery&X-Amz-Signature=$signature',
    );
    return PresignedRequest(
      method: method.toUpperCase(),
      url: url,
      expires: DateTime.fromMillisecondsSinceEpoch(
        utc.millisecondsSinceEpoch + expiresIn.inMilliseconds,
        isUtc: true,
      ),
    );
  }
}
