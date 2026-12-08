import 'dart:convert';
import 'dart:typed_data';

import 'package:core_storage/core_storage.dart';
import 'package:core_sync/core_sync.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  late MemoryObjectStore store;
  var failGets = false;
  var opGets = 0;

  setUp(() {
    failGets = false;
    opGets = 0;
    store = MemoryObjectStore(
      onRequest: (op, key) {
        if (op == 'get' && key.startsWith('ops/')) {
          opGets++;
          if (failGets && opGets > 1) throw StoreNetworkFailure('offline');
        }
      },
    );
  });

  Future<List<String>> timelineNames(LibraryDb db) async => [
    for (final f in await db.watchTimeline().first) f.fileName!,
  ];

  test(
    'two devices converge through one store, including a mid-pull failure',
    () async {
      final now = steppingClock();
      final a = Device(nodeA, store, nowMs: now);
      final b = Device(nodeB, store, nowMs: now);
      addTearDown(() async {
        await a.close();
        await b.close();
      });

      await a.engine.registerDevice('Pixel', 'android');
      await a.writer.createCollection(
        collectionId: 'col-1',
        kind: 'album',
        collectionKeyByMasterKey: wrap('col-1'),
        nameSealed: sealText('Holiday'),
      );
      for (var i = 1; i <= 3; i++) {
        await a.writer.addFile(
          fileId: 'file-$i',
          collectionId: 'col-1',
          fileKeyByCollectionKey: wrap('file-$i'),
          metaSealed: sealMeta(
            fileName: 'IMG_$i.jpg',
            captureMs: 1700000000000 + i,
            contentHash: 'h$i',
          ),
          originalBytes: 1000 * i,
          thumbSBytes: 10,
          thumbLBytes: 100,
        );
      }
      await a.writer.setFavorite('file-2', true);
      await a.writer.setLibrarySetting(
        LibrarySettings.trashRetentionDays,
        '14',
      );
      var pushed = await a.engine.push();
      expect(pushed.batchesPushed, 1);
      expect(pushed.errors, isEmpty);
      // A second batch so B's pull has something to fail between.
      await a.writer.setFavorite('file-3', true);
      pushed = await a.engine.push();
      expect(pushed.batchesPushed, 1);
      expect(store.objects.keys.where((k) => k.startsWith('ops/$nodeA/')), [
        OpBatch.keyFor(nodeA, 1),
        OpBatch.keyFor(nodeA, 2),
      ]);

      failGets = true;
      var report = await b.engine.pull();
      expect(report.errors, hasLength(1));
      expect(report.opsApplied, 6);
      expect(await b.db.cursorFor(nodeA), OpBatch.keyFor(nodeA, 1));

      failGets = false;
      report = await b.engine.pull();
      expect(report.errors, isEmpty);
      expect(report.opsApplied, 1);
      expect(await b.db.cursorFor(nodeA), OpBatch.keyFor(nodeA, 2));
      expect(await timelineNames(b.db), [
        'IMG_3.jpg',
        'IMG_2.jpg',
        'IMG_1.jpg',
      ]);
      expect(await timelineNames(b.db), await timelineNames(a.db));
      expect(
        (await b.db.favoriteFiles()).map((f) => f.id),
        unorderedEquals(['file-2', 'file-3']),
      );
      expect((await b.db.collectionById('col-1'))!.name, 'Holiday');
      expect((await b.db.deviceById(nodeA))!.name, 'Pixel');
      expect(await trashRetentionDays(b.db), 14);

      // A third pull with nothing new applies nothing.
      report = await b.engine.pull();
      expect(report.opsApplied, 0);

      await b.writer.trash('file-1');
      await b.writer.renameCollection('col-1', sealText('Holiday 2023'));
      await b.writer.setLibrarySetting(
        LibrarySettings.trashRetentionDays,
        '60',
      );
      expect((await b.engine.push()).batchesPushed, 1);
      report = await a.engine.pull();
      expect(report.errors, isEmpty);
      expect(report.opsApplied, 3);
      expect(await timelineNames(a.db), ['IMG_3.jpg', 'IMG_2.jpg']);
      expect((await a.db.watchTrash().first).single.id, 'file-1');
      expect((await a.db.collectionById('col-1'))!.name, 'Holiday 2023');
      expect(await watchTrashRetentionDays(a.db).first, 60);

      expect(await canonicalDump(a.db), await canonicalDump(b.db));
      // A observed B's newest op, so both clocks now agree.
      expect(a.clock.last, b.clock.last);
      expect(a.clock.tick() > b.clock.last!, isTrue);

      final usage = await a.db.storageUsage();
      expect(usage.fileCount, 3);
      expect(usage.originalBytes, 6000);
      expect(usage.thumbBytes, 330);
      expect(usage.trashedCount, 1);
    },
  );

  test(
    'snapshot is written past the threshold and bootstraps a new device',
    () async {
      final now = steppingClock();
      // B authors the ops, A pulls them: only remote ops count towards the
      // snapshot threshold.
      final b = Device(nodeB, store, nowMs: now);
      final a = Device(nodeA, store, nowMs: now, snapshotThreshold: 5);
      addTearDown(() async {
        await a.close();
        await b.close();
      });

      await b.writer.createCollection(
        collectionId: 'col-1',
        kind: 'source',
        collectionKeyByMasterKey: wrap('col-1'),
        nameSealed: sealText('Camera'),
        sourceDeviceId: nodeB,
      );
      for (var i = 1; i <= 4; i++) {
        await b.writer.addFile(
          fileId: 'file-$i',
          collectionId: 'col-1',
          fileKeyByCollectionKey: wrap('file-$i'),
          metaSealed: sealMeta(
            fileName: 'IMG_$i.jpg',
            captureMs: 1700000000000 + i,
            contentHash: 'h$i',
          ),
          originalBytes: 1000,
          thumbSBytes: 10,
          thumbLBytes: 100,
        );
      }
      final setting = await b.writer.setLibrarySetting(
        LibrarySettings.trashRetentionDays,
        '90',
      );
      await b.engine.push();
      var report = await a.engine.pull();
      expect(report.snapshotWritten, isTrue);
      final snapshots = store.objects.keys.where(
        (k) => k.startsWith('snapshots/') && k.endsWith('/manifest'),
      );
      expect(snapshots, hasLength(1));
      final first = snapshots.single;
      expect(first, 'snapshots/${a.clock.last!.pack()}~$nodeA/manifest');
      expect(await a.db.kvGetInt(KvKeys.opsSinceSnapshot), 0);
      final written = jsonDecode(
        utf8.decode(
          store.objects['snapshots/${a.clock.last!.pack()}~$nodeA/0']!,
        ),
      ) as Map;
      expect(written['librarySettings'], [
        {
          'key': LibrarySettings.trashRetentionDays,
          'value': '90',
          'hlc': setting.hlc.pack(),
        },
      ]);

      // Ops after the snapshot, pushed but below the threshold.
      await b.writer.setFavorite('file-1', true);
      await b.writer.deletePermanently('file-4');
      await b.engine.push();
      report = await a.engine.pull();
      expect(report.snapshotWritten, isFalse);

      final c = Device(nodeC, store, nowMs: now);
      addTearDown(c.close);
      report = await c.engine.pull();
      expect(report.errors, isEmpty);
      expect(report.opsApplied, 2);
      expect(store.callCounts['get'], greaterThan(0));
      expect(await canonicalDump(c.db), await canonicalDump(a.db));
      expect(await timelineNames(c.db), [
        'IMG_3.jpg',
        'IMG_2.jpg',
        'IMG_1.jpg',
      ]);
      expect((await c.db.collectionById('col-1'))!.name, 'Camera');
      expect(await trashRetentionDays(c.db), 90);

      // Enough further ops produce a second snapshot whose key sorts later.
      for (var i = 5; i <= 9; i++) {
        await b.writer.addFile(
          fileId: 'file-$i',
          collectionId: 'col-1',
          fileKeyByCollectionKey: wrap('file-$i'),
          metaSealed: sealMeta(
            fileName: 'IMG_$i.jpg',
            captureMs: 1700000000000 + i,
            contentHash: 'h$i',
          ),
          originalBytes: 1000,
          thumbSBytes: 10,
          thumbLBytes: 100,
        );
      }
      await b.engine.push();
      report = await a.engine.pull();
      expect(report.snapshotWritten, isTrue);
      final keys = store.objects.keys
          .where((k) => k.startsWith('snapshots/') && k.endsWith('/manifest'))
          .toList();
      expect(keys, hasLength(2));
      expect(keys.last.compareTo(first), greaterThan(0));
      expect(keys.last, 'snapshots/${a.clock.last!.pack()}~$nodeA/manifest');
    },
  );

  test('push resolves a seq conflict by re-listing its own prefix', () async {
    final a = Device(nodeA, store, nowMs: steppingClock());
    addTearDown(a.close);
    await store.put(OpBatch.keyFor(nodeA, 1), Uint8List.fromList([1, 2, 3]));

    await a.writer.createCollection(
      collectionId: 'col-1',
      kind: 'album',
      collectionKeyByMasterKey: wrap(),
      nameSealed: sealText('x'),
    );
    final report = await a.engine.push();
    expect(report.errors, isEmpty);
    expect(report.batchesPushed, 1);
    expect(store.objects.keys.where((k) => k.startsWith('ops/')), [
      OpBatch.keyFor(nodeA, 1),
      OpBatch.keyFor(nodeA, 2),
    ]);
    expect(await a.db.kvGetInt(KvKeys.lastOwnSeq), 2);
    expect((await a.db.pendingOutbox()), isEmpty);
    final rows = await a.db.select(a.db.outbox).get();
    expect(rows.single.uploadedSeq, 2);

    // The next push continues from seq 2 without a conflict.
    await a.writer.renameCollection('col-1', sealText('y'));
    expect((await a.engine.push()).batchesPushed, 1);
    expect(store.objects.containsKey(OpBatch.keyFor(nodeA, 3)), isTrue);
  });

  test(
    'unknown op types round-trip through decode, snapshot and decode',
    () async {
      final a = Device(nodeA, store, nowMs: steppingClock());
      final c = Device(nodeC, store, nowMs: steppingClock());
      addTearDown(() async {
        await a.close();
        await c.close();
      });
      final raw = {
        't': 'faceTagged',
        'h': hlc(1700000005000, 2, nodeB).pack(),
        'fileId': 'file-9',
        'faces': [
          {'x': 1, 'y': 2},
        ],
      };
      final json = jsonEncode(batch(nodeB, 1, [Op.fromJson(raw)]).toJson());
      final decoded = OpBatch.fromJson(
        Map<String, dynamic>.from(jsonDecode(json) as Map),
      );
      final op = decoded.ops.single;
      expect(op, isA<UnknownOp>());
      expect(op.type, 'faceTagged');
      expect(op.toJson(), raw);

      expect(await a.replicator.applyBatch(decoded), 1);
      expect(await a.replicator.applyBatch(decoded), 0);
      final snapshot = await a.engine.buildSnapshot();
      final reparsed = Map<String, dynamic>.from(
        jsonDecode(jsonEncode(snapshot)) as Map,
      );
      expect(reparsed['unknownOps'], [raw]);

      await c.engine.applySnapshot(reparsed, key: 'snapshots/x');
      final rows = await c.db.select(c.db.unknownOps).get();
      expect(jsonDecode(rows.single.opJson), raw);
      expect(
        Op.fromJson(
          Map<String, dynamic>.from(jsonDecode(rows.single.opJson) as Map),
        ).toJson(),
        raw,
      );
      expect(await canonicalDump(c.db), await canonicalDump(a.db));
    },
  );
}
