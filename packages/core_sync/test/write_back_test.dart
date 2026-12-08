import 'dart:convert';

import 'package:core_storage/core_storage.dart';
import 'package:core_sync/core_sync.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';

import 'helpers.dart';

Future<void> _lose(MemoryObjectStore store, String prefix) async {
  final keys = [
    for (final k in store.objects.keys)
      if (k.startsWith(prefix)) k,
  ];
  await store.deleteMany(keys);
}

Future<String> _dump(LibraryDb db) async => jsonEncode(await canonicalDump(db));

Future<Set<String>> _favorites(LibraryDb db) async => {
  for (final f in await (db.select(
    db.files,
  )..where((f) => f.favorite.equals(true))).get())
    f.id,
};

Future<Set<String>> _members(LibraryDb db, String collectionId) async => {
  for (final m
      in await (db.select(db.fileCollections)..where(
            (m) =>
                m.collectionId.equals(collectionId) & m.removed.equals(false),
          ))
          .get())
    m.fileId,
};

Future<SyncReport> _round(Device d) async {
  final pull = await d.engine.pull();
  final push = await d.engine.push();
  return pull..errors.addAll(push.errors);
}

/// A with a source, an album and favorites, B with an album of its own and a
/// favorite taken back; both in step, with snapshots in the bucket.
Future<(Device, Device)> _library(MemoryObjectStore store) async {
  final now = steppingClock();
  final a = Device(
    nodeA,
    store,
    nowMs: now,
    snapshotThreshold: 10,
    snapshotChunkRows: 25,
  );
  final b = Device(
    nodeB,
    store,
    nowMs: now,
    snapshotThreshold: 10,
    snapshotChunkRows: 25,
  );
  await a.writer.emit(
    collectionCreated(Hlc.placeholder, 'src-a', 'Camera', kind: 'source'),
  );
  await a.writer.emit(collectionCreated(Hlc.placeholder, 'alb-1', 'Holiday'));
  for (var i = 0; i < 30; i++) {
    await a.writer.emit(fileAdded(Hlc.placeholder, 'fa-$i', 'src-a'));
    if (i < 10) {
      await a.writer.emit(
        FileAddedToCollection(
          Hlc.placeholder,
          fileId: 'fa-$i',
          collectionId: 'alb-1',
          fileKeyByCollectionKey: wrap('fa-$i'),
        ),
      );
    }
  }
  await a.writer.emit(favorite(Hlc.placeholder, 'fa-2', true));
  await a.writer.emit(favorite(Hlc.placeholder, 'fa-4', true));
  expect((await _round(a)).ok, isTrue);
  expect((await _round(b)).ok, isTrue);
  await b.writer.emit(collectionCreated(Hlc.placeholder, 'alb-2', 'Dogs'));
  await b.writer.emit(
    FileAddedToCollection(
      Hlc.placeholder,
      fileId: 'fa-20',
      collectionId: 'alb-2',
      fileKeyByCollectionKey: wrap('fa-20'),
    ),
  );
  await b.writer.emit(favorite(Hlc.placeholder, 'fa-4', false));
  for (final d in [b, a, b]) {
    expect((await _round(d)).ok, isTrue);
  }
  expect(
    store.objects.keys.where((k) => k.startsWith('snapshots/')),
    isNotEmpty,
  );
  return (a, b);
}

void main() {
  test('with every op and snapshot gone, a write-back lets a new device load '
      'the whole library', () async {
    final store = MemoryObjectStore();
    final (a, b) = await _library(store);
    await _lose(store, 'ops/');
    await _lose(store, 'snapshots/');

    final before = await a.engine.checkHistory();
    expect(before.damaged, isTrue);
    expect(before.writeBackHelps, isTrue);

    final held = await _dump(a.db);
    final report = await a.engine.writeBack(deviceName: 'A', platform: 'macos');
    expect(report.snapshotKey, isNotNull);
    expect(await _dump(a.db), held);
    expect((await a.engine.checkHistory()).damaged, isFalse);

    final c = Device(nodeC, store);
    expect((await c.engine.pull()).errors, isEmpty);
    expect(await _dump(c.db), held);
    expect(await _favorites(c.db), {'fa-2'});
    expect(await _members(c.db, 'alb-1'), {
      for (var i = 0; i < 10; i++) 'fa-$i',
    });
    expect(await _members(c.db, 'alb-2'), {'fa-20'});

    final r = await _round(b);
    expect(r.errors, isEmpty);
    expect(r.rebuilt, isFalse);
    expect(await _dump(b.db), held);
  });

  test('batches another device pushed and nobody read come back from its '
      'outbox under their seqs, and nobody rebuilds', () async {
    final store = MemoryObjectStore();
    final (a, b) = await _library(store);
    await b.writer.emit(favorite(Hlc.placeholder, 'fa-9', true));
    expect((await b.engine.push()).ok, isTrue);
    await b.writer.emit(favorite(Hlc.placeholder, 'fa-11', true));
    await _lose(store, 'ops/');
    await _lose(store, 'snapshots/');

    await a.engine.writeBack(deviceName: 'A', platform: 'macos');
    expect((await _round(b)).rebuilt, isFalse);
    final seen = await a.engine.checkHistory();
    final hole = seen.devices.firstWhere((d) => d.deviceId == nodeB);
    expect(hole.damaged, isTrue);
    expect(hole.fixableHere, isFalse, reason: 'only B holds those batches');

    final held = await _dump(b.db);
    final report = await b.engine.writeBack(
      deviceName: 'B',
      platform: 'android',
    );
    expect(report.ownBatchesRestored, greaterThan(0));
    final c = Device(nodeC, store);
    for (final d in [a, c, b, a, c]) {
      final r = await _round(d);
      expect(r.errors, isEmpty, reason: d.id);
      expect(r.rebuilt, isFalse, reason: d.id);
    }
    for (final d in [a, b, c]) {
      expect(await _dump(d.db), held, reason: d.id);
      expect((await d.engine.checkHistory()).damaged, isFalse, reason: d.id);
    }
    expect(await _favorites(c.db), {'fa-2', 'fa-9', 'fa-11'});
  });

  test(
    'a damaged newest snapshot is outranked by the write-back and stays',
    () async {
      final store = MemoryObjectStore();
      final (a, _) = await _library(store);
      final newest = (await listSnapshotsByHlc(store)).first.first;
      final noise = Uint8List.fromList(List.filled(32, 7));
      await store.put(newest.key, noise);
      final ahead = SnapshotRef.manifestKeyFor(
        Hlc(DateTime(2100).millisecondsSinceEpoch, 0, nodeB).pack(),
        nodeB,
      );
      await store.put(ahead, noise);
      expect(
        (await a.engine.checkHistory()).snapshot,
        SnapshotState.unreadable,
      );

      final before = Set.of(store.objects.keys);
      final report = await a.engine.writeBack(
        deviceName: 'A',
        platform: 'macos',
      );
      expect(store.objects.keys.toSet().containsAll(before), isTrue);
      expect(store.objects[ahead], noise);
      expect(
        SnapshotRef.parse(report.snapshotKey!)!.hlc >
            SnapshotRef.parse(ahead)!.hlc,
        isTrue,
      );
      final c = Device(nodeC, store);
      expect((await c.engine.pull()).errors, isEmpty);
      expect(await _dump(c.db), await _dump(a.db));
    },
  );
}
