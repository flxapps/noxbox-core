import 'package:core_storage/core_storage.dart';
import 'package:core_sync/core_sync.dart';
import 'package:core_sync/testing.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  const col = 'col-1';
  const day = 24 * 60 * 60 * 1000;

  Iterable<String> opKeys(MemoryObjectStore store, String device) =>
      store.objects.keys.where((k) => k.startsWith('ops/$device/'));

  Iterable<String> snapshotKeys(MemoryObjectStore store) => store.objects.keys
      .where((k) => k.startsWith('snapshots/') && k.endsWith('/manifest'));

  Janitor janitorFor(Device d, int Function() now, {int minAgeMs = 0}) =>
      Janitor(
        db: d.db,
        store: d.store,
        crypto: const PlainSyncCrypto(),
        nowMs: now,
        minAgeMs: minAgeMs,
      );

  Future<void> addAndPush(Device a, int i) async {
    await a.writer.addFile(
      fileId: 'file-$i',
      collectionId: col,
      fileKeyByCollectionKey: wrap('file-$i'),
      metaSealed: sealMeta(fileName: 'IMG_$i.jpg', contentHash: 'h$i'),
      originalBytes: 1000,
      thumbSBytes: 10,
      thumbLBytes: 100,
    );
    expect((await a.engine.push()).batchesPushed, 1);
  }

  /// A writes ops/A/1..3, B pulls and writes the first snapshot; A writes
  /// ops/A/4..5, B pulls and writes the second.
  Future<void> firstSnapshot(Device a, Device b) async {
    await a.writer.createCollection(
      collectionId: col,
      kind: 'album',
      collectionKeyByMasterKey: wrap(col),
      nameSealed: sealText('Holiday'),
    );
    await a.engine.push();
    await addAndPush(a, 1);
    await addAndPush(a, 2);
    expect((await b.engine.pull()).errors, isEmpty);
    expect(await b.engine.writeSnapshot(), isNotNull);
  }

  Future<void> secondSnapshot(Device a, Device b) async {
    await addAndPush(a, 3);
    await addAndPush(a, 4);
    expect((await b.engine.pull()).errors, isEmpty);
    expect(await b.engine.writeSnapshot(), isNotNull);
  }

  test('nothing is deleted while only one snapshot exists', () async {
    final store = MemoryObjectStore();
    final now = steppingClock();
    final a = Device(nodeA, store, nowMs: now);
    final b = Device(nodeB, store, nowMs: now);
    addTearDown(() async {
      await a.close();
      await b.close();
    });
    await firstSnapshot(a, b);
    expect(snapshotKeys(store), hasLength(1));

    final report = await janitorFor(b, now).collect(force: true);
    expect(report.outcome, JanitorOutcome.tooFewSnapshots);
    expect(report.deleted, 0);
    expect(opKeys(store, nodeA), hasLength(3));
  });

  test('with two snapshots only ops covered by the older one go', () async {
    final store = MemoryObjectStore();
    final now = steppingClock();
    final a = Device(nodeA, store, nowMs: now);
    final b = Device(nodeB, store, nowMs: now);
    addTearDown(() async {
      await a.close();
      await b.close();
    });
    await firstSnapshot(a, b);
    await secondSnapshot(a, b);
    expect(snapshotKeys(store), hasLength(2));
    expect(opKeys(store, nodeA), hasLength(5));

    // The in-memory store stamps objects with the real clock, so under the
    // default age floor nothing is old enough yet.
    var report = await janitorFor(
      b,
      now,
      minAgeMs: 30 * day,
    ).collect(force: true);
    expect(report.outcome, JanitorOutcome.collected);
    expect(report.deleted, 0);
    expect(opKeys(store, nodeA), hasLength(5));

    report = await janitorFor(b, now).collect(force: true);
    expect(report.outcome, JanitorOutcome.collected);
    expect(report.deleted, 3);
    expect(opKeys(store, nodeA).toList(), [
      OpBatch.keyFor(nodeA, 4),
      OpBatch.keyFor(nodeA, 5),
    ]);

    // Neither device sees a gap afterwards: their cursors sit past the
    // deleted range.
    expect((await a.engine.pull()).errors, isEmpty);
    expect((await b.engine.pull()).errors, isEmpty);
  });

  test('pull runs the janitor after the snapshot step', () async {
    final store = MemoryObjectStore();
    var t = 1700000000000;
    int now() => t++;
    final a = Device(nodeA, store, nowMs: now);
    final b = Device(nodeB, store, nowMs: now);
    addTearDown(() async {
      await a.close();
      await b.close();
    });
    await firstSnapshot(a, b);
    await secondSnapshot(a, b);
    final engine = SyncEngine(
      db: b.db,
      store: store,
      crypto: const PlainSyncCrypto(),
      deviceId: nodeB,
      clock: b.clock,
      nowMs: now,
      replicator: b.replicator,
      janitor: janitorFor(b, now),
    );
    // B's own pulls above already made today's attempt.
    t += day;
    final report = await engine.pull();
    expect(report.errors, isEmpty);
    expect(report.opsCollected, 3);
    expect(opKeys(store, nodeA), hasLength(2));
  });

  test('a device bootstrapping after collection converges', () async {
    final store = MemoryObjectStore();
    final now = steppingClock();
    final a = Device(nodeA, store, nowMs: now);
    final b = Device(nodeB, store, nowMs: now);
    final c = Device(nodeC, store, nowMs: now);
    addTearDown(() async {
      await a.close();
      await b.close();
      await c.close();
    });
    await firstSnapshot(a, b);
    await secondSnapshot(a, b);
    expect((await janitorFor(b, now).collect(force: true)).deleted, 3);

    var report = await c.engine.pull();
    expect(report.errors, isEmpty);
    expect(await c.db.cursorFor(nodeA), OpBatch.keyFor(nodeA, 5));
    expect(await canonicalDump(c.db), await canonicalDump(a.db));

    // Ops written after the snapshot still flow to C through the log.
    await addAndPush(a, 5);
    report = await c.engine.pull();
    expect(report.errors, isEmpty);
    expect(report.opsApplied, 1);
    expect(await canonicalDump(c.db), await canonicalDump(a.db));
  });

  test('one attempt per day', () async {
    final store = MemoryObjectStore();
    var now = 1700000000000;
    final a = Device(nodeA, store, nowMs: () => now++);
    final b = Device(nodeB, store, nowMs: () => now++);
    addTearDown(() async {
      await a.close();
      await b.close();
    });
    await firstSnapshot(a, b);
    await secondSnapshot(a, b);
    final janitor = janitorFor(b, () => now);

    // B's pull inside secondSnapshot already made today's attempt.
    expect((await janitor.collect()).outcome, JanitorOutcome.throttled);
    now += day;
    expect((await janitor.collect()).deleted, 3);
    await addAndPush(a, 5);
    await addAndPush(a, 6);
    expect((await b.engine.pull()).errors, isEmpty);
    expect(await b.engine.writeSnapshot(), isNotNull);
    // Snapshots are now seq 5 and seq 7; ops 4 and 5 became redundant.
    now += day ~/ 2;
    expect((await janitor.collect()).outcome, JanitorOutcome.throttled);
    expect(opKeys(store, nodeA), hasLength(4));

    now += day;
    final report = await janitor.collect();
    expect(report.outcome, JanitorOutcome.collected);
    expect(report.deleted, 2);
    expect(opKeys(store, nodeA).toList(), [
      OpBatch.keyFor(nodeA, 6),
      OpBatch.keyFor(nodeA, 7),
    ]);
  });

  test('a device behind the older snapshot refuses to collect', () async {
    final store = MemoryObjectStore();
    final now = steppingClock();
    final a = Device(nodeA, store, nowMs: now);
    final b = Device(nodeB, store, nowMs: now);
    final d = Device(nodeC, store, nowMs: now);
    addTearDown(() async {
      await a.close();
      await b.close();
      await d.close();
    });
    await firstSnapshot(a, b);
    await secondSnapshot(a, b);
    // D holds A's first batch only, so its cursor for A is at seq 1.
    await d.replicator.applyBatch(
      batch(nodeA, 1, [collectionCreated(hlc(1000, 0, nodeA), col, 'x')]),
    );
    expect(await d.db.cursorFor(nodeA), OpBatch.keyFor(nodeA, 1));

    final report = await janitorFor(d, now).collect(force: true);
    expect(report.outcome, JanitorOutcome.behindSnapshot);
    expect(report.deleted, 0);
    expect(opKeys(store, nodeA), hasLength(5));
  });
}
