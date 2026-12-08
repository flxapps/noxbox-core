import 'dart:convert';

import 'db/library_db.dart';
import 'db/queries.dart';
import 'hlc.dart';
import 'ops.dart';
import 'pairing.dart';
import 'replicator.dart';

/// Emits local ops: stamps them with the clock, applies them to the local
/// database and queues them in the outbox for `SyncEngine.push()`.
class OpWriter {
  OpWriter(
    this.db,
    this.replicator,
    this.clock,
    this.deviceId, {
    int Function()? nowMs,
  }) : _nowMs = nowMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final LibraryDb db;
  final Replicator replicator;
  final HlcClock clock;
  final String deviceId;
  final int Function() _nowMs;

  /// Stamps [op] (built with [Hlc.placeholder]) with `clock.tick()`, applies
  /// it locally and enqueues it. Returns the stamped op.
  ///
  /// The clock first observes the newest HLC the database has applied. The
  /// clock object only remembers what it saw in this process, so after a
  /// restart on a device whose wall clock is behind the ops it already holds,
  /// a bare tick would lose last-writer-wins against them. Reading the value
  /// inside the transaction also covers a pull that commits between two
  /// awaits of this method.
  Future<Op> emit(Op op) async {
    late final Op stamped;
    await db.transaction(() async {
      final newest = await db.kvGet(KvKeys.newestAppliedHlc);
      final seen = newest == null ? null : Hlc.tryParse(newest);
      if (seen != null) clock.observe(seen);
      stamped = op.withHlc(clock.tick());
      await replicator.applyLocal(stamped);
      await db
          .into(db.outbox)
          .insert(
            OutboxCompanion.insert(
              opJson: jsonEncode(stamped.toJson()),
              hlc: stamped.hlc.pack(),
              createdMs: _nowMs(),
            ),
          );
    });
    return stamped;
  }

  /// [emit] for many ops in one commit. A selection of a thousand files costs a
  /// row read and a write per file here, against some ten round trips to the
  /// database per file when each goes through [emit] on its own.
  Future<void> emitAll(List<Op> ops) async {
    if (ops.isEmpty) return;
    await db.transaction(() async {
      final newest = await db.kvGet(KvKeys.newestAppliedHlc);
      final seen = newest == null ? null : Hlc.tryParse(newest);
      if (seen != null) clock.observe(seen);
      final stamped = [for (final op in ops) op.withHlc(clock.tick())];
      await replicator.applyLocalAll(stamped);
      final now = _nowMs();
      await db.batch(
        (b) => b.insertAll(db.outbox, [
          for (final op in stamped)
            OutboxCompanion.insert(
              opJson: jsonEncode(op.toJson()),
              hlc: op.hlc.pack(),
              createdMs: now,
            ),
        ]),
      );
    });
  }

  Future<Op> addFile({
    required String fileId,
    required String collectionId,
    required Map<String, dynamic> fileKeyByCollectionKey,
    required String metaSealed,
    int fileEncVersion = 1,
    int blobEncVersion = 1,
    required int originalBytes,
    required int thumbSBytes,
    required int thumbLBytes,
  }) => emit(
    FileAdded(
      Hlc.placeholder,
      fileId: fileId,
      collectionId: collectionId,
      fileKeyByCollectionKey: fileKeyByCollectionKey,
      meta: metaSealed,
      fileEncVersion: fileEncVersion,
      blobEncVersion: blobEncVersion,
      originalBytes: originalBytes,
      thumbSBytes: thumbSBytes,
      thumbLBytes: thumbLBytes,
    ),
  );

  Future<Op> updateMeta(String fileId, String metaSealed) =>
      emit(FileMetaUpdated(Hlc.placeholder, fileId: fileId, meta: metaSealed));

  Future<void> setFavoriteAll(Iterable<String> fileIds, bool favorite) =>
      emitAll([
        for (final id in fileIds)
          FilePrivateUpdated(Hlc.placeholder, fileId: id, favorite: favorite),
      ]);

  Future<void> setArchivedAll(Iterable<String> fileIds, bool archived) =>
      emitAll([
        for (final id in fileIds)
          FilePrivateUpdated(Hlc.placeholder, fileId: id, archived: archived),
      ]);

  Future<void> setHiddenAll(Iterable<String> fileIds, bool hidden) => emitAll([
    for (final id in fileIds)
      FilePrivateUpdated(Hlc.placeholder, fileId: id, hidden: hidden),
  ]);

  Future<Op> setFavorite(String fileId, bool favorite) => emit(
    FilePrivateUpdated(Hlc.placeholder, fileId: fileId, favorite: favorite),
  );

  Future<Op> setArchived(String fileId, bool archived) => emit(
    FilePrivateUpdated(Hlc.placeholder, fileId: fileId, archived: archived),
  );

  /// A companion goes along in the same transaction, unless another file of
  /// its pair is still in the library and needs it.
  Future<Op> trash(String fileId) => db.transaction(() async {
    final op = await emit(FileTrashed(Hlc.placeholder, fileId: fileId));
    for (final id in await db.companionsOf(
      fileId,
      keepFor: CompanionKeep.liveOther,
    )) {
      await emit(FileTrashed(Hlc.placeholder, fileId: id));
    }
    return op;
  });

  /// [trash] for many files in one commit.
  Future<void> trashAll(Iterable<String> fileIds) => db.transaction(() async {
    await emitAll([
      for (final id in fileIds) ...[
        FileTrashed(Hlc.placeholder, fileId: id),
        for (final other in await db.companionsOf(
          id,
          keepFor: CompanionKeep.liveOther,
        ))
          FileTrashed(Hlc.placeholder, fileId: other),
      ],
    ]);
  });

  /// [restore] for many files in one commit.
  Future<void> restoreAll(Iterable<String> fileIds) => db.transaction(() async {
    await emitAll([
      for (final id in fileIds) ...[
        FileRestored(Hlc.placeholder, fileId: id),
        for (final other in await db.companionsOf(id))
          FileRestored(Hlc.placeholder, fileId: other),
      ],
    ]);
  });

  /// Brings the file's companions back with it.
  Future<Op> restore(String fileId) => db.transaction(() async {
    final op = await emit(FileRestored(Hlc.placeholder, fileId: fileId));
    for (final id in await db.companionsOf(fileId)) {
      await emit(FileRestored(Hlc.placeholder, fileId: id));
    }
    return op;
  });

  /// Tombstones the file. The caller removes `files/<fileId>/*` from the
  /// bucket afterwards.
  Future<Op> deletePermanently(String fileId) =>
      emit(FileDeleted(Hlc.placeholder, fileId: fileId));

  Future<Op> createCollection({
    required String collectionId,
    required String kind,
    required Map<String, dynamic> collectionKeyByMasterKey,
    required String nameSealed,
    String? sourceDeviceId,
  }) => emit(
    CollectionCreated(
      Hlc.placeholder,
      collectionId: collectionId,
      kind: kind,
      collectionKeyByMasterKey: collectionKeyByMasterKey,
      name: nameSealed,
      sourceDeviceId: sourceDeviceId,
    ),
  );

  Future<Op> renameCollection(String collectionId, String nameSealed) => emit(
    CollectionRenamed(
      Hlc.placeholder,
      collectionId: collectionId,
      name: nameSealed,
    ),
  );

  Future<Op> deleteCollection(String collectionId) =>
      emit(CollectionDeleted(Hlc.placeholder, collectionId: collectionId));

  /// [parentId] null moves the collection to the top level.
  Future<Op> setCollectionCover(String collectionId, String fileId) => emit(
    CollectionCoverSet(
      Hlc.placeholder,
      collectionId: collectionId,
      fileId: fileId,
    ),
  );

  Future<Op> moveCollection(String collectionId, String? parentId) => emit(
    CollectionMoved(
      Hlc.placeholder,
      collectionId: collectionId,
      parentId: parentId,
    ),
  );

  Future<Op> addToCollection(
    String fileId,
    String collectionId,
    Map<String, dynamic> fileKeyByCollectionKey,
  ) => emit(
    FileAddedToCollection(
      Hlc.placeholder,
      fileId: fileId,
      collectionId: collectionId,
      fileKeyByCollectionKey: fileKeyByCollectionKey,
    ),
  );

  Future<void> removeFromCollectionAll(
    Iterable<String> fileIds,
    String collectionId,
  ) => emitAll([
    for (final id in fileIds)
      FileRemovedFromCollection(
        Hlc.placeholder,
        fileId: id,
        collectionId: collectionId,
      ),
  ]);

  Future<Op> removeFromCollection(String fileId, String collectionId) => emit(
    FileRemovedFromCollection(
      Hlc.placeholder,
      fileId: fileId,
      collectionId: collectionId,
    ),
  );

  /// Sets a library-wide setting for every device. Keys and the values
  /// each one accepts are listed in `LibrarySettings`.
  /// Records whether the original of [fileId] is in [storeId] now.
  Future<Op> setFileStored(String fileId, String storeId, bool present) => emit(
    FileStored(
      Hlc.placeholder,
      fileId: fileId,
      storeId: storeId,
      present: present,
    ),
  );

  /// Starts the time the copy of [fileId] in [storeId] waits before it leaves,
  /// at [sinceMs] in the home's clock, or ends it with null.
  Future<Op> setLeaving(String fileId, String storeId, int? sinceMs) => emit(
    FileLeaving(
      Hlc.placeholder,
      fileId: fileId,
      storeId: storeId,
      sinceMs: sinceMs,
    ),
  );

  /// Ends the wait of every copy in [copies], as (file id, store id).
  Future<void> endLeavingAll(Iterable<(String, String)> copies) => emitAll([
    for (final (fileId, storeId) in copies)
      FileLeaving(
        Hlc.placeholder,
        fileId: fileId,
        storeId: storeId,
        sinceMs: null,
      ),
  ]);

  /// [stores] null or empty clears the rule.
  Future<Op> setCollectionPlacement(
    String collectionId,
    Iterable<String>? stores,
  ) => emit(
    CollectionPlacementSet(
      Hlc.placeholder,
      collectionId: collectionId,
      stores: _sortedStores(stores),
    ),
  );

  /// "Keep in..." on [fileIds]; [stores] null or empty clears it.
  Future<void> setFilePlacementAll(
    Iterable<String> fileIds,
    Iterable<String>? stores,
  ) {
    final sorted = _sortedStores(stores);
    return emitAll([
      for (final id in fileIds)
        FilePlacementSet(Hlc.placeholder, fileId: id, stores: sorted),
    ]);
  }

  static List<String>? _sortedStores(Iterable<String>? stores) {
    if (stores == null) return null;
    final sorted = stores.toSet().toList()..sort();
    return sorted.isEmpty ? null : sorted;
  }

  /// Marks content as deleted for good, or [deleted] false as brought back, by
  /// its fingerprints. Rows that already say so are left out.
  Future<void> setDeletedContentAll(
    Iterable<String> fingerprints, {
    bool deleted = true,
  }) async {
    final wanted = fingerprints.toSet();
    if (wanted.isEmpty) return;
    final rows = await (db.select(
      db.deletedContents,
    )..where((r) => r.fingerprint.isIn(wanted))).get();
    final already = {
      for (final r in rows)
        if (r.deleted == deleted) r.fingerprint,
    };
    await emitAll([
      for (final fp in wanted)
        if (!already.contains(fp) && (deleted || rows.any((r) => r.fingerprint == fp)))
          DeletedContentSet(Hlc.placeholder, fingerprint: fp, deleted: deleted),
    ]);
  }

  Future<Op> setLibrarySetting(String key, String value) =>
      emit(LibrarySettingUpdated(Hlc.placeholder, key: key, value: value));

  /// [name] is a sealed blob. See `PersonCreated`.
  Future<Op> createPerson(String personId, String name) =>
      emit(PersonCreated(Hlc.placeholder, personId: personId, name: name));

  Future<Op> renamePerson(String personId, String name) =>
      emit(PersonRenamed(Hlc.placeholder, personId: personId, name: name));

  Future<Op> mergePerson(String fromPersonId, String intoPersonId) => emit(
    PersonMerged(
      Hlc.placeholder,
      fromPersonId: fromPersonId,
      intoPersonId: intoPersonId,
    ),
  );

  Future<Op> setPersonHidden(String personId, bool hidden) =>
      emit(PersonHidden(Hlc.placeholder, personId: personId, hidden: hidden));

  Future<Op> setPersonCover(String personId, String faceId) =>
      emit(PersonCoverSet(Hlc.placeholder, personId: personId, faceId: faceId));

  Future<Op> assignFace(String faceId, String personId) =>
      emit(FaceAssigned(Hlc.placeholder, faceId: faceId, personId: personId));

  Future<Op> unassignFace(String faceId) =>
      emit(FaceUnassigned(Hlc.placeholder, faceId: faceId));
}
