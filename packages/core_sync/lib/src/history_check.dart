part of 'sync_engine.dart';

/// The snapshot a new device would start from, as [SyncEngineHistoryCheck]
/// found it.
enum SnapshotState {
  /// The bucket holds none; a new device replays every log from the start.
  none,
  fine,

  /// The newest snapshot does not open. A loader gives up on snapshots there
  /// and replays every log from the start.
  unreadable,

  /// The newest snapshot is missing chunks. A loader passes it over for an
  /// older one.
  incomplete,

  /// The chunk read from the snapshot a loader would use did not open. A
  /// loader that meets it passes that snapshot over for the next it would pick.
  chunkUnreadable,
}

/// One device's log as a new device would read it.
class DeviceHistory {
  const DeviceHistory({
    required this.deviceId,
    required this.isSelf,
    required this.missing,
    required this.stranded,
    required this.unreadable,
    required this.opened,
    required this.fixableHere,
  });

  final String deviceId;
  final bool isSelf;

  /// Seqs a loader has to pass that the bucket does not hold: holes between
  /// listed batches, and a tail this device has applied that the bucket lost.
  final int missing;

  /// Batches the bucket holds that no loader gets to, because a hole lies
  /// before them.
  final int stranded;

  /// Batches that were fetched and did not open.
  final int unreadable;
  final int opened;

  /// A write-back from this device fills every hole and covers every
  /// unreadable batch of this log. False when part of it lies beyond what this
  /// device holds, which only the device the log belongs to can put back.
  final bool fixableHere;

  bool get damaged => missing > 0 || stranded > 0 || unreadable > 0;
}

class HistoryReport {
  const HistoryReport({
    required this.snapshot,
    required this.devices,
    required this.behindSnapshot,
    required this.bytesRead,
    this.snapshotChunksOpened = 0,
  });

  final SnapshotState snapshot;

  /// Chunks opened of the snapshot a loader would use: one drawn at random.
  final int snapshotChunksOpened;
  final List<DeviceHistory> devices;

  /// A readable snapshot holds more of some log than this device, so a
  /// write-back here leaves the snapshot out.
  final bool behindSnapshot;

  /// Everything downloaded: snapshot heads, the chunk and the batches.
  final int bytesRead;

  bool get snapshotDamaged => switch (snapshot) {
    SnapshotState.unreadable ||
    SnapshotState.incomplete ||
    SnapshotState.chunkUnreadable => true,
    SnapshotState.none || SnapshotState.fine => false,
  };

  bool get damaged => snapshotDamaged || devices.any((d) => d.damaged);

  /// A write-back from this device would make the bucket whole for a new device.
  bool get writeBackHelps =>
      (snapshotDamaged && !behindSnapshot) ||
      devices.any((d) => d.damaged && d.fixableHere);

  int get batchesOpened => devices.fold(0, (n, d) => n + d.opened);
}

extension SyncEngineHistoryCheck on SyncEngine {
  /// Looks at the bucket the way a new device would load it, without writing
  /// anything: the snapshot a loader picks, its manifest and one chunk drawn at
  /// random, then every device's log from that snapshot's cursors on. A log has
  /// to run without a hole up to what this device holds of it, and every batch
  /// in that stretch has to open, as far as [batchBytes] allows; beyond the
  /// budget a random share is opened.
  ///
  /// The local cursors are read after any round in progress. A store failure
  /// other than a missing object ends the check with that exception: an
  /// unreachable bucket is not a damaged one.
  Future<HistoryReport> checkHistory({
    Random? random,
    int batchBytes = 16 << 20,
    void Function(int done, int total)? onBatches,
  }) async {
    final rnd = random ?? Random();
    await _ensureIdentity();
    final local = await _exclusive(
      () async => (
        cursors: await _localCursorSeqs(),
        lastOwn: await _lastOwnSeq(),
        outbox: (await _outboxSeqs()).toSet(),
      ),
    );
    var bytes = 0;
    void count(int n) => bytes += n;

    // A loader passes over a removed device's snapshots, which says nothing
    // about the ones it does load.
    final groups = withoutWriters(
      await listSnapshotsByHlc(store, prefix: SyncEngine.snapshotsPrefix),
      signing == null ? const {} : await _removedWriters(),
    );
    final heads = await _openHeads(groups, onBytes: count);
    final behind = _behindAny(local.cursors, heads);

    // The same choice as [_usableSnapshot]: the newest group with a readable
    // head, the most complete cursor map in it; a group whose heads all failed
    // stops the search, one whose heads are all short of chunks does not.
    // [passOver] names a snapshot a loader found a damaged chunk in.
    (SnapshotState, _SnapshotHead?) choose({String? passOver}) {
      var skippedShort = false;
      for (final group in heads) {
        _SnapshotHead? best;
        for (final o in group) {
          final head = o.head;
          if (head == null || o.ref.key == passOver) continue;
          if (best == null ||
              compareCursorMaps(
                    cursorSeqsOf(head.doc),
                    cursorSeqsOf(best.doc),
                  ) >
                  0) {
            best = head;
          }
        }
        if (best != null) {
          final state = skippedShort
              ? SnapshotState.incomplete
              : SnapshotState.fine;
          return (state, best);
        }
        if (group.any((o) => o.failed)) return (SnapshotState.unreadable, null);
        skippedShort = true;
      }
      return (
        skippedShort ? SnapshotState.incomplete : SnapshotState.none,
        null,
      );
    }

    var (state, usable) = choose();

    var chunksOpened = 0;
    if (usable != null && usable.ref.chunked) {
      final chunks = usable.doc['chunks'] as int;
      if (chunks > 0) {
        final n = rnd.nextInt(chunks);
        try {
          final doc = await _readSnapshotObject(
            usable.ref.chunkKey(n),
            onBytes: count,
            ref: usable.ref,
          );
          if (doc['v'] != SyncEngine.snapshotVersion) {
            throw const FormatException('unsupported snapshot version');
          }
          chunksOpened = 1;
        } on ObjectNotFound {
          state = SnapshotState.chunkUnreadable;
        } on StoreException {
          rethrow;
        } on Exception {
          state = SnapshotState.chunkUnreadable;
        }
      }
    }
    // A loader that meets a damaged chunk empties what it loaded and passes
    // that snapshot over from then on, for the one it would pick without it;
    // without one it replays every log from the start.
    final loaded = state == SnapshotState.chunkUnreadable
        ? choose(passOver: usable?.ref.key).$2
        : usable;
    final base = loaded == null
        ? const <String, int>{}
        : cursorSeqsOf(loaded.doc);

    final ids = <String>{deviceId, ...local.cursors.keys, ...base.keys};
    await for (final o in store.listAll(prefix: SyncEngine.devicesPrefix)) {
      final id = o.key.substring(SyncEngine.devicesPrefix.length);
      if (id.isNotEmpty && !id.contains('/')) ids.add(id);
    }
    for (final p in await store.listPrefixes(SyncEngine.opsPrefix)) {
      final id = p.substring(SyncEngine.opsPrefix.length, p.length - 1);
      if (id.isNotEmpty) ids.add(id);
    }

    final logs = <String, _LogListing>{};
    final toOpen = <({String id, int seq, int size})>[];
    for (final id in ids) {
      final from = base[id] ?? 0;
      final listed = <int, int>{};
      await for (final o in store.listAll(
        prefix: '${SyncEngine.opsPrefix}$id/',
        startAfter: from > 0 ? OpBatch.keyFor(id, from) : null,
      )) {
        final parsed = OpBatch.parseKey(o.key);
        if (parsed == null || parsed.deviceId != id || parsed.seq <= from) {
          continue;
        }
        listed[parsed.seq] = o.size;
      }
      final held = id == deviceId ? local.lastOwn : (local.cursors[id] ?? 0);
      logs[id] = _LogListing(from, held, listed);
      for (final e in listed.entries) {
        toOpen.add((id: id, seq: e.key, size: e.value));
      }
    }

    // Within the budget every batch a loader reads is opened; past it a random
    // share, so that runs over time come round to all of them.
    var chosen = toOpen;
    final total = toOpen.fold(0, (n, b) => n + b.size);
    if (total > batchBytes) {
      chosen = List.of(toOpen)..shuffle(rnd);
      var left = batchBytes;
      chosen = [
        for (final b in chosen)
          if ((left -= b.size) >= 0) b,
      ];
    }
    var done = 0;
    onBatches?.call(0, chosen.length);
    for (var i = 0; i < chosen.length; i += 4) {
      final slice = chosen.sublist(i, min(i + 4, chosen.length));
      final outcomes = await Future.wait([
        for (final b in slice) _openBatch(b.id, b.seq, onBytes: count),
      ]);
      for (var j = 0; j < slice.length; j++) {
        final log = logs[slice[j].id]!;
        if (outcomes[j]) {
          log.opened++;
        } else {
          log.unreadable.add(slice[j].seq);
        }
      }
      done += slice.length;
      onBatches?.call(done, chosen.length);
    }

    final devices = <DeviceHistory>[];
    for (final e in logs.entries) {
      final id = e.key;
      final log = e.value;
      final listedTop = log.listed.keys.fold(log.from, max);
      final top = max(listedTop, log.held);
      var reaches = log.from;
      while (log.listed.containsKey(reaches + 1)) {
        reaches++;
      }
      // Counted rather than walked: a stray key with a huge seq must not turn
      // into a loop over every number below it.
      final absent = (top - log.from) - log.listed.length;
      final stranded = log.listed.keys.where((s) => s > reaches).length;
      final listedAboveHeld = log.listed.keys.where((s) => s > log.held).length;
      final absentAboveHeld = listedTop > log.held
          ? (listedTop - log.held) - listedAboveHeld
          : 0;
      final bool fixable;
      if (id == deviceId) {
        // Own batches come back from the outbox even when the snapshot has to
        // be left out; the rest only through the snapshot. The walk is bounded
        // by this device's own pushes.
        var allHeld = true;
        for (var seq = log.from + 1; seq <= log.held && allHeld; seq++) {
          if (!log.listed.containsKey(seq) && !local.outbox.contains(seq)) {
            allHeld = false;
          }
        }
        fixable = !behind || allHeld;
      } else {
        fixable =
            !behind &&
            absentAboveHeld == 0 &&
            log.unreadable.every((seq) => seq <= log.held);
      }
      devices.add(
        DeviceHistory(
          deviceId: id,
          isSelf: id == deviceId,
          missing: absent,
          stranded: stranded,
          unreadable: log.unreadable.length,
          opened: log.opened,
          fixableHere: fixable,
        ),
      );
    }
    devices.sort((a, b) => a.deviceId.compareTo(b.deviceId));
    return HistoryReport(
      snapshot: state,
      snapshotChunksOpened: chunksOpened,
      devices: devices,
      behindSnapshot: behind,
      bytesRead: bytes,
    );
  }

  /// Whether the batch at [seq] of [id] opens and parses. Missing since the
  /// listing counts as not opening; other store failures are thrown.
  Future<bool> _openBatch(
    String id,
    int seq, {
    void Function(int bytes)? onBytes,
  }) async {
    final key = OpBatch.keyFor(id, seq);
    try {
      final sealed = await store.get(key);
      onBytes?.call(sealed.length);
      _decodeBatch(crypto.openLog(sealed, ad: key));
      return true;
    } on ObjectNotFound {
      return false;
    } on StoreException {
      rethrow;
    } on Exception {
      return false;
    }
  }
}

/// What the check gathered of one log before it opened any batch.
class _LogListing {
  _LogListing(this.from, this.held, this.listed);

  final int from;
  final int held;

  /// Seq to object size, for every batch after [from].
  final Map<int, int> listed;
  int opened = 0;
  final List<int> unreadable = [];
}
