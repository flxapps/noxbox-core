import 'package:core_storage/core_storage.dart';
import 'package:core_sync/core_sync.dart';
import 'package:core_sync/testing.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  const col = 'col-1';

  Iterable<String> opKeys(MemoryObjectStore store, String device) =>
      store.objects.keys.where((k) => k.startsWith('ops/$device/'));

  Janitor janitorFor(Device d, int Function() now) => Janitor(
    db: d.db,
    store: d.store,
    crypto: const PlainSyncCrypto(),
    nowMs: now,
    minAgeMs: 0,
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

  Future<void> createAndPush(Device a) async {
    await a.writer.createCollection(
      collectionId: col,
      kind: 'album',
      collectionKeyByMasterKey: wrap(col),
      nameSealed: sealText('Holiday'),
    );
    await a.engine.push();
  }

  group('a collected gap', () {
    test(
      'a device offline past a janitor run rebuilds and converges',
      () async {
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

        // C last synced at ops/A/2 and made an edit of its own since.
        await createAndPush(a);
        await addAndPush(a, 1);
        expect((await c.engine.pull()).errors, isEmpty);
        expect(await c.db.cursorFor(nodeA), OpBatch.keyFor(nodeA, 2));
        await c.writer.setFavorite('file-1', true);

        // Two snapshots at ops/A/3 and ops/A/5, then the janitor removes 1..3.
        await addAndPush(a, 2);
        expect((await b.engine.pull()).errors, isEmpty);
        expect(await b.engine.writeSnapshot(), isNotNull);
        await addAndPush(a, 3);
        await addAndPush(a, 4);
        expect((await b.engine.pull()).errors, isEmpty);
        expect(await b.engine.writeSnapshot(), isNotNull);
        expect((await janitorFor(b, now).collect(force: true)).deleted, 3);
        expect(opKeys(store, nodeA), hasLength(2));

        final report = await c.engine.pull();
        expect(report.errors, isEmpty);
        expect(report.rebuilt, isTrue);
        expect(await c.db.cursorFor(nodeA), OpBatch.keyFor(nodeA, 5));
        // The unpushed favourite survived the wipe and reached the bucket.
        expect((await c.db.fileById('file-1'))!.favorite, isTrue);
        expect(opKeys(store, nodeC), hasLength(1));
        expect(await c.db.pendingOutboxCount(), 0);

        expect((await a.engine.pull()).errors, isEmpty);
        expect((await a.db.fileById('file-1'))!.favorite, isTrue);
        expect(await canonicalDump(c.db), await canonicalDump(a.db));

        // The next round is an ordinary one.
        final again = await c.engine.pull();
        expect(again.errors, isEmpty);
        expect(again.rebuilt, isFalse);
      },
    );

    test('a gap below the newest snapshot cursor still waits', () async {
      final store = MemoryObjectStore();
      final now = steppingClock();
      final a = Device(nodeA, store, nowMs: now);
      final b = Device(nodeB, store, nowMs: now);
      addTearDown(() async {
        await a.close();
        await b.close();
      });
      await createAndPush(a);
      await addAndPush(a, 1);
      expect((await b.engine.pull()).errors, isEmpty);
      expect(await b.engine.writeSnapshot(), isNotNull);
      await addAndPush(a, 2);
      await addAndPush(a, 3);
      // A listing that lags: seq 3 is missing while 4 is visible.
      await store.delete(OpBatch.keyFor(nodeA, 3));
      final report = await b.engine.pull();
      expect(report.errors, [SyncEngine.gapError]);
      expect(report.rebuilt, isFalse);
      expect(await b.db.cursorFor(nodeA), OpBatch.keyFor(nodeA, 2));
    });

    test('own-prefix seqs below lastOwnSeq are not gaps', () async {
      final store = MemoryObjectStore();
      final now = steppingClock();
      final a = Device(nodeA, store, nowMs: now);
      addTearDown(a.close);
      await createAndPush(a);
      await addAndPush(a, 1);
      await addAndPush(a, 2);
      expect(await a.db.kvGetInt(KvKeys.lastOwnSeq), 3);

      // The own cursor is lost and the head of the prefix is collected.
      await a.db.delete(a.db.syncCursors).go();
      await store.delete(OpBatch.keyFor(nodeA, 1));
      final report = await a.engine.pull();
      expect(report.errors, isEmpty);
      expect(report.rebuilt, isFalse);
      expect(await a.db.cursorFor(nodeA), OpBatch.keyFor(nodeA, 3));
      expect(await a.db.liveFileCount(), 2);
    });

    test('kv janitorEnabled turns the janitor off', () async {
      final store = MemoryObjectStore();
      final now = steppingClock();
      final a = Device(nodeA, store, nowMs: now);
      final b = Device(nodeB, store, nowMs: now);
      addTearDown(() async {
        await a.close();
        await b.close();
      });
      await createAndPush(a);
      await addAndPush(a, 1);
      expect((await b.engine.pull()).errors, isEmpty);
      expect(await b.engine.writeSnapshot(), isNotNull);
      await addAndPush(a, 2);
      expect((await b.engine.pull()).errors, isEmpty);
      expect(await b.engine.writeSnapshot(), isNotNull);

      await b.db.kvSet(KvKeys.janitorEnabled, '0');
      final lastRun = await b.db.kvGet(KvKeys.lastJanitorMs);
      final off = await janitorFor(b, now).collect(force: true);
      expect(off.outcome, JanitorOutcome.disabled);
      expect(opKeys(store, nodeA), hasLength(3));
      // A disabled run is no attempt.
      expect(await b.db.kvGet(KvKeys.lastJanitorMs), lastRun);

      await b.db.kvDelete(KvKeys.janitorEnabled);
      final on = await janitorFor(b, now).collect(force: true);
      expect(on.outcome, JanitorOutcome.collected);
      expect(on.deleted, 2);
      expect(await b.db.kvGet(KvKeys.lastJanitorMs), isNot(lastRun));
    });

    test('the default age floor is ninety days', () {
      expect(Janitor.defaultMinAgeMs, 90 * 24 * 60 * 60 * 1000);
      expect(
        Janitor(
          db: LibraryDb.memory(),
          store: MemoryObjectStore(),
          crypto: const PlainSyncCrypto(),
        ).minAgeMs,
        Janitor.defaultMinAgeMs,
      );
    });
  });

  group('an emptied own prefix', () {
    test(
      'a reinstall with a kept id continues above the snapshot cursor',
      () async {
        final store = MemoryObjectStore();
        final now = steppingClock();
        final a = Device(nodeA, store, nowMs: now);
        final b = Device(nodeB, store, nowMs: now);
        addTearDown(() async {
          await a.close();
          await b.close();
        });
        await createAndPush(a);
        await addAndPush(a, 1);
        await addAndPush(a, 2);
        expect((await b.engine.pull()).errors, isEmpty);
        expect(await b.engine.writeSnapshot(), isNotNull);
        // The janitor has taken the whole prefix.
        await store.deleteMany(opKeys(store, nodeA).toList());
        await a.close();

        final a2 = Device(nodeA, store, nowMs: now);
        addTearDown(a2.close);
        expect((await a2.engine.pull()).errors, isEmpty);
        expect(await a2.db.kvGetInt(KvKeys.lastOwnSeq), 3);

        await a2.writer.setFavorite('file-1', true);
        expect((await a2.engine.push()).batchesPushed, 1);
        expect(opKeys(store, nodeA).toList(), [OpBatch.keyFor(nodeA, 4)]);
        var report = await b.engine.pull();
        expect(report.errors, isEmpty);
        expect(report.opsApplied, 1);

        // Even with the counter gone, the own cursor keeps the push above it.
        await a2.db.kvDelete(KvKeys.lastOwnSeq);
        await a2.writer.setFavorite('file-2', true);
        expect((await a2.engine.push()).batchesPushed, 1);
        expect(opKeys(store, nodeA).toList(), [
          OpBatch.keyFor(nodeA, 4),
          OpBatch.keyFor(nodeA, 5),
        ]);
        report = await b.engine.pull();
        expect(report.errors, isEmpty);
        expect(report.opsApplied, 1);
        expect(await canonicalDump(b.db), await canonicalDump(a2.db));
      },
    );
  });

  group('a lightweight pull', () {
    test('skips the snapshot and janitor steps', () async {
      final store = MemoryObjectStore();
      final now = steppingClock();
      final a = Device(nodeA, store, nowMs: now);
      final b = Device(nodeB, store, nowMs: now, snapshotThreshold: 1);
      addTearDown(() async {
        await a.close();
        await b.close();
      });
      await createAndPush(a);
      await addAndPush(a, 1);
      b.engine.skipMaintenance = true;
      final light = await b.engine.pull();
      expect(light.errors, isEmpty);
      expect(light.opsApplied, 2);
      expect(light.snapshotWritten, isFalse);
      expect(
        store.objects.keys.where((k) => k.startsWith('snapshots/')),
        isEmpty,
      );

      b.engine.skipMaintenance = false;
      expect((await b.engine.pull()).snapshotWritten, isTrue);
    });
  });
}
