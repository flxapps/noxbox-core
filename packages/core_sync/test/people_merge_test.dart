import 'package:core_storage/core_storage.dart';
import 'package:core_sync/core_sync.dart';
import 'package:core_sync/testing.dart';
import 'package:test/test.dart';

import 'helpers.dart';

/// Two devices name, merge and correct the same faces, and the ops reach a third
/// in any order. A wrong merge would still look right on the device that wrote it.
void main() {
  final ops = <Op>[
    PersonCreated(hlc(1000, 0, nodeA), personId: 'p1', name: 'anna-a'),
    PersonCreated(hlc(1001, 0, nodeB), personId: 'p2', name: 'anna-b'),
    FaceAssigned(hlc(1002, 0, nodeA), faceId: 'f/1', personId: 'p1'),
    FaceAssigned(hlc(1003, 0, nodeB), faceId: 'f/2', personId: 'p2'),
    PersonRenamed(hlc(1004, 0, nodeA), personId: 'p1', name: 'anna-old'),
    PersonRenamed(hlc(1005, 0, nodeB), personId: 'p1', name: 'anna-new'),
    PersonMerged(hlc(1006, 0, nodeA), fromPersonId: 'p2', intoPersonId: 'p1'),
    // Device B has not seen the merge and keeps assigning to the merged person.
    FaceAssigned(hlc(1007, 0, nodeB), faceId: 'f/3', personId: 'p2'),
    PersonHidden(hlc(1008, 0, nodeB), personId: 'p1', hidden: true),
    PersonHidden(hlc(1009, 0, nodeA), personId: 'p1', hidden: false),
    FaceAssigned(hlc(1010, 0, nodeA), faceId: 'f/1', personId: 'p2'),
    FaceUnassigned(hlc(1011, 0, nodeB), faceId: 'f/1'),
    PersonCoverSet(hlc(1012, 0, nodeA), personId: 'p1', faceId: 'f/old'),
    PersonCoverSet(hlc(1013, 0, nodeB), personId: 'p1', faceId: 'f/2'),
  ];

  Future<void> check(List<Op> order) async {
    final db = LibraryDb.memory();
    final r = Replicator(db, const PlainSyncCrypto());
    var seq = 0;
    for (final op in order) {
      await r.applyBatch(batch(op.hlc.nodeId, ++seq, [op]));
    }
    final people = {for (final p in await db.select(db.persons).get()) p.id: p};
    expect(people['p1']!.nameSealed, 'anna-new');
    expect(people['p1']!.hidden, isFalse);
    expect(people['p1']!.mergedInto, isNull);
    expect(people['p1']!.coverFaceId, 'f/2');
    expect(people['p2']!.mergedInto, 'p1');
    final faces = {
      for (final a in await db.select(db.faceAssignments).get())
        a.faceId: a.personId,
    };
    expect(faces, {'f/1': null, 'f/2': 'p2', 'f/3': 'p2'});
    await db.close();
  }

  test('forward', () => check(ops));
  test('backward', () => check(ops.reversed.toList()));
  test('shuffled', () => check([...ops]..shuffle()));

  test('person rows survive a snapshot', () async {
    final db = LibraryDb.memory();
    final r = Replicator(db, const PlainSyncCrypto());
    await r.applyBatch(batch(nodeA, 1, ops));
    final engine = SyncEngine(
      db: db,
      store: MemoryObjectStore(),
      crypto: const PlainSyncCrypto(),
      deviceId: nodeA,
      clock: HlcClock(nodeA),
    );
    final doc = await engine.buildSnapshot();
    final other = LibraryDb.memory();
    await SyncEngine(
      db: other,
      store: MemoryObjectStore(),
      crypto: const PlainSyncCrypto(),
      deviceId: nodeB,
      clock: HlcClock(nodeB),
    ).applySnapshot(doc);
    expect((await other.select(other.persons).get()).length, 2);
    expect((await other.select(other.faceAssignments).get()).length, 3);
    await db.close();
    await other.close();
  });

  test('a box off by a pixel finds the assignment of the other device', () {
    final id = faceIdOf('file', 0.100, 0.200, 0.300, 0.400);
    expect(faceIdOf('file', 0.1004, 0.2, 0.3, 0.4), id);
    expect(faceIdBox(id)!.w, 0.3);
    expect(matchingFaceId([id], 0.102, 0.201, 0.299, 0.402), id);
    expect(matchingFaceId([id], 0.6, 0.6, 0.3, 0.4), isNull);
  });
}
