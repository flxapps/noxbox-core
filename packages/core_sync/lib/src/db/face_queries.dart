import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart';

import 'library_db.dart';
import 'media_rule.dart';

/// The id of a face: its file and its box in thousandths of the image. The same
/// model on the same thumbnail gives the same id on every device, up to rounding
/// at a grid line, which [matchingFaceId] absorbs.
String faceIdOf(String fileId, double x, double y, double w, double h) {
  int t(double v) => (v * 1000).round();
  return '$fileId/${t(x)},${t(y)},${t(w)},${t(h)}';
}

/// The box of [faceId] as fractions, or null for an id of another shape.
({double x, double y, double w, double h})? faceIdBox(String faceId) {
  final slash = faceId.lastIndexOf('/');
  if (slash < 0) return null;
  final parts = faceId.substring(slash + 1).split(',');
  if (parts.length != 4) return null;
  final v = [for (final p in parts) int.tryParse(p)];
  if (v.contains(null)) return null;
  return (x: v[0]! / 1000, y: v[1]! / 1000, w: v[2]! / 1000, h: v[3]! / 1000);
}

/// One of [known], ids of faces of the same file, whose box covers the box given
/// well enough to be the same face. A user's word about a face found on another
/// device must reach this device's copy of it even if a box differs by a pixel.
String? matchingFaceId(
  Iterable<String> known,
  double x,
  double y,
  double w,
  double h, {
  double minOverlap = 0.5,
}) {
  String? best;
  var bestOverlap = minOverlap;
  for (final id in known) {
    final b = faceIdBox(id);
    if (b == null) continue;
    final ix = math.max(0.0, math.min(x + w, b.x + b.w) - math.max(x, b.x));
    final iy = math.max(0.0, math.min(y + h, b.y + b.h) - math.max(y, b.y));
    final inter = ix * iy;
    final union = w * h + b.w * b.h - inter;
    if (union <= 0) continue;
    final overlap = inter / union;
    if (overlap > bestOverlap) {
      bestOverlap = overlap;
      best = id;
    }
  }
  return best;
}

/// One face with what grouping and the People screen read about it, in a shape
/// that crosses an isolate boundary cheaply.
class FaceListRow {
  const FaceListRow({
    required this.id,
    required this.fileId,
    required this.clusterId,
    required this.quality,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
  });

  final String id;
  final String fileId;
  final int? clusterId;
  final double quality;
  final double x;
  final double y;
  final double w;
  final double h;

  /// The id holds the file and the box, so a re-read row is the same face.
  @override
  bool operator ==(Object other) => other is FaceListRow && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// What the face scan has reached, for the progress line.
class FaceScanCounts {
  const FaceScanCounts(this.scanned, this.total, this.faces);

  final int scanned;
  final int total;
  final int faces;
}

/// Files the scan reads: live photos and videos that show as an item of their own.
/// Of a video that is its large thumbnail, one frame, like any photo, so a box means
/// the same on every kind and a device reaches the same face ids from it.
///
/// The trash test is kept off `files_trashed_ms`, for the reason given at
/// [kGridVisibleOffTrashIndexSql]: through that index a batch of 50 would read
/// and sort every file, where `files_capture_ms` reads them in order.
const String kScannableFilesSql =
    '''
  f.deleted_hlc IS NULL AND +f.trashed_ms IS NULL AND f.meta_json IS NOT NULL
  AND f.created_hlc <> '' AND f.pair_role IS NULL
  AND f.kind IN ('image', 'raw', 'video')
  AND $kMediaOnlySql
''';

/// Files of the main timeline, whose faces the People screen shows.
const String _shownFaceFiles = kGridVisibleSql;

/// The faces of `shownFacesJson` in the order of `shownFaces`, and the
/// assignment of each face that has one, null where someone said it is nobody.
(List<FaceListRow>, Map<String, String?>) shownFacesOfJson(String json) {
  final rows = <(FaceListRow, int?)>[];
  final assignments = <String, String?>{};
  for (final raw in jsonDecode(json) as List<Object?>) {
    if (raw case [
      final String id,
      final String fileId,
      final int? clusterId,
      final num quality,
      final num x,
      final num y,
      final num w,
      final num h,
      final int? captureMs,
      final int assigned,
      final String? personId,
    ]) {
      rows.add((
        FaceListRow(
          id: id,
          fileId: fileId,
          clusterId: clusterId,
          quality: quality.toDouble(),
          x: x.toDouble(),
          y: y.toDouble(),
          w: w.toDouble(),
          h: h.toDouble(),
        ),
        captureMs,
      ));
      if (assigned == 1) assignments[id] = personId;
    }
  }
  rows.sort((a, b) {
    final byTime = _newestFirst(a.$2, b.$2);
    return byTime != 0 ? byTime : a.$1.id.compareTo(b.$1.id);
  });
  return ([for (final r in rows) r.$1], assignments);
}

/// SQLite's `capture_ms DESC`, where a missing time sorts last.
int _newestFirst(int? a, int? b) {
  if (a == b) return 0;
  if (a == null) return 1;
  if (b == null) return -1;
  return b.compareTo(a);
}

extension FaceQueries on LibraryDb {
  /// The value of a `kv` row, again whenever it changes.
  Stream<String?> kvWatch(String key) =>
      (select(kv)..where((k) => k.key.equals(key))).watchSingleOrNull().map(
        (row) => row?.value,
      );

  /// Up to [limit] files without a scan row for [version], newest first.
  /// [skip] holds files that failed for a passing reason in this session.
  Future<List<String>> filesToScan(
    int version, {
    int limit = 50,
    Set<String> skip = const {},
  }) async {
    final rows = await customSelect(
      '''
      SELECT f.id AS id FROM files f
      WHERE $kScannableFilesSql
        AND NOT EXISTS (
          SELECT 1 FROM face_scans s WHERE s.file_id = f.id AND s.version = ?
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

  /// Whether [fileId] is a file the scan reads and has no scan row yet.
  Future<bool> wantsFaceScan(String fileId, int version) async {
    final rows = await customSelect(
      '''
      SELECT 1 FROM files f
      WHERE f.id = ? AND $kScannableFilesSql
        AND NOT EXISTS (
          SELECT 1 FROM face_scans s WHERE s.file_id = f.id AND s.version = ?
        )
      ''',
      variables: [Variable.withString(fileId), Variable.withInt(version)],
    ).get();
    return rows.isNotEmpty;
  }

  /// One pass over `files`; the primary key of `face_scans` holds the join to
  /// one row per file.
  Future<FaceScanCounts> faceScanCounts(int version) async {
    final row = await customSelect(
      '''
      SELECT count(*) AS total, count(s.file_id) AS scanned,
        (SELECT count(*) FROM faces) AS faces
      FROM files f
      LEFT JOIN face_scans s ON s.file_id = f.id AND s.version = ?
      WHERE $kScannableFilesSql
      ''',
      variables: [Variable.withInt(version)],
    ).getSingle();
    return FaceScanCounts(
      row.read<int>('scanned'),
      row.read<int>('total'),
      row.read<int>('faces'),
    );
  }

  /// Assignment ids that belong to faces of [fileId]. Ids start with the file
  /// id, so this is a range over the primary key.
  Future<List<String>> assignedFaceIdsOfFile(String fileId) async {
    final q = selectOnly(faceAssignments)
      ..addColumns([faceAssignments.faceId])
      ..where(
        faceAssignments.faceId.isBiggerOrEqualValue('$fileId/') &
            faceAssignments.faceId.isSmallerThanValue('${fileId}0'),
      );
    return [for (final r in await q.get()) r.read(faceAssignments.faceId)!];
  }

  /// Stores what a scan or a shard found for one file, at most once per file and
  /// version: a second answer for the same file changes nothing.
  Future<bool> storeFaceScan({
    required String fileId,
    required int version,
    required List<FacesCompanion> faceRows,
    required int faceCount,
    required bool shipped,
  }) => transaction(() async {
    final existing = await (select(
      faceScans,
    )..where((s) => s.fileId.equals(fileId) & s.version.equals(version))).get();
    if (existing.isNotEmpty) return false;
    await into(faceScans).insert(
      FaceScansCompanion.insert(
        fileId: fileId,
        version: version,
        faceCount: faceCount,
        shipped: Value(shipped),
      ),
    );
    await batch((b) {
      b.insertAll(faces, faceRows, mode: InsertMode.insertOrIgnore);
    });
    return true;
  });

  /// Removes what is stored for files that are gone for good.
  Future<void> dropFacesOfDeletedFiles() async {
    const gone = 'SELECT id FROM files WHERE deleted_hlc IS NOT NULL';
    await customStatement('DELETE FROM faces WHERE file_id IN ($gone)');
    await customStatement('DELETE FROM face_scans WHERE file_id IN ($gone)');
  }

  /// Faces of files the main timeline shows, the newest capture first.
  Future<List<FaceListRow>> shownFaces() async {
    final rows = await customSelect(
      '''
      SELECT a.id, a.file_id, a.cluster_id, a.quality, a.x, a.y, a.w, a.h
      FROM faces a JOIN files f ON f.id = a.file_id
      WHERE $_shownFaceFiles
      ORDER BY f.capture_ms DESC, a.id
      ''',
      readsFrom: {faces, files},
    ).get();
    return [
      for (final r in rows)
        FaceListRow(
          id: r.read<String>('id'),
          fileId: r.read<String>('file_id'),
          clusterId: r.readNullable<int>('cluster_id'),
          quality: r.read<double>('quality'),
          x: r.read<double>('x'),
          y: r.read<double>('y'),
          w: r.read<double>('w'),
          h: r.read<double>('h'),
        ),
    ];
  }

  /// [shownFaces] with what `face_assignments` says about each, as one JSON
  /// string for [shownFacesOfJson]. It crosses from the database isolate as one
  /// block, so a helper isolate can take tens of thousands of faces apart
  /// without the UI isolate reading a row of them.
  Future<String> shownFacesJson() async {
    final row = await customSelect(
      '''
      SELECT json_group_array(json_array(a.id, a.file_id, a.cluster_id,
        a.quality, a.x, a.y, a.w, a.h, f.capture_ms, s.face_id IS NOT NULL,
        s.person_id)) AS j
      FROM faces a JOIN files f ON f.id = a.file_id
      LEFT JOIN face_assignments s ON s.face_id = a.id
      WHERE $_shownFaceFiles
      ''',
      readsFrom: {faces, files, faceAssignments},
    ).getSingle();
    return row.read<String>('j');
  }

  Future<List<FaceRow>> facesOfFile(String fileId) =>
      (select(faces)..where((f) => f.fileId.equals(fileId))).get();

  /// Faces with a cluster, a page at a time, to seed the groups on the worker.
  Future<List<({String id, int clusterId, Uint8List vec})>> clusteredFacesPage(
    String? after, {
    int limit = 2000,
  }) async {
    final q = selectOnly(faces)
      ..addColumns([faces.id, faces.clusterId, faces.vec])
      ..where(
        faces.clusterId.isNotNull() &
            (after == null
                ? const Constant(true)
                : faces.id.isBiggerThanValue(after)),
      )
      ..orderBy([OrderingTerm.asc(faces.id)])
      ..limit(limit);
    return [
      for (final r in await q.get())
        (
          id: r.read(faces.id)!,
          clusterId: r.read(faces.clusterId)!,
          vec: r.read(faces.vec)!,
        ),
    ];
  }

  /// Ids of the faces of a cluster that nobody has said anything about.
  Future<List<String>> unassignedFacesOfCluster(int clusterId) async {
    final rows = await customSelect(
      '''
      SELECT a.id AS id FROM faces a
      WHERE a.cluster_id = ?
        AND NOT EXISTS (SELECT 1 FROM face_assignments x WHERE x.face_id = a.id)
      ''',
      variables: [Variable.withInt(clusterId)],
    ).get();
    return [for (final r in rows) r.read<String>('id')];
  }

  /// Scan rows not yet in a shard, with their faces.
  Future<List<FaceScanRow>> unshippedScans(int version, {int limit = 1000}) =>
      (select(faceScans)
            ..where((s) => s.version.equals(version) & s.shipped.equals(false))
            ..limit(limit))
          .get();

  /// Those of [fileIds] with a scan row for [version].
  Future<Set<String>> scannedAmong(List<String> fileIds, int version) async {
    final out = <String>{};
    for (var i = 0; i < fileIds.length; i += 500) {
      final end = math.min(i + 500, fileIds.length);
      final q = selectOnly(faceScans)
        ..addColumns([faceScans.fileId])
        ..where(
          faceScans.version.equals(version) &
              faceScans.fileId.isIn(fileIds.sublist(i, end)),
        );
      for (final r in await q.get()) {
        out.add(r.read(faceScans.fileId)!);
      }
    }
    return out;
  }

  Future<void> markScansShipped(List<String> fileIds, int version) =>
      transaction(() async {
        for (var i = 0; i < fileIds.length; i += 500) {
          final end = math.min(i + 500, fileIds.length);
          await (update(faceScans)..where(
                (s) =>
                    s.version.equals(version) &
                    s.fileId.isIn(fileIds.sublist(i, end)),
              ))
              .write(const FaceScansCompanion(shipped: Value(true)));
        }
      });

  Future<bool> shardKnown(String key) async =>
      await (select(
        mlShards,
      )..where((s) => s.key.equals(key))).getSingleOrNull() !=
      null;

  Future<void> rememberShard(String key) => into(
    mlShards,
  ).insert(MlShardsCompanion.insert(key: key), mode: InsertMode.insertOrIgnore);
}
