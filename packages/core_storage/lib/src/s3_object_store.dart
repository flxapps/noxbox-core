import 'dart:async';
import 'dart:convert';
import 'dart:io' show TlsException;
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';

import 'object_store.dart';
import 'post_policy.dart';
import 'presign.dart';
import 'provider_http.dart' show BodyPace, answerBody;
import 's3_config.dart';
import 'sigv4.dart';
import 'store_capabilities.dart';

/// Outcome of [S3ObjectStore.probe].
class ProbeResult {
  const ProbeResult({
    required this.ok,
    required this.canList,
    required this.canWrite,
    required this.supportsIfNoneMatch,
    required this.message,
    this.supportsIfMatch = true,
  });

  /// Listing and a write/read/delete round trip both worked.
  final bool ok;
  final bool canList;
  final bool canWrite;

  /// The provider rejected a second `If-None-Match: *` write with 412.
  final bool supportsIfNoneMatch;

  /// The provider rejected a write with a stale `If-Match` with 412.
  /// Measured apart from [supportsIfNoneMatch] because a provider can
  /// enforce one header and not the other. Optional so a result assembled
  /// without a measurement, for a backend known to have both, needs no value.
  final bool supportsIfMatch;

  /// Human-readable summary without credentials or object keys.
  final String message;

  @override
  String toString() => 'ProbeResult(ok: $ok, canList: $canList, '
      'canWrite: $canWrite, supportsIfNoneMatch: $supportsIfNoneMatch, '
      'supportsIfMatch: $supportsIfMatch, message: $message)';
}

/// A bucket's versioning as `GET ?versioning` answers. [unknown] where the
/// provider does not implement the call or the key may not ask.
enum BucketVersioning { unknown, never, enabled, suspended }

/// Whether a bucket has Object Lock, as `GET ?object-lock` answers.
enum BucketLock { unknown, off, on }

/// What an Object Lock default retention does to a version: governance can be
/// lifted by a key with the bypass permission, compliance by nobody.
enum BucketLockMode { governance, compliance }

/// What a bucket keeps after a delete or an overwrite, read without writing
/// anything.
class BucketRetention {
  const BucketRetention({
    this.versioning = BucketVersioning.unknown,
    this.lock = BucketLock.unknown,
    this.mode,
    this.days,
  });

  final BucketVersioning versioning;
  final BucketLock lock;

  /// The default retention's mode; null when Object Lock has no default rule.
  final BucketLockMode? mode;

  /// The default retention in days, years counted as 365 days.
  final int? days;

  /// Object Lock with a default retention: every new version is held.
  bool get holds => lock == BucketLock.on && mode != null && (days ?? 0) > 0;

  @override
  String toString() => 'BucketRetention(${versioning.name}, ${lock.name}, '
      '${mode?.name}, $days)';
}

/// Thin S3 client over `package:http` with SigV4 header authentication.
///
/// Requests are retried with exponential backoff and jitter on network
/// errors, 429 and 5xx. Bodies are always complete byte arrays, so a retry
/// resends the same payload and the payload hash is exact. Every operation
/// here is safe to repeat: PUT and DELETE are idempotent, and a repeated
/// multipart initiation only leaves an upload the caller aborts.
///
/// [timeout] bounds the wait for response headers on a request without a
/// body and for the body of a response. A small request body extends it by
/// one second per 64 KiB. A body of 256 KiB or more has no overall limit: its
/// attempt fails when no byte of it has left for [timeout], or when no answer
/// came long after the last one did, so a slow line finishes a part and a dead
/// one is found within a minute.
///
/// Conditional writes are sent only while their capability flag is true:
/// [supportsConditionalWrites] gates `If-None-Match: *` and [supportsIfMatch]
/// gates `If-Match: <etag>`. Providers without a header (Backblaze B2 has
/// neither) reject the whole request with a 4xx, which is mapped to
/// [UnsupportedCondition]; a caller that has learned this from [probe]
/// clears the flag and every such request then fails fast with the same
/// exception, without a round trip and without an unconditional write
/// slipping through.
class S3ObjectStore
    implements
        ObjectStore,
        ServerClock,
        MultipartLister,
        MultipartPartLister,
        PublicAccess,
        AbortableWrites,
        DescribedStore {
  S3ObjectStore(
    this.config, {
    http.Client? client,
    this.timeout = const Duration(seconds: 60),
    this.maxAttempts = 4,
    this.multipartCopyThreshold = 5 * 1024 * 1024 * 1024,
    this.multipartCopyPartSize = 1024 * 1024 * 1024,
    Random? random,
    DateTime Function()? now,
  })  : _client = client ?? http.Client(),
        _ownsClient = client == null,
        _random = random ?? Random(),
        _now = now ?? DateTime.now,
        supportsConditionalWrites = config.supportsConditionalWrites,
        supportsIfMatch = config.supportsIfMatch;

  final S3Config config;
  final Duration timeout;
  final int maxAttempts;

  /// A source of at least this many bytes is copied with `UploadPartCopy`:
  /// `CopyObject` stops at 5 GiB.
  final int multipartCopyThreshold;
  final int multipartCopyPartSize;

  /// Whether `If-None-Match` is sent at all. Starts from
  /// [S3Config.supportsConditionalWrites]; [probe] never changes it.
  bool supportsConditionalWrites;

  /// Whether `If-Match` is sent at all. Starts from
  /// [S3Config.supportsIfMatch]; [probe] never changes it.
  bool supportsIfMatch;

  /// Whether `If-Match` goes out without its quotes. Ceph's gateway, which
  /// Hetzner runs, compares the header byte for byte with an ETag it keeps
  /// unquoted, so a quoted value never matches and every replace fails. Set
  /// once a replace refused with the object's own ETag lands bare.
  bool _bareIfMatch = false;
  final http.Client _client;
  final bool _ownsClient;
  final Random _random;
  final DateTime Function() _now;

  int? _serverTimeOffsetMs;

  /// Added to the local clock for signing, once the provider refused a
  /// signature as too far from its own time (S3 allows 15 minutes). A device
  /// with a wrong clock otherwise gets every request refused, as if its keys
  /// were wrong.
  int _signingOffsetMs = 0;

  /// Server time minus local time, measured when the last successful
  /// response arrived. The `Date` header has one-second resolution, so the
  /// value is exact to about a second plus the response's transit time.
  @override
  int? get serverTimeOffsetMs => _serverTimeOffsetMs;

  static const _octetStream = 'application/octet-stream';
  static const _xmlAny = '*';
  static const _deleteChunk = 1000;
  static const _maxMessageLength = 200;

  /// An MD5-shaped entity tag the probe object does not carry, so a write
  /// conditioned on it fails wherever `If-Match` is enforced.
  static const _staleEtag = '"00000000000000000000000000000000"';

  /// Request bodies below [_pacedFrom] extend [timeout] by one second per this
  /// many bytes.
  static const _uploadBytesPerSecond = 64 * 1024;

  /// From this size on a body goes out in pieces whose pace is watched, and an
  /// attempt only fails when no byte has left for [timeout]. A size-based
  /// limit would end every part on a line slower than it assumes, however
  /// alive that line is, and send it again from the start.
  static const _pacedFrom = 256 * 1024;

  /// From this size on a body is hashed for its signature on a worker isolate,
  /// at about 7 ms per MiB that the calling isolate, often the UI's, would
  /// otherwise spend.
  static const _hashOffFrom = 1024 * 1024;

  /// A server-side copy extends [timeout] by one second per this many bytes of
  /// the source: the answer only comes when the copy is done.
  static const _copyBytesPerSecond = 32 * 1024 * 1024;

  /// Closes the HTTP client when this store created it.
  void close() {
    if (_ownsClient) _client.close();
  }

  /// What the bucket does as far as the flags know; multipart is S3's own.
  @override
  StoreCapabilities get capabilities => StoreCapabilities(
        conditionalCreate: supportsConditionalWrites,
        conditionalReplace: supportsIfMatch,
      );

  /// S3 has no call that says how much room a bucket has.
  @override
  Future<StoreSpace?> space() async => null;

  // ---------------------------------------------------------------- objects

  @override
  Future<ObjectInfo> put(
    String key,
    Uint8List bytes, {
    bool ifNoneMatch = false,
    String? ifMatch,
    String contentType = _octetStream,
    bool publicRead = false,
  }) =>
      _putObject(key, bytes,
          ifNoneMatch: ifNoneMatch,
          ifMatch: ifMatch,
          contentType: contentType,
          publicRead: publicRead,
          gated: true);

  @override
  Future<ObjectInfo> putPage(
    String key,
    Uint8List bytes, {
    required String contentType,
    required String cacheControl,
    bool publicRead = false,
  }) =>
      _putObject(key, bytes,
          ifNoneMatch: false,
          ifMatch: null,
          contentType: contentType,
          cacheControl: cacheControl,
          publicRead: publicRead,
          gated: true);

  @override
  Future<ObjectInfo> putAbortable(
    String key,
    Uint8List bytes,
    AbortSignal abort, {
    void Function(int bytes)? onSent,
  }) =>
      _putObject(key, bytes,
          ifNoneMatch: false,
          ifMatch: null,
          contentType: _octetStream,
          gated: true,
          abort: abort,
          onSent: onSent);

  /// [put] with the capability gates optional, so [probe] can send the
  /// headers to find out what the provider does with them.
  Future<ObjectInfo> _putObject(
    String key,
    Uint8List bytes, {
    required bool ifNoneMatch,
    required String? ifMatch,
    required String contentType,
    String? cacheControl,
    bool publicRead = false,
    required bool gated,
    AbortSignal? abort,
    void Function(int bytes)? onSent,
  }) async {
    checkObjectKey(key);
    if (publicRead) checkPublicKey(key);
    if (gated) {
      if (ifNoneMatch && !supportsConditionalWrites) {
        throw UnsupportedCondition(key);
      }
      if (ifMatch != null && !supportsIfMatch) throw UnsupportedCondition(key);
    }
    final headers = <String, String>{
      'content-type': contentType,
      'cache-control': ?cacheControl,
      if (ifNoneMatch) 'if-none-match': '*',
      'if-match': ?_ifMatchHeader(ifMatch),
      if (publicRead) 'x-amz-acl': 'public-read',
    };
    var attempts = 0;
    http.Response res;
    try {
      res = await _request(
        'PUT',
        key: key,
        headers: headers,
        body: bytes,
        onAttempt: (n) => attempts = n,
        abort: abort,
        onSent: onSent,
      );
    } on PreconditionFailed {
      // A conditional write that failed only on a retry may have landed on
      // the first attempt, whose response was lost. The object is ours when
      // its ETag is the MD5 of the bytes just sent (what S3 and MinIO report
      // for a single-part upload); then the write succeeded. This holds for
      // both conditions: an If-Match write that landed replaced the ETag the
      // retry was matched against.
      if (attempts >= 2) {
        final existing = await head(key);
        final ownEtag = '"${crypto.md5.convert(bytes)}"';
        if (existing != null &&
            existing.size == bytes.length &&
            etagsEqual(existing.etag, ownEtag)) {
          return existing;
        }
      }
      if (ifMatch != null && !_bareIfMatch) {
        final landed = await _replaceWithBareIfMatch(
          key,
          bytes,
          headers,
          ifMatch,
          abort,
        );
        if (landed != null) return landed;
      }
      rethrow;
    } on ObjectNotFound {
      // MinIO answers an If-Match write on an absent key with 404 NoSuchKey
      // rather than 412. No stored ETag could have matched, so this is the
      // failed precondition the contract promises, and callers keep one
      // recovery path for "changed" and "gone".
      if (ifMatch == null) rethrow;
      throw PreconditionFailed(key);
    }
    return ObjectInfo(
      key: key,
      size: bytes.length,
      etag: res.headers['etag'],
      lastModified: _now().toUtc(),
    );
  }

  @override
  Future<ObjectInfo> copy(
    String fromKey,
    String toKey, {
    int? size,
    bool publicRead = false,
  }) async {
    checkObjectKey(fromKey);
    checkObjectKey(toKey);
    if (publicRead) checkPublicKey(toKey);
    if (size != null && size >= multipartCopyThreshold) {
      return _copyInParts(fromKey, toKey, size, publicRead);
    }
    final res = await _request(
      'PUT',
      key: toKey,
      headers: {
        'x-amz-copy-source': _copySource(fromKey),
        if (publicRead) 'x-amz-acl': 'public-read',
      },
      extraWait: size == null
          ? Duration.zero
          : Duration(seconds: size ~/ _copyBytesPerSecond),
    );
    return ObjectInfo(
      key: toKey,
      size: size ?? 0,
      etag: _checkCopyResult(res, toKey),
      lastModified: _now().toUtc(),
    );
  }

  /// `CopyObject` and `UploadPartCopy` may answer 200 and carry an error in the
  /// body, since the status is sent before the copy finishes.
  String? _checkCopyResult(http.Response res, String key) {
    final doc = _parseXml(res.bodyBytes);
    if (doc == null) return res.headers['etag'];
    if (doc.rootElement.localName == 'Error') {
      throw _errorFromDocument(res.statusCode, doc, key);
    }
    return _text(doc.rootElement, 'ETag') ?? res.headers['etag'];
  }

  Future<ObjectInfo> _copyInParts(
    String fromKey,
    String toKey,
    int size,
    bool publicRead,
  ) async {
    final started = await _request(
      'POST',
      key: toKey,
      query: const {'uploads': ''},
      headers: {
        'content-type': _octetStream,
        if (publicRead) 'x-amz-acl': 'public-read',
      },
    );
    final doc = _parseXml(started.bodyBytes);
    final uploadId = doc == null ? null : _text(doc.rootElement, 'UploadId');
    if (uploadId == null || uploadId.isEmpty) {
      throw StoreException('multipart initiation returned no upload id',
          statusCode: started.statusCode, key: toKey);
    }
    try {
      final parts = <PartEtag>[];
      for (var at = 0, n = 1; at < size; at += multipartCopyPartSize, n++) {
        final last = min(at + multipartCopyPartSize, size) - 1;
        final res = await _request(
          'PUT',
          key: toKey,
          query: {'partNumber': '$n', 'uploadId': uploadId},
          headers: {
            'x-amz-copy-source': _copySource(fromKey),
            'x-amz-copy-source-range': 'bytes=$at-$last',
          },
          extraWait: Duration(seconds: (last - at) ~/ _copyBytesPerSecond),
        );
        final etag = _checkCopyResult(res, toKey);
        if (etag == null || etag.isEmpty) {
          throw StoreException('part copy returned no etag',
              statusCode: res.statusCode, key: toKey);
        }
        parts.add(PartEtag(n, etag));
      }
      return await completeMultipartUpload(toKey, uploadId, parts);
    } on Object {
      try {
        await abortMultipartUpload(toKey, uploadId);
      } on StoreException {
        // The upload stays for the sweep that lists unfinished uploads.
      }
      rethrow;
    }
  }

  @override
  Future<void> probePartCopy(String fromKey, String toKey, int size) async {
    checkObjectKey(fromKey);
    checkObjectKey(toKey);
    final uploadId = await createMultipartUpload(toKey);
    try {
      final res = await _request(
        'PUT',
        key: toKey,
        query: {'partNumber': '1', 'uploadId': uploadId},
        headers: {
          'x-amz-copy-source': _copySource(fromKey),
          'x-amz-copy-source-range': 'bytes=0-${size - 1}',
        },
      );
      _checkCopyResult(res, toKey);
    } finally {
      try {
        await abortMultipartUpload(toKey, uploadId);
      } on StoreException {
        // The upload stays for the sweep that lists unfinished uploads.
      }
    }
  }

  /// `x-amz-copy-source` is the bucket and the key, URL-encoded with the slashes
  /// kept. It is signed as sent, like any `x-amz-` header.
  String _copySource(String key) =>
      '/${SigV4.uriEncode('${config.bucket}/$key', encodeSlash: false)}';

  @override
  Future<Uint8List> get(String key, {int? start, int? end}) async {
    checkObjectKey(key);
    final range = _rangeHeader(start, end);
    final res = await _request(
      'GET',
      key: key,
      headers: {'range': ?range},
    );
    if (range != null && res.statusCode == 200) {
      // The server ignored the range; cut the slice locally.
      return _slice(res.bodyBytes, start, end);
    }
    return res.bodyBytes;
  }

  @override
  Future<ObjectData> getWithInfo(String key, {int? start, int? end}) async {
    checkObjectKey(key);
    final range = _rangeHeader(start, end);
    final res = await _request(
      'GET',
      key: key,
      headers: {'range': ?range},
    );
    final info = _infoFromHeaders(key, res.headers);
    final bytes = range != null && res.statusCode == 200
        ? _slice(res.bodyBytes, start, end)
        : res.bodyBytes;
    return ObjectData(
      bytes: bytes,
      info: info.size == bytes.length
          ? info
          : ObjectInfo(
              key: key,
              size: bytes.length,
              etag: info.etag,
              lastModified: info.lastModified,
            ),
    );
  }

  @override
  Future<Stream<List<int>>> getStream(String key, {int? start, int? end}) async {
    checkObjectKey(key);
    final range = _rangeHeader(start, end);
    final (streamed, _) = await _send(
      'GET',
      key: key,
      headers: {'range': ?range},
    );
    // A connection that drops or stalls mid-body surfaces as the same
    // exception type the buffered reads throw, so callers handle one hierarchy.
    final body = answerBody(streamed.stream, timeout);
    if (range != null && streamed.statusCode == 200) {
      final bytes = await http.ByteStream(body).toBytes();
      return Stream.value(_slice(bytes, start, end));
    }
    return body;
  }

  @override
  Future<ObjectInfo?> head(String key) async {
    checkObjectKey(key);
    try {
      final res = await _request('HEAD', key: key);
      return _infoFromHeaders(key, res.headers);
    } on ObjectNotFound {
      return null;
    }
  }

  @override
  Future<ListPage> list({
    required String prefix,
    String? startAfter,
    int maxKeys = 1000,
    String? delimiter,
  }) async {
    final res = await _request('GET', query: {
      'list-type': '2',
      'prefix': prefix,
      'max-keys': '$maxKeys',
      'start-after': ?startAfter,
      'delimiter': ?delimiter,
    });
    final page = _parseListPage(res.bodyBytes);
    // Callers copy and delete what a listing names, so a key from outside what
    // was asked for ends it: the answer is no longer a listing of this prefix.
    for (final o in page.objects) {
      if (!o.key.startsWith(prefix)) {
        throw StoreException('listing outside its prefix');
      }
    }
    for (final p in page.commonPrefixes) {
      if (!p.startsWith(prefix)) {
        throw StoreException('listing outside its prefix');
      }
    }
    return page;
  }

  @override
  Future<void> delete(String key) async {
    checkObjectKey(key);
    try {
      await _request('DELETE', key: key);
    } on ObjectNotFound {
      // Absent already.
    }
  }

  @override
  Future<void> deleteMany(List<String> keys) async {
    for (var i = 0; i < keys.length; i += _deleteChunk) {
      final chunk = keys.sublist(i, min(i + _deleteChunk, keys.length));
      await _deleteChunkOf(chunk);
    }
  }

  Future<void> _deleteChunkOf(List<String> keys) async {
    final builder = XmlBuilder();
    builder.element('Delete', nest: () {
      builder.element('Quiet', nest: 'true');
      for (final k in keys) {
        builder.element('Object', nest: () {
          builder.element('Key', nest: k);
        });
      }
    });
    final body = utf8.encode(builder.buildDocument().toXmlString());
    final res = await _request(
      'POST',
      query: const {'delete': ''},
      headers: {
        'content-type': 'application/xml',
        'content-md5': base64.encode(crypto.md5.convert(body).bytes),
      },
      body: body,
    );
    final failed = <String>[];
    if (res.bodyBytes.isNotEmpty) {
      final doc = _parseXml(res.bodyBytes);
      if (doc != null) {
        for (final err in doc.findAllElements('Error', namespaceUri: _xmlAny)) {
          final code = _text(err, 'Code');
          if (code != 'NoSuchKey') failed.add(code ?? 'Error');
        }
      }
    }
    if (failed.isNotEmpty) {
      throw StoreException(
        '${failed.length} of ${keys.length} deletes failed',
        statusCode: res.statusCode,
        code: failed.first,
      );
    }
  }

  // -------------------------------------------------------------- multipart

  @override
  Future<String> createMultipartUpload(String key) async {
    checkObjectKey(key);
    final res = await _request(
      'POST',
      key: key,
      query: const {'uploads': ''},
      headers: const {'content-type': _octetStream},
    );
    final doc = _parseXml(res.bodyBytes);
    final id = doc == null ? null : _text(doc.rootElement, 'UploadId');
    if (id == null || id.isEmpty) {
      throw StoreException('multipart initiation returned no upload id',
          statusCode: res.statusCode, key: key);
    }
    return id;
  }

  @override
  Future<PartEtag> uploadPart(
    String key,
    String uploadId,
    int partNumber,
    Uint8List bytes,
  ) =>
      _uploadPart(key, uploadId, partNumber, bytes, null);

  @override
  Future<PartEtag> uploadPartAbortable(
    String key,
    String uploadId,
    int partNumber,
    Uint8List bytes,
    AbortSignal abort, {
    void Function(int bytes)? onSent,
  }) =>
      _uploadPart(key, uploadId, partNumber, bytes, abort, onSent);

  Future<PartEtag> _uploadPart(
    String key,
    String uploadId,
    int partNumber,
    Uint8List bytes,
    AbortSignal? abort, [
    void Function(int bytes)? onSent,
  ]) async {
    final res = await _request(
      'PUT',
      key: key,
      query: {'partNumber': '$partNumber', 'uploadId': uploadId},
      body: bytes,
      abort: abort,
      onSent: onSent,
    );
    final etag = res.headers['etag'];
    if (etag == null || etag.isEmpty) {
      throw StoreException('part upload returned no etag',
          statusCode: res.statusCode, key: key);
    }
    return PartEtag(partNumber, etag);
  }

  /// No `If-None-Match` here: Hetzner's gateway takes the header on a
  /// completion and replaces the object anyway, so a condition would promise
  /// what the provider does not keep.
  ///
  /// A completion whose answer was lost has assembled the object already, and
  /// a provider that forgets a finished upload answers its retry as an unknown
  /// one. The object then counts as this upload's when its ETag is the one S3
  /// computes from these parts.
  @override
  Future<ObjectInfo> completeMultipartUpload(
    String key,
    String uploadId,
    List<PartEtag> parts,
  ) async {
    // S3 rejects a manifest whose part numbers are not ascending.
    final ordered = [...parts]
      ..sort((a, b) => a.partNumber.compareTo(b.partNumber));
    final builder = XmlBuilder();
    builder.element('CompleteMultipartUpload', nest: () {
      for (final p in ordered) {
        builder.element('Part', nest: () {
          builder.element('PartNumber', nest: '${p.partNumber}');
          builder.element('ETag', nest: p.etag);
        });
      }
    });
    final body = utf8.encode(builder.buildDocument().toXmlString());
    var attempts = 0;
    final http.Response res;
    try {
      res = await _request(
        'POST',
        key: key,
        query: {'uploadId': uploadId},
        headers: const {'content-type': 'application/xml'},
        body: body,
        onAttempt: (n) => attempts = n,
      );
    } on StoreException catch (e) {
      final lost = e.code == 'NoSuchUpload' || e is ObjectNotFound;
      if (attempts >= 2 && lost) {
        final mine = await _assembledFrom(key, ordered);
        if (mine != null) return mine;
      }
      rethrow;
    }
    // S3 may answer 200 with an error document when the assembly fails late.
    final doc = _parseXml(res.bodyBytes);
    if (doc != null && doc.rootElement.localName == 'Error') {
      throw _errorFromDocument(res.statusCode, doc, key);
    }
    final info = await head(key);
    if (info == null) throw ObjectNotFound(key);
    return info;
  }

  /// The object at [key] when its ETag is the one [parts] assemble to.
  Future<ObjectInfo?> _assembledFrom(String key, List<PartEtag> parts) async {
    final expected = multipartEtagOf(parts);
    if (expected == null) return null;
    final info = await head(key);
    if (info == null || !etagsEqual(info.etag, expected)) return null;
    return info;
  }

  /// `ListParts`, a page of 1000 at a time. Hetzner answers an upload that is
  /// gone with `NoSuchKey`, which counts as `NoSuchUpload` here.
  @override
  Future<List<StoredPart>> listParts(String key, String uploadId) async {
    checkObjectKey(key);
    final out = <StoredPart>[];
    String? marker;
    while (true) {
      final http.Response res;
      try {
        res = await _request('GET', key: key, query: {
          'uploadId': uploadId,
          'max-parts': '1000',
          'part-number-marker': ?marker,
        });
      } on ObjectNotFound {
        throw StoreException('no such upload',
            statusCode: 404, code: 'NoSuchUpload', key: key);
      }
      final doc = _parseXml(res.bodyBytes);
      final root = doc?.rootElement;
      if (root == null || root.localName != 'ListPartsResult') {
        throw StoreException('part listing was not a listing', key: key);
      }
      for (final part in root.findElements('Part', namespaceUri: _xmlAny)) {
        final n = int.tryParse(_text(part, 'PartNumber') ?? '');
        final size = int.tryParse(_text(part, 'Size') ?? '');
        final etag = _text(part, 'ETag');
        if (n == null || size == null || etag == null) continue;
        out.add(StoredPart(n, size, etag));
      }
      if (_text(root, 'IsTruncated') != 'true') break;
      final next = _text(root, 'NextPartNumberMarker');
      if (next == null || next.isEmpty || next == marker) break;
      marker = next;
    }
    out.sort((a, b) => a.partNumber.compareTo(b.partNumber));
    return out;
  }

  @override
  Future<void> abortMultipartUpload(String key, String uploadId) async {
    try {
      await _request('DELETE', key: key, query: {'uploadId': uploadId});
    } on StoreException catch (e) {
      if (e.code != 'NoSuchUpload' && e is! ObjectNotFound) rethrow;
    }
  }

  @override
  Stream<PendingMultipart> listMultipartUploads({
    required String prefix,
  }) async* {
    String? keyMarker;
    String? uploadIdMarker;
    while (true) {
      final res = await _request('GET', query: {
        'uploads': '',
        'prefix': prefix,
        'key-marker': ?keyMarker,
        'upload-id-marker': ?uploadIdMarker,
      });
      final doc = _parseXml(res.bodyBytes);
      final root = doc?.rootElement;
      if (root == null || root.localName != 'ListMultipartUploadsResult') {
        throw StoreException('multipart listing was not a listing');
      }
      for (final u in root.findElements('Upload', namespaceUri: _xmlAny)) {
        final key = _text(u, 'Key');
        final id = _text(u, 'UploadId');
        if (key == null || id == null) continue;
        if (!key.startsWith(prefix)) {
          throw StoreException('multipart listing outside its prefix');
        }
        yield PendingMultipart(
          key: key,
          uploadId: id,
          initiated: DateTime.tryParse(_text(u, 'Initiated') ?? ''),
        );
      }
      if (_text(root, 'IsTruncated') != 'true') return;
      final nextKey = _text(root, 'NextKeyMarker');
      final nextId = _text(root, 'NextUploadIdMarker');
      if (nextKey == null || nextKey.isEmpty) return;
      if (nextKey == keyMarker && nextId == uploadIdMarker) {
        throw StoreException('multipart listing truncated without a way forward');
      }
      keyMarker = nextKey;
      uploadIdMarker = nextId;
    }
  }

  // ------------------------------------------------------------ public access

  @override
  String get bucketName => config.bucket;

  @override
  String get bucketIdentity {
    final e = config.endpoint;
    final port = e.hasPort ? ':${e.port}' : '';
    return '${e.host.toLowerCase()}$port${e.path}/${config.bucket}';
  }

  /// Virtual-hosted first where that can work, so a link's page has an origin of
  /// its own instead of one shared with every bucket on the host. Then the
  /// style the connection uses. A bucket with a dot does not fit a wildcard
  /// certificate, and an IP address has no subdomains.
  @override
  List<Uri> get publicBases {
    final e = config.endpoint;
    final hostOnly = Uri(
      scheme: e.scheme,
      host: e.host,
      port: e.hasPort ? e.port : null,
    );
    final basePath = e.path.endsWith('/')
        ? e.path.substring(0, e.path.length - 1)
        : e.path;
    final pathStyle = hostOnly.replace(path: '$basePath/${config.bucket}');
    final virtual = hostOnly.replace(host: '${config.bucket}.${e.host}');
    final canBeVirtual =
        !config.bucket.contains('.') &&
        basePath.isEmpty &&
        !RegExp(r'^[0-9.]+$').hasMatch(e.host) &&
        !e.host.contains(':');
    return [
      if (canBeVirtual) virtual,
      if (config.pathStyle || !canBeVirtual) pathStyle,
    ];
  }

  @override
  Future<AnonymousResponse> anonymousGet(Uri url) async {
    final req = http.Request('GET', url)..followRedirects = false;
    try {
      final res = await _client.send(req).timeout(timeout);
      final bytes = await res.stream.toBytes().timeout(timeout);
      return AnonymousResponse(res.statusCode, res.headers, bytes);
    } on Exception {
      return AnonymousResponse(0, const {}, Uint8List(0));
    }
  }

  @override
  PostPolicy signPostPolicy({
    required String keyPrefix,
    required int maxBytes,
    required DateTime expires,
  }) {
    checkUploadPrefix(keyPrefix);
    return S3PostPolicy.sign(
      config,
      keyPrefix: keyPrefix,
      maxBytes: maxBytes,
      expires: expires,
      now: _now().add(Duration(milliseconds: _serverTimeOffsetMs ?? 0)),
    );
  }

  /// A URL that lets whoever holds it send [method] on [key] with the raw
  /// [query] parameters until it expires, for the system's background
  /// transfers, which carry no credentials. Dated by the bucket's clock as far
  /// as it is known, and a minute early, so a provider a little behind this
  /// device takes it at once.
  PresignedRequest presign(
    String method,
    String key, {
    Map<String, String> query = const {},
    Duration expiresIn = const Duration(days: 6),
  }) {
    checkObjectKey(key);
    final offset = _serverTimeOffsetMs ?? _signingOffsetMs;
    return S3Presigner.sign(
      config,
      method: method,
      key: key,
      query: query,
      now: _now().add(Duration(milliseconds: offset - 60 * 1000)),
      expiresIn: expiresIn,
    );
  }

  @override
  Future<AnonymousResponse> anonymousPost(
    Uri url,
    Map<String, String> fields,
    Uint8List file,
  ) async {
    final req = http.MultipartRequest('POST', url)
      ..followRedirects = false
      ..fields.addAll(fields)
      ..files.add(http.MultipartFile.fromBytes('file', file, filename: 'blob'));
    final wait =
        timeout + Duration(seconds: file.length ~/ _uploadBytesPerSecond);
    try {
      final res = await _client.send(req).timeout(wait);
      final bytes = await res.stream.toBytes().timeout(timeout);
      return AnonymousResponse(res.statusCode, res.headers, bytes);
    } on Exception {
      return AnonymousResponse(0, const {}, Uint8List(0));
    }
  }

  @override
  Future<String?> getBucketPolicy() async {
    try {
      final res = await _request('GET', query: const {'policy': ''});
      return utf8.decode(res.bodyBytes);
    } on StoreException catch (e) {
      if (e.statusCode == 404) return null;
      rethrow;
    }
  }

  @override
  Future<void> putBucketPolicy(String policy) async {
    await _request(
      'PUT',
      query: const {'policy': ''},
      headers: const {'content-type': 'application/json'},
      body: utf8.encode(policy),
    );
  }

  @override
  Future<void> deleteBucketPolicy() async {
    await _request('DELETE', query: const {'policy': ''});
  }

  // ------------------------------------------------------ bucket retention

  /// Reads the bucket's versioning and Object Lock with one GET each and
  /// writes nothing. A provider that answers `NotImplemented`, a refusal or
  /// any other error for one of them leaves that one unknown, never off: R2
  /// and some gateways implement neither call, and a key may lack the
  /// permission to read bucket settings. Only a failed connection throws.
  Future<BucketRetention> readRetention() async {
    final versioning = await _readVersioning();
    final (lock, mode, days) = await _readObjectLock();
    return BucketRetention(
      versioning: versioning,
      lock: lock,
      mode: mode,
      days: days,
    );
  }

  Future<BucketVersioning> _readVersioning() async {
    final XmlDocument? doc;
    try {
      doc = _parseXml(
        (await _request('GET', query: const {'versioning': ''})).bodyBytes,
      );
    } on StoreNetworkFailure {
      rethrow;
    } on StoreException {
      return BucketVersioning.unknown;
    }
    if (doc == null) return BucketVersioning.unknown;
    final root = doc.rootElement;
    if (root.localName != 'VersioningConfiguration') {
      return BucketVersioning.unknown;
    }
    // A bucket that never had versioning answers with an empty document.
    return switch (_text(root, 'Status')?.trim()) {
      'Enabled' => BucketVersioning.enabled,
      'Suspended' => BucketVersioning.suspended,
      null || '' => BucketVersioning.never,
      _ => BucketVersioning.unknown,
    };
  }

  Future<(BucketLock, BucketLockMode?, int?)> _readObjectLock() async {
    const unknown = (BucketLock.unknown, null, null);
    final XmlDocument? doc;
    try {
      doc = _parseXml(
        (await _request('GET', query: const {'object-lock': ''})).bodyBytes,
      );
    } on StoreNetworkFailure {
      rethrow;
    } on StoreException catch (e) {
      // AWS's answer for a bucket created without Object Lock. Anything else
      // says nothing about the bucket.
      if (e.code == 'ObjectLockConfigurationNotFoundError') {
        return (BucketLock.off, null, null);
      }
      return unknown;
    }
    if (doc == null) return unknown;
    final root = doc.rootElement;
    if (root.localName != 'ObjectLockConfiguration') return unknown;
    if (_text(root, 'ObjectLockEnabled')?.trim() != 'Enabled') {
      return (BucketLock.off, null, null);
    }
    final rules = root.findAllElements('DefaultRetention', namespaceUri: _xmlAny);
    if (rules.isEmpty) return (BucketLock.on, null, null);
    final rule = rules.first;
    final mode = switch (_text(rule, 'Mode')?.trim().toUpperCase()) {
      'GOVERNANCE' => BucketLockMode.governance,
      'COMPLIANCE' => BucketLockMode.compliance,
      _ => null,
    };
    final days = int.tryParse(_text(rule, 'Days')?.trim() ?? '');
    final years = int.tryParse(_text(rule, 'Years')?.trim() ?? '');
    return (
      BucketLock.on,
      mode,
      days ?? (years == null ? null : years * 365),
    );
  }

  // ------------------------------------------------------- bucket and probe

  /// Creates the configured bucket. Returns `false` when it already exists
  /// and belongs to this account.
  Future<bool> createBucket() async {
    Uint8List? body;
    // us-east-1 takes no location constraint, and R2's pseudo region
    // "auto" is not a location either.
    if (config.region != 'us-east-1' && config.region != 'auto') {
      final builder = XmlBuilder();
      builder.element('CreateBucketConfiguration', nest: () {
        builder.element('LocationConstraint', nest: config.region);
      });
      body = Uint8List.fromList(
          utf8.encode(builder.buildDocument().toXmlString()));
    }
    try {
      await _request(
        'PUT',
        headers: {if (body != null) 'content-type': 'application/xml'},
        body: body,
      );
      return true;
    } on StoreException catch (e) {
      if (e.statusCode == 409 &&
          (e.code == 'BucketAlreadyOwnedByYou' || e.code == 'BucketAlreadyExists')) {
        return false;
      }
      rethrow;
    }
  }

  /// Checks credentials and capabilities of the configured bucket: one
  /// listing, a write/read/delete round trip under `probe/`, then a second
  /// `If-None-Match: *` write of one key and a write with a stale `If-Match`
  /// over another, each measured on its own. A 412 means the header is
  /// enforced; a 2xx means the provider ignores it and a 4xx that it rejects
  /// it, both reported as unsupported. Probe objects are removed again.
  Future<ProbeResult> probe() async {
    var canList = false;
    var canWrite = false;
    var ifNoneMatch = false;
    var ifMatch = false;
    final notes = <String>[];

    try {
      await list(prefix: 'probe/', maxKeys: 1);
      canList = true;
    } on StoreException catch (e) {
      notes.add('listing failed: ${_describe(e)}');
    }

    final suffix = _randomHex(8);
    final key = 'probe/$suffix';
    final payload = Uint8List.fromList(utf8.encode('obscura probe $suffix'));
    try {
      await put(key, payload);
      final back = await get(key);
      if (_bytesEqual(back, payload)) {
        canWrite = true;
      } else {
        notes.add('read back different bytes than written');
      }
    } on StoreException catch (e) {
      notes.add('write or read failed: ${_describe(e)}');
    } finally {
      await _quietDelete(key);
    }

    if (canWrite) {
      final condKey = 'probe/$suffix-cond';
      try {
        await _probePut(condKey, payload, ifNoneMatch: true);
        try {
          await _probePut(condKey, payload, ifNoneMatch: true);
          notes.add('provider ignores If-None-Match');
        } on PreconditionFailed {
          ifNoneMatch = true;
        }
      } on UnsupportedCondition {
        notes.add('provider rejects If-None-Match');
      } on StoreException catch (e) {
        notes.add('If-None-Match write failed: ${_describe(e)}');
      } finally {
        await _quietDelete(condKey);
      }

      final matchKey = 'probe/$suffix-match';
      try {
        final first = await _probePut(matchKey, payload);
        try {
          await _probePut(matchKey, payload, ifMatch: _staleEtag);
          notes.add('provider ignores If-Match');
        } on PreconditionFailed {
          ifMatch = true;
        }
        // A stale value refused proves little on its own: a provider that
        // refuses the current one too would fail every replace.
        final current = first.etag ?? (await head(matchKey))?.etag;
        if (ifMatch && current != null) {
          try {
            await _probePut(matchKey, payload, ifMatch: current);
          } on PreconditionFailed {
            ifMatch = false;
            notes.add('provider refuses a matching If-Match');
          }
        }
      } on UnsupportedCondition {
        ifMatch = false;
        notes.add('provider rejects If-Match');
      } on StoreException catch (e) {
        // Also after a stale value was refused: what failed may be the write
        // with the current one, and only that one says replaces work.
        ifMatch = false;
        notes.add('If-Match write failed: ${_describe(e)}');
      } finally {
        await _quietDelete(matchKey);
      }
    }

    final ok = canList && canWrite;
    final message = notes.isEmpty
        ? (ifNoneMatch && ifMatch
            ? 'bucket reachable, conditional writes supported'
            : 'bucket reachable')
        : notes.join('; ');
    return ProbeResult(
      ok: ok,
      canList: canList,
      canWrite: canWrite,
      supportsIfNoneMatch: ifNoneMatch,
      supportsIfMatch: ifMatch,
      message: message,
    );
  }

  String? _ifMatchHeader(String? etag) =>
      etag == null ? null : (_bareIfMatch ? normalizeEtag(etag) : etag);

  /// A replace refused although the object still has the ETag it was matched
  /// against: the provider compared the quotes too. Sent once more with the
  /// bare value; a refusal then is a real change by someone else, and so is
  /// any other ETag found first.
  Future<ObjectInfo?> _replaceWithBareIfMatch(
    String key,
    Uint8List bytes,
    Map<String, String> headers,
    String ifMatch,
    AbortSignal? abort,
  ) async {
    final bare = normalizeEtag(ifMatch);
    if (bare == ifMatch.trim()) return null;
    final existing = await head(key);
    if (existing == null || !etagsEqual(existing.etag, ifMatch)) return null;
    try {
      final res = await _request(
        'PUT',
        key: key,
        headers: {...headers, 'if-match': bare},
        body: bytes,
        abort: abort,
      );
      _bareIfMatch = true;
      return ObjectInfo(
        key: key,
        size: bytes.length,
        etag: res.headers['etag'],
        lastModified: _now().toUtc(),
      );
    } on PreconditionFailed {
      return null;
    }
  }

  /// A probe write that passes the capability gates, so the headers reach
  /// the provider whatever the flags currently say.
  Future<ObjectInfo> _probePut(
    String key,
    Uint8List payload, {
    bool ifNoneMatch = false,
    String? ifMatch,
  }) =>
      _putObject(key, payload,
          ifNoneMatch: ifNoneMatch,
          ifMatch: ifMatch,
          contentType: _octetStream,
          gated: false);

  Future<void> _quietDelete(String key) async {
    try {
      await delete(key);
    } on StoreException {
      // Best effort cleanup.
    }
  }

  String _randomHex(int bytes) =>
      List.generate(bytes, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'))
          .join();

  static bool _bytesEqual(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static String _describe(StoreException e) {
    final parts = <String>[e.message];
    if (e.statusCode != null) parts.add('status ${e.statusCode}');
    if (e.code != null) parts.add(e.code!);
    return parts.join(', ');
  }

  // ------------------------------------------------------------- transport

  /// Sends and fully reads a request. Every non-2xx status is turned into a
  /// [StoreException] subclass; a body that fails to arrive counts as a
  /// network failure and is retried like a failed connection.
  Future<http.Response> _request(
    String method, {
    String? key,
    Map<String, String> query = const {},
    Map<String, String> headers = const {},
    List<int>? body,
    void Function(int attempt)? onAttempt,
    Duration extraWait = Duration.zero,
    AbortSignal? abort,
    void Function(int bytes)? onSent,
  }) async {
    final (streamed, bytes) = await _send(method,
        key: key,
        query: query,
        headers: headers,
        body: body,
        buffer: true,
        onAttempt: onAttempt,
        extraWait: extraWait,
        abort: abort,
        onSent: onSent);
    return http.Response.bytes(
      bytes!,
      streamed.statusCode,
      request: streamed.request,
      headers: streamed.headers,
      reasonPhrase: streamed.reasonPhrase,
    );
  }

  /// Sends a request with retries and returns the response once its status
  /// has been checked. With [buffer] the body is read inside the retry loop
  /// and returned as bytes; otherwise the caller owns the body stream. [abort]
  /// closes the connection of the attempt under way and ends the retries with
  /// [WriteAborted].
  Future<(http.StreamedResponse, Uint8List?)> _send(
    String method, {
    String? key,
    Map<String, String> query = const {},
    Map<String, String> headers = const {},
    List<int>? body,
    bool buffer = false,
    void Function(int attempt)? onAttempt,
    Duration extraWait = Duration.zero,
    AbortSignal? abort,
    void Function(int bytes)? onSent,
  }) async {
    final payload = body ?? const <int>[];
    final payloadHash = payload.isEmpty
        ? SigV4.emptyPayloadHash
        : payload.length >= _hashOffFrom
        ? await _hashOff(payload)
        : SigV4.hexSha256(payload);
    final conditional =
        headers.containsKey('if-none-match') || headers.containsKey('if-match');
    final sendTimeout =
        timeout +
        extraWait +
        Duration(seconds: payload.length ~/ _uploadBytesPerSecond);
    final paced = payload.length >= _pacedFrom;
    // The answer to a paced body can only come once the bytes still in the
    // socket's buffer have gone, at a slow line's pace.
    final tail = BodyPace.tailFor(payload.length, timeout + extraWait);
    var resigned = false;
    for (var attempt = 1;; attempt++) {
      if (abort != null && abort.aborted) throw const WriteAborted();
      onAttempt?.call(attempt);
      // A trigger per request and not the signal's own: the client's listener on
      // it holds the request, and with that the whole body.
      final trigger = Completer<void>();
      void pull() {
        if (!trigger.isCompleted) trigger.complete();
      }

      final stopListening = abort?.listen(pull);
      final pace = paced ? BodyPace(payload.length, onSent) : null;
      final req = pace == null
          ? _build(method, key, query, headers, payload, payloadHash, trigger)
          : _build(method, key, query, headers, payload, payloadHash, trigger,
              pace: pace);
      http.StreamedResponse res;
      Uint8List? bytes;
      try {
        final sent = _client.send(req);
        res = pace == null
            ? await sent.timeout(sendTimeout)
            : await pace.watch(sent, idle: timeout, tail: tail, stall: pull);
        if (buffer && _isSuccess(res.statusCode)) {
          bytes = await http.ByteStream(
            res.stream.timeout(timeout + extraWait),
          ).toBytes();
        }
      } on Exception catch (e) {
        // What is left of the attempt closes: a body still going out or an
        // answer still coming in would share the line with the next attempt.
        pull();
        if (abort != null && abort.aborted) throw const WriteAborted();
        // Errors (bugs, a closed client) and TLS failures are not transient.
        if (e is StoreException) rethrow;
        if (e is! TlsException && attempt < maxAttempts) {
          await _backoff(attempt, abort);
          continue;
        }
        throw StoreNetworkFailure('request failed (${e.runtimeType})', cause: e);
      } finally {
        stopListening?.call();
      }
      if (_isSuccess(res.statusCode)) {
        _observeServerDate(res.headers['date']);
        return (res, bytes);
      }
      final errorBody = await _drain(res);
      final error = _errorFor(res.statusCode, res.headers, errorBody, key,
          conditional: conditional);
      if (!resigned &&
          error is StoreAuthFailure &&
          error.code == 'RequestTimeTooSkewed' &&
          (config.endpoint.scheme == 'https' ||
              S3Config.plainHttpAllowed(config.endpoint))) {
        // Nothing was done with a request refused for its time, so it is sent
        // once more, signed by the provider's clock. Only where the answer
        // is the provider's: in plain HTTP across other people's networks
        // anyone on the line could name a time and collect a request signed
        // for it.
        final server = _skewServerTime(errorBody, res.headers['date']);
        if (server != null) {
          resigned = true;
          _signingOffsetMs =
              server.millisecondsSinceEpoch - _now().millisecondsSinceEpoch;
          continue;
        }
      }
      if (error.retryable && attempt < maxAttempts) {
        await _backoff(attempt, abort);
        continue;
      }
      throw error;
    }
  }

  static bool _isSuccess(int status) => status >= 200 && status < 300;

  /// Static, so the closure carries the bytes to the worker and nothing else.
  static Future<String> _hashOff(List<int> body) =>
      Isolate.run(() => SigV4.hexSha256(body));

  /// The provider's time from a `RequestTimeTooSkewed` answer: its
  /// `ServerTime`, else the `Date` header, which comes from the same server
  /// since the body is its own error document.
  static DateTime? _skewServerTime(Uint8List body, String? date) {
    final doc = _parseXml(body);
    final text = doc == null ? null : _text(doc.rootElement, 'ServerTime');
    final fromBody = text == null ? null : DateTime.tryParse(text.trim());
    return (fromBody ?? parseHttpDate(date))?.toUtc();
  }

  /// Records the server clock from a response's `Date` header. Only
  /// successful responses count: an error page may come from a proxy or a
  /// load balancer whose clock is not the one SigV4 is checked against.
  void _observeServerDate(String? header) {
    final serverTime = parseHttpDate(header);
    if (serverTime == null) return;
    _serverTimeOffsetMs =
        serverTime.millisecondsSinceEpoch - _now().millisecondsSinceEpoch;
  }

  http.BaseRequest _build(
    String method,
    String? key,
    Map<String, String> query,
    Map<String, String> headers,
    List<int> payload,
    String payloadHash,
    Completer<void> abortTrigger, {
    BodyPace? pace,
  }) {
    final endpoint = config.endpoint;
    final scheme = endpoint.scheme;
    final defaultPort = scheme == 'https' ? 443 : 80;
    final port = endpoint.hasPort ? endpoint.port : defaultPort;
    // Uri.host strips the brackets from an IPv6 literal.
    final literalHost =
        endpoint.host.contains(':') ? '[${endpoint.host}]' : endpoint.host;
    final hostName =
        config.pathStyle ? literalHost : '${config.bucket}.$literalHost';
    final hostHeader = port == defaultPort ? hostName : '$hostName:$port';

    final basePath = endpoint.path.endsWith('/')
        ? endpoint.path.substring(0, endpoint.path.length - 1)
        : endpoint.path;
    final rawPath = StringBuffer(config.pathStyle ? basePath : '');
    if (config.pathStyle) rawPath.write('/${config.bucket}');
    if (key != null) rawPath.write('/$key');
    var path = SigV4.encodePath(rawPath.toString());
    if (path.isEmpty) path = '/';

    final signed = SigV4.sign(
      method: method,
      host: hostHeader,
      path: path,
      query: query,
      headers: headers,
      payloadHash: payloadHash,
      accessKey: config.accessKey,
      secretKey: config.secretKey,
      region: config.region,
      time: _now().add(Duration(milliseconds: _signingOffsetMs)),
    );

    final queryString = query.isEmpty
        ? ''
        : '?${SigV4.canonicalQuery(query).replaceAll(RegExp(r'=(?=&|$)'), '')}';
    final url = Uri.parse('$scheme://$hostHeader$path$queryString');
    if (pace != null) {
      return _PacedRequest(method, url, payload, pace, abortTrigger.future)
        ..followRedirects = false
        ..contentLength = payload.length
        ..headers.addAll(signed.headers);
    }
    final req = http.AbortableRequest(method, url,
        abortTrigger: abortTrigger.future)
      ..followRedirects = false
      ..headers.addAll(signed.headers)
      ..bodyBytes = payload;
    return req;
  }

  Future<void> _backoff(int attempt, [AbortSignal? abort]) {
    final base = min(300 * pow(2, attempt - 1).toInt(), 8000);
    final jitter = _random.nextInt(base + 1);
    final wait = Future<void>.delayed(Duration(milliseconds: base + jitter));
    if (abort == null) return wait;
    final aborted = Completer<void>();
    final stopListening = abort.listen(aborted.complete);
    return Future.any([wait, aborted.future]).whenComplete(stopListening);
  }

  Future<Uint8List> _drain(http.StreamedResponse res) async {
    try {
      return await http.ByteStream(res.stream.timeout(timeout)).toBytes();
    } catch (_) {
      return Uint8List(0);
    }
  }

  // ------------------------------------------------------------- responses

  StoreException _errorFor(
    int status,
    Map<String, String> headers,
    Uint8List body,
    String? key, {
    required bool conditional,
  }) {
    String? code;
    String? message;
    final doc = body.isEmpty ? null : _parseXml(body);
    if (doc != null && doc.rootElement.localName == 'Error') {
      code = _text(doc.rootElement, 'Code');
      message = _text(doc.rootElement, 'Message');
    }
    return _mapError(status, code, message, key, conditional: conditional);
  }

  StoreException _errorFromDocument(int status, XmlDocument doc, String? key) =>
      _mapError(status, _text(doc.rootElement, 'Code'),
          _text(doc.rootElement, 'Message'), key,
          conditional: false);

  StoreException _mapError(
    int status,
    String? code,
    String? message,
    String? key, {
    required bool conditional,
  }) {
    final text = _trimMessage(message) ?? 'request failed';
    if (status == 401 || status == 403) {
      return StoreAuthFailure(text, statusCode: status, code: code);
    }
    if (status == 404) {
      // A bucket that is gone is not a missing key: a delete there did
      // nothing, and a read says nothing about the object.
      final isKeyMiss = key != null &&
          (code == null || code == 'NoSuchKey' || code == 'NotFound');
      if (isKeyMiss) return ObjectNotFound(key);
      return StoreException(text, statusCode: status, code: code, key: key);
    }
    if (status == 412 && key != null) return PreconditionFailed(key);
    // AWS answers a conditional write that met another request on the same
    // key in flight with 409 and asks for it to be sent again; the retry gets
    // the 200 or the 412 the race decided.
    if (status == 409 &&
        (code == 'ConditionalRequestConflict' || code == 'OperationAborted')) {
      return StoreUnavailable(text, statusCode: status, code: code, key: key);
    }
    if (conditional && _rejectsCondition(status, code, message)) {
      return UnsupportedCondition(key ?? '', statusCode: status, code: code);
    }
    if (status == 429 || status == 500 || status == 502 || status == 503 || status == 504) {
      return StoreUnavailable(text, statusCode: status, code: code, key: key);
    }
    return StoreException(text, statusCode: status, code: code, key: key);
  }

  /// Whether an error answer to a conditional PUT says the provider cannot
  /// evaluate the condition rather than that the condition failed. A 501 or
  /// `NotImplemented` is the documented form; providers without conditional
  /// writes (Backblaze B2) answer the unknown header with a generic 4xx
  /// argument or request error, or with no code and a message naming the
  /// header. 412 and the auth statuses are decided before this is reached.
  static bool _rejectsCondition(int status, String? code, String? message) {
    if (status == 501 || code == 'NotImplemented') return true;
    if (status < 400 || status >= 500) return false;
    switch (code) {
      case 'InvalidArgument':
      case 'InvalidRequest':
      case 'MethodNotAllowed':
      case 'NotImplemented':
        return true;
    }
    if (code == null || code.isEmpty) {
      final m = (message ?? '').toLowerCase();
      return m.contains('if-none-match') ||
          m.contains('if-match') ||
          m.contains('header');
    }
    return false;
  }

  static String? _trimMessage(String? message) {
    if (message == null) return null;
    final m = message.trim();
    if (m.isEmpty) return null;
    return m.length > _maxMessageLength ? m.substring(0, _maxMessageLength) : m;
  }

  ListPage _parseListPage(Uint8List body) {
    final doc = _parseXml(body);
    if (doc == null) {
      throw StoreException('list response was not XML');
    }
    final root = doc.rootElement;
    // A 200 from a proxy or a login page is not an empty bucket.
    if (root.localName != 'ListBucketResult') {
      throw StoreException('list response was not a listing');
    }
    final objects = <ObjectInfo>[];
    for (final c in root.findElements('Contents', namespaceUri: _xmlAny)) {
      final key = _text(c, 'Key');
      if (key == null) continue;
      objects.add(ObjectInfo(
        key: key,
        size: int.tryParse(_text(c, 'Size') ?? '') ?? 0,
        etag: _text(c, 'ETag'),
        lastModified: DateTime.tryParse(_text(c, 'LastModified') ?? ''),
      ));
    }
    final prefixes = <String>[];
    for (final p in root.findElements('CommonPrefixes', namespaceUri: _xmlAny)) {
      final v = _text(p, 'Prefix');
      if (v != null) prefixes.add(v);
    }
    final truncated = _text(root, 'IsTruncated') == 'true';
    String? next;
    if (truncated) {
      final lastKey = objects.isEmpty ? null : objects.last.key;
      final lastPrefix = prefixes.isEmpty ? null : prefixes.last;
      if (lastPrefix != null && (lastKey == null || lastPrefix.compareTo(lastKey) > 0)) {
        // Every key under the rolled-up prefix sorts before this sentinel,
        // so the next page starts after the whole group.
        next = '$lastPrefix\u{10FFFF}';
      } else {
        next = lastKey;
      }
    }
    return ListPage(
      objects: objects,
      commonPrefixes: prefixes,
      isTruncated: truncated,
      nextStartAfter: next,
    );
  }

  static XmlDocument? _parseXml(List<int> body) {
    if (body.isEmpty) return null;
    try {
      return XmlDocument.parse(utf8.decode(body));
    } on Exception {
      return null;
    }
  }

  static String? _text(XmlNode parent, String name) {
    final it = parent.findElements(name, namespaceUri: _xmlAny);
    if (it.isEmpty) return null;
    return it.first.innerText;
  }

  ObjectInfo _infoFromHeaders(String key, Map<String, String> headers) =>
      ObjectInfo(
        key: key,
        size: int.tryParse(headers['content-length'] ?? '') ?? 0,
        etag: headers['etag'],
        lastModified: parseHttpDate(headers['last-modified']),
      );

  static String? _rangeHeader(int? start, int? end) {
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

  static const _months = {
    'Jan': 1, 'Feb': 2, 'Mar': 3, 'Apr': 4, 'May': 5, 'Jun': 6,
    'Jul': 7, 'Aug': 8, 'Sep': 9, 'Oct': 10, 'Nov': 11, 'Dec': 12,
  };

  /// Parses an RFC 7231 date (`Fri, 24 May 2013 00:00:00 GMT`) as UTC.
  static DateTime? parseHttpDate(String? value) {
    if (value == null) return null;
    final m = RegExp(
            r'^\w{3}, (\d{1,2}) (\w{3}) (\d{4}) (\d{2}):(\d{2}):(\d{2}) GMT$')
        .firstMatch(value.trim());
    if (m == null) return DateTime.tryParse(value);
    final month = _months[m.group(2)];
    if (month == null) return null;
    return DateTime.utc(
      int.parse(m.group(3)!),
      month,
      int.parse(m.group(1)!),
      int.parse(m.group(4)!),
      int.parse(m.group(5)!),
      int.parse(m.group(6)!),
    );
  }
}

/// A request whose body the connection pulls in pieces, so each piece is counted
/// as the socket takes it. The pieces are views, the body is not copied.
class _PacedRequest extends http.BaseRequest with http.Abortable {
  _PacedRequest(
    super.method,
    super.url,
    this._payload,
    this._pace,
    this.abortTrigger,
  );

  static const _piece = 64 * 1024;

  final List<int> _payload;
  final BodyPace _pace;

  @override
  final Future<void>? abortTrigger;

  @override
  http.ByteStream finalize() {
    super.finalize();
    return http.ByteStream(_pieces());
  }

  Stream<List<int>> _pieces() async* {
    final payload = _payload;
    for (var at = 0; at < payload.length; at += _piece) {
      final end = min(at + _piece, payload.length);
      final piece = payload is Uint8List
          ? Uint8List.sublistView(payload, at, end)
          : payload.sublist(at, end);
      // Counted when the connection asks for the next one: a paused listener
      // holds this generator at the yield.
      yield piece;
      _pace.took(end - at);
    }
  }
}
