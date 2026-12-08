import 's3_config.dart';

/// A second bucket that holds a copy of the primary, as a keychain record of
/// this device. Nothing writes these records: the next unlock of its library
/// moves one into the store list and deletes it. Holds credentials, so it
/// never goes into the bundle, the op log or a log line.
class MirrorTarget {
  const MirrorTarget({
    required this.id,
    required this.libraryId,
    required this.config,
    required this.createdMs,
  });

  factory MirrorTarget.fromJson(Map<String, dynamic> json) {
    if (json['v'] != formatVersion) {
      throw const FormatException('unsupported mirror target version');
    }
    return MirrorTarget(
      id: json['id'] as String,
      libraryId: json['libraryId'] as String,
      config: S3Config.fromJson((json['s3'] as Map).cast<String, dynamic>()),
      createdMs: (json['createdMs'] as num).toInt(),
    );
  }

  static const formatVersion = 1;

  final String id;

  /// The library this target belongs to. A target of another library stays
  /// in the keychain and does nothing while this device runs a different one.
  final String libraryId;
  final S3Config config;
  final int createdMs;

  @override
  String toString() => 'MirrorTarget($id, $config)';
}

/// Lower-cased host with a leading `<bucket>.` removed, port and base path of
/// [config], so a virtual-hosted and a path-style spelling of one bucket
/// compare equal.
(String, int, String, String) _bucketIdentity(S3Config config) {
  var host = config.endpoint.host.toLowerCase();
  final bucket = config.bucket.toLowerCase();
  if (host.startsWith('$bucket.')) host = host.substring(bucket.length + 1);
  final scheme = config.endpoint.scheme;
  final port = config.endpoint.hasPort
      ? config.endpoint.port
      : (scheme == 'http' ? 80 : 443);
  var path = config.endpoint.path;
  while (path.endsWith('/')) {
    path = path.substring(0, path.length - 1);
  }
  return (host, port, path, bucket);
}

/// Whether both configurations name the same bucket, whatever the credentials.
bool sameBucket(S3Config a, S3Config b) =>
    _bucketIdentity(a) == _bucketIdentity(b);

const _providerSuffixes = [
  'your-objectstorage.com',
  'r2.cloudflarestorage.com',
  'amazonaws.com',
  'backblazeb2.com',
  'wasabisys.com',
  'scw.cloud',
  'idrivee2.com',
];

/// The part of a host that names the company running it, as far as a host can
/// say. Hosts of one provider's regions share it. An IP address is itself.
String providerOf(S3Config config) {
  final host = _bucketIdentity(config).$1;
  for (final suffix in _providerSuffixes) {
    if (host == suffix || host.endsWith('.$suffix')) return suffix;
  }
  final labels = host.split('.');
  final numeric = int.tryParse(labels.last) != null;
  if (numeric || host.contains(':') || labels.length <= 2) return host;
  return labels.sublist(labels.length - 2).join('.');
}

/// A second bucket with the same company does not survive that company.
bool sameProvider(S3Config a, S3Config b) => providerOf(a) == providerOf(b);
