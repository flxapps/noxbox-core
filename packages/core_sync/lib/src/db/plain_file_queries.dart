import 'package:drift/drift.dart';

import '../collection_tree.dart';
import 'library_db.dart';
import 'media_rule.dart';
import 'queries.dart';

/// One file of the Files area, with the folders it sits in.
class PlainFileRow {
  const PlainFileRow({
    required this.id,
    required this.name,
    required this.sizeBytes,
    required this.dateMs,
    required this.trashed,
    required this.collectionIds,
  });

  final String id;
  final String name;
  final int sizeBytes;

  /// The dropped file's modification time.
  final int dateMs;
  final bool trashed;
  final List<String> collectionIds;
}

/// A file of the Files area that is not in the library yet.
class WaitingPlainFile {
  const WaitingPlainFile({
    required this.queueId,
    required this.name,
    required this.sizeBytes,
    required this.failed,
  });

  final int queueId;
  final String name;
  final int sizeBytes;
  final bool failed;
}

/// One array of [PlainFileQueries.plainFileRowsJson].
PlainFileRow plainFileRowFromJson(List<dynamic> r) => PlainFileRow(
  id: r[0] as String,
  name: r[1] as String? ?? '',
  sizeBytes: r[2] as int? ?? 0,
  dateMs: r[3] as int? ?? 0,
  trashed: r[4] == 1,
  collectionIds: (r[5] as String?)?.split(',') ?? const [],
);

/// What waits to upload into one collection of the Files area.
class QueuedPlainFiles {
  const QueuedPlainFiles({
    required this.collectionId,
    required this.count,
    required this.bytes,
    required this.failed,
  });

  final String collectionId;
  final int count;
  final int bytes;
  final int failed;
}

/// The Files area reads the same `files` table as everything else, from the
/// other side of the rule in `media_rule.dart`.
extension PlainFileQueries on LibraryDb {
  /// Every file of the area, trashed ones too, since a folder holding only
  /// those stays out of sight until they are back. One JSON string of arrays in
  /// the order of [plainFileRowFromJson], for parsing away from the UI.
  Future<String> plainFileRowsJson() async {
    final row = await customSelect(
      """
      SELECT json_group_array(json_array(id, file_name, size_bytes,
        capture_ms, trashed, collections)) AS j
      FROM (
        SELECT f.id AS id, f.file_name AS file_name,
          f.size_bytes AS size_bytes, f.capture_ms AS capture_ms,
          f.trashed_ms IS NOT NULL AS trashed,
          group_concat(m.collection_id) AS collections
        FROM files f
        LEFT JOIN file_collections m ON m.file_id = f.id AND m.removed = 0
        WHERE f.kind = ? AND f.deleted_hlc IS NULL AND f.meta_json IS NOT NULL
          AND f.created_hlc <> ''
        GROUP BY f.id
      )
      """,
      variables: [Variable<String>(kPlainFileKind)],
      readsFrom: {files, fileCollections},
    ).getSingle();
    return row.read<String>('j');
  }

  /// Every collection of the area, tombstones too: `CollectionTree` hands the
  /// children of a deleted folder to its parent through them.
  Future<List<CollectionRow>> plainFileCollections() =>
      (select(collections)..where(
            (c) => c.kind.isIn(const [
              kFileFolderCollectionKind,
              kFileRootCollectionKind,
            ]),
          ))
          .get();

  /// The folders of the area that [fileIds] sit in.
  Future<Set<String>> plainFileFoldersOf(List<String> fileIds) async {
    final folders = <String>{};
    for (var i = 0; i < fileIds.length; i += 500) {
      final chunk = fileIds.sublist(
        i,
        i + 500 < fileIds.length ? i + 500 : fileIds.length,
      );
      final rows = await customSelect(
        'SELECT DISTINCT m.collection_id FROM file_collections m '
        'JOIN collections c ON c.id = m.collection_id '
        'WHERE c.kind = ? AND m.removed = 0 AND m.file_id IN '
        '(${List.filled(chunk.length, '?').join(', ')})',
        variables: [
          Variable<String>(kFileFolderCollectionKind),
          for (final id in chunk) Variable<String>(id),
        ],
        readsFrom: {fileCollections, collections},
      ).get();
      folders.addAll(rows.map((r) => r.read<String>('collection_id')));
    }
    return folders;
  }

  /// Which of [candidates] and the folders above them hold nothing any more at
  /// any depth: no file, trashed ones included, and nothing waiting to upload.
  /// A folder that only held trash is out of sight, so without this it would
  /// come back empty once that trash is gone.
  Future<Set<String>> emptiedPlainFileFolders(Set<String> candidates) async {
    if (candidates.isEmpty) return const {};
    final rows = await customSelect(
      'SELECT m.collection_id AS id FROM file_collections m '
      'JOIN files f ON f.id = m.file_id '
      "WHERE m.removed = 0 AND f.deleted_hlc IS NULL AND f.created_hlc <> '' "
      'UNION SELECT collection_id FROM upload_queue '
      'WHERE source_kind IN (?, ?) AND status NOT IN (?, ?) '
      'AND $kUploadNotCancelled',
      variables: [
        Variable<String>(kPlainFileSourceKind),
        Variable<String>(kFolderFileSourceKind),
        Variable<String>(UploadStatus.done),
        Variable<String>(UploadStatus.duplicate),
      ],
      readsFrom: {fileCollections, files, uploadQueue},
    ).get();
    final held = {for (final r in rows) r.read<String>('id')};
    final all = await plainFileCollections();
    final tree = CollectionTree(all);
    final live = {
      for (final c in all)
        if (c.kind == kFileFolderCollectionKind &&
            c.deletedHlc == null &&
            c.createdHlc.isNotEmpty)
          c.id,
    };
    final gone = <String>{};
    for (final candidate in candidates) {
      String? id = candidate;
      while (id != null && live.contains(id)) {
        final subtree = tree.subtreeOf(id);
        if (subtree.any(held.contains)) break;
        gone.addAll(subtree);
        id = tree.parentOf(id);
      }
    }
    return gone;
  }

  /// What waits for the area, per collection, from an index alone.
  Future<List<QueuedPlainFiles>> queuedPlainFiles() async {
    final rows = await customSelect(
      'SELECT collection_id, COUNT(*) AS n, COALESCE(SUM(size_bytes), 0) AS b, '
      'COALESCE(SUM(status = ?), 0) AS f FROM upload_queue '
      'WHERE source_kind IN (?, ?) AND status NOT IN (?, ?) '
      'AND $kUploadNotCancelled GROUP BY collection_id',
      variables: [
        Variable<String>(UploadStatus.failed),
        Variable<String>(kPlainFileSourceKind),
        Variable<String>(kFolderFileSourceKind),
        Variable<String>(UploadStatus.done),
        Variable<String>(UploadStatus.duplicate),
      ],
      readsFrom: {uploadQueue},
    ).get();
    return [
      for (final r in rows)
        QueuedPlainFiles(
          collectionId: r.read<String>('collection_id'),
          count: r.read<int>('n'),
          bytes: r.read<int>('b'),
          failed: r.read<int>('f'),
        ),
    ];
  }

  /// Every row waiting for [collectionIds], whatever a list of them would name.
  Future<List<int>> waitingPlainFileIds(List<String> collectionIds) async {
    if (collectionIds.isEmpty) return const [];
    final rows = await customSelect(
      'SELECT id FROM upload_queue WHERE source_kind IN (?, ?) '
      'AND status NOT IN (?, ?) AND $kUploadNotCancelled AND collection_id IN '
      '(${List.filled(collectionIds.length, '?').join(', ')}) ORDER BY id',
      variables: [
        Variable<String>(kPlainFileSourceKind),
        Variable<String>(kFolderFileSourceKind),
        Variable<String>(UploadStatus.done),
        Variable<String>(UploadStatus.duplicate),
        for (final id in collectionIds) Variable<String>(id),
      ],
      readsFrom: {uploadQueue},
    ).get();
    return [for (final r in rows) r.read<int>('id')];
  }

  /// The queue rows among [ids] that still exist.
  Future<List<UploadQueueRow>> uploadRowsById(List<int> ids) async {
    final rows = <UploadQueueRow>[];
    for (var i = 0; i < ids.length; i += 500) {
      final chunk = ids.sublist(i, i + 500 < ids.length ? i + 500 : ids.length);
      rows.addAll(
        await (select(uploadQueue)..where((u) => u.id.isIn(chunk))).get(),
      );
    }
    return rows;
  }

  /// Sends the rows among [ids] that have not finished to [collectionId]. The
  /// pipeline reads a row's destination again right before its op, so this also
  /// holds for a row already uploading. Returns how many changed.
  Future<int> sendUploadsTo(
    List<int> ids,
    String collectionId, {
    required int nowMs,
  }) async {
    var changed = 0;
    for (var i = 0; i < ids.length; i += 500) {
      final chunk = ids.sublist(i, i + 500 < ids.length ? i + 500 : ids.length);
      changed += await customUpdate(
        'UPDATE upload_queue SET collection_id = ?, updated_ms = ? '
        'WHERE status NOT IN (?, ?) AND $kUploadNotCancelled AND id IN '
        '(${List.filled(chunk.length, '?').join(', ')})',
        variables: [
          Variable<String>(collectionId),
          Variable<int>(nowMs),
          Variable<String>(UploadStatus.done),
          Variable<String>(UploadStatus.duplicate),
          for (final id in chunk) Variable<int>(id),
        ],
        updates: {uploadQueue},
        updateKind: UpdateKind.update,
      );
    }
    return changed;
  }

  /// Up to [limit] rows waiting for [collectionIds], oldest first.
  Future<List<WaitingPlainFile>> waitingPlainFilesIn(
    List<String> collectionIds, {
    required int limit,
  }) async {
    if (collectionIds.isEmpty) return const [];
    final rows = await customSelect(
      'SELECT id, display_name, size_bytes, status '
      'FROM upload_queue WHERE source_kind IN (?, ?) AND status NOT IN (?, ?) '
      'AND $kUploadNotCancelled AND collection_id IN '
      '(${List.filled(collectionIds.length, '?').join(', ')}) '
      'ORDER BY id LIMIT ?',
      variables: [
        Variable<String>(kPlainFileSourceKind),
        Variable<String>(kFolderFileSourceKind),
        Variable<String>(UploadStatus.done),
        Variable<String>(UploadStatus.duplicate),
        for (final id in collectionIds) Variable<String>(id),
        Variable<int>(limit),
      ],
      readsFrom: {uploadQueue},
    ).get();
    return [
      for (final r in rows)
        WaitingPlainFile(
          queueId: r.read<int>('id'),
          name: r.readNullable<String>('display_name') ?? '',
          sizeBytes: r.readNullable<int>('size_bytes') ?? 0,
          failed: r.read<String>('status') == UploadStatus.failed,
        ),
    ];
  }
}
