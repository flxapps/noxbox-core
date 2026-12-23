import 'dropbox_object_store.dart';
import 'onedrive_object_store.dart';
import 's3_config.dart';
import 'webdav_object_store.dart';

/// What a store is. [device] is a folder of one device's own: a library that
/// starts there before it has a store anywhere else.
enum StoreKind {
  s3,
  webdav,
  dropbox,
  onedrive,
  device;

  static StoreKind? parse(Object? name) =>
      StoreKind.values.where((k) => k.name == name).firstOrNull;
}

/// What a store holds. A library store holds everything a library is made of
/// and, by default, every original; a photo store only the originals the rules
/// send there.
enum StoreRole {
  library,
  photos;

  static StoreRole? parse(Object? name) =>
      StoreRole.values.where((r) => r.name == name).firstOrNull;
}

/// One store of a library's store list, with its address and the credentials
/// to it. Lives sealed in the library and in memory, never in a log line.
///
/// A record keeps every key it does not know, so a build that edits a record a
/// newer one wrote writes them back. A record of another version, kind or role
/// than this build knows is [usable] false: it is shown and never written to.
class StoreRecord {
  StoreRecord({
    required this.id,
    required this.kindName,
    required this.name,
    required this.roleName,
    required this.config,
    required this.createdMs,
    this.v = formatVersion,
    this.leaving = false,
    Map<String, dynamic>? extra,
  }) : extra = Map.unmodifiable(extra ?? const {});

  factory StoreRecord.s3({
    required String id,
    required String name,
    required StoreRole role,
    required S3Config config,
    required int createdMs,
  }) => StoreRecord(
    id: id,
    kindName: StoreKind.s3.name,
    name: name,
    roleName: role.name,
    config: config.toJson(),
    createdMs: createdMs,
  );

  factory StoreRecord.webdav({
    required String id,
    required String name,
    required StoreRole role,
    required WebDavConfig config,
    required int createdMs,
  }) => StoreRecord(
    id: id,
    kindName: StoreKind.webdav.name,
    name: name,
    roleName: role.name,
    config: config.toJson(),
    createdMs: createdMs,
  );

  factory StoreRecord.dropbox({
    required String id,
    required String name,
    required StoreRole role,
    required DropboxConfig config,
    required int createdMs,
  }) => StoreRecord(
    id: id,
    kindName: StoreKind.dropbox.name,
    name: name,
    roleName: role.name,
    config: config.toJson(),
    createdMs: createdMs,
  );

  factory StoreRecord.onedrive({
    required String id,
    required String name,
    required StoreRole role,
    required OneDriveConfig config,
    required int createdMs,
  }) => StoreRecord(
    id: id,
    kindName: StoreKind.onedrive.name,
    name: name,
    roleName: role.name,
    config: config.toJson(),
    createdMs: createdMs,
  );

  /// Throws [FormatException] for anything that is not a record at all.
  factory StoreRecord.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('store record without an id');
    }
    final config = json['config'];
    return StoreRecord(
      v: json['v'] is int ? json['v'] as int : 0,
      id: id,
      kindName: json['kind'] is String ? json['kind'] as String : '',
      name: json['name'] is String ? json['name'] as String : '',
      roleName: json['role'] is String ? json['role'] as String : '',
      config: config is Map ? Map<String, dynamic>.from(config) : const {},
      createdMs: json['createdMs'] is int ? json['createdMs'] as int : 0,
      leaving: json['leaving'] == true,
      extra: {
        for (final e in json.entries)
          if (!_known.contains(e.key)) e.key: e.value,
      },
    );
  }

  static const formatVersion = 1;

  static const _known = {
    'v',
    'id',
    'kind',
    'name',
    'role',
    'config',
    'createdMs',
    'leaving',
  };

  final int v;
  final String id;
  final String kindName;
  final String name;
  final String roleName;

  /// Address and credentials, in the form of the kind's config class.
  final Map<String, dynamic> config;
  final int createdMs;

  /// Being removed: no rule sends anything here any more, and what only this
  /// store holds is moved away first.
  final bool leaving;
  final Map<String, dynamic> extra;

  StoreKind? get kind => StoreKind.parse(kindName);
  StoreRole? get role => StoreRole.parse(roleName);

  /// This build can read and write this store.
  bool get usable {
    if (v != formatVersion || kind == null || role == null) return false;
    try {
      switch (kind!) {
        case StoreKind.s3:
          s3;
        case StoreKind.webdav:
          webdav;
        case StoreKind.dropbox:
          dropbox;
        case StoreKind.onedrive:
          onedrive;
        case StoreKind.device:
          if (deviceFolderName(config) == null) return false;
      }
      return true;
    } on Object {
      return false;
    }
  }

  S3Config get s3 => S3Config.fromJson(config);
  WebDavConfig get webdav => WebDavConfig.fromJson(config);
  DropboxConfig get dropbox => DropboxConfig.fromJson(config);
  OneDriveConfig get onedrive => OneDriveConfig.fromJson(config);

  /// Where it is, without credentials: safe to show and to log.
  String get address {
    try {
      return switch (kind) {
        StoreKind.s3 => '${s3.bucket} on ${s3.endpoint.host}',
        StoreKind.webdav => '${webdav.baseUrl.host}${webdav.baseUrl.path}',
        StoreKind.dropbox => 'Dropbox app folder',
        StoreKind.onedrive => 'OneDrive app folder',
        StoreKind.device => 'A folder on one device',
        null => kindName,
      };
    } on Object {
      return kindName;
    }
  }

  /// The OAuth refresh token for Dropbox and OneDrive, null for the rest.
  String? get refreshToken => switch (kind) {
    StoreKind.dropbox ||
    StoreKind.onedrive => config['refreshToken'] as String?,
    _ => null,
  };

  StoreRecord copyWith({
    String? name,
    String? roleName,
    Map<String, dynamic>? config,
    bool? leaving,
    Map<String, dynamic>? extra,
  }) => StoreRecord(
    v: v,
    id: id,
    kindName: kindName,
    name: name ?? this.name,
    roleName: roleName ?? this.roleName,
    config: config ?? this.config,
    createdMs: createdMs,
    leaving: leaving ?? this.leaving,
    extra: extra ?? this.extra,
  );

  /// Key in [extra] of the largest file the provider takes, from its guide;
  /// the move job leaves larger ones where they are. Older builds keep it.
  static const maxFileBytesKey = 'maxFileBytes';

  int? get maxFileBytes => switch (extra[maxFileBytesKey]) {
    final num n when n > 0 => n.toInt(),
    _ => null,
  };

  StoreRecord withRefreshToken(String token) =>
      copyWith(config: {...config, 'refreshToken': token});

  /// Key in [extra] of when someone last signed in to the store again. Older
  /// builds keep it as an unknown key.
  static const signedInKey = 'signedInMs';

  /// [token] from a new sign-in. Unlike a token the client renewed itself, it
  /// gives the store a new client on every device, since the open one holds a
  /// token the provider refuses.
  StoreRecord withNewSignIn(String token, int atMs) => copyWith(
    config: {...config, 'refreshToken': token},
    extra: {...extra, signedInKey: atMs},
  );

  Map<String, dynamic> toJson() => {
    ...extra,
    'v': v,
    'id': id,
    'kind': kindName,
    'name': name,
    'role': roleName,
    'config': config,
    'createdMs': createdMs,
    if (leaving) 'leaving': true,
  };

  /// What tells two records of one store apart for whoever keeps a client open
  /// on it: everything but a refresh token, which the client renews itself,
  /// and the time of a new sign-in, which replaces the token from outside.
  String get connectionKey {
    final c = Map<String, dynamic>.from(config)..remove('refreshToken');
    return '$id|$kindName|${c.entries.map((e) => '${e.key}=${e.value}').join('&').hashCode}'
        '|${extra[signedInKey] ?? ''}';
  }

  /// Never prints the config, which holds the credentials.
  @override
  String toString() =>
      'StoreRecord($id, $kindName, $roleName${leaving ? ', leaving' : ''})';
}

/// Key of the folder name in a [StoreKind.device] store's config.
const String kDeviceFolderKey = 'folder';

/// The name of a [StoreKind.device] store's folder, inside the app's own
/// folder of the device that holds it; null for a config that names none or
/// names anything but a plain folder of its own.
String? deviceFolderName(Map<String, dynamic> config) {
  final name = config[kDeviceFolderKey];
  if (name is! String || !RegExp(r'^library-[0-9a-f]{32}$').hasMatch(name)) {
    return null;
  }
  return name;
}
