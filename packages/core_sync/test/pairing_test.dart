import 'dart:convert';

import 'package:core_sync/core_sync.dart';
import 'package:core_sync/testing.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:test/test.dart';

import 'helpers.dart';

String _sealed(String name, {String? pair, String? role}) => sealText(
  jsonEncode({
    'v': 1,
    'fileName': name,
    'kind': role == PairRole.clip ? 'video' : 'image',
    'captureMs': 1700000000000,
    'contentHash': 'hash-$name',
    'ext': {PairKeys.id: ?pair, PairKeys.role: ?role},
  }),
);

FileAdded _added(Hlc h, String id, {String? pair, String? role}) => FileAdded(
  h,
  fileId: id,
  collectionId: 'col',
  fileKeyByCollectionKey: wrap(id),
  meta: _sealed(id, pair: pair, role: role),
  originalBytes: 1000,
  thumbSBytes: 10,
  thumbLBytes: 100,
);

void main() {
  late LibraryDb db;
  late Replicator replicator;
  late OpWriter writer;

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() async {
    db = LibraryDb.memory();
    replicator = Replicator(db, const PlainSyncCrypto());
    writer = OpWriter(db, replicator, HlcClock(nodeA), nodeA);
    await replicator.applyBatch(
      batch(nodeB, 1, [
        collectionCreated(hlc(1, 0, nodeB), 'col', 'Album'),
        _added(hlc(2, 0, nodeB), 'still', pair: 'p'),
        _added(hlc(3, 0, nodeB), 'clip', pair: 'p', role: PairRole.clip),
      ]),
    );
  });

  tearDown(() => db.close());

  Future<List<String>> ids(Stream<List<FileRow>> rows) async => [
    for (final r in await rows.first) r.id,
  ];

  test('a companion is carried in columns and shows nowhere', () async {
    final clip = (await db.fileById('clip'))!;
    expect(clip.pairId, 'p');
    expect(clip.pairRole, PairRole.clip);
    expect((await db.fileById('still'))!.pairRole, isNull);

    expect(await ids(db.watchTimeline()), ['still']);
    expect(
      [for (final r in await db.collectionGridRows('col')) r.id],
      ['still'],
    );

    final usage = await db.storageUsage();
    expect(usage.fileCount, 1, reason: 'a person sees one item');
    expect(usage.videoCount, 0, reason: 'no stray video');
    expect(usage.originalBytes, 2000, reason: 'the bucket holds both');
    final split = await db.storageBreakdown();
    expect(split.images.count + split.videos.count, 1);
    expect(split.images.originalBytes + split.videos.originalBytes, 2000);
  });

  test('a role without a pair id hides nothing', () async {
    await replicator.applyBatch(
      batch(nodeB, 2, [_added(hlc(4, 0, nodeB), 'loose', role: PairRole.clip)]),
    );
    expect((await db.fileById('loose'))!.pairRole, isNull);
    expect(await ids(db.watchTimeline()), contains('loose'));
  });

  test('both replicas agree whichever order the ops arrive in', () async {
    final ops = <Op>[
      collectionCreated(hlc(1, 0, nodeB), 'col', 'Album'),
      _added(hlc(2, 0, nodeB), 'a'),
      FileMetaUpdated(
        hlc(5, 0, nodeC),
        fileId: 'a',
        meta: _sealed('a', pair: 'q', role: PairRole.clip),
      ),
    ];
    final forward = LibraryDb.memory();
    final backward = LibraryDb.memory();
    addTearDown(forward.close);
    addTearDown(backward.close);
    await Replicator(
      forward,
      const PlainSyncCrypto(),
    ).applyBatch(batch(nodeB, 1, ops));
    final late = Replicator(backward, const PlainSyncCrypto());
    await late.applyBatch(batch(nodeB, 1, ops.reversed.toList()));
    await late.resolvePending();
    expect((await backward.fileById('a'))!.pairRole, PairRole.clip);
    expect(await canonicalDump(backward), await canonicalDump(forward));
  });

  test('trash and restore take the companion along', () async {
    await writer.trash('still');
    expect((await db.fileById('clip'))!.trashedMs, isNotNull);
    expect(await ids(db.watchTrash()), ['still']);
    expect(await ids(db.watchTimeline()), isEmpty);

    await writer.restore('still');
    expect((await db.fileById('clip'))!.trashedMs, isNull);
    expect(await ids(db.watchTimeline()), ['still']);
  });

  test('the clip stays while another still of the pair needs it', () async {
    await replicator.applyBatch(
      batch(nodeB, 2, [_added(hlc(4, 0, nodeB), 'edited', pair: 'p')]),
    );
    await writer.trash('still');
    expect((await db.fileById('clip'))!.trashedMs, isNull);
    expect(
      await db.companionsOf('still', keepFor: CompanionKeep.anyOther),
      isEmpty,
    );
    await writer.trash('edited');
    expect((await db.fileById('clip'))!.trashedMs, isNotNull);
    expect(await db.watchCompanion('still', PairRole.clip).first, 'clip');
  });

  test('a delete sees its companions only before the tombstone', () async {
    expect(await db.companionsOf('still'), ['clip']);
    await writer.deletePermanently('still');
    final gone = (await db.fileById('still'))!;
    expect(gone.pairId, isNull);
    expect(await db.companionsOf('still'), isEmpty);
    expect(await db.watchCompanion('still', PairRole.clip).first, isNull);
  });

  test('a metadata edit from another device that drops the role shows the '
      'file again', () async {
    await replicator.applyBatch(
      batch(nodeB, 2, [
        FileMetaUpdated(
          hlc(9, 0, nodeB),
          fileId: 'clip',
          meta: _sealed('clip', pair: 'p'),
        ),
      ]),
    );
    expect(await ids(db.watchTimeline()), containsAll(['still', 'clip']));
  });

  test('pairPatch keeps other keys and clears a role', () {
    final stored = {
      'ext': {'other': 1, PairKeys.role: PairRole.original},
    };
    expect(pairPatch(stored, pairId: 'p', role: PairRole.clip)['ext'], {
      'other': 1,
      PairKeys.id: 'p',
      PairKeys.role: PairRole.clip,
    });
    expect(pairPatch(stored, pairId: 'p')['ext'], {
      'other': 1,
      PairKeys.id: 'p',
    });
  });
}
