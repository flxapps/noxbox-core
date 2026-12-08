import 'package:core_sync/core_sync.dart';
import 'package:core_sync/testing.dart';
import 'package:test/test.dart';

import 'helpers.dart';

const col = 'col-1';
const file = 'file-1';

/// Applies [ops] one batch per op in the given order on a fresh database and
/// returns the canonical dump.
Future<Map<String, dynamic>> applyOrder(
  List<Op> ops, {
  Future<void> Function(LibraryDb db)? check,
}) async {
  final db = LibraryDb.memory();
  final r = Replicator(db, const PlainSyncCrypto());
  var seq = 0;
  for (final op in ops) {
    await r.applyBatch(batch(op.hlc.nodeId, ++seq, [op]));
  }
  await r.resolvePending();
  if (check != null) await check(db);
  final dump = await canonicalDump(db);
  await db.close();
  return dump;
}

Future<void> expectOrderIndependent(
  List<Op> ops, {
  required Future<void> Function(LibraryDb db) check,
}) async {
  final forward = await applyOrder(ops, check: check);
  final backward = await applyOrder(ops.reversed.toList(), check: check);
  expect(backward, forward);
}

void main() {
  final created = collectionCreated(hlc(1000, 0, nodeA), col, 'Holiday');
  final added = fileAdded(hlc(1001, 0, nodeA), file, col);

  test('favorite: higher HLC wins in both orders', () async {
    await expectOrderIndependent(
      [
        created,
        added,
        favorite(hlc(2000, 0, nodeA), file, true),
        favorite(hlc(2001, 0, nodeB), file, false),
      ],
      check: (db) async {
        final row = await db.fileById(file);
        expect(row!.favorite, isFalse);
        expect(row.favoriteHlc, hlc(2001, 0, nodeB).pack());
      },
    );
  });

  test('trash and restore converge on the later op', () async {
    await expectOrderIndependent(
      [
        created,
        added,
        FileTrashed(hlc(2000, 0, nodeA), fileId: file),
        FileRestored(hlc(2001, 0, nodeB), fileId: file),
      ],
      check: (db) async {
        final row = await db.fileById(file);
        expect(row!.trashedMs, isNull);
        expect(row.trashHlc, hlc(2001, 0, nodeB).pack());
      },
    );
    await expectOrderIndependent(
      [
        created,
        added,
        FileRestored(hlc(2000, 0, nodeA), fileId: file),
        FileTrashed(hlc(2001, 0, nodeB), fileId: file),
      ],
      check: (db) async {
        final row = await db.fileById(file);
        expect(row!.trashedMs, 2001);
        expect(await db.watchTrash().first, hasLength(1));
        expect(await db.watchTimeline().first, isEmpty);
      },
    );
  });

  test(
    'fileDeleted tombstone beats later private updates and restores',
    () async {
      await expectOrderIndependent(
        [
          created,
          added,
          FileDeleted(hlc(2000, 0, nodeA), fileId: file),
          favorite(hlc(2500, 0, nodeB), file, true),
          FileRestored(hlc(2600, 0, nodeB), fileId: file),
          FileAddedToCollection(
            hlc(2700, 0, nodeB),
            fileId: file,
            collectionId: 'col-2',
            fileKeyByCollectionKey: wrap(),
          ),
        ],
        check: (db) async {
          final row = await db.fileById(file);
          expect(row!.deletedHlc, hlc(2000, 0, nodeA).pack());
          expect(row.favorite, isFalse);
          expect(row.metaJson, isNull);
          expect(row.metaSealed, isEmpty);
          expect(await db.membershipsOf(file), isEmpty);
          expect(await db.watchTimeline().first, isEmpty);
          expect((await db.storageUsage()).fileCount, 0);
        },
      );
    },
  );

  test('collection rename conflicts resolve to the higher HLC', () async {
    await expectOrderIndependent(
      [
        created,
        CollectionRenamed(
          hlc(3000, 0, nodeA),
          collectionId: col,
          name: sealText('From A'),
        ),
        CollectionRenamed(
          hlc(3000, 0, nodeB),
          collectionId: col,
          name: sealText('From B'),
        ),
      ],
      check: (db) async {
        final c = await db.collectionById(col);
        expect(c!.name, 'From B');
        expect((c.kind, c.deletedHlc), ('album', null));
      },
    );
  });

  test('membership add/remove conflicts converge', () async {
    const other = 'col-2';
    await expectOrderIndependent(
      [
        created,
        collectionCreated(hlc(1000, 1, nodeA), other, 'Other'),
        added,
        FileAddedToCollection(
          hlc(4000, 0, nodeA),
          fileId: file,
          collectionId: other,
          fileKeyByCollectionKey: wrap('x'),
        ),
        FileRemovedFromCollection(
          hlc(4001, 0, nodeB),
          fileId: file,
          collectionId: other,
        ),
      ],
      check: (db) async {
        expect(await db.collectionGridRows(other), isEmpty);
        expect(await db.collectionGridRows(col), hasLength(1));
      },
    );
    await expectOrderIndependent(
      [
        created,
        collectionCreated(hlc(1000, 1, nodeA), other, 'Other'),
        added,
        FileRemovedFromCollection(
          hlc(4000, 0, nodeB),
          fileId: file,
          collectionId: other,
        ),
        FileAddedToCollection(
          hlc(4001, 0, nodeA),
          fileId: file,
          collectionId: other,
          fileKeyByCollectionKey: wrap('x'),
        ),
      ],
      check: (db) async {
        expect(await db.collectionGridRows(other), hasLength(1));
      },
    );
  });

  test('library setting: higher HLC wins per key in both orders', () async {
    const key = LibrarySettings.trashRetentionDays;
    await expectOrderIndependent(
      [
        LibrarySettingUpdated(hlc(2000, 0, nodeA), key: key, value: '14'),
        LibrarySettingUpdated(hlc(2001, 0, nodeB), key: key, value: '60'),
        LibrarySettingUpdated(hlc(2002, 0, nodeA), key: 'other', value: 'x'),
      ],
      check: (db) async {
        expect(await db.librarySetting(key), '60');
        expect(await trashRetentionDays(db), 60);
        expect(await db.librarySetting('other'), 'x');
        final rows = await db.watchLibrarySettings().first;
        expect(rows.map((r) => r.key), ['other', key]);
        expect(rows.last.hlc, hlc(2001, 0, nodeB).pack());
      },
    );
  });

  test('applying the same batch twice changes nothing', () async {
    final db = LibraryDb.memory();
    final r = Replicator(db, const PlainSyncCrypto());
    final b = batch(nodeA, 1, [
      created,
      added,
      fileAdded(hlc(1002, 0, nodeA), 'file-2', col),
      favorite(hlc(1003, 0, nodeA), file, true),
      FileTrashed(hlc(1004, 0, nodeA), fileId: 'file-2'),
    ]);
    expect(await r.applyBatch(b), 5);
    final before = await canonicalDump(db);
    final counts = [
      await rowCount(db, db.files),
      await rowCount(db, db.collections),
      await rowCount(db, db.fileCollections),
    ];
    expect(await r.applyBatch(b), 0);
    expect(await canonicalDump(db), before);
    expect([
      await rowCount(db, db.files),
      await rowCount(db, db.collections),
      await rowCount(db, db.fileCollections),
    ], counts);
    expect(await db.kvGetInt(KvKeys.opsSinceSnapshot), 5);
    await db.close();
  });

  test(
    'fileAdded before its collectionCreated stays pending until resolved',
    () async {
      final db = LibraryDb.memory();
      final r = Replicator(db, const PlainSyncCrypto());
      await r.applyBatch(batch(nodeB, 1, [added]));
      var row = await db.fileById(file);
      expect(row!.metaJson, isNull);
      expect(row.metaSealed, added.meta);
      expect(row.captureMs, isNull);
      expect(await db.watchTimeline().first, isEmpty);

      await r.applyBatch(batch(nodeA, 1, [created]));
      expect(await r.resolvePending(), 1);
      row = await db.fileById(file);
      expect(row!.metaJson, isNotNull);
      expect(row.captureMs, 1700000000000);
      expect(row.fileName, '$file.jpg');
      expect(row.contentHash, 'hash-$file');
      expect(row.kind, 'image');
      expect(await db.findByContentHash('hash-$file'), isNotNull);
      expect(await db.watchTimeline().first, hasLength(1));
      expect(await r.resolvePending(), 0);
      await db.close();
    },
  );
}
