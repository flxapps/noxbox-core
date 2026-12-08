import 'dart:math' as math;

import 'package:drift/drift.dart';

import 'face_queries.dart';
import 'library_db.dart';
import 'queries.dart';

/// What the content scan made of a file, one row per file and model version, also
/// when it could not make anything of it, so that file is not tried again. Local:
/// no op and no snapshot carries these, shards do. A row is never updated; it
/// stays until its file is gone for good.
@DataClassName('MlClipRow')
class MlClips extends Table {
  @override
  String get tableName => 'ml_clip';

  TextColumn get fileId => text()();
  IntColumn get version => integer()();

  /// One signed byte per dimension, each the component divided by [scale]. Null
  /// when the file could not be embedded.
  BlobColumn get vec => blob().nullable()();
  RealColumn get scale => real().withDefault(const Constant(0))();
  IntColumn get scannedMs => integer()();

  /// In a shard in the bucket, written here or read from there.
  BoolColumn get shipped => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {fileId, version};
}

/// One file's vector as it is stored and travels, [vec] null for a file the
/// model could not take.
typedef ClipFileVector = ({String fileId, Uint8List? vec, double scale});

/// A stored vector with the row it sits in, for loading the search index in
/// order.
typedef ClipIndexRow = ({
  int rowid,
  String fileId,
  Uint8List vec,
  double scale,
});

/// How far the content scan has come.
class ClipScanCounts {
  const ClipScanCounts(this.done, this.total);

  final int done;
  final int total;
}

/// Where the stored vectors stand, so a search index can tell whether it may
/// append what is new or has to load everything again.
class ClipIndexMark {
  const ClipIndexMark(this.count, this.maxRowid, this.removals);

  final int count;
  final int maxRowid;

  /// Goes up whenever rows go, since a new row may then reuse a row id.
  final int removals;

  @override
  bool operator ==(Object other) =>
      other is ClipIndexMark &&
      other.count == count &&
      other.maxRowid == maxRowid &&
      other.removals == removals;

  @override
  int get hashCode => Object.hash(count, maxRowid, removals);
}

const String _removalsKey = 'clipScan.removals';

extension ClipQueries on LibraryDb {
  /// Up to [limit] files without a row for [version], newest first. [skip] holds
  /// files that failed for a passing reason in this session.
  Future<List<String>> filesToEmbed(
    int version, {
    int limit = 50,
    Set<String> skip = const {},
  }) async {
    final rows = await customSelect(
      '''
      SELECT f.id AS id FROM files f
      WHERE $kScannableFilesSql
        AND NOT EXISTS (
          SELECT 1 FROM ml_clip c WHERE c.file_id = f.id AND c.version = ?
        )
      ORDER BY f.capture_ms DESC
      LIMIT ?
      ''',
      variables: [
        Variable.withInt(version),
        Variable.withInt(limit + skip.length),
      ],
    ).get();
    return [
      for (final r in rows)
        if (!skip.contains(r.read<String>('id'))) r.read<String>('id'),
    ].take(limit).toList();
  }

  /// Whether [fileId] is a file the scan takes and has no row yet.
  Future<bool> wantsClipEmbed(String fileId, int version) async {
    final rows = await customSelect(
      '''
      SELECT 1 FROM files f
      WHERE f.id = ? AND $kScannableFilesSql
        AND NOT EXISTS (
          SELECT 1 FROM ml_clip c WHERE c.file_id = f.id AND c.version = ?
        )
      ''',
      variables: [Variable.withString(fileId), Variable.withInt(version)],
    ).get();
    return rows.isNotEmpty;
  }

  /// One pass over `files`; the primary key of `ml_clip` holds the join to one
  /// row per file.
  Future<ClipScanCounts> clipScanCounts(int version) async {
    final row = await customSelect(
      '''
      SELECT count(*) AS total, count(c.file_id) AS done
      FROM files f
      LEFT JOIN ml_clip c ON c.file_id = f.id AND c.version = ?
      WHERE $kScannableFilesSql
      ''',
      variables: [Variable.withInt(version)],
    ).getSingle();
    return ClipScanCounts(row.read<int>('done'), row.read<int>('total'));
  }

  /// The first row for a file stays. A file with no vector goes into a shard
  /// too, so a device that does not scan knows it is through.
  Future<void> storeClipVector({
    required String fileId,
    required int version,
    required Uint8List? vec,
    required double scale,
  }) => into(mlClips).insert(
    MlClipsCompanion.insert(
      fileId: fileId,
      version: version,
      vec: Value(vec),
      scale: Value(vec == null ? 0 : scale),
      scannedMs: DateTime.now().millisecondsSinceEpoch,
    ),
    mode: InsertMode.insertOrIgnore,
  );

  /// What a shard of another device says, under the same rule.
  Future<void> storeShardClips(List<ClipFileVector> files, int version) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return batch((b) {
      b.insertAll(mlClips, [
        for (final f in files)
          MlClipsCompanion.insert(
            fileId: f.fileId,
            version: version,
            vec: Value(f.vec),
            scale: Value(f.vec == null ? 0 : f.scale),
            scannedMs: now,
            shipped: const Value(true),
          ),
      ], mode: InsertMode.insertOrIgnore);
    });
  }

  /// Rows not yet in a shard.
  Future<List<ClipFileVector>> unshippedClips(
    int version, {
    int limit = 1000,
  }) async {
    final rows =
        await (select(mlClips)
              ..where(
                (c) => c.version.equals(version) & c.shipped.equals(false),
              )
              ..limit(limit))
            .get();
    return [
      for (final r in rows) (fileId: r.fileId, vec: r.vec, scale: r.scale),
    ];
  }

  Future<void> markClipsShipped(List<String> fileIds, int version) =>
      transaction(() async {
        for (var i = 0; i < fileIds.length; i += 500) {
          final end = math.min(i + 500, fileIds.length);
          await (update(mlClips)..where(
                (c) =>
                    c.version.equals(version) &
                    c.fileId.isIn(fileIds.sublist(i, end)),
              ))
              .write(const MlClipsCompanion(shipped: Value(true)));
        }
      });

  /// Takes back rows a scan wrote, so those files are tried again.
  Future<void> forgetClips(List<String> fileIds, int version) =>
      transaction(() async {
        for (var i = 0; i < fileIds.length; i += 500) {
          final end = math.min(i + 500, fileIds.length);
          await (delete(mlClips)..where(
                (c) =>
                    c.version.equals(version) &
                    c.fileId.isIn(fileIds.sublist(i, end)),
              ))
              .go();
        }
        await _countRemoval();
      });

  /// Removes what is stored for files that are gone for good.
  Future<void> dropClipOfDeletedFiles() => transaction(() async {
    const gone =
        'SELECT c.rowid FROM ml_clip c JOIN files f ON f.id = c.file_id '
        'WHERE f.deleted_hlc IS NOT NULL';
    final any = await customSelect('$gone LIMIT 1').get();
    if (any.isEmpty) return;
    await customUpdate(
      'DELETE FROM ml_clip WHERE rowid IN ($gone)',
      updates: {mlClips},
      updateKind: UpdateKind.delete,
    );
    await _countRemoval();
  });

  Future<void> _countRemoval() async =>
      kvSet(_removalsKey, '${await kvGetInt(_removalsKey) + 1}');

  Future<ClipIndexMark> clipIndexMark(int version) async {
    final row = await customSelect(
      'SELECT count(*) AS n, COALESCE(max(rowid), 0) AS top FROM ml_clip '
      'WHERE version = ? AND vec IS NOT NULL',
      variables: [Variable.withInt(version)],
      readsFrom: {mlClips},
    ).getSingle();
    return ClipIndexMark(
      row.read<int>('n'),
      row.read<int>('top'),
      await kvGetInt(_removalsKey),
    );
  }

  /// Stored vectors in row order after [afterRowid], for a search index.
  Future<List<ClipIndexRow>> clipVectorsAfter(
    int version, {
    required int afterRowid,
    int limit = 2000,
  }) async {
    final rows = await customSelect(
      'SELECT rowid AS r, file_id, vec, scale FROM ml_clip '
      'WHERE version = ? AND vec IS NOT NULL AND rowid > ? '
      'ORDER BY rowid LIMIT ?',
      variables: [
        Variable.withInt(version),
        Variable.withInt(afterRowid),
        Variable.withInt(limit),
      ],
      readsFrom: {mlClips},
    ).get();
    return [
      for (final r in rows)
        (
          rowid: r.read<int>('r'),
          fileId: r.read<String>('file_id'),
          vec: r.read<Uint8List>('vec'),
          scale: r.read<double>('scale'),
        ),
    ];
  }
}
