import 'dart:convert';

import 'package:drift/drift.dart';

import 'library_db.dart';
import 'media_rule.dart';
import 'queries.dart';

/// What started an operation, for the words next to its name.
abstract final class UploadOperationKind {
  static const drop = 'drop';
  static const files = 'files';
  static const share = 'share';

  /// Photos a friend added through a shared link. Before this kind they went in
  /// as [share], copied to the drop inbox rather than the share inbox.
  static const link = 'link';
  static const reimport = 'reimport';
  static const watched = 'watched';
  static const notImported = 'not_imported';
  static const applePhotos = 'apple_photos';
  static const cameraRoll = 'camera_roll';

  /// Photos brought in from a camera's own Wi-Fi.
  static const camera = 'camera';

  /// A photo merged on this device from the frames of a burst.
  static const merge = 'merge';

  /// A copy of a photo with its blur fixed on this device.
  static const fix = 'fix';

  /// Photos and videos read out of a messenger's chat export.
  static const chat = 'chat';

  /// Rows split off because their folder or album went. Never listed.
  static const removed = 'removed';
}

/// One import as Activity lists it, counted from an index.
class UploadOperationSummary {
  const UploadOperationSummary({
    required this.id,
    required this.kind,
    required this.name,
    required this.createdMs,
    required this.cancelling,
    required this.bookmarkId,
    required this.waiting,
    required this.active,
    required this.done,
    required this.duplicates,
    required this.failed,
    this.review = 0,
    required this.bytesLeft,
  });

  final int id;
  final String kind;
  final String name;
  final int createdMs;

  /// Cancelled, with rows still to remove.
  final bool cancelling;
  final String? bookmarkId;
  final int waiting;
  final int active;

  /// Rows uploaded by this operation, and rows found in the library already.
  final int done;
  final int duplicates;
  final int failed;

  /// Rows waiting for the person to say whether they go up.
  final int review;

  /// Plaintext bytes of the rows that have not ended.
  final int bytesLeft;

  int get left => waiting + active;

  /// Rows a cancel would remove from the queue.
  int get open => left + failed;

  @override
  bool operator ==(Object other) =>
      other is UploadOperationSummary &&
      other.id == id &&
      other.kind == kind &&
      other.name == name &&
      other.createdMs == createdMs &&
      other.cancelling == cancelling &&
      other.bookmarkId == bookmarkId &&
      other.waiting == waiting &&
      other.active == active &&
      other.done == done &&
      other.duplicates == duplicates &&
      other.failed == failed &&
      other.review == review &&
      other.bytesLeft == bytesLeft;

  @override
  int get hashCode => Object.hash(
    id,
    kind,
    name,
    createdMs,
    cancelling,
    bookmarkId,
    waiting,
    active,
    done,
    duplicates,
    failed,
    bytesLeft,
  );
}

/// A row of an operation, as its list of files shows it.
class UploadOperationFile {
  const UploadOperationFile({
    required this.id,
    required this.displayName,
    required this.sizeBytes,
    required this.status,
    required this.fileId,
    required this.mediaKind,
    required this.lastError,
    required this.parts,
  });

  final int id;
  final String displayName;
  final int sizeBytes;
  final String status;
  final String? fileId;
  final String? mediaKind;
  final String? lastError;

  /// Multipart parts already in the bucket.
  final int parts;
}

/// `upload_operations.kind` for rows of [sourceKind] from before operations, and
/// for rows a caller queued without naming one.
String uploadOperationKindOf(String sourceKind) => switch (sourceKind) {
  'staged_file' => UploadOperationKind.drop,
  kPlainFileSourceKind || kFolderFileSourceKind => UploadOperationKind.files,
  'macos_file' => UploadOperationKind.watched,
  'apple_photo' => UploadOperationKind.applePhotos,
  'android_asset' => UploadOperationKind.cameraRoll,
  _ => UploadOperationKind.drop,
};

/// Groups rows that have no operation yet by source kind and top collection, so
/// one dropped folder with its thousands of rows reads as one thing. A name comes
/// from the collection, or for a tombstone, which has none left, from the path it
/// was made for. All of it in SQLite but the walk up the tree, and nothing but
/// `operation_id` changes on a row.
Future<void> groupUploadsIntoOperations(
  LibraryDb db, {
  required int nowMs,
}) async {
  final pairs = await db
      .customSelect(
        'SELECT DISTINCT source_kind, collection_id FROM upload_queue '
        'WHERE operation_id IS NULL',
      )
      .get();
  if (pairs.isEmpty) return;
  final parentOf = <String, String?>{};
  final nameOf = <String, String?>{};
  for (final r
      in await db
          .customSelect('SELECT id, parent_id, name FROM collections')
          .get()) {
    final id = r.read<String>('id');
    parentOf[id] = r.readNullable<String>('parent_id');
    nameOf[id] = r.readNullable<String>('name');
  }
  final pathNameOf = <String, String>{};
  for (final r
      in await db
          .customSelect(
            'SELECT key, value FROM kv WHERE key >= ? AND key < ?',
            variables: [
              Variable<String>('sourceCollection:'),
              Variable<String>('sourceCollection;'),
            ],
          )
          .get()) {
    final path = r.read<String>('key');
    final slash = path.lastIndexOf('/');
    if (slash >= 0 && slash < path.length - 1) {
      pathNameOf[r.read<String>('value')] = path.substring(slash + 1);
    }
  }
  String topOf(String id) {
    final seen = <String>{id};
    var at = id;
    for (
      var up = parentOf[at];
      up != null && parentOf.containsKey(up) && seen.add(up);
      up = parentOf[at]
    ) {
      at = up;
    }
    return at;
  }

  final ops = <String, int>{};
  await db.customStatement(
    'CREATE TEMP TABLE IF NOT EXISTS upload_op_map '
    '(source_kind TEXT, collection_id TEXT, op_id INTEGER, '
    'PRIMARY KEY (source_kind, collection_id))',
  );
  await db.customStatement('DELETE FROM upload_op_map');
  for (final pair in pairs) {
    final kind = pair.read<String>('source_kind');
    final collection = pair.read<String>('collection_id');
    final top = topOf(collection);
    final key = '$kind\n$top';
    final op = ops[key] ??= await db
        .into(db.uploadOperations)
        .insert(
          UploadOperationsCompanion.insert(
            kind: uploadOperationKindOf(kind),
            name:
                nameOf[top] ??
                pathNameOf[top] ??
                pathNameOf[collection] ??
                _nameOfKind(kind),
            createdMs: nowMs,
          ),
        );
    await db.customStatement('INSERT INTO upload_op_map VALUES (?, ?, ?)', [
      kind,
      collection,
      op,
    ]);
  }
  await db.customStatement(
    'UPDATE upload_queue SET operation_id = (SELECT op_id FROM upload_op_map m '
    'WHERE m.source_kind = upload_queue.source_kind '
    'AND m.collection_id = upload_queue.collection_id) '
    'WHERE operation_id IS NULL',
  );
  await db.customStatement('DROP TABLE upload_op_map');
  await db.customStatement(
    'UPDATE upload_operations SET created_ms = COALESCE((SELECT MIN(created_ms) '
    'FROM upload_queue q WHERE q.operation_id = upload_operations.id), '
    'created_ms)',
  );
}

String _nameOfKind(String sourceKind) => switch (sourceKind) {
  kPlainFileSourceKind || kFolderFileSourceKind => 'Files',
  'apple_photo' => 'Apple Photos',
  'android_asset' => 'Camera roll',
  _ => 'Dropped files',
};

extension UploadOperationQueries on LibraryDb {
  /// A new operation, or the running one under [groupKey]: a folder that is
  /// scanned twice or a camera roll adds to what is already on its way.
  Future<int> ensureUploadOperation({
    required String kind,
    required String name,
    String? groupKey,
    String? bookmarkId,
    required int nowMs,
  }) => transaction(() async {
    if (groupKey != null) {
      final running =
          await (select(uploadOperations)
                ..where(
                  (o) => o.groupKey.equals(groupKey) & o.cancelledMs.isNull(),
                )
                ..orderBy([(o) => OrderingTerm.desc(o.id)])
                ..limit(1))
              .getSingleOrNull();
      if (running != null) return running.id;
    }
    return into(uploadOperations).insert(
      UploadOperationsCompanion.insert(
        kind: kind,
        name: name,
        groupKey: Value(groupKey),
        bookmarkId: Value(bookmarkId),
        createdMs: nowMs,
      ),
    );
  });

  /// Every operation with its rows counted, from the operation index alone, in
  /// the order they started. Operations with nothing left to say are in it too;
  /// what is worth a line is the caller's to say.
  Future<List<UploadOperationSummary>> uploadOperationSummaries() async {
    final rows = await customSelect(
      'SELECT o.id AS id, o.kind AS kind, o.name AS name, '
      'o.created_ms AS created_ms, o.cancelled_ms AS cancelled_ms, '
      'o.bookmark_id AS bookmark_id, q.status AS status, COUNT(q.id) AS n, '
      'COALESCE(SUM(q.size_bytes), 0) AS bytes '
      'FROM upload_operations o '
      'LEFT JOIN upload_queue q ON q.operation_id = o.id '
      'WHERE o.kind <> ? '
      'GROUP BY o.id, q.status ORDER BY o.created_ms, o.id',
      variables: [Variable<String>(UploadOperationKind.removed)],
      readsFrom: {uploadOperations, uploadQueue},
    ).get();
    final out = <int, _Tally>{};
    for (final r in rows) {
      final id = r.read<int>('id');
      final tally = out[id] ??= _Tally(
        id: id,
        kind: r.read<String>('kind'),
        name: r.read<String>('name'),
        createdMs: r.read<int>('created_ms'),
        cancelling: r.readNullable<int>('cancelled_ms') != null,
        bookmarkId: r.readNullable<String>('bookmark_id'),
      );
      final n = r.read<int>('n');
      final bytes = r.read<int>('bytes');
      switch (r.readNullable<String>('status')) {
        case null:
          break;
        case UploadStatus.pending:
          tally
            ..waiting += n
            ..bytesLeft += bytes;
        case UploadStatus.done:
          tally.done += n;
        case UploadStatus.duplicate:
          tally.duplicates += n;
        case UploadStatus.failed:
          tally
            ..failed += n
            ..bytesLeft += bytes;
        case UploadStatus.review:
          tally.review += n;
        default:
          tally
            ..active += n
            ..bytesLeft += bytes;
      }
    }
    return [for (final t in out.values) t.summary];
  }

  /// A page of an operation's rows that have not ended, in the order they go,
  /// after [afterId]: first those on their way, then those waiting, then failed.
  Future<List<UploadOperationFile>> uploadOperationFiles(
    int operationId, {
    int afterId = 0,
    required int limit,
  }) async {
    final rows = await customSelect(
      'SELECT id, display_name, size_bytes, status, file_id, media_kind, '
      'last_error, COALESCE(json_array_length(parts_json), 0) AS parts '
      'FROM upload_queue WHERE operation_id = ? AND id > ? '
      'AND status NOT IN (?, ?) ORDER BY id LIMIT ?',
      variables: [
        Variable<int>(operationId),
        Variable<int>(afterId),
        Variable<String>(UploadStatus.done),
        Variable<String>(UploadStatus.duplicate),
        Variable<int>(limit),
      ],
      readsFrom: {uploadQueue},
    ).get();
    return [
      for (final r in rows)
        UploadOperationFile(
          id: r.read<int>('id'),
          displayName: r.read<String>('display_name'),
          sizeBytes: r.read<int>('size_bytes'),
          status: r.read<String>('status'),
          fileId: r.readNullable<String>('file_id'),
          mediaKind: r.readNullable<String>('media_kind'),
          lastError: r.readNullable<String>('last_error'),
          parts: r.read<int>('parts'),
        ),
    ];
  }

  /// One small commit, after which no worker takes a row of the operation and
  /// nothing counts one. Removing them follows; a kill in between finishes on
  /// the next start.
  Future<void> markOperationCancelled(
    int id, {
    required bool removeUploaded,
    required int nowMs,
  }) => (update(uploadOperations)..where((o) => o.id.equals(id))).write(
    UploadOperationsCompanion(
      cancelledMs: Value(nowMs),
      removeUploaded: Value(removeUploaded),
    ),
  );

  Future<UploadOperationRow?> nextCancelledOperation() =>
      (select(uploadOperations)
            ..where((o) => o.cancelledMs.isNotNull())
            ..orderBy([(o) => OrderingTerm.asc(o.id)])
            ..limit(1))
          .getSingleOrNull();

  /// Which of [rowIds] belong to a cancelled operation.
  Future<Set<int>> cancelledAmong(Iterable<int> rowIds) async {
    final ids = rowIds.toList(growable: false);
    if (ids.isEmpty) return const {};
    final rows = await customSelect(
      'SELECT id FROM upload_queue '
      'WHERE id IN (${List.filled(ids.length, '?').join(', ')}) '
      'AND NOT $kUploadNotCancelled',
      variables: [for (final id in ids) Variable<int>(id)],
      readsFrom: {uploadQueue, uploadOperations},
    ).get();
    return {for (final r in rows) r.read<int>('id')};
  }

  /// A new cancelled operation that takes over the rows [where] says, in one
  /// commit. So rows whose folder went, or a part of an import, go the same way as
  /// a whole one. Null when no row matches. Rows that ended stay where they are.
  Future<int?> splitRowsIntoCancelled(
    String where,
    List<Variable<Object>> variables, {
    required int nowMs,
  }) => transaction(() async {
    final op = await into(uploadOperations).insert(
      UploadOperationsCompanion.insert(
        kind: UploadOperationKind.removed,
        name: '',
        createdMs: nowMs,
        cancelledMs: Value(nowMs),
      ),
    );
    final moved = await customUpdate(
      'UPDATE upload_queue SET operation_id = ? '
      'WHERE status NOT IN (?, ?) AND ($where)',
      variables: [
        Variable<int>(op),
        Variable<String>(UploadStatus.done),
        Variable<String>(UploadStatus.duplicate),
        ...variables,
      ],
      updates: {uploadQueue},
      updateKind: UpdateKind.update,
    );
    if (moved > 0) return op;
    await (delete(uploadOperations)..where((o) => o.id.equals(op))).go();
    return null;
  });

  /// Rows the operation holds, whatever their state.
  Future<int> uploadOperationRowCount(int id) async {
    final row = await customSelect(
      'SELECT COUNT(*) AS n FROM upload_queue WHERE operation_id = ?',
      variables: [Variable<int>(id)],
      readsFrom: {uploadQueue},
    ).getSingle();
    return row.read<int>('n');
  }

  /// Up to [limit] rows of the operation that never ended.
  Future<List<UploadQueueRow>> openRowsOfOperation(
    int id, {
    required int limit,
  }) =>
      (select(uploadQueue)
            ..where(
              (u) =>
                  u.operationId.equals(id) &
                  u.status.isIn(const [
                    UploadStatus.done,
                    UploadStatus.duplicate,
                  ]).not(),
            )
            ..orderBy([(u) => OrderingTerm.asc(u.id)])
            ..limit(limit))
          .get();

  /// `(file id of what was uploaded)`, up to [limit] rows that ended as done.
  Future<List<(int, String?)>> uploadedRowsOfOperation(
    int id, {
    required int limit,
  }) async {
    final rows = await customSelect(
      'SELECT id, file_id FROM upload_queue '
      'WHERE operation_id = ? AND status = ? ORDER BY id LIMIT ?',
      variables: [
        Variable<int>(id),
        Variable<String>(UploadStatus.done),
        Variable<int>(limit),
      ],
      readsFrom: {uploadQueue},
    ).get();
    return [
      for (final r in rows)
        (r.read<int>('id'), r.readNullable<String>('file_id')),
    ];
  }

  /// The collections rows of the operation are headed for.
  Future<Set<String>> collectionsOfOperation(int id) async {
    final rows = await customSelect(
      'SELECT DISTINCT collection_id FROM upload_queue WHERE operation_id = ?',
      variables: [Variable<int>(id)],
      readsFrom: {uploadQueue},
    ).get();
    return {for (final r in rows) r.read<String>('collection_id')};
  }

  /// One source id of the operation, to find what it was imported through.
  Future<UploadQueueRow?> sampleRowOfOperation(int id) =>
      (select(uploadQueue)
            ..where((u) => u.operationId.equals(id))
            ..limit(1))
          .getSingleOrNull();

  /// Finished rows and the operations they belonged to, once nothing of those is
  /// left to do. Keeps a row until then, so that a cancel can still count and
  /// remove what was uploaded. In steps, since one can hold 100,000 rows. A
  /// running operation can take new rows meanwhile, as a camera roll scan adds
  /// to one, and an operation that holds any row then stays for a later round.
  Future<void> pruneFinishedOperations({
    Set<String> scanning = const {},
    required int nowMs,
  }) async {
    final finished = await finishedUploadOperations(
      scanning: scanning,
      nowMs: nowMs,
    );
    for (final id in finished) {
      while (await removeFinishedRowsOfOperation(id, limit: 2000) > 0) {
        await Future<void>.delayed(const Duration(milliseconds: 4));
      }
      await customUpdate(
        'DELETE FROM upload_operations WHERE id = ? AND NOT EXISTS '
        '(SELECT 1 FROM upload_queue WHERE operation_id = ?)',
        variables: [Variable<int>(id), Variable<int>(id)],
        updates: {uploadOperations},
        updateKind: UpdateKind.delete,
      );
    }
  }

  /// The kv state of [rowIds] an interrupted upload left, by row id.
  Future<Map<int, Map<String, dynamic>>> uploadStatesOf(
    List<int> rowIds,
  ) async {
    if (rowIds.isEmpty) return const {};
    final rows =
        await (select(kv)..where(
              (k) => k.key.isIn([for (final id in rowIds) 'uploadState:$id']),
            ))
            .get();
    final out = <int, Map<String, dynamic>>{};
    for (final row in rows) {
      final id = int.tryParse(row.key.substring('uploadState:'.length));
      if (id == null) continue;
      try {
        final decoded = jsonDecode(row.value);
        if (decoded is Map) out[id] = decoded.cast<String, dynamic>();
      } on FormatException {
        out[id] = const {};
      }
    }
    return out;
  }

  /// Removes [rowIds] with what belongs to them in one commit.
  Future<void> removeUploadRows(List<int> rowIds) async {
    if (rowIds.isEmpty) return;
    await transaction(() async {
      await (delete(uploadQueue)..where((u) => u.id.isIn(rowIds))).go();
      await (delete(kv)..where(
            (k) => k.key.isIn([
              for (final id in rowIds) ...[
                'uploadState:$id',
                'uploadExplicit:$id',
                'uploadReview:$id',
              ],
            ]),
          ))
          .go();
    });
  }

  /// Up to [limit] rows of the operation that ended, removed. Returns how many.
  Future<int> removeFinishedRowsOfOperation(int id, {required int limit}) =>
      customUpdate(
        'DELETE FROM upload_queue WHERE id IN (SELECT id FROM upload_queue '
        'WHERE operation_id = ? AND status IN (?, ?) LIMIT ?)',
        variables: [
          Variable<int>(id),
          Variable<String>(UploadStatus.done),
          Variable<String>(UploadStatus.duplicate),
          Variable<int>(limit),
        ],
        updates: {uploadQueue},
        updateKind: UpdateKind.delete,
      );

  Future<void> deleteUploadOperation(int id) =>
      (delete(uploadOperations)..where((o) => o.id.equals(id))).go();

  /// Every cancelled operation, oldest first.
  Future<List<UploadOperationRow>> cancelledOperations() =>
      (select(uploadOperations)
            ..where((o) => o.cancelledMs.isNotNull())
            ..orderBy([(o) => OrderingTerm.asc(o.id)]))
          .get();

  /// What waits for [collectionIds]: how many files, how many bytes.
  Future<(int, int)> queuedInCollections(Iterable<String> collectionIds) async {
    final ids = collectionIds.toList(growable: false);
    if (ids.isEmpty) return (0, 0);
    final row = await customSelect(
      'SELECT COUNT(*) AS n, COALESCE(SUM(size_bytes), 0) AS b FROM upload_queue '
      'WHERE collection_id IN (${List.filled(ids.length, '?').join(', ')}) '
      'AND status NOT IN (?, ?) AND $kUploadNotCancelled',
      variables: [
        for (final id in ids) Variable<String>(id),
        Variable<String>(UploadStatus.done),
        Variable<String>(UploadStatus.duplicate),
      ],
      readsFrom: {uploadQueue, uploadOperations},
    ).getSingle();
    return (row.read<int>('n'), row.read<int>('b'));
  }

  /// Operations whose rows have all ended and that no scan in [scanning] still
  /// feeds. Only those that were not cancelled: a cancel removes its own. One that
  /// never got a row may be about to, so it stays for a while.
  Future<List<int>> finishedUploadOperations({
    Set<String> scanning = const {},
    required int nowMs,
  }) async {
    final rows = await customSelect(
      'SELECT o.id AS id, o.bookmark_id AS bookmark_id FROM upload_operations o '
      'WHERE o.cancelled_ms IS NULL AND NOT EXISTS (SELECT 1 FROM upload_queue q '
      'WHERE q.operation_id = o.id AND q.status NOT IN (?, ?)) AND (o.created_ms < ? '
      'OR EXISTS (SELECT 1 FROM upload_queue q WHERE q.operation_id = o.id))',
      variables: [
        Variable<String>(UploadStatus.done),
        Variable<String>(UploadStatus.duplicate),
        Variable<int>(nowMs - 10 * 60 * 1000),
      ],
      readsFrom: {uploadOperations, uploadQueue},
    ).get();
    return [
      for (final r in rows)
        if (!scanning.contains(r.readNullable<String>('bookmark_id')))
          r.read<int>('id'),
    ];
  }

  /// Ids a failed purge can pick up again on a later round, through the same
  /// list a permanent delete uses.
  Future<void> addPendingPurges(Iterable<String> fileIds) =>
      transaction(() async {
        final raw = await kvGet(KvKeys.pendingPurges);
        final list = <String>{};
        if (raw != null) {
          try {
            final decoded = jsonDecode(raw);
            if (decoded is List) list.addAll(decoded.whereType<String>());
          } on FormatException {
            // Rewritten below.
          }
        }
        list.addAll(fileIds);
        await kvSet(KvKeys.pendingPurges, jsonEncode(list.toList()));
      });
}

class _Tally {
  _Tally({
    required this.id,
    required this.kind,
    required this.name,
    required this.createdMs,
    required this.cancelling,
    required this.bookmarkId,
  });

  final int id;
  final String kind;
  final String name;
  final int createdMs;
  final bool cancelling;
  final String? bookmarkId;
  int waiting = 0;
  int active = 0;
  int done = 0;
  int duplicates = 0;
  int failed = 0;
  int review = 0;
  int bytesLeft = 0;

  UploadOperationSummary get summary => UploadOperationSummary(
    id: id,
    kind: kind,
    name: name,
    createdMs: createdMs,
    cancelling: cancelling,
    bookmarkId: bookmarkId,
    waiting: waiting,
    active: active,
    done: done,
    duplicates: duplicates,
    failed: failed,
    review: review,
    bytesLeft: bytesLeft,
  );
}
