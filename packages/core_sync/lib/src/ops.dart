import 'package:meta/meta.dart';

import 'hlc.dart';

Map<String, dynamic> _map(Object? v) =>
    v is Map ? Map<String, dynamic>.from(v) : const <String, dynamic>{};

int _int(Object? v, [int fallback = 0]) => v is num ? v.toInt() : fallback;

String _str(Object? v) => v is String ? v : '';

String? _strOrNull(Object? v) => v is String ? v : null;

/// Optional flags: anything but a bool (including a wrong type written by
/// another build) reads as "not set", never as a decode failure.
bool? _boolOrNull(Object? v) => v is bool ? v : null;

/// A placement's set of stores: the strings of a list, sorted and without
/// repeats. Anything else, an empty list included, reads as no rule.
List<String>? _storeIds(Object? v) {
  if (v is! List) return null;
  final ids = {
    for (final e in v)
      if (e is String && e.isNotEmpty) e,
  }.toList()..sort();
  return ids.isEmpty ? null : ids;
}

/// One entry of the op log. Each subclass carries the payload of one op type;
/// wrapped keys stay JSON maps and sealed blobs stay base64.
@immutable
sealed class Op {
  const Op(this.hlc);

  final Hlc hlc;

  String get type;

  /// Same op stamped with [hlc]; used by `OpWriter` before applying.
  Op withHlc(Hlc hlc);

  /// Payload without the `t` and `h` envelope fields.
  Map<String, dynamic> payload();

  Map<String, dynamic> toJson() => {'t': type, 'h': hlc.pack(), ...payload()};

  static Op fromJson(Map<String, dynamic> j) {
    final type = _str(j['t']);
    final packed = j['h'];
    if (packed is! String) throw const FormatException('op without hlc');
    final hlc = Hlc.parse(packed);
    switch (type) {
      case FileAdded.kType:
        return FileAdded(
          hlc,
          fileId: _str(j['fileId']),
          collectionId: _str(j['collectionId']),
          fileKeyByCollectionKey: _map(j['fileKeyByCollectionKey']),
          meta: _str(j['meta']),
          fileEncVersion: _int(j['fileEncVersion'], 1),
          blobEncVersion: _int(j['blobEncVersion'], 1),
          originalBytes: _int(j['originalBytes']),
          thumbSBytes: _int(j['thumbSBytes']),
          thumbLBytes: _int(j['thumbLBytes']),
        );
      case FileMetaUpdated.kType:
        return FileMetaUpdated(
          hlc,
          fileId: _str(j['fileId']),
          meta: _str(j['meta']),
        );
      case FilePrivateUpdated.kType:
        return FilePrivateUpdated(
          hlc,
          fileId: _str(j['fileId']),
          favorite: _boolOrNull(j['favorite']),
          archived: _boolOrNull(j['archived']),
          hidden: _boolOrNull(j['hidden']),
        );
      case FileTrashed.kType:
        return FileTrashed(hlc, fileId: _str(j['fileId']));
      case FileRestored.kType:
        return FileRestored(hlc, fileId: _str(j['fileId']));
      case FileDeleted.kType:
        return FileDeleted(hlc, fileId: _str(j['fileId']));
      case CollectionCreated.kType:
        return CollectionCreated(
          hlc,
          collectionId: _str(j['collectionId']),
          kind: _str(j['kind']),
          collectionKeyByMasterKey: _map(j['collectionKeyByMasterKey']),
          name: _str(j['name']),
          sourceDeviceId: _strOrNull(j['sourceDeviceId']),
        );
      case CollectionRenamed.kType:
        return CollectionRenamed(
          hlc,
          collectionId: _str(j['collectionId']),
          name: _str(j['name']),
        );
      case CollectionDeleted.kType:
        return CollectionDeleted(hlc, collectionId: _str(j['collectionId']));
      case CollectionMoved.kType:
        return CollectionMoved(
          hlc,
          collectionId: _str(j['collectionId']),
          parentId: _strOrNull(j['parentId']),
        );
      case CollectionCoverSet.kType:
        return CollectionCoverSet(
          hlc,
          collectionId: _str(j['collectionId']),
          fileId: _str(j['fileId']),
        );
      case FileAddedToCollection.kType:
        return FileAddedToCollection(
          hlc,
          fileId: _str(j['fileId']),
          collectionId: _str(j['collectionId']),
          fileKeyByCollectionKey: _map(j['fileKeyByCollectionKey']),
        );
      case FileRemovedFromCollection.kType:
        return FileRemovedFromCollection(
          hlc,
          fileId: _str(j['fileId']),
          collectionId: _str(j['collectionId']),
        );
      case LibrarySettingUpdated.kType:
        return LibrarySettingUpdated(
          hlc,
          key: _str(j['key']),
          value: _str(j['value']),
        );
      case PersonCreated.kType:
        return PersonCreated(
          hlc,
          personId: _str(j['personId']),
          name: _str(j['name']),
        );
      case PersonRenamed.kType:
        return PersonRenamed(
          hlc,
          personId: _str(j['personId']),
          name: _str(j['name']),
        );
      case PersonMerged.kType:
        return PersonMerged(
          hlc,
          fromPersonId: _str(j['fromPersonId']),
          intoPersonId: _str(j['intoPersonId']),
        );
      case PersonHidden.kType:
        return PersonHidden(
          hlc,
          personId: _str(j['personId']),
          hidden: j['hidden'] == true,
        );
      case PersonCoverSet.kType:
        return PersonCoverSet(
          hlc,
          personId: _str(j['personId']),
          faceId: _str(j['faceId']),
        );
      case FaceAssigned.kType:
        return FaceAssigned(
          hlc,
          faceId: _str(j['faceId']),
          personId: _str(j['personId']),
        );
      case FaceUnassigned.kType:
        return FaceUnassigned(hlc, faceId: _str(j['faceId']));
      case FileStored.kType:
        return FileStored(
          hlc,
          fileId: _str(j['fileId']),
          storeId: _str(j['storeId']),
          present: j['present'] == true,
        );
      case CollectionPlacementSet.kType:
        return CollectionPlacementSet(
          hlc,
          collectionId: _str(j['collectionId']),
          stores: _storeIds(j['stores']),
        );
      case FilePlacementSet.kType:
        return FilePlacementSet(
          hlc,
          fileId: _str(j['fileId']),
          stores: _storeIds(j['stores']),
        );
      case DeletedContentSet.kType:
        return DeletedContentSet(
          hlc,
          fingerprint: _str(j['fingerprint']),
          deleted: j['deleted'] == true,
        );
      case FileLeaving.kType:
        final since = j['sinceMs'];
        return FileLeaving(
          hlc,
          fileId: _str(j['fileId']),
          storeId: _str(j['storeId']),
          sinceMs: since is num ? since.toInt() : null,
        );
      case DeviceRevoked.kType:
        final batchSeq = j['batchSeq'];
        return DeviceRevoked(
          hlc,
          deviceId: _str(j['deviceId']),
          seenSeq: _int(j['seenSeq']),
          targetKey: _strOrNull(j['targetKey']),
          targetSignedFrom: j['targetSignedFrom'] is num
              ? (j['targetSignedFrom'] as num).toInt()
              : null,
          by: _strOrNull(j['by']),
          batchSeq: batchSeq is num ? batchSeq.toInt() : null,
        );
      default:
        return UnknownOp(hlc, Map<String, dynamic>.from(j));
    }
  }

  @override
  String toString() => '$type@$hlc';
}

/// Ops that address one file.
sealed class FileOp extends Op {
  const FileOp(super.hlc);

  String get fileId;
}

final class FileAdded extends FileOp {
  const FileAdded(
    super.hlc, {
    required this.fileId,
    required this.collectionId,
    required this.fileKeyByCollectionKey,
    required this.meta,
    this.fileEncVersion = 1,
    this.blobEncVersion = 1,
    this.originalBytes = 0,
    this.thumbSBytes = 0,
    this.thumbLBytes = 0,
  });

  static const kType = 'fileAdded';

  @override
  final String fileId;
  final String collectionId;
  final Map<String, dynamic> fileKeyByCollectionKey;

  /// Base64 of the AEAD(FK) metadata blob, ad `files/<fileId>/meta`.
  final String meta;
  final int fileEncVersion;
  final int blobEncVersion;
  final int originalBytes;
  final int thumbSBytes;
  final int thumbLBytes;

  @override
  String get type => kType;

  @override
  FileAdded withHlc(Hlc hlc) => FileAdded(
    hlc,
    fileId: fileId,
    collectionId: collectionId,
    fileKeyByCollectionKey: fileKeyByCollectionKey,
    meta: meta,
    fileEncVersion: fileEncVersion,
    blobEncVersion: blobEncVersion,
    originalBytes: originalBytes,
    thumbSBytes: thumbSBytes,
    thumbLBytes: thumbLBytes,
  );

  @override
  Map<String, dynamic> payload() => {
    'fileId': fileId,
    'collectionId': collectionId,
    'fileKeyByCollectionKey': fileKeyByCollectionKey,
    'meta': meta,
    'fileEncVersion': fileEncVersion,
    'blobEncVersion': blobEncVersion,
    'originalBytes': originalBytes,
    'thumbSBytes': thumbSBytes,
    'thumbLBytes': thumbLBytes,
  };
}

final class FileMetaUpdated extends FileOp {
  const FileMetaUpdated(super.hlc, {required this.fileId, required this.meta});

  static const kType = 'fileMetaUpdated';

  @override
  final String fileId;
  final String meta;

  @override
  String get type => kType;

  @override
  FileMetaUpdated withHlc(Hlc hlc) =>
      FileMetaUpdated(hlc, fileId: fileId, meta: meta);

  @override
  Map<String, dynamic> payload() => {'fileId': fileId, 'meta': meta};
}

final class FilePrivateUpdated extends FileOp {
  const FilePrivateUpdated(
    super.hlc, {
    required this.fileId,
    this.favorite,
    this.archived,
    this.hidden,
  });

  static const kType = 'filePrivateUpdated';

  @override
  final String fileId;
  final bool? favorite;
  final bool? archived;
  final bool? hidden;

  @override
  String get type => kType;

  @override
  FilePrivateUpdated withHlc(Hlc hlc) => FilePrivateUpdated(
    hlc,
    fileId: fileId,
    favorite: favorite,
    archived: archived,
    hidden: hidden,
  );

  @override
  Map<String, dynamic> payload() => {
    'fileId': fileId,
    if (favorite != null) 'favorite': favorite,
    if (archived != null) 'archived': archived,
    if (hidden != null) 'hidden': hidden,
  };
}

final class FileTrashed extends FileOp {
  const FileTrashed(super.hlc, {required this.fileId});

  static const kType = 'fileTrashed';

  @override
  final String fileId;

  @override
  String get type => kType;

  @override
  FileTrashed withHlc(Hlc hlc) => FileTrashed(hlc, fileId: fileId);

  @override
  Map<String, dynamic> payload() => {'fileId': fileId};
}

final class FileRestored extends FileOp {
  const FileRestored(super.hlc, {required this.fileId});

  static const kType = 'fileRestored';

  @override
  final String fileId;

  @override
  String get type => kType;

  @override
  FileRestored withHlc(Hlc hlc) => FileRestored(hlc, fileId: fileId);

  @override
  Map<String, dynamic> payload() => {'fileId': fileId};
}

final class FileDeleted extends FileOp {
  const FileDeleted(super.hlc, {required this.fileId});

  static const kType = 'fileDeleted';

  @override
  final String fileId;

  @override
  String get type => kType;

  @override
  FileDeleted withHlc(Hlc hlc) => FileDeleted(hlc, fileId: fileId);

  @override
  Map<String, dynamic> payload() => {'fileId': fileId};
}

final class CollectionCreated extends Op {
  const CollectionCreated(
    super.hlc, {
    required this.collectionId,
    required this.kind,
    required this.collectionKeyByMasterKey,
    required this.name,
    this.sourceDeviceId,
  });

  static const kType = 'collectionCreated';

  final String collectionId;

  /// `album` or `source`.
  final String kind;
  final Map<String, dynamic> collectionKeyByMasterKey;

  /// Base64 of the AEAD(CK) name blob, ad `collections/<id>/name`.
  final String name;
  final String? sourceDeviceId;

  @override
  String get type => kType;

  @override
  CollectionCreated withHlc(Hlc hlc) => CollectionCreated(
    hlc,
    collectionId: collectionId,
    kind: kind,
    collectionKeyByMasterKey: collectionKeyByMasterKey,
    name: name,
    sourceDeviceId: sourceDeviceId,
  );

  @override
  Map<String, dynamic> payload() => {
    'collectionId': collectionId,
    'kind': kind,
    'collectionKeyByMasterKey': collectionKeyByMasterKey,
    'name': name,
    if (sourceDeviceId != null) 'sourceDeviceId': sourceDeviceId,
  };
}

final class CollectionRenamed extends Op {
  const CollectionRenamed(
    super.hlc, {
    required this.collectionId,
    required this.name,
  });

  static const kType = 'collectionRenamed';

  final String collectionId;
  final String name;

  @override
  String get type => kType;

  @override
  CollectionRenamed withHlc(Hlc hlc) =>
      CollectionRenamed(hlc, collectionId: collectionId, name: name);

  @override
  Map<String, dynamic> payload() => {
    'collectionId': collectionId,
    'name': name,
  };
}

final class CollectionDeleted extends Op {
  const CollectionDeleted(super.hlc, {required this.collectionId});

  static const kType = 'collectionDeleted';

  final String collectionId;

  @override
  String get type => kType;

  @override
  CollectionDeleted withHlc(Hlc hlc) =>
      CollectionDeleted(hlc, collectionId: collectionId);

  @override
  Map<String, dynamic> payload() => {'collectionId': collectionId};
}

/// Puts a collection under [parentId], or at the top level when null. A
/// separate op rather than a `collectionCreated` field, because a client that
/// predates nesting would drop an unknown field but keeps an unknown op.
final class CollectionMoved extends Op {
  const CollectionMoved(
    super.hlc, {
    required this.collectionId,
    required this.parentId,
  });

  static const kType = 'collectionMoved';

  final String collectionId;
  final String? parentId;

  @override
  String get type => kType;

  @override
  CollectionMoved withHlc(Hlc hlc) =>
      CollectionMoved(hlc, collectionId: collectionId, parentId: parentId);

  @override
  Map<String, dynamic> payload() => {
    'collectionId': collectionId,
    if (parentId != null) 'parentId': parentId,
  };
}

/// Picks the photo that stands for a collection. Only a file id, so it says
/// nothing the membership ops do not.
final class CollectionCoverSet extends Op {
  const CollectionCoverSet(
    super.hlc, {
    required this.collectionId,
    required this.fileId,
  });

  static const kType = 'collectionCoverSet';

  final String collectionId;
  final String fileId;

  @override
  String get type => kType;

  @override
  CollectionCoverSet withHlc(Hlc hlc) =>
      CollectionCoverSet(hlc, collectionId: collectionId, fileId: fileId);

  @override
  Map<String, dynamic> payload() => {
    'collectionId': collectionId,
    'fileId': fileId,
  };
}

final class FileAddedToCollection extends FileOp {
  const FileAddedToCollection(
    super.hlc, {
    required this.fileId,
    required this.collectionId,
    required this.fileKeyByCollectionKey,
  });

  static const kType = 'fileAddedToCollection';

  @override
  final String fileId;
  final String collectionId;
  final Map<String, dynamic> fileKeyByCollectionKey;

  @override
  String get type => kType;

  @override
  FileAddedToCollection withHlc(Hlc hlc) => FileAddedToCollection(
    hlc,
    fileId: fileId,
    collectionId: collectionId,
    fileKeyByCollectionKey: fileKeyByCollectionKey,
  );

  @override
  Map<String, dynamic> payload() => {
    'fileId': fileId,
    'collectionId': collectionId,
    'fileKeyByCollectionKey': fileKeyByCollectionKey,
  };
}

final class FileRemovedFromCollection extends FileOp {
  const FileRemovedFromCollection(
    super.hlc, {
    required this.fileId,
    required this.collectionId,
  });

  static const kType = 'fileRemovedFromCollection';

  @override
  final String fileId;
  final String collectionId;

  @override
  String get type => kType;

  @override
  FileRemovedFromCollection withHlc(Hlc hlc) => FileRemovedFromCollection(
    hlc,
    fileId: fileId,
    collectionId: collectionId,
  );

  @override
  Map<String, dynamic> payload() => {
    'fileId': fileId,
    'collectionId': collectionId,
  };
}

/// One library-wide setting. Keys and value ranges live in
/// `LibrarySettings`; the replicator keeps one row per key with LWW.
final class LibrarySettingUpdated extends Op {
  const LibrarySettingUpdated(
    super.hlc, {
    required this.key,
    required this.value,
  });

  static const kType = 'librarySettingUpdated';

  final String key;
  final String value;

  @override
  String get type => kType;

  @override
  LibrarySettingUpdated withHlc(Hlc hlc) =>
      LibrarySettingUpdated(hlc, key: key, value: value);

  @override
  Map<String, dynamic> payload() => {'key': key, 'value': value};
}

/// A person comes into being. [name] is a sealed blob, the empty name for one
/// the user merged or hid before naming.
final class PersonCreated extends Op {
  const PersonCreated(super.hlc, {required this.personId, required this.name});

  static const kType = 'personCreated';

  final String personId;
  final String name;

  @override
  String get type => kType;

  @override
  PersonCreated withHlc(Hlc hlc) =>
      PersonCreated(hlc, personId: personId, name: name);

  @override
  Map<String, dynamic> payload() => {'personId': personId, 'name': name};
}

final class PersonRenamed extends Op {
  const PersonRenamed(super.hlc, {required this.personId, required this.name});

  static const kType = 'personRenamed';

  final String personId;
  final String name;

  @override
  String get type => kType;

  @override
  PersonRenamed withHlc(Hlc hlc) =>
      PersonRenamed(hlc, personId: personId, name: name);

  @override
  Map<String, dynamic> payload() => {'personId': personId, 'name': name};
}

/// Every face of [fromPersonId] counts for [intoPersonId] from now on, also
/// faces assigned to it later or on a device that has not seen this op yet.
final class PersonMerged extends Op {
  const PersonMerged(
    super.hlc, {
    required this.fromPersonId,
    required this.intoPersonId,
  });

  static const kType = 'personMerged';

  final String fromPersonId;
  final String intoPersonId;

  @override
  String get type => kType;

  @override
  PersonMerged withHlc(Hlc hlc) =>
      PersonMerged(hlc, fromPersonId: fromPersonId, intoPersonId: intoPersonId);

  @override
  Map<String, dynamic> payload() => {
    'fromPersonId': fromPersonId,
    'intoPersonId': intoPersonId,
  };
}

final class PersonHidden extends Op {
  const PersonHidden(super.hlc, {required this.personId, required this.hidden});

  static const kType = 'personHidden';

  final String personId;
  final bool hidden;

  @override
  String get type => kType;

  @override
  PersonHidden withHlc(Hlc hlc) =>
      PersonHidden(hlc, personId: personId, hidden: hidden);

  @override
  Map<String, dynamic> payload() => {'personId': personId, 'hidden': hidden};
}

final class PersonCoverSet extends Op {
  const PersonCoverSet(
    super.hlc, {
    required this.personId,
    required this.faceId,
  });

  static const kType = 'personCoverSet';

  final String personId;
  final String faceId;

  @override
  String get type => kType;

  @override
  PersonCoverSet withHlc(Hlc hlc) =>
      PersonCoverSet(hlc, personId: personId, faceId: faceId);

  @override
  Map<String, dynamic> payload() => {'personId': personId, 'faceId': faceId};
}

final class FaceAssigned extends Op {
  const FaceAssigned(super.hlc, {required this.faceId, required this.personId});

  static const kType = 'faceAssigned';

  final String faceId;
  final String personId;

  @override
  String get type => kType;

  @override
  FaceAssigned withHlc(Hlc hlc) =>
      FaceAssigned(hlc, faceId: faceId, personId: personId);

  @override
  Map<String, dynamic> payload() => {'faceId': faceId, 'personId': personId};
}

/// This face is nobody the library knows, whatever its cluster suggests.
final class FaceUnassigned extends Op {
  const FaceUnassigned(super.hlc, {required this.faceId});

  static const kType = 'faceUnassigned';

  final String faceId;

  @override
  String get type => kType;

  @override
  FaceUnassigned withHlc(Hlc hlc) => FaceUnassigned(hlc, faceId: faceId);

  @override
  Map<String, dynamic> payload() => {'faceId': faceId};
}

/// Whether the original of [fileId] is in the store [storeId] (an id from the
/// library's store list, or the library id for the store it was created on).
/// Last writer wins per file and store. A file with no op for the store it was
/// created on is taken to be there, which is every file from before stores.
///
/// Not a [FileOp]: it says where bytes are, not what the file is, and a device
/// writes it for files that are tombstoned too.
final class FileStored extends Op {
  const FileStored(
    super.hlc, {
    required this.fileId,
    required this.storeId,
    required this.present,
  });

  static const kType = 'fileStored';

  final String fileId;
  final String storeId;
  final bool present;

  @override
  String get type => kType;

  @override
  FileStored withHlc(Hlc hlc) =>
      FileStored(hlc, fileId: fileId, storeId: storeId, present: present);

  @override
  Map<String, dynamic> payload() => {
    'fileId': fileId,
    'storeId': storeId,
    'present': present,
  };
}

/// Where the originals of an album or a source folder should be: a set of
/// store ids. Null [stores] clears the rule. Last writer wins per collection.
final class CollectionPlacementSet extends Op {
  const CollectionPlacementSet(
    super.hlc, {
    required this.collectionId,
    required this.stores,
  });

  static const kType = 'collectionPlacementSet';

  final String collectionId;

  /// Sorted, never empty; null for no rule.
  final List<String>? stores;

  @override
  String get type => kType;

  @override
  CollectionPlacementSet withHlc(Hlc hlc) =>
      CollectionPlacementSet(hlc, collectionId: collectionId, stores: stores);

  @override
  Map<String, dynamic> payload() => {
    'collectionId': collectionId,
    'stores': ?stores,
  };
}

/// "Keep in..." on one file: a set of store ids over every collection rule.
/// Null [stores] clears it. Last writer wins per file.
final class FilePlacementSet extends Op {
  const FilePlacementSet(
    super.hlc, {
    required this.fileId,
    required this.stores,
  });

  static const kType = 'filePlacementSet';

  final String fileId;

  /// Sorted, never empty; null for no rule.
  final List<String>? stores;

  @override
  String get type => kType;

  @override
  FilePlacementSet withHlc(Hlc hlc) =>
      FilePlacementSet(hlc, fileId: fileId, stores: stores);

  @override
  Map<String, dynamic> payload() => {'fileId': fileId, 'stores': ?stores};
}

/// Content the user deleted from the library for good, by its keyed
/// fingerprint (`ContentFingerprint`), never the content hash. [deleted] false
/// takes it back, for content brought back on purpose. Last writer wins per
/// fingerprint. Routine scans on every device leave such content out.
///
/// An op type of its own rather than a field on `fileDeleted`: a build that
/// predates it keeps an unknown op, and would drop an unknown field.
final class DeletedContentSet extends Op {
  const DeletedContentSet(
    super.hlc, {
    required this.fingerprint,
    required this.deleted,
  });

  static const kType = 'deletedContentSet';

  final String fingerprint;
  final bool deleted;

  @override
  String get type => kType;

  @override
  DeletedContentSet withHlc(Hlc hlc) =>
      DeletedContentSet(hlc, fingerprint: fingerprint, deleted: deleted);

  @override
  Map<String, dynamic> payload() => {
    'fingerprint': fingerprint,
    'deleted': deleted,
  };
}

/// The copy of [fileId] in [storeId] should no longer be there and waits out
/// its time before it goes: [sinceMs] is when that time began, in the home's
/// clock. Null [sinceMs] ends it, because the rules want the copy there again.
/// Last writer wins per file and store.
///
/// The time counts only while the op is newer than the `fileStored` of the same
/// file and store: a delete or a copy back is written after it, by a device
/// that saw it, so neither needs to end it as well.
///
/// An op type of its own rather than a field on `fileStored`: a build that
/// predates it keeps an unknown op, and would drop an unknown field.
final class FileLeaving extends Op {
  const FileLeaving(
    super.hlc, {
    required this.fileId,
    required this.storeId,
    required this.sinceMs,
  });

  static const kType = 'fileLeaving';

  final String fileId;
  final String storeId;
  final int? sinceMs;

  @override
  String get type => kType;

  @override
  FileLeaving withHlc(Hlc hlc) =>
      FileLeaving(hlc, fileId: fileId, storeId: storeId, sinceMs: sinceMs);

  @override
  Map<String, dynamic> payload() => {
    'fileId': fileId,
    'storeId': storeId,
    'sinceMs': ?sinceMs,
  };
}

/// [deviceId] is removed from the library for good: from now on no device
/// applies a batch of its log after seq [seenSeq], which is the last one the
/// removing device had applied, and none takes its device record again. There
/// is no op that takes it back.
///
/// The removing device is the log the op arrives in, never a field of the op:
/// [by] and [batchSeq] are only read from a snapshot, whose writer vouches for
/// them, and a batch that carries them is not believed. [targetKey] and
/// [targetSignedFrom] are the removed device's public key and first signed seq
/// as the removing device had pinned them.
///
/// An op type of its own: a build that predates it keeps it as an unknown op,
/// in its snapshots too.
final class DeviceRevoked extends Op {
  const DeviceRevoked(
    super.hlc, {
    required this.deviceId,
    required this.seenSeq,
    this.targetKey,
    this.targetSignedFrom,
    this.by,
    this.batchSeq,
  });

  static const kType = 'deviceRevoked';

  final String deviceId;
  final int seenSeq;
  final String? targetKey;
  final int? targetSignedFrom;
  final String? by;
  final int? batchSeq;

  @override
  String get type => kType;

  @override
  DeviceRevoked withHlc(Hlc hlc) => DeviceRevoked(
    hlc,
    deviceId: deviceId,
    seenSeq: seenSeq,
    targetKey: targetKey,
    targetSignedFrom: targetSignedFrom,
    by: by,
    batchSeq: batchSeq,
  );

  @override
  Map<String, dynamic> payload() => {
    'deviceId': deviceId,
    'seenSeq': seenSeq,
    'targetKey': ?targetKey,
    'targetSignedFrom': ?targetSignedFrom,
    'by': ?by,
    'batchSeq': ?batchSeq,
  };
}

/// An op type this build does not know. The raw JSON is kept so snapshots
/// written by this device carry it forward unchanged.
final class UnknownOp extends Op {
  UnknownOp(super.hlc, Map<String, dynamic> raw) : raw = Map.unmodifiable(raw);

  final Map<String, dynamic> raw;

  @override
  String get type => _str(raw['t']);

  @override
  UnknownOp withHlc(Hlc hlc) => UnknownOp(hlc, {...raw, 'h': hlc.pack()});

  @override
  Map<String, dynamic> payload() => {
    for (final e in raw.entries)
      if (e.key != 't' && e.key != 'h') e.key: e.value,
  };

  @override
  Map<String, dynamic> toJson() => Map<String, dynamic>.from(raw);
}

/// One object under `ops/<deviceId>/<seq>`.
@immutable
class OpBatch {
  const OpBatch({
    this.v = 1,
    required this.deviceId,
    required this.seq,
    required this.createdMs,
    required this.ops,
  });

  final int v;
  final String deviceId;
  final int seq;
  final int createdMs;
  final List<Op> ops;

  String get key => keyFor(deviceId, seq);

  static String keyFor(String deviceId, int seq) =>
      'ops/$deviceId/${seq.toString().padLeft(12, '0')}';

  /// Inverse of [keyFor]; `null` for keys outside the `ops/` layout.
  static ({String deviceId, int seq})? parseKey(String key) {
    final parts = key.split('/');
    if (parts.length != 3 || parts[0] != 'ops' || parts[1].isEmpty) return null;
    if (parts[2].length != 12 || !Hlc.isDigits(parts[2])) return null;
    return (deviceId: parts[1], seq: int.parse(parts[2]));
  }

  Map<String, dynamic> toJson() => {
    'v': v,
    'deviceId': deviceId,
    'seq': seq,
    'createdMs': createdMs,
    'ops': [for (final op in ops) op.toJson()],
  };

  static OpBatch fromJson(Map<String, dynamic> j) {
    final rawOps = j['ops'];
    if (rawOps is! List) throw const FormatException('batch without ops');
    return OpBatch(
      v: _int(j['v'], 1),
      deviceId: _str(j['deviceId']),
      seq: _int(j['seq']),
      createdMs: _int(j['createdMs']),
      ops: [
        for (final raw in rawOps)
          if (raw is Map) Op.fromJson(Map<String, dynamic>.from(raw)),
      ],
    );
  }
}
