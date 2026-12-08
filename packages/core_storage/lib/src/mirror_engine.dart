import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;

import 'mirror_state.dart';
import 'mirror_target.dart';
import 'object_copy.dart';
import 'object_store.dart';
import 's3_config.dart';
import 's3_object_store.dart';
import 'store_capabilities.dart';

/// Where the key bundle lives. The one object the engine reads, because it is
/// the only plaintext in a bucket that says whose bucket it is.
const kMirrorBundleKey = 'keys/bundle.v1';

/// Objects the mirror worker keeps for itself on a target. Never copied, never
/// counted, never read by anything else.
const kMirrorPrivatePrefix = '_mirror/';

const kMirrorLeaseKey = '${kMirrorPrivatePrefix}lease';

/// Says which store is the library's home, sealed: at the home its own id, at a
/// store that was the home the new one and how to reach it. It belongs to the
/// store it is on, so no pass copies, counts or deletes it.
const kHomeMarkerKey = 'keys/home.v1';

/// `libraryId` and `generation` from the plaintext envelope of a key bundle.
/// This package does no crypto: the session has already checked the bundle it
/// hands in, and anything else is compared, never trusted.
class BundleIdentity {
  const BundleIdentity(this.libraryId, this.generation);

  /// Throws [FormatException] for anything that is not a bundle.
  factory BundleIdentity.parse(Uint8List bytes) {
    final Object? json;
    try {
      json = jsonDecode(utf8.decode(bytes));
    } on FormatException {
      throw const FormatException('key bundle');
    }
    if (json is! Map) throw const FormatException('key bundle');
    final library = json['libraryId'];
    if (library is! String || library.isEmpty) {
      throw const FormatException('key bundle');
    }
    final generation = json['generation'];
    return BundleIdentity(library, generation is int ? generation : 0);
  }

  final String libraryId;
  final int generation;
}

/// What happens to an object present on the source, given what the target has.
enum CopyDecision { skip, copy, replace, conflict }

/// Whether the object under [key] can legitimately change: a device record,
/// or the recovery record a metadata edit rewrites. Everything else under a
/// key is written once.
bool isMutableMirrorKey(String key) =>
    key.startsWith('devices/') ||
    (key.startsWith('files/') && key.endsWith('/meta'));

final _plainMd5 = RegExp(r'^[0-9a-f]{32}$');

bool _isPlainMd5(String? etag) =>
    etag != null && _plainMd5.hasMatch(normalizeEtag(etag).toLowerCase());

/// [etagsComparable] says that both sides report the MD5 of the body for a
/// single-part object, which the pass checks on the bundle and the lease. A
/// multipart ETag depends on the part sizes and says nothing across providers.
///
/// A difference on a key that should never change is not resolved in favour of
/// the source: bucket credentials are enough to overwrite an original with
/// noise, and the mirror's copy is then the good one.
CopyDecision decideCopy(
  ObjectInfo source,
  ObjectInfo? target, {
  bool etagsComparable = false,
}) {
  if (target == null) return CopyDecision.copy;
  final differs =
      source.size != target.size ||
      (etagsComparable &&
          _isPlainMd5(source.etag) &&
          _isPlainMd5(target.etag) &&
          !etagsEqual(source.etag, target.etag));
  if (!differs) return CopyDecision.skip;
  return isMutableMirrorKey(source.key)
      ? CopyDecision.replace
      : CopyDecision.conflict;
}

/// How many objects may go, or be replaced, without someone confirming it:
/// a tenth of what the mirror holds, or for a small library a quarter of it up
/// to 200 objects (50 photos).
int mirrorChangeAllowance(int targetObjects) =>
    max((targetObjects * 0.10).ceil(), min(200, (targetObjects * 0.25).ceil()));

/// The floor under every delete on a mirror. [candidates] counts objects on
/// the mirror the primary lacks, whether waiting already or new. Null means
/// they may go once their delay is over.
///
/// A primary without any file objects never passes, confirmed or not. Whoever
/// really wants to empty a mirror removes the mirror and empties the bucket at
/// the provider.
DeleteHold? evaluateDeleteFloor({
  required int primaryFileObjects,
  required int mirrorFileObjects,
  required int candidates,
  required int highWaterFileObjects,
  required int approved,
  required bool foreignWriter,
}) {
  if (candidates == 0) return null;
  if (primaryFileObjects == 0) return DeleteHold.primaryEmpty;
  if (candidates <= approved) return null;
  if (foreignWriter) return DeleteHold.foreignWriter;
  if (primaryFileObjects * 2 < highWaterFileObjects) {
    return DeleteHold.primaryShrunk;
  }
  if (candidates > mirrorChangeAllowance(mirrorFileObjects)) {
    return DeleteHold.tooMany;
  }
  return null;
}

final _fileObject = RegExp(r'^files/[^/]+/[^/]+$');
final _originalObject = RegExp(r'^files/[^/]+/original$');
final _opObject = RegExp(r'^ops/([^/]+)/(\d+)$');

enum MirrorOutcome {
  /// Everything found was copied or decided.
  complete,

  /// Stopped by the caller or the time budget. The next pass goes on.
  partial,

  /// Another run holds the lease on this target.
  busy,

  /// See [MirrorState.problem] and [MirrorState.lastError].
  failed,
}

class MirrorProgress {
  const MirrorProgress({
    this.phase = MirrorPhase.listing,
    this.totalObjects = 0,
    this.totalBytes = 0,
    this.copiedObjects = 0,
    this.copiedBytes = 0,
    this.listedObjects = 0,
  });

  final MirrorPhase phase;
  final int totalObjects;
  final int totalBytes;
  final int copiedObjects;
  final int copiedBytes;
  final int listedObjects;
}

enum MirrorPhase { listing, copying, deleting }

class MirrorReport {
  const MirrorReport(this.outcome, this.state);

  final MirrorOutcome outcome;
  final MirrorState state;
}

class _Problem implements Exception {
  const _Problem(this.problem, [this.cause]);

  final MirrorProblem problem;
  final Object? cause;
}

class _CopyJob {
  const _CopyJob(this.info, {this.replace = false});

  final ObjectInfo info;
  final bool replace;
}

/// What walking both sides found.
class _Walk {
  final jobs = <_CopyJob>[];
  int sourceObjects = 0;
  int sourceBytes = 0;
  int targetObjects = 0;
  int targetBytes = 0;
  int sourceFileObjects = 0;
  int targetFileObjects = 0;
  int conflicts = 0;
  int onlyOnTarget = 0;

  /// Mirror-side file objects the source lacks.
  final candidates = <String>{};
  final sourceTails = <String, int>{};
  final targetTails = <String, int>{};

  int get totalCopyBytes => jobs.fold(0, (a, j) => a + j.info.size);
}

/// Copies one bucket's objects into another, ciphertext as it is, by listing
/// both sides. It holds no key and decrypts nothing.
///
/// A pass: take the lease, check that the source and the target hold this
/// library, walk both listings, copy what is missing (snapshots first, then
/// ops, device records and last the files), then deal with what only the
/// target has. Snapshots go before ops because the janitor can have collected
/// ops on the source that the newer snapshot covers: a target holding the
/// newer ops but not that snapshot would have a hole nobody can cross.
///
/// On a mirror only `files/<id>/*` is ever deleted. Ops and snapshots stay, so
/// nothing the janitor does on the primary reaches back into a mirror's
/// history. The worst a stale mirror can show is an old snapshot and a tail.
class MirrorEngine {
  MirrorEngine({
    required this.source,
    required this.target,
    required this.state,
    required this.libraryId,
    required this.trustedBundle,
    required this.holder,
    this.shouldContinue,
    this.onProgress,
    this.onLog,
    this.leaveAlone,
    this.concurrency = 3,
    this.partSize = defaultPartSize,
    this.deleteDelay = defaultDeleteDelay,
    this.leaseTtl = const Duration(minutes: 10),
    this.leaseHeartbeat = const Duration(minutes: 2),
    this.maxCopyTime = const Duration(minutes: 30),
    int Function()? nowMs,
  }) : _nowMs = nowMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  static const defaultPartSize = 8 * 1024 * 1024;
  static const defaultDeleteDelay = Duration(days: 30);

  /// S3 allows 10,000 parts; the part size grows before an object gets close.
  static const _maxParts = 9000;

  /// In a row, this many transport failures end the pass.
  static const _maxFailuresInARow = 5;

  /// Passes in a row that the target refuses a multipart upload's part or
  /// completion before the upload is given up and the copy starts afresh.
  static const _maxUploadRefusals = 3;

  final ObjectStore source;
  final ObjectStore target;
  final MirrorStateStore state;
  final String libraryId;

  /// The key bundle the session verified. What goes to the target is this and
  /// never what the source happens to hold: bucket credentials are enough to
  /// replace the source's bundle, and that must not spread.
  final Uint8List trustedBundle;

  /// Who holds the lease: device id and run.
  final String holder;
  final bool Function()? shouldContinue;
  final void Function(MirrorProgress progress)? onProgress;

  /// Hears what a pass decided on its own that the report does not show. Never
  /// with an object key.
  final void Function(String message)? onLog;

  /// Keys this engine neither copies nor counts nor deletes on either side,
  /// because something else looks after them: the originals, which the move
  /// job places by the library's rules.
  final bool Function(String key)? leaveAlone;
  final int concurrency;
  final int partSize;
  final Duration deleteDelay;
  final Duration leaseTtl;
  final Duration leaseHeartbeat;

  /// A pass stops copying after this long and reports [MirrorOutcome.partial],
  /// so a backfill of days still picks up new snapshots and ops regularly.
  final Duration maxCopyTime;
  final int Function() _nowMs;

  bool get _go => shouldContinue?.call() ?? true;

  // ------------------------------------------------------------- one pass

  /// Throws [MirrorStateUnreadable] before it touches either bucket when the
  /// state cannot be read, and then writes no state either.
  Future<MirrorReport> run() async {
    final s = await state.load();
    s
      ..lastStartedMs = _nowMs()
      ..lastError = null
      ..problem = null;
    Timer? heartbeat;
    var leased = false;
    try {
      final lease = await _takeLease();
      if (lease == null) return MirrorReport(MirrorOutcome.busy, s);
      leased = true;
      heartbeat = Timer.periodic(leaseHeartbeat, (_) {
        unawaited(_writeLease().then((_) {}, onError: (Object _) {}));
      });
      final comparable = await _checkIdentities(lease);
      await _syncBundle();
      _emit(const MirrorProgress());
      final walk = await _walk(comparable);
      final foreign = _foreignWriter(s, walk);
      await _abortStrayUploads(s, walk);
      final outcome = await _copy(s, walk);
      // Only a pass that saw and did everything gets to decide about deletes.
      if (outcome == MirrorOutcome.complete) {
        await _applyDeletes(s, walk, foreign);
      }
      _record(s, walk, outcome);
      return MirrorReport(outcome, s);
    } on _Stopped {
      return MirrorReport(MirrorOutcome.partial, s);
    } on _Problem catch (e) {
      s
        ..problem = e.problem
        ..lastError = e.cause == null ? null : _describe(e.cause!);
      return MirrorReport(MirrorOutcome.failed, s);
    } on StoreException catch (e) {
      s
        ..problem = MirrorProblem.targetUnreachable
        ..lastError = _describe(e);
      return MirrorReport(MirrorOutcome.failed, s);
    } finally {
      heartbeat?.cancel();
      s.lastFinishedMs = _nowMs();
      await state.save(s);
      if (leased) await _releaseLease();
    }
  }

  void _emit(MirrorProgress p) => onProgress?.call(p);

  void _record(MirrorState s, _Walk walk, MirrorOutcome outcome) {
    s
      ..sourceObjects = walk.sourceObjects
      ..sourceBytes = walk.sourceBytes
      ..conflicts = walk.conflicts;
    if (outcome == MirrorOutcome.complete) s.lastCompleteMs = _nowMs();
  }

  static String _describe(Object e) =>
      e is StoreException ? e.toString() : '${e.runtimeType}';

  // ---------------------------------------------------------------- lease

  Uint8List _leaseBytes() => Uint8List.fromList(
    utf8.encode(
      jsonEncode({
        'v': 1,
        'holder': holder,
        'expiresMs': _serverNow(target) + leaseTtl.inMilliseconds,
      }),
    ),
  );

  int _serverNow(ObjectStore store) {
    final offset = store is ServerClock
        ? (store as ServerClock).serverTimeOffsetMs ?? 0
        : 0;
    return _nowMs() + offset;
  }

  Future<ObjectInfo> _writeLease() =>
      target.put(kMirrorLeaseKey, _leaseBytes());

  /// Writes the lease unless another run's is still good. Not atomic, and it
  /// need not be: the race costs two runs copying the same bytes. Returns the
  /// ETag of what it wrote as its proof of what the target reports, or null
  /// when another run holds the target.
  Future<_LeaseResult?> _takeLease() async {
    try {
      final held = await target.get(kMirrorLeaseKey);
      final json = jsonDecode(utf8.decode(held));
      if (json is Map &&
          json['holder'] != holder &&
          json['expiresMs'] is int &&
          (json['expiresMs'] as int) > _serverNow(target)) {
        return null;
      }
    } on ObjectNotFound {
      // Nobody holds it.
    } on FormatException {
      // Whatever this is, it is no lease.
    } on StoreException catch (e) {
      throw _Problem(MirrorProblem.targetUnreachable, e);
    }
    final bytes = _leaseBytes();
    try {
      final info = await target.put(kMirrorLeaseKey, bytes);
      return _LeaseResult(info.etag, bytes);
    } on StoreException catch (e) {
      throw _Problem(MirrorProblem.targetUnreachable, e);
    }
  }

  Future<void> _releaseLease() async {
    try {
      await target.delete(kMirrorLeaseKey);
    } on StoreException {
      // It runs out by itself.
    }
  }

  // ------------------------------------------------------------- identity

  /// Refuses a source or target that holds another library, and a source with
  /// no bundle: an empty or wiped bucket must end the pass here, long before
  /// anything could read its listing as "everything was deleted". Returns
  /// whether both sides report the MD5 of a single-part body as its ETag.
  Future<bool> _checkIdentities(_LeaseResult lease) async {
    final ObjectData data;
    try {
      data = await source.getWithInfo(kMirrorBundleKey);
    } on ObjectNotFound {
      throw const _Problem(MirrorProblem.sourceNoBundle);
    } on StoreException catch (e) {
      throw _Problem(MirrorProblem.sourceUnreachable, e);
    }
    final BundleIdentity identity;
    try {
      identity = BundleIdentity.parse(data.bytes);
    } on FormatException {
      throw const _Problem(MirrorProblem.sourceBundleUnreadable);
    }
    if (identity.libraryId != libraryId) {
      throw const _Problem(MirrorProblem.sourceOtherLibrary);
    }
    final sourceMd5 = etagsEqual(
      data.etag,
      '${crypto.md5.convert(data.bytes)}',
    );
    final targetMd5 = etagsEqual(
      lease.etag,
      '${crypto.md5.convert(lease.bytes)}',
    );
    return sourceMd5 && targetMd5;
  }

  /// Brings the target's bundle up to the trusted one. A write never lowers a
  /// generation and never replaces another library's bundle. With a lost race
  /// or a higher generation there, the next pass looks again.
  Future<void> _syncBundle() async {
    final BundleIdentity trusted;
    try {
      trusted = BundleIdentity.parse(trustedBundle);
    } on FormatException {
      return;
    }
    if (trusted.libraryId != libraryId) return;
    ObjectData? existing;
    try {
      existing = await target.getWithInfo(kMirrorBundleKey);
    } on ObjectNotFound {
      existing = null;
    } on StoreException catch (e) {
      throw _Problem(MirrorProblem.targetUnreachable, e);
    }
    try {
      if (existing == null) {
        try {
          await target.put(kMirrorBundleKey, trustedBundle, ifNoneMatch: true);
        } on UnsupportedCondition {
          if (!await target.exists(kMirrorBundleKey)) {
            await target.put(kMirrorBundleKey, trustedBundle);
          }
        }
        return;
      }
      final BundleIdentity held;
      try {
        held = BundleIdentity.parse(existing.bytes);
      } on FormatException {
        throw const _Problem(MirrorProblem.targetBundleUnreadable);
      }
      if (held.libraryId != libraryId) {
        throw const _Problem(MirrorProblem.targetOtherLibrary);
      }
      if (trusted.generation <= held.generation) return;
      final etag = existing.etag;
      try {
        if (etag == null) throw UnsupportedCondition(kMirrorBundleKey);
        await target.put(kMirrorBundleKey, trustedBundle, ifMatch: etag);
      } on UnsupportedCondition {
        await target.put(kMirrorBundleKey, trustedBundle);
      }
    } on PreconditionFailed {
      // Another device was faster; the next pass compares with what it wrote.
    } on StoreException catch (e) {
      throw _Problem(MirrorProblem.targetUnreachable, e);
    }
  }

  // ------------------------------------------------------------------ walk

  /// Every object under [prefix], or an exception. Unlike [ObjectStoreX.listAll]
  /// a truncated page without a way forward and keys out of order are errors,
  /// because the walk below reads an absent key as a statement about it.
  Stream<ObjectInfo> _listComplete(ObjectStore store, String prefix) async* {
    String? after;
    String? last;
    while (true) {
      final page = await store.list(prefix: prefix, startAfter: after);
      for (final o in page.objects) {
        if (last != null && compareObjectKeys(o.key, last) <= 0) {
          throw StoreException('listing out of order');
        }
        if (!o.key.startsWith(prefix)) {
          throw StoreException('listing outside its prefix');
        }
        last = o.key;
        yield o;
      }
      if (!page.isTruncated) return;
      final next = page.nextStartAfter ?? last;
      if (next == null || next == after) {
        throw StoreException('listing truncated without a way forward');
      }
      after = next;
    }
  }

  /// `snapshots/`, `ops/`, then anything this version does not know, then
  /// `devices/` and `files/`. `probe/`, the private prefix, `thumbs/` and
  /// `links/` stay behind: thumbnail packs can be built again from `files/`, and
  /// a shared link is public through the primary only.
  Future<List<String>> _prefixes() async {
    final List<String> found;
    try {
      found = await source.listPrefixes('');
    } on StoreException catch (e) {
      throw _Problem(MirrorProblem.sourceListingBroken, e);
    }
    const first = ['snapshots/', 'ops/'];
    const last = ['devices/', 'files/'];
    return [
      ...first,
      for (final p in found)
        if (!first.contains(p) &&
            !last.contains(p) &&
            p != 'probe/' &&
            p != 'thumbs/' &&
            p != kPublicPrefix &&
            p != kMirrorPrivatePrefix)
          p,
      ...last,
    ];
  }

  Future<_Walk> _walk(bool comparable) async {
    final walk = _Walk();
    for (final prefix in await _prefixes()) {
      await _walkPrefix(prefix, walk, comparable);
    }
    return walk;
  }

  /// Merges the sorted listings of both sides. An error on the source and one
  /// on the target are told apart, since the two mean different things to the
  /// person reading the status.
  Future<void> _walkPrefix(String prefix, _Walk walk, bool comparable) async {
    final from = StreamIterator(_listComplete(source, prefix));
    final to = StreamIterator(_listComplete(target, prefix));
    final skip = leaveAlone;
    Future<ObjectInfo?> nextSource() async {
      try {
        while (await from.moveNext()) {
          if (from.current.key == kHomeMarkerKey) continue;
          if (skip == null || !skip(from.current.key)) return from.current;
        }
        return null;
      } on StoreException catch (e) {
        throw _Problem(MirrorProblem.sourceListingBroken, e);
      }
    }

    Future<ObjectInfo?> nextTarget() async {
      try {
        while (await to.moveNext()) {
          if (to.current.key == kHomeMarkerKey) continue;
          if (skip == null || !skip(to.current.key)) return to.current;
        }
        return null;
      } on StoreException catch (e) {
        throw _Problem(MirrorProblem.targetListingBroken, e);
      }
    }

    void noteTail(Map<String, int> tails, String key) {
      final m = _opObject.firstMatch(key);
      if (m == null) return;
      final seq = int.parse(m.group(2)!);
      final device = m.group(1)!;
      if (seq > (tails[device] ?? 0)) tails[device] = seq;
    }

    try {
      var a = await nextSource();
      var b = await nextTarget();
      var seen = 0;
      while (a != null || b != null) {
        final order = a == null
            ? 1
            : b == null
            ? -1
            : compareObjectKeys(a.key, b.key);
        if (order <= 0) {
          final info = a!;
          if (info.key != kMirrorBundleKey) {
            walk.sourceObjects++;
            walk.sourceBytes += info.size;
            if (_fileObject.hasMatch(info.key)) walk.sourceFileObjects++;
            noteTail(walk.sourceTails, info.key);
          }
        }
        if (order >= 0) {
          final info = b!;
          if (info.key != kMirrorBundleKey) {
            walk.targetObjects++;
            walk.targetBytes += info.size;
            if (_fileObject.hasMatch(info.key)) walk.targetFileObjects++;
            noteTail(walk.targetTails, info.key);
          }
        }
        if (order < 0) {
          if (a!.key != kMirrorBundleKey) walk.jobs.add(_CopyJob(a));
        } else if (order == 0) {
          if (a!.key != kMirrorBundleKey) {
            switch (decideCopy(a, b, etagsComparable: comparable)) {
              case CopyDecision.skip:
                break;
              case CopyDecision.copy:
                walk.jobs.add(_CopyJob(a));
              case CopyDecision.replace:
                walk.jobs.add(_CopyJob(a, replace: true));
              case CopyDecision.conflict:
                walk.conflicts++;
            }
          }
        } else {
          final key = b!.key;
          if (key != kMirrorBundleKey) {
            walk.onlyOnTarget++;
            if (_fileObject.hasMatch(key)) walk.candidates.add(key);
          }
        }
        if (order <= 0) a = await nextSource();
        if (order >= 0) b = await nextTarget();
        if (++seen % 1000 == 0) {
          _emit(MirrorProgress(listedObjects: walk.sourceObjects));
          if (!_go) break;
        }
      }
      // A walk stopped by the caller has not seen everything, and everything
      // after this point takes that as a reason to stop too.
      if (a != null || b != null) throw const _Stopped();
    } finally {
      await from.cancel();
      await to.cancel();
    }
  }

  /// A replaced object is cheap to lose, but a wave of them is not what edits
  /// look like. They wait until the numbers are small, or someone looks.
  List<_CopyJob> _jobsToRun(_Walk walk) {
    final replaces = walk.jobs.where((j) => j.replace).length;
    if (replaces <= mirrorChangeAllowance(walk.targetObjects)) return walk.jobs;
    return [
      for (final j in walk.jobs)
        if (!j.replace || j.info.key.startsWith('devices/')) j,
    ];
  }

  // ------------------------------------------------------------------ copy

  /// Multipart copies whose object no longer needs copying, or whose source
  /// changed, are given up on the target.
  Future<void> _abortStrayUploads(MirrorState s, _Walk walk) async {
    if (s.multipart.isEmpty) return;
    final wanted = {for (final j in walk.jobs) j.info.key: j.info};
    for (final key in s.multipart.keys.toList()) {
      final info = wanted[key];
      final progress = s.multipart[key]!;
      if (info != null &&
          info.size == progress.size &&
          (progress.sourceEtag == null ||
              etagsEqual(progress.sourceEtag, info.etag))) {
        continue;
      }
      try {
        await target.abortMultipartUpload(key, progress.uploadId);
      } on StoreException {
        // The provider ends abandoned uploads by itself or by a lifecycle rule.
      }
      s.multipart.remove(key);
    }
    await state.save(s);
  }

  Future<MirrorOutcome> _copy(MirrorState s, _Walk walk) async {
    final jobs = _jobsToRun(walk);
    final totalBytes = jobs.fold(0, (a, j) => a + j.info.size);
    var copiedObjects = 0;
    var copiedBytes = 0;
    var vanished = 0;
    var failed = 0;
    var failuresInARow = 0;
    var next = 0;
    var stoppedByProblem = false;
    Object? lastFailure;
    MirrorProblem? fatal;
    final deadline = _nowMs() + maxCopyTime.inMilliseconds;

    void report() => _emit(
      MirrorProgress(
        phase: MirrorPhase.copying,
        totalObjects: jobs.length,
        totalBytes: totalBytes,
        copiedObjects: copiedObjects,
        copiedBytes: copiedBytes,
      ),
    );

    report();

    Future<void> saveProgress() => state.save(s);

    Future<void> worker() async {
      while (true) {
        if (stoppedByProblem || !_go || _nowMs() >= deadline) return;
        if (next >= jobs.length) return;
        final job = jobs[next++];
        try {
          final done = await _copyOne(job, s, saveProgress, (bytes) {
            copiedBytes += bytes;
            report();
          });
          if (done) {
            copiedObjects++;
            failuresInARow = 0;
          }
          report();
        } on _Stopped {
          return;
        } on ObjectNotFound {
          // Gone from the source since the listing: deleted there on purpose,
          // and the next walk treats it as such.
          vanished++;
        } on StoreAuthFailure catch (e) {
          lastFailure = e;
          stoppedByProblem = true;
          fatal = MirrorProblem.copyFailed;
        } on StoreException catch (e) {
          lastFailure = e;
          failed++;
          failuresInARow++;
          if (e.retryable && failuresInARow >= _maxFailuresInARow) {
            stoppedByProblem = true;
            fatal = MirrorProblem.copyFailed;
          }
        } on _Corrupt catch (e) {
          lastFailure = e;
          failed++;
        } on _StartOver catch (e) {
          // Started over once already; the next pass takes what is there.
          lastFailure = e;
          failed++;
        }
      }
    }

    await Future.wait([for (var i = 0; i < concurrency; i++) worker()]);

    final remaining = jobs.length - copiedObjects - vanished;
    s
      ..targetObjects = walk.targetObjects + copiedObjects
      ..targetBytes = walk.targetBytes + copiedBytes
      ..missingObjects = remaining
      ..missingBytes = max(0, walk.totalCopyBytes - copiedBytes)
      ..failedObjects = failed;
    if (lastFailure != null) s.lastError = _describe(lastFailure!);
    if (fatal != null) {
      s.problem = fatal;
      return MirrorOutcome.failed;
    }
    if (failed > 0) return MirrorOutcome.failed;
    return next >= jobs.length && remaining == 0
        ? MirrorOutcome.complete
        : MirrorOutcome.partial;
  }

  /// Copies one object, in parts if it is large. Returns false when the caller
  /// asked to stop part way; the parts so far stay for the next run.
  ///
  /// A large object replaced on the source part way through, or whose upload
  /// the target has lost or keeps refusing, is copied again from its first
  /// byte, once, as the source now holds it.
  Future<bool> _copyOne(
    _CopyJob job,
    MirrorState s,
    Future<void> Function() save,
    void Function(int bytes) onBytes, {
    bool again = false,
  }) async {
    final info = job.info;
    final caps = capabilitiesOf(target);
    if (info.size > (caps.partSize ?? partSize) && !caps.multipartUpload) {
      // OneDrive and plain WebDAV: one streaming write, from its first byte
      // again after a stop.
      try {
        await copyObjectAcross(
          source: source,
          target: target,
          key: info.key,
          size: info.size,
          partSize: partSize,
          go: () => _go,
          onBytes: onBytes,
        );
      } on CopyStopped {
        return false;
      }
      return true;
    }
    if (info.size > (caps.partSize ?? partSize)) {
      try {
        return await _copyMultipart(info, s, save, onBytes);
      } on StoreException catch (e) {
        // A target that turned out to have no parts after all says so in its
        // capabilities now, and the copy goes out as one streaming write.
        if (again ||
            e.code != 'NotImplemented' ||
            capabilitiesOf(target).multipartUpload) {
          rethrow;
        }
        return _copyOne(job, s, save, onBytes, again: true);
      } on _StartOver {
        if (again) rethrow;
        final now = await source.head(info.key);
        if (now == null) throw ObjectNotFound(info.key);
        return _copyOne(
          _CopyJob(now, replace: job.replace),
          s,
          save,
          onBytes,
          again: true,
        );
      }
    }
    final bytes = await source.get(info.key);
    if (bytes.length != info.size) {
      throw _Corrupt('read ${bytes.length} of ${info.size} bytes');
    }
    if (job.replace) {
      await target.put(info.key, bytes);
    } else {
      try {
        await target.put(info.key, bytes, ifNoneMatch: true);
      } on PreconditionFailed {
        // Another run copied it a moment ago, or an upload landed.
      } on UnsupportedCondition {
        await target.put(info.key, bytes);
      }
    }
    onBytes(bytes.length);
    return true;
  }

  /// Whether the target's list of unfinished uploads lacks [uploadId]. False
  /// when it cannot say.
  Future<bool> _uploadGone(String key, String uploadId) async {
    final lister = target;
    if (lister is! MultipartLister) return false;
    try {
      await for (final u in (lister as MultipartLister).listMultipartUploads(
        prefix: key,
      )) {
        if (u.key == key && u.uploadId == uploadId) return false;
      }
      return true;
    } on StoreException {
      return false;
    }
  }

  int _partSizeFor(int size) {
    // Dropbox's concurrent sessions take parts of one size only.
    final fixed = capabilitiesOf(target).partSize;
    if (fixed != null) return fixed;
    final needed = (size / _maxParts).ceil();
    if (needed <= partSize) return partSize;
    const mib = 1024 * 1024;
    return (needed / mib).ceil() * mib;
  }

  /// Every part is read with the source's ETag and has to carry the one the
  /// copy started with: a source replaced in between would otherwise leave an
  /// object of two versions on the mirror, counted as copied. On a change the
  /// upload is given up and [_SourceChanged] thrown.
  ///
  /// The target's answers about the upload itself are told from the source's.
  /// An upload the target no longer has, by `NoSuchUpload` or because its list
  /// of uploads lacks it, is dropped and [_UploadGone] thrown: a provider that
  /// answers before it has read a part's body closes the connection on it, and
  /// that arrives as a network failure. A refusal of an upload that is still
  /// there counts towards [_maxUploadRefusals], one per pass, and on the last
  /// the upload is aborted and [_UploadRefused] thrown. Either way the copy
  /// would otherwise fail every pass.
  Future<bool> _copyMultipart(
    ObjectInfo info,
    MirrorState s,
    Future<void> Function() save,
    void Function(int bytes) onBytes,
  ) async {
    final key = info.key;
    var progress = s.multipart[key];
    var counted = 0;
    void count(int bytes) {
      counted += bytes;
      onBytes(bytes);
    }

    if (progress == null) {
      progress = MultipartProgress(
        uploadId: await target.createMultipartUpload(key),
        size: info.size,
        partSize: _partSizeFor(info.size),
        sourceEtag: info.etag,
      );
      s.multipart[key] = progress;
      await save();
    } else {
      final size = progress.partSize;
      count(
        progress.parts.fold<int>(
          0,
          (a, p) => a + min(size, info.size - (p.partNumber - 1) * size),
        ),
      );
    }
    final size = progress.partSize;
    final total = (info.size + size - 1) ~/ size;
    var atTarget = false;
    try {
      for (var n = 1; n <= total; n++) {
        if (progress.parts.any((p) => p.partNumber == n)) continue;
        if (!_go) return false;
        final start = (n - 1) * size;
        final end = min(start + size, info.size);
        final read = await source.getWithInfo(key, start: start, end: end - 1);
        final started = progress.sourceEtag;
        if (started != null &&
            read.etag != null &&
            !etagsEqual(started, read.etag)) {
          try {
            await target.abortMultipartUpload(key, progress.uploadId);
          } on StoreException {
            // The provider ends abandoned uploads by itself or by a rule.
          }
          s.multipart.remove(key);
          await save();
          onBytes(-counted);
          throw const _SourceChanged();
        }
        final bytes = read.bytes;
        if (bytes.length != end - start) {
          throw _Corrupt('read ${bytes.length} of ${end - start} bytes');
        }
        atTarget = true;
        final etag = await target.uploadPart(key, progress.uploadId, n, bytes);
        atTarget = false;
        progress.parts
          ..add(etag)
          ..sort((a, b) => a.partNumber.compareTo(b.partNumber));
        progress.refusals = 0;
        await save();
        count(bytes.length);
      }
      atTarget = true;
      final done = await target.completeMultipartUpload(
        key,
        progress.uploadId,
        progress.parts,
      );
      atTarget = false;
      if (done.size != info.size) {
        throw _Corrupt('assembled ${done.size} of ${info.size} bytes');
      }
    } on StoreException catch (e) {
      if (!atTarget || e is StoreAuthFailure) rethrow;
      final answer = e.code ?? '${e.statusCode ?? e.runtimeType}';
      if (e.code == 'NoSuchUpload' ||
          await _uploadGone(key, progress.uploadId)) {
        s.multipart.remove(key);
        await save();
        // A completion whose answer got lost also ends here.
        final landed = await target.head(key);
        if (landed != null && landed.size == info.size) return true;
        onBytes(-counted);
        onLog?.call(
          'a copy in parts found its upload gone on the mirror ($answer) and '
          'starts over',
        );
        throw const _UploadGone();
      }
      if (e.retryable) rethrow;
      progress.refusals++;
      if (progress.refusals < _maxUploadRefusals) {
        await save();
        // Not an [ObjectNotFound]: that would read as gone from the source.
        throw StoreException(e.message, statusCode: e.statusCode, code: e.code);
      }
      try {
        await target.abortMultipartUpload(key, progress.uploadId);
      } on StoreException {
        // The provider ends abandoned uploads by itself or by a rule.
      }
      s.multipart.remove(key);
      await save();
      onBytes(-counted);
      onLog?.call(
        'a copy in parts was refused $_maxUploadRefusals passes in a row '
        '($answer); its upload is given up and it starts over',
      );
      throw const _UploadRefused();
    }
    s.multipart.remove(key);
    await save();
    return true;
  }

  // --------------------------------------------------------------- deletes

  /// Whether the mirror has op batches past anything the primary ever showed.
  /// Janitor-collected ops do not count: they were on the primary once. Takes
  /// note of the primary's tails on the way.
  bool _foreignWriter(MirrorState s, _Walk walk) {
    for (final e in walk.sourceTails.entries) {
      if (e.value > (s.sourceTails[e.key] ?? 0)) s.sourceTails[e.key] = e.value;
    }
    return walk.targetTails.entries.any(
      (e) => e.value > (s.sourceTails[e.key] ?? 0),
    );
  }

  /// Decides about everything only the mirror has, and removes what has waited
  /// long enough. The walk behind this was complete, in order, and both sides
  /// proved to hold this library; a hold keeps every object where it is. Right
  /// before a delete the primary is asked once more, per object.
  Future<void> _applyDeletes(MirrorState s, _Walk walk, bool foreign) async {
    final candidates = walk.candidates;
    // Come back on the primary: no longer waiting.
    s.pendingDeletes.removeWhere((k, _) => !candidates.contains(k));

    final hold = evaluateDeleteFloor(
      primaryFileObjects: walk.sourceFileObjects,
      mirrorFileObjects: walk.targetFileObjects,
      candidates: candidates.length,
      highWaterFileObjects: s.highWaterFileObjects,
      approved: s.approvedDeletes,
      foreignWriter: foreign,
    );
    s
      ..hold = hold
      ..heldDeletes = hold == null ? 0 : candidates.length;
    if (hold == null) {
      // A confirmation also says the primary is meant to be this small now.
      s.highWaterFileObjects = s.approvedDeletes > 0
          ? walk.sourceFileObjects
          : max(s.highWaterFileObjects, walk.sourceFileObjects);
    }
    if (hold != null) {
      await state.save(s);
      return;
    }
    if (candidates.isEmpty) {
      s.approvedDeletes = 0;
      return;
    }
    final now = _nowMs();
    for (final key in candidates) {
      s.pendingDeletes.putIfAbsent(key, () => now);
    }
    await state.save(s);

    final due = [
      for (final e in s.pendingDeletes.entries)
        if (now - e.value >= deleteDelay.inMilliseconds) e.key,
    ];
    if (due.isEmpty) return;
    _emit(const MirrorProgress(phase: MirrorPhase.deleting));
    final doomed = <String>[];
    for (final key in due) {
      if (!_go) break;
      final ObjectInfo? onPrimary;
      try {
        onPrimary = await source.head(key);
      } on StoreException catch (e) {
        // An answer that is not "absent" stops the deletes, not just this one.
        s.lastError = _describe(e);
        break;
      }
      if (onPrimary != null) {
        s.pendingDeletes.remove(key);
        continue;
      }
      doomed.add(key);
    }
    if (doomed.isEmpty) return;
    try {
      await target.deleteMany(doomed);
    } on StoreException catch (e) {
      s.lastError = _describe(e);
      return;
    }
    for (final key in doomed) {
      s.pendingDeletes.remove(key);
    }
    s
      ..deletedObjects += doomed.length
      ..targetObjects -= doomed.length
      ..approvedDeletes = max(0, s.approvedDeletes - doomed.length);
    await state.save(s);
  }
}

class _LeaseResult {
  const _LeaseResult(this.etag, this.bytes);

  final String? etag;
  final Uint8List bytes;
}

class _Stopped implements Exception {
  const _Stopped();
}

/// A copy in parts that has to start again from its first byte.
sealed class _StartOver implements Exception {
  const _StartOver();
}

/// The source's object is no longer the version a copy started with.
class _SourceChanged extends _StartOver {
  const _SourceChanged();
}

/// The target kept refusing the upload; it was given up.
class _UploadRefused extends _StartOver {
  const _UploadRefused();
}

/// The target no longer has the upload.
class _UploadGone extends _StartOver {
  const _UploadGone();
}

class _Corrupt implements Exception {
  const _Corrupt(this.message);

  final String message;

  @override
  String toString() => 'copy check failed: $message';
}

// ---------------------------------------------------------------- new target

/// Why a bucket cannot become a mirror.
enum MirrorRejection {
  /// The same bucket as the primary, by name or because an object written to
  /// one showed up on the other.
  sameBucket,

  /// The probe failed; see [MirrorCheck.probe].
  unreachable,

  /// It holds another library's bundle.
  otherLibrary,

  /// It holds a bundle that cannot be read.
  unreadableBundle,

  /// It holds objects but no bundle, so nobody can say whose they are.
  notEmpty,
}

class MirrorCheck {
  const MirrorCheck({
    this.config,
    this.rejection,
    this.probe,
    this.sameProvider = false,
    this.holdsLibrary = false,
    this.existingObjects = 0,
    this.error,
  });

  /// For an S3 bucket, with what the probe found about conditional writes.
  final S3Config? config;
  final MirrorRejection? rejection;
  final ProbeResult? probe;

  /// Allowed, but it does not protect against that provider going away.
  final bool sameProvider;

  /// The bucket already holds this library; the first pass tops it up.
  final bool holdsLibrary;
  final int existingObjects;
  final String? error;

  bool get ok => rejection == null;
}

/// Decides whether [candidate], a store of any kind, may become a mirror of the
/// library [libraryId]. Writes nothing lasting. [candidateConfig] is given for
/// an S3 bucket, which is probed and created when the probe finds it missing,
/// as setting up a library does. A store for originals only
/// ([holdsEverything] false) may hold objects without a bundle as long as they
/// look like originals, since that is all it ever holds.
Future<MirrorCheck> checkStoreCandidate({
  required ObjectStore primary,
  S3Config? primaryConfig,
  required ObjectStore candidate,
  S3Config? candidateConfig,
  required String libraryId,
  bool holdsEverything = true,
}) async {
  var config = candidateConfig;
  if (primaryConfig != null &&
      candidateConfig != null &&
      sameBucket(primaryConfig, candidateConfig)) {
    return MirrorCheck(config: config, rejection: MirrorRejection.sameBucket);
  }
  final provider =
      primaryConfig != null &&
      candidateConfig != null &&
      sameProvider(primaryConfig, candidateConfig);
  ProbeResult? probe;
  if (candidate is S3ObjectStore && config != null) {
    try {
      probe = await candidate.probe();
      if (!probe.ok) {
        await candidate.createBucket();
        probe = await candidate.probe();
      }
    } on StoreException catch (e) {
      return MirrorCheck(
        config: config,
        rejection: MirrorRejection.unreachable,
        probe: probe,
        sameProvider: provider,
        error: e.toString(),
      );
    }
    if (!probe.ok) {
      return MirrorCheck(
        config: config,
        rejection: MirrorRejection.unreachable,
        probe: probe,
        sameProvider: provider,
      );
    }
    config = config.copyWith(
      supportsConditionalWrites: probe.supportsIfNoneMatch,
      supportsIfMatch: probe.supportsIfMatch,
    );
  }
  bool ours(String key) =>
      key.startsWith('probe/') || key.startsWith(kMirrorPrivatePrefix);
  bool original(String key) => _originalObject.hasMatch(key);

  try {
    var holdsLibrary = false;
    try {
      final held = BundleIdentity.parse(await candidate.get(kMirrorBundleKey));
      if (held.libraryId != libraryId) {
        return MirrorCheck(
          config: config,
          rejection: MirrorRejection.otherLibrary,
          probe: probe,
          sameProvider: provider,
        );
      }
      holdsLibrary = true;
    } on ObjectNotFound {
      // Fine as long as nothing else is there.
    } on FormatException {
      return MirrorCheck(
        config: config,
        rejection: MirrorRejection.unreadableBundle,
        probe: probe,
        sameProvider: provider,
      );
    }

    var existing = 0;
    var foreign = false;
    if (holdsLibrary || holdsEverything) {
      await for (final o in candidate.listAll(prefix: '')) {
        if (ours(o.key)) continue;
        existing++;
        if (!holdsLibrary) break;
      }
      foreign = !holdsLibrary && existing > 0;
    } else {
      // One page says enough about a folder meant for originals only.
      final page = await candidate.list(prefix: '');
      for (final o in page.objects) {
        if (ours(o.key)) continue;
        existing++;
        if (!original(o.key)) foreign = true;
      }
    }
    if (foreign) {
      return MirrorCheck(
        config: config,
        rejection: MirrorRejection.notEmpty,
        probe: probe,
        sameProvider: provider,
        existingObjects: existing,
      );
    }

    // A custom domain or an alias can hide that two names are one bucket.
    final marker =
        '${kMirrorPrivatePrefix}check-${DateTime.now().microsecondsSinceEpoch}';
    await candidate.put(marker, Uint8List(1));
    try {
      if (await primary.exists(marker)) {
        return MirrorCheck(
          config: config,
          rejection: MirrorRejection.sameBucket,
          probe: probe,
          sameProvider: provider,
        );
      }
    } finally {
      await candidate.delete(marker);
    }
    return MirrorCheck(
      config: config,
      probe: probe,
      sameProvider: provider,
      holdsLibrary: holdsLibrary,
      existingObjects: existing,
    );
  } on StoreException catch (e) {
    return MirrorCheck(
      config: config,
      rejection: MirrorRejection.unreachable,
      probe: probe,
      sameProvider: provider,
      error: e.toString(),
    );
  }
}
