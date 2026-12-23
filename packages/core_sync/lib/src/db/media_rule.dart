import 'package:drift/drift.dart';

import 'library_db.dart';

/// `files.kind` of something dropped off in the Files area: encrypted, synced
/// and trashed like a photo, and no photo.
const String kPlainFileKind = 'file';

/// `upload_queue.source_kind` and `source_items.source_kind` of such a file.
const String kPlainFileSourceKind = 'plain_file';

/// The same for a file a watched files folder holds, read in place through the
/// folder's bookmark instead of being copied into the app.
const String kFolderFileSourceKind = 'folder_file';

/// A folder in the Files area. Nests through `parent_id` like an album and
/// never shows among the albums.
const String kFileFolderCollectionKind = 'file_folder';

/// Holds the key of every file a device put at the top of the Files area. One
/// per device, never shown: the top level is all of them together.
const String kFileRootCollectionKind = 'file_root';

/// What may show as a photo or a video, for a files row called `f`. Every query
/// that lists, counts or walks the library's media goes through this rule or
/// through [mediaOnly], so a kind this build has no idea about stays out of the
/// grids while it syncs like any other row. A row without a kind is one whose
/// metadata names none, which has always shown.
const String kMediaOnlySql =
    "(f.kind IS NULL OR f.kind IN ('image', 'video', 'raw'))";

/// The rows of the main timeline, for a files row called `f`. The terms read as
/// the condition of `files_grid`, and SQLite only takes a partial index for a
/// query whose terms say the same, so a read of the timeline's rows takes this
/// text rather than a copy that can drift from it.
const String kGridVisibleSql =
    'f.deleted_hlc IS NULL AND f.trashed_ms IS NULL $_gridVisibleRest';

/// [kGridVisibleSql] with the trash test kept off `files_trashed_ms`. Nearly
/// every row has no `trashed_ms`, but without statistics SQLite takes
/// `trashed_ms IS NULL` for a narrow match and walks all of them through that
/// index, 290 ms at 50,000 rows, instead of the index the query is really
/// narrowed by.
const String kGridVisibleOffTrashIndexSql =
    'f.deleted_hlc IS NULL AND +f.trashed_ms IS NULL $_gridVisibleRest';

const String _gridVisibleRest =
    'AND f.meta_json IS NOT NULL '
    "AND f.created_hlc <> '' AND f.pair_role IS NULL "
    'AND f.archived = 0 AND f.hidden = 0 AND $kMediaOnlySql';

/// [kMediaOnlySql] for a query built with drift's expressions.
Expression<bool> mediaOnly($FilesTable f) =>
    f.kind.isNull() | f.kind.isIn(const ['image', 'video', 'raw']);

/// A photo or video that is in the library here and not in the trash: not
/// deleted, created, its metadata read, not the second half of a pair, of a
/// media kind. Archived and hidden ones included; the timeline's
/// [kGridVisibleSql] leaves those out too.
Expression<bool> liveFile($FilesTable f) =>
    f.deletedHlc.isNull() &
    f.trashedMs.isNull() &
    f.metaJson.isNotNull() &
    f.createdHlc.equals('').not() &
    f.pairRole.isNull() &
    mediaOnly(f);

/// [kMediaOnlySql] for a value already read.
bool isMediaKind(String? kind) =>
    kind == null || kind == 'image' || kind == 'video' || kind == 'raw';
