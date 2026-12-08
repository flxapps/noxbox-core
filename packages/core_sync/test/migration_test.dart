import 'dart:io';

import 'package:core_sync/core_sync.dart';
import 'package:core_sync/testing.dart';
import 'package:drift/drift.dart'
    show DatabaseSchemaEntity, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:test/test.dart';

import 'helpers.dart' show rowCount;

/// The schema as version 1 shipped it: no `library_settings`, and the two
/// `collections` columns of version 3 are dropped after creation.
class _V1LibraryDb extends LibraryDb {
  _V1LibraryDb(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    for (final e in super.allSchemaEntities)
      if (e != librarySettingRows) e,
  ];
}

void main() {
  test('a version 1 database upgrades to current and keeps its rows', () async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final dir = await Directory.systemTemp.createTemp('core_sync_migration');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/library.db');

    Future<int> userVersion(LibraryDb db) async =>
        (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
          'user_version',
        );
    Future<bool> hasSettingsTable(LibraryDb db) async =>
        (await db
                .customSelect(
                  "SELECT name FROM sqlite_master WHERE type = 'table' "
                  "AND name = 'library_settings'",
                )
                .get())
            .isNotEmpty;

    const createdHlc =
        '01700000000000-0000-aaaaaaaa-0000-4000-8000-000000000001';
    final v1 = _V1LibraryDb(NativeDatabase(file));
    await v1
        .into(v1.files)
        .insert(
          FilesCompanion.insert(
            id: 'file-1',
            createdHlc: const Value(createdHlc),
          ),
        );
    await v1
        .into(v1.collections)
        .insert(
          CollectionsCompanion.insert(
            id: 'col-1',
            createdHlc: const Value(createdHlc),
          ),
        );
    await v1.customStatement('ALTER TABLE collections DROP COLUMN parent_id');
    await v1.customStatement('ALTER TABLE collections DROP COLUMN parent_hlc');
    await v1.customStatement(
      'ALTER TABLE collections DROP COLUMN cover_file_id',
    );
    await v1.customStatement('ALTER TABLE collections DROP COLUMN cover_hlc');
    await v1.customStatement('DROP INDEX files_grid');
    await v1.customStatement('DROP INDEX files_filters');
    await v1.customStatement('DROP INDEX files_pair_id');
    await v1.customStatement('ALTER TABLE files DROP COLUMN pair_id');
    await v1.customStatement('ALTER TABLE files DROP COLUMN pair_role');
    await v1.customStatement('DROP INDEX files_capture_source');
    await v1.customStatement('DROP INDEX files_quarter_turns');
    await v1.customStatement('DROP INDEX files_edited');
    await v1.customStatement('ALTER TABLE files DROP COLUMN edit_json');
    await v1.customStatement('ALTER TABLE files DROP COLUMN capture_source');
    await v1.customStatement('ALTER TABLE files DROP COLUMN quarter_turns');
    await v1.customStatement('DROP INDEX files_lat_lon');
    await v1.customStatement('ALTER TABLE files DROP COLUMN lat');
    await v1.customStatement('ALTER TABLE files DROP COLUMN lon');
    await v1.customStatement('DROP INDEX upload_queue_unprepared');
    for (final column in const [
      'prepared_ms',
      'capture_ms',
      'tz_offset_min',
      'width',
      'height',
      'media_kind',
      'duration_ms',
      'mime',
      'capture_source',
      'preview_hidden',
    ]) {
      await v1.customStatement('ALTER TABLE upload_queue DROP COLUMN $column');
    }
    await v1.customStatement(
      "INSERT INTO files (id, meta_json) VALUES ('clip-1', "
      "'{\"ext\":{\"livePairId\":\"p\",\"pairRole\":\"clip\"}}')",
    );
    await v1.kvSet(KvKeys.lastOwnSeq, '7');
    await v1.setCursor('dev-b', OpBatch.keyFor('dev-b', 3));
    expect(await userVersion(v1), 1);
    expect(await hasSettingsTable(v1), isFalse);
    await v1.close();

    final v2 = LibraryDb(NativeDatabase(file));
    addTearDown(v2.close);
    expect(await userVersion(v2), 27);
    final clip = (await v2.fileById('clip-1'))!;
    expect(clip.pairId, 'p', reason: 'written by a device that upgraded first');
    expect(clip.pairRole, PairRole.clip);
    expect((await v2.fileById('file-1'))!.pairId, isNull);
    final kept = (await v2.collectionById('col-1'))!;
    expect(kept.createdHlc, createdHlc);
    expect(kept.parentId, isNull);
    expect(kept.parentHlc, '');
    expect(await hasSettingsTable(v2), isTrue);
    expect((await v2.fileById('file-1'))!.createdHlc, createdHlc);
    expect(await v2.kvGetInt(KvKeys.lastOwnSeq), 7);
    expect(await v2.cursorFor('dev-b'), OpBatch.keyFor('dev-b', 3));
    expect(await v2.librarySetting(LibrarySettings.trashRetentionDays), isNull);
    expect(await trashRetentionDays(v2), 30);
    await Replicator(
      v2,
      const PlainSyncCrypto(),
    ).mergeLibrarySetting(LibrarySettings.trashRetentionDays, '14', createdHlc);
    expect(await trashRetentionDays(v2), 14);
  });

  test('a library from before stores upgrades with every original where it '
      'was created and nothing to move', () async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final dir = await Directory.systemTemp.createTemp('core_sync_stores');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/library.db');
    const created = '01700000000000-0000-aaaaaaaa-0000-4000-8000-000000000001';

    final old = LibraryDb(NativeDatabase(file));
    await old.customStatement('DROP TABLE file_stores');
    await old.customStatement('DROP TABLE placement_rules');
    await old.customStatement('PRAGMA user_version = 20');
    for (final id in const ['a', 'b']) {
      await old
          .into(old.files)
          .insert(
            FilesCompanion.insert(
              id: id,
              createdHlc: const Value(created),
              originalBytes: const Value(4000),
              metaSealed: const Value('sealed'),
              metaHlc: const Value(created),
            ),
          );
    }
    await old.kvSet(KvKeys.lastOwnSeq, '12');
    await old.close();

    final db = LibraryDb(NativeDatabase(file));
    addTearDown(db.close);
    expect(
      (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
        'user_version',
      ),
      27,
    );
    expect(await db.kvGetInt(KvKeys.lastOwnSeq), 12);
    final plan = StorePlan(
      originId: 'library-1',
      libraryStores: const {'mirror-1'},
      usable: const {'dropbox-1'},
    );
    final placed = await db.placedFiles(plan.originId);
    expect([for (final f in placed) f.id]..sort(), ['a', 'b']);
    for (final f in placed) {
      expect(f.held(plan), {'library-1'});
      expect(f.wanted(plan), {'library-1', 'mirror-1'});
    }
    final holdings = await db.storeHoldings(plan.originId);
    expect(holdings['library-1']!.count, 2);
    expect(holdings['library-1']!.bytes, 8000);
    expect(holdings['mirror-1'], isNull);
    final index = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE name = 'file_stores_store'",
        )
        .get();
    expect(index, hasLength(1));
  });

  test('the upgrade to version 22 holds the queue of a device that joined a '
      'library for a look, and leaves the first device alone', () async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final dir = await Directory.systemTemp.createTemp('core_sync_review');
    addTearDown(() => dir.delete(recursive: true));
    const mac = 'aaaaaaaa-0000-4000-8000-000000000001';
    const phone = 'bbbbbbbb-0000-4000-8000-000000000002';
    String h(int wall, String node) =>
        '${wall.toString().padLeft(14, '0')}-0000-$node';

    Future<Set<String>> marked(String self) async {
      final file = File('${dir.path}/$self.db');
      final old = LibraryDb(NativeDatabase(file));
      await old.customStatement('DROP TABLE deleted_contents');
      await old.customStatement('ALTER TABLE source_items DROP COLUMN left_out');
      await old.customStatement('PRAGMA user_version = 21');
      await old.kvSet(KvKeys.deviceId, self);
      // The Mac made the library; the phone joined and uploaded later.
      await old
          .into(old.files)
          .insert(
            FilesCompanion.insert(
              id: 'from-mac',
              createdHlc: Value(h(1000, mac)),
            ),
          );
      await old
          .into(old.files)
          .insert(
            FilesCompanion.insert(
              id: 'from-phone',
              createdHlc: Value(h(2000, phone)),
            ),
          );
      // Each uploaded its own photo through the queue.
      await old.customStatement(
        'INSERT INTO source_items (source_kind, source_id, content_hash, '
        "file_id, backed_up_ms) VALUES ('android_asset', 'own', 'h', "
        "'${self == mac ? 'from-mac' : 'from-phone'}', 1)",
      );
      Future<int> row(String kind, String id, String status) =>
          old.into(old.uploadQueue).insert(
            UploadQueueCompanion.insert(
              sourceKind: kind,
              sourceId: id,
              collectionId: 'c',
              status: Value(status),
              createdMs: 1,
              updatedMs: 1,
            ),
          );
      final waiting = await row('android_asset', '1', UploadStatus.pending);
      final paused = await row('android_asset', '2', UploadStatus.uploading);
      final asked = await row('android_asset', '3', UploadStatus.pending);
      await old.kvSet('uploadExplicit:$asked', '1');
      final mid = await row('android_asset', '4', UploadStatus.pending);
      await old.kvSet('uploadState:$mid', '{"h":"x","x":true}');
      await row('android_asset', '5', UploadStatus.done);
      await row(kPlainFileSourceKind, '6', UploadStatus.pending);
      await old.close();

      final db = LibraryDb(NativeDatabase(file));
      addTearDown(db.close);
      expect(await rowCount(db, db.deletedContents), 0);
      expect(await db.leftOutCounts('android_asset'), isEmpty);
      final keys = await db
          .customSelect("SELECT key FROM kv WHERE key LIKE 'uploadReview:%'")
          .get();
      final out = {for (final k in keys) k.read<String>('key')};
      if (out.isNotEmpty) {
        expect(out, {'uploadReview:$waiting', 'uploadReview:$paused'});
      }
      return out;
    }

    expect(await marked(phone), hasLength(2));
    expect(await marked(mac), isEmpty);
  });

  test('the upgrade to version 6 fills positions from the metadata of real '
      'rows and leaves everything unusable out', () async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final dir = await Directory.systemTemp.createTemp('core_sync_positions');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/library.db');

    final old = _V1LibraryDb(NativeDatabase(file));
    await old.customStatement(
      'ALTER TABLE collections DROP COLUMN cover_file_id',
    );
    await old.customStatement('ALTER TABLE collections DROP COLUMN cover_hlc');
    await old.customStatement('DROP INDEX files_grid');
    await old.customStatement('DROP INDEX files_filters');
    await old.customStatement('DROP INDEX files_capture_source');
    await old.customStatement('DROP INDEX files_quarter_turns');
    await old.customStatement('DROP INDEX files_edited');
    await old.customStatement('ALTER TABLE files DROP COLUMN edit_json');
    await old.customStatement('ALTER TABLE files DROP COLUMN capture_source');
    await old.customStatement('ALTER TABLE files DROP COLUMN quarter_turns');
    await old.customStatement('DROP INDEX files_lat_lon');
    await old.customStatement('ALTER TABLE files DROP COLUMN lat');
    await old.customStatement('ALTER TABLE files DROP COLUMN lon');
    await old.customStatement('PRAGMA user_version = 5');
    Future<void> row(String id, String? meta) => old.customStatement(
      'INSERT INTO files (id, meta_json) VALUES (?, ?)',
      [id, meta],
    );
    // Metadata as MediaMetadata.toJson writes it, with the keys that matter.
    String photo(String position) =>
        '{"v":1,"fileName":"IMG_0001.jpg","mime":"image/jpeg","kind":"image",'
        '"sizeBytes":2500000,"contentHash":"abc","width":4032,"height":3024,'
        '"durationMs":null,"captureMs":1700000000000,"tzOffsetMin":120,'
        '"captureSource":"exif","cameraMake":"Google",$position}';
    await row('berlin', photo('"lat":52.52,"lon":13.405,"alt":34.5'));
    await row('whole', photo('"lat":-33,"lon":151'));
    await row('seam', photo('"lat":-17.5,"lon":-180'));
    await row('none', photo('"lat":null,"lon":null'));
    await row('zero', photo('"lat":0,"lon":0'));
    await row('equator', photo('"lat":0,"lon":13.4'));
    await row('lat-range', photo('"lat":91,"lon":13.4'));
    await row('lon-range', photo('"lat":52.5,"lon":-180.5'));
    await row('huge', photo('"lat":1e999,"lon":13.4'));
    await row('text', photo('"lat":"52.5","lon":"13.4"'));
    await row('half', photo('"lat":52.5'));
    await row('broken', '{"lat":52.5,"lon":');
    await row('skeleton', null);
    await old.close();

    final db = LibraryDb(NativeDatabase(file));
    addTearDown(db.close);
    Future<(double?, double?)> position(String id) async {
      final f = (await db.fileById(id))!;
      return (f.lat, f.lon);
    }

    expect(await position('berlin'), (52.52, 13.405));
    expect(await position('whole'), (-33.0, 151.0));
    expect(await position('seam'), (-17.5, -180.0));
    expect(await position('equator'), (0.0, 13.4));
    for (final id in const [
      'none',
      'zero',
      'lat-range',
      'lon-range',
      'huge',
      'text',
      'half',
      'broken',
      'skeleton',
    ]) {
      expect(await position(id), (null, null), reason: id);
    }
    final index = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE name = 'files_lat_lon'",
        )
        .get();
    expect(index, hasLength(1));
  });
}
