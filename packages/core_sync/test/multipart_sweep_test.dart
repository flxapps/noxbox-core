import 'package:core_storage/core_storage.dart';
import 'package:core_sync/core_sync.dart';
import 'package:core_sync/testing.dart';
import 'package:test/test.dart';

void main() {
  test('the sweep aborts old uploads nobody names, once a day', () async {
    final store = MemoryObjectStore();
    final db = LibraryDb.memory();
    addTearDown(db.close);
    var now = DateTime.utc(2026, 11, 1);
    store.initiatedNow = () => now;
    final engine = SyncEngine(
      db: db,
      store: store,
      crypto: const PlainSyncCrypto(),
      deviceId: 'dev',
      clock: HlcClock('dev'),
      nowMs: () => now.millisecondsSinceEpoch,
    );

    final dead = await store.createMultipartUpload('files/a/original');
    final queued = await store.createMultipartUpload('files/b/original');
    final rowId = await db.enqueueUpload(
      sourceKind: 'seed',
      sourceId: 'b',
      displayName: 'b',
      sizeBytes: 1,
      collectionId: 'c',
      nowMs: 0,
    );
    await db.markUploadStatus(
      rowId,
      UploadStatus.uploading,
      nowMs: 0,
      multipartUploadId: Value(queued),
    );

    now = now.add(const Duration(days: 6));
    final recent = await store.createMultipartUpload('files/c/original');
    expect(await engine.sweepMultipartUploads(), 0, reason: 'none old enough');

    now = now.add(const Duration(hours: 25));
    expect(await engine.sweepMultipartUploads(), 1);
    final left = await store.listMultipartUploads(prefix: '').toList();
    expect({for (final u in left) u.uploadId}, {queued, recent});
    expect(left.map((u) => u.uploadId), isNot(contains(dead)));

    store.initiatedNow = () => DateTime.utc(2020);
    await store.createMultipartUpload('files/d/original');
    expect(await engine.sweepMultipartUploads(), 0, reason: 'swept just now');
    now = now.add(const Duration(days: 1));
    expect(await engine.sweepMultipartUploads(), 1);
  });
}
