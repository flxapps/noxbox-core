import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import 'clip_queries.dart' show MlClips;
import 'index_encryption.dart';
import 'tables.dart';
import 'text_queries.dart' show createTextIndexSql;
import 'upload_operation_queries.dart' show groupUploadsIntoOperations;

part 'library_db.g.dart';

/// Fills `files.capture_source` and `files.quarter_turns` from the metadata JSON
/// of every row. `json_valid` sits in a `CASE` for the reason given below.
const String denormaliseOrganizingSql = '''
UPDATE files SET
  capture_source = CASE WHEN json_valid(meta_json)
    THEN json_extract(meta_json, '\$.captureSource') END,
  quarter_turns = CASE WHEN json_valid(meta_json)
      AND json_extract(meta_json, '\$.quarterTurns') IN (1, 2, 3)
    THEN json_extract(meta_json, '\$.quarterTurns') ELSE 0 END
WHERE meta_json IS NOT NULL
''';

/// Fills `files.lat` and `files.lon` from the metadata JSON of every row, with
/// the rule of [isMappableCoordinate]. `json_valid` sits in a `CASE` because
/// SQLite promises no order for `AND` terms and `json_type` raises on bad JSON.
const String denormalisePositionsSql = '''
UPDATE files SET
  lat = json_extract(meta_json, '\$.lat'),
  lon = json_extract(meta_json, '\$.lon')
WHERE id IN (
  SELECT id FROM (
    SELECT id,
      CASE WHEN json_valid(meta_json) THEN json_type(meta_json, '\$.lat') END
        AS lat_type,
      CASE WHEN json_valid(meta_json) THEN json_type(meta_json, '\$.lon') END
        AS lon_type,
      CASE WHEN json_valid(meta_json) THEN json_extract(meta_json, '\$.lat') END
        AS la,
      CASE WHEN json_valid(meta_json) THEN json_extract(meta_json, '\$.lon') END
        AS lo
    FROM files WHERE meta_json IS NOT NULL
  )
  WHERE lat_type IN ('real', 'integer') AND lon_type IN ('real', 'integer')
    AND abs(la) <= 90 AND abs(lo) <= 180 AND NOT (la = 0 AND lo = 0)
)
''';

/// Fills `files.edit_json` from the metadata JSON of the rows that may carry an
/// edit. Nested `CASE` for the reason given above.
const String denormaliseEditsSql = '''
UPDATE files SET
  edit_json = CASE WHEN json_valid(meta_json) THEN
    CASE WHEN json_type(meta_json, '\$.edit') = 'object'
      THEN json_extract(meta_json, '\$.edit') END
  END
WHERE meta_json IS NOT NULL AND meta_json LIKE '%"edit"%'
''';

/// The few files with an edit, which every thumbnail looks up by id.
const createEditedIndexSql =
    'CREATE INDEX IF NOT EXISTS files_edited ON files (id) '
    'WHERE edit_json IS NOT NULL';

const gridIndexName = 'files_grid';

/// The main timeline's rows in its order, with every column a cell needs, so a
/// re-read of a large library neither visits `files` nor sorts. SQLite takes
/// 8 ms instead of 94 for 50,000 rows of an encrypted index. The condition has
/// to read as the grid query's for the index to apply.
const createGridIndexSql =
    'CREATE INDEX IF NOT EXISTS $gridIndexName ON files '
    '(capture_ms DESC, id ASC, tz_offset_min, width, height, kind, '
    'duration_ms, favorite, trashed_ms) '
    'WHERE deleted_hlc IS NULL AND trashed_ms IS NULL '
    'AND meta_json IS NOT NULL '
    "AND created_hlc <> '' AND pair_role IS NULL "
    'AND archived = 0 AND hidden = 0';

const filterIndexName = 'files_filters';

/// The main timeline's rows in its order, with what a filter of a grid asks
/// about next to the grid's columns: camera make and model from the metadata,
/// whether the metadata names a Motion Photo's video (`ext.motionPhoto`), the
/// device whose `fileAdded` it was (the node of its HLC), position, pair and
/// file name. A filtered Photos then reads no row of `files`, and the
/// expressions have to read as the queries' own for SQLite to use the values
/// stored here: 85 to 110 ms for 16,000 rows of an encrypted index become 5 to
/// 9. The unfiltered grid stays on [gridIndexName], which this would make
/// wider.
const createFilterIndexSql =
    'CREATE INDEX IF NOT EXISTS $filterIndexName ON files '
    '(capture_ms DESC, id ASC, '
    "json_extract(meta_json, '\$.cameraMake'), "
    "json_extract(meta_json, '\$.cameraModel'), "
    "json_extract(meta_json, '\$.ext.motionPhoto.v'), "
    'substr(created_hlc, 21), lat, pair_id, file_name, '
    'tz_offset_min, width, height, kind, duration_ms, favorite, trashed_ms) '
    'WHERE deleted_hlc IS NULL AND trashed_ms IS NULL '
    'AND meta_json IS NOT NULL '
    "AND created_hlc <> '' AND pair_role IS NULL "
    'AND archived = 0 AND hidden = 0';

/// Files whose sealed metadata has not been opened, which every pull looks for.
/// Without it that look reads every row of a large library through the primary
/// key, 290 ms at 50,000 rows of an encrypted index, to find none. Nearly every
/// row is outside it, so it costs a write almost nothing.
const createUnopenedIndexSql =
    'CREATE INDEX IF NOT EXISTS files_unopened ON files (id) '
    'WHERE meta_json IS NULL AND deleted_hlc IS NULL';

/// Indexes of the tables that the upgrade steps to 7, 13 and 16 add. Drift's
/// `createTable` leaves a table's indexes out, so a database upgraded through
/// one of those steps lacks them. They are made up for on every open, where
/// each costs a look at the schema once it exists.
const List<String> _upgradeMissedIndexSql = [
  'CREATE INDEX IF NOT EXISTS faces_file_id ON faces (file_id)',
  'CREATE INDEX IF NOT EXISTS faces_cluster_id ON faces (cluster_id)',
  'CREATE INDEX IF NOT EXISTS thumb_pack_entries_pack '
      'ON thumb_pack_entries (pack_id, byte_offset)',
  'CREATE INDEX IF NOT EXISTS restore_items_job_status '
      'ON restore_items (job_id, status)',
];

/// Rows nobody has read yet, which the preparer looks for after every insert.
const createUnpreparedIndexSql =
    'CREATE INDEX IF NOT EXISTS upload_queue_unprepared ON upload_queue (id) '
    'WHERE prepared_ms IS NULL';

/// The few rows with parts in the bucket, among however many wait.
const createPartsIndexSql =
    'CREATE INDEX IF NOT EXISTS upload_queue_parts ON upload_queue (id) '
    'WHERE parts_json IS NOT NULL';

/// kv key marking a queue row whose content waits for a look before it goes
/// up, when the library does not hold it: `1` until the row is hashed, then
/// the content hash while it waits.
String reviewUploadKvKey(int queueId) => 'uploadReview:$queueId';

/// SQL for a queue row `q` that an explicit request queued: marked so, or with
/// that recorded in its upload state once it got that far.
const String explicitUploadRowSql =
    "(EXISTS (SELECT 1 FROM kv x WHERE x.key = 'uploadExplicit:' || q.id) "
    "OR EXISTS (SELECT 1 FROM kv x WHERE x.key = 'uploadState:' || q.id "
    "AND json_valid(x.value) AND json_extract(x.value, '\$.x') = 1))";

/// Source kinds of routine scans that a first scan asks about.
const List<String> kReviewedSourceKinds = [
  'android_asset',
  'macos_file',
  'apple_photo',
];

/// A HLC of a row of `files` this device did not write: its creation, or for a
/// tombstone its deletion. `?1` is this device's id.
const String _otherDeviceFileSql = """
  SELECT 1 FROM files
  WHERE COALESCE(NULLIF(created_hlc, ''), deleted_hlc) IS NOT NULL
    AND COALESCE(NULLIF(created_hlc, ''), deleted_hlc) NOT LIKE '%-' || ?1
    AND COALESCE(NULLIF(created_hlc, ''), deleted_hlc) < COALESCE(
      (SELECT MIN(h) FROM (
        SELECT created_hlc AS h FROM files WHERE created_hlc LIKE '%-' || ?1
        UNION ALL
        SELECT created_hlc AS h FROM collections
        WHERE created_hlc LIKE '%-' || ?1
      )),
      '~')
""";

/// Whether this device joined a library that held files before it: another
/// device wrote a file before this one wrote anything, or this installation
/// uploaded nothing yet while files of this device id are there, which is a
/// reinstall. A library this device created answers no. `?1` is this device's id.
const String joinedLibrarySql =
    """
SELECT EXISTS ($_otherDeviceFileSql) OR (
  NOT EXISTS (SELECT 1 FROM source_items)
  AND EXISTS (SELECT 1 FROM files WHERE created_hlc LIKE '%-' || ?1)
) AS joined
""";

/// Marks every open row of a routine scan that no explicit request queued, for
/// a device that joined its library.
final String markQueueForReviewSql =
    """
INSERT OR IGNORE INTO kv (key, value)
SELECT 'uploadReview:' || q.id, '1' FROM upload_queue q
WHERE q.status NOT IN ('done', 'duplicate')
  AND q.source_kind IN (${kReviewedSourceKinds.map((k) => "'$k'").join(', ')})
  AND NOT $explicitUploadRowSql
""";

/// Local library index. Holds wrapped keys and sealed blobs plus the
/// plaintext columns the UI queries; never a master or file key. On disk the
/// whole file is encrypted under a key derived from the master key, see
/// [prepareIndex].
@DriftDatabase(
  tables: [
    Files,
    Collections,
    FileCollections,
    Devices,
    SyncCursors,
    Outbox,
    Kv,
    UploadQueue,
    SourceItems,
    ThumbCache,
    UnknownOps,
    LibrarySettingRows,
    Faces,
    FaceScans,
    MlShards,
    MlTexts,
    Persons,
    FaceAssignments,
    NearHashes,
    NearDismissals,
    ThumbPackEntries,
    ThumbPackIndexes,
    UploadOperations,
    RestoreJobs,
    RestoreItems,
    MlClips,
    FileStores,
    PlacementRules,
    DeletedContents,
    LeavingCopies,
    DeviceRevocations,
  ],
)
class LibraryDb extends _$LibraryDb {
  LibraryDb(super.executor);

  /// Opens (or creates) the database file at [path] on a background isolate.
  /// With [hexKey] the file is encrypted under that key; without it the file
  /// is plain SQLite, which only an index that could not be migrated yet uses.
  LibraryDb.open(String path, {String? hexKey})
    : super(
        NativeDatabase.createInBackground(
          File(path),
          setup: indexSetup(hexKey),
        ),
      );

  /// Stands in while no key is available: holding it touches nothing on disk,
  /// and every query throws [LocalIndexClosed].
  LibraryDb.closed() : super(_ClosedExecutor());

  /// Private in-memory database, for tests and throwaway sessions.
  LibraryDb.memory() : super(NativeDatabase.memory());

  @override
  int get schemaVersion => 27;

  /// Each upgrade step only adds what its version introduced, so the rows a
  /// migration must keep (outbox, cursors, wrapped keys, HLC columns) are
  /// never rewritten.
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement(createGridIndexSql);
      await customStatement(createUnpreparedIndexSql);
      await customStatement(createPartsIndexSql);
      for (final statement in createTextIndexSql) {
        await customStatement(statement);
      }
      await customStatement(createUnopenedIndexSql);
      await customStatement(createEditedIndexSql);
      await customStatement(createFilterIndexSql);
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) await m.createTable(librarySettingRows);
      if (from < 3) {
        await m.addColumn(collections, collections.parentId);
        await m.addColumn(collections, collections.parentHlc);
      }
      if (from < 4) {
        await m.addColumn(files, files.pairId);
        await m.addColumn(files, files.pairRole);
        await m.createIndex(filesPairId);
        // Another device may have written these keys before this one upgraded.
        await customStatement(
          "UPDATE files SET pair_id = json_extract(meta_json, '\$.ext.livePairId'), "
          "pair_role = json_extract(meta_json, '\$.ext.pairRole') "
          'WHERE meta_json IS NOT NULL '
          "AND json_extract(meta_json, '\$.ext.livePairId') IS NOT NULL",
        );
      }
      if (from < 5) {
        await m.addColumn(uploadQueue, uploadQueue.preparedMs);
        await m.addColumn(uploadQueue, uploadQueue.captureMs);
        await m.addColumn(uploadQueue, uploadQueue.tzOffsetMin);
        await m.addColumn(uploadQueue, uploadQueue.width);
        await m.addColumn(uploadQueue, uploadQueue.height);
        await m.addColumn(uploadQueue, uploadQueue.mediaKind);
        await m.addColumn(uploadQueue, uploadQueue.durationMs);
        await m.addColumn(uploadQueue, uploadQueue.mime);
        await m.addColumn(uploadQueue, uploadQueue.captureSource);
        await m.addColumn(uploadQueue, uploadQueue.previewHidden);
      }
      if (from < 6) {
        await m.addColumn(files, files.lat);
        await m.addColumn(files, files.lon);
        await m.createIndex(filesLatLon);
        await customStatement(denormalisePositionsSql);
      }
      if (from < 7) {
        await m.createTable(faces);
        await m.createTable(faceScans);
        await m.createTable(mlShards);
        await m.createTable(persons);
        await m.createTable(faceAssignments);
      }
      if (from >= 7 && from < 8) {
        await m.addColumn(persons, persons.coverFaceId);
        await m.addColumn(persons, persons.coverHlc);
      }
      if (from < 9) {
        await m.addColumn(collections, collections.coverFileId);
        await m.addColumn(collections, collections.coverHlc);
      }
      if (from < 10) {
        await m.addColumn(files, files.captureSource);
        await m.addColumn(files, files.quarterTurns);
        await m.createIndex(filesCaptureSource);
        await m.createIndex(filesQuarterTurns);
        // Another device may have written these keys before this one upgraded.
        await customStatement(denormaliseOrganizingSql);
      }
      if (from < 11) {
        await m.createTable(nearHashes);
        await m.createTable(nearDismissals);
      }
      if (from < 12) await customStatement(createGridIndexSql);
      if (from < 13) {
        await m.createTable(thumbPackEntries);
        await m.createTable(thumbPackIndexes);
      }
      if (from < 14) {
        await customStatement(createUnpreparedIndexSql);
        await customStatement(createPartsIndexSql);
      }
      if (from < 15) {
        // One transaction, and safe to run again: the version is written after
        // all this, so a kill right before that repeats it. Grouping comes before
        // the indexes, so they are built once.
        await transaction(() async {
          await m.createTable(uploadOperations);
          final columns = await customSelect(
            "SELECT name FROM pragma_table_info('upload_queue') "
            "WHERE name = 'operation_id'",
          ).get();
          if (columns.isEmpty) {
            await m.addColumn(uploadQueue, uploadQueue.operationId);
          }
          for (final name in const [
            'upload_queue_status',
            'upload_queue_source',
            'upload_queue_collection',
            'upload_queue_operation',
          ]) {
            await customStatement('DROP INDEX IF EXISTS $name');
          }
          await groupUploadsIntoOperations(
            this,
            nowMs: DateTime.now().millisecondsSinceEpoch,
          );
          await m.createIndex(uploadQueueStatus);
          await m.createIndex(uploadQueueSource);
          await m.createIndex(uploadQueueCollection);
          await m.createIndex(uploadQueueOperation);
          // A queue from before Pause was remembered may have been paused on
          // purpose, and nothing can tell. Resume is one press; what a wrong
          // start would send to the bucket is not.
          await customStatement(
            'INSERT OR REPLACE INTO kv (key, value) '
            "SELECT 'uploadsPaused', '1' WHERE EXISTS (SELECT 1 FROM upload_queue "
            "WHERE status NOT IN ('done', 'duplicate', 'failed'))",
          );
        });
      }
      if (from < 16) {
        await m.createTable(restoreJobs);
        await m.createTable(restoreItems);
      }
      if (from < 17) {
        await m.createTable(mlTexts);
        for (final statement in createTextIndexSql) {
          await customStatement(statement);
        }
      }
      if (from < 18) await customStatement(createUnopenedIndexSql);
      if (from < 19) await m.createTable(mlClips);
      if (from < 20) {
        // Safe to run again, like the step to 15.
        final columns = await customSelect(
          "SELECT name FROM pragma_table_info('files') "
          "WHERE name = 'edit_json'",
        ).get();
        if (columns.isEmpty) await m.addColumn(files, files.editJson);
        // Another device may have written edits before this one upgraded.
        await customStatement(denormaliseEditsSql);
        await customStatement(createEditedIndexSql);
      }
      if (from < 21) {
        // Nothing to fill: no row means the original is where the library
        // was created, which is where every file of an older library is.
        await m.createTable(fileStores);
        await customStatement(
          'CREATE INDEX IF NOT EXISTS file_stores_store '
          'ON file_stores (store_id, present)',
        );
        await m.createTable(placementRules);
      }
      if (from < 22) {
        await m.createTable(deletedContents);
        // Safe to run again, like the step to 15.
        final columns = await customSelect(
          "SELECT name FROM pragma_table_info('source_items') "
          "WHERE name = 'left_out'",
        ).get();
        if (columns.isEmpty) await m.addColumn(sourceItems, sourceItems.leftOut);
        // What a device that joined a library queued before this build waits
        // for a look, as a first scan does from here on.
        final self = await customSelect(
          "SELECT value FROM kv WHERE key = 'deviceId'",
        ).getSingleOrNull();
        if (self != null) {
          final joined = await customSelect(
            joinedLibrarySql,
            variables: [Variable<String>(self.read<String>('value'))],
          ).getSingle();
          if (joined.read<bool>('joined')) {
            await customStatement(markQueueForReviewSql);
          }
        }
      }
      // Nothing to fill: a copy that should leave a store waits from the first
      // run of the move job that sees it.
      if (from < 23) await m.createTable(leavingCopies);
      if (from < 24) await customStatement(createFilterIndexSql);
      if (from < 26) {
        // Safe to run again, like the step to 15. Nothing to fill: keys are
        // pinned as records are read, and every device known so far counts
        // as seen before the first removal.
        final columns = {
          for (final row in await customSelect(
            "SELECT name FROM pragma_table_info('devices')",
          ).get())
            row.read<String>('name'),
        };
        for (final (name, column) in [
          ('sign_key', devices.signKey),
          ('signed_from_seq', devices.signedFromSeq),
          ('signed_since', devices.signedSince),
          ('first_seen_ms', devices.firstSeenMs),
          ('refused_batches', devices.refusedBatches),
          ('refused_records', devices.refusedRecords),
        ]) {
          if (!columns.contains(name)) await m.addColumn(devices, column);
        }
        await m.createTable(deviceRevocations);
      }
      // A filter index of versions 24 to 26 lacks the Motion Photo flag. An
      // index takes no new column, so it is built again.
      if (from >= 24 && from < 27) {
        await customStatement('DROP INDEX IF EXISTS $filterIndexName');
        await customStatement(createFilterIndexSql);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = OFF');
      await customStatement('PRAGMA journal_mode = WAL');
      // On macOS a plain fsync leaves data in the drive's cache, and a checkpoint
      // reordered by that cache can corrupt the file in a power cut. Only the
      // checkpoint pays for F_FULLFSYNC; commits stay on the normal fsync, so a
      // power cut can lose the newest commits but not the database.
      await customStatement('PRAGMA checkpoint_fullfsync = ON');
      for (final statement in _upgradeMissedIndexSql) {
        await customStatement(statement);
      }
    },
  );
}

class _ClosedExecutor extends QueryExecutor {
  @override
  SqlDialect get dialect => SqlDialect.sqlite;

  @override
  Future<bool> ensureOpen(QueryExecutorUser user) async =>
      throw const LocalIndexClosed();

  @override
  Future<List<Map<String, Object?>>> runSelect(
    String statement,
    List<Object?> args,
  ) async => throw const LocalIndexClosed();

  @override
  Future<int> runInsert(String statement, List<Object?> args) async =>
      throw const LocalIndexClosed();

  @override
  Future<int> runUpdate(String statement, List<Object?> args) async =>
      throw const LocalIndexClosed();

  @override
  Future<int> runDelete(String statement, List<Object?> args) async =>
      throw const LocalIndexClosed();

  @override
  Future<void> runCustom(String statement, [List<Object?>? args]) async =>
      throw const LocalIndexClosed();

  @override
  Future<void> runBatched(BatchedStatements statements) async =>
      throw const LocalIndexClosed();

  @override
  TransactionExecutor beginTransaction() => throw const LocalIndexClosed();

  @override
  QueryExecutor beginExclusive() => throw const LocalIndexClosed();
}
