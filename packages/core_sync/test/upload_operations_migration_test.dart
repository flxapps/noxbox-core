import 'dart:io';

import 'package:core_sync/core_sync.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:test/test.dart';

/// A queue as a build before operations left it: the wrong answer here reads as
/// a tidy list while a row went missing or sits under another import's Cancel.
void main() {
  test('rows of a version 14 queue group into one operation per source kind '
      'and top collection, and none is lost', () async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final dir = await Directory.systemTemp.createTemp('upload_ops_migration');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/library.db');

    final old = LibraryDb(NativeDatabase(file));
    Future<void> collection(
      String id, {
      String? parent,
      String? name,
      bool deleted = false,
    }) => old.customStatement(
      'INSERT INTO collections (id, kind, name, parent_id, created_hlc, '
      'deleted_hlc) VALUES (?, ?, ?, ?, ?, ?)',
      [id, kFileFolderCollectionKind, name, parent, 'h', deleted ? 'h2' : null],
    );
    await collection('dev', name: 'Dev-Archiv');
    await collection('dev/a', parent: 'dev', name: 'a');
    await collection('dev/a/b', parent: 'dev/a', name: 'b');
    await collection('other', name: 'Invoices');
    // A deleted folder has lost its name, not the path it was made for.
    await collection('gone', deleted: true);
    await collection('gone/x', parent: 'gone', deleted: true);
    await old.kvSet('sourceCollection:files:/Users/f/PyCharm', 'gone');
    await old.kvSet('sourceCollection:files:/Users/f/PyCharm/x', 'gone/x');

    var n = 0;
    Future<void> rows(
      String kind,
      String collection,
      int count, {
      String status = UploadStatus.pending,
      int createdMs = 1000,
    }) async {
      for (var i = 0; i < count; i++) {
        await old.customStatement(
          'INSERT INTO upload_queue (source_kind, source_id, display_name, '
          'size_bytes, collection_id, status, created_ms, updated_ms) '
          'VALUES (?, ?, ?, 10, ?, ?, ?, 1)',
          [kind, '/p/${n++}', 'f', collection, status, createdMs],
        );
      }
    }

    await rows(kPlainFileSourceKind, 'dev', 10, createdMs: 500);
    await rows(kPlainFileSourceKind, 'dev/a', 20);
    await rows(kPlainFileSourceKind, 'dev/a/b', 30);
    await rows(kPlainFileSourceKind, 'dev/a', 5, status: UploadStatus.done);
    await rows(kPlainFileSourceKind, 'dev/a', 2, status: UploadStatus.failed);
    // The same top collection from another source is another import.
    await rows('macos_file', 'dev/a', 7);
    await rows(kPlainFileSourceKind, 'other', 3);
    await rows(kPlainFileSourceKind, 'gone/x', 4);
    // A row whose collection nothing knows stands on its own.
    await rows('staged_file', 'never-seen', 6);
    final total = n;

    for (final index in const ['operation', 'status', 'source', 'collection']) {
      await old.customStatement('DROP INDEX upload_queue_$index');
    }
    await old.customStatement('DROP TABLE upload_operations');
    await old.customStatement(
      'ALTER TABLE upload_queue DROP COLUMN operation_id',
    );
    await old.customStatement('PRAGMA user_version = 14');
    await old.close();

    final db = LibraryDb(NativeDatabase(file));
    addTearDown(db.close);
    final count = await db
        .customSelect('SELECT COUNT(*) AS c FROM upload_queue')
        .getSingle();
    expect(count.read<int>('c'), total);
    final orphans = await db
        .customSelect(
          'SELECT COUNT(*) AS c FROM upload_queue WHERE operation_id IS NULL',
        )
        .getSingle();
    expect(orphans.read<int>('c'), 0);

    final ops = {
      for (final o in await db.uploadOperationSummaries())
        '${o.kind}/${o.name}': o,
    };
    expect(ops.keys.toSet(), {
      'files/Dev-Archiv',
      'watched/Dev-Archiv',
      'files/Invoices',
      'files/PyCharm',
      'drop/Dropped files',
    });
    final dev = ops['files/Dev-Archiv']!;
    expect(dev.waiting, 60);
    expect(dev.done, 5);
    expect(dev.failed, 2);
    expect(dev.bytesLeft, 620);
    expect(dev.createdMs, 500);
    expect(ops['watched/Dev-Archiv']!.waiting, 7);
    expect(ops['files/PyCharm']!.waiting, 4);
    expect(ops['drop/Dropped files']!.waiting, 6);

    // A queue left over from before this build does not start on its own.
    expect(await db.uploadsPaused(), isTrue);
  });
}
