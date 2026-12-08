import 'package:drift/drift.dart';

/// HLC columns default to the empty string, which sorts before every packed
/// HLC, so a first write always wins against an unset field.

@DataClassName('FileRow')
@TableIndex(name: 'files_capture_ms', columns: {#captureMs})
@TableIndex(name: 'files_content_hash', columns: {#contentHash})
@TableIndex(name: 'files_trashed_ms', columns: {#trashedMs})
@TableIndex(name: 'files_pair_id', columns: {#pairId})
@TableIndex(name: 'files_lat_lon', columns: {#lat, #lon})
@TableIndex(name: 'files_capture_source', columns: {#captureSource})
@TableIndex(name: 'files_quarter_turns', columns: {#quarterTurns})
class Files extends Table {
  TextColumn get id => text()();

  /// Empty until the `fileAdded` op has been applied; other ops for the same
  /// file may arrive first and create a skeleton row.
  TextColumn get createdHlc => text().withDefault(const Constant(''))();
  TextColumn get metaSealed => text().withDefault(const Constant(''))();
  TextColumn get metaJson => text().nullable()();
  TextColumn get metaHlc => text().withDefault(const Constant(''))();
  TextColumn get primaryCollectionId => text().nullable()();
  IntColumn get originalBytes => integer().withDefault(const Constant(0))();
  IntColumn get thumbSBytes => integer().withDefault(const Constant(0))();
  IntColumn get thumbLBytes => integer().withDefault(const Constant(0))();
  IntColumn get fileEncVersion => integer().withDefault(const Constant(0))();
  IntColumn get blobEncVersion => integer().withDefault(const Constant(0))();

  IntColumn get captureMs => integer().nullable()();
  IntColumn get tzOffsetMin => integer().nullable()();
  TextColumn get contentHash => text().nullable()();
  TextColumn get mime => text().nullable()();
  TextColumn get kind => text().nullable()();
  IntColumn get width => integer().nullable()();
  IntColumn get height => integer().nullable()();
  IntColumn get durationMs => integer().nullable()();
  IntColumn get sizeBytes => integer().nullable()();
  TextColumn get fileName => text().nullable()();

  /// Joins the files of one capture; `ext.livePairId` in the metadata.
  TextColumn get pairId => text().nullable()();

  /// What this file is to the others of its pair; `ext.pairRole` in the
  /// metadata. Set means it never shows as an item of its own.
  TextColumn get pairRole => text().nullable()();

  /// Capture position in degrees, both or neither, null unless
  /// [isMappableCoordinate] accepts it. Rebuilt from the metadata like every
  /// column above, so snapshots do not carry them.
  RealColumn get lat => real().nullable()();
  RealColumn get lon => real().nullable()();

  /// `captureSource` of the metadata, so a review of guessed dates does not
  /// parse every document. Rebuilt from the metadata like the columns above.
  TextColumn get captureSource => text().nullable()();

  /// Clockwise quarter turns, 0 to 3, the display adds to the file:
  /// `quarterTurns` in the metadata. Rebuilt from the metadata like the columns
  /// above. Nearly every row holds 0, so `quarter_turns > 0` stays on its index.
  IntColumn get quarterTurns => integer().withDefault(const Constant(0))();

  /// `edit` of the metadata as JSON text when it is an object, else null: crop,
  /// straighten and brightness for painting. Rebuilt from the metadata like the
  /// columns above. Nearly every row holds null, and `files_edited` lists the
  /// rest.
  TextColumn get editJson => text().nullable()();

  BoolColumn get favorite => boolean().withDefault(const Constant(false))();
  TextColumn get favoriteHlc => text().withDefault(const Constant(''))();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  TextColumn get archivedHlc => text().withDefault(const Constant(''))();
  BoolColumn get hidden => boolean().withDefault(const Constant(false))();
  TextColumn get hiddenHlc => text().withDefault(const Constant(''))();
  IntColumn get trashedMs => integer().nullable()();
  TextColumn get trashHlc => text().withDefault(const Constant(''))();
  TextColumn get deletedHlc => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('CollectionRow')
class Collections extends Table {
  TextColumn get id => text()();
  TextColumn get kind => text().withDefault(const Constant(''))();

  /// JSON of the collection key wrapped by the master key; empty until the
  /// `collectionCreated` op has been applied.
  TextColumn get keyWrappedJson => text().withDefault(const Constant(''))();
  TextColumn get nameSealed => text().withDefault(const Constant(''))();
  TextColumn get name => text().nullable()();
  TextColumn get nameHlc => text().withDefault(const Constant(''))();
  TextColumn get sourceDeviceId => text().nullable()();
  TextColumn get createdHlc => text().withDefault(const Constant(''))();
  TextColumn get deletedHlc => text().nullable()();

  /// The stored link, kept on tombstones too; `CollectionTree` turns these
  /// into the tree the app shows.
  TextColumn get parentId => text().nullable()();
  TextColumn get parentHlc => text().withDefault(const Constant(''))();

  /// The photo chosen to stand for this collection. Ignored while that file
  /// is gone or no longer in the collection; the newest one then shows.
  TextColumn get coverFileId => text().nullable()();
  TextColumn get coverHlc => text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('FileCollectionRow')
@TableIndex(name: 'file_collections_collection', columns: {#collectionId})
class FileCollections extends Table {
  TextColumn get fileId => text()();
  TextColumn get collectionId => text()();
  TextColumn get fileKeyWrappedJson => text().nullable()();
  TextColumn get hlc => text().withDefault(const Constant(''))();
  BoolColumn get removed => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {fileId, collectionId};
}

@DataClassName('DeviceRow')
class Devices extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withDefault(const Constant(''))();
  TextColumn get platform => text().withDefault(const Constant(''))();
  IntColumn get createdMs => integer().withDefault(const Constant(0))();
  IntColumn get lastSeenMs => integer().withDefault(const Constant(0))();
  BoolColumn get isSelf => boolean().withDefault(const Constant(false))();

  /// The device's Ed25519 public key, base64, pinned the first time this
  /// device saw it and never replaced. Null for a device that never
  /// published one. Local to this device, schema 26.
  TextColumn get signKey => text().nullable()();

  /// The first seq of its log the device signed. Unsigned batches below it
  /// are from before it had a key.
  IntColumn get signedFromSeq => integer().nullable()();

  /// Packed HLC from which on its snapshots are signed.
  TextColumn get signedSince => text().nullable()();

  /// Local wall time this device first heard of it.
  IntColumn get firstSeenMs => integer().withDefault(const Constant(0))();

  /// Batches of its log left out because their signature failed or was
  /// missing where one is required.
  IntColumn get refusedBatches => integer().withDefault(const Constant(0))();

  /// Device records under its id left out: a different key, a bad signature
  /// or no signature after a key was pinned.
  IntColumn get refusedRecords => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Every `deviceRevoked` op and removal notice this device has read, whether
/// it holds or not; `RevocationState.resolve` decides from all of them. Kept
/// through a rebuild, like the device rows, schema 26.
@DataClassName('DeviceRevocationRow')
class DeviceRevocations extends Table {
  TextColumn get targetId => text()();
  TextColumn get revokerId => text()();
  TextColumn get hlc => text()();
  IntColumn get seenSeq => integer()();

  /// Seq of the revoker's batch that carried the op, once known.
  IntColumn get batchSeq => integer().nullable()();
  TextColumn get targetKey => text().nullable()();
  IntColumn get targetSignedFrom => integer().nullable()();

  @override
  Set<Column> get primaryKey => {targetId, revokerId, hlc};
}

@DataClassName('SyncCursorRow')
class SyncCursors extends Table {
  TextColumn get deviceId => text()();
  TextColumn get lastKey => text()();

  @override
  Set<Column> get primaryKey => {deviceId};
}

@DataClassName('OutboxRow')
@TableIndex(name: 'outbox_uploaded_seq', columns: {#uploadedSeq})
class Outbox extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get opJson => text()();
  TextColumn get hlc => text()();
  IntColumn get createdMs => integer()();
  IntColumn get uploadedSeq => integer().nullable()();
}

@DataClassName('KvRow')
class Kv extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DataClassName('UploadQueueRow')
// Each of these answers its queries from the index alone, so a queue of 100,000
// rows is counted without decrypting the pages of the table itself.
@TableIndex(
  name: 'upload_queue_status',
  columns: {#status, #id, #sizeBytes, #operationId},
)
@TableIndex(
  name: 'upload_queue_source',
  columns: {#sourceKind, #sourceId, #status, #operationId},
)
@TableIndex(
  name: 'upload_queue_collection',
  columns: {#collectionId, #sourceKind, #status, #sizeBytes, #operationId},
)
@TableIndex(
  name: 'upload_queue_operation',
  columns: {#operationId, #status, #id, #sizeBytes},
)
class UploadQueue extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// `android_asset`, `macos_file` or `seed`.
  TextColumn get sourceKind => text()();
  TextColumn get sourceId => text()();
  TextColumn get displayName => text().withDefault(const Constant(''))();
  IntColumn get sizeBytes => integer().withDefault(const Constant(0))();
  TextColumn get collectionId => text()();

  /// `pending|hashing|encrypting|uploading|done|duplicate|failed`.
  TextColumn get status => text().withDefault(const Constant('pending'))();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();
  TextColumn get fileId => text().nullable()();
  TextColumn get tempPath => text().nullable()();
  TextColumn get multipartUploadId => text().nullable()();
  TextColumn get partsJson => text().nullable()();
  IntColumn get createdMs => integer()();
  IntColumn get updatedMs => integer()();

  // What a read of the waiting item found, so the grid can place it before it
  // is uploaded and after a restart without reading it again. Local to this
  // device: no op carries these and no snapshot holds them.

  /// When the read happened; null until then.
  IntColumn get preparedMs => integer().nullable()();
  IntColumn get captureMs => integer().nullable()();
  IntColumn get tzOffsetMin => integer().nullable()();
  IntColumn get width => integer().nullable()();
  IntColumn get height => integer().nullable()();

  /// `image|video|raw|unknown`.
  TextColumn get mediaKind => text().nullable()();
  IntColumn get durationMs => integer().nullable()();
  TextColumn get mime => text().nullable()();

  /// A `CaptureSource` name, or `unread` when the item could not be read and
  /// the date above is the queue time.
  TextColumn get captureSource => text().nullable()();

  /// A file that will hide behind another once uploaded, so it stays out of
  /// the grids while it waits as well.
  BoolColumn get previewHidden =>
      boolean().withDefault(const Constant(false))();

  /// The import this row belongs to. Local to this device, like the row.
  IntColumn get operationId => integer().nullable()();
}

/// One import as a person thinks of it: a dropped folder, a scan, a share. Holds
/// no state of its own but whether it was cancelled; everything else is counted
/// from its rows. Never synced and in no snapshot.
@DataClassName('UploadOperationRow')
class UploadOperations extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// An `UploadOperationKind`.
  TextColumn get kind => text()();
  TextColumn get name => text()();

  /// A later import under the same key joins this one while it runs.
  TextColumn get groupKey => text().nullable()();

  /// The one-time record behind it, which a cancel takes along.
  TextColumn get bookmarkId => text().nullable()();
  IntColumn get createdMs => integer()();

  /// Set from the press on. A kill before its rows are removed finishes on the
  /// next start.
  IntColumn get cancelledMs => integer().nullable()();

  /// What it uploaded goes to the trash too.
  BoolColumn get removeUploaded =>
      boolean().withDefault(const Constant(false))();
}

@DataClassName('SourceItemRow')
@TableIndex(name: 'source_items_content_hash', columns: {#contentHash})
class SourceItems extends Table {
  TextColumn get sourceKind => text()();
  TextColumn get sourceId => text()();
  TextColumn get contentHash => text().nullable()();
  TextColumn get fileId => text().nullable()();
  IntColumn get backedUpMs => integer().nullable()();

  /// Set when the item never went up and routine scans keep it out:
  /// `deleted` for content the library deleted for good, `review` for what
  /// the person left out when asked. Such a row has no [fileId]. An explicit
  /// import forgets the row and brings the item back.
  TextColumn get leftOut => text().nullable()();

  @override
  Set<Column> get primaryKey => {sourceKind, sourceId};
}

@DataClassName('ThumbCacheRow')
@TableIndex(name: 'thumb_cache_last_access', columns: {#lastAccessMs})
class ThumbCache extends Table {
  TextColumn get fileId => text()();

  /// `thumb_s` or `thumb_l`.
  TextColumn get kind => text()();
  IntColumn get bytes => integer().withDefault(const Constant(0))();
  IntColumn get lastAccessMs => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {fileId, kind};
}

/// Ops whose type this build does not understand, kept verbatim so that a
/// snapshot written here never drops them.
@DataClassName('UnknownOpRow')
class UnknownOps extends Table {
  TextColumn get hlc => text()();
  TextColumn get type => text()();
  TextColumn get opJson => text()();

  @override
  Set<Column> get primaryKey => {hlc};
}

/// Library-wide settings, one row per key, replicated through
/// `librarySettingUpdated` ops with last-writer-wins on `hlc`. Values are
/// opaque strings here; `library_settings.dart` parses the known keys.
@DataClassName('LibrarySettingRow')
class LibrarySettingRows extends Table {
  @override
  String get tableName => 'library_settings';

  TextColumn get key => text()();
  TextColumn get value => text()();
  TextColumn get hlc => text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {key};
}

/// One face found on this device or read from a shard of another. Local: no op
/// and no snapshot carries these, shards do.
@DataClassName('FaceRow')
@TableIndex(name: 'faces_file_id', columns: {#fileId})
@TableIndex(name: 'faces_cluster_id', columns: {#clusterId})
class Faces extends Table {
  /// `<fileId>/<x>,<y>,<w>,<h>`, the box in thousandths of the image, so two
  /// devices that find the same face name it alike, see `faceIdOf`.
  TextColumn get id => text()();
  TextColumn get fileId => text()();

  /// Model version that produced [vec].
  IntColumn get version => integer()();

  /// The box as fractions of the image.
  RealColumn get x => real()();
  RealColumn get y => real()();
  RealColumn get w => real()();
  RealColumn get h => real()();
  RealColumn get quality => real()();

  /// Little-endian float32, length one.
  BlobColumn get vec => blob()();

  /// Local grouping; means nothing on another device. Null for a face too poor
  /// to cluster.
  IntColumn get clusterId => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Which files the face scan has dealt with, one row per file and model version,
/// also when it found nothing. Local, like [Faces].
@DataClassName('FaceScanRow')
class FaceScans extends Table {
  TextColumn get fileId => text()();
  IntColumn get version => integer()();

  /// Faces stored for the file; -1 when its thumbnail could not be read.
  IntColumn get faceCount => integer()();

  /// In a shard in the bucket, written here or read from there.
  BoolColumn get shipped => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {fileId, version};
}

/// Bucket keys of the shards this device has written or read. Local.
@DataClassName('MlShardRow')
class MlShards extends Table {
  TextColumn get key => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// What the text scan read in a file, one row per file and engine version, also
/// when it read nothing. Local: no op and no snapshot carries these, shards do.
/// `ml_text_fts` indexes [body] through triggers, which fire on an insert and a
/// delete, so a body is never updated in place.
@DataClassName('MlTextRow')
class MlTexts extends Table {
  @override
  String get tableName => 'ml_text';

  TextColumn get fileId => text()();
  IntColumn get version => integer()();

  /// Empty when the file holds no text, null when its thumbnail could not be read.
  TextColumn get body => text().nullable()();

  /// In a shard in the bucket, written here or read from there.
  BoolColumn get shipped => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {fileId, version};
}

/// Where a small thumbnail sits inside a pack in the bucket. Local to the device,
/// in no op and no snapshot, filled from the sealed pack indexes. Empty is a valid
/// state: every read then takes the file's own object.
@DataClassName('ThumbPackEntryRow')
@TableIndex(name: 'thumb_pack_entries_pack', columns: {#packId, #byteOffset})
class ThumbPackEntries extends Table {
  TextColumn get fileId => text()();
  TextColumn get packId => text()();
  IntColumn get byteOffset => integer()();
  IntColumn get byteLength => integer()();

  @override
  Set<Column> get primaryKey => {fileId};
}

/// Pack indexes this device has dealt with. Local. Not [usable] means one that
/// does not open or parse, skipped and left alone in the bucket.
@DataClassName('ThumbPackIndexRow')
class ThumbPackIndexes extends Table {
  TextColumn get id => text()();
  BoolColumn get usable => boolean()();

  @override
  Set<Column> get primaryKey => {id};
}

/// A person, created when the user first names, merges or hides a group of
/// faces. Replicated through the person ops, each field LWW on its own HLC.
@DataClassName('PersonRow')
class Persons extends Table {
  TextColumn get id => text()();

  /// Base64 AEAD blob under the index key, ad `people/<id>/name`. Empty on a
  /// row whose `personCreated` has not arrived.
  TextColumn get nameSealed => text().withDefault(const Constant(''))();
  TextColumn get nameHlc => text().withDefault(const Constant(''))();
  BoolColumn get hidden => boolean().withDefault(const Constant(false))();
  TextColumn get hiddenHlc => text().withDefault(const Constant(''))();

  /// The person this one was merged into; a chain is followed on read.
  TextColumn get mergedInto => text().nullable()();
  TextColumn get mergedHlc => text().withDefault(const Constant(''))();

  /// The face chosen to represent this person. Ignored while that face counts
  /// for someone else; the people index then picks one itself.
  TextColumn get coverFaceId => text().nullable()();
  TextColumn get coverHlc => text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {id};
}

/// What the user said about one face, LWW per face. A row with no person says
/// this face belongs to nobody, whatever its cluster suggests; a face without a
/// row follows its cluster.
@DataClassName('FaceAssignmentRow')
class FaceAssignments extends Table {
  TextColumn get faceId => text()();
  TextColumn get personId => text().nullable()();
  TextColumn get hlc => text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {faceId};
}

/// What the near duplicate check holds for one file: a perceptual fingerprint
/// of its thumbnail. Local: no op and no snapshot carries these, and a device
/// that has none computes them again.
@DataClassName('NearHashRow')
class NearHashes extends Table {
  TextColumn get fileId => text()();

  /// Algorithm that produced the row; another version is computed anew.
  IntColumn get version => integer()();

  /// 64-bit difference hash as a signed integer. Zero with an empty [gray].
  IntColumn get dhash => integer()();

  /// The picture as 16 by 16 gray levels. Empty when the thumbnail could not be
  /// read, which keeps the file out of every group.
  BlobColumn get gray => blob()();

  @override
  Set<Column> get primaryKey => {fileId};
}

/// Two files the user said are not duplicates of each other, lower id first.
/// Local to this device.
@DataClassName('NearDismissalRow')
class NearDismissals extends Table {
  TextColumn get fileA => text()();
  TextColumn get fileB => text()();

  @override
  Set<Column> get primaryKey => {fileA, fileB};
}

/// One restore or test restore on this device. Local, in no op and no snapshot,
/// and holding paths and names, so it lives only in the encrypted index.
@DataClassName('RestoreJobRow')
class RestoreJobs extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// `restore` or `test`.
  TextColumn get mode => text()();

  /// What was chosen, in the words the screen shows.
  TextColumn get label => text()();

  /// Null for a test restore, which writes nothing.
  TextColumn get targetPath => text().nullable()();

  /// Base64 of a security-scoped bookmark of [targetPath], macOS only. Without
  /// it the sandbox refuses the folder after a restart.
  TextColumn get bookmark => text().nullable()();
  BoolColumn get sidecars => boolean().withDefault(const Constant(false))();

  /// `running`, `stopped` or `finished`. A job left `running` continues at the
  /// next unlock.
  TextColumn get state => text()();

  /// Why a `stopped` job stopped: `user`, `disk`, `connection`, `target`.
  TextColumn get stopReason => text().nullable()();
  IntColumn get createdMs => integer()();
}

/// One file of a restore job at one place in the target folder.
@DataClassName('RestoreItemRow')
@TableIndex(name: 'restore_items_job_status', columns: {#jobId, #status})
class RestoreItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get jobId => integer()();
  TextColumn get fileId => text()();

  /// Where the plan wants it, relative to the target, with `/`.
  TextColumn get relPath => text()();
  IntColumn get sizeBytes => integer()();

  /// `pending`, `restored`, `there` (found in place with the right hash),
  /// `failed` or `gone` (left the library during the run).
  TextColumn get status => text().withDefault(const Constant('pending'))();

  /// A `RestoreFailure` name while `failed`.
  TextColumn get reason => text().nullable()();

  /// The empty file this job created to hold its final name, relative to the
  /// target, so a later run can tell it from a file of somebody else's.
  TextColumn get reservedPath => text().nullable()();

  /// Where it ended up, relative to the target.
  TextColumn get finalPath => text().nullable()();
  BoolColumn get sidecarMissing =>
      boolean().withDefault(const Constant(false))();
}

/// Where the original of a file is, per store, as `fileStored` ops say. Last
/// writer wins on `hlc` per file and store. A file without a row for the store
/// the library was created on is there; for any other store a row is the only
/// way to be there. Replicated: snapshots carry these as ops.
@DataClassName('FileStoreRow')
@TableIndex(name: 'file_stores_store', columns: {#storeId, #present})
class FileStores extends Table {
  TextColumn get fileId => text()();
  TextColumn get storeId => text()();
  BoolColumn get present => boolean()();
  TextColumn get hlc => text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {fileId, storeId};
}

/// Where originals should be: a set of store ids for an album or a source
/// folder (`scope` `collection`) or for one file (`scope` `file`, which wins).
/// An empty [stores] is a cleared rule, kept for its `hlc`. Replicated through
/// `collectionPlacementSet` and `filePlacementSet`; snapshots carry them as ops.
@DataClassName('PlacementRuleRow')
class PlacementRules extends Table {
  TextColumn get scope => text()();
  TextColumn get targetId => text()();

  /// Store ids joined by `,`, sorted. Ids are UUIDs and never hold a comma.
  TextColumn get stores => text().withDefault(const Constant(''))();
  TextColumn get hlc => text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {scope, targetId};
}

/// Copies that should leave a store and wait out their time first, as
/// `fileLeaving` ops say: [sinceMs] is when it began, null once it ended. Last
/// writer wins on `hlc`; a row counts only while `hlc` is newer than the
/// `file_stores` row of the same file and store. Replicated: snapshots carry
/// these as ops.
@DataClassName('LeavingCopyRow')
class LeavingCopies extends Table {
  TextColumn get fileId => text()();
  TextColumn get storeId => text()();
  IntColumn get sinceMs => integer().nullable()();
  TextColumn get hlc => text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {fileId, storeId};
}

/// Content deleted from the library for good, by keyed fingerprint, as
/// `deletedContentSet` ops say. Last writer wins on `hlc`; a row with
/// [deleted] false was brought back and is kept for its `hlc`. Replicated:
/// snapshots carry these as ops.
@DataClassName('DeletedContentRow')
class DeletedContents extends Table {
  TextColumn get fingerprint => text()();
  BoolColumn get deleted => boolean()();
  TextColumn get hlc => text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {fingerprint};
}
