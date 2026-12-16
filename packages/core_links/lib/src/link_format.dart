import 'dart:convert';
import 'dart:typed_data';

import 'package:core_crypto/core_crypto.dart' show CryptoFailure, Wrapped;
import 'package:crypto/crypto.dart' as hash;

/// Version of the viewer page. Raise it whenever `assets/link_viewer/viewer.html`
/// or `viewer-sw.js` changes: it decides when a bucket gets the page again. The
/// page lives at [kLinkPageKey] and its service worker at [kLinkWorkerKey], and
/// every `links/viewer-<v>.html` up to this version gets the same page, so a URL
/// made by an older build opens the new page.
const int kLinkViewerVersion = 18;

/// The last version whose links carry it in their URL, `links/viewer-<v>.html`.
/// Links made from version 7 on point at [kLinkPageKey].
const int kLinkLastNumberedPage = 6;

const int kLinkManifestVersion = 1;
const int kLinkLockVersion = 1;
const int kLinkConfigVersion = 1;

/// From this size on an object cannot be copied by one `CopyObject`. It needs
/// `UploadPartCopy`, which a provider may not have.
const int kLinkPartCopySize = 5 * 1024 * 1024 * 1024;

String linkPrefixOf(String linkId) => 'links/$linkId/';
String linkManifestKey(String linkId) => 'links/$linkId/manifest';
String linkLockKey(String linkId) => 'links/$linkId/lock';

/// The page every link made from version 7 on opens, and its service worker.
const String kLinkPageKey = 'links/viewer.html';
const String kLinkWorkerKey = 'links/viewer-sw.js';

/// The name a page of [version] had, which links made then still point at.
String linkViewerKey(int version) => 'links/viewer-$version.html';

/// The page a link whose record says [viewer] opens: its numbered name up to
/// [kLinkLastNumberedPage], the one without a number after that.
String linkPageKeyOf(int viewer) =>
    viewer <= kLinkLastNumberedPage ? linkViewerKey(viewer) : kLinkPageKey;

/// What a browser is told about the page and its worker: ask each time whether
/// they changed, so nobody keeps an old page.
const String kLinkPageCacheControl = 'no-cache';

/// What every numbered page holds once [kLinkPageKey] exists: a few hundred
/// bytes that hand the visitor on to viewer.html with the fragment, which
/// carries the link's key and never leaves the browser. A new page then goes
/// out once, not once per name an older link may use.
const String kLinkPageForward =
    '<!doctype html><html lang="en"><head><meta charset="utf-8">'
    '<meta name="referrer" content="no-referrer">'
    '<meta name="robots" content="noindex">'
    '<meta name="viewport" content="width=device-width, initial-scale=1">'
    '<title>Noxbox</title>'
    '<script>location.replace("viewer.html" + location.hash)</script>'
    '</head><body><noscript>This page needs JavaScript.</noscript></body>'
    '</html>';

/// Where visitors' uploads to a link land. Outside `links/`, so nothing there is
/// ever readable without credentials.
String linkInboxPrefix(String linkId) => 'inbox/$linkId/';

/// Where a page with no credentials sends its upload form: `../` from the page,
/// which is the bucket's public base with a slash, `/bucket/` in path style and
/// `/` on a virtual host. The probe posts here too, so it tries what pages do.
Uri linkUploadUrl(String base) =>
    Uri.parse(base.endsWith('/') ? base : '$base/');

/// The largest upload one form takes, the object as sealed.
const int kLinkAddMaxBytes = 1024 * 1024 * 1024;

/// How long a signed upload form lasts, unless the link ends sooner.
const Duration kLinkAddPolicyLife = Duration(days: 3);

/// A pass signs a new form once less than this is left of the one out there.
const Duration kLinkAddRenewal = Duration(hours: 36);

/// What of a file a link can hold a copy of, by the name of its object.
enum LinkSlot {
  thumbS('thumb_s'),
  thumbL('thumb_l'),
  original('original');

  const LinkSlot(this.objectName);

  final String objectName;
}

String linkSourceKey(String fileId, LinkSlot slot) =>
    'files/$fileId/${slot.objectName}';

String _b64Url(Uint8List bytes) => base64Url.encode(bytes).replaceAll('=', '');

Uint8List _fromB64Url(String text) =>
    base64Url.decode(base64Url.normalize(text));

/// Library setting holding what the probe found about one bucket.
String linkAccessSetting(String bucketIdentity) =>
    'linkAccess/${hash.sha256.convert(utf8.encode(bucketIdentity))}';

/// Library setting holding what last went wrong with public access to one bucket.
String linkTroubleSetting(String bucketIdentity) =>
    'linkTrouble/${hash.sha256.convert(utf8.encode(bucketIdentity))}';

final RegExp _linkIdShape = RegExp(r'^[0-9a-f]{32}$');

/// True for the shape every link id and object name in a link has.
bool isLinkName(String text) => _linkIdShape.hasMatch(text);

/// What the part after `#` holds. Without a password it is `<id>.<linkKey>`. With
/// one it is `<id>.p.<salt>`: the key stays out of the URL, and the salt being
/// there means whoever holds `lock` alone has nothing to guess against.
class LinkFragment {
  const LinkFragment._(this.linkId, this.linkKey, this.salt);

  factory LinkFragment.open(String linkId, Uint8List linkKey) =>
      LinkFragment._(linkId, linkKey, null);

  factory LinkFragment.locked(String linkId, Uint8List salt) =>
      LinkFragment._(linkId, null, salt);

  /// Throws [FormatException] on anything else.
  factory LinkFragment.parse(String fragment) {
    final parts = fragment.split('.');
    if (parts.isEmpty || !isLinkName(parts.first)) {
      throw const FormatException('link id');
    }
    if (parts.length == 2) {
      final key = _fromB64Url(parts[1]);
      if (key.length != 32) throw const FormatException('link key');
      return LinkFragment.open(parts.first, key);
    }
    if (parts.length == 3 && parts[1] == 'p') {
      final salt = _fromB64Url(parts[2]);
      if (salt.length != 16) throw const FormatException('link salt');
      return LinkFragment.locked(parts.first, salt);
    }
    throw const FormatException('link fragment');
  }

  final String linkId;
  final Uint8List? linkKey;
  final Uint8List? salt;

  String encode() => linkKey != null
      ? '$linkId.${_b64Url(linkKey!)}'
      : '$linkId.p.${_b64Url(salt!)}';
}

/// Whether people with the link may add photos, and the X25519 key pair of this
/// link alone that their uploads are sealed to. Lives in the sealed record, so
/// [secretKey] reaches the library's devices and nobody else. Keys as unpadded
/// base64url, the form the page reads.
class LinkAdd {
  const LinkAdd({
    required this.on,
    required this.publicKey,
    required this.secretKey,
    this.maxBytes = kLinkAddMaxBytes,
    this.auto = false,
  });

  /// Null for anything that is not a whole key pair.
  static LinkAdd? fromJson(Object? j) {
    if (j is! Map) return null;
    final pk = j['pk'];
    final sk = j['sk'];
    final max = j['maxBytes'];
    if (pk is! String || sk is! String) return null;
    try {
      final publicKey = _fromB64Url(pk);
      final secretKey = _fromB64Url(sk);
      if (publicKey.length != 32 || secretKey.length != 32) return null;
      return LinkAdd(
        on: j['on'] == true,
        publicKey: publicKey,
        secretKey: secretKey,
        maxBytes: max is int && max > 0 ? max : kLinkAddMaxBytes,
        auto: j['auto'] == true,
      );
    } on FormatException {
      return null;
    }
  }

  final bool on;
  final Uint8List publicKey;
  final Uint8List secretKey;
  final int maxBytes;

  /// Add without asking: what arrives goes into the album at the next
  /// collection. Counts only on a link with a password, see
  /// [LinkConfig.addsWithoutAsking]; an older build ignores it and asks.
  final bool auto;

  String get publicKeyText => _b64Url(publicKey);

  LinkAdd withOn(bool on) => LinkAdd(
    on: on,
    publicKey: publicKey,
    secretKey: secretKey,
    maxBytes: maxBytes,
    auto: auto,
  );

  LinkAdd withAuto(bool auto) => LinkAdd(
    on: on,
    publicKey: publicKey,
    secretKey: secretKey,
    maxBytes: maxBytes,
    auto: auto,
  );

  Map<String, dynamic> toJson() => {
    'on': on,
    'pk': _b64Url(publicKey),
    'sk': _b64Url(secretKey),
    'maxBytes': maxBytes,
    if (auto) 'auto': true,
  };
}

/// The link's settings, one library setting per link and sealed like a saved
/// search, so every device can list it, rewrite it and withdraw it. Whether it
/// is withdrawn and how large it is live in library settings of their own: a
/// device that has not heard of a withdrawal must not be able to undo it by
/// writing this one.
class LinkConfig {
  const LinkConfig({
    required this.id,
    required this.linkKey,
    required this.nameKey,
    required this.title,
    required this.kind,
    required this.createdMs,
    required this.originals,
    required this.viewer,
    this.collectionId,
    this.subAlbums = false,
    this.fileIds = const [],
    this.expiresMs,
    this.salt,
    this.add,
    this.details = false,
    this.place = false,
    this.coords = false,
    this.unknown = const {},
  });

  factory LinkConfig.fromJson(Map<String, dynamic> j) {
    String text(String key) {
      final v = j[key];
      if (v is! String) throw FormatException('link config $key');
      return v;
    }

    int number(String key) {
      final v = j[key];
      if (v is! num) throw FormatException('link config $key');
      return v.toInt();
    }

    final v = j['v'];
    if (v is! int || v > kLinkConfigVersion) {
      throw const FormatException('link config version');
    }
    return LinkConfig(
      id: text('id'),
      linkKey: base64Decode(text('key')),
      nameKey: base64Decode(text('nameKey')),
      title: text('title'),
      kind: LinkKind.values.byName(text('kind')),
      createdMs: number('createdMs'),
      originals: j['originals'] == true,
      viewer: number('viewer'),
      collectionId: j['collectionId'] as String?,
      subAlbums: j['subAlbums'] == true,
      fileIds: [
        for (final e in (j['fileIds'] as List?) ?? const [])
          if (e is String) e,
      ],
      expiresMs: (j['expiresMs'] as num?)?.toInt(),
      salt: j['salt'] is String ? base64Decode(j['salt'] as String) : null,
      add: LinkAdd.fromJson(j['add']),
      details: j['details'] == true,
      place: j['place'] == true,
      coords: j['coords'] == true,
      unknown: Map.of(j)..removeWhere((k, _) => _known.contains(k)),
    );
  }

  static const _known = {
    'v',
    'id',
    'key',
    'nameKey',
    'title',
    'kind',
    'createdMs',
    'originals',
    'viewer',
    'collectionId',
    'subAlbums',
    'fileIds',
    'expiresMs',
    'salt',
    'add',
    'details',
    'place',
    'coords',
  };

  final String id;
  final Uint8List linkKey;

  /// Keys the object names, and stays when [linkKey] changes, so a new key does
  /// not copy anything again.
  final Uint8List nameKey;
  final String title;
  final LinkKind kind;
  final int createdMs;
  final bool originals;

  /// Which page version this link's URL points at. Stays as it was on an update
  /// of the app, or the URL people hold would change.
  final int viewer;
  final String? collectionId;
  final bool subAlbums;

  /// A selection's files. A fixed set, unlike an album's.
  final List<String> fileIds;
  final int? expiresMs;

  /// Set when a password is needed. The password itself is nowhere.
  final Uint8List? salt;

  /// Set once someone turned on adding photos, and kept when it is turned off.
  final LinkAdd? add;

  /// Show details: camera, lens, exposure and the time zone go into the
  /// manifest for the page's info panel. On for links made from version 7 on,
  /// off for those before, which never showed them.
  final bool details;

  /// Include the place, by its name alone, with [details]. Off unless asked.
  final bool place;

  /// Include the coordinates, with [details]: latitude and longitude go into
  /// the manifest, and the page writes them into the photos it saves. Off
  /// unless asked, and apart from [place], which promises a name and never the
  /// spot.
  final bool coords;
  final Map<String, dynamic> unknown;

  bool get hasPassword => salt != null;

  LinkFragment get fragment => hasPassword
      ? LinkFragment.locked(id, salt!)
      : LinkFragment.open(id, linkKey);

  Map<String, dynamic> toJson() => {
    ...unknown,
    'v': kLinkConfigVersion,
    'id': id,
    'key': base64Encode(linkKey),
    'nameKey': base64Encode(nameKey),
    'title': title,
    'kind': kind.name,
    'createdMs': createdMs,
    'originals': originals,
    'viewer': viewer,
    if (collectionId != null) 'collectionId': collectionId,
    if (subAlbums) 'subAlbums': true,
    if (fileIds.isNotEmpty) 'fileIds': fileIds,
    if (expiresMs != null) 'expiresMs': expiresMs,
    if (salt != null) 'salt': base64Encode(salt!),
    if (add != null) 'add': add!.toJson(),
    if (details) 'details': true,
    if (place) 'place': true,
    if (coords) 'coords': true,
  };

  /// Whether visitors may add photos right now, as far as the record says.
  bool get takesAdds => add?.on ?? false;

  /// Whether what visitors add goes into the album without a review. Only an
  /// album link with a password: without one, whoever the URL reached could
  /// put photos into the library.
  bool get addsWithoutAsking =>
      takesAdds &&
      add!.auto &&
      hasPassword &&
      kind == LinkKind.album &&
      collectionId != null;

  LinkConfig withAdd(LinkAdd add) => _copy(add: add);

  LinkConfig withExpiry(int? expiresMs) => _copy(expiresMs: () => expiresMs);

  LinkConfig withTitle(String title) => _copy(title: title);

  LinkConfig withOriginals(bool originals) => _copy(originals: originals);

  LinkConfig withViewer(int viewer) => _copy(viewer: viewer);

  LinkConfig withKey(Uint8List linkKey, Uint8List? salt) =>
      _copy(linkKey: linkKey, salt: () => salt);

  LinkConfig withDetails({
    required bool details,
    required bool place,
    required bool coords,
  }) => _copy(details: details, place: place, coords: coords);

  LinkConfig _copy({
    Uint8List? linkKey,
    String? title,
    bool? originals,
    int? viewer,
    int? Function()? expiresMs,
    Uint8List? Function()? salt,
    LinkAdd? add,
    bool? details,
    bool? place,
    bool? coords,
  }) => LinkConfig(
    id: id,
    linkKey: linkKey ?? this.linkKey,
    nameKey: nameKey,
    title: title ?? this.title,
    kind: kind,
    createdMs: createdMs,
    originals: originals ?? this.originals,
    viewer: viewer ?? this.viewer,
    collectionId: collectionId,
    subAlbums: subAlbums,
    fileIds: fileIds,
    expiresMs: expiresMs == null ? this.expiresMs : expiresMs(),
    salt: salt == null ? this.salt : salt(),
    add: add ?? this.add,
    details: details ?? this.details,
    place: place ?? this.place,
    coords: coords ?? this.coords,
    unknown: unknown,
  );
}

enum LinkKind { album, selection }

/// Where a link stands on this device. Never goes backwards except that a
/// `gone` written by one device may be read as `withdrawn` for a moment if
/// another was still working; then the removal simply runs once more.
enum LinkState { live, withdrawn, gone }

/// Why originals a link should hold stayed out of it.
enum LinkSkipReason {
  /// The provider has no `UploadPartCopy`, which 5 GiB or more needs.
  noPartCopy,

  /// The provider says the object is too large.
  tooLarge,

  /// The provider refused for a reason of its own, in [LinkReport.skipCode].
  refused,

  /// The original is kept only in stores the link's bucket cannot copy from.
  elsewhere,
}

/// How a link's last pass went, a library setting of its own, so every device
/// can show it. Rewritten only when something in it changes.
class LinkReport {
  const LinkReport({
    this.syncedMs,
    this.skipped = 0,
    this.skipReason,
    this.skipCode,
    this.error,
    this.errorMs,
  });

  /// Empty on a value this build cannot read: it only says how things went.
  factory LinkReport.parse(String? value) {
    if (value == null || value.isEmpty) return const LinkReport();
    try {
      final j = jsonDecode(value);
      if (j is! Map) return const LinkReport();
      final reason = j['skipReason'];
      return LinkReport(
        syncedMs: (j['syncedMs'] as num?)?.toInt(),
        skipped: (j['skipped'] as num?)?.toInt() ?? 0,
        skipReason: LinkSkipReason.values
            .where((r) => r.name == reason)
            .firstOrNull,
        skipCode: j['skipCode'] as String?,
        error: j['error'] as String?,
        errorMs: (j['errorMs'] as num?)?.toInt(),
      );
    } on FormatException {
      return const LinkReport();
    } on TypeError {
      return const LinkReport();
    }
  }

  /// When a manifest last went out with what the album holds.
  final int? syncedMs;

  /// Originals of a link with originals that stayed previews.
  final int skipped;
  final LinkSkipReason? skipReason;
  final String? skipCode;

  /// The provider's code when the last pass was refused. A network failure is
  /// not one: it says nothing about the link, and the next pass goes on.
  final String? error;
  final int? errorMs;

  String encode() => jsonEncode({
    'v': 1,
    'syncedMs': ?syncedMs,
    if (skipped > 0) 'skipped': skipped,
    'skipReason': ?skipReason?.name,
    'skipCode': ?skipCode,
    'error': ?error,
    'errorMs': ?errorMs,
  });
}

/// A link as the list shows it.
class LinkRecord {
  const LinkRecord(
    this.config,
    this.state, {
    this.count = 0,
    this.bytes = 0,
    this.report = const LinkReport(),
  });

  final LinkConfig config;
  final LinkState state;
  final int count;
  final int bytes;
  final LinkReport report;

  String get id => config.id;
}

/// Tone, crop, straighten and brightness someone made on top of a photo, as
/// the page draws them: the file's pixels run through [tone], the picture
/// turned by [angle] degrees clockwise about its centre, the largest upright
/// rectangle inside that, the part of it from [left] to [right] and [top] to
/// [bottom] (0 to 1), brighter or darker by [brightness] (-1 to 1), and quarter
/// turns last. The app's `PhotoEdit` holds the same.
class LinkEdit {
  const LinkEdit({
    this.left = 0,
    this.top = 0,
    this.right = 1,
    this.bottom = 1,
    this.angle = 0,
    this.brightness = 0,
    this.tone = LinkTone.none,
  });

  /// The manifest's `ed`, each number held to its range since a manifest is
  /// read by pages too. Null for anything that is no edit.
  static LinkEdit? fromJson(Object? value) {
    if (value is! Map) return null;
    var l = 0.0, t = 0.0, r = 1.0, b = 1.0;
    final c = value['c'];
    if (c is List && c.length == 4 && c.every((v) => v is num && v.isFinite)) {
      final cl = (c[0] as num).toDouble().clamp(0.0, 1.0);
      final ct = (c[1] as num).toDouble().clamp(0.0, 1.0);
      final cr = (c[2] as num).toDouble().clamp(0.0, 1.0);
      final cb = (c[3] as num).toDouble().clamp(0.0, 1.0);
      if (cr - cl >= 0.02 && cb - ct >= 0.02) {
        (l, t, r, b) = (cl, ct, cr, cb);
      }
    }
    final edit = LinkEdit(
      left: l,
      top: t,
      right: r,
      bottom: b,
      angle: _finite(value['a']).clamp(-45.0, 45.0),
      brightness: _finite(value['b']).clamp(-1.0, 1.0),
      tone: LinkTone.fromJson(value['t']),
    );
    return edit.isNone ? null : edit;
  }

  final double left;
  final double top;
  final double right;
  final double bottom;
  final double angle;
  final double brightness;

  /// `t`, left out without one; pages before version 10 ignore it, and its
  /// denoise and sharpen before version 11.
  final LinkTone tone;

  bool get isCropped => left > 0 || top > 0 || right < 1 || bottom < 1;
  bool get isNone => !isCropped && angle == 0 && brightness == 0 && tone.isNone;

  Map<String, Object> toJson() => {
    if (isCropped) 'c': [left, top, right, bottom],
    if (angle != 0) 'a': angle,
    if (brightness != 0) 'b': brightness,
    if (!tone.isNone) 't': tone.toJson(),
  };

  static double _finite(Object? v) => v is num && v.isFinite ? v.toDouble() : 0;

  @override
  bool operator ==(Object other) =>
      other is LinkEdit &&
      other.left == left &&
      other.top == top &&
      other.right == right &&
      other.bottom == bottom &&
      other.angle == angle &&
      other.brightness == brightness &&
      other.tone == tone;

  @override
  int get hashCode =>
      Object.hash(left, top, right, bottom, angle, brightness, tone);
}

/// Tone and colour on top of a photo, the app's `PhotoTone` under short keys:
/// `ex` exposure, `bk` blacks, `wh` whites, `ct` contrast, `hi` highlights,
/// `sh` shadows, `wa` warmth, `ti` tint, `sa` saturation, `vb` vibrance, `cl`
/// clarity and `sk` sky, each from -1 to 1; `fl` the light on faces, `dn`
/// denoise and `sp` sharpen from 0 to 1; all left out at 0. `fb` holds the
/// faces' boxes, `[x, y, w, h]` shares of the picture, only with `fl`. The
/// page runs the app's `applyToneAndDetail` steps, ported, over the decoded
/// picture.
class LinkTone {
  const LinkTone({
    this.exposure = 0,
    this.blacks = 0,
    this.whites = 0,
    this.contrast = 0,
    this.highlights = 0,
    this.shadows = 0,
    this.warmth = 0,
    this.tint = 0,
    this.saturation = 0,
    this.vibrance = 0,
    this.clarity = 0,
    this.sky = 0,
    this.faceLight = 0,
    this.faces = const [],
    this.denoise = 0,
    this.sharpen = 0,
  });

  static const LinkTone none = LinkTone();

  /// The most face boxes a tone keeps, as the app's `PhotoTone`.
  static const int mostFaces = 8;

  /// The edit's `t`, each number held to its range. None for anything else.
  static LinkTone fromJson(Object? value) {
    if (value is! Map) return none;
    double f(String key, [double lo = -1]) =>
        LinkEdit._finite(value[key]).clamp(lo, 1.0);
    return LinkTone(
      exposure: f('ex'),
      blacks: f('bk'),
      whites: f('wh'),
      contrast: f('ct'),
      highlights: f('hi'),
      shadows: f('sh'),
      warmth: f('wa'),
      tint: f('ti'),
      saturation: f('sa'),
      vibrance: f('vb'),
      clarity: f('cl'),
      sky: f('sk'),
      faceLight: f('fl', 0),
      faces: _faces(value['fb']),
      denoise: f('dn', 0),
      sharpen: f('sp', 0),
    );
  }

  /// Boxes of four finite numbers inside the picture, of some size, at most
  /// [mostFaces] of them.
  static List<List<double>> _faces(Object? value) {
    if (value is! List) return const [];
    final out = <List<double>>[];
    for (final v in value) {
      if (v is! List || v.length != 4) continue;
      if (!v.every((n) => n is num && n.isFinite)) continue;
      final [x, y, w, h] = [for (final n in v) (n as num).toDouble()];
      if (!(w > 0 && h > 0) ||
          x < 0 ||
          y < 0 ||
          x + w > 1.001 ||
          y + h > 1.001) {
        continue;
      }
      out.add(List.unmodifiable([x, y, w, h]));
      if (out.length == mostFaces) break;
    }
    return List.unmodifiable(out);
  }

  final double exposure;
  final double blacks;
  final double whites;
  final double contrast;
  final double highlights;
  final double shadows;
  final double warmth;
  final double tint;
  final double saturation;
  final double vibrance;
  final double clarity;
  final double sky;
  final double faceLight;
  final List<List<double>> faces;
  final double denoise;
  final double sharpen;

  bool get isNone =>
      exposure == 0 &&
      blacks == 0 &&
      whites == 0 &&
      contrast == 0 &&
      highlights == 0 &&
      shadows == 0 &&
      warmth == 0 &&
      tint == 0 &&
      saturation == 0 &&
      vibrance == 0 &&
      clarity == 0 &&
      sky == 0 &&
      (faceLight == 0 || faces.isEmpty) &&
      denoise == 0 &&
      sharpen == 0;

  Map<String, Object> toJson() => {
    if (exposure != 0) 'ex': exposure,
    if (blacks != 0) 'bk': blacks,
    if (whites != 0) 'wh': whites,
    if (contrast != 0) 'ct': contrast,
    if (highlights != 0) 'hi': highlights,
    if (shadows != 0) 'sh': shadows,
    if (warmth != 0) 'wa': warmth,
    if (tint != 0) 'ti': tint,
    if (saturation != 0) 'sa': saturation,
    if (vibrance != 0) 'vb': vibrance,
    if (clarity != 0) 'cl': clarity,
    if (sky != 0) 'sk': sky,
    if (faceLight != 0 && faces.isNotEmpty) ...{'fl': faceLight, 'fb': faces},
    if (denoise != 0) 'dn': denoise,
    if (sharpen != 0) 'sp': sharpen,
  };

  @override
  bool operator ==(Object other) =>
      other is LinkTone &&
      other.exposure == exposure &&
      other.blacks == blacks &&
      other.whites == whites &&
      other.contrast == contrast &&
      other.highlights == highlights &&
      other.shadows == shadows &&
      other.warmth == warmth &&
      other.tint == tint &&
      other.saturation == saturation &&
      other.vibrance == vibrance &&
      other.clarity == clarity &&
      other.sky == sky &&
      other.faceLight == faceLight &&
      _sameBoxes(other.faces, faces) &&
      other.denoise == denoise &&
      other.sharpen == sharpen;

  static bool _sameBoxes(List<List<double>> a, List<List<double>> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      for (var k = 0; k < 4; k++) {
        if (a[i][k] != b[i][k]) return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    exposure,
    blacks,
    whites,
    contrast,
    highlights,
    shadows,
    warmth,
    tint,
    saturation,
    vibrance,
    clarity,
    sky,
    faceLight,
    Object.hashAll([for (final f in faces) ...f]),
    denoise,
    sharpen,
  );
}

/// How many upload ids one file keeps, for the same photo sent by several.
const int kLinkUploadIdsKept = 20;

/// The upload ids in [value]: a list of 32 hex characters each, at most
/// [kLinkUploadIdsKept], or one such string. Anything else is none.
List<String> linkUploadIds(Object? value) {
  final raw = value is List ? value : [value];
  final out = <String>[];
  for (final v in raw) {
    if (v is String && isLinkName(v) && !out.contains(v)) out.add(v);
    if (out.length == kLinkUploadIdsKept) break;
  }
  return out;
}

/// What a photo's metadata says about how it was taken, for the page's info
/// panel: the manifest item's `md`, `{v: 1, tz, make, model, lens, f, exp, iso,
/// mm, place}`, each only when known. Version 1; a page or build that meets
/// another version leaves the block out. No coordinates: the place is a name.
class LinkDetails {
  const LinkDetails({
    this.tzOffsetMin,
    this.cameraMake,
    this.cameraModel,
    this.lensModel,
    this.fNumber,
    this.exposureSeconds,
    this.iso,
    this.focalMm,
    this.place,
    this.lat,
    this.lon,
  });

  static const int version = 1;

  /// Null for anything that is not a version 1 block, or holds nothing. Every
  /// field is held to its type and a range, since pages read it too.
  static LinkDetails? fromJson(Object? j) {
    if (j is! Map || j['v'] != version) return null;
    String? text(String key) {
      final v = j[key];
      if (v is! String) return null;
      final t = v.trim();
      if (t.isEmpty) return null;
      return t.length > 100 ? t.substring(0, 100) : t;
    }

    double? number(String key, double lo, double hi) {
      final v = j[key];
      return v is num && v.isFinite && v >= lo && v <= hi ? v.toDouble() : null;
    }

    final tz = j['tz'];
    final iso = j['iso'];
    final lat = number('lat', -90, 90);
    final lon = number('lon', -180, 180);
    final d = LinkDetails(
      tzOffsetMin: tz is int && tz.abs() <= 18 * 60 ? tz : null,
      cameraMake: text('make'),
      cameraModel: text('model'),
      lensModel: text('lens'),
      fNumber: number('f', 0.5, 64),
      exposureSeconds: number('exp', 1e-6, 3600),
      iso: iso is int && iso >= 1 && iso <= 10000000 ? iso : null,
      focalMm: number('mm', 0.5, 5000),
      place: text('place'),
      // Both or neither: half a position is no place.
      lat: lat != null && lon != null ? lat : null,
      lon: lat != null && lon != null ? lon : null,
    );
    return d.isEmpty ? null : d;
  }

  final int? tzOffsetMin;
  final String? cameraMake;
  final String? cameraModel;
  final String? lensModel;
  final double? fNumber;
  final double? exposureSeconds;
  final int? iso;
  final double? focalMm;
  final String? place;

  /// The spot, only on a link with Include the coordinates. The page writes it
  /// into the photos it saves.
  final double? lat;
  final double? lon;

  bool get isEmpty => toJson().length == 1;

  Map<String, Object> toJson() => {
    'v': version,
    'tz': ?tzOffsetMin,
    'make': ?cameraMake,
    'model': ?cameraModel,
    'lens': ?lensModel,
    'f': ?fNumber,
    'exp': ?exposureSeconds,
    'iso': ?iso,
    'mm': ?focalMm,
    'place': ?place,
    'lat': ?lat,
    'lon': ?lon,
  };
}

/// What the app knows of a file a link should hold.
class LinkFile {
  const LinkFile({
    required this.id,
    required this.kind,
    this.mime,
    this.fileName,
    this.captureMs,
    this.caption,
    this.width,
    this.height,
    this.durationMs,
    this.quarterTurns = 0,
    this.edit,
    this.sizeBytes = 0,
    this.fileEncVersion = 2,
    this.thumbSBytes = 0,
    this.thumbLBytes = 0,
    this.originalBytes = 0,
    this.originalElsewhere = false,
    this.uploadIds = const [],
    this.details,
  });

  final String id;

  /// `image`, `video` or `raw`.
  final String kind;
  final String? mime;
  final String? fileName;
  final int? captureMs;
  final String? caption;
  final int? width;
  final int? height;
  final int? durationMs;

  /// A rotation someone added on top of the file. Not one of the fields a link
  /// promises to carry on its own account, but without it a turned photo would
  /// show the wrong way up.
  final int quarterTurns;

  /// Tone, crop, straighten and brightness, for the same reason.
  final LinkEdit? edit;

  /// Bytes of the plaintext original.
  final int sizeBytes;
  final int fileEncVersion;
  final int thumbSBytes;
  final int thumbLBytes;
  final int originalBytes;

  /// The original is not in the bucket the link lives in, only in another
  /// store, so the link carries its previews alone.
  final bool originalElsewhere;

  /// The ids visitors' pages gave the uploads this file came from, when it came
  /// in through this link, so those pages can tell it was added. More than one
  /// when several sent the same photo.
  final List<String> uploadIds;

  /// What the info panel shows beyond the fields above, when the link shows
  /// details.
  final LinkDetails? details;

  LinkFile withUploadIds(List<String> uploadIds, {LinkDetails? details}) =>
      LinkFile(
        id: id,
        kind: kind,
        mime: mime,
        fileName: fileName,
        captureMs: captureMs,
        caption: caption,
        width: width,
        height: height,
        durationMs: durationMs,
        quarterTurns: quarterTurns,
        edit: edit,
        sizeBytes: sizeBytes,
        fileEncVersion: fileEncVersion,
        thumbSBytes: thumbSBytes,
        thumbLBytes: thumbLBytes,
        originalBytes: originalBytes,
        originalElsewhere: originalElsewhere,
        uploadIds: uploadIds,
        details: details ?? this.details,
      );
}

/// A heading and the files under it, in order.
class LinkSection {
  const LinkSection(this.title, this.fileIds);

  final String? title;
  final List<String> fileIds;
}

/// What a link should show right now.
class LinkContent {
  const LinkContent(this.sections, this.files);

  final List<LinkSection> sections;

  /// By file id. Holds at least every id of [sections].
  final Map<String, LinkFile> files;
}

/// One file in a manifest. Everything a recipient learns about it is here, which
/// is why no location, device, path, tag or person is.
class LinkItem {
  const LinkItem({
    required this.fileId,
    required this.kind,
    required this.wrappedKey,
    required this.fileEncVersion,
    this.thumbS,
    this.thumbL,
    this.original,
    this.mime,
    this.fileName,
    this.captureMs,
    this.caption,
    this.width,
    this.height,
    this.durationMs,
    this.quarterTurns = 0,
    this.edit,
    this.sizeBytes = 0,
    this.thumbSBytes = 0,
    this.thumbLBytes = 0,
    this.originalBytes = 0,
    this.uploadIds = const [],
    this.details,
  });

  factory LinkItem.fromJson(Map<String, dynamic> j) {
    final id = j['id'];
    final k = j['k'];
    if (id is! String || k is! Map) throw const FormatException('link item');
    String? name(String key) {
      final v = j[key];
      return v is String && isLinkName(v) ? v : null;
    }

    int? number(String key) {
      final v = j[key];
      return v is num && v.isFinite ? v.toInt() : null;
    }

    String? text(String key) => j[key] is String ? j[key] as String : null;

    final enc = number('e');
    return LinkItem(
      fileId: id,
      kind: text('kind') ?? 'image',
      wrappedKey: Wrapped.fromJson(Map<String, dynamic>.from(k)),
      fileEncVersion: enc ?? 2,
      thumbS: name('s'),
      thumbL: name('l'),
      original: name('o'),
      mime: text('mime'),
      fileName: text('fileName'),
      captureMs: number('captureMs'),
      caption: text('caption'),
      width: number('w'),
      height: number('h'),
      durationMs: number('dur'),
      quarterTurns: (number('r') ?? 0) % 4,
      edit: LinkEdit.fromJson(j['ed']),
      sizeBytes: number('size') ?? 0,
      thumbSBytes: number('sBytes') ?? 0,
      thumbLBytes: number('lBytes') ?? 0,
      originalBytes: number('oBytes') ?? 0,
      uploadIds: linkUploadIds(j['up']),
      details: LinkDetails.fromJson(j['md']),
    );
  }

  final String fileId;
  final String kind;

  /// The file key under the link key.
  final Wrapped wrappedKey;
  final int fileEncVersion;

  /// Object names under the link's prefix. Null when the link holds no copy.
  final String? thumbS;
  final String? thumbL;
  final String? original;
  final String? mime;
  final String? fileName;
  final int? captureMs;
  final String? caption;
  final int? width;
  final int? height;
  final int? durationMs;
  final int quarterTurns;
  final LinkEdit? edit;
  final int sizeBytes;
  final int thumbSBytes;
  final int thumbLBytes;
  final int originalBytes;

  /// `up`: the upload ids of the visitors' files this one is, when it came in
  /// through this link, each 32 hex characters, at most [kLinkUploadIdsKept].
  /// Left out when there are none; old pages ignore it.
  final List<String> uploadIds;

  /// `md`, the info panel's block, see [LinkDetails].
  final LinkDetails? details;

  Iterable<String> get objectNames => [?thumbS, ?thumbL, ?original];

  LinkItem withWrappedKey(Wrapped key) => LinkItem(
    fileId: fileId,
    kind: kind,
    wrappedKey: key,
    fileEncVersion: fileEncVersion,
    thumbS: thumbS,
    thumbL: thumbL,
    original: original,
    mime: mime,
    fileName: fileName,
    captureMs: captureMs,
    caption: caption,
    width: width,
    height: height,
    durationMs: durationMs,
    quarterTurns: quarterTurns,
    edit: edit,
    sizeBytes: sizeBytes,
    thumbSBytes: thumbSBytes,
    thumbLBytes: thumbLBytes,
    originalBytes: originalBytes,
    uploadIds: uploadIds,
    details: details,
  );

  int get storedBytes =>
      (thumbS == null ? 0 : thumbSBytes) +
      (thumbL == null ? 0 : thumbLBytes) +
      (original == null ? 0 : originalBytes);

  Map<String, dynamic> toJson() => {
    'id': fileId,
    'kind': kind,
    'k': wrappedKey.toJson(),
    'e': fileEncVersion,
    's': ?thumbS,
    'l': ?thumbL,
    'o': ?original,
    'mime': ?mime,
    'fileName': ?fileName,
    'captureMs': ?captureMs,
    'caption': ?caption,
    'w': ?width,
    'h': ?height,
    'dur': ?durationMs,
    if (quarterTurns != 0) 'r': quarterTurns,
    if (edit case final e? when !e.isNone) 'ed': e.toJson(),
    'size': sizeBytes,
    'sBytes': thumbSBytes,
    'lBytes': thumbLBytes,
    if (original != null) 'oBytes': originalBytes,
    if (uploadIds.isNotEmpty) 'up': uploadIds,
    'md': ?details?.toJson(),
  };
}

/// The document at `links/<id>/manifest`, sealed under the link key.
class LinkManifest {
  const LinkManifest({
    required this.title,
    required this.createdMs,
    required this.originals,
    required this.sections,
    required this.items,
    this.expiresMs,
    this.add,
    this.details = false,
  });

  /// Throws [FormatException] on anything this build cannot read, whatever a
  /// field holds, and [UnsupportedManifest] on a newer version. An `add` that
  /// does not read is left out, and the next pass writes a new one.
  factory LinkManifest.fromJson(Map<String, dynamic> j) {
    final v = j['v'];
    if (v is! int) throw const FormatException('manifest version');
    if (v > kLinkManifestVersion) throw const UnsupportedManifest();
    try {
      return LinkManifest._parse(j);
    } on CryptoFailure {
      // A wrapped key without its fields.
      throw const FormatException('manifest item key');
    } on Error {
      // A field of a type nothing here expects.
      throw const FormatException('manifest field');
    }
  }

  factory LinkManifest._parse(Map<String, dynamic> j) {
    final rawItems = j['items'];
    final rawSections = j['sections'];
    if (rawItems is! List || rawSections is! List) {
      throw const FormatException('manifest lists');
    }
    final items = [
      for (final e in rawItems)
        LinkItem.fromJson(Map<String, dynamic>.from(e as Map)),
    ];
    final title = j['title'];
    return LinkManifest(
      title: title is String ? title : '',
      createdMs: (j['createdMs'] as num?)?.toInt() ?? 0,
      expiresMs: (j['expiresMs'] as num?)?.toInt(),
      originals: j['originals'] == true,
      add: ManifestAdd.fromJson(j['add']),
      details: j['details'] == true,
      items: items,
      sections: [
        for (final s in rawSections)
          if (s is Map)
            ManifestSection(
              s['title'] is String ? s['title'] as String : null,
              [
                for (final i in (s['items'] as List?) ?? const [])
                  if (i is int && i >= 0 && i < items.length) i,
              ],
            ),
      ],
    );
  }

  final String title;
  final int createdMs;
  final int? expiresMs;
  final bool originals;
  final List<ManifestSection> sections;
  final List<LinkItem> items;

  /// What a visitor needs to add photos, while the link takes them.
  final ManifestAdd? add;

  /// `details`: the page offers its info panel. Absent on old manifests and
  /// when the owner turned it off.
  final bool details;

  Map<String, dynamic> toJson() => {
    'v': kLinkManifestVersion,
    'title': title,
    'createdMs': createdMs,
    'expiresMs': ?expiresMs,
    'originals': originals,
    'sections': [for (final s in sections) s.toJson()],
    'items': [for (final i in items) i.toJson()],
    'add': ?add?.toJson(),
    if (details) 'details': true,
  };

  /// Each object once: a file in two sections has one copy.
  Set<String> get objectNames => {for (final i in items) ...i.objectNames};
}

/// The manifest's `add`: the link's public key, where uploads go and the signed
/// form that lets them, how many uploads wait for a decision and whether they
/// go in without one. Old pages ignore it, so the manifest stays version 1.
class ManifestAdd {
  const ManifestAdd({
    required this.publicKey,
    required this.prefix,
    required this.fields,
    required this.maxBytes,
    required this.untilMs,
    this.waiting = 0,
    this.auto = false,
  });

  /// Null for anything that is not a whole one. A count or flag that does not
  /// read is left at nothing, since it only says how things stand.
  static ManifestAdd? fromJson(Object? j) {
    if (j is! Map) return null;
    final pk = j['pk'];
    final prefix = j['prefix'];
    final fields = j['fields'];
    final max = j['maxBytes'];
    final until = j['untilMs'];
    if (pk is! String ||
        prefix is! String ||
        fields is! Map ||
        max is! int ||
        until is! int) {
      return null;
    }
    final form = <String, String>{};
    for (final e in fields.entries) {
      if (e.key is! String || e.value is! String) return null;
      form[e.key as String] = e.value as String;
    }
    final waiting = j['waiting'];
    return ManifestAdd(
      publicKey: pk,
      prefix: prefix,
      fields: form,
      maxBytes: max,
      untilMs: until,
      waiting: waiting is int && waiting > 0 ? waiting : 0,
      auto: j['auto'] == true,
    );
  }

  /// Unpadded base64url.
  final String publicKey;

  /// `inbox/<linkId>/`.
  final String prefix;

  /// The POST policy's form fields, all a page sends besides `key` and the file.
  final Map<String, String> fields;
  final int maxBytes;

  /// When the policy expires.
  final int untilMs;

  /// `waiting`: uploads in the inbox that wait for the owner, as of the last
  /// collection. Written only when there are any.
  final int waiting;

  /// `auto`: what arrives joins the album without the owner looking first.
  final bool auto;

  ManifestAdd withState({required int waiting, required bool auto}) =>
      ManifestAdd(
        publicKey: publicKey,
        prefix: prefix,
        fields: fields,
        maxBytes: maxBytes,
        untilMs: untilMs,
        waiting: waiting,
        auto: auto,
      );

  Map<String, dynamic> toJson() => {
    'pk': publicKey,
    'prefix': prefix,
    'fields': fields,
    'maxBytes': maxBytes,
    'untilMs': untilMs,
    if (waiting > 0) 'waiting': waiting,
    if (auto) 'auto': true,
  };
}

/// A heading and positions in [LinkManifest.items].
class ManifestSection {
  const ManifestSection(this.title, this.items);

  final String? title;
  final List<int> items;

  Map<String, dynamic> toJson() => {'title': ?title, 'items': items};
}

/// A manifest written by a newer build. A device that meets one leaves it alone.
class UnsupportedManifest implements Exception {
  const UnsupportedManifest();
}
