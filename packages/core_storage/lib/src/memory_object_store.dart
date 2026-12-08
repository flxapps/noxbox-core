import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;

import 'object_store.dart';
import 'post_policy.dart';
import 's3_config.dart';
import 'sigv4.dart';
import 'store_capabilities.dart';

/// In-memory [ObjectStore] with S3 semantics: lexicographic listing,
/// `startAfter`, delimiter grouping, `If-None-Match`, `If-Match`, multipart
/// uploads.
///
/// [onRequest] runs before every operation and can throw to inject failures
/// in tests (`(op, key) => throw StoreNetworkFailure('offline')`).
///
/// It is also a [ServerClock] whose server is the local machine: the offset
/// is always zero, so a session on a memory store takes the same
/// server-time purge path as one on a real provider.
class MemoryObjectStore
    implements
        ObjectStore,
        ServerClock,
        MultipartLister,
        MultipartPartLister,
        PublicAccess,
        DescribedStore,
        StreamingWrites {
  MemoryObjectStore({
    this.onRequest,
    this.supportsConditionalWrites = true,
    bool? supportsIfMatch,
  }) : supportsIfMatch = supportsIfMatch ?? supportsConditionalWrites;

  final FutureOr<void> Function(String op, String key)? onRequest;

  /// Whether a public ACL on an object is obeyed. A store that ignores it takes
  /// the write and keeps the object private, as MinIO does.
  bool honoursAcl = true;

  /// Whether a write asking for a public ACL fails, as on a bucket that has
  /// ACLs turned off.
  bool rejectsAcl = false;

  /// Whether the bucket policy calls are there.
  bool supportsBucketPolicy = true;

  /// Whether a public HTML object is served with its own type and inline.
  bool servesHtmlInline = true;

  /// Whether anyone can list, which a sound bucket refuses.
  bool anonymousListOpen = false;

  /// Whether anyone can read every object.
  bool anonymousReadOpen = false;

  /// What a provider answers to `UploadPartCopy`, null when it does it. A copy
  /// with a known size of [partCopySize] or more goes that way.
  StoreException? partCopyRefusal;

  int partCopySize = 5 * 1024 * 1024 * 1024;

  /// How many reads of a public object a new bucket policy takes to apply.
  int policyDelayReads = 0;

  String? _policy;

  /// What stamps a new multipart upload; a test moves it to age one.
  DateTime Function() initiatedNow = DateTime.now;

  /// Whether `If-None-Match` is evaluated; when `false` such a write throws
  /// [UnsupportedCondition] like a provider without the header would.
  final bool supportsConditionalWrites;

  /// The same for `If-Match`. Follows [supportsConditionalWrites] unless set
  /// on its own, so a store can mimic a provider that has one header only.
  final bool supportsIfMatch;

  /// Everything, as far as the condition flags allow.
  @override
  StoreCapabilities get capabilities => StoreCapabilities(
        conditionalCreate: supportsConditionalWrites,
        conditionalReplace: supportsIfMatch,
        minPartBytes: 1,
        streamingUpload: true,
      );

  /// What [space] answers; null as on S3 unless a test sets it or
  /// [capacityBytes].
  StoreSpace? spaceAnswer;

  /// A limit on the bytes stored, as a full Dropbox has: a write past it fails
  /// with [StoreFull] and stores nothing. [space] reports against it.
  int? capacityBytes;

  @override
  Future<StoreSpace?> space() async {
    await _before('space', '');
    final answer = spaceAnswer;
    if (answer != null) return answer;
    final capacity = capacityBytes;
    if (capacity == null) return null;
    return StoreSpace(usedBytes: totalBytes, freeBytes: capacity - totalBytes);
  }

  void _checkRoom(String key, int length) {
    final capacity = capacityBytes;
    if (capacity == null) return;
    final replaced = _objects[key]?.bytes.length ?? 0;
    if (totalBytes - replaced + length > capacity) {
      throw StoreFull(key, statusCode: 507);
    }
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
    final body = BytesBuilder(copy: false);
    await for (final chunk in open(0)) {
      if (abort != null && abort.aborted) throw const WriteAborted();
      body.add(chunk);
      onSent?.call(chunk.length);
      if (body.length > length) {
        throw StoreException('body longer than announced', key: key);
      }
    }
    if (body.length != length) {
      throw StoreException('body shorter than announced', key: key);
    }
    return put(key, body.takeBytes(), ifNoneMatch: ifNoneMatch);
  }

  final SplayTreeMap<String, _StoredObject> _objects =
      SplayTreeMap(compareObjectKeys);
  final Map<String, _MultipartUpload> _uploads = {};
  int _uploadCounter = 0;

  /// Snapshot of the stored bytes, keyed by object key.
  Map<String, Uint8List> get objects =>
      {for (final e in _objects.entries) e.key: e.value.bytes};

  int get objectCount => _objects.length;

  int get totalBytes => _objects.values.fold(0, (a, o) => a + o.bytes.length);

  /// Number of calls per operation name, for asserting request budgets.
  final Map<String, int> callCounts = {};

  Future<void> _before(String op, String key) async {
    callCounts[op] = (callCounts[op] ?? 0) + 1;
    final hook = onRequest;
    if (hook != null) await hook(op, key);
  }

  @override
  Future<ObjectInfo> put(
    String key,
    Uint8List bytes, {
    bool ifNoneMatch = false,
    String? ifMatch,
    String contentType = 'application/octet-stream',
    bool publicRead = false,
  }) async {
    await _before('put', key);
    checkObjectKey(key);
    if (publicRead) {
      checkPublicKey(key);
      if (rejectsAcl) {
        throw StoreException(
          'acl refused',
          statusCode: 400,
          code: 'AccessControlListNotSupported',
          key: key,
        );
      }
    }
    if (ifNoneMatch || ifMatch != null) {
      if (ifNoneMatch && !supportsConditionalWrites) {
        throw UnsupportedCondition(key);
      }
      if (ifMatch != null && !supportsIfMatch) throw UnsupportedCondition(key);
      final existing = _objects[key];
      if (ifNoneMatch && existing != null) throw PreconditionFailed(key);
      if (ifMatch != null &&
          (existing == null || !etagsEqual(existing.etag, ifMatch))) {
        throw PreconditionFailed(key);
      }
    }
    _checkRoom(key, bytes.length);
    final stored = _StoredObject(
      Uint8List.fromList(bytes),
      DateTime.now().toUtc(),
      contentType: contentType,
      publicRead: publicRead && honoursAcl,
    );
    _objects[key] = stored;
    return stored.info(key);
  }

  @override
  Future<ObjectInfo> copy(
    String fromKey,
    String toKey, {
    int? size,
    bool publicRead = false,
  }) async {
    await _before('copy', toKey);
    checkObjectKey(fromKey);
    checkObjectKey(toKey);
    if (publicRead) {
      checkPublicKey(toKey);
      if (rejectsAcl) {
        throw StoreException(
          'acl refused',
          statusCode: 400,
          code: 'AccessControlListNotSupported',
          key: toKey,
        );
      }
    }
    final source = _objects[fromKey];
    if (source == null) throw ObjectNotFound(toKey);
    final refusal = partCopyRefusal;
    if (refusal != null && size != null && size >= partCopySize) throw refusal;
    final stored = _StoredObject(
      source.bytes,
      DateTime.now().toUtc(),
      contentType: source.contentType,
      publicRead: publicRead && honoursAcl,
    );
    _objects[toKey] = stored;
    return stored.info(toKey);
  }

  @override
  Future<void> probePartCopy(String fromKey, String toKey, int size) async {
    await _before('probePartCopy', toKey);
    if (!_objects.containsKey(fromKey)) throw ObjectNotFound(fromKey);
    final refusal = partCopyRefusal;
    if (refusal != null) throw refusal;
  }

  /// Whether a stored object carries a public ACL.
  bool isPublicObject(String key) => _objects[key]?.publicRead ?? false;

  // ------------------------------------------------------------ public access

  @override
  String get bucketName => 'memory';

  @override
  String get bucketIdentity => 'memory/memory';

  @override
  List<Uri> get publicBases => [Uri.parse('https://memory.invalid/memory')];

  bool _policyOpens(String key) {
    final policy = _policy;
    if (policy == null) return false;
    if (policyDelayReads > 0) {
      policyDelayReads--;
      return false;
    }
    return key.startsWith(kPublicPrefix) &&
        policy.contains('arn:aws:s3:::memory/$kPublicPrefix*');
  }

  @override
  Future<AnonymousResponse> anonymousGet(Uri url) async {
    await _before('anonymousGet', url.path);
    final base = publicBases.first.path;
    if (!url.path.startsWith(base)) {
      return AnonymousResponse(0, const {}, Uint8List(0));
    }
    final key = url.path.substring(base.length).replaceFirst('/', '');
    if (key.isEmpty) {
      return anonymousListOpen
          ? AnonymousResponse(200, const {}, Uint8List(0))
          : AnonymousResponse(403, const {}, Uint8List(0));
    }
    final o = _objects[key];
    final open = anonymousReadOpen || _policyOpens(key) || (o?.publicRead ?? false);
    if (!open) return AnonymousResponse(403, const {}, Uint8List(0));
    if (o == null) return AnonymousResponse(404, const {}, Uint8List(0));
    return AnonymousResponse(
      200,
      {
        'content-type': servesHtmlInline
            ? o.contentType
            : 'application/octet-stream',
        'cache-control': ?o.cacheControl,
      },
      Uint8List.fromList(o.bytes),
    );
  }

  /// Whether a signed form POST without credentials is taken, as S3 does.
  bool acceptsPostUpload = true;

  /// Whether a form with a good signature is taken whatever its key, size or
  /// fields, as a provider that checks only the signature would.
  bool ignoresPostConditions = false;

  static final S3Config _postConfig = S3Config(
    endpoint: Uri.parse('https://memory.invalid'),
    region: 'memory',
    bucket: 'memory',
    accessKey: 'MEMORYACCESSKEY',
    secretKey: 'memory-secret',
    pathStyle: true,
  );

  @override
  PostPolicy signPostPolicy({
    required String keyPrefix,
    required int maxBytes,
    required DateTime expires,
  }) {
    checkUploadPrefix(keyPrefix);
    return S3PostPolicy.sign(
      _postConfig,
      keyPrefix: keyPrefix,
      maxBytes: maxBytes,
      expires: expires,
      now: DateTime.now(),
    );
  }

  /// Checks the form the way S3 does: the signature over the policy, the
  /// expiry, every condition, and no field the policy does not name.
  @override
  Future<AnonymousResponse> anonymousPost(
    Uri url,
    Map<String, String> fields,
    Uint8List file,
  ) async {
    await _before('anonymousPost', fields['key'] ?? '');
    AnonymousResponse answer(int status) =>
        AnonymousResponse(status, const {}, Uint8List(0));
    final base = publicBases.first;
    if (url.host != base.host ||
        (url.path != base.path && url.path != '${base.path}/')) {
      return answer(404);
    }
    if (!acceptsPostUpload) return answer(501);
    final key = fields['key'];
    final encoded = fields['policy'];
    final date = fields['x-amz-date'];
    if (key == null || encoded == null || date == null) return answer(400);
    final at = DateTime.tryParse(
      '${date.substring(0, 8)}T${date.substring(9, 15)}Z',
    );
    if (at == null) return answer(400);
    final signature = crypto.Hmac(
      crypto.sha256,
      SigV4.signingKey(_postConfig.secretKey, at, _postConfig.region, 's3'),
    ).convert(utf8.encode(encoded)).toString();
    if (fields['x-amz-signature'] != signature) return answer(403);
    final Map<String, dynamic> policy;
    try {
      policy = jsonDecode(utf8.decode(base64Decode(encoded)))
          as Map<String, dynamic>;
    } on Object {
      return answer(400);
    }
    final expiry = DateTime.tryParse('${policy['expiration']}');
    if (expiry == null || !expiry.isAfter(DateTime.now())) return answer(403);
    final covered = <String>{'policy', 'x-amz-signature'};
    final conditions =
        ignoresPostConditions ? const [] : policy['conditions'] as List;
    for (final c in conditions) {
      if (c is Map) {
        for (final e in c.entries) {
          final name = '${e.key}';
          covered.add(name);
          final have = name == 'bucket' ? bucketName : fields[name];
          if (have != '${e.value}') return answer(403);
        }
      } else if (c is List && c.first == 'starts-with') {
        final name = '${c[1]}'.substring(1);
        covered.add(name);
        if (!(fields[name] ?? '').startsWith('${c[2]}')) return answer(403);
      } else if (c is List && c.first == 'content-length-range') {
        if (file.length < (c[1] as int) || file.length > (c[2] as int)) {
          return answer(400);
        }
      }
    }
    if (!ignoresPostConditions &&
        fields.keys.any((f) => !covered.contains(f))) {
      return answer(403);
    }
    checkObjectKey(key);
    _objects[key] = _StoredObject(
      Uint8List.fromList(file),
      DateTime.now().toUtc(),
      contentType: fields['Content-Type'] ?? 'application/octet-stream',
    );
    return answer(204);
  }

  void _checkPolicyCalls() {
    if (!supportsBucketPolicy) {
      throw StoreException('not implemented', statusCode: 501, code: 'NotImplemented');
    }
  }

  @override
  Future<String?> getBucketPolicy() async {
    await _before('getBucketPolicy', '');
    _checkPolicyCalls();
    return _policy;
  }

  @override
  Future<void> putBucketPolicy(String policy) async {
    await _before('putBucketPolicy', '');
    _checkPolicyCalls();
    _policy = policy;
  }

  @override
  Future<ObjectInfo> putPage(
    String key,
    Uint8List bytes, {
    required String contentType,
    required String cacheControl,
    bool publicRead = false,
  }) async {
    final info = await put(
      key,
      bytes,
      contentType: contentType,
      publicRead: publicRead,
    );
    final o = _objects[key]!;
    _objects[key] = _StoredObject(
      o.bytes,
      o.lastModified,
      etag: o.etag,
      contentType: o.contentType,
      publicRead: o.publicRead,
      cacheControl: keepsCacheControl ? cacheControl : null,
    );
    return info;
  }

  /// Whether `Cache-Control` given on a write comes back on a read.
  bool keepsCacheControl = true;

  @override
  Future<void> deleteBucketPolicy() async {
    await _before('deleteBucketPolicy', '');
    _checkPolicyCalls();
    _policy = null;
  }

  @override
  Future<Uint8List> get(String key, {int? start, int? end}) async {
    await _before('get', key);
    checkObjectKey(key);
    final o = _objects[key];
    if (o == null) throw ObjectNotFound(key);
    return _range(o, key, start, end);
  }

  static Uint8List _range(_StoredObject o, String key, int? start, int? end) {
    if (start == null && end == null) return Uint8List.fromList(o.bytes);
    final s = start ?? 0;
    final e = (end == null ? o.bytes.length - 1 : end.clamp(0, o.bytes.length - 1));
    if (s > e || s >= o.bytes.length) {
      throw StoreException('range not satisfiable', statusCode: 416, key: key);
    }
    return Uint8List.fromList(o.bytes.sublist(s, e + 1));
  }

  @override
  Future<ObjectData> getWithInfo(String key, {int? start, int? end}) async {
    await _before('get', key);
    checkObjectKey(key);
    final o = _objects[key];
    if (o == null) throw ObjectNotFound(key);
    final bytes = _range(o, key, start, end);
    return ObjectData(
      bytes: bytes,
      info: ObjectInfo(
        key: key,
        size: bytes.length,
        etag: o.etag,
        lastModified: o.lastModified,
      ),
    );
  }

  @override
  Future<Stream<List<int>>> getStream(String key, {int? start, int? end}) async {
    final bytes = await get(key, start: start, end: end);
    const chunk = 64 * 1024;
    Stream<List<int>> gen() async* {
      for (var i = 0; i < bytes.length; i += chunk) {
        yield bytes.sublist(i, (i + chunk).clamp(0, bytes.length));
      }
    }

    return gen();
  }

  @override
  Future<ObjectInfo?> head(String key) async {
    await _before('head', key);
    checkObjectKey(key);
    return _objects[key]?.info(key);
  }

  @override
  Future<ListPage> list({
    required String prefix,
    String? startAfter,
    int maxKeys = 1000,
    String? delimiter,
  }) async {
    await _before('list', prefix);
    final objects = <ObjectInfo>[];
    final prefixes = <String>[];
    final seenPrefixes = <String>{};
    var truncated = false;
    String? lastKey;
    for (final entry in _objects.entries) {
      final key = entry.key;
      if (!key.startsWith(prefix)) {
        if (compareObjectKeys(key, prefix) > 0 && objects.isNotEmpty) break;
        continue;
      }
      if (startAfter != null && compareObjectKeys(key, startAfter) <= 0) {
        continue;
      }
      final full = objects.length + prefixes.length >= maxKeys;
      if (delimiter != null) {
        final rest = key.substring(prefix.length);
        final idx = rest.indexOf(delimiter);
        if (idx >= 0) {
          final common = prefix + rest.substring(0, idx + delimiter.length);
          if (seenPrefixes.contains(common)) {
            // Rolled into a prefix that is already on this page, so the page
            // stays the same size and the cursor moves past this key.
            lastKey = key;
            continue;
          }
          if (full) {
            truncated = true;
            break;
          }
          seenPrefixes.add(common);
          prefixes.add(common);
          lastKey = key;
          continue;
        }
      }
      if (full) {
        truncated = true;
        break;
      }
      objects.add(entry.value.info(key));
      lastKey = key;
    }
    return ListPage(
      objects: objects,
      commonPrefixes: prefixes,
      isTruncated: truncated,
      nextStartAfter: truncated ? lastKey : null,
    );
  }

  @override
  Future<void> delete(String key) async {
    await _before('delete', key);
    _objects.remove(key);
  }

  @override
  Future<void> deleteMany(List<String> keys) async {
    await _before('deleteMany', keys.isEmpty ? '' : keys.first);
    for (final k in keys) {
      _objects.remove(k);
    }
  }

  @override
  Future<String> createMultipartUpload(String key) async {
    await _before('createMultipartUpload', key);
    checkObjectKey(key);
    final id = 'upload-${++_uploadCounter}';
    _uploads[id] = _MultipartUpload(key, initiatedNow());
    return id;
  }

  @override
  Future<PartEtag> uploadPart(
    String key,
    String uploadId,
    int partNumber,
    Uint8List bytes,
  ) async {
    await _before('uploadPart', key);
    final up = _uploads[uploadId];
    if (up == null || up.key != key) {
      throw StoreException('no such upload', statusCode: 404, code: 'NoSuchUpload', key: key);
    }
    if (partNumber < 1 || partNumber > 10000) {
      throw StoreException('invalid part number', statusCode: 400, code: 'InvalidArgument', key: key);
    }
    final etag = '"${crypto.md5.convert(bytes)}"';
    up.parts[partNumber] = _Part(Uint8List.fromList(bytes), etag);
    return PartEtag(partNumber, etag);
  }

  @override
  Future<ObjectInfo> completeMultipartUpload(
    String key,
    String uploadId,
    List<PartEtag> parts,
  ) async {
    await _before('completeMultipartUpload', key);
    final up = _uploads[uploadId];
    if (up == null || up.key != key) {
      throw StoreException('no such upload', statusCode: 404, code: 'NoSuchUpload', key: key);
    }
    final builder = BytesBuilder(copy: false);
    var last = 0;
    for (final p in parts) {
      if (p.partNumber <= last) {
        throw StoreException('parts out of order', statusCode: 400, code: 'InvalidPartOrder', key: key);
      }
      last = p.partNumber;
      final stored = up.parts[p.partNumber];
      if (stored == null || stored.etag != p.etag) {
        throw StoreException('invalid part', statusCode: 400, code: 'InvalidPart', key: key);
      }
      builder.add(stored.bytes);
    }
    _checkRoom(key, builder.length);
    _uploads.remove(uploadId);
    final obj = _StoredObject(builder.takeBytes(), DateTime.now().toUtc(),
        etag: '"${multipartEtagOf(parts)}"');
    _objects[key] = obj;
    return obj.info(key);
  }

  @override
  Future<void> abortMultipartUpload(String key, String uploadId) async {
    await _before('abortMultipartUpload', key);
    _uploads.remove(uploadId);
  }

  @override
  Future<List<StoredPart>> listParts(String key, String uploadId) async {
    await _before('listParts', key);
    final up = _uploads[uploadId];
    if (up == null || up.key != key) {
      throw StoreException('no such upload', statusCode: 404, code: 'NoSuchUpload', key: key);
    }
    final numbers = up.parts.keys.toList()..sort();
    return [
      for (final n in numbers)
        StoredPart(n, up.parts[n]!.bytes.length, up.parts[n]!.etag),
    ];
  }

  @override
  Stream<PendingMultipart> listMultipartUploads({
    required String prefix,
  }) async* {
    await _before('listMultipartUploads', prefix);
    for (final e in _uploads.entries.toList()) {
      if (!e.value.key.startsWith(prefix)) continue;
      yield PendingMultipart(
        key: e.value.key,
        uploadId: e.key,
        initiated: e.value.initiated,
      );
    }
  }

  /// Pending multipart uploads (for asserting cleanup in tests).
  int get pendingUploads => _uploads.length;

  /// The store runs in-process, so server time is local time.
  @override
  int? get serverTimeOffsetMs => 0;
}

class _StoredObject {
  _StoredObject(
    this.bytes,
    this.lastModified, {
    String? etag,
    this.contentType = 'application/octet-stream',
    this.publicRead = false,
    this.cacheControl,
  }) : etag = etag ?? '"${crypto.md5.convert(bytes)}"';

  final Uint8List bytes;
  final DateTime lastModified;
  final String etag;
  final String contentType;
  final bool publicRead;
  final String? cacheControl;

  ObjectInfo info(String key) =>
      ObjectInfo(key: key, size: bytes.length, etag: etag, lastModified: lastModified);
}

class _MultipartUpload {
  _MultipartUpload(this.key, this.initiated);

  final String key;
  final DateTime initiated;
  final Map<int, _Part> parts = {};
}

class _Part {
  _Part(this.bytes, this.etag);

  final Uint8List bytes;
  final String etag;
}
