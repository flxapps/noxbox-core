import 'dart:convert';

import 'package:core_storage/core_storage.dart';
import 'package:core_sync/core_sync.dart';
import 'package:core_sync/testing.dart';
import 'package:drift/drift.dart' show OrderingTerm;
import 'package:test/test.dart';

import 'helpers.dart';

const origin = 'library-1';
const dropbox = 'store-dropbox';
const album = 'album-1';
const source = 'source-1';
const photo = 'file-1';

final plan = StorePlan(
  originId: origin,
  libraryStores: const {},
  usable: const {dropbox},
);

Future<List<String>> leavingRows(LibraryDb db) async => [
  for (final r
      in await (db.select(db.leavingCopies)..orderBy([
            (r) => OrderingTerm.asc(r.fileId),
            (r) => OrderingTerm.asc(r.storeId),
          ]))
          .get())
    '${r.fileId} ${r.storeId} ${r.sinceMs} ${r.hlc}',
];

Future<PlacedFile> placed(LibraryDb db) async =>
    (await db.placedFiles(origin)).single;

void main() {
  test('two devices that start the same wait and a later delete end up alike '
      'in either order, and the delete ends the wait', () async {
    final setup = <Op>[
      collectionCreated(hlc(1000, 0, nodeA), source, 'DCIM', kind: 'source'),
      collectionCreated(hlc(1000, 1, nodeA), album, 'Holiday'),
      fileAdded(hlc(1001, 0, nodeA), photo, source),
      FileAddedToCollection(
        hlc(1002, 0, nodeA),
        fileId: photo,
        collectionId: album,
        fileKeyByCollectionKey: wrap(album),
      ),
      CollectionPlacementSet(
        hlc(2000, 0, nodeA),
        collectionId: album,
        stores: const [dropbox],
      ),
      FileStored(
        hlc(3000, 0, nodeA),
        fileId: photo,
        storeId: dropbox,
        present: true,
      ),
      // A starts the wait of the home's copy; B, which had not seen that yet,
      // starts its own a little later and wins: the later start, never the
      // earlier one.
      FileLeaving(
        hlc(3001, 0, nodeA),
        fileId: photo,
        storeId: origin,
        sinceMs: 5000,
      ),
      FileLeaving(
        hlc(3500, 0, nodeB),
        fileId: photo,
        storeId: origin,
        sinceMs: 9000,
      ),
    ];
    final after = <Op>[
      // The wait is over and A deletes the home's copy; later the rules bring
      // it back there.
      FileStored(
        hlc(6000, 0, nodeA),
        fileId: photo,
        storeId: origin,
        present: false,
      ),
      FileStored(
        hlc(7000, 0, nodeB),
        fileId: photo,
        storeId: origin,
        present: true,
      ),
    ];

    Future<List<Object>> run(List<Op> order) async {
      final db = LibraryDb.memory();
      final r = Replicator(db, const PlainSyncCrypto());
      var seq = 0;
      for (final op in order) {
        await r.applyBatch(batch(op.hlc.nodeId, ++seq, [op]));
      }
      final f = await placed(db);
      final out = [await leavingRows(db), f.leaving];
      await db.close();
      return out;
    }

    final waiting = await run(setup);
    expect(await run(setup.reversed.toList()), waiting);
    expect(waiting[0], ['$photo $origin 9000 ${hlc(3500, 0, nodeB).pack()}']);
    expect(waiting[1], {origin: 9000});

    final done = await run([...setup, ...after]);
    expect(await run([...setup, ...after].reversed.toList()), done);
    // The row stays for its hlc, and the copy that came back later does not
    // inherit a wait that already ran out.
    expect(done[0], waiting[0]);
    expect(done[1], isEmpty);
  });

  test('a rule that wants the copy again ends its wait, and a later change '
      'back starts from nothing', () async {
    final store = MemoryObjectStore();
    final a = Device(nodeA, store, nowMs: steppingClock());
    final b = Device(nodeB, store, nowMs: steppingClock(1800000000000));
    addTearDown(() async {
      await a.close();
      await b.close();
    });
    final w = a.writer;
    await w.emit(
      collectionCreated(Hlc.placeholder, source, 'DCIM', kind: 'source'),
    );
    await w.emit(collectionCreated(Hlc.placeholder, album, 'Holiday'));
    await w.emit(fileAdded(Hlc.placeholder, photo, source));
    await w.emit(
      FileAddedToCollection(
        Hlc.placeholder,
        fileId: photo,
        collectionId: album,
        fileKeyByCollectionKey: wrap(album),
      ),
    );
    await w.setCollectionPlacement(album, const [dropbox]);
    await w.setFileStored(photo, dropbox, true);
    await w.setLeaving(photo, origin, 5000);
    expect((await placed(a.db)).leaving, {origin: 5000});
    expect((await placed(a.db)).leavingWanted(plan), isEmpty);
    await a.engine.push();
    await b.engine.pull();
    expect((await placed(b.db)).leaving, {origin: 5000});

    // On B the album goes back to the home as well, during the wait.
    await b.writer.setCollectionPlacement(album, const [dropbox, origin]);
    expect(await b.db.filesWithWaits(), {photo});
    final wanted = (await placed(b.db)).leavingWanted(plan);
    expect(wanted, {origin});
    await b.writer.endLeavingAll([for (final s in wanted) (photo, s)]);
    expect((await placed(b.db)).leaving, isEmpty);
    expect(await b.db.filesWithWaits(), isEmpty);

    // And off it again: the copy waits anew once a move job sees it, not
    // from the start that was ended.
    await b.writer.setCollectionPlacement(album, const [dropbox]);
    expect((await placed(b.db)).leaving, isEmpty);

    await b.engine.push();
    await a.engine.pull();
    expect(await leavingRows(a.db), await leavingRows(b.db));
    expect((await placed(a.db)).leaving, isEmpty);
    expect((await placed(a.db)).wanted(plan), {dropbox});
  });

  test('an older build keeps the op in its snapshot and a newer one gets the '
      'wait back from it', () async {
    final store = MemoryObjectStore();
    final a = Device(nodeA, store, nowMs: steppingClock());
    final old = Device(nodeB, store, nowMs: steppingClock(1800000000000));
    final c = Device(nodeC, store, nowMs: steppingClock(1900000000000));
    addTearDown(() async {
      await a.close();
      await old.close();
      await c.close();
    });
    await a.writer.setFileStored(photo, dropbox, true);
    await a.writer.setLeaving(photo, origin, 5000);
    await a.writer.setLeaving('file-2', dropbox, 6000);
    await a.writer.endLeavingAll([('file-2', dropbox)]);

    // What a build without the op does with it: keep it verbatim.
    final outbox = await a.db.select(a.db.outbox).get();
    for (final row in outbox) {
      final json = Map<String, dynamic>.from(jsonDecode(row.opJson) as Map);
      if (json['t'] != FileLeaving.kType) continue;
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
    expect([
      for (final u in oldSnapshot['unknownOps'] as List) (u as Map)['t'],
    ], everyElement(FileLeaving.kType));

    // A newer build that loads the old build's snapshot has the waits again.
    await c.engine.applySnapshot(oldSnapshot, key: 'snapshots/old');
    expect(await leavingRows(c.db), await leavingRows(a.db));
    expect(await rowCount(c.db, c.db.unknownOps), 0);

    // The newer build writes its rows as ops, as they were written.
    final newSnapshot = Map<String, dynamic>.from(
      jsonDecode(jsonEncode(await a.engine.buildSnapshot())) as Map,
    );
    final carried = [
      for (final u in newSnapshot['unknownOps'] as List)
        if ((u as Map)['t'] == FileLeaving.kType) Map<String, dynamic>.from(u),
    ];
    expect(carried, hasLength(2));
    final emitted = {
      for (final row in outbox)
        row.hlc: Map<String, dynamic>.from(jsonDecode(row.opJson) as Map),
    };
    for (final op in carried) {
      expect(op, emitted[op['h']], reason: 'carried as it was written');
    }
    expect(carried.last.containsKey('sinceMs'), isFalse);

    await old.replicator.resolvePending();
    expect(await leavingRows(old.db), await leavingRows(a.db));
    expect(await rowCount(old.db, old.db.unknownOps), 0);
  });
}
