import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:http/http.dart' as http;

import 'oauth.dart';
import 'object_store.dart';
import 'provider_http.dart';
import 'store_capabilities.dart';
import 'store_names.dart';
import 'tree_listing.dart';

/// A Dropbox app folder and the sign-in to it. Holds a refresh token: it lives
/// in the platform keychain or sealed in the library, never in a log line.
class DropboxConfig {
  const DropboxConfig({
    required this.clientId,
    required this.refreshToken,
    this.accountId,
  });

  factory DropboxConfig.fromJson(Map<String, dynamic> json) => DropboxConfig(
        clientId: json['clientId'] as String,
        refreshToken: json['refreshToken'] as String,
        accountId: json['accountId'] as String?,
      );

  /// The app key, public by design for a PKCE client.
  final String clientId;
  final String refreshToken;

  /// Dropbox's `account_id`, which tells one account from another.
  final String? accountId;

  Map<String, dynamic> toJson() => {
        'clientId': clientId,
        'refreshToken': refreshToken,
        'accountId': ?accountId,
      };

  @override
  String toString() =>
      'DropboxConfig(app: $clientId, account: ${accountId ?? '-'}, '
      'refreshToken: <redacted>)';
}

/// [ObjectStore] on the app folder of a Dropbox app with scoped access (API v2).
///
/// Keys map to paths under the app folder through [StoreNames], so every name
/// is lower case and Dropbox's case-insensitive paths cannot fold two keys
/// into one. Writes are conditional through Dropbox's write modes with
/// `strict_conflict`: `add` for `If-None-Match`, `update` with the file's
/// `rev`, which is its [ObjectInfo.etag], for `If-Match`.
///
/// A listing asks for the whole subtree under the prefix's folder
/// (`list_folder`, recursive) and cuts S3 pages from it in key order. Multipart
/// uploads are concurrent upload sessions, which take parts in any order at an
/// offset of their own; the offset needs every part but the last to be
/// [partSize] long, which [capabilities] says.
///
/// 429 and 5xx are retried with backoff, honouring `Retry-After`. An expired
/// access token is renewed with the refresh token and the request sent again.
class DropboxObjectStore
    implements ObjectStore, DescribedStore, StreamingWrites, ServerClock {
  DropboxObjectStore(
    this.config, {
    http.Client? client,
    OAuthSession? session,
    void Function(String refreshToken)? onRefreshToken,
    this.timeout = const Duration(seconds: 60),
    int maxAttempts = 4,
    Random? random,
    this.deletePollInterval = const Duration(milliseconds: 500),
  })  : _client = client ?? http.Client(),
        _ownsClient = client == null {
    _session = session ??
        OAuthSession(
          tokenEndpoint: OAuthEndpoints.dropbox.token,
          clientId: config.clientId,
          refreshToken: config.refreshToken,
          onRefreshToken: onRefreshToken,
          client: _client,
        );
    _http = ProviderHttp(
      client: _client,
      bearer: ({bool refresh = false}) =>
          _session.accessToken(refresh: refresh),
      isExpiredToken: (status, body) {
        final text = utf8.decode(body, allowMalformed: true);
        return text.contains('expired_access_token') ||
            text.contains('invalid_access_token');
      },
      timeout: timeout,
      maxAttempts: maxAttempts,
      random: random,
      onSuccess: _clock.observe,
    );
  }

  final DropboxConfig config;
  final Duration timeout;
  final Duration deletePollInterval;
  final http.Client _client;
  final bool _ownsClient;
  late final OAuthSession _session;
  late final ProviderHttp _http;
  final _clock = ServerTimeTracker();
  final _stash = SortedListingStash();

  /// Every part of a multipart upload but the last is this long: a multiple
  /// of the 4 MiB Dropbox's concurrent sessions need, and the 8 MiB the
  /// upload pipeline and the mirror engine use.
  static const partSize = 8 * 1024 * 1024;

  /// Largest body Dropbox takes in one request.
  static const _maxRequestBytes = 150 * 1024 * 1024;
  static const _streamPiece = 32 * 1024 * 1024;
  static const _maxSessionBytes = (1 << 41) - (1 << 22);

  static final _api = Uri.parse('https://api.dropboxapi.com/2/');
  static final _content = Uri.parse('https://content.dropboxapi.com/2/');

  void close() {
    if (_ownsClient) _client.close();
  }

  @override
  int? get serverTimeOffsetMs => _clock.offsetMs;

  @override
  StoreCapabilities get capabilities => const StoreCapabilities(
        conditionalCreate: true,
        conditionalReplace: true,
        multipartUpload: true,
        partSize: partSize,
        minPartBytes: partSize,
        maxParts: _maxSessionBytes ~/ partSize,
        streamingUpload: true,
        maxObjectBytes: _maxSessionBytes,
        // An upload session can be used for 7 days after its start.
        multipartLifetime: Duration(days: 7),
      );

  // -------------------------------------------------------------- transport

  static String _path(String key) => '/${StoreNames.encodeKey(key)}';

  /// The ASCII-only JSON Dropbox wants in a header.
  static String _arg(Object args) => jsonEncode(args).replaceAllMapped(
        RegExp(r'[^\x20-\x7e]'),
        (m) => '\\u${m[0]!.codeUnitAt(0).toRadixString(16).padLeft(4, '0')}',
      );

  Future<http.Response> _rpc(String route, Object? args) => _http.send(
        ProviderRequest('POST', _api.resolve(route),
            headers: const {'content-type': 'application/json'},
            body: Uint8List.fromList(utf8.encode(jsonEncode(args)))),
      );

  Future<http.Response> _upload(
    String route,
    Object args,
    Uint8List body, {
    void Function(int attempt)? onAttempt,
    AbortSignal? abort,
    void Function(int bytes)? onSent,
  }) =>
      _http.send(
        ProviderRequest('POST', _content.resolve(route),
            headers: {
              'content-type': 'application/octet-stream',
              'dropbox-api-arg': _arg(args),
            },
            body: body),
        onAttempt: onAttempt,
        abort: abort,
        onSent: onSent,
      );

  static Map<String, dynamic>? _json(List<int> body) {
    if (body.isEmpty) return null;
    try {
      final v = jsonDecode(utf8.decode(body));
      return v is Map<String, dynamic> ? v : null;
    } on FormatException {
      return null;
    }
  }

  /// The error's tags from `error_summary`, such as `path/conflict/file`,
  /// without the trailing marker Dropbox appends.
  static String _summary(Map<String, dynamic>? json) {
    final s = json?['error_summary'];
    if (s is! String) return '';
    final tags = <String>[];
    for (final t in s.split('/')) {
      if (t.isEmpty || t.startsWith('.')) break;
      tags.add(t);
    }
    return tags.join('/');
  }

  StoreException _error(
    http.Response res,
    String? key, {
    bool conditional = false,
  }) {
    final status = res.statusCode;
    final json = _json(res.bodyBytes);
    final summary = _summary(json);
    final code = summary.isEmpty ? 'Http$status' : summary;
    if (status == 401) {
      final tag = (json?['error'] is Map) ? json!['error']['.tag'] : null;
      return StoreAuthFailure('Dropbox refused the sign-in',
          statusCode: status, code: tag is String ? tag : code);
    }
    if (status == 403) {
      return StoreAuthFailure('Dropbox refused access',
          statusCode: status, code: code);
    }
    if (status == 429 || status >= 500) {
      return StoreUnavailable('Dropbox asked to try again',
          statusCode: status, code: code, key: key);
    }
    if (status == 409) {
      if (summary.contains('insufficient_space')) {
        return StoreFull(key ?? '', statusCode: status, code: code);
      }
      if (summary.contains('lookup_failed/not_found') ||
          summary.startsWith('not_found')) {
        return StoreException('no such upload',
            statusCode: status, code: 'NoSuchUpload', key: key);
      }
      if (summary.contains('not_found') && key != null) {
        return ObjectNotFound(key);
      }
      if (summary.contains('conflict') && key != null && conditional) {
        return PreconditionFailed(key);
      }
      if (summary.contains('disallowed_name') ||
          summary.contains('malformed_path')) {
        return StoreException('Dropbox refused the name',
            statusCode: status, code: 'InvalidKey', key: key);
      }
      if (summary.contains('too_many_write_operations')) {
        return StoreUnavailable('Dropbox asked to try again',
            statusCode: status, code: code, key: key);
      }
    }
    return StoreException('request failed',
        statusCode: status, code: code, key: key);
  }

  static bool _ok(int s) => s >= 200 && s < 300;

  ObjectInfo _info(String key, Map<String, dynamic> m) => ObjectInfo(
        key: key,
        size: (m['size'] as num?)?.toInt() ?? 0,
        etag: m['rev'] as String?,
        lastModified: DateTime.tryParse('${m['server_modified'] ?? ''}'),
      );

  /// Dropbox's content hash: SHA-256 over the SHA-256 of each 4 MiB block.
  static String contentHash(Uint8List bytes) {
    const block = 4 * 1024 * 1024;
    final digests = BytesBuilder(copy: false);
    for (var at = 0; at < bytes.length; at += block) {
      digests.add(crypto.sha256
          .convert(Uint8List.sublistView(bytes, at, min(at + block, bytes.length)))
          .bytes);
    }
    return crypto.sha256.convert(digests.takeBytes()).toString();
  }

  static Object _mode({required bool ifNoneMatch, String? ifMatch}) {
    if (ifNoneMatch) return 'add';
    if (ifMatch != null) {
      return {'.tag': 'update', 'update': normalizeEtag(ifMatch)};
    }
    return 'overwrite';
  }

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
    final path = _path(key);
    if (publicRead) {
      checkPublicKey(key);
      throw StoreException('Dropbox has no public objects',
          code: 'NotImplemented', key: key);
    }
    final conditional = ifNoneMatch || ifMatch != null;
    if (bytes.length > _maxRequestBytes) {
      if (ifMatch != null) throw UnsupportedCondition(key);
      return putStream(
        key,
        bytes.length,
        (start) => Stream.value(Uint8List.sublistView(bytes, start)),
        ifNoneMatch: ifNoneMatch,
      );
    }
    final hash = contentHash(bytes);
    var attempts = 0;
    final res = await _upload(
      'files/upload',
      {
        'path': path,
        'mode': _mode(ifNoneMatch: ifNoneMatch, ifMatch: ifMatch),
        'autorename': false,
        'mute': true,
        'strict_conflict': conditional,
        'content_hash': hash,
      },
      bytes,
      onAttempt: (n) => attempts = n,
    );
    if (_ok(res.statusCode)) {
      return _info(key, _json(res.bodyBytes) ?? const {});
    }
    final error = _error(res, key, conditional: conditional);
    if (error is PreconditionFailed && attempts > 1) {
      // The first attempt may have landed with its answer lost: then the file
      // holds exactly these bytes.
      final now = await _metadata(key);
      if (now != null && now['content_hash'] == hash) return _info(key, now);
    }
    if (error is ObjectNotFound && ifMatch != null) {
      throw PreconditionFailed(key);
    }
    throw error;
  }

  Future<Map<String, dynamic>?> _metadata(String key) async {
    final res = await _rpc('files/get_metadata', {'path': _path(key)});
    if (_ok(res.statusCode)) {
      final m = _json(res.bodyBytes);
      if (m == null || m['.tag'] != 'file') return null;
      return m;
    }
    final error = _error(res, key);
    if (error is ObjectNotFound) return null;
    throw error;
  }

  @override
  Future<ObjectInfo?> head(String key) async {
    final m = await _metadata(key);
    return m == null ? null : _info(key, m);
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
      throw StoreException('Dropbox has no public objects',
          code: 'NotImplemented', key: toKey);
    }
    final args = {
      'from_path': _path(fromKey),
      'to_path': _path(toKey),
      'autorename': false,
      'allow_ownership_transfer': false,
    };
    for (var round = 0;; round++) {
      final res = await _rpc('files/copy_v2', args);
      if (_ok(res.statusCode)) {
        final m = _json(res.bodyBytes)?['metadata'];
        return _info(toKey, m is Map<String, dynamic> ? m : const {});
      }
      final summary = _summary(_json(res.bodyBytes));
      if (res.statusCode == 409 && summary.startsWith('from_lookup')) {
        throw ObjectNotFound(fromKey);
      }
      // A copy over an existing key replaces it, as on S3. Dropbox only
      // copies to a free path, so the target goes first; not atomic.
      if (res.statusCode == 409 && summary.startsWith('to/conflict') &&
          round == 0) {
        await delete(toKey);
        continue;
      }
      throw _error(res, toKey);
    }
  }

  static String? _rangeHeader(int? start, int? end) {
    if (start == null && end == null) return null;
    return 'bytes=${start ?? 0}-${end ?? ''}';
  }

  ProviderRequest _download(String key, int? start, int? end) =>
      ProviderRequest('POST', _content.resolve('files/download'), headers: {
        'dropbox-api-arg': _arg({'path': _path(key)}),
        'range': ?_rangeHeader(start, end),
      });

  @override
  Future<Uint8List> get(String key, {int? start, int? end}) async =>
      (await getWithInfo(key, start: start, end: end)).bytes;

  @override
  Future<ObjectData> getWithInfo(String key, {int? start, int? end}) async {
    final res = await _http.send(_download(key, start, end));
    if (res.statusCode == 416) {
      throw StoreException('range not satisfiable', statusCode: 416, key: key);
    }
    if (!_ok(res.statusCode)) throw _error(res, key);
    final meta = _json(utf8.encode(res.headers['dropbox-api-result'] ?? ''));
    var bytes = res.bodyBytes;
    if (res.statusCode == 200 && (start != null || end != null)) {
      bytes = _slice(bytes, start, end);
    }
    final whole = meta == null ? null : _info(key, meta);
    return ObjectData(
      bytes: bytes,
      info: ObjectInfo(
        key: key,
        size: bytes.length,
        etag: whole?.etag,
        lastModified: whole?.lastModified,
      ),
    );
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
  Future<Stream<List<int>>> getStream(String key, {int? start, int? end}) async {
    final (res, body) = await _http.sendStreamed(_download(key, start, end));
    if (!_ok(res.statusCode)) {
      if (res.statusCode == 416) {
        throw StoreException('range not satisfiable', statusCode: 416, key: key);
      }
      throw _error(
        http.Response.bytes(body ?? Uint8List(0), res.statusCode,
            headers: res.headers),
        key,
      );
    }
    final stream = answerBody(res.stream, timeout);
    if (res.statusCode == 200 && (start != null || end != null)) {
      final all = await http.ByteStream(stream).toBytes();
      return Stream.value(_slice(all, start, end));
    }
    return stream;
  }

  // --------------------------------------------------------------- listing

  @override
  Future<ListPage> list({
    required String prefix,
    String? startAfter,
    int maxKeys = 1000,
    String? delimiter,
  }) async {
    final sorted = _stash.take(prefix, delimiter, startAfter) ??
        await _subtree(_rootOf(prefix));
    final page = pageFromSorted(sorted,
        prefix: prefix,
        startAfter: startAfter,
        maxKeys: maxKeys,
        delimiter: delimiter);
    _stash.keep(prefix, delimiter, page, sorted);
    return page;
  }

  static String _rootOf(String prefix) {
    final slash = prefix.lastIndexOf('/');
    return slash < 0 ? '' : prefix.substring(0, slash);
  }

  /// Every file under [folderKey], sorted by key.
  Future<List<ObjectInfo>> _subtree(String folderKey) async {
    final out = <ObjectInfo>[];
    var res = await _rpc('files/list_folder', {
      'path': folderKey.isEmpty ? '' : _path(folderKey),
      'recursive': true,
      'limit': 2000,
      'include_deleted': false,
      'include_non_downloadable_files': false,
    });
    while (true) {
      if (!_ok(res.statusCode)) {
        final error = _error(res, folderKey.isEmpty ? '' : folderKey);
        if (error is ObjectNotFound ||
            _summary(_json(res.bodyBytes)).contains('not_folder')) {
          return out;
        }
        throw error;
      }
      final json = _json(res.bodyBytes);
      if (json == null || json['entries'] is! List) {
        throw StoreException('listing was not a listing');
      }
      for (final e in json['entries'] as List) {
        if (e is! Map<String, dynamic> || e['.tag'] != 'file') continue;
        final display = (e['path_display'] ?? e['path_lower']) as String?;
        if (display == null || !display.startsWith('/')) continue;
        final key = StoreNames.decodePath(display.substring(1));
        if (key == null) continue;
        out.add(_info(key, e));
      }
      if (json['has_more'] != true) break;
      final cursor = json['cursor'];
      if (cursor is! String) {
        throw StoreException('listing truncated without a cursor');
      }
      res = await _rpc('files/list_folder/continue', {'cursor': cursor});
    }
    out.sort((a, b) => compareObjectKeys(a.key, b.key));
    return out;
  }

  // ---------------------------------------------------------------- deletes

  @override
  Future<void> delete(String key) async {
    final res = await _rpc('files/delete_v2', {'path': _path(key)});
    if (_ok(res.statusCode)) return;
    final error = _error(res, key);
    if (error is ObjectNotFound) return;
    throw error;
  }

  @override
  Future<void> deleteMany(List<String> keys) async {
    for (var i = 0; i < keys.length; i += 1000) {
      await _deleteBatch(keys.sublist(i, min(i + 1000, keys.length)));
    }
  }

  Future<void> _deleteBatch(List<String> keys) async {
    if (keys.isEmpty) return;
    var res = await _rpc('files/delete_batch', {
      'entries': [
        for (final k in keys) {'path': _path(k)},
      ],
    });
    if (!_ok(res.statusCode)) throw _error(res, null);
    var json = _json(res.bodyBytes);
    final deadline = DateTime.now().add(const Duration(minutes: 2));
    var wait = deletePollInterval;
    final job = json?['async_job_id'];
    while (json?['.tag'] == 'async_job_id' || json?['.tag'] == 'in_progress') {
      if (job is! String) throw StoreException('delete job without an id');
      if (DateTime.now().isAfter(deadline)) {
        throw StoreUnavailable('delete job still running', code: 'in_progress');
      }
      await Future<void>.delayed(wait);
      wait = Duration(milliseconds: min(wait.inMilliseconds * 2, 5000));
      res = await _rpc('files/delete_batch/check', {'async_job_id': job});
      if (!_ok(res.statusCode)) throw _error(res, null);
      json = _json(res.bodyBytes);
    }
    if (json?['.tag'] == 'failed') {
      throw StoreException('delete batch failed', code: 'delete_batch_failed');
    }
    final entries = json?['entries'];
    if (json?['.tag'] != 'complete' || entries is! List) {
      throw StoreException('delete batch answered nothing usable');
    }
    final failed = <String>[];
    for (final e in entries) {
      if (e is! Map || e['.tag'] != 'failure') continue;
      final reason = jsonEncode(e['failure']);
      if (reason.contains('not_found')) continue;
      failed.add(reason.contains('too_many_write_operations')
          ? 'too_many_write_operations'
          : 'failure');
    }
    if (failed.isNotEmpty) {
      if (failed.every((f) => f == 'too_many_write_operations')) {
        throw StoreUnavailable('${failed.length} of ${keys.length} deletes '
            'met contention', code: 'too_many_write_operations');
      }
      throw StoreException('${failed.length} of ${keys.length} deletes failed',
          code: failed.first);
    }
  }

  // ------------------------------------------------------------------ space

  @override
  Future<StoreSpace?> space() async {
    final res = await _rpc('users/get_space_usage', null);
    if (!_ok(res.statusCode)) throw _error(res, null);
    return parseDropboxSpace(res.bodyBytes);
  }

  // -------------------------------------------------------------- multipart

  @override
  Future<String> createMultipartUpload(String key) async {
    StoreNames.encodeKey(key);
    final res = await _upload('files/upload_session/start',
        {'close': false, 'session_type': 'concurrent'}, Uint8List(0));
    if (!_ok(res.statusCode)) throw _error(res, key);
    final id = _json(res.bodyBytes)?['session_id'];
    if (id is! String || id.isEmpty) {
      throw StoreException('upload session without an id', key: key);
    }
    return 'c$partSize.$id';
  }

  static (int, String) _parseUploadId(String uploadId, String key) {
    final dot = uploadId.indexOf('.');
    final size = dot > 1 && uploadId.startsWith('c')
        ? int.tryParse(uploadId.substring(1, dot))
        : null;
    if (size == null || size <= 0) {
      throw StoreException('no such upload',
          statusCode: 404, code: 'NoSuchUpload', key: key);
    }
    return (size, uploadId.substring(dot + 1));
  }

  /// A part's ETag records its number and length, which the completion needs
  /// to know where the file ends.
  static String _partTag(int n, int length) => '"dbx-$n-$length"';

  static int? _partLength(PartEtag p) {
    final m = RegExp(r'^dbx-(\d+)-(\d+)$').firstMatch(normalizeEtag(p.etag));
    if (m == null || int.parse(m.group(1)!) != p.partNumber) return null;
    return int.parse(m.group(2)!);
  }

  @override
  Future<PartEtag> uploadPart(
    String key,
    String uploadId,
    int partNumber,
    Uint8List bytes,
  ) async {
    final (size, session) = _parseUploadId(uploadId, key);
    if (partNumber < 1 || bytes.length > size) {
      throw StoreException('part does not fit this store\'s part size',
          statusCode: 400, code: 'InvalidPart', key: key);
    }
    final last = bytes.length < size;
    var attempts = 0;
    final res = await _upload(
      'files/upload_session/append_v2',
      {
        'cursor': {'session_id': session, 'offset': (partNumber - 1) * size},
        'close': last,
      },
      bytes,
      onAttempt: (n) => attempts = n,
    );
    if (_ok(res.statusCode)) return PartEtag(partNumber, _partTag(partNumber, bytes.length));
    final summary = _summary(_json(res.bodyBytes));
    // An attempt whose answer was lost may have appended the part; the retry
    // then meets its own data.
    if (attempts > 1 &&
        (summary.contains('incorrect_offset') ||
            summary.contains('closed') ||
            summary.contains('concurrent_session_invalid_offset'))) {
      return PartEtag(partNumber, _partTag(partNumber, bytes.length));
    }
    if (res.statusCode == 409 && !summary.startsWith('not_found')) {
      throw StoreException('Dropbox refused the part',
          statusCode: 409, code: 'InvalidPart', key: key);
    }
    throw _error(res, key);
  }

  @override
  Future<ObjectInfo> completeMultipartUpload(
    String key,
    String uploadId,
    List<PartEtag> parts,
  ) async {
    final (size, session) = _parseUploadId(uploadId, key);
    final ordered = [...parts]
      ..sort((a, b) => a.partNumber.compareTo(b.partNumber));
    var total = 0;
    for (var i = 0; i < ordered.length; i++) {
      final length = _partLength(ordered[i]);
      final isLast = i == ordered.length - 1;
      if (length == null ||
          ordered[i].partNumber != i + 1 ||
          (!isLast && length != size) ||
          length > size) {
        throw StoreException('invalid part',
            statusCode: 400, code: 'InvalidPart', key: key);
      }
      total += length;
    }
    if (ordered.isEmpty || _partLength(ordered.last) == size) {
      // The last part was full and went without `close`; a concurrent session
      // has to be closed before it can finish.
      final res = await _upload(
        'files/upload_session/append_v2',
        {
          'cursor': {'session_id': session, 'offset': total},
          'close': true,
        },
        Uint8List(0),
      );
      final summary = _summary(_json(res.bodyBytes));
      if (!_ok(res.statusCode) && !summary.contains('closed')) {
        throw _error(res, key);
      }
    }
    return _finish(key, session, total, ifNoneMatch: false);
  }

  /// A finish sent again after its answer was lost is refused (409): the
  /// session is used up, or with [ifNoneMatch] the file is there. A file at
  /// the upload's size is then this upload's, since keys are unique per file.
  Future<ObjectInfo> _finish(
    String key,
    String session,
    int total, {
    required bool ifNoneMatch,
  }) async {
    var attempts = 0;
    final res = await _upload(
      'files/upload_session/finish',
      {
        'cursor': {'session_id': session, 'offset': total},
        'commit': {
          'path': _path(key),
          'mode': _mode(ifNoneMatch: ifNoneMatch),
          'autorename': false,
          'mute': true,
          'strict_conflict': ifNoneMatch,
        },
      },
      Uint8List(0),
      onAttempt: (n) => attempts = n,
    );
    if (!_ok(res.statusCode)) {
      if (attempts > 1 && res.statusCode == 409) {
        final there = await head(key);
        if (there != null && there.size == total) return there;
      }
      final summary = _summary(_json(res.bodyBytes));
      if (summary.contains('incorrect_offset')) {
        throw StoreException('the upload holds other bytes than its parts',
            statusCode: 409, code: 'InvalidPart', key: key);
      }
      throw _error(res, key, conditional: ifNoneMatch);
    }
    final info = _info(key, _json(res.bodyBytes) ?? const {});
    if (info.size != total) {
      throw StoreException('stored size differs from the parts',
          code: 'SizeMismatch', key: key);
    }
    return info;
  }

  /// Dropbox ends an unfinished upload session by itself after 7 days and
  /// has no call to end one sooner.
  @override
  Future<void> abortMultipartUpload(String key, String uploadId) async {}

  // ------------------------------------------------------------- streaming

  /// A sequential upload session, 32 MiB per request. After a broken
  /// connection the session says where it stands (`incorrect_offset`) and
  /// the stream is opened again from there.
  @override
  Future<ObjectInfo> putStream(
    String key,
    int length,
    Stream<List<int>> Function(int start) open, {
    bool ifNoneMatch = false,
    AbortSignal? abort,
    void Function(int bytes)? onSent,
  }) async {
    StoreNames.encodeKey(key);
    if (length > _maxSessionBytes) {
      throw StoreException('object too large for Dropbox',
          code: 'EntityTooLarge', key: key);
    }
    final start = await _upload(
        'files/upload_session/start', {'close': false}, Uint8List(0),
        abort: abort);
    if (!_ok(start.statusCode)) throw _error(start, key);
    final session = _json(start.bodyBytes)?['session_id'];
    if (session is! String) {
      throw StoreException('upload session without an id', key: key);
    }
    var at = 0;
    var resumes = 0;
    var reader = ChunkReader(open(0));
    try {
      while (at < length) {
        if (abort != null && abort.aborted) throw const WriteAborted();
        final piece = await reader.read(min(_streamPiece, length - at));
        if (piece.isEmpty) {
          throw StoreException('stream ended early',
              code: 'SizeMismatch', key: key);
        }
        try {
          final res = await _upload(
            'files/upload_session/append_v2',
            {
              'cursor': {'session_id': session, 'offset': at},
              'close': false,
            },
            piece,
            abort: abort,
            onSent: onSent,
          );
          if (_ok(res.statusCode)) {
            at += piece.length;
            continue;
          }
          final json = _json(res.bodyBytes);
          final correct = _correctOffset(json);
          if (correct == null || resumes >= 3) throw _error(res, key);
          resumes++;
          at = correct;
        } on StoreNetworkFailure {
          // Sent again from the same offset: if the piece did land, Dropbox
          // answers with the offset it holds and the stream resumes there.
          if (resumes >= 3) rethrow;
          resumes++;
        }
        await reader.cancel();
        reader = ChunkReader(open(at));
      }
      if (await reader.hasMore()) {
        throw StoreException('stream ran long', code: 'SizeMismatch', key: key);
      }
    } finally {
      await reader.cancel();
    }
    return _finish(key, session, length, ifNoneMatch: ifNoneMatch);
  }

  static int? _correctOffset(Map<String, dynamic>? json) {
    Object? e = json?['error'];
    for (var depth = 0; depth < 3 && e is Map; depth++) {
      final c = e['correct_offset'];
      if (c is int) return c;
      final tag = e['.tag'];
      e = tag is String ? e[tag] : null;
    }
    return null;
  }
}

/// `users/get_space_usage`: used bytes, and free ones under an individual or
/// team allocation. Null free bytes where Dropbox gives no allocation.
StoreSpace? parseDropboxSpace(List<int> body) {
  Object? json;
  try {
    json = jsonDecode(utf8.decode(body));
  } on FormatException {
    return null;
  }
  if (json is! Map) return null;
  final used = (json['used'] as num?)?.toInt();
  final allocation = json['allocation'];
  int? free;
  if (allocation is Map) {
    final tag = allocation['.tag'];
    final allocated = (allocation['allocated'] as num?)?.toInt();
    if (tag == 'individual' && allocated != null && used != null) {
      free = max(0, allocated - used);
    } else if (tag == 'team' && allocated != null) {
      final teamUsed = (allocation['used'] as num?)?.toInt() ?? used ?? 0;
      free = max(0, allocated - teamUsed);
      final limit = (allocation['user_within_team_space_allocated'] as num?)
          ?.toInt();
      if (limit != null && limit > 0 && used != null) {
        free = min(free, max(0, limit - used));
      }
    }
  }
  return StoreSpace(usedBytes: used, freeBytes: free);
}
