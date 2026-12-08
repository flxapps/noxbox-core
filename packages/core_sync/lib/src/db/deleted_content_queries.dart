import 'package:drift/drift.dart';

import 'library_db.dart';
import 'media_rule.dart';
import 'queries.dart';

/// Values of `source_items.left_out`.
abstract final class SourceLeftOut {
  /// The library deleted this content for good.
  static const deleted = 'deleted';

  /// The person left it out when a first scan asked.
  static const review = 'review';
}

/// A row waiting for a look: what it is and the hash it was found with.
class UploadReviewRow {
  const UploadReviewRow(this.row, this.contentHash);

  final UploadQueueRow row;
  final String contentHash;
}

/// Content deleted for good, and the rows a first scan holds back for a look.
extension DeletedContentQueries on LibraryDb {
  /// Which of [fingerprints] the library holds as deleted.
  Future<Set<String>> deletedFingerprints(Iterable<String> fingerprints) async {
    final list = fingerprints.toSet().toList(growable: false);
    final found = <String>{};
    for (var at = 0; at < list.length; at += 500) {
      final chunk = list.skip(at).take(500).toList();
      final rows =
          await (select(deletedContents)..where(
                (d) => d.fingerprint.isIn(chunk) & d.deleted.equals(true),
              ))
              .get();
      found.addAll(rows.map((r) => r.fingerprint));
    }
    return found;
  }

  Future<bool> contentDeleted(String fingerprint) async =>
      (await deletedFingerprints([fingerprint])).isNotEmpty;

  /// Content hashes this device's `source_items` know for files that are
  /// tombstoned now, Files area aside: what a library deleted before it kept
  /// fingerprints.
  Future<Set<String>> deletedContentHashesKnownHere() async {
    final rows = await customSelect(
      'SELECT DISTINCT s.content_hash AS h FROM source_items s '
      'JOIN files f ON f.id = s.file_id '
      'WHERE s.content_hash IS NOT NULL AND f.deleted_hlc IS NOT NULL '
      'AND s.source_kind NOT IN (?, ?)',
      variables: [
        Variable<String>(kPlainFileSourceKind),
        Variable<String>(kFolderFileSourceKind),
      ],
      readsFrom: {sourceItems, files},
    ).get();
    return {for (final r in rows) r.read<String>('h')};
  }

  /// See [joinedLibrarySql].
  Future<bool> joinedLibrary(String deviceId) async {
    final row = await customSelect(
      joinedLibrarySql,
      variables: [Variable<String>(deviceId)],
      readsFrom: {files, collections, sourceItems},
    ).getSingle();
    return row.read<bool>('joined');
  }

  /// Rows marked for a look that nobody has hashed yet, oldest first. A row an
  /// explicit request queued is never asked about and stays out of this.
  Future<List<UploadQueueRow>> unsortedReviewRows({required int limit}) async {
    final rows = await customSelect(
      'SELECT q.* FROM kv k '
      "JOIN upload_queue q ON k.key = 'uploadReview:' || q.id "
      "WHERE k.key >= 'uploadReview:' AND k.key < 'uploadReview;' "
      "AND k.value = '1' AND q.status = ? AND $kUploadNotCancelled "
      'AND NOT $explicitUploadRowSql '
      'ORDER BY q.id LIMIT ?',
      variables: [
        Variable<String>(UploadStatus.pending),
        Variable<int>(limit),
      ],
      readsFrom: {kv, uploadQueue, uploadOperations},
    ).get();
    return [for (final r in rows) uploadQueue.map(r.data)];
  }

  /// How many rows wait for a look, and how many of the marked ones still have
  /// to be checked against the library first.
  Future<({int waiting, int checking})> uploadReviewCounts() async {
    final row = await customSelect(
      'SELECT '
      'COALESCE(SUM(q.status = ?), 0) AS waiting, '
      "COALESCE(SUM(q.status <> ? AND k.value = '1'), 0) AS checking "
      "FROM kv k JOIN upload_queue q ON k.key = 'uploadReview:' || q.id "
      "WHERE k.key >= 'uploadReview:' AND k.key < 'uploadReview;' "
      'AND q.status NOT IN (?, ?) AND $kUploadNotCancelled',
      variables: [
        Variable<String>(UploadStatus.review),
        Variable<String>(UploadStatus.review),
        Variable<String>(UploadStatus.done),
        Variable<String>(UploadStatus.duplicate),
      ],
      readsFrom: {kv, uploadQueue, uploadOperations},
    ).getSingle();
    return (
      waiting: row.read<int>('waiting'),
      checking: row.read<int>('checking'),
    );
  }

  /// Every row waiting for a look, oldest capture first.
  Future<List<UploadReviewRow>> uploadReviewRows() async {
    final rows = await customSelect(
      'SELECT q.*, k.value AS review_hash FROM upload_queue q '
      "JOIN kv k ON k.key = 'uploadReview:' || q.id "
      'WHERE q.status = ? AND $kUploadNotCancelled '
      'ORDER BY COALESCE(q.capture_ms, q.created_ms) DESC, q.id DESC',
      variables: [Variable<String>(UploadStatus.review)],
      readsFrom: {kv, uploadQueue, uploadOperations},
    ).get();
    return [
      for (final r in rows)
        UploadReviewRow(uploadQueue.map(r.data), r.read<String>('review_hash')),
    ];
  }

  /// A row whose content the library does not hold waits for a look.
  Future<void> holdForReview(int id, String contentHash, {required int nowMs}) =>
      transaction(() async {
        await kvSet(reviewUploadKvKey(id), contentHash);
        await markUploadStatus(id, UploadStatus.review, nowMs: nowMs);
      });

  /// The person wants [ids] up: they go back in the queue as rows of a
  /// routine scan, which still keeps out what the library deleted.
  Future<int> approveReview(List<int> ids, {required int nowMs}) =>
      transaction(() async {
        var n = 0;
        for (var at = 0; at < ids.length; at += 500) {
          final chunk = ids.skip(at).take(500).toList();
          await (delete(kv)..where(
                (k) => k.key.isIn([for (final id in chunk) reviewUploadKvKey(id)]),
              ))
              .go();
          n += await customUpdate(
            'UPDATE upload_queue SET status = ?, updated_ms = ? '
            'WHERE status = ? AND id IN '
            '(${List.filled(chunk.length, '?').join(', ')})',
            variables: [
              Variable<String>(UploadStatus.pending),
              Variable<int>(nowMs),
              Variable<String>(UploadStatus.review),
              for (final id in chunk) Variable<int>(id),
            ],
            updates: {uploadQueue},
            updateKind: UpdateKind.update,
          );
        }
        return n;
      });

  /// Rows waiting for a look go through the check again, say once the library
  /// gained their content or learnt it was deleted.
  Future<void> resortReview(List<int> ids, {required int nowMs}) =>
      transaction(() async {
        for (final id in ids) {
          await kvSet(reviewUploadKvKey(id), '1');
          await customUpdate(
            'UPDATE upload_queue SET status = ?, updated_ms = ? '
            'WHERE id = ? AND status = ?',
            variables: [
              Variable<String>(UploadStatus.pending),
              Variable<int>(nowMs),
              Variable<int>(id),
              Variable<String>(UploadStatus.review),
            ],
            updates: {uploadQueue},
            updateKind: UpdateKind.update,
          );
        }
      });

  /// Remembers [rows] as left out, so routine scans pass over them. The rows
  /// themselves are for the caller to cancel.
  Future<void> leaveOutReviewed(List<UploadReviewRow> rows, {required int nowMs}) =>
      transaction(() async {
        for (final r in rows) {
          await upsertSourceItem(
            sourceKind: r.row.sourceKind,
            sourceId: r.row.sourceId,
            contentHash: r.contentHash,
            backedUpMs: nowMs,
            leftOut: SourceLeftOut.review,
          );
        }
      });

  /// Items of [sourceKind] that stay out, by [SourceLeftOut] value.
  Future<Map<String, int>> leftOutCounts(String sourceKind) async {
    final rows = await customSelect(
      'SELECT left_out, COUNT(*) AS n FROM source_items '
      'WHERE source_kind = ? AND left_out IS NOT NULL GROUP BY left_out',
      variables: [Variable<String>(sourceKind)],
      readsFrom: {sourceItems},
    ).get();
    return {for (final r in rows) r.read<String>('left_out'): r.read<int>('n')};
  }

  /// Source ids of [sourceKind] that stay out.
  Future<Set<String>> leftOutSourceIds(String sourceKind) async {
    final rows =
        await (select(sourceItems)..where(
              (s) => s.sourceKind.equals(sourceKind) & s.leftOut.isNotNull(),
            ))
            .get();
    return {for (final r in rows) r.sourceId};
  }
}
