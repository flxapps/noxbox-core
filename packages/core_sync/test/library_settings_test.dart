import 'dart:convert';

import 'package:core_storage/core_storage.dart';
import 'package:core_sync/core_sync.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  const key = LibrarySettings.trashRetentionDays;
  const day = 24 * 60 * 60 * 1000;

  test('op JSON shape round-trips', () {
    final op = LibrarySettingUpdated(
      hlc(1000, 2, nodeA),
      key: key,
      value: '14',
    );
    final json = jsonDecode(jsonEncode(op.toJson())) as Map;
    expect(json, {
      't': 'librarySettingUpdated',
      'h': hlc(1000, 2, nodeA).pack(),
      'key': 'trash.retentionDays',
      'value': '14',
    });
    final back = Op.fromJson(Map<String, dynamic>.from(json));
    expect(back, isA<LibrarySettingUpdated>());
    expect((back as LibrarySettingUpdated).key, key);
    expect(back.value, '14');
    expect(back.hlc, op.hlc);
  });

  test(
    'setLibrarySetting writes the row, the outbox and the watchers',
    () async {
      final a = Device(nodeA, MemoryObjectStore(), nowMs: steppingClock());
      addTearDown(a.close);
      final seen = <int>[];
      final sub = watchTrashRetentionDays(a.db).listen(seen.add);
      addTearDown(sub.cancel);
      await pumpEventQueue();
      expect(await trashRetentionDays(a.db), 30);

      final op = await a.writer.setLibrarySetting(key, '14');
      await pumpEventQueue();
      expect(await a.db.librarySetting(key), '14');
      expect(await a.db.watchLibrarySetting(key).first, '14');
      expect(await trashRetentionDays(a.db), 14);
      expect(seen, [30, 14]);
      final rows = await a.db.watchLibrarySettings().first;
      expect(rows.single.hlc, op.hlc.pack());
      expect(await a.db.pendingOutboxCount(), 1);
      expect(
        jsonDecode((await a.db.pendingOutbox()).single.opJson),
        op.toJson(),
      );

      // The same value again changes nothing the watcher would see.
      await a.writer.setLibrarySetting(key, '14');
      await pumpEventQueue();
      expect(seen, [30, 14]);
    },
  );

  test('an invalid stored value falls back to 30 days', () async {
    expect(parseTrashRetentionDays(null), 30);
    for (final allowed in LibrarySettings.allowedTrashRetentionDays) {
      expect(parseTrashRetentionDays('$allowed'), allowed);
    }
    for (final bad in ['', 'abc', '0', '-7', '1', '29', '365', '14.0']) {
      expect(parseTrashRetentionDays(bad), 30, reason: 'value "$bad"');
    }

    final a = Device(nodeA, MemoryObjectStore(), nowMs: steppingClock());
    addTearDown(a.close);
    await a.writer.setLibrarySetting(key, '7');
    expect(await trashRetentionDays(a.db), 7);
    await a.writer.setLibrarySetting(key, '0');
    expect(await a.db.librarySetting(key), '0');
    expect(await trashRetentionDays(a.db), 30);
    expect(await watchTrashRetentionDays(a.db).first, 30);

    const local = 1700000000000;
    final d = TrashPurgePolicy.decide(
      localNowMs: local,
      newestRemoteHlc: null,
      otherDevicesExist: false,
      retentionDays: await trashRetentionDays(a.db),
    );
    expect(d.cutoffMs, local - 30 * day);
  });

  test('settings travel through snapshots with their HLCs, also from a '
      'writer that did not know the op', () async {
    final store = MemoryObjectStore();
    final now = steppingClock();
    final a = Device(nodeA, store, nowMs: now);
    final c = Device(nodeC, store, nowMs: now);
    addTearDown(() async {
      await a.close();
      await c.close();
    });
    final op = await a.writer.setLibrarySetting(key, '14');
    final snapshot = Map<String, dynamic>.from(
      jsonDecode(jsonEncode(await a.engine.buildSnapshot())) as Map,
    );
    expect(snapshot['librarySettings'], [
      {'key': key, 'value': '14', 'hlc': op.hlc.pack()},
    ]);

    // A newer local write survives an older snapshot row.
    await c.replicator.applyBatch(
      batch(nodeB, 1, [
        LibrarySettingUpdated(
          Hlc(op.hlc.wallMs + 1, 0, nodeB),
          key: key,
          value: '60',
        ),
      ]),
    );
    await c.engine.applySnapshot(snapshot, key: 'snapshots/x');
    expect(await trashRetentionDays(c.db), 60);
    await c.db.delete(c.db.librarySettingRows).go();
    await c.engine.applySnapshot(snapshot, key: 'snapshots/x');
    final row = (await c.db.watchLibrarySettings().first).single;
    expect(row.value, '14');
    expect(row.hlc, op.hlc.pack());
    expect(await canonicalDump(c.db), await canonicalDump(a.db));

    // An older build stores the op verbatim and emits it under unknownOps.
    final d = Device(nodeB, store, nowMs: now);
    addTearDown(d.close);
    await d.engine.applySnapshot({
      'v': SyncEngine.singleObjectSnapshotVersion,
      'createdMs': 0,
      'deviceId': nodeC,
      'newestHlc': op.hlc.pack(),
      'files': const [],
      'collections': const [],
      'memberships': const [],
      'unknownOps': [op.toJson()],
      'cursors': const <String, String>{},
    }, key: 'snapshots/y');
    expect(await trashRetentionDays(d.db), 14);
    expect(await rowCount(d.db, d.db.unknownOps), 0);
    expect(await canonicalDump(d.db), await canonicalDump(a.db));
  });
}
