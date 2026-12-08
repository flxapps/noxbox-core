part of 'sync_engine.dart';

/// What [SyncEngineWriteBack.writeBack] is busy with.
enum WriteBackStep {
  pushing,
  readingBucket,
  restoringOwnBatches,
  writingSnapshot,
  writingDeviceRecord,
}

class WriteBackProgress {
  const WriteBackProgress(this.step, {this.done = 0, this.total = 0});

  final WriteBackStep step;

  /// Own batches put back, or snapshot chunks written, so far.
  final int done;

  /// What [done] counts towards. For a snapshot an estimate from the row count,
  /// which the last chunk can pass.
  final int total;
}

enum WriteBackRefusal {
  /// The index is empty or still in the middle of loading a snapshot, so it
  /// holds no library to write.
  nothingHere,

  /// The waiting changes did not reach the bucket.
  pushFailed,

  /// The library shrank while its rows were read, as when a round in another
  /// isolate rebuilds it. No manifest went up.
  libraryChanged,
}

class WriteBackRefused implements Exception {
  const WriteBackRefused(this.reason);

  final WriteBackRefusal reason;

  @override
  String toString() => 'WriteBackRefused(${reason.name})';
}

/// Why a write-back left the snapshot out.
enum WriteBackSkip {
  /// A snapshot in the bucket holds more of some device's log than this
  /// device does. Written above it, this one would be the one every new device
  /// starts from, with less in it.
  behindSnapshot,

  /// A snapshot key in the bucket carries the greatest HLC there is.
  noHlcAbove,
}

class WriteBackReport {
  const WriteBackReport({
    required this.batchesPushed,
    required this.ownBatchesRestored,
    required this.ownBatchesLost,
    this.snapshotKey,
    this.snapshotChunks = 0,
    this.snapshotFiles = 0,
    this.skipped,
  });

  final int batchesPushed;

  /// Batches of this device's log the bucket had lost, put back from the
  /// outbox under their own seq.
  final int ownBatchesRestored;

  /// Own seqs above what the janitor may have collected that are neither in
  /// the bucket nor in the outbox. The snapshot covers what they changed.
  final int ownBatchesLost;

  /// Manifest of the snapshot written, null when [skipped] says why not.
  final String? snapshotKey;
  final int snapshotChunks;
  final int snapshotFiles;
  final WriteBackSkip? skipped;

  @override
  String toString() =>
      'WriteBackReport(pushed $batchesPushed, restored $ownBatchesRestored, '
      'lost $ownBatchesLost, chunks $snapshotChunks, files $snapshotFiles, '
      'skipped ${skipped?.name})';
}

/// A snapshot head as a write-back or a check found it.
class _HeadOutcome {
  const _HeadOutcome(this.ref, this.head, {this.failed = false});

  final SnapshotRef ref;

  /// Null when the manifest is gone or chunks are missing, or when [failed].
  final _SnapshotHead? head;

  /// The head was fetched and did not open or parse.
  final bool failed;
}

extension SyncEngineWriteBack on SyncEngine {
  /// Puts the library as this device holds it back into the bucket, for a
  /// bucket whose op batches or snapshots are lost or damaged. Every device's
  /// index holds the whole library, so one that still has its index can make
  /// the bucket loadable again.
  ///
  /// In order: the outbox is pushed, so the snapshot's cursor for this device
  /// names every op it applied. Then every batch of this device's own log that
  /// the bucket lacks is put back from the outbox under its own seq, written
  /// only where no object is, so a device that had not read them reads them
  /// from the log as always. Then a snapshot of every row goes up, named by an
  /// HLC above every snapshot object under the prefix, so a loader takes it
  /// before a damaged one. Last, the device record.
  ///
  /// Nothing is deleted or replaced, not even snapshots this one makes stale;
  /// the next regular snapshot prunes as it always does. The snapshot is left
  /// out when a readable one in the bucket holds more of some log than this
  /// device ([WriteBackSkip.behindSnapshot]): on top of it, this one would
  /// hand new devices less than they get now.
  ///
  /// Runs after any round in progress and holds the next until it is done.
  Future<WriteBackReport> writeBack({
    required String deviceName,
    required String platform,
    void Function(WriteBackProgress progress)? onProgress,
  }) => _exclusive(() async {
    void step(WriteBackStep s, [int done = 0, int total = 0]) {
      final listener = onProgress;
      if (listener == null) return;
      try {
        listener(WriteBackProgress(s, done: done, total: total));
      } on Object {
        // Whoever follows the write-back has no say in how it ends.
      }
    }

    await _ensureIdentity();
    if (await _snapshotLoadUnfinished() || await db.isLibraryEmpty()) {
      throw const WriteBackRefused(WriteBackRefusal.nothingHere);
    }
    step(WriteBackStep.pushing);
    final pushed = await _push();
    if (!pushed.ok) throw const WriteBackRefused(WriteBackRefusal.pushFailed);

    step(WriteBackStep.readingBucket);
    final groups = await listSnapshotsByHlc(
      store,
      prefix: SyncEngine.snapshotsPrefix,
    );
    final heads = await _openHeads(groups);
    final own = await _localCursorSeqs();
    final behind = _behindAny(own, heads);
    final restore = await _restoreOwnBatches(
      above: _collectedOwnSeq(heads),
      onProgress: (done, total) =>
          step(WriteBackStep.restoringOwnBatches, done, total),
    );

    WriteBackSkip? skipped = behind ? WriteBackSkip.behindSnapshot : null;
    ({String key, int chunks, int files})? written;
    if (skipped == null) {
      final keyHlc = await _hlcAboveEverySnapshot();
      if (keyHlc == null) {
        skipped = WriteBackSkip.noHlcAbove;
      } else {
        final estimate = await _estimateChunks();
        final filesBefore = await db.liveFileCount();
        step(WriteBackStep.writingSnapshot, 0, estimate);
        written = await _writeSnapshot(
          keyHlc: keyHlc,
          prune: false,
          onChunk: (n) =>
              step(WriteBackStep.writingSnapshot, n, max(n, estimate)),
          // The lock covers this isolate only. A rebuild in a background
          // engine empties the tables mid-read, and a snapshot of that would
          // be the one every new device starts from.
          beforeManifest: (files) {
            if (files < filesBefore - max(10, filesBefore ~/ 10)) {
              throw const WriteBackRefused(WriteBackRefusal.libraryChanged);
            }
          },
        );
      }
    }

    step(WriteBackStep.writingDeviceRecord);
    // Batches put back under old seqs move no cursor; the head makes every
    // device read this log again, which finds them.
    await _writeHead(await db.kvGetInt(KvKeys.lastOwnSeq));
    await registerDevice(deviceName, platform);
    await db.kvSet(KvKeys.deviceRecordWrittenMs, '${_nowMs()}');
    return WriteBackReport(
      batchesPushed: pushed.batchesPushed,
      ownBatchesRestored: restore.restored,
      ownBatchesLost: restore.lost,
      snapshotKey: written?.key,
      snapshotChunks: written?.chunks ?? 0,
      snapshotFiles: written?.files ?? 0,
      skipped: skipped,
    );
  });

  /// Every head in [groups], opened, in the same nesting. A store failure other
  /// than a missing object ends the call: a head that could not be fetched says
  /// nothing about the bucket.
  Future<List<List<_HeadOutcome>>> _openHeads(
    List<List<SnapshotRef>> groups, {
    void Function(int bytes)? onBytes,
  }) async {
    final out = <List<_HeadOutcome>>[];
    for (final group in groups) {
      final opened = <_HeadOutcome>[];
      for (final ref in group) {
        try {
          opened.add(_HeadOutcome(ref, await _readHead(ref, onBytes: onBytes)));
        } on StoreException {
          rethrow;
        } on Exception {
          opened.add(_HeadOutcome(ref, null, failed: true));
        }
      }
      out.add(opened);
    }
    return out;
  }

  /// Device id to the seq of this device's cursor for that log.
  Future<Map<String, int>> _localCursorSeqs() async =>
      cursorSeqsOf({'cursors': await db.allCursors()});

  /// The highest own seq the janitor may have collected: this device's cursor
  /// in the second newest readable HLC group, the lowest among its writers. 0
  /// with fewer than two readable groups, which puts back every missing batch
  /// the outbox still holds.
  int _collectedOwnSeq(List<List<_HeadOutcome>> heads) {
    final readable = [
      for (final group in heads)
        [
          for (final o in group)
            if (o.head != null) cursorSeqsOf(o.head!.doc),
        ],
    ].where((maps) => maps.isNotEmpty).toList();
    if (readable.length < 2) return 0;
    return cursorFloor(readable[1])[deviceId] ?? 0;
  }

  /// Puts back every batch of the own log above [above] that the outbox holds
  /// and the bucket does not. The rows of one pushed batch carry its seq, so the
  /// batch comes back with the same ops in the same order. Written only where
  /// no object is.
  Future<({int restored, int lost})> _restoreOwnBatches({
    required int above,
    void Function(int done, int total)? onProgress,
  }) async {
    final present = <int>{};
    await for (final o in store.listAll(prefix: _ownPrefix)) {
      final parsed = OpBatch.parseKey(o.key);
      if (parsed != null && parsed.deviceId == deviceId) {
        present.add(parsed.seq);
      }
    }
    final held = await _outboxSeqs(above: above);
    final missing = [
      for (final seq in held)
        if (!present.contains(seq)) seq,
    ];
    var restored = 0;
    for (var i = 0; i < missing.length; i++) {
      final seq = missing[i];
      final rows =
          await (db.select(db.outbox)
                ..where((o) => o.uploadedSeq.equals(seq))
                ..orderBy([(o) => OrderingTerm.asc(o.id)]))
              .get();
      final ops = _opsOf(rows).toList();
      if (ops.isEmpty) continue;
      final key = OpBatch.keyFor(deviceId, seq);
      final batch = OpBatch(
        deviceId: deviceId,
        seq: seq,
        createdMs: rows.first.createdMs,
        ops: ops,
      );
      final sealed = crypto.sealLog(await _encodeBatch(batch), ad: key);
      if (await _putIfAbsent(key, sealed)) restored++;
      onProgress?.call(i + 1, missing.length);
    }
    final lastOwn = await _lastOwnSeq();
    final heldSet = held.toSet();
    var lost = 0;
    for (var seq = above + 1; seq <= lastOwn; seq++) {
      if (!present.contains(seq) && !heldSet.contains(seq)) lost++;
    }
    return (restored: restored, lost: lost);
  }

  /// Seqs of pushed outbox rows above [above], ascending.
  Future<List<int>> _outboxSeqs({int above = 0}) async {
    final seq = db.outbox.uploadedSeq;
    final q = db.selectOnly(db.outbox, distinct: true)
      ..addColumns([seq])
      ..where(seq.isBiggerThanValue(above))
      ..orderBy([OrderingTerm.asc(seq)]);
    return [
      for (final row in await q.get())
        if (row.read(seq) case final int s) s,
    ];
  }

  /// True when [bytes] went in at [key], false when an object was there.
  Future<bool> _putIfAbsent(String key, Uint8List bytes) async {
    try {
      await store.put(key, bytes, ifNoneMatch: true);
      return true;
    } on PreconditionFailed {
      return false;
    } on UnsupportedCondition {
      // Only this device writes under its own prefix, so a look first is as
      // good as the condition.
      if (await store.head(key) != null) return false;
      await store.put(key, bytes);
      return true;
    }
  }

  /// The newest applied HLC when it sorts above every snapshot object, else one
  /// step above the greatest of them under this device's id. Null when nothing
  /// can sort above it.
  Future<Hlc?> _hlcAboveEverySnapshot() async {
    final packed = await db.kvGet(KvKeys.newestAppliedHlc);
    final newest = packed == null ? null : Hlc.tryParse(packed);
    if (newest == null) return null;
    Hlc? top;
    await for (final o in store.listAll(prefix: SyncEngine.snapshotsPrefix)) {
      final hlc = SnapshotRef.hlcOfObject(
        o.key,
        prefix: SyncEngine.snapshotsPrefix,
      );
      if (hlc != null && (top == null || hlc > top)) top = hlc;
    }
    if (top == null || newest > top) return newest;
    if (top.counter < Hlc.maxCounter) {
      return Hlc(top.wallMs, top.counter + 1, deviceId);
    }
    if (top.wallMs < Hlc.maxWallMs) return Hlc(top.wallMs + 1, 0, deviceId);
    return null;
  }

  /// Chunks a snapshot of the current rows takes, for a progress figure.
  Future<int> _estimateChunks() async {
    Future<int> count(TableInfo t) async {
      final q = db.selectOnly(t)..addColumns([countAll()]);
      return (await q.getSingle()).read(countAll()) ?? 0;
    }

    var rows = 0;
    for (final t in <TableInfo>[
      db.collections,
      db.fileCollections,
      db.files,
      db.unknownOps,
      db.librarySettingRows,
      db.persons,
      db.faceAssignments,
    ]) {
      rows += await count(t);
    }
    return (rows + snapshotChunkRows - 1) ~/ snapshotChunkRows;
  }
}

/// Whether a readable snapshot reaches further into some log than [own].
bool _behindAny(Map<String, int> own, List<List<_HeadOutcome>> heads) {
  for (final group in heads) {
    for (final o in group) {
      final head = o.head;
      if (head == null) continue;
      for (final e in cursorSeqsOf(head.doc).entries) {
        if ((own[e.key] ?? 0) < e.value) return true;
      }
    }
  }
  return false;
}
