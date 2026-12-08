import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:isolate';
import 'dart:math';

import 'package:core_storage/core_storage.dart';
import 'package:drift/drift.dart';

import 'db/library_db.dart';
import 'db/queries.dart';
import 'hlc.dart';
import 'janitor.dart';
import 'library_identity.dart';
import 'op_writer.dart';
import 'ops.dart';
import 'placement.dart' show PlacementScope;
import 'replicator.dart';
import 'revocations.dart';
import 'signing.dart';
import 'snapshot_ref.dart';
import 'sync_crypto.dart';
import 'sync_progress.dart';

part 'device_trust.dart';
part 'history_check.dart';
part 'write_back.dart';

class SyncReport {
  SyncReport();

  int opsApplied = 0;
  int batchesPushed = 0;

  /// Batches left out because their signature failed, or was missing where
  /// their device's key requires one.
  int batchesRefused = 0;
  bool snapshotWritten = false;

  /// Op objects the janitor removed from the bucket during this round.
  int opsCollected = 0;

  /// The local library was wiped and rebuilt from the newest snapshot
  /// because a collected op range could not be replayed.
  bool rebuilt = false;

  /// Short descriptions without object keys or names.
  final List<String> errors = [];

  bool get ok => errors.isEmpty;

  @override
  String toString() =>
      'SyncReport(applied $opsApplied, pushed $batchesPushed, '
      'snapshot $snapshotWritten, collected $opsCollected, '
      'rebuilt $rebuilt, errors ${errors.length})';
}

/// Moves op batches between the local database and the bucket.
class SyncEngine {
  SyncEngine({
    required this.db,
    required this.store,
    required this.crypto,
    required this.deviceId,
    required this.clock,
    this.libraryId,
    this.signing,
    this.skipMaintenance = false,
    this.appVersion,
    int Function()? nowMs,
    Replicator? replicator,
    Janitor? janitor,
    this.pullAhead = 8,
    this.snapshotThreshold = 500,
    this.snapshotStaleThreshold = 50,
    this.snapshotMaxAgeMs = 7 * 24 * 60 * 60 * 1000,
    this.snapshotMinIntervalMs = 24 * 60 * 60 * 1000,
    this.snapshotFileRatioPercent = 5,
    this.snapshotsKept = 2,
    this.snapshotPageSize = 500,
    this.snapshotChunkRows = 5000,
    this.batchOpsLimit = 200,
    this.batchBytesLimit = 512 * 1024,
    this.multipartMaxAgeMs = 7 * 24 * 60 * 60 * 1000,
    this.multipartOwnLeftoverMs = 60 * 60 * 1000,
    this.multipartSweepEveryMs = 24 * 60 * 60 * 1000,
    this.fullListingEveryMs = 9 * 60 * 1000,
  }) : _nowMs = nowMs ?? (() => DateTime.now().millisecondsSinceEpoch),
       replicator = replicator ?? Replicator(db, crypto),
       janitor =
           janitor ??
           Janitor(
             db: db,
             store: store,
             crypto: crypto,
             nowMs: nowMs,
             opsPrefix: opsPrefix,
             snapshotsPrefix: snapshotsPrefix,
           ) {
    this.janitor.excludedWriters ??= _removedWriters;
  }

  /// Every removed device but this one.
  Future<Set<String>> _removedWriters() async =>
      (await revocations()).cutoffs.keys.toSet()..remove(deviceId);

  /// What [writeSnapshot] writes: a manifest and chunks of rows.
  static const snapshotVersion = 2;

  /// One object with every row in it, read by [applySnapshot].
  static const singleObjectSnapshotVersion = 1;
  static const devicesPrefix = 'devices/';
  static const opsPrefix = 'ops/';
  static const snapshotsPrefix = 'snapshots/';

  /// `devices/heads/<deviceId>`, rewritten after every push that wrote a
  /// batch. Under `devices/` so that one listing serves discovery and the
  /// heads, and so that a mirror replaces it as it replaces a device record.
  /// Not `devices/<deviceId>/head`: MinIO refuses a key below one that is an
  /// object. No device id is `heads`, and an older build skips any key with a
  /// slash after `devices/`.
  static const headsPrefix = '${devicesPrefix}heads/';

  static String headKeyOf(String deviceId) => '$headsPrefix$deviceId';

  /// `devices/revoked/<removed>/<remover>`: the signed notice of a removal,
  /// next to the op in the remover's log. Read at the start of every round,
  /// before any log, from the listing of `devices/` the round makes anyway.
  static const revokedPrefix = '${devicesPrefix}revoked/';

  static String noticeKeyOf(String target, String by) =>
      '$revokedPrefix$target/$by';

  /// `kv` key holding the public key this device last published in its
  /// record.
  static const kvPublishedSignKey = 'publishedSignKey';

  /// `kv` key set once, at the end of this device's first round; devices first
  /// seen after it count as new.
  static const kvDevicesBaseline = 'devicesBaseline';

  /// `kv` prefix, per device, of a device that joined after a removal:
  /// `newDevice:<id>` holding the local time it was first seen. The device
  /// list shows it until someone says it is theirs or removes it.
  static const kvNewDevicePrefix = 'newDevice:';

  /// `kv` prefix, per removed device, of the last seq read past its cutoff.
  static const kvRevokedScanPrefix = 'revokedScan:';

  /// `kv` prefix, per removed device, of `<cutoff>:<applied>` when this
  /// device had applied more of its log before it learned of the removal.
  static const kvRevokedBeyondPrefix = 'revokedBeyond:';

  /// `kv` prefix, per snapshot manifest key, of a snapshot with a chunk this
  /// device could not open. Its loads pass that snapshot over from then on;
  /// manifest keys never repeat, so an entry never goes stale.
  static const kvBrokenSnapshotPrefix = 'brokenSnapshot:';

  /// Version inside a head object.
  static const headVersion = 1;

  /// `kv` key holding the own seq the head object last named.
  static const kvHeadSeq = 'headSeq';

  /// Error text reported when a device's prefix skips a seq.
  static const gapError = 'pull: gap';

  final LibraryDb db;
  final ObjectStore store;
  final SyncCrypto crypto;
  final String deviceId;

  /// When set, the database is bound to this library and [deviceId] before
  /// the first pull or push; a database bound to other ids makes every round
  /// throw [IdentityMismatch].
  final String? libraryId;
  final HlcClock clock;
  final Replicator replicator;

  /// Signs what this device writes and checks what others wrote. Null turns
  /// both off: everything is written and read as before signing existed.
  final SyncSigning? signing;
  DeviceSigner? _signer;
  RevocationState? _revocations;

  /// Per device, the key this process found pinned, null for none.
  final Map<String, _Pin?> _pins = {};

  /// Per device, the ETag of its record when this process last read it.
  final Map<String, String> _seenRecords = {};

  /// Per `<removed>/<remover>`, the ETag of the notice last read.
  final Map<String, String> _seenNotices = {};

  /// Removes op batches that the kept snapshots make redundant; runs at the
  /// end of [pull].
  final Janitor janitor;
  final int Function() _nowMs;
  bool _identityChecked = false;

  /// Per-device cursor seqs of the newest snapshot, fetched at most once
  /// per [pull] and only when a gap is met.
  Map<String, int>? _roundSnapshotCursors;

  /// Turns the snapshot and janitor steps of every [pull] off, for a
  /// process that only keeps the library current (a background worker).
  bool skipMaintenance;

  /// The build number this device's record carries as `appVersion`, so a
  /// later format change can tell when every device reads it. Null, or a
  /// failure, leaves the field out.
  final Future<int?> Function()? appVersion;

  /// Told what a round is doing as it goes, on the isolate running the round
  /// and in the middle of it, so it has to return at once. A throw goes no
  /// further than [_report]. With a listener a pull counts each device's batches
  /// ahead of applying them; without one it does not.
  void Function(SyncProgress progress)? onProgress;

  SyncRoundTally _tally = SyncRoundTally();

  void _report(SyncPhase phase) {
    final listener = onProgress;
    if (listener == null) return;
    try {
      listener(_tally.report(phase));
    } on Object {
      // Whoever follows the round has no say in how it ends.
    }
  }

  /// Op batches of one device fetched at once while pulling.
  final int pullAhead;

  /// Ops applied or pushed since the last snapshot that trigger a new one,
  /// unless [snapshotFileRatioPercent] of the live file count is larger.
  final int snapshotThreshold;

  /// Ops that trigger a snapshot once the newest one is older than
  /// [snapshotMaxAgeMs].
  final int snapshotStaleThreshold;
  final int snapshotMaxAgeMs;

  /// Least time between two snapshots written by this device.
  final int snapshotMinIntervalMs;

  /// Share of the live file count that ops must reach before a
  /// snapshot is due, once that share exceeds [snapshotThreshold].
  final int snapshotFileRatioPercent;

  /// Snapshots left in the bucket after a successful write.
  final int snapshotsKept;

  /// Rows read per query while a snapshot is built.
  final int snapshotPageSize;

  /// Rows per chunk object of a snapshot, which bounds what a writer and a
  /// reader hold in memory at once.
  final int snapshotChunkRows;
  final int batchOpsLimit;
  final int batchBytesLimit;

  /// An unfinished multipart upload this old is aborted, unless a row of this
  /// device's queue still names it. Aborting one that another device is still
  /// sending only costs that device a restart of its upload.
  final int multipartMaxAgeMs;

  /// An unfinished upload of an original in this device's queue, which the
  /// row does not name, is aborted at this age. Long enough for the moment
  /// between starting an upload and recording its id.
  final int multipartOwnLeftoverMs;

  /// Least time between two sweeps by this device.
  final int multipartSweepEveryMs;

  /// A round lists the op prefixes and every device's log, whatever the heads
  /// say, at least this often. A head update that never landed holds
  /// a batch back for at most this long plus one tick.
  final int fullListingEveryMs;

  /// Per device, the ETag of its head object as listed at the start of the last
  /// round that read its log without an error. Memory only: the first round of
  /// a process lists everything anyway.
  final Map<String, String> _seenHeads = {};

  /// Local time of the last round that listed everything.
  int? _lastFullListingMs;

  /// The next round lists everything: the last one met an error, a gap or a
  /// rebuild.
  bool _fullListingNext = true;

  /// `kv` key holding the local wall time of the last sweep.
  static const kvLastMultipartSweepMs = 'lastMultipartSweepMs';

  String get _ownPrefix => '$opsPrefix$deviceId/';

  /// One queue per database, shared by every engine on it in this isolate.
  static final Expando<_RoundLock> _locks = Expando('sync rounds');

  /// Runs [body] after every [pull], [push] and [writeBack] on this database
  /// that started before it. A write-back reads every row while it uploads
  /// them, and a rebuild in a round beside it would empty the tables under it.
  Future<T> _exclusive<T>(Future<T> Function() body) =>
      (_locks[db] ??= _RoundLock()).run(body);

  Future<void> _ensureIdentity() async {
    if (_identityChecked) return;
    final lib = libraryId;
    if (lib != null) {
      await LibraryIdentity.ensure(db, libraryId: lib, deviceId: deviceId);
    }
    _identityChecked = true;
  }

  // ---- devices -----------------------------------------------------------

  /// Writes `devices/<self>` with [name], [platform] and the time now, and
  /// with signing on the public key, signed by it.
  Future<void> registerDevice(String name, String platform) async {
    if (signing != null) {
      try {
        await _prepareSigning();
      } on SigningUnavailable {
        // An unsigned record now would be refused once the key exists.
        return;
      }
    }
    final existing = await db.deviceById(deviceId);
    await _writeRecord(
      name: name,
      platform: platform,
      createdMs: existing?.createdMs,
    );
  }

  // ---- pull --------------------------------------------------------------

  /// Pulls every device's log, then runs the snapshot and janitor steps
  /// unless [skipMaintenance] leaves them out.
  ///
  /// A gap that the janitor has collected cannot be replayed; the round
  /// then rebuilds the library from the newest snapshot once (see
  /// [_rebuild]) and pulls every device again from the snapshot's cursors.
  Future<SyncReport> pull() => _exclusive(_pull);

  Future<SyncReport> _pull() async {
    await _ensureIdentity();
    final report = SyncReport();
    _roundSnapshotCursors = null;
    _pins.clear();
    _forgetRevocations();
    _tally = SyncRoundTally();
    _report(SyncPhase.checking);
    // Reading does not need this device's key; a device that cannot sign can
    // still pull, and its push refuses. It writes no snapshot either, which
    // would ask for the key again.
    var canSign = true;
    if (signing != null) {
      try {
        await _prepareSigning();
      } on StoreException catch (e) {
        report.errors.add('signing: ${_describe(e)}');
      } on SigningKeyChanged {
        canSign = false;
        report.errors.add('signing: key changed');
      } on SigningUnavailable {
        // Not an error: the app in front makes the key.
        canSign = false;
      } on Exception {
        canSign = false;
        report.errors.add('signing: key unavailable');
      }
    }
    await _repairOwnHead();
    final listing = await _listDevicesPrefix(report);
    final heads = listing?.heads;
    final now = _nowMs();
    final lastFull = _lastFullListingMs;
    final loading =
        await _snapshotLoadUnfinished() || await db.isLibraryEmpty();
    final full =
        _fullListingNext ||
        heads == null ||
        loading ||
        lastFull == null ||
        now < lastFull ||
        now - lastFull >= fullListingEveryMs;
    final deviceIds = <String>{
      ...await _knownDevices(),
      ...?listing?.records,
      ...?heads?.keys,
      // A head seen before and gone now still names a device to read.
      ..._seenHeads.keys,
      if (full) ...await _opPrefixDevices(report),
    };
    // A device that removes another on its first round is still new here, so
    // the join is noted before the notices pin anybody.
    await _noteNewDevices({
      ...deviceIds,
      for (final name in listing?.notices.keys ?? const <String>[])
        name.substring(name.indexOf('/') + 1),
    }, now);
    if (listing != null) {
      // Removals first, so no log is read past one this round could know.
      await _readNotices(listing.notices);
      await _reassertNotices(listing.notices.keys.toSet());
    }
    // A device whose head has not moved since its log was last read has
    // written nothing since; one without a head (an older build, a head
    // deleted) is read as before.
    final unchanged = <String>{
      if (!full)
        for (final id in deviceIds)
          if (heads[id] != null && _seenHeads[id] == heads[id]) id,
    };
    final errorsBefore = report.errors.length;

    if (loading) {
      try {
        await _bootstrapFromSnapshot();
      } on StoreException catch (e) {
        report.errors.add('snapshot bootstrap: ${_describe(e)}');
      } on FormatException {
        report.errors.add('snapshot bootstrap: malformed snapshot');
      } on Exception {
        report.errors.add('snapshot bootstrap: undecryptable snapshot');
      }
      _forgetRevocations();
    }
    // Part of a snapshot and no cursors yet: replaying the logs now would fill
    // rows the remaining chunks then skip, while their cursors jump past the
    // ops that changed them. The next round continues the load.
    if (await _snapshotLoadUnfinished()) return report;

    for (final id in deviceIds) {
      if (id == deviceId) continue;
      // The listing says which devices have a record; asking for one it did
      // not show only costs a request.
      if (listing != null && !listing.records.contains(id)) continue;
      // A record is read again when its ETag moved, which is how last-seen
      // times reach the device list. Without a listing only an unknown one is.
      final etag = listing?.recordEtags[id];
      if (etag != null && _seenRecords[id] == etag) continue;
      if (etag == null) {
        final row = await db.deviceById(id);
        if (row != null && (row.createdMs > 0 || row.name.isNotEmpty)) {
          continue;
        }
      }
      try {
        await _readDeviceRecord(id);
        if (etag != null) _seenRecords[id] = etag;
      } on StoreException catch (_) {
        // A device that only has an op prefix is still synced from.
      } on FormatException catch (_) {
        // Same: a malformed record does not block its ops.
        if (etag != null) _seenRecords[id] = etag;
      } on Exception catch (_) {
        // A record that does not open blocks nothing either.
        if (etag != null) _seenRecords[id] = etag;
      }
    }

    final readClean = <String>{};
    for (var pass = 0; pass < 2; pass++) {
      final canRebuild = pass == 0;
      var rebuildNeeded = false;
      _tally.startPass();
      final toRead = canRebuild
          ? {
              for (final id in deviceIds)
                if (!unchanged.contains(id)) id,
            }
          : deviceIds;
      final nothingNew = await _countBatches(toRead);
      for (final id in toRead) {
        // The first pass already asked for this device's listing and it was
        // empty. After a rebuild the cursors are new, so every device is
        // listed for real.
        if (canRebuild && nothingNew.contains(id)) {
          readClean.add(id);
          continue;
        }
        // Any failure ends this device's pass at the batch that failed; its
        // cursor still points before that batch, so the next pull retries
        // it. The other devices are still pulled.
        final errors = report.errors.length;
        try {
          if (await _pullDevice(id, report, canRebuild: canRebuild)) {
            rebuildNeeded = true;
            break;
          }
          if (report.errors.length == errors) readClean.add(id);
        } on StoreException catch (e) {
          report.errors.add('pull: ${_describe(e)}');
        } on FormatException {
          report.errors.add('pull: malformed batch');
        } on _Unverified {
          report.errors.add('pull: unverified batch');
        } on Exception {
          report.errors.add('pull: undecryptable batch');
        }
      }
      if (!rebuildNeeded) break;
      readClean.clear();
      _seenHeads.clear();
      try {
        if (!await _rebuild(report)) {
          report.errors.add(gapError);
          break;
        }
      } on StoreException catch (e) {
        report.errors.add('rebuild: ${_describe(e)}');
        break;
      } on FormatException {
        report.errors.add('rebuild: malformed snapshot');
        break;
      } on Exception {
        report.errors.add('rebuild: undecryptable snapshot');
        break;
      }
    }
    _forgetRevocations();
    await _noteAllAppliedBeyond();
    if (await db.kvGet(kvDevicesBaseline) == null &&
        !await _snapshotLoadUnfinished()) {
      await db.kvSet(kvDevicesBaseline, '$now');
    }

    _noteHeads(
      heads,
      readClean,
      unchanged,
      full: full,
      now: now,
      failed: report.errors.length > errorsBefore || report.rebuilt,
    );

    _report(SyncPhase.tidying);
    await replicator.resolvePending();
    if (skipMaintenance) return report;
    if (await _snapshotLoadUnfinished()) return report;
    // After a round that left a log short or a load undone, the index may say
    // less than the bucket. A snapshot of it would be the newest by name, and
    // its prune and the janitor would clear away what a fuller one stands on.
    if (report.errors.length > errorsBefore) return report;
    // Every other device passes over a removed device's snapshots, so its
    // prune and its janitor would judge the bucket by snapshots nobody loads.
    if ((await revocations()).isRevoked(deviceId)) return report;
    try {
      if (canSign) report.snapshotWritten = await maybeSnapshot();
    } on StoreException catch (e) {
      report.errors.add('snapshot: ${_describe(e)}');
    } on SigningKeyChanged {
      // The record could not be read at the start of the round and can now.
      report.errors.add('signing: key changed');
    }
    _report(SyncPhase.tidying);
    try {
      report.opsCollected = (await janitor.collect()).deleted;
    } on StoreException catch (e) {
      report.errors.add('janitor: ${_describe(e)}');
    }
    await sweepMultipartUploads();
    return report;
  }

  /// Aborts multipart uploads nobody will finish: the process that started one
  /// and died before recording its id was the only one who knew it, and the
  /// provider bills the parts until they go. Runs at most once per
  /// [multipartSweepEveryMs]. Returns how many it aborted. A provider that cannot
  /// list them costs nothing but the attempt.
  ///
  /// Under `files/` and `links/` an upload no row names goes once it is
  /// [multipartMaxAgeMs] old, whoever started it. One of an original this
  /// device's queue holds goes after [multipartOwnLeftoverMs] already: the row
  /// names the one upload it resumes, so any other is a leftover of its own.
  Future<int> sweepMultipartUploads({bool force = false}) async {
    final lister = switch (store) {
      MultipartLister l => l,
      _ => null,
    };
    if (lister == null) return 0;
    final localNow = _nowMs();
    if (!force) {
      final last = await db.kvGetInt(kvLastMultipartSweepMs, fallback: -1);
      if (last >= 0 &&
          localNow >= last &&
          localNow - last < multipartSweepEveryMs) {
        return 0;
      }
    }
    await db.kvSet(kvLastMultipartSweepMs, '$localNow');
    final offset = switch (store) {
      ServerClock(:final serverTimeOffsetMs) => serverTimeOffsetMs ?? 0,
      _ => 0,
    };
    final cutoff = localNow + offset - multipartMaxAgeMs;
    final ownCutoff = localNow + offset - multipartOwnLeftoverMs;
    final ours = await db.multipartUploadIds();
    var aborted = 0;
    try {
      final younger = <PendingMultipart>[];
      // No prefix: MinIO only answers a prefix that is a whole object key.
      await for (final u in lister.listMultipartUploads(prefix: '')) {
        if (!u.key.startsWith('files/') && !u.key.startsWith('links/')) {
          continue;
        }
        final started = u.initiated?.millisecondsSinceEpoch;
        if (started == null || ours.contains(u.uploadId)) continue;
        if (started <= cutoff) {
          await store.abortMultipartUpload(u.key, u.uploadId);
          aborted++;
        } else if (started <= ownCutoff && _originalFileId(u.key) != null) {
          younger.add(u);
        }
      }
      if (younger.isEmpty) return aborted;
      final queued = await db.queuedUploadFileIds([
        for (final u in younger) _originalFileId(u.key)!,
      ]);
      for (final u in younger) {
        if (!queued.contains(_originalFileId(u.key))) continue;
        await store.abortMultipartUpload(u.key, u.uploadId);
        aborted++;
      }
    } on StoreException {
      // Storage only; the next sweep tries again.
    }
    return aborted;
  }

  static String? _originalFileId(String key) {
    final m = RegExp(r'^files/([^/]+)/original$').firstMatch(key);
    return m?.group(1);
  }

  /// Replaces the local library state with the newest snapshot and
  /// re-applies this device's own ops on top. Returns false when no
  /// snapshot is readable, in which case nothing was touched.
  ///
  /// The outbox is pushed first so the ops reach the bucket under seqs
  /// past every snapshot cursor. Then the library tables are emptied and the
  /// snapshot loaded; `outbox`, `upload_queue`, `source_items`, the device
  /// records and the identity and settings keys in `kv` stay. Finally every
  /// outbox op the snapshot does not cover is applied again (see
  /// [_reapplyOutbox]). A chunked load that fails part way is continued by
  /// the next [pull].
  Future<bool> _rebuild(SyncReport report) async {
    await _push();
    final head = await _usableSnapshot();
    if (head == null) return false;
    _tally.rebuilding = true;
    if (head.ref.chunked) {
      // The index here is whole up to the hole. It is emptied only for a
      // snapshot whose every chunk was just fetched and opened.
      if (!await _chunksReadable(head)) return false;
      await db.transaction(() async {
        await _wipeLibrary();
        await _markLoad(head.ref, 0);
      });
      await _loadChunks(head, from: 0);
    } else {
      await db.transaction(() async {
        await _wipeLibrary();
        await applySnapshot(head.doc, key: head.ref.key);
        await _reapplyOutbox(head.doc['cursors']);
      });
    }
    // The snapshot can carry a removal this device had not read yet.
    _forgetRevocations();
    _roundSnapshotCursors = null;
    _seenHeads.clear();
    _fullListingNext = true;
    report.rebuilt = true;
    return true;
  }

  /// Fetches and opens every chunk of [head] and keeps none. False for a
  /// snapshot with a chunk that does not open, which is noted as broken so no
  /// later load here picks it; a chunk that cannot be fetched throws.
  Future<bool> _chunksReadable(_SnapshotHead head) async {
    final ref = head.ref;
    final chunks = head.doc['chunks'] as int;
    for (var n = 0; n < chunks; n++) {
      try {
        final doc = await _readSnapshotObject(ref.chunkKey(n), ref: ref);
        if (doc['v'] != snapshotVersion) {
          throw const FormatException('unsupported snapshot version');
        }
      } on StoreException {
        rethrow;
      } on Exception {
        await db.kvSet('$kvBrokenSnapshotPrefix${ref.key}', '$n');
        return false;
      }
    }
    return true;
  }

  /// Empties everything a snapshot fills, including any partial load.
  Future<void> _wipeLibrary() async {
    await db.delete(db.fileCollections).go();
    await db.delete(db.files).go();
    await db.delete(db.collections).go();
    await db.delete(db.librarySettingRows).go();
    await db.delete(db.persons).go();
    await db.delete(db.faceAssignments).go();
    await db.delete(db.unknownOps).go();
    await db.delete(db.fileStores).go();
    await db.delete(db.placementRules).go();
    await db.delete(db.deletedContents).go();
    await db.delete(db.leavingCopies).go();
    await db.delete(db.syncCursors).go();
    await db.kvDelete(KvKeys.lastSnapshotKey);
    await db.kvDelete(KvKeys.opsSinceSnapshot);
    await db.kvDelete(KvKeys.ownOpsSinceSnapshot);
    await db.kvDelete(KvKeys.snapshotLoadKey);
    await db.kvDelete(KvKeys.snapshotLoadNext);
  }

  /// Applies every outbox op a snapshot with [cursors] does not cover:
  /// unpushed, or pushed under a seq above the snapshot's own cursor. The ops
  /// are stamped and idempotent, so a later pull of the own prefix repeats
  /// them without effect.
  Future<void> _reapplyOutbox(Object? cursors) async {
    var ownCovered = 0;
    if (cursors is Map && cursors[deviceId] is String) {
      ownCovered = OpBatch.parseKey(cursors[deviceId] as String)?.seq ?? 0;
    }
    final outbox =
        await (db.select(db.outbox)
              ..where(
                (o) =>
                    o.uploadedSeq.isNull() |
                    o.uploadedSeq.isBiggerThanValue(ownCovered),
              )
              ..orderBy([(o) => OrderingTerm.asc(o.id)]))
            .get();
    for (final op in _opsOf(outbox)) {
      await replicator.applyLocal(op);
    }
  }

  /// Cursor seqs of the newest snapshot, or an empty map without one.
  Future<Map<String, int>> _snapshotCursors() async {
    final cached = _roundSnapshotCursors;
    if (cached != null) return cached;
    final newest = await _usableSnapshot();
    final cursors = newest == null
        ? const <String, int>{}
        : cursorSeqsOf(newest.doc);
    return _roundSnapshotCursors = cursors;
  }

  /// Counts the batches each device has after its cursor before any is applied,
  /// so a total exists from the start, and returns the devices with none.
  ///
  /// Only counts: the keys stay out of memory, and [_pullDevice] lists them again
  /// to apply them, so its cursor and gap rules see what they always saw. A
  /// device with none costs its one listing here and is not listed again, so an
  /// idle round asks the bucket for as much as it would without this. A listing
  /// that fails here leaves that device to [_pullDevice], which meets the same
  /// failure and reports it. Does nothing without a listener.
  Future<Set<String>> _countBatches(Set<String> deviceIds) async {
    final none = <String>{};
    if (onProgress == null) return none;
    _tally.listing = true;
    for (final id in deviceIds) {
      try {
        final cursor = await db.cursorFor(id);
        final lastSeq = cursor == null
            ? 0
            : (OpBatch.parseKey(cursor)?.seq ?? 0);
        // What lies past a removed device's cutoff is never applied, so it
        // counts for nothing; [_pullDevice] still has to see it to scan it
        // for removals, so such a device is never one with none.
        final cutoff = id == deviceId
            ? null
            : (await revocations()).cutoffOf(id);
        var count = 0;
        var beyond = false;
        await for (final o in store.listAll(
          prefix: '$opsPrefix$id/',
          startAfter: cursor,
        )) {
          final parsed = OpBatch.parseKey(o.key);
          if (parsed == null || parsed.deviceId != id) continue;
          if (parsed.seq <= lastSeq) continue;
          if (cutoff != null && parsed.seq > cutoff) {
            beyond = true;
            break;
          }
          count++;
          if (count % 1000 == 0) {
            _tally.listed(id, count);
            _report(SyncPhase.checking);
          }
        }
        _tally.listed(id, count);
        if (count == 0 && !beyond) none.add(id);
      } on Object {
        // The total stays short by this device until its batches are seen.
      }
    }
    _tally.listing = false;
    if (_tally.batchesTotal > _tally.batchesApplied) {
      _report(SyncPhase.catchingUp);
    }
    return none;
  }

  /// Applies every batch of [id] after the stored cursor. Counts into
  /// [report] per batch, so a failure part-way keeps what was applied.
  /// Returns true when the device's log has a hole the janitor collected,
  /// which only a rebuild can cross.
  ///
  /// Seqs must be contiguous: the cursor (set by an applied batch, or by a
  /// snapshot whose state covers everything up to it) names the last seq
  /// taken, and the next listed key has to be exactly one more. A listing
  /// that lags a write, or a provider that hides one object, would
  /// otherwise move the cursor past the missing batch for good. On a gap
  /// the newest snapshot's cursor for the device decides: at or past the
  /// first missing seq, the hole was collected and the pass asks for a
  /// rebuild (or reports [gapError] when [canRebuild] is off); below it,
  /// the pass stops without touching the cursor, reports [gapError], and a
  /// later listing fills the hole.
  ///
  /// The own prefix is exempt up to `kv lastOwnSeq`: this device wrote
  /// those batches and applied them when it did, so a collected head of
  /// its own log is no gap. The listed batches are still applied, which
  /// costs nothing on state that already has them and restores them after
  /// a rebuild.
  Future<bool> _pullDevice(
    String id,
    SyncReport report, {
    bool canRebuild = true,
  }) async {
    final prefix = '$opsPrefix$id/';
    final cursor = await db.cursorFor(id);
    var lastSeq = cursor == null ? 0 : (OpBatch.parseKey(cursor)?.seq ?? 0);
    final ownSeq = id == deviceId ? await db.kvGetInt(KvKeys.lastOwnSeq) : 0;
    // A removed device's log applies up to its cutoff and no further, by seq:
    // it can stamp its ops with any time it likes.
    final cutoff = id == deviceId ? null : (await revocations()).cutoffOf(id);
    if (cutoff != null && lastSeq > cutoff) {
      await _noteAppliedBeyond(id, lastSeq, cutoff);
    }
    var beyond = false;
    // Batches are fetched ahead and applied strictly in order, so the cursor
    // still only moves past what was applied.
    final ahead = Queue<({String key, int seq, Future<Uint8List> sealed})>();

    Future<void> applyOldest() async {
      final next = ahead.removeFirst();
      final sealed = await next.sealed;
      final (verdict, checked) = await _verifyBatch(
        id,
        next.seq,
        next.key,
        crypto.openLog(sealed, ad: next.key),
      );
      if (verdict == _Verdict.wait) throw const _Unverified();
      if (verdict == _Verdict.refuse) {
        // Left out for good: what does not verify now never will.
        await db.transaction(() async {
          if (id != deviceId) await db.noteDeviceSeen(id, _nowMs());
          await db.countRefusedBatch(id);
          await db.advanceCursor(id, next.key);
        });
        report.batchesRefused++;
        _tally.applied(id, 0);
        return;
      }
      final batch = checked!;
      // Observed before applying, so a local op emitted while the batch is
      // being written cannot be stamped below an op already in the database.
      Hlc? newest;
      for (final op in batch.ops) {
        clock.observe(op.hlc);
        if (newest == null || op.hlc > newest) newest = op.hlc;
      }
      final changed = await replicator.applyBatch(batch, key: next.key);
      if (batch.ops.any((op) => op is DeviceRevoked)) _forgetRevocations();
      report.opsApplied += changed;
      if (id != deviceId && newest != null) await _noteRemoteHlc(newest);
      _tally.applied(id, changed);
      _report(SyncPhase.catchingUp);
    }

    await for (final o in store.listAll(prefix: prefix, startAfter: cursor)) {
      final parsed = OpBatch.parseKey(o.key);
      // A key of another log would take this one's seq and be refused in its
      // place, which drops the batch that belongs there for good.
      if (parsed == null || parsed.deviceId != id) continue;
      if (parsed.seq <= lastSeq) continue;
      if (cutoff != null && parsed.seq > cutoff) {
        beyond = true;
        break;
      }
      if (parsed.seq != lastSeq + 1 && parsed.seq > ownSeq) {
        while (ahead.isNotEmpty) {
          await applyOldest();
        }
        final covered = (await _snapshotCursors())[id];
        if (covered != null && covered >= lastSeq + 1) {
          if (canRebuild) return true;
        }
        report.errors.add(gapError);
        return false;
      }
      _tally.seen(id);
      final sealed = store.get(o.key);
      // A failure surfaces when this batch's turn comes, or never when an
      // earlier one already ended the pass.
      unawaited(sealed.then<void>((_) {}, onError: (Object _) {}));
      ahead.add((key: o.key, seq: parsed.seq, sealed: sealed));
      lastSeq = parsed.seq;
      if (ahead.length >= pullAhead) await applyOldest();
    }
    while (ahead.isNotEmpty) {
      await applyOldest();
    }
    if (beyond) await _scanBeyond(id, cutoff!);
    return false;
  }

  Future<void> _noteRemoteHlc(Hlc newest) async {
    final packed = newest.pack();
    final current = await db.kvGet(KvKeys.newestRemoteHlc);
    if (current == null || packed.compareTo(current) > 0) {
      await db.kvSet(KvKeys.newestRemoteHlc, packed);
    }
  }

  OpBatch _decodeBatch(Uint8List plain) {
    final json = jsonDecode(utf8.decode(plain));
    if (json is! Map) throw const FormatException('batch');
    return OpBatch.fromJson(Map<String, dynamic>.from(json));
  }

  Future<bool> _snapshotLoadUnfinished() async =>
      await db.kvGet(KvKeys.snapshotLoadKey) != null;

  Future<void> _markLoad(SnapshotRef ref, int next) async {
    await db.kvSet(KvKeys.snapshotLoadKey, ref.key);
    await db.kvSet(KvKeys.snapshotLoadNext, '$next');
  }

  /// Loads the newest snapshot into an empty library, or continues the load
  /// an earlier round did not finish. When that snapshot has been pruned or
  /// damaged since, what it left behind is emptied and the load starts over
  /// from whichever snapshot is newest now.
  Future<void> _bootstrapFromSnapshot() async {
    final loading = await db.kvGet(KvKeys.snapshotLoadKey);
    if (loading != null) {
      final head = await _headForResume(loading);
      if (head != null) {
        final from = await db.kvGetInt(KvKeys.snapshotLoadNext);
        await _loadChunks(head, from: from);
        return;
      }
      await db.transaction(_wipeLibrary);
    }
    final head = await _usableSnapshot();
    if (head == null) {
      if (loading != null) await _reapplyOutbox(null);
      return;
    }
    if (head.ref.chunked) {
      await _loadChunks(head, from: 0);
    } else {
      _tally.chunks = 1;
      _report(SyncPhase.loadingSnapshot);
      await applySnapshot(head.doc, key: head.ref.key);
    }
  }

  /// The head of the snapshot under [key] while it can still be finished.
  /// Null when it is gone, short of chunks, unreadable or known to hold a
  /// chunk that does not open; a store failure is not an answer and is left to
  /// the caller.
  Future<_SnapshotHead?> _headForResume(String key) async {
    if (await _isBrokenSnapshot(key)) return null;
    for (final group in await listSnapshotsByHlc(
      store,
      prefix: snapshotsPrefix,
    )) {
      for (final ref in group) {
        if (ref.key != key) continue;
        try {
          return await _readHead(ref);
        } on StoreException {
          rethrow;
        } on Exception {
          return null;
        }
      }
    }
    return null;
  }

  /// The snapshot a reader starts from, or null without one: the greatest
  /// HLC, and among several writers at that HLC the most complete cursor map,
  /// ties to the first key so every device picks alike. Objects that do not
  /// parse as a snapshot key take no part, so a stray one under `snapshots/`
  /// cannot win. One writer that cannot be read does not stand in the way of
  /// another. A snapshot that lost chunks, or one with a chunk this device
  /// could not open, is passed over for the next one; an unreadable HLC is
  /// reported instead, and the caller goes on from the op logs.
  Future<_SnapshotHead?> _usableSnapshot() async {
    final groups = await listSnapshotsByHlc(store, prefix: snapshotsPrefix);
    for (final writers in groups) {
      _SnapshotHead? best;
      Object? failure;
      StackTrace? failureTrace;
      for (final ref in writers) {
        if (await _isBrokenSnapshot(ref.key)) continue;
        final _SnapshotHead? head;
        try {
          head = await _readHead(ref);
        } on Exception catch (e, st) {
          failure ??= e;
          failureTrace ??= st;
          continue;
        }
        if (head == null) continue;
        if (best == null ||
            compareCursorMaps(cursorSeqsOf(head.doc), cursorSeqsOf(best.doc)) >
                0) {
          best = head;
        }
      }
      if (best != null) return best;
      if (failure != null) Error.throwWithStackTrace(failure, failureTrace!);
    }
    return null;
  }

  Future<bool> _isBrokenSnapshot(String manifestKey) async =>
      await db.kvGet('$kvBrokenSnapshotPrefix$manifestKey') != null;

  /// Opens the first object of [ref] and checks its version. Null when a
  /// chunked snapshot does not have all its chunks, or its manifest vanished
  /// after the listing.
  Future<_SnapshotHead?> _readHead(
    SnapshotRef ref, {
    void Function(int bytes)? onBytes,
  }) async {
    final writer = ref.writer;
    if (signing != null &&
        writer != null &&
        writer != deviceId &&
        (await revocations()).isRevoked(writer)) {
      return null;
    }
    final Map<String, dynamic> doc;
    try {
      doc = await _readSnapshotObject(ref.key, onBytes: onBytes, ref: ref);
    } on ObjectNotFound {
      return null;
    } on _SnapshotRefused {
      // Unsigned where its writer signs, signed by another key, or written by
      // a removed device: passed over like one that lost chunks.
      return null;
    }
    final expected = ref.chunked
        ? snapshotVersion
        : singleObjectSnapshotVersion;
    if (doc['v'] != expected) {
      throw const FormatException('unsupported snapshot version');
    }
    if (ref.chunked) {
      final chunks = doc['chunks'];
      if (chunks is! int || chunks < 0) {
        throw const FormatException('snapshot manifest');
      }
      if (chunks > ref.storedChunks) return null;
    }
    return _SnapshotHead(ref, doc);
  }

  /// One object of the snapshot [ref] names, opened, checked against its
  /// writer's key and decoded. Without [ref] nothing is checked.
  Future<Map<String, dynamic>> _readSnapshotObject(
    String key, {
    void Function(int bytes)? onBytes,
    SnapshotRef? ref,
  }) async {
    final sealed = await store.get(key);
    onBytes?.call(sealed.length);
    final Uint8List opened;
    try {
      opened = crypto.openLog(sealed, ad: key);
    } on Exception {
      // Not sealed with this library's key under this name: no snapshot of
      // it, whatever its name says. Passed over like one that fails its
      // signature, so one such object cannot stand in front of the real ones.
      if (ref != null) throw const _SnapshotRefused();
      rethrow;
    }
    final plain = await _checkedSnapshotBytes(ref, key, opened);
    return Isolate.run(() => decodeSnapshotJson(plain));
  }

  /// Applies the chunks of [head] from chunk [from] on, one transaction per
  /// chunk with the progress in `kv`, so a killed process or a lost connection
  /// costs the chunk it was on. Sealed metadata is opened after each chunk,
  /// because the rows waiting for it are what a reader would otherwise pile up
  /// in memory. The cursors go in last, together with this device's own ops.
  ///
  /// A chunk that cannot be fetched leaves the progress for the next round. A
  /// chunk that is damaged cannot be got past, so the load is given up: the
  /// partial state is emptied, the error is reported, the snapshot is noted as
  /// broken so no later load here picks it again, and the caller goes on from
  /// the op logs and the next older snapshot.
  Future<void> _loadChunks(_SnapshotHead head, {required int from}) async {
    final ref = head.ref;
    final chunks = head.doc['chunks'] as int;
    await db.transaction(() => _markLoad(ref, from));
    final files = head.doc['fileCount'];
    _tally
      ..chunks = chunks
      ..chunksDone = from
      ..chunkShare = 0
      ..filesTotal = files is int ? files : null
      ..filesLoaded = await _filesAlreadyLoaded(from);
    _report(SyncPhase.loadingSnapshot);
    for (var n = from; n < chunks; n++) {
      var chunkFiles = 0;
      var opened = false;
      try {
        final doc = await _readSnapshotObject(ref.chunkKey(n), ref: ref);
        if (doc['v'] != snapshotVersion) {
          throw const FormatException('unsupported snapshot version');
        }
        opened = true;
        await db.transaction(() async {
          await _applyRows(doc, replaceSkeletons: true);
          await db.kvSet(KvKeys.snapshotLoadNext, '${n + 1}');
        });
        final rows = doc['files'];
        chunkFiles = rows is List ? rows.length : 0;
      } on StoreException {
        rethrow;
      } on Exception {
        await db.transaction(() async {
          // Only the chunk's own fault: a local failure while applying it says
          // nothing about the snapshot.
          if (!opened) {
            await db.kvSet('$kvBrokenSnapshotPrefix${ref.key}', '$n');
          }
          await _wipeLibrary();
          await _reapplyOutbox(null);
        });
        rethrow;
      }
      final filesBefore = _tally.filesLoaded;
      await replicator.resolvePending(
        onOpened: (opened) {
          _tally
            ..filesLoaded = filesBefore + opened
            ..chunkShare = chunkFiles == 0
                ? 0
                : (opened / chunkFiles).clamp(0.0, 1.0);
          _report(SyncPhase.loadingSnapshot);
        },
      );
      _tally
        ..chunksDone = n + 1
        ..chunkShare = 0;
      _report(SyncPhase.loadingSnapshot);
    }
    await db.transaction(() async {
      await _applyHead(head.doc, key: ref.key);
      await _reapplyOutbox(head.doc['cursors']);
      await db.kvDelete(KvKeys.snapshotLoadKey);
      await db.kvDelete(KvKeys.snapshotLoadNext);
    });
    await replicator.resolvePending();
  }

  /// What an earlier round of this load already made readable, only asked for
  /// when someone is following.
  Future<int> _filesAlreadyLoaded(int from) async {
    if (from == 0 || onProgress == null) return 0;
    try {
      return await db.liveFileCount();
    } on Object {
      return 0;
    }
  }

  // ---- heads -------------------------------------------------------------

  /// One listing of `devices/`: the ids with a record and the ETag of each
  /// record, per device the ETag of its head, and per `<removed>/<remover>`
  /// the ETag of a removal notice. Null when the listing failed, which goes
  /// into the report's errors and makes the round list everything.
  Future<
    ({
      Set<String> records,
      Map<String, String> recordEtags,
      Map<String, String> heads,
      Map<String, String> notices,
    })?
  >
  _listDevicesPrefix(SyncReport report) async {
    final records = <String>{};
    final recordEtags = <String, String>{};
    final heads = <String, String>{};
    final notices = <String, String>{};
    String tagOf(ObjectInfo o) {
      final etag = o.etag;
      if (etag != null && etag.isNotEmpty) return normalizeEtag(etag);
      return '${o.size}:${o.lastModified?.millisecondsSinceEpoch}';
    }

    try {
      await for (final o in store.listAll(prefix: devicesPrefix)) {
        final rest = o.key.substring(devicesPrefix.length);
        if (!rest.contains('/')) {
          if (rest.isNotEmpty) {
            records.add(rest);
            recordEtags[rest] = tagOf(o);
          }
          continue;
        }
        if (o.key.startsWith(revokedPrefix)) {
          final name = o.key.substring(revokedPrefix.length);
          final parts = name.split('/');
          if (parts.length == 2 && parts.every((p) => p.isNotEmpty)) {
            notices[name] = tagOf(o);
          }
          continue;
        }
        if (!o.key.startsWith(headsPrefix)) continue;
        final id = o.key.substring(headsPrefix.length);
        final etag = o.etag;
        if (id.isEmpty || id.contains('/') || etag == null || etag.isEmpty) {
          continue;
        }
        heads[id] = normalizeEtag(etag);
      }
    } on StoreException catch (e) {
      report.errors.add('device listing: ${_describe(e)}');
      return null;
    }
    return (
      records: records,
      recordEtags: recordEtags,
      heads: heads,
      notices: notices,
    );
  }

  /// Devices with an op prefix, which finds a device that has written ops and
  /// no record.
  Future<Set<String>> _opPrefixDevices(SyncReport report) async {
    final ids = <String>{};
    try {
      for (final p in await store.listPrefixes(opsPrefix)) {
        final id = p.substring(opsPrefix.length, p.length - 1);
        if (id.isNotEmpty) ids.add(id);
      }
    } on StoreException catch (e) {
      report.errors.add('op prefix listing: ${_describe(e)}');
    }
    return ids;
  }

  /// The devices this library knows without asking the bucket: its device
  /// records and every log a cursor points into.
  Future<Set<String>> _knownDevices() async => {
    deviceId,
    for (final d in await db.allDevices()) d.id,
    ...(await db.allCursors()).keys,
  };

  /// What the heads say after a round: a device read without an error keeps
  /// the ETag listed at the start, so a push that lands during the round
  /// still reads as changed in the next one.
  void _noteHeads(
    Map<String, String>? heads,
    Set<String> readClean,
    Set<String> unchanged, {
    required bool full,
    required int now,
    required bool failed,
  }) {
    if (heads != null) {
      for (final id in readClean) {
        final etag = heads[id];
        if (etag == null) {
          _seenHeads.remove(id);
        } else {
          _seenHeads[id] = etag;
        }
      }
      _seenHeads.removeWhere(
        (id, _) => !readClean.contains(id) && !unchanged.contains(id),
      );
    }
    if (full) {
      // A full round that fails again leaves the failing logs unremembered,
      // so they are read every round anyway; listing everything every round
      // on top would only add cost for a device with a lasting gap.
      _lastFullListingMs = now;
      _fullListingNext = false;
    } else if (failed) {
      _fullListingNext = true;
    }
  }

  /// Rewrites `devices/heads/<self>` naming [seq]. A hint only: a failure is left to
  /// [_repairOwnHead] at the start of the next round, and until then to the
  /// full listing other devices make every [fullListingEveryMs].
  Future<void> _writeHead(int seq) async {
    final key = headKeyOf(deviceId);
    final sealed = crypto.sealLog(
      Uint8List.fromList(
        utf8.encode(jsonEncode({'v': headVersion, 'seq': seq})),
      ),
      ad: key,
    );
    try {
      final info = await store.put(key, sealed);
      await db.kvSet(kvHeadSeq, '$seq');
      final etag = info.etag;
      if (etag != null && etag.isNotEmpty) {
        _seenHeads[deviceId] = normalizeEtag(etag);
      }
    } on StoreException {
      // Read as unchanged until repaired; nothing depends on it.
    }
  }

  /// Writes the head when it names less than this device has pushed, as after
  /// a process killed between a batch and its head, or once for a device that
  /// has not pushed yet so that others need not list its empty log.
  Future<void> _repairOwnHead() async {
    final last = await db.kvGetInt(KvKeys.lastOwnSeq);
    final named = await db.kvGetInt(kvHeadSeq, fallback: -1);
    if (last > named) await _writeHead(last);
  }

  // ---- push --------------------------------------------------------------

  Future<SyncReport> push() => _exclusive(_push);

  Future<SyncReport> _push() async {
    await _ensureIdentity();
    final report = SyncReport();
    final rows = await db.pendingOutbox();
    if (rows.isEmpty) return report;
    if (signing != null) {
      try {
        await _prepareSigning();
      } on StoreException catch (e) {
        report.errors.add('push: ${_describe(e)}');
        return report;
      } on SigningKeyChanged {
        report.errors.add('push: signing key changed');
        return report;
      } on SigningUnavailable {
        // The ops wait for the app in front, which makes the key.
        return report;
      } on Exception {
        report.errors.add('push: signing key unavailable');
        return report;
      }
    }
    // Nobody applies what a removed device writes; its ops stay in its outbox
    // in case the removal stops holding.
    if ((await revocations()).isRevoked(deviceId)) return report;
    var lastSeq = await _lastOwnSeq();
    var listedOwnPrefix = false;
    final groups = _group(rows).toList(growable: false);
    _tally
      ..batchesPushed = 0
      ..batchesToPush = groups.length
      ..changesToPush = rows.length;
    _report(SyncPhase.pushing);

    for (final group in groups) {
      final ops = _opsOf(group).toList();
      var seq = lastSeq + 1;
      try {
        var done = false;
        var conflicts = 0;
        while (!done) {
          final key = OpBatch.keyFor(deviceId, seq);
          final batch = OpBatch(
            deviceId: deviceId,
            seq: seq,
            createdMs: _nowMs(),
            ops: ops,
          );
          final sealed = crypto.sealLog(await _encodeBatch(batch), ad: key);
          try {
            await store.put(key, sealed, ifNoneMatch: true);
            done = true;
          } on PreconditionFailed {
            // Taken by another engine of this device, or by an object that is
            // not this device's: readers refuse that one and read on, so the
            // batch goes after it.
            if (++conflicts > 4) rethrow;
            final trueLast = conflicts == 1
                ? await _trueLastOwnSeq(lastSeq)
                : seq;
            seq = (trueLast > seq ? trueLast : seq) + 1;
          } on UnsupportedCondition {
            if (!listedOwnPrefix) {
              listedOwnPrefix = true;
              final trueLast = await _trueLastOwnSeq(lastSeq);
              if (trueLast >= seq) {
                seq = trueLast + 1;
                continue;
              }
            }
            await store.put(key, sealed);
            done = true;
          }
        }
      } on StoreException catch (e) {
        report.errors.add('push: ${_describe(e)}');
        if (report.batchesPushed > 0) await _writeHead(lastSeq);
        return report;
      }
      lastSeq = seq;
      final key = OpBatch.keyFor(deviceId, seq);
      await db.transaction(() async {
        await db.markOutboxUploaded([for (final r in group) r.id], seq);
        await db.kvSet(KvKeys.lastOwnSeq, '$seq');
        final pushed = await db.kvGetInt(KvKeys.ownOpsSinceSnapshot);
        await db.kvSet(KvKeys.ownOpsSinceSnapshot, '${pushed + ops.length}');
        await db.advanceCursor(deviceId, key);
        for (final op in ops) {
          if (op is DeviceRevoked) {
            await replicator.recordRevocation(op, by: deviceId, batchSeq: seq);
          }
        }
      });
      if (ops.any((op) => op is DeviceRevoked)) _forgetRevocations();
      report.batchesPushed++;
      _tally.batchesPushed = report.batchesPushed;
      _report(SyncPhase.pushing);
    }
    await _writeHead(lastSeq);
    return report;
  }

  Iterable<List<OutboxRow>> _group(List<OutboxRow> rows) sync* {
    var current = <OutboxRow>[];
    var bytes = 0;
    for (final r in rows) {
      final size = r.opJson.length + 1;
      if (current.isNotEmpty &&
          (current.length >= batchOpsLimit || bytes + size > batchBytesLimit)) {
        yield current;
        current = <OutboxRow>[];
        bytes = 0;
      }
      current.add(r);
      bytes += size;
    }
    if (current.isNotEmpty) yield current;
  }

  /// The last seq this device pushed: the counter, or the own cursor where that
  /// is ahead of it, as after a reinstall that kept the device id and
  /// bootstrapped from a snapshot. Starting a push below it would write seqs no
  /// peer lists again.
  Future<int> _lastOwnSeq() async {
    final last = await db.kvGetInt(KvKeys.lastOwnSeq);
    final ownCursor = OpBatch.parseKey(await db.cursorFor(deviceId) ?? '');
    return ownCursor != null && ownCursor.seq > last ? ownCursor.seq : last;
  }

  /// Greatest seq under the own prefix that holds a batch of this device, at
  /// least [knownSeq]. Lists only the keys after [knownSeq], since everything
  /// up to it was written by this device or is accounted for in the local
  /// counter.
  ///
  /// A listed key alone is not taken for one: this device goes on writing
  /// after the seq returned here, so a name the store made up, or an object
  /// someone else put there, would leave a hole in the log that no reader
  /// gets across, or push the seq past what a key can hold. Throws a
  /// [StoreException] when more than [_ownSeqDoubts] listed keys turn out not
  /// to be this device's.
  Future<int> _trueLastOwnSeq(int knownSeq) async {
    final after = knownSeq > 0 ? OpBatch.keyFor(deviceId, knownSeq) : null;
    final above = <int>[];
    await for (final o in store.listAll(
      prefix: _ownPrefix,
      startAfter: after,
    )) {
      final parsed = OpBatch.parseKey(o.key);
      if (parsed == null || parsed.deviceId != deviceId) continue;
      if (parsed.seq > knownSeq) above.add(parsed.seq);
    }
    above.sort();
    var doubts = 0;
    for (final seq in above.reversed) {
      if (await _isOwnBatch(seq)) return seq;
      if (++doubts > _ownSeqDoubts) {
        throw StoreException('own log lists batches that are not its own');
      }
    }
    return knownSeq;
  }

  static const int _ownSeqDoubts = 16;

  /// Whether the object at [seq] of the own log is a batch this device wrote.
  Future<bool> _isOwnBatch(int seq) async {
    final key = OpBatch.keyFor(deviceId, seq);
    try {
      final plain = crypto.openLog(await store.get(key), ad: key);
      final (verdict, _) = await _verifyBatch(deviceId, seq, key, plain);
      return verdict == _Verdict.accept;
    } on ObjectNotFound {
      return false;
    } on StoreException {
      rethrow;
    } on Exception {
      return false;
    }
  }

  // ---- snapshots ---------------------------------------------------------

  /// Writes a snapshot of the current state when enough remote ops have
  /// accumulated.
  /// Returns whether a snapshot was written.
  ///
  /// Due when the ops applied or pushed since the last snapshot reach the larger of
  /// [snapshotThreshold] and [snapshotFileRatioPercent] of the live file
  /// count, or when the newest snapshot is older than [snapshotMaxAgeMs]
  /// and at least [snapshotStaleThreshold] ops arrived. In both cases at
  /// least [snapshotMinIntervalMs] must have passed since this device last
  /// wrote one.
  Future<bool> maybeSnapshot() async {
    final since =
        await db.kvGetInt(KvKeys.opsSinceSnapshot) +
        await db.kvGetInt(KvKeys.ownOpsSinceSnapshot);
    if (since <= 0) return false;
    final newestPacked = await db.kvGet(KvKeys.newestAppliedHlc);
    if (newestPacked == null) return false;
    final lastKey = await db.kvGet(KvKeys.lastSnapshotKey);
    final last = lastKey == null
        ? null
        : SnapshotRef.parse(lastKey, prefix: snapshotsPrefix);
    if (last != null && last.hlc.pack() == newestPacked) return false;
    final now = _nowMs();
    final lastWrittenMs = await db.kvGetInt(
      KvKeys.lastSnapshotMs,
      fallback: -1,
    );
    // A last time in the future is from a clock that ran ahead, and counts as
    // long ago.
    if (lastWrittenMs >= 0 &&
        now >= lastWrittenMs &&
        now - lastWrittenMs < snapshotMinIntervalMs) {
      return false;
    }
    // Below the fixed threshold the ratio cannot make a snapshot due, and the
    // count reads every row of the library, so it is only taken above it.
    var due = false;
    if (since >= snapshotThreshold) {
      final files = await db.liveFileCount();
      final ratio = files * snapshotFileRatioPercent ~/ 100;
      due = since >= (ratio > snapshotThreshold ? ratio : snapshotThreshold);
    }
    if (!due && since >= snapshotStaleThreshold) {
      due = last == null || now - last.hlc.wallMs > snapshotMaxAgeMs;
    }
    if (!due) return false;
    await writeSnapshot();
    return true;
  }

  /// Unconditionally writes a snapshot of the current state and prunes
  /// older snapshots down to [snapshotsKept]. Returns the manifest key.
  ///
  /// Chunks of [snapshotChunkRows] rows go up one at a time, encoded on a
  /// worker isolate and sealed here, and the manifest goes last, so a reader
  /// never sees a snapshot before its chunks are there.
  ///
  /// The cursors and the newest HLC are read first, then the rows, without a
  /// transaction around the upload. A row can therefore be newer than the
  /// cursors say, never older. That is harmless: every op above a cursor is
  /// replayed on top, and replaying an op a row already has changes nothing.
  /// The op counter is decremented by what the snapshot covered rather than
  /// reset, so ops applied while the upload was in flight still count towards
  /// the next.
  Future<String?> writeSnapshot() async => (await _writeSnapshot())?.key;

  /// [writeSnapshot] with its key named by [keyHlc] in place of the newest
  /// applied HLC, which still goes into the manifest as `newestHlc`, and with
  /// the pruning left out when [prune] is off. [onChunk] hears each chunk
  /// that went up. [beforeManifest] gets the files the chunks hold and may
  /// throw to leave the manifest out, which leaves the chunks for pruning.
  Future<({String key, int chunks, int files})?> _writeSnapshot({
    Hlc? keyHlc,
    bool prune = true,
    void Function(int chunksWritten)? onChunk,
    void Function(int files)? beforeManifest,
  }) async {
    late final int covered;
    late final int coveredOwn;
    late final String? newestPacked;
    late final Map<String, String> cursors;
    await db.transaction(() async {
      covered = await db.kvGetInt(KvKeys.opsSinceSnapshot);
      coveredOwn = await db.kvGetInt(KvKeys.ownOpsSinceSnapshot);
      newestPacked = await db.kvGet(KvKeys.newestAppliedHlc);
      cursors = await db.allCursors();
    });
    final packed = newestPacked;
    if (packed == null) return null;
    if (signing != null) await _prepareSigning();
    final named = keyHlc ?? Hlc.parse(packed);
    final key = SnapshotRef.manifestKeyFor(
      named.pack(),
      deviceId,
      prefix: snapshotsPrefix,
    );
    final ref = SnapshotRef(key: key, hlc: named, chunked: true);
    var chunks = 0;
    var files = 0;
    _tally.chunksWritten = 0;
    _report(SyncPhase.writingSnapshot);
    await for (final chunk in _snapshotChunks()) {
      final chunkKey = ref.chunkKey(chunks);
      final rows = chunk['files'];
      if (rows is List) {
        for (final row in rows) {
          if (row is Map && row['deletedHlc'] == null) files++;
        }
      }
      final plain = await _signedSnapshotBytes(
        await _encodeOffIsolate(chunk),
        chunkKey,
      );
      await store.put(chunkKey, crypto.sealLog(plain, ad: chunkKey));
      chunks++;
      _tally.chunksWritten = chunks;
      _report(SyncPhase.writingSnapshot);
      onChunk?.call(chunks);
    }
    beforeManifest?.call(files);
    final manifest = <String, dynamic>{
      'v': snapshotVersion,
      'createdMs': _nowMs(),
      'deviceId': deviceId,
      'newestHlc': packed,
      'cursors': cursors,
      'chunks': chunks,
      'fileCount': files,
    };
    final plain = await _signedSnapshotBytes(
      await _encodeOffIsolate(manifest),
      key,
    );
    await store.put(key, crypto.sealLog(plain, ad: key));
    await db.transaction(() async {
      await db.kvSet(KvKeys.lastSnapshotKey, key);
      await db.kvSet(KvKeys.lastSnapshotMs, '${_nowMs()}');
      final since = await db.kvGetInt(KvKeys.opsSinceSnapshot);
      final remaining = since - covered;
      await db.kvSet(
        KvKeys.opsSinceSnapshot,
        '${remaining < 0 ? 0 : remaining}',
      );
      final pushed = await db.kvGetInt(KvKeys.ownOpsSinceSnapshot);
      final left = pushed - coveredOwn;
      await db.kvSet(KvKeys.ownOpsSinceSnapshot, '${left < 0 ? 0 : left}');
    });
    if (prune) {
      try {
        await pruneSnapshots();
      } on StoreException {
        // Stale snapshots cost storage only; the next write prunes again.
      }
    }
    return (key: key, chunks: chunks, files: files);
  }

  /// A static helper so the closure handed to the worker isolate closes
  /// over the map alone and not over the engine (whose database handle
  /// cannot cross isolates).
  static Future<Uint8List> _encodeOffIsolate(Map<String, dynamic> snapshot) =>
      Isolate.run(() => encodeSnapshotJson(snapshot));

  /// Deletes everything older than the snapshots at the [snapshotsKept] newest
  /// HLCs, chunks included. Returns the number of objects deleted. All writers
  /// at a kept HLC stay: the janitor and the choice of a bootstrap read them
  /// together. Chunks with no manifest are an upload that died, or one still
  /// running; they go once they are older than what is kept. Keys that are not
  /// snapshot objects are left alone.
  ///
  /// Snapshots of removed devices count for nothing here, as they do for a
  /// loader, and go too: one sorting above everything would otherwise keep
  /// its place while every real one is pruned. This runs right after this
  /// device wrote a snapshot of its own, which holds everything they could.
  Future<int> pruneSnapshots() async {
    final removed = await _removedWriters();
    final groups = withoutWriters(
      await listSnapshotsByHlc(store, prefix: snapshotsPrefix),
      removed,
    );
    final oldestKept = groups.length > snapshotsKept
        ? groups[snapshotsKept - 1].first.hlc
        : null;
    if (oldestKept == null && removed.isEmpty) return 0;
    final stale = <String>[];
    await for (final o in store.listAll(prefix: snapshotsPrefix)) {
      final writer = SnapshotRef.writerOfObject(o.key, prefix: snapshotsPrefix);
      if (writer != null && removed.contains(writer)) {
        stale.add(o.key);
        continue;
      }
      if (oldestKept == null) continue;
      final hlc = SnapshotRef.hlcOfObject(o.key, prefix: snapshotsPrefix);
      if (hlc != null && hlc < oldestKept) stale.add(o.key);
    }
    if (stale.isEmpty) return 0;
    await store.deleteMany(stale);
    return stale.length;
  }

  /// The whole state as one document in the single-object form, which
  /// [applySnapshot] reads. [writeSnapshot] uploads chunks instead.
  Future<Map<String, dynamic>> buildSnapshot() async {
    return db.transaction(() async {
      final rows = <String, List<Object?>>{
        'files': [],
        'collections': [],
        'memberships': [],
        'unknownOps': [],
        'librarySettings': [],
        'persons': [],
        'faceAssignments': [],
      };
      await for (final (field, row) in _snapshotRows()) {
        rows[field]!.add(row);
      }
      return <String, dynamic>{
        'v': singleObjectSnapshotVersion,
        'createdMs': _nowMs(),
        'deviceId': deviceId,
        'newestHlc': await db.kvGet(KvKeys.newestAppliedHlc),
        ...rows,
        'cursors': await db.allCursors(),
      };
    });
  }

  /// The rows in chunks of at most [snapshotChunkRows], each a document with
  /// the fields of [_snapshotRows]. The next page is only read once the
  /// consumer is done with a chunk.
  Stream<Map<String, dynamic>> _snapshotChunks() async* {
    var chunk = <String, List<Object?>>{};
    var count = 0;
    await for (final (field, row) in _snapshotRows()) {
      (chunk[field] ??= []).add(row);
      if (++count >= snapshotChunkRows) {
        yield {'v': snapshotVersion, ...chunk};
        chunk = {};
        count = 0;
      }
    }
    if (count > 0) yield {'v': snapshotVersion, ...chunk};
  }

  /// Every row of the library state as (document field, JSON), read in pages of
  /// [snapshotPageSize] that continue after the last key, so a row deleted
  /// meanwhile cannot shift another one out of the listing. Includes tombstones
  /// and field HLCs; plaintext metadata and names are left out, the receiver
  /// decrypts the sealed copies with the keys it holds. Collections and
  /// memberships come before files because opening a file's metadata needs
  /// them, and a reader does that after each chunk. Unknown ops come after the
  /// rows they may refer to.
  Stream<(String, Object?)> _snapshotRows() async* {
    await for (final c in _pagesAfter<CollectionRow>((last, limit) {
      final q = db.select(db.collections)
        ..orderBy([(c) => OrderingTerm.asc(c.id)])
        ..limit(limit);
      if (last != null) q.where((c) => c.id.isBiggerThanValue(last.id));
      return q.get();
    })) {
      yield (
        'collections',
        <String, dynamic>{
          'id': c.id,
          'kind': c.kind,
          'keyWrappedJson': c.keyWrappedJson,
          'nameSealed': c.nameSealed,
          'nameHlc': c.nameHlc,
          'sourceDeviceId': c.sourceDeviceId,
          'createdHlc': c.createdHlc,
          'deletedHlc': c.deletedHlc,
          'parentId': c.parentId,
          'parentHlc': c.parentHlc,
          'coverFileId': c.coverFileId,
          'coverHlc': c.coverHlc,
        },
      );
    }
    await for (final m in _pagesAfter<FileCollectionRow>((last, limit) {
      final q = db.select(db.fileCollections)
        ..orderBy([
          (m) => OrderingTerm.asc(m.fileId),
          (m) => OrderingTerm.asc(m.collectionId),
        ])
        ..limit(limit);
      if (last != null) {
        q.where(
          (m) =>
              m.fileId.isBiggerThanValue(last.fileId) |
              (m.fileId.equals(last.fileId) &
                  m.collectionId.isBiggerThanValue(last.collectionId)),
        );
      }
      return q.get();
    })) {
      yield (
        'memberships',
        <String, dynamic>{
          'fileId': m.fileId,
          'collectionId': m.collectionId,
          'fileKeyWrappedJson': m.fileKeyWrappedJson,
          'hlc': m.hlc,
          'removed': m.removed,
        },
      );
    }
    await for (final f in _pagesAfter<FileRow>((last, limit) {
      final q = db.select(db.files)
        ..orderBy([(f) => OrderingTerm.asc(f.id)])
        ..limit(limit);
      if (last != null) q.where((f) => f.id.isBiggerThanValue(last.id));
      return q.get();
    })) {
      yield (
        'files',
        <String, dynamic>{
          'id': f.id,
          'createdHlc': f.createdHlc,
          'metaSealed': f.metaSealed,
          'metaHlc': f.metaHlc,
          'primaryCollectionId': f.primaryCollectionId,
          'originalBytes': f.originalBytes,
          'thumbSBytes': f.thumbSBytes,
          'thumbLBytes': f.thumbLBytes,
          'fileEncVersion': f.fileEncVersion,
          'blobEncVersion': f.blobEncVersion,
          'favorite': f.favorite,
          'favoriteHlc': f.favoriteHlc,
          'archived': f.archived,
          'archivedHlc': f.archivedHlc,
          'hidden': f.hidden,
          'hiddenHlc': f.hiddenHlc,
          'trashedMs': f.trashedMs,
          'trashHlc': f.trashHlc,
          'deletedHlc': f.deletedHlc,
        },
      );
    }
    await for (final u in _pagesAfter<UnknownOpRow>((last, limit) {
      final q = db.select(db.unknownOps)
        ..orderBy([(u) => OrderingTerm.asc(u.hlc)])
        ..limit(limit);
      if (last != null) q.where((u) => u.hlc.isBiggerThanValue(last.hlc));
      return q.get();
    })) {
      yield ('unknownOps', jsonDecode(u.opJson));
    }
    // As ops and not as rows of their own: a build from before stores keeps an
    // op it does not know and writes it into its own snapshots, while it would
    // drop a field it does not know.
    await for (final r in _pagesAfter<FileStoreRow>((last, limit) {
      final q = db.select(db.fileStores)
        ..orderBy([
          (r) => OrderingTerm.asc(r.fileId),
          (r) => OrderingTerm.asc(r.storeId),
        ])
        ..limit(limit);
      if (last != null) {
        q.where(
          (r) =>
              r.fileId.isBiggerThanValue(last.fileId) |
              (r.fileId.equals(last.fileId) &
                  r.storeId.isBiggerThanValue(last.storeId)),
        );
      }
      return q.get();
    })) {
      final h = Hlc.tryParse(r.hlc);
      if (h == null) continue;
      yield (
        'unknownOps',
        FileStored(
          h,
          fileId: r.fileId,
          storeId: r.storeId,
          present: r.present,
        ).toJson(),
      );
    }
    await for (final r in _pagesAfter<PlacementRuleRow>((last, limit) {
      final q = db.select(db.placementRules)
        ..orderBy([
          (r) => OrderingTerm.asc(r.scope),
          (r) => OrderingTerm.asc(r.targetId),
        ])
        ..limit(limit);
      if (last != null) {
        q.where(
          (r) =>
              r.scope.isBiggerThanValue(last.scope) |
              (r.scope.equals(last.scope) &
                  r.targetId.isBiggerThanValue(last.targetId)),
        );
      }
      return q.get();
    })) {
      final h = Hlc.tryParse(r.hlc);
      if (h == null) continue;
      final stores = r.stores.isEmpty ? null : r.stores.split(',');
      final Op op = switch (r.scope) {
        PlacementScope.collection => CollectionPlacementSet(
          h,
          collectionId: r.targetId,
          stores: stores,
        ),
        PlacementScope.file => FilePlacementSet(
          h,
          fileId: r.targetId,
          stores: stores,
        ),
        _ => UnknownOp(h, const {}),
      };
      if (op is UnknownOp) continue;
      yield ('unknownOps', op.toJson());
    }
    await for (final r in _pagesAfter<DeletedContentRow>((last, limit) {
      final q = db.select(db.deletedContents)
        ..orderBy([(r) => OrderingTerm.asc(r.fingerprint)])
        ..limit(limit);
      if (last != null) {
        q.where((r) => r.fingerprint.isBiggerThanValue(last.fingerprint));
      }
      return q.get();
    })) {
      final h = Hlc.tryParse(r.hlc);
      if (h == null) continue;
      yield (
        'unknownOps',
        DeletedContentSet(
          h,
          fingerprint: r.fingerprint,
          deleted: r.deleted,
        ).toJson(),
      );
    }
    await for (final r in _pagesAfter<LeavingCopyRow>((last, limit) {
      final q = db.select(db.leavingCopies)
        ..orderBy([
          (r) => OrderingTerm.asc(r.fileId),
          (r) => OrderingTerm.asc(r.storeId),
        ])
        ..limit(limit);
      if (last != null) {
        q.where(
          (r) =>
              r.fileId.isBiggerThanValue(last.fileId) |
              (r.fileId.equals(last.fileId) &
                  r.storeId.isBiggerThanValue(last.storeId)),
        );
      }
      return q.get();
    })) {
      final h = Hlc.tryParse(r.hlc);
      if (h == null) continue;
      yield (
        'unknownOps',
        FileLeaving(
          h,
          fileId: r.fileId,
          storeId: r.storeId,
          sinceMs: r.sinceMs,
        ).toJson(),
      );
    }
    // With who removed whom and the seq of the batch that said so, which only
    // a snapshot carries: its writer vouches for them.
    for (final r in await db.allRevocations()) {
      final h = Hlc.tryParse(r.hlc);
      if (h == null) continue;
      yield (
        'unknownOps',
        DeviceRevoked(
          h,
          deviceId: r.targetId,
          seenSeq: r.seenSeq,
          targetKey: r.targetKey,
          targetSignedFrom: r.targetSignedFrom,
          by: r.revokerId,
          batchSeq: r.batchSeq,
        ).toJson(),
      );
    }
    await for (final s in _pagesAfter<LibrarySettingRow>((last, limit) {
      final q = db.select(db.librarySettingRows)
        ..orderBy([(s) => OrderingTerm.asc(s.key)])
        ..limit(limit);
      if (last != null) q.where((s) => s.key.isBiggerThanValue(last.key));
      return q.get();
    })) {
      yield (
        'librarySettings',
        <String, dynamic>{'key': s.key, 'value': s.value, 'hlc': s.hlc},
      );
    }
    await for (final p in _pagesAfter<PersonRow>((last, limit) {
      final q = db.select(db.persons)
        ..orderBy([(p) => OrderingTerm.asc(p.id)])
        ..limit(limit);
      if (last != null) q.where((p) => p.id.isBiggerThanValue(last.id));
      return q.get();
    })) {
      yield (
        'persons',
        <String, dynamic>{
          'id': p.id,
          'nameSealed': p.nameSealed,
          'nameHlc': p.nameHlc,
          'hidden': p.hidden,
          'hiddenHlc': p.hiddenHlc,
          'mergedInto': p.mergedInto,
          'mergedHlc': p.mergedHlc,
          'coverFaceId': p.coverFaceId,
          'coverHlc': p.coverHlc,
        },
      );
    }
    await for (final a in _pagesAfter<FaceAssignmentRow>((last, limit) {
      final q = db.select(db.faceAssignments)
        ..orderBy([(a) => OrderingTerm.asc(a.faceId)])
        ..limit(limit);
      if (last != null) q.where((a) => a.faceId.isBiggerThanValue(last.faceId));
      return q.get();
    })) {
      yield (
        'faceAssignments',
        <String, dynamic>{
          'faceId': a.faceId,
          'personId': a.personId,
          'hlc': a.hlc,
        },
      );
    }
  }

  Stream<T> _pagesAfter<T>(
    Future<List<T>> Function(T? last, int limit) page,
  ) async* {
    T? last;
    while (true) {
      final rows = await page(last, snapshotPageSize);
      yield* Stream.fromIterable(rows);
      if (rows.length < snapshotPageSize) return;
      last = rows.last;
    }
  }

  /// Loads a single-object snapshot into an empty database. Rows that already
  /// exist are left alone, library settings merge per key by HLC and cursors
  /// only move forward. An op the snapshot carries verbatim because its writer
  /// did not know the type is applied when this build does know it. Followed
  /// by `resolvePending`.
  Future<void> applySnapshot(
    Map<String, dynamic> snapshot, {
    String? key,
  }) async {
    if (snapshot['v'] != singleObjectSnapshotVersion) {
      throw const FormatException('unsupported snapshot version');
    }
    await db.transaction(() async {
      await _applyRows(snapshot);
      await _applyHead(snapshot, key: key);
    });
    await replicator.resolvePending();
  }

  /// Inserts the rows of a single-object snapshot or of one chunk. With
  /// [replaceSkeletons] a file or collection that only exists as a skeleton
  /// makes way for the snapshot's row: a local op during a chunked load created
  /// it, and that op comes back when the load ends with [_reapplyOutbox].
  Future<void> _applyRows(
    Map<String, dynamic> snapshot, {
    bool replaceSkeletons = false,
  }) async {
    List<Map<String, dynamic>> rows(String field) {
      final v = snapshot[field];
      if (v is! List) return const [];
      return [
        for (final e in v)
          if (e is Map) Map<String, dynamic>.from(e),
      ];
    }

    int intOf(Object? v, [int fallback = 0]) => v is num ? v.toInt() : fallback;
    int? intOrNull(Object? v) => v is num ? v.toInt() : null;
    String strOf(Object? v, [String fallback = '']) =>
        v is String ? v : fallback;
    String? strOrNull(Object? v) => v is String ? v : null;
    bool boolOf(Object? v) => v == true;

    await _inPieces(rows('files'), (b, f) {
      final id = strOf(f['id']);
      if (replaceSkeletons) {
        b.deleteWhere(
          db.files,
          (r) => r.id.equals(id) & r.createdHlc.equals(''),
        );
      }
      b.insert(
        db.files,
        FilesCompanion.insert(
          id: id,
          createdHlc: Value(strOf(f['createdHlc'])),
          metaSealed: Value(strOf(f['metaSealed'])),
          metaHlc: Value(strOf(f['metaHlc'])),
          primaryCollectionId: Value(strOrNull(f['primaryCollectionId'])),
          originalBytes: Value(intOf(f['originalBytes'])),
          thumbSBytes: Value(intOf(f['thumbSBytes'])),
          thumbLBytes: Value(intOf(f['thumbLBytes'])),
          fileEncVersion: Value(intOf(f['fileEncVersion'])),
          blobEncVersion: Value(intOf(f['blobEncVersion'])),
          favorite: Value(boolOf(f['favorite'])),
          favoriteHlc: Value(strOf(f['favoriteHlc'])),
          archived: Value(boolOf(f['archived'])),
          archivedHlc: Value(strOf(f['archivedHlc'])),
          hidden: Value(boolOf(f['hidden'])),
          hiddenHlc: Value(strOf(f['hiddenHlc'])),
          trashedMs: Value(intOrNull(f['trashedMs'])),
          trashHlc: Value(strOf(f['trashHlc'])),
          deletedHlc: Value(strOrNull(f['deletedHlc'])),
        ),
        mode: InsertMode.insertOrIgnore,
      );
    });
    await _inPieces(rows('collections'), (b, c) {
      final id = strOf(c['id']);
      if (replaceSkeletons) {
        b.deleteWhere(
          db.collections,
          (r) => r.id.equals(id) & r.createdHlc.equals(''),
        );
      }
      b.insert(
        db.collections,
        CollectionsCompanion.insert(
          id: id,
          kind: Value(strOf(c['kind'])),
          keyWrappedJson: Value(strOf(c['keyWrappedJson'])),
          nameSealed: Value(strOf(c['nameSealed'])),
          nameHlc: Value(strOf(c['nameHlc'])),
          sourceDeviceId: Value(strOrNull(c['sourceDeviceId'])),
          createdHlc: Value(strOf(c['createdHlc'])),
          deletedHlc: Value(strOrNull(c['deletedHlc'])),
          parentId: Value(strOrNull(c['parentId'])),
          parentHlc: Value(strOf(c['parentHlc'])),
          coverFileId: Value(strOrNull(c['coverFileId'])),
          coverHlc: Value(strOf(c['coverHlc'])),
        ),
        mode: InsertMode.insertOrIgnore,
      );
    });
    await _inPieces(rows('memberships'), (b, m) {
      b.insert(
        db.fileCollections,
        FileCollectionsCompanion.insert(
          fileId: strOf(m['fileId']),
          collectionId: strOf(m['collectionId']),
          fileKeyWrappedJson: Value(strOrNull(m['fileKeyWrappedJson'])),
          hlc: Value(strOf(m['hlc'])),
          removed: Value(boolOf(m['removed'])),
        ),
        mode: InsertMode.insertOrIgnore,
      );
    });
    for (final u in rows('unknownOps')) {
      final h = strOrNull(u['h']);
      if (h == null) continue;
      final known = _knownOp(u);
      if (known != null) {
        // Placement, where originals are and deleted content travel as ops; a
        // library has one per original and store, too many for a transaction
        // each.
        if (await replicator.mergeStoreOp(known) == null) {
          await replicator.applyLocal(known);
        }
        continue;
      }
      await db
          .into(db.unknownOps)
          .insert(
            UnknownOpsCompanion.insert(
              hlc: h,
              type: strOf(u['t']),
              opJson: jsonEncode(u),
            ),
            mode: InsertMode.insertOrIgnore,
          );
    }
    for (final s in rows('librarySettings')) {
      await replicator.mergeLibrarySetting(
        strOf(s['key']),
        strOf(s['value']),
        strOf(s['hlc']),
      );
    }
    for (final p in rows('persons')) {
      await replicator.mergePerson(
        strOf(p['id']),
        nameSealed: strOf(p['nameSealed']),
        nameHlc: strOf(p['nameHlc']),
        hidden: boolOf(p['hidden']),
        hiddenHlc: strOf(p['hiddenHlc']),
        mergedInto: strOrNull(p['mergedInto']),
        mergedHlc: strOf(p['mergedHlc']),
        coverFaceId: strOrNull(p['coverFaceId']),
        coverHlc: strOf(p['coverHlc']),
      );
    }
    for (final a in rows('faceAssignments')) {
      await replicator.mergeFaceAssignment(
        strOf(a['faceId']),
        strOrNull(a['personId']),
        strOf(a['hlc']),
      );
    }
  }

  /// Sends [rows] to the database a few hundred at a time. One round trip per
  /// piece instead of one per row, and the event loop gets a turn in between,
  /// because building the statements runs on this isolate.
  Future<void> _inPieces(
    List<Map<String, dynamic>> rows,
    void Function(Batch batch, Map<String, dynamic> row) add,
  ) async {
    const piece = 400;
    for (var i = 0; i < rows.length; i += piece) {
      final end = i + piece > rows.length ? rows.length : i + piece;
      await db.batch((b) {
        for (var n = i; n < end; n++) {
          add(b, rows[n]);
        }
      });
      if (end < rows.length) await Future<void>.delayed(Duration.zero);
    }
  }

  /// The cursors and the newest HLC of a single-object snapshot or a manifest.
  Future<void> _applyHead(Map<String, dynamic> snapshot, {String? key}) async {
    final cursors = snapshot['cursors'];
    if (cursors is Map) {
      for (final e in cursors.entries) {
        if (e.key is String && e.value is String) {
          await db.advanceCursor(e.key as String, e.value as String);
        }
      }
      // The snapshot vouches for this device's log up to its cursor, so
      // the next push continues above it even when the counter was lost.
      final own = cursors[deviceId];
      final ownSeq = own is String ? OpBatch.parseKey(own)?.seq : null;
      if (ownSeq != null && ownSeq > await db.kvGetInt(KvKeys.lastOwnSeq)) {
        await db.kvSet(KvKeys.lastOwnSeq, '$ownSeq');
      }
    }
    final newestField = snapshot['newestHlc'];
    final newest = newestField is String ? newestField : null;
    if (newest != null) {
      final current = await db.kvGet(KvKeys.newestAppliedHlc);
      if (current == null || newest.compareTo(current) > 0) {
        await db.kvSet(KvKeys.newestAppliedHlc, newest);
      }
      final hlc = Hlc.tryParse(newest);
      if (hlc != null) {
        clock.observe(hlc);
        if (hlc.nodeId != deviceId) await _noteRemoteHlc(hlc);
      }
    }
    if (key != null) {
      await db.kvSet(KvKeys.lastSnapshotKey, key);
      await db.kvSet(KvKeys.opsSinceSnapshot, '0');
      await db.kvSet(KvKeys.ownOpsSinceSnapshot, '0');
    }
  }

  /// [raw] as an op this build understands, or null when the type is
  /// unknown here as well or the envelope does not parse.
  static Op? _knownOp(Map<String, dynamic> raw) {
    try {
      final op = Op.fromJson(raw);
      return op is UnknownOp ? null : op;
    } on FormatException {
      return null;
    }
  }

  static String _describe(StoreException e) {
    final status = e.statusCode == null ? '' : ' (${e.statusCode})';
    return '${e.runtimeType}$status';
  }
}

/// The first object of a snapshot, opened and decoded: the manifest of a
/// chunked one, or all of a single-object one.
class _SnapshotHead {
  const _SnapshotHead(this.ref, this.doc);

  final SnapshotRef ref;
  final Map<String, dynamic> doc;
}

/// Runs what it is given one after another, in the order given. A failure ends
/// only the body that threw.
class _RoundLock {
  Future<void> _tail = Future.value();

  Future<T> run<T>(Future<T> Function() body) {
    final result = _tail.then((_) => body());
    _tail = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }
}

/// The ops of outbox [rows], in their order, each decoded when it is reached.
/// A row whose JSON is not an object is left out.
Iterable<Op> _opsOf(Iterable<OutboxRow> rows) sync* {
  for (final r in rows) {
    if (jsonDecode(r.opJson) case final Map<dynamic, dynamic> json) {
      yield Op.fromJson(Map<String, dynamic>.from(json));
    }
  }
}

/// UTF-8 JSON of a snapshot map; runs on a worker isolate.
Uint8List encodeSnapshotJson(Map<String, dynamic> snapshot) =>
    Uint8List.fromList(utf8.encode(jsonEncode(snapshot)));

/// The map in decrypted snapshot JSON; runs on a worker isolate.
Map<String, dynamic> decodeSnapshotJson(Uint8List plain) {
  final json = jsonDecode(utf8.decode(plain));
  if (json is! Map) throw const FormatException('snapshot');
  return Map<String, dynamic>.from(json);
}
