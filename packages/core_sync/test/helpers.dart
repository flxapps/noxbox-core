import 'dart:convert';

import 'package:core_storage/core_storage.dart';
import 'package:core_sync/core_sync.dart';
import 'package:core_sync/testing.dart';
import 'package:drift/drift.dart';

const nodeA = 'aaaaaaaa-0000-4000-8000-000000000001';
const nodeB = 'bbbbbbbb-0000-4000-8000-000000000002';
const nodeC = 'cccccccc-0000-4000-8000-000000000003';

Hlc hlc(int wall, int counter, String node) => Hlc(wall, counter, node);

Map<String, dynamic> wrap([String tag = 'k']) => {'n': 'n-$tag', 'c': 'c-$tag'};

String sealText(String text) => base64Encode(utf8.encode(text));

String sealMeta({
  required String fileName,
  int captureMs = 1700000000000,
  String contentHash = 'hash',
  String mime = 'image/jpeg',
  String kind = 'image',
  int sizeBytes = 1234,
}) => sealText(
  jsonEncode({
    'v': 1,
    'fileName': fileName,
    'mime': mime,
    'kind': kind,
    'sizeBytes': sizeBytes,
    'contentHash': contentHash,
    'width': 100,
    'height': 80,
    'durationMs': null,
    'captureMs': captureMs,
    'tzOffsetMin': 120,
  }),
);

FileAdded fileAdded(
  Hlc h,
  String fileId,
  String collectionId, {
  String? fileName,
  int captureMs = 1700000000000,
  String? hash,
}) => FileAdded(
  h,
  fileId: fileId,
  collectionId: collectionId,
  fileKeyByCollectionKey: wrap(fileId),
  meta: sealMeta(
    fileName: fileName ?? '$fileId.jpg',
    captureMs: captureMs,
    contentHash: hash ?? 'hash-$fileId',
  ),
  originalBytes: 1000,
  thumbSBytes: 10,
  thumbLBytes: 100,
);

CollectionCreated collectionCreated(
  Hlc h,
  String id,
  String name, {
  String kind = 'album',
}) => CollectionCreated(
  h,
  collectionId: id,
  kind: kind,
  collectionKeyByMasterKey: wrap(id),
  name: sealText(name),
);

FilePrivateUpdated favorite(Hlc h, String fileId, bool value) =>
    FilePrivateUpdated(h, fileId: fileId, favorite: value);

OpBatch batch(String deviceId, int seq, List<Op> ops) =>
    OpBatch(deviceId: deviceId, seq: seq, createdMs: 0, ops: ops);

/// Everything two replicas must agree on, in a deterministic order.
Future<Map<String, dynamic>> canonicalDump(LibraryDb db) async {
  final files = await (db.select(
    db.files,
  )..orderBy([(f) => OrderingTerm.asc(f.id)])).get();
  final cols = await (db.select(
    db.collections,
  )..orderBy([(c) => OrderingTerm.asc(c.id)])).get();
  final members =
      await (db.select(db.fileCollections)..orderBy([
            (m) => OrderingTerm.asc(m.fileId),
            (m) => OrderingTerm.asc(m.collectionId),
          ]))
          .get();
  final unknown = await (db.select(
    db.unknownOps,
  )..orderBy([(u) => OrderingTerm.asc(u.hlc)])).get();
  final settings = await (db.select(
    db.librarySettingRows,
  )..orderBy([(s) => OrderingTerm.asc(s.key)])).get();
  return {
    'files': [for (final f in files) f.toJson()],
    'collections': [for (final c in cols) c.toJson()],
    'memberships': [for (final m in members) m.toJson()],
    'unknownOps': [for (final u in unknown) u.toJson()],
    'librarySettings': [for (final s in settings) s.toJson()],
  };
}

Future<int> rowCount(LibraryDb db, TableInfo table) async {
  final q = db.selectOnly(table)..addColumns([countAll()]);
  return (await q.getSingle()).read(countAll()) ?? 0;
}

/// One simulated device: its own database, clock, writer and engine on a
/// shared [MemoryObjectStore].
class Device {
  Device(
    this.id,
    this.store, {
    int Function()? nowMs,
    int snapshotThreshold = 500,
    int snapshotMinIntervalMs = 0,
    int snapshotsKept = 2,
    int snapshotChunkRows = 5000,
    this.signing,
    int fullListingEveryMs = 9 * 60 * 1000,
  }) : db = LibraryDb.memory(),
       clock = HlcClock(id, nowMs: nowMs) {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    replicator = Replicator(db, const PlainSyncCrypto());
    writer = OpWriter(db, replicator, clock, id, nowMs: nowMs);
    engine = SyncEngine(
      db: db,
      store: store,
      crypto: const PlainSyncCrypto(),
      deviceId: id,
      clock: clock,
      nowMs: nowMs,
      replicator: replicator,
      snapshotThreshold: snapshotThreshold,
      snapshotMinIntervalMs: snapshotMinIntervalMs,
      snapshotsKept: snapshotsKept,
      snapshotChunkRows: snapshotChunkRows,
      signing: signing,
      fullListingEveryMs: fullListingEveryMs,
    );
  }

  final String id;

  /// Signs this device's batches, record and snapshots; null for a device
  /// from before signing.
  final SyncSigning? signing;
  final MemoryObjectStore store;
  final LibraryDb db;
  final HlcClock clock;
  late final Replicator replicator;
  late final OpWriter writer;
  late final SyncEngine engine;

  Future<void> close() => db.close();
}

/// Monotonic wall clock for tests: every call advances by one millisecond.
int Function() steppingClock([int start = 1700000000000]) {
  var t = start;
  return () => t++;
}
