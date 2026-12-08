import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'mirror_engine.dart' show kMirrorPrivatePrefix;
import 'object_copy.dart';
import 'object_store.dart';
import 'store_capabilities.dart';

/// The one lease of the move job, on the primary: one device moves at a time.
const kMoveLeaseKey = '${kMirrorPrivatePrefix}moves';

/// How long a copy that should leave a store stays there after the move.
const kLeavingDelay = Duration(days: 7);

String originalKeyOf(String fileId) => 'files/$fileId/original';

final _originalKey = RegExp(r'^files/[^/]+/original$');

/// Whether [key] is an original, which the move job places and the mirror
/// engine leaves alone.
bool isOriginalKey(String key) => _originalKey.hasMatch(key);

/// One original the move job looks at.
class MoveItem {
  const MoveItem({
    required this.fileId,
    required this.bytes,
    required this.held,
    required this.wanted,
    this.deleted = false,
    this.leavingSince = const {},
    this.gone = const {},
  });

  final String fileId;

  /// Bytes of the encrypted object, as the library records them.
  final int bytes;

  /// The stores that hold it, as the library records it.
  final Set<String> held;

  /// The stores it should be in; empty for a deleted file.
  final Set<String> wanted;

  /// Deleted from the library: every store in [held] lets it go.
  final bool deleted;

  /// Copies in [held] that should leave and wait out [kLeavingDelay] first, by
  /// store: when the wait began, in the primary's clock.
  final Map<String, int> leavingSince;

  /// Stores the library records as having lost the file, deleted there or
  /// found damaged. An object found there is not taken for the file.
  final Set<String> gone;

  bool get settled =>
      !deleted && held.length == wanted.length && held.containsAll(wanted);

  /// Everything is where it should be and every copy that should leave waits
  /// out its time, so a run has nothing to do for it before [nowMs] reaches
  /// the end of a wait.
  bool waitingAt(int nowMs, Duration delay) {
    if (deleted || settled || !held.containsAll(wanted)) return false;
    for (final s in held.difference(wanted)) {
      final since = leavingSince[s];
      if (since == null || nowMs >= since + delay.inMilliseconds) return false;
    }
    return true;
  }
}

/// What the move job reads and writes in the library. It holds the keys; the
/// engine holds none.
abstract interface class MoveLedger {
  /// The originals that are not where they should be.
  Future<List<MoveItem>> pending();

  /// Writes `fileStored` for the original of [fileId] in [storeId].
  Future<void> recordStored(String fileId, String storeId, bool present);

  /// Writes `fileLeaving`: the copy in [storeId] begins its wait at [sinceMs].
  Future<void> recordLeaving(String fileId, String storeId, int sinceMs);

  /// Reads the original of [fileId] back from [store] and checks it against
  /// the library's record: the encrypted length, and the length and hash of
  /// what it decrypts to. False for anything else. Throws a [StoreException]
  /// when the store cannot be read.
  Future<bool> verify(String fileId, ObjectStore store);
}

/// A store the job may read from and write to.
class MoveStore {
  const MoveStore(this.id, this.store, {this.maxFileBytes});

  final String id;
  final ObjectStore store;

  /// The largest file the store takes; a larger original is not copied
  /// there and stays where it is.
  final int? maxFileBytes;
}

/// A store too full for what should go there.
class StoreShortfall {
  const StoreShortfall({
    required this.freeBytes,
    required this.neededBytes,
    required this.files,
  });

  /// What the provider reports as free now.
  final int? freeBytes;

  /// What is still to be copied there.
  final int neededBytes;
  final int files;
}

enum MoveOutcome {
  /// Every original is where it should be, or waits for something the job
  /// cannot change: room, or a store that answers.
  complete,

  /// Stopped by the caller or the time budget. The next run goes on.
  partial,

  /// Another device holds the lease.
  busy,

  /// See [MoveReport.lastError].
  failed,
}

class MoveProgress {
  const MoveProgress({
    this.totalFiles = 0,
    this.totalBytes = 0,
    this.doneFiles = 0,
    this.doneBytes = 0,
  });

  final int totalFiles;
  final int totalBytes;
  final int doneFiles;
  final int doneBytes;
}

class MoveReport {
  const MoveReport({
    required this.outcome,
    this.copied = 0,
    this.adopted = 0,
    this.deleted = 0,
    this.leavingStarted = 0,
    this.left = 0,
    this.leftBytes = 0,
    this.full = const {},
    this.unreachable = const {},
    this.refused = const {},
    this.mismatched = 0,
    this.tooLarge = const {},
    this.lastError,
  });

  final MoveOutcome outcome;
  final int copied;

  /// Found already in a store at the recorded size and recorded as there.
  final int adopted;

  /// Originals removed from a store that should no longer have them.
  final int deleted;

  /// Copies that should leave a store and began their wait in this run.
  final int leavingStarted;

  /// Originals still not where they should be after this run, without those
  /// whose copies only wait to leave.
  final int left;
  final int leftBytes;

  /// Stores without room, by id.
  final Map<String, StoreShortfall> full;

  /// Stores that could not be reached or refused the credentials, by id.
  final Set<String> unreachable;

  /// Of those, the ones that refused the credentials.
  final Set<String> refused;

  /// Copies that did not read back as the record says, and kept copies that
  /// could not be checked before a delete. Nothing was deleted for them.
  final int mismatched;

  /// Originals larger than a store takes, by store id: not copied there, so
  /// they stay where they are.
  final Map<String, int> tooLarge;

  /// Type and status of the last failure, never a key or a name.
  final String? lastError;
}

enum _Placed { checked, adopted, none }

/// An error the source of a copy threw, told from the target's. No
/// [Exception], so a target that retries network failures while it sends a
/// streamed body lets it through at once instead of reading the source again.
class _FromSource {
  const _FromSource(this.error);

  final StoreException error;
}

/// Tags whatever a read from [inner] throws as the source's.
class _SourceReads implements ObjectStore {
  _SourceReads(this.inner);

  final ObjectStore inner;

  Future<T> _tag<T>(Future<T> Function() read) async {
    try {
      return await read();
    } on StoreException catch (e) {
      throw _FromSource(e);
    }
  }

  @override
  Future<Uint8List> get(String key, {int? start, int? end}) =>
      _tag(() => inner.get(key, start: start, end: end));

  @override
  Future<ObjectData> getWithInfo(String key, {int? start, int? end}) =>
      _tag(() => inner.getWithInfo(key, start: start, end: end));

  @override
  Future<Stream<List<int>>> getStream(String key, {int? start, int? end}) =>
      _tag(() async {
        final body = await inner.getStream(key, start: start, end: end);
        return body.handleError(
          (Object e) => throw _FromSource(e as StoreException),
          test: (e) => e is StoreException,
        );
      });

  @override
  Future<ObjectInfo?> head(String key) => _tag(() => inner.head(key));

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('a copy only reads from its source');
}

/// Puts originals where the library's rules say, one device at a time.
///
/// For each original: copy it to a store that should have it from one that
/// has it, read the copy back through [MoveLedger.verify], record it as there.
/// A copy in a store that should no longer have it then begins a wait of
/// [leavingDelay], recorded in the library so whichever device runs later
/// keeps to it, and is deleted by the first run after that. Both the start
/// and the delete need every store that should have the file to hold it, and
/// one of those copies read back and checked in the same run, so the last good
/// copy never goes and a delete always follows a second read-back.
///
/// [leaveNowFrom] is "Remove what is leaving now" for one store: the run looks
/// only at copies that store should let go and deletes them without the wait,
/// with the same read-back first.
///
/// Room is asked for before anything is written to a store, and what does not
/// fit is left where it is and reported with what is free and what is needed.
/// A store that runs full part way through ([StoreFull]) is treated the same.
class MoveEngine {
  MoveEngine({
    required this.leaseStore,
    required this.stores,
    required this.ledger,
    required this.holder,
    this.leaveNowFrom,
    this.leavingDelay = kLeavingDelay,
    this.shouldContinue,
    this.onProgress,
    this.onBytes,
    this.concurrency = 3,
    this.margin = 64 * 1024 * 1024,
    this.leaseTtl = const Duration(minutes: 10),
    this.leaseHeartbeat = const Duration(minutes: 2),
    this.maxRunTime = const Duration(minutes: 30),
    int Function()? nowMs,
  }) : _nowMs = nowMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  /// Where the lease lives: the primary.
  final ObjectStore leaseStore;

  /// Every store the job may use, the primary first, then library stores,
  /// then photo stores: the order copies are read from.
  final List<MoveStore> stores;
  final MoveLedger ledger;
  final String holder;
  final String? leaveNowFrom;
  final Duration leavingDelay;
  final bool Function()? shouldContinue;
  final void Function(MoveProgress progress)? onProgress;

  /// Bytes as they go through a copy, negative for a copy that was undone, so
  /// a caller can tell a slow copy from a stuck one. Read-backs go through
  /// [ledger], which reports its own.
  final void Function(int bytes)? onBytes;
  final int concurrency;

  /// Room kept free on a store that reports its space.
  final int margin;
  final Duration leaseTtl;
  final Duration leaseHeartbeat;
  final Duration maxRunTime;
  final int Function() _nowMs;

  static const _maxFailuresInARow = 5;

  bool get _go => shouldContinue?.call() ?? true;

  Future<MoveReport> run() async {
    if (!await _takeLease()) {
      return const MoveReport(outcome: MoveOutcome.busy);
    }
    final heartbeat = Timer.periodic(leaseHeartbeat, (_) {
      unawaited(_writeLease().then((_) {}, onError: (Object _) {}));
    });
    try {
      return await _run();
    } finally {
      heartbeat.cancel();
      await _releaseLease();
    }
  }

  // ---------------------------------------------------------------- lease

  Uint8List _leaseBytes() => Uint8List.fromList(
    utf8.encode(
      jsonEncode({
        'v': 1,
        'holder': holder,
        'expiresMs': _serverNow() + leaseTtl.inMilliseconds,
      }),
    ),
  );

  int _serverNow() {
    final store = leaseStore;
    final offset = store is ServerClock
        ? (store as ServerClock).serverTimeOffsetMs ?? 0
        : 0;
    return _nowMs() + offset;
  }

  Future<void> _writeLease() => leaseStore.put(kMoveLeaseKey, _leaseBytes());

  /// Not atomic, and it need not be: two devices moving at once copy the same
  /// bytes twice, and each delete still waits for its own checked copy.
  Future<bool> _takeLease() async {
    try {
      final held = await leaseStore.get(kMoveLeaseKey);
      final json = jsonDecode(utf8.decode(held));
      if (json is Map &&
          json['holder'] != holder &&
          json['expiresMs'] is int &&
          (json['expiresMs'] as int) > _serverNow()) {
        return false;
      }
    } on ObjectNotFound {
      // Nobody holds it.
    } on FormatException {
      // Whatever this is, it is no lease.
    }
    await _writeLease();
    return true;
  }

  Future<void> _releaseLease() async {
    try {
      await leaseStore.delete(kMoveLeaseKey);
    } on StoreException {
      // It runs out by itself.
    }
  }

  // ------------------------------------------------------------------ run

  Future<MoveReport> _run() async {
    final byId = {for (final s in stores) s.id: s};
    final order = {for (var i = 0; i < stores.length; i++) stores[i].id: i};
    final all = await ledger.pending();
    final from = leaveNowFrom;
    final startedAt = _serverNow();
    final items = [
      for (final item in all)
        if (from == null
            ? !item.settled && !item.waitingAt(startedAt, leavingDelay)
            : !item.deleted &&
                  item.held.contains(from) &&
                  !item.wanted.contains(from) &&
                  item.held.containsAll(item.wanted))
          item,
    ];

    final unreachable = <String>{};
    final refused = <String>{};
    String? lastError;
    void note(Object e) => lastError = e is StoreException
        ? '${e.runtimeType}${e.statusCode == null ? '' : ' (${e.statusCode})'}'
        : '${e.runtimeType}';
    void lost(String id, StoreException e) {
      unreachable.add(id);
      if (e is StoreAuthFailure) refused.add(id);
      note(e);
    }

    // What each store is to take, and what it has room for.
    final needed = <String, int>{};
    for (final item in items) {
      if (item.deleted) continue;
      for (final t in item.wanted.difference(item.held)) {
        if (byId.containsKey(t)) needed[t] = (needed[t] ?? 0) + item.bytes;
      }
    }
    final budget = <String, int?>{};
    for (final t in needed.keys) {
      try {
        final free = (await spaceOf(byId[t]!.store))?.freeBytes;
        budget[t] = free == null ? null : max(0, free - margin);
      } on StoreException catch (e) {
        lost(t, e);
      }
    }

    final shortfall = <String, (int, int)>{};
    void short(String t, int bytes) {
      final (b, n) = shortfall[t] ?? (0, 0);
      shortfall[t] = (b + bytes, n + 1);
    }

    var copied = 0;
    var adopted = 0;
    var deleted = 0;
    var started = 0;
    var mismatched = 0;
    final tooLarge = <String, int>{};
    var failuresInARow = 0;
    var stopped = false;
    var left = 0;
    var leftBytes = 0;
    var doneFiles = 0;
    var doneBytes = 0;
    final totalBytes = items.fold<int>(0, (a, i) => a + i.bytes);
    final deadline = _nowMs() + maxRunTime.inMilliseconds;

    void report() => onProgress?.call(
      MoveProgress(
        totalFiles: items.length,
        totalBytes: totalBytes,
        doneFiles: doneFiles,
        doneBytes: doneBytes,
      ),
    );

    bool going() => !stopped && _go && _nowMs() < deadline;

    List<MoveStore> ordered(Iterable<String> ids) =>
        [for (final id in ids) ?byId[id]]
          ..sort((a, b) => order[a.id]!.compareTo(order[b.id]!));

    final ranFull = <String>{};
    void release(String t, int bytes) {
      final cap = budget[t];
      if (cap != null && !ranFull.contains(t)) budget[t] = cap + bytes;
    }

    /// Copies [item] to [target] from the first store that can give it, with
    /// room for it already set aside in [budget].
    Future<_Placed> copyTo(MoveItem item, MoveStore target) async {
      final key = originalKeyOf(item.fileId);
      try {
        final there = await target.store.head(key);
        // An object where the library recorded the file as lost is replaced,
        // never taken for it: the size alone would bring a damaged copy back.
        if (there != null &&
            there.size == item.bytes &&
            !item.gone.contains(target.id)) {
          // Where another copy is to leave for this one, the size alone does
          // not make it the file: a store being removed comes off the list on
          // these records. It is read back first, and written again when it
          // is not what the record says.
          var taken = true;
          final leaves = item.held.difference(item.wanted).isNotEmpty;
          if (leaves) {
            try {
              taken = await ledger.verify(item.fileId, target.store);
            } on StoreAuthFailure {
              rethrow;
            } on StoreException catch (e) {
              note(e);
              release(target.id, item.bytes);
              return _Placed.none;
            }
          }
          if (taken) {
            release(target.id, item.bytes);
            await ledger.recordStored(item.fileId, target.id, true);
            adopted++;
            return leaves ? _Placed.checked : _Placed.adopted;
          }
        }
        final sources = [
          ...ordered(item.held),
          ...ordered(byId.keys.where((id) => !item.held.contains(id))),
        ].where((s) => s.id != target.id && !unreachable.contains(s.id));
        var bad = false;
        for (final source in sources) {
          try {
            await copyObjectAcross(
              source: _SourceReads(source.store),
              target: target.store,
              key: key,
              size: item.bytes,
              go: going,
              onBytes: onBytes,
            );
          } on _FromSource catch (e) {
            // Gone or unreadable there: the next store may have it.
            if (e.error is StoreAuthFailure) refused.add(source.id);
            if (e.error is! ObjectNotFound) note(e.error);
            continue;
          }
          bool ok;
          try {
            ok = await ledger.verify(item.fileId, target.store);
          } on StoreException catch (e) {
            note(e);
            ok = false;
          }
          if (!ok) {
            // The copy, or the one it came from, is not what the record says.
            // It goes, and the next store that has the file is tried.
            bad = true;
            try {
              await target.store.delete(key);
            } on StoreException {
              // A copy no record points at; the next run writes it again.
            }
            continue;
          }
          await ledger.recordStored(item.fileId, target.id, true);
          copied++;
          return _Placed.checked;
        }
        release(target.id, item.bytes);
        if (bad) mismatched++;
        return _Placed.none;
      } on StoreFull {
        ranFull.add(target.id);
        budget[target.id] = 0;
        short(target.id, item.bytes);
        return _Placed.none;
      } on Object {
        release(target.id, item.bytes);
        rethrow;
      }
    }

    Future<void> place(MoveItem item) async {
      final key = originalKeyOf(item.fileId);
      if (item.deleted) {
        for (final s in ordered(item.held)) {
          if (unreachable.contains(s.id)) continue;
          try {
            await s.store.delete(key);
          } on StoreAuthFailure catch (e) {
            lost(s.id, e);
            continue;
          }
          await ledger.recordStored(item.fileId, s.id, false);
          deleted++;
        }
        return;
      }
      final present = {
        for (final id in item.held)
          if (byId.containsKey(id)) id,
      };
      final checked = <String>{};
      var complete = true;
      for (final target in ordered(item.wanted.difference(item.held))) {
        if (!going()) {
          complete = false;
          break;
        }
        if (unreachable.contains(target.id)) {
          complete = false;
          continue;
        }
        final limit = target.maxFileBytes;
        if (limit != null && item.bytes > limit) {
          tooLarge[target.id] = (tooLarge[target.id] ?? 0) + 1;
          complete = false;
          continue;
        }
        // Set aside before the first await, so two workers cannot both count
        // on the same free bytes.
        final cap = budget[target.id];
        if (cap != null) {
          if (cap < item.bytes) {
            short(target.id, item.bytes);
            complete = false;
            continue;
          }
          budget[target.id] = cap - item.bytes;
        }
        try {
          switch (await copyTo(item, target)) {
            case _Placed.checked:
              present.add(target.id);
              checked.add(target.id);
            case _Placed.adopted:
              present.add(target.id);
            case _Placed.none:
              complete = false;
          }
        } on CopyStopped {
          complete = false;
          break;
        } on StoreAuthFailure catch (e) {
          lost(target.id, e);
          complete = false;
        }
      }
      final doomed = present.difference(item.wanted);
      if (!complete || doomed.isEmpty || !present.containsAll(item.wanted)) {
        return;
      }
      // A copy that should leave begins its wait, or goes once the wait is
      // over; one still waiting costs this run nothing, not even a read-back.
      final now = _serverNow();
      final begin = <MoveStore>[];
      final due = <MoveStore>[];
      for (final s in ordered(doomed)) {
        final since = item.leavingSince[s.id];
        if (s.id == from ||
            (since != null && now >= since + leavingDelay.inMilliseconds)) {
          due.add(s);
        } else if (since == null) {
          begin.add(s);
        }
      }
      if (begin.isEmpty && due.isEmpty) return;
      final damaged = <MoveStore>[];
      if (checked.isEmpty) {
        for (final keep in ordered(item.wanted)) {
          try {
            if (await ledger.verify(item.fileId, keep.store)) {
              checked.add(keep.id);
              break;
            }
            damaged.add(keep);
          } on StoreException catch (e) {
            if (e is StoreAuthFailure) refused.add(keep.id);
            note(e);
          }
        }
      }
      if (checked.isEmpty) {
        mismatched++;
        // A damaged copy where the file should be is replaced by the next run,
        // but only once a copy elsewhere read back here: a check that fails
        // for every copy says more about the check than about the copies.
        var goodElsewhere = false;
        for (final other in ordered(doomed)) {
          try {
            if (await ledger.verify(item.fileId, other.store)) {
              goodElsewhere = true;
              break;
            }
          } on StoreException catch (e) {
            note(e);
          }
        }
        if (!goodElsewhere) return;
        for (final d in damaged) {
          await d.store.delete(key);
          await ledger.recordStored(item.fileId, d.id, false);
        }
        return;
      }
      if (damaged.isNotEmpty) {
        // These copies where the file should be failed their read-back while
        // another one passed, so the check works and they do not. One that
        // fails a second read is replaced by the next run, and nothing leaves
        // before then: what stays has to be every copy the rules want.
        mismatched++;
        for (final d in damaged) {
          try {
            if (await ledger.verify(item.fileId, d.store)) continue;
          } on StoreException catch (e) {
            note(e);
            continue;
          }
          await d.store.delete(key);
          await ledger.recordStored(item.fileId, d.id, false);
        }
        return;
      }
      for (final s in begin) {
        await ledger.recordLeaving(item.fileId, s.id, now);
        started++;
      }
      for (final s in due) {
        if (!going()) return;
        if (unreachable.contains(s.id)) continue;
        // Never the last copy: what stays holds a copy read back just now.
        if (present.difference({s.id}).intersection(checked).isEmpty) return;
        try {
          await s.store.delete(key);
        } on StoreAuthFailure catch (e) {
          lost(s.id, e);
          continue;
        }
        present.remove(s.id);
        await ledger.recordStored(item.fileId, s.id, false);
        deleted++;
      }
    }

    var next = 0;
    Future<void> worker() async {
      while (going() && next < items.length) {
        final item = items[next++];
        try {
          await place(item);
          failuresInARow = 0;
        } on StoreException catch (e) {
          note(e);
          if (++failuresInARow >= _maxFailuresInARow) stopped = true;
        }
        doneFiles++;
        doneBytes += item.bytes;
        report();
      }
    }

    report();
    await Future.wait([for (var i = 0; i < concurrency; i++) worker()]);

    final after = await ledger.pending();
    final endedAt = _serverNow();
    for (final item in after) {
      if (item.settled || item.waitingAt(endedAt, leavingDelay)) continue;
      left++;
      leftBytes += item.bytes;
    }
    final full = <String, StoreShortfall>{};
    for (final e in shortfall.entries) {
      int? free;
      try {
        free = (await spaceOf(byId[e.key]!.store))?.freeBytes;
      } on StoreException {
        free = null;
      }
      full[e.key] = StoreShortfall(
        freeBytes: free,
        neededBytes: e.value.$1,
        files: e.value.$2,
      );
    }
    final ranOut = next < items.length || !_go || _nowMs() >= deadline;
    return MoveReport(
      outcome: stopped
          ? MoveOutcome.failed
          : ranOut
          ? MoveOutcome.partial
          : MoveOutcome.complete,
      copied: copied,
      adopted: adopted,
      deleted: deleted,
      leavingStarted: started,
      left: left,
      leftBytes: leftBytes,
      full: full,
      unreachable: unreachable,
      refused: refused,
      mismatched: mismatched,
      tooLarge: tooLarge,
      lastError: lastError,
    );
  }
}
