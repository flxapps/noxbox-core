import 'dart:convert';

import 'package:core_storage/core_storage.dart';
import 'package:core_sync/core_sync.dart';
import 'package:core_sync/testing.dart';
import 'package:drift/drift.dart' show OrderingTerm;
import 'package:test/test.dart';

import 'helpers.dart';

const origin = 'library-1';
const dropbox = 'store-dropbox';
const webdav = 'store-webdav';
const album = 'album-1';
const trip = 'album-2';
const source = 'source-1';
const photo = 'file-1';

Future<List<String>> storedRows(LibraryDb db) async => [
  for (final r
      in await (db.select(db.fileStores)..orderBy([
            (r) => OrderingTerm.asc(r.fileId),
            (r) => OrderingTerm.asc(r.storeId),
          ]))
          .get())
    '${r.fileId} ${r.storeId} ${r.present} ${r.hlc}',
];

Future<List<String>> ruleRows(LibraryDb db) async => [
  for (final r
      in await (db.select(db.placementRules)..orderBy([
            (r) => OrderingTerm.asc(r.scope),
            (r) => OrderingTerm.asc(r.targetId),
          ]))
          .get())
    '${r.scope} ${r.targetId} ${r.stores} ${r.hlc}',
];

final plan = StorePlan(
  originId: origin,
  libraryStores: const {},
  usable: const {dropbox, webdav},
);

void main() {
  test('two devices that place and record the same original in different '
      'order end up alike', () async {
    final ops = <Op>[
      collectionCreated(hlc(1000, 0, nodeA), source, 'DCIM', kind: 'source'),
      collectionCreated(hlc(1000, 1, nodeA), album, 'Holiday'),
      collectionCreated(hlc(1000, 2, nodeA), trip, 'Trip'),
      fileAdded(hlc(1001, 0, nodeA), photo, source),
      FileAddedToCollection(
        hlc(1002, 0, nodeA),
        fileId: photo,
        collectionId: album,
        fileKeyByCollectionKey: wrap(album),
      ),
      FileAddedToCollection(
        hlc(1002, 1, nodeA),
        fileId: photo,
        collectionId: trip,
        fileKeyByCollectionKey: wrap(trip),
      ),
      // A puts the album on Dropbox, B a moment later on WebDAV: B wins.
      CollectionPlacementSet(
        hlc(2000, 0, nodeA),
        collectionId: album,
        stores: const [dropbox],
      ),
      CollectionPlacementSet(
        hlc(2001, 0, nodeB),
        collectionId: album,
        stores: const [webdav],
      ),
      // The other album keeps the original on the primary as well.
      CollectionPlacementSet(
        hlc(2002, 0, nodeA),
        collectionId: trip,
        stores: const [origin],
      ),
      // A copied it to WebDAV; B, which had an older view, said it was gone.
      FileStored(
        hlc(3000, 0, nodeB),
        fileId: photo,
        storeId: webdav,
        present: false,
      ),
      FileStored(
        hlc(3001, 0, nodeA),
        fileId: photo,
        storeId: webdav,
        present: true,
      ),
      // "Keep in..." set on A and cleared on B later.
      FilePlacementSet(
        hlc(4000, 0, nodeA),
        fileId: photo,
        stores: const [dropbox],
      ),
      FilePlacementSet(hlc(4001, 0, nodeB), fileId: photo, stores: null),
    ];

    Future<List<List<String>>> run(List<Op> order) async {
      final db = LibraryDb.memory();
      final r = Replicator(db, const PlainSyncCrypto());
      var seq = 0;
      for (final op in order) {
        await r.applyBatch(batch(op.hlc.nodeId, ++seq, [op]));
      }
      final file = (await db.placedFiles(origin)).single;
      final out = [
        await storedRows(db),
        await ruleRows(db),
        file.held(plan).toList()..sort(),
        file.wanted(plan).toList()..sort(),
      ];
      await db.close();
      return out;
    }

    final forward = await run(ops);
    final backward = await run(ops.reversed.toList());
    expect(backward, forward);
    expect(forward[0], ['$photo $webdav true ${hlc(3001, 0, nodeA).pack()}']);
    expect(forward[2], [origin, webdav]);
    // A photo in two albums goes to both albums' stores; the cleared file
    // rule no longer counts.
    expect(forward[3], [origin, webdav]);
    expect(forward[1], [
      'collection $album $webdav ${hlc(2001, 0, nodeB).pack()}',
      'collection $trip $origin ${hlc(2002, 0, nodeA).pack()}',
      'file $photo  ${hlc(4001, 0, nodeB).pack()}',
    ]);
  });

  test(
    'a rule set on a parent on one device and its sub-album moved under '
    'another parent on a second device: both follow the new parent',
    () async {
      const trips = 'album-trips';
      const family = 'album-family';
      const rome = 'album-rome';
      const day = 'album-rome-day-1';
      const forum = 'album-forum';
      const inRome = 'file-rome';
      const onDay = 'file-day';
      const atForum = 'file-forum';
      final ops = <Op>[
        collectionCreated(hlc(1000, 0, nodeA), trips, 'Trips'),
        collectionCreated(hlc(1000, 1, nodeA), family, 'Family'),
        collectionCreated(hlc(1000, 2, nodeA), rome, 'Rome'),
        collectionCreated(hlc(1000, 3, nodeA), day, 'Day 1'),
        collectionCreated(hlc(1000, 4, nodeA), forum, 'Forum'),
        // Trips > Rome > Day 1, and Trips > Forum.
        CollectionMoved(
          hlc(1001, 0, nodeA),
          collectionId: rome,
          parentId: trips,
        ),
        CollectionMoved(hlc(1001, 1, nodeA), collectionId: day, parentId: rome),
        CollectionMoved(
          hlc(1001, 2, nodeA),
          collectionId: forum,
          parentId: trips,
        ),
        fileAdded(hlc(1002, 0, nodeA), inRome, rome),
        fileAdded(hlc(1002, 1, nodeA), onDay, day),
        fileAdded(hlc(1002, 2, nodeA), atForum, forum),
        CollectionPlacementSet(
          hlc(1500, 0, nodeA),
          collectionId: family,
          stores: const [webdav],
        ),
        // A puts Trips on Dropbox; B, which has not seen that yet, moves Rome
        // into Family a moment later.
        CollectionPlacementSet(
          hlc(2000, 0, nodeA),
          collectionId: trips,
          stores: const [dropbox],
        ),
        CollectionMoved(
          hlc(2001, 0, nodeB),
          collectionId: rome,
          parentId: family,
        ),
      ];

      Future<Map<String, List<String>>> run(List<Op> order) async {
        final db = LibraryDb.memory();
        final r = Replicator(db, const PlainSyncCrypto());
        var seq = 0;
        for (final op in order) {
          await r.applyBatch(batch(op.hlc.nodeId, ++seq, [op]));
        }
        final out = {
          for (final f in await db.placedFiles(origin))
            f.id: f.wanted(plan).toList()..sort(),
        };
        await db.close();
        return out;
      }

      final forward = await run(ops);
      expect(await run(ops.reversed.toList()), forward);
      // Rome and what is inside it follow Family's rule; Forum stays in Trips.
      expect(forward, {
        inRome: [webdav],
        onDay: [webdav],
        atForum: [dropbox],
      });
    },
  );

  test('after the home moved, the origin still holds what was deleted since; '
      'older deletes and copies it let go stay out', () async {
    final db = LibraryDb.memory();
    addTearDown(db.close);
    final r = Replicator(db, const PlainSyncCrypto());
    const before = 'file-before';
    const after = 'file-after';
    const gone = 'file-gone';
    var seq = 0;
    for (final op in <Op>[
      collectionCreated(hlc(1000, 0, nodeA), source, 'DCIM', kind: 'source'),
      fileAdded(hlc(1001, 0, nodeA), before, source),
      fileAdded(hlc(1001, 1, nodeA), after, source),
      fileAdded(hlc(1001, 2, nodeA), gone, source),
      // Purged while the origin was the home: the purge cleared it there.
      FileDeleted(hlc(2000, 0, nodeA), fileId: before),
      // The home moved at 3000; the purge now clears the new home only.
      FileDeleted(hlc(4000, 0, nodeB), fileId: after),
      FileStored(
        hlc(4000, 1, nodeB),
        fileId: gone,
        storeId: origin,
        present: false,
      ),
      FileDeleted(hlc(4001, 0, nodeB), fileId: gone),
    ]) {
      await r.applyBatch(batch(op.hlc.nodeId, ++seq, [op]));
    }
    final since = '${3000}'.padLeft(14, '0');
    final placed = await db.placedFiles(origin, originTombstonesAfter: since);
    expect(
      [
        for (final f in placed)
          if (f.deleted) f.id,
      ],
      [after],
    );
    expect([
      for (final f in await db.placedFiles(origin))
        if (f.deleted) f.id,
    ], isEmpty);
  });

  test('an older build keeps the ops in its snapshot and a newer one gets the '
      'placement back from it', () async {
    final store = MemoryObjectStore();
    final a = Device(nodeA, store, nowMs: steppingClock());
    final old = Device(nodeB, store, nowMs: steppingClock(1800000000000));
    final c = Device(nodeC, store, nowMs: steppingClock(1900000000000));
    addTearDown(() async {
      await a.close();
      await old.close();
      await c.close();
    });
    await a.writer.emit(collectionCreated(Hlc.placeholder, album, 'Holiday'));
    await a.writer.setCollectionPlacement(album, const [dropbox]);
    await a.writer.setFilePlacementAll(const [photo], const [webdav]);
    await a.writer.setFileStored(photo, webdav, true);
    await a.writer.setFileStored(photo, origin, false);
    await a.engine.push();

    // What a build without these ops does with them: keep each verbatim.
    final outbox = await a.db.select(a.db.outbox).get();
    for (final row in outbox) {
      final json = Map<String, dynamic>.from(jsonDecode(row.opJson) as Map);
      if (json['t'] == CollectionCreated.kType) continue;
      await old.db
          .into(old.db.unknownOps)
          .insert(
            UnknownOpsCompanion.insert(
              hlc: json['h'] as String,
              type: json['t'] as String,
              opJson: row.opJson,
            ),
          );
    }
    final oldSnapshot = Map<String, dynamic>.from(
      jsonDecode(jsonEncode(await old.engine.buildSnapshot())) as Map,
    );
    expect(
      [for (final u in oldSnapshot['unknownOps'] as List) (u as Map)['t']],
      containsAll([
        FileStored.kType,
        CollectionPlacementSet.kType,
        FilePlacementSet.kType,
      ]),
    );

    // A newer build that loads the old build's snapshot has it all again.
    await c.engine.applySnapshot(oldSnapshot, key: 'snapshots/old');
    expect(await storedRows(c.db), await storedRows(a.db));
    expect(await ruleRows(c.db), await ruleRows(a.db));
    expect(await rowCount(c.db, c.db.unknownOps), 0);

    // The newer build writes them as ops too, so the older one keeps them.
    final newSnapshot = Map<String, dynamic>.from(
      jsonDecode(jsonEncode(await a.engine.buildSnapshot())) as Map,
    );
    final carried = [
      for (final u in newSnapshot['unknownOps'] as List)
        Map<String, dynamic>.from(u as Map),
    ];
    expect(carried.map((u) => u['t']), [
      FileStored.kType,
      FileStored.kType,
      CollectionPlacementSet.kType,
      FilePlacementSet.kType,
    ]);
    final emitted = {
      for (final row in outbox)
        row.hlc: Map<String, dynamic>.from(jsonDecode(row.opJson) as Map),
    };
    for (final op in carried) {
      expect(op, emitted[op['h']], reason: 'carried as it was written');
    }

    // The older build, updated, applies what it held back.
    await old.replicator.resolvePending();
    expect(await storedRows(old.db), await storedRows(a.db));
    expect(await ruleRows(old.db), await ruleRows(a.db));
    expect(await rowCount(old.db, old.db.unknownOps), 0);
  });
}
