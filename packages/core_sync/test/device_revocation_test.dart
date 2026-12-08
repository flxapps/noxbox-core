import 'dart:convert';
import 'dart:typed_data';

import 'package:core_storage/core_storage.dart';
import 'package:core_sync/core_sync.dart';
import 'package:core_sync/testing.dart';
import 'package:test/test.dart';

import 'helpers.dart';

const nodeR = 'dddddddd-0000-4000-8000-000000000004';
const nodeN = 'eeeeeeee-0000-4000-8000-000000000005';

void main() {
  late MemoryObjectStore store;
  late int now;
  final open = <Device>[];

  Device device(String id, {int Function()? clock}) {
    final d = Device(
      id,
      store,
      nowMs: clock ?? () => now++,
      signing: FakeSyncSigning(id),
      fullListingEveryMs: 0,
    );
    open.add(d);
    return d;
  }

  String keyOf(String id) => base64Encode(FakeDeviceSigner(id).publicKey);

  Future<void> putSigned(
    String id,
    int seq,
    List<Op> ops,
    DeviceSigner signer,
  ) async {
    final key = OpBatch.keyFor(id, seq);
    final batch = OpBatch(v: 2, deviceId: id, seq: seq, createdMs: 0, ops: ops);
    await store.put(key, SignedJson.sign(batch.toJson(), key, signer));
  }

  Future<bool> fav(Device d, String fileId) async =>
      (await d.db.fileById(fileId))?.favorite ?? false;

  /// A with a source and three files, every device registered and pulled.
  Future<void> seed(Device a, List<Device> others) async {
    await a.engine.registerDevice('Mac', 'macos');
    await a.writer.emit(
      collectionCreated(Hlc.placeholder, 'src', 'Camera', kind: 'source'),
    );
    for (final f in ['f1', 'f2', 'f3']) {
      await a.writer.emit(fileAdded(Hlc.placeholder, f, 'src'));
    }
    expect((await a.engine.push()).ok, isTrue);
    for (final d in others) {
      await d.engine.registerDevice(
        'Device ${d.id.substring(0, 1)}',
        'android',
      );
      expect((await d.engine.pull()).ok, isTrue);
    }
    expect((await a.engine.pull()).ok, isTrue);
  }

  setUp(() {
    store = MemoryObjectStore();
    now = 1700000000000;
  });

  tearDown(() async {
    for (final d in open) {
      await d.close();
    }
    open.clear();
  });

  test('a pinned key stays: a forged record under a device id cannot swap '
      'it, and batches the other key signs are refused', () async {
    final a = device(nodeA);
    final b = device(nodeB);
    await seed(a, [b]);
    expect((await b.db.deviceById(nodeA))!.signKey, keyOf(nodeA));

    // Someone with the bucket keys and the master key, not A's signing key.
    final forger = FakeDeviceSigner('forger');
    const recordKey = 'devices/$nodeA';
    await store.put(
      recordKey,
      SignedJson.sign(
        {
          'v': 2,
          'name': 'Mac',
          'platform': 'macos',
          'createdMs': 1,
          'lastSeenMs': now,
          'signKey': base64Encode(forger.publicKey),
          'signedFromSeq': 1,
        },
        recordKey,
        forger,
      ),
    );
    final next = await a.db.kvGetInt(KvKeys.lastOwnSeq) + 1;
    await putSigned(nodeA, next, [
      favorite(hlc(now, 0, nodeA), 'f1', true),
    ], forger);

    final report = await b.engine.pull();
    expect(report.batchesRefused, 1);
    final row = (await b.db.deviceById(nodeA))!;
    expect(row.signKey, keyOf(nodeA));
    expect(row.refusedRecords, 1);
    expect(await fav(b, 'f1'), isFalse);

    // A goes on above the forged batch, and that applies.
    await a.writer.emit(favorite(Hlc.placeholder, 'f2', true));
    expect((await a.engine.push()).ok, isTrue);
    await b.engine.pull();
    expect(await fav(b, 'f2'), isTrue);
    expect(await fav(b, 'f1'), isFalse);
  });

  test(
    'a batch changed after it was signed, or with its signature cut off, '
    'is refused; batches from before the device had a key still apply',
    () async {
      // A starts as a build from before signing did.
      final legacy = Device(
        nodeA,
        store,
        nowMs: () => now++,
        fullListingEveryMs: 0,
      );
      open.add(legacy);
      await legacy.engine.registerDevice('Mac', 'macos');
      await legacy.writer.emit(
        collectionCreated(Hlc.placeholder, 'src', 'Camera', kind: 'source'),
      );
      await legacy.writer.emit(fileAdded(Hlc.placeholder, 'f1', 'src'));
      await legacy.writer.emit(fileAdded(Hlc.placeholder, 'f2', 'src'));
      expect((await legacy.engine.push()).batchesPushed, 1);

      // The same install after the update: same database, now with a key.
      final a = SyncEngine(
        db: legacy.db,
        store: store,
        crypto: const PlainSyncCrypto(),
        deviceId: nodeA,
        clock: legacy.clock,
        replicator: legacy.replicator,
        nowMs: () => now++,
        signing: FakeSyncSigning(nodeA),
        fullListingEveryMs: 0,
      );
      await a.registerDevice('Mac', 'macos');
      expect((await legacy.db.deviceById(nodeA))!.signedFromSeq, 2);
      await legacy.writer.emit(favorite(Hlc.placeholder, 'f1', true));
      expect((await a.push()).batchesPushed, 1);
      await legacy.writer.emit(favorite(Hlc.placeholder, 'f2', true));
      expect((await a.push()).batchesPushed, 1);

      final second = OpBatch.keyFor(nodeA, 2);
      final changed = utf8
          .decode(store.objects[second]!)
          .replaceFirst('"fileId":"f1"', '"fileId":"f2"');
      await store.put(second, Uint8List.fromList(utf8.encode(changed)));
      final third = OpBatch.keyFor(nodeA, 3);
      await store.put(third, SignedJson.split(store.objects[third]!)!.body);

      final b = device(nodeB);
      await b.engine.registerDevice('Phone', 'android');
      final report = await b.engine.pull();
      expect(report.batchesRefused, 2);
      expect(await b.db.fileById('f1'), isNotNull, reason: 'unsigned, seq 1');
      expect(await fav(b, 'f1'), isFalse);
      expect(await fav(b, 'f2'), isFalse);
      expect((await b.db.deviceById(nodeA))!.refusedBatches, 2);
    },
  );

  test('after a removal, what the remover had not seen of the removed device '
      'stays out: a batch written before the removal and one stamped years '
      'back alike', () async {
    final a = device(nodeA);
    final b = device(nodeB);
    final r = device(nodeR);
    await seed(a, [b, r]);

    await r.writer.emit(favorite(Hlc.placeholder, 'f1', true));
    expect((await r.engine.push()).batchesPushed, 1);
    await a.engine.pull();
    // Written before the removal, but A never saw it.
    await r.writer.emit(favorite(Hlc.placeholder, 'f2', true));
    expect((await r.engine.push()).batchesPushed, 1);

    final op = await a.engine.revokeDevice(a.writer, nodeR);
    expect(op!.seenSeq, 1);
    expect(op.targetKey, keyOf(nodeR));

    // After the removal, stamped long before anything in the library.
    await putSigned(nodeR, 3, [
      favorite(hlc(1000000000000, 0, nodeR), 'f3', true),
    ], FakeDeviceSigner(nodeR));

    expect((await b.engine.pull()).ok, isTrue);
    expect(await fav(b, 'f1'), isTrue);
    expect(await fav(b, 'f2'), isFalse);
    expect(await fav(b, 'f3'), isFalse);
    expect(await b.db.cursorFor(nodeR), OpBatch.keyFor(nodeR, 1));
    expect((await b.engine.revocations()).cutoffOf(nodeR), 1);

    await a.engine.pull();
    expect(await fav(a, 'f2'), isFalse);
    expect(await fav(a, 'f3'), isFalse);
  });

  test('clock skew moves nothing: a remover 40 days behind and a removed '
      'device a year ahead still cut at the same batch', () async {
    var behind = now - 40 * 24 * 60 * 60 * 1000;
    var ahead = now + 365 * 24 * 60 * 60 * 1000;
    final a = device(nodeA, clock: () => behind++);
    final b = device(nodeB);
    final r = device(nodeR, clock: () => ahead++);
    await seed(a, [b, r]);

    await r.writer.emit(favorite(Hlc.placeholder, 'f1', true));
    expect((await r.engine.push()).batchesPushed, 1);
    await a.engine.pull();
    await a.engine.revokeDevice(a.writer, nodeR);
    await r.writer.emit(favorite(Hlc.placeholder, 'f2', true));
    expect((await r.engine.push()).batchesPushed, 1);

    await b.engine.pull();
    expect(await fav(b, 'f1'), isTrue);
    expect(await fav(b, 'f2'), isFalse);
  });

  test('a removed device that writes on under its own id gets neither '
      'batches nor a new record applied, stops once it reads its removal, '
      'and cannot remove anyone', () async {
    final a = device(nodeA);
    final r = device(nodeR);
    await seed(a, [r]);
    final nameBefore = (await a.db.deviceById(nodeR))!.name;
    await a.engine.revokeDevice(a.writer, nodeR);

    // R has not pulled since.
    await r.writer.emit(favorite(Hlc.placeholder, 'f1', true));
    expect((await r.engine.push()).batchesPushed, 1);
    await r.engine.registerDevice('Not a phone', 'macos');

    await a.engine.pull();
    expect(await fav(a, 'f1'), isFalse);
    expect((await a.db.deviceById(nodeR))!.name, nameBefore);
    expect((await a.engine.revocations()).isRevoked(nodeR), isTrue);

    // A notice alone, with no op in any log, claiming R removed A unseen.
    final noticeKey = SyncEngine.noticeKeyOf(nodeA, nodeR);
    await store.put(
      noticeKey,
      SignedJson.sign(
        {
          'v': 1,
          'deviceId': nodeA,
          'by': nodeR,
          'hlc': hlc(now, 0, nodeR).pack(),
          'seenSeq': 0,
        },
        noticeKey,
        FakeDeviceSigner(nodeR),
      ),
    );
    await a.engine.pull();
    expect((await a.engine.revocations()).isRevoked(nodeA), isFalse);

    await r.engine.pull();
    expect((await r.engine.revocations()).isRevoked(nodeR), isTrue);
    expect((await r.engine.revocations()).isRevoked(nodeA), isFalse);
    await r.writer.emit(favorite(Hlc.placeholder, 'f2', true));
    expect((await r.engine.push()).batchesPushed, 0);
    await expectLater(
      r.engine.revokeDevice(r.writer, nodeA),
      throwsA(isA<DeviceRemoved>()),
    );
  });

  test('two devices that remove one at once agree on what stays of it: what '
      'either had taken', () async {
    final a = device(nodeA);
    final b = device(nodeB);
    final c = device(nodeC);
    final r = device(nodeR);
    await seed(a, [b, c, r]);

    await r.writer.emit(favorite(Hlc.placeholder, 'f1', true));
    await r.engine.push();
    await a.engine.pull();
    await r.writer.emit(favorite(Hlc.placeholder, 'f2', true));
    await r.engine.push();
    await b.engine.pull();
    // Neither has read the other's removal.
    expect((await a.engine.revokeDevice(a.writer, nodeR))!.seenSeq, 1);
    expect((await b.engine.revokeDevice(b.writer, nodeR))!.seenSeq, 2);
    await r.writer.emit(favorite(Hlc.placeholder, 'f3', true));
    await r.engine.push();

    for (final d in [c, a, b]) {
      await d.engine.pull();
    }
    for (final d in [a, b, c]) {
      expect((await d.engine.revocations()).cutoffOf(nodeR), 2);
      expect(await fav(d, 'f1'), isTrue);
      expect(await fav(d, 'f2'), isTrue);
      expect(await fav(d, 'f3'), isFalse);
    }
  });

  test(
    'two devices that remove each other unseen both stay removed on every '
    'device, and a removal by a third that had not seen that settles it',
    () async {
      final a = device(nodeA);
      final b = device(nodeB);
      final r = device(nodeR);
      await seed(a, [b, r]);

      await a.engine.revokeDevice(a.writer, nodeR);
      await r.engine.revokeDevice(r.writer, nodeA);
      for (final d in [b, a, r]) {
        await d.engine.pull();
      }
      for (final d in [a, b, r]) {
        final state = await d.engine.revocations();
        expect(state.isRevoked(nodeA), isTrue, reason: d.id);
        expect(state.isRevoked(nodeR), isTrue, reason: d.id);
      }

      await b.engine.revokeDevice(b.writer, nodeR);
      for (final d in [a, r, b]) {
        await d.engine.pull();
      }
      for (final d in [a, b, r]) {
        final state = await d.engine.revocations();
        expect(state.isRevoked(nodeR), isTrue, reason: d.id);
        expect(state.isRevoked(nodeA), isFalse, reason: d.id);
      }
      // A's own batches apply again where they had waited.
      await a.writer.emit(favorite(Hlc.placeholder, 'f3', true));
      expect((await a.engine.push()).batchesPushed, 1);
      await b.engine.pull();
      expect(await fav(b, 'f3'), isTrue);
    },
  );

  test(
    'a new device skips a snapshot of a removed device and one under '
    'another device name without its signature, and loads the real one',
    () async {
      final a = device(nodeA);
      final r = device(nodeR);
      await seed(a, [r]);
      final real = await a.engine.writeSnapshot();
      await a.engine.revokeDevice(a.writer, nodeR);

      // R, removed but still able to write to the bucket, leaves a snapshot
      // above everything, and one more under A's name, unsigned.
      await r.writer.emit(favorite(Hlc.placeholder, 'f1', true));
      final own = await r.engine.writeSnapshot();
      expect(own, isNotNull);
      final far = Hlc(now + 1000000, 0, nodeR).pack();
      final forged = SnapshotRef.manifestKeyFor(far, nodeA);
      await store.put(
        forged,
        Uint8List.fromList(
          utf8.encode(
            jsonEncode({
              'v': 2,
              'createdMs': now,
              'deviceId': nodeA,
              'newestHlc': far,
              'cursors': <String, String>{},
              'chunks': 0,
              'fileCount': 0,
            }),
          ),
        ),
      );

      final n = device(nodeN);
      await n.engine.registerDevice('New', 'android');
      expect((await n.engine.pull()).ok, isTrue);
      expect(await n.db.kvGet(KvKeys.lastSnapshotKey), real);
      expect(await n.db.fileById('f1'), isNotNull);
      expect(await fav(n, 'f1'), isFalse);
      expect((await n.engine.revocations()).isRevoked(nodeR), isTrue);

      // The next snapshot a device writes prunes the removed device's away,
      // so they cannot hold a place among the kept ones.
      await a.writer.emit(favorite(Hlc.placeholder, 'f2', true));
      await a.engine.pull();
      await a.engine.writeSnapshot();
      expect(
        store.objects.keys.where((k) => SnapshotRef.writerOfObject(k) == nodeR),
        isEmpty,
      );
    },
  );

  test('a device that joins after a removal is reported on the devices that '
      'were there, also when it removes one of them at once; the ones from '
      'before are not', () async {
    final a = device(nodeA);
    final r = device(nodeR);
    await seed(a, [r]);
    await a.engine.revokeDevice(a.writer, nodeR);
    await a.engine.pull();

    final n = device(nodeN);
    await n.engine.registerDevice('Phone', 'android');
    await n.engine.pull();
    // Joined with the old storage keys and the passphrase, it is a full
    // member, and the first thing it does is remove A.
    await n.engine.revokeDevice(n.writer, nodeA);
    await a.engine.pull();
    expect(
      await a.db.kvGet('${SyncEngine.kvNewDevicePrefix}$nodeN'),
      isNotNull,
    );
    expect((await a.engine.revocations()).isRevoked(nodeA), isTrue);
    expect(await a.db.kvGet('${SyncEngine.kvNewDevicePrefix}$nodeR'), isNull);
    expect(
      await n.db.kvGet('${SyncEngine.kvNewDevicePrefix}$nodeA'),
      isNull,
      reason: 'a device that just joined reports nobody',
    );
  });

  test('a removed device cannot move its own cutoff: its removals of itself '
      'count for nothing, two removed devices cannot hold each other up, and '
      'the order the removals are read in changes nothing', () {
    Revocation removal(String by, String target, int seen, int batch) =>
        Revocation(
          target: target,
          by: by,
          hlc: '$by>$target@$batch',
          seenSeq: seen,
          batchSeq: batch,
        );
    const far = 1 << 40;

    // R is removed with 10 of its batches applied. It then names a later
    // point in its own log, twice, and removes B from beyond its cutoff.
    final alone = [
      removal(nodeA, nodeR, 10, 5),
      removal(nodeR, nodeR, far, 11),
      removal(nodeR, nodeR, far, 12),
      removal(nodeR, nodeB, 0, 13),
    ];
    // R and C, both removed, each name a later point in the other's log.
    final together = [
      removal(nodeA, nodeR, 10, 5),
      removal(nodeA, nodeC, 10, 6),
      removal(nodeR, nodeC, far, 11),
      removal(nodeC, nodeR, far, 11),
      removal(nodeR, nodeB, 0, 12),
    ];
    for (final rows in [alone, together]) {
      for (final order in [rows, rows.reversed.toList()]) {
        final state = RevocationState.resolve(order);
        expect(state.cutoffOf(nodeR), 10);
        expect(state.isRevoked(nodeB), isFalse);
      }
    }
    expect(RevocationState.resolve(together).cutoffOf(nodeC), 10);
  });
}
