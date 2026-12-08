/// Connection settings for one S3-compatible bucket.
///
/// [pathStyle] selects `https://endpoint/bucket/key` addressing; `false`
/// selects virtual-host addressing (`https://bucket.endpoint/key`). When the
/// constructor receives no value it defaults to path style for every host
/// except `*.amazonaws.com`, because most non-AWS providers and every local
/// MinIO are reached under a plain host name.
///
/// [supportsConditionalWrites] records what the probe learned about
/// `If-None-Match: *` on this bucket and [supportsIfMatch] the same for
/// `If-Match: <etag>`. They are separate flags because a provider can
/// enforce one header and not the other. While a flag is `true` (the
/// default) the client sends that header; once a probe has found that the
/// provider rejects or ignores it the value is stored as `false`, the client
/// sends none and the conditional request fails fast with
/// [UnsupportedCondition] so callers take their fallback path.
class S3Config {
  S3Config({
    required this.endpoint,
    required this.region,
    required this.bucket,
    required this.accessKey,
    required this.secretKey,
    bool? pathStyle,
    this.supportsConditionalWrites = true,
    this.supportsIfMatch = true,
  })  : pathStyle = pathStyle ?? defaultPathStyle(endpoint),
        assert(bucket.isNotEmpty, 'bucket must not be empty'),
        assert(endpoint.hasScheme && endpoint.host.isNotEmpty,
            'endpoint needs a scheme and a host');

  /// Whether [endpoint] may be spoken to in plain HTTP: this machine, or a
  /// host on the network it sits in, such as a NAS. Anything further away
  /// crosses networks nobody here controls, where the key bundle can be read
  /// off the line and every answer rewritten.
  static bool plainHttpAllowed(Uri endpoint) {
    final host = endpoint.host.toLowerCase();
    if (host.isEmpty) return false;
    if (host == 'localhost' || host == '::1') return true;
    if (host.contains(':')) {
      // IPv6: unique local fc00::/7 and link-local fe80::/10.
      return RegExp(r'^f[cd][0-9a-f]{2}:').hasMatch(host) ||
          RegExp(r'^fe[89ab][0-9a-f]:').hasMatch(host);
    }
    final v4 = RegExp(r'^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})$')
        .firstMatch(host);
    if (v4 != null) {
      final a = int.parse(v4.group(1)!);
      final b = int.parse(v4.group(2)!);
      return a == 127 ||
          a == 10 ||
          (a == 172 && b >= 16 && b <= 31) ||
          (a == 192 && b == 168) ||
          (a == 169 && b == 254);
    }
    // A bare name is one the local resolver knows.
    return !host.contains('.') ||
        host.endsWith('.local') ||
        host.endsWith('.lan') ||
        host.endsWith('.home.arpa') ||
        host.endsWith('.internal');
  }

  factory S3Config.fromJson(Map<String, dynamic> json) => S3Config(
        endpoint: Uri.parse(json['endpoint'] as String),
        region: json['region'] as String,
        bucket: json['bucket'] as String,
        accessKey: json['accessKey'] as String,
        secretKey: json['secretKey'] as String,
        pathStyle: json['pathStyle'] as bool?,
        supportsConditionalWrites:
            json['conditionalWrites'] as bool? ?? true,
        supportsIfMatch: json['ifMatch'] as bool? ?? true,
      );

  /// Scheme, host and optional port of the service, for example
  /// `https://s3.eu-central-1.amazonaws.com` or `http://127.0.0.1:9000`.
  /// A path component is kept as a base path (path style only).
  final Uri endpoint;
  final String region;
  final String bucket;
  final String accessKey;
  final String secretKey;
  final bool pathStyle;
  final bool supportsConditionalWrites;
  final bool supportsIfMatch;

  static bool defaultPathStyle(Uri endpoint) =>
      !endpoint.host.toLowerCase().endsWith('.amazonaws.com');

  Map<String, dynamic> toJson() => {
        'endpoint': endpoint.toString(),
        'region': region,
        'bucket': bucket,
        'accessKey': accessKey,
        'secretKey': secretKey,
        'pathStyle': pathStyle,
        'conditionalWrites': supportsConditionalWrites,
        'ifMatch': supportsIfMatch,
      };

  S3Config copyWith({
    Uri? endpoint,
    String? region,
    String? bucket,
    String? accessKey,
    String? secretKey,
    bool? pathStyle,
    bool? supportsConditionalWrites,
    bool? supportsIfMatch,
  }) =>
      S3Config(
        endpoint: endpoint ?? this.endpoint,
        region: region ?? this.region,
        bucket: bucket ?? this.bucket,
        accessKey: accessKey ?? this.accessKey,
        secretKey: secretKey ?? this.secretKey,
        pathStyle: pathStyle ?? this.pathStyle,
        supportsConditionalWrites:
            supportsConditionalWrites ?? this.supportsConditionalWrites,
        supportsIfMatch: supportsIfMatch ?? this.supportsIfMatch,
      );

  @override
  bool operator ==(Object other) =>
      other is S3Config &&
      other.endpoint == endpoint &&
      other.region == region &&
      other.bucket == bucket &&
      other.accessKey == accessKey &&
      other.secretKey == secretKey &&
      other.pathStyle == pathStyle &&
      other.supportsConditionalWrites == supportsConditionalWrites &&
      other.supportsIfMatch == supportsIfMatch;

  @override
  int get hashCode => Object.hash(endpoint, region, bucket, accessKey,
      secretKey, pathStyle, supportsConditionalWrites, supportsIfMatch);

  /// Never prints the secret key and shows only the first characters of the
  /// access key, so the value is safe in logs and crash reports.
  @override
  String toString() {
    final shownAccess = accessKey.length > 4
        ? '${accessKey.substring(0, 4)}${'*' * (accessKey.length - 4)}'
        : '*' * accessKey.length;
    return 'S3Config(endpoint: $endpoint, region: $region, bucket: $bucket, '
        'accessKey: $shownAccess, secretKey: <redacted>, pathStyle: $pathStyle, '
        'conditionalWrites: $supportsConditionalWrites, '
        'ifMatch: $supportsIfMatch)';
  }
}
