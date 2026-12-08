import 'package:drift/drift.dart';

import 'library_db.dart';
import 'media_rule.dart';
import 'queries.dart';

/// What one capture year takes up in the bucket, trashed files included.
class YearUsage {
  const YearUsage({
    required this.year,
    this.photos = const UsageSlice(),
    this.videos = const UsageSlice(),
  });

  final int year;

  /// Everything that is not a video, including kinds still sealed.
  final UsageSlice photos;
  final UsageSlice videos;

  int get totalBytes => photos.totalBytes + videos.totalBytes;
  int get count => photos.count + videos.count;
}

/// One of the files that take up the most room.
class LargeFile {
  const LargeFile({
    required this.id,
    required this.kind,
    required this.originalBytes,
    this.fileName,
    this.captureMs,
    this.tzOffsetMin,
    this.durationMs,
  });

  final String id;
  final String? kind;
  final int originalBytes;
  final String? fileName;
  final int? captureMs;
  final int? tzOffsetMin;
  final int? durationMs;

  bool get isVideo => kind == 'video';
}

/// A capture time and the zone it was taken in, if known.
class CaptureEdge {
  const CaptureEdge(this.captureMs, this.tzOffsetMin);

  final int captureMs;
  final int? tzOffsetMin;
}

/// The bucket's contents as the local index knows them. The six slices are a
/// partition: every live file falls in exactly one, so they add up to
/// [StorageUsage.totalBytes]. A companion clip adds bytes and no count.
class StorageStats {
  const StorageStats({
    this.photos = const UsageSlice(),
    this.videos = const UsageSlice(),
    this.otherKinds = const UsageSlice(),
    this.plainFiles = const UsageSlice(),
    this.notInYears = const UsageSlice(),
    this.trashedPhotos = const UsageSlice(),
    this.trashedVideos = const UsageSlice(),
    this.trashedOther = const UsageSlice(),
    this.years = const [],
    this.undated = const UsageSlice(),
    this.largest = const [],
    this.oldest,
    this.newest,
  });

  /// Not in the trash.
  final UsageSlice photos;
  final UsageSlice videos;
  final UsageSlice otherKinds;

  /// The Files area.
  final UsageSlice plainFiles;

  final UsageSlice trashedPhotos;
  final UsageSlice trashedVideos;
  final UsageSlice trashedOther;

  /// Oldest first, only years that have files. These, [undated] and
  /// [notInYears] add up to the same total as the slices.
  final List<YearUsage> years;

  /// Files that are no photos or videos, trashed ones included.
  final UsageSlice notInYears;

  /// Files without a capture time.
  final UsageSlice undated;

  /// Largest first. Only what the grids show: no companions, nothing trashed,
  /// archived or hidden.
  final List<LargeFile> largest;

  final CaptureEdge? oldest;
  final CaptureEdge? newest;

  UsageSlice get trash => trashedPhotos + trashedVideos + trashedOther;

  UsageSlice get all => photos + videos + otherKinds + plainFiles + trash;

  int get photoCount => photos.count + trashedPhotos.count;
  int get videoCount => videos.count + trashedVideos.count;

  /// Thumbnails of everything outside the trash; [trash] counts its own.
  int get thumbBytes =>
      photos.thumbBytes +
      videos.thumbBytes +
      otherKinds.thumbBytes +
      plainFiles.thumbBytes;
}

extension StorageQueries on LibraryDb {
  /// One grouped pass over `files` for the totals and the years, one sorted
  /// pass for [limit] largest files and two for the capture range.
  ///
  /// The year is the wall clock of the capture zone when the file has one and
  /// the device zone otherwise, the same rule that files it under a day in the
  /// timeline.
  Future<StorageStats> storageStats({int limit = 20}) async {
    const live = "f.deleted_hlc IS NULL AND f.created_hlc <> ''";
    final rows = await customSelect(
      '''
      SELECT
        CASE
          WHEN f.capture_ms IS NULL THEN NULL
          WHEN f.tz_offset_min IS NOT NULL THEN CAST(strftime('%Y',
            (f.capture_ms + f.tz_offset_min * 60000) / 1000, 'unixepoch')
            AS INTEGER)
          ELSE CAST(strftime('%Y', f.capture_ms / 1000, 'unixepoch',
            'localtime') AS INTEGER)
        END AS year,
        f.kind AS kind,
        f.trashed_ms IS NOT NULL AS trashed,
        COUNT(CASE WHEN f.pair_role IS NULL THEN 1 END) AS files,
        SUM(f.original_bytes) AS original_bytes,
        SUM(f.thumb_s_bytes + f.thumb_l_bytes) AS thumb_bytes
      FROM files f
      WHERE $live
      GROUP BY year, kind, trashed
      ''',
      readsFrom: {files},
    ).get();

    var photos = const UsageSlice();
    var videos = const UsageSlice();
    var other = const UsageSlice();
    var plainFiles = const UsageSlice();
    var trashedPhotos = const UsageSlice();
    var trashedVideos = const UsageSlice();
    var trashedOther = const UsageSlice();
    var undated = const UsageSlice();
    var nonMedia = const UsageSlice();
    final yearPhotos = <int, UsageSlice>{};
    final yearVideos = <int, UsageSlice>{};
    for (final row in rows) {
      final slice = UsageSlice(
        count: row.read<int>('files'),
        originalBytes: row.read<int>('original_bytes'),
        thumbBytes: row.read<int>('thumb_bytes'),
      );
      final kind = row.readNullable<String>('kind');
      final trashed = row.read<int>('trashed') == 1;
      switch (kind) {
        case 'image' when trashed:
          trashedPhotos += slice;
        case 'video' when trashed:
          trashedVideos += slice;
        case _ when trashed:
          trashedOther += slice;
        case 'image':
          photos += slice;
        case 'video':
          videos += slice;
        case kPlainFileKind:
          plainFiles += slice;
        default:
          other += slice;
      }
      // The years are about when photos were taken.
      if (!isMediaKind(kind)) {
        nonMedia += slice;
        continue;
      }
      final year = row.readNullable<int>('year');
      if (year == null) {
        undated += slice;
      } else {
        final split = kind == 'video' ? yearVideos : yearPhotos;
        split[year] = (split[year] ?? const UsageSlice()) + slice;
      }
    }
    final years = [
      for (final year in {...yearPhotos.keys, ...yearVideos.keys})
        YearUsage(
          year: year,
          photos: yearPhotos[year] ?? const UsageSlice(),
          videos: yearVideos[year] ?? const UsageSlice(),
        ),
    ]..sort((a, b) => a.year.compareTo(b.year));

    final largest = await customSelect(
      '''
      SELECT f.id, f.kind, f.original_bytes, f.file_name, f.capture_ms,
             f.tz_offset_min, f.duration_ms
      FROM files f
      WHERE $live AND f.pair_role IS NULL AND f.trashed_ms IS NULL
        AND f.archived = 0 AND f.hidden = 0 AND f.meta_json IS NOT NULL
        AND f.original_bytes > 0 AND $kMediaOnlySql
      ORDER BY f.original_bytes DESC, f.id
      LIMIT ?
      ''',
      variables: [Variable<int>(limit)],
      readsFrom: {files},
    ).get();

    Future<CaptureEdge?> edge(String order) async {
      final row = await customSelect(
        '''
        SELECT f.capture_ms, f.tz_offset_min
        FROM files f
        WHERE $live AND f.pair_role IS NULL AND f.hidden = 0
          AND f.capture_ms IS NOT NULL AND $kMediaOnlySql
        ORDER BY f.capture_ms $order
        LIMIT 1
        ''',
        readsFrom: {files},
      ).getSingleOrNull();
      return row == null
          ? null
          : CaptureEdge(
              row.read<int>('capture_ms'),
              row.readNullable<int>('tz_offset_min'),
            );
    }

    return StorageStats(
      photos: photos,
      videos: videos,
      otherKinds: other,
      plainFiles: plainFiles,
      notInYears: nonMedia,
      trashedPhotos: trashedPhotos,
      trashedVideos: trashedVideos,
      trashedOther: trashedOther,
      years: years,
      undated: undated,
      largest: [
        for (final r in largest)
          LargeFile(
            id: r.read<String>('id'),
            kind: r.readNullable<String>('kind'),
            originalBytes: r.read<int>('original_bytes'),
            fileName: r.readNullable<String>('file_name'),
            captureMs: r.readNullable<int>('capture_ms'),
            tzOffsetMin: r.readNullable<int>('tz_offset_min'),
            durationMs: r.readNullable<int>('duration_ms'),
          ),
      ],
      oldest: await edge('ASC'),
      newest: await edge('DESC'),
    );
  }
}
