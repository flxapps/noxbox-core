import 'dart:async';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;

import 'post_policy.dart';

export 'post_policy.dart' show PostPolicy;

/// Minimal object-store contract the rest of Noxbox is written against.
///
/// Keys are plain strings without a leading slash (`ops/<deviceId>/<seq>`).
/// Listing is lexicographic by key, which the sync engine relies on.
/// Rejects keys no S3 client can address: the empty key and keys with a
/// `.` or `..` path segment, which every HTTP stack normalises away before
/// the request leaves the process, so the signed path and the sent path
/// would differ.
void checkObjectKey(String key) {
  if (key.isEmpty) {
    throw StoreException('empty object key', code: 'InvalidKey');
  }
  for (final segment in key.split('/')) {
    if (segment == '.' || segment == '..') {
      throw StoreException('object key contains a dot segment',
          code: 'InvalidKey', key: key);
    }
  }
}

/// Orders keys the way S3 lists them: by Unicode code point, which equals
/// UTF-8 byte order. [String.compareTo] orders by UTF-16 code unit instead
/// and puts supplementary characters before U+E000..U+FFFF.
int compareObjectKeys(String a, String b) {
  final n = a.length < b.length ? a.length : b.length;
  for (var i = 0; i < n; i++) {
    final x = a.codeUnitAt(i);
    final y = b.codeUnitAt(i);
    if (x == y) continue;
    return _codePointRank(x) - _codePointRank(y);
  }
  return a.length - b.length;
}

/// Maps a UTF-16 code unit onto a value that sorts surrogates (the
/// supplementary planes) above every BMP code unit.
int _codePointRank(int unit) {
  if (unit >= 0xE000) return unit - 0x800;
  if (unit >= 0xD800) return unit + 0x2000;
  return unit;
}

/// The one prefix anything may ever be made public under.
const String kPublicPrefix = 'links/';

/// Refuses a POST policy whose uploads could land under [kPublicPrefix].
void checkUploadPrefix(String prefix) {
  if (prefix.isEmpty ||
      !prefix.endsWith('/') ||
      prefix.startsWith(kPublicPrefix) ||
      kPublicPrefix.startsWith(prefix)) {
    throw StoreException(
      'uploads may not reach $kPublicPrefix',
      code: 'PublicUploadPrefix',
    );
  }
}

/// Refuses to make [key] public outside [kPublicPrefix]. Every store runs this
/// before it sends a public ACL, whoever asked.
void checkPublicKey(String key) {
  if (!key.startsWith(kPublicPrefix) || key.length == kPublicPrefix.length) {
    throw StoreException(
      'only objects under $kPublicPrefix may be public',
      code: 'NotPublicPrefix',
    );
  }
}

abstract interface class ObjectStore {
  /// Stores [bytes] under [key]. With [ifNoneMatch] the write is conditional
  /// (`If-None-Match: *`) and throws [PreconditionFailed] when the key exists.
  /// With [ifMatch] (`If-Match: <etag>`) it throws [PreconditionFailed] when
  /// the stored object's ETag differs or the key is absent. Backends that
  /// cannot express a condition throw [UnsupportedCondition] without writing.
  /// The returned [ObjectInfo] carries the new ETag when the backend reports
  /// one. With [publicRead] the write asks for `x-amz-acl: public-read`, which
  /// only a key under [kPublicPrefix] may ([checkPublicKey]).
  Future<ObjectInfo> put(
    String key,
    Uint8List bytes, {
    bool ifNoneMatch = false,
    String? ifMatch,
    String contentType = 'application/octet-stream',
    bool publicRead = false,
  });

  /// Copies [fromKey] to [toKey] inside this bucket on the server, so no byte
  /// travels through this device. The copy keeps the content type. With
  /// [publicRead] it asks for `x-amz-acl: public-read` ([checkPublicKey]).
  /// [size] is the length of the source when the caller knows it; an object too
  /// large for one `CopyObject` needs it to be copied in parts. Throws
  /// [ObjectNotFound] when the source is absent.
  Future<ObjectInfo> copy(
    String fromKey,
    String toKey, {
    int? size,
    bool publicRead = false,
  });

  /// Reads the whole object or the inclusive byte range [start]..[end].
  /// Throws [ObjectNotFound].
  Future<Uint8List> get(String key, {int? start, int? end});

  /// Reads the whole object, or the inclusive byte range [start]..[end],
  /// together with its [ObjectInfo] from the same response, so the ETag
  /// belongs to exactly the bytes returned and can be used as an `ifMatch`
  /// precondition. A range's ETag is the whole object's, which tells two
  /// ranges of one version from ranges of two. [ObjectInfo.size] is the length
  /// of the bytes returned. Throws [ObjectNotFound].
  Future<ObjectData> getWithInfo(String key, {int? start, int? end});

  /// Streams the object body. Throws [ObjectNotFound] before the first event.
  Future<Stream<List<int>>> getStream(String key, {int? start, int? end});

  /// Returns `null` when the key does not exist.
  Future<ObjectInfo?> head(String key);

  /// One page of keys under [prefix], strictly after [startAfter].
  Future<ListPage> list({
    required String prefix,
    String? startAfter,
    int maxKeys = 1000,
    String? delimiter,
  });

  /// Deleting a missing key is not an error.
  Future<void> delete(String key);

  Future<void> deleteMany(List<String> keys);

  Future<String> createMultipartUpload(String key);

  /// Part numbers start at 1. Parts except the last must be at least 5 MiB
  /// on real S3; the in-memory fake does not enforce this.
  Future<PartEtag> uploadPart(
    String key,
    String uploadId,
    int partNumber,
    Uint8List bytes,
  );

  Future<ObjectInfo> completeMultipartUpload(
    String key,
    String uploadId,
    List<PartEtag> parts,
  );

  Future<void> abortMultipartUpload(String key, String uploadId);
}

/// A multipart upload the backend still holds parts of.
class PendingMultipart {
  const PendingMultipart({
    required this.key,
    required this.uploadId,
    this.initiated,
  });

  final String key;
  final String uploadId;

  /// When the upload was started, by the backend's clock.
  final DateTime? initiated;
}

/// A store that can say which multipart uploads were never completed or
/// aborted. A process that dies right after starting one is the only one who
/// knew its id, and the parts cost storage until something aborts them.
abstract interface class MultipartLister {
  Stream<PendingMultipart> listMultipartUploads({required String prefix});
}

/// A part an unfinished multipart upload holds at the store.
class StoredPart {
  const StoredPart(this.partNumber, this.size, this.etag);

  final int partNumber;
  final int size;
  final String etag;
}

/// A store that can say which parts an unfinished multipart upload holds, so
/// a resume can check its own record against what the store really has.
abstract interface class MultipartPartLister {
  /// Every part of [uploadId], by ascending number. Throws a [StoreException]
  /// with code `NoSuchUpload` once the upload was completed or aborted.
  Future<List<StoredPart>> listParts(String key, String uploadId);
}

/// The ETag S3 gives an object assembled from [parts]: the MD5 of the parts'
/// MD5s, a dash and their count. Null when an ETag is not a plain MD5, as on a
/// store that makes up its own.
String? multipartEtagOf(List<PartEtag> parts) {
  if (parts.isEmpty) return null;
  final ordered = [...parts]
    ..sort((a, b) => a.partNumber.compareTo(b.partNumber));
  final digests = <int>[];
  for (final p in ordered) {
    final hex = normalizeEtag(p.etag).toLowerCase();
    if (!RegExp(r'^[0-9a-f]{32}$').hasMatch(hex)) return null;
    for (var i = 0; i < 32; i += 2) {
      digests.add(int.parse(hex.substring(i, i + 2), radix: 16));
    }
  }
  return '${crypto.md5.convert(digests)}-${ordered.length}';
}

/// Tells writes in flight to give up. One signal serves any number of writes,
/// and each stops listening when it ends, so a long-lived signal holds on to
/// none of their bodies.
class AbortSignal {
  bool _aborted = false;
  final List<void Function()> _listeners = [];

  bool get aborted => _aborted;

  void abort() {
    if (_aborted) return;
    _aborted = true;
    final now = [..._listeners];
    _listeners.clear();
    for (final listener in now) {
      listener();
    }
  }

  /// Calls [onAbort] once, right away if already aborted. Returns what ends the
  /// listening.
  void Function() listen(void Function() onAbort) {
    if (_aborted) {
      onAbort();
      return () {};
    }
    _listeners.add(onAbort);
    return () => _listeners.remove(onAbort);
  }
}

/// A write given up on through its [AbortSignal]. Says nothing about the bucket:
/// the object or part may or may not have landed, whole, and sending it again
/// replaces it.
class WriteAborted implements Exception {
  const WriteAborted();

  @override
  String toString() => 'WriteAborted';
}

/// A store that can drop a write mid-request by closing its connection, so that
/// stopping does not have to wait for a slow uplink.
///
/// [onSent] hears the bytes of the body as the connection takes them, every
/// attempt again from zero, so a caller can tell a slow line from a dead one.
abstract interface class AbortableWrites {
  /// [ObjectStore.put] without conditions. Throws [WriteAborted] once [abort]
  /// fired, also from between retries.
  Future<ObjectInfo> putAbortable(
    String key,
    Uint8List bytes,
    AbortSignal abort, {
    void Function(int bytes)? onSent,
  });

  /// [ObjectStore.uploadPart]. Throws [WriteAborted] once [abort] fired, also
  /// from between retries.
  Future<PartEtag> uploadPartAbortable(
    String key,
    String uploadId,
    int partNumber,
    Uint8List bytes,
    AbortSignal abort, {
    void Function(int bytes)? onSent,
  });
}

/// What a request without credentials got back.
class AnonymousResponse {
  const AnonymousResponse(this.status, this.headers, this.bytes);

  /// Zero when the request never got an answer.
  final int status;
  final Map<String, String> headers;
  final Uint8List bytes;

  bool get ok => status >= 200 && status < 300;
}

/// What it takes to find out and change what the world may read. Used only for
/// public links, and only ever under [kPublicPrefix].
abstract interface class PublicAccess {
  /// Bucket name as it appears in a policy.
  String get bucketName;

  /// Says which bucket this is, without credentials. Stable across devices.
  String get bucketIdentity;

  /// The addresses this bucket may be reachable under without credentials, the
  /// one to prefer first. No trailing slash.
  List<Uri> get publicBases;

  /// GET without credentials, for a URL built from a [publicBases] entry.
  Future<AnonymousResponse> anonymousGet(Uri url);

  /// A form that lets one request without credentials upload an object under
  /// [keyPrefix] of at most [maxBytes] until [expires], and nothing else. Signed
  /// here, so the secret never leaves the store. [keyPrefix] may not lie under
  /// [kPublicPrefix]: an upload must never land where the world reads.
  PostPolicy signPostPolicy({
    required String keyPrefix,
    required int maxBytes,
    required DateTime expires,
  });

  /// POSTs a form as a page would, without credentials: [fields] in their
  /// order, then [file] as `file`. Status 0 when no answer came.
  Future<AnonymousResponse> anonymousPost(
    Uri url,
    Map<String, String> fields,
    Uint8List file,
  );

  /// Starts a multipart upload at [toKey], copies a first part from [fromKey]
  /// and aborts, so nothing stays. Throws a [StoreException] when the provider
  /// refuses `UploadPartCopy`, which an object of 5 GiB or more needs to be copied
  /// inside the bucket.
  Future<void> probePartCopy(String fromKey, String toKey, int size);

  /// Writes a page or script that browsers load from [publicBases], with
  /// [cacheControl] kept on the object and sent back with every GET, so a
  /// browser asks again instead of holding an old copy.
  Future<ObjectInfo> putPage(
    String key,
    Uint8List bytes, {
    required String contentType,
    required String cacheControl,
    bool publicRead = false,
  });

  /// The bucket's policy document, null when it has none.
  Future<String?> getBucketPolicy();

  Future<void> putBucketPolicy(String policy);

  Future<void> deleteBucketPolicy();
}

/// The [PublicAccess] behind [store], which is the primary of a store that
/// reads through mirrors.
PublicAccess? publicAccessOf(ObjectStore store) => switch (store) {
  PublicAccess s => s,
  PublicAccessHolder(:final publicAccess) => publicAccess,
  _ => null,
};

/// A store wrapping one that has [PublicAccess].
abstract interface class PublicAccessHolder {
  PublicAccess? get publicAccess;
}

/// A store that has seen the backend's clock. S3 answers every request
/// with a `Date` header, so a client learns how far the local clock is from
/// the server's without an extra round trip. Consumers that take
/// time-critical decisions (the trash purge, the HLC) correct the local
/// clock by [serverTimeOffsetMs] instead of trusting it alone.
abstract interface class ServerClock {
  /// Server time minus local time at the last successful response, in
  /// milliseconds; positive when the local clock runs behind. `null` until a
  /// response with a parseable `Date` header has arrived.
  int? get serverTimeOffsetMs;
}

extension ObjectStoreX on ObjectStore {
  /// Every object under [prefix] after [startAfter], across pages.
  Stream<ObjectInfo> listAll({required String prefix, String? startAfter}) async* {
    var after = startAfter;
    while (true) {
      final page = await list(prefix: prefix, startAfter: after);
      for (final o in page.objects) {
        yield o;
      }
      if (!page.isTruncated || page.objects.isEmpty) return;
      final last = page.objects.last.key;
      // A store that answers the next page with the same keys would be asked
      // forever, and whoever collects the keys would grow until it is killed.
      if (after != null && compareObjectKeys(last, after) <= 0) {
        throw StoreException('listing truncated without a way forward');
      }
      after = last;
    }
  }

  Future<bool> exists(String key) async => await head(key) != null;

  /// Direct children "folders" under [prefix] (which must end with `/`).
  Future<List<String>> listPrefixes(String prefix) async {
    final out = <String>[];
    String? after;
    while (true) {
      final page = await list(prefix: prefix, startAfter: after, delimiter: '/');
      out.addAll(page.commonPrefixes);
      if (!page.isTruncated) return out;
      final next = page.nextStartAfter;
      if (next == null) return out;
      if (next == after) {
        throw StoreException('listing truncated without a way forward');
      }
      after = next;
    }
  }
}

class ObjectInfo {
  const ObjectInfo({
    required this.key,
    required this.size,
    this.etag,
    this.lastModified,
  });

  final String key;
  final int size;
  final String? etag;
  final DateTime? lastModified;

  @override
  String toString() => 'ObjectInfo($key, $size bytes)';
}

/// An object's bytes and the [ObjectInfo] of the response that carried them.
class ObjectData {
  const ObjectData({required this.bytes, required this.info});

  final Uint8List bytes;
  final ObjectInfo info;

  String? get etag => info.etag;
}

/// Compares two HTTP entity tags, ignoring the quotes and a weak-validator
/// prefix, so a value copied from a `Content-MD5` or a listing matches the
/// header form.
bool etagsEqual(String? a, String? b) {
  if (a == null || b == null) return false;
  return normalizeEtag(a) == normalizeEtag(b);
}

/// Strips `W/` and the surrounding quotes from an entity tag.
String normalizeEtag(String etag) {
  var e = etag.trim();
  if (e.startsWith('W/')) e = e.substring(2);
  if (e.length >= 2 && e.startsWith('"') && e.endsWith('"')) {
    e = e.substring(1, e.length - 1);
  }
  return e;
}

class ListPage {
  const ListPage({
    required this.objects,
    this.commonPrefixes = const [],
    this.isTruncated = false,
    this.nextStartAfter,
  });

  final List<ObjectInfo> objects;
  final List<String> commonPrefixes;
  final bool isTruncated;

  /// Key to pass as `startAfter` for the next page when [isTruncated].
  final String? nextStartAfter;
}

class PartEtag {
  const PartEtag(this.partNumber, this.etag);

  final int partNumber;
  final String etag;

  Map<String, dynamic> toJson() => {'n': partNumber, 'e': etag};

  factory PartEtag.fromJson(Map<String, dynamic> j) =>
      PartEtag(j['n'] as int, j['e'] as String);
}

class StoreException implements Exception {
  StoreException(this.message, {this.statusCode, this.code, this.key});

  final String message;
  final int? statusCode;

  /// Provider error code such as `NoSuchKey`, when known.
  final String? code;
  final String? key;

  /// Whether a retry with backoff is reasonable.
  bool get retryable => false;

  @override
  String toString() =>
      '$runtimeType($message${statusCode != null ? ', status $statusCode' : ''}'
      '${code != null ? ', $code' : ''})';
}

class ObjectNotFound extends StoreException {
  ObjectNotFound(String key)
      : super('object not found', statusCode: 404, code: 'NoSuchKey', key: key);
}

class PreconditionFailed extends StoreException {
  PreconditionFailed(String key)
      : super('precondition failed', statusCode: 412, code: 'PreconditionFailed', key: key);
}

/// The backend cannot evaluate the requested condition (`If-None-Match` or
/// `If-Match` on a write). Nothing was written.
class UnsupportedCondition extends StoreException {
  UnsupportedCondition(String key, {super.statusCode, super.code})
      : super('conditional write unsupported', key: key);
}

class StoreAuthFailure extends StoreException {
  StoreAuthFailure(super.message, {super.statusCode, super.code});
}

class StoreNetworkFailure extends StoreException {
  StoreNetworkFailure(super.message, {super.statusCode, super.code, this.cause});

  final Object? cause;

  @override
  bool get retryable => true;
}

/// The backend answered but asked for a retry (429, 500, 502, 503, 504).
class StoreUnavailable extends StoreException {
  StoreUnavailable(super.message, {super.statusCode, super.code, super.key});

  @override
  bool get retryable => true;
}

/// The provider has no room left for the write. Nothing was stored, and
/// trying again changes nothing until something is deleted or the plan grows.
class StoreFull extends StoreException {
  StoreFull(String key, {super.statusCode, super.code})
      : super('not enough space', key: key);
}
