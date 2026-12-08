import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';

import 'object_store.dart';
import 'provider_http.dart';
import 'store_capabilities.dart';
import 'store_names.dart';
import 'tree_listing.dart';

/// Where a WebDAV store lives and how to sign in. Holds a password: it lives
/// in the platform keychain or sealed in the library, never in a log line.
///
/// [supportsIfNoneMatch] and [supportsIfMatch] are what [WebDavObjectStore.probe]
/// found on this server, null until something probed. [chunking] is whether
/// Nextcloud's chunked uploads answered.
class WebDavConfig {
  WebDavConfig({
    required Uri baseUrl,
    required this.user,
    required this.password,
    this.supportsIfNoneMatch,
    this.supportsIfMatch,
    this.chunking,
  }) : baseUrl = _withSlash(baseUrl);

  factory WebDavConfig.fromJson(Map<String, dynamic> json) => WebDavConfig(
        baseUrl: Uri.parse(json['baseUrl'] as String),
        user: json['user'] as String,
        password: json['password'] as String,
        supportsIfNoneMatch: json['ifNoneMatch'] as bool?,
        supportsIfMatch: json['ifMatch'] as bool?,
        chunking: json['chunking'] as bool?,
      );

  /// The directory that holds the store, always with a trailing slash.
  final Uri baseUrl;
  final String user;
  final String password;
  final bool? supportsIfNoneMatch;
  final bool? supportsIfMatch;
  final bool? chunking;

  static Uri _withSlash(Uri u) =>
      u.path.endsWith('/') ? u : u.replace(path: '${u.path}/');

  /// Whether [url] may carry a password: HTTPS, or plain HTTP to this machine.
  static bool isSecure(Uri url) {
    if (url.scheme == 'https') return true;
    if (url.scheme != 'http') return false;
    final host = url.host.toLowerCase();
    return host == 'localhost' || host == '127.0.0.1' || host == '::1';
  }

  Map<String, dynamic> toJson() => {
        'baseUrl': baseUrl.toString(),
        'user': user,
        'password': password,
        'ifNoneMatch': ?supportsIfNoneMatch,
        'ifMatch': ?supportsIfMatch,
        'chunking': ?chunking,
      };

  WebDavConfig copyWith({
    bool? supportsIfNoneMatch,
    bool? supportsIfMatch,
    bool? chunking,
  }) =>
      WebDavConfig(
        baseUrl: baseUrl,
        user: user,
        password: password,
        supportsIfNoneMatch: supportsIfNoneMatch ?? this.supportsIfNoneMatch,
        supportsIfMatch: supportsIfMatch ?? this.supportsIfMatch,
        chunking: chunking ?? this.chunking,
      );

  /// Never prints the password.
  @override
  String toString() => 'WebDavConfig($baseUrl, user: <set>, password: '
      '<redacted>, ifNoneMatch: $supportsIfNoneMatch, ifMatch: '
      '$supportsIfMatch, chunking: $chunking)';
}

/// What [WebDavObjectStore.probe] found.
class WebDavProbe {
  const WebDavProbe({
    required this.ok,
    required this.supportsIfNoneMatch,
    required this.supportsIfMatch,
    required this.message,
    this.failure,
    this.dav,
  });

  /// A write, a read back and a delete worked.
  final bool ok;
  final bool supportsIfNoneMatch;
  final bool supportsIfMatch;

  /// Without credentials, object keys or server text.
  final String message;

  /// What stopped the probe, when something did. Codes of its own:
  /// `BaseMissing` (the folder's parent, or the given root, does not exist),
  /// `NotWebDav` (the server answered PROPFIND as no WebDAV server does) and
  /// `MkcolFailed` (a folder could not be made).
  final StoreException? failure;

  /// Whether OPTIONS answered with a `DAV` header; null when it did not
  /// answer with 2xx.
  final bool? dav;

  @override
  String toString() => 'WebDavProbe(ok: $ok, ifNoneMatch: $supportsIfNoneMatch, '
      'ifMatch: $supportsIfMatch, dav: $dav, $message)';
}

/// [ObjectStore] on a WebDAV directory: Nextcloud, ownCloud, Apache mod_dav,
/// and any server that has PUT, GET with ranges, PROPFIND at depth 1, DELETE
/// and MKCOL.
///
/// Keys map to paths under [WebDavConfig.baseUrl] through [StoreNames].
/// Parent collections are made with MKCOL as a write needs them and
/// remembered. A listing walks PROPFIND at depth 1 folder by folder
/// ([TreeLister]), since servers refuse depth infinity.
///
/// Conditions are sent only where the server was found to evaluate them:
/// [probe] runs once before the first conditional write when the config does
/// not say. `If-Match` goes out in its strong form. Apache marks an ETag weak
/// for the second after a write and then refuses every `If-Match`, so a 412 on
/// an object whose ETag still equals the one asked for is tried again once
/// that second has passed.
///
/// Large objects go through Nextcloud's chunked upload (as multipart, numbered
/// chunks in any order) where it answers, and otherwise through one streaming
/// PUT ([putStream]).
class WebDavObjectStore
    implements ObjectStore, DescribedStore, StreamingWrites, ServerClock {
  WebDavObjectStore(
    this.config, {
    http.Client? client,
    this.timeout = const Duration(seconds: 60),
    int maxAttempts = 4,
    Random? random,
  })  : _client = client ?? http.Client(),
        _ownsClient = client == null,
        _random = random ?? Random(),
        _ifNoneMatch = config.supportsIfNoneMatch,
        _ifMatch = config.supportsIfMatch,
        _chunking = config.chunking {
    if (!WebDavConfig.isSecure(config.baseUrl)) {
      throw StoreException('WebDAV needs https', code: 'InsecureUrl');
    }
    _http = ProviderHttp(
      client: _client,
      basicAuth:
          'Basic ${base64.encode(utf8.encode('${config.user}:${config.password}'))}',
      timeout: timeout,
      maxAttempts: maxAttempts,
      random: _random,
      onSuccess: _clock.observe,
    );
    _lister = TreeLister(_children);
  }

  final WebDavConfig config;
  final Duration timeout;
  final http.Client _client;
  final bool _ownsClient;
  final Random _random;
  late final ProviderHttp _http;
  late final TreeLister _lister;
  final _clock = ServerTimeTracker();

  bool? _ifNoneMatch;
  bool? _ifMatch;
  bool? _chunking;
  Future<WebDavProbe>? _probing;

  /// Collections known to exist, as provider paths relative to the base.
  final _known = <String>{''};

  static const _octetStream = 'application/octet-stream';
  static const _chunkSize = 8 * 1024 * 1024;
  static const _streamChunkedFrom = 16 * 1024 * 1024;

  /// What was learned about the server so far, to keep with the credentials.
  WebDavConfig get learnedConfig => config.copyWith(
        supportsIfNoneMatch: _ifNoneMatch,
        supportsIfMatch: _ifMatch,
        chunking: _chunking,
      );

  void close() {
    if (_ownsClient) _client.close();
  }

  @override
  int? get serverTimeOffsetMs => _clock.offsetMs;

  @override
  StoreCapabilities get capabilities => StoreCapabilities(
        conditionalCreate: _ifNoneMatch ?? false,
        conditionalReplace: _ifMatch ?? false,
        multipartUpload: _chunking ?? (_uploadsRoot != null),
        minPartBytes: 5 * 1024 * 1024,
        streamingUpload: true,
        // Nextcloud's cleanup job removes upload folders a day old.
        multipartLifetime: const Duration(days: 1),
      );

  // ------------------------------------------------------------- addressing

  /// Provider path of [key] relative to the base.
  static String _path(String key) => StoreNames.encodeKey(key);

  /// Names only hold `a-z0-9._~=-`, which need no escaping in a URL path.
  Uri _url(String path, {bool collection = false}) {
    final base = config.baseUrl;
    final p = path.isEmpty ? '' : (collection ? '$path/' : path);
    return base.replace(path: '${base.path}$p');
  }

  String _parentOf(String path) {
    final slash = path.lastIndexOf('/');
    return slash < 0 ? '' : path.substring(0, slash);
  }

  /// Nextcloud's area for chunked uploads, when the base sits in its file
  /// tree (`.../remote.php/dav/files/<user>/...`).
  Uri? get _uploadsRoot {
    final segs = config.baseUrl.pathSegments;
    for (var i = 0; i + 3 < segs.length; i++) {
      if (segs[i] == 'remote.php' && segs[i + 1] == 'dav' &&
          segs[i + 2] == 'files') {
        final user = segs[i + 3];
        return config.baseUrl.replace(pathSegments: [
          ...segs.sublist(0, i),
          'remote.php',
          'dav',
          'uploads',
          user,
          '',
        ]);
      }
    }
    return null;
  }

  // -------------------------------------------------------------- requests

  Future<http.Response> _send(
    String method,
    Uri url, {
    Map<String, String> headers = const {},
    Uint8List? body,
    void Function(int attempt)? onAttempt,
  }) =>
      _http.send(
        ProviderRequest(method, url, headers: headers, body: body),
        onAttempt: onAttempt,
      );

  StoreException _error(int status, String? key, {String? code}) {
    final c = code ?? 'Http$status';
    if (status == 401 || status == 403) {
      return StoreAuthFailure('the server refused the credentials',
          statusCode: status, code: c);
    }
    if (status == 404 && key != null) return ObjectNotFound(key);
    if (status == 412 && key != null) return PreconditionFailed(key);
    if (status == 507) return StoreFull(key ?? '', statusCode: status, code: c);
    if (status == 423 || status == 429 || status >= 500) {
      return StoreUnavailable('the server asked to try again',
          statusCode: status, code: c, key: key);
    }
    return StoreException('request failed', statusCode: status, code: c, key: key);
  }

  static bool _ok(int s) => s >= 200 && s < 300;

  // ---------------------------------------------------------------- objects

  @override
  Future<ObjectInfo> put(
    String key,
    Uint8List bytes, {
    bool ifNoneMatch = false,
    String? ifMatch,
    String contentType = _octetStream,
    bool publicRead = false,
  }) async {
    final path = _path(key);
    if (publicRead) {
      checkPublicKey(key);
      throw StoreException('WebDAV has no public objects',
          code: 'NotImplemented', key: key);
    }
    if (ifNoneMatch || ifMatch != null) await _ensureProbed();
    if (ifNoneMatch && _ifNoneMatch != true) throw UnsupportedCondition(key);
    if (ifMatch != null && _ifMatch != true) throw UnsupportedCondition(key);
    final headers = <String, String>{
      'content-type': contentType,
      if (ifNoneMatch) 'if-none-match': '*',
      if (ifMatch != null) 'if-match': '"${normalizeEtag(ifMatch)}"',
    };
    await _ensureParents(path);
    for (var round = 0;; round++) {
      var attempts = 0;
      final res = await _send('PUT', _url(path),
          headers: headers, body: bytes, onAttempt: (n) => attempts = n);
      if (_ok(res.statusCode)) {
        final etag = res.headers['etag'];
        if (etag != null) {
          return ObjectInfo(
            key: key,
            size: bytes.length,
            etag: etag,
            lastModified: DateTime.now().toUtc(),
          );
        }
        final info = await head(key);
        return info ??
            ObjectInfo(key: key, size: bytes.length, lastModified: DateTime.now().toUtc());
      }
      if ((res.statusCode == 409 || res.statusCode == 404) && round == 0 &&
          ifMatch == null) {
        // A parent went missing since it was remembered.
        _forgetParents(path);
        await _ensureParents(path);
        continue;
      }
      if (res.statusCode == 412 && (ifNoneMatch || ifMatch != null)) {
        // A retry of a write whose first answer was lost meets its own write.
        if (attempts > 1 && await _holds(key, bytes)) {
          return (await head(key)) ??
              ObjectInfo(key: key, size: bytes.length);
        }
        if (ifMatch != null && round < 2 && await _weakWindow(key, ifMatch)) {
          await Future<void>.delayed(const Duration(milliseconds: 1100));
          continue;
        }
        throw PreconditionFailed(key);
      }
      if (ifMatch != null && res.statusCode == 404) throw PreconditionFailed(key);
      if ((ifNoneMatch || ifMatch != null) &&
          (res.statusCode == 400 || res.statusCode == 501)) {
        throw UnsupportedCondition(key, statusCode: res.statusCode);
      }
      throw _error(res.statusCode, key);
    }
  }

  /// Whether the object's current ETag is [etag] in its weak form, which
  /// Apache gives for a second after a write and matches no `If-Match`.
  Future<bool> _weakWindow(String key, String etag) async {
    final now = await head(key);
    final current = now?.etag;
    if (current == null) return false;
    return current.trim().startsWith('W/') && etagsEqual(current, etag);
  }

  /// Whether [key] holds exactly [bytes]. Read only for small objects.
  Future<bool> _holds(String key, Uint8List bytes) async {
    if (bytes.length > 4 * 1024 * 1024) return false;
    try {
      final back = await get(key);
      if (back.length != bytes.length) return false;
      for (var i = 0; i < back.length; i++) {
        if (back[i] != bytes[i]) return false;
      }
      return true;
    } on ObjectNotFound {
      return false;
    }
  }

  void _forgetParents(String path) {
    var p = _parentOf(path);
    while (p.isNotEmpty) {
      _known.remove(p);
      p = _parentOf(p);
    }
  }

  /// Makes the collections above [path], from the top, that are not known
  /// to exist. 405 means one is there already.
  Future<void> _ensureParents(String path) async {
    final parent = _parentOf(path);
    if (_known.contains(parent)) return;
    final parts = parent.split('/');
    for (var i = 1; i <= parts.length; i++) {
      final p = parts.sublist(0, i).join('/');
      if (_known.contains(p)) continue;
      // Writes in parallel share one MKCOL per folder.
      var making = _making[p];
      if (making == null) {
        making = _makeCollection(p, first: i == 1);
        _making[p] = making;
      }
      try {
        await making;
      } finally {
        _making.removeWhere((k, v) => k == p && identical(v, making));
      }
    }
  }

  /// Folders whose MKCOL is on its way.
  final _making = <String, Future<void>>{};

  Future<void> _makeCollection(String p, {required bool first}) async {
    var res = await _send('MKCOL', _url(p, collection: true));
    if (res.statusCode == 409 && first) {
      // The base directory itself is missing: make it, once.
      final base = await _send('MKCOL', config.baseUrl);
      if (!_ok(base.statusCode) && base.statusCode != 405) {
        throw _error(base.statusCode, null);
      }
      res = await _send('MKCOL', _url(p, collection: true));
    }
    if (!_ok(res.statusCode) && res.statusCode != 405) {
      // Some servers refuse a MKCOL of a folder another request just made
      // with 403 rather than 405; a folder that is there is all that counts.
      if (!await _isCollection(p)) {
        throw _error(res.statusCode, null, code: 'MkcolFailed');
      }
    }
    _known.add(p);
  }

  Future<bool> _isCollection(String p) async {
    final res = await _send(
      'PROPFIND',
      _url(p, collection: true),
      headers: const {
        'depth': '0',
        'content-type': 'application/xml; charset=utf-8',
      },
      body: Uint8List.fromList(utf8.encode(_propfindBody)),
    );
    return res.statusCode == 207;
  }

  /// Makes the base directory when it is missing, with the folders between it
  /// and [within] that are missing too. [within] is the deepest address that
  /// has to exist already, such as an account's root or a NAS's shared folder;
  /// nothing at or above it is made. Without it, or with one that is not
  /// above the base, only the base itself is made, as a write does.
  ///
  /// Returns how many folders were made. Throws [StoreException] with code
  /// `BaseMissing` when what has to exist does not, `NotWebDav` when MKCOL is
  /// answered as no WebDAV server answers it (a redirect, 400, 501), and
  /// `MkcolFailed` when the server refuses to make a folder.
  ///
  /// Asks with MKCOL from the base upward: 405 says something is there
  /// already, 409 (or 404 on some servers) that the parent is missing.
  Future<int> ensureBase({Uri? within}) async {
    final base = config.baseUrl;
    // Encoded as given, so the folders are made under the names in the
    // address and not under a re-encoding of them.
    final segs = base.path.split('/').where((s) => s.isNotEmpty).toList();
    // How many of the segments have to exist; the server root always does.
    var floor = max(segs.length - 1, 0);
    if (within != null) {
      final top = within.path.split('/').where((s) => s.isNotEmpty).toList();
      if (_sameOrigin(within, base) && _isPrefix(top, segs)) floor = top.length;
    }
    Uri at(int depth) => base.replace(path: '/${segs.take(depth).join('/')}/');

    var made = 0;
    Future<void> make(int depth) async {
      for (var round = 0;; round++) {
        final res = await _send('MKCOL', at(depth));
        final s = res.statusCode;
        if (_ok(s)) {
          made++;
          return;
        }
        if (s == 405) return;
        if ((s == 409 || s == 404) && round == 0) {
          if (depth - 1 <= floor) {
            throw StoreException('a folder above the address does not exist',
                statusCode: 404, code: 'BaseMissing');
          }
          await make(depth - 1);
          continue;
        }
        if ((s >= 300 && s < 400) || s == 400 || s == 501) {
          throw StoreException('the server answered MKCOL as no WebDAV server',
              statusCode: s, code: 'NotWebDav');
        }
        throw _error(s, null, code: 'MkcolFailed');
      }
    }

    if (segs.isEmpty) return 0;
    if (segs.length <= floor) {
      // The base itself has to exist: only ask.
      final res = await _send('PROPFIND', base,
          headers: const {
            'depth': '0',
            'content-type': 'application/xml; charset=utf-8',
          },
          body: Uint8List.fromList(utf8.encode(_propfindBody)));
      final s = res.statusCode;
      if (s == 207) {
        _known.add('');
        return 0;
      }
      if (s == 404 || s == 409) {
        throw StoreException('the address does not exist',
            statusCode: 404, code: 'BaseMissing');
      }
      if (_ok(s) || (s >= 300 && s < 400) || s == 400 || s == 405 ||
          s == 501) {
        throw StoreException('the server answered PROPFIND as no WebDAV '
            'server', statusCode: s, code: 'NotWebDav');
      }
      throw _error(s, null, code: 'PropfindFailed');
    }
    await make(segs.length);
    _known.add('');
    return made;
  }

  static bool _sameOrigin(Uri a, Uri b) =>
      a.scheme == b.scheme && a.host == b.host && a.port == b.port;

  /// Whether [top] is [segs] or a parent of it, compared decoded so two
  /// spellings of one name agree.
  static bool _isPrefix(List<String> top, List<String> segs) {
    if (top.length > segs.length) return false;
    for (var i = 0; i < top.length; i++) {
      if (Uri.decodeComponent(top[i]) != Uri.decodeComponent(segs[i])) {
        return false;
      }
    }
    return true;
  }

  @override
  Future<ObjectInfo> copy(
    String fromKey,
    String toKey, {
    int? size,
    bool publicRead = false,
  }) async {
    final from = _path(fromKey);
    final to = _path(toKey);
    if (publicRead) {
      checkPublicKey(toKey);
      throw StoreException('WebDAV has no public objects',
          code: 'NotImplemented', key: toKey);
    }
    await _ensureParents(to);
    for (var round = 0;; round++) {
      final res = await _send('COPY', _url(from), headers: {
        'destination': _url(to).toString(),
        'overwrite': 'T',
      });
      if (_ok(res.statusCode)) {
        final info = await head(toKey);
        if (info == null) throw ObjectNotFound(toKey);
        return info;
      }
      if (res.statusCode == 409 && round == 0) {
        _forgetParents(to);
        await _ensureParents(to);
        continue;
      }
      if (res.statusCode == 404) throw ObjectNotFound(fromKey);
      if (res.statusCode == 405 || res.statusCode == 501) {
        throw StoreException('the server does not copy',
            statusCode: res.statusCode, code: 'NotImplemented', key: toKey);
      }
      throw _error(res.statusCode, toKey);
    }
  }

  static String? _range(int? start, int? end) {
    if (start == null && end == null) return null;
    return 'bytes=${start ?? 0}-${end ?? ''}';
  }

  static Uint8List _slice(Uint8List bytes, int? start, int? end) {
    final s = start ?? 0;
    final e = end == null ? bytes.length - 1 : min(end, bytes.length - 1);
    if (s > e || s >= bytes.length) {
      throw StoreException('range not satisfiable', statusCode: 416);
    }
    return Uint8List.sublistView(bytes, s, e + 1);
  }

  @override
  Future<Uint8List> get(String key, {int? start, int? end}) async =>
      (await getWithInfo(key, start: start, end: end)).bytes;

  @override
  Future<ObjectData> getWithInfo(String key, {int? start, int? end}) async {
    final range = _range(start, end);
    final res = await _send('GET', _url(_path(key)), headers: {
      'range': ?range,
    });
    if (res.statusCode == 416) {
      throw StoreException('range not satisfiable', statusCode: 416, key: key);
    }
    if (!_ok(res.statusCode)) throw _error(res.statusCode, key);
    final bytes = range != null && res.statusCode == 200
        ? _slice(res.bodyBytes, start, end)
        : res.bodyBytes;
    return ObjectData(
      bytes: bytes,
      info: ObjectInfo(
        key: key,
        size: bytes.length,
        etag: res.headers['etag'],
        lastModified: _httpDate(res.headers['last-modified']),
      ),
    );
  }

  @override
  Future<Stream<List<int>>> getStream(String key, {int? start, int? end}) async {
    final range = _range(start, end);
    final (res, body) = await _http.sendStreamed(
      ProviderRequest('GET', _url(_path(key)), headers: {'range': ?range}),
    );
    if (!_ok(res.statusCode)) {
      if (res.statusCode == 416) {
        throw StoreException('range not satisfiable', statusCode: 416, key: key);
      }
      throw _error(res.statusCode, key);
    }
    final stream = answerBody(res.stream, timeout);
    if (range != null && res.statusCode == 200) {
      final all = await http.ByteStream(stream).toBytes();
      return Stream.value(_slice(all, start, end));
    }
    return stream;
  }

  @override
  Future<ObjectInfo?> head(String key) async {
    final res = await _send('HEAD', _url(_path(key)));
    if (res.statusCode == 404) return null;
    if (!_ok(res.statusCode)) throw _error(res.statusCode, key);
    return ObjectInfo(
      key: key,
      size: int.tryParse(res.headers['content-length'] ?? '') ?? 0,
      etag: res.headers['etag'],
      lastModified: _httpDate(res.headers['last-modified']),
    );
  }

  static DateTime? _httpDate(String? v) => parseHttpDateOrNull(v);

  // --------------------------------------------------------------- listing

  @override
  Future<ListPage> list({
    required String prefix,
    String? startAfter,
    int maxKeys = 1000,
    String? delimiter,
  }) =>
      _lister.list(
        prefix: prefix,
        startAfter: startAfter,
        maxKeys: maxKeys,
        delimiter: delimiter,
      );

  static const _propfindBody = '<?xml version="1.0" encoding="utf-8"?>'
      '<d:propfind xmlns:d="DAV:"><d:prop><d:resourcetype/>'
      '<d:getcontentlength/><d:getetag/><d:getlastmodified/>'
      '</d:prop></d:propfind>';

  /// PROPFIND at depth 1 on [folderKey], a decoded key ('' for the base).
  Future<List<TreeEntry>> _children(String folderKey) async {
    final path = folderKey.isEmpty ? '' : _path(folderKey);
    final res = await _send(
      'PROPFIND',
      _url(path, collection: true),
      headers: const {
        'depth': '1',
        'content-type': 'application/xml; charset=utf-8',
      },
      body: Uint8List.fromList(utf8.encode(_propfindBody)),
    );
    if (res.statusCode == 404) return const [];
    if (res.statusCode != 207) throw _error(res.statusCode, null, code: 'PropfindFailed');
    _known.add(path);
    return parseWebDavChildren(
      res.bodyBytes,
      baseSegments: config.baseUrl.pathSegments.where((s) => s.isNotEmpty).toList(),
      folderKey: folderKey,
    );
  }

  @override
  Future<void> delete(String key) async {
    final res = await _send('DELETE', _url(_path(key)));
    if (_ok(res.statusCode) || res.statusCode == 404) return;
    throw _error(res.statusCode, key);
  }

  @override
  Future<void> deleteMany(List<String> keys) async {
    var next = 0;
    Future<void> worker() async {
      while (next < keys.length) {
        await delete(keys[next++]);
      }
    }

    await Future.wait([for (var i = 0; i < min(4, keys.length); i++) worker()]);
  }

  // ------------------------------------------------------------------ space

  static const _quotaBody = '<?xml version="1.0" encoding="utf-8"?>'
      '<d:propfind xmlns:d="DAV:"><d:prop><d:quota-available-bytes/>'
      '<d:quota-used-bytes/></d:prop></d:propfind>';

  /// RFC 4331 quota of the base directory. Null where the server does not
  /// report it (Apache's mod_dav_fs) or reports it as unknown (Nextcloud's
  /// negative values).
  @override
  Future<StoreSpace?> space() async {
    final res = await _send('PROPFIND', config.baseUrl,
        headers: const {
          'depth': '0',
          'content-type': 'application/xml; charset=utf-8',
        },
        body: Uint8List.fromList(utf8.encode(_quotaBody)));
    if (res.statusCode != 207) throw _error(res.statusCode, null);
    return parseWebDavQuota(res.bodyBytes);
  }

  // ------------------------------------------------------------------ probe

  /// What made the last probe end early, for the write that waited on it.
  StoreException? _probeFailure;

  /// Probes once, before the first conditional write. A probe that could not
  /// finish decides nothing: that write fails with what stopped the probe and
  /// the next one probes again, rather than going out without its condition
  /// for the life of this store.
  Future<void> _ensureProbed() async {
    if (_ifNoneMatch != null && _ifMatch != null) return;
    final probing = _probing ??= probe();
    try {
      await probing;
    } finally {
      if (identical(_probing, probing) &&
          (_ifNoneMatch == null || _ifMatch == null)) {
        _probing = null;
      }
    }
    if (_ifNoneMatch == null || _ifMatch == null) {
      throw _probeFailure ??
          StoreUnavailable('the server could not be checked for conditional '
              'writes');
    }
  }

  /// Writes, reads back and deletes an object under `probe/`, then checks each
  /// condition from both sides: `If-None-Match: *` has to take a new name and
  /// refuse a taken one, `If-Match` has to refuse an ETag the object does not
  /// have and take the one it has. A server that refuses both sides would fail
  /// every create or every replace. Also asks whether the server answers
  /// OPTIONS as a WebDAV server and whether Nextcloud's chunked uploads
  /// answer. Sets what it found on this store; [learnedConfig] carries it.
  ///
  /// First makes the base directory where it is missing ([ensureBase], with
  /// [within] as the part of the address that has to exist).
  Future<WebDavProbe> probe({Uri? within}) async {
    final notes = <String>[];
    var ok = false;
    var ifNoneMatch = false;
    var ifMatch = false;
    bool? dav;
    _probeFailure = null;
    final hex = List.generate(8, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
    final path = _path('probe/$hex');
    final freshPath = _path('probe/$hex-new');
    final payload = Uint8List.fromList(utf8.encode('noxbox probe $hex'));
    try {
      Future<void> askOptions() async {
        final options = await _send('OPTIONS', config.baseUrl);
        if (_ok(options.statusCode)) {
          dav = (options.headers['dav'] ?? '').trim().isNotEmpty;
        }
      }

      await askOptions();
      // A folder that was not there yet may have answered without the DAV
      // header, or not at all.
      if (await ensureBase(within: within) > 0 && dav != true) {
        await askOptions();
      }
      await _ensureParents(path);
      final put = await _send('PUT', _url(path),
          headers: const {'content-type': _octetStream}, body: payload);
      if (!_ok(put.statusCode)) throw _error(put.statusCode, null);
      final back = await _send('GET', _url(path));
      ok = _ok(back.statusCode) && _same(back.bodyBytes, payload);
      if (!ok) notes.add('read back different bytes than written');
      final fresh = await _send('PUT', _url(freshPath),
          headers: const {'content-type': _octetStream, 'if-none-match': '*'},
          body: payload);
      final again = await _send('PUT', _url(path),
          headers: const {'content-type': _octetStream, 'if-none-match': '*'},
          body: payload);
      ifNoneMatch = _ok(fresh.statusCode) && again.statusCode == 412;
      if (!_ok(fresh.statusCode)) {
        notes.add('server refuses If-None-Match on a new name');
      } else if (!ifNoneMatch) {
        notes.add('server does not evaluate If-None-Match');
      }
      final stale = await _send('PUT', _url(path),
          headers: const {
            'content-type': _octetStream,
            'if-match': '"noxbox-stale-etag"',
          },
          body: payload);
      if (stale.statusCode != 412) {
        notes.add('server does not evaluate If-Match');
      } else if (await _takesCurrentIfMatch(path, payload)) {
        ifMatch = true;
      } else {
        notes.add('server refuses a matching If-Match');
      }
    } on StoreException catch (e) {
      ok = false;
      _probeFailure = e;
      notes.add('probe failed: ${e.message}${e.statusCode == null ? '' : ', status ${e.statusCode}'}');
    } finally {
      for (final p in [path, freshPath]) {
        try {
          await _send('DELETE', _url(p));
        } on StoreException {
          // Best effort.
        }
      }
    }
    var chunking = false;
    final uploads = _uploadsRoot;
    if (uploads != null) {
      try {
        final res = await _send('PROPFIND', uploads,
            headers: const {'depth': '0'});
        chunking = res.statusCode == 207;
      } on StoreException {
        chunking = false;
      }
    }
    if (ok) {
      _ifNoneMatch = ifNoneMatch;
      _ifMatch = ifMatch;
    }
    _chunking = chunking;
    return WebDavProbe(
      ok: ok,
      supportsIfNoneMatch: ifNoneMatch,
      supportsIfMatch: ifMatch,
      message: notes.isEmpty ? 'server reachable, conditional writes supported' : notes.join('; '),
      failure: _probeFailure,
      dav: dav,
    );
  }

  static bool _same(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// Whether a write conditioned on the object's own ETag, sent as [put]
  /// sends it, is taken. Apache's ETag is weak for a second after a write and
  /// matches nothing then, so that second is waited out once.
  Future<bool> _takesCurrentIfMatch(String path, Uint8List payload) async {
    for (var round = 0; round < 2; round++) {
      final head = await _send('HEAD', _url(path));
      final etag = head.headers['etag'];
      if (!_ok(head.statusCode) || etag == null || etag.isEmpty) return false;
      final res = await _send('PUT', _url(path),
          headers: {
            'content-type': _octetStream,
            'if-match': '"${normalizeEtag(etag)}"',
          },
          body: payload);
      if (_ok(res.statusCode)) return true;
      if (res.statusCode != 412 || !etag.trim().startsWith('W/')) return false;
      await Future<void>.delayed(const Duration(milliseconds: 1100));
    }
    return false;
  }

  // -------------------------------------------- multipart (Nextcloud chunks)

  Future<Uri> _chunkRootOrThrow() async {
    final uploads = _uploadsRoot;
    if (uploads == null || _chunking == false) {
      throw StoreException('this server has no chunked uploads',
          code: 'NotImplemented');
    }
    return uploads;
  }

  /// The ids [createMultipartUpload] hands out. An id is kept with a queued
  /// upload across a change of store, so one that another kind of store made
  /// can arrive here, and it becomes part of a path.
  static final _ownUploadId = RegExp(r'^noxbox-[0-9a-f]{32}$');

  Uri _chunkDir(Uri root, String uploadId) {
    if (!_ownUploadId.hasMatch(uploadId)) {
      throw StoreException('not an upload of this store', code: 'NoSuchUpload');
    }
    return root.replace(path: '${root.path}$uploadId/');
  }

  @override
  Future<String> createMultipartUpload(String key) async {
    final root = await _chunkRootOrThrow();
    final path = _path(key);
    await _ensureParents(path);
    final id = 'noxbox-${List.generate(16, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0')).join()}';
    final res = await _send('MKCOL', _chunkDir(root, id),
        headers: {'destination': _url(path).toString()});
    if (res.statusCode == 404 || res.statusCode == 405) {
      // No upload area after all. Not ObjectNotFound: that would read as the
      // source's object being gone. The capabilities say so from now on.
      _chunking = false;
      throw StoreException('this server has no chunked uploads',
          statusCode: res.statusCode, code: 'NotImplemented', key: key);
    }
    if (!_ok(res.statusCode)) {
      throw _error(res.statusCode, key, code: 'NoSuchUpload');
    }
    return id;
  }

  /// Chunks are named with their number, zero padded, so the older chunking
  /// that sorts by name and the newer one that reads the number agree.
  static String _chunkName(int n) => n.toString().padLeft(5, '0');

  @override
  Future<PartEtag> uploadPart(
    String key,
    String uploadId,
    int partNumber,
    Uint8List bytes,
  ) async {
    if (partNumber < 1 || partNumber > 10000) {
      throw StoreException('invalid part number',
          statusCode: 400, code: 'InvalidArgument', key: key);
    }
    final root = await _chunkRootOrThrow();
    final dir = _chunkDir(root, uploadId);
    final res = await _send(
      'PUT',
      dir.replace(path: '${dir.path}${_chunkName(partNumber)}'),
      headers: {
        'content-type': _octetStream,
        'destination': _url(_path(key)).toString(),
      },
      body: bytes,
    );
    if (res.statusCode == 404) {
      throw StoreException('no such upload',
          statusCode: 404, code: 'NoSuchUpload', key: key);
    }
    if (!_ok(res.statusCode)) throw _error(res.statusCode, key);
    return PartEtag(partNumber, '"${bytes.length}-${res.headers['etag'] ?? ''}"');
  }

  @override
  Future<ObjectInfo> completeMultipartUpload(
    String key,
    String uploadId,
    List<PartEtag> parts,
  ) async {
    final root = await _chunkRootOrThrow();
    final dir = _chunkDir(root, uploadId);
    final listed = await _send('PROPFIND', dir,
        headers: const {
          'depth': '1',
          'content-type': 'application/xml; charset=utf-8',
        },
        body: Uint8List.fromList(utf8.encode(_propfindBody)));
    if (listed.statusCode == 404) {
      throw StoreException('no such upload',
          statusCode: 404, code: 'NoSuchUpload', key: key);
    }
    if (listed.statusCode != 207) throw _error(listed.statusCode, key);
    final held = <String, ObjectInfo>{
      for (final e in parseWebDavChildren(listed.bodyBytes,
          baseSegments: dir.pathSegments.where((s) => s.isNotEmpty).toList(),
          folderKey: '',
          rawNames: true))
        if (!e.folder) e.key: e.info!,
    };
    final ordered = [...parts]..sort((a, b) => a.partNumber.compareTo(b.partNumber));
    var total = 0;
    var expect = 1;
    for (final p in ordered) {
      final chunk = held[_chunkName(p.partNumber)];
      final sent = normalizeEtag(p.etag);
      final dash = sent.indexOf('-');
      final length = dash < 0 ? null : int.tryParse(sent.substring(0, dash));
      final sentTag = dash < 0 ? '' : normalizeEtag(sent.substring(dash + 1));
      if (p.partNumber != expect++ || chunk == null || length == null ||
          chunk.size != length ||
          (sentTag.isNotEmpty &&
              sentTag != normalizeEtag(chunk.etag ?? ''))) {
        throw StoreException('invalid part', statusCode: 400, code: 'InvalidPart', key: key);
      }
      total += length;
    }
    var attempts = 0;
    final res = await _send('MOVE', dir.replace(path: '${dir.path}.file'),
        headers: {
          'destination': _url(_path(key)).toString(),
          'overwrite': 'T',
          'oc-total-length': '$total',
        },
        onAttempt: (n) => attempts = n);
    if (!_ok(res.statusCode)) {
      if (attempts > 1 && res.statusCode == 404) {
        final there = await _assembled(key, total);
        if (there != null) return there;
      }
      throw _error(res.statusCode, key);
    }
    final info = await head(key);
    if (info == null) throw ObjectNotFound(key);
    return info;
  }

  /// The object at [key] when it has the [size] an upload assembles to. A
  /// MOVE sent again after its answer was lost, or after it outlasted the
  /// timeout while the server assembled a large file, finds the chunks gone:
  /// the first one took them, and an object of that size is what it made.
  Future<ObjectInfo?> _assembled(String key, int size) async {
    final there = await head(key);
    return there != null && there.size == size ? there : null;
  }

  @override
  Future<void> abortMultipartUpload(String key, String uploadId) async {
    final root = _uploadsRoot;
    if (root == null || !_ownUploadId.hasMatch(uploadId)) return;
    final res = await _send('DELETE', _chunkDir(root, uploadId));
    if (_ok(res.statusCode) || res.statusCode == 404) return;
    throw _error(res.statusCode, key);
  }

  // ------------------------------------------------------------- streaming

  @override
  Future<ObjectInfo> putStream(
    String key,
    int length,
    Stream<List<int>> Function(int start) open, {
    bool ifNoneMatch = false,
    AbortSignal? abort,
    void Function(int bytes)? onSent,
  }) async {
    final path = _path(key);
    if (ifNoneMatch) {
      await _ensureProbed();
      if (_ifNoneMatch != true) throw UnsupportedCondition(key);
    }
    // A server may refuse a conditional PUT as soon as the headers arrive
    // and close the connection while the body is still going out, which
    // reads as a network failure and not as the 412 it is (mailbox.org does).
    // Asking first keeps a taken name from sending the body at all; the
    // header still decides a race.
    if (ifNoneMatch && await head(key) != null) throw PreconditionFailed(key);
    await _ensureParents(path);
    if (length >= _streamChunkedFrom && _uploadsRoot != null && _chunking != false) {
      return _putChunked(key, length, open, ifNoneMatch, abort, onSent);
    }
    final http.Response res;
    try {
      res = await _http.send(
        ProviderRequest('PUT', _url(path),
            headers: {
              'content-type': _octetStream,
              if (ifNoneMatch) 'if-none-match': '*',
            },
            openBody: () => open(0),
            contentLength: length),
        abort: abort,
        onSent: onSent,
      );
    } on StoreNetworkFailure {
      if (!ifNoneMatch) rethrow;
      // The name was free a moment ago. Whole now means this write landed
      // and only its answer was lost; anything else is someone else's.
      final there = await head(key);
      if (there == null) rethrow;
      if (there.size == length) return there;
      throw PreconditionFailed(key);
    }
    if (res.statusCode == 412 && ifNoneMatch) throw PreconditionFailed(key);
    if (!_ok(res.statusCode)) throw _error(res.statusCode, key);
    final info = await head(key);
    if (info == null) throw ObjectNotFound(key);
    if (info.size != length) {
      throw StoreException('stored size differs from the stream',
          code: 'SizeMismatch', key: key);
    }
    return info;
  }

  Future<ObjectInfo> _putChunked(
    String key,
    int length,
    Stream<List<int>> Function(int start) open,
    bool ifNoneMatch,
    AbortSignal? abort,
    void Function(int bytes)? onSent,
  ) async {
    final root = await _chunkRootOrThrow();
    final id = await createMultipartUpload(key);
    final dir = _chunkDir(root, id);
    final reader = ChunkReader(open(0));
    try {
      var at = 0;
      for (var n = 1; at < length; n++) {
        if (abort != null && abort.aborted) throw const WriteAborted();
        final bytes = await reader.read(min(_chunkSize, length - at));
        if (bytes.isEmpty) {
          throw StoreException('stream ended early', code: 'SizeMismatch', key: key);
        }
        final res = await _http.send(
          ProviderRequest('PUT', dir.replace(path: '${dir.path}${_chunkName(n)}'),
              headers: {
                'content-type': _octetStream,
                'destination': _url(_path(key)).toString(),
              },
              body: bytes),
          abort: abort,
          onSent: onSent,
        );
        if (!_ok(res.statusCode)) throw _error(res.statusCode, key);
        at += bytes.length;
      }
      if (await reader.hasMore()) {
        throw StoreException('stream ran long', code: 'SizeMismatch', key: key);
      }
      var attempts = 0;
      final res = await _send('MOVE', dir.replace(path: '${dir.path}.file'),
          headers: {
            'destination': _url(_path(key)).toString(),
            'overwrite': ifNoneMatch ? 'F' : 'T',
            'oc-total-length': '$length',
          },
          onAttempt: (n) => attempts = n);
      if (attempts > 1 &&
          (res.statusCode == 404 || (res.statusCode == 412 && ifNoneMatch))) {
        final there = await _assembled(key, length);
        if (there != null) return there;
      }
      if (res.statusCode == 412 && ifNoneMatch) throw PreconditionFailed(key);
      if (!_ok(res.statusCode)) throw _error(res.statusCode, key);
      final info = await head(key);
      if (info == null) throw ObjectNotFound(key);
      return info;
    } on Object {
      try {
        await abortMultipartUpload(key, id);
      } on StoreException {
        // The server expires abandoned uploads.
      }
      rethrow;
    } finally {
      await reader.cancel();
    }
  }
}

/// The entries a PROPFIND at depth 1 on folder [folderKey] answered, under
/// their decoded keys. [baseSegments] are the decoded path segments of the
/// store's base. A member whose name is not one [StoreNames] makes is left
/// out; with [rawNames] names are taken as they are.
List<TreeEntry> parseWebDavChildren(
  List<int> body, {
  required List<String> baseSegments,
  required String folderKey,
  bool rawNames = false,
}) {
  final XmlDocument doc;
  try {
    doc = XmlDocument.parse(utf8.decode(body, allowMalformed: true));
  } on XmlException {
    throw StoreException('listing was not a multistatus document');
  }
  final root = doc.rootElement;
  if (root.localName != 'multistatus') {
    throw StoreException('listing was not a multistatus document');
  }
  final folderNames = folderKey.isEmpty
      ? const <String>[]
      : (rawNames ? folderKey.split('/') : StoreNames.encodeKey(folderKey).split('/'));
  final depth = baseSegments.length + folderNames.length;
  final out = <TreeEntry>[];
  for (final r in root.childElements.where((e) => e.localName == 'response')) {
    final href = _child(r, 'href')?.innerText.trim();
    if (href == null || href.isEmpty) continue;
    final Uri uri;
    try {
      uri = Uri.parse(href);
    } on FormatException {
      continue;
    }
    final List<String> segs;
    try {
      segs = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    } on ArgumentError {
      continue;
    }
    if (segs.length != depth + 1) continue;
    var inFolder = true;
    for (var i = 0; i < baseSegments.length; i++) {
      if (segs[i] != baseSegments[i]) {
        inFolder = false;
        break;
      }
    }
    for (var i = 0; inFolder && i < folderNames.length; i++) {
      if (segs[baseSegments.length + i] != folderNames[i]) inFolder = false;
    }
    if (!inFolder) continue;
    final name = segs.last;
    final decoded = rawNames ? name : StoreNames.decodeSegment(name);
    if (decoded == null) continue;
    final key = folderKey.isEmpty ? decoded : '$folderKey/$decoded';
    XmlElement? prop;
    for (final ps in r.childElements.where((e) => e.localName == 'propstat')) {
      final status = _child(ps, 'status')?.innerText ?? '';
      if (status.contains(' 200 ')) prop = _child(ps, 'prop');
    }
    if (prop == null) continue;
    final type = _child(prop, 'resourcetype');
    final isCollection =
        type != null && type.childElements.any((e) => e.localName == 'collection');
    if (isCollection) {
      out.add(TreeEntry.folder(key));
      continue;
    }
    final size = int.tryParse(_child(prop, 'getcontentlength')?.innerText.trim() ?? '');
    final modified = _child(prop, 'getlastmodified')?.innerText.trim();
    final at = parseHttpDateOrNull(modified);
    out.add(TreeEntry.file(
      key,
      ObjectInfo(
        key: key,
        size: size ?? 0,
        etag: _child(prop, 'getetag')?.innerText.trim(),
        lastModified: at,
      ),
    ));
  }
  return out;
}

/// RFC 4331 quota from a PROPFIND answer, null when absent or unknown.
StoreSpace? parseWebDavQuota(List<int> body) {
  final XmlDocument doc;
  try {
    doc = XmlDocument.parse(utf8.decode(body, allowMalformed: true));
  } on XmlException {
    return null;
  }
  int? read(String name) {
    for (final e in doc.descendantElements.where((e) => e.localName == name)) {
      final v = int.tryParse(e.innerText.trim());
      if (v != null && v >= 0) return v;
    }
    return null;
  }

  final free = read('quota-available-bytes');
  final used = read('quota-used-bytes');
  if (free == null && used == null) return null;
  return StoreSpace(usedBytes: used, freeBytes: free);
}

XmlElement? _child(XmlElement e, String localName) {
  for (final c in e.childElements) {
    if (c.localName == localName) return c;
  }
  return null;
}
