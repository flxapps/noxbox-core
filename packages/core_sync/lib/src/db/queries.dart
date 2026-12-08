import 'dart:convert';
import 'dart:isolate';

import 'package:drift/drift.dart';

import '../collection_tree.dart';
import 'library_db.dart';
import 'media_rule.dart';
import '../pairing.dart';

/// SQL for a queue row that has not been cancelled. Whatever counts or takes rows
/// holds to this, so a cancel takes effect in one small commit, however many rows
/// are still to be removed afterwards.
const String kUploadNotCancelled =
    '(operation_id IS NULL OR operation_id NOT IN '
    '(SELECT id FROM upload_operations WHERE cancelled_ms IS NOT NULL))';

/// A JSON read shorter than this is parsed where it arrives: starting an isolate
/// costs more than a few hundred rows do.
const int _parseInlineChars = 100000;

Map<String, String> _decodeStatuses(String json) => {
  for (final r in (jsonDecode(json) as List).cast<List<dynamic>>())
    r[0] as String: r[1] as String,
};

/// The arrays of `_gridRowsAsJson`, in its column order.
List<GridFileRow> _gridRowsFromJson(String json) => [
  for (final r in (jsonDecode(json) as List).cast<List<dynamic>>())
    GridFileRow(
      id: r[0] as String,
      captureMs: (r[1] as num?)?.toInt() ?? 0,
      tzOffsetMin: (r[2] as num?)?.toInt(),
      width: (r[3] as num?)?.toInt() ?? 0,
      height: (r[4] as num?)?.toInt() ?? 0,
      isVideo: r[5] == 1,
      durationMs: (r[6] as num?)?.toInt(),
      favorite: r[7] == 1,
      trashedMs: (r[8] as num?)?.toInt(),
    ),
];

/// A function of its own, since a closure takes everything in its scope along
/// to the other isolate and a database does not travel.
Future<List<GridFileRow>> _gridRowsOffThread(String json) =>
    Isolate.run(() => _gridRowsFromJson(json));

/// Keys used in the `kv` table.
abstract final class KvKeys {
  static const deviceId = 'deviceId';
  static const libraryId = 'libraryId';
  static const lastSnapshotKey = 'lastSnapshotKey';
  static const opsSinceSnapshot = 'opsSinceSnapshot';

  /// Ops this device pushed since its last snapshot. A new device would read
  /// them one batch at a time, so they count towards the next snapshot too.
  static const ownOpsSinceSnapshot = 'ownOpsSinceSnapshot';
  static const newestAppliedHlc = 'newestAppliedHlc';

  /// Newest HLC applied from a batch another device wrote. Time-critical
  /// decisions (trash purge) use it to bound the local clock.
  static const newestRemoteHlc = 'newestRemoteHlc';
  static const lastOwnSeq = 'lastOwnSeq';

  /// Manifest key of a chunked snapshot being loaded, and the next chunk to
  /// apply. Set while the library tables hold only part of that snapshot.
  static const snapshotLoadKey = 'snapshotLoadKey';
  static const snapshotLoadNext = 'snapshotLoadNext';

  /// Local wall time of the last snapshot this device wrote.
  static const lastSnapshotMs = 'lastSnapshotMs';

  /// JSON list of file ids whose tombstone is applied but whose bucket
  /// objects still have to be removed.
  static const pendingPurges = 'pendingPurges';

  /// Local wall time of the last `devices/<id>` record write.
  static const deviceRecordWrittenMs = 'deviceRecordWrittenMs';

  /// Local wall time of the last pull run by the background worker.
  static const lastBackgroundPullMs = 'lastBackgroundPullMs';

  /// Local wall time of the janitor's last attempt on this device.
  static const lastJanitorMs = 'lastJanitorMs';

  /// `0` or `false` keeps the janitor from deleting anything on this
  /// device; absent or any other value leaves it on.
  static const janitorEnabled = 'janitorEnabled';

  /// `1` while the person has paused uploads on this device. It stays across
  /// restarts and every kind of drain, and is never synced.
  static const uploadsPaused = 'uploadsPaused';
}

/// Upload queue states.
abstract final class UploadStatus {
  static const pending = 'pending';
  static const hashing = 'hashing';
  static const encrypting = 'encrypting';
  static const uploading = 'uploading';
  static const done = 'done';
  static const duplicate = 'duplicate';
  static const failed = 'failed';

  /// Hashed, not in the library, and waiting for the person to say whether it
  /// goes up. No drain takes it; see `reviewUploadKvKey`.
  static const review = 'review';

  /// Its objects are with the system's background transfers (iOS), which
  /// upload them with the app suspended or closed. No drain takes it and no
  /// restart puts it back; the app returns it to [pending] once they report.
  static const background = 'background';
}

/// `upload_queue.capture_source` of a row whose source could not be read.
const kPreviewUnread = 'unread';

/// What a read of a waiting queue row found.
class PreparedUpload {
  const PreparedUpload({
    required this.id,
    required this.mintedFileId,
    required this.captureMs,
    this.tzOffsetMin,
    this.width = 0,
    this.height = 0,
    required this.mediaKind,
    this.durationMs,
    this.mime,
    this.captureSource,
    this.hidden = false,
  });

  final int id;

  /// Becomes the row's file id unless it has one already.
  final String mintedFileId;
  final int captureMs;
  final int? tzOffsetMin;
  final int width;
  final int height;
  final String mediaKind;
  final int? durationMs;
  final String? mime;
  final String? captureSource;
  final bool hidden;
}

/// How many queue rows of one source kind are in one status, and their bytes.
class UploadTally {
  const UploadTally({
    required this.sourceKind,
    required this.status,
    required this.count,
    required this.bytes,
  });

  final String sourceKind;
  final String status;
  final int count;
  final int bytes;
}

/// Rows waiting in the queue, summed without reading their other columns.
class UploadPendingBytes {
  const UploadPendingBytes({
    this.count = 0,
    this.bytes = 0,
    this.unknownSizes = 0,
    this.parts = 0,
    this.excluded = const {},
    this.largestBytes = 0,
    this.likelyDuplicateBytes = 0,
    this.likelyDuplicateIds = const {},
  });

  final int count;

  /// Sum of the sizes that are known.
  final int bytes;

  /// Rows without a size yet, as camera roll assets are until they are opened.
  final int unknownSizes;

  /// Multipart parts these rows already have in the bucket.
  final int parts;

  /// Rows left out of the sums because the caller holds them already.
  final Set<int> excluded;

  /// The size of the largest of these rows.
  final int largestBytes;

  /// Bytes of the rows that have the size of a file the library holds, and no
  /// parts in the bucket yet. Content of another size cannot be in the
  /// library, so the rest is sure to go up; these may turn out duplicates once
  /// hashed.
  final int likelyDuplicateBytes;

  /// The rows of [excluded] that have such a size.
  final Set<int> likelyDuplicateIds;
}

/// The columns the grid needs of a queue row waiting to upload. The row's name
/// and path stay in the database until the viewer asks for them.
class WaitingUpload {
  factory WaitingUpload.fromJsonRow(List<dynamic> r) => WaitingUpload(
    id: r[0] as int,
    status: r[1] as String,
    collectionId: r[2] as String,
    fileId: r[3] as String,
    captureMs: r[4] as int,
    tzOffsetMin: r[5] as int?,
    width: r[6] as int? ?? 0,
    height: r[7] as int? ?? 0,
    isVideo: r[8] == 1,
    durationMs: r[9] as int?,
  );

  const WaitingUpload({
    required this.id,
    required this.status,
    required this.collectionId,
    required this.fileId,
    required this.captureMs,
    this.tzOffsetMin,
    required this.width,
    required this.height,
    required this.isVideo,
    this.durationMs,
  });

  final int id;
  final String status;
  final String collectionId;
  final String fileId;
  final int captureMs;
  final int? tzOffsetMin;
  final int width;
  final int height;
  final bool isVideo;
  final int? durationMs;
}

/// How many files a collection shows and the newest of them.
class CollectionSummary {
  const CollectionSummary({required this.count, required this.newestFileId});

  final int count;
  final String? newestFileId;
}

/// The columns of a file row a grid cell needs. Leaving out `meta_json` and
/// the sealed blobs is what makes a re-read of a large library affordable.
class GridFileRow {
  const GridFileRow({
    required this.id,
    required this.captureMs,
    this.tzOffsetMin,
    required this.width,
    required this.height,
    required this.isVideo,
    this.durationMs,
    required this.favorite,
    this.trashedMs,
  });

  final String id;
  final int captureMs;
  final int? tzOffsetMin;
  final int width;
  final int height;
  final bool isVideo;
  final int? durationMs;
  final bool favorite;
  final int? trashedMs;
}

/// What the Review screen lists: files of the main timeline that an import
/// left unfinished.
enum ReviewFilter {
  /// The capture date says nothing about the capture, `CaptureSource.isGuess`.
  guessedDate,
  noLocation,

  /// In no user album. A device folder does not count as one.
  noAlbum,
}

/// How many files each [ReviewFilter] lists.
class ReviewCounts {
  const ReviewCounts({
    this.guessedDate = 0,
    this.noLocation = 0,
    this.noAlbum = 0,
  });

  final int guessedDate;
  final int noLocation;
  final int noAlbum;

  int of(ReviewFilter filter) => switch (filter) {
    ReviewFilter.guessedDate => guessedDate,
    ReviewFilter.noLocation => noLocation,
    ReviewFilter.noAlbum => noAlbum,
  };
}

/// The flags of one file an undo has to remember.
class FileFlags {
  const FileFlags({
    required this.favorite,
    required this.archived,
    required this.hidden,
    required this.trashed,
  });

  final bool favorite;
  final bool archived;
  final bool hidden;
  final bool trashed;
}

/// One file the map shows, in the order of [LibraryQueries.mapPointRows].
class MapPointRow {
  const MapPointRow(this.id, this.lat, this.lon);

  final String id;
  final double lat;
  final double lon;
}

/// Whether a position can stand for where a file was captured. Finite and in
/// range, and not exactly 0, 0, which is what cameras without a GPS fix write.
bool isMappableCoordinate(double lat, double lon) =>
    lat.abs() <= 90 && lon.abs() <= 180 && !(lat == 0 && lon == 0);

class StorageUsage {
  const StorageUsage({
    required this.fileCount,
    required this.imageCount,
    required this.videoCount,
    required this.trashedCount,
    required this.originalBytes,
    required this.thumbBytes,
  });

  final int fileCount;
  final int imageCount;
  final int videoCount;
  final int trashedCount;
  final int originalBytes;
  final int thumbBytes;

  int get totalBytes => originalBytes + thumbBytes;
}

/// What a group of files takes up in the bucket.
class UsageSlice {
  const UsageSlice({
    this.count = 0,
    this.originalBytes = 0,
    this.thumbBytes = 0,
  });

  final int count;
  final int originalBytes;
  final int thumbBytes;

  int get totalBytes => originalBytes + thumbBytes;

  UsageSlice operator +(UsageSlice other) => UsageSlice(
    count: count + other.count,
    originalBytes: originalBytes + other.originalBytes,
    thumbBytes: thumbBytes + other.thumbBytes,
  );
}

/// One source collection and everything filed under it, albums below it
/// included.
class SourceUsage {
  const SourceUsage({
    required this.collectionId,
    required this.name,
    required this.usage,
    this.videoBytes = 0,
  });

  final String collectionId;

  /// Null while the name is still sealed.
  final String? name;
  final UsageSlice usage;

  /// The part of [usage] that is videos, thumbnails included.
  final int videoBytes;
}

/// [StorageUsage] split two ways. Each split adds up to the same totals, since
/// every live file falls in exactly one slice of each, trashed files included:
/// they stay in the bucket until the purge.
class StorageBreakdown {
  const StorageBreakdown({
    required this.images,
    required this.videos,
    required this.otherKinds,
    required this.sources,
    required this.noSource,
    this.plainFiles = const UsageSlice(),
  });

  final UsageSlice images;
  final UsageSlice videos;

  /// Kinds this build has no slice for, and files whose metadata is still
  /// sealed.
  final UsageSlice otherKinds;

  /// Largest first.
  final List<SourceUsage> sources;

  /// Files whose collections lead to no source: only in plain albums, or in
  /// none that still exists.
  final UsageSlice noSource;

  /// What sits in the Files area, in place of a source.
  final UsageSlice plainFiles;
}

/// What became of the file behind a backed up source item.
enum SourcePresence { live, trashed, gone }

class SourceItemState {
  const SourceItemState({required this.fileId, required this.presence});

  final String? fileId;
  final SourcePresence presence;
}

/// Read and write helpers the UI and the pipelines use. Everything that
/// mutates library state (files, collections, memberships) goes through the
/// `Replicator`; these helpers only touch bookkeeping tables and read.
extension LibraryQueries on LibraryDb {
  // ---- files -------------------------------------------------------------

  Expression<bool> _visible($FilesTable f) =>
      f.deletedHlc.isNull() &
      f.trashedMs.isNull() &
      f.metaJson.isNotNull() &
      f.createdHlc.equals('').not() &
      f.pairRole.isNull() &
      mediaOnly(f);

  /// Files in the main grid, newest capture first. Hidden files never show
  /// here; archived ones only with [includeArchived].
  Stream<List<FileRow>> watchTimeline({bool includeArchived = false}) {
    final q = select(files)
      ..where((f) {
        var e = _visible(f) & f.hidden.equals(false);
        if (!includeArchived) e = e & f.archived.equals(false);
        return e;
      })
      ..orderBy([
        (f) => OrderingTerm.desc(f.captureMs),
        (f) => OrderingTerm.asc(f.id),
      ]);
    return q.watch();
  }

  /// The chosen cover of every collection, left out while that file is gone,
  /// out of the collection, trashed, archived or hidden.
  Future<Map<String, String>> chosenCovers() async {
    final q =
        selectOnly(collections).join([
            innerJoin(
              fileCollections,
              fileCollections.collectionId.equalsExp(collections.id) &
                  fileCollections.fileId.equalsExp(collections.coverFileId),
              useColumns: false,
            ),
            innerJoin(
              files,
              files.id.equalsExp(collections.coverFileId),
              useColumns: false,
            ),
          ])
          ..addColumns([collections.id, collections.coverFileId])
          ..where(
            fileCollections.removed.equals(false) &
                _visible(files) &
                files.archived.equals(false) &
                files.hidden.equals(false),
          );
    return {
      for (final r in await q.get())
        r.read(collections.id)!: r.read(collections.coverFileId)!,
    };
  }

  Stream<List<FileRow>> watchTrash() {
    final q = select(files)
      ..where(
        (f) =>
            f.deletedHlc.isNull() &
            f.trashedMs.isNotNull() &
            f.createdHlc.equals('').not() &
            f.pairRole.isNull(),
      )
      ..orderBy([
        (f) => OrderingTerm.desc(f.trashedMs),
        (f) => OrderingTerm.asc(f.id),
      ]);
    return q.watch();
  }

  /// The favorites the main timeline shows, newest capture first: archived and
  /// hidden ones stay out, as the grids drop them anyway. Read through the grid
  /// index, which carries `favorite`, so only the favorites' rows are visited.
  Future<List<FileRow>> favoriteFiles() async {
    final rows = await customSelect(
      'SELECT f.* FROM files f INDEXED BY $gridIndexName '
      'WHERE f.favorite = 1 AND $_gridVisible '
      'ORDER BY f.capture_ms DESC, f.id ASC',
      readsFrom: {files},
    ).get();
    return [for (final r in rows) files.map(r.data)];
  }

  static const _gridColumns =
      'f.id, f.capture_ms, f.tz_offset_min, f.width, f.height, f.kind, '
      'f.duration_ms, f.favorite, f.trashed_ms';
  static const _gridVisible = kGridVisibleSql;
  static const _gridVisibleOffTrashIndex = kGridVisibleOffTrashIndexSql;

  GridFileRow _gridRow(QueryRow row) {
    final d = row.data;
    return GridFileRow(
      id: d['id'] as String,
      captureMs: d['capture_ms'] as int? ?? 0,
      tzOffsetMin: d['tz_offset_min'] as int?,
      width: d['width'] as int? ?? 0,
      height: d['height'] as int? ?? 0,
      isVideo: d['kind'] == 'video',
      durationMs: d['duration_ms'] as int?,
      favorite: d['favorite'] == 1,
      trashedMs: d['trashed_ms'] as int?,
    );
  }

  /// The rows [select] gives, which has to name [_gridColumns] in that order,
  /// as one JSON string put together on the database isolate and parsed on a
  /// helper isolate when it is long. A list of rows would cost the UI isolate a
  /// pause per message at timeline size. The aggregate takes the rows in the
  /// order of the inner `ORDER BY`, which SQLite keeps for an aggregate other
  /// than `count`, `min` and `max`.
  Future<List<GridFileRow>> _gridRowsAsJson(
    String select, {
    List<Variable> variables = const [],
    required Set<ResultSetImplementation> readsFrom,
  }) async {
    final row = await customSelect(
      'SELECT json_group_array(json_array(id, capture_ms, tz_offset_min, '
      "width, height, kind = 'video', duration_ms, favorite, trashed_ms)) "
      'AS j FROM ($select)',
      variables: variables,
      readsFrom: readsFrom,
    ).getSingle();
    final json = row.read<String>('j');
    return json.length < _parseInlineChars
        ? _gridRowsFromJson(json)
        : _gridRowsOffThread(json);
  }

  /// The main timeline's rows, newest capture first, one read.
  Future<List<GridFileRow>> timelineGridRows() => _gridRowsAsJson(
    'SELECT $_gridColumns FROM files f INDEXED BY $gridIndexName '
    'WHERE $_gridVisible ORDER BY f.capture_ms DESC, f.id ASC',
    readsFrom: {files},
  );

  /// The rows of one collection, newest capture first, one read.
  Future<List<GridFileRow>> collectionGridRows(String collectionId) =>
      _gridRowsAsJson(
        'SELECT $_gridColumns FROM files f '
        'JOIN file_collections c ON c.file_id = f.id '
        'WHERE c.collection_id = ? AND c.removed = 0 AND $_gridVisible '
        'ORDER BY f.capture_ms DESC, f.id ASC',
        variables: [Variable<String>(collectionId)],
        readsFrom: {files, fileCollections},
      );

  /// Size and newest file of every collection, in one pass over the rows. SQLite
  /// takes the bare `f.id` from the row that holds the `MAX`. Only the files the
  /// collection's grid shows count, so a hidden or archived photo is neither
  /// the cover nor in the number.
  Future<Map<String, CollectionSummary>> collectionSummaries() async {
    final rows = await customSelect(
      'SELECT c.collection_id, COUNT(*) AS n, f.id, MAX(f.capture_ms) '
      'FROM file_collections c JOIN files f ON f.id = c.file_id '
      'WHERE c.removed = 0 AND $_gridVisible '
      'GROUP BY c.collection_id',
      readsFrom: {files, fileCollections},
    ).get();
    return {
      for (final r in rows)
        r.read<String>('collection_id'): CollectionSummary(
          count: r.read<int>('n'),
          newestFileId: r.read<String>('id'),
        ),
    };
  }

  /// The newest row of the main timeline, the first entry of the grid index.
  Future<String?> newestGridFileId() async {
    final row = await customSelect(
      'SELECT f.id FROM files f INDEXED BY $gridIndexName '
      'WHERE $_gridVisible ORDER BY f.capture_ms DESC, f.id ASC LIMIT 1',
      readsFrom: {files},
    ).getSingleOrNull();
    return row?.read<String>('id');
  }

  /// What the trash lists, as [watchTrash] sees it. Only the trashed rows'
  /// entries of `files_trashed_ms` are read; on its own SQLite takes
  /// `trashed_ms IS NOT NULL` for nearly every row and reads them all.
  Future<int> trashCount() async {
    final row = await customSelect(
      'SELECT COUNT(*) AS n FROM files f INDEXED BY files_trashed_ms '
      'WHERE f.deleted_hlc IS NULL AND f.trashed_ms IS NOT NULL '
      "AND f.created_hlc <> '' AND f.pair_role IS NULL",
      readsFrom: {files},
    ).getSingle();
    return row.read<int>('n');
  }

  /// The main timeline's rows with a position, newest capture first.
  Future<List<MapPointRow>> mapPointRows() async {
    final rows = await customSelect(
      'SELECT f.id, f.lat, f.lon FROM files f '
      'WHERE f.lat IS NOT NULL AND f.lon IS NOT NULL AND $_gridVisible '
      'ORDER BY f.capture_ms DESC, f.id ASC',
      readsFrom: {files},
    ).get();
    return [
      for (final r in rows)
        MapPointRow(
          r.data['id'] as String,
          (r.data['lat'] as num).toDouble(),
          (r.data['lon'] as num).toDouble(),
        ),
    ];
  }

  /// Changes whenever the result of [mapPointRows] does, and not for a
  /// favorite or any other write that leaves it alone. One row crosses from the
  /// database isolate instead of the whole list.
  Future<String> mapPointsFingerprint() async {
    final row = await customSelect(
      'SELECT COUNT(*) AS n, TOTAL(f.lat) AS la, TOTAL(f.lon) AS lo, '
      'TOTAL(f.capture_ms) AS c, TOTAL(f.rowid) AS r FROM files f '
      'WHERE f.lat IS NOT NULL AND f.lon IS NOT NULL AND $_gridVisible',
      readsFrom: {files},
    ).getSingle();
    final d = row.data;
    return '${d['n']}/${d['la']}/${d['lo']}/${d['c']}/${d['r']}';
  }

  /// The grid rows of [ids] the main timeline still shows, newest capture
  /// first. Unknown ids are skipped.
  Future<List<GridFileRow>> gridRowsByIds(List<String> ids) async {
    final out = <GridFileRow>[];
    for (final chunk in _chunks(ids)) {
      final marks = List.filled(chunk.length, '?').join(', ');
      final rows = await customSelect(
        'SELECT $_gridColumns FROM files f '
        'WHERE f.id IN ($marks) AND $_gridVisibleOffTrashIndex',
        variables: [for (final id in chunk) Variable<String>(id)],
        readsFrom: {files},
      ).get();
      out.addAll(rows.map(_gridRow));
    }
    out.sort((a, b) {
      final c = b.captureMs.compareTo(a.captureMs);
      return c != 0 ? c : a.id.compareTo(b.id);
    });
    return out;
  }

  /// The condition per filter. The sources are the guesses of
  /// `CaptureSource.isGuess`, which this package cannot import.
  static const _reviewGuessedDate =
      "f.capture_source IN ('fileMtime', 'importTime', 'estimated')";
  static const _reviewNoLocation = 'f.lat IS NULL';

  /// A folder imported on a desktop counts as an album, a folder of a phone's
  /// camera roll does not.
  static const _reviewNoAlbum =
      'NOT EXISTS (SELECT 1 FROM file_collections m '
      'JOIN collections c ON c.id = m.collection_id '
      "WHERE m.file_id = f.id AND m.removed = 0 AND (c.kind = 'album' OR "
      "(c.kind = 'source' AND EXISTS (SELECT 1 FROM devices d "
      'WHERE d.id = c.source_device_id '
      "AND d.platform IN ('macos', 'windows', 'linux')))) "
      'AND c.deleted_hlc IS NULL)';

  /// The main timeline's rows that [filter] lists, newest capture first.
  Future<List<GridFileRow>> reviewGridRows(ReviewFilter filter) async {
    final condition = switch (filter) {
      ReviewFilter.guessedDate => _reviewGuessedDate,
      ReviewFilter.noLocation => _reviewNoLocation,
      ReviewFilter.noAlbum => _reviewNoAlbum,
    };
    final rows = await customSelect(
      'SELECT $_gridColumns FROM files f WHERE $condition AND $_gridVisible '
      'ORDER BY f.capture_ms DESC, f.id ASC',
      readsFrom: {files, fileCollections, collections},
    ).get();
    return [for (final r in rows) _gridRow(r)];
  }

  /// All three counts in one pass over `files`.
  Future<ReviewCounts> reviewCounts() async {
    final row = await customSelect(
      'SELECT COALESCE(SUM($_reviewGuessedDate), 0) AS guessed, '
      'COALESCE(SUM($_reviewNoLocation), 0) AS no_location, '
      'COALESCE(SUM($_reviewNoAlbum), 0) AS no_album '
      'FROM files f WHERE $_gridVisible',
      readsFrom: {files, fileCollections, collections},
    ).getSingle();
    return ReviewCounts(
      guessedDate: row.read<int>('guessed'),
      noLocation: row.read<int>('no_location'),
      noAlbum: row.read<int>('no_album'),
    );
  }

  /// The flags of those [ids] that have a row.
  Future<Map<String, FileFlags>> fileFlags(List<String> ids) async {
    final out = <String, FileFlags>{};
    for (final chunk in _chunks(ids)) {
      final marks = List.filled(chunk.length, '?').join(', ');
      final rows = await customSelect(
        'SELECT id, favorite, archived, hidden, trashed_ms FROM files '
        'WHERE id IN ($marks)',
        variables: [for (final id in chunk) Variable<String>(id)],
        readsFrom: {files},
      ).get();
      for (final r in rows) {
        final d = r.data;
        out[d['id'] as String] = FileFlags(
          favorite: d['favorite'] == 1,
          archived: d['archived'] == 1,
          hidden: d['hidden'] == 1,
          trashed: d['trashed_ms'] != null,
        );
      }
    }
    return out;
  }

  /// Those of [ids] the library no longer holds: tombstoned, or never known here.
  Future<Set<String>> goneFiles(List<String> ids) async {
    final live = <String>{};
    for (final chunk in _chunks(ids)) {
      final marks = List.filled(chunk.length, '?').join(', ');
      final rows = await customSelect(
        'SELECT id FROM files WHERE id IN ($marks) AND deleted_hlc IS NULL',
        variables: [for (final id in chunk) Variable<String>(id)],
        readsFrom: {files},
      ).get();
      live.addAll(rows.map((r) => r.data['id'] as String));
    }
    return {
      for (final id in ids)
        if (!live.contains(id)) id,
    };
  }

  /// Every file turned away from how it was stored, with its quarter turns.
  /// Nearly always a small part of the library, read through the column's index.
  Future<Map<String, int>> quarterTurnsOfFiles() async {
    final rows = await customSelect(
      'SELECT id, quarter_turns FROM files WHERE quarter_turns > 0',
      readsFrom: {files},
    ).get();
    return {
      for (final r in rows)
        r.data['id'] as String: r.data['quarter_turns'] as int,
    };
  }

  /// Every file with an edit, by id, with the `edit` of its metadata as JSON
  /// text. Read through `files_edited`, which holds only those rows.
  Future<Map<String, String>> editsOfFiles() async {
    final rows = await customSelect(
      'SELECT id, edit_json FROM files '
      'WHERE edit_json IS NOT NULL AND deleted_hlc IS NULL',
      readsFrom: {files},
    ).get();
    return {
      for (final r in rows)
        r.data['id'] as String: r.data['edit_json'] as String,
    };
  }

  /// The tags on [ids] with how many of them carry each, most used first.
  Future<Map<String, int>> tagCounts(List<String> ids) async {
    final counts = <String, int>{};
    for (final chunk in _chunks(ids)) {
      final marks = List.filled(chunk.length, '?').join(', ');
      final rows = await customSelect(
        'SELECT t.value AS tag, COUNT(*) AS n FROM files f, '
        "json_each(f.meta_json, '\$.tags') t "
        'WHERE f.id IN ($marks) AND f.meta_json IS NOT NULL GROUP BY t.value',
        variables: [for (final id in chunk) Variable<String>(id)],
        readsFrom: {files},
      ).get();
      for (final r in rows) {
        final tag = r.data['tag'];
        if (tag is! String) continue;
        counts[tag] = (counts[tag] ?? 0) + (r.data['n'] as int);
      }
    }
    final ordered = counts.entries.toList()
      ..sort((a, b) {
        final c = b.value.compareTo(a.value);
        return c != 0 ? c : a.key.compareTo(b.key);
      });
    return Map.fromEntries(ordered);
  }

  /// Which of [ids] have a row in `files`, tombstones included.
  Future<Set<String>> knownFileIds(Iterable<String> ids) async {
    final found = <String>{};
    for (final chunk in _chunks(ids.toList(growable: false))) {
      final q = selectOnly(files)
        ..addColumns([files.id])
        ..where(files.id.isIn(chunk));
      for (final row in await q.get()) {
        found.add(row.read(files.id)!);
      }
    }
    return found;
  }

  Future<FileRow?> fileById(String id) =>
      (select(files)..where((f) => f.id.equals(id))).getSingleOrNull();

  /// A library file with this content hash that is not permanently deleted
  /// (trashed files still count, so a re-import of a trashed photo is a
  /// duplicate until the trash is purged). A file in the Files area does not
  /// count, or the photo would never reach the timeline.
  Future<FileRow?> findByContentHash(String hash) =>
      (select(files)
            ..where(
              (f) =>
                  f.contentHash.equals(hash) &
                  f.deletedHlc.isNull() &
                  mediaOnly(f),
            )
            ..limit(1))
          .getSingleOrNull();

  /// [findByContentHash] within the Files area.
  Future<FileRow?> findPlainFileByContentHash(String hash) =>
      (select(files)
            ..where(
              (f) =>
                  f.contentHash.equals(hash) &
                  f.deletedHlc.isNull() &
                  f.kind.equals(kPlainFileKind),
            )
            ..limit(1))
          .getSingleOrNull();

  /// The counts are the items a person sees, so a companion adds none; the
  /// bytes are what the bucket holds, so it adds those.
  Future<StorageUsage> storageUsage() async {
    final f = files;
    final live = f.deletedHlc.isNull() & f.createdHlc.equals('').not();
    final shown = f.pairRole.isNull();
    final all = f.id.count(filter: shown);
    final images = f.id.count(filter: shown & f.kind.equals('image'));
    final videos = f.id.count(filter: shown & f.kind.equals('video'));
    final trashed = f.id.count(filter: shown & f.trashedMs.isNotNull());
    final q = selectOnly(f)
      ..addColumns([
        all,
        f.originalBytes.sum(),
        (f.thumbSBytes + f.thumbLBytes).sum(),
        images,
        videos,
        trashed,
      ])
      ..where(live);
    final row = await q.getSingle();
    return StorageUsage(
      fileCount: row.read(all) ?? 0,
      originalBytes: row.read(f.originalBytes.sum()) ?? 0,
      thumbBytes: row.read((f.thumbSBytes + f.thumbLBytes).sum()) ?? 0,
      imageCount: row.read(images) ?? 0,
      videoCount: row.read(videos) ?? 0,
      trashedCount: row.read(trashed) ?? 0,
    );
  }

  /// Splits the live files by kind and by source collection.
  ///
  /// A file can be in several collections and counts once: under its primary
  /// collection while it is still a member of it, otherwise under the member
  /// collection with the lowest id, so every device splits alike. From there
  /// [CollectionTree] leads upwards, and the highest source on the way is where
  /// the file goes.
  Future<StorageBreakdown> storageBreakdown() async {
    final rows = await customSelect(
      '''
      SELECT
        (SELECT m.collection_id
           FROM file_collections m
           JOIN collections c ON c.id = m.collection_id
          WHERE m.file_id = f.id
            AND m.removed = 0
            AND c.deleted_hlc IS NULL
            AND c.created_hlc <> ''
          ORDER BY m.collection_id IS f.primary_collection_id DESC,
                   m.collection_id
          LIMIT 1) AS collection_id,
        f.kind AS kind,
        COUNT(CASE WHEN f.pair_role IS NULL THEN 1 END) AS files,
        SUM(f.original_bytes) AS original_bytes,
        SUM(f.thumb_s_bytes + f.thumb_l_bytes) AS thumb_bytes
      FROM files f
      WHERE f.deleted_hlc IS NULL AND f.created_hlc <> ''
      GROUP BY collection_id, kind
      ''',
      readsFrom: {files, fileCollections, collections},
    ).get();

    final all = await select(collections).get();
    final byId = {for (final c in all) c.id: c};
    final tree = CollectionTree(all);
    String? sourceOf(String? id) {
      if (id == null || !byId.containsKey(id)) return null;
      for (final node in [...tree.ancestorsOf(id), id]) {
        if (byId[node]!.kind == 'source') return node;
      }
      return null;
    }

    var images = const UsageSlice();
    var videos = const UsageSlice();
    var otherKinds = const UsageSlice();
    var noSource = const UsageSlice();
    var plainFiles = const UsageSlice();
    final bySource = <String, UsageSlice>{};
    final videoBytes = <String, int>{};
    for (final row in rows) {
      final slice = UsageSlice(
        count: row.read<int>('files'),
        originalBytes: row.read<int>('original_bytes'),
        thumbBytes: row.read<int>('thumb_bytes'),
      );
      switch (row.readNullable<String>('kind')) {
        case 'image':
          images += slice;
        case 'video':
          videos += slice;
        default:
          otherKinds += slice;
      }
      if (row.readNullable<String>('kind') == kPlainFileKind) {
        plainFiles += slice;
        continue;
      }
      final source = sourceOf(row.readNullable<String>('collection_id'));
      if (source == null) {
        noSource += slice;
      } else {
        bySource[source] = (bySource[source] ?? const UsageSlice()) + slice;
        if (row.readNullable<String>('kind') == 'video') {
          videoBytes[source] = (videoBytes[source] ?? 0) + slice.totalBytes;
        }
      }
    }
    final sources =
        [
          for (final e in bySource.entries)
            SourceUsage(
              collectionId: e.key,
              name: byId[e.key]!.name,
              usage: e.value,
              videoBytes: videoBytes[e.key] ?? 0,
            ),
        ]..sort((a, b) {
          final bySize = b.usage.totalBytes.compareTo(a.usage.totalBytes);
          return bySize != 0
              ? bySize
              : a.collectionId.compareTo(b.collectionId);
        });
    return StorageBreakdown(
      images: images,
      videos: videos,
      otherKinds: otherKinds,
      sources: sources,
      noSource: noSource,
      plainFiles: plainFiles,
    );
  }

  /// Companions of [fileId] that are not deleted, by id. Empty for a file that
  /// is itself a companion or has no pair. Reads the pair from the database, so
  /// a delete has to ask before it writes the tombstone.
  Future<List<String>> companionsOf(
    String fileId, {
    CompanionKeep keepFor = CompanionKeep.never,
  }) async {
    final file = await fileById(fileId);
    final pair = file?.pairId;
    if (file == null || pair == null || file.pairRole != null) return const [];
    final rows = await (select(
      files,
    )..where((f) => f.pairId.equals(pair) & f.deletedHlc.isNull())).get();
    final others = rows.where(
      (r) => r.id != fileId && r.pairRole == null && r.createdHlc.isNotEmpty,
    );
    final kept = switch (keepFor) {
      CompanionKeep.never => false,
      CompanionKeep.liveOther => others.any((r) => r.trashedMs == null),
      CompanionKeep.anyOther => others.isNotEmpty,
    };
    if (kept) return const [];
    return [
      for (final r in rows)
        if (r.pairRole != null) r.id,
    ];
  }

  /// The companion of [fileId] with [role], while it exists and has its
  /// metadata. Its own trash flag does not count: two devices trashing and
  /// restoring at once can leave it out of step with the file it belongs to.
  Stream<String?> watchCompanion(String fileId, String role) => customSelect(
    'SELECT c.id FROM files f JOIN files c ON c.pair_id = f.pair_id '
    'WHERE f.id = ? AND f.pair_role IS NULL AND c.pair_role = ? '
    'AND c.deleted_hlc IS NULL AND c.meta_json IS NOT NULL '
    'ORDER BY c.id LIMIT 1',
    variables: [Variable<String>(fileId), Variable<String>(role)],
    readsFrom: {files},
  ).watch().map((rows) => rows.isEmpty ? null : rows.first.read<String>('id'));

  /// Live files (not tombstoned, base op seen).
  Future<int> liveFileCount() async {
    final q = selectOnly(files)
      ..addColumns([files.id.count()])
      ..where(files.deletedHlc.isNull() & files.createdHlc.equals('').not());
    return (await q.getSingle()).read(files.id.count()) ?? 0;
  }

  /// Memberships of a file that are currently active.
  Future<List<FileCollectionRow>> membershipsOf(String fileId) => (select(
    fileCollections,
  )..where((m) => m.fileId.equals(fileId) & m.removed.equals(false))).get();

  /// The membership row of a file in a collection, also one marked removed.
  Future<FileCollectionRow?> membershipRow(
    String fileId,
    String collectionId,
  ) =>
      (select(fileCollections)..where(
            (m) =>
                m.fileId.equals(fileId) & m.collectionId.equals(collectionId),
          ))
          .getSingleOrNull();

  // ---- collections -------------------------------------------------------

  Future<CollectionRow?> collectionById(String id) =>
      (select(collections)..where((c) => c.id.equals(id))).getSingleOrNull();

  /// Plaintext names of every collection whose name has been decrypted, by
  /// id. Deleted collections are included so a queue row that still points
  /// at one can be labelled.
  Stream<Map<String, String>> watchCollectionNames() =>
      select(collections)
          .watch()
          .map((rows) => {for (final r in rows) r.id: ?r.name});

  // ---- upload queue ------------------------------------------------------

  Future<bool> uploadsPaused() async =>
      await kvGet(KvKeys.uploadsPaused) != null;

  Future<void> setUploadsPaused(bool paused) => paused
      ? kvSet(KvKeys.uploadsPaused, '1')
      : kvDelete(KvKeys.uploadsPaused);

  Future<int> enqueueUpload({
    required String sourceKind,
    required String sourceId,
    required String displayName,
    required int sizeBytes,
    required String collectionId,
    required int nowMs,
  }) => into(uploadQueue).insert(
    UploadQueueCompanion.insert(
      sourceKind: sourceKind,
      sourceId: sourceId,
      displayName: Value(displayName),
      sizeBytes: Value(sizeBytes),
      collectionId: collectionId,
      createdMs: nowMs,
      updatedMs: nowMs,
    ),
  );

  Future<UploadQueueRow?> uploadById(int id) =>
      (select(uploadQueue)..where((u) => u.id.equals(id))).getSingleOrNull();

  Stream<List<UploadQueueRow>> watchUploadQueue({List<String>? statuses}) {
    final q = select(uploadQueue)..orderBy([(u) => OrderingTerm.asc(u.id)]);
    if (statuses != null) q.where((u) => u.status.isIn(statuses));
    return q.watch();
  }

  /// Puts every failed row back to pending with a clean attempt counter so
  /// the worker tries it again from the step it stopped at.
  Future<int> requeueFailedUploads({required int nowMs}) =>
      (update(
        uploadQueue,
      )..where((u) => u.status.equals(UploadStatus.failed))).write(
        UploadQueueCompanion(
          status: const Value(UploadStatus.pending),
          attempts: const Value(0),
          lastError: const Value(null),
          updatedMs: Value(nowMs),
        ),
      );

  Future<int> countUploads(String status) async {
    final q = selectOnly(uploadQueue)
      ..addColumns([uploadQueue.id.count()])
      ..where(
        uploadQueue.status.equals(status) &
            const CustomExpression<bool>(kUploadNotCancelled),
      );
    return (await q.getSingle()).read(uploadQueue.id.count()) ?? 0;
  }

  /// The queue counted by source kind and status, without reading its rows.
  Future<List<UploadTally>> uploadTallies() async {
    final rows = await customSelect(
      'SELECT source_kind, status, COUNT(*) AS n, '
      'COALESCE(SUM(size_bytes), 0) AS bytes FROM upload_queue '
      'WHERE $kUploadNotCancelled GROUP BY source_kind, status',
      readsFrom: {uploadQueue, uploadOperations},
    ).get();
    return [
      for (final r in rows)
        UploadTally(
          sourceKind: r.read<String>('source_kind'),
          status: r.read<String>('status'),
          count: r.read<int>('n'),
          bytes: r.read<int>('bytes'),
        ),
    ];
  }

  /// `[status, source_kind, source_id]` of every row of [kinds], as one JSON
  /// string put together on the database isolate. A list of rows would cost the
  /// isolate that reads it a pause per message, so whoever walks a whole table
  /// parses this on a helper isolate.
  Future<String> stagedUploadRowsJson({required List<String> kinds}) async {
    final row = await customSelect(
      'SELECT json_group_array(json_array(status, source_kind, source_id)) AS j '
      'FROM upload_queue '
      'WHERE source_kind IN (${List.filled(kinds.length, '?').join(', ')})',
      variables: [for (final k in kinds) Variable<String>(k)],
      readsFrom: {uploadQueue},
    ).getSingle();
    return row.read<String>('j');
  }

  /// Rows waiting, without those in [exclude], from the status index alone.
  Future<int> uploadPendingCount({Set<int> exclude = const {}}) async {
    final count = uploadQueue.id.count();
    final q = selectOnly(uploadQueue)
      ..addColumns([count])
      ..where(
        uploadQueue.status.equals(UploadStatus.pending) &
            uploadQueue.id.isNotIn(exclude) &
            const CustomExpression<bool>(kUploadNotCancelled),
      );
    return (await q.getSingle()).read(count) ?? 0;
  }

  /// Sums over the waiting rows, without those in [exclude]. Answered by the
  /// status index, plus the few rows that have parts in the bucket.
  Future<UploadPendingBytes> uploadPendingBytes({
    Set<int> exclude = const {},
  }) async {
    final ids = exclude.toList();
    final notIn =
        'AND $kUploadNotCancelled '
        '${ids.isEmpty ? '' : 'AND id NOT IN (${List.filled(ids.length, '?').join(', ')}) '}';
    final variables = <Variable<Object>>[
      Variable<String>(UploadStatus.pending),
      for (final id in ids) Variable<int>(id),
    ];
    final row = await customSelect(
      'SELECT COUNT(*) AS n, COALESCE(SUM(size_bytes), 0) AS bytes, '
      'COALESCE(SUM(size_bytes <= 0), 0) AS unknown_sizes, '
      'COALESCE(MAX(size_bytes), 0) AS largest '
      'FROM upload_queue WHERE status = ? $notIn',
      variables: variables,
      readsFrom: {uploadQueue},
    ).getSingle();
    final parts = await customSelect(
      'SELECT COALESCE(SUM(json_array_length(parts_json)), 0) AS parts '
      'FROM upload_queue WHERE parts_json IS NOT NULL AND status = ? $notIn',
      variables: variables,
      readsFrom: {uploadQueue},
    ).getSingle();
    // The waiting rows and those of [exclude] in one statement, since the
    // list of library sizes is a read of every row of `files`.
    final inExcluded = ids.isEmpty
        ? null
        : 'id IN (${List.filled(ids.length, '?').join(', ')})';
    final likely = await customSelect(
      'SELECT COALESCE(SUM(CASE WHEN status = ? $notIn THEN size_bytes END), 0) '
      'AS bytes, group_concat(CASE WHEN ${inExcluded ?? '0'} THEN id END) '
      'AS ids FROM upload_queue WHERE parts_json IS NULL AND $_librarySize '
      'AND (status = ?${inExcluded == null ? '' : ' OR $inExcluded'})',
      variables: [
        ...variables,
        for (final id in ids) Variable<int>(id),
        Variable<String>(UploadStatus.pending),
        for (final id in ids) Variable<int>(id),
      ],
      readsFrom: {uploadQueue, uploadOperations, files},
    ).getSingle();
    final likelyIds = {
      for (final id in likely.readNullable<String>('ids')?.split(',') ?? [])
        int.parse(id),
    };
    return UploadPendingBytes(
      count: row.read<int>('n'),
      bytes: row.read<int>('bytes'),
      unknownSizes: row.read<int>('unknown_sizes'),
      parts: parts.read<int>('parts'),
      excluded: exclude,
      largestBytes: row.read<int>('largest'),
      likelyDuplicateBytes: likely.read<int>('bytes'),
      likelyDuplicateIds: likelyIds,
    );
  }

  /// A queue row whose size a file of the library has.
  static const _librarySize =
      'size_bytes > 0 AND size_bytes IN (SELECT size_bytes FROM files '
      "WHERE size_bytes IS NOT NULL AND created_hlc != '')";

  /// Rows by status among those of [sourceKind] whose source id starts with
  /// [prefix], which must not be empty. The range stays on the
  /// `upload_queue_source` index, where a LIKE would scan and read `%` and `_`
  /// in a folder name as wildcards.
  Future<Map<String, int>> uploadCountsUnder(
    String sourceKind,
    String prefix,
  ) async {
    final last = prefix.length - 1;
    final end =
        prefix.substring(0, last) +
        String.fromCharCode(prefix.codeUnitAt(last) + 1);
    final rows = await customSelect(
      'SELECT status, COUNT(*) AS n FROM upload_queue '
      'WHERE source_kind = ? AND source_id >= ? AND source_id < ? '
      'AND $kUploadNotCancelled GROUP BY status',
      variables: [
        Variable<String>(sourceKind),
        Variable<String>(prefix),
        Variable<String>(end),
      ],
      readsFrom: {uploadQueue},
    ).get();
    return {for (final r in rows) r.read<String>('status'): r.read<int>('n')};
  }

  /// The multipart uploads rows of this device still name.
  Future<Set<String>> multipartUploadIds() async {
    final rows = await customSelect(
      'SELECT multipart_upload_id AS m FROM upload_queue '
      'WHERE multipart_upload_id IS NOT NULL',
      readsFrom: {uploadQueue},
    ).get();
    return {for (final r in rows) r.read<String>('m')};
  }

  /// Which of [fileIds] belong to a row of this device's queue, whatever its
  /// status.
  Future<Set<String>> queuedUploadFileIds(List<String> fileIds) async {
    final found = <String>{};
    for (final chunk in _chunks(fileIds)) {
      final rows = await customSelect(
        'SELECT file_id FROM upload_queue '
        'WHERE file_id IN (${List.filled(chunk.length, '?').join(', ')})',
        variables: [for (final id in chunk) Variable<String>(id)],
        readsFrom: {uploadQueue},
      ).get();
      found.addAll(rows.map((r) => r.read<String>('file_id')));
    }
    return found;
  }

  /// Which of [fileIds] belong to a row that has not ended, for telling a temp
  /// file in use from a leftover.
  Future<Set<String>> openUploadFileIds(List<String> fileIds) async {
    final found = <String>{};
    for (final chunk in _chunks(fileIds)) {
      final rows = await customSelect(
        'SELECT file_id FROM upload_queue WHERE status NOT IN (?, ?, ?) '
        'AND file_id IN (${List.filled(chunk.length, '?').join(', ')})',
        variables: [
          Variable<String>(UploadStatus.done),
          Variable<String>(UploadStatus.duplicate),
          Variable<String>(UploadStatus.failed),
          for (final id in chunk) Variable<String>(id),
        ],
        readsFrom: {uploadQueue},
      ).get();
      found.addAll(rows.map((r) => r.read<String>('file_id')));
    }
    return found;
  }

  /// Rows that gave up, plus with [includeRetrying] those that failed at least
  /// once and are at it again, newest change first and at most [limit].
  Future<List<UploadQueueRow>> failedUploads({
    required int limit,
    bool includeRetrying = false,
  }) =>
      (select(uploadQueue)
            ..where((u) => _failedFilter(u, includeRetrying))
            ..orderBy([
              (u) => OrderingTerm.desc(u.updatedMs),
              (u) => OrderingTerm.desc(u.id),
            ])
            ..limit(limit))
          .get();

  Expression<bool> _failedFilter($UploadQueueTable u, bool includeRetrying) {
    const live = CustomExpression<bool>(kUploadNotCancelled);
    final failed = u.status.equals(UploadStatus.failed);
    if (!includeRetrying) return failed & live;
    return (failed |
            (u.attempts.isBiggerThanValue(0) &
                u.status.isIn(const [
                  UploadStatus.pending,
                  UploadStatus.hashing,
                  UploadStatus.encrypting,
                  UploadStatus.uploading,
                ]))) &
        live;
  }

  /// Puts the failed rows of [sourceKind] under [prefix] back in the queue.
  Future<int> requeueFailedUnder(
    String sourceKind,
    String prefix, {
    required int nowMs,
  }) {
    final last = prefix.length - 1;
    final end =
        prefix.substring(0, last) +
        String.fromCharCode(prefix.codeUnitAt(last) + 1);
    return customUpdate(
      'UPDATE upload_queue SET status = ?, attempts = 0, last_error = NULL, '
      'updated_ms = ? WHERE source_kind = ? AND source_id >= ? '
      'AND source_id < ? AND status = ?',
      variables: [
        Variable<String>(UploadStatus.pending),
        Variable<int>(nowMs),
        Variable<String>(sourceKind),
        Variable<String>(prefix),
        Variable<String>(end),
        Variable<String>(UploadStatus.failed),
      ],
      updates: {uploadQueue},
      updateKind: UpdateKind.update,
    );
  }

  /// The unfinished queue row of this source item, active or failed. Rows
  /// that finished say nothing about the item: `source_items` holds that.
  Future<UploadQueueRow?> openUpload(String sourceKind, String sourceId) =>
      (select(uploadQueue)
            ..where(
              (u) =>
                  u.sourceKind.equals(sourceKind) &
                  u.sourceId.equals(sourceId) &
                  const CustomExpression<bool>(kUploadNotCancelled) &
                  u.status.isIn(const [
                    UploadStatus.done,
                    UploadStatus.duplicate,
                  ]).not(),
            )
            ..orderBy([(u) => OrderingTerm.desc(u.id)])
            ..limit(1))
          .getSingleOrNull();

  /// Status of every unfinished queue row of [sourceKind], by source id. Parsed
  /// on a helper isolate when it is long: a scan asks for this with up to the
  /// whole queue in it.
  Future<Map<String, String>> openUploadStatuses(String sourceKind) async {
    final row = await customSelect(
      'SELECT json_group_array(json_array(source_id, status)) AS j '
      'FROM upload_queue WHERE source_kind = ? AND status NOT IN (?, ?) '
      'AND $kUploadNotCancelled',
      variables: [
        Variable<String>(sourceKind),
        Variable<String>(UploadStatus.done),
        Variable<String>(UploadStatus.duplicate),
      ],
      readsFrom: {uploadQueue},
    ).getSingle();
    final json = row.read<String>('j');
    return json.length < _parseInlineChars
        ? _decodeStatuses(json)
        : Isolate.run(() => _decodeStatuses(json));
  }

  /// Moves a queue row to [status], optionally recording pipeline progress.
  /// [tempPath], [multipartUploadId] and [partsJson] stay as they are when
  /// absent and are cleared when passed as `Value(null)`.
  Future<void> markUploadStatus(
    int id,
    String status, {
    required int nowMs,
    Value<String?> fileId = const Value.absent(),
    Value<String?> tempPath = const Value.absent(),
    Value<String?> multipartUploadId = const Value.absent(),
    Value<String?> partsJson = const Value.absent(),
  }) => (update(uploadQueue)..where((u) => u.id.equals(id))).write(
    UploadQueueCompanion(
      status: Value(status),
      updatedMs: Value(nowMs),
      fileId: fileId,
      tempPath: tempPath,
      multipartUploadId: multipartUploadId,
      partsJson: partsJson,
    ),
  );

  Future<void> markUploadDuplicate(
    int id,
    String existingFileId, {
    required int nowMs,
  }) => markUploadStatus(
    id,
    UploadStatus.duplicate,
    nowMs: nowMs,
    fileId: Value(existingFileId),
    tempPath: const Value(null),
    multipartUploadId: const Value(null),
    partsJson: const Value(null),
  );

  Future<void> markUploadDone(int id, String fileId, {required int nowMs}) =>
      markUploadStatus(
        id,
        UploadStatus.done,
        nowMs: nowMs,
        fileId: Value(fileId),
        tempPath: const Value(null),
        multipartUploadId: const Value(null),
        partsJson: const Value(null),
      );

  /// Records a failure. [error] is stored as given, so callers pass a short
  /// category, never a path or name.
  Future<void> markUploadFailed(
    int id,
    String error, {
    required int nowMs,
    bool retry = false,
  }) async {
    final row = await uploadById(id);
    if (row == null) return;
    await (update(uploadQueue)..where((u) => u.id.equals(id))).write(
      UploadQueueCompanion(
        status: Value(retry ? UploadStatus.pending : UploadStatus.failed),
        attempts: Value(row.attempts + 1),
        lastError: Value(error),
        updatedMs: Value(nowMs),
      ),
    );
  }

  /// Returns rows stuck in an intermediate state (after a crash) to pending.
  Future<int> resetInFlightUploads({required int nowMs}) =>
      (update(uploadQueue)..where(
            (u) => u.status.isIn(const [
              UploadStatus.hashing,
              UploadStatus.encrypting,
              UploadStatus.uploading,
            ]),
          ))
          .write(
            UploadQueueCompanion(
              status: const Value(UploadStatus.pending),
              updatedMs: Value(nowMs),
            ),
          );

  Future<int> deleteFinishedUploads() =>
      (delete(uploadQueue)..where(
            (u) => u.status.isIn(const [
              UploadStatus.done,
              UploadStatus.duplicate,
            ]),
          ))
          .go();

  /// Rows the worker gave up on, newest change first. With
  /// [includeRetrying] also rows that failed at least once and are waiting
  /// for or running another attempt.
  Stream<List<UploadQueueRow>> watchFailedUploads({
    bool includeRetrying = false,
  }) {
    final q = select(uploadQueue)
      ..where((u) => _failedFilter(u, includeRetrying))
      ..orderBy([
        (u) => OrderingTerm.desc(u.updatedMs),
        (u) => OrderingTerm.desc(u.id),
      ]);
    return q.watch();
  }

  /// Puts the failed and pending rows among [ids] back to pending with a
  /// clean attempt counter; the worker resumes each at the step it stopped
  /// at. Rows in flight or finished are left alone. Returns the count.
  Future<int> requeueUploads(List<int> ids, {required int nowMs}) async {
    if (ids.isEmpty) return 0;
    return transaction(() async {
      var n = 0;
      for (final chunk in _chunks(ids)) {
        n +=
            await (update(uploadQueue)..where(
                  (u) =>
                      u.id.isIn(chunk) &
                      u.status.isIn(const [
                        UploadStatus.failed,
                        UploadStatus.pending,
                      ]),
                ))
                .write(
                  UploadQueueCompanion(
                    status: const Value(UploadStatus.pending),
                    attempts: const Value(0),
                    lastError: const Value(null),
                    updatedMs: Value(nowMs),
                  ),
                );
      }
      return n;
    });
  }

  /// The row's file id, taking [mint] when it has none yet. The read that
  /// places a waiting row and the pipeline both come through here, in either
  /// order, so a row has one id from the first look at it to the finished file.
  Future<String> ensureUploadFileId(int id, String mint) =>
      transaction(() async {
        await customUpdate(
          'UPDATE upload_queue SET file_id = COALESCE(file_id, ?) WHERE id = ?',
          variables: [Variable<String>(mint), Variable<int>(id)],
          updates: {uploadQueue},
          updateKind: UpdateKind.update,
        );
        return (await uploadById(id))?.fileId ?? mint;
      });

  /// Marks a row as taken by the pipeline. False when the row is gone or
  /// finished, say cancelled while its source was being opened. A row in
  /// flight, as after a crash, keeps the step it has.
  Future<bool> claimUpload(int id, {required int nowMs}) async {
    final changed = await customUpdate(
      'UPDATE upload_queue SET status = ?, updated_ms = ? '
      'WHERE id = ? AND status IN (?, ?) AND $kUploadNotCancelled',
      variables: [
        Variable<String>(UploadStatus.hashing),
        Variable<int>(nowMs),
        Variable<int>(id),
        Variable<String>(UploadStatus.pending),
        Variable<String>(UploadStatus.failed),
      ],
      updates: {uploadQueue},
      updateKind: UpdateKind.update,
    );
    if (changed > 0) return true;
    final row = await uploadById(id);
    return row != null &&
        row.status != UploadStatus.pending &&
        row.status != UploadStatus.failed &&
        row.status != UploadStatus.done &&
        row.status != UploadStatus.duplicate;
  }

  /// Unfinished rows nobody has read yet, oldest first, after [afterId].
  Future<List<UploadQueueRow>> unpreparedUploads({
    int afterId = 0,
    required int limit,
  }) =>
      (select(uploadQueue)
            ..where(
              (u) =>
                  u.id.isBiggerThanValue(afterId) &
                  u.preparedMs.isNull() &
                  const CustomExpression<bool>(kUploadNotCancelled) &
                  u.status.isIn(const [
                    UploadStatus.done,
                    UploadStatus.duplicate,
                  ]).not(),
            )
            ..orderBy([(u) => OrderingTerm.asc(u.id)])
            ..limit(limit))
          .get();

  /// Stores what [items] found, in one transaction so a grid sees one change.
  Future<void> markUploadsPrepared(
    List<PreparedUpload> items, {
    required int nowMs,
  }) async {
    if (items.isEmpty) return;
    await transaction(() async {
      for (final i in items) {
        await customUpdate(
          'UPDATE upload_queue SET file_id = COALESCE(file_id, ?), '
          'prepared_ms = ?, capture_ms = ?, tz_offset_min = ?, width = ?, '
          'height = ?, media_kind = ?, duration_ms = ?, mime = ?, '
          'capture_source = ?, preview_hidden = ? WHERE id = ?',
          variables: [
            Variable<String>(i.mintedFileId),
            Variable<int>(nowMs),
            Variable<int>(i.captureMs),
            Variable<int>(i.tzOffsetMin),
            Variable<int>(i.width),
            Variable<int>(i.height),
            Variable<String>(i.mediaKind),
            Variable<int>(i.durationMs),
            Variable<String>(i.mime),
            Variable<String>(i.captureSource),
            Variable<bool>(i.hidden),
            Variable<int>(i.id),
          ],
          updates: {uploadQueue},
          updateKind: UpdateKind.update,
        );
      }
    });
  }

  /// Rows whose source could not be read get another read, in case a drive
  /// came back or a folder was added again. They stay in the grids meanwhile.
  Future<int> forgetUnreadPreviews() => customUpdate(
    'UPDATE upload_queue SET prepared_ms = NULL '
    'WHERE capture_source = ? AND status NOT IN (?, ?)',
    variables: [
      Variable<String>(kPreviewUnread),
      Variable<String>(UploadStatus.done),
      Variable<String>(UploadStatus.duplicate),
    ],
    updates: {uploadQueue},
    updateKind: UpdateKind.update,
  );

  /// Unfinished rows the grids show, as one JSON string of arrays in the order
  /// [WaitingUpload.fromJsonRow] reads. The database does the assembling on its
  /// own isolate, and the string travels as one block whatever the queue's size.
  Future<String> waitingUploadsJson() async {
    final row = await customSelect(
      'SELECT json_group_array(json_array(id, status, collection_id, file_id, '
      "capture_ms, tz_offset_min, width, height, media_kind = 'video', "
      'duration_ms)) AS j FROM upload_queue '
      'WHERE capture_ms IS NOT NULL AND file_id IS NOT NULL '
      'AND preview_hidden = 0 AND status NOT IN (?, ?, ?) '
      'AND $kUploadNotCancelled',
      variables: [
        Variable<String>(UploadStatus.done),
        Variable<String>(UploadStatus.duplicate),
        // Not on their way into the library unless the person says so.
        Variable<String>(UploadStatus.review),
      ],
      readsFrom: {uploadQueue, uploadOperations},
    ).getSingle();
    return row.read<String>('j');
  }

  // ---- source items ------------------------------------------------------

  Future<SourceItemRow?> sourceItem(String sourceKind, String sourceId) =>
      (select(sourceItems)..where(
            (s) =>
                s.sourceKind.equals(sourceKind) & s.sourceId.equals(sourceId),
          ))
          .getSingleOrNull();

  /// [leftOut] is one of [SourceLeftOut], for an item that stays out of the
  /// library; any other write clears it.
  Future<void> upsertSourceItem({
    required String sourceKind,
    required String sourceId,
    String? contentHash,
    String? fileId,
    int? backedUpMs,
    String? leftOut,
  }) => into(sourceItems).insertOnConflictUpdate(
    SourceItemsCompanion(
      sourceKind: Value(sourceKind),
      sourceId: Value(sourceId),
      contentHash: Value(contentHash),
      fileId: Value(fileId),
      backedUpMs: Value(backedUpMs),
      leftOut: Value(leftOut),
    ),
  );

  /// Every backed up item of [sourceKind] with what became of its file. This
  /// is what decides whether a file found at the source is still in the
  /// library; it belongs to the library, unlike any per-folder scan record.
  Future<Map<String, SourceItemState>> sourceItemStates(
    String sourceKind,
  ) async {
    final rows = await customSelect(
      'SELECT s.source_id, s.file_id, f.deleted_hlc, f.trashed_ms, f.id AS row '
      'FROM source_items s LEFT JOIN files f ON f.id = s.file_id '
      'WHERE s.source_kind = ? AND s.backed_up_ms IS NOT NULL',
      variables: [Variable<String>(sourceKind)],
      readsFrom: {sourceItems, files},
    ).get();
    return {
      for (final r in rows)
        r.read<String>('source_id'): SourceItemState(
          fileId: r.readNullable<String>('file_id'),
          presence:
              r.readNullable<String>('row') == null ||
                  r.readNullable<String>('deleted_hlc') != null
              ? SourcePresence.gone
              : r.readNullable<int>('trashed_ms') != null
              ? SourcePresence.trashed
              : SourcePresence.live,
        ),
    };
  }

  /// A permanently deleted file this device once imported with this content.
  /// A tombstone drops its hash, so only `source_items` still knows it. What
  /// was deleted from the Files area says nothing about a photo of those bytes.
  Future<String?> deletedFileWithContentHash(String hash) async {
    final row = await customSelect(
      'SELECT s.file_id FROM source_items s '
      'JOIN files f ON f.id = s.file_id '
      'WHERE s.content_hash = ? AND s.source_kind NOT IN (?, ?) '
      'AND f.deleted_hlc IS NOT NULL LIMIT 1',
      variables: [
        Variable<String>(hash),
        Variable<String>(kPlainFileSourceKind),
        Variable<String>(kFolderFileSourceKind),
      ],
      readsFrom: {sourceItems, files},
    ).getSingleOrNull();
    return row?.readNullable<String>('file_id');
  }

  /// Whether the file is in at least one album or source that still exists.
  Future<bool> fileHasLiveCollection(String fileId) async {
    final row = await customSelect(
      'SELECT 1 FROM file_collections m '
      'JOIN collections c ON c.id = m.collection_id '
      'WHERE m.file_id = ? AND m.removed = 0 AND c.deleted_hlc IS NULL LIMIT 1',
      variables: [Variable<String>(fileId)],
      readsFrom: {fileCollections, collections},
    ).getSingleOrNull();
    return row != null;
  }

  Future<void> forgetSourceItem(String sourceKind, String sourceId) =>
      (delete(sourceItems)..where(
            (s) =>
                s.sourceKind.equals(sourceKind) & s.sourceId.equals(sourceId),
          ))
          .go();

  /// Source ids of [sourceKind] that are already backed up.
  Future<Set<String>> backedUpSourceIds(String sourceKind) async {
    final rows =
        await (select(sourceItems)..where(
              (s) => s.sourceKind.equals(sourceKind) & s.backedUpMs.isNotNull(),
            ))
            .get();
    return {for (final r in rows) r.sourceId};
  }

  // ---- library settings --------------------------------------------------

  /// Stored value of a library-wide setting, or null when no device has set
  /// it. Typed readers with defaults live in `library_settings.dart`.
  Future<String?> librarySetting(String key) async => (await (select(
    librarySettingRows,
  )..where((s) => s.key.equals(key))).getSingleOrNull())?.value;

  Stream<String?> watchLibrarySetting(String key) =>
      (select(librarySettingRows)..where((s) => s.key.equals(key)))
          .watchSingleOrNull()
          .map((row) => row?.value);

  /// Every setting with its HLC, ordered by key.
  Stream<List<LibrarySettingRow>> watchLibrarySettings() => (select(
    librarySettingRows,
  )..orderBy([(s) => OrderingTerm.asc(s.key)])).watch();

  // ---- kv ----------------------------------------------------------------

  Future<String?> kvGet(String key) async => (await (select(
    kv,
  )..where((k) => k.key.equals(key))).getSingleOrNull())?.value;

  Future<void> kvSet(String key, String value) =>
      into(kv)
          .insertOnConflictUpdate(KvCompanion.insert(key: key, value: value));

  Future<void> kvDelete(String key) =>
      (delete(kv)..where((k) => k.key.equals(key))).go();

  Future<int> kvGetInt(String key, {int fallback = 0}) async =>
      int.tryParse(await kvGet(key) ?? '') ?? fallback;

  // ---- devices -----------------------------------------------------------

  Future<List<DeviceRow>> allDevices() =>
      (select(devices)..orderBy([(d) => OrderingTerm.asc(d.createdMs)])).get();

  Stream<List<DeviceRow>> watchDevices() => (select(
    devices,
  )..orderBy([(d) => OrderingTerm.asc(d.createdMs)])).watch();

  Future<DeviceRow?> deviceById(String id) =>
      (select(devices)..where((d) => d.id.equals(id))).getSingleOrNull();

  /// Stores the first time this device heard of [id], once.
  Future<void> noteDeviceSeen(String id, int nowMs) async {
    await into(devices).insert(
      DevicesCompanion.insert(id: id, firstSeenMs: Value(nowMs)),
      mode: InsertMode.insertOrIgnore,
    );
    await (update(devices)
          ..where((d) => d.id.equals(id) & d.firstSeenMs.equals(0)))
        .write(DevicesCompanion(firstSeenMs: Value(nowMs)));
  }

  /// Pins [signKey] for [id] unless a key is pinned already. Returns the key
  /// pinned afterwards, which is the earlier one when they differ.
  Future<String> pinDeviceKey(
    String id, {
    required String signKey,
    int? signedFromSeq,
    String? signedSince,
  }) async {
    await into(
      devices,
    ).insert(DevicesCompanion.insert(id: id), mode: InsertMode.insertOrIgnore);
    final row = (await deviceById(id))!;
    final pinned = row.signKey;
    if (pinned != null && pinned.isNotEmpty) {
      if (pinned == signKey &&
          (row.signedFromSeq == null && signedFromSeq != null ||
              row.signedSince == null && signedSince != null)) {
        await (update(devices)..where((d) => d.id.equals(id))).write(
          DevicesCompanion(
            signedFromSeq: Value(row.signedFromSeq ?? signedFromSeq),
            signedSince: Value(row.signedSince ?? signedSince),
          ),
        );
      }
      return pinned;
    }
    await (update(devices)..where((d) => d.id.equals(id))).write(
      DevicesCompanion(
        signKey: Value(signKey),
        signedFromSeq: Value(signedFromSeq),
        signedSince: Value(signedSince),
      ),
    );
    return signKey;
  }

  Future<void> countRefusedBatch(String id) => customStatement(
    'UPDATE devices SET refused_batches = refused_batches + 1 WHERE id = ?',
    [id],
  );

  Future<void> countRefusedRecord(String id) => customStatement(
    'UPDATE devices SET refused_records = refused_records + 1 WHERE id = ?',
    [id],
  );

  /// Name, platform and times from a device record, leaving the key and the
  /// counts alone.
  Future<void> updateDeviceRecord({
    required String id,
    required String name,
    required String platform,
    required int createdMs,
    required int lastSeenMs,
    required bool isSelf,
  }) async {
    await into(
      devices,
    ).insert(DevicesCompanion.insert(id: id), mode: InsertMode.insertOrIgnore);
    await (update(devices)..where((d) => d.id.equals(id))).write(
      DevicesCompanion(
        name: Value(name),
        platform: Value(platform),
        createdMs: Value(createdMs),
        lastSeenMs: Value(lastSeenMs),
        isSelf: Value(isSelf),
      ),
    );
  }

  // ---- revocations -------------------------------------------------------

  /// Records a removal. The op from the remover's log, the one with a
  /// [batchSeq], is what counts: it replaces what a notice of the same removal
  /// said, so a notice that disagrees with its op cannot leave two devices
  /// with different cutoffs. Any other later copy only fills in what was
  /// missing. Returns whether anything changed.
  Future<bool> putRevocation({
    required String targetId,
    required String revokerId,
    required String hlc,
    required int seenSeq,
    int? batchSeq,
    String? targetKey,
    int? targetSignedFrom,
  }) async {
    if (targetId.isEmpty || revokerId.isEmpty || hlc.isEmpty) return false;
    // No device removes itself, so such a row is one a removed device made up.
    if (targetId == revokerId) return false;
    final existing =
        await (select(deviceRevocations)..where(
              (r) =>
                  r.targetId.equals(targetId) &
                  r.revokerId.equals(revokerId) &
                  r.hlc.equals(hlc),
            ))
            .getSingleOrNull();
    if (existing == null) {
      await into(deviceRevocations).insert(
        DeviceRevocationsCompanion.insert(
          targetId: targetId,
          revokerId: revokerId,
          hlc: hlc,
          seenSeq: seenSeq,
          batchSeq: Value(batchSeq),
          targetKey: Value(targetKey),
          targetSignedFrom: Value(targetSignedFrom),
        ),
      );
      return true;
    }
    final fillBatch = existing.batchSeq == null && batchSeq != null;
    if (fillBatch) {
      await (update(deviceRevocations)..where(
            (r) =>
                r.targetId.equals(targetId) &
                r.revokerId.equals(revokerId) &
                r.hlc.equals(hlc),
          ))
          .write(
            DeviceRevocationsCompanion(
              seenSeq: Value(seenSeq),
              batchSeq: Value(batchSeq),
              targetKey: Value(targetKey),
              targetSignedFrom: Value(targetSignedFrom),
            ),
          );
      return true;
    }
    final fillKey = existing.targetKey == null && targetKey != null;
    if (!fillKey) return false;
    await (update(deviceRevocations)..where(
          (r) =>
              r.targetId.equals(targetId) &
              r.revokerId.equals(revokerId) &
              r.hlc.equals(hlc),
        ))
        .write(
          DeviceRevocationsCompanion(
            targetKey: Value(targetKey),
            targetSignedFrom: Value(targetSignedFrom),
          ),
        );
    return true;
  }

  Future<List<DeviceRevocationRow>> allRevocations() =>
      select(deviceRevocations).get();

  Stream<List<DeviceRevocationRow>> watchRevocations() =>
      select(deviceRevocations).watch();

  /// The `kv` rows whose keys start with one of [prefixes], as a map.
  Stream<Map<String, String>> watchKvPrefixes(List<String> prefixes) {
    final q = select(kv)
      ..where(
        (k) => prefixes
            .map((p) => k.key.like('${p.replaceAll('%', '')}%'))
            .reduce((a, b) => a | b),
      );
    return q.watch().map((rows) => {for (final r in rows) r.key: r.value});
  }

  /// Whether a device other than this one is known.
  Future<bool> hasOtherDevices() async {
    final row =
        await (select(devices)
              ..where((d) => d.isSelf.equals(false))
              ..limit(1))
            .getSingleOrNull();
    return row != null;
  }

  // ---- cursors -----------------------------------------------------------

  Future<String?> cursorFor(String deviceId) async => (await (select(
    syncCursors,
  )..where((c) => c.deviceId.equals(deviceId))).getSingleOrNull())?.lastKey;

  Future<void> setCursor(String deviceId, String lastKey) => into(syncCursors)
      .insertOnConflictUpdate(
        SyncCursorsCompanion.insert(deviceId: deviceId, lastKey: lastKey),
      );

  /// Raises the cursor to [lastKey] when that sorts after the stored one.
  Future<void> advanceCursor(String deviceId, String lastKey) async {
    final current = await cursorFor(deviceId);
    if (current == null || lastKey.compareTo(current) > 0) {
      await setCursor(deviceId, lastKey);
    }
  }

  Future<Map<String, String>> allCursors() async {
    final rows = await select(syncCursors).get();
    return {for (final r in rows) r.deviceId: r.lastKey};
  }

  // ---- outbox ------------------------------------------------------------

  Future<List<OutboxRow>> pendingOutbox() =>
      (select(outbox)
            ..where((o) => o.uploadedSeq.isNull())
            ..orderBy([(o) => OrderingTerm.asc(o.id)]))
          .get();

  Future<int> pendingOutboxCount() async {
    final q = selectOnly(outbox)
      ..addColumns([outbox.id.count()])
      ..where(outbox.uploadedSeq.isNull());
    return (await q.getSingle()).read(outbox.id.count()) ?? 0;
  }

  Future<void> markOutboxUploaded(List<int> ids, int seq) =>
      (update(outbox)..where((o) => o.id.isIn(ids))).write(
        OutboxCompanion(uploadedSeq: Value(seq)),
      );

  // ---- state checks ------------------------------------------------------

  /// True when no library state has been applied yet, which lets `pull`
  /// bootstrap from the newest snapshot.
  Future<bool> isLibraryEmpty() async {
    Future<int> count(TableInfo t) async {
      final q = selectOnly(t)..addColumns([countAll()]);
      return (await q.getSingle()).read(countAll()) ?? 0;
    }

    if (await count(files) > 0) return false;
    if (await count(collections) > 0) return false;
    if (await count(syncCursors) > 0) return false;
    return await kvGet(KvKeys.lastSnapshotKey) == null;
  }
}

/// SQLite caps the bound variables of one statement; `id IN (...)` lists
/// are cut into pieces well under that cap.
Iterable<List<T>> _chunks<T>(List<T> ids, {int size = 500}) sync* {
  for (var i = 0; i < ids.length; i += size) {
    yield ids.sublist(i, i + size > ids.length ? ids.length : i + size);
  }
}
