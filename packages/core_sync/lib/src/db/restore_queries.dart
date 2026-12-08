import 'package:drift/drift.dart';

import '../restore_plan.dart';
import 'library_db.dart';

/// How far a restore job has come, counted from its rows.
class RestoreCounts {
  const RestoreCounts({
    required this.pending,
    required this.restored,
    required this.there,
    required this.failed,
    required this.gone,
    required this.bytesDone,
    required this.bytesTotal,
    required this.sidecarsMissing,
  });

  final int pending;
  final int restored;
  final int there;
  final int failed;
  final int gone;

  /// Sizes of the items that are through, failed ones aside.
  final int bytesDone;
  final int bytesTotal;
  final int sidecarsMissing;

  int get total => pending + restored + there + failed + gone;
}

extension RestoreQueries on LibraryDb {
  /// Every file of the library, deleted ones and skeletons of a `fileAdded` not
  /// seen yet aside.
  Future<List<RestoreFileFacts>> restoreFileFacts() async {
    final rows = await customSelect(
      '''
      SELECT id, created_hlc, file_name, size_bytes, kind, pair_id, pair_role,
             hidden, trashed_ms, meta_json IS NOT NULL AS readable
      FROM files WHERE deleted_hlc IS NULL AND created_hlc <> ''
      ''',
      readsFrom: {files},
    ).get();
    return [
      for (final r in rows)
        RestoreFileFacts(
          id: r.read<String>('id'),
          createdHlc: r.read<String>('created_hlc'),
          fileName: r.read<bool>('readable')
              ? r.readNullable<String>('file_name')
              : null,
          sizeBytes: r.readNullable<int>('size_bytes') ?? 0,
          kind: r.readNullable<String>('kind'),
          pairId: r.readNullable<String>('pair_id'),
          pairRole: r.readNullable<String>('pair_role'),
          hidden: r.read<bool>('hidden'),
          trashed: r.readNullable<int>('trashed_ms') != null,
        ),
    ];
  }

  /// File id to the collections holding it.
  Future<Map<String, List<String>>> restoreMemberships() async {
    final rows = await customSelect(
      'SELECT file_id, collection_id FROM file_collections WHERE removed = 0',
      readsFrom: {fileCollections},
    ).get();
    final out = <String, List<String>>{};
    for (final r in rows) {
      (out[r.read<String>('file_id')] ??= []).add(
        r.read<String>('collection_id'),
      );
    }
    return out;
  }

  /// The one job there is, if any: only one exists at a time.
  Future<RestoreJobRow?> currentRestoreJob() =>
      (select(restoreJobs)
            ..orderBy([(j) => OrderingTerm.desc(j.id)])
            ..limit(1))
          .getSingleOrNull();

  /// Makes the job and its rows in one transaction, so a kill leaves no half.
  Future<RestoreJobRow> createRestoreJob({
    required String mode,
    required String label,
    required String? targetPath,
    required String? bookmark,
    required bool sidecars,
    required List<PlannedRestoreItem> items,
    required int nowMs,
  }) => transaction(() async {
    final id = await into(restoreJobs).insert(
      RestoreJobsCompanion.insert(
        mode: mode,
        label: label,
        targetPath: Value(targetPath),
        bookmark: Value(bookmark),
        sidecars: Value(sidecars),
        state: 'running',
        createdMs: nowMs,
      ),
    );
    await batch((b) {
      b.insertAll(restoreItems, [
        for (final item in items)
          RestoreItemsCompanion.insert(
            jobId: id,
            fileId: item.fileId,
            relPath: item.relPath,
            sizeBytes: item.sizeBytes,
          ),
      ]);
    });
    return (select(restoreJobs)..where((j) => j.id.equals(id))).getSingle();
  });

  Future<RestoreCounts> restoreCounts(int jobId) async {
    final rows = await customSelect(
      '''
      SELECT status, COUNT(*) AS n, COALESCE(SUM(size_bytes), 0) AS bytes,
             SUM(sidecar_missing) AS sidecars
      FROM restore_items WHERE job_id = ? GROUP BY status
      ''',
      variables: [Variable<int>(jobId)],
      readsFrom: {restoreItems},
    ).get();
    var pending = 0, restored = 0, there = 0, failed = 0, gone = 0;
    var bytesDone = 0, bytesTotal = 0, sidecars = 0;
    for (final r in rows) {
      final n = r.read<int>('n');
      final bytes = r.read<int>('bytes');
      bytesTotal += bytes;
      sidecars += r.readNullable<int>('sidecars') ?? 0;
      switch (r.read<String>('status')) {
        case 'pending':
          pending = n;
        case 'restored':
          restored = n;
          bytesDone += bytes;
        case 'there':
          there = n;
          bytesDone += bytes;
        case 'failed':
          failed = n;
        default:
          gone = n;
          bytesDone += bytes;
      }
    }
    return RestoreCounts(
      pending: pending,
      restored: restored,
      there: there,
      failed: failed,
      gone: gone,
      bytesDone: bytesDone,
      bytesTotal: bytesTotal,
      sidecarsMissing: sidecars,
    );
  }

  Future<List<RestoreItemRow>> pendingRestoreItems(
    int jobId, {
    required int afterId,
    required int limit,
  }) =>
      (select(restoreItems)
            ..where(
              (i) =>
                  i.jobId.equals(jobId) &
                  i.status.equals('pending') &
                  i.id.isBiggerThanValue(afterId),
            )
            ..orderBy([(i) => OrderingTerm.asc(i.id)])
            ..limit(limit))
          .get();

  Future<List<RestoreItemRow>> failedRestoreItems(
    int jobId, {
    required int limit,
  }) =>
      (select(restoreItems)
            ..where((i) => i.jobId.equals(jobId) & i.status.equals('failed'))
            ..orderBy([(i) => OrderingTerm.asc(i.id)])
            ..limit(limit))
          .get();

  /// What may have left something in the target: not through, and either
  /// holding a name or started.
  Future<List<RestoreItemRow>> unfinishedRestoreItems(int jobId) =>
      (select(restoreItems)..where(
            (i) =>
                i.jobId.equals(jobId) &
                i.status.isIn(const ['pending', 'failed']),
          ))
          .get();

  Future<void> updateRestoreItem(int id, RestoreItemsCompanion change) =>
      (update(restoreItems)..where((i) => i.id.equals(id))).write(change);

  /// Failed rows go back to waiting, with what they held.
  Future<void> retryFailedRestoreItems(int jobId) =>
      (update(
        restoreItems,
      )..where((i) => i.jobId.equals(jobId) & i.status.equals('failed'))).write(
        const RestoreItemsCompanion(
          status: Value('pending'),
          reason: Value(null),
        ),
      );

  Future<void> setRestoreJobState(
    int jobId,
    String state, {
    String? stopReason,
  }) => (update(restoreJobs)..where((j) => j.id.equals(jobId))).write(
    RestoreJobsCompanion(state: Value(state), stopReason: Value(stopReason)),
  );

  Future<void> deleteRestoreJob(int jobId) => transaction(() async {
    await (delete(restoreItems)..where((i) => i.jobId.equals(jobId))).go();
    await (delete(restoreJobs)..where((j) => j.id.equals(jobId))).go();
  });
}
