import 'package:core_sync/core_sync.dart';
import 'package:core_sync/testing.dart';
import 'package:test/test.dart';

import 'helpers.dart';

Future<CollectionTree> treeAfter(List<Op> ops) async {
  final db = LibraryDb.memory();
  addTearDown(db.close);
  final r = Replicator(db, const PlainSyncCrypto());
  var seq = 0;
  for (final op in ops) {
    await r.applyBatch(batch(op.hlc.nodeId, ++seq, [op]));
  }
  return CollectionTree(await db.select(db.collections).get());
}

CollectionMoved move(
  int ms,
  String id,
  String? parent, [
  String node = nodeA,
]) => CollectionMoved(hlc(ms, 0, node), collectionId: id, parentId: parent);

void main() {
  final created = [
    for (final (i, id) in ['a', 'b', 'c', 'd'].indexed)
      collectionCreated(hlc(1000 + i, 0, nodeA), id, id),
  ];

  test('the newest move of a collection wins in any arrival order', () async {
    final ops = [...created, move(2000, 'b', 'a'), move(2001, 'b', 'c', nodeB)];
    for (final order in [ops, ops.reversed.toList()]) {
      final tree = await treeAfter(order);
      expect(tree.parentOf('b'), 'c');
      expect(tree.childrenOf('a'), isEmpty);
    }
  });

  test(
    'moves crossing offline leave a tree, the same on every device',
    () async {
      final ops = [
        ...created,
        move(2000, 'a', 'b', nodeA),
        move(2001, 'b', 'a', nodeB),
      ];
      for (final order in [ops, ops.reversed.toList()]) {
        final tree = await treeAfter(order);
        // The newer move, b into a, is the one detached.
        expect(tree.parentOf('a'), 'b');
        expect(tree.parentOf('b'), isNull);
        expect(tree.subtreeOf('b'), {'a', 'b'});
      }
    },
  );

  test('a three-way loop breaks at its newest link only', () async {
    final tree = await treeAfter([
      ...created,
      move(2000, 'a', 'b'),
      move(2001, 'b', 'c'),
      move(2002, 'c', 'a'),
      move(2003, 'd', 'c'),
    ]);
    expect(tree.parentOf('c'), isNull);
    expect(tree.ancestorsOf('a'), ['c', 'b']);
    expect(tree.parentOf('d'), 'c');
  });

  test('children of a deleted album move up one level, in any order', () async {
    final ops = [
      ...created,
      move(2000, 'b', 'a'),
      move(2001, 'c', 'b'),
      CollectionDeleted(hlc(3000, 0, nodeB), collectionId: 'b'),
    ];
    for (final order in [ops, ops.reversed.toList()]) {
      final tree = await treeAfter(order);
      expect(tree.parentOf('c'), 'a');
      expect(tree.childrenOf('a'), ['c']);
      expect(tree.childrenOf(null), containsAll(['a', 'd']));
      expect(tree.subtreeOf('a'), {'a', 'c'});
    }
  });

  test('a child whose parent has not arrived shows at the top level', () async {
    final tree = await treeAfter([created.first, move(2000, 'a', 'b')]);
    expect(tree.parentOf('a'), isNull);
    expect(tree.childrenOf(null), ['a']);
  });

  test(
    'a move stored as unknown before this build applies on resolve',
    () async {
      final db = LibraryDb.memory();
      addTearDown(db.close);
      final r = Replicator(db, const PlainSyncCrypto());
      await r.applyBatch(batch(nodeA, 1, created));
      final stored = move(2000, 'b', 'a');
      await db
          .into(db.unknownOps)
          .insert(
            UnknownOpsCompanion.insert(
              hlc: stored.hlc.pack(),
              type: stored.type,
              opJson:
                  '{"t":"collectionMoved","h":"${stored.hlc.pack()}",'
                  '"collectionId":"b","parentId":"a"}',
            ),
          );
      await r.resolvePending();
      expect((await db.collectionById('b'))!.parentId, 'a');
      expect(await db.select(db.unknownOps).get(), isEmpty);
    },
  );
}
