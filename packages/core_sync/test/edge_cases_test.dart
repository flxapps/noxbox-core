import 'dart:convert';
import 'dart:typed_data';

import 'package:core_storage/core_storage.dart';
import 'package:core_sync/core_sync.dart';
import 'package:core_sync/testing.dart';
import 'package:test/test.dart';

import 'helpers.dart';

/// Opens log objects of one device with a non-Format, non-Store exception,
/// the way a wrong op-log key surfaces from a real AEAD.
class _FailingCrypto extends PlainSyncCrypto {
  const _FailingCrypto(this.failPrefix);

  final String failPrefix;

  @override
  Uint8List openLog(Uint8List sealed, {required String ad}) {
    if (ad.startsWith(failPrefix)) throw _AeadFailure();
    return sealed;
  }
}

class _AeadFailure implements Exception {}

void main() {
  const col = 'col-1';
  const file = 'file-1';
  final created = collectionCreated(hlc(1000, 0, nodeA), col, 'Holiday');
  final added = fileAdded(hlc(1001, 0, nodeA), file, col);

  test('applyBatch keys the cursor by the object prefix, not the payload '
      'deviceId', () async {
    final db = LibraryDb.memory();
    addTearDown(db.close);
    final r = Replicator(db, const PlainSyncCrypto());
    final key = OpBatch.keyFor(nodeA, 1);
    await r.applyBatch(batch(nodeB, 1, [created, added]), key: key);
    expect(await db.cursorFor(nodeA), key);
    expect(await db.cursorFor(nodeB), isNull);
  });

  test('Op.fromJson tolerates optional fields of the wrong type', () {
    final op = Op.fromJson({
      't': 'filePrivateUpdated',
      'h': hlc(1, 0, nodeA).pack(),
      'fileId': file,
      'favorite': 1,
      'archived': 'yes',
      'hidden': null,
    });
    expect(op, isA<FilePrivateUpdated>());
    final p = op as FilePrivateUpdated;
    expect(p.favorite, isNull);
    expect(p.archived, isNull);
    expect(p.hidden, isNull);
    final c = Op.fromJson({
      't': 'collectionCreated',
      'h': hlc(1, 0, nodeA).pack(),
      'collectionId': col,
      'kind': 'album',
      'collectionKeyByMasterKey': wrap(),
      'name': '',
      'sourceDeviceId': 7,
    });
    expect((c as CollectionCreated).sourceDeviceId, isNull);
  });

  test('pull reports an undecryptable batch and still syncs the other '
      'devices', () async {
    final store = MemoryObjectStore();
    final now = steppingClock();
    final a = Device(nodeA, store, nowMs: now);
    final b = Device(nodeB, store, nowMs: now);
    addTearDown(() async {
      await a.close();
      await b.close();
    });
    await a.writer.createCollection(
      collectionId: col,
      kind: 'album',
      collectionKeyByMasterKey: wrap(col),
      nameSealed: sealText('Holiday'),
    );
    await a.engine.push();
    await b.writer.createCollection(
      collectionId: 'col-2',
      kind: 'album',
      collectionKeyByMasterKey: wrap('col-2'),
      nameSealed: sealText('Other'),
    );
    await b.engine.push();

    final cDb = LibraryDb.memory();
    addTearDown(cDb.close);
    final c = SyncEngine(
      db: cDb,
      store: store,
      crypto: const _FailingCrypto('ops/$nodeA/'),
      deviceId: nodeC,
      clock: HlcClock(nodeC, nowMs: now),
      nowMs: now,
    );
    final report = await c.pull();
    expect(report.errors, hasLength(1));
    expect(report.errors.single, isNot(contains(nodeA)));
    expect(await cDb.collectionById('col-2'), isNotNull);
    expect((await cDb.collectionById('col-2'))!.name, 'Other');
    expect(await cDb.cursorFor(nodeA), isNull);
    expect(await cDb.cursorFor(nodeB), OpBatch.keyFor(nodeB, 1));
  });

  test('local op after a restart dominates remote ops already applied even '
      'when the wall clock is behind', () async {
    final store = MemoryObjectStore();
    final a = Device(nodeA, store, nowMs: () => 1000);
    addTearDown(a.close);
    // Applied in an earlier session: the clock of this session never saw it.
    await a.replicator.applyBatch(
      batch(nodeB, 1, [
        created,
        added,
        favorite(hlc(5000, 0, nodeB), file, true),
      ]),
    );
    expect(a.clock.last, isNull);
    final op = await a.writer.setFavorite(file, false);
    expect(op.hlc > hlc(5000, 0, nodeB), isTrue);
    expect((await a.db.fileById(file))!.favorite, isFalse);
  });

  test(
    'snapshot bootstrap ignores keys under snapshots/ that are not HLCs',
    () async {
      final store = MemoryObjectStore();
      final now = steppingClock();
      final a = Device(nodeA, store, nowMs: now);
      addTearDown(a.close);
      await a.writer.createCollection(
        collectionId: col,
        kind: 'album',
        collectionKeyByMasterKey: wrap(col),
        nameSealed: sealText('Holiday'),
      );
      await a.engine.push();
      final key = await a.engine.writeSnapshot();
      expect(key, isNotNull);
      await store.put('snapshots/README', Uint8List.fromList([1, 2, 3]));

      final c = Device(nodeC, store, nowMs: now);
      addTearDown(c.close);
      final report = await c.engine.pull();
      expect(report.errors, isEmpty);
      expect(await c.db.kvGet(KvKeys.lastSnapshotKey), key);
      expect((await c.db.collectionById(col))!.name, 'Holiday');
    },
  );

  test('Hlc.tryParse and OpBatch.parseKey reject signs and whitespace', () {
    expect(Hlc.tryParse('+1700000000123-00ab-$nodeA'), isNull);
    expect(Hlc.tryParse(' 1700000000123-00ab-$nodeA'), isNull);
    expect(Hlc.tryParse('01700000000123-+0ab-$nodeA'), isNull);
    expect(Hlc.tryParse('01700000000123-00ab-$nodeA'), isNotNull);
    expect(OpBatch.parseKey('ops/$nodeA/+00000000001'), isNull);
    expect(OpBatch.parseKey('ops/$nodeA/ 00000000001'), isNull);
    expect(OpBatch.parseKey('ops/$nodeA/000000000001'), isNotNull);
  });

  test(
    'ops applied while a snapshot uploads still count towards the next',
    () async {
      late Device a;
      var armed = false;
      final store = MemoryObjectStore(
        onRequest: (op, key) async {
          if (armed && op == 'put' && key.startsWith('snapshots/')) {
            armed = false;
            await a.replicator.applyBatch(
              batch(nodeB, 2, [favorite(hlc(2000, 0, nodeB), file, true)]),
            );
          }
        },
      );
      a = Device(nodeA, store, nowMs: steppingClock(), snapshotThreshold: 2);
      addTearDown(a.close);
      await a.replicator.applyBatch(batch(nodeB, 1, [created, added]));
      armed = true;
      expect(await a.engine.maybeSnapshot(), isTrue);
      expect(await a.db.kvGetInt(KvKeys.opsSinceSnapshot), 1);
    },
  );

  test('tick counter overflow rolls into the next millisecond', () {
    final clock = HlcClock(nodeA, nowMs: () => 1000);
    clock.observe(Hlc(5000, Hlc.maxCounter, nodeB));
    final next = clock.tick();
    expect(next, Hlc(5001, 0, nodeA));
    expect(next > Hlc(5000, Hlc.maxCounter, nodeB), isTrue);
  });

  test(
    'push re-list after a seq conflict starts after the known seq',
    () async {
      final listed = <String?>[];
      final store = MemoryObjectStore();
      final a = Device(nodeA, store, nowMs: steppingClock());
      addTearDown(a.close);
      final spy = _ListSpy(store, listed);
      final engine = SyncEngine(
        db: a.db,
        store: spy,
        crypto: const PlainSyncCrypto(),
        deviceId: nodeA,
        clock: a.clock,
        replicator: a.replicator,
      );
      await a.db.kvSet(KvKeys.lastOwnSeq, '3');
      for (var i = 1; i <= 5; i++) {
        await store.put(OpBatch.keyFor(nodeA, i), Uint8List(1));
      }
      await a.writer.createCollection(
        collectionId: col,
        kind: 'album',
        collectionKeyByMasterKey: wrap(),
        nameSealed: sealText('x'),
      );
      final report = await engine.push();
      expect(report.errors, isEmpty);
      expect(store.objects.containsKey(OpBatch.keyFor(nodeA, 6)), isTrue);
      expect(listed, [OpBatch.keyFor(nodeA, 3)]);
    },
  );

  test('json round trip keeps omitted optional fields omitted', () {
    final op = FilePrivateUpdated(hlc(1, 0, nodeA), fileId: file, hidden: true);
    final json = jsonDecode(jsonEncode(op.toJson())) as Map;
    expect(json.containsKey('favorite'), isFalse);
    expect(json.containsKey('archived'), isFalse);
    final back = Op.fromJson(Map<String, dynamic>.from(json));
    expect((back as FilePrivateUpdated).hidden, isTrue);
    expect(back.favorite, isNull);
  });

  test('hostile numbers in metadata stay off the position columns and do not '
      'stop the batch', () async {
    final db = LibraryDb.memory();
    addTearDown(db.close);
    final r = Replicator(db, const PlainSyncCrypto());
    FileAdded located(String id, String position, int wall) => FileAdded(
      hlc(wall, 0, nodeA),
      fileId: id,
      collectionId: col,
      fileKeyByCollectionKey: wrap(id),
      meta: sealText(
        '{"v":1,"fileName":"a.jpg","captureMs":1700000000000,$position}',
      ),
      originalBytes: 1,
      thumbSBytes: 1,
      thumbLBytes: 1,
      blobEncVersion: 1,
      fileEncVersion: 2,
    );
    await r.applyBatch(
      batch(nodeA, 1, [
        created,
        located('huge', '"lat":1e999,"lon":13.4', 1001),
        located('range', '"lat":52.5,"lon":500', 1002),
        located('good', '"lat":52.5,"lon":13.4', 1003),
      ]),
    );
    for (final id in const ['huge', 'range']) {
      final row = (await db.fileById(id))!;
      expect(row.metaJson, isNotNull, reason: id);
      expect((row.lat, row.lon), (null, null), reason: id);
    }
    final good = (await db.fileById('good'))!;
    expect((good.lat, good.lon), (52.5, 13.4));
    await r.applyBatch(
      batch(nodeA, 2, [
        FileMetaUpdated(
          hlc(2000, 0, nodeA),
          fileId: 'good',
          meta: sealText('{"v":1,"fileName":"a.jpg","lat":48.1,"lon":11.5}'),
        ),
      ]),
    );
    final moved = (await db.fileById('good'))!;
    expect((moved.lat, moved.lon), (48.1, 11.5));
    await r.applyBatch(
      batch(nodeA, 3, [
        FileMetaUpdated(
          hlc(3000, 0, nodeA),
          fileId: 'good',
          meta: sealText('{"v":1,"fileName":"a.jpg"}'),
        ),
      ]),
    );
    final cleared = (await db.fileById('good'))!;
    expect((cleared.lat, cleared.lon), (null, null));
  });

  test('metadata nested deeper than SQLite parses stays unopened and does not '
      'stop the batch', () async {
    final db = LibraryDb.memory();
    addTearDown(db.close);
    final r = Replicator(db, const PlainSyncCrypto());
    final nested = '${'[' * 2500}${']' * 2500}';
    await r.applyBatch(
      batch(nodeA, 1, [
        created,
        FileAdded(
          hlc(1002, 0, nodeA),
          fileId: 'deep',
          collectionId: col,
          fileKeyByCollectionKey: wrap('deep'),
          meta: sealText('{"v":1,"fileName":"a.jpg","ext":{"x":$nested}}'),
          originalBytes: 1,
          thumbSBytes: 1,
          thumbLBytes: 1,
        ),
        added,
      ]),
    );
    expect((await db.fileById('deep'))!.metaJson, isNull);
    expect((await db.fileById(file))!.metaJson, isNotNull);
    expect(await db.cursorFor(nodeA), OpBatch.keyFor(nodeA, 1));
  });
}

/// Records the `startAfter` of every listing of the own prefix.
class _ListSpy implements ObjectStore {
  _ListSpy(this.inner, this.listed);

  final MemoryObjectStore inner;
  final List<String?> listed;

  @override
  Future<ListPage> list({
    required String prefix,
    String? startAfter,
    int maxKeys = 1000,
    String? delimiter,
  }) {
    if (prefix == 'ops/$nodeA/') listed.add(startAfter);
    return inner.list(
      prefix: prefix,
      startAfter: startAfter,
      maxKeys: maxKeys,
      delimiter: delimiter,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => Function.apply(
    _lookup(invocation.memberName),
    invocation.positionalArguments,
    invocation.namedArguments,
  );

  Function _lookup(Symbol name) => switch (name) {
    #put => inner.put,
    #get => inner.get,
    #head => inner.head,
    #delete => inner.delete,
    _ => throw UnsupportedError('$name'),
  };
}
