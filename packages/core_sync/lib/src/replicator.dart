import 'dart:convert';

import 'package:drift/drift.dart';

import 'db/library_db.dart';
import 'db/queries.dart';
import 'hlc.dart';
import 'ops.dart';
import 'pairing.dart';
import 'placement.dart' show PlacementScope;
import 'sync_crypto.dart';

/// Applies ops to the local database with per-field last-writer-wins.
///
/// Every mutable field stores the packed HLC of its last write; an op
/// changes the field only when its HLC sorts after the stored one. Deletes
/// are tombstones that reduce the row to its id and ignore all later ops.
class Replicator {
  Replicator(this.db, this.crypto);

  final LibraryDb db;
  final SyncCrypto crypto;

  static String metaAd(String fileId) => 'files/$fileId/meta';
  static String nameAd(String collectionId) => 'collections/$collectionId/name';

  /// Applies [batch] in one transaction together with the per-device cursor
  /// and the snapshot counter. Returns how many ops changed state.
  ///
  /// The cursor belongs to the device whose prefix [key] sits under; the
  /// `deviceId` inside the payload is not trusted for that, because a cursor
  /// stored under the wrong device would skip that device's log entirely.
  ///
  /// A `fileAdded` for a file nothing is known about yet comes down to one row
  /// and one membership, which go to the database together instead of a dozen
  /// round trips each ([_freshFiles]). Every other op runs through [_apply], in
  /// its place: what is held back is written before it.
  Future<int> applyBatch(OpBatch batch, {String? key}) {
    final cursorKey = key ?? batch.key;
    final parsedKey = OpBatch.parseKey(cursorKey);
    final cursorDevice = parsedKey?.deviceId ?? batch.deviceId;
    return db.transaction(() async {
      var changed = 0;
      Hlc? newest;
      final fresh = await _freshFiles(batch.ops);
      final held = <_FreshFile>[];
      final collections = <String, CollectionRow?>{};
      for (final op in batch.ops) {
        if (op is FileAdded && fresh.contains(op.fileId)) {
          final id = op.collectionId;
          final col = collections.containsKey(id)
              ? collections[id]
              : collections[id] = await _collection(id);
          held.add(_FreshFile(op, _openFresh(op, col)));
          changed++;
          if (held.length % _yieldEvery == 0) await _letTheUiRun();
        } else if (op is DeviceRevoked) {
          await _writeFresh(held);
          collections.clear();
          if (await recordRevocation(
            op,
            by: cursorDevice,
            batchSeq: parsedKey?.seq,
          )) {
            changed++;
          }
        } else {
          await _writeFresh(held);
          collections.clear();
          if (await _apply(op)) changed++;
        }
        if (newest == null || op.hlc > newest) newest = op.hlc;
      }
      await _writeFresh(held);
      await db.setCursor(cursorDevice, cursorKey);
      await _bumpCounters(changed, newest);
      return changed;
    });
  }

  /// Applies one locally emitted op (already stamped by the clock), or an
  /// op a snapshot carried verbatim because its writer did not know the
  /// type.
  ///
  /// Neither counts here towards the snapshot threshold: a local op counts
  /// once it is pushed, and a carried op lies below the snapshot's cursors.
  Future<bool> applyLocal(Op op) {
    return db.transaction(() async {
      final changed = await _apply(op);
      await _bumpCounters(0, op.hlc);
      return changed;
    });
  }

  /// [applyLocal] for [ops] in order, which are stamped in rising order, with
  /// the counters written once.
  Future<void> applyLocalAll(List<Op> ops) {
    return db.transaction(() async {
      for (final op in ops) {
        await _apply(op);
      }
      await _bumpCounters(0, ops.last.hlc);
    });
  }

  Future<void> _bumpCounters(int changed, Hlc? newest) async {
    if (changed > 0) {
      final n = await db.kvGetInt(KvKeys.opsSinceSnapshot);
      await db.kvSet(KvKeys.opsSinceSnapshot, '${n + changed}');
    }
    if (newest != null) {
      final current = await db.kvGet(KvKeys.newestAppliedHlc);
      final packed = newest.pack();
      if (current == null || packed.compareTo(current) > 0) {
        await db.kvSet(KvKeys.newestAppliedHlc, packed);
      }
    }
  }

  Future<bool> _apply(Op op) => switch (op) {
    FileAdded() => _fileAdded(op),
    FileMetaUpdated() => _fileMetaUpdated(op),
    FilePrivateUpdated() => _filePrivateUpdated(op),
    FileTrashed() => _trash(op.fileId, op.hlc, trashed: true),
    FileRestored() => _trash(op.fileId, op.hlc, trashed: false),
    FileDeleted() => _fileDeleted(op),
    CollectionCreated() => _collectionCreated(op),
    CollectionRenamed() => _collectionRenamed(op),
    CollectionDeleted() => _collectionDeleted(op),
    CollectionMoved() => _collectionMoved(op),
    CollectionCoverSet() => _collectionCoverSet(op),
    FileAddedToCollection() => _membershipAdd(
      op.fileId,
      op.collectionId,
      op.fileKeyByCollectionKey,
      op.hlc,
    ),
    FileRemovedFromCollection() => _membershipRemove(
      op.fileId,
      op.collectionId,
      op.hlc,
    ),
    LibrarySettingUpdated() => mergeLibrarySetting(
      op.key,
      op.value,
      op.hlc.pack(),
    ),
    PersonCreated() => mergePerson(
      op.personId,
      nameSealed: op.name,
      nameHlc: op.hlc.pack(),
    ),
    PersonRenamed() => mergePerson(
      op.personId,
      nameSealed: op.name,
      nameHlc: op.hlc.pack(),
    ),
    PersonMerged() => mergePerson(
      op.fromPersonId,
      mergedInto: op.intoPersonId,
      mergedHlc: op.hlc.pack(),
    ),
    PersonHidden() => mergePerson(
      op.personId,
      hidden: op.hidden,
      hiddenHlc: op.hlc.pack(),
    ),
    PersonCoverSet() => mergePerson(
      op.personId,
      coverFaceId: op.faceId,
      coverHlc: op.hlc.pack(),
    ),
    FaceAssigned() => mergeFaceAssignment(
      op.faceId,
      op.personId,
      op.hlc.pack(),
    ),
    FaceUnassigned() => mergeFaceAssignment(op.faceId, null, op.hlc.pack()),
    FileStored() => mergeFileStored(
      op.fileId,
      op.storeId,
      present: op.present,
      hlc: op.hlc.pack(),
    ),
    CollectionPlacementSet() => mergePlacementRule(
      PlacementScope.collection,
      op.collectionId,
      op.stores,
      op.hlc.pack(),
    ),
    FilePlacementSet() => mergePlacementRule(
      PlacementScope.file,
      op.fileId,
      op.stores,
      op.hlc.pack(),
    ),
    DeletedContentSet() => mergeDeletedContent(
      op.fingerprint,
      deleted: op.deleted,
      hlc: op.hlc.pack(),
    ),
    FileLeaving() => mergeLeaving(
      op.fileId,
      op.storeId,
      sinceMs: op.sinceMs,
      hlc: op.hlc.pack(),
    ),
    DeviceRevoked() => recordRevocation(
      op,
      by: op.by ?? op.hlc.nodeId,
      batchSeq: op.batchSeq,
    ),
    UnknownOp() => _unknown(op),
  };

  /// Records [op] as a removal by [by], carried in [by]'s batch [batchSeq]
  /// when known. Whether it holds is decided from every removal together
  /// (`RevocationState.resolve`), so nothing else changes here.
  Future<bool> recordRevocation(
    DeviceRevoked op, {
    required String by,
    int? batchSeq,
  }) => db.putRevocation(
    targetId: op.deviceId,
    revokerId: by,
    hlc: op.hlc.pack(),
    seenSeq: op.seenSeq,
    batchSeq: batchSeq,
    targetKey: op.targetKey,
    targetSignedFrom: op.targetSignedFrom,
  );

  static bool _wins(Hlc incoming, String stored) =>
      incoming.pack().compareTo(stored) > 0;

  static String _maxPacked(String a, String b) => a.compareTo(b) >= 0 ? a : b;

  // ---- bulk --------------------------------------------------------------

  /// Files opened in one go between two turns of the event loop. Opening a
  /// metadata blob costs real time on a phone, and a transaction full of them
  /// must not hold up a frame.
  static const _yieldEvery = 16;

  /// Rows opened in one transaction by [resolvePending].
  static const _resolvePage = 200;

  static Future<void> _letTheUiRun() => Future<void>.delayed(Duration.zero);

  /// The `fileAdded` ops of [ops] whose outcome is known without reading the
  /// file: no row and no membership exist for the file, and no other op of the
  /// batch names it. Any other op on the same file could land in between, so it
  /// takes the whole file down the ordinary path.
  Future<Set<String>> _freshFiles(List<Op> ops) async {
    final mentions = <String, int>{};
    for (final op in ops) {
      if (op is FileOp) {
        mentions[op.fileId] = (mentions[op.fileId] ?? 0) + 1;
      }
    }
    final fresh = <String>{
      for (final op in ops)
        if (op is FileAdded && mentions[op.fileId] == 1) op.fileId,
    };
    if (fresh.isEmpty) return fresh;
    final ids = fresh.toList(growable: false);
    for (var i = 0; i < ids.length; i += 500) {
      final part = ids.sublist(i, i + 500 > ids.length ? ids.length : i + 500);
      final rows = db.selectOnly(db.files)
        ..addColumns([db.files.id])
        ..where(db.files.id.isIn(part));
      for (final row in await rows.get()) {
        fresh.remove(row.read(db.files.id));
      }
      final memberships = db.selectOnly(db.fileCollections)
        ..addColumns([db.fileCollections.fileId])
        ..where(db.fileCollections.fileId.isIn(part));
      for (final row in await memberships.get()) {
        fresh.remove(row.read(db.fileCollections.fileId));
      }
    }
    return fresh;
  }

  /// The plaintext metadata of a fresh [op], under the rules of
  /// [_tryDecryptMeta] for a file whose one membership is the op's own.
  FilesCompanion? _openFresh(FileAdded op, CollectionRow? col) {
    if (op.meta.isEmpty || op.fileKeyByCollectionKey.isEmpty) return null;
    if (col == null || col.keyWrappedJson.isEmpty) return null;
    final colWrap = _decodeMap(col.keyWrappedJson);
    if (colWrap == null) return null;
    final Uint8List sealed;
    try {
      sealed = base64Decode(op.meta);
    } on FormatException {
      return null;
    }
    return _openWith(op.fileId, sealed, op.fileKeyByCollectionKey, colWrap);
  }

  /// One call to the database for [held], which it empties.
  Future<void> _writeFresh(List<_FreshFile> held) async {
    if (held.isEmpty) return;
    await db.batch((b) {
      for (final f in held) {
        final op = f.op;
        final h = op.hlc.pack();
        b.insert(
          db.files,
          FilesCompanion(
            id: Value(op.fileId),
            createdHlc: Value(h),
            primaryCollectionId: Value(op.collectionId),
            originalBytes: Value(op.originalBytes),
            thumbSBytes: Value(op.thumbSBytes),
            thumbLBytes: Value(op.thumbLBytes),
            fileEncVersion: Value(op.fileEncVersion),
            blobEncVersion: Value(op.blobEncVersion),
            metaSealed: Value(op.meta),
            metaHlc: Value(h),
          ),
        );
        final wrap = op.fileKeyByCollectionKey;
        b.insert(
          db.fileCollections,
          FileCollectionsCompanion.insert(
            fileId: op.fileId,
            collectionId: op.collectionId,
            fileKeyWrappedJson: Value(wrap.isEmpty ? null : jsonEncode(wrap)),
            hlc: Value(h),
            removed: const Value(false),
          ),
        );
        final opened = f.opened;
        if (opened != null) {
          b.update(db.files, opened, where: (r) => r.id.equals(op.fileId));
        }
      }
    });
    held.clear();
  }

  // ---- files -------------------------------------------------------------

  Future<FileRow?> _file(String id) => db.fileById(id);

  Future<FileRow> _ensureFile(String id) async {
    final row = await _file(id);
    if (row != null) return row;
    await db
        .into(db.files)
        .insert(FilesCompanion(id: Value(id)), mode: InsertMode.insertOrIgnore);
    return (await _file(id))!;
  }

  Future<void> _writeFile(String id, FilesCompanion c) =>
      (db.update(db.files)..where((f) => f.id.equals(id))).write(c);

  Future<bool> _fileAdded(FileAdded op) async {
    final row = await _ensureFile(op.fileId);
    if (row.deletedHlc != null) return false;
    var changed = false;
    var c = const FilesCompanion();
    if (row.createdHlc.isEmpty) {
      c = c.copyWith(
        createdHlc: Value(op.hlc.pack()),
        primaryCollectionId: Value(op.collectionId),
        originalBytes: Value(op.originalBytes),
        thumbSBytes: Value(op.thumbSBytes),
        thumbLBytes: Value(op.thumbLBytes),
        fileEncVersion: Value(op.fileEncVersion),
        blobEncVersion: Value(op.blobEncVersion),
      );
      changed = true;
    }
    final metaReplaced = _wins(op.hlc, row.metaHlc);
    if (metaReplaced) {
      c = c.copyWith(
        metaSealed: Value(op.meta),
        metaHlc: Value(op.hlc.pack()),
        metaJson: const Value(null),
      );
      changed = true;
    }
    if (changed) await _writeFile(op.fileId, c);
    if (await _membershipAdd(
      op.fileId,
      op.collectionId,
      op.fileKeyByCollectionKey,
      op.hlc,
    )) {
      changed = true;
    }
    if (metaReplaced || row.metaJson == null) {
      await _tryDecryptMeta(op.fileId);
    }
    return changed;
  }

  Future<bool> _fileMetaUpdated(FileMetaUpdated op) async {
    final row = await _ensureFile(op.fileId);
    if (row.deletedHlc != null) return false;
    if (!_wins(op.hlc, row.metaHlc)) return false;
    await _writeFile(
      op.fileId,
      FilesCompanion(
        metaSealed: Value(op.meta),
        metaHlc: Value(op.hlc.pack()),
        metaJson: const Value(null),
      ),
    );
    await _tryDecryptMeta(op.fileId);
    return true;
  }

  Future<bool> _filePrivateUpdated(FilePrivateUpdated op) async {
    final row = await _ensureFile(op.fileId);
    if (row.deletedHlc != null) return false;
    var c = const FilesCompanion();
    var changed = false;
    final h = op.hlc.pack();
    if (op.favorite != null && _wins(op.hlc, row.favoriteHlc)) {
      c = c.copyWith(favorite: Value(op.favorite!), favoriteHlc: Value(h));
      changed = true;
    }
    if (op.archived != null && _wins(op.hlc, row.archivedHlc)) {
      c = c.copyWith(archived: Value(op.archived!), archivedHlc: Value(h));
      changed = true;
    }
    if (op.hidden != null && _wins(op.hlc, row.hiddenHlc)) {
      c = c.copyWith(hidden: Value(op.hidden!), hiddenHlc: Value(h));
      changed = true;
    }
    if (changed) await _writeFile(op.fileId, c);
    return changed;
  }

  Future<bool> _trash(String fileId, Hlc hlc, {required bool trashed}) async {
    final row = await _ensureFile(fileId);
    if (row.deletedHlc != null) return false;
    if (!_wins(hlc, row.trashHlc)) return false;
    await _writeFile(
      fileId,
      FilesCompanion(
        trashedMs: Value(trashed ? hlc.wallMs : null),
        trashHlc: Value(hlc.pack()),
      ),
    );
    return true;
  }

  Future<bool> _fileDeleted(FileDeleted op) async {
    final row = await _file(op.fileId);
    final h = op.hlc.pack();
    if (row == null) {
      await db
          .into(db.files)
          .insert(FilesCompanion(id: Value(op.fileId), deletedHlc: Value(h)));
      return true;
    }
    final deleted = row.deletedHlc == null ? h : _maxPacked(row.deletedHlc!, h);
    if (row.deletedHlc != null && deleted == row.deletedHlc) return false;
    await _writeFile(
      op.fileId,
      FilesCompanion(
        createdHlc: const Value(''),
        metaSealed: const Value(''),
        metaJson: const Value(null),
        metaHlc: const Value(''),
        primaryCollectionId: const Value(null),
        originalBytes: const Value(0),
        thumbSBytes: const Value(0),
        thumbLBytes: const Value(0),
        fileEncVersion: const Value(0),
        blobEncVersion: const Value(0),
        captureMs: const Value(null),
        tzOffsetMin: const Value(null),
        contentHash: const Value(null),
        mime: const Value(null),
        kind: const Value(null),
        width: const Value(null),
        height: const Value(null),
        durationMs: const Value(null),
        sizeBytes: const Value(null),
        fileName: const Value(null),
        pairId: const Value(null),
        pairRole: const Value(null),
        captureSource: const Value(null),
        quarterTurns: const Value(0),
        editJson: const Value(null),
        favorite: const Value(false),
        favoriteHlc: const Value(''),
        archived: const Value(false),
        archivedHlc: const Value(''),
        hidden: const Value(false),
        hiddenHlc: const Value(''),
        trashedMs: const Value(null),
        trashHlc: const Value(''),
        deletedHlc: Value(deleted),
      ),
    );
    await (db.delete(
      db.fileCollections,
    )..where((m) => m.fileId.equals(op.fileId))).go();
    return true;
  }

  // ---- collections -------------------------------------------------------

  Future<CollectionRow?> _collection(String id) => db.collectionById(id);

  Future<CollectionRow> _ensureCollection(String id) async {
    final row = await _collection(id);
    if (row != null) return row;
    await db
        .into(db.collections)
        .insert(
          CollectionsCompanion(id: Value(id)),
          mode: InsertMode.insertOrIgnore,
        );
    return (await _collection(id))!;
  }

  Future<void> _writeCollection(String id, CollectionsCompanion c) =>
      (db.update(db.collections)..where((x) => x.id.equals(id))).write(c);

  Future<bool> _collectionCreated(CollectionCreated op) async {
    final row = await _ensureCollection(op.collectionId);
    var c = const CollectionsCompanion();
    var changed = false;
    if (row.createdHlc.isEmpty) {
      c = c.copyWith(
        kind: Value(op.kind),
        keyWrappedJson: Value(jsonEncode(op.collectionKeyByMasterKey)),
        sourceDeviceId: Value(op.sourceDeviceId),
        createdHlc: Value(op.hlc.pack()),
      );
      changed = true;
    }
    var nameReplaced = false;
    if (row.deletedHlc == null && _wins(op.hlc, row.nameHlc)) {
      c = c.copyWith(
        nameSealed: Value(op.name),
        nameHlc: Value(op.hlc.pack()),
        name: const Value(null),
      );
      nameReplaced = true;
      changed = true;
    }
    if (changed) await _writeCollection(op.collectionId, c);
    if (row.deletedHlc == null && (nameReplaced || row.name == null)) {
      await _tryDecryptName(op.collectionId);
    }
    return changed;
  }

  Future<bool> _collectionRenamed(CollectionRenamed op) async {
    final row = await _ensureCollection(op.collectionId);
    if (row.deletedHlc != null) return false;
    if (!_wins(op.hlc, row.nameHlc)) return false;
    await _writeCollection(
      op.collectionId,
      CollectionsCompanion(
        nameSealed: Value(op.name),
        nameHlc: Value(op.hlc.pack()),
        name: const Value(null),
      ),
    );
    await _tryDecryptName(op.collectionId);
    return true;
  }

  Future<bool> _collectionDeleted(CollectionDeleted op) async {
    final row = await _collection(op.collectionId);
    final h = op.hlc.pack();
    if (row == null) {
      await db
          .into(db.collections)
          .insert(
            CollectionsCompanion(
              id: Value(op.collectionId),
              deletedHlc: Value(h),
            ),
          );
      return true;
    }
    final deleted = row.deletedHlc == null ? h : _maxPacked(row.deletedHlc!, h);
    if (row.deletedHlc != null && deleted == row.deletedHlc) return false;
    await _writeCollection(
      op.collectionId,
      CollectionsCompanion(
        nameSealed: const Value(''),
        name: const Value(null),
        nameHlc: const Value(''),
        deletedHlc: Value(deleted),
      ),
    );
    return true;
  }

  /// Applies to tombstones as well: children of a deleted collection go to
  /// its parent, so a tombstone that skipped this op would make that result
  /// depend on the order the two ops arrived in.
  Future<bool> _collectionMoved(CollectionMoved op) async {
    final row = await _ensureCollection(op.collectionId);
    if (!_wins(op.hlc, row.parentHlc)) return false;
    await _writeCollection(
      op.collectionId,
      CollectionsCompanion(
        parentId: Value(op.parentId),
        parentHlc: Value(op.hlc.pack()),
      ),
    );
    return true;
  }

  Future<bool> _collectionCoverSet(CollectionCoverSet op) async {
    final row = await _ensureCollection(op.collectionId);
    if (!_wins(op.hlc, row.coverHlc)) return false;
    await _writeCollection(
      op.collectionId,
      CollectionsCompanion(
        coverFileId: Value(op.fileId),
        coverHlc: Value(op.hlc.pack()),
      ),
    );
    return true;
  }

  // ---- memberships -------------------------------------------------------

  Future<FileCollectionRow?> _membership(String fileId, String collectionId) =>
      (db.select(db.fileCollections)..where(
            (m) =>
                m.fileId.equals(fileId) & m.collectionId.equals(collectionId),
          ))
          .getSingleOrNull();

  Future<bool> _fileIsTombstoned(String fileId) async =>
      (await _file(fileId))?.deletedHlc != null;

  Future<bool> _membershipAdd(
    String fileId,
    String collectionId,
    Map<String, dynamic> wrap,
    Hlc hlc,
  ) async {
    if (await _fileIsTombstoned(fileId)) return false;
    final existing = await _membership(fileId, collectionId);
    final wrapJson = wrap.isEmpty ? null : jsonEncode(wrap);
    if (existing == null) {
      await db
          .into(db.fileCollections)
          .insert(
            FileCollectionsCompanion.insert(
              fileId: fileId,
              collectionId: collectionId,
              fileKeyWrappedJson: Value(wrapJson),
              hlc: Value(hlc.pack()),
              removed: const Value(false),
            ),
          );
      return true;
    }
    if (_wins(hlc, existing.hlc)) {
      await (db.update(db.fileCollections)..where(
            (m) =>
                m.fileId.equals(fileId) & m.collectionId.equals(collectionId),
          ))
          .write(
            FileCollectionsCompanion(
              fileKeyWrappedJson: wrapJson == null
                  ? const Value.absent()
                  : Value(wrapJson),
              hlc: Value(hlc.pack()),
              removed: const Value(false),
            ),
          );
      return true;
    }
    if (existing.fileKeyWrappedJson == null && wrapJson != null) {
      await (db.update(db.fileCollections)..where(
            (m) =>
                m.fileId.equals(fileId) & m.collectionId.equals(collectionId),
          ))
          .write(FileCollectionsCompanion(fileKeyWrappedJson: Value(wrapJson)));
      return true;
    }
    return false;
  }

  Future<bool> _membershipRemove(
    String fileId,
    String collectionId,
    Hlc hlc,
  ) async {
    if (await _fileIsTombstoned(fileId)) return false;
    final existing = await _membership(fileId, collectionId);
    if (existing == null) {
      await db
          .into(db.fileCollections)
          .insert(
            FileCollectionsCompanion.insert(
              fileId: fileId,
              collectionId: collectionId,
              hlc: Value(hlc.pack()),
              removed: const Value(true),
            ),
          );
      return true;
    }
    if (!_wins(hlc, existing.hlc)) return false;
    await (db.update(db.fileCollections)..where(
          (m) => m.fileId.equals(fileId) & m.collectionId.equals(collectionId),
        ))
        .write(
          FileCollectionsCompanion(
            hlc: Value(hlc.pack()),
            removed: const Value(true),
          ),
        );
    return true;
  }

  // ---- library settings --------------------------------------------------

  /// Per-key last-writer-wins on the packed [hlc], shared by the op and by
  /// snapshot rows. An empty key is ignored.
  Future<bool> mergeLibrarySetting(String key, String value, String hlc) async {
    if (key.isEmpty) return false;
    final existing = await (db.select(
      db.librarySettingRows,
    )..where((s) => s.key.equals(key))).getSingleOrNull();
    if (existing == null) {
      await db
          .into(db.librarySettingRows)
          .insert(
            LibrarySettingRowsCompanion.insert(
              key: key,
              value: value,
              hlc: Value(hlc),
            ),
          );
      return true;
    }
    if (hlc.compareTo(existing.hlc) <= 0) return false;
    await (db.update(
      db.librarySettingRows,
    )..where((s) => s.key.equals(key))).write(
      LibrarySettingRowsCompanion(value: Value(value), hlc: Value(hlc)),
    );
    return true;
  }

  // ---- people ------------------------------------------------------------

  /// Per-field last-writer-wins on a person, shared by the ops and by snapshot
  /// rows. Any op may arrive first and creates the row.
  Future<bool> mergePerson(
    String id, {
    String? nameSealed,
    String? nameHlc,
    bool? hidden,
    String? hiddenHlc,
    String? mergedInto,
    String? mergedHlc,
    String? coverFaceId,
    String? coverHlc,
  }) async {
    if (id.isEmpty) return false;
    await db
        .into(db.persons)
        .insert(
          PersonsCompanion.insert(id: id),
          mode: InsertMode.insertOrIgnore,
        );
    final row = await (db.select(
      db.persons,
    )..where((p) => p.id.equals(id))).getSingle();
    var update = const PersonsCompanion();
    if (nameHlc != null && nameHlc.compareTo(row.nameHlc) > 0) {
      update = update.copyWith(
        nameSealed: Value(nameSealed ?? ''),
        nameHlc: Value(nameHlc),
      );
    }
    if (hiddenHlc != null && hiddenHlc.compareTo(row.hiddenHlc) > 0) {
      update = update.copyWith(
        hidden: Value(hidden ?? false),
        hiddenHlc: Value(hiddenHlc),
      );
    }
    if (mergedHlc != null && mergedHlc.compareTo(row.mergedHlc) > 0) {
      update = update.copyWith(
        mergedInto: Value(mergedInto),
        mergedHlc: Value(mergedHlc),
      );
    }
    if (coverHlc != null && coverHlc.compareTo(row.coverHlc) > 0) {
      update = update.copyWith(
        coverFaceId: Value(coverFaceId),
        coverHlc: Value(coverHlc),
      );
    }
    if (update == const PersonsCompanion()) return false;
    await (db.update(db.persons)..where((p) => p.id.equals(id))).write(update);
    return true;
  }

  /// Last-writer-wins per face, shared by the ops and by snapshot rows.
  Future<bool> mergeFaceAssignment(
    String faceId,
    String? personId,
    String hlc,
  ) async {
    if (faceId.isEmpty) return false;
    final existing = await (db.select(
      db.faceAssignments,
    )..where((a) => a.faceId.equals(faceId))).getSingleOrNull();
    if (existing != null && hlc.compareTo(existing.hlc) <= 0) return false;
    await db
        .into(db.faceAssignments)
        .insertOnConflictUpdate(
          FaceAssignmentsCompanion.insert(
            faceId: faceId,
            personId: Value(personId),
            hlc: Value(hlc),
          ),
        );
    return true;
  }

  // ---- stores ------------------------------------------------------------

  /// Applies [op] when it is one of the ops a snapshot carries as rows of its
  /// own table (placement, where originals are and which copies leave, deleted
  /// content), without a transaction of its own; null for any other op.
  Future<bool?> mergeStoreOp(Op op) => switch (op) {
    FileStored() => mergeFileStored(
      op.fileId,
      op.storeId,
      present: op.present,
      hlc: op.hlc.pack(),
    ),
    CollectionPlacementSet() => mergePlacementRule(
      PlacementScope.collection,
      op.collectionId,
      op.stores,
      op.hlc.pack(),
    ),
    FilePlacementSet() => mergePlacementRule(
      PlacementScope.file,
      op.fileId,
      op.stores,
      op.hlc.pack(),
    ),
    DeletedContentSet() => mergeDeletedContent(
      op.fingerprint,
      deleted: op.deleted,
      hlc: op.hlc.pack(),
    ),
    FileLeaving() => mergeLeaving(
      op.fileId,
      op.storeId,
      sinceMs: op.sinceMs,
      hlc: op.hlc.pack(),
    ),
    _ => Future.value(),
  };

  /// Last-writer-wins per file and store, shared by the op and by what a
  /// snapshot carries. Empty ids are ignored.
  Future<bool> mergeLeaving(
    String fileId,
    String storeId, {
    required int? sinceMs,
    required String hlc,
  }) async {
    if (fileId.isEmpty || storeId.isEmpty) return false;
    final existing =
        await (db.select(db.leavingCopies)..where(
              (r) => r.fileId.equals(fileId) & r.storeId.equals(storeId),
            ))
            .getSingleOrNull();
    if (existing != null && hlc.compareTo(existing.hlc) <= 0) return false;
    await db
        .into(db.leavingCopies)
        .insertOnConflictUpdate(
          LeavingCopiesCompanion.insert(
            fileId: fileId,
            storeId: storeId,
            sinceMs: Value(sinceMs),
            hlc: Value(hlc),
          ),
        );
    return true;
  }

  /// Last-writer-wins per fingerprint, shared by the op and by what a snapshot
  /// carries. An empty fingerprint is ignored.
  Future<bool> mergeDeletedContent(
    String fingerprint, {
    required bool deleted,
    required String hlc,
  }) async {
    if (fingerprint.isEmpty) return false;
    final existing = await (db.select(
      db.deletedContents,
    )..where((r) => r.fingerprint.equals(fingerprint))).getSingleOrNull();
    if (existing != null && hlc.compareTo(existing.hlc) <= 0) return false;
    await db
        .into(db.deletedContents)
        .insertOnConflictUpdate(
          DeletedContentsCompanion.insert(
            fingerprint: fingerprint,
            deleted: deleted,
            hlc: Value(hlc),
          ),
        );
    return true;
  }

  /// Last-writer-wins per file and store, shared by the op and by what a
  /// snapshot carries. Empty ids are ignored.
  Future<bool> mergeFileStored(
    String fileId,
    String storeId, {
    required bool present,
    required String hlc,
  }) async {
    if (fileId.isEmpty || storeId.isEmpty) return false;
    final existing =
        await (db.select(db.fileStores)..where(
              (r) => r.fileId.equals(fileId) & r.storeId.equals(storeId),
            ))
            .getSingleOrNull();
    if (existing != null && hlc.compareTo(existing.hlc) <= 0) return false;
    await db
        .into(db.fileStores)
        .insertOnConflictUpdate(
          FileStoresCompanion.insert(
            fileId: fileId,
            storeId: storeId,
            present: present,
            hlc: Value(hlc),
          ),
        );
    return true;
  }

  /// Last-writer-wins per rule. Null [stores] is a cleared rule, kept as an
  /// empty row so an older write cannot bring it back.
  Future<bool> mergePlacementRule(
    String scope,
    String targetId,
    List<String>? stores,
    String hlc,
  ) async {
    if (targetId.isEmpty) return false;
    final existing =
        await (db.select(db.placementRules)..where(
              (r) => r.scope.equals(scope) & r.targetId.equals(targetId),
            ))
            .getSingleOrNull();
    if (existing != null && hlc.compareTo(existing.hlc) <= 0) return false;
    await db
        .into(db.placementRules)
        .insertOnConflictUpdate(
          PlacementRulesCompanion.insert(
            scope: scope,
            targetId: targetId,
            stores: Value(stores == null ? '' : stores.join(',')),
            hlc: Value(hlc),
          ),
        );
    return true;
  }

  // ---- unknown ops -------------------------------------------------------

  Future<bool> _unknown(UnknownOp op) async {
    final h = op.hlc.pack();
    final existing = await (db.select(
      db.unknownOps,
    )..where((u) => u.hlc.equals(h))).getSingleOrNull();
    if (existing != null) return false;
    await db
        .into(db.unknownOps)
        .insert(
          UnknownOpsCompanion.insert(
            hlc: h,
            type: op.type,
            opJson: jsonEncode(op.toJson()),
          ),
        );
    return true;
  }

  // ---- decryption --------------------------------------------------------

  /// Decrypts sealed metadata and names that could not be opened when their
  /// op arrived (collection key not yet known). Returns how many rows were
  /// filled in, and tells [onOpened] how many files so far.
  ///
  /// Files go a page at a time, each page one transaction with what it read, so
  /// a local edit cannot slip in between reading a row and writing what its
  /// sealed metadata said. A kill costs the page it was on: the rows stay unopened
  /// and the next call takes them.
  Future<int> resolvePending({void Function(int opened)? onOpened}) async {
    var resolved = await _applyNewlyKnownOps();
    var opened = 0;
    String? after;
    while (true) {
      final page = await db.transaction(() => _resolveFilePage(after));
      opened += page.opened;
      if (page.opened > 0) onOpened?.call(opened);
      if (page.last == null) break;
      after = page.last;
    }
    resolved += opened;
    final cols =
        await (db.select(db.collections)..where(
              (c) =>
                  c.name.isNull() &
                  c.nameSealed.equals('').not() &
                  c.keyWrappedJson.equals('').not() &
                  c.deletedHlc.isNull(),
            ))
            .get();
    for (final c in cols) {
      if (await _tryDecryptName(c.id)) resolved++;
    }
    return resolved;
  }

  /// An op that arrived before this build knew its type sits in `unknown_ops`
  /// with the device cursor already past it, so it would never be applied
  /// otherwise. Types still unknown stay where they are.
  Future<int> _applyNewlyKnownOps() async {
    var applied = 0;
    for (final row in await db.select(db.unknownOps).get()) {
      final json = _decodeMap(row.opJson);
      if (json == null) continue;
      final Op op;
      try {
        op = Op.fromJson(json);
      } on FormatException {
        continue;
      }
      if (op is UnknownOp) continue;
      await db.transaction(() async {
        await _apply(op);
        await (db.delete(
          db.unknownOps,
        )..where((u) => u.hlc.equals(row.hlc))).go();
      });
      applied++;
    }
    return applied;
  }

  Map<String, dynamic>? _decodeMap(String json) {
    try {
      final v = jsonDecode(json);
      return v is Map ? Map<String, dynamic>.from(v) : null;
    } on FormatException {
      return null;
    }
  }

  /// Up to [_resolvePage] unopened files after [after], with the same choice of
  /// key as [_tryDecryptMeta]. `last` is null once there are no more. The
  /// `meta_json IS NULL` and `deleted_hlc IS NULL` terms are what lets SQLite
  /// read `files_unopened` instead of every row.
  Future<({int opened, String? last})> _resolveFilePage(String? after) async {
    final q = db.select(db.files)
      ..where((f) {
        final unopened =
            f.metaJson.isNull() &
            f.metaSealed.equals('').not() &
            f.deletedHlc.isNull();
        return after == null
            ? unopened
            : unopened & f.id.isBiggerThanValue(after);
      })
      ..orderBy([(f) => OrderingTerm.asc(f.id)])
      ..limit(_resolvePage);
    final rows = await q.get();
    if (rows.isEmpty) return (opened: 0, last: null);

    final ids = [for (final r in rows) r.id];
    final memberships =
        await (db.select(db.fileCollections)..where(
              (m) => m.fileId.isIn(ids) & m.fileKeyWrappedJson.isNotNull(),
            ))
            .get();
    final byFile = <String, List<FileCollectionRow>>{};
    for (final m in memberships) {
      (byFile[m.fileId] ??= []).add(m);
    }
    final collectionIds = {for (final m in memberships) m.collectionId};
    final collections = <String, CollectionRow>{
      if (collectionIds.isNotEmpty)
        for (final c in await (db.select(
          db.collections,
        )..where((c) => c.id.isIn(collectionIds))).get())
          c.id: c,
    };

    final writes = <(String, FilesCompanion)>[];
    var tried = 0;
    for (final row in rows) {
      final opened = _openRow(row, byFile[row.id] ?? const [], collections);
      if (opened != null) writes.add((row.id, opened));
      if (++tried % _yieldEvery == 0) await _letTheUiRun();
    }
    if (writes.isNotEmpty) {
      await db.batch((b) {
        for (final (id, c) in writes) {
          b.update(db.files, c, where: (r) => r.id.equals(id));
        }
      });
    }
    return (
      opened: writes.length,
      last: rows.length < _resolvePage ? null : rows.last.id,
    );
  }

  FilesCompanion? _openRow(
    FileRow row,
    List<FileCollectionRow> memberships,
    Map<String, CollectionRow> collections,
  ) {
    final Uint8List sealed;
    try {
      sealed = base64Decode(row.metaSealed);
    } on FormatException {
      return null;
    }
    final ordered = [
      ...memberships.where((m) => m.collectionId == row.primaryCollectionId),
      ...memberships.where((m) => m.collectionId != row.primaryCollectionId),
    ];
    for (final m in ordered) {
      final fileWrap = _decodeMap(m.fileKeyWrappedJson!);
      if (fileWrap == null) continue;
      final col = collections[m.collectionId];
      if (col == null || col.keyWrappedJson.isEmpty) continue;
      final colWrap = _decodeMap(col.keyWrappedJson);
      if (colWrap == null) continue;
      final opened = _openWith(row.id, sealed, fileWrap, colWrap);
      if (opened != null) return opened;
    }
    return null;
  }

  /// The denormalised columns of a metadata blob, or null when these keys do not
  /// open it, it is no JSON object or it nests deeper than [_maxMetaDepth]. Such
  /// a file stays unopened, like one without a key.
  FilesCompanion? _openWith(
    String fileId,
    Uint8List sealed,
    Map<String, dynamic> fileWrap,
    Map<String, dynamic> colWrap,
  ) {
    try {
      final plain = crypto.openFileBlob(
        sealed,
        fileKeyByCollectionKey: fileWrap,
        collectionKeyByMasterKey: colWrap,
        ad: metaAd(fileId),
      );
      final text = utf8.decode(plain);
      if (_nestsDeeperThan(text, _maxMetaDepth)) return null;
      final meta = _decodeMap(text);
      return meta == null ? null : _denormalise(meta, text);
    } on Exception {
      return null;
    }
  }

  /// SQLite's JSON functions refuse a document nested deeper than 1000 levels,
  /// and `files_filters` runs them on every row it takes in, so one such row
  /// would fail the write of its whole batch. Real metadata nests a few levels.
  static const _maxMetaDepth = 100;

  /// Whether the JSON [text] opens more than [limit] arrays and objects inside
  /// each other, counting brackets outside strings.
  static bool _nestsDeeperThan(String text, int limit) {
    var depth = 0;
    var inString = false;
    var escaped = false;
    for (var i = 0; i < text.length; i++) {
      final c = text.codeUnitAt(i);
      if (inString) {
        if (escaped) {
          escaped = false;
        } else if (c == 0x5c) {
          escaped = true;
        } else if (c == 0x22) {
          inString = false;
        }
      } else if (c == 0x22) {
        inString = true;
      } else if (c == 0x5b || c == 0x7b) {
        if (++depth > limit) return true;
      } else if (c == 0x5d || c == 0x7d) {
        depth--;
      }
    }
    return false;
  }

  Future<bool> _tryDecryptMeta(String fileId) async {
    final row = await _file(fileId);
    if (row == null || row.deletedHlc != null || row.metaSealed.isEmpty) {
      return false;
    }
    Uint8List sealed;
    try {
      sealed = base64Decode(row.metaSealed);
    } on FormatException {
      return false;
    }
    final memberships =
        await (db.select(db.fileCollections)..where(
              (m) => m.fileId.equals(fileId) & m.fileKeyWrappedJson.isNotNull(),
            ))
            .get();
    memberships.sort((a, b) {
      final ap = a.collectionId == row.primaryCollectionId ? 0 : 1;
      final bp = b.collectionId == row.primaryCollectionId ? 0 : 1;
      return ap.compareTo(bp);
    });
    for (final m in memberships) {
      final fileWrap = _decodeMap(m.fileKeyWrappedJson!);
      if (fileWrap == null) continue;
      final col = await _collection(m.collectionId);
      if (col == null || col.keyWrappedJson.isEmpty) continue;
      final colWrap = _decodeMap(col.keyWrappedJson);
      if (colWrap == null) continue;
      final opened = _openWith(fileId, sealed, fileWrap, colWrap);
      if (opened == null) continue;
      await _writeFile(fileId, opened);
      return true;
    }
    return false;
  }

  /// `1e999` decodes to infinity, which `toInt` refuses.
  static int? _intOf(Object? v) => v is num && v.isFinite ? v.toInt() : null;
  static String? _strOf(Object? v) => v is String ? v : null;

  /// [text] is stored as it arrived: a number too large for a double decodes
  /// to infinity, which `jsonEncode` refuses, and a file must not stop a pull.
  FilesCompanion _denormalise(Map<String, dynamic> meta, String text) {
    final ext = meta['ext'];
    final pairId = ext is Map ? _strOf(ext[PairKeys.id]) : null;
    final pairRole = ext is Map && pairId != null
        ? _strOf(ext[PairKeys.role])
        : null;
    final turns = _intOf(meta['quarterTurns']);
    final lat = meta['lat'];
    final lon = meta['lon'];
    final mappable =
        lat is num &&
        lon is num &&
        isMappableCoordinate(lat.toDouble(), lon.toDouble());
    return FilesCompanion(
      metaJson: Value(text),
      captureMs: Value(_intOf(meta['captureMs'])),
      tzOffsetMin: Value(_intOf(meta['tzOffsetMin'])),
      contentHash: Value(_strOf(meta['contentHash'])),
      mime: Value(_strOf(meta['mime'])),
      kind: Value(_strOf(meta['kind'])),
      width: Value(_intOf(meta['width'])),
      height: Value(_intOf(meta['height'])),
      durationMs: Value(_intOf(meta['durationMs'])),
      sizeBytes: Value(_intOf(meta['sizeBytes'])),
      fileName: Value(_strOf(meta['fileName'])),
      pairId: Value(pairId),
      pairRole: Value(pairRole),
      lat: Value(mappable ? lat.toDouble() : null),
      lon: Value(mappable ? lon.toDouble() : null),
      captureSource: Value(_strOf(meta['captureSource'])),
      quarterTurns: Value(
        turns != null && turns >= 1 && turns <= 3 ? turns : 0,
      ),
      editJson: Value(_editOf(meta['edit'])),
    );
  }

  /// The edit as the column keeps it. A number too large for a double makes
  /// `jsonEncode` throw, and such an edit is no edit to paint.
  static String? _editOf(Object? edit) {
    if (edit is! Map) return null;
    try {
      return jsonEncode(edit);
    } on Object {
      return null;
    }
  }

  Future<bool> _tryDecryptName(String collectionId) async {
    final row = await _collection(collectionId);
    if (row == null ||
        row.deletedHlc != null ||
        row.nameSealed.isEmpty ||
        row.keyWrappedJson.isEmpty) {
      return false;
    }
    final colWrap = _decodeMap(row.keyWrappedJson);
    if (colWrap == null) return false;
    String name;
    try {
      final plain = crypto.openCollectionBlob(
        base64Decode(row.nameSealed),
        collectionKeyByMasterKey: colWrap,
        ad: nameAd(collectionId),
      );
      name = utf8.decode(plain);
    } on Exception {
      return false;
    }
    await _writeCollection(
      collectionId,
      CollectionsCompanion(name: Value(name)),
    );
    return true;
  }
}

/// A `fileAdded` for a file nothing is known about, held back to be written with
/// the others around it, and its opened metadata when the keys were there.
class _FreshFile {
  const _FreshFile(this.op, this.opened);

  final FileAdded op;
  final FilesCompanion? opened;
}
