import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:sqlite3/sqlite3.dart';

/// Thrown by every query on [LibraryDb.closed]: the session holds no key, so
/// the index is not open.
class LocalIndexClosed implements Exception {
  const LocalIndexClosed();

  @override
  String toString() => 'LocalIndexClosed';
}

/// The index exists but cannot be opened right now. Nothing on disk changed,
/// and the next attempt starts over. [reason] never carries a path or a key.
class IndexUnavailable implements Exception {
  const IndexUnavailable(this.reason);

  final String reason;

  @override
  String toString() => 'IndexUnavailable($reason)';
}

/// What [prepareIndex] did on the way to [PreparedIndex.path].
enum IndexOutcome {
  /// The encrypted file was there and opens, or none existed and it will be
  /// created on first use.
  ready,

  /// The plaintext file was encrypted during this call.
  migrated,

  /// Migration failed; the plaintext file is untouched and in use, and the
  /// next start tries again. [PreparedIndex.failure] says where it stopped.
  migrationFailed,

  /// This build's SQLite has no cipher, so the plaintext file stays in use.
  noCipher,

  /// The encrypted file does not open with this key. It was moved aside and a
  /// fresh index will be built from the bucket.
  movedAside,
}

class PreparedIndex {
  const PreparedIndex({
    required this.path,
    required this.hexKey,
    required this.outcome,
    this.failure,
    this.plaintextLeft = false,
  });

  final String path;

  /// Null while [path] is the plaintext file.
  final String? hexKey;
  final IndexOutcome outcome;

  /// Step and error type of a failed migration, safe to log.
  final String? failure;

  /// A verified encrypted file exists, but removing the plaintext files
  /// failed. The next start tries again.
  final bool plaintextLeft;
}

/// Where one installation keeps its index.
class IndexFiles {
  const IndexFiles({required this.plainPath, required this.encryptedPath});

  /// The file an unencrypted index lives in.
  final String plainPath;
  final String encryptedPath;

  /// Being written; means nothing after a crash and is deleted on sight.
  String get tempPath => '$encryptedPath.migrating';

  /// An encrypted file that did not open with the current key.
  String get asidePath => '$encryptedPath.unreadable';

  /// The plaintext index is still waiting for its migration. Only the
  /// foreground app migrates, and a process that opened the plaintext file
  /// would keep writing to it after the swap, so a background worker checks
  /// this and leaves the file alone.
  bool get awaitsMigration =>
      File(plainPath).existsSync() && !File(encryptedPath).existsSync();

  /// Removes every file of the index, in whichever state it is. The sign-out
  /// and library-switch paths call this with no connection open.
  void deleteAll() {
    for (final base in [plainPath, encryptedPath, tempPath, asidePath]) {
      _deleteWithSidecars(base);
    }
  }
}

const _sidecars = ['-wal', '-shm', '-journal'];
const _plainHeader = 'SQLite format 3';

void _deleteWithSidecars(String base) {
  for (final suffix in ['', ..._sidecars]) {
    final file = File('$base$suffix');
    if (file.existsSync()) file.deleteSync();
  }
}

/// Lowercase hex of a raw key, the form [prepareIndex] takes.
String indexKeyHex(Uint8List key) =>
    [for (final byte in key) byte.toRadixString(16).padLeft(2, '0')].join();

/// A raw key: SQLCipher skips PBKDF2, which would only slow every open down
/// for a key that already has full entropy.
String _keyLiteral(String hexKey) {
  if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(hexKey)) {
    throw ArgumentError('index key must be 32 bytes of lowercase hex');
  }
  return "x'$hexKey'";
}

/// For the `setup` of a connection, [hexKey] null for a plaintext file. Goes
/// through an isolate port, so it must close over nothing but the key.
void Function(Database) indexSetup(String? hexKey) {
  if (hexKey == null) return _waitForWriters;
  final pragma = 'PRAGMA key = "${_keyLiteral(hexKey)}"';
  return (db) {
    db.execute(pragma);
    _waitForWriters(db);
  };
}

/// The backup worker and the service open the index next to the app's own
/// connection. Without a timeout, a write that meets another one's lock fails
/// at once with `SQLITE_BUSY`; with it, it waits up to 5 s for the lock.
void _waitForWriters(Database db) => db.execute('PRAGMA busy_timeout = 5000');

/// Makes the index ready to open with [hexKey] and says which file to open.
/// Runs on its own isolate, since a migration is synchronous SQLite work.
///
/// With [allowMigration] false a plaintext index that still awaits migration
/// throws [IndexUnavailable] and a leftover plaintext file stays.
Future<PreparedIndex> prepareIndex(
  IndexFiles files,
  String hexKey, {
  bool allowMigration = true,
}) => Isolate.run(
  () => prepareIndexSync(files, hexKey, allowMigration: allowMigration),
);

/// Body of [prepareIndex].
///
/// The swap is one rename: the encrypted file only ever appears at its final
/// name after it has been verified, so its existence is the commit point.
/// Before the rename the plaintext file is complete and in charge, after it
/// the encrypted file is, and any plaintext remains are removed. A crash at
/// any step therefore leaves one usable database. There is no same-name swap
/// because a plaintext `-wal` next to the new file would be read as its log.
///
/// [checkpoint] is called with a step name between the steps of a migration.
PreparedIndex prepareIndexSync(
  IndexFiles files,
  String hexKey, {
  bool allowMigration = true,
  void Function(String step)? checkpoint,
}) {
  final literal = _keyLiteral(hexKey);
  final hasPlain = File(files.plainPath).existsSync();
  var hasEncrypted = File(files.encryptedPath).existsSync();

  if (!_cipherAvailable()) {
    if (hasEncrypted) throw const IndexUnavailable('no cipher in this build');
    return PreparedIndex(
      path: files.plainPath,
      hexKey: null,
      outcome: IndexOutcome.noCipher,
    );
  }
  if (allowMigration) _deleteWithSidecars(files.tempPath);

  var movedAside = false;
  if (hasEncrypted) {
    if (_opensWith(files.encryptedPath, literal)) {
      return PreparedIndex(
        path: files.encryptedPath,
        hexKey: hexKey,
        outcome: IndexOutcome.ready,
        plaintextLeft:
            hasPlain && allowMigration && !_removePlain(files, checkpoint),
      );
    }
    if (!allowMigration) throw const IndexUnavailable('key does not fit');
    _moveAside(files);
    hasEncrypted = false;
    movedAside = true;
  }
  if (!hasPlain) {
    return PreparedIndex(
      path: files.encryptedPath,
      hexKey: hexKey,
      outcome: movedAside ? IndexOutcome.movedAside : IndexOutcome.ready,
    );
  }
  if (!allowMigration) {
    throw const IndexUnavailable('plaintext index awaits migration');
  }

  final step = _Step(checkpoint);
  try {
    _encryptInto(files, literal, step);
    step('verified');
    final temp = File(files.tempPath);
    temp.openSync(mode: FileMode.append)
      ..flushSync()
      ..closeSync();
    step('synced');
    temp.renameSync(files.encryptedPath);
  } on Object catch (e) {
    try {
      _deleteWithSidecars(files.tempPath);
    } on FileSystemException {
      // The next start removes it first thing.
    }
    return PreparedIndex(
      path: files.plainPath,
      hexKey: null,
      outcome: IndexOutcome.migrationFailed,
      failure: '${step.last}: ${_describe(e)}',
    );
  }
  checkpoint?.call('renamed');
  return PreparedIndex(
    path: files.encryptedPath,
    hexKey: hexKey,
    outcome: IndexOutcome.migrated,
    plaintextLeft: !_removePlain(files, checkpoint),
  );
}

class _Step {
  _Step(this._checkpoint);

  final void Function(String)? _checkpoint;
  String last = 'start';

  void call(String name) {
    last = name;
    _checkpoint?.call(name);
  }
}

/// Exception messages from this path can quote a statement, and a statement
/// can hold the key, so only the type and the numeric code get out.
String _describe(Object e) => switch (e) {
  SqliteException(:final extendedResultCode) =>
    'SqliteException($extendedResultCode)',
  FileSystemException(:final osError) =>
    'FileSystemException(${osError?.errorCode})',
  _ => '${e.runtimeType}',
};

bool _cipherAvailable() {
  final db = sqlite3.openInMemory();
  try {
    return db.select('PRAGMA cipher_version').isNotEmpty;
  } finally {
    db.close();
  }
}

/// False when the file is not a database under this key. Everything else (a
/// busy file, a failing disk) says nothing about the key and throws
/// [IndexUnavailable], so it can never lead to moving a good file aside.
bool _opensWith(String path, String literal) {
  try {
    final db = sqlite3.open(path, mode: OpenMode.readWrite);
    try {
      db.execute('PRAGMA busy_timeout = 5000');
      db.execute('PRAGMA key = "$literal"');
      db.select('SELECT count(*) FROM sqlite_master');
      return true;
    } finally {
      db.close();
    }
  } on SqliteException catch (e) {
    if (e.resultCode == SqlError.SQLITE_NOTADB) return false;
    throw IndexUnavailable(_describe(e));
  }
}

void _moveAside(IndexFiles files) {
  _deleteWithSidecars(files.asidePath);
  for (final suffix in ['', ..._sidecars]) {
    final file = File('${files.encryptedPath}$suffix');
    if (file.existsSync()) file.renameSync('${files.asidePath}$suffix');
  }
}

/// False when a file could not be removed. Called only once a verified
/// encrypted file is in place. A leftover `-wal` is removed even when the
/// main file is already gone.
bool _removePlain(IndexFiles files, void Function(String)? checkpoint) {
  var removed = true;
  for (final suffix in ['', ..._sidecars]) {
    try {
      final file = File('${files.plainPath}$suffix');
      if (file.existsSync()) file.deleteSync();
      checkpoint?.call('removed$suffix');
    } on FileSystemException {
      removed = false;
    }
  }
  return removed;
}

/// Writes the encrypted copy to the temp path and verifies it twice: inside
/// the transaction that holds off writers to the source, and again over a new
/// connection, which is the one that proves the key opens the file.
void _encryptInto(IndexFiles files, String literal, _Step step) {
  final Map<String, int> counts;
  final int userVersion;
  // ATTACH inherits the open flags and has to create the temp file.
  final source = sqlite3.open(files.plainPath);
  try {
    source.execute('PRAGMA busy_timeout = 5000');
    source.execute('ATTACH DATABASE ? AS enc KEY ?', [files.tempPath, literal]);
    step('attached');
    source.execute('BEGIN IMMEDIATE');
    source.select("SELECT sqlcipher_export('enc')");
    step('exported');

    // sqlcipher_export leaves user_version at 0, and it is the schema version
    // of the index: drift would take the copy for an empty database and run
    // onCreate against tables that exist.
    userVersion = _pragmaInt(source, 'main.user_version');
    source.execute('PRAGMA enc.user_version = $userVersion');
    source.execute(
      'PRAGMA enc.application_id = '
      '${_pragmaInt(source, 'main.application_id')}',
    );

    _checkSameSchema(source);
    counts = _rowCounts(source, 'main');
    _checkCounts(_rowCounts(source, 'enc'), counts);
    source.execute('COMMIT');
    step('committed');
    source.execute('DETACH DATABASE enc');
  } finally {
    source.close();
  }
  step('source closed');

  final header = File(files.tempPath).openSync();
  try {
    final first = header.readSync(_plainHeader.length);
    if (String.fromCharCodes(first) == _plainHeader) {
      throw StateError('copy is not encrypted');
    }
  } finally {
    header.closeSync();
  }

  final copy = sqlite3.open(files.tempPath, mode: OpenMode.readWrite);
  try {
    copy.execute('PRAGMA key = "$literal"');
    final check = copy.select('PRAGMA quick_check');
    if (check.length != 1 || check.first.values.first != 'ok') {
      throw StateError('quick_check failed');
    }
    if (_pragmaInt(copy, 'main.user_version') != userVersion) {
      throw StateError('schema version differs');
    }
    _checkCounts(_rowCounts(copy, 'main'), counts);
  } finally {
    copy.close();
  }
}

int _pragmaInt(Database db, String name) =>
    db.select('PRAGMA $name').first.values.first as int;

String _quoted(String identifier) => '"${identifier.replaceAll('"', '""')}"';

/// Rows per table of schema [schema]. The internal tables are left out, apart
/// from `sqlite_sequence`, which AUTOINCREMENT ids depend on. So are virtual
/// tables, which have no pages of their own: an export only makes them known to
/// the next connection, and the shadow tables holding their data are counted.
Map<String, int> _rowCounts(Database db, String schema) {
  final tables = db.select(
    'SELECT name FROM $schema.sqlite_master '
    "WHERE type = 'table' AND rootpage != 0 "
    "AND (name NOT LIKE 'sqlite\\_%' ESCAPE '\\' OR name = 'sqlite_sequence')",
  );
  return {
    for (final row in tables)
      row['name'] as String:
          db
                  .select(
                    'SELECT count(*) AS n FROM '
                    '$schema.${_quoted(row['name'] as String)}',
                  )
                  .first['n']
              as int,
  };
}

void _checkCounts(Map<String, int> actual, Map<String, int> expected) {
  if (actual.length != expected.length) {
    throw StateError('table count differs');
  }
  for (final entry in expected.entries) {
    if (actual[entry.key] != entry.value) {
      throw StateError('row count differs');
    }
  }
}

void _checkSameSchema(Database db) {
  Set<String> schemaOf(String schema) => {
    for (final row in db.select(
      'SELECT type, name, tbl_name, sql FROM $schema.sqlite_master '
      "WHERE name NOT LIKE 'sqlite\\_%' ESCAPE '\\'",
    ))
      row.values.join('\u0000'),
  };
  final main = schemaOf('main');
  final copy = schemaOf('enc');
  if (main.length != copy.length || !main.containsAll(copy)) {
    throw StateError('schema differs');
  }
}
