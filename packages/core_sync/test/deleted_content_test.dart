import 'dart:convert';

import 'package:core_storage/core_storage.dart';
import 'package:core_sync/core_sync.dart';
import 'package:core_sync/testing.dart';
import 'package:test/test.dart';

import 'helpers.dart';

const gone = '0123456789abcdef0123456789abcdef';
const other = 'fedcba9876543210fedcba9876543210';

Future<Map<String, String>> deletedRows(LibraryDb db) async => {
  for (final r in await db.select(db.deletedContents).get())
    r.fingerprint: '${r.deleted} ${r.hlc}',
};

void main() {
  test('a delete on one device and a bring-back on another end alike in '
      'either order', () async {
    final ops = <Op>[
      DeletedContentSet(hlc(1000, 0, nodeA), fingerprint: gone, deleted: true),
      DeletedContentSet(hlc(1000, 1, nodeA), fingerprint: other, deleted: true),
      // B imported that content again on purpose, later.
      DeletedContentSet(hlc(2000, 0, nodeB), fingerprint: gone, deleted: false),
    ];

    Future<Map<String, String>> run(List<Op> order) async {
      final db = LibraryDb.memory();
      final r = Replicator(db, const PlainSyncCrypto());
      var seq = 0;
      for (final op in order) {
        await r.applyBatch(batch(op.hlc.nodeId, ++seq, [op]));
      }
      final out = await deletedRows(db);
      expect(await db.deletedFingerprints([gone, other]), {other});
      await db.close();
      return out;
    }

    final forward = await run(ops);
    expect(await run(ops.reversed.toList()), forward);
    expect(forward[gone], 'false ${hlc(2000, 0, nodeB).pack()}');
  });

  test('an older build keeps the op in its snapshot and a newer one gets the '
      'deleted content back from it', () async {
    final store = MemoryObjectStore();
    final a = Device(nodeA, store, nowMs: steppingClock());
    final old = Device(nodeB, store, nowMs: steppingClock(1800000000000));
    final c = Device(nodeC, store, nowMs: steppingClock(1900000000000));
    addTearDown(() async {
      await a.close();
      await old.close();
      await c.close();
    });
    await a.writer.setDeletedContentAll([gone, other]);
    await a.writer.setDeletedContentAll([other], deleted: false);
    // Nothing to take back, so nothing is written.
    await a.writer.setDeletedContentAll([
      '00000000000000000000000000000000',
    ], deleted: false);
    expect(await a.db.pendingOutboxCount(), 3);

    // What a build without the op does with it: keeps it verbatim.
    for (final row in await a.db.select(a.db.outbox).get()) {
      final json = Map<String, dynamic>.from(jsonDecode(row.opJson) as Map);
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
      everyElement(DeletedContentSet.kType),
    );

    await c.engine.applySnapshot(oldSnapshot, key: 'snapshots/old');
    expect(await deletedRows(c.db), await deletedRows(a.db));
    expect(await c.db.deletedFingerprints([gone, other]), {gone});
    expect(await rowCount(c.db, c.db.unknownOps), 0);

    // The newer build writes its rows as ops, so an older one keeps them.
    final newSnapshot = Map<String, dynamic>.from(
      jsonDecode(jsonEncode(await a.engine.buildSnapshot())) as Map,
    );
    expect(
      [for (final u in newSnapshot['unknownOps'] as List) (u as Map)['t']],
      [DeletedContentSet.kType, DeletedContentSet.kType],
    );

    await old.replicator.resolvePending();
    expect(await deletedRows(old.db), await deletedRows(a.db));
    expect(await rowCount(old.db, old.db.unknownOps), 0);
  });
}
