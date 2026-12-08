import 'dart:convert';
import 'dart:typed_data';

import 'package:core_storage/core_storage.dart';
import 'package:core_sync/core_sync.dart';
import 'package:core_sync/testing.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  const nodeD = 'dddddddd-0000-4000-8000-000000000004';
  const nodeF = 'ffffffff-0000-4000-8000-000000000005';

  Future<void> createAlbum(Device d, String id) => d.writer.createCollection(
    collectionId: id,
    kind: 'album',
    collectionKeyByMasterKey: wrap(id),
    nameSealed: sealText(id),
  );

  Future<void> putJson(
    MemoryObjectStore store,
    String key,
    Map<String, dynamic> doc,
  ) => store.put(key, Uint8List.fromList(utf8.encode(jsonEncode(doc))));

  group('writer id in snapshot keys', () {
    test('a bootstrap takes the most complete cursor map at the newest HLC, '
        'wherever its key sorts', () async {
      final store = MemoryObjectStore();
      final now = steppingClock();
      final a = Device(nodeA, store, nowMs: now);
      // B's clock is far behind, so its op changes nothing about the newest
      // HLC: a device that has it and one that lacks it write at the same HLC.
      final late = Device(nodeB, store, nowMs: steppingClock(1600000000000));
      final partial = Device(nodeC, store, nowMs: now);
      final complete = Device(nodeF, store, nowMs: now);
      final reader = Device(nodeD, store, nowMs: now);
      addTearDown(() async {
        for (final d in [a, late, partial, complete, reader]) {
          await d.close();
        }
      });

      await createAlbum(a, 'from-a');
      await a.engine.push();
      await createAlbum(late, 'from-b');

      expect((await partial.engine.pull()).errors, isEmpty);
      final partialKey = await partial.engine.writeSnapshot();

      await late.engine.push();
      expect((await complete.engine.pull()).errors, isEmpty);
      final completeKey = await complete.engine.writeSnapshot();

      expect(completeKey, isNot(partialKey));
      expect(
        SnapshotRef.parse(completeKey!)!.hlc,
        SnapshotRef.parse(partialKey!)!.hlc,
      );
      expect(partialKey.compareTo(completeKey), lessThan(0));

      final report = await reader.engine.pull();
      expect(report.errors, isEmpty);
      expect(await reader.db.kvGet(KvKeys.lastSnapshotKey), completeKey);
      expect(await canonicalDump(reader.db), await canonicalDump(complete.db));
    });

    test('old keys without a writer stay readable, take part in the janitor '
        'and get pruned like any other', () async {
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

      await createAlbum(a, 'one');
      await a.engine.push();
      expect((await b.engine.pull()).errors, isEmpty);
      final doc = await b.engine.buildSnapshot();
      final oldKey = 'snapshots/${doc['newestHlc']}';
      await putJson(store, oldKey, doc);

      expect((await c.engine.pull()).errors, isEmpty);
      expect(await c.db.kvGet(KvKeys.lastSnapshotKey), oldKey);
      expect((await c.db.collectionById('one'))!.name, 'one');

      await createAlbum(a, 'two');
      await a.engine.push();
      expect((await b.engine.pull()).errors, isEmpty);
      expect(await b.engine.writeSnapshot(), isNotNull);

      final janitor = Janitor(
        db: b.db,
        store: store,
        crypto: const PlainSyncCrypto(),
        minAgeMs: 0,
      );
      final run = await janitor.collect(force: true);
      expect(run.outcome, JanitorOutcome.collected);
      expect(run.deleted, 1);
      expect(store.objects.containsKey(OpBatch.keyFor(nodeA, 1)), isFalse);
      expect(store.objects.containsKey(OpBatch.keyFor(nodeA, 2)), isTrue);

      await createAlbum(a, 'three');
      await a.engine.push();
      expect((await b.engine.pull()).errors, isEmpty);
      expect(await b.engine.writeSnapshot(), isNotNull);
      expect(store.objects.containsKey(oldKey), isFalse);
    });

    test('the janitor stays below the lowest cursor among the writers at an '
        'HLC', () async {
      final store = MemoryObjectStore();
      final b = Device(nodeB, store, nowMs: steppingClock());
      addTearDown(b.close);
      for (final device in [nodeA, nodeC]) {
        for (var seq = 1; seq <= 3; seq++) {
          await store.put(OpBatch.keyFor(device, seq), Uint8List(1));
        }
        await b.db.advanceCursor(device, OpBatch.keyFor(device, 3));
      }
      Map<String, dynamic> doc(int a, int c) => {
        'v': 1,
        'cursors': {
          nodeA: OpBatch.keyFor(nodeA, a),
          nodeC: OpBatch.keyFor(nodeC, c),
        },
      };
      final older = hlc(1000, 0, nodeA).pack();
      final newer = hlc(2000, 0, nodeA).pack();
      await putJson(store, 'snapshots/$older', doc(2, 2));
      await putJson(store, 'snapshots/$newer~one', doc(3, 3));
      await putJson(store, 'snapshots/$newer~two', doc(3, 1));

      final run = await Janitor(
        db: b.db,
        store: store,
        crypto: const PlainSyncCrypto(),
        minAgeMs: 0,
      ).collect(force: true);
      expect(run.outcome, JanitorOutcome.collected);
      expect(store.objects.containsKey(OpBatch.keyFor(nodeA, 2)), isFalse);
      expect(store.objects.containsKey(OpBatch.keyFor(nodeA, 3)), isTrue);
      // `two` covers C only up to 1, so nothing of C may go while a reader
      // can still pick it.
      expect(store.objects.containsKey(OpBatch.keyFor(nodeC, 1)), isTrue);
    });
  });

  group('chunked snapshots', () {
    const col = 'col-1';

    Future<void> fill(Device a, int files) async {
      await createAlbum(a, col);
      for (var i = 0; i < files; i++) {
        await a.writer.addFile(
          fileId: 'file-$i',
          collectionId: col,
          fileKeyByCollectionKey: wrap('file-$i'),
          metaSealed: sealMeta(fileName: 'IMG_$i.jpg', contentHash: 'h$i'),
          originalBytes: 1000,
          thumbSBytes: 10,
          thumbLBytes: 100,
        );
      }
      await a.engine.push();
    }

    Iterable<String> objects(MemoryObjectStore store) =>
        store.objects.keys.where((k) => k.startsWith('snapshots/'));

    test('rows travel in bounded chunks behind a manifest and arrive whole, '
        'with the cursors of the manifest', () async {
      final store = MemoryObjectStore();
      final now = steppingClock();
      final a = Device(nodeA, store, nowMs: now, snapshotChunkRows: 4);
      final b = Device(nodeB, store, nowMs: now);
      addTearDown(() async {
        await a.close();
        await b.close();
      });
      await fill(a, 7);
      await a.writer.setFavorite('file-3', true);
      await a.writer.setLibrarySetting(
        LibrarySettings.trashRetentionDays,
        '90',
      );
      await a.engine.push();
      expect((await a.engine.pull()).errors, isEmpty);
      final key = (await a.engine.writeSnapshot())!;

      final manifest = jsonDecode(utf8.decode(store.objects[key]!)) as Map;
      expect(manifest['v'], SyncEngine.snapshotVersion);
      expect(manifest.containsKey('files'), isFalse);
      // 1 collection + 7 memberships + 7 files + 1 setting = 16 rows.
      expect(manifest['chunks'], 4);
      expect(objects(store), hasLength(5));

      final report = await b.engine.pull();
      expect(report.errors, isEmpty);
      expect(report.opsApplied, 0);
      expect(await b.db.kvGet(KvKeys.lastSnapshotKey), key);
      expect(await b.db.kvGet(KvKeys.snapshotLoadKey), isNull);
      expect(await canonicalDump(b.db), await canonicalDump(a.db));
      expect(await b.db.cursorFor(nodeA), await a.db.cursorFor(nodeA));
    });

    test('a load cut off part way holds back the logs and continues at the '
        'chunk it stopped on', () async {
      var failNext = false;
      final fetched = <String>[];
      final store = MemoryObjectStore(
        onRequest: (op, key) {
          if (op != 'get' || !key.startsWith('snapshots/')) return;
          fetched.add(key);
          if (failNext && key.endsWith('/1')) {
            failNext = false;
            throw StoreUnavailable('down');
          }
        },
      );
      final now = steppingClock();
      final a = Device(nodeA, store, nowMs: now, snapshotChunkRows: 4);
      final b = Device(nodeB, store, nowMs: now);
      addTearDown(() async {
        await a.close();
        await b.close();
      });
      await fill(a, 7);
      expect((await a.engine.pull()).errors, isEmpty);
      await a.engine.writeSnapshot();
      await a.writer.setFavorite('file-5', true);
      await a.engine.push();

      failNext = true;
      final first = await b.engine.pull();
      expect(first.errors, isNotEmpty);
      expect(await b.db.kvGet(KvKeys.snapshotLoadKey), isNotNull);
      expect(await b.db.allCursors(), isEmpty);

      fetched.clear();
      final second = await b.engine.pull();
      expect(second.errors, isEmpty);
      expect(fetched.any((k) => k.endsWith('/0')), isFalse);
      expect(fetched.any((k) => k.endsWith('/1')), isTrue);
      expect(await b.db.kvGet(KvKeys.snapshotLoadKey), isNull);
      expect((await b.db.fileById('file-5'))!.favorite, isTrue);
      expect(await canonicalDump(b.db), await canonicalDump(a.db));
    });

    test('a local edit of a row still on its way survives the load', () async {
      late Device b;
      var armed = false;
      final store = MemoryObjectStore(
        onRequest: (op, key) async {
          if (armed && op == 'get' && key.endsWith('/1')) {
            armed = false;
            await b.writer.setFavorite('file-6', true);
          }
        },
      );
      final now = steppingClock();
      final a = Device(nodeA, store, nowMs: now, snapshotChunkRows: 4);
      b = Device(nodeB, store, nowMs: now);
      addTearDown(() async {
        await a.close();
        await b.close();
      });
      await fill(a, 7);
      expect((await a.engine.pull()).errors, isEmpty);
      await a.engine.writeSnapshot();

      armed = true;
      expect((await b.engine.pull()).errors, isEmpty);
      final row = (await b.db.fileById('file-6'))!;
      expect(row.createdHlc, isNotEmpty);
      expect(row.favorite, isTrue);
    });

    test('a snapshot that lost a chunk is passed over for the one before it, '
        'also by a load already under way', () async {
      final store = MemoryObjectStore();
      final now = steppingClock();
      final a = Device(nodeA, store, nowMs: now, snapshotChunkRows: 4);
      final b = Device(nodeB, store, nowMs: now);
      final c = Device(nodeC, store, nowMs: now);
      addTearDown(() async {
        await a.close();
        await b.close();
        await c.close();
      });
      await fill(a, 7);
      expect((await a.engine.pull()).errors, isEmpty);
      final olderKey = (await a.engine.writeSnapshot())!;
      await createAlbum(a, 'later');
      await a.engine.push();
      expect((await a.engine.pull()).errors, isEmpty);
      final newerKey = (await a.engine.writeSnapshot())!;
      final newer = SnapshotRef.parse(newerKey)!;
      final lost = store.objects[newer.chunkKey(2)]!;
      await store.delete(newer.chunkKey(2));

      expect((await b.engine.pull()).errors, isEmpty);
      expect(await b.db.kvGet(KvKeys.lastSnapshotKey), olderKey);
      expect(await canonicalDump(b.db), await canonicalDump(a.db));

      // C got through chunk 0 of the newer one when the rest went away.
      await store.put(newer.chunkKey(2), lost);
      await c.db.kvSet(KvKeys.snapshotLoadKey, newerKey);
      await c.db.kvSet(KvKeys.snapshotLoadNext, '1');
      await c.db
          .into(c.db.collections)
          .insert(
            CollectionsCompanion.insert(
              id: 'only-in-the-partial-load',
              createdHlc: const Value('x'),
            ),
          );
      await store.delete(newer.chunkKey(2));
      expect((await c.engine.pull()).errors, isEmpty);
      expect(await c.db.kvGet(KvKeys.snapshotLoadKey), isNull);
      expect(await c.db.collectionById('only-in-the-partial-load'), isNull);
      expect(await canonicalDump(c.db), await canonicalDump(a.db));
    });

    test('a damaged chunk ends the load and the logs carry the device '
        'instead', () async {
      final store = MemoryObjectStore();
      final now = steppingClock();
      final a = Device(nodeA, store, nowMs: now, snapshotChunkRows: 4);
      final b = Device(nodeB, store, nowMs: now);
      addTearDown(() async {
        await a.close();
        await b.close();
      });
      await fill(a, 7);
      expect((await a.engine.pull()).errors, isEmpty);
      final key = (await a.engine.writeSnapshot())!;
      await store.put(
        SnapshotRef.parse(key)!.chunkKey(1),
        Uint8List.fromList([1, 2, 3]),
      );

      final report = await b.engine.pull();
      expect(report.errors, contains('snapshot bootstrap: malformed snapshot'));
      expect(await b.db.kvGet(KvKeys.snapshotLoadKey), isNull);
      expect(await b.db.watchTimeline().first, hasLength(7));
      expect((await b.engine.pull()).errors, isEmpty);
    });

    test('pruning takes chunks along and leftovers of a dead upload once they '
        'are older than what is kept', () async {
      final store = MemoryObjectStore();
      final now = steppingClock();
      final a = Device(nodeA, store, nowMs: now, snapshotChunkRows: 4);
      addTearDown(a.close);
      await fill(a, 7);
      expect((await a.engine.pull()).errors, isEmpty);
      final first = (await a.engine.writeSnapshot())!;
      final dead = 'snapshots/${hlc(1500000000000, 0, nodeB).pack()}~$nodeB/0';
      await store.put(dead, Uint8List(1));
      for (final name in ['two', 'three']) {
        await createAlbum(a, name);
        await a.engine.push();
        expect((await a.engine.pull()).errors, isEmpty);
        await a.engine.writeSnapshot();
      }
      final firstRef = SnapshotRef.parse(first)!;
      expect(store.objects.containsKey(first), isFalse);
      expect(store.objects.containsKey(firstRef.chunkKey(0)), isFalse);
      expect(store.objects.containsKey(dead), isFalse);
      expect(
        objects(store).where((k) => k.endsWith('/manifest')),
        hasLength(2),
      );
    });
  });
}
