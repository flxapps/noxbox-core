import 'package:core_storage/core_storage.dart';
import 'package:core_sync/core_sync.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  late MemoryObjectStore store;
  late int now;
  late Device a;
  late Device b;

  Future<bool> favoriteOnA(String fileId) async =>
      (await a.db.fileById(fileId))?.favorite ?? false;

  setUp(() async {
    store = MemoryObjectStore();
    now = 1700000000000;
    a = Device(nodeA, store, nowMs: () => now);
    b = Device(nodeB, store, nowMs: () => now);
    await a.writer.emit(
      collectionCreated(Hlc.placeholder, 'src', 'Camera', kind: 'source'),
    );
    await a.writer.emit(fileAdded(Hlc.placeholder, 'f1', 'src'));
    await a.writer.emit(fileAdded(Hlc.placeholder, 'f2', 'src'));
    for (var i = 0; i < 2; i++) {
      for (final d in [a, b]) {
        expect((await d.engine.pull()).ok, isTrue);
        expect((await d.engine.push()).ok, isTrue);
      }
      now += 15000;
    }
  });

  test(
    'a batch whose head never went up is read by the next full listing',
    () async {
      final staleHead = store.objects[SyncEngine.headKeyOf(nodeB)]!;
      await b.writer.emit(favorite(Hlc.placeholder, 'f1', true));
      expect((await b.engine.push()).batchesPushed, 1);
      // As if the process died between the batch and the head.
      await store.put(SyncEngine.headKeyOf(nodeB), staleHead);

      await a.engine.pull();
      expect(await favoriteOnA('f1'), isFalse, reason: 'the head is unchanged');
      now += a.engine.fullListingEveryMs;
      await a.engine.pull();
      expect(await favoriteOnA('f1'), isTrue);
    },
  );

  test('a device without a head is read in every round', () async {
    await b.writer.emit(favorite(Hlc.placeholder, 'f2', true));
    expect((await b.engine.push()).batchesPushed, 1);
    await store.delete(SyncEngine.headKeyOf(nodeB));

    await a.engine.pull();
    expect(await favoriteOnA('f2'), isTrue);
  });
}
