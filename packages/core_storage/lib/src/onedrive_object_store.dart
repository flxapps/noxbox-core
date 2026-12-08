import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'oauth.dart';
import 'object_store.dart';
import 'provider_http.dart';
import 'store_capabilities.dart';
import 'store_names.dart';
import 'tree_listing.dart';

/// A OneDrive app folder (personal accounts) and the sign-in to it. Holds a
/// refresh token: it lives in the platform keychain or sealed in the
/// library, never in a log line.
class OneDriveConfig {
  const OneDriveConfig({required this.clientId, required this.refreshToken});

  factory OneDriveConfig.fromJson(Map<String, dynamic> json) => OneDriveConfig(
        clientId: json['clientId'] as String,
        refreshToken: json['refreshToken'] as String,
      );

  /// The Application (client) ID of the app registration.
  final String clientId;

  /// Microsoft replaces it on every refresh; the newest one is the one to
  /// keep ([OneDriveObjectStore.refreshToken]).
  final String refreshToken;

  Map<String, dynamic> toJson() =>
      {'clientId': clientId, 'refreshToken': refreshToken};

  @override
  String toString() =>
      'OneDriveConfig(app: $clientId, refreshToken: <redacted>)';
}

/// [ObjectStore] on the app's special folder in a personal OneDrive, through
/// Microsoft Graph with `Files.ReadWrite.AppFolder`.
///
/// Keys map to paths under the app folder through [StoreNames]. Unconditional
/// small writes are one PUT. Conditional writes and large ones go through an
/// upload session, whose creation takes `If-Match` with the item's `eTag` and
/// `@microsoft.graph.conflictBehavior` `fail` for `If-None-Match`. Fragments
/// of an upload session have to arrive in order, so there is no S3-style
/// multipart here: large objects go through [putStream]. Reads fetch the
/// item's download URL and send the range there, as Graph wants.
///
/// A listing walks folder by folder with `children` ([TreeLister]). There is
/// no server-side copy that answers at once (Graph's copy runs as a job to be
/// polled), so [copy] downloads and uploads again.
///
/// 429 and 503 are retried, honouring `Retry-After`. A refused access token is
/// renewed with the refresh token and the request sent again.
class OneDriveObjectStore
    implements ObjectStore, DescribedStore, StreamingWrites, ServerClock {
  OneDriveObjectStore(
    this.config, {
    http.Client? client,
    OAuthSession? session,
    void Function(String refreshToken)? onRefreshToken,
    this.timeout = const Duration(seconds: 60),
    int maxAttempts = 4,
    Random? random,
    this.simpleUploadMax = 4 * 1024 * 1024,
  })  : _client = client ?? http.Client(),
        _ownsClient = client == null {
    _session = session ??
        OAuthSession(
          tokenEndpoint: OAuthEndpoints.microsoftConsumers.token,
          clientId: config.clientId,
          refreshToken: config.refreshToken,
          scopes: scopes,
          onRefreshToken: onRefreshToken,
          client: _client,
        );
    _http = ProviderHttp(
      client: _client,
      bearer: ({bool refresh = false}) =>
          _session.accessToken(refresh: refresh),
      timeout: timeout,
      maxAttempts: maxAttempts,
      random: random,
      onSuccess: _clock.observe,
    );
    _lister = TreeLister(_children);
  }

  /// What the sign-in asks for and every refresh repeats.
  static const scopes = ['Files.ReadWrite.AppFolder', 'offline_access'];

  final OneDriveConfig config;
  final Duration timeout;

  /// Unconditional writes up to this size are one PUT; larger ones and every
  /// conditional one go through an upload session.
  final int simpleUploadMax;
  final http.Client _client;
  final bool _ownsClient;
  late final OAuthSession _session;
  late final ProviderHttp _http;
  late final TreeLister _lister;
  final _clock = ServerTimeTracker();

  /// 32 times the 320 KiB every fragment but the last must be a multiple of,
  /// and inside the 5 to 10 MiB Microsoft recommends.
  static const fragmentSize = 32 * 320 * 1024;
  static const _maxObjectBytes = 250 * 1000 * 1000 * 1000;

  static const _graph = 'https://graph.microsoft.com/v1.0';
  static const _root = '$_graph/me/drive/special/approot';
  static const _select =
      r'$select=name,size,eTag,lastModifiedDateTime,file,folder';

  String get refreshToken => _session.refreshToken;

  void close() {
    if (_ownsClient) _client.close();
  }

  @override
  int? get serverTimeOffsetMs => _clock.offsetMs;

  @override
  StoreCapabilities get capabilities => const StoreCapabilities(
        conditionalCreate: true,
        conditionalReplace: true,
        multipartUpload: false,
        streamingUpload: true,
        maxObjectBytes: _maxObjectBytes,
      );

  // ------------------------------------------------------------- addressing

  /// Names only hold `a-z0-9._~=-`, which need no escaping in a URL path.
  static String _item(String path) => '$_root:/$path:';

  static String _pathOf(String key) => StoreNames.encodeKey(key);

  static Map<String, dynamic>? _json(List<int> body) {
    if (body.isEmpty) return null;
    try {
      final v = jsonDecode(utf8.decode(body));
      return v is Map<String, dynamic> ? v : null;
    } on FormatException {
      return null;
    }
  }

  static String? _errorCode(Map<String, dynamic>? json) {
    final e = json?['error'];
    if (e is! Map) return null;
    final c = e['code'];
    return c is String ? c : null;
  }

  static bool _ok(int s) => s >= 200 && s < 300;

  StoreException _error(
    int status,
    List<int> body,
    String? key, {
    bool conditional = false,
  }) {
    final code = _errorCode(_json(body)) ?? 'Http$status';
    if (status == 401 || status == 403) {
      return StoreAuthFailure('OneDrive refused access',
          statusCode: status, code: code);
    }
    if (status == 404 && key != null) return ObjectNotFound(key);
    if (status == 412 && key != null) return PreconditionFailed(key);
    if (status == 409 && key != null && conditional) {
      return PreconditionFailed(key);
    }
    if (status == 507 ||
        code == 'quotaLimitReached' ||
        code == 'insufficientStorage') {
      return StoreFull(key ?? '', statusCode: status, code: code);
    }
    if (status == 429 || status >= 500) {
      return StoreUnavailable('OneDrive asked to try again',
          statusCode: status, code: code, key: key);
    }
    return StoreException('request failed',
        statusCode: status, code: code, key: key);
  }

  ObjectInfo _info(String key, Map<String, dynamic> m) => ObjectInfo(
        key: key,
        size: (m['size'] as num?)?.toInt() ?? 0,
        etag: m['eTag'] as String?,
        lastModified: DateTime.tryParse('${m['lastModifiedDateTime'] ?? ''}'),
      );

  Future<http.Response> _send(
    String method,
    String url, {
    Map<String, String> headers = const {},
    Uint8List? body,
    bool authorized = true,
    AbortSignal? abort,
    void Function(int bytes)? onSent,
    void Function(int attempt)? onAttempt,
  }) =>
      _http.send(
        ProviderRequest(method, Uri.parse(url),
            headers: headers, body: body, authorized: authorized),
        abort: abort,
        onSent: onSent,
        onAttempt: onAttempt,
      );

  // ---------------------------------------------------------------- objects

  @override
  Future<ObjectInfo> put(
    String key,
    Uint8List bytes, {
    bool ifNoneMatch = false,
    String? ifMatch,
    String contentType = 'application/octet-stream',
    bool publicRead = false,
  }) async {
    final path = _pathOf(key);
    if (publicRead) {
      checkPublicKey(key);
      throw StoreException('OneDrive has no public objects',
          code: 'NotImplemented', key: key);
    }
    final conditional = ifNoneMatch || ifMatch != null;
    if (bytes.isEmpty && conditional) {
      // An upload session cannot take an empty file. A check, then a write:
      // not atomic, and only empty objects take this path.
      final now = await head(key);
      if (ifNoneMatch && now != null) throw PreconditionFailed(key);
      if (ifMatch != null && (now == null || !etagsEqual(now.etag, ifMatch))) {
        throw PreconditionFailed(key);
      }
    } else if (conditional || bytes.length > simpleUploadMax) {
      return _sessionUpload(
        key,
        bytes.length,
        (at, length) async => Uint8List.sublistView(bytes, at, at + length),
        ifNoneMatch: ifNoneMatch,
        ifMatch: ifMatch,
      );
    }
    final res = await _send(
      'PUT',
      '${_item(path)}/content?@microsoft.graph.conflictBehavior='
          '${ifNoneMatch ? 'fail' : 'replace'}',
      headers: {'content-type': 'application/octet-stream'},
      body: bytes,
    );
    if (!_ok(res.statusCode)) {
      throw _error(res.statusCode, res.bodyBytes, key, conditional: ifNoneMatch);
    }
    return _info(key, _json(res.bodyBytes) ?? const {});
  }

  /// Creates an upload session and sends [length] bytes in fragments that
  /// [read] supplies. A fragment the session already has (416) or a broken
  /// connection makes it ask the session where it stands and go on from
  /// there, three times at most.
  ///
  /// The last fragment sent again after its answer was lost finds the session
  /// gone, because the file is complete. Without [ifMatch], a file at [length]
  /// bytes is then this upload's, since keys are unique per file or per batch.
  Future<ObjectInfo> _sessionUpload(
    String key,
    int length,
    Future<Uint8List> Function(int at, int length) read, {
    bool ifNoneMatch = false,
    String? ifMatch,
    AbortSignal? abort,
    void Function(int bytes)? onSent,
    void Function(int at)? onResume,
  }) async {
    final conditional = ifNoneMatch || ifMatch != null;
    final created = await _send(
      'POST',
      '${_item(_pathOf(key))}/createUploadSession',
      headers: {
        'content-type': 'application/json',
        'if-match': ?ifMatch,
      },
      body: Uint8List.fromList(utf8.encode(jsonEncode({
        'item': {
          '@microsoft.graph.conflictBehavior': ifNoneMatch ? 'fail' : 'replace',
        },
      }))),
      abort: abort,
    );
    if (!_ok(created.statusCode)) {
      if (ifMatch != null && created.statusCode == 404) {
        throw PreconditionFailed(key);
      }
      throw _error(created.statusCode, created.bodyBytes, key,
          conditional: conditional);
    }
    final url = _json(created.bodyBytes)?['uploadUrl'];
    if (url is! String || url.isEmpty) {
      throw StoreException('upload session without a URL', key: key);
    }
    var at = 0;
    var resumes = 0;
    try {
      while (true) {
        if (abort != null && abort.aborted) throw const WriteAborted();
        final n = min(fragmentSize, length - at);
        final bytes = await read(at, n);
        if (bytes.length != n) {
          throw StoreException('source ended early',
              code: 'SizeMismatch', key: key);
        }
        final last = at + n == length;
        var attempts = 0;
        http.Response res;
        try {
          res = await _send(
            'PUT',
            url,
            headers: {'content-range': 'bytes $at-${at + n - 1}/$length'},
            body: bytes,
            authorized: false,
            abort: abort,
            onSent: onSent,
            onAttempt: (a) => attempts = a,
          );
        } on StoreNetworkFailure {
          if (resumes++ >= 3) rethrow;
          final int? expected;
          try {
            expected = await _nextExpected(url, key);
          } on StoreException catch (e) {
            if (last && ifMatch == null && e.code == 'NoSuchUpload') {
              final there = await head(key);
              if (there != null && there.size == length) return there;
            }
            rethrow;
          }
          at = expected ?? at;
          onResume?.call(at);
          continue;
        }
        if (res.statusCode == 202) {
          at = parseNextExpected(res.bodyBytes) ?? at + n;
          continue;
        }
        if (res.statusCode == 200 || res.statusCode == 201) {
          final info = _info(key, _json(res.bodyBytes) ?? const {});
          if (info.size != length) {
            throw StoreException('stored size differs from the upload',
                code: 'SizeMismatch', key: key);
          }
          return info;
        }
        if (res.statusCode == 416 && resumes++ < 3) {
          at = await _nextExpected(url, key) ?? at + n;
          onResume?.call(at);
          continue;
        }
        if (res.statusCode == 404) {
          if (last && ifMatch == null && attempts > 1) {
            final there = await head(key);
            if (there != null && there.size == length) return there;
          }
          throw StoreException('upload session expired',
              statusCode: 404, code: 'NoSuchUpload', key: key);
        }
        throw _error(res.statusCode, res.bodyBytes, key,
            conditional: conditional);
      }
    } on Object {
      unawaited(_send('DELETE', url, authorized: false)
          .then((_) {}, onError: (Object _) {}));
      rethrow;
    }
  }

  Future<int?> _nextExpected(String uploadUrl, String key) async {
    final res = await _send('GET', uploadUrl, authorized: false);
    if (res.statusCode == 404) {
      throw StoreException('upload session expired',
          statusCode: 404, code: 'NoSuchUpload', key: key);
    }
    if (!_ok(res.statusCode)) return null;
    return parseNextExpected(res.bodyBytes);
  }

  @override
  Future<ObjectInfo> putStream(
    String key,
    int length,
    Stream<List<int>> Function(int start) open, {
    bool ifNoneMatch = false,
    AbortSignal? abort,
    void Function(int bytes)? onSent,
  }) async {
    if (length > _maxObjectBytes) {
      throw StoreException('object too large for OneDrive',
          code: 'EntityTooLarge', key: key);
    }
    if (length == 0) {
      return put(key, Uint8List(0), ifNoneMatch: ifNoneMatch);
    }
    var reader = ChunkReader(open(0));
    var position = 0;
    try {
      return await _sessionUpload(
        key,
        length,
        (at, n) async {
          if (at != position) {
            await reader.cancel();
            reader = ChunkReader(open(at));
            position = at;
          }
          final bytes = await reader.read(n);
          position += bytes.length;
          if (position == length && await reader.hasMore()) {
            throw StoreException('stream ran long',
                code: 'SizeMismatch', key: key);
          }
          return bytes;
        },
        ifNoneMatch: ifNoneMatch,
        abort: abort,
        onSent: onSent,
      );
    } finally {
      await reader.cancel();
    }
  }

  @override
  Future<ObjectInfo> copy(
    String fromKey,
    String toKey, {
    int? size,
    bool publicRead = false,
  }) async {
    if (publicRead) {
      checkPublicKey(toKey);
      throw StoreException('OneDrive has no public objects',
          code: 'NotImplemented', key: toKey);
    }
    final source = await head(fromKey);
    if (source == null) throw ObjectNotFound(fromKey);
    if (source.size <= simpleUploadMax) {
      return put(toKey, await get(fromKey));
    }
    return putStream(
      toKey,
      source.size,
      (start) => Stream.fromFuture(getStream(fromKey, start: start))
          .asyncExpand((s) => s),
    );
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

  /// The pre-authenticated URL Graph redirects `/content` to.
  Future<(String?, http.Response?)> _contentLocation(String key) async {
    final res = await _send('GET', '${_item(_pathOf(key))}/content');
    if (res.statusCode == 302 || res.statusCode == 301 ||
        res.statusCode == 307) {
      final location = res.headers['location'];
      if (location == null) {
        throw StoreException('download redirect without a location', key: key);
      }
      return (location, null);
    }
    if (_ok(res.statusCode)) return (null, res);
    throw _error(res.statusCode, res.bodyBytes, key);
  }

  @override
  Future<Uint8List> get(String key, {int? start, int? end}) async {
    final (location, direct) = await _contentLocation(key);
    if (direct != null) {
      return start == null && end == null
          ? direct.bodyBytes
          : _slice(direct.bodyBytes, start, end);
    }
    return _download(location!, key, start, end);
  }

  Future<Uint8List> _download(String url, String key, int? start, int? end) async {
    final range = _range(start, end);
    final res = await _send('GET', url,
        headers: {'range': ?range}, authorized: false);
    if (res.statusCode == 416) {
      throw StoreException('range not satisfiable', statusCode: 416, key: key);
    }
    if (!_ok(res.statusCode)) throw _error(res.statusCode, res.bodyBytes, key);
    if (range != null && res.statusCode == 200) {
      return _slice(res.bodyBytes, start, end);
    }
    return res.bodyBytes;
  }

  @override
  Future<ObjectData> getWithInfo(String key, {int? start, int? end}) async {
    final res = await _send('GET', _item(_pathOf(key)));
    if (!_ok(res.statusCode)) throw _error(res.statusCode, res.bodyBytes, key);
    final m = _json(res.bodyBytes);
    final url = m?['@microsoft.graph.downloadUrl'];
    if (m == null || m['file'] == null || url is! String) {
      throw ObjectNotFound(key);
    }
    final whole = _info(key, m);
    final bytes = await _download(url, key, start, end);
    return ObjectData(
      bytes: bytes,
      info: ObjectInfo(
        key: key,
        size: bytes.length,
        etag: whole.etag,
        lastModified: whole.lastModified,
      ),
    );
  }

  @override
  Future<Stream<List<int>>> getStream(String key, {int? start, int? end}) async {
    final (location, direct) = await _contentLocation(key);
    if (direct != null) {
      final bytes = start == null && end == null
          ? direct.bodyBytes
          : _slice(direct.bodyBytes, start, end);
      return Stream.value(bytes);
    }
    final range = _range(start, end);
    final (res, body) = await _http.sendStreamed(ProviderRequest(
      'GET',
      Uri.parse(location!),
      headers: {'range': ?range},
      authorized: false,
    ));
    if (!_ok(res.statusCode)) {
      if (res.statusCode == 416) {
        throw StoreException('range not satisfiable', statusCode: 416, key: key);
      }
      throw _error(res.statusCode, body ?? const [], key);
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
    final res = await _send('GET', '${_item(_pathOf(key))}?$_select');
    if (res.statusCode == 404) return null;
    if (!_ok(res.statusCode)) throw _error(res.statusCode, res.bodyBytes, key);
    final m = _json(res.bodyBytes);
    if (m == null || m['file'] == null) return null;
    return _info(key, m);
  }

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

  Future<List<TreeEntry>> _children(String folderKey) async {
    var url = folderKey.isEmpty
        ? '$_root/children?\$top=1000&$_select'
        : '${_item(_pathOf(folderKey))}/children?\$top=1000&$_select';
    final out = <TreeEntry>[];
    while (true) {
      final res = await _send('GET', url);
      if (res.statusCode == 404) return out;
      if (!_ok(res.statusCode)) throw _error(res.statusCode, res.bodyBytes, null);
      final page = parseOneDriveChildren(res.bodyBytes, folderKey);
      out.addAll(page.$1);
      final next = page.$2;
      if (next == null) return out;
      url = next;
    }
  }

  // ---------------------------------------------------------------- deletes

  @override
  Future<void> delete(String key) async {
    final res = await _send('DELETE', _item(_pathOf(key)));
    if (_ok(res.statusCode) || res.statusCode == 404) return;
    throw _error(res.statusCode, res.bodyBytes, key);
  }

  /// JSON batches of 20 deletes, the most Graph takes in one. Answers that ask
  /// for a wait inside a batch are sent again after it.
  @override
  Future<void> deleteMany(List<String> keys) async {
    for (var i = 0; i < keys.length; i += 20) {
      var pending = keys.sublist(i, min(i + 20, keys.length));
      for (var round = 0; pending.isNotEmpty; round++) {
        final res = await _send(
          'POST',
          '$_graph/\$batch',
          headers: const {'content-type': 'application/json'},
          body: Uint8List.fromList(utf8.encode(jsonEncode({
            'requests': [
              for (var j = 0; j < pending.length; j++)
                {
                  'id': '$j',
                  'method': 'DELETE',
                  'url': '/me/drive/special/approot:/${_pathOf(pending[j])}:',
                },
            ],
          }))),
        );
        if (!_ok(res.statusCode)) {
          throw _error(res.statusCode, res.bodyBytes, null);
        }
        final answers = parseOneDriveBatch(res.bodyBytes);
        final again = <String>[];
        Duration? wait;
        for (var j = 0; j < pending.length; j++) {
          final a = answers['$j'];
          if (a == null) {
            again.add(pending[j]);
            continue;
          }
          final status = a.$1;
          if (_ok(status) || status == 404) continue;
          if (status == 429 || status >= 500) {
            again.add(pending[j]);
            final after = ProviderHttp.retryAfter(a.$2);
            if (after != null && (wait == null || after > wait)) wait = after;
            continue;
          }
          throw _error(status, const [], pending[j]);
        }
        if (again.isNotEmpty && round >= 3) {
          throw StoreUnavailable('OneDrive kept asking to wait',
              statusCode: 429, code: 'throttled');
        }
        if (again.isNotEmpty) {
          await Future<void>.delayed(
              wait ?? Duration(milliseconds: 500 * (round + 1)));
        }
        pending = again;
      }
    }
  }

  // ------------------------------------------------------------------ space

  /// The drive's quota. Null when the app folder permission does not reach
  /// the drive's properties.
  @override
  Future<StoreSpace?> space() async {
    final res = await _send('GET', '$_graph/me/drive?\$select=quota');
    if (res.statusCode == 403 || res.statusCode == 401) return null;
    if (!_ok(res.statusCode)) throw _error(res.statusCode, res.bodyBytes, null);
    return parseOneDriveQuota(res.bodyBytes);
  }

  // -------------------------------------------------------------- multipart

  StoreException _noMultipart(String key) => StoreException(
      'OneDrive takes large files in order only; use putStream',
      code: 'NotImplemented',
      key: key);

  @override
  Future<String> createMultipartUpload(String key) async =>
      throw _noMultipart(key);

  @override
  Future<PartEtag> uploadPart(
    String key,
    String uploadId,
    int partNumber,
    Uint8List bytes,
  ) async =>
      throw _noMultipart(key);

  @override
  Future<ObjectInfo> completeMultipartUpload(
    String key,
    String uploadId,
    List<PartEtag> parts,
  ) async =>
      throw _noMultipart(key);

  @override
  Future<void> abortMultipartUpload(String key, String uploadId) async {}
}

/// One page of `children`: the entries under their decoded keys, and the next
/// page's URL. Members whose names [StoreNames] did not make are left out.
(List<TreeEntry>, String?) parseOneDriveChildren(
  List<int> body,
  String folderKey,
) {
  Object? json;
  try {
    json = jsonDecode(utf8.decode(body));
  } on FormatException {
    throw StoreException('listing was not JSON');
  }
  if (json is! Map || json['value'] is! List) {
    throw StoreException('listing was not a listing');
  }
  final out = <TreeEntry>[];
  for (final v in json['value'] as List) {
    if (v is! Map) continue;
    final name = v['name'];
    if (name is! String) continue;
    final segment = StoreNames.decodeSegment(name);
    if (segment == null) continue;
    final key = folderKey.isEmpty ? segment : '$folderKey/$segment';
    final size = (v['size'] as num?)?.toInt() ?? 0;
    final folder = v['folder'];
    if (folder is Map) {
      final count = (folder['childCount'] as num?)?.toInt();
      out.add(TreeEntry.folder(
        key,
        nonEmpty: size > 0 ? true : (count == 0 ? false : null),
      ));
      continue;
    }
    if (v['file'] == null) continue;
    out.add(TreeEntry.file(
      key,
      ObjectInfo(
        key: key,
        size: size,
        etag: v['eTag'] as String?,
        lastModified: DateTime.tryParse('${v['lastModifiedDateTime'] ?? ''}'),
      ),
    ));
  }
  final next = json['@odata.nextLink'];
  return (out, next is String && next.isNotEmpty ? next : null);
}

/// The start of the first range an upload session still expects.
int? parseNextExpected(List<int> body) {
  Object? json;
  try {
    json = jsonDecode(utf8.decode(body));
  } on FormatException {
    return null;
  }
  if (json is! Map) return null;
  final ranges = json['nextExpectedRanges'];
  if (ranges is! List || ranges.isEmpty) return null;
  final first = '${ranges.first}';
  return int.tryParse(first.split('-').first);
}

/// `$batch` answers by request id: status and `Retry-After`.
Map<String, (int, String?)> parseOneDriveBatch(List<int> body) {
  Object? json;
  try {
    json = jsonDecode(utf8.decode(body));
  } on FormatException {
    throw StoreException('batch answer was not JSON');
  }
  if (json is! Map || json['responses'] is! List) {
    throw StoreException('batch answer was not a batch answer');
  }
  final out = <String, (int, String?)>{};
  for (final r in json['responses'] as List) {
    if (r is! Map) continue;
    final id = '${r['id']}';
    final status = (r['status'] as num?)?.toInt() ?? 0;
    final headers = r['headers'];
    String? after;
    if (headers is Map) {
      for (final e in headers.entries) {
        if ('${e.key}'.toLowerCase() == 'retry-after') after = '${e.value}';
      }
    }
    out[id] = (status, after);
  }
  return out;
}

/// The drive's `quota`: used and remaining bytes.
StoreSpace? parseOneDriveQuota(List<int> body) {
  Object? json;
  try {
    json = jsonDecode(utf8.decode(body));
  } on FormatException {
    return null;
  }
  if (json is! Map || json['quota'] is! Map) return null;
  final q = json['quota'] as Map;
  final used = (q['used'] as num?)?.toInt();
  final remaining = (q['remaining'] as num?)?.toInt();
  if (used == null && remaining == null) return null;
  return StoreSpace(usedBytes: used, freeBytes: remaining);
}
