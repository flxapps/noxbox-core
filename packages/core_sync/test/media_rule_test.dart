import 'dart:convert';

import 'package:core_sync/core_sync.dart';
import 'package:test/test.dart';

/// A kind the grids cannot show must stay out of every media query while the
/// row itself stays in the table. A wrong rule still looks right to anyone with
/// only photos in the library, and `INDEXED BY` raises if the rule ever stops
/// reading as the grid index's condition.
void main() {
  late LibraryDb db;
  const hlc = '01700000000000-0000-aaaaaaaa-0000-4000-8000-000000000001';

  Future<void> row(String id, String? kind) => db
      .into(db.files)
      .insert(
        FilesCompanion.insert(
          id: id,
          metaJson: const Value('{}'),
          createdHlc: const Value(hlc),
          captureMs: const Value(1700000000000),
          kind: Value(kind),
          contentHash: Value('hash-$id'),
          favorite: const Value(true),
          lat: const Value(48.1),
          lon: const Value(11.5),
        ),
      );

  setUp(() async {
    db = LibraryDb.memory();
    await row('image', 'image');
    await row('video', 'video');
    await row('raw', 'raw');
    await row('no-kind', null);
    await row('file', kPlainFileKind);
    await row('future', 'hologram');
  });

  tearDown(() => db.close());

  const media = {'image', 'video', 'raw', 'no-kind'};

  test(
    'the grids, the map and the counts see photos and videos only',
    () async {
      expect((await db.timelineGridRows()).map((r) => r.id).toSet(), media);
      expect((await db.watchTimeline().first).map((r) => r.id).toSet(), media);
      expect((await db.favoriteFiles()).map((r) => r.id).toSet(), media);
      expect((await db.mapPointRows()).map((r) => r.id).toSet(), media);
      expect(
        (await db.gridRowsByIds(['image', 'file', 'future'])).map((r) => r.id),
        ['image'],
      );
      expect((await db.reviewCounts()).noAlbum, media.length);
    },
  );

  test('every kind has its one place to be found', () async {
    expect((await db.findByContentHash('hash-image'))?.id, 'image');
    expect(await db.findByContentHash('hash-file'), isNull);
    expect(await db.findByContentHash('hash-future'), isNull);
    expect((await db.findPlainFileByContentHash('hash-file'))?.id, 'file');
    expect(await db.findPlainFileByContentHash('hash-image'), isNull);
    expect(
      [
        for (final r in jsonDecode(await db.plainFileRowsJson()) as List)
          plainFileRowFromJson(r as List<dynamic>).id,
      ],
      ['file'],
    );
    expect(await db.fileById('future'), isNotNull);
  });

  test('the bucket total counts them, the years do not', () async {
    final stats = await db.storageStats();
    expect(stats.plainFiles.count, 1);
    expect(stats.otherKinds.count, 3, reason: 'raw, no kind and the future');
    expect(stats.notInYears.count, 2, reason: 'the file and the future');
  });
}
