import 'package:core_storage/core_storage.dart';
import 'package:core_sync/core_sync.dart';
import 'package:core_sync/testing.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  const col = 'col-1';
  const file = 'file-1';
  const hour = 60 * 60 * 1000;
  const day = 24 * hour;

  Future<void> remoteBurst(Device a, int seq, int n, {int wall = 2000}) =>
      a.replicator.applyBatch(
        batch(nodeB, seq, [
          for (var i = 0; i < n; i++)
            favorite(hlc(wall + i, 0, nodeB), file, i.isEven),
        ]),
      );

  Iterable<String> snapshotKeys(MemoryObjectStore store) => store.objects.keys
      .where((k) => k.startsWith('snapshots/') && k.endsWith('/manifest'));

  test('pushed local ops trigger a snapshot, so a new device skips the log', () async {
    final store = MemoryObjectStore();
    final a = Device(
      nodeA,
      store,
      nowMs: steppingClock(),
      snapshotThreshold: 2,
    );
    addTearDown(a.close);
    await a.writer.createCollection(
      collectionId: col,
      kind: 'album',
      collectionKeyByMasterKey: wrap(col),
      nameSealed: sealText('Holiday'),
    );
    for (var i = 0; i < 10; i++) {
      await a.writer.addFile(
        fileId: 'file-$i',
        collectionId: col,
        fileKeyByCollectionKey: wrap('file-$i'),
        metaSealed: sealMeta(fileName: '$i.jpg', contentHash: 'h$i'),
        originalBytes: 1,
        thumbSBytes: 1,
        thumbLBytes: 1,
      );
    }
    await a.engine.push();
    final report = await a.engine.pull();
    expect(report.snapshotWritten, isTrue);
    expect(snapshotKeys(store), hasLength(1));
    expect(await a.db.kvGetInt(KvKeys.ownOpsSinceSnapshot), 0);
  });

  test('a burst of remote ops triggers a snapshot, the minimum interval '
      'blocks the next one', () async {
    final store = MemoryObjectStore();
    var now = 1700000000000;
    final a = Device(
      nodeA,
      store,
      nowMs: () => now,
      snapshotThreshold: 3,
      snapshotMinIntervalMs: day,
    );
    addTearDown(a.close);
    final created = collectionCreated(hlc(1000, 0, nodeB), col, 'Holiday');
    final added = fileAdded(hlc(1001, 0, nodeB), file, col);
    await a.replicator.applyBatch(batch(nodeB, 1, [created, added]));
    await remoteBurst(a, 2, 4);
    expect(await a.engine.maybeSnapshot(), isTrue);
    expect(snapshotKeys(store), hasLength(1));

    await remoteBurst(a, 3, 4, wall: 3000);
    now += hour;
    expect(await a.engine.maybeSnapshot(), isFalse);
    now += day;
    expect(await a.engine.maybeSnapshot(), isTrue);
    expect(snapshotKeys(store), hasLength(2));
  });

  test('pruning keeps the two newest snapshots', () async {
    final store = MemoryObjectStore();
    final a = Device(nodeA, store, nowMs: steppingClock());
    addTearDown(a.close);
    final created = collectionCreated(hlc(1000, 0, nodeB), col, 'Holiday');
    final added = fileAdded(hlc(1001, 0, nodeB), file, col);
    await a.replicator.applyBatch(batch(nodeB, 1, [created, added]));
    final written = <String>[];
    for (var i = 0; i < 4; i++) {
      await remoteBurst(a, 2 + i, 1, wall: 5000 + i);
      written.add((await a.engine.writeSnapshot())!);
    }
    expect(snapshotKeys(store).toList(), written.sublist(2));
  });

  test(
    'a missing middle batch is reported and the later batch waits',
    () async {
      final store = MemoryObjectStore();
      final now = steppingClock();
      final a = Device(nodeA, store, nowMs: now);
      final b = Device(nodeB, store, nowMs: now);
      addTearDown(() async {
        await a.close();
        await b.close();
      });
      await a.writer.createCollection(
        collectionId: col,
        kind: 'album',
        collectionKeyByMasterKey: wrap(col),
        nameSealed: sealText('Holiday'),
      );
      await a.engine.push();
      await a.writer.renameCollection(col, sealText('Second'));
      await a.engine.push();
      await a.writer.renameCollection(col, sealText('Third'));
      await a.engine.push();
      final middle = OpBatch.keyFor(nodeA, 2);
      final hidden = store.objects[middle]!;
      await store.delete(middle);

      var report = await b.engine.pull();
      expect(report.errors, [SyncEngine.gapError]);
      expect(report.opsApplied, 1);
      expect(await b.db.cursorFor(nodeA), OpBatch.keyFor(nodeA, 1));
      expect((await b.db.collectionById(col))!.name, 'Holiday');

      report = await b.engine.pull();
      expect(report.errors, [SyncEngine.gapError]);
      expect(report.opsApplied, 0);

      await store.put(middle, hidden);
      report = await b.engine.pull();
      expect(report.errors, isEmpty);
      expect(report.opsApplied, 2);
      expect(await b.db.cursorFor(nodeA), OpBatch.keyFor(nodeA, 3));
      expect((await b.db.collectionById(col))!.name, 'Third');
    },
  );

  test('identity: first use writes, a match is a no-op, a mismatch throws, '
      'rebind replaces', () async {
    final db = LibraryDb.memory();
    addTearDown(db.close);
    expect(await LibraryIdentity.read(db), (libraryId: null, deviceId: null));
    await LibraryIdentity.ensure(db, libraryId: 'lib-1', deviceId: nodeA);
    expect(await db.kvGet(KvKeys.libraryId), 'lib-1');
    expect(await db.kvGet(KvKeys.deviceId), nodeA);
    await LibraryIdentity.ensure(db, libraryId: 'lib-1', deviceId: nodeA);
    await expectLater(
      LibraryIdentity.ensure(db, libraryId: 'lib-2', deviceId: nodeA),
      throwsA(isA<IdentityMismatch>()),
    );
    await expectLater(
      LibraryIdentity.ensure(db, libraryId: 'lib-1', deviceId: nodeB),
      throwsA(isA<IdentityMismatch>()),
    );
    expect(await db.kvGet(KvKeys.libraryId), 'lib-1');
    await LibraryIdentity.rebind(db, libraryId: 'lib-2', deviceId: nodeB);
    expect(await LibraryIdentity.read(db), (
      libraryId: 'lib-2',
      deviceId: nodeB,
    ));
  });

  test('engine with a libraryId refuses a database bound elsewhere', () async {
    final store = MemoryObjectStore();
    final db = LibraryDb.memory();
    addTearDown(db.close);
    await LibraryIdentity.ensure(db, libraryId: 'lib-1', deviceId: nodeA);
    final engine = SyncEngine(
      db: db,
      store: store,
      crypto: const PlainSyncCrypto(),
      deviceId: nodeB,
      libraryId: 'lib-1',
      clock: HlcClock(nodeB),
    );
    await expectLater(engine.pull(), throwsA(isA<IdentityMismatch>()));
    await expectLater(engine.push(), throwsA(isA<IdentityMismatch>()));
  });

  group('trash purge policy', () {
    const local = 1700000000000;
    final remote = hlc(local - 2 * hour, 0, nodeB).pack();

    test('single device purges on its own clock', () {
      final d = TrashPurgePolicy.decide(
        localNowMs: local,
        newestRemoteHlc: null,
        otherDevicesExist: false,
      );
      expect(d.allowed, isTrue);
      expect(d.cutoffMs, local - TrashPurgePolicy.defaultRetentionMs);
    });

    test('a far-ahead remote never moves the cutoff', () {
      // Twenty hours ahead is within the skew limit: the purge runs, on the
      // local clock alone.
      final near = hlc(local + 20 * hour, 0, nodeB).pack();
      final d = TrashPurgePolicy.decide(
        localNowMs: local,
        newestRemoteHlc: near,
        otherDevicesExist: true,
      );
      expect(d.cutoffMs, local - TrashPurgePolicy.defaultRetentionMs);
      // Three days ahead says one of the two clocks is wrong: no purge.
      final far = hlc(local + 3 * day, 0, nodeB).pack();
      final blocked = TrashPurgePolicy.decide(
        localNowMs: local,
        newestRemoteHlc: far,
        otherDevicesExist: true,
      );
      expect(blocked.allowed, isFalse);
      expect(blocked.skipReason, isNotNull);
    });

    test('a clock 31 days ahead of every other device purges nothing', () {
      final d = TrashPurgePolicy.decide(
        localNowMs: local + 31 * day,
        newestRemoteHlc: remote,
        otherDevicesExist: true,
      );
      expect(d.allowed, isFalse);
      expect(d.skipReason, isNotNull);
      final fine = TrashPurgePolicy.decide(
        localNowMs: local,
        newestRemoteHlc: remote,
        otherDevicesExist: true,
      );
      expect(fine.allowed, isTrue);
    });

    test('a retention of 14 days purges at 15 days and not at 13', () {
      final d = TrashPurgePolicy.decide(
        localNowMs: local,
        newestRemoteHlc: null,
        otherDevicesExist: false,
        retentionDays: 14,
      );
      final cutoff = d.cutoffMs!;
      expect(cutoff, local - 14 * day);
      // The purge takes rows with trashedMs below the cutoff.
      expect(local - 15 * day < cutoff, isTrue);
      expect(local - 13 * day < cutoff, isFalse);
      // The ms spelling of the same retention lands on the same cutoff.
      final ms = TrashPurgePolicy.decide(
        localNowMs: local,
        newestRemoteHlc: null,
        otherDevicesExist: false,
        retentionMs: 14 * day,
      );
      expect(ms.cutoffMs, cutoff);
    });

    test('other devices known but never heard from blocks the purge', () {
      final d = TrashPurgePolicy.decide(
        localNowMs: local,
        newestRemoteHlc: null,
        otherDevicesExist: true,
      );
      expect(d.allowed, isFalse);
    });

    test('server time overrides a wrong local clock', () {
      // Local clock 20 hours ahead, server says so: the cutoff follows the
      // server, and the other-device skew rule no longer applies.
      final stale = hlc(local - 10 * hour, 0, nodeB).pack();
      final d = TrashPurgePolicy.decide(
        localNowMs: local + 20 * hour,
        newestRemoteHlc: stale,
        otherDevicesExist: true,
        serverOffsetMs: -20 * hour,
      );
      expect(d.allowed, isTrue);
      expect(d.cutoffMs, local - TrashPurgePolicy.defaultRetentionMs);
      // Without the offset the same clock is 30 hours ahead of the only
      // other device and is rejected.
      final blind = TrashPurgePolicy.decide(
        localNowMs: local + 20 * hour,
        newestRemoteHlc: stale,
        otherDevicesExist: true,
      );
      expect(blind.allowed, isFalse);
    });

    test('a 25 hour offset from server time skips the purge', () {
      for (final offset in [25 * hour, -25 * hour]) {
        final d = TrashPurgePolicy.decide(
          localNowMs: local,
          newestRemoteHlc: null,
          otherDevicesExist: false,
          serverOffsetMs: offset,
        );
        expect(d.allowed, isFalse, reason: 'offset $offset');
        expect(d.skipReason, isNotNull);
      }
      final within = TrashPurgePolicy.decide(
        localNowMs: local,
        newestRemoteHlc: null,
        otherDevicesExist: false,
        serverOffsetMs: 23 * hour,
      );
      expect(within.allowed, isTrue);
    });
  });
}
