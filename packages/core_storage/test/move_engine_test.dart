import 'dart:typed_data';

import 'package:core_storage/core_storage.dart';
import 'package:crypto/crypto.dart';
import 'package:test/test.dart';

const primary = 'library-1';
const dropbox = 'dropbox-1';
const webdav = 'webdav-1';

const t0 = 1800000000000;
final day = const Duration(days: 1).inMilliseconds;

/// The library's side for a test: what is recorded where, what should be
/// where, and the hash of each original as uploaded, which stands in for the
/// decrypt and the content hash.
class FakeLedger implements MoveLedger {
  final rows = <String, Map<String, bool>>{};
  final wanted = <String, Set<String>>{};
  final digests = <String, Digest>{};
  final sizes = <String, int>{};
  final verified = <String>[];

  /// Waits to leave by file and store, as the library counts them: a later
  /// `fileStored` for the same file and store ends one.
  final leaving = <String, Map<String, int>>{};

  Set<String> held(String id) => {
    for (final e in (rows[id] ?? const <String, bool>{}).entries)
      if (e.value) e.key,
    if (!(rows[id] ?? const {}).containsKey(primary)) primary,
  };

  @override
  Future<List<MoveItem>> pending() async => [
    for (final id in wanted.keys)
      MoveItem(
        fileId: id,
        bytes: sizes[id]!,
        held: held(id),
        wanted: wanted[id]!,
        leavingSince: {...?leaving[id]},
        gone: {
          for (final e in (rows[id] ?? const <String, bool>{}).entries)
            if (!e.value) e.key,
        },
      ),
  ];

  @override
  Future<void> recordStored(String fileId, String storeId, bool present) async {
    (rows[fileId] ??= {})[storeId] = present;
    leaving[fileId]?.remove(storeId);
  }

  @override
  Future<void> recordLeaving(
    String fileId,
    String storeId,
    int sinceMs,
  ) async => (leaving[fileId] ??= {})[storeId] = sinceMs;

  @override
  Future<bool> verify(String fileId, ObjectStore store) async {
    verified.add(fileId);
    // As the app's ledger: a missing object reads back as false.
    if (await store.head(originalKeyOf(fileId)) == null) return false;
    final bytes = await store.get(originalKeyOf(fileId));
    return bytes.length == sizes[fileId] &&
        sha256.convert(bytes) == digests[fileId];
  }
}

/// A store whose writes land with one byte changed.
class FlippingStore extends MemoryObjectStore {
  @override
  Future<ObjectInfo> put(
    String key,
    Uint8List bytes, {
    bool ifNoneMatch = false,
    String? ifMatch,
    String contentType = 'application/octet-stream',
    bool publicRead = false,
  }) {
    final changed = Uint8List.fromList(bytes);
    if (key.endsWith('/original')) changed[0] ^= 0xff;
    return super.put(key, changed, ifNoneMatch: ifNoneMatch, ifMatch: ifMatch);
  }
}

Future<void> upload(
  MemoryObjectStore store,
  FakeLedger ledger,
  String id,
  int size,
  Set<String> wanted,
) async {
  final bytes = Uint8List.fromList(
    List.generate(size, (i) => (i * 7 + id.length) % 256),
  );
  await store.put(originalKeyOf(id), bytes);
  ledger
    ..sizes[id] = size
    ..digests[id] = sha256.convert(bytes)
    ..wanted[id] = wanted;
}

MoveEngine engine(
  FakeLedger ledger,
  MemoryObjectStore main,
  Map<String, ObjectStore> others, {
  int at = t0,
  String? leaveNowFrom,
}) => MoveEngine(
  leaseStore: main,
  stores: [
    MoveStore(primary, main),
    for (final e in others.entries) MoveStore(e.key, e.value),
  ],
  ledger: ledger,
  holder: 'device-a',
  leaveNowFrom: leaveNowFrom,
  margin: 0,
  concurrency: 1,
  nowMs: () => at,
);

void main() {
  test('a store with room for two of three takes two, the third stays where '
      'it is, and the copies left behind wait', () async {
    final main = MemoryObjectStore();
    final box = MemoryObjectStore()..capacityBytes = 2500;
    final ledger = FakeLedger();
    // Newest first, as the ledger orders them.
    for (final id in ['a', 'b', 'c']) {
      await upload(main, ledger, id, 1000, {dropbox});
    }

    final report = await engine(ledger, main, {dropbox: box}).run();

    expect(report.outcome, MoveOutcome.complete);
    expect(report.copied, 2);
    expect(report.deleted, 0);
    expect(report.leavingStarted, 2);
    expect(box.objects.keys, [originalKeyOf('a'), originalKeyOf('b')]);
    expect(main.objects, hasLength(3));
    expect(ledger.rows['a'], {dropbox: true});
    expect(ledger.leaving['a'], {primary: t0});
    expect(ledger.rows['c'], isNull);
    final full = report.full[dropbox]!;
    expect(full.freeBytes, 500);
    expect(full.neededBytes, 1000);
    expect(full.files, 1);
    // Only the third is still to move; the others only wait.
    expect(report.left, 1);
    expect(ledger.verified, ['a', 'b']);

    // Room made elsewhere: the next run takes the third.
    box.capacityBytes = 4000;
    final again = await engine(ledger, main, {
      dropbox: box,
    }, at: t0 + day).run();
    expect(again.copied, 1);
    expect(again.full, isEmpty);
    expect(again.left, 0);
    expect(ledger.leaving['c'], {primary: t0 + day});
  });

  test('a copy that does not read back as recorded is removed and nothing is '
      'deleted', () async {
    final main = MemoryObjectStore();
    final bad = FlippingStore();
    final ledger = FakeLedger();
    await upload(main, ledger, 'a', 1000, {webdav});

    final report = await engine(ledger, main, {webdav: bad}).run();

    expect(report.mismatched, 1);
    expect(report.deleted, 0);
    expect(main.objects.keys, [originalKeyOf('a')]);
    expect(bad.objects, isEmpty);
    expect(ledger.rows['a'], isNull);
  });

  test('a delete waits for a kept copy that reads back in this run, so a '
      'damaged copy never costs the last good one', () async {
    final main = MemoryObjectStore();
    final box = MemoryObjectStore();
    final ledger = FakeLedger();
    await upload(main, ledger, 'a', 1000, {dropbox});
    // Recorded as on Dropbox, by an earlier run or another device, and damaged
    // there since at the same size.
    await box.put(originalKeyOf('a'), Uint8List(1000));
    ledger.rows['a'] = {dropbox: true};

    final report = await engine(ledger, main, {dropbox: box}).run();

    expect(report.deleted, 0);
    expect(report.mismatched, 1);
    expect(main.objects.keys, [originalKeyOf('a')]);
    // The good copy on the primary read back, so the damaged one went and is
    // recorded as gone, for the next run to copy again.
    expect(box.objects, isEmpty);
    expect(ledger.rows['a'], {dropbox: false});

    final again = await engine(ledger, main, {dropbox: box}).run();
    expect(again.copied, 1);
    expect(again.deleted, 0);
    expect(main.objects.keys, [originalKeyOf('a')]);
    expect(ledger.rows['a'], {dropbox: true});
  });

  test('an original already in a store at the recorded size counts as there, '
      'and the delete still reads it back first', () async {
    final main = MemoryObjectStore();
    final box = MemoryObjectStore();
    final ledger = FakeLedger();
    await upload(main, ledger, 'a', 1000, {dropbox});
    await box.put(originalKeyOf('a'), main.objects[originalKeyOf('a')]!);

    final report = await engine(ledger, main, {dropbox: box}).run();

    expect(report.adopted, 1);
    expect(report.copied, 0);
    expect(report.leavingStarted, 1);
    expect(ledger.verified, ['a']);
    expect(ledger.leaving['a'], {primary: t0});
  });

  test('a copy that should leave waits out its time and goes only after a '
      'second read-back in a later run', () async {
    final main = MemoryObjectStore();
    final box = MemoryObjectStore();
    final ledger = FakeLedger();
    await upload(main, ledger, 'a', 1000, {dropbox});

    final first = await engine(ledger, main, {dropbox: box}).run();
    expect(first.copied, 1);
    expect(first.deleted, 0);
    expect(first.left, 0);
    expect(ledger.verified, ['a']);
    expect(ledger.leaving['a'], {primary: t0});

    // A day short of the end: nothing is read and nothing goes.
    final early = await engine(ledger, main, {
      dropbox: box,
    }, at: t0 + 6 * day).run();
    expect(early.deleted, 0);
    expect(ledger.verified, ['a']);
    expect(main.objects.keys, [originalKeyOf('a')]);

    // Past the end the copy on Dropbox is read back again first.
    final late = await engine(ledger, main, {
      dropbox: box,
    }, at: t0 + 7 * day).run();
    expect(late.deleted, 1);
    expect(ledger.verified, ['a', 'a']);
    expect(main.objects, isEmpty);
    expect(ledger.rows['a'], {dropbox: true, primary: false});
  });

  test('after the wait a copy that does not read back where the file belongs '
      'keeps the one that should leave', () async {
    final main = MemoryObjectStore();
    final box = MemoryObjectStore();
    final ledger = FakeLedger();
    await upload(main, ledger, 'a', 1000, {dropbox});
    await engine(ledger, main, {dropbox: box}).run();
    // Damaged on Dropbox during the wait, at the same size.
    await box.put(originalKeyOf('a'), Uint8List(1000));

    final report = await engine(ledger, main, {
      dropbox: box,
    }, at: t0 + 8 * day).run();

    expect(report.deleted, 0);
    expect(report.mismatched, 1);
    expect(main.objects.keys, [originalKeyOf('a')]);
    expect(ledger.rows['a'], {dropbox: false});
  });

  test('remove now goes without the wait after a read-back, and still keeps '
      'the last good copy', () async {
    final main = MemoryObjectStore();
    final box = MemoryObjectStore();
    final ledger = FakeLedger();
    await upload(main, ledger, 'a', 1000, {dropbox});
    await upload(main, ledger, 'b', 1000, {dropbox});
    await engine(ledger, main, {dropbox: box}).run();
    expect(ledger.leaving.keys, {'a', 'b'});
    // The copy of b on Dropbox is gone since, which the log does not know.
    await box.delete(originalKeyOf('b'));
    ledger.verified.clear();

    final report = await engine(
      ledger,
      main,
      {dropbox: box},
      at: t0 + day,
      leaveNowFrom: primary,
    ).run();

    expect(report.deleted, 1);
    expect(ledger.verified, ['a', 'b', 'b']);
    expect(main.objects.keys, [originalKeyOf('b')]);
    expect(ledger.rows['a'], {dropbox: true, primary: false});
    // The good copy of b read back on the home, so Dropbox is recorded as
    // without it and the next run copies it there again.
    expect(ledger.rows['b'], {dropbox: false});
  });
}
