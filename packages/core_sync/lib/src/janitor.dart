import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:core_storage/core_storage.dart';

import 'db/library_db.dart';
import 'db/queries.dart';
import 'ops.dart';
import 'snapshot_ref.dart';
import 'sync_crypto.dart';

/// Why a collection run did or did not delete anything.
enum JanitorOutcome {
  /// Less than [Janitor.minIntervalMs] since the last attempt.
  throttled,

  /// `kv janitorEnabled` turns the janitor off on this device.
  disabled,

  /// Fewer than two snapshots are in the bucket, so no op is provably
  /// redundant.
  tooFewSnapshots,

  /// A snapshot could not be fetched, opened or parsed.
  snapshotUnreadable,

  /// This device has not applied everything the older snapshot covers, so
  /// it cannot vouch for the ops it would delete.
  behindSnapshot,

  /// The run completed; [JanitorReport.deleted] says how many ops went.
  collected,
}

class JanitorReport {
  const JanitorReport(this.outcome, {this.deleted = 0});

  final JanitorOutcome outcome;

  /// Op objects removed from the bucket.
  final int deleted;

  @override
  String toString() => 'JanitorReport(${outcome.name}, deleted $deleted)';
}

/// Deletes op batches that every snapshot a device may bootstrap from
/// already contains.
///
/// Bootstrap uses the newest snapshot and pruning keeps the two newest HLCs.
/// Several devices can have written at one HLC with different cursors, and
/// any of those may be the one a reader picks, so the cursor of an HLC below
/// means the lowest among its snapshots. An op is redundant once it is covered by the second newest snapshot's
/// cursor for its device: every reader either applied it already or starts
/// from a snapshot whose cursor lies past it. The newest snapshot's cursor
/// for that device has to reach at least as far, or a device that
/// bootstraps from it would list the prefix from the start and find a
/// gap. On top of that an op object has to be at least [minAgeMs] old,
/// which keeps a listing that lags a write, or a device mid-push, out of
/// the deleted range; objects without a modification time rely on the
/// snapshot rule alone.
///
/// The device running it must itself have applied everything the older
/// snapshot covers, so a device whose own cursors are behind refuses. One
/// attempt per [minIntervalMs] is made, successful or not, so a device that
/// is behind does not fetch the snapshot on every pull.
class Janitor {
  Janitor({
    required this.db,
    required this.store,
    required this.crypto,
    int Function()? nowMs,
    this.minAgeMs = defaultMinAgeMs,
    this.minIntervalMs = 24 * 60 * 60 * 1000,
    this.deleteBatchSize = 1000,
    this.opsPrefix = 'ops/',
    this.snapshotsPrefix = 'snapshots/',
  }) : _nowMs = nowMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  /// `kv` key holding the local wall time of the last attempt.
  static const kvLastRunMs = KvKeys.lastJanitorMs;

  /// Ninety days: a device offline longer than this must rebuild from a
  /// snapshot instead of replaying the log.
  static const defaultMinAgeMs = 90 * 24 * 60 * 60 * 1000;

  final LibraryDb db;
  final ObjectStore store;
  final SyncCrypto crypto;
  final int Function() _nowMs;

  /// Least age of an op object before it may be deleted, measured from
  /// `ObjectInfo.lastModified` when the provider reports one. Zero turns
  /// the age rule off.
  final int minAgeMs;

  /// Least time between two attempts by this device.
  final int minIntervalMs;

  /// Keys per DeleteObjects request.
  final int deleteBatchSize;

  /// Writers whose snapshots vouch for nothing: devices removed from the
  /// library, which can write a snapshot of anything.
  Future<Set<String>> Function()? excludedWriters;
  final String opsPrefix;
  final String snapshotsPrefix;

  /// Runs one collection pass. With [force] the interval check is skipped.
  Future<JanitorReport> collect({bool force = false}) async {
    final now = _nowMs();
    if (!await isEnabled(db)) {
      return const JanitorReport(JanitorOutcome.disabled);
    }
    if (!force) {
      final last = await db.kvGetInt(kvLastRunMs, fallback: -1);
      // A last run in the future is from a clock that ran ahead.
      if (last >= 0 && now >= last && now - last < minIntervalMs) {
        return const JanitorReport(JanitorOutcome.throttled);
      }
    }
    await db.kvSet(kvLastRunMs, '$now');

    final snapshots = withoutWriters(
      await listSnapshotsByHlc(store, prefix: snapshotsPrefix),
      await excludedWriters?.call() ?? const {},
    );
    if (snapshots.length < 2) {
      return const JanitorReport(JanitorOutcome.tooFewSnapshots);
    }
    final Map<String, int> older;
    final Map<String, int> newest;
    try {
      older = await _cursorFloorOf(snapshots[1]);
      newest = await _cursorFloorOf(snapshots[0]);
    } on StoreException {
      return const JanitorReport(JanitorOutcome.snapshotUnreadable);
    } on FormatException {
      return const JanitorReport(JanitorOutcome.snapshotUnreadable);
    } on Exception {
      return const JanitorReport(JanitorOutcome.snapshotUnreadable);
    }
    if (older.isEmpty) return const JanitorReport(JanitorOutcome.collected);

    final own = await db.allCursors();
    for (final e in older.entries) {
      final mine = _seqOf(own[e.key]);
      if (mine == null || mine < e.value) {
        return const JanitorReport(JanitorOutcome.behindSnapshot);
      }
    }

    // The age rule compares with the provider's modification times, so it
    // goes by the provider's clock where the store has seen it.
    final serverNow =
        now +
        switch (store) {
          ServerClock(:final serverTimeOffsetMs) => serverTimeOffsetMs ?? 0,
          _ => 0,
        };
    var deleted = 0;
    for (final e in older.entries) {
      final covered = newest[e.key];
      if (covered == null || covered < e.value) continue;
      deleted += await _collectDevice(e.key, e.value, serverNow);
    }
    return JanitorReport(JanitorOutcome.collected, deleted: deleted);
  }

  /// Reads the `kv janitorEnabled` switch; absent means on.
  static Future<bool> isEnabled(LibraryDb db) async {
    final v = await db.kvGet(KvKeys.janitorEnabled);
    return v == null || (v != '0' && v != 'false');
  }

  /// Deletes `ops/<id>/<seq>` for every seq at or below [upTo] whose object
  /// is old enough. Keys sort by seq, so the listing stops at the first key
  /// past the limit.
  Future<int> _collectDevice(String id, int upTo, int now) async {
    final prefix = '$opsPrefix$id/';
    final doomed = <String>[];
    var deleted = 0;
    Future<void> flush() async {
      if (doomed.isEmpty) return;
      await store.deleteMany(List.of(doomed));
      deleted += doomed.length;
      doomed.clear();
    }

    await for (final o in store.listAll(prefix: prefix)) {
      final parsed = OpBatch.parseKey(o.key);
      if (parsed == null || !o.key.startsWith(prefix)) continue;
      if (parsed.seq > upTo) break;
      final modified = o.lastModified;
      if (minAgeMs > 0 &&
          modified != null &&
          now - modified.millisecondsSinceEpoch < minAgeMs) {
        continue;
      }
      doomed.add(o.key);
      if (doomed.length >= deleteBatchSize) await flush();
    }
    await flush();
    return deleted;
  }

  Future<Map<String, int>> _cursorFloorOf(List<SnapshotRef> group) async =>
      cursorFloor([for (final ref in group) await _cursorsOf(ref)]);

  /// Per-device seq of a snapshot's cursor map. Only the manifest of a chunked
  /// snapshot is fetched. The JSON is decoded on a worker isolate, which hands
  /// back only the cursors, so the rows of a large single-object snapshot
  /// never land on the caller's heap. A snapshot that lost chunks is treated as
  /// unreadable: readers skip it, so it cannot vouch for anything.
  Future<Map<String, int>> _cursorsOf(SnapshotRef ref) async {
    final sealed = await store.get(ref.key);
    final plain = crypto.openLog(sealed, ad: ref.key);
    final (cursors, chunks) = await Isolate.run(() => snapshotHeadInfo(plain));
    if (ref.chunked && (chunks == null || chunks > ref.storedChunks)) {
      throw const FormatException('snapshot chunks missing');
    }
    return cursors;
  }

  static int? _seqOf(String? cursorKey) =>
      cursorKey == null ? null : OpBatch.parseKey(cursorKey)?.seq;
}

/// Cursor seqs and chunk count from the decrypted JSON of a manifest or a
/// single-object snapshot; runs on a worker isolate.
(Map<String, int>, int?) snapshotHeadInfo(Uint8List plain) {
  final json = jsonDecode(utf8.decode(plain));
  if (json is! Map) throw const FormatException('snapshot');
  final chunks = json['chunks'];
  return (cursorSeqsOf(json), chunks is int ? chunks : null);
}

/// Device id to cursor seq from a decoded snapshot document. Cursors that do
/// not name an op key are left out.
Map<String, int> cursorSeqsOf(Map<dynamic, dynamic> snapshot) {
  final cursors = snapshot['cursors'];
  final out = <String, int>{};
  if (cursors is! Map) return out;
  for (final e in cursors.entries) {
    final k = e.key;
    final v = e.value;
    if (k is! String || v is! String) continue;
    final parsed = OpBatch.parseKey(v);
    if (parsed != null && parsed.deviceId == k) out[k] = parsed.seq;
  }
  return out;
}
