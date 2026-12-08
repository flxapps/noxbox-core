import 'package:core_storage/core_storage.dart';
import 'package:core_sync/core_sync.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  test('every file counts once, under the highest source above its primary '
      'collection, and both splits add up to the usage total', () async {
    final a = Device(nodeA, MemoryObjectStore(), nowMs: steppingClock());
    addTearDown(a.close);

    Future<void> create(String id, String kind) => a.writer.createCollection(
      collectionId: id,
      kind: kind,
      collectionKeyByMasterKey: wrap(id),
      nameSealed: sealText(id),
    );
    Future<void> add(String file, String collection, int bytes) =>
        a.writer.addFile(
          fileId: file,
          collectionId: collection,
          fileKeyByCollectionKey: wrap(file),
          metaSealed: sealMeta(fileName: '$file.jpg', contentHash: file),
          originalBytes: bytes,
          thumbSBytes: 1,
          thumbLBytes: 2,
        );

    await create('fotos', 'source');
    await create('fotos-2006', 'album');
    await create('fotos-2006-rom', 'album');
    await create('gone', 'album');
    await create('phone', 'source');
    await create('favourites', 'album');
    await a.writer.moveCollection('fotos-2006', 'fotos');
    await a.writer.moveCollection('gone', 'fotos-2006');
    await a.writer.moveCollection('fotos-2006-rom', 'gone');

    // Two levels down from the source, and also a member of another source
    // and of a plain album: still one file, under its primary collection.
    await add('deep', 'fotos-2006-rom', 1000);
    await a.writer.addToCollection('deep', 'phone', wrap('deep'));
    await a.writer.addToCollection('deep', 'favourites', wrap('deep'));
    // A deleted album hands its children up, so this stays under `fotos`.
    await a.writer.deleteCollection('gone');
    await add('root', 'fotos', 100);
    await add('phone-1', 'phone', 10);
    // Primary membership removed: falls to the collection it is still in.
    await add('moved', 'fotos', 5);
    await a.writer.addToCollection('moved', 'phone', wrap('moved'));
    await a.writer.removeFromCollection('moved', 'fotos');
    await add('album-only', 'favourites', 7);
    await add('trashed', 'phone', 20);
    await a.writer.trash('trashed');
    await add('deleted', 'phone', 9999);
    await a.writer.deletePermanently('deleted');

    final b = await a.db.storageBreakdown();
    expect(
      {for (final s in b.sources) s.name: s.usage.originalBytes},
      {'fotos': 1100, 'phone': 35},
    );
    expect(b.sources.first.name, 'fotos');
    expect(b.sources.first.usage.count, 2);
    expect(b.noSource.originalBytes, 7);
    expect(b.noSource.count, 1);

    final total = await a.db.storageUsage();
    final bySource = b.sources.fold(b.noSource, (sum, s) => sum + s.usage);
    final byKind = b.images + b.videos + b.otherKinds;
    for (final split in [bySource, byKind]) {
      expect(split.count, total.fileCount);
      expect(split.originalBytes, total.originalBytes);
      expect(split.thumbBytes, total.thumbBytes);
    }
  });
}
