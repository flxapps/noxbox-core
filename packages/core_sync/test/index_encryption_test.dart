import 'dart:io';

import 'package:core_sync/core_sync.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:test/test.dart';

void main() {
  test('migrating keeps the rows and the schema version, and drift then opens '
      'the encrypted file without running onCreate', () async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final dir = await Directory.systemTemp.createTemp('core_sync_index');
    addTearDown(() => dir.delete(recursive: true));
    final files = IndexFiles(
      plainPath: '${dir.path}/plain.sqlite',
      encryptedPath: '${dir.path}/enc.sqlite',
    );
    final hexKey = List.filled(32, 'ab').join();

    final plain = LibraryDb.open(files.plainPath);
    await plain.kvSet('marker', 'kept');
    final schemaVersion = plain.schemaVersion;
    await plain.close();

    final prepared = prepareIndexSync(files, hexKey);
    expect(prepared.outcome, IndexOutcome.migrated);
    expect(prepared.path, files.encryptedPath);
    expect(File(files.plainPath).existsSync(), isFalse);
    final header = String.fromCharCodes(
      File(files.encryptedPath).readAsBytesSync().sublist(0, 15),
    );
    expect(header, isNot('SQLite format 3'));

    final encrypted = LibraryDb.open(prepared.path, hexKey: prepared.hexKey);
    addTearDown(encrypted.close);
    expect(await encrypted.kvGet('marker'), 'kept');
    final version = await encrypted
        .customSelect('PRAGMA user_version')
        .getSingle();
    expect(version.read<int>('user_version'), schemaVersion);
  });
}
