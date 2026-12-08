// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'library_db.dart';

// ignore_for_file: type=lint
class $FilesTable extends Files with TableInfo<$FilesTable, FileRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdHlcMeta = const VerificationMeta(
    'createdHlc',
  );
  @override
  late final GeneratedColumn<String> createdHlc = GeneratedColumn<String>(
    'created_hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _metaSealedMeta = const VerificationMeta(
    'metaSealed',
  );
  @override
  late final GeneratedColumn<String> metaSealed = GeneratedColumn<String>(
    'meta_sealed',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _metaJsonMeta = const VerificationMeta(
    'metaJson',
  );
  @override
  late final GeneratedColumn<String> metaJson = GeneratedColumn<String>(
    'meta_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _metaHlcMeta = const VerificationMeta(
    'metaHlc',
  );
  @override
  late final GeneratedColumn<String> metaHlc = GeneratedColumn<String>(
    'meta_hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _primaryCollectionIdMeta =
      const VerificationMeta('primaryCollectionId');
  @override
  late final GeneratedColumn<String> primaryCollectionId =
      GeneratedColumn<String>(
        'primary_collection_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _originalBytesMeta = const VerificationMeta(
    'originalBytes',
  );
  @override
  late final GeneratedColumn<int> originalBytes = GeneratedColumn<int>(
    'original_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _thumbSBytesMeta = const VerificationMeta(
    'thumbSBytes',
  );
  @override
  late final GeneratedColumn<int> thumbSBytes = GeneratedColumn<int>(
    'thumb_s_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _thumbLBytesMeta = const VerificationMeta(
    'thumbLBytes',
  );
  @override
  late final GeneratedColumn<int> thumbLBytes = GeneratedColumn<int>(
    'thumb_l_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _fileEncVersionMeta = const VerificationMeta(
    'fileEncVersion',
  );
  @override
  late final GeneratedColumn<int> fileEncVersion = GeneratedColumn<int>(
    'file_enc_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _blobEncVersionMeta = const VerificationMeta(
    'blobEncVersion',
  );
  @override
  late final GeneratedColumn<int> blobEncVersion = GeneratedColumn<int>(
    'blob_enc_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _captureMsMeta = const VerificationMeta(
    'captureMs',
  );
  @override
  late final GeneratedColumn<int> captureMs = GeneratedColumn<int>(
    'capture_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tzOffsetMinMeta = const VerificationMeta(
    'tzOffsetMin',
  );
  @override
  late final GeneratedColumn<int> tzOffsetMin = GeneratedColumn<int>(
    'tz_offset_min',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _contentHashMeta = const VerificationMeta(
    'contentHash',
  );
  @override
  late final GeneratedColumn<String> contentHash = GeneratedColumn<String>(
    'content_hash',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mimeMeta = const VerificationMeta('mime');
  @override
  late final GeneratedColumn<String> mime = GeneratedColumn<String>(
    'mime',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _widthMeta = const VerificationMeta('width');
  @override
  late final GeneratedColumn<int> width = GeneratedColumn<int>(
    'width',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _heightMeta = const VerificationMeta('height');
  @override
  late final GeneratedColumn<int> height = GeneratedColumn<int>(
    'height',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _durationMsMeta = const VerificationMeta(
    'durationMs',
  );
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta(
    'sizeBytes',
  );
  @override
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fileNameMeta = const VerificationMeta(
    'fileName',
  );
  @override
  late final GeneratedColumn<String> fileName = GeneratedColumn<String>(
    'file_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pairIdMeta = const VerificationMeta('pairId');
  @override
  late final GeneratedColumn<String> pairId = GeneratedColumn<String>(
    'pair_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pairRoleMeta = const VerificationMeta(
    'pairRole',
  );
  @override
  late final GeneratedColumn<String> pairRole = GeneratedColumn<String>(
    'pair_role',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _latMeta = const VerificationMeta('lat');
  @override
  late final GeneratedColumn<double> lat = GeneratedColumn<double>(
    'lat',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lonMeta = const VerificationMeta('lon');
  @override
  late final GeneratedColumn<double> lon = GeneratedColumn<double>(
    'lon',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _captureSourceMeta = const VerificationMeta(
    'captureSource',
  );
  @override
  late final GeneratedColumn<String> captureSource = GeneratedColumn<String>(
    'capture_source',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _quarterTurnsMeta = const VerificationMeta(
    'quarterTurns',
  );
  @override
  late final GeneratedColumn<int> quarterTurns = GeneratedColumn<int>(
    'quarter_turns',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _editJsonMeta = const VerificationMeta(
    'editJson',
  );
  @override
  late final GeneratedColumn<String> editJson = GeneratedColumn<String>(
    'edit_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _favoriteMeta = const VerificationMeta(
    'favorite',
  );
  @override
  late final GeneratedColumn<bool> favorite = GeneratedColumn<bool>(
    'favorite',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("favorite" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _favoriteHlcMeta = const VerificationMeta(
    'favoriteHlc',
  );
  @override
  late final GeneratedColumn<String> favoriteHlc = GeneratedColumn<String>(
    'favorite_hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _archivedMeta = const VerificationMeta(
    'archived',
  );
  @override
  late final GeneratedColumn<bool> archived = GeneratedColumn<bool>(
    'archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("archived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _archivedHlcMeta = const VerificationMeta(
    'archivedHlc',
  );
  @override
  late final GeneratedColumn<String> archivedHlc = GeneratedColumn<String>(
    'archived_hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _hiddenMeta = const VerificationMeta('hidden');
  @override
  late final GeneratedColumn<bool> hidden = GeneratedColumn<bool>(
    'hidden',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("hidden" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _hiddenHlcMeta = const VerificationMeta(
    'hiddenHlc',
  );
  @override
  late final GeneratedColumn<String> hiddenHlc = GeneratedColumn<String>(
    'hidden_hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _trashedMsMeta = const VerificationMeta(
    'trashedMs',
  );
  @override
  late final GeneratedColumn<int> trashedMs = GeneratedColumn<int>(
    'trashed_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _trashHlcMeta = const VerificationMeta(
    'trashHlc',
  );
  @override
  late final GeneratedColumn<String> trashHlc = GeneratedColumn<String>(
    'trash_hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _deletedHlcMeta = const VerificationMeta(
    'deletedHlc',
  );
  @override
  late final GeneratedColumn<String> deletedHlc = GeneratedColumn<String>(
    'deleted_hlc',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    createdHlc,
    metaSealed,
    metaJson,
    metaHlc,
    primaryCollectionId,
    originalBytes,
    thumbSBytes,
    thumbLBytes,
    fileEncVersion,
    blobEncVersion,
    captureMs,
    tzOffsetMin,
    contentHash,
    mime,
    kind,
    width,
    height,
    durationMs,
    sizeBytes,
    fileName,
    pairId,
    pairRole,
    lat,
    lon,
    captureSource,
    quarterTurns,
    editJson,
    favorite,
    favoriteHlc,
    archived,
    archivedHlc,
    hidden,
    hiddenHlc,
    trashedMs,
    trashHlc,
    deletedHlc,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'files';
  @override
  VerificationContext validateIntegrity(
    Insertable<FileRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('created_hlc')) {
      context.handle(
        _createdHlcMeta,
        createdHlc.isAcceptableOrUnknown(data['created_hlc']!, _createdHlcMeta),
      );
    }
    if (data.containsKey('meta_sealed')) {
      context.handle(
        _metaSealedMeta,
        metaSealed.isAcceptableOrUnknown(data['meta_sealed']!, _metaSealedMeta),
      );
    }
    if (data.containsKey('meta_json')) {
      context.handle(
        _metaJsonMeta,
        metaJson.isAcceptableOrUnknown(data['meta_json']!, _metaJsonMeta),
      );
    }
    if (data.containsKey('meta_hlc')) {
      context.handle(
        _metaHlcMeta,
        metaHlc.isAcceptableOrUnknown(data['meta_hlc']!, _metaHlcMeta),
      );
    }
    if (data.containsKey('primary_collection_id')) {
      context.handle(
        _primaryCollectionIdMeta,
        primaryCollectionId.isAcceptableOrUnknown(
          data['primary_collection_id']!,
          _primaryCollectionIdMeta,
        ),
      );
    }
    if (data.containsKey('original_bytes')) {
      context.handle(
        _originalBytesMeta,
        originalBytes.isAcceptableOrUnknown(
          data['original_bytes']!,
          _originalBytesMeta,
        ),
      );
    }
    if (data.containsKey('thumb_s_bytes')) {
      context.handle(
        _thumbSBytesMeta,
        thumbSBytes.isAcceptableOrUnknown(
          data['thumb_s_bytes']!,
          _thumbSBytesMeta,
        ),
      );
    }
    if (data.containsKey('thumb_l_bytes')) {
      context.handle(
        _thumbLBytesMeta,
        thumbLBytes.isAcceptableOrUnknown(
          data['thumb_l_bytes']!,
          _thumbLBytesMeta,
        ),
      );
    }
    if (data.containsKey('file_enc_version')) {
      context.handle(
        _fileEncVersionMeta,
        fileEncVersion.isAcceptableOrUnknown(
          data['file_enc_version']!,
          _fileEncVersionMeta,
        ),
      );
    }
    if (data.containsKey('blob_enc_version')) {
      context.handle(
        _blobEncVersionMeta,
        blobEncVersion.isAcceptableOrUnknown(
          data['blob_enc_version']!,
          _blobEncVersionMeta,
        ),
      );
    }
    if (data.containsKey('capture_ms')) {
      context.handle(
        _captureMsMeta,
        captureMs.isAcceptableOrUnknown(data['capture_ms']!, _captureMsMeta),
      );
    }
    if (data.containsKey('tz_offset_min')) {
      context.handle(
        _tzOffsetMinMeta,
        tzOffsetMin.isAcceptableOrUnknown(
          data['tz_offset_min']!,
          _tzOffsetMinMeta,
        ),
      );
    }
    if (data.containsKey('content_hash')) {
      context.handle(
        _contentHashMeta,
        contentHash.isAcceptableOrUnknown(
          data['content_hash']!,
          _contentHashMeta,
        ),
      );
    }
    if (data.containsKey('mime')) {
      context.handle(
        _mimeMeta,
        mime.isAcceptableOrUnknown(data['mime']!, _mimeMeta),
      );
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    }
    if (data.containsKey('width')) {
      context.handle(
        _widthMeta,
        width.isAcceptableOrUnknown(data['width']!, _widthMeta),
      );
    }
    if (data.containsKey('height')) {
      context.handle(
        _heightMeta,
        height.isAcceptableOrUnknown(data['height']!, _heightMeta),
      );
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    }
    if (data.containsKey('file_name')) {
      context.handle(
        _fileNameMeta,
        fileName.isAcceptableOrUnknown(data['file_name']!, _fileNameMeta),
      );
    }
    if (data.containsKey('pair_id')) {
      context.handle(
        _pairIdMeta,
        pairId.isAcceptableOrUnknown(data['pair_id']!, _pairIdMeta),
      );
    }
    if (data.containsKey('pair_role')) {
      context.handle(
        _pairRoleMeta,
        pairRole.isAcceptableOrUnknown(data['pair_role']!, _pairRoleMeta),
      );
    }
    if (data.containsKey('lat')) {
      context.handle(
        _latMeta,
        lat.isAcceptableOrUnknown(data['lat']!, _latMeta),
      );
    }
    if (data.containsKey('lon')) {
      context.handle(
        _lonMeta,
        lon.isAcceptableOrUnknown(data['lon']!, _lonMeta),
      );
    }
    if (data.containsKey('capture_source')) {
      context.handle(
        _captureSourceMeta,
        captureSource.isAcceptableOrUnknown(
          data['capture_source']!,
          _captureSourceMeta,
        ),
      );
    }
    if (data.containsKey('quarter_turns')) {
      context.handle(
        _quarterTurnsMeta,
        quarterTurns.isAcceptableOrUnknown(
          data['quarter_turns']!,
          _quarterTurnsMeta,
        ),
      );
    }
    if (data.containsKey('edit_json')) {
      context.handle(
        _editJsonMeta,
        editJson.isAcceptableOrUnknown(data['edit_json']!, _editJsonMeta),
      );
    }
    if (data.containsKey('favorite')) {
      context.handle(
        _favoriteMeta,
        favorite.isAcceptableOrUnknown(data['favorite']!, _favoriteMeta),
      );
    }
    if (data.containsKey('favorite_hlc')) {
      context.handle(
        _favoriteHlcMeta,
        favoriteHlc.isAcceptableOrUnknown(
          data['favorite_hlc']!,
          _favoriteHlcMeta,
        ),
      );
    }
    if (data.containsKey('archived')) {
      context.handle(
        _archivedMeta,
        archived.isAcceptableOrUnknown(data['archived']!, _archivedMeta),
      );
    }
    if (data.containsKey('archived_hlc')) {
      context.handle(
        _archivedHlcMeta,
        archivedHlc.isAcceptableOrUnknown(
          data['archived_hlc']!,
          _archivedHlcMeta,
        ),
      );
    }
    if (data.containsKey('hidden')) {
      context.handle(
        _hiddenMeta,
        hidden.isAcceptableOrUnknown(data['hidden']!, _hiddenMeta),
      );
    }
    if (data.containsKey('hidden_hlc')) {
      context.handle(
        _hiddenHlcMeta,
        hiddenHlc.isAcceptableOrUnknown(data['hidden_hlc']!, _hiddenHlcMeta),
      );
    }
    if (data.containsKey('trashed_ms')) {
      context.handle(
        _trashedMsMeta,
        trashedMs.isAcceptableOrUnknown(data['trashed_ms']!, _trashedMsMeta),
      );
    }
    if (data.containsKey('trash_hlc')) {
      context.handle(
        _trashHlcMeta,
        trashHlc.isAcceptableOrUnknown(data['trash_hlc']!, _trashHlcMeta),
      );
    }
    if (data.containsKey('deleted_hlc')) {
      context.handle(
        _deletedHlcMeta,
        deletedHlc.isAcceptableOrUnknown(data['deleted_hlc']!, _deletedHlcMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FileRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FileRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdHlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_hlc'],
      )!,
      metaSealed: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}meta_sealed'],
      )!,
      metaJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}meta_json'],
      ),
      metaHlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}meta_hlc'],
      )!,
      primaryCollectionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}primary_collection_id'],
      ),
      originalBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}original_bytes'],
      )!,
      thumbSBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}thumb_s_bytes'],
      )!,
      thumbLBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}thumb_l_bytes'],
      )!,
      fileEncVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}file_enc_version'],
      )!,
      blobEncVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}blob_enc_version'],
      )!,
      captureMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}capture_ms'],
      ),
      tzOffsetMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tz_offset_min'],
      ),
      contentHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_hash'],
      ),
      mime: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mime'],
      ),
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      ),
      width: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}width'],
      ),
      height: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}height'],
      ),
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      ),
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      ),
      fileName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_name'],
      ),
      pairId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pair_id'],
      ),
      pairRole: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pair_role'],
      ),
      lat: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lat'],
      ),
      lon: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lon'],
      ),
      captureSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}capture_source'],
      ),
      quarterTurns: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}quarter_turns'],
      )!,
      editJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}edit_json'],
      ),
      favorite: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}favorite'],
      )!,
      favoriteHlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}favorite_hlc'],
      )!,
      archived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}archived'],
      )!,
      archivedHlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}archived_hlc'],
      )!,
      hidden: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}hidden'],
      )!,
      hiddenHlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hidden_hlc'],
      )!,
      trashedMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}trashed_ms'],
      ),
      trashHlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}trash_hlc'],
      )!,
      deletedHlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}deleted_hlc'],
      ),
    );
  }

  @override
  $FilesTable createAlias(String alias) {
    return $FilesTable(attachedDatabase, alias);
  }
}

class FileRow extends DataClass implements Insertable<FileRow> {
  final String id;

  /// Empty until the `fileAdded` op has been applied; other ops for the same
  /// file may arrive first and create a skeleton row.
  final String createdHlc;
  final String metaSealed;
  final String? metaJson;
  final String metaHlc;
  final String? primaryCollectionId;
  final int originalBytes;
  final int thumbSBytes;
  final int thumbLBytes;
  final int fileEncVersion;
  final int blobEncVersion;
  final int? captureMs;
  final int? tzOffsetMin;
  final String? contentHash;
  final String? mime;
  final String? kind;
  final int? width;
  final int? height;
  final int? durationMs;
  final int? sizeBytes;
  final String? fileName;

  /// Joins the files of one capture; `ext.livePairId` in the metadata.
  final String? pairId;

  /// What this file is to the others of its pair; `ext.pairRole` in the
  /// metadata. Set means it never shows as an item of its own.
  final String? pairRole;

  /// Capture position in degrees, both or neither, null unless
  /// [isMappableCoordinate] accepts it. Rebuilt from the metadata like every
  /// column above, so snapshots do not carry them.
  final double? lat;
  final double? lon;

  /// `captureSource` of the metadata, so a review of guessed dates does not
  /// parse every document. Rebuilt from the metadata like the columns above.
  final String? captureSource;

  /// Clockwise quarter turns, 0 to 3, the display adds to the file:
  /// `quarterTurns` in the metadata. Rebuilt from the metadata like the columns
  /// above. Nearly every row holds 0, so `quarter_turns > 0` stays on its index.
  final int quarterTurns;

  /// `edit` of the metadata as JSON text when it is an object, else null: crop,
  /// straighten and brightness for painting. Rebuilt from the metadata like the
  /// columns above. Nearly every row holds null, and `files_edited` lists the
  /// rest.
  final String? editJson;
  final bool favorite;
  final String favoriteHlc;
  final bool archived;
  final String archivedHlc;
  final bool hidden;
  final String hiddenHlc;
  final int? trashedMs;
  final String trashHlc;
  final String? deletedHlc;
  const FileRow({
    required this.id,
    required this.createdHlc,
    required this.metaSealed,
    this.metaJson,
    required this.metaHlc,
    this.primaryCollectionId,
    required this.originalBytes,
    required this.thumbSBytes,
    required this.thumbLBytes,
    required this.fileEncVersion,
    required this.blobEncVersion,
    this.captureMs,
    this.tzOffsetMin,
    this.contentHash,
    this.mime,
    this.kind,
    this.width,
    this.height,
    this.durationMs,
    this.sizeBytes,
    this.fileName,
    this.pairId,
    this.pairRole,
    this.lat,
    this.lon,
    this.captureSource,
    required this.quarterTurns,
    this.editJson,
    required this.favorite,
    required this.favoriteHlc,
    required this.archived,
    required this.archivedHlc,
    required this.hidden,
    required this.hiddenHlc,
    this.trashedMs,
    required this.trashHlc,
    this.deletedHlc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['created_hlc'] = Variable<String>(createdHlc);
    map['meta_sealed'] = Variable<String>(metaSealed);
    if (!nullToAbsent || metaJson != null) {
      map['meta_json'] = Variable<String>(metaJson);
    }
    map['meta_hlc'] = Variable<String>(metaHlc);
    if (!nullToAbsent || primaryCollectionId != null) {
      map['primary_collection_id'] = Variable<String>(primaryCollectionId);
    }
    map['original_bytes'] = Variable<int>(originalBytes);
    map['thumb_s_bytes'] = Variable<int>(thumbSBytes);
    map['thumb_l_bytes'] = Variable<int>(thumbLBytes);
    map['file_enc_version'] = Variable<int>(fileEncVersion);
    map['blob_enc_version'] = Variable<int>(blobEncVersion);
    if (!nullToAbsent || captureMs != null) {
      map['capture_ms'] = Variable<int>(captureMs);
    }
    if (!nullToAbsent || tzOffsetMin != null) {
      map['tz_offset_min'] = Variable<int>(tzOffsetMin);
    }
    if (!nullToAbsent || contentHash != null) {
      map['content_hash'] = Variable<String>(contentHash);
    }
    if (!nullToAbsent || mime != null) {
      map['mime'] = Variable<String>(mime);
    }
    if (!nullToAbsent || kind != null) {
      map['kind'] = Variable<String>(kind);
    }
    if (!nullToAbsent || width != null) {
      map['width'] = Variable<int>(width);
    }
    if (!nullToAbsent || height != null) {
      map['height'] = Variable<int>(height);
    }
    if (!nullToAbsent || durationMs != null) {
      map['duration_ms'] = Variable<int>(durationMs);
    }
    if (!nullToAbsent || sizeBytes != null) {
      map['size_bytes'] = Variable<int>(sizeBytes);
    }
    if (!nullToAbsent || fileName != null) {
      map['file_name'] = Variable<String>(fileName);
    }
    if (!nullToAbsent || pairId != null) {
      map['pair_id'] = Variable<String>(pairId);
    }
    if (!nullToAbsent || pairRole != null) {
      map['pair_role'] = Variable<String>(pairRole);
    }
    if (!nullToAbsent || lat != null) {
      map['lat'] = Variable<double>(lat);
    }
    if (!nullToAbsent || lon != null) {
      map['lon'] = Variable<double>(lon);
    }
    if (!nullToAbsent || captureSource != null) {
      map['capture_source'] = Variable<String>(captureSource);
    }
    map['quarter_turns'] = Variable<int>(quarterTurns);
    if (!nullToAbsent || editJson != null) {
      map['edit_json'] = Variable<String>(editJson);
    }
    map['favorite'] = Variable<bool>(favorite);
    map['favorite_hlc'] = Variable<String>(favoriteHlc);
    map['archived'] = Variable<bool>(archived);
    map['archived_hlc'] = Variable<String>(archivedHlc);
    map['hidden'] = Variable<bool>(hidden);
    map['hidden_hlc'] = Variable<String>(hiddenHlc);
    if (!nullToAbsent || trashedMs != null) {
      map['trashed_ms'] = Variable<int>(trashedMs);
    }
    map['trash_hlc'] = Variable<String>(trashHlc);
    if (!nullToAbsent || deletedHlc != null) {
      map['deleted_hlc'] = Variable<String>(deletedHlc);
    }
    return map;
  }

  FilesCompanion toCompanion(bool nullToAbsent) {
    return FilesCompanion(
      id: Value(id),
      createdHlc: Value(createdHlc),
      metaSealed: Value(metaSealed),
      metaJson: metaJson == null && nullToAbsent
          ? const Value.absent()
          : Value(metaJson),
      metaHlc: Value(metaHlc),
      primaryCollectionId: primaryCollectionId == null && nullToAbsent
          ? const Value.absent()
          : Value(primaryCollectionId),
      originalBytes: Value(originalBytes),
      thumbSBytes: Value(thumbSBytes),
      thumbLBytes: Value(thumbLBytes),
      fileEncVersion: Value(fileEncVersion),
      blobEncVersion: Value(blobEncVersion),
      captureMs: captureMs == null && nullToAbsent
          ? const Value.absent()
          : Value(captureMs),
      tzOffsetMin: tzOffsetMin == null && nullToAbsent
          ? const Value.absent()
          : Value(tzOffsetMin),
      contentHash: contentHash == null && nullToAbsent
          ? const Value.absent()
          : Value(contentHash),
      mime: mime == null && nullToAbsent ? const Value.absent() : Value(mime),
      kind: kind == null && nullToAbsent ? const Value.absent() : Value(kind),
      width: width == null && nullToAbsent
          ? const Value.absent()
          : Value(width),
      height: height == null && nullToAbsent
          ? const Value.absent()
          : Value(height),
      durationMs: durationMs == null && nullToAbsent
          ? const Value.absent()
          : Value(durationMs),
      sizeBytes: sizeBytes == null && nullToAbsent
          ? const Value.absent()
          : Value(sizeBytes),
      fileName: fileName == null && nullToAbsent
          ? const Value.absent()
          : Value(fileName),
      pairId: pairId == null && nullToAbsent
          ? const Value.absent()
          : Value(pairId),
      pairRole: pairRole == null && nullToAbsent
          ? const Value.absent()
          : Value(pairRole),
      lat: lat == null && nullToAbsent ? const Value.absent() : Value(lat),
      lon: lon == null && nullToAbsent ? const Value.absent() : Value(lon),
      captureSource: captureSource == null && nullToAbsent
          ? const Value.absent()
          : Value(captureSource),
      quarterTurns: Value(quarterTurns),
      editJson: editJson == null && nullToAbsent
          ? const Value.absent()
          : Value(editJson),
      favorite: Value(favorite),
      favoriteHlc: Value(favoriteHlc),
      archived: Value(archived),
      archivedHlc: Value(archivedHlc),
      hidden: Value(hidden),
      hiddenHlc: Value(hiddenHlc),
      trashedMs: trashedMs == null && nullToAbsent
          ? const Value.absent()
          : Value(trashedMs),
      trashHlc: Value(trashHlc),
      deletedHlc: deletedHlc == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedHlc),
    );
  }

  factory FileRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FileRow(
      id: serializer.fromJson<String>(json['id']),
      createdHlc: serializer.fromJson<String>(json['createdHlc']),
      metaSealed: serializer.fromJson<String>(json['metaSealed']),
      metaJson: serializer.fromJson<String?>(json['metaJson']),
      metaHlc: serializer.fromJson<String>(json['metaHlc']),
      primaryCollectionId: serializer.fromJson<String?>(
        json['primaryCollectionId'],
      ),
      originalBytes: serializer.fromJson<int>(json['originalBytes']),
      thumbSBytes: serializer.fromJson<int>(json['thumbSBytes']),
      thumbLBytes: serializer.fromJson<int>(json['thumbLBytes']),
      fileEncVersion: serializer.fromJson<int>(json['fileEncVersion']),
      blobEncVersion: serializer.fromJson<int>(json['blobEncVersion']),
      captureMs: serializer.fromJson<int?>(json['captureMs']),
      tzOffsetMin: serializer.fromJson<int?>(json['tzOffsetMin']),
      contentHash: serializer.fromJson<String?>(json['contentHash']),
      mime: serializer.fromJson<String?>(json['mime']),
      kind: serializer.fromJson<String?>(json['kind']),
      width: serializer.fromJson<int?>(json['width']),
      height: serializer.fromJson<int?>(json['height']),
      durationMs: serializer.fromJson<int?>(json['durationMs']),
      sizeBytes: serializer.fromJson<int?>(json['sizeBytes']),
      fileName: serializer.fromJson<String?>(json['fileName']),
      pairId: serializer.fromJson<String?>(json['pairId']),
      pairRole: serializer.fromJson<String?>(json['pairRole']),
      lat: serializer.fromJson<double?>(json['lat']),
      lon: serializer.fromJson<double?>(json['lon']),
      captureSource: serializer.fromJson<String?>(json['captureSource']),
      quarterTurns: serializer.fromJson<int>(json['quarterTurns']),
      editJson: serializer.fromJson<String?>(json['editJson']),
      favorite: serializer.fromJson<bool>(json['favorite']),
      favoriteHlc: serializer.fromJson<String>(json['favoriteHlc']),
      archived: serializer.fromJson<bool>(json['archived']),
      archivedHlc: serializer.fromJson<String>(json['archivedHlc']),
      hidden: serializer.fromJson<bool>(json['hidden']),
      hiddenHlc: serializer.fromJson<String>(json['hiddenHlc']),
      trashedMs: serializer.fromJson<int?>(json['trashedMs']),
      trashHlc: serializer.fromJson<String>(json['trashHlc']),
      deletedHlc: serializer.fromJson<String?>(json['deletedHlc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'createdHlc': serializer.toJson<String>(createdHlc),
      'metaSealed': serializer.toJson<String>(metaSealed),
      'metaJson': serializer.toJson<String?>(metaJson),
      'metaHlc': serializer.toJson<String>(metaHlc),
      'primaryCollectionId': serializer.toJson<String?>(primaryCollectionId),
      'originalBytes': serializer.toJson<int>(originalBytes),
      'thumbSBytes': serializer.toJson<int>(thumbSBytes),
      'thumbLBytes': serializer.toJson<int>(thumbLBytes),
      'fileEncVersion': serializer.toJson<int>(fileEncVersion),
      'blobEncVersion': serializer.toJson<int>(blobEncVersion),
      'captureMs': serializer.toJson<int?>(captureMs),
      'tzOffsetMin': serializer.toJson<int?>(tzOffsetMin),
      'contentHash': serializer.toJson<String?>(contentHash),
      'mime': serializer.toJson<String?>(mime),
      'kind': serializer.toJson<String?>(kind),
      'width': serializer.toJson<int?>(width),
      'height': serializer.toJson<int?>(height),
      'durationMs': serializer.toJson<int?>(durationMs),
      'sizeBytes': serializer.toJson<int?>(sizeBytes),
      'fileName': serializer.toJson<String?>(fileName),
      'pairId': serializer.toJson<String?>(pairId),
      'pairRole': serializer.toJson<String?>(pairRole),
      'lat': serializer.toJson<double?>(lat),
      'lon': serializer.toJson<double?>(lon),
      'captureSource': serializer.toJson<String?>(captureSource),
      'quarterTurns': serializer.toJson<int>(quarterTurns),
      'editJson': serializer.toJson<String?>(editJson),
      'favorite': serializer.toJson<bool>(favorite),
      'favoriteHlc': serializer.toJson<String>(favoriteHlc),
      'archived': serializer.toJson<bool>(archived),
      'archivedHlc': serializer.toJson<String>(archivedHlc),
      'hidden': serializer.toJson<bool>(hidden),
      'hiddenHlc': serializer.toJson<String>(hiddenHlc),
      'trashedMs': serializer.toJson<int?>(trashedMs),
      'trashHlc': serializer.toJson<String>(trashHlc),
      'deletedHlc': serializer.toJson<String?>(deletedHlc),
    };
  }

  FileRow copyWith({
    String? id,
    String? createdHlc,
    String? metaSealed,
    Value<String?> metaJson = const Value.absent(),
    String? metaHlc,
    Value<String?> primaryCollectionId = const Value.absent(),
    int? originalBytes,
    int? thumbSBytes,
    int? thumbLBytes,
    int? fileEncVersion,
    int? blobEncVersion,
    Value<int?> captureMs = const Value.absent(),
    Value<int?> tzOffsetMin = const Value.absent(),
    Value<String?> contentHash = const Value.absent(),
    Value<String?> mime = const Value.absent(),
    Value<String?> kind = const Value.absent(),
    Value<int?> width = const Value.absent(),
    Value<int?> height = const Value.absent(),
    Value<int?> durationMs = const Value.absent(),
    Value<int?> sizeBytes = const Value.absent(),
    Value<String?> fileName = const Value.absent(),
    Value<String?> pairId = const Value.absent(),
    Value<String?> pairRole = const Value.absent(),
    Value<double?> lat = const Value.absent(),
    Value<double?> lon = const Value.absent(),
    Value<String?> captureSource = const Value.absent(),
    int? quarterTurns,
    Value<String?> editJson = const Value.absent(),
    bool? favorite,
    String? favoriteHlc,
    bool? archived,
    String? archivedHlc,
    bool? hidden,
    String? hiddenHlc,
    Value<int?> trashedMs = const Value.absent(),
    String? trashHlc,
    Value<String?> deletedHlc = const Value.absent(),
  }) => FileRow(
    id: id ?? this.id,
    createdHlc: createdHlc ?? this.createdHlc,
    metaSealed: metaSealed ?? this.metaSealed,
    metaJson: metaJson.present ? metaJson.value : this.metaJson,
    metaHlc: metaHlc ?? this.metaHlc,
    primaryCollectionId: primaryCollectionId.present
        ? primaryCollectionId.value
        : this.primaryCollectionId,
    originalBytes: originalBytes ?? this.originalBytes,
    thumbSBytes: thumbSBytes ?? this.thumbSBytes,
    thumbLBytes: thumbLBytes ?? this.thumbLBytes,
    fileEncVersion: fileEncVersion ?? this.fileEncVersion,
    blobEncVersion: blobEncVersion ?? this.blobEncVersion,
    captureMs: captureMs.present ? captureMs.value : this.captureMs,
    tzOffsetMin: tzOffsetMin.present ? tzOffsetMin.value : this.tzOffsetMin,
    contentHash: contentHash.present ? contentHash.value : this.contentHash,
    mime: mime.present ? mime.value : this.mime,
    kind: kind.present ? kind.value : this.kind,
    width: width.present ? width.value : this.width,
    height: height.present ? height.value : this.height,
    durationMs: durationMs.present ? durationMs.value : this.durationMs,
    sizeBytes: sizeBytes.present ? sizeBytes.value : this.sizeBytes,
    fileName: fileName.present ? fileName.value : this.fileName,
    pairId: pairId.present ? pairId.value : this.pairId,
    pairRole: pairRole.present ? pairRole.value : this.pairRole,
    lat: lat.present ? lat.value : this.lat,
    lon: lon.present ? lon.value : this.lon,
    captureSource: captureSource.present
        ? captureSource.value
        : this.captureSource,
    quarterTurns: quarterTurns ?? this.quarterTurns,
    editJson: editJson.present ? editJson.value : this.editJson,
    favorite: favorite ?? this.favorite,
    favoriteHlc: favoriteHlc ?? this.favoriteHlc,
    archived: archived ?? this.archived,
    archivedHlc: archivedHlc ?? this.archivedHlc,
    hidden: hidden ?? this.hidden,
    hiddenHlc: hiddenHlc ?? this.hiddenHlc,
    trashedMs: trashedMs.present ? trashedMs.value : this.trashedMs,
    trashHlc: trashHlc ?? this.trashHlc,
    deletedHlc: deletedHlc.present ? deletedHlc.value : this.deletedHlc,
  );
  FileRow copyWithCompanion(FilesCompanion data) {
    return FileRow(
      id: data.id.present ? data.id.value : this.id,
      createdHlc: data.createdHlc.present
          ? data.createdHlc.value
          : this.createdHlc,
      metaSealed: data.metaSealed.present
          ? data.metaSealed.value
          : this.metaSealed,
      metaJson: data.metaJson.present ? data.metaJson.value : this.metaJson,
      metaHlc: data.metaHlc.present ? data.metaHlc.value : this.metaHlc,
      primaryCollectionId: data.primaryCollectionId.present
          ? data.primaryCollectionId.value
          : this.primaryCollectionId,
      originalBytes: data.originalBytes.present
          ? data.originalBytes.value
          : this.originalBytes,
      thumbSBytes: data.thumbSBytes.present
          ? data.thumbSBytes.value
          : this.thumbSBytes,
      thumbLBytes: data.thumbLBytes.present
          ? data.thumbLBytes.value
          : this.thumbLBytes,
      fileEncVersion: data.fileEncVersion.present
          ? data.fileEncVersion.value
          : this.fileEncVersion,
      blobEncVersion: data.blobEncVersion.present
          ? data.blobEncVersion.value
          : this.blobEncVersion,
      captureMs: data.captureMs.present ? data.captureMs.value : this.captureMs,
      tzOffsetMin: data.tzOffsetMin.present
          ? data.tzOffsetMin.value
          : this.tzOffsetMin,
      contentHash: data.contentHash.present
          ? data.contentHash.value
          : this.contentHash,
      mime: data.mime.present ? data.mime.value : this.mime,
      kind: data.kind.present ? data.kind.value : this.kind,
      width: data.width.present ? data.width.value : this.width,
      height: data.height.present ? data.height.value : this.height,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      fileName: data.fileName.present ? data.fileName.value : this.fileName,
      pairId: data.pairId.present ? data.pairId.value : this.pairId,
      pairRole: data.pairRole.present ? data.pairRole.value : this.pairRole,
      lat: data.lat.present ? data.lat.value : this.lat,
      lon: data.lon.present ? data.lon.value : this.lon,
      captureSource: data.captureSource.present
          ? data.captureSource.value
          : this.captureSource,
      quarterTurns: data.quarterTurns.present
          ? data.quarterTurns.value
          : this.quarterTurns,
      editJson: data.editJson.present ? data.editJson.value : this.editJson,
      favorite: data.favorite.present ? data.favorite.value : this.favorite,
      favoriteHlc: data.favoriteHlc.present
          ? data.favoriteHlc.value
          : this.favoriteHlc,
      archived: data.archived.present ? data.archived.value : this.archived,
      archivedHlc: data.archivedHlc.present
          ? data.archivedHlc.value
          : this.archivedHlc,
      hidden: data.hidden.present ? data.hidden.value : this.hidden,
      hiddenHlc: data.hiddenHlc.present ? data.hiddenHlc.value : this.hiddenHlc,
      trashedMs: data.trashedMs.present ? data.trashedMs.value : this.trashedMs,
      trashHlc: data.trashHlc.present ? data.trashHlc.value : this.trashHlc,
      deletedHlc: data.deletedHlc.present
          ? data.deletedHlc.value
          : this.deletedHlc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FileRow(')
          ..write('id: $id, ')
          ..write('createdHlc: $createdHlc, ')
          ..write('metaSealed: $metaSealed, ')
          ..write('metaJson: $metaJson, ')
          ..write('metaHlc: $metaHlc, ')
          ..write('primaryCollectionId: $primaryCollectionId, ')
          ..write('originalBytes: $originalBytes, ')
          ..write('thumbSBytes: $thumbSBytes, ')
          ..write('thumbLBytes: $thumbLBytes, ')
          ..write('fileEncVersion: $fileEncVersion, ')
          ..write('blobEncVersion: $blobEncVersion, ')
          ..write('captureMs: $captureMs, ')
          ..write('tzOffsetMin: $tzOffsetMin, ')
          ..write('contentHash: $contentHash, ')
          ..write('mime: $mime, ')
          ..write('kind: $kind, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('durationMs: $durationMs, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('fileName: $fileName, ')
          ..write('pairId: $pairId, ')
          ..write('pairRole: $pairRole, ')
          ..write('lat: $lat, ')
          ..write('lon: $lon, ')
          ..write('captureSource: $captureSource, ')
          ..write('quarterTurns: $quarterTurns, ')
          ..write('editJson: $editJson, ')
          ..write('favorite: $favorite, ')
          ..write('favoriteHlc: $favoriteHlc, ')
          ..write('archived: $archived, ')
          ..write('archivedHlc: $archivedHlc, ')
          ..write('hidden: $hidden, ')
          ..write('hiddenHlc: $hiddenHlc, ')
          ..write('trashedMs: $trashedMs, ')
          ..write('trashHlc: $trashHlc, ')
          ..write('deletedHlc: $deletedHlc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    createdHlc,
    metaSealed,
    metaJson,
    metaHlc,
    primaryCollectionId,
    originalBytes,
    thumbSBytes,
    thumbLBytes,
    fileEncVersion,
    blobEncVersion,
    captureMs,
    tzOffsetMin,
    contentHash,
    mime,
    kind,
    width,
    height,
    durationMs,
    sizeBytes,
    fileName,
    pairId,
    pairRole,
    lat,
    lon,
    captureSource,
    quarterTurns,
    editJson,
    favorite,
    favoriteHlc,
    archived,
    archivedHlc,
    hidden,
    hiddenHlc,
    trashedMs,
    trashHlc,
    deletedHlc,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FileRow &&
          other.id == this.id &&
          other.createdHlc == this.createdHlc &&
          other.metaSealed == this.metaSealed &&
          other.metaJson == this.metaJson &&
          other.metaHlc == this.metaHlc &&
          other.primaryCollectionId == this.primaryCollectionId &&
          other.originalBytes == this.originalBytes &&
          other.thumbSBytes == this.thumbSBytes &&
          other.thumbLBytes == this.thumbLBytes &&
          other.fileEncVersion == this.fileEncVersion &&
          other.blobEncVersion == this.blobEncVersion &&
          other.captureMs == this.captureMs &&
          other.tzOffsetMin == this.tzOffsetMin &&
          other.contentHash == this.contentHash &&
          other.mime == this.mime &&
          other.kind == this.kind &&
          other.width == this.width &&
          other.height == this.height &&
          other.durationMs == this.durationMs &&
          other.sizeBytes == this.sizeBytes &&
          other.fileName == this.fileName &&
          other.pairId == this.pairId &&
          other.pairRole == this.pairRole &&
          other.lat == this.lat &&
          other.lon == this.lon &&
          other.captureSource == this.captureSource &&
          other.quarterTurns == this.quarterTurns &&
          other.editJson == this.editJson &&
          other.favorite == this.favorite &&
          other.favoriteHlc == this.favoriteHlc &&
          other.archived == this.archived &&
          other.archivedHlc == this.archivedHlc &&
          other.hidden == this.hidden &&
          other.hiddenHlc == this.hiddenHlc &&
          other.trashedMs == this.trashedMs &&
          other.trashHlc == this.trashHlc &&
          other.deletedHlc == this.deletedHlc);
}

class FilesCompanion extends UpdateCompanion<FileRow> {
  final Value<String> id;
  final Value<String> createdHlc;
  final Value<String> metaSealed;
  final Value<String?> metaJson;
  final Value<String> metaHlc;
  final Value<String?> primaryCollectionId;
  final Value<int> originalBytes;
  final Value<int> thumbSBytes;
  final Value<int> thumbLBytes;
  final Value<int> fileEncVersion;
  final Value<int> blobEncVersion;
  final Value<int?> captureMs;
  final Value<int?> tzOffsetMin;
  final Value<String?> contentHash;
  final Value<String?> mime;
  final Value<String?> kind;
  final Value<int?> width;
  final Value<int?> height;
  final Value<int?> durationMs;
  final Value<int?> sizeBytes;
  final Value<String?> fileName;
  final Value<String?> pairId;
  final Value<String?> pairRole;
  final Value<double?> lat;
  final Value<double?> lon;
  final Value<String?> captureSource;
  final Value<int> quarterTurns;
  final Value<String?> editJson;
  final Value<bool> favorite;
  final Value<String> favoriteHlc;
  final Value<bool> archived;
  final Value<String> archivedHlc;
  final Value<bool> hidden;
  final Value<String> hiddenHlc;
  final Value<int?> trashedMs;
  final Value<String> trashHlc;
  final Value<String?> deletedHlc;
  final Value<int> rowid;
  const FilesCompanion({
    this.id = const Value.absent(),
    this.createdHlc = const Value.absent(),
    this.metaSealed = const Value.absent(),
    this.metaJson = const Value.absent(),
    this.metaHlc = const Value.absent(),
    this.primaryCollectionId = const Value.absent(),
    this.originalBytes = const Value.absent(),
    this.thumbSBytes = const Value.absent(),
    this.thumbLBytes = const Value.absent(),
    this.fileEncVersion = const Value.absent(),
    this.blobEncVersion = const Value.absent(),
    this.captureMs = const Value.absent(),
    this.tzOffsetMin = const Value.absent(),
    this.contentHash = const Value.absent(),
    this.mime = const Value.absent(),
    this.kind = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.fileName = const Value.absent(),
    this.pairId = const Value.absent(),
    this.pairRole = const Value.absent(),
    this.lat = const Value.absent(),
    this.lon = const Value.absent(),
    this.captureSource = const Value.absent(),
    this.quarterTurns = const Value.absent(),
    this.editJson = const Value.absent(),
    this.favorite = const Value.absent(),
    this.favoriteHlc = const Value.absent(),
    this.archived = const Value.absent(),
    this.archivedHlc = const Value.absent(),
    this.hidden = const Value.absent(),
    this.hiddenHlc = const Value.absent(),
    this.trashedMs = const Value.absent(),
    this.trashHlc = const Value.absent(),
    this.deletedHlc = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FilesCompanion.insert({
    required String id,
    this.createdHlc = const Value.absent(),
    this.metaSealed = const Value.absent(),
    this.metaJson = const Value.absent(),
    this.metaHlc = const Value.absent(),
    this.primaryCollectionId = const Value.absent(),
    this.originalBytes = const Value.absent(),
    this.thumbSBytes = const Value.absent(),
    this.thumbLBytes = const Value.absent(),
    this.fileEncVersion = const Value.absent(),
    this.blobEncVersion = const Value.absent(),
    this.captureMs = const Value.absent(),
    this.tzOffsetMin = const Value.absent(),
    this.contentHash = const Value.absent(),
    this.mime = const Value.absent(),
    this.kind = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.fileName = const Value.absent(),
    this.pairId = const Value.absent(),
    this.pairRole = const Value.absent(),
    this.lat = const Value.absent(),
    this.lon = const Value.absent(),
    this.captureSource = const Value.absent(),
    this.quarterTurns = const Value.absent(),
    this.editJson = const Value.absent(),
    this.favorite = const Value.absent(),
    this.favoriteHlc = const Value.absent(),
    this.archived = const Value.absent(),
    this.archivedHlc = const Value.absent(),
    this.hidden = const Value.absent(),
    this.hiddenHlc = const Value.absent(),
    this.trashedMs = const Value.absent(),
    this.trashHlc = const Value.absent(),
    this.deletedHlc = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<FileRow> custom({
    Expression<String>? id,
    Expression<String>? createdHlc,
    Expression<String>? metaSealed,
    Expression<String>? metaJson,
    Expression<String>? metaHlc,
    Expression<String>? primaryCollectionId,
    Expression<int>? originalBytes,
    Expression<int>? thumbSBytes,
    Expression<int>? thumbLBytes,
    Expression<int>? fileEncVersion,
    Expression<int>? blobEncVersion,
    Expression<int>? captureMs,
    Expression<int>? tzOffsetMin,
    Expression<String>? contentHash,
    Expression<String>? mime,
    Expression<String>? kind,
    Expression<int>? width,
    Expression<int>? height,
    Expression<int>? durationMs,
    Expression<int>? sizeBytes,
    Expression<String>? fileName,
    Expression<String>? pairId,
    Expression<String>? pairRole,
    Expression<double>? lat,
    Expression<double>? lon,
    Expression<String>? captureSource,
    Expression<int>? quarterTurns,
    Expression<String>? editJson,
    Expression<bool>? favorite,
    Expression<String>? favoriteHlc,
    Expression<bool>? archived,
    Expression<String>? archivedHlc,
    Expression<bool>? hidden,
    Expression<String>? hiddenHlc,
    Expression<int>? trashedMs,
    Expression<String>? trashHlc,
    Expression<String>? deletedHlc,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (createdHlc != null) 'created_hlc': createdHlc,
      if (metaSealed != null) 'meta_sealed': metaSealed,
      if (metaJson != null) 'meta_json': metaJson,
      if (metaHlc != null) 'meta_hlc': metaHlc,
      if (primaryCollectionId != null)
        'primary_collection_id': primaryCollectionId,
      if (originalBytes != null) 'original_bytes': originalBytes,
      if (thumbSBytes != null) 'thumb_s_bytes': thumbSBytes,
      if (thumbLBytes != null) 'thumb_l_bytes': thumbLBytes,
      if (fileEncVersion != null) 'file_enc_version': fileEncVersion,
      if (blobEncVersion != null) 'blob_enc_version': blobEncVersion,
      if (captureMs != null) 'capture_ms': captureMs,
      if (tzOffsetMin != null) 'tz_offset_min': tzOffsetMin,
      if (contentHash != null) 'content_hash': contentHash,
      if (mime != null) 'mime': mime,
      if (kind != null) 'kind': kind,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (durationMs != null) 'duration_ms': durationMs,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (fileName != null) 'file_name': fileName,
      if (pairId != null) 'pair_id': pairId,
      if (pairRole != null) 'pair_role': pairRole,
      if (lat != null) 'lat': lat,
      if (lon != null) 'lon': lon,
      if (captureSource != null) 'capture_source': captureSource,
      if (quarterTurns != null) 'quarter_turns': quarterTurns,
      if (editJson != null) 'edit_json': editJson,
      if (favorite != null) 'favorite': favorite,
      if (favoriteHlc != null) 'favorite_hlc': favoriteHlc,
      if (archived != null) 'archived': archived,
      if (archivedHlc != null) 'archived_hlc': archivedHlc,
      if (hidden != null) 'hidden': hidden,
      if (hiddenHlc != null) 'hidden_hlc': hiddenHlc,
      if (trashedMs != null) 'trashed_ms': trashedMs,
      if (trashHlc != null) 'trash_hlc': trashHlc,
      if (deletedHlc != null) 'deleted_hlc': deletedHlc,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FilesCompanion copyWith({
    Value<String>? id,
    Value<String>? createdHlc,
    Value<String>? metaSealed,
    Value<String?>? metaJson,
    Value<String>? metaHlc,
    Value<String?>? primaryCollectionId,
    Value<int>? originalBytes,
    Value<int>? thumbSBytes,
    Value<int>? thumbLBytes,
    Value<int>? fileEncVersion,
    Value<int>? blobEncVersion,
    Value<int?>? captureMs,
    Value<int?>? tzOffsetMin,
    Value<String?>? contentHash,
    Value<String?>? mime,
    Value<String?>? kind,
    Value<int?>? width,
    Value<int?>? height,
    Value<int?>? durationMs,
    Value<int?>? sizeBytes,
    Value<String?>? fileName,
    Value<String?>? pairId,
    Value<String?>? pairRole,
    Value<double?>? lat,
    Value<double?>? lon,
    Value<String?>? captureSource,
    Value<int>? quarterTurns,
    Value<String?>? editJson,
    Value<bool>? favorite,
    Value<String>? favoriteHlc,
    Value<bool>? archived,
    Value<String>? archivedHlc,
    Value<bool>? hidden,
    Value<String>? hiddenHlc,
    Value<int?>? trashedMs,
    Value<String>? trashHlc,
    Value<String?>? deletedHlc,
    Value<int>? rowid,
  }) {
    return FilesCompanion(
      id: id ?? this.id,
      createdHlc: createdHlc ?? this.createdHlc,
      metaSealed: metaSealed ?? this.metaSealed,
      metaJson: metaJson ?? this.metaJson,
      metaHlc: metaHlc ?? this.metaHlc,
      primaryCollectionId: primaryCollectionId ?? this.primaryCollectionId,
      originalBytes: originalBytes ?? this.originalBytes,
      thumbSBytes: thumbSBytes ?? this.thumbSBytes,
      thumbLBytes: thumbLBytes ?? this.thumbLBytes,
      fileEncVersion: fileEncVersion ?? this.fileEncVersion,
      blobEncVersion: blobEncVersion ?? this.blobEncVersion,
      captureMs: captureMs ?? this.captureMs,
      tzOffsetMin: tzOffsetMin ?? this.tzOffsetMin,
      contentHash: contentHash ?? this.contentHash,
      mime: mime ?? this.mime,
      kind: kind ?? this.kind,
      width: width ?? this.width,
      height: height ?? this.height,
      durationMs: durationMs ?? this.durationMs,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      fileName: fileName ?? this.fileName,
      pairId: pairId ?? this.pairId,
      pairRole: pairRole ?? this.pairRole,
      lat: lat ?? this.lat,
      lon: lon ?? this.lon,
      captureSource: captureSource ?? this.captureSource,
      quarterTurns: quarterTurns ?? this.quarterTurns,
      editJson: editJson ?? this.editJson,
      favorite: favorite ?? this.favorite,
      favoriteHlc: favoriteHlc ?? this.favoriteHlc,
      archived: archived ?? this.archived,
      archivedHlc: archivedHlc ?? this.archivedHlc,
      hidden: hidden ?? this.hidden,
      hiddenHlc: hiddenHlc ?? this.hiddenHlc,
      trashedMs: trashedMs ?? this.trashedMs,
      trashHlc: trashHlc ?? this.trashHlc,
      deletedHlc: deletedHlc ?? this.deletedHlc,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdHlc.present) {
      map['created_hlc'] = Variable<String>(createdHlc.value);
    }
    if (metaSealed.present) {
      map['meta_sealed'] = Variable<String>(metaSealed.value);
    }
    if (metaJson.present) {
      map['meta_json'] = Variable<String>(metaJson.value);
    }
    if (metaHlc.present) {
      map['meta_hlc'] = Variable<String>(metaHlc.value);
    }
    if (primaryCollectionId.present) {
      map['primary_collection_id'] = Variable<String>(
        primaryCollectionId.value,
      );
    }
    if (originalBytes.present) {
      map['original_bytes'] = Variable<int>(originalBytes.value);
    }
    if (thumbSBytes.present) {
      map['thumb_s_bytes'] = Variable<int>(thumbSBytes.value);
    }
    if (thumbLBytes.present) {
      map['thumb_l_bytes'] = Variable<int>(thumbLBytes.value);
    }
    if (fileEncVersion.present) {
      map['file_enc_version'] = Variable<int>(fileEncVersion.value);
    }
    if (blobEncVersion.present) {
      map['blob_enc_version'] = Variable<int>(blobEncVersion.value);
    }
    if (captureMs.present) {
      map['capture_ms'] = Variable<int>(captureMs.value);
    }
    if (tzOffsetMin.present) {
      map['tz_offset_min'] = Variable<int>(tzOffsetMin.value);
    }
    if (contentHash.present) {
      map['content_hash'] = Variable<String>(contentHash.value);
    }
    if (mime.present) {
      map['mime'] = Variable<String>(mime.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (width.present) {
      map['width'] = Variable<int>(width.value);
    }
    if (height.present) {
      map['height'] = Variable<int>(height.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (fileName.present) {
      map['file_name'] = Variable<String>(fileName.value);
    }
    if (pairId.present) {
      map['pair_id'] = Variable<String>(pairId.value);
    }
    if (pairRole.present) {
      map['pair_role'] = Variable<String>(pairRole.value);
    }
    if (lat.present) {
      map['lat'] = Variable<double>(lat.value);
    }
    if (lon.present) {
      map['lon'] = Variable<double>(lon.value);
    }
    if (captureSource.present) {
      map['capture_source'] = Variable<String>(captureSource.value);
    }
    if (quarterTurns.present) {
      map['quarter_turns'] = Variable<int>(quarterTurns.value);
    }
    if (editJson.present) {
      map['edit_json'] = Variable<String>(editJson.value);
    }
    if (favorite.present) {
      map['favorite'] = Variable<bool>(favorite.value);
    }
    if (favoriteHlc.present) {
      map['favorite_hlc'] = Variable<String>(favoriteHlc.value);
    }
    if (archived.present) {
      map['archived'] = Variable<bool>(archived.value);
    }
    if (archivedHlc.present) {
      map['archived_hlc'] = Variable<String>(archivedHlc.value);
    }
    if (hidden.present) {
      map['hidden'] = Variable<bool>(hidden.value);
    }
    if (hiddenHlc.present) {
      map['hidden_hlc'] = Variable<String>(hiddenHlc.value);
    }
    if (trashedMs.present) {
      map['trashed_ms'] = Variable<int>(trashedMs.value);
    }
    if (trashHlc.present) {
      map['trash_hlc'] = Variable<String>(trashHlc.value);
    }
    if (deletedHlc.present) {
      map['deleted_hlc'] = Variable<String>(deletedHlc.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FilesCompanion(')
          ..write('id: $id, ')
          ..write('createdHlc: $createdHlc, ')
          ..write('metaSealed: $metaSealed, ')
          ..write('metaJson: $metaJson, ')
          ..write('metaHlc: $metaHlc, ')
          ..write('primaryCollectionId: $primaryCollectionId, ')
          ..write('originalBytes: $originalBytes, ')
          ..write('thumbSBytes: $thumbSBytes, ')
          ..write('thumbLBytes: $thumbLBytes, ')
          ..write('fileEncVersion: $fileEncVersion, ')
          ..write('blobEncVersion: $blobEncVersion, ')
          ..write('captureMs: $captureMs, ')
          ..write('tzOffsetMin: $tzOffsetMin, ')
          ..write('contentHash: $contentHash, ')
          ..write('mime: $mime, ')
          ..write('kind: $kind, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('durationMs: $durationMs, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('fileName: $fileName, ')
          ..write('pairId: $pairId, ')
          ..write('pairRole: $pairRole, ')
          ..write('lat: $lat, ')
          ..write('lon: $lon, ')
          ..write('captureSource: $captureSource, ')
          ..write('quarterTurns: $quarterTurns, ')
          ..write('editJson: $editJson, ')
          ..write('favorite: $favorite, ')
          ..write('favoriteHlc: $favoriteHlc, ')
          ..write('archived: $archived, ')
          ..write('archivedHlc: $archivedHlc, ')
          ..write('hidden: $hidden, ')
          ..write('hiddenHlc: $hiddenHlc, ')
          ..write('trashedMs: $trashedMs, ')
          ..write('trashHlc: $trashHlc, ')
          ..write('deletedHlc: $deletedHlc, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CollectionsTable extends Collections
    with TableInfo<$CollectionsTable, CollectionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CollectionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _keyWrappedJsonMeta = const VerificationMeta(
    'keyWrappedJson',
  );
  @override
  late final GeneratedColumn<String> keyWrappedJson = GeneratedColumn<String>(
    'key_wrapped_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _nameSealedMeta = const VerificationMeta(
    'nameSealed',
  );
  @override
  late final GeneratedColumn<String> nameSealed = GeneratedColumn<String>(
    'name_sealed',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameHlcMeta = const VerificationMeta(
    'nameHlc',
  );
  @override
  late final GeneratedColumn<String> nameHlc = GeneratedColumn<String>(
    'name_hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _sourceDeviceIdMeta = const VerificationMeta(
    'sourceDeviceId',
  );
  @override
  late final GeneratedColumn<String> sourceDeviceId = GeneratedColumn<String>(
    'source_device_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdHlcMeta = const VerificationMeta(
    'createdHlc',
  );
  @override
  late final GeneratedColumn<String> createdHlc = GeneratedColumn<String>(
    'created_hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _deletedHlcMeta = const VerificationMeta(
    'deletedHlc',
  );
  @override
  late final GeneratedColumn<String> deletedHlc = GeneratedColumn<String>(
    'deleted_hlc',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _parentIdMeta = const VerificationMeta(
    'parentId',
  );
  @override
  late final GeneratedColumn<String> parentId = GeneratedColumn<String>(
    'parent_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _parentHlcMeta = const VerificationMeta(
    'parentHlc',
  );
  @override
  late final GeneratedColumn<String> parentHlc = GeneratedColumn<String>(
    'parent_hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _coverFileIdMeta = const VerificationMeta(
    'coverFileId',
  );
  @override
  late final GeneratedColumn<String> coverFileId = GeneratedColumn<String>(
    'cover_file_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _coverHlcMeta = const VerificationMeta(
    'coverHlc',
  );
  @override
  late final GeneratedColumn<String> coverHlc = GeneratedColumn<String>(
    'cover_hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kind,
    keyWrappedJson,
    nameSealed,
    name,
    nameHlc,
    sourceDeviceId,
    createdHlc,
    deletedHlc,
    parentId,
    parentHlc,
    coverFileId,
    coverHlc,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'collections';
  @override
  VerificationContext validateIntegrity(
    Insertable<CollectionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    }
    if (data.containsKey('key_wrapped_json')) {
      context.handle(
        _keyWrappedJsonMeta,
        keyWrappedJson.isAcceptableOrUnknown(
          data['key_wrapped_json']!,
          _keyWrappedJsonMeta,
        ),
      );
    }
    if (data.containsKey('name_sealed')) {
      context.handle(
        _nameSealedMeta,
        nameSealed.isAcceptableOrUnknown(data['name_sealed']!, _nameSealedMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    if (data.containsKey('name_hlc')) {
      context.handle(
        _nameHlcMeta,
        nameHlc.isAcceptableOrUnknown(data['name_hlc']!, _nameHlcMeta),
      );
    }
    if (data.containsKey('source_device_id')) {
      context.handle(
        _sourceDeviceIdMeta,
        sourceDeviceId.isAcceptableOrUnknown(
          data['source_device_id']!,
          _sourceDeviceIdMeta,
        ),
      );
    }
    if (data.containsKey('created_hlc')) {
      context.handle(
        _createdHlcMeta,
        createdHlc.isAcceptableOrUnknown(data['created_hlc']!, _createdHlcMeta),
      );
    }
    if (data.containsKey('deleted_hlc')) {
      context.handle(
        _deletedHlcMeta,
        deletedHlc.isAcceptableOrUnknown(data['deleted_hlc']!, _deletedHlcMeta),
      );
    }
    if (data.containsKey('parent_id')) {
      context.handle(
        _parentIdMeta,
        parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta),
      );
    }
    if (data.containsKey('parent_hlc')) {
      context.handle(
        _parentHlcMeta,
        parentHlc.isAcceptableOrUnknown(data['parent_hlc']!, _parentHlcMeta),
      );
    }
    if (data.containsKey('cover_file_id')) {
      context.handle(
        _coverFileIdMeta,
        coverFileId.isAcceptableOrUnknown(
          data['cover_file_id']!,
          _coverFileIdMeta,
        ),
      );
    }
    if (data.containsKey('cover_hlc')) {
      context.handle(
        _coverHlcMeta,
        coverHlc.isAcceptableOrUnknown(data['cover_hlc']!, _coverHlcMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CollectionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CollectionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      keyWrappedJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key_wrapped_json'],
      )!,
      nameSealed: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_sealed'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      ),
      nameHlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_hlc'],
      )!,
      sourceDeviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_device_id'],
      ),
      createdHlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_hlc'],
      )!,
      deletedHlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}deleted_hlc'],
      ),
      parentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_id'],
      ),
      parentHlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_hlc'],
      )!,
      coverFileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_file_id'],
      ),
      coverHlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_hlc'],
      )!,
    );
  }

  @override
  $CollectionsTable createAlias(String alias) {
    return $CollectionsTable(attachedDatabase, alias);
  }
}

class CollectionRow extends DataClass implements Insertable<CollectionRow> {
  final String id;
  final String kind;

  /// JSON of the collection key wrapped by the master key; empty until the
  /// `collectionCreated` op has been applied.
  final String keyWrappedJson;
  final String nameSealed;
  final String? name;
  final String nameHlc;
  final String? sourceDeviceId;
  final String createdHlc;
  final String? deletedHlc;

  /// The stored link, kept on tombstones too; `CollectionTree` turns these
  /// into the tree the app shows.
  final String? parentId;
  final String parentHlc;

  /// The photo chosen to stand for this collection. Ignored while that file
  /// is gone or no longer in the collection; the newest one then shows.
  final String? coverFileId;
  final String coverHlc;
  const CollectionRow({
    required this.id,
    required this.kind,
    required this.keyWrappedJson,
    required this.nameSealed,
    this.name,
    required this.nameHlc,
    this.sourceDeviceId,
    required this.createdHlc,
    this.deletedHlc,
    this.parentId,
    required this.parentHlc,
    this.coverFileId,
    required this.coverHlc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['kind'] = Variable<String>(kind);
    map['key_wrapped_json'] = Variable<String>(keyWrappedJson);
    map['name_sealed'] = Variable<String>(nameSealed);
    if (!nullToAbsent || name != null) {
      map['name'] = Variable<String>(name);
    }
    map['name_hlc'] = Variable<String>(nameHlc);
    if (!nullToAbsent || sourceDeviceId != null) {
      map['source_device_id'] = Variable<String>(sourceDeviceId);
    }
    map['created_hlc'] = Variable<String>(createdHlc);
    if (!nullToAbsent || deletedHlc != null) {
      map['deleted_hlc'] = Variable<String>(deletedHlc);
    }
    if (!nullToAbsent || parentId != null) {
      map['parent_id'] = Variable<String>(parentId);
    }
    map['parent_hlc'] = Variable<String>(parentHlc);
    if (!nullToAbsent || coverFileId != null) {
      map['cover_file_id'] = Variable<String>(coverFileId);
    }
    map['cover_hlc'] = Variable<String>(coverHlc);
    return map;
  }

  CollectionsCompanion toCompanion(bool nullToAbsent) {
    return CollectionsCompanion(
      id: Value(id),
      kind: Value(kind),
      keyWrappedJson: Value(keyWrappedJson),
      nameSealed: Value(nameSealed),
      name: name == null && nullToAbsent ? const Value.absent() : Value(name),
      nameHlc: Value(nameHlc),
      sourceDeviceId: sourceDeviceId == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceDeviceId),
      createdHlc: Value(createdHlc),
      deletedHlc: deletedHlc == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedHlc),
      parentId: parentId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentId),
      parentHlc: Value(parentHlc),
      coverFileId: coverFileId == null && nullToAbsent
          ? const Value.absent()
          : Value(coverFileId),
      coverHlc: Value(coverHlc),
    );
  }

  factory CollectionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CollectionRow(
      id: serializer.fromJson<String>(json['id']),
      kind: serializer.fromJson<String>(json['kind']),
      keyWrappedJson: serializer.fromJson<String>(json['keyWrappedJson']),
      nameSealed: serializer.fromJson<String>(json['nameSealed']),
      name: serializer.fromJson<String?>(json['name']),
      nameHlc: serializer.fromJson<String>(json['nameHlc']),
      sourceDeviceId: serializer.fromJson<String?>(json['sourceDeviceId']),
      createdHlc: serializer.fromJson<String>(json['createdHlc']),
      deletedHlc: serializer.fromJson<String?>(json['deletedHlc']),
      parentId: serializer.fromJson<String?>(json['parentId']),
      parentHlc: serializer.fromJson<String>(json['parentHlc']),
      coverFileId: serializer.fromJson<String?>(json['coverFileId']),
      coverHlc: serializer.fromJson<String>(json['coverHlc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'kind': serializer.toJson<String>(kind),
      'keyWrappedJson': serializer.toJson<String>(keyWrappedJson),
      'nameSealed': serializer.toJson<String>(nameSealed),
      'name': serializer.toJson<String?>(name),
      'nameHlc': serializer.toJson<String>(nameHlc),
      'sourceDeviceId': serializer.toJson<String?>(sourceDeviceId),
      'createdHlc': serializer.toJson<String>(createdHlc),
      'deletedHlc': serializer.toJson<String?>(deletedHlc),
      'parentId': serializer.toJson<String?>(parentId),
      'parentHlc': serializer.toJson<String>(parentHlc),
      'coverFileId': serializer.toJson<String?>(coverFileId),
      'coverHlc': serializer.toJson<String>(coverHlc),
    };
  }

  CollectionRow copyWith({
    String? id,
    String? kind,
    String? keyWrappedJson,
    String? nameSealed,
    Value<String?> name = const Value.absent(),
    String? nameHlc,
    Value<String?> sourceDeviceId = const Value.absent(),
    String? createdHlc,
    Value<String?> deletedHlc = const Value.absent(),
    Value<String?> parentId = const Value.absent(),
    String? parentHlc,
    Value<String?> coverFileId = const Value.absent(),
    String? coverHlc,
  }) => CollectionRow(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    keyWrappedJson: keyWrappedJson ?? this.keyWrappedJson,
    nameSealed: nameSealed ?? this.nameSealed,
    name: name.present ? name.value : this.name,
    nameHlc: nameHlc ?? this.nameHlc,
    sourceDeviceId: sourceDeviceId.present
        ? sourceDeviceId.value
        : this.sourceDeviceId,
    createdHlc: createdHlc ?? this.createdHlc,
    deletedHlc: deletedHlc.present ? deletedHlc.value : this.deletedHlc,
    parentId: parentId.present ? parentId.value : this.parentId,
    parentHlc: parentHlc ?? this.parentHlc,
    coverFileId: coverFileId.present ? coverFileId.value : this.coverFileId,
    coverHlc: coverHlc ?? this.coverHlc,
  );
  CollectionRow copyWithCompanion(CollectionsCompanion data) {
    return CollectionRow(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      keyWrappedJson: data.keyWrappedJson.present
          ? data.keyWrappedJson.value
          : this.keyWrappedJson,
      nameSealed: data.nameSealed.present
          ? data.nameSealed.value
          : this.nameSealed,
      name: data.name.present ? data.name.value : this.name,
      nameHlc: data.nameHlc.present ? data.nameHlc.value : this.nameHlc,
      sourceDeviceId: data.sourceDeviceId.present
          ? data.sourceDeviceId.value
          : this.sourceDeviceId,
      createdHlc: data.createdHlc.present
          ? data.createdHlc.value
          : this.createdHlc,
      deletedHlc: data.deletedHlc.present
          ? data.deletedHlc.value
          : this.deletedHlc,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
      parentHlc: data.parentHlc.present ? data.parentHlc.value : this.parentHlc,
      coverFileId: data.coverFileId.present
          ? data.coverFileId.value
          : this.coverFileId,
      coverHlc: data.coverHlc.present ? data.coverHlc.value : this.coverHlc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CollectionRow(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('keyWrappedJson: $keyWrappedJson, ')
          ..write('nameSealed: $nameSealed, ')
          ..write('name: $name, ')
          ..write('nameHlc: $nameHlc, ')
          ..write('sourceDeviceId: $sourceDeviceId, ')
          ..write('createdHlc: $createdHlc, ')
          ..write('deletedHlc: $deletedHlc, ')
          ..write('parentId: $parentId, ')
          ..write('parentHlc: $parentHlc, ')
          ..write('coverFileId: $coverFileId, ')
          ..write('coverHlc: $coverHlc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    kind,
    keyWrappedJson,
    nameSealed,
    name,
    nameHlc,
    sourceDeviceId,
    createdHlc,
    deletedHlc,
    parentId,
    parentHlc,
    coverFileId,
    coverHlc,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CollectionRow &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.keyWrappedJson == this.keyWrappedJson &&
          other.nameSealed == this.nameSealed &&
          other.name == this.name &&
          other.nameHlc == this.nameHlc &&
          other.sourceDeviceId == this.sourceDeviceId &&
          other.createdHlc == this.createdHlc &&
          other.deletedHlc == this.deletedHlc &&
          other.parentId == this.parentId &&
          other.parentHlc == this.parentHlc &&
          other.coverFileId == this.coverFileId &&
          other.coverHlc == this.coverHlc);
}

class CollectionsCompanion extends UpdateCompanion<CollectionRow> {
  final Value<String> id;
  final Value<String> kind;
  final Value<String> keyWrappedJson;
  final Value<String> nameSealed;
  final Value<String?> name;
  final Value<String> nameHlc;
  final Value<String?> sourceDeviceId;
  final Value<String> createdHlc;
  final Value<String?> deletedHlc;
  final Value<String?> parentId;
  final Value<String> parentHlc;
  final Value<String?> coverFileId;
  final Value<String> coverHlc;
  final Value<int> rowid;
  const CollectionsCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.keyWrappedJson = const Value.absent(),
    this.nameSealed = const Value.absent(),
    this.name = const Value.absent(),
    this.nameHlc = const Value.absent(),
    this.sourceDeviceId = const Value.absent(),
    this.createdHlc = const Value.absent(),
    this.deletedHlc = const Value.absent(),
    this.parentId = const Value.absent(),
    this.parentHlc = const Value.absent(),
    this.coverFileId = const Value.absent(),
    this.coverHlc = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CollectionsCompanion.insert({
    required String id,
    this.kind = const Value.absent(),
    this.keyWrappedJson = const Value.absent(),
    this.nameSealed = const Value.absent(),
    this.name = const Value.absent(),
    this.nameHlc = const Value.absent(),
    this.sourceDeviceId = const Value.absent(),
    this.createdHlc = const Value.absent(),
    this.deletedHlc = const Value.absent(),
    this.parentId = const Value.absent(),
    this.parentHlc = const Value.absent(),
    this.coverFileId = const Value.absent(),
    this.coverHlc = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<CollectionRow> custom({
    Expression<String>? id,
    Expression<String>? kind,
    Expression<String>? keyWrappedJson,
    Expression<String>? nameSealed,
    Expression<String>? name,
    Expression<String>? nameHlc,
    Expression<String>? sourceDeviceId,
    Expression<String>? createdHlc,
    Expression<String>? deletedHlc,
    Expression<String>? parentId,
    Expression<String>? parentHlc,
    Expression<String>? coverFileId,
    Expression<String>? coverHlc,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (keyWrappedJson != null) 'key_wrapped_json': keyWrappedJson,
      if (nameSealed != null) 'name_sealed': nameSealed,
      if (name != null) 'name': name,
      if (nameHlc != null) 'name_hlc': nameHlc,
      if (sourceDeviceId != null) 'source_device_id': sourceDeviceId,
      if (createdHlc != null) 'created_hlc': createdHlc,
      if (deletedHlc != null) 'deleted_hlc': deletedHlc,
      if (parentId != null) 'parent_id': parentId,
      if (parentHlc != null) 'parent_hlc': parentHlc,
      if (coverFileId != null) 'cover_file_id': coverFileId,
      if (coverHlc != null) 'cover_hlc': coverHlc,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CollectionsCompanion copyWith({
    Value<String>? id,
    Value<String>? kind,
    Value<String>? keyWrappedJson,
    Value<String>? nameSealed,
    Value<String?>? name,
    Value<String>? nameHlc,
    Value<String?>? sourceDeviceId,
    Value<String>? createdHlc,
    Value<String?>? deletedHlc,
    Value<String?>? parentId,
    Value<String>? parentHlc,
    Value<String?>? coverFileId,
    Value<String>? coverHlc,
    Value<int>? rowid,
  }) {
    return CollectionsCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      keyWrappedJson: keyWrappedJson ?? this.keyWrappedJson,
      nameSealed: nameSealed ?? this.nameSealed,
      name: name ?? this.name,
      nameHlc: nameHlc ?? this.nameHlc,
      sourceDeviceId: sourceDeviceId ?? this.sourceDeviceId,
      createdHlc: createdHlc ?? this.createdHlc,
      deletedHlc: deletedHlc ?? this.deletedHlc,
      parentId: parentId ?? this.parentId,
      parentHlc: parentHlc ?? this.parentHlc,
      coverFileId: coverFileId ?? this.coverFileId,
      coverHlc: coverHlc ?? this.coverHlc,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (keyWrappedJson.present) {
      map['key_wrapped_json'] = Variable<String>(keyWrappedJson.value);
    }
    if (nameSealed.present) {
      map['name_sealed'] = Variable<String>(nameSealed.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (nameHlc.present) {
      map['name_hlc'] = Variable<String>(nameHlc.value);
    }
    if (sourceDeviceId.present) {
      map['source_device_id'] = Variable<String>(sourceDeviceId.value);
    }
    if (createdHlc.present) {
      map['created_hlc'] = Variable<String>(createdHlc.value);
    }
    if (deletedHlc.present) {
      map['deleted_hlc'] = Variable<String>(deletedHlc.value);
    }
    if (parentId.present) {
      map['parent_id'] = Variable<String>(parentId.value);
    }
    if (parentHlc.present) {
      map['parent_hlc'] = Variable<String>(parentHlc.value);
    }
    if (coverFileId.present) {
      map['cover_file_id'] = Variable<String>(coverFileId.value);
    }
    if (coverHlc.present) {
      map['cover_hlc'] = Variable<String>(coverHlc.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CollectionsCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('keyWrappedJson: $keyWrappedJson, ')
          ..write('nameSealed: $nameSealed, ')
          ..write('name: $name, ')
          ..write('nameHlc: $nameHlc, ')
          ..write('sourceDeviceId: $sourceDeviceId, ')
          ..write('createdHlc: $createdHlc, ')
          ..write('deletedHlc: $deletedHlc, ')
          ..write('parentId: $parentId, ')
          ..write('parentHlc: $parentHlc, ')
          ..write('coverFileId: $coverFileId, ')
          ..write('coverHlc: $coverHlc, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FileCollectionsTable extends FileCollections
    with TableInfo<$FileCollectionsTable, FileCollectionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FileCollectionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _fileIdMeta = const VerificationMeta('fileId');
  @override
  late final GeneratedColumn<String> fileId = GeneratedColumn<String>(
    'file_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _collectionIdMeta = const VerificationMeta(
    'collectionId',
  );
  @override
  late final GeneratedColumn<String> collectionId = GeneratedColumn<String>(
    'collection_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fileKeyWrappedJsonMeta =
      const VerificationMeta('fileKeyWrappedJson');
  @override
  late final GeneratedColumn<String> fileKeyWrappedJson =
      GeneratedColumn<String>(
        'file_key_wrapped_json',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _removedMeta = const VerificationMeta(
    'removed',
  );
  @override
  late final GeneratedColumn<bool> removed = GeneratedColumn<bool>(
    'removed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("removed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    fileId,
    collectionId,
    fileKeyWrappedJson,
    hlc,
    removed,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'file_collections';
  @override
  VerificationContext validateIntegrity(
    Insertable<FileCollectionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('file_id')) {
      context.handle(
        _fileIdMeta,
        fileId.isAcceptableOrUnknown(data['file_id']!, _fileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_fileIdMeta);
    }
    if (data.containsKey('collection_id')) {
      context.handle(
        _collectionIdMeta,
        collectionId.isAcceptableOrUnknown(
          data['collection_id']!,
          _collectionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_collectionIdMeta);
    }
    if (data.containsKey('file_key_wrapped_json')) {
      context.handle(
        _fileKeyWrappedJsonMeta,
        fileKeyWrappedJson.isAcceptableOrUnknown(
          data['file_key_wrapped_json']!,
          _fileKeyWrappedJsonMeta,
        ),
      );
    }
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    }
    if (data.containsKey('removed')) {
      context.handle(
        _removedMeta,
        removed.isAcceptableOrUnknown(data['removed']!, _removedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {fileId, collectionId};
  @override
  FileCollectionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FileCollectionRow(
      fileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_id'],
      )!,
      collectionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}collection_id'],
      )!,
      fileKeyWrappedJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_key_wrapped_json'],
      ),
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
      removed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}removed'],
      )!,
    );
  }

  @override
  $FileCollectionsTable createAlias(String alias) {
    return $FileCollectionsTable(attachedDatabase, alias);
  }
}

class FileCollectionRow extends DataClass
    implements Insertable<FileCollectionRow> {
  final String fileId;
  final String collectionId;
  final String? fileKeyWrappedJson;
  final String hlc;
  final bool removed;
  const FileCollectionRow({
    required this.fileId,
    required this.collectionId,
    this.fileKeyWrappedJson,
    required this.hlc,
    required this.removed,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['file_id'] = Variable<String>(fileId);
    map['collection_id'] = Variable<String>(collectionId);
    if (!nullToAbsent || fileKeyWrappedJson != null) {
      map['file_key_wrapped_json'] = Variable<String>(fileKeyWrappedJson);
    }
    map['hlc'] = Variable<String>(hlc);
    map['removed'] = Variable<bool>(removed);
    return map;
  }

  FileCollectionsCompanion toCompanion(bool nullToAbsent) {
    return FileCollectionsCompanion(
      fileId: Value(fileId),
      collectionId: Value(collectionId),
      fileKeyWrappedJson: fileKeyWrappedJson == null && nullToAbsent
          ? const Value.absent()
          : Value(fileKeyWrappedJson),
      hlc: Value(hlc),
      removed: Value(removed),
    );
  }

  factory FileCollectionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FileCollectionRow(
      fileId: serializer.fromJson<String>(json['fileId']),
      collectionId: serializer.fromJson<String>(json['collectionId']),
      fileKeyWrappedJson: serializer.fromJson<String?>(
        json['fileKeyWrappedJson'],
      ),
      hlc: serializer.fromJson<String>(json['hlc']),
      removed: serializer.fromJson<bool>(json['removed']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'fileId': serializer.toJson<String>(fileId),
      'collectionId': serializer.toJson<String>(collectionId),
      'fileKeyWrappedJson': serializer.toJson<String?>(fileKeyWrappedJson),
      'hlc': serializer.toJson<String>(hlc),
      'removed': serializer.toJson<bool>(removed),
    };
  }

  FileCollectionRow copyWith({
    String? fileId,
    String? collectionId,
    Value<String?> fileKeyWrappedJson = const Value.absent(),
    String? hlc,
    bool? removed,
  }) => FileCollectionRow(
    fileId: fileId ?? this.fileId,
    collectionId: collectionId ?? this.collectionId,
    fileKeyWrappedJson: fileKeyWrappedJson.present
        ? fileKeyWrappedJson.value
        : this.fileKeyWrappedJson,
    hlc: hlc ?? this.hlc,
    removed: removed ?? this.removed,
  );
  FileCollectionRow copyWithCompanion(FileCollectionsCompanion data) {
    return FileCollectionRow(
      fileId: data.fileId.present ? data.fileId.value : this.fileId,
      collectionId: data.collectionId.present
          ? data.collectionId.value
          : this.collectionId,
      fileKeyWrappedJson: data.fileKeyWrappedJson.present
          ? data.fileKeyWrappedJson.value
          : this.fileKeyWrappedJson,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      removed: data.removed.present ? data.removed.value : this.removed,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FileCollectionRow(')
          ..write('fileId: $fileId, ')
          ..write('collectionId: $collectionId, ')
          ..write('fileKeyWrappedJson: $fileKeyWrappedJson, ')
          ..write('hlc: $hlc, ')
          ..write('removed: $removed')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(fileId, collectionId, fileKeyWrappedJson, hlc, removed);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FileCollectionRow &&
          other.fileId == this.fileId &&
          other.collectionId == this.collectionId &&
          other.fileKeyWrappedJson == this.fileKeyWrappedJson &&
          other.hlc == this.hlc &&
          other.removed == this.removed);
}

class FileCollectionsCompanion extends UpdateCompanion<FileCollectionRow> {
  final Value<String> fileId;
  final Value<String> collectionId;
  final Value<String?> fileKeyWrappedJson;
  final Value<String> hlc;
  final Value<bool> removed;
  final Value<int> rowid;
  const FileCollectionsCompanion({
    this.fileId = const Value.absent(),
    this.collectionId = const Value.absent(),
    this.fileKeyWrappedJson = const Value.absent(),
    this.hlc = const Value.absent(),
    this.removed = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FileCollectionsCompanion.insert({
    required String fileId,
    required String collectionId,
    this.fileKeyWrappedJson = const Value.absent(),
    this.hlc = const Value.absent(),
    this.removed = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : fileId = Value(fileId),
       collectionId = Value(collectionId);
  static Insertable<FileCollectionRow> custom({
    Expression<String>? fileId,
    Expression<String>? collectionId,
    Expression<String>? fileKeyWrappedJson,
    Expression<String>? hlc,
    Expression<bool>? removed,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (fileId != null) 'file_id': fileId,
      if (collectionId != null) 'collection_id': collectionId,
      if (fileKeyWrappedJson != null)
        'file_key_wrapped_json': fileKeyWrappedJson,
      if (hlc != null) 'hlc': hlc,
      if (removed != null) 'removed': removed,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FileCollectionsCompanion copyWith({
    Value<String>? fileId,
    Value<String>? collectionId,
    Value<String?>? fileKeyWrappedJson,
    Value<String>? hlc,
    Value<bool>? removed,
    Value<int>? rowid,
  }) {
    return FileCollectionsCompanion(
      fileId: fileId ?? this.fileId,
      collectionId: collectionId ?? this.collectionId,
      fileKeyWrappedJson: fileKeyWrappedJson ?? this.fileKeyWrappedJson,
      hlc: hlc ?? this.hlc,
      removed: removed ?? this.removed,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (fileId.present) {
      map['file_id'] = Variable<String>(fileId.value);
    }
    if (collectionId.present) {
      map['collection_id'] = Variable<String>(collectionId.value);
    }
    if (fileKeyWrappedJson.present) {
      map['file_key_wrapped_json'] = Variable<String>(fileKeyWrappedJson.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (removed.present) {
      map['removed'] = Variable<bool>(removed.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FileCollectionsCompanion(')
          ..write('fileId: $fileId, ')
          ..write('collectionId: $collectionId, ')
          ..write('fileKeyWrappedJson: $fileKeyWrappedJson, ')
          ..write('hlc: $hlc, ')
          ..write('removed: $removed, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DevicesTable extends Devices with TableInfo<$DevicesTable, DeviceRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DevicesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _platformMeta = const VerificationMeta(
    'platform',
  );
  @override
  late final GeneratedColumn<String> platform = GeneratedColumn<String>(
    'platform',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _createdMsMeta = const VerificationMeta(
    'createdMs',
  );
  @override
  late final GeneratedColumn<int> createdMs = GeneratedColumn<int>(
    'created_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastSeenMsMeta = const VerificationMeta(
    'lastSeenMs',
  );
  @override
  late final GeneratedColumn<int> lastSeenMs = GeneratedColumn<int>(
    'last_seen_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isSelfMeta = const VerificationMeta('isSelf');
  @override
  late final GeneratedColumn<bool> isSelf = GeneratedColumn<bool>(
    'is_self',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_self" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _signKeyMeta = const VerificationMeta(
    'signKey',
  );
  @override
  late final GeneratedColumn<String> signKey = GeneratedColumn<String>(
    'sign_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _signedFromSeqMeta = const VerificationMeta(
    'signedFromSeq',
  );
  @override
  late final GeneratedColumn<int> signedFromSeq = GeneratedColumn<int>(
    'signed_from_seq',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _signedSinceMeta = const VerificationMeta(
    'signedSince',
  );
  @override
  late final GeneratedColumn<String> signedSince = GeneratedColumn<String>(
    'signed_since',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _firstSeenMsMeta = const VerificationMeta(
    'firstSeenMs',
  );
  @override
  late final GeneratedColumn<int> firstSeenMs = GeneratedColumn<int>(
    'first_seen_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _refusedBatchesMeta = const VerificationMeta(
    'refusedBatches',
  );
  @override
  late final GeneratedColumn<int> refusedBatches = GeneratedColumn<int>(
    'refused_batches',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _refusedRecordsMeta = const VerificationMeta(
    'refusedRecords',
  );
  @override
  late final GeneratedColumn<int> refusedRecords = GeneratedColumn<int>(
    'refused_records',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    platform,
    createdMs,
    lastSeenMs,
    isSelf,
    signKey,
    signedFromSeq,
    signedSince,
    firstSeenMs,
    refusedBatches,
    refusedRecords,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'devices';
  @override
  VerificationContext validateIntegrity(
    Insertable<DeviceRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    if (data.containsKey('platform')) {
      context.handle(
        _platformMeta,
        platform.isAcceptableOrUnknown(data['platform']!, _platformMeta),
      );
    }
    if (data.containsKey('created_ms')) {
      context.handle(
        _createdMsMeta,
        createdMs.isAcceptableOrUnknown(data['created_ms']!, _createdMsMeta),
      );
    }
    if (data.containsKey('last_seen_ms')) {
      context.handle(
        _lastSeenMsMeta,
        lastSeenMs.isAcceptableOrUnknown(
          data['last_seen_ms']!,
          _lastSeenMsMeta,
        ),
      );
    }
    if (data.containsKey('is_self')) {
      context.handle(
        _isSelfMeta,
        isSelf.isAcceptableOrUnknown(data['is_self']!, _isSelfMeta),
      );
    }
    if (data.containsKey('sign_key')) {
      context.handle(
        _signKeyMeta,
        signKey.isAcceptableOrUnknown(data['sign_key']!, _signKeyMeta),
      );
    }
    if (data.containsKey('signed_from_seq')) {
      context.handle(
        _signedFromSeqMeta,
        signedFromSeq.isAcceptableOrUnknown(
          data['signed_from_seq']!,
          _signedFromSeqMeta,
        ),
      );
    }
    if (data.containsKey('signed_since')) {
      context.handle(
        _signedSinceMeta,
        signedSince.isAcceptableOrUnknown(
          data['signed_since']!,
          _signedSinceMeta,
        ),
      );
    }
    if (data.containsKey('first_seen_ms')) {
      context.handle(
        _firstSeenMsMeta,
        firstSeenMs.isAcceptableOrUnknown(
          data['first_seen_ms']!,
          _firstSeenMsMeta,
        ),
      );
    }
    if (data.containsKey('refused_batches')) {
      context.handle(
        _refusedBatchesMeta,
        refusedBatches.isAcceptableOrUnknown(
          data['refused_batches']!,
          _refusedBatchesMeta,
        ),
      );
    }
    if (data.containsKey('refused_records')) {
      context.handle(
        _refusedRecordsMeta,
        refusedRecords.isAcceptableOrUnknown(
          data['refused_records']!,
          _refusedRecordsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DeviceRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DeviceRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      platform: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}platform'],
      )!,
      createdMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_ms'],
      )!,
      lastSeenMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_seen_ms'],
      )!,
      isSelf: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_self'],
      )!,
      signKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sign_key'],
      ),
      signedFromSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}signed_from_seq'],
      ),
      signedSince: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}signed_since'],
      ),
      firstSeenMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}first_seen_ms'],
      )!,
      refusedBatches: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}refused_batches'],
      )!,
      refusedRecords: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}refused_records'],
      )!,
    );
  }

  @override
  $DevicesTable createAlias(String alias) {
    return $DevicesTable(attachedDatabase, alias);
  }
}

class DeviceRow extends DataClass implements Insertable<DeviceRow> {
  final String id;
  final String name;
  final String platform;
  final int createdMs;
  final int lastSeenMs;
  final bool isSelf;

  /// The device's Ed25519 public key, base64, pinned the first time this
  /// device saw it and never replaced. Null for a device that never
  /// published one. Local to this device, schema 26.
  final String? signKey;

  /// The first seq of its log the device signed. Unsigned batches below it
  /// are from before it had a key.
  final int? signedFromSeq;

  /// Packed HLC from which on its snapshots are signed.
  final String? signedSince;

  /// Local wall time this device first heard of it.
  final int firstSeenMs;

  /// Batches of its log left out because their signature failed or was
  /// missing where one is required.
  final int refusedBatches;

  /// Device records under its id left out: a different key, a bad signature
  /// or no signature after a key was pinned.
  final int refusedRecords;
  const DeviceRow({
    required this.id,
    required this.name,
    required this.platform,
    required this.createdMs,
    required this.lastSeenMs,
    required this.isSelf,
    this.signKey,
    this.signedFromSeq,
    this.signedSince,
    required this.firstSeenMs,
    required this.refusedBatches,
    required this.refusedRecords,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['platform'] = Variable<String>(platform);
    map['created_ms'] = Variable<int>(createdMs);
    map['last_seen_ms'] = Variable<int>(lastSeenMs);
    map['is_self'] = Variable<bool>(isSelf);
    if (!nullToAbsent || signKey != null) {
      map['sign_key'] = Variable<String>(signKey);
    }
    if (!nullToAbsent || signedFromSeq != null) {
      map['signed_from_seq'] = Variable<int>(signedFromSeq);
    }
    if (!nullToAbsent || signedSince != null) {
      map['signed_since'] = Variable<String>(signedSince);
    }
    map['first_seen_ms'] = Variable<int>(firstSeenMs);
    map['refused_batches'] = Variable<int>(refusedBatches);
    map['refused_records'] = Variable<int>(refusedRecords);
    return map;
  }

  DevicesCompanion toCompanion(bool nullToAbsent) {
    return DevicesCompanion(
      id: Value(id),
      name: Value(name),
      platform: Value(platform),
      createdMs: Value(createdMs),
      lastSeenMs: Value(lastSeenMs),
      isSelf: Value(isSelf),
      signKey: signKey == null && nullToAbsent
          ? const Value.absent()
          : Value(signKey),
      signedFromSeq: signedFromSeq == null && nullToAbsent
          ? const Value.absent()
          : Value(signedFromSeq),
      signedSince: signedSince == null && nullToAbsent
          ? const Value.absent()
          : Value(signedSince),
      firstSeenMs: Value(firstSeenMs),
      refusedBatches: Value(refusedBatches),
      refusedRecords: Value(refusedRecords),
    );
  }

  factory DeviceRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DeviceRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      platform: serializer.fromJson<String>(json['platform']),
      createdMs: serializer.fromJson<int>(json['createdMs']),
      lastSeenMs: serializer.fromJson<int>(json['lastSeenMs']),
      isSelf: serializer.fromJson<bool>(json['isSelf']),
      signKey: serializer.fromJson<String?>(json['signKey']),
      signedFromSeq: serializer.fromJson<int?>(json['signedFromSeq']),
      signedSince: serializer.fromJson<String?>(json['signedSince']),
      firstSeenMs: serializer.fromJson<int>(json['firstSeenMs']),
      refusedBatches: serializer.fromJson<int>(json['refusedBatches']),
      refusedRecords: serializer.fromJson<int>(json['refusedRecords']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'platform': serializer.toJson<String>(platform),
      'createdMs': serializer.toJson<int>(createdMs),
      'lastSeenMs': serializer.toJson<int>(lastSeenMs),
      'isSelf': serializer.toJson<bool>(isSelf),
      'signKey': serializer.toJson<String?>(signKey),
      'signedFromSeq': serializer.toJson<int?>(signedFromSeq),
      'signedSince': serializer.toJson<String?>(signedSince),
      'firstSeenMs': serializer.toJson<int>(firstSeenMs),
      'refusedBatches': serializer.toJson<int>(refusedBatches),
      'refusedRecords': serializer.toJson<int>(refusedRecords),
    };
  }

  DeviceRow copyWith({
    String? id,
    String? name,
    String? platform,
    int? createdMs,
    int? lastSeenMs,
    bool? isSelf,
    Value<String?> signKey = const Value.absent(),
    Value<int?> signedFromSeq = const Value.absent(),
    Value<String?> signedSince = const Value.absent(),
    int? firstSeenMs,
    int? refusedBatches,
    int? refusedRecords,
  }) => DeviceRow(
    id: id ?? this.id,
    name: name ?? this.name,
    platform: platform ?? this.platform,
    createdMs: createdMs ?? this.createdMs,
    lastSeenMs: lastSeenMs ?? this.lastSeenMs,
    isSelf: isSelf ?? this.isSelf,
    signKey: signKey.present ? signKey.value : this.signKey,
    signedFromSeq: signedFromSeq.present
        ? signedFromSeq.value
        : this.signedFromSeq,
    signedSince: signedSince.present ? signedSince.value : this.signedSince,
    firstSeenMs: firstSeenMs ?? this.firstSeenMs,
    refusedBatches: refusedBatches ?? this.refusedBatches,
    refusedRecords: refusedRecords ?? this.refusedRecords,
  );
  DeviceRow copyWithCompanion(DevicesCompanion data) {
    return DeviceRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      platform: data.platform.present ? data.platform.value : this.platform,
      createdMs: data.createdMs.present ? data.createdMs.value : this.createdMs,
      lastSeenMs: data.lastSeenMs.present
          ? data.lastSeenMs.value
          : this.lastSeenMs,
      isSelf: data.isSelf.present ? data.isSelf.value : this.isSelf,
      signKey: data.signKey.present ? data.signKey.value : this.signKey,
      signedFromSeq: data.signedFromSeq.present
          ? data.signedFromSeq.value
          : this.signedFromSeq,
      signedSince: data.signedSince.present
          ? data.signedSince.value
          : this.signedSince,
      firstSeenMs: data.firstSeenMs.present
          ? data.firstSeenMs.value
          : this.firstSeenMs,
      refusedBatches: data.refusedBatches.present
          ? data.refusedBatches.value
          : this.refusedBatches,
      refusedRecords: data.refusedRecords.present
          ? data.refusedRecords.value
          : this.refusedRecords,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DeviceRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('platform: $platform, ')
          ..write('createdMs: $createdMs, ')
          ..write('lastSeenMs: $lastSeenMs, ')
          ..write('isSelf: $isSelf, ')
          ..write('signKey: $signKey, ')
          ..write('signedFromSeq: $signedFromSeq, ')
          ..write('signedSince: $signedSince, ')
          ..write('firstSeenMs: $firstSeenMs, ')
          ..write('refusedBatches: $refusedBatches, ')
          ..write('refusedRecords: $refusedRecords')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    platform,
    createdMs,
    lastSeenMs,
    isSelf,
    signKey,
    signedFromSeq,
    signedSince,
    firstSeenMs,
    refusedBatches,
    refusedRecords,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DeviceRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.platform == this.platform &&
          other.createdMs == this.createdMs &&
          other.lastSeenMs == this.lastSeenMs &&
          other.isSelf == this.isSelf &&
          other.signKey == this.signKey &&
          other.signedFromSeq == this.signedFromSeq &&
          other.signedSince == this.signedSince &&
          other.firstSeenMs == this.firstSeenMs &&
          other.refusedBatches == this.refusedBatches &&
          other.refusedRecords == this.refusedRecords);
}

class DevicesCompanion extends UpdateCompanion<DeviceRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> platform;
  final Value<int> createdMs;
  final Value<int> lastSeenMs;
  final Value<bool> isSelf;
  final Value<String?> signKey;
  final Value<int?> signedFromSeq;
  final Value<String?> signedSince;
  final Value<int> firstSeenMs;
  final Value<int> refusedBatches;
  final Value<int> refusedRecords;
  final Value<int> rowid;
  const DevicesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.platform = const Value.absent(),
    this.createdMs = const Value.absent(),
    this.lastSeenMs = const Value.absent(),
    this.isSelf = const Value.absent(),
    this.signKey = const Value.absent(),
    this.signedFromSeq = const Value.absent(),
    this.signedSince = const Value.absent(),
    this.firstSeenMs = const Value.absent(),
    this.refusedBatches = const Value.absent(),
    this.refusedRecords = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DevicesCompanion.insert({
    required String id,
    this.name = const Value.absent(),
    this.platform = const Value.absent(),
    this.createdMs = const Value.absent(),
    this.lastSeenMs = const Value.absent(),
    this.isSelf = const Value.absent(),
    this.signKey = const Value.absent(),
    this.signedFromSeq = const Value.absent(),
    this.signedSince = const Value.absent(),
    this.firstSeenMs = const Value.absent(),
    this.refusedBatches = const Value.absent(),
    this.refusedRecords = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<DeviceRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? platform,
    Expression<int>? createdMs,
    Expression<int>? lastSeenMs,
    Expression<bool>? isSelf,
    Expression<String>? signKey,
    Expression<int>? signedFromSeq,
    Expression<String>? signedSince,
    Expression<int>? firstSeenMs,
    Expression<int>? refusedBatches,
    Expression<int>? refusedRecords,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (platform != null) 'platform': platform,
      if (createdMs != null) 'created_ms': createdMs,
      if (lastSeenMs != null) 'last_seen_ms': lastSeenMs,
      if (isSelf != null) 'is_self': isSelf,
      if (signKey != null) 'sign_key': signKey,
      if (signedFromSeq != null) 'signed_from_seq': signedFromSeq,
      if (signedSince != null) 'signed_since': signedSince,
      if (firstSeenMs != null) 'first_seen_ms': firstSeenMs,
      if (refusedBatches != null) 'refused_batches': refusedBatches,
      if (refusedRecords != null) 'refused_records': refusedRecords,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DevicesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? platform,
    Value<int>? createdMs,
    Value<int>? lastSeenMs,
    Value<bool>? isSelf,
    Value<String?>? signKey,
    Value<int?>? signedFromSeq,
    Value<String?>? signedSince,
    Value<int>? firstSeenMs,
    Value<int>? refusedBatches,
    Value<int>? refusedRecords,
    Value<int>? rowid,
  }) {
    return DevicesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      platform: platform ?? this.platform,
      createdMs: createdMs ?? this.createdMs,
      lastSeenMs: lastSeenMs ?? this.lastSeenMs,
      isSelf: isSelf ?? this.isSelf,
      signKey: signKey ?? this.signKey,
      signedFromSeq: signedFromSeq ?? this.signedFromSeq,
      signedSince: signedSince ?? this.signedSince,
      firstSeenMs: firstSeenMs ?? this.firstSeenMs,
      refusedBatches: refusedBatches ?? this.refusedBatches,
      refusedRecords: refusedRecords ?? this.refusedRecords,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (platform.present) {
      map['platform'] = Variable<String>(platform.value);
    }
    if (createdMs.present) {
      map['created_ms'] = Variable<int>(createdMs.value);
    }
    if (lastSeenMs.present) {
      map['last_seen_ms'] = Variable<int>(lastSeenMs.value);
    }
    if (isSelf.present) {
      map['is_self'] = Variable<bool>(isSelf.value);
    }
    if (signKey.present) {
      map['sign_key'] = Variable<String>(signKey.value);
    }
    if (signedFromSeq.present) {
      map['signed_from_seq'] = Variable<int>(signedFromSeq.value);
    }
    if (signedSince.present) {
      map['signed_since'] = Variable<String>(signedSince.value);
    }
    if (firstSeenMs.present) {
      map['first_seen_ms'] = Variable<int>(firstSeenMs.value);
    }
    if (refusedBatches.present) {
      map['refused_batches'] = Variable<int>(refusedBatches.value);
    }
    if (refusedRecords.present) {
      map['refused_records'] = Variable<int>(refusedRecords.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DevicesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('platform: $platform, ')
          ..write('createdMs: $createdMs, ')
          ..write('lastSeenMs: $lastSeenMs, ')
          ..write('isSelf: $isSelf, ')
          ..write('signKey: $signKey, ')
          ..write('signedFromSeq: $signedFromSeq, ')
          ..write('signedSince: $signedSince, ')
          ..write('firstSeenMs: $firstSeenMs, ')
          ..write('refusedBatches: $refusedBatches, ')
          ..write('refusedRecords: $refusedRecords, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncCursorsTable extends SyncCursors
    with TableInfo<$SyncCursorsTable, SyncCursorRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncCursorsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastKeyMeta = const VerificationMeta(
    'lastKey',
  );
  @override
  late final GeneratedColumn<String> lastKey = GeneratedColumn<String>(
    'last_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [deviceId, lastKey];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_cursors';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncCursorRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('last_key')) {
      context.handle(
        _lastKeyMeta,
        lastKey.isAcceptableOrUnknown(data['last_key']!, _lastKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_lastKeyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {deviceId};
  @override
  SyncCursorRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncCursorRow(
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      lastKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_key'],
      )!,
    );
  }

  @override
  $SyncCursorsTable createAlias(String alias) {
    return $SyncCursorsTable(attachedDatabase, alias);
  }
}

class SyncCursorRow extends DataClass implements Insertable<SyncCursorRow> {
  final String deviceId;
  final String lastKey;
  const SyncCursorRow({required this.deviceId, required this.lastKey});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['device_id'] = Variable<String>(deviceId);
    map['last_key'] = Variable<String>(lastKey);
    return map;
  }

  SyncCursorsCompanion toCompanion(bool nullToAbsent) {
    return SyncCursorsCompanion(
      deviceId: Value(deviceId),
      lastKey: Value(lastKey),
    );
  }

  factory SyncCursorRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncCursorRow(
      deviceId: serializer.fromJson<String>(json['deviceId']),
      lastKey: serializer.fromJson<String>(json['lastKey']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'deviceId': serializer.toJson<String>(deviceId),
      'lastKey': serializer.toJson<String>(lastKey),
    };
  }

  SyncCursorRow copyWith({String? deviceId, String? lastKey}) => SyncCursorRow(
    deviceId: deviceId ?? this.deviceId,
    lastKey: lastKey ?? this.lastKey,
  );
  SyncCursorRow copyWithCompanion(SyncCursorsCompanion data) {
    return SyncCursorRow(
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      lastKey: data.lastKey.present ? data.lastKey.value : this.lastKey,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncCursorRow(')
          ..write('deviceId: $deviceId, ')
          ..write('lastKey: $lastKey')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(deviceId, lastKey);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncCursorRow &&
          other.deviceId == this.deviceId &&
          other.lastKey == this.lastKey);
}

class SyncCursorsCompanion extends UpdateCompanion<SyncCursorRow> {
  final Value<String> deviceId;
  final Value<String> lastKey;
  final Value<int> rowid;
  const SyncCursorsCompanion({
    this.deviceId = const Value.absent(),
    this.lastKey = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncCursorsCompanion.insert({
    required String deviceId,
    required String lastKey,
    this.rowid = const Value.absent(),
  }) : deviceId = Value(deviceId),
       lastKey = Value(lastKey);
  static Insertable<SyncCursorRow> custom({
    Expression<String>? deviceId,
    Expression<String>? lastKey,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (deviceId != null) 'device_id': deviceId,
      if (lastKey != null) 'last_key': lastKey,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncCursorsCompanion copyWith({
    Value<String>? deviceId,
    Value<String>? lastKey,
    Value<int>? rowid,
  }) {
    return SyncCursorsCompanion(
      deviceId: deviceId ?? this.deviceId,
      lastKey: lastKey ?? this.lastKey,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (lastKey.present) {
      map['last_key'] = Variable<String>(lastKey.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncCursorsCompanion(')
          ..write('deviceId: $deviceId, ')
          ..write('lastKey: $lastKey, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OutboxTable extends Outbox with TableInfo<$OutboxTable, OutboxRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutboxTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _opJsonMeta = const VerificationMeta('opJson');
  @override
  late final GeneratedColumn<String> opJson = GeneratedColumn<String>(
    'op_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdMsMeta = const VerificationMeta(
    'createdMs',
  );
  @override
  late final GeneratedColumn<int> createdMs = GeneratedColumn<int>(
    'created_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _uploadedSeqMeta = const VerificationMeta(
    'uploadedSeq',
  );
  @override
  late final GeneratedColumn<int> uploadedSeq = GeneratedColumn<int>(
    'uploaded_seq',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    opJson,
    hlc,
    createdMs,
    uploadedSeq,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outbox';
  @override
  VerificationContext validateIntegrity(
    Insertable<OutboxRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('op_json')) {
      context.handle(
        _opJsonMeta,
        opJson.isAcceptableOrUnknown(data['op_json']!, _opJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_opJsonMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('created_ms')) {
      context.handle(
        _createdMsMeta,
        createdMs.isAcceptableOrUnknown(data['created_ms']!, _createdMsMeta),
      );
    } else if (isInserting) {
      context.missing(_createdMsMeta);
    }
    if (data.containsKey('uploaded_seq')) {
      context.handle(
        _uploadedSeqMeta,
        uploadedSeq.isAcceptableOrUnknown(
          data['uploaded_seq']!,
          _uploadedSeqMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  OutboxRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      opJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}op_json'],
      )!,
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
      createdMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_ms'],
      )!,
      uploadedSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}uploaded_seq'],
      ),
    );
  }

  @override
  $OutboxTable createAlias(String alias) {
    return $OutboxTable(attachedDatabase, alias);
  }
}

class OutboxRow extends DataClass implements Insertable<OutboxRow> {
  final int id;
  final String opJson;
  final String hlc;
  final int createdMs;
  final int? uploadedSeq;
  const OutboxRow({
    required this.id,
    required this.opJson,
    required this.hlc,
    required this.createdMs,
    this.uploadedSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['op_json'] = Variable<String>(opJson);
    map['hlc'] = Variable<String>(hlc);
    map['created_ms'] = Variable<int>(createdMs);
    if (!nullToAbsent || uploadedSeq != null) {
      map['uploaded_seq'] = Variable<int>(uploadedSeq);
    }
    return map;
  }

  OutboxCompanion toCompanion(bool nullToAbsent) {
    return OutboxCompanion(
      id: Value(id),
      opJson: Value(opJson),
      hlc: Value(hlc),
      createdMs: Value(createdMs),
      uploadedSeq: uploadedSeq == null && nullToAbsent
          ? const Value.absent()
          : Value(uploadedSeq),
    );
  }

  factory OutboxRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxRow(
      id: serializer.fromJson<int>(json['id']),
      opJson: serializer.fromJson<String>(json['opJson']),
      hlc: serializer.fromJson<String>(json['hlc']),
      createdMs: serializer.fromJson<int>(json['createdMs']),
      uploadedSeq: serializer.fromJson<int?>(json['uploadedSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'opJson': serializer.toJson<String>(opJson),
      'hlc': serializer.toJson<String>(hlc),
      'createdMs': serializer.toJson<int>(createdMs),
      'uploadedSeq': serializer.toJson<int?>(uploadedSeq),
    };
  }

  OutboxRow copyWith({
    int? id,
    String? opJson,
    String? hlc,
    int? createdMs,
    Value<int?> uploadedSeq = const Value.absent(),
  }) => OutboxRow(
    id: id ?? this.id,
    opJson: opJson ?? this.opJson,
    hlc: hlc ?? this.hlc,
    createdMs: createdMs ?? this.createdMs,
    uploadedSeq: uploadedSeq.present ? uploadedSeq.value : this.uploadedSeq,
  );
  OutboxRow copyWithCompanion(OutboxCompanion data) {
    return OutboxRow(
      id: data.id.present ? data.id.value : this.id,
      opJson: data.opJson.present ? data.opJson.value : this.opJson,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      createdMs: data.createdMs.present ? data.createdMs.value : this.createdMs,
      uploadedSeq: data.uploadedSeq.present
          ? data.uploadedSeq.value
          : this.uploadedSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxRow(')
          ..write('id: $id, ')
          ..write('opJson: $opJson, ')
          ..write('hlc: $hlc, ')
          ..write('createdMs: $createdMs, ')
          ..write('uploadedSeq: $uploadedSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, opJson, hlc, createdMs, uploadedSeq);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxRow &&
          other.id == this.id &&
          other.opJson == this.opJson &&
          other.hlc == this.hlc &&
          other.createdMs == this.createdMs &&
          other.uploadedSeq == this.uploadedSeq);
}

class OutboxCompanion extends UpdateCompanion<OutboxRow> {
  final Value<int> id;
  final Value<String> opJson;
  final Value<String> hlc;
  final Value<int> createdMs;
  final Value<int?> uploadedSeq;
  const OutboxCompanion({
    this.id = const Value.absent(),
    this.opJson = const Value.absent(),
    this.hlc = const Value.absent(),
    this.createdMs = const Value.absent(),
    this.uploadedSeq = const Value.absent(),
  });
  OutboxCompanion.insert({
    this.id = const Value.absent(),
    required String opJson,
    required String hlc,
    required int createdMs,
    this.uploadedSeq = const Value.absent(),
  }) : opJson = Value(opJson),
       hlc = Value(hlc),
       createdMs = Value(createdMs);
  static Insertable<OutboxRow> custom({
    Expression<int>? id,
    Expression<String>? opJson,
    Expression<String>? hlc,
    Expression<int>? createdMs,
    Expression<int>? uploadedSeq,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (opJson != null) 'op_json': opJson,
      if (hlc != null) 'hlc': hlc,
      if (createdMs != null) 'created_ms': createdMs,
      if (uploadedSeq != null) 'uploaded_seq': uploadedSeq,
    });
  }

  OutboxCompanion copyWith({
    Value<int>? id,
    Value<String>? opJson,
    Value<String>? hlc,
    Value<int>? createdMs,
    Value<int?>? uploadedSeq,
  }) {
    return OutboxCompanion(
      id: id ?? this.id,
      opJson: opJson ?? this.opJson,
      hlc: hlc ?? this.hlc,
      createdMs: createdMs ?? this.createdMs,
      uploadedSeq: uploadedSeq ?? this.uploadedSeq,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (opJson.present) {
      map['op_json'] = Variable<String>(opJson.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (createdMs.present) {
      map['created_ms'] = Variable<int>(createdMs.value);
    }
    if (uploadedSeq.present) {
      map['uploaded_seq'] = Variable<int>(uploadedSeq.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutboxCompanion(')
          ..write('id: $id, ')
          ..write('opJson: $opJson, ')
          ..write('hlc: $hlc, ')
          ..write('createdMs: $createdMs, ')
          ..write('uploadedSeq: $uploadedSeq')
          ..write(')'))
        .toString();
  }
}

class $KvTable extends Kv with TableInfo<$KvTable, KvRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $KvTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'kv';
  @override
  VerificationContext validateIntegrity(
    Insertable<KvRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  KvRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return KvRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $KvTable createAlias(String alias) {
    return $KvTable(attachedDatabase, alias);
  }
}

class KvRow extends DataClass implements Insertable<KvRow> {
  final String key;
  final String value;
  const KvRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  KvCompanion toCompanion(bool nullToAbsent) {
    return KvCompanion(key: Value(key), value: Value(value));
  }

  factory KvRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return KvRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  KvRow copyWith({String? key, String? value}) =>
      KvRow(key: key ?? this.key, value: value ?? this.value);
  KvRow copyWithCompanion(KvCompanion data) {
    return KvRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('KvRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KvRow && other.key == this.key && other.value == this.value);
}

class KvCompanion extends UpdateCompanion<KvRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const KvCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  KvCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<KvRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  KvCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return KvCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('KvCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $UploadQueueTable extends UploadQueue
    with TableInfo<$UploadQueueTable, UploadQueueRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UploadQueueTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _sourceKindMeta = const VerificationMeta(
    'sourceKind',
  );
  @override
  late final GeneratedColumn<String> sourceKind = GeneratedColumn<String>(
    'source_kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceIdMeta = const VerificationMeta(
    'sourceId',
  );
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta(
    'sizeBytes',
  );
  @override
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _collectionIdMeta = const VerificationMeta(
    'collectionId',
  );
  @override
  late final GeneratedColumn<String> collectionId = GeneratedColumn<String>(
    'collection_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  static const VerificationMeta _attemptsMeta = const VerificationMeta(
    'attempts',
  );
  @override
  late final GeneratedColumn<int> attempts = GeneratedColumn<int>(
    'attempts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fileIdMeta = const VerificationMeta('fileId');
  @override
  late final GeneratedColumn<String> fileId = GeneratedColumn<String>(
    'file_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tempPathMeta = const VerificationMeta(
    'tempPath',
  );
  @override
  late final GeneratedColumn<String> tempPath = GeneratedColumn<String>(
    'temp_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _multipartUploadIdMeta = const VerificationMeta(
    'multipartUploadId',
  );
  @override
  late final GeneratedColumn<String> multipartUploadId =
      GeneratedColumn<String>(
        'multipart_upload_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _partsJsonMeta = const VerificationMeta(
    'partsJson',
  );
  @override
  late final GeneratedColumn<String> partsJson = GeneratedColumn<String>(
    'parts_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdMsMeta = const VerificationMeta(
    'createdMs',
  );
  @override
  late final GeneratedColumn<int> createdMs = GeneratedColumn<int>(
    'created_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedMsMeta = const VerificationMeta(
    'updatedMs',
  );
  @override
  late final GeneratedColumn<int> updatedMs = GeneratedColumn<int>(
    'updated_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _preparedMsMeta = const VerificationMeta(
    'preparedMs',
  );
  @override
  late final GeneratedColumn<int> preparedMs = GeneratedColumn<int>(
    'prepared_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _captureMsMeta = const VerificationMeta(
    'captureMs',
  );
  @override
  late final GeneratedColumn<int> captureMs = GeneratedColumn<int>(
    'capture_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tzOffsetMinMeta = const VerificationMeta(
    'tzOffsetMin',
  );
  @override
  late final GeneratedColumn<int> tzOffsetMin = GeneratedColumn<int>(
    'tz_offset_min',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _widthMeta = const VerificationMeta('width');
  @override
  late final GeneratedColumn<int> width = GeneratedColumn<int>(
    'width',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _heightMeta = const VerificationMeta('height');
  @override
  late final GeneratedColumn<int> height = GeneratedColumn<int>(
    'height',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mediaKindMeta = const VerificationMeta(
    'mediaKind',
  );
  @override
  late final GeneratedColumn<String> mediaKind = GeneratedColumn<String>(
    'media_kind',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _durationMsMeta = const VerificationMeta(
    'durationMs',
  );
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mimeMeta = const VerificationMeta('mime');
  @override
  late final GeneratedColumn<String> mime = GeneratedColumn<String>(
    'mime',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _captureSourceMeta = const VerificationMeta(
    'captureSource',
  );
  @override
  late final GeneratedColumn<String> captureSource = GeneratedColumn<String>(
    'capture_source',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _previewHiddenMeta = const VerificationMeta(
    'previewHidden',
  );
  @override
  late final GeneratedColumn<bool> previewHidden = GeneratedColumn<bool>(
    'preview_hidden',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("preview_hidden" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _operationIdMeta = const VerificationMeta(
    'operationId',
  );
  @override
  late final GeneratedColumn<int> operationId = GeneratedColumn<int>(
    'operation_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sourceKind,
    sourceId,
    displayName,
    sizeBytes,
    collectionId,
    status,
    attempts,
    lastError,
    fileId,
    tempPath,
    multipartUploadId,
    partsJson,
    createdMs,
    updatedMs,
    preparedMs,
    captureMs,
    tzOffsetMin,
    width,
    height,
    mediaKind,
    durationMs,
    mime,
    captureSource,
    previewHidden,
    operationId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'upload_queue';
  @override
  VerificationContext validateIntegrity(
    Insertable<UploadQueueRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('source_kind')) {
      context.handle(
        _sourceKindMeta,
        sourceKind.isAcceptableOrUnknown(data['source_kind']!, _sourceKindMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceKindMeta);
    }
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    }
    if (data.containsKey('collection_id')) {
      context.handle(
        _collectionIdMeta,
        collectionId.isAcceptableOrUnknown(
          data['collection_id']!,
          _collectionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_collectionIdMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('attempts')) {
      context.handle(
        _attemptsMeta,
        attempts.isAcceptableOrUnknown(data['attempts']!, _attemptsMeta),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    if (data.containsKey('file_id')) {
      context.handle(
        _fileIdMeta,
        fileId.isAcceptableOrUnknown(data['file_id']!, _fileIdMeta),
      );
    }
    if (data.containsKey('temp_path')) {
      context.handle(
        _tempPathMeta,
        tempPath.isAcceptableOrUnknown(data['temp_path']!, _tempPathMeta),
      );
    }
    if (data.containsKey('multipart_upload_id')) {
      context.handle(
        _multipartUploadIdMeta,
        multipartUploadId.isAcceptableOrUnknown(
          data['multipart_upload_id']!,
          _multipartUploadIdMeta,
        ),
      );
    }
    if (data.containsKey('parts_json')) {
      context.handle(
        _partsJsonMeta,
        partsJson.isAcceptableOrUnknown(data['parts_json']!, _partsJsonMeta),
      );
    }
    if (data.containsKey('created_ms')) {
      context.handle(
        _createdMsMeta,
        createdMs.isAcceptableOrUnknown(data['created_ms']!, _createdMsMeta),
      );
    } else if (isInserting) {
      context.missing(_createdMsMeta);
    }
    if (data.containsKey('updated_ms')) {
      context.handle(
        _updatedMsMeta,
        updatedMs.isAcceptableOrUnknown(data['updated_ms']!, _updatedMsMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedMsMeta);
    }
    if (data.containsKey('prepared_ms')) {
      context.handle(
        _preparedMsMeta,
        preparedMs.isAcceptableOrUnknown(data['prepared_ms']!, _preparedMsMeta),
      );
    }
    if (data.containsKey('capture_ms')) {
      context.handle(
        _captureMsMeta,
        captureMs.isAcceptableOrUnknown(data['capture_ms']!, _captureMsMeta),
      );
    }
    if (data.containsKey('tz_offset_min')) {
      context.handle(
        _tzOffsetMinMeta,
        tzOffsetMin.isAcceptableOrUnknown(
          data['tz_offset_min']!,
          _tzOffsetMinMeta,
        ),
      );
    }
    if (data.containsKey('width')) {
      context.handle(
        _widthMeta,
        width.isAcceptableOrUnknown(data['width']!, _widthMeta),
      );
    }
    if (data.containsKey('height')) {
      context.handle(
        _heightMeta,
        height.isAcceptableOrUnknown(data['height']!, _heightMeta),
      );
    }
    if (data.containsKey('media_kind')) {
      context.handle(
        _mediaKindMeta,
        mediaKind.isAcceptableOrUnknown(data['media_kind']!, _mediaKindMeta),
      );
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    }
    if (data.containsKey('mime')) {
      context.handle(
        _mimeMeta,
        mime.isAcceptableOrUnknown(data['mime']!, _mimeMeta),
      );
    }
    if (data.containsKey('capture_source')) {
      context.handle(
        _captureSourceMeta,
        captureSource.isAcceptableOrUnknown(
          data['capture_source']!,
          _captureSourceMeta,
        ),
      );
    }
    if (data.containsKey('preview_hidden')) {
      context.handle(
        _previewHiddenMeta,
        previewHidden.isAcceptableOrUnknown(
          data['preview_hidden']!,
          _previewHiddenMeta,
        ),
      );
    }
    if (data.containsKey('operation_id')) {
      context.handle(
        _operationIdMeta,
        operationId.isAcceptableOrUnknown(
          data['operation_id']!,
          _operationIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UploadQueueRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UploadQueueRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      sourceKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_kind'],
      )!,
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_id'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      )!,
      collectionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}collection_id'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      attempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempts'],
      )!,
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
      fileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_id'],
      ),
      tempPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}temp_path'],
      ),
      multipartUploadId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}multipart_upload_id'],
      ),
      partsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parts_json'],
      ),
      createdMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_ms'],
      )!,
      updatedMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_ms'],
      )!,
      preparedMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}prepared_ms'],
      ),
      captureMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}capture_ms'],
      ),
      tzOffsetMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tz_offset_min'],
      ),
      width: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}width'],
      ),
      height: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}height'],
      ),
      mediaKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_kind'],
      ),
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      ),
      mime: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mime'],
      ),
      captureSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}capture_source'],
      ),
      previewHidden: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}preview_hidden'],
      )!,
      operationId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}operation_id'],
      ),
    );
  }

  @override
  $UploadQueueTable createAlias(String alias) {
    return $UploadQueueTable(attachedDatabase, alias);
  }
}

class UploadQueueRow extends DataClass implements Insertable<UploadQueueRow> {
  final int id;

  /// `android_asset`, `macos_file` or `seed`.
  final String sourceKind;
  final String sourceId;
  final String displayName;
  final int sizeBytes;
  final String collectionId;

  /// `pending|hashing|encrypting|uploading|done|duplicate|failed`.
  final String status;
  final int attempts;
  final String? lastError;
  final String? fileId;
  final String? tempPath;
  final String? multipartUploadId;
  final String? partsJson;
  final int createdMs;
  final int updatedMs;

  /// When the read happened; null until then.
  final int? preparedMs;
  final int? captureMs;
  final int? tzOffsetMin;
  final int? width;
  final int? height;

  /// `image|video|raw|unknown`.
  final String? mediaKind;
  final int? durationMs;
  final String? mime;

  /// A `CaptureSource` name, or `unread` when the item could not be read and
  /// the date above is the queue time.
  final String? captureSource;

  /// A file that will hide behind another once uploaded, so it stays out of
  /// the grids while it waits as well.
  final bool previewHidden;

  /// The import this row belongs to. Local to this device, like the row.
  final int? operationId;
  const UploadQueueRow({
    required this.id,
    required this.sourceKind,
    required this.sourceId,
    required this.displayName,
    required this.sizeBytes,
    required this.collectionId,
    required this.status,
    required this.attempts,
    this.lastError,
    this.fileId,
    this.tempPath,
    this.multipartUploadId,
    this.partsJson,
    required this.createdMs,
    required this.updatedMs,
    this.preparedMs,
    this.captureMs,
    this.tzOffsetMin,
    this.width,
    this.height,
    this.mediaKind,
    this.durationMs,
    this.mime,
    this.captureSource,
    required this.previewHidden,
    this.operationId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['source_kind'] = Variable<String>(sourceKind);
    map['source_id'] = Variable<String>(sourceId);
    map['display_name'] = Variable<String>(displayName);
    map['size_bytes'] = Variable<int>(sizeBytes);
    map['collection_id'] = Variable<String>(collectionId);
    map['status'] = Variable<String>(status);
    map['attempts'] = Variable<int>(attempts);
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    if (!nullToAbsent || fileId != null) {
      map['file_id'] = Variable<String>(fileId);
    }
    if (!nullToAbsent || tempPath != null) {
      map['temp_path'] = Variable<String>(tempPath);
    }
    if (!nullToAbsent || multipartUploadId != null) {
      map['multipart_upload_id'] = Variable<String>(multipartUploadId);
    }
    if (!nullToAbsent || partsJson != null) {
      map['parts_json'] = Variable<String>(partsJson);
    }
    map['created_ms'] = Variable<int>(createdMs);
    map['updated_ms'] = Variable<int>(updatedMs);
    if (!nullToAbsent || preparedMs != null) {
      map['prepared_ms'] = Variable<int>(preparedMs);
    }
    if (!nullToAbsent || captureMs != null) {
      map['capture_ms'] = Variable<int>(captureMs);
    }
    if (!nullToAbsent || tzOffsetMin != null) {
      map['tz_offset_min'] = Variable<int>(tzOffsetMin);
    }
    if (!nullToAbsent || width != null) {
      map['width'] = Variable<int>(width);
    }
    if (!nullToAbsent || height != null) {
      map['height'] = Variable<int>(height);
    }
    if (!nullToAbsent || mediaKind != null) {
      map['media_kind'] = Variable<String>(mediaKind);
    }
    if (!nullToAbsent || durationMs != null) {
      map['duration_ms'] = Variable<int>(durationMs);
    }
    if (!nullToAbsent || mime != null) {
      map['mime'] = Variable<String>(mime);
    }
    if (!nullToAbsent || captureSource != null) {
      map['capture_source'] = Variable<String>(captureSource);
    }
    map['preview_hidden'] = Variable<bool>(previewHidden);
    if (!nullToAbsent || operationId != null) {
      map['operation_id'] = Variable<int>(operationId);
    }
    return map;
  }

  UploadQueueCompanion toCompanion(bool nullToAbsent) {
    return UploadQueueCompanion(
      id: Value(id),
      sourceKind: Value(sourceKind),
      sourceId: Value(sourceId),
      displayName: Value(displayName),
      sizeBytes: Value(sizeBytes),
      collectionId: Value(collectionId),
      status: Value(status),
      attempts: Value(attempts),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
      fileId: fileId == null && nullToAbsent
          ? const Value.absent()
          : Value(fileId),
      tempPath: tempPath == null && nullToAbsent
          ? const Value.absent()
          : Value(tempPath),
      multipartUploadId: multipartUploadId == null && nullToAbsent
          ? const Value.absent()
          : Value(multipartUploadId),
      partsJson: partsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(partsJson),
      createdMs: Value(createdMs),
      updatedMs: Value(updatedMs),
      preparedMs: preparedMs == null && nullToAbsent
          ? const Value.absent()
          : Value(preparedMs),
      captureMs: captureMs == null && nullToAbsent
          ? const Value.absent()
          : Value(captureMs),
      tzOffsetMin: tzOffsetMin == null && nullToAbsent
          ? const Value.absent()
          : Value(tzOffsetMin),
      width: width == null && nullToAbsent
          ? const Value.absent()
          : Value(width),
      height: height == null && nullToAbsent
          ? const Value.absent()
          : Value(height),
      mediaKind: mediaKind == null && nullToAbsent
          ? const Value.absent()
          : Value(mediaKind),
      durationMs: durationMs == null && nullToAbsent
          ? const Value.absent()
          : Value(durationMs),
      mime: mime == null && nullToAbsent ? const Value.absent() : Value(mime),
      captureSource: captureSource == null && nullToAbsent
          ? const Value.absent()
          : Value(captureSource),
      previewHidden: Value(previewHidden),
      operationId: operationId == null && nullToAbsent
          ? const Value.absent()
          : Value(operationId),
    );
  }

  factory UploadQueueRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UploadQueueRow(
      id: serializer.fromJson<int>(json['id']),
      sourceKind: serializer.fromJson<String>(json['sourceKind']),
      sourceId: serializer.fromJson<String>(json['sourceId']),
      displayName: serializer.fromJson<String>(json['displayName']),
      sizeBytes: serializer.fromJson<int>(json['sizeBytes']),
      collectionId: serializer.fromJson<String>(json['collectionId']),
      status: serializer.fromJson<String>(json['status']),
      attempts: serializer.fromJson<int>(json['attempts']),
      lastError: serializer.fromJson<String?>(json['lastError']),
      fileId: serializer.fromJson<String?>(json['fileId']),
      tempPath: serializer.fromJson<String?>(json['tempPath']),
      multipartUploadId: serializer.fromJson<String?>(
        json['multipartUploadId'],
      ),
      partsJson: serializer.fromJson<String?>(json['partsJson']),
      createdMs: serializer.fromJson<int>(json['createdMs']),
      updatedMs: serializer.fromJson<int>(json['updatedMs']),
      preparedMs: serializer.fromJson<int?>(json['preparedMs']),
      captureMs: serializer.fromJson<int?>(json['captureMs']),
      tzOffsetMin: serializer.fromJson<int?>(json['tzOffsetMin']),
      width: serializer.fromJson<int?>(json['width']),
      height: serializer.fromJson<int?>(json['height']),
      mediaKind: serializer.fromJson<String?>(json['mediaKind']),
      durationMs: serializer.fromJson<int?>(json['durationMs']),
      mime: serializer.fromJson<String?>(json['mime']),
      captureSource: serializer.fromJson<String?>(json['captureSource']),
      previewHidden: serializer.fromJson<bool>(json['previewHidden']),
      operationId: serializer.fromJson<int?>(json['operationId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'sourceKind': serializer.toJson<String>(sourceKind),
      'sourceId': serializer.toJson<String>(sourceId),
      'displayName': serializer.toJson<String>(displayName),
      'sizeBytes': serializer.toJson<int>(sizeBytes),
      'collectionId': serializer.toJson<String>(collectionId),
      'status': serializer.toJson<String>(status),
      'attempts': serializer.toJson<int>(attempts),
      'lastError': serializer.toJson<String?>(lastError),
      'fileId': serializer.toJson<String?>(fileId),
      'tempPath': serializer.toJson<String?>(tempPath),
      'multipartUploadId': serializer.toJson<String?>(multipartUploadId),
      'partsJson': serializer.toJson<String?>(partsJson),
      'createdMs': serializer.toJson<int>(createdMs),
      'updatedMs': serializer.toJson<int>(updatedMs),
      'preparedMs': serializer.toJson<int?>(preparedMs),
      'captureMs': serializer.toJson<int?>(captureMs),
      'tzOffsetMin': serializer.toJson<int?>(tzOffsetMin),
      'width': serializer.toJson<int?>(width),
      'height': serializer.toJson<int?>(height),
      'mediaKind': serializer.toJson<String?>(mediaKind),
      'durationMs': serializer.toJson<int?>(durationMs),
      'mime': serializer.toJson<String?>(mime),
      'captureSource': serializer.toJson<String?>(captureSource),
      'previewHidden': serializer.toJson<bool>(previewHidden),
      'operationId': serializer.toJson<int?>(operationId),
    };
  }

  UploadQueueRow copyWith({
    int? id,
    String? sourceKind,
    String? sourceId,
    String? displayName,
    int? sizeBytes,
    String? collectionId,
    String? status,
    int? attempts,
    Value<String?> lastError = const Value.absent(),
    Value<String?> fileId = const Value.absent(),
    Value<String?> tempPath = const Value.absent(),
    Value<String?> multipartUploadId = const Value.absent(),
    Value<String?> partsJson = const Value.absent(),
    int? createdMs,
    int? updatedMs,
    Value<int?> preparedMs = const Value.absent(),
    Value<int?> captureMs = const Value.absent(),
    Value<int?> tzOffsetMin = const Value.absent(),
    Value<int?> width = const Value.absent(),
    Value<int?> height = const Value.absent(),
    Value<String?> mediaKind = const Value.absent(),
    Value<int?> durationMs = const Value.absent(),
    Value<String?> mime = const Value.absent(),
    Value<String?> captureSource = const Value.absent(),
    bool? previewHidden,
    Value<int?> operationId = const Value.absent(),
  }) => UploadQueueRow(
    id: id ?? this.id,
    sourceKind: sourceKind ?? this.sourceKind,
    sourceId: sourceId ?? this.sourceId,
    displayName: displayName ?? this.displayName,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    collectionId: collectionId ?? this.collectionId,
    status: status ?? this.status,
    attempts: attempts ?? this.attempts,
    lastError: lastError.present ? lastError.value : this.lastError,
    fileId: fileId.present ? fileId.value : this.fileId,
    tempPath: tempPath.present ? tempPath.value : this.tempPath,
    multipartUploadId: multipartUploadId.present
        ? multipartUploadId.value
        : this.multipartUploadId,
    partsJson: partsJson.present ? partsJson.value : this.partsJson,
    createdMs: createdMs ?? this.createdMs,
    updatedMs: updatedMs ?? this.updatedMs,
    preparedMs: preparedMs.present ? preparedMs.value : this.preparedMs,
    captureMs: captureMs.present ? captureMs.value : this.captureMs,
    tzOffsetMin: tzOffsetMin.present ? tzOffsetMin.value : this.tzOffsetMin,
    width: width.present ? width.value : this.width,
    height: height.present ? height.value : this.height,
    mediaKind: mediaKind.present ? mediaKind.value : this.mediaKind,
    durationMs: durationMs.present ? durationMs.value : this.durationMs,
    mime: mime.present ? mime.value : this.mime,
    captureSource: captureSource.present
        ? captureSource.value
        : this.captureSource,
    previewHidden: previewHidden ?? this.previewHidden,
    operationId: operationId.present ? operationId.value : this.operationId,
  );
  UploadQueueRow copyWithCompanion(UploadQueueCompanion data) {
    return UploadQueueRow(
      id: data.id.present ? data.id.value : this.id,
      sourceKind: data.sourceKind.present
          ? data.sourceKind.value
          : this.sourceKind,
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      collectionId: data.collectionId.present
          ? data.collectionId.value
          : this.collectionId,
      status: data.status.present ? data.status.value : this.status,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
      fileId: data.fileId.present ? data.fileId.value : this.fileId,
      tempPath: data.tempPath.present ? data.tempPath.value : this.tempPath,
      multipartUploadId: data.multipartUploadId.present
          ? data.multipartUploadId.value
          : this.multipartUploadId,
      partsJson: data.partsJson.present ? data.partsJson.value : this.partsJson,
      createdMs: data.createdMs.present ? data.createdMs.value : this.createdMs,
      updatedMs: data.updatedMs.present ? data.updatedMs.value : this.updatedMs,
      preparedMs: data.preparedMs.present
          ? data.preparedMs.value
          : this.preparedMs,
      captureMs: data.captureMs.present ? data.captureMs.value : this.captureMs,
      tzOffsetMin: data.tzOffsetMin.present
          ? data.tzOffsetMin.value
          : this.tzOffsetMin,
      width: data.width.present ? data.width.value : this.width,
      height: data.height.present ? data.height.value : this.height,
      mediaKind: data.mediaKind.present ? data.mediaKind.value : this.mediaKind,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
      mime: data.mime.present ? data.mime.value : this.mime,
      captureSource: data.captureSource.present
          ? data.captureSource.value
          : this.captureSource,
      previewHidden: data.previewHidden.present
          ? data.previewHidden.value
          : this.previewHidden,
      operationId: data.operationId.present
          ? data.operationId.value
          : this.operationId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UploadQueueRow(')
          ..write('id: $id, ')
          ..write('sourceKind: $sourceKind, ')
          ..write('sourceId: $sourceId, ')
          ..write('displayName: $displayName, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('collectionId: $collectionId, ')
          ..write('status: $status, ')
          ..write('attempts: $attempts, ')
          ..write('lastError: $lastError, ')
          ..write('fileId: $fileId, ')
          ..write('tempPath: $tempPath, ')
          ..write('multipartUploadId: $multipartUploadId, ')
          ..write('partsJson: $partsJson, ')
          ..write('createdMs: $createdMs, ')
          ..write('updatedMs: $updatedMs, ')
          ..write('preparedMs: $preparedMs, ')
          ..write('captureMs: $captureMs, ')
          ..write('tzOffsetMin: $tzOffsetMin, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('mediaKind: $mediaKind, ')
          ..write('durationMs: $durationMs, ')
          ..write('mime: $mime, ')
          ..write('captureSource: $captureSource, ')
          ..write('previewHidden: $previewHidden, ')
          ..write('operationId: $operationId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    sourceKind,
    sourceId,
    displayName,
    sizeBytes,
    collectionId,
    status,
    attempts,
    lastError,
    fileId,
    tempPath,
    multipartUploadId,
    partsJson,
    createdMs,
    updatedMs,
    preparedMs,
    captureMs,
    tzOffsetMin,
    width,
    height,
    mediaKind,
    durationMs,
    mime,
    captureSource,
    previewHidden,
    operationId,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UploadQueueRow &&
          other.id == this.id &&
          other.sourceKind == this.sourceKind &&
          other.sourceId == this.sourceId &&
          other.displayName == this.displayName &&
          other.sizeBytes == this.sizeBytes &&
          other.collectionId == this.collectionId &&
          other.status == this.status &&
          other.attempts == this.attempts &&
          other.lastError == this.lastError &&
          other.fileId == this.fileId &&
          other.tempPath == this.tempPath &&
          other.multipartUploadId == this.multipartUploadId &&
          other.partsJson == this.partsJson &&
          other.createdMs == this.createdMs &&
          other.updatedMs == this.updatedMs &&
          other.preparedMs == this.preparedMs &&
          other.captureMs == this.captureMs &&
          other.tzOffsetMin == this.tzOffsetMin &&
          other.width == this.width &&
          other.height == this.height &&
          other.mediaKind == this.mediaKind &&
          other.durationMs == this.durationMs &&
          other.mime == this.mime &&
          other.captureSource == this.captureSource &&
          other.previewHidden == this.previewHidden &&
          other.operationId == this.operationId);
}

class UploadQueueCompanion extends UpdateCompanion<UploadQueueRow> {
  final Value<int> id;
  final Value<String> sourceKind;
  final Value<String> sourceId;
  final Value<String> displayName;
  final Value<int> sizeBytes;
  final Value<String> collectionId;
  final Value<String> status;
  final Value<int> attempts;
  final Value<String?> lastError;
  final Value<String?> fileId;
  final Value<String?> tempPath;
  final Value<String?> multipartUploadId;
  final Value<String?> partsJson;
  final Value<int> createdMs;
  final Value<int> updatedMs;
  final Value<int?> preparedMs;
  final Value<int?> captureMs;
  final Value<int?> tzOffsetMin;
  final Value<int?> width;
  final Value<int?> height;
  final Value<String?> mediaKind;
  final Value<int?> durationMs;
  final Value<String?> mime;
  final Value<String?> captureSource;
  final Value<bool> previewHidden;
  final Value<int?> operationId;
  const UploadQueueCompanion({
    this.id = const Value.absent(),
    this.sourceKind = const Value.absent(),
    this.sourceId = const Value.absent(),
    this.displayName = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.collectionId = const Value.absent(),
    this.status = const Value.absent(),
    this.attempts = const Value.absent(),
    this.lastError = const Value.absent(),
    this.fileId = const Value.absent(),
    this.tempPath = const Value.absent(),
    this.multipartUploadId = const Value.absent(),
    this.partsJson = const Value.absent(),
    this.createdMs = const Value.absent(),
    this.updatedMs = const Value.absent(),
    this.preparedMs = const Value.absent(),
    this.captureMs = const Value.absent(),
    this.tzOffsetMin = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.mediaKind = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.mime = const Value.absent(),
    this.captureSource = const Value.absent(),
    this.previewHidden = const Value.absent(),
    this.operationId = const Value.absent(),
  });
  UploadQueueCompanion.insert({
    this.id = const Value.absent(),
    required String sourceKind,
    required String sourceId,
    this.displayName = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    required String collectionId,
    this.status = const Value.absent(),
    this.attempts = const Value.absent(),
    this.lastError = const Value.absent(),
    this.fileId = const Value.absent(),
    this.tempPath = const Value.absent(),
    this.multipartUploadId = const Value.absent(),
    this.partsJson = const Value.absent(),
    required int createdMs,
    required int updatedMs,
    this.preparedMs = const Value.absent(),
    this.captureMs = const Value.absent(),
    this.tzOffsetMin = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.mediaKind = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.mime = const Value.absent(),
    this.captureSource = const Value.absent(),
    this.previewHidden = const Value.absent(),
    this.operationId = const Value.absent(),
  }) : sourceKind = Value(sourceKind),
       sourceId = Value(sourceId),
       collectionId = Value(collectionId),
       createdMs = Value(createdMs),
       updatedMs = Value(updatedMs);
  static Insertable<UploadQueueRow> custom({
    Expression<int>? id,
    Expression<String>? sourceKind,
    Expression<String>? sourceId,
    Expression<String>? displayName,
    Expression<int>? sizeBytes,
    Expression<String>? collectionId,
    Expression<String>? status,
    Expression<int>? attempts,
    Expression<String>? lastError,
    Expression<String>? fileId,
    Expression<String>? tempPath,
    Expression<String>? multipartUploadId,
    Expression<String>? partsJson,
    Expression<int>? createdMs,
    Expression<int>? updatedMs,
    Expression<int>? preparedMs,
    Expression<int>? captureMs,
    Expression<int>? tzOffsetMin,
    Expression<int>? width,
    Expression<int>? height,
    Expression<String>? mediaKind,
    Expression<int>? durationMs,
    Expression<String>? mime,
    Expression<String>? captureSource,
    Expression<bool>? previewHidden,
    Expression<int>? operationId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sourceKind != null) 'source_kind': sourceKind,
      if (sourceId != null) 'source_id': sourceId,
      if (displayName != null) 'display_name': displayName,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (collectionId != null) 'collection_id': collectionId,
      if (status != null) 'status': status,
      if (attempts != null) 'attempts': attempts,
      if (lastError != null) 'last_error': lastError,
      if (fileId != null) 'file_id': fileId,
      if (tempPath != null) 'temp_path': tempPath,
      if (multipartUploadId != null) 'multipart_upload_id': multipartUploadId,
      if (partsJson != null) 'parts_json': partsJson,
      if (createdMs != null) 'created_ms': createdMs,
      if (updatedMs != null) 'updated_ms': updatedMs,
      if (preparedMs != null) 'prepared_ms': preparedMs,
      if (captureMs != null) 'capture_ms': captureMs,
      if (tzOffsetMin != null) 'tz_offset_min': tzOffsetMin,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (mediaKind != null) 'media_kind': mediaKind,
      if (durationMs != null) 'duration_ms': durationMs,
      if (mime != null) 'mime': mime,
      if (captureSource != null) 'capture_source': captureSource,
      if (previewHidden != null) 'preview_hidden': previewHidden,
      if (operationId != null) 'operation_id': operationId,
    });
  }

  UploadQueueCompanion copyWith({
    Value<int>? id,
    Value<String>? sourceKind,
    Value<String>? sourceId,
    Value<String>? displayName,
    Value<int>? sizeBytes,
    Value<String>? collectionId,
    Value<String>? status,
    Value<int>? attempts,
    Value<String?>? lastError,
    Value<String?>? fileId,
    Value<String?>? tempPath,
    Value<String?>? multipartUploadId,
    Value<String?>? partsJson,
    Value<int>? createdMs,
    Value<int>? updatedMs,
    Value<int?>? preparedMs,
    Value<int?>? captureMs,
    Value<int?>? tzOffsetMin,
    Value<int?>? width,
    Value<int?>? height,
    Value<String?>? mediaKind,
    Value<int?>? durationMs,
    Value<String?>? mime,
    Value<String?>? captureSource,
    Value<bool>? previewHidden,
    Value<int?>? operationId,
  }) {
    return UploadQueueCompanion(
      id: id ?? this.id,
      sourceKind: sourceKind ?? this.sourceKind,
      sourceId: sourceId ?? this.sourceId,
      displayName: displayName ?? this.displayName,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      collectionId: collectionId ?? this.collectionId,
      status: status ?? this.status,
      attempts: attempts ?? this.attempts,
      lastError: lastError ?? this.lastError,
      fileId: fileId ?? this.fileId,
      tempPath: tempPath ?? this.tempPath,
      multipartUploadId: multipartUploadId ?? this.multipartUploadId,
      partsJson: partsJson ?? this.partsJson,
      createdMs: createdMs ?? this.createdMs,
      updatedMs: updatedMs ?? this.updatedMs,
      preparedMs: preparedMs ?? this.preparedMs,
      captureMs: captureMs ?? this.captureMs,
      tzOffsetMin: tzOffsetMin ?? this.tzOffsetMin,
      width: width ?? this.width,
      height: height ?? this.height,
      mediaKind: mediaKind ?? this.mediaKind,
      durationMs: durationMs ?? this.durationMs,
      mime: mime ?? this.mime,
      captureSource: captureSource ?? this.captureSource,
      previewHidden: previewHidden ?? this.previewHidden,
      operationId: operationId ?? this.operationId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (sourceKind.present) {
      map['source_kind'] = Variable<String>(sourceKind.value);
    }
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (collectionId.present) {
      map['collection_id'] = Variable<String>(collectionId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (fileId.present) {
      map['file_id'] = Variable<String>(fileId.value);
    }
    if (tempPath.present) {
      map['temp_path'] = Variable<String>(tempPath.value);
    }
    if (multipartUploadId.present) {
      map['multipart_upload_id'] = Variable<String>(multipartUploadId.value);
    }
    if (partsJson.present) {
      map['parts_json'] = Variable<String>(partsJson.value);
    }
    if (createdMs.present) {
      map['created_ms'] = Variable<int>(createdMs.value);
    }
    if (updatedMs.present) {
      map['updated_ms'] = Variable<int>(updatedMs.value);
    }
    if (preparedMs.present) {
      map['prepared_ms'] = Variable<int>(preparedMs.value);
    }
    if (captureMs.present) {
      map['capture_ms'] = Variable<int>(captureMs.value);
    }
    if (tzOffsetMin.present) {
      map['tz_offset_min'] = Variable<int>(tzOffsetMin.value);
    }
    if (width.present) {
      map['width'] = Variable<int>(width.value);
    }
    if (height.present) {
      map['height'] = Variable<int>(height.value);
    }
    if (mediaKind.present) {
      map['media_kind'] = Variable<String>(mediaKind.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (mime.present) {
      map['mime'] = Variable<String>(mime.value);
    }
    if (captureSource.present) {
      map['capture_source'] = Variable<String>(captureSource.value);
    }
    if (previewHidden.present) {
      map['preview_hidden'] = Variable<bool>(previewHidden.value);
    }
    if (operationId.present) {
      map['operation_id'] = Variable<int>(operationId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UploadQueueCompanion(')
          ..write('id: $id, ')
          ..write('sourceKind: $sourceKind, ')
          ..write('sourceId: $sourceId, ')
          ..write('displayName: $displayName, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('collectionId: $collectionId, ')
          ..write('status: $status, ')
          ..write('attempts: $attempts, ')
          ..write('lastError: $lastError, ')
          ..write('fileId: $fileId, ')
          ..write('tempPath: $tempPath, ')
          ..write('multipartUploadId: $multipartUploadId, ')
          ..write('partsJson: $partsJson, ')
          ..write('createdMs: $createdMs, ')
          ..write('updatedMs: $updatedMs, ')
          ..write('preparedMs: $preparedMs, ')
          ..write('captureMs: $captureMs, ')
          ..write('tzOffsetMin: $tzOffsetMin, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('mediaKind: $mediaKind, ')
          ..write('durationMs: $durationMs, ')
          ..write('mime: $mime, ')
          ..write('captureSource: $captureSource, ')
          ..write('previewHidden: $previewHidden, ')
          ..write('operationId: $operationId')
          ..write(')'))
        .toString();
  }
}

class $SourceItemsTable extends SourceItems
    with TableInfo<$SourceItemsTable, SourceItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SourceItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sourceKindMeta = const VerificationMeta(
    'sourceKind',
  );
  @override
  late final GeneratedColumn<String> sourceKind = GeneratedColumn<String>(
    'source_kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceIdMeta = const VerificationMeta(
    'sourceId',
  );
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentHashMeta = const VerificationMeta(
    'contentHash',
  );
  @override
  late final GeneratedColumn<String> contentHash = GeneratedColumn<String>(
    'content_hash',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fileIdMeta = const VerificationMeta('fileId');
  @override
  late final GeneratedColumn<String> fileId = GeneratedColumn<String>(
    'file_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _backedUpMsMeta = const VerificationMeta(
    'backedUpMs',
  );
  @override
  late final GeneratedColumn<int> backedUpMs = GeneratedColumn<int>(
    'backed_up_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _leftOutMeta = const VerificationMeta(
    'leftOut',
  );
  @override
  late final GeneratedColumn<String> leftOut = GeneratedColumn<String>(
    'left_out',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    sourceKind,
    sourceId,
    contentHash,
    fileId,
    backedUpMs,
    leftOut,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'source_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<SourceItemRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('source_kind')) {
      context.handle(
        _sourceKindMeta,
        sourceKind.isAcceptableOrUnknown(data['source_kind']!, _sourceKindMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceKindMeta);
    }
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('content_hash')) {
      context.handle(
        _contentHashMeta,
        contentHash.isAcceptableOrUnknown(
          data['content_hash']!,
          _contentHashMeta,
        ),
      );
    }
    if (data.containsKey('file_id')) {
      context.handle(
        _fileIdMeta,
        fileId.isAcceptableOrUnknown(data['file_id']!, _fileIdMeta),
      );
    }
    if (data.containsKey('backed_up_ms')) {
      context.handle(
        _backedUpMsMeta,
        backedUpMs.isAcceptableOrUnknown(
          data['backed_up_ms']!,
          _backedUpMsMeta,
        ),
      );
    }
    if (data.containsKey('left_out')) {
      context.handle(
        _leftOutMeta,
        leftOut.isAcceptableOrUnknown(data['left_out']!, _leftOutMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sourceKind, sourceId};
  @override
  SourceItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SourceItemRow(
      sourceKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_kind'],
      )!,
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_id'],
      )!,
      contentHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_hash'],
      ),
      fileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_id'],
      ),
      backedUpMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}backed_up_ms'],
      ),
      leftOut: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}left_out'],
      ),
    );
  }

  @override
  $SourceItemsTable createAlias(String alias) {
    return $SourceItemsTable(attachedDatabase, alias);
  }
}

class SourceItemRow extends DataClass implements Insertable<SourceItemRow> {
  final String sourceKind;
  final String sourceId;
  final String? contentHash;
  final String? fileId;
  final int? backedUpMs;

  /// Set when the item never went up and routine scans keep it out:
  /// `deleted` for content the library deleted for good, `review` for what
  /// the person left out when asked. Such a row has no [fileId]. An explicit
  /// import forgets the row and brings the item back.
  final String? leftOut;
  const SourceItemRow({
    required this.sourceKind,
    required this.sourceId,
    this.contentHash,
    this.fileId,
    this.backedUpMs,
    this.leftOut,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['source_kind'] = Variable<String>(sourceKind);
    map['source_id'] = Variable<String>(sourceId);
    if (!nullToAbsent || contentHash != null) {
      map['content_hash'] = Variable<String>(contentHash);
    }
    if (!nullToAbsent || fileId != null) {
      map['file_id'] = Variable<String>(fileId);
    }
    if (!nullToAbsent || backedUpMs != null) {
      map['backed_up_ms'] = Variable<int>(backedUpMs);
    }
    if (!nullToAbsent || leftOut != null) {
      map['left_out'] = Variable<String>(leftOut);
    }
    return map;
  }

  SourceItemsCompanion toCompanion(bool nullToAbsent) {
    return SourceItemsCompanion(
      sourceKind: Value(sourceKind),
      sourceId: Value(sourceId),
      contentHash: contentHash == null && nullToAbsent
          ? const Value.absent()
          : Value(contentHash),
      fileId: fileId == null && nullToAbsent
          ? const Value.absent()
          : Value(fileId),
      backedUpMs: backedUpMs == null && nullToAbsent
          ? const Value.absent()
          : Value(backedUpMs),
      leftOut: leftOut == null && nullToAbsent
          ? const Value.absent()
          : Value(leftOut),
    );
  }

  factory SourceItemRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SourceItemRow(
      sourceKind: serializer.fromJson<String>(json['sourceKind']),
      sourceId: serializer.fromJson<String>(json['sourceId']),
      contentHash: serializer.fromJson<String?>(json['contentHash']),
      fileId: serializer.fromJson<String?>(json['fileId']),
      backedUpMs: serializer.fromJson<int?>(json['backedUpMs']),
      leftOut: serializer.fromJson<String?>(json['leftOut']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sourceKind': serializer.toJson<String>(sourceKind),
      'sourceId': serializer.toJson<String>(sourceId),
      'contentHash': serializer.toJson<String?>(contentHash),
      'fileId': serializer.toJson<String?>(fileId),
      'backedUpMs': serializer.toJson<int?>(backedUpMs),
      'leftOut': serializer.toJson<String?>(leftOut),
    };
  }

  SourceItemRow copyWith({
    String? sourceKind,
    String? sourceId,
    Value<String?> contentHash = const Value.absent(),
    Value<String?> fileId = const Value.absent(),
    Value<int?> backedUpMs = const Value.absent(),
    Value<String?> leftOut = const Value.absent(),
  }) => SourceItemRow(
    sourceKind: sourceKind ?? this.sourceKind,
    sourceId: sourceId ?? this.sourceId,
    contentHash: contentHash.present ? contentHash.value : this.contentHash,
    fileId: fileId.present ? fileId.value : this.fileId,
    backedUpMs: backedUpMs.present ? backedUpMs.value : this.backedUpMs,
    leftOut: leftOut.present ? leftOut.value : this.leftOut,
  );
  SourceItemRow copyWithCompanion(SourceItemsCompanion data) {
    return SourceItemRow(
      sourceKind: data.sourceKind.present
          ? data.sourceKind.value
          : this.sourceKind,
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      contentHash: data.contentHash.present
          ? data.contentHash.value
          : this.contentHash,
      fileId: data.fileId.present ? data.fileId.value : this.fileId,
      backedUpMs: data.backedUpMs.present
          ? data.backedUpMs.value
          : this.backedUpMs,
      leftOut: data.leftOut.present ? data.leftOut.value : this.leftOut,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SourceItemRow(')
          ..write('sourceKind: $sourceKind, ')
          ..write('sourceId: $sourceId, ')
          ..write('contentHash: $contentHash, ')
          ..write('fileId: $fileId, ')
          ..write('backedUpMs: $backedUpMs, ')
          ..write('leftOut: $leftOut')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    sourceKind,
    sourceId,
    contentHash,
    fileId,
    backedUpMs,
    leftOut,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SourceItemRow &&
          other.sourceKind == this.sourceKind &&
          other.sourceId == this.sourceId &&
          other.contentHash == this.contentHash &&
          other.fileId == this.fileId &&
          other.backedUpMs == this.backedUpMs &&
          other.leftOut == this.leftOut);
}

class SourceItemsCompanion extends UpdateCompanion<SourceItemRow> {
  final Value<String> sourceKind;
  final Value<String> sourceId;
  final Value<String?> contentHash;
  final Value<String?> fileId;
  final Value<int?> backedUpMs;
  final Value<String?> leftOut;
  final Value<int> rowid;
  const SourceItemsCompanion({
    this.sourceKind = const Value.absent(),
    this.sourceId = const Value.absent(),
    this.contentHash = const Value.absent(),
    this.fileId = const Value.absent(),
    this.backedUpMs = const Value.absent(),
    this.leftOut = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SourceItemsCompanion.insert({
    required String sourceKind,
    required String sourceId,
    this.contentHash = const Value.absent(),
    this.fileId = const Value.absent(),
    this.backedUpMs = const Value.absent(),
    this.leftOut = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : sourceKind = Value(sourceKind),
       sourceId = Value(sourceId);
  static Insertable<SourceItemRow> custom({
    Expression<String>? sourceKind,
    Expression<String>? sourceId,
    Expression<String>? contentHash,
    Expression<String>? fileId,
    Expression<int>? backedUpMs,
    Expression<String>? leftOut,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sourceKind != null) 'source_kind': sourceKind,
      if (sourceId != null) 'source_id': sourceId,
      if (contentHash != null) 'content_hash': contentHash,
      if (fileId != null) 'file_id': fileId,
      if (backedUpMs != null) 'backed_up_ms': backedUpMs,
      if (leftOut != null) 'left_out': leftOut,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SourceItemsCompanion copyWith({
    Value<String>? sourceKind,
    Value<String>? sourceId,
    Value<String?>? contentHash,
    Value<String?>? fileId,
    Value<int?>? backedUpMs,
    Value<String?>? leftOut,
    Value<int>? rowid,
  }) {
    return SourceItemsCompanion(
      sourceKind: sourceKind ?? this.sourceKind,
      sourceId: sourceId ?? this.sourceId,
      contentHash: contentHash ?? this.contentHash,
      fileId: fileId ?? this.fileId,
      backedUpMs: backedUpMs ?? this.backedUpMs,
      leftOut: leftOut ?? this.leftOut,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sourceKind.present) {
      map['source_kind'] = Variable<String>(sourceKind.value);
    }
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (contentHash.present) {
      map['content_hash'] = Variable<String>(contentHash.value);
    }
    if (fileId.present) {
      map['file_id'] = Variable<String>(fileId.value);
    }
    if (backedUpMs.present) {
      map['backed_up_ms'] = Variable<int>(backedUpMs.value);
    }
    if (leftOut.present) {
      map['left_out'] = Variable<String>(leftOut.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SourceItemsCompanion(')
          ..write('sourceKind: $sourceKind, ')
          ..write('sourceId: $sourceId, ')
          ..write('contentHash: $contentHash, ')
          ..write('fileId: $fileId, ')
          ..write('backedUpMs: $backedUpMs, ')
          ..write('leftOut: $leftOut, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ThumbCacheTable extends ThumbCache
    with TableInfo<$ThumbCacheTable, ThumbCacheRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ThumbCacheTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _fileIdMeta = const VerificationMeta('fileId');
  @override
  late final GeneratedColumn<String> fileId = GeneratedColumn<String>(
    'file_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bytesMeta = const VerificationMeta('bytes');
  @override
  late final GeneratedColumn<int> bytes = GeneratedColumn<int>(
    'bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastAccessMsMeta = const VerificationMeta(
    'lastAccessMs',
  );
  @override
  late final GeneratedColumn<int> lastAccessMs = GeneratedColumn<int>(
    'last_access_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [fileId, kind, bytes, lastAccessMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'thumb_cache';
  @override
  VerificationContext validateIntegrity(
    Insertable<ThumbCacheRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('file_id')) {
      context.handle(
        _fileIdMeta,
        fileId.isAcceptableOrUnknown(data['file_id']!, _fileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_fileIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('bytes')) {
      context.handle(
        _bytesMeta,
        bytes.isAcceptableOrUnknown(data['bytes']!, _bytesMeta),
      );
    }
    if (data.containsKey('last_access_ms')) {
      context.handle(
        _lastAccessMsMeta,
        lastAccessMs.isAcceptableOrUnknown(
          data['last_access_ms']!,
          _lastAccessMsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {fileId, kind};
  @override
  ThumbCacheRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ThumbCacheRow(
      fileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      bytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bytes'],
      )!,
      lastAccessMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_access_ms'],
      )!,
    );
  }

  @override
  $ThumbCacheTable createAlias(String alias) {
    return $ThumbCacheTable(attachedDatabase, alias);
  }
}

class ThumbCacheRow extends DataClass implements Insertable<ThumbCacheRow> {
  final String fileId;

  /// `thumb_s` or `thumb_l`.
  final String kind;
  final int bytes;
  final int lastAccessMs;
  const ThumbCacheRow({
    required this.fileId,
    required this.kind,
    required this.bytes,
    required this.lastAccessMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['file_id'] = Variable<String>(fileId);
    map['kind'] = Variable<String>(kind);
    map['bytes'] = Variable<int>(bytes);
    map['last_access_ms'] = Variable<int>(lastAccessMs);
    return map;
  }

  ThumbCacheCompanion toCompanion(bool nullToAbsent) {
    return ThumbCacheCompanion(
      fileId: Value(fileId),
      kind: Value(kind),
      bytes: Value(bytes),
      lastAccessMs: Value(lastAccessMs),
    );
  }

  factory ThumbCacheRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ThumbCacheRow(
      fileId: serializer.fromJson<String>(json['fileId']),
      kind: serializer.fromJson<String>(json['kind']),
      bytes: serializer.fromJson<int>(json['bytes']),
      lastAccessMs: serializer.fromJson<int>(json['lastAccessMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'fileId': serializer.toJson<String>(fileId),
      'kind': serializer.toJson<String>(kind),
      'bytes': serializer.toJson<int>(bytes),
      'lastAccessMs': serializer.toJson<int>(lastAccessMs),
    };
  }

  ThumbCacheRow copyWith({
    String? fileId,
    String? kind,
    int? bytes,
    int? lastAccessMs,
  }) => ThumbCacheRow(
    fileId: fileId ?? this.fileId,
    kind: kind ?? this.kind,
    bytes: bytes ?? this.bytes,
    lastAccessMs: lastAccessMs ?? this.lastAccessMs,
  );
  ThumbCacheRow copyWithCompanion(ThumbCacheCompanion data) {
    return ThumbCacheRow(
      fileId: data.fileId.present ? data.fileId.value : this.fileId,
      kind: data.kind.present ? data.kind.value : this.kind,
      bytes: data.bytes.present ? data.bytes.value : this.bytes,
      lastAccessMs: data.lastAccessMs.present
          ? data.lastAccessMs.value
          : this.lastAccessMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ThumbCacheRow(')
          ..write('fileId: $fileId, ')
          ..write('kind: $kind, ')
          ..write('bytes: $bytes, ')
          ..write('lastAccessMs: $lastAccessMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(fileId, kind, bytes, lastAccessMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ThumbCacheRow &&
          other.fileId == this.fileId &&
          other.kind == this.kind &&
          other.bytes == this.bytes &&
          other.lastAccessMs == this.lastAccessMs);
}

class ThumbCacheCompanion extends UpdateCompanion<ThumbCacheRow> {
  final Value<String> fileId;
  final Value<String> kind;
  final Value<int> bytes;
  final Value<int> lastAccessMs;
  final Value<int> rowid;
  const ThumbCacheCompanion({
    this.fileId = const Value.absent(),
    this.kind = const Value.absent(),
    this.bytes = const Value.absent(),
    this.lastAccessMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ThumbCacheCompanion.insert({
    required String fileId,
    required String kind,
    this.bytes = const Value.absent(),
    this.lastAccessMs = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : fileId = Value(fileId),
       kind = Value(kind);
  static Insertable<ThumbCacheRow> custom({
    Expression<String>? fileId,
    Expression<String>? kind,
    Expression<int>? bytes,
    Expression<int>? lastAccessMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (fileId != null) 'file_id': fileId,
      if (kind != null) 'kind': kind,
      if (bytes != null) 'bytes': bytes,
      if (lastAccessMs != null) 'last_access_ms': lastAccessMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ThumbCacheCompanion copyWith({
    Value<String>? fileId,
    Value<String>? kind,
    Value<int>? bytes,
    Value<int>? lastAccessMs,
    Value<int>? rowid,
  }) {
    return ThumbCacheCompanion(
      fileId: fileId ?? this.fileId,
      kind: kind ?? this.kind,
      bytes: bytes ?? this.bytes,
      lastAccessMs: lastAccessMs ?? this.lastAccessMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (fileId.present) {
      map['file_id'] = Variable<String>(fileId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (bytes.present) {
      map['bytes'] = Variable<int>(bytes.value);
    }
    if (lastAccessMs.present) {
      map['last_access_ms'] = Variable<int>(lastAccessMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ThumbCacheCompanion(')
          ..write('fileId: $fileId, ')
          ..write('kind: $kind, ')
          ..write('bytes: $bytes, ')
          ..write('lastAccessMs: $lastAccessMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $UnknownOpsTable extends UnknownOps
    with TableInfo<$UnknownOpsTable, UnknownOpRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UnknownOpsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _opJsonMeta = const VerificationMeta('opJson');
  @override
  late final GeneratedColumn<String> opJson = GeneratedColumn<String>(
    'op_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [hlc, type, opJson];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'unknown_ops';
  @override
  VerificationContext validateIntegrity(
    Insertable<UnknownOpRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('op_json')) {
      context.handle(
        _opJsonMeta,
        opJson.isAcceptableOrUnknown(data['op_json']!, _opJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_opJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {hlc};
  @override
  UnknownOpRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UnknownOpRow(
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      opJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}op_json'],
      )!,
    );
  }

  @override
  $UnknownOpsTable createAlias(String alias) {
    return $UnknownOpsTable(attachedDatabase, alias);
  }
}

class UnknownOpRow extends DataClass implements Insertable<UnknownOpRow> {
  final String hlc;
  final String type;
  final String opJson;
  const UnknownOpRow({
    required this.hlc,
    required this.type,
    required this.opJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['hlc'] = Variable<String>(hlc);
    map['type'] = Variable<String>(type);
    map['op_json'] = Variable<String>(opJson);
    return map;
  }

  UnknownOpsCompanion toCompanion(bool nullToAbsent) {
    return UnknownOpsCompanion(
      hlc: Value(hlc),
      type: Value(type),
      opJson: Value(opJson),
    );
  }

  factory UnknownOpRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UnknownOpRow(
      hlc: serializer.fromJson<String>(json['hlc']),
      type: serializer.fromJson<String>(json['type']),
      opJson: serializer.fromJson<String>(json['opJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'hlc': serializer.toJson<String>(hlc),
      'type': serializer.toJson<String>(type),
      'opJson': serializer.toJson<String>(opJson),
    };
  }

  UnknownOpRow copyWith({String? hlc, String? type, String? opJson}) =>
      UnknownOpRow(
        hlc: hlc ?? this.hlc,
        type: type ?? this.type,
        opJson: opJson ?? this.opJson,
      );
  UnknownOpRow copyWithCompanion(UnknownOpsCompanion data) {
    return UnknownOpRow(
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      type: data.type.present ? data.type.value : this.type,
      opJson: data.opJson.present ? data.opJson.value : this.opJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UnknownOpRow(')
          ..write('hlc: $hlc, ')
          ..write('type: $type, ')
          ..write('opJson: $opJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(hlc, type, opJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UnknownOpRow &&
          other.hlc == this.hlc &&
          other.type == this.type &&
          other.opJson == this.opJson);
}

class UnknownOpsCompanion extends UpdateCompanion<UnknownOpRow> {
  final Value<String> hlc;
  final Value<String> type;
  final Value<String> opJson;
  final Value<int> rowid;
  const UnknownOpsCompanion({
    this.hlc = const Value.absent(),
    this.type = const Value.absent(),
    this.opJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UnknownOpsCompanion.insert({
    required String hlc,
    required String type,
    required String opJson,
    this.rowid = const Value.absent(),
  }) : hlc = Value(hlc),
       type = Value(type),
       opJson = Value(opJson);
  static Insertable<UnknownOpRow> custom({
    Expression<String>? hlc,
    Expression<String>? type,
    Expression<String>? opJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (hlc != null) 'hlc': hlc,
      if (type != null) 'type': type,
      if (opJson != null) 'op_json': opJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UnknownOpsCompanion copyWith({
    Value<String>? hlc,
    Value<String>? type,
    Value<String>? opJson,
    Value<int>? rowid,
  }) {
    return UnknownOpsCompanion(
      hlc: hlc ?? this.hlc,
      type: type ?? this.type,
      opJson: opJson ?? this.opJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (opJson.present) {
      map['op_json'] = Variable<String>(opJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UnknownOpsCompanion(')
          ..write('hlc: $hlc, ')
          ..write('type: $type, ')
          ..write('opJson: $opJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LibrarySettingRowsTable extends LibrarySettingRows
    with TableInfo<$LibrarySettingRowsTable, LibrarySettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LibrarySettingRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [key, value, hlc];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'library_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<LibrarySettingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  LibrarySettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LibrarySettingRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
    );
  }

  @override
  $LibrarySettingRowsTable createAlias(String alias) {
    return $LibrarySettingRowsTable(attachedDatabase, alias);
  }
}

class LibrarySettingRow extends DataClass
    implements Insertable<LibrarySettingRow> {
  final String key;
  final String value;
  final String hlc;
  const LibrarySettingRow({
    required this.key,
    required this.value,
    required this.hlc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    map['hlc'] = Variable<String>(hlc);
    return map;
  }

  LibrarySettingRowsCompanion toCompanion(bool nullToAbsent) {
    return LibrarySettingRowsCompanion(
      key: Value(key),
      value: Value(value),
      hlc: Value(hlc),
    );
  }

  factory LibrarySettingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LibrarySettingRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
      hlc: serializer.fromJson<String>(json['hlc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
      'hlc': serializer.toJson<String>(hlc),
    };
  }

  LibrarySettingRow copyWith({String? key, String? value, String? hlc}) =>
      LibrarySettingRow(
        key: key ?? this.key,
        value: value ?? this.value,
        hlc: hlc ?? this.hlc,
      );
  LibrarySettingRow copyWithCompanion(LibrarySettingRowsCompanion data) {
    return LibrarySettingRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LibrarySettingRow(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('hlc: $hlc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value, hlc);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LibrarySettingRow &&
          other.key == this.key &&
          other.value == this.value &&
          other.hlc == this.hlc);
}

class LibrarySettingRowsCompanion extends UpdateCompanion<LibrarySettingRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<String> hlc;
  final Value<int> rowid;
  const LibrarySettingRowsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.hlc = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LibrarySettingRowsCompanion.insert({
    required String key,
    required String value,
    this.hlc = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<LibrarySettingRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<String>? hlc,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (hlc != null) 'hlc': hlc,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LibrarySettingRowsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<String>? hlc,
    Value<int>? rowid,
  }) {
    return LibrarySettingRowsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      hlc: hlc ?? this.hlc,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LibrarySettingRowsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('hlc: $hlc, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FacesTable extends Faces with TableInfo<$FacesTable, FaceRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FacesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fileIdMeta = const VerificationMeta('fileId');
  @override
  late final GeneratedColumn<String> fileId = GeneratedColumn<String>(
    'file_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _xMeta = const VerificationMeta('x');
  @override
  late final GeneratedColumn<double> x = GeneratedColumn<double>(
    'x',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _yMeta = const VerificationMeta('y');
  @override
  late final GeneratedColumn<double> y = GeneratedColumn<double>(
    'y',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _wMeta = const VerificationMeta('w');
  @override
  late final GeneratedColumn<double> w = GeneratedColumn<double>(
    'w',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hMeta = const VerificationMeta('h');
  @override
  late final GeneratedColumn<double> h = GeneratedColumn<double>(
    'h',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _qualityMeta = const VerificationMeta(
    'quality',
  );
  @override
  late final GeneratedColumn<double> quality = GeneratedColumn<double>(
    'quality',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _vecMeta = const VerificationMeta('vec');
  @override
  late final GeneratedColumn<Uint8List> vec = GeneratedColumn<Uint8List>(
    'vec',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _clusterIdMeta = const VerificationMeta(
    'clusterId',
  );
  @override
  late final GeneratedColumn<int> clusterId = GeneratedColumn<int>(
    'cluster_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    fileId,
    version,
    x,
    y,
    w,
    h,
    quality,
    vec,
    clusterId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'faces';
  @override
  VerificationContext validateIntegrity(
    Insertable<FaceRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('file_id')) {
      context.handle(
        _fileIdMeta,
        fileId.isAcceptableOrUnknown(data['file_id']!, _fileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_fileIdMeta);
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('x')) {
      context.handle(_xMeta, x.isAcceptableOrUnknown(data['x']!, _xMeta));
    } else if (isInserting) {
      context.missing(_xMeta);
    }
    if (data.containsKey('y')) {
      context.handle(_yMeta, y.isAcceptableOrUnknown(data['y']!, _yMeta));
    } else if (isInserting) {
      context.missing(_yMeta);
    }
    if (data.containsKey('w')) {
      context.handle(_wMeta, w.isAcceptableOrUnknown(data['w']!, _wMeta));
    } else if (isInserting) {
      context.missing(_wMeta);
    }
    if (data.containsKey('h')) {
      context.handle(_hMeta, h.isAcceptableOrUnknown(data['h']!, _hMeta));
    } else if (isInserting) {
      context.missing(_hMeta);
    }
    if (data.containsKey('quality')) {
      context.handle(
        _qualityMeta,
        quality.isAcceptableOrUnknown(data['quality']!, _qualityMeta),
      );
    } else if (isInserting) {
      context.missing(_qualityMeta);
    }
    if (data.containsKey('vec')) {
      context.handle(
        _vecMeta,
        vec.isAcceptableOrUnknown(data['vec']!, _vecMeta),
      );
    } else if (isInserting) {
      context.missing(_vecMeta);
    }
    if (data.containsKey('cluster_id')) {
      context.handle(
        _clusterIdMeta,
        clusterId.isAcceptableOrUnknown(data['cluster_id']!, _clusterIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FaceRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FaceRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      fileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_id'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      x: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}x'],
      )!,
      y: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}y'],
      )!,
      w: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}w'],
      )!,
      h: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}h'],
      )!,
      quality: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}quality'],
      )!,
      vec: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}vec'],
      )!,
      clusterId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cluster_id'],
      ),
    );
  }

  @override
  $FacesTable createAlias(String alias) {
    return $FacesTable(attachedDatabase, alias);
  }
}

class FaceRow extends DataClass implements Insertable<FaceRow> {
  /// `<fileId>/<x>,<y>,<w>,<h>`, the box in thousandths of the image, so two
  /// devices that find the same face name it alike, see `faceIdOf`.
  final String id;
  final String fileId;

  /// Model version that produced [vec].
  final int version;

  /// The box as fractions of the image.
  final double x;
  final double y;
  final double w;
  final double h;
  final double quality;

  /// Little-endian float32, length one.
  final Uint8List vec;

  /// Local grouping; means nothing on another device. Null for a face too poor
  /// to cluster.
  final int? clusterId;
  const FaceRow({
    required this.id,
    required this.fileId,
    required this.version,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.quality,
    required this.vec,
    this.clusterId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['file_id'] = Variable<String>(fileId);
    map['version'] = Variable<int>(version);
    map['x'] = Variable<double>(x);
    map['y'] = Variable<double>(y);
    map['w'] = Variable<double>(w);
    map['h'] = Variable<double>(h);
    map['quality'] = Variable<double>(quality);
    map['vec'] = Variable<Uint8List>(vec);
    if (!nullToAbsent || clusterId != null) {
      map['cluster_id'] = Variable<int>(clusterId);
    }
    return map;
  }

  FacesCompanion toCompanion(bool nullToAbsent) {
    return FacesCompanion(
      id: Value(id),
      fileId: Value(fileId),
      version: Value(version),
      x: Value(x),
      y: Value(y),
      w: Value(w),
      h: Value(h),
      quality: Value(quality),
      vec: Value(vec),
      clusterId: clusterId == null && nullToAbsent
          ? const Value.absent()
          : Value(clusterId),
    );
  }

  factory FaceRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FaceRow(
      id: serializer.fromJson<String>(json['id']),
      fileId: serializer.fromJson<String>(json['fileId']),
      version: serializer.fromJson<int>(json['version']),
      x: serializer.fromJson<double>(json['x']),
      y: serializer.fromJson<double>(json['y']),
      w: serializer.fromJson<double>(json['w']),
      h: serializer.fromJson<double>(json['h']),
      quality: serializer.fromJson<double>(json['quality']),
      vec: serializer.fromJson<Uint8List>(json['vec']),
      clusterId: serializer.fromJson<int?>(json['clusterId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'fileId': serializer.toJson<String>(fileId),
      'version': serializer.toJson<int>(version),
      'x': serializer.toJson<double>(x),
      'y': serializer.toJson<double>(y),
      'w': serializer.toJson<double>(w),
      'h': serializer.toJson<double>(h),
      'quality': serializer.toJson<double>(quality),
      'vec': serializer.toJson<Uint8List>(vec),
      'clusterId': serializer.toJson<int?>(clusterId),
    };
  }

  FaceRow copyWith({
    String? id,
    String? fileId,
    int? version,
    double? x,
    double? y,
    double? w,
    double? h,
    double? quality,
    Uint8List? vec,
    Value<int?> clusterId = const Value.absent(),
  }) => FaceRow(
    id: id ?? this.id,
    fileId: fileId ?? this.fileId,
    version: version ?? this.version,
    x: x ?? this.x,
    y: y ?? this.y,
    w: w ?? this.w,
    h: h ?? this.h,
    quality: quality ?? this.quality,
    vec: vec ?? this.vec,
    clusterId: clusterId.present ? clusterId.value : this.clusterId,
  );
  FaceRow copyWithCompanion(FacesCompanion data) {
    return FaceRow(
      id: data.id.present ? data.id.value : this.id,
      fileId: data.fileId.present ? data.fileId.value : this.fileId,
      version: data.version.present ? data.version.value : this.version,
      x: data.x.present ? data.x.value : this.x,
      y: data.y.present ? data.y.value : this.y,
      w: data.w.present ? data.w.value : this.w,
      h: data.h.present ? data.h.value : this.h,
      quality: data.quality.present ? data.quality.value : this.quality,
      vec: data.vec.present ? data.vec.value : this.vec,
      clusterId: data.clusterId.present ? data.clusterId.value : this.clusterId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FaceRow(')
          ..write('id: $id, ')
          ..write('fileId: $fileId, ')
          ..write('version: $version, ')
          ..write('x: $x, ')
          ..write('y: $y, ')
          ..write('w: $w, ')
          ..write('h: $h, ')
          ..write('quality: $quality, ')
          ..write('vec: $vec, ')
          ..write('clusterId: $clusterId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    fileId,
    version,
    x,
    y,
    w,
    h,
    quality,
    $driftBlobEquality.hash(vec),
    clusterId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FaceRow &&
          other.id == this.id &&
          other.fileId == this.fileId &&
          other.version == this.version &&
          other.x == this.x &&
          other.y == this.y &&
          other.w == this.w &&
          other.h == this.h &&
          other.quality == this.quality &&
          $driftBlobEquality.equals(other.vec, this.vec) &&
          other.clusterId == this.clusterId);
}

class FacesCompanion extends UpdateCompanion<FaceRow> {
  final Value<String> id;
  final Value<String> fileId;
  final Value<int> version;
  final Value<double> x;
  final Value<double> y;
  final Value<double> w;
  final Value<double> h;
  final Value<double> quality;
  final Value<Uint8List> vec;
  final Value<int?> clusterId;
  final Value<int> rowid;
  const FacesCompanion({
    this.id = const Value.absent(),
    this.fileId = const Value.absent(),
    this.version = const Value.absent(),
    this.x = const Value.absent(),
    this.y = const Value.absent(),
    this.w = const Value.absent(),
    this.h = const Value.absent(),
    this.quality = const Value.absent(),
    this.vec = const Value.absent(),
    this.clusterId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FacesCompanion.insert({
    required String id,
    required String fileId,
    required int version,
    required double x,
    required double y,
    required double w,
    required double h,
    required double quality,
    required Uint8List vec,
    this.clusterId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       fileId = Value(fileId),
       version = Value(version),
       x = Value(x),
       y = Value(y),
       w = Value(w),
       h = Value(h),
       quality = Value(quality),
       vec = Value(vec);
  static Insertable<FaceRow> custom({
    Expression<String>? id,
    Expression<String>? fileId,
    Expression<int>? version,
    Expression<double>? x,
    Expression<double>? y,
    Expression<double>? w,
    Expression<double>? h,
    Expression<double>? quality,
    Expression<Uint8List>? vec,
    Expression<int>? clusterId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (fileId != null) 'file_id': fileId,
      if (version != null) 'version': version,
      if (x != null) 'x': x,
      if (y != null) 'y': y,
      if (w != null) 'w': w,
      if (h != null) 'h': h,
      if (quality != null) 'quality': quality,
      if (vec != null) 'vec': vec,
      if (clusterId != null) 'cluster_id': clusterId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FacesCompanion copyWith({
    Value<String>? id,
    Value<String>? fileId,
    Value<int>? version,
    Value<double>? x,
    Value<double>? y,
    Value<double>? w,
    Value<double>? h,
    Value<double>? quality,
    Value<Uint8List>? vec,
    Value<int?>? clusterId,
    Value<int>? rowid,
  }) {
    return FacesCompanion(
      id: id ?? this.id,
      fileId: fileId ?? this.fileId,
      version: version ?? this.version,
      x: x ?? this.x,
      y: y ?? this.y,
      w: w ?? this.w,
      h: h ?? this.h,
      quality: quality ?? this.quality,
      vec: vec ?? this.vec,
      clusterId: clusterId ?? this.clusterId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (fileId.present) {
      map['file_id'] = Variable<String>(fileId.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (x.present) {
      map['x'] = Variable<double>(x.value);
    }
    if (y.present) {
      map['y'] = Variable<double>(y.value);
    }
    if (w.present) {
      map['w'] = Variable<double>(w.value);
    }
    if (h.present) {
      map['h'] = Variable<double>(h.value);
    }
    if (quality.present) {
      map['quality'] = Variable<double>(quality.value);
    }
    if (vec.present) {
      map['vec'] = Variable<Uint8List>(vec.value);
    }
    if (clusterId.present) {
      map['cluster_id'] = Variable<int>(clusterId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FacesCompanion(')
          ..write('id: $id, ')
          ..write('fileId: $fileId, ')
          ..write('version: $version, ')
          ..write('x: $x, ')
          ..write('y: $y, ')
          ..write('w: $w, ')
          ..write('h: $h, ')
          ..write('quality: $quality, ')
          ..write('vec: $vec, ')
          ..write('clusterId: $clusterId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FaceScansTable extends FaceScans
    with TableInfo<$FaceScansTable, FaceScanRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FaceScansTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _fileIdMeta = const VerificationMeta('fileId');
  @override
  late final GeneratedColumn<String> fileId = GeneratedColumn<String>(
    'file_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _faceCountMeta = const VerificationMeta(
    'faceCount',
  );
  @override
  late final GeneratedColumn<int> faceCount = GeneratedColumn<int>(
    'face_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _shippedMeta = const VerificationMeta(
    'shipped',
  );
  @override
  late final GeneratedColumn<bool> shipped = GeneratedColumn<bool>(
    'shipped',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("shipped" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [fileId, version, faceCount, shipped];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'face_scans';
  @override
  VerificationContext validateIntegrity(
    Insertable<FaceScanRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('file_id')) {
      context.handle(
        _fileIdMeta,
        fileId.isAcceptableOrUnknown(data['file_id']!, _fileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_fileIdMeta);
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('face_count')) {
      context.handle(
        _faceCountMeta,
        faceCount.isAcceptableOrUnknown(data['face_count']!, _faceCountMeta),
      );
    } else if (isInserting) {
      context.missing(_faceCountMeta);
    }
    if (data.containsKey('shipped')) {
      context.handle(
        _shippedMeta,
        shipped.isAcceptableOrUnknown(data['shipped']!, _shippedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {fileId, version};
  @override
  FaceScanRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FaceScanRow(
      fileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_id'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      faceCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}face_count'],
      )!,
      shipped: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}shipped'],
      )!,
    );
  }

  @override
  $FaceScansTable createAlias(String alias) {
    return $FaceScansTable(attachedDatabase, alias);
  }
}

class FaceScanRow extends DataClass implements Insertable<FaceScanRow> {
  final String fileId;
  final int version;

  /// Faces stored for the file; -1 when its thumbnail could not be read.
  final int faceCount;

  /// In a shard in the bucket, written here or read from there.
  final bool shipped;
  const FaceScanRow({
    required this.fileId,
    required this.version,
    required this.faceCount,
    required this.shipped,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['file_id'] = Variable<String>(fileId);
    map['version'] = Variable<int>(version);
    map['face_count'] = Variable<int>(faceCount);
    map['shipped'] = Variable<bool>(shipped);
    return map;
  }

  FaceScansCompanion toCompanion(bool nullToAbsent) {
    return FaceScansCompanion(
      fileId: Value(fileId),
      version: Value(version),
      faceCount: Value(faceCount),
      shipped: Value(shipped),
    );
  }

  factory FaceScanRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FaceScanRow(
      fileId: serializer.fromJson<String>(json['fileId']),
      version: serializer.fromJson<int>(json['version']),
      faceCount: serializer.fromJson<int>(json['faceCount']),
      shipped: serializer.fromJson<bool>(json['shipped']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'fileId': serializer.toJson<String>(fileId),
      'version': serializer.toJson<int>(version),
      'faceCount': serializer.toJson<int>(faceCount),
      'shipped': serializer.toJson<bool>(shipped),
    };
  }

  FaceScanRow copyWith({
    String? fileId,
    int? version,
    int? faceCount,
    bool? shipped,
  }) => FaceScanRow(
    fileId: fileId ?? this.fileId,
    version: version ?? this.version,
    faceCount: faceCount ?? this.faceCount,
    shipped: shipped ?? this.shipped,
  );
  FaceScanRow copyWithCompanion(FaceScansCompanion data) {
    return FaceScanRow(
      fileId: data.fileId.present ? data.fileId.value : this.fileId,
      version: data.version.present ? data.version.value : this.version,
      faceCount: data.faceCount.present ? data.faceCount.value : this.faceCount,
      shipped: data.shipped.present ? data.shipped.value : this.shipped,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FaceScanRow(')
          ..write('fileId: $fileId, ')
          ..write('version: $version, ')
          ..write('faceCount: $faceCount, ')
          ..write('shipped: $shipped')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(fileId, version, faceCount, shipped);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FaceScanRow &&
          other.fileId == this.fileId &&
          other.version == this.version &&
          other.faceCount == this.faceCount &&
          other.shipped == this.shipped);
}

class FaceScansCompanion extends UpdateCompanion<FaceScanRow> {
  final Value<String> fileId;
  final Value<int> version;
  final Value<int> faceCount;
  final Value<bool> shipped;
  final Value<int> rowid;
  const FaceScansCompanion({
    this.fileId = const Value.absent(),
    this.version = const Value.absent(),
    this.faceCount = const Value.absent(),
    this.shipped = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FaceScansCompanion.insert({
    required String fileId,
    required int version,
    required int faceCount,
    this.shipped = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : fileId = Value(fileId),
       version = Value(version),
       faceCount = Value(faceCount);
  static Insertable<FaceScanRow> custom({
    Expression<String>? fileId,
    Expression<int>? version,
    Expression<int>? faceCount,
    Expression<bool>? shipped,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (fileId != null) 'file_id': fileId,
      if (version != null) 'version': version,
      if (faceCount != null) 'face_count': faceCount,
      if (shipped != null) 'shipped': shipped,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FaceScansCompanion copyWith({
    Value<String>? fileId,
    Value<int>? version,
    Value<int>? faceCount,
    Value<bool>? shipped,
    Value<int>? rowid,
  }) {
    return FaceScansCompanion(
      fileId: fileId ?? this.fileId,
      version: version ?? this.version,
      faceCount: faceCount ?? this.faceCount,
      shipped: shipped ?? this.shipped,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (fileId.present) {
      map['file_id'] = Variable<String>(fileId.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (faceCount.present) {
      map['face_count'] = Variable<int>(faceCount.value);
    }
    if (shipped.present) {
      map['shipped'] = Variable<bool>(shipped.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FaceScansCompanion(')
          ..write('fileId: $fileId, ')
          ..write('version: $version, ')
          ..write('faceCount: $faceCount, ')
          ..write('shipped: $shipped, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MlShardsTable extends MlShards
    with TableInfo<$MlShardsTable, MlShardRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MlShardsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ml_shards';
  @override
  VerificationContext validateIntegrity(
    Insertable<MlShardRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  MlShardRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MlShardRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
    );
  }

  @override
  $MlShardsTable createAlias(String alias) {
    return $MlShardsTable(attachedDatabase, alias);
  }
}

class MlShardRow extends DataClass implements Insertable<MlShardRow> {
  final String key;
  const MlShardRow({required this.key});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    return map;
  }

  MlShardsCompanion toCompanion(bool nullToAbsent) {
    return MlShardsCompanion(key: Value(key));
  }

  factory MlShardRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MlShardRow(key: serializer.fromJson<String>(json['key']));
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{'key': serializer.toJson<String>(key)};
  }

  MlShardRow copyWith({String? key}) => MlShardRow(key: key ?? this.key);
  MlShardRow copyWithCompanion(MlShardsCompanion data) {
    return MlShardRow(key: data.key.present ? data.key.value : this.key);
  }

  @override
  String toString() {
    return (StringBuffer('MlShardRow(')
          ..write('key: $key')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => key.hashCode;
  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is MlShardRow && other.key == this.key);
}

class MlShardsCompanion extends UpdateCompanion<MlShardRow> {
  final Value<String> key;
  final Value<int> rowid;
  const MlShardsCompanion({
    this.key = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MlShardsCompanion.insert({
    required String key,
    this.rowid = const Value.absent(),
  }) : key = Value(key);
  static Insertable<MlShardRow> custom({
    Expression<String>? key,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MlShardsCompanion copyWith({Value<String>? key, Value<int>? rowid}) {
    return MlShardsCompanion(key: key ?? this.key, rowid: rowid ?? this.rowid);
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MlShardsCompanion(')
          ..write('key: $key, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MlTextsTable extends MlTexts with TableInfo<$MlTextsTable, MlTextRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MlTextsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _fileIdMeta = const VerificationMeta('fileId');
  @override
  late final GeneratedColumn<String> fileId = GeneratedColumn<String>(
    'file_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _shippedMeta = const VerificationMeta(
    'shipped',
  );
  @override
  late final GeneratedColumn<bool> shipped = GeneratedColumn<bool>(
    'shipped',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("shipped" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [fileId, version, body, shipped];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ml_text';
  @override
  VerificationContext validateIntegrity(
    Insertable<MlTextRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('file_id')) {
      context.handle(
        _fileIdMeta,
        fileId.isAcceptableOrUnknown(data['file_id']!, _fileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_fileIdMeta);
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    }
    if (data.containsKey('shipped')) {
      context.handle(
        _shippedMeta,
        shipped.isAcceptableOrUnknown(data['shipped']!, _shippedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {fileId, version};
  @override
  MlTextRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MlTextRow(
      fileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_id'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      ),
      shipped: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}shipped'],
      )!,
    );
  }

  @override
  $MlTextsTable createAlias(String alias) {
    return $MlTextsTable(attachedDatabase, alias);
  }
}

class MlTextRow extends DataClass implements Insertable<MlTextRow> {
  final String fileId;
  final int version;

  /// Empty when the file holds no text, null when its thumbnail could not be read.
  final String? body;

  /// In a shard in the bucket, written here or read from there.
  final bool shipped;
  const MlTextRow({
    required this.fileId,
    required this.version,
    this.body,
    required this.shipped,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['file_id'] = Variable<String>(fileId);
    map['version'] = Variable<int>(version);
    if (!nullToAbsent || body != null) {
      map['body'] = Variable<String>(body);
    }
    map['shipped'] = Variable<bool>(shipped);
    return map;
  }

  MlTextsCompanion toCompanion(bool nullToAbsent) {
    return MlTextsCompanion(
      fileId: Value(fileId),
      version: Value(version),
      body: body == null && nullToAbsent ? const Value.absent() : Value(body),
      shipped: Value(shipped),
    );
  }

  factory MlTextRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MlTextRow(
      fileId: serializer.fromJson<String>(json['fileId']),
      version: serializer.fromJson<int>(json['version']),
      body: serializer.fromJson<String?>(json['body']),
      shipped: serializer.fromJson<bool>(json['shipped']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'fileId': serializer.toJson<String>(fileId),
      'version': serializer.toJson<int>(version),
      'body': serializer.toJson<String?>(body),
      'shipped': serializer.toJson<bool>(shipped),
    };
  }

  MlTextRow copyWith({
    String? fileId,
    int? version,
    Value<String?> body = const Value.absent(),
    bool? shipped,
  }) => MlTextRow(
    fileId: fileId ?? this.fileId,
    version: version ?? this.version,
    body: body.present ? body.value : this.body,
    shipped: shipped ?? this.shipped,
  );
  MlTextRow copyWithCompanion(MlTextsCompanion data) {
    return MlTextRow(
      fileId: data.fileId.present ? data.fileId.value : this.fileId,
      version: data.version.present ? data.version.value : this.version,
      body: data.body.present ? data.body.value : this.body,
      shipped: data.shipped.present ? data.shipped.value : this.shipped,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MlTextRow(')
          ..write('fileId: $fileId, ')
          ..write('version: $version, ')
          ..write('body: $body, ')
          ..write('shipped: $shipped')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(fileId, version, body, shipped);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MlTextRow &&
          other.fileId == this.fileId &&
          other.version == this.version &&
          other.body == this.body &&
          other.shipped == this.shipped);
}

class MlTextsCompanion extends UpdateCompanion<MlTextRow> {
  final Value<String> fileId;
  final Value<int> version;
  final Value<String?> body;
  final Value<bool> shipped;
  final Value<int> rowid;
  const MlTextsCompanion({
    this.fileId = const Value.absent(),
    this.version = const Value.absent(),
    this.body = const Value.absent(),
    this.shipped = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MlTextsCompanion.insert({
    required String fileId,
    required int version,
    this.body = const Value.absent(),
    this.shipped = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : fileId = Value(fileId),
       version = Value(version);
  static Insertable<MlTextRow> custom({
    Expression<String>? fileId,
    Expression<int>? version,
    Expression<String>? body,
    Expression<bool>? shipped,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (fileId != null) 'file_id': fileId,
      if (version != null) 'version': version,
      if (body != null) 'body': body,
      if (shipped != null) 'shipped': shipped,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MlTextsCompanion copyWith({
    Value<String>? fileId,
    Value<int>? version,
    Value<String?>? body,
    Value<bool>? shipped,
    Value<int>? rowid,
  }) {
    return MlTextsCompanion(
      fileId: fileId ?? this.fileId,
      version: version ?? this.version,
      body: body ?? this.body,
      shipped: shipped ?? this.shipped,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (fileId.present) {
      map['file_id'] = Variable<String>(fileId.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (shipped.present) {
      map['shipped'] = Variable<bool>(shipped.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MlTextsCompanion(')
          ..write('fileId: $fileId, ')
          ..write('version: $version, ')
          ..write('body: $body, ')
          ..write('shipped: $shipped, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PersonsTable extends Persons with TableInfo<$PersonsTable, PersonRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PersonsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameSealedMeta = const VerificationMeta(
    'nameSealed',
  );
  @override
  late final GeneratedColumn<String> nameSealed = GeneratedColumn<String>(
    'name_sealed',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _nameHlcMeta = const VerificationMeta(
    'nameHlc',
  );
  @override
  late final GeneratedColumn<String> nameHlc = GeneratedColumn<String>(
    'name_hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _hiddenMeta = const VerificationMeta('hidden');
  @override
  late final GeneratedColumn<bool> hidden = GeneratedColumn<bool>(
    'hidden',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("hidden" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _hiddenHlcMeta = const VerificationMeta(
    'hiddenHlc',
  );
  @override
  late final GeneratedColumn<String> hiddenHlc = GeneratedColumn<String>(
    'hidden_hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _mergedIntoMeta = const VerificationMeta(
    'mergedInto',
  );
  @override
  late final GeneratedColumn<String> mergedInto = GeneratedColumn<String>(
    'merged_into',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mergedHlcMeta = const VerificationMeta(
    'mergedHlc',
  );
  @override
  late final GeneratedColumn<String> mergedHlc = GeneratedColumn<String>(
    'merged_hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _coverFaceIdMeta = const VerificationMeta(
    'coverFaceId',
  );
  @override
  late final GeneratedColumn<String> coverFaceId = GeneratedColumn<String>(
    'cover_face_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _coverHlcMeta = const VerificationMeta(
    'coverHlc',
  );
  @override
  late final GeneratedColumn<String> coverHlc = GeneratedColumn<String>(
    'cover_hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    nameSealed,
    nameHlc,
    hidden,
    hiddenHlc,
    mergedInto,
    mergedHlc,
    coverFaceId,
    coverHlc,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'persons';
  @override
  VerificationContext validateIntegrity(
    Insertable<PersonRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name_sealed')) {
      context.handle(
        _nameSealedMeta,
        nameSealed.isAcceptableOrUnknown(data['name_sealed']!, _nameSealedMeta),
      );
    }
    if (data.containsKey('name_hlc')) {
      context.handle(
        _nameHlcMeta,
        nameHlc.isAcceptableOrUnknown(data['name_hlc']!, _nameHlcMeta),
      );
    }
    if (data.containsKey('hidden')) {
      context.handle(
        _hiddenMeta,
        hidden.isAcceptableOrUnknown(data['hidden']!, _hiddenMeta),
      );
    }
    if (data.containsKey('hidden_hlc')) {
      context.handle(
        _hiddenHlcMeta,
        hiddenHlc.isAcceptableOrUnknown(data['hidden_hlc']!, _hiddenHlcMeta),
      );
    }
    if (data.containsKey('merged_into')) {
      context.handle(
        _mergedIntoMeta,
        mergedInto.isAcceptableOrUnknown(data['merged_into']!, _mergedIntoMeta),
      );
    }
    if (data.containsKey('merged_hlc')) {
      context.handle(
        _mergedHlcMeta,
        mergedHlc.isAcceptableOrUnknown(data['merged_hlc']!, _mergedHlcMeta),
      );
    }
    if (data.containsKey('cover_face_id')) {
      context.handle(
        _coverFaceIdMeta,
        coverFaceId.isAcceptableOrUnknown(
          data['cover_face_id']!,
          _coverFaceIdMeta,
        ),
      );
    }
    if (data.containsKey('cover_hlc')) {
      context.handle(
        _coverHlcMeta,
        coverHlc.isAcceptableOrUnknown(data['cover_hlc']!, _coverHlcMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PersonRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PersonRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      nameSealed: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_sealed'],
      )!,
      nameHlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_hlc'],
      )!,
      hidden: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}hidden'],
      )!,
      hiddenHlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hidden_hlc'],
      )!,
      mergedInto: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}merged_into'],
      ),
      mergedHlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}merged_hlc'],
      )!,
      coverFaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_face_id'],
      ),
      coverHlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_hlc'],
      )!,
    );
  }

  @override
  $PersonsTable createAlias(String alias) {
    return $PersonsTable(attachedDatabase, alias);
  }
}

class PersonRow extends DataClass implements Insertable<PersonRow> {
  final String id;

  /// Base64 AEAD blob under the index key, ad `people/<id>/name`. Empty on a
  /// row whose `personCreated` has not arrived.
  final String nameSealed;
  final String nameHlc;
  final bool hidden;
  final String hiddenHlc;

  /// The person this one was merged into; a chain is followed on read.
  final String? mergedInto;
  final String mergedHlc;

  /// The face chosen to represent this person. Ignored while that face counts
  /// for someone else; the people index then picks one itself.
  final String? coverFaceId;
  final String coverHlc;
  const PersonRow({
    required this.id,
    required this.nameSealed,
    required this.nameHlc,
    required this.hidden,
    required this.hiddenHlc,
    this.mergedInto,
    required this.mergedHlc,
    this.coverFaceId,
    required this.coverHlc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name_sealed'] = Variable<String>(nameSealed);
    map['name_hlc'] = Variable<String>(nameHlc);
    map['hidden'] = Variable<bool>(hidden);
    map['hidden_hlc'] = Variable<String>(hiddenHlc);
    if (!nullToAbsent || mergedInto != null) {
      map['merged_into'] = Variable<String>(mergedInto);
    }
    map['merged_hlc'] = Variable<String>(mergedHlc);
    if (!nullToAbsent || coverFaceId != null) {
      map['cover_face_id'] = Variable<String>(coverFaceId);
    }
    map['cover_hlc'] = Variable<String>(coverHlc);
    return map;
  }

  PersonsCompanion toCompanion(bool nullToAbsent) {
    return PersonsCompanion(
      id: Value(id),
      nameSealed: Value(nameSealed),
      nameHlc: Value(nameHlc),
      hidden: Value(hidden),
      hiddenHlc: Value(hiddenHlc),
      mergedInto: mergedInto == null && nullToAbsent
          ? const Value.absent()
          : Value(mergedInto),
      mergedHlc: Value(mergedHlc),
      coverFaceId: coverFaceId == null && nullToAbsent
          ? const Value.absent()
          : Value(coverFaceId),
      coverHlc: Value(coverHlc),
    );
  }

  factory PersonRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PersonRow(
      id: serializer.fromJson<String>(json['id']),
      nameSealed: serializer.fromJson<String>(json['nameSealed']),
      nameHlc: serializer.fromJson<String>(json['nameHlc']),
      hidden: serializer.fromJson<bool>(json['hidden']),
      hiddenHlc: serializer.fromJson<String>(json['hiddenHlc']),
      mergedInto: serializer.fromJson<String?>(json['mergedInto']),
      mergedHlc: serializer.fromJson<String>(json['mergedHlc']),
      coverFaceId: serializer.fromJson<String?>(json['coverFaceId']),
      coverHlc: serializer.fromJson<String>(json['coverHlc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'nameSealed': serializer.toJson<String>(nameSealed),
      'nameHlc': serializer.toJson<String>(nameHlc),
      'hidden': serializer.toJson<bool>(hidden),
      'hiddenHlc': serializer.toJson<String>(hiddenHlc),
      'mergedInto': serializer.toJson<String?>(mergedInto),
      'mergedHlc': serializer.toJson<String>(mergedHlc),
      'coverFaceId': serializer.toJson<String?>(coverFaceId),
      'coverHlc': serializer.toJson<String>(coverHlc),
    };
  }

  PersonRow copyWith({
    String? id,
    String? nameSealed,
    String? nameHlc,
    bool? hidden,
    String? hiddenHlc,
    Value<String?> mergedInto = const Value.absent(),
    String? mergedHlc,
    Value<String?> coverFaceId = const Value.absent(),
    String? coverHlc,
  }) => PersonRow(
    id: id ?? this.id,
    nameSealed: nameSealed ?? this.nameSealed,
    nameHlc: nameHlc ?? this.nameHlc,
    hidden: hidden ?? this.hidden,
    hiddenHlc: hiddenHlc ?? this.hiddenHlc,
    mergedInto: mergedInto.present ? mergedInto.value : this.mergedInto,
    mergedHlc: mergedHlc ?? this.mergedHlc,
    coverFaceId: coverFaceId.present ? coverFaceId.value : this.coverFaceId,
    coverHlc: coverHlc ?? this.coverHlc,
  );
  PersonRow copyWithCompanion(PersonsCompanion data) {
    return PersonRow(
      id: data.id.present ? data.id.value : this.id,
      nameSealed: data.nameSealed.present
          ? data.nameSealed.value
          : this.nameSealed,
      nameHlc: data.nameHlc.present ? data.nameHlc.value : this.nameHlc,
      hidden: data.hidden.present ? data.hidden.value : this.hidden,
      hiddenHlc: data.hiddenHlc.present ? data.hiddenHlc.value : this.hiddenHlc,
      mergedInto: data.mergedInto.present
          ? data.mergedInto.value
          : this.mergedInto,
      mergedHlc: data.mergedHlc.present ? data.mergedHlc.value : this.mergedHlc,
      coverFaceId: data.coverFaceId.present
          ? data.coverFaceId.value
          : this.coverFaceId,
      coverHlc: data.coverHlc.present ? data.coverHlc.value : this.coverHlc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PersonRow(')
          ..write('id: $id, ')
          ..write('nameSealed: $nameSealed, ')
          ..write('nameHlc: $nameHlc, ')
          ..write('hidden: $hidden, ')
          ..write('hiddenHlc: $hiddenHlc, ')
          ..write('mergedInto: $mergedInto, ')
          ..write('mergedHlc: $mergedHlc, ')
          ..write('coverFaceId: $coverFaceId, ')
          ..write('coverHlc: $coverHlc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    nameSealed,
    nameHlc,
    hidden,
    hiddenHlc,
    mergedInto,
    mergedHlc,
    coverFaceId,
    coverHlc,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PersonRow &&
          other.id == this.id &&
          other.nameSealed == this.nameSealed &&
          other.nameHlc == this.nameHlc &&
          other.hidden == this.hidden &&
          other.hiddenHlc == this.hiddenHlc &&
          other.mergedInto == this.mergedInto &&
          other.mergedHlc == this.mergedHlc &&
          other.coverFaceId == this.coverFaceId &&
          other.coverHlc == this.coverHlc);
}

class PersonsCompanion extends UpdateCompanion<PersonRow> {
  final Value<String> id;
  final Value<String> nameSealed;
  final Value<String> nameHlc;
  final Value<bool> hidden;
  final Value<String> hiddenHlc;
  final Value<String?> mergedInto;
  final Value<String> mergedHlc;
  final Value<String?> coverFaceId;
  final Value<String> coverHlc;
  final Value<int> rowid;
  const PersonsCompanion({
    this.id = const Value.absent(),
    this.nameSealed = const Value.absent(),
    this.nameHlc = const Value.absent(),
    this.hidden = const Value.absent(),
    this.hiddenHlc = const Value.absent(),
    this.mergedInto = const Value.absent(),
    this.mergedHlc = const Value.absent(),
    this.coverFaceId = const Value.absent(),
    this.coverHlc = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PersonsCompanion.insert({
    required String id,
    this.nameSealed = const Value.absent(),
    this.nameHlc = const Value.absent(),
    this.hidden = const Value.absent(),
    this.hiddenHlc = const Value.absent(),
    this.mergedInto = const Value.absent(),
    this.mergedHlc = const Value.absent(),
    this.coverFaceId = const Value.absent(),
    this.coverHlc = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<PersonRow> custom({
    Expression<String>? id,
    Expression<String>? nameSealed,
    Expression<String>? nameHlc,
    Expression<bool>? hidden,
    Expression<String>? hiddenHlc,
    Expression<String>? mergedInto,
    Expression<String>? mergedHlc,
    Expression<String>? coverFaceId,
    Expression<String>? coverHlc,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (nameSealed != null) 'name_sealed': nameSealed,
      if (nameHlc != null) 'name_hlc': nameHlc,
      if (hidden != null) 'hidden': hidden,
      if (hiddenHlc != null) 'hidden_hlc': hiddenHlc,
      if (mergedInto != null) 'merged_into': mergedInto,
      if (mergedHlc != null) 'merged_hlc': mergedHlc,
      if (coverFaceId != null) 'cover_face_id': coverFaceId,
      if (coverHlc != null) 'cover_hlc': coverHlc,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PersonsCompanion copyWith({
    Value<String>? id,
    Value<String>? nameSealed,
    Value<String>? nameHlc,
    Value<bool>? hidden,
    Value<String>? hiddenHlc,
    Value<String?>? mergedInto,
    Value<String>? mergedHlc,
    Value<String?>? coverFaceId,
    Value<String>? coverHlc,
    Value<int>? rowid,
  }) {
    return PersonsCompanion(
      id: id ?? this.id,
      nameSealed: nameSealed ?? this.nameSealed,
      nameHlc: nameHlc ?? this.nameHlc,
      hidden: hidden ?? this.hidden,
      hiddenHlc: hiddenHlc ?? this.hiddenHlc,
      mergedInto: mergedInto ?? this.mergedInto,
      mergedHlc: mergedHlc ?? this.mergedHlc,
      coverFaceId: coverFaceId ?? this.coverFaceId,
      coverHlc: coverHlc ?? this.coverHlc,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (nameSealed.present) {
      map['name_sealed'] = Variable<String>(nameSealed.value);
    }
    if (nameHlc.present) {
      map['name_hlc'] = Variable<String>(nameHlc.value);
    }
    if (hidden.present) {
      map['hidden'] = Variable<bool>(hidden.value);
    }
    if (hiddenHlc.present) {
      map['hidden_hlc'] = Variable<String>(hiddenHlc.value);
    }
    if (mergedInto.present) {
      map['merged_into'] = Variable<String>(mergedInto.value);
    }
    if (mergedHlc.present) {
      map['merged_hlc'] = Variable<String>(mergedHlc.value);
    }
    if (coverFaceId.present) {
      map['cover_face_id'] = Variable<String>(coverFaceId.value);
    }
    if (coverHlc.present) {
      map['cover_hlc'] = Variable<String>(coverHlc.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PersonsCompanion(')
          ..write('id: $id, ')
          ..write('nameSealed: $nameSealed, ')
          ..write('nameHlc: $nameHlc, ')
          ..write('hidden: $hidden, ')
          ..write('hiddenHlc: $hiddenHlc, ')
          ..write('mergedInto: $mergedInto, ')
          ..write('mergedHlc: $mergedHlc, ')
          ..write('coverFaceId: $coverFaceId, ')
          ..write('coverHlc: $coverHlc, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FaceAssignmentsTable extends FaceAssignments
    with TableInfo<$FaceAssignmentsTable, FaceAssignmentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FaceAssignmentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _faceIdMeta = const VerificationMeta('faceId');
  @override
  late final GeneratedColumn<String> faceId = GeneratedColumn<String>(
    'face_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _personIdMeta = const VerificationMeta(
    'personId',
  );
  @override
  late final GeneratedColumn<String> personId = GeneratedColumn<String>(
    'person_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [faceId, personId, hlc];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'face_assignments';
  @override
  VerificationContext validateIntegrity(
    Insertable<FaceAssignmentRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('face_id')) {
      context.handle(
        _faceIdMeta,
        faceId.isAcceptableOrUnknown(data['face_id']!, _faceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_faceIdMeta);
    }
    if (data.containsKey('person_id')) {
      context.handle(
        _personIdMeta,
        personId.isAcceptableOrUnknown(data['person_id']!, _personIdMeta),
      );
    }
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {faceId};
  @override
  FaceAssignmentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FaceAssignmentRow(
      faceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}face_id'],
      )!,
      personId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}person_id'],
      ),
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
    );
  }

  @override
  $FaceAssignmentsTable createAlias(String alias) {
    return $FaceAssignmentsTable(attachedDatabase, alias);
  }
}

class FaceAssignmentRow extends DataClass
    implements Insertable<FaceAssignmentRow> {
  final String faceId;
  final String? personId;
  final String hlc;
  const FaceAssignmentRow({
    required this.faceId,
    this.personId,
    required this.hlc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['face_id'] = Variable<String>(faceId);
    if (!nullToAbsent || personId != null) {
      map['person_id'] = Variable<String>(personId);
    }
    map['hlc'] = Variable<String>(hlc);
    return map;
  }

  FaceAssignmentsCompanion toCompanion(bool nullToAbsent) {
    return FaceAssignmentsCompanion(
      faceId: Value(faceId),
      personId: personId == null && nullToAbsent
          ? const Value.absent()
          : Value(personId),
      hlc: Value(hlc),
    );
  }

  factory FaceAssignmentRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FaceAssignmentRow(
      faceId: serializer.fromJson<String>(json['faceId']),
      personId: serializer.fromJson<String?>(json['personId']),
      hlc: serializer.fromJson<String>(json['hlc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'faceId': serializer.toJson<String>(faceId),
      'personId': serializer.toJson<String?>(personId),
      'hlc': serializer.toJson<String>(hlc),
    };
  }

  FaceAssignmentRow copyWith({
    String? faceId,
    Value<String?> personId = const Value.absent(),
    String? hlc,
  }) => FaceAssignmentRow(
    faceId: faceId ?? this.faceId,
    personId: personId.present ? personId.value : this.personId,
    hlc: hlc ?? this.hlc,
  );
  FaceAssignmentRow copyWithCompanion(FaceAssignmentsCompanion data) {
    return FaceAssignmentRow(
      faceId: data.faceId.present ? data.faceId.value : this.faceId,
      personId: data.personId.present ? data.personId.value : this.personId,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FaceAssignmentRow(')
          ..write('faceId: $faceId, ')
          ..write('personId: $personId, ')
          ..write('hlc: $hlc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(faceId, personId, hlc);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FaceAssignmentRow &&
          other.faceId == this.faceId &&
          other.personId == this.personId &&
          other.hlc == this.hlc);
}

class FaceAssignmentsCompanion extends UpdateCompanion<FaceAssignmentRow> {
  final Value<String> faceId;
  final Value<String?> personId;
  final Value<String> hlc;
  final Value<int> rowid;
  const FaceAssignmentsCompanion({
    this.faceId = const Value.absent(),
    this.personId = const Value.absent(),
    this.hlc = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FaceAssignmentsCompanion.insert({
    required String faceId,
    this.personId = const Value.absent(),
    this.hlc = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : faceId = Value(faceId);
  static Insertable<FaceAssignmentRow> custom({
    Expression<String>? faceId,
    Expression<String>? personId,
    Expression<String>? hlc,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (faceId != null) 'face_id': faceId,
      if (personId != null) 'person_id': personId,
      if (hlc != null) 'hlc': hlc,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FaceAssignmentsCompanion copyWith({
    Value<String>? faceId,
    Value<String?>? personId,
    Value<String>? hlc,
    Value<int>? rowid,
  }) {
    return FaceAssignmentsCompanion(
      faceId: faceId ?? this.faceId,
      personId: personId ?? this.personId,
      hlc: hlc ?? this.hlc,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (faceId.present) {
      map['face_id'] = Variable<String>(faceId.value);
    }
    if (personId.present) {
      map['person_id'] = Variable<String>(personId.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FaceAssignmentsCompanion(')
          ..write('faceId: $faceId, ')
          ..write('personId: $personId, ')
          ..write('hlc: $hlc, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $NearHashesTable extends NearHashes
    with TableInfo<$NearHashesTable, NearHashRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NearHashesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _fileIdMeta = const VerificationMeta('fileId');
  @override
  late final GeneratedColumn<String> fileId = GeneratedColumn<String>(
    'file_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dhashMeta = const VerificationMeta('dhash');
  @override
  late final GeneratedColumn<int> dhash = GeneratedColumn<int>(
    'dhash',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _grayMeta = const VerificationMeta('gray');
  @override
  late final GeneratedColumn<Uint8List> gray = GeneratedColumn<Uint8List>(
    'gray',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [fileId, version, dhash, gray];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'near_hashes';
  @override
  VerificationContext validateIntegrity(
    Insertable<NearHashRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('file_id')) {
      context.handle(
        _fileIdMeta,
        fileId.isAcceptableOrUnknown(data['file_id']!, _fileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_fileIdMeta);
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('dhash')) {
      context.handle(
        _dhashMeta,
        dhash.isAcceptableOrUnknown(data['dhash']!, _dhashMeta),
      );
    } else if (isInserting) {
      context.missing(_dhashMeta);
    }
    if (data.containsKey('gray')) {
      context.handle(
        _grayMeta,
        gray.isAcceptableOrUnknown(data['gray']!, _grayMeta),
      );
    } else if (isInserting) {
      context.missing(_grayMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {fileId};
  @override
  NearHashRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NearHashRow(
      fileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_id'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      dhash: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}dhash'],
      )!,
      gray: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}gray'],
      )!,
    );
  }

  @override
  $NearHashesTable createAlias(String alias) {
    return $NearHashesTable(attachedDatabase, alias);
  }
}

class NearHashRow extends DataClass implements Insertable<NearHashRow> {
  final String fileId;

  /// Algorithm that produced the row; another version is computed anew.
  final int version;

  /// 64-bit difference hash as a signed integer. Zero with an empty [gray].
  final int dhash;

  /// The picture as 16 by 16 gray levels. Empty when the thumbnail could not be
  /// read, which keeps the file out of every group.
  final Uint8List gray;
  const NearHashRow({
    required this.fileId,
    required this.version,
    required this.dhash,
    required this.gray,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['file_id'] = Variable<String>(fileId);
    map['version'] = Variable<int>(version);
    map['dhash'] = Variable<int>(dhash);
    map['gray'] = Variable<Uint8List>(gray);
    return map;
  }

  NearHashesCompanion toCompanion(bool nullToAbsent) {
    return NearHashesCompanion(
      fileId: Value(fileId),
      version: Value(version),
      dhash: Value(dhash),
      gray: Value(gray),
    );
  }

  factory NearHashRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NearHashRow(
      fileId: serializer.fromJson<String>(json['fileId']),
      version: serializer.fromJson<int>(json['version']),
      dhash: serializer.fromJson<int>(json['dhash']),
      gray: serializer.fromJson<Uint8List>(json['gray']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'fileId': serializer.toJson<String>(fileId),
      'version': serializer.toJson<int>(version),
      'dhash': serializer.toJson<int>(dhash),
      'gray': serializer.toJson<Uint8List>(gray),
    };
  }

  NearHashRow copyWith({
    String? fileId,
    int? version,
    int? dhash,
    Uint8List? gray,
  }) => NearHashRow(
    fileId: fileId ?? this.fileId,
    version: version ?? this.version,
    dhash: dhash ?? this.dhash,
    gray: gray ?? this.gray,
  );
  NearHashRow copyWithCompanion(NearHashesCompanion data) {
    return NearHashRow(
      fileId: data.fileId.present ? data.fileId.value : this.fileId,
      version: data.version.present ? data.version.value : this.version,
      dhash: data.dhash.present ? data.dhash.value : this.dhash,
      gray: data.gray.present ? data.gray.value : this.gray,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NearHashRow(')
          ..write('fileId: $fileId, ')
          ..write('version: $version, ')
          ..write('dhash: $dhash, ')
          ..write('gray: $gray')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(fileId, version, dhash, $driftBlobEquality.hash(gray));
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NearHashRow &&
          other.fileId == this.fileId &&
          other.version == this.version &&
          other.dhash == this.dhash &&
          $driftBlobEquality.equals(other.gray, this.gray));
}

class NearHashesCompanion extends UpdateCompanion<NearHashRow> {
  final Value<String> fileId;
  final Value<int> version;
  final Value<int> dhash;
  final Value<Uint8List> gray;
  final Value<int> rowid;
  const NearHashesCompanion({
    this.fileId = const Value.absent(),
    this.version = const Value.absent(),
    this.dhash = const Value.absent(),
    this.gray = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NearHashesCompanion.insert({
    required String fileId,
    required int version,
    required int dhash,
    required Uint8List gray,
    this.rowid = const Value.absent(),
  }) : fileId = Value(fileId),
       version = Value(version),
       dhash = Value(dhash),
       gray = Value(gray);
  static Insertable<NearHashRow> custom({
    Expression<String>? fileId,
    Expression<int>? version,
    Expression<int>? dhash,
    Expression<Uint8List>? gray,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (fileId != null) 'file_id': fileId,
      if (version != null) 'version': version,
      if (dhash != null) 'dhash': dhash,
      if (gray != null) 'gray': gray,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NearHashesCompanion copyWith({
    Value<String>? fileId,
    Value<int>? version,
    Value<int>? dhash,
    Value<Uint8List>? gray,
    Value<int>? rowid,
  }) {
    return NearHashesCompanion(
      fileId: fileId ?? this.fileId,
      version: version ?? this.version,
      dhash: dhash ?? this.dhash,
      gray: gray ?? this.gray,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (fileId.present) {
      map['file_id'] = Variable<String>(fileId.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (dhash.present) {
      map['dhash'] = Variable<int>(dhash.value);
    }
    if (gray.present) {
      map['gray'] = Variable<Uint8List>(gray.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NearHashesCompanion(')
          ..write('fileId: $fileId, ')
          ..write('version: $version, ')
          ..write('dhash: $dhash, ')
          ..write('gray: $gray, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $NearDismissalsTable extends NearDismissals
    with TableInfo<$NearDismissalsTable, NearDismissalRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NearDismissalsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _fileAMeta = const VerificationMeta('fileA');
  @override
  late final GeneratedColumn<String> fileA = GeneratedColumn<String>(
    'file_a',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fileBMeta = const VerificationMeta('fileB');
  @override
  late final GeneratedColumn<String> fileB = GeneratedColumn<String>(
    'file_b',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [fileA, fileB];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'near_dismissals';
  @override
  VerificationContext validateIntegrity(
    Insertable<NearDismissalRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('file_a')) {
      context.handle(
        _fileAMeta,
        fileA.isAcceptableOrUnknown(data['file_a']!, _fileAMeta),
      );
    } else if (isInserting) {
      context.missing(_fileAMeta);
    }
    if (data.containsKey('file_b')) {
      context.handle(
        _fileBMeta,
        fileB.isAcceptableOrUnknown(data['file_b']!, _fileBMeta),
      );
    } else if (isInserting) {
      context.missing(_fileBMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {fileA, fileB};
  @override
  NearDismissalRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NearDismissalRow(
      fileA: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_a'],
      )!,
      fileB: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_b'],
      )!,
    );
  }

  @override
  $NearDismissalsTable createAlias(String alias) {
    return $NearDismissalsTable(attachedDatabase, alias);
  }
}

class NearDismissalRow extends DataClass
    implements Insertable<NearDismissalRow> {
  final String fileA;
  final String fileB;
  const NearDismissalRow({required this.fileA, required this.fileB});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['file_a'] = Variable<String>(fileA);
    map['file_b'] = Variable<String>(fileB);
    return map;
  }

  NearDismissalsCompanion toCompanion(bool nullToAbsent) {
    return NearDismissalsCompanion(fileA: Value(fileA), fileB: Value(fileB));
  }

  factory NearDismissalRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NearDismissalRow(
      fileA: serializer.fromJson<String>(json['fileA']),
      fileB: serializer.fromJson<String>(json['fileB']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'fileA': serializer.toJson<String>(fileA),
      'fileB': serializer.toJson<String>(fileB),
    };
  }

  NearDismissalRow copyWith({String? fileA, String? fileB}) =>
      NearDismissalRow(fileA: fileA ?? this.fileA, fileB: fileB ?? this.fileB);
  NearDismissalRow copyWithCompanion(NearDismissalsCompanion data) {
    return NearDismissalRow(
      fileA: data.fileA.present ? data.fileA.value : this.fileA,
      fileB: data.fileB.present ? data.fileB.value : this.fileB,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NearDismissalRow(')
          ..write('fileA: $fileA, ')
          ..write('fileB: $fileB')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(fileA, fileB);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NearDismissalRow &&
          other.fileA == this.fileA &&
          other.fileB == this.fileB);
}

class NearDismissalsCompanion extends UpdateCompanion<NearDismissalRow> {
  final Value<String> fileA;
  final Value<String> fileB;
  final Value<int> rowid;
  const NearDismissalsCompanion({
    this.fileA = const Value.absent(),
    this.fileB = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NearDismissalsCompanion.insert({
    required String fileA,
    required String fileB,
    this.rowid = const Value.absent(),
  }) : fileA = Value(fileA),
       fileB = Value(fileB);
  static Insertable<NearDismissalRow> custom({
    Expression<String>? fileA,
    Expression<String>? fileB,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (fileA != null) 'file_a': fileA,
      if (fileB != null) 'file_b': fileB,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NearDismissalsCompanion copyWith({
    Value<String>? fileA,
    Value<String>? fileB,
    Value<int>? rowid,
  }) {
    return NearDismissalsCompanion(
      fileA: fileA ?? this.fileA,
      fileB: fileB ?? this.fileB,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (fileA.present) {
      map['file_a'] = Variable<String>(fileA.value);
    }
    if (fileB.present) {
      map['file_b'] = Variable<String>(fileB.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NearDismissalsCompanion(')
          ..write('fileA: $fileA, ')
          ..write('fileB: $fileB, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ThumbPackEntriesTable extends ThumbPackEntries
    with TableInfo<$ThumbPackEntriesTable, ThumbPackEntryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ThumbPackEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _fileIdMeta = const VerificationMeta('fileId');
  @override
  late final GeneratedColumn<String> fileId = GeneratedColumn<String>(
    'file_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _packIdMeta = const VerificationMeta('packId');
  @override
  late final GeneratedColumn<String> packId = GeneratedColumn<String>(
    'pack_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _byteOffsetMeta = const VerificationMeta(
    'byteOffset',
  );
  @override
  late final GeneratedColumn<int> byteOffset = GeneratedColumn<int>(
    'byte_offset',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _byteLengthMeta = const VerificationMeta(
    'byteLength',
  );
  @override
  late final GeneratedColumn<int> byteLength = GeneratedColumn<int>(
    'byte_length',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    fileId,
    packId,
    byteOffset,
    byteLength,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'thumb_pack_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<ThumbPackEntryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('file_id')) {
      context.handle(
        _fileIdMeta,
        fileId.isAcceptableOrUnknown(data['file_id']!, _fileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_fileIdMeta);
    }
    if (data.containsKey('pack_id')) {
      context.handle(
        _packIdMeta,
        packId.isAcceptableOrUnknown(data['pack_id']!, _packIdMeta),
      );
    } else if (isInserting) {
      context.missing(_packIdMeta);
    }
    if (data.containsKey('byte_offset')) {
      context.handle(
        _byteOffsetMeta,
        byteOffset.isAcceptableOrUnknown(data['byte_offset']!, _byteOffsetMeta),
      );
    } else if (isInserting) {
      context.missing(_byteOffsetMeta);
    }
    if (data.containsKey('byte_length')) {
      context.handle(
        _byteLengthMeta,
        byteLength.isAcceptableOrUnknown(data['byte_length']!, _byteLengthMeta),
      );
    } else if (isInserting) {
      context.missing(_byteLengthMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {fileId};
  @override
  ThumbPackEntryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ThumbPackEntryRow(
      fileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_id'],
      )!,
      packId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pack_id'],
      )!,
      byteOffset: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}byte_offset'],
      )!,
      byteLength: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}byte_length'],
      )!,
    );
  }

  @override
  $ThumbPackEntriesTable createAlias(String alias) {
    return $ThumbPackEntriesTable(attachedDatabase, alias);
  }
}

class ThumbPackEntryRow extends DataClass
    implements Insertable<ThumbPackEntryRow> {
  final String fileId;
  final String packId;
  final int byteOffset;
  final int byteLength;
  const ThumbPackEntryRow({
    required this.fileId,
    required this.packId,
    required this.byteOffset,
    required this.byteLength,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['file_id'] = Variable<String>(fileId);
    map['pack_id'] = Variable<String>(packId);
    map['byte_offset'] = Variable<int>(byteOffset);
    map['byte_length'] = Variable<int>(byteLength);
    return map;
  }

  ThumbPackEntriesCompanion toCompanion(bool nullToAbsent) {
    return ThumbPackEntriesCompanion(
      fileId: Value(fileId),
      packId: Value(packId),
      byteOffset: Value(byteOffset),
      byteLength: Value(byteLength),
    );
  }

  factory ThumbPackEntryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ThumbPackEntryRow(
      fileId: serializer.fromJson<String>(json['fileId']),
      packId: serializer.fromJson<String>(json['packId']),
      byteOffset: serializer.fromJson<int>(json['byteOffset']),
      byteLength: serializer.fromJson<int>(json['byteLength']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'fileId': serializer.toJson<String>(fileId),
      'packId': serializer.toJson<String>(packId),
      'byteOffset': serializer.toJson<int>(byteOffset),
      'byteLength': serializer.toJson<int>(byteLength),
    };
  }

  ThumbPackEntryRow copyWith({
    String? fileId,
    String? packId,
    int? byteOffset,
    int? byteLength,
  }) => ThumbPackEntryRow(
    fileId: fileId ?? this.fileId,
    packId: packId ?? this.packId,
    byteOffset: byteOffset ?? this.byteOffset,
    byteLength: byteLength ?? this.byteLength,
  );
  ThumbPackEntryRow copyWithCompanion(ThumbPackEntriesCompanion data) {
    return ThumbPackEntryRow(
      fileId: data.fileId.present ? data.fileId.value : this.fileId,
      packId: data.packId.present ? data.packId.value : this.packId,
      byteOffset: data.byteOffset.present
          ? data.byteOffset.value
          : this.byteOffset,
      byteLength: data.byteLength.present
          ? data.byteLength.value
          : this.byteLength,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ThumbPackEntryRow(')
          ..write('fileId: $fileId, ')
          ..write('packId: $packId, ')
          ..write('byteOffset: $byteOffset, ')
          ..write('byteLength: $byteLength')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(fileId, packId, byteOffset, byteLength);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ThumbPackEntryRow &&
          other.fileId == this.fileId &&
          other.packId == this.packId &&
          other.byteOffset == this.byteOffset &&
          other.byteLength == this.byteLength);
}

class ThumbPackEntriesCompanion extends UpdateCompanion<ThumbPackEntryRow> {
  final Value<String> fileId;
  final Value<String> packId;
  final Value<int> byteOffset;
  final Value<int> byteLength;
  final Value<int> rowid;
  const ThumbPackEntriesCompanion({
    this.fileId = const Value.absent(),
    this.packId = const Value.absent(),
    this.byteOffset = const Value.absent(),
    this.byteLength = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ThumbPackEntriesCompanion.insert({
    required String fileId,
    required String packId,
    required int byteOffset,
    required int byteLength,
    this.rowid = const Value.absent(),
  }) : fileId = Value(fileId),
       packId = Value(packId),
       byteOffset = Value(byteOffset),
       byteLength = Value(byteLength);
  static Insertable<ThumbPackEntryRow> custom({
    Expression<String>? fileId,
    Expression<String>? packId,
    Expression<int>? byteOffset,
    Expression<int>? byteLength,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (fileId != null) 'file_id': fileId,
      if (packId != null) 'pack_id': packId,
      if (byteOffset != null) 'byte_offset': byteOffset,
      if (byteLength != null) 'byte_length': byteLength,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ThumbPackEntriesCompanion copyWith({
    Value<String>? fileId,
    Value<String>? packId,
    Value<int>? byteOffset,
    Value<int>? byteLength,
    Value<int>? rowid,
  }) {
    return ThumbPackEntriesCompanion(
      fileId: fileId ?? this.fileId,
      packId: packId ?? this.packId,
      byteOffset: byteOffset ?? this.byteOffset,
      byteLength: byteLength ?? this.byteLength,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (fileId.present) {
      map['file_id'] = Variable<String>(fileId.value);
    }
    if (packId.present) {
      map['pack_id'] = Variable<String>(packId.value);
    }
    if (byteOffset.present) {
      map['byte_offset'] = Variable<int>(byteOffset.value);
    }
    if (byteLength.present) {
      map['byte_length'] = Variable<int>(byteLength.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ThumbPackEntriesCompanion(')
          ..write('fileId: $fileId, ')
          ..write('packId: $packId, ')
          ..write('byteOffset: $byteOffset, ')
          ..write('byteLength: $byteLength, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ThumbPackIndexesTable extends ThumbPackIndexes
    with TableInfo<$ThumbPackIndexesTable, ThumbPackIndexRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ThumbPackIndexesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _usableMeta = const VerificationMeta('usable');
  @override
  late final GeneratedColumn<bool> usable = GeneratedColumn<bool>(
    'usable',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("usable" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [id, usable];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'thumb_pack_indexes';
  @override
  VerificationContext validateIntegrity(
    Insertable<ThumbPackIndexRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('usable')) {
      context.handle(
        _usableMeta,
        usable.isAcceptableOrUnknown(data['usable']!, _usableMeta),
      );
    } else if (isInserting) {
      context.missing(_usableMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ThumbPackIndexRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ThumbPackIndexRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      usable: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}usable'],
      )!,
    );
  }

  @override
  $ThumbPackIndexesTable createAlias(String alias) {
    return $ThumbPackIndexesTable(attachedDatabase, alias);
  }
}

class ThumbPackIndexRow extends DataClass
    implements Insertable<ThumbPackIndexRow> {
  final String id;
  final bool usable;
  const ThumbPackIndexRow({required this.id, required this.usable});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['usable'] = Variable<bool>(usable);
    return map;
  }

  ThumbPackIndexesCompanion toCompanion(bool nullToAbsent) {
    return ThumbPackIndexesCompanion(id: Value(id), usable: Value(usable));
  }

  factory ThumbPackIndexRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ThumbPackIndexRow(
      id: serializer.fromJson<String>(json['id']),
      usable: serializer.fromJson<bool>(json['usable']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'usable': serializer.toJson<bool>(usable),
    };
  }

  ThumbPackIndexRow copyWith({String? id, bool? usable}) =>
      ThumbPackIndexRow(id: id ?? this.id, usable: usable ?? this.usable);
  ThumbPackIndexRow copyWithCompanion(ThumbPackIndexesCompanion data) {
    return ThumbPackIndexRow(
      id: data.id.present ? data.id.value : this.id,
      usable: data.usable.present ? data.usable.value : this.usable,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ThumbPackIndexRow(')
          ..write('id: $id, ')
          ..write('usable: $usable')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, usable);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ThumbPackIndexRow &&
          other.id == this.id &&
          other.usable == this.usable);
}

class ThumbPackIndexesCompanion extends UpdateCompanion<ThumbPackIndexRow> {
  final Value<String> id;
  final Value<bool> usable;
  final Value<int> rowid;
  const ThumbPackIndexesCompanion({
    this.id = const Value.absent(),
    this.usable = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ThumbPackIndexesCompanion.insert({
    required String id,
    required bool usable,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       usable = Value(usable);
  static Insertable<ThumbPackIndexRow> custom({
    Expression<String>? id,
    Expression<bool>? usable,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (usable != null) 'usable': usable,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ThumbPackIndexesCompanion copyWith({
    Value<String>? id,
    Value<bool>? usable,
    Value<int>? rowid,
  }) {
    return ThumbPackIndexesCompanion(
      id: id ?? this.id,
      usable: usable ?? this.usable,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (usable.present) {
      map['usable'] = Variable<bool>(usable.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ThumbPackIndexesCompanion(')
          ..write('id: $id, ')
          ..write('usable: $usable, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $UploadOperationsTable extends UploadOperations
    with TableInfo<$UploadOperationsTable, UploadOperationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UploadOperationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _groupKeyMeta = const VerificationMeta(
    'groupKey',
  );
  @override
  late final GeneratedColumn<String> groupKey = GeneratedColumn<String>(
    'group_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bookmarkIdMeta = const VerificationMeta(
    'bookmarkId',
  );
  @override
  late final GeneratedColumn<String> bookmarkId = GeneratedColumn<String>(
    'bookmark_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdMsMeta = const VerificationMeta(
    'createdMs',
  );
  @override
  late final GeneratedColumn<int> createdMs = GeneratedColumn<int>(
    'created_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cancelledMsMeta = const VerificationMeta(
    'cancelledMs',
  );
  @override
  late final GeneratedColumn<int> cancelledMs = GeneratedColumn<int>(
    'cancelled_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _removeUploadedMeta = const VerificationMeta(
    'removeUploaded',
  );
  @override
  late final GeneratedColumn<bool> removeUploaded = GeneratedColumn<bool>(
    'remove_uploaded',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("remove_uploaded" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kind,
    name,
    groupKey,
    bookmarkId,
    createdMs,
    cancelledMs,
    removeUploaded,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'upload_operations';
  @override
  VerificationContext validateIntegrity(
    Insertable<UploadOperationRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('group_key')) {
      context.handle(
        _groupKeyMeta,
        groupKey.isAcceptableOrUnknown(data['group_key']!, _groupKeyMeta),
      );
    }
    if (data.containsKey('bookmark_id')) {
      context.handle(
        _bookmarkIdMeta,
        bookmarkId.isAcceptableOrUnknown(data['bookmark_id']!, _bookmarkIdMeta),
      );
    }
    if (data.containsKey('created_ms')) {
      context.handle(
        _createdMsMeta,
        createdMs.isAcceptableOrUnknown(data['created_ms']!, _createdMsMeta),
      );
    } else if (isInserting) {
      context.missing(_createdMsMeta);
    }
    if (data.containsKey('cancelled_ms')) {
      context.handle(
        _cancelledMsMeta,
        cancelledMs.isAcceptableOrUnknown(
          data['cancelled_ms']!,
          _cancelledMsMeta,
        ),
      );
    }
    if (data.containsKey('remove_uploaded')) {
      context.handle(
        _removeUploadedMeta,
        removeUploaded.isAcceptableOrUnknown(
          data['remove_uploaded']!,
          _removeUploadedMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UploadOperationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UploadOperationRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      groupKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}group_key'],
      ),
      bookmarkId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bookmark_id'],
      ),
      createdMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_ms'],
      )!,
      cancelledMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cancelled_ms'],
      ),
      removeUploaded: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}remove_uploaded'],
      )!,
    );
  }

  @override
  $UploadOperationsTable createAlias(String alias) {
    return $UploadOperationsTable(attachedDatabase, alias);
  }
}

class UploadOperationRow extends DataClass
    implements Insertable<UploadOperationRow> {
  final int id;

  /// An `UploadOperationKind`.
  final String kind;
  final String name;

  /// A later import under the same key joins this one while it runs.
  final String? groupKey;

  /// The one-time record behind it, which a cancel takes along.
  final String? bookmarkId;
  final int createdMs;

  /// Set from the press on. A kill before its rows are removed finishes on the
  /// next start.
  final int? cancelledMs;

  /// What it uploaded goes to the trash too.
  final bool removeUploaded;
  const UploadOperationRow({
    required this.id,
    required this.kind,
    required this.name,
    this.groupKey,
    this.bookmarkId,
    required this.createdMs,
    this.cancelledMs,
    required this.removeUploaded,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['kind'] = Variable<String>(kind);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || groupKey != null) {
      map['group_key'] = Variable<String>(groupKey);
    }
    if (!nullToAbsent || bookmarkId != null) {
      map['bookmark_id'] = Variable<String>(bookmarkId);
    }
    map['created_ms'] = Variable<int>(createdMs);
    if (!nullToAbsent || cancelledMs != null) {
      map['cancelled_ms'] = Variable<int>(cancelledMs);
    }
    map['remove_uploaded'] = Variable<bool>(removeUploaded);
    return map;
  }

  UploadOperationsCompanion toCompanion(bool nullToAbsent) {
    return UploadOperationsCompanion(
      id: Value(id),
      kind: Value(kind),
      name: Value(name),
      groupKey: groupKey == null && nullToAbsent
          ? const Value.absent()
          : Value(groupKey),
      bookmarkId: bookmarkId == null && nullToAbsent
          ? const Value.absent()
          : Value(bookmarkId),
      createdMs: Value(createdMs),
      cancelledMs: cancelledMs == null && nullToAbsent
          ? const Value.absent()
          : Value(cancelledMs),
      removeUploaded: Value(removeUploaded),
    );
  }

  factory UploadOperationRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UploadOperationRow(
      id: serializer.fromJson<int>(json['id']),
      kind: serializer.fromJson<String>(json['kind']),
      name: serializer.fromJson<String>(json['name']),
      groupKey: serializer.fromJson<String?>(json['groupKey']),
      bookmarkId: serializer.fromJson<String?>(json['bookmarkId']),
      createdMs: serializer.fromJson<int>(json['createdMs']),
      cancelledMs: serializer.fromJson<int?>(json['cancelledMs']),
      removeUploaded: serializer.fromJson<bool>(json['removeUploaded']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'kind': serializer.toJson<String>(kind),
      'name': serializer.toJson<String>(name),
      'groupKey': serializer.toJson<String?>(groupKey),
      'bookmarkId': serializer.toJson<String?>(bookmarkId),
      'createdMs': serializer.toJson<int>(createdMs),
      'cancelledMs': serializer.toJson<int?>(cancelledMs),
      'removeUploaded': serializer.toJson<bool>(removeUploaded),
    };
  }

  UploadOperationRow copyWith({
    int? id,
    String? kind,
    String? name,
    Value<String?> groupKey = const Value.absent(),
    Value<String?> bookmarkId = const Value.absent(),
    int? createdMs,
    Value<int?> cancelledMs = const Value.absent(),
    bool? removeUploaded,
  }) => UploadOperationRow(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    name: name ?? this.name,
    groupKey: groupKey.present ? groupKey.value : this.groupKey,
    bookmarkId: bookmarkId.present ? bookmarkId.value : this.bookmarkId,
    createdMs: createdMs ?? this.createdMs,
    cancelledMs: cancelledMs.present ? cancelledMs.value : this.cancelledMs,
    removeUploaded: removeUploaded ?? this.removeUploaded,
  );
  UploadOperationRow copyWithCompanion(UploadOperationsCompanion data) {
    return UploadOperationRow(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      name: data.name.present ? data.name.value : this.name,
      groupKey: data.groupKey.present ? data.groupKey.value : this.groupKey,
      bookmarkId: data.bookmarkId.present
          ? data.bookmarkId.value
          : this.bookmarkId,
      createdMs: data.createdMs.present ? data.createdMs.value : this.createdMs,
      cancelledMs: data.cancelledMs.present
          ? data.cancelledMs.value
          : this.cancelledMs,
      removeUploaded: data.removeUploaded.present
          ? data.removeUploaded.value
          : this.removeUploaded,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UploadOperationRow(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('name: $name, ')
          ..write('groupKey: $groupKey, ')
          ..write('bookmarkId: $bookmarkId, ')
          ..write('createdMs: $createdMs, ')
          ..write('cancelledMs: $cancelledMs, ')
          ..write('removeUploaded: $removeUploaded')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    kind,
    name,
    groupKey,
    bookmarkId,
    createdMs,
    cancelledMs,
    removeUploaded,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UploadOperationRow &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.name == this.name &&
          other.groupKey == this.groupKey &&
          other.bookmarkId == this.bookmarkId &&
          other.createdMs == this.createdMs &&
          other.cancelledMs == this.cancelledMs &&
          other.removeUploaded == this.removeUploaded);
}

class UploadOperationsCompanion extends UpdateCompanion<UploadOperationRow> {
  final Value<int> id;
  final Value<String> kind;
  final Value<String> name;
  final Value<String?> groupKey;
  final Value<String?> bookmarkId;
  final Value<int> createdMs;
  final Value<int?> cancelledMs;
  final Value<bool> removeUploaded;
  const UploadOperationsCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.name = const Value.absent(),
    this.groupKey = const Value.absent(),
    this.bookmarkId = const Value.absent(),
    this.createdMs = const Value.absent(),
    this.cancelledMs = const Value.absent(),
    this.removeUploaded = const Value.absent(),
  });
  UploadOperationsCompanion.insert({
    this.id = const Value.absent(),
    required String kind,
    required String name,
    this.groupKey = const Value.absent(),
    this.bookmarkId = const Value.absent(),
    required int createdMs,
    this.cancelledMs = const Value.absent(),
    this.removeUploaded = const Value.absent(),
  }) : kind = Value(kind),
       name = Value(name),
       createdMs = Value(createdMs);
  static Insertable<UploadOperationRow> custom({
    Expression<int>? id,
    Expression<String>? kind,
    Expression<String>? name,
    Expression<String>? groupKey,
    Expression<String>? bookmarkId,
    Expression<int>? createdMs,
    Expression<int>? cancelledMs,
    Expression<bool>? removeUploaded,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (name != null) 'name': name,
      if (groupKey != null) 'group_key': groupKey,
      if (bookmarkId != null) 'bookmark_id': bookmarkId,
      if (createdMs != null) 'created_ms': createdMs,
      if (cancelledMs != null) 'cancelled_ms': cancelledMs,
      if (removeUploaded != null) 'remove_uploaded': removeUploaded,
    });
  }

  UploadOperationsCompanion copyWith({
    Value<int>? id,
    Value<String>? kind,
    Value<String>? name,
    Value<String?>? groupKey,
    Value<String?>? bookmarkId,
    Value<int>? createdMs,
    Value<int?>? cancelledMs,
    Value<bool>? removeUploaded,
  }) {
    return UploadOperationsCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      name: name ?? this.name,
      groupKey: groupKey ?? this.groupKey,
      bookmarkId: bookmarkId ?? this.bookmarkId,
      createdMs: createdMs ?? this.createdMs,
      cancelledMs: cancelledMs ?? this.cancelledMs,
      removeUploaded: removeUploaded ?? this.removeUploaded,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (groupKey.present) {
      map['group_key'] = Variable<String>(groupKey.value);
    }
    if (bookmarkId.present) {
      map['bookmark_id'] = Variable<String>(bookmarkId.value);
    }
    if (createdMs.present) {
      map['created_ms'] = Variable<int>(createdMs.value);
    }
    if (cancelledMs.present) {
      map['cancelled_ms'] = Variable<int>(cancelledMs.value);
    }
    if (removeUploaded.present) {
      map['remove_uploaded'] = Variable<bool>(removeUploaded.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UploadOperationsCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('name: $name, ')
          ..write('groupKey: $groupKey, ')
          ..write('bookmarkId: $bookmarkId, ')
          ..write('createdMs: $createdMs, ')
          ..write('cancelledMs: $cancelledMs, ')
          ..write('removeUploaded: $removeUploaded')
          ..write(')'))
        .toString();
  }
}

class $RestoreJobsTable extends RestoreJobs
    with TableInfo<$RestoreJobsTable, RestoreJobRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RestoreJobsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _modeMeta = const VerificationMeta('mode');
  @override
  late final GeneratedColumn<String> mode = GeneratedColumn<String>(
    'mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetPathMeta = const VerificationMeta(
    'targetPath',
  );
  @override
  late final GeneratedColumn<String> targetPath = GeneratedColumn<String>(
    'target_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bookmarkMeta = const VerificationMeta(
    'bookmark',
  );
  @override
  late final GeneratedColumn<String> bookmark = GeneratedColumn<String>(
    'bookmark',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sidecarsMeta = const VerificationMeta(
    'sidecars',
  );
  @override
  late final GeneratedColumn<bool> sidecars = GeneratedColumn<bool>(
    'sidecars',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("sidecars" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stopReasonMeta = const VerificationMeta(
    'stopReason',
  );
  @override
  late final GeneratedColumn<String> stopReason = GeneratedColumn<String>(
    'stop_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdMsMeta = const VerificationMeta(
    'createdMs',
  );
  @override
  late final GeneratedColumn<int> createdMs = GeneratedColumn<int>(
    'created_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    mode,
    label,
    targetPath,
    bookmark,
    sidecars,
    state,
    stopReason,
    createdMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'restore_jobs';
  @override
  VerificationContext validateIntegrity(
    Insertable<RestoreJobRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('mode')) {
      context.handle(
        _modeMeta,
        mode.isAcceptableOrUnknown(data['mode']!, _modeMeta),
      );
    } else if (isInserting) {
      context.missing(_modeMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('target_path')) {
      context.handle(
        _targetPathMeta,
        targetPath.isAcceptableOrUnknown(data['target_path']!, _targetPathMeta),
      );
    }
    if (data.containsKey('bookmark')) {
      context.handle(
        _bookmarkMeta,
        bookmark.isAcceptableOrUnknown(data['bookmark']!, _bookmarkMeta),
      );
    }
    if (data.containsKey('sidecars')) {
      context.handle(
        _sidecarsMeta,
        sidecars.isAcceptableOrUnknown(data['sidecars']!, _sidecarsMeta),
      );
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    } else if (isInserting) {
      context.missing(_stateMeta);
    }
    if (data.containsKey('stop_reason')) {
      context.handle(
        _stopReasonMeta,
        stopReason.isAcceptableOrUnknown(data['stop_reason']!, _stopReasonMeta),
      );
    }
    if (data.containsKey('created_ms')) {
      context.handle(
        _createdMsMeta,
        createdMs.isAcceptableOrUnknown(data['created_ms']!, _createdMsMeta),
      );
    } else if (isInserting) {
      context.missing(_createdMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RestoreJobRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RestoreJobRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      mode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mode'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      targetPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_path'],
      ),
      bookmark: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bookmark'],
      ),
      sidecars: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}sidecars'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      stopReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stop_reason'],
      ),
      createdMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_ms'],
      )!,
    );
  }

  @override
  $RestoreJobsTable createAlias(String alias) {
    return $RestoreJobsTable(attachedDatabase, alias);
  }
}

class RestoreJobRow extends DataClass implements Insertable<RestoreJobRow> {
  final int id;

  /// `restore` or `test`.
  final String mode;

  /// What was chosen, in the words the screen shows.
  final String label;

  /// Null for a test restore, which writes nothing.
  final String? targetPath;

  /// Base64 of a security-scoped bookmark of [targetPath], macOS only. Without
  /// it the sandbox refuses the folder after a restart.
  final String? bookmark;
  final bool sidecars;

  /// `running`, `stopped` or `finished`. A job left `running` continues at the
  /// next unlock.
  final String state;

  /// Why a `stopped` job stopped: `user`, `disk`, `connection`, `target`.
  final String? stopReason;
  final int createdMs;
  const RestoreJobRow({
    required this.id,
    required this.mode,
    required this.label,
    this.targetPath,
    this.bookmark,
    required this.sidecars,
    required this.state,
    this.stopReason,
    required this.createdMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['mode'] = Variable<String>(mode);
    map['label'] = Variable<String>(label);
    if (!nullToAbsent || targetPath != null) {
      map['target_path'] = Variable<String>(targetPath);
    }
    if (!nullToAbsent || bookmark != null) {
      map['bookmark'] = Variable<String>(bookmark);
    }
    map['sidecars'] = Variable<bool>(sidecars);
    map['state'] = Variable<String>(state);
    if (!nullToAbsent || stopReason != null) {
      map['stop_reason'] = Variable<String>(stopReason);
    }
    map['created_ms'] = Variable<int>(createdMs);
    return map;
  }

  RestoreJobsCompanion toCompanion(bool nullToAbsent) {
    return RestoreJobsCompanion(
      id: Value(id),
      mode: Value(mode),
      label: Value(label),
      targetPath: targetPath == null && nullToAbsent
          ? const Value.absent()
          : Value(targetPath),
      bookmark: bookmark == null && nullToAbsent
          ? const Value.absent()
          : Value(bookmark),
      sidecars: Value(sidecars),
      state: Value(state),
      stopReason: stopReason == null && nullToAbsent
          ? const Value.absent()
          : Value(stopReason),
      createdMs: Value(createdMs),
    );
  }

  factory RestoreJobRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RestoreJobRow(
      id: serializer.fromJson<int>(json['id']),
      mode: serializer.fromJson<String>(json['mode']),
      label: serializer.fromJson<String>(json['label']),
      targetPath: serializer.fromJson<String?>(json['targetPath']),
      bookmark: serializer.fromJson<String?>(json['bookmark']),
      sidecars: serializer.fromJson<bool>(json['sidecars']),
      state: serializer.fromJson<String>(json['state']),
      stopReason: serializer.fromJson<String?>(json['stopReason']),
      createdMs: serializer.fromJson<int>(json['createdMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'mode': serializer.toJson<String>(mode),
      'label': serializer.toJson<String>(label),
      'targetPath': serializer.toJson<String?>(targetPath),
      'bookmark': serializer.toJson<String?>(bookmark),
      'sidecars': serializer.toJson<bool>(sidecars),
      'state': serializer.toJson<String>(state),
      'stopReason': serializer.toJson<String?>(stopReason),
      'createdMs': serializer.toJson<int>(createdMs),
    };
  }

  RestoreJobRow copyWith({
    int? id,
    String? mode,
    String? label,
    Value<String?> targetPath = const Value.absent(),
    Value<String?> bookmark = const Value.absent(),
    bool? sidecars,
    String? state,
    Value<String?> stopReason = const Value.absent(),
    int? createdMs,
  }) => RestoreJobRow(
    id: id ?? this.id,
    mode: mode ?? this.mode,
    label: label ?? this.label,
    targetPath: targetPath.present ? targetPath.value : this.targetPath,
    bookmark: bookmark.present ? bookmark.value : this.bookmark,
    sidecars: sidecars ?? this.sidecars,
    state: state ?? this.state,
    stopReason: stopReason.present ? stopReason.value : this.stopReason,
    createdMs: createdMs ?? this.createdMs,
  );
  RestoreJobRow copyWithCompanion(RestoreJobsCompanion data) {
    return RestoreJobRow(
      id: data.id.present ? data.id.value : this.id,
      mode: data.mode.present ? data.mode.value : this.mode,
      label: data.label.present ? data.label.value : this.label,
      targetPath: data.targetPath.present
          ? data.targetPath.value
          : this.targetPath,
      bookmark: data.bookmark.present ? data.bookmark.value : this.bookmark,
      sidecars: data.sidecars.present ? data.sidecars.value : this.sidecars,
      state: data.state.present ? data.state.value : this.state,
      stopReason: data.stopReason.present
          ? data.stopReason.value
          : this.stopReason,
      createdMs: data.createdMs.present ? data.createdMs.value : this.createdMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RestoreJobRow(')
          ..write('id: $id, ')
          ..write('mode: $mode, ')
          ..write('label: $label, ')
          ..write('targetPath: $targetPath, ')
          ..write('bookmark: $bookmark, ')
          ..write('sidecars: $sidecars, ')
          ..write('state: $state, ')
          ..write('stopReason: $stopReason, ')
          ..write('createdMs: $createdMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    mode,
    label,
    targetPath,
    bookmark,
    sidecars,
    state,
    stopReason,
    createdMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RestoreJobRow &&
          other.id == this.id &&
          other.mode == this.mode &&
          other.label == this.label &&
          other.targetPath == this.targetPath &&
          other.bookmark == this.bookmark &&
          other.sidecars == this.sidecars &&
          other.state == this.state &&
          other.stopReason == this.stopReason &&
          other.createdMs == this.createdMs);
}

class RestoreJobsCompanion extends UpdateCompanion<RestoreJobRow> {
  final Value<int> id;
  final Value<String> mode;
  final Value<String> label;
  final Value<String?> targetPath;
  final Value<String?> bookmark;
  final Value<bool> sidecars;
  final Value<String> state;
  final Value<String?> stopReason;
  final Value<int> createdMs;
  const RestoreJobsCompanion({
    this.id = const Value.absent(),
    this.mode = const Value.absent(),
    this.label = const Value.absent(),
    this.targetPath = const Value.absent(),
    this.bookmark = const Value.absent(),
    this.sidecars = const Value.absent(),
    this.state = const Value.absent(),
    this.stopReason = const Value.absent(),
    this.createdMs = const Value.absent(),
  });
  RestoreJobsCompanion.insert({
    this.id = const Value.absent(),
    required String mode,
    required String label,
    this.targetPath = const Value.absent(),
    this.bookmark = const Value.absent(),
    this.sidecars = const Value.absent(),
    required String state,
    this.stopReason = const Value.absent(),
    required int createdMs,
  }) : mode = Value(mode),
       label = Value(label),
       state = Value(state),
       createdMs = Value(createdMs);
  static Insertable<RestoreJobRow> custom({
    Expression<int>? id,
    Expression<String>? mode,
    Expression<String>? label,
    Expression<String>? targetPath,
    Expression<String>? bookmark,
    Expression<bool>? sidecars,
    Expression<String>? state,
    Expression<String>? stopReason,
    Expression<int>? createdMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (mode != null) 'mode': mode,
      if (label != null) 'label': label,
      if (targetPath != null) 'target_path': targetPath,
      if (bookmark != null) 'bookmark': bookmark,
      if (sidecars != null) 'sidecars': sidecars,
      if (state != null) 'state': state,
      if (stopReason != null) 'stop_reason': stopReason,
      if (createdMs != null) 'created_ms': createdMs,
    });
  }

  RestoreJobsCompanion copyWith({
    Value<int>? id,
    Value<String>? mode,
    Value<String>? label,
    Value<String?>? targetPath,
    Value<String?>? bookmark,
    Value<bool>? sidecars,
    Value<String>? state,
    Value<String?>? stopReason,
    Value<int>? createdMs,
  }) {
    return RestoreJobsCompanion(
      id: id ?? this.id,
      mode: mode ?? this.mode,
      label: label ?? this.label,
      targetPath: targetPath ?? this.targetPath,
      bookmark: bookmark ?? this.bookmark,
      sidecars: sidecars ?? this.sidecars,
      state: state ?? this.state,
      stopReason: stopReason ?? this.stopReason,
      createdMs: createdMs ?? this.createdMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (mode.present) {
      map['mode'] = Variable<String>(mode.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (targetPath.present) {
      map['target_path'] = Variable<String>(targetPath.value);
    }
    if (bookmark.present) {
      map['bookmark'] = Variable<String>(bookmark.value);
    }
    if (sidecars.present) {
      map['sidecars'] = Variable<bool>(sidecars.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (stopReason.present) {
      map['stop_reason'] = Variable<String>(stopReason.value);
    }
    if (createdMs.present) {
      map['created_ms'] = Variable<int>(createdMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RestoreJobsCompanion(')
          ..write('id: $id, ')
          ..write('mode: $mode, ')
          ..write('label: $label, ')
          ..write('targetPath: $targetPath, ')
          ..write('bookmark: $bookmark, ')
          ..write('sidecars: $sidecars, ')
          ..write('state: $state, ')
          ..write('stopReason: $stopReason, ')
          ..write('createdMs: $createdMs')
          ..write(')'))
        .toString();
  }
}

class $RestoreItemsTable extends RestoreItems
    with TableInfo<$RestoreItemsTable, RestoreItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RestoreItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _jobIdMeta = const VerificationMeta('jobId');
  @override
  late final GeneratedColumn<int> jobId = GeneratedColumn<int>(
    'job_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fileIdMeta = const VerificationMeta('fileId');
  @override
  late final GeneratedColumn<String> fileId = GeneratedColumn<String>(
    'file_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _relPathMeta = const VerificationMeta(
    'relPath',
  );
  @override
  late final GeneratedColumn<String> relPath = GeneratedColumn<String>(
    'rel_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta(
    'sizeBytes',
  );
  @override
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reservedPathMeta = const VerificationMeta(
    'reservedPath',
  );
  @override
  late final GeneratedColumn<String> reservedPath = GeneratedColumn<String>(
    'reserved_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _finalPathMeta = const VerificationMeta(
    'finalPath',
  );
  @override
  late final GeneratedColumn<String> finalPath = GeneratedColumn<String>(
    'final_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sidecarMissingMeta = const VerificationMeta(
    'sidecarMissing',
  );
  @override
  late final GeneratedColumn<bool> sidecarMissing = GeneratedColumn<bool>(
    'sidecar_missing',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("sidecar_missing" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    jobId,
    fileId,
    relPath,
    sizeBytes,
    status,
    reason,
    reservedPath,
    finalPath,
    sidecarMissing,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'restore_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<RestoreItemRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('job_id')) {
      context.handle(
        _jobIdMeta,
        jobId.isAcceptableOrUnknown(data['job_id']!, _jobIdMeta),
      );
    } else if (isInserting) {
      context.missing(_jobIdMeta);
    }
    if (data.containsKey('file_id')) {
      context.handle(
        _fileIdMeta,
        fileId.isAcceptableOrUnknown(data['file_id']!, _fileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_fileIdMeta);
    }
    if (data.containsKey('rel_path')) {
      context.handle(
        _relPathMeta,
        relPath.isAcceptableOrUnknown(data['rel_path']!, _relPathMeta),
      );
    } else if (isInserting) {
      context.missing(_relPathMeta);
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    } else if (isInserting) {
      context.missing(_sizeBytesMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    }
    if (data.containsKey('reserved_path')) {
      context.handle(
        _reservedPathMeta,
        reservedPath.isAcceptableOrUnknown(
          data['reserved_path']!,
          _reservedPathMeta,
        ),
      );
    }
    if (data.containsKey('final_path')) {
      context.handle(
        _finalPathMeta,
        finalPath.isAcceptableOrUnknown(data['final_path']!, _finalPathMeta),
      );
    }
    if (data.containsKey('sidecar_missing')) {
      context.handle(
        _sidecarMissingMeta,
        sidecarMissing.isAcceptableOrUnknown(
          data['sidecar_missing']!,
          _sidecarMissingMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RestoreItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RestoreItemRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      jobId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}job_id'],
      )!,
      fileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_id'],
      )!,
      relPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rel_path'],
      )!,
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      ),
      reservedPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reserved_path'],
      ),
      finalPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}final_path'],
      ),
      sidecarMissing: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}sidecar_missing'],
      )!,
    );
  }

  @override
  $RestoreItemsTable createAlias(String alias) {
    return $RestoreItemsTable(attachedDatabase, alias);
  }
}

class RestoreItemRow extends DataClass implements Insertable<RestoreItemRow> {
  final int id;
  final int jobId;
  final String fileId;

  /// Where the plan wants it, relative to the target, with `/`.
  final String relPath;
  final int sizeBytes;

  /// `pending`, `restored`, `there` (found in place with the right hash),
  /// `failed` or `gone` (left the library during the run).
  final String status;

  /// A `RestoreFailure` name while `failed`.
  final String? reason;

  /// The empty file this job created to hold its final name, relative to the
  /// target, so a later run can tell it from a file of somebody else's.
  final String? reservedPath;

  /// Where it ended up, relative to the target.
  final String? finalPath;
  final bool sidecarMissing;
  const RestoreItemRow({
    required this.id,
    required this.jobId,
    required this.fileId,
    required this.relPath,
    required this.sizeBytes,
    required this.status,
    this.reason,
    this.reservedPath,
    this.finalPath,
    required this.sidecarMissing,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['job_id'] = Variable<int>(jobId);
    map['file_id'] = Variable<String>(fileId);
    map['rel_path'] = Variable<String>(relPath);
    map['size_bytes'] = Variable<int>(sizeBytes);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || reason != null) {
      map['reason'] = Variable<String>(reason);
    }
    if (!nullToAbsent || reservedPath != null) {
      map['reserved_path'] = Variable<String>(reservedPath);
    }
    if (!nullToAbsent || finalPath != null) {
      map['final_path'] = Variable<String>(finalPath);
    }
    map['sidecar_missing'] = Variable<bool>(sidecarMissing);
    return map;
  }

  RestoreItemsCompanion toCompanion(bool nullToAbsent) {
    return RestoreItemsCompanion(
      id: Value(id),
      jobId: Value(jobId),
      fileId: Value(fileId),
      relPath: Value(relPath),
      sizeBytes: Value(sizeBytes),
      status: Value(status),
      reason: reason == null && nullToAbsent
          ? const Value.absent()
          : Value(reason),
      reservedPath: reservedPath == null && nullToAbsent
          ? const Value.absent()
          : Value(reservedPath),
      finalPath: finalPath == null && nullToAbsent
          ? const Value.absent()
          : Value(finalPath),
      sidecarMissing: Value(sidecarMissing),
    );
  }

  factory RestoreItemRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RestoreItemRow(
      id: serializer.fromJson<int>(json['id']),
      jobId: serializer.fromJson<int>(json['jobId']),
      fileId: serializer.fromJson<String>(json['fileId']),
      relPath: serializer.fromJson<String>(json['relPath']),
      sizeBytes: serializer.fromJson<int>(json['sizeBytes']),
      status: serializer.fromJson<String>(json['status']),
      reason: serializer.fromJson<String?>(json['reason']),
      reservedPath: serializer.fromJson<String?>(json['reservedPath']),
      finalPath: serializer.fromJson<String?>(json['finalPath']),
      sidecarMissing: serializer.fromJson<bool>(json['sidecarMissing']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'jobId': serializer.toJson<int>(jobId),
      'fileId': serializer.toJson<String>(fileId),
      'relPath': serializer.toJson<String>(relPath),
      'sizeBytes': serializer.toJson<int>(sizeBytes),
      'status': serializer.toJson<String>(status),
      'reason': serializer.toJson<String?>(reason),
      'reservedPath': serializer.toJson<String?>(reservedPath),
      'finalPath': serializer.toJson<String?>(finalPath),
      'sidecarMissing': serializer.toJson<bool>(sidecarMissing),
    };
  }

  RestoreItemRow copyWith({
    int? id,
    int? jobId,
    String? fileId,
    String? relPath,
    int? sizeBytes,
    String? status,
    Value<String?> reason = const Value.absent(),
    Value<String?> reservedPath = const Value.absent(),
    Value<String?> finalPath = const Value.absent(),
    bool? sidecarMissing,
  }) => RestoreItemRow(
    id: id ?? this.id,
    jobId: jobId ?? this.jobId,
    fileId: fileId ?? this.fileId,
    relPath: relPath ?? this.relPath,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    status: status ?? this.status,
    reason: reason.present ? reason.value : this.reason,
    reservedPath: reservedPath.present ? reservedPath.value : this.reservedPath,
    finalPath: finalPath.present ? finalPath.value : this.finalPath,
    sidecarMissing: sidecarMissing ?? this.sidecarMissing,
  );
  RestoreItemRow copyWithCompanion(RestoreItemsCompanion data) {
    return RestoreItemRow(
      id: data.id.present ? data.id.value : this.id,
      jobId: data.jobId.present ? data.jobId.value : this.jobId,
      fileId: data.fileId.present ? data.fileId.value : this.fileId,
      relPath: data.relPath.present ? data.relPath.value : this.relPath,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      status: data.status.present ? data.status.value : this.status,
      reason: data.reason.present ? data.reason.value : this.reason,
      reservedPath: data.reservedPath.present
          ? data.reservedPath.value
          : this.reservedPath,
      finalPath: data.finalPath.present ? data.finalPath.value : this.finalPath,
      sidecarMissing: data.sidecarMissing.present
          ? data.sidecarMissing.value
          : this.sidecarMissing,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RestoreItemRow(')
          ..write('id: $id, ')
          ..write('jobId: $jobId, ')
          ..write('fileId: $fileId, ')
          ..write('relPath: $relPath, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('status: $status, ')
          ..write('reason: $reason, ')
          ..write('reservedPath: $reservedPath, ')
          ..write('finalPath: $finalPath, ')
          ..write('sidecarMissing: $sidecarMissing')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    jobId,
    fileId,
    relPath,
    sizeBytes,
    status,
    reason,
    reservedPath,
    finalPath,
    sidecarMissing,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RestoreItemRow &&
          other.id == this.id &&
          other.jobId == this.jobId &&
          other.fileId == this.fileId &&
          other.relPath == this.relPath &&
          other.sizeBytes == this.sizeBytes &&
          other.status == this.status &&
          other.reason == this.reason &&
          other.reservedPath == this.reservedPath &&
          other.finalPath == this.finalPath &&
          other.sidecarMissing == this.sidecarMissing);
}

class RestoreItemsCompanion extends UpdateCompanion<RestoreItemRow> {
  final Value<int> id;
  final Value<int> jobId;
  final Value<String> fileId;
  final Value<String> relPath;
  final Value<int> sizeBytes;
  final Value<String> status;
  final Value<String?> reason;
  final Value<String?> reservedPath;
  final Value<String?> finalPath;
  final Value<bool> sidecarMissing;
  const RestoreItemsCompanion({
    this.id = const Value.absent(),
    this.jobId = const Value.absent(),
    this.fileId = const Value.absent(),
    this.relPath = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.status = const Value.absent(),
    this.reason = const Value.absent(),
    this.reservedPath = const Value.absent(),
    this.finalPath = const Value.absent(),
    this.sidecarMissing = const Value.absent(),
  });
  RestoreItemsCompanion.insert({
    this.id = const Value.absent(),
    required int jobId,
    required String fileId,
    required String relPath,
    required int sizeBytes,
    this.status = const Value.absent(),
    this.reason = const Value.absent(),
    this.reservedPath = const Value.absent(),
    this.finalPath = const Value.absent(),
    this.sidecarMissing = const Value.absent(),
  }) : jobId = Value(jobId),
       fileId = Value(fileId),
       relPath = Value(relPath),
       sizeBytes = Value(sizeBytes);
  static Insertable<RestoreItemRow> custom({
    Expression<int>? id,
    Expression<int>? jobId,
    Expression<String>? fileId,
    Expression<String>? relPath,
    Expression<int>? sizeBytes,
    Expression<String>? status,
    Expression<String>? reason,
    Expression<String>? reservedPath,
    Expression<String>? finalPath,
    Expression<bool>? sidecarMissing,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (jobId != null) 'job_id': jobId,
      if (fileId != null) 'file_id': fileId,
      if (relPath != null) 'rel_path': relPath,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (status != null) 'status': status,
      if (reason != null) 'reason': reason,
      if (reservedPath != null) 'reserved_path': reservedPath,
      if (finalPath != null) 'final_path': finalPath,
      if (sidecarMissing != null) 'sidecar_missing': sidecarMissing,
    });
  }

  RestoreItemsCompanion copyWith({
    Value<int>? id,
    Value<int>? jobId,
    Value<String>? fileId,
    Value<String>? relPath,
    Value<int>? sizeBytes,
    Value<String>? status,
    Value<String?>? reason,
    Value<String?>? reservedPath,
    Value<String?>? finalPath,
    Value<bool>? sidecarMissing,
  }) {
    return RestoreItemsCompanion(
      id: id ?? this.id,
      jobId: jobId ?? this.jobId,
      fileId: fileId ?? this.fileId,
      relPath: relPath ?? this.relPath,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      status: status ?? this.status,
      reason: reason ?? this.reason,
      reservedPath: reservedPath ?? this.reservedPath,
      finalPath: finalPath ?? this.finalPath,
      sidecarMissing: sidecarMissing ?? this.sidecarMissing,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (jobId.present) {
      map['job_id'] = Variable<int>(jobId.value);
    }
    if (fileId.present) {
      map['file_id'] = Variable<String>(fileId.value);
    }
    if (relPath.present) {
      map['rel_path'] = Variable<String>(relPath.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (reservedPath.present) {
      map['reserved_path'] = Variable<String>(reservedPath.value);
    }
    if (finalPath.present) {
      map['final_path'] = Variable<String>(finalPath.value);
    }
    if (sidecarMissing.present) {
      map['sidecar_missing'] = Variable<bool>(sidecarMissing.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RestoreItemsCompanion(')
          ..write('id: $id, ')
          ..write('jobId: $jobId, ')
          ..write('fileId: $fileId, ')
          ..write('relPath: $relPath, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('status: $status, ')
          ..write('reason: $reason, ')
          ..write('reservedPath: $reservedPath, ')
          ..write('finalPath: $finalPath, ')
          ..write('sidecarMissing: $sidecarMissing')
          ..write(')'))
        .toString();
  }
}

class $MlClipsTable extends MlClips with TableInfo<$MlClipsTable, MlClipRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MlClipsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _fileIdMeta = const VerificationMeta('fileId');
  @override
  late final GeneratedColumn<String> fileId = GeneratedColumn<String>(
    'file_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _vecMeta = const VerificationMeta('vec');
  @override
  late final GeneratedColumn<Uint8List> vec = GeneratedColumn<Uint8List>(
    'vec',
    aliasedName,
    true,
    type: DriftSqlType.blob,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _scaleMeta = const VerificationMeta('scale');
  @override
  late final GeneratedColumn<double> scale = GeneratedColumn<double>(
    'scale',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _scannedMsMeta = const VerificationMeta(
    'scannedMs',
  );
  @override
  late final GeneratedColumn<int> scannedMs = GeneratedColumn<int>(
    'scanned_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _shippedMeta = const VerificationMeta(
    'shipped',
  );
  @override
  late final GeneratedColumn<bool> shipped = GeneratedColumn<bool>(
    'shipped',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("shipped" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    fileId,
    version,
    vec,
    scale,
    scannedMs,
    shipped,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ml_clip';
  @override
  VerificationContext validateIntegrity(
    Insertable<MlClipRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('file_id')) {
      context.handle(
        _fileIdMeta,
        fileId.isAcceptableOrUnknown(data['file_id']!, _fileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_fileIdMeta);
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('vec')) {
      context.handle(
        _vecMeta,
        vec.isAcceptableOrUnknown(data['vec']!, _vecMeta),
      );
    }
    if (data.containsKey('scale')) {
      context.handle(
        _scaleMeta,
        scale.isAcceptableOrUnknown(data['scale']!, _scaleMeta),
      );
    }
    if (data.containsKey('scanned_ms')) {
      context.handle(
        _scannedMsMeta,
        scannedMs.isAcceptableOrUnknown(data['scanned_ms']!, _scannedMsMeta),
      );
    } else if (isInserting) {
      context.missing(_scannedMsMeta);
    }
    if (data.containsKey('shipped')) {
      context.handle(
        _shippedMeta,
        shipped.isAcceptableOrUnknown(data['shipped']!, _shippedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {fileId, version};
  @override
  MlClipRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MlClipRow(
      fileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_id'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      vec: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}vec'],
      ),
      scale: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}scale'],
      )!,
      scannedMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}scanned_ms'],
      )!,
      shipped: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}shipped'],
      )!,
    );
  }

  @override
  $MlClipsTable createAlias(String alias) {
    return $MlClipsTable(attachedDatabase, alias);
  }
}

class MlClipRow extends DataClass implements Insertable<MlClipRow> {
  final String fileId;
  final int version;

  /// One signed byte per dimension, each the component divided by [scale]. Null
  /// when the file could not be embedded.
  final Uint8List? vec;
  final double scale;
  final int scannedMs;

  /// In a shard in the bucket, written here or read from there.
  final bool shipped;
  const MlClipRow({
    required this.fileId,
    required this.version,
    this.vec,
    required this.scale,
    required this.scannedMs,
    required this.shipped,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['file_id'] = Variable<String>(fileId);
    map['version'] = Variable<int>(version);
    if (!nullToAbsent || vec != null) {
      map['vec'] = Variable<Uint8List>(vec);
    }
    map['scale'] = Variable<double>(scale);
    map['scanned_ms'] = Variable<int>(scannedMs);
    map['shipped'] = Variable<bool>(shipped);
    return map;
  }

  MlClipsCompanion toCompanion(bool nullToAbsent) {
    return MlClipsCompanion(
      fileId: Value(fileId),
      version: Value(version),
      vec: vec == null && nullToAbsent ? const Value.absent() : Value(vec),
      scale: Value(scale),
      scannedMs: Value(scannedMs),
      shipped: Value(shipped),
    );
  }

  factory MlClipRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MlClipRow(
      fileId: serializer.fromJson<String>(json['fileId']),
      version: serializer.fromJson<int>(json['version']),
      vec: serializer.fromJson<Uint8List?>(json['vec']),
      scale: serializer.fromJson<double>(json['scale']),
      scannedMs: serializer.fromJson<int>(json['scannedMs']),
      shipped: serializer.fromJson<bool>(json['shipped']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'fileId': serializer.toJson<String>(fileId),
      'version': serializer.toJson<int>(version),
      'vec': serializer.toJson<Uint8List?>(vec),
      'scale': serializer.toJson<double>(scale),
      'scannedMs': serializer.toJson<int>(scannedMs),
      'shipped': serializer.toJson<bool>(shipped),
    };
  }

  MlClipRow copyWith({
    String? fileId,
    int? version,
    Value<Uint8List?> vec = const Value.absent(),
    double? scale,
    int? scannedMs,
    bool? shipped,
  }) => MlClipRow(
    fileId: fileId ?? this.fileId,
    version: version ?? this.version,
    vec: vec.present ? vec.value : this.vec,
    scale: scale ?? this.scale,
    scannedMs: scannedMs ?? this.scannedMs,
    shipped: shipped ?? this.shipped,
  );
  MlClipRow copyWithCompanion(MlClipsCompanion data) {
    return MlClipRow(
      fileId: data.fileId.present ? data.fileId.value : this.fileId,
      version: data.version.present ? data.version.value : this.version,
      vec: data.vec.present ? data.vec.value : this.vec,
      scale: data.scale.present ? data.scale.value : this.scale,
      scannedMs: data.scannedMs.present ? data.scannedMs.value : this.scannedMs,
      shipped: data.shipped.present ? data.shipped.value : this.shipped,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MlClipRow(')
          ..write('fileId: $fileId, ')
          ..write('version: $version, ')
          ..write('vec: $vec, ')
          ..write('scale: $scale, ')
          ..write('scannedMs: $scannedMs, ')
          ..write('shipped: $shipped')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    fileId,
    version,
    $driftBlobEquality.hash(vec),
    scale,
    scannedMs,
    shipped,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MlClipRow &&
          other.fileId == this.fileId &&
          other.version == this.version &&
          $driftBlobEquality.equals(other.vec, this.vec) &&
          other.scale == this.scale &&
          other.scannedMs == this.scannedMs &&
          other.shipped == this.shipped);
}

class MlClipsCompanion extends UpdateCompanion<MlClipRow> {
  final Value<String> fileId;
  final Value<int> version;
  final Value<Uint8List?> vec;
  final Value<double> scale;
  final Value<int> scannedMs;
  final Value<bool> shipped;
  final Value<int> rowid;
  const MlClipsCompanion({
    this.fileId = const Value.absent(),
    this.version = const Value.absent(),
    this.vec = const Value.absent(),
    this.scale = const Value.absent(),
    this.scannedMs = const Value.absent(),
    this.shipped = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MlClipsCompanion.insert({
    required String fileId,
    required int version,
    this.vec = const Value.absent(),
    this.scale = const Value.absent(),
    required int scannedMs,
    this.shipped = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : fileId = Value(fileId),
       version = Value(version),
       scannedMs = Value(scannedMs);
  static Insertable<MlClipRow> custom({
    Expression<String>? fileId,
    Expression<int>? version,
    Expression<Uint8List>? vec,
    Expression<double>? scale,
    Expression<int>? scannedMs,
    Expression<bool>? shipped,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (fileId != null) 'file_id': fileId,
      if (version != null) 'version': version,
      if (vec != null) 'vec': vec,
      if (scale != null) 'scale': scale,
      if (scannedMs != null) 'scanned_ms': scannedMs,
      if (shipped != null) 'shipped': shipped,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MlClipsCompanion copyWith({
    Value<String>? fileId,
    Value<int>? version,
    Value<Uint8List?>? vec,
    Value<double>? scale,
    Value<int>? scannedMs,
    Value<bool>? shipped,
    Value<int>? rowid,
  }) {
    return MlClipsCompanion(
      fileId: fileId ?? this.fileId,
      version: version ?? this.version,
      vec: vec ?? this.vec,
      scale: scale ?? this.scale,
      scannedMs: scannedMs ?? this.scannedMs,
      shipped: shipped ?? this.shipped,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (fileId.present) {
      map['file_id'] = Variable<String>(fileId.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (vec.present) {
      map['vec'] = Variable<Uint8List>(vec.value);
    }
    if (scale.present) {
      map['scale'] = Variable<double>(scale.value);
    }
    if (scannedMs.present) {
      map['scanned_ms'] = Variable<int>(scannedMs.value);
    }
    if (shipped.present) {
      map['shipped'] = Variable<bool>(shipped.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MlClipsCompanion(')
          ..write('fileId: $fileId, ')
          ..write('version: $version, ')
          ..write('vec: $vec, ')
          ..write('scale: $scale, ')
          ..write('scannedMs: $scannedMs, ')
          ..write('shipped: $shipped, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FileStoresTable extends FileStores
    with TableInfo<$FileStoresTable, FileStoreRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FileStoresTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _fileIdMeta = const VerificationMeta('fileId');
  @override
  late final GeneratedColumn<String> fileId = GeneratedColumn<String>(
    'file_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _storeIdMeta = const VerificationMeta(
    'storeId',
  );
  @override
  late final GeneratedColumn<String> storeId = GeneratedColumn<String>(
    'store_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _presentMeta = const VerificationMeta(
    'present',
  );
  @override
  late final GeneratedColumn<bool> present = GeneratedColumn<bool>(
    'present',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("present" IN (0, 1))',
    ),
  );
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [fileId, storeId, present, hlc];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'file_stores';
  @override
  VerificationContext validateIntegrity(
    Insertable<FileStoreRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('file_id')) {
      context.handle(
        _fileIdMeta,
        fileId.isAcceptableOrUnknown(data['file_id']!, _fileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_fileIdMeta);
    }
    if (data.containsKey('store_id')) {
      context.handle(
        _storeIdMeta,
        storeId.isAcceptableOrUnknown(data['store_id']!, _storeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_storeIdMeta);
    }
    if (data.containsKey('present')) {
      context.handle(
        _presentMeta,
        present.isAcceptableOrUnknown(data['present']!, _presentMeta),
      );
    } else if (isInserting) {
      context.missing(_presentMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {fileId, storeId};
  @override
  FileStoreRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FileStoreRow(
      fileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_id'],
      )!,
      storeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}store_id'],
      )!,
      present: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}present'],
      )!,
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
    );
  }

  @override
  $FileStoresTable createAlias(String alias) {
    return $FileStoresTable(attachedDatabase, alias);
  }
}

class FileStoreRow extends DataClass implements Insertable<FileStoreRow> {
  final String fileId;
  final String storeId;
  final bool present;
  final String hlc;
  const FileStoreRow({
    required this.fileId,
    required this.storeId,
    required this.present,
    required this.hlc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['file_id'] = Variable<String>(fileId);
    map['store_id'] = Variable<String>(storeId);
    map['present'] = Variable<bool>(present);
    map['hlc'] = Variable<String>(hlc);
    return map;
  }

  FileStoresCompanion toCompanion(bool nullToAbsent) {
    return FileStoresCompanion(
      fileId: Value(fileId),
      storeId: Value(storeId),
      present: Value(present),
      hlc: Value(hlc),
    );
  }

  factory FileStoreRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FileStoreRow(
      fileId: serializer.fromJson<String>(json['fileId']),
      storeId: serializer.fromJson<String>(json['storeId']),
      present: serializer.fromJson<bool>(json['present']),
      hlc: serializer.fromJson<String>(json['hlc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'fileId': serializer.toJson<String>(fileId),
      'storeId': serializer.toJson<String>(storeId),
      'present': serializer.toJson<bool>(present),
      'hlc': serializer.toJson<String>(hlc),
    };
  }

  FileStoreRow copyWith({
    String? fileId,
    String? storeId,
    bool? present,
    String? hlc,
  }) => FileStoreRow(
    fileId: fileId ?? this.fileId,
    storeId: storeId ?? this.storeId,
    present: present ?? this.present,
    hlc: hlc ?? this.hlc,
  );
  FileStoreRow copyWithCompanion(FileStoresCompanion data) {
    return FileStoreRow(
      fileId: data.fileId.present ? data.fileId.value : this.fileId,
      storeId: data.storeId.present ? data.storeId.value : this.storeId,
      present: data.present.present ? data.present.value : this.present,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FileStoreRow(')
          ..write('fileId: $fileId, ')
          ..write('storeId: $storeId, ')
          ..write('present: $present, ')
          ..write('hlc: $hlc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(fileId, storeId, present, hlc);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FileStoreRow &&
          other.fileId == this.fileId &&
          other.storeId == this.storeId &&
          other.present == this.present &&
          other.hlc == this.hlc);
}

class FileStoresCompanion extends UpdateCompanion<FileStoreRow> {
  final Value<String> fileId;
  final Value<String> storeId;
  final Value<bool> present;
  final Value<String> hlc;
  final Value<int> rowid;
  const FileStoresCompanion({
    this.fileId = const Value.absent(),
    this.storeId = const Value.absent(),
    this.present = const Value.absent(),
    this.hlc = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FileStoresCompanion.insert({
    required String fileId,
    required String storeId,
    required bool present,
    this.hlc = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : fileId = Value(fileId),
       storeId = Value(storeId),
       present = Value(present);
  static Insertable<FileStoreRow> custom({
    Expression<String>? fileId,
    Expression<String>? storeId,
    Expression<bool>? present,
    Expression<String>? hlc,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (fileId != null) 'file_id': fileId,
      if (storeId != null) 'store_id': storeId,
      if (present != null) 'present': present,
      if (hlc != null) 'hlc': hlc,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FileStoresCompanion copyWith({
    Value<String>? fileId,
    Value<String>? storeId,
    Value<bool>? present,
    Value<String>? hlc,
    Value<int>? rowid,
  }) {
    return FileStoresCompanion(
      fileId: fileId ?? this.fileId,
      storeId: storeId ?? this.storeId,
      present: present ?? this.present,
      hlc: hlc ?? this.hlc,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (fileId.present) {
      map['file_id'] = Variable<String>(fileId.value);
    }
    if (storeId.present) {
      map['store_id'] = Variable<String>(storeId.value);
    }
    if (present.present) {
      map['present'] = Variable<bool>(present.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FileStoresCompanion(')
          ..write('fileId: $fileId, ')
          ..write('storeId: $storeId, ')
          ..write('present: $present, ')
          ..write('hlc: $hlc, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PlacementRulesTable extends PlacementRules
    with TableInfo<$PlacementRulesTable, PlacementRuleRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlacementRulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _scopeMeta = const VerificationMeta('scope');
  @override
  late final GeneratedColumn<String> scope = GeneratedColumn<String>(
    'scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetIdMeta = const VerificationMeta(
    'targetId',
  );
  @override
  late final GeneratedColumn<String> targetId = GeneratedColumn<String>(
    'target_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _storesMeta = const VerificationMeta('stores');
  @override
  late final GeneratedColumn<String> stores = GeneratedColumn<String>(
    'stores',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [scope, targetId, stores, hlc];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'placement_rules';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlacementRuleRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('scope')) {
      context.handle(
        _scopeMeta,
        scope.isAcceptableOrUnknown(data['scope']!, _scopeMeta),
      );
    } else if (isInserting) {
      context.missing(_scopeMeta);
    }
    if (data.containsKey('target_id')) {
      context.handle(
        _targetIdMeta,
        targetId.isAcceptableOrUnknown(data['target_id']!, _targetIdMeta),
      );
    } else if (isInserting) {
      context.missing(_targetIdMeta);
    }
    if (data.containsKey('stores')) {
      context.handle(
        _storesMeta,
        stores.isAcceptableOrUnknown(data['stores']!, _storesMeta),
      );
    }
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {scope, targetId};
  @override
  PlacementRuleRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlacementRuleRow(
      scope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope'],
      )!,
      targetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_id'],
      )!,
      stores: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stores'],
      )!,
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
    );
  }

  @override
  $PlacementRulesTable createAlias(String alias) {
    return $PlacementRulesTable(attachedDatabase, alias);
  }
}

class PlacementRuleRow extends DataClass
    implements Insertable<PlacementRuleRow> {
  final String scope;
  final String targetId;

  /// Store ids joined by `,`, sorted. Ids are UUIDs and never hold a comma.
  final String stores;
  final String hlc;
  const PlacementRuleRow({
    required this.scope,
    required this.targetId,
    required this.stores,
    required this.hlc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['scope'] = Variable<String>(scope);
    map['target_id'] = Variable<String>(targetId);
    map['stores'] = Variable<String>(stores);
    map['hlc'] = Variable<String>(hlc);
    return map;
  }

  PlacementRulesCompanion toCompanion(bool nullToAbsent) {
    return PlacementRulesCompanion(
      scope: Value(scope),
      targetId: Value(targetId),
      stores: Value(stores),
      hlc: Value(hlc),
    );
  }

  factory PlacementRuleRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlacementRuleRow(
      scope: serializer.fromJson<String>(json['scope']),
      targetId: serializer.fromJson<String>(json['targetId']),
      stores: serializer.fromJson<String>(json['stores']),
      hlc: serializer.fromJson<String>(json['hlc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'scope': serializer.toJson<String>(scope),
      'targetId': serializer.toJson<String>(targetId),
      'stores': serializer.toJson<String>(stores),
      'hlc': serializer.toJson<String>(hlc),
    };
  }

  PlacementRuleRow copyWith({
    String? scope,
    String? targetId,
    String? stores,
    String? hlc,
  }) => PlacementRuleRow(
    scope: scope ?? this.scope,
    targetId: targetId ?? this.targetId,
    stores: stores ?? this.stores,
    hlc: hlc ?? this.hlc,
  );
  PlacementRuleRow copyWithCompanion(PlacementRulesCompanion data) {
    return PlacementRuleRow(
      scope: data.scope.present ? data.scope.value : this.scope,
      targetId: data.targetId.present ? data.targetId.value : this.targetId,
      stores: data.stores.present ? data.stores.value : this.stores,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlacementRuleRow(')
          ..write('scope: $scope, ')
          ..write('targetId: $targetId, ')
          ..write('stores: $stores, ')
          ..write('hlc: $hlc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(scope, targetId, stores, hlc);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlacementRuleRow &&
          other.scope == this.scope &&
          other.targetId == this.targetId &&
          other.stores == this.stores &&
          other.hlc == this.hlc);
}

class PlacementRulesCompanion extends UpdateCompanion<PlacementRuleRow> {
  final Value<String> scope;
  final Value<String> targetId;
  final Value<String> stores;
  final Value<String> hlc;
  final Value<int> rowid;
  const PlacementRulesCompanion({
    this.scope = const Value.absent(),
    this.targetId = const Value.absent(),
    this.stores = const Value.absent(),
    this.hlc = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PlacementRulesCompanion.insert({
    required String scope,
    required String targetId,
    this.stores = const Value.absent(),
    this.hlc = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : scope = Value(scope),
       targetId = Value(targetId);
  static Insertable<PlacementRuleRow> custom({
    Expression<String>? scope,
    Expression<String>? targetId,
    Expression<String>? stores,
    Expression<String>? hlc,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (scope != null) 'scope': scope,
      if (targetId != null) 'target_id': targetId,
      if (stores != null) 'stores': stores,
      if (hlc != null) 'hlc': hlc,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PlacementRulesCompanion copyWith({
    Value<String>? scope,
    Value<String>? targetId,
    Value<String>? stores,
    Value<String>? hlc,
    Value<int>? rowid,
  }) {
    return PlacementRulesCompanion(
      scope: scope ?? this.scope,
      targetId: targetId ?? this.targetId,
      stores: stores ?? this.stores,
      hlc: hlc ?? this.hlc,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (scope.present) {
      map['scope'] = Variable<String>(scope.value);
    }
    if (targetId.present) {
      map['target_id'] = Variable<String>(targetId.value);
    }
    if (stores.present) {
      map['stores'] = Variable<String>(stores.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlacementRulesCompanion(')
          ..write('scope: $scope, ')
          ..write('targetId: $targetId, ')
          ..write('stores: $stores, ')
          ..write('hlc: $hlc, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DeletedContentsTable extends DeletedContents
    with TableInfo<$DeletedContentsTable, DeletedContentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DeletedContentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _fingerprintMeta = const VerificationMeta(
    'fingerprint',
  );
  @override
  late final GeneratedColumn<String> fingerprint = GeneratedColumn<String>(
    'fingerprint',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
  );
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [fingerprint, deleted, hlc];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'deleted_contents';
  @override
  VerificationContext validateIntegrity(
    Insertable<DeletedContentRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('fingerprint')) {
      context.handle(
        _fingerprintMeta,
        fingerprint.isAcceptableOrUnknown(
          data['fingerprint']!,
          _fingerprintMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_fingerprintMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    } else if (isInserting) {
      context.missing(_deletedMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {fingerprint};
  @override
  DeletedContentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DeletedContentRow(
      fingerprint: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fingerprint'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
    );
  }

  @override
  $DeletedContentsTable createAlias(String alias) {
    return $DeletedContentsTable(attachedDatabase, alias);
  }
}

class DeletedContentRow extends DataClass
    implements Insertable<DeletedContentRow> {
  final String fingerprint;
  final bool deleted;
  final String hlc;
  const DeletedContentRow({
    required this.fingerprint,
    required this.deleted,
    required this.hlc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['fingerprint'] = Variable<String>(fingerprint);
    map['deleted'] = Variable<bool>(deleted);
    map['hlc'] = Variable<String>(hlc);
    return map;
  }

  DeletedContentsCompanion toCompanion(bool nullToAbsent) {
    return DeletedContentsCompanion(
      fingerprint: Value(fingerprint),
      deleted: Value(deleted),
      hlc: Value(hlc),
    );
  }

  factory DeletedContentRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DeletedContentRow(
      fingerprint: serializer.fromJson<String>(json['fingerprint']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      hlc: serializer.fromJson<String>(json['hlc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'fingerprint': serializer.toJson<String>(fingerprint),
      'deleted': serializer.toJson<bool>(deleted),
      'hlc': serializer.toJson<String>(hlc),
    };
  }

  DeletedContentRow copyWith({
    String? fingerprint,
    bool? deleted,
    String? hlc,
  }) => DeletedContentRow(
    fingerprint: fingerprint ?? this.fingerprint,
    deleted: deleted ?? this.deleted,
    hlc: hlc ?? this.hlc,
  );
  DeletedContentRow copyWithCompanion(DeletedContentsCompanion data) {
    return DeletedContentRow(
      fingerprint: data.fingerprint.present
          ? data.fingerprint.value
          : this.fingerprint,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DeletedContentRow(')
          ..write('fingerprint: $fingerprint, ')
          ..write('deleted: $deleted, ')
          ..write('hlc: $hlc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(fingerprint, deleted, hlc);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DeletedContentRow &&
          other.fingerprint == this.fingerprint &&
          other.deleted == this.deleted &&
          other.hlc == this.hlc);
}

class DeletedContentsCompanion extends UpdateCompanion<DeletedContentRow> {
  final Value<String> fingerprint;
  final Value<bool> deleted;
  final Value<String> hlc;
  final Value<int> rowid;
  const DeletedContentsCompanion({
    this.fingerprint = const Value.absent(),
    this.deleted = const Value.absent(),
    this.hlc = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DeletedContentsCompanion.insert({
    required String fingerprint,
    required bool deleted,
    this.hlc = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : fingerprint = Value(fingerprint),
       deleted = Value(deleted);
  static Insertable<DeletedContentRow> custom({
    Expression<String>? fingerprint,
    Expression<bool>? deleted,
    Expression<String>? hlc,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (fingerprint != null) 'fingerprint': fingerprint,
      if (deleted != null) 'deleted': deleted,
      if (hlc != null) 'hlc': hlc,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DeletedContentsCompanion copyWith({
    Value<String>? fingerprint,
    Value<bool>? deleted,
    Value<String>? hlc,
    Value<int>? rowid,
  }) {
    return DeletedContentsCompanion(
      fingerprint: fingerprint ?? this.fingerprint,
      deleted: deleted ?? this.deleted,
      hlc: hlc ?? this.hlc,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (fingerprint.present) {
      map['fingerprint'] = Variable<String>(fingerprint.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DeletedContentsCompanion(')
          ..write('fingerprint: $fingerprint, ')
          ..write('deleted: $deleted, ')
          ..write('hlc: $hlc, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LeavingCopiesTable extends LeavingCopies
    with TableInfo<$LeavingCopiesTable, LeavingCopyRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LeavingCopiesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _fileIdMeta = const VerificationMeta('fileId');
  @override
  late final GeneratedColumn<String> fileId = GeneratedColumn<String>(
    'file_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _storeIdMeta = const VerificationMeta(
    'storeId',
  );
  @override
  late final GeneratedColumn<String> storeId = GeneratedColumn<String>(
    'store_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sinceMsMeta = const VerificationMeta(
    'sinceMs',
  );
  @override
  late final GeneratedColumn<int> sinceMs = GeneratedColumn<int>(
    'since_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [fileId, storeId, sinceMs, hlc];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'leaving_copies';
  @override
  VerificationContext validateIntegrity(
    Insertable<LeavingCopyRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('file_id')) {
      context.handle(
        _fileIdMeta,
        fileId.isAcceptableOrUnknown(data['file_id']!, _fileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_fileIdMeta);
    }
    if (data.containsKey('store_id')) {
      context.handle(
        _storeIdMeta,
        storeId.isAcceptableOrUnknown(data['store_id']!, _storeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_storeIdMeta);
    }
    if (data.containsKey('since_ms')) {
      context.handle(
        _sinceMsMeta,
        sinceMs.isAcceptableOrUnknown(data['since_ms']!, _sinceMsMeta),
      );
    }
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {fileId, storeId};
  @override
  LeavingCopyRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LeavingCopyRow(
      fileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_id'],
      )!,
      storeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}store_id'],
      )!,
      sinceMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}since_ms'],
      ),
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
    );
  }

  @override
  $LeavingCopiesTable createAlias(String alias) {
    return $LeavingCopiesTable(attachedDatabase, alias);
  }
}

class LeavingCopyRow extends DataClass implements Insertable<LeavingCopyRow> {
  final String fileId;
  final String storeId;
  final int? sinceMs;
  final String hlc;
  const LeavingCopyRow({
    required this.fileId,
    required this.storeId,
    this.sinceMs,
    required this.hlc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['file_id'] = Variable<String>(fileId);
    map['store_id'] = Variable<String>(storeId);
    if (!nullToAbsent || sinceMs != null) {
      map['since_ms'] = Variable<int>(sinceMs);
    }
    map['hlc'] = Variable<String>(hlc);
    return map;
  }

  LeavingCopiesCompanion toCompanion(bool nullToAbsent) {
    return LeavingCopiesCompanion(
      fileId: Value(fileId),
      storeId: Value(storeId),
      sinceMs: sinceMs == null && nullToAbsent
          ? const Value.absent()
          : Value(sinceMs),
      hlc: Value(hlc),
    );
  }

  factory LeavingCopyRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LeavingCopyRow(
      fileId: serializer.fromJson<String>(json['fileId']),
      storeId: serializer.fromJson<String>(json['storeId']),
      sinceMs: serializer.fromJson<int?>(json['sinceMs']),
      hlc: serializer.fromJson<String>(json['hlc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'fileId': serializer.toJson<String>(fileId),
      'storeId': serializer.toJson<String>(storeId),
      'sinceMs': serializer.toJson<int?>(sinceMs),
      'hlc': serializer.toJson<String>(hlc),
    };
  }

  LeavingCopyRow copyWith({
    String? fileId,
    String? storeId,
    Value<int?> sinceMs = const Value.absent(),
    String? hlc,
  }) => LeavingCopyRow(
    fileId: fileId ?? this.fileId,
    storeId: storeId ?? this.storeId,
    sinceMs: sinceMs.present ? sinceMs.value : this.sinceMs,
    hlc: hlc ?? this.hlc,
  );
  LeavingCopyRow copyWithCompanion(LeavingCopiesCompanion data) {
    return LeavingCopyRow(
      fileId: data.fileId.present ? data.fileId.value : this.fileId,
      storeId: data.storeId.present ? data.storeId.value : this.storeId,
      sinceMs: data.sinceMs.present ? data.sinceMs.value : this.sinceMs,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LeavingCopyRow(')
          ..write('fileId: $fileId, ')
          ..write('storeId: $storeId, ')
          ..write('sinceMs: $sinceMs, ')
          ..write('hlc: $hlc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(fileId, storeId, sinceMs, hlc);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LeavingCopyRow &&
          other.fileId == this.fileId &&
          other.storeId == this.storeId &&
          other.sinceMs == this.sinceMs &&
          other.hlc == this.hlc);
}

class LeavingCopiesCompanion extends UpdateCompanion<LeavingCopyRow> {
  final Value<String> fileId;
  final Value<String> storeId;
  final Value<int?> sinceMs;
  final Value<String> hlc;
  final Value<int> rowid;
  const LeavingCopiesCompanion({
    this.fileId = const Value.absent(),
    this.storeId = const Value.absent(),
    this.sinceMs = const Value.absent(),
    this.hlc = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LeavingCopiesCompanion.insert({
    required String fileId,
    required String storeId,
    this.sinceMs = const Value.absent(),
    this.hlc = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : fileId = Value(fileId),
       storeId = Value(storeId);
  static Insertable<LeavingCopyRow> custom({
    Expression<String>? fileId,
    Expression<String>? storeId,
    Expression<int>? sinceMs,
    Expression<String>? hlc,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (fileId != null) 'file_id': fileId,
      if (storeId != null) 'store_id': storeId,
      if (sinceMs != null) 'since_ms': sinceMs,
      if (hlc != null) 'hlc': hlc,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LeavingCopiesCompanion copyWith({
    Value<String>? fileId,
    Value<String>? storeId,
    Value<int?>? sinceMs,
    Value<String>? hlc,
    Value<int>? rowid,
  }) {
    return LeavingCopiesCompanion(
      fileId: fileId ?? this.fileId,
      storeId: storeId ?? this.storeId,
      sinceMs: sinceMs ?? this.sinceMs,
      hlc: hlc ?? this.hlc,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (fileId.present) {
      map['file_id'] = Variable<String>(fileId.value);
    }
    if (storeId.present) {
      map['store_id'] = Variable<String>(storeId.value);
    }
    if (sinceMs.present) {
      map['since_ms'] = Variable<int>(sinceMs.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LeavingCopiesCompanion(')
          ..write('fileId: $fileId, ')
          ..write('storeId: $storeId, ')
          ..write('sinceMs: $sinceMs, ')
          ..write('hlc: $hlc, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DeviceRevocationsTable extends DeviceRevocations
    with TableInfo<$DeviceRevocationsTable, DeviceRevocationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DeviceRevocationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _targetIdMeta = const VerificationMeta(
    'targetId',
  );
  @override
  late final GeneratedColumn<String> targetId = GeneratedColumn<String>(
    'target_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _revokerIdMeta = const VerificationMeta(
    'revokerId',
  );
  @override
  late final GeneratedColumn<String> revokerId = GeneratedColumn<String>(
    'revoker_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _seenSeqMeta = const VerificationMeta(
    'seenSeq',
  );
  @override
  late final GeneratedColumn<int> seenSeq = GeneratedColumn<int>(
    'seen_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _batchSeqMeta = const VerificationMeta(
    'batchSeq',
  );
  @override
  late final GeneratedColumn<int> batchSeq = GeneratedColumn<int>(
    'batch_seq',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _targetKeyMeta = const VerificationMeta(
    'targetKey',
  );
  @override
  late final GeneratedColumn<String> targetKey = GeneratedColumn<String>(
    'target_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _targetSignedFromMeta = const VerificationMeta(
    'targetSignedFrom',
  );
  @override
  late final GeneratedColumn<int> targetSignedFrom = GeneratedColumn<int>(
    'target_signed_from',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    targetId,
    revokerId,
    hlc,
    seenSeq,
    batchSeq,
    targetKey,
    targetSignedFrom,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'device_revocations';
  @override
  VerificationContext validateIntegrity(
    Insertable<DeviceRevocationRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('target_id')) {
      context.handle(
        _targetIdMeta,
        targetId.isAcceptableOrUnknown(data['target_id']!, _targetIdMeta),
      );
    } else if (isInserting) {
      context.missing(_targetIdMeta);
    }
    if (data.containsKey('revoker_id')) {
      context.handle(
        _revokerIdMeta,
        revokerId.isAcceptableOrUnknown(data['revoker_id']!, _revokerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_revokerIdMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('seen_seq')) {
      context.handle(
        _seenSeqMeta,
        seenSeq.isAcceptableOrUnknown(data['seen_seq']!, _seenSeqMeta),
      );
    } else if (isInserting) {
      context.missing(_seenSeqMeta);
    }
    if (data.containsKey('batch_seq')) {
      context.handle(
        _batchSeqMeta,
        batchSeq.isAcceptableOrUnknown(data['batch_seq']!, _batchSeqMeta),
      );
    }
    if (data.containsKey('target_key')) {
      context.handle(
        _targetKeyMeta,
        targetKey.isAcceptableOrUnknown(data['target_key']!, _targetKeyMeta),
      );
    }
    if (data.containsKey('target_signed_from')) {
      context.handle(
        _targetSignedFromMeta,
        targetSignedFrom.isAcceptableOrUnknown(
          data['target_signed_from']!,
          _targetSignedFromMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {targetId, revokerId, hlc};
  @override
  DeviceRevocationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DeviceRevocationRow(
      targetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_id'],
      )!,
      revokerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}revoker_id'],
      )!,
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
      seenSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seen_seq'],
      )!,
      batchSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}batch_seq'],
      ),
      targetKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_key'],
      ),
      targetSignedFrom: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}target_signed_from'],
      ),
    );
  }

  @override
  $DeviceRevocationsTable createAlias(String alias) {
    return $DeviceRevocationsTable(attachedDatabase, alias);
  }
}

class DeviceRevocationRow extends DataClass
    implements Insertable<DeviceRevocationRow> {
  final String targetId;
  final String revokerId;
  final String hlc;
  final int seenSeq;

  /// Seq of the revoker's batch that carried the op, once known.
  final int? batchSeq;
  final String? targetKey;
  final int? targetSignedFrom;
  const DeviceRevocationRow({
    required this.targetId,
    required this.revokerId,
    required this.hlc,
    required this.seenSeq,
    this.batchSeq,
    this.targetKey,
    this.targetSignedFrom,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['target_id'] = Variable<String>(targetId);
    map['revoker_id'] = Variable<String>(revokerId);
    map['hlc'] = Variable<String>(hlc);
    map['seen_seq'] = Variable<int>(seenSeq);
    if (!nullToAbsent || batchSeq != null) {
      map['batch_seq'] = Variable<int>(batchSeq);
    }
    if (!nullToAbsent || targetKey != null) {
      map['target_key'] = Variable<String>(targetKey);
    }
    if (!nullToAbsent || targetSignedFrom != null) {
      map['target_signed_from'] = Variable<int>(targetSignedFrom);
    }
    return map;
  }

  DeviceRevocationsCompanion toCompanion(bool nullToAbsent) {
    return DeviceRevocationsCompanion(
      targetId: Value(targetId),
      revokerId: Value(revokerId),
      hlc: Value(hlc),
      seenSeq: Value(seenSeq),
      batchSeq: batchSeq == null && nullToAbsent
          ? const Value.absent()
          : Value(batchSeq),
      targetKey: targetKey == null && nullToAbsent
          ? const Value.absent()
          : Value(targetKey),
      targetSignedFrom: targetSignedFrom == null && nullToAbsent
          ? const Value.absent()
          : Value(targetSignedFrom),
    );
  }

  factory DeviceRevocationRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DeviceRevocationRow(
      targetId: serializer.fromJson<String>(json['targetId']),
      revokerId: serializer.fromJson<String>(json['revokerId']),
      hlc: serializer.fromJson<String>(json['hlc']),
      seenSeq: serializer.fromJson<int>(json['seenSeq']),
      batchSeq: serializer.fromJson<int?>(json['batchSeq']),
      targetKey: serializer.fromJson<String?>(json['targetKey']),
      targetSignedFrom: serializer.fromJson<int?>(json['targetSignedFrom']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'targetId': serializer.toJson<String>(targetId),
      'revokerId': serializer.toJson<String>(revokerId),
      'hlc': serializer.toJson<String>(hlc),
      'seenSeq': serializer.toJson<int>(seenSeq),
      'batchSeq': serializer.toJson<int?>(batchSeq),
      'targetKey': serializer.toJson<String?>(targetKey),
      'targetSignedFrom': serializer.toJson<int?>(targetSignedFrom),
    };
  }

  DeviceRevocationRow copyWith({
    String? targetId,
    String? revokerId,
    String? hlc,
    int? seenSeq,
    Value<int?> batchSeq = const Value.absent(),
    Value<String?> targetKey = const Value.absent(),
    Value<int?> targetSignedFrom = const Value.absent(),
  }) => DeviceRevocationRow(
    targetId: targetId ?? this.targetId,
    revokerId: revokerId ?? this.revokerId,
    hlc: hlc ?? this.hlc,
    seenSeq: seenSeq ?? this.seenSeq,
    batchSeq: batchSeq.present ? batchSeq.value : this.batchSeq,
    targetKey: targetKey.present ? targetKey.value : this.targetKey,
    targetSignedFrom: targetSignedFrom.present
        ? targetSignedFrom.value
        : this.targetSignedFrom,
  );
  DeviceRevocationRow copyWithCompanion(DeviceRevocationsCompanion data) {
    return DeviceRevocationRow(
      targetId: data.targetId.present ? data.targetId.value : this.targetId,
      revokerId: data.revokerId.present ? data.revokerId.value : this.revokerId,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      seenSeq: data.seenSeq.present ? data.seenSeq.value : this.seenSeq,
      batchSeq: data.batchSeq.present ? data.batchSeq.value : this.batchSeq,
      targetKey: data.targetKey.present ? data.targetKey.value : this.targetKey,
      targetSignedFrom: data.targetSignedFrom.present
          ? data.targetSignedFrom.value
          : this.targetSignedFrom,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DeviceRevocationRow(')
          ..write('targetId: $targetId, ')
          ..write('revokerId: $revokerId, ')
          ..write('hlc: $hlc, ')
          ..write('seenSeq: $seenSeq, ')
          ..write('batchSeq: $batchSeq, ')
          ..write('targetKey: $targetKey, ')
          ..write('targetSignedFrom: $targetSignedFrom')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    targetId,
    revokerId,
    hlc,
    seenSeq,
    batchSeq,
    targetKey,
    targetSignedFrom,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DeviceRevocationRow &&
          other.targetId == this.targetId &&
          other.revokerId == this.revokerId &&
          other.hlc == this.hlc &&
          other.seenSeq == this.seenSeq &&
          other.batchSeq == this.batchSeq &&
          other.targetKey == this.targetKey &&
          other.targetSignedFrom == this.targetSignedFrom);
}

class DeviceRevocationsCompanion extends UpdateCompanion<DeviceRevocationRow> {
  final Value<String> targetId;
  final Value<String> revokerId;
  final Value<String> hlc;
  final Value<int> seenSeq;
  final Value<int?> batchSeq;
  final Value<String?> targetKey;
  final Value<int?> targetSignedFrom;
  final Value<int> rowid;
  const DeviceRevocationsCompanion({
    this.targetId = const Value.absent(),
    this.revokerId = const Value.absent(),
    this.hlc = const Value.absent(),
    this.seenSeq = const Value.absent(),
    this.batchSeq = const Value.absent(),
    this.targetKey = const Value.absent(),
    this.targetSignedFrom = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DeviceRevocationsCompanion.insert({
    required String targetId,
    required String revokerId,
    required String hlc,
    required int seenSeq,
    this.batchSeq = const Value.absent(),
    this.targetKey = const Value.absent(),
    this.targetSignedFrom = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : targetId = Value(targetId),
       revokerId = Value(revokerId),
       hlc = Value(hlc),
       seenSeq = Value(seenSeq);
  static Insertable<DeviceRevocationRow> custom({
    Expression<String>? targetId,
    Expression<String>? revokerId,
    Expression<String>? hlc,
    Expression<int>? seenSeq,
    Expression<int>? batchSeq,
    Expression<String>? targetKey,
    Expression<int>? targetSignedFrom,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (targetId != null) 'target_id': targetId,
      if (revokerId != null) 'revoker_id': revokerId,
      if (hlc != null) 'hlc': hlc,
      if (seenSeq != null) 'seen_seq': seenSeq,
      if (batchSeq != null) 'batch_seq': batchSeq,
      if (targetKey != null) 'target_key': targetKey,
      if (targetSignedFrom != null) 'target_signed_from': targetSignedFrom,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DeviceRevocationsCompanion copyWith({
    Value<String>? targetId,
    Value<String>? revokerId,
    Value<String>? hlc,
    Value<int>? seenSeq,
    Value<int?>? batchSeq,
    Value<String?>? targetKey,
    Value<int?>? targetSignedFrom,
    Value<int>? rowid,
  }) {
    return DeviceRevocationsCompanion(
      targetId: targetId ?? this.targetId,
      revokerId: revokerId ?? this.revokerId,
      hlc: hlc ?? this.hlc,
      seenSeq: seenSeq ?? this.seenSeq,
      batchSeq: batchSeq ?? this.batchSeq,
      targetKey: targetKey ?? this.targetKey,
      targetSignedFrom: targetSignedFrom ?? this.targetSignedFrom,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (targetId.present) {
      map['target_id'] = Variable<String>(targetId.value);
    }
    if (revokerId.present) {
      map['revoker_id'] = Variable<String>(revokerId.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (seenSeq.present) {
      map['seen_seq'] = Variable<int>(seenSeq.value);
    }
    if (batchSeq.present) {
      map['batch_seq'] = Variable<int>(batchSeq.value);
    }
    if (targetKey.present) {
      map['target_key'] = Variable<String>(targetKey.value);
    }
    if (targetSignedFrom.present) {
      map['target_signed_from'] = Variable<int>(targetSignedFrom.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DeviceRevocationsCompanion(')
          ..write('targetId: $targetId, ')
          ..write('revokerId: $revokerId, ')
          ..write('hlc: $hlc, ')
          ..write('seenSeq: $seenSeq, ')
          ..write('batchSeq: $batchSeq, ')
          ..write('targetKey: $targetKey, ')
          ..write('targetSignedFrom: $targetSignedFrom, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$LibraryDb extends GeneratedDatabase {
  _$LibraryDb(QueryExecutor e) : super(e);
  $LibraryDbManager get managers => $LibraryDbManager(this);
  late final $FilesTable files = $FilesTable(this);
  late final $CollectionsTable collections = $CollectionsTable(this);
  late final $FileCollectionsTable fileCollections = $FileCollectionsTable(
    this,
  );
  late final $DevicesTable devices = $DevicesTable(this);
  late final $SyncCursorsTable syncCursors = $SyncCursorsTable(this);
  late final $OutboxTable outbox = $OutboxTable(this);
  late final $KvTable kv = $KvTable(this);
  late final $UploadQueueTable uploadQueue = $UploadQueueTable(this);
  late final $SourceItemsTable sourceItems = $SourceItemsTable(this);
  late final $ThumbCacheTable thumbCache = $ThumbCacheTable(this);
  late final $UnknownOpsTable unknownOps = $UnknownOpsTable(this);
  late final $LibrarySettingRowsTable librarySettingRows =
      $LibrarySettingRowsTable(this);
  late final $FacesTable faces = $FacesTable(this);
  late final $FaceScansTable faceScans = $FaceScansTable(this);
  late final $MlShardsTable mlShards = $MlShardsTable(this);
  late final $MlTextsTable mlTexts = $MlTextsTable(this);
  late final $PersonsTable persons = $PersonsTable(this);
  late final $FaceAssignmentsTable faceAssignments = $FaceAssignmentsTable(
    this,
  );
  late final $NearHashesTable nearHashes = $NearHashesTable(this);
  late final $NearDismissalsTable nearDismissals = $NearDismissalsTable(this);
  late final $ThumbPackEntriesTable thumbPackEntries = $ThumbPackEntriesTable(
    this,
  );
  late final $ThumbPackIndexesTable thumbPackIndexes = $ThumbPackIndexesTable(
    this,
  );
  late final $UploadOperationsTable uploadOperations = $UploadOperationsTable(
    this,
  );
  late final $RestoreJobsTable restoreJobs = $RestoreJobsTable(this);
  late final $RestoreItemsTable restoreItems = $RestoreItemsTable(this);
  late final $MlClipsTable mlClips = $MlClipsTable(this);
  late final $FileStoresTable fileStores = $FileStoresTable(this);
  late final $PlacementRulesTable placementRules = $PlacementRulesTable(this);
  late final $DeletedContentsTable deletedContents = $DeletedContentsTable(
    this,
  );
  late final $LeavingCopiesTable leavingCopies = $LeavingCopiesTable(this);
  late final $DeviceRevocationsTable deviceRevocations =
      $DeviceRevocationsTable(this);
  late final Index filesCaptureMs = Index(
    'files_capture_ms',
    'CREATE INDEX files_capture_ms ON files (capture_ms)',
  );
  late final Index filesContentHash = Index(
    'files_content_hash',
    'CREATE INDEX files_content_hash ON files (content_hash)',
  );
  late final Index filesTrashedMs = Index(
    'files_trashed_ms',
    'CREATE INDEX files_trashed_ms ON files (trashed_ms)',
  );
  late final Index filesPairId = Index(
    'files_pair_id',
    'CREATE INDEX files_pair_id ON files (pair_id)',
  );
  late final Index filesLatLon = Index(
    'files_lat_lon',
    'CREATE INDEX files_lat_lon ON files (lat, lon)',
  );
  late final Index filesCaptureSource = Index(
    'files_capture_source',
    'CREATE INDEX files_capture_source ON files (capture_source)',
  );
  late final Index filesQuarterTurns = Index(
    'files_quarter_turns',
    'CREATE INDEX files_quarter_turns ON files (quarter_turns)',
  );
  late final Index fileCollectionsCollection = Index(
    'file_collections_collection',
    'CREATE INDEX file_collections_collection ON file_collections (collection_id)',
  );
  late final Index outboxUploadedSeq = Index(
    'outbox_uploaded_seq',
    'CREATE INDEX outbox_uploaded_seq ON outbox (uploaded_seq)',
  );
  late final Index uploadQueueStatus = Index(
    'upload_queue_status',
    'CREATE INDEX upload_queue_status ON upload_queue (status, id, size_bytes, operation_id)',
  );
  late final Index uploadQueueSource = Index(
    'upload_queue_source',
    'CREATE INDEX upload_queue_source ON upload_queue (source_kind, source_id, status, operation_id)',
  );
  late final Index uploadQueueCollection = Index(
    'upload_queue_collection',
    'CREATE INDEX upload_queue_collection ON upload_queue (collection_id, source_kind, status, size_bytes, operation_id)',
  );
  late final Index uploadQueueOperation = Index(
    'upload_queue_operation',
    'CREATE INDEX upload_queue_operation ON upload_queue (operation_id, status, id, size_bytes)',
  );
  late final Index sourceItemsContentHash = Index(
    'source_items_content_hash',
    'CREATE INDEX source_items_content_hash ON source_items (content_hash)',
  );
  late final Index thumbCacheLastAccess = Index(
    'thumb_cache_last_access',
    'CREATE INDEX thumb_cache_last_access ON thumb_cache (last_access_ms)',
  );
  late final Index facesFileId = Index(
    'faces_file_id',
    'CREATE INDEX faces_file_id ON faces (file_id)',
  );
  late final Index facesClusterId = Index(
    'faces_cluster_id',
    'CREATE INDEX faces_cluster_id ON faces (cluster_id)',
  );
  late final Index thumbPackEntriesPack = Index(
    'thumb_pack_entries_pack',
    'CREATE INDEX thumb_pack_entries_pack ON thumb_pack_entries (pack_id, byte_offset)',
  );
  late final Index restoreItemsJobStatus = Index(
    'restore_items_job_status',
    'CREATE INDEX restore_items_job_status ON restore_items (job_id, status)',
  );
  late final Index fileStoresStore = Index(
    'file_stores_store',
    'CREATE INDEX file_stores_store ON file_stores (store_id, present)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    files,
    collections,
    fileCollections,
    devices,
    syncCursors,
    outbox,
    kv,
    uploadQueue,
    sourceItems,
    thumbCache,
    unknownOps,
    librarySettingRows,
    faces,
    faceScans,
    mlShards,
    mlTexts,
    persons,
    faceAssignments,
    nearHashes,
    nearDismissals,
    thumbPackEntries,
    thumbPackIndexes,
    uploadOperations,
    restoreJobs,
    restoreItems,
    mlClips,
    fileStores,
    placementRules,
    deletedContents,
    leavingCopies,
    deviceRevocations,
    filesCaptureMs,
    filesContentHash,
    filesTrashedMs,
    filesPairId,
    filesLatLon,
    filesCaptureSource,
    filesQuarterTurns,
    fileCollectionsCollection,
    outboxUploadedSeq,
    uploadQueueStatus,
    uploadQueueSource,
    uploadQueueCollection,
    uploadQueueOperation,
    sourceItemsContentHash,
    thumbCacheLastAccess,
    facesFileId,
    facesClusterId,
    thumbPackEntriesPack,
    restoreItemsJobStatus,
    fileStoresStore,
  ];
}

typedef $$FilesTableCreateCompanionBuilder = FilesCompanion Function({
  required String id,
  Value<String> createdHlc,
  Value<String> metaSealed,
  Value<String?> metaJson,
  Value<String> metaHlc,
  Value<String?> primaryCollectionId,
  Value<int> originalBytes,
  Value<int> thumbSBytes,
  Value<int> thumbLBytes,
  Value<int> fileEncVersion,
  Value<int> blobEncVersion,
  Value<int?> captureMs,
  Value<int?> tzOffsetMin,
  Value<String?> contentHash,
  Value<String?> mime,
  Value<String?> kind,
  Value<int?> width,
  Value<int?> height,
  Value<int?> durationMs,
  Value<int?> sizeBytes,
  Value<String?> fileName,
  Value<String?> pairId,
  Value<String?> pairRole,
  Value<double?> lat,
  Value<double?> lon,
  Value<String?> captureSource,
  Value<int> quarterTurns,
  Value<String?> editJson,
  Value<bool> favorite,
  Value<String> favoriteHlc,
  Value<bool> archived,
  Value<String> archivedHlc,
  Value<bool> hidden,
  Value<String> hiddenHlc,
  Value<int?> trashedMs,
  Value<String> trashHlc,
  Value<String?> deletedHlc,
  Value<int> rowid,
});
typedef $$FilesTableUpdateCompanionBuilder = FilesCompanion Function({
  Value<String> id,
  Value<String> createdHlc,
  Value<String> metaSealed,
  Value<String?> metaJson,
  Value<String> metaHlc,
  Value<String?> primaryCollectionId,
  Value<int> originalBytes,
  Value<int> thumbSBytes,
  Value<int> thumbLBytes,
  Value<int> fileEncVersion,
  Value<int> blobEncVersion,
  Value<int?> captureMs,
  Value<int?> tzOffsetMin,
  Value<String?> contentHash,
  Value<String?> mime,
  Value<String?> kind,
  Value<int?> width,
  Value<int?> height,
  Value<int?> durationMs,
  Value<int?> sizeBytes,
  Value<String?> fileName,
  Value<String?> pairId,
  Value<String?> pairRole,
  Value<double?> lat,
  Value<double?> lon,
  Value<String?> captureSource,
  Value<int> quarterTurns,
  Value<String?> editJson,
  Value<bool> favorite,
  Value<String> favoriteHlc,
  Value<bool> archived,
  Value<String> archivedHlc,
  Value<bool> hidden,
  Value<String> hiddenHlc,
  Value<int?> trashedMs,
  Value<String> trashHlc,
  Value<String?> deletedHlc,
  Value<int> rowid,
});

class $$FilesTableFilterComposer extends Composer<_$LibraryDb, $FilesTable> {
  $$FilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdHlc => $composableBuilder(
    column: $table.createdHlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get metaSealed => $composableBuilder(
    column: $table.metaSealed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get metaJson => $composableBuilder(
    column: $table.metaJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get metaHlc => $composableBuilder(
    column: $table.metaHlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get primaryCollectionId => $composableBuilder(
    column: $table.primaryCollectionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get originalBytes => $composableBuilder(
    column: $table.originalBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get thumbSBytes => $composableBuilder(
    column: $table.thumbSBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get thumbLBytes => $composableBuilder(
    column: $table.thumbLBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fileEncVersion => $composableBuilder(
    column: $table.fileEncVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get blobEncVersion => $composableBuilder(
    column: $table.blobEncVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get captureMs => $composableBuilder(
    column: $table.captureMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tzOffsetMin => $composableBuilder(
    column: $table.tzOffsetMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mime => $composableBuilder(
    column: $table.mime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pairId => $composableBuilder(
    column: $table.pairId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pairRole => $composableBuilder(
    column: $table.pairRole,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lat => $composableBuilder(
    column: $table.lat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lon => $composableBuilder(
    column: $table.lon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get captureSource => $composableBuilder(
    column: $table.captureSource,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get quarterTurns => $composableBuilder(
    column: $table.quarterTurns,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get editJson => $composableBuilder(
    column: $table.editJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get favorite => $composableBuilder(
    column: $table.favorite,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get favoriteHlc => $composableBuilder(
    column: $table.favoriteHlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get archivedHlc => $composableBuilder(
    column: $table.archivedHlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hidden => $composableBuilder(
    column: $table.hidden,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hiddenHlc => $composableBuilder(
    column: $table.hiddenHlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get trashedMs => $composableBuilder(
    column: $table.trashedMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get trashHlc => $composableBuilder(
    column: $table.trashHlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deletedHlc => $composableBuilder(
    column: $table.deletedHlc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FilesTableOrderingComposer extends Composer<_$LibraryDb, $FilesTable> {
  $$FilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdHlc => $composableBuilder(
    column: $table.createdHlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get metaSealed => $composableBuilder(
    column: $table.metaSealed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get metaJson => $composableBuilder(
    column: $table.metaJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get metaHlc => $composableBuilder(
    column: $table.metaHlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get primaryCollectionId => $composableBuilder(
    column: $table.primaryCollectionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get originalBytes => $composableBuilder(
    column: $table.originalBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get thumbSBytes => $composableBuilder(
    column: $table.thumbSBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get thumbLBytes => $composableBuilder(
    column: $table.thumbLBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fileEncVersion => $composableBuilder(
    column: $table.fileEncVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get blobEncVersion => $composableBuilder(
    column: $table.blobEncVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get captureMs => $composableBuilder(
    column: $table.captureMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tzOffsetMin => $composableBuilder(
    column: $table.tzOffsetMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mime => $composableBuilder(
    column: $table.mime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pairId => $composableBuilder(
    column: $table.pairId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pairRole => $composableBuilder(
    column: $table.pairRole,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lat => $composableBuilder(
    column: $table.lat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lon => $composableBuilder(
    column: $table.lon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get captureSource => $composableBuilder(
    column: $table.captureSource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get quarterTurns => $composableBuilder(
    column: $table.quarterTurns,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get editJson => $composableBuilder(
    column: $table.editJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get favorite => $composableBuilder(
    column: $table.favorite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get favoriteHlc => $composableBuilder(
    column: $table.favoriteHlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get archivedHlc => $composableBuilder(
    column: $table.archivedHlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hidden => $composableBuilder(
    column: $table.hidden,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hiddenHlc => $composableBuilder(
    column: $table.hiddenHlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get trashedMs => $composableBuilder(
    column: $table.trashedMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get trashHlc => $composableBuilder(
    column: $table.trashHlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deletedHlc => $composableBuilder(
    column: $table.deletedHlc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FilesTableAnnotationComposer
    extends Composer<_$LibraryDb, $FilesTable> {
  $$FilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get createdHlc => $composableBuilder(
    column: $table.createdHlc,
    builder: (column) => column,
  );

  GeneratedColumn<String> get metaSealed => $composableBuilder(
    column: $table.metaSealed,
    builder: (column) => column,
  );

  GeneratedColumn<String> get metaJson =>
      $composableBuilder(column: $table.metaJson, builder: (column) => column);

  GeneratedColumn<String> get metaHlc =>
      $composableBuilder(column: $table.metaHlc, builder: (column) => column);

  GeneratedColumn<String> get primaryCollectionId => $composableBuilder(
    column: $table.primaryCollectionId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get originalBytes => $composableBuilder(
    column: $table.originalBytes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get thumbSBytes => $composableBuilder(
    column: $table.thumbSBytes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get thumbLBytes => $composableBuilder(
    column: $table.thumbLBytes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get fileEncVersion => $composableBuilder(
    column: $table.fileEncVersion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get blobEncVersion => $composableBuilder(
    column: $table.blobEncVersion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get captureMs =>
      $composableBuilder(column: $table.captureMs, builder: (column) => column);

  GeneratedColumn<int> get tzOffsetMin => $composableBuilder(
    column: $table.tzOffsetMin,
    builder: (column) => column,
  );

  GeneratedColumn<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
    builder: (column) => column,
  );

  GeneratedColumn<String> get mime =>
      $composableBuilder(column: $table.mime, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get width =>
      $composableBuilder(column: $table.width, builder: (column) => column);

  GeneratedColumn<int> get height =>
      $composableBuilder(column: $table.height, builder: (column) => column);

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<String> get fileName =>
      $composableBuilder(column: $table.fileName, builder: (column) => column);

  GeneratedColumn<String> get pairId =>
      $composableBuilder(column: $table.pairId, builder: (column) => column);

  GeneratedColumn<String> get pairRole =>
      $composableBuilder(column: $table.pairRole, builder: (column) => column);

  GeneratedColumn<double> get lat =>
      $composableBuilder(column: $table.lat, builder: (column) => column);

  GeneratedColumn<double> get lon =>
      $composableBuilder(column: $table.lon, builder: (column) => column);

  GeneratedColumn<String> get captureSource => $composableBuilder(
    column: $table.captureSource,
    builder: (column) => column,
  );

  GeneratedColumn<int> get quarterTurns => $composableBuilder(
    column: $table.quarterTurns,
    builder: (column) => column,
  );

  GeneratedColumn<String> get editJson =>
      $composableBuilder(column: $table.editJson, builder: (column) => column);

  GeneratedColumn<bool> get favorite =>
      $composableBuilder(column: $table.favorite, builder: (column) => column);

  GeneratedColumn<String> get favoriteHlc => $composableBuilder(
    column: $table.favoriteHlc,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get archived =>
      $composableBuilder(column: $table.archived, builder: (column) => column);

  GeneratedColumn<String> get archivedHlc => $composableBuilder(
    column: $table.archivedHlc,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hidden =>
      $composableBuilder(column: $table.hidden, builder: (column) => column);

  GeneratedColumn<String> get hiddenHlc =>
      $composableBuilder(column: $table.hiddenHlc, builder: (column) => column);

  GeneratedColumn<int> get trashedMs =>
      $composableBuilder(column: $table.trashedMs, builder: (column) => column);

  GeneratedColumn<String> get trashHlc =>
      $composableBuilder(column: $table.trashHlc, builder: (column) => column);

  GeneratedColumn<String> get deletedHlc => $composableBuilder(
    column: $table.deletedHlc,
    builder: (column) => column,
  );
}

class $$FilesTableTableManager
    extends
        RootTableManager<
          _$LibraryDb,
          $FilesTable,
          FileRow,
          $$FilesTableFilterComposer,
          $$FilesTableOrderingComposer,
          $$FilesTableAnnotationComposer,
          $$FilesTableCreateCompanionBuilder,
          $$FilesTableUpdateCompanionBuilder,
          (FileRow, BaseReferences<_$LibraryDb, $FilesTable, FileRow>),
          FileRow,
          PrefetchHooks Function()
        > {
  $$FilesTableTableManager(_$LibraryDb db, $FilesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> createdHlc = const Value.absent(),
                Value<String> metaSealed = const Value.absent(),
                Value<String?> metaJson = const Value.absent(),
                Value<String> metaHlc = const Value.absent(),
                Value<String?> primaryCollectionId = const Value.absent(),
                Value<int> originalBytes = const Value.absent(),
                Value<int> thumbSBytes = const Value.absent(),
                Value<int> thumbLBytes = const Value.absent(),
                Value<int> fileEncVersion = const Value.absent(),
                Value<int> blobEncVersion = const Value.absent(),
                Value<int?> captureMs = const Value.absent(),
                Value<int?> tzOffsetMin = const Value.absent(),
                Value<String?> contentHash = const Value.absent(),
                Value<String?> mime = const Value.absent(),
                Value<String?> kind = const Value.absent(),
                Value<int?> width = const Value.absent(),
                Value<int?> height = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                Value<int?> sizeBytes = const Value.absent(),
                Value<String?> fileName = const Value.absent(),
                Value<String?> pairId = const Value.absent(),
                Value<String?> pairRole = const Value.absent(),
                Value<double?> lat = const Value.absent(),
                Value<double?> lon = const Value.absent(),
                Value<String?> captureSource = const Value.absent(),
                Value<int> quarterTurns = const Value.absent(),
                Value<String?> editJson = const Value.absent(),
                Value<bool> favorite = const Value.absent(),
                Value<String> favoriteHlc = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                Value<String> archivedHlc = const Value.absent(),
                Value<bool> hidden = const Value.absent(),
                Value<String> hiddenHlc = const Value.absent(),
                Value<int?> trashedMs = const Value.absent(),
                Value<String> trashHlc = const Value.absent(),
                Value<String?> deletedHlc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FilesCompanion(
                id: id,
                createdHlc: createdHlc,
                metaSealed: metaSealed,
                metaJson: metaJson,
                metaHlc: metaHlc,
                primaryCollectionId: primaryCollectionId,
                originalBytes: originalBytes,
                thumbSBytes: thumbSBytes,
                thumbLBytes: thumbLBytes,
                fileEncVersion: fileEncVersion,
                blobEncVersion: blobEncVersion,
                captureMs: captureMs,
                tzOffsetMin: tzOffsetMin,
                contentHash: contentHash,
                mime: mime,
                kind: kind,
                width: width,
                height: height,
                durationMs: durationMs,
                sizeBytes: sizeBytes,
                fileName: fileName,
                pairId: pairId,
                pairRole: pairRole,
                lat: lat,
                lon: lon,
                captureSource: captureSource,
                quarterTurns: quarterTurns,
                editJson: editJson,
                favorite: favorite,
                favoriteHlc: favoriteHlc,
                archived: archived,
                archivedHlc: archivedHlc,
                hidden: hidden,
                hiddenHlc: hiddenHlc,
                trashedMs: trashedMs,
                trashHlc: trashHlc,
                deletedHlc: deletedHlc,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> createdHlc = const Value.absent(),
                Value<String> metaSealed = const Value.absent(),
                Value<String?> metaJson = const Value.absent(),
                Value<String> metaHlc = const Value.absent(),
                Value<String?> primaryCollectionId = const Value.absent(),
                Value<int> originalBytes = const Value.absent(),
                Value<int> thumbSBytes = const Value.absent(),
                Value<int> thumbLBytes = const Value.absent(),
                Value<int> fileEncVersion = const Value.absent(),
                Value<int> blobEncVersion = const Value.absent(),
                Value<int?> captureMs = const Value.absent(),
                Value<int?> tzOffsetMin = const Value.absent(),
                Value<String?> contentHash = const Value.absent(),
                Value<String?> mime = const Value.absent(),
                Value<String?> kind = const Value.absent(),
                Value<int?> width = const Value.absent(),
                Value<int?> height = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                Value<int?> sizeBytes = const Value.absent(),
                Value<String?> fileName = const Value.absent(),
                Value<String?> pairId = const Value.absent(),
                Value<String?> pairRole = const Value.absent(),
                Value<double?> lat = const Value.absent(),
                Value<double?> lon = const Value.absent(),
                Value<String?> captureSource = const Value.absent(),
                Value<int> quarterTurns = const Value.absent(),
                Value<String?> editJson = const Value.absent(),
                Value<bool> favorite = const Value.absent(),
                Value<String> favoriteHlc = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                Value<String> archivedHlc = const Value.absent(),
                Value<bool> hidden = const Value.absent(),
                Value<String> hiddenHlc = const Value.absent(),
                Value<int?> trashedMs = const Value.absent(),
                Value<String> trashHlc = const Value.absent(),
                Value<String?> deletedHlc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FilesCompanion.insert(
                id: id,
                createdHlc: createdHlc,
                metaSealed: metaSealed,
                metaJson: metaJson,
                metaHlc: metaHlc,
                primaryCollectionId: primaryCollectionId,
                originalBytes: originalBytes,
                thumbSBytes: thumbSBytes,
                thumbLBytes: thumbLBytes,
                fileEncVersion: fileEncVersion,
                blobEncVersion: blobEncVersion,
                captureMs: captureMs,
                tzOffsetMin: tzOffsetMin,
                contentHash: contentHash,
                mime: mime,
                kind: kind,
                width: width,
                height: height,
                durationMs: durationMs,
                sizeBytes: sizeBytes,
                fileName: fileName,
                pairId: pairId,
                pairRole: pairRole,
                lat: lat,
                lon: lon,
                captureSource: captureSource,
                quarterTurns: quarterTurns,
                editJson: editJson,
                favorite: favorite,
                favoriteHlc: favoriteHlc,
                archived: archived,
                archivedHlc: archivedHlc,
                hidden: hidden,
                hiddenHlc: hiddenHlc,
                trashedMs: trashedMs,
                trashHlc: trashHlc,
                deletedHlc: deletedHlc,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FilesTable, FileRow>(table),
                  BaseReferences<_$LibraryDb, $FilesTable, FileRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FilesTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDb,
      $FilesTable,
      FileRow,
      $$FilesTableFilterComposer,
      $$FilesTableOrderingComposer,
      $$FilesTableAnnotationComposer,
      $$FilesTableCreateCompanionBuilder,
      $$FilesTableUpdateCompanionBuilder,
      (FileRow, BaseReferences<_$LibraryDb, $FilesTable, FileRow>),
      FileRow,
      PrefetchHooks Function()
    >;
typedef $$CollectionsTableCreateCompanionBuilder =
    CollectionsCompanion Function({
      required String id,
      Value<String> kind,
      Value<String> keyWrappedJson,
      Value<String> nameSealed,
      Value<String?> name,
      Value<String> nameHlc,
      Value<String?> sourceDeviceId,
      Value<String> createdHlc,
      Value<String?> deletedHlc,
      Value<String?> parentId,
      Value<String> parentHlc,
      Value<String?> coverFileId,
      Value<String> coverHlc,
      Value<int> rowid,
    });
typedef $$CollectionsTableUpdateCompanionBuilder =
    CollectionsCompanion Function({
      Value<String> id,
      Value<String> kind,
      Value<String> keyWrappedJson,
      Value<String> nameSealed,
      Value<String?> name,
      Value<String> nameHlc,
      Value<String?> sourceDeviceId,
      Value<String> createdHlc,
      Value<String?> deletedHlc,
      Value<String?> parentId,
      Value<String> parentHlc,
      Value<String?> coverFileId,
      Value<String> coverHlc,
      Value<int> rowid,
    });

class $$CollectionsTableFilterComposer
    extends Composer<_$LibraryDb, $CollectionsTable> {
  $$CollectionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get keyWrappedJson => $composableBuilder(
    column: $table.keyWrappedJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nameSealed => $composableBuilder(
    column: $table.nameSealed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nameHlc => $composableBuilder(
    column: $table.nameHlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceDeviceId => $composableBuilder(
    column: $table.sourceDeviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdHlc => $composableBuilder(
    column: $table.createdHlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deletedHlc => $composableBuilder(
    column: $table.deletedHlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parentHlc => $composableBuilder(
    column: $table.parentHlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverFileId => $composableBuilder(
    column: $table.coverFileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverHlc => $composableBuilder(
    column: $table.coverHlc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CollectionsTableOrderingComposer
    extends Composer<_$LibraryDb, $CollectionsTable> {
  $$CollectionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get keyWrappedJson => $composableBuilder(
    column: $table.keyWrappedJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nameSealed => $composableBuilder(
    column: $table.nameSealed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nameHlc => $composableBuilder(
    column: $table.nameHlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceDeviceId => $composableBuilder(
    column: $table.sourceDeviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdHlc => $composableBuilder(
    column: $table.createdHlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deletedHlc => $composableBuilder(
    column: $table.deletedHlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parentHlc => $composableBuilder(
    column: $table.parentHlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverFileId => $composableBuilder(
    column: $table.coverFileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverHlc => $composableBuilder(
    column: $table.coverHlc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CollectionsTableAnnotationComposer
    extends Composer<_$LibraryDb, $CollectionsTable> {
  $$CollectionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get keyWrappedJson => $composableBuilder(
    column: $table.keyWrappedJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get nameSealed => $composableBuilder(
    column: $table.nameSealed,
    builder: (column) => column,
  );

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get nameHlc =>
      $composableBuilder(column: $table.nameHlc, builder: (column) => column);

  GeneratedColumn<String> get sourceDeviceId => $composableBuilder(
    column: $table.sourceDeviceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdHlc => $composableBuilder(
    column: $table.createdHlc,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deletedHlc => $composableBuilder(
    column: $table.deletedHlc,
    builder: (column) => column,
  );

  GeneratedColumn<String> get parentId =>
      $composableBuilder(column: $table.parentId, builder: (column) => column);

  GeneratedColumn<String> get parentHlc =>
      $composableBuilder(column: $table.parentHlc, builder: (column) => column);

  GeneratedColumn<String> get coverFileId => $composableBuilder(
    column: $table.coverFileId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get coverHlc =>
      $composableBuilder(column: $table.coverHlc, builder: (column) => column);
}

class $$CollectionsTableTableManager
    extends
        RootTableManager<
          _$LibraryDb,
          $CollectionsTable,
          CollectionRow,
          $$CollectionsTableFilterComposer,
          $$CollectionsTableOrderingComposer,
          $$CollectionsTableAnnotationComposer,
          $$CollectionsTableCreateCompanionBuilder,
          $$CollectionsTableUpdateCompanionBuilder,
          (
            CollectionRow,
            BaseReferences<_$LibraryDb, $CollectionsTable, CollectionRow>,
          ),
          CollectionRow,
          PrefetchHooks Function()
        > {
  $$CollectionsTableTableManager(_$LibraryDb db, $CollectionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CollectionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CollectionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CollectionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> keyWrappedJson = const Value.absent(),
                Value<String> nameSealed = const Value.absent(),
                Value<String?> name = const Value.absent(),
                Value<String> nameHlc = const Value.absent(),
                Value<String?> sourceDeviceId = const Value.absent(),
                Value<String> createdHlc = const Value.absent(),
                Value<String?> deletedHlc = const Value.absent(),
                Value<String?> parentId = const Value.absent(),
                Value<String> parentHlc = const Value.absent(),
                Value<String?> coverFileId = const Value.absent(),
                Value<String> coverHlc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CollectionsCompanion(
                id: id,
                kind: kind,
                keyWrappedJson: keyWrappedJson,
                nameSealed: nameSealed,
                name: name,
                nameHlc: nameHlc,
                sourceDeviceId: sourceDeviceId,
                createdHlc: createdHlc,
                deletedHlc: deletedHlc,
                parentId: parentId,
                parentHlc: parentHlc,
                coverFileId: coverFileId,
                coverHlc: coverHlc,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> kind = const Value.absent(),
                Value<String> keyWrappedJson = const Value.absent(),
                Value<String> nameSealed = const Value.absent(),
                Value<String?> name = const Value.absent(),
                Value<String> nameHlc = const Value.absent(),
                Value<String?> sourceDeviceId = const Value.absent(),
                Value<String> createdHlc = const Value.absent(),
                Value<String?> deletedHlc = const Value.absent(),
                Value<String?> parentId = const Value.absent(),
                Value<String> parentHlc = const Value.absent(),
                Value<String?> coverFileId = const Value.absent(),
                Value<String> coverHlc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CollectionsCompanion.insert(
                id: id,
                kind: kind,
                keyWrappedJson: keyWrappedJson,
                nameSealed: nameSealed,
                name: name,
                nameHlc: nameHlc,
                sourceDeviceId: sourceDeviceId,
                createdHlc: createdHlc,
                deletedHlc: deletedHlc,
                parentId: parentId,
                parentHlc: parentHlc,
                coverFileId: coverFileId,
                coverHlc: coverHlc,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CollectionsTable, CollectionRow>(table),
                  BaseReferences<_$LibraryDb, $CollectionsTable, CollectionRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CollectionsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDb,
      $CollectionsTable,
      CollectionRow,
      $$CollectionsTableFilterComposer,
      $$CollectionsTableOrderingComposer,
      $$CollectionsTableAnnotationComposer,
      $$CollectionsTableCreateCompanionBuilder,
      $$CollectionsTableUpdateCompanionBuilder,
      (
        CollectionRow,
        BaseReferences<_$LibraryDb, $CollectionsTable, CollectionRow>,
      ),
      CollectionRow,
      PrefetchHooks Function()
    >;
typedef $$FileCollectionsTableCreateCompanionBuilder =
    FileCollectionsCompanion Function({
      required String fileId,
      required String collectionId,
      Value<String?> fileKeyWrappedJson,
      Value<String> hlc,
      Value<bool> removed,
      Value<int> rowid,
    });
typedef $$FileCollectionsTableUpdateCompanionBuilder =
    FileCollectionsCompanion Function({
      Value<String> fileId,
      Value<String> collectionId,
      Value<String?> fileKeyWrappedJson,
      Value<String> hlc,
      Value<bool> removed,
      Value<int> rowid,
    });

class $$FileCollectionsTableFilterComposer
    extends Composer<_$LibraryDb, $FileCollectionsTable> {
  $$FileCollectionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get collectionId => $composableBuilder(
    column: $table.collectionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileKeyWrappedJson => $composableBuilder(
    column: $table.fileKeyWrappedJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get removed => $composableBuilder(
    column: $table.removed,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FileCollectionsTableOrderingComposer
    extends Composer<_$LibraryDb, $FileCollectionsTable> {
  $$FileCollectionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get collectionId => $composableBuilder(
    column: $table.collectionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileKeyWrappedJson => $composableBuilder(
    column: $table.fileKeyWrappedJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get removed => $composableBuilder(
    column: $table.removed,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FileCollectionsTableAnnotationComposer
    extends Composer<_$LibraryDb, $FileCollectionsTable> {
  $$FileCollectionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get fileId =>
      $composableBuilder(column: $table.fileId, builder: (column) => column);

  GeneratedColumn<String> get collectionId => $composableBuilder(
    column: $table.collectionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get fileKeyWrappedJson => $composableBuilder(
    column: $table.fileKeyWrappedJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);

  GeneratedColumn<bool> get removed =>
      $composableBuilder(column: $table.removed, builder: (column) => column);
}

class $$FileCollectionsTableTableManager
    extends
        RootTableManager<
          _$LibraryDb,
          $FileCollectionsTable,
          FileCollectionRow,
          $$FileCollectionsTableFilterComposer,
          $$FileCollectionsTableOrderingComposer,
          $$FileCollectionsTableAnnotationComposer,
          $$FileCollectionsTableCreateCompanionBuilder,
          $$FileCollectionsTableUpdateCompanionBuilder,
          (
            FileCollectionRow,
            BaseReferences<
              _$LibraryDb,
              $FileCollectionsTable,
              FileCollectionRow
            >,
          ),
          FileCollectionRow,
          PrefetchHooks Function()
        > {
  $$FileCollectionsTableTableManager(
    _$LibraryDb db,
    $FileCollectionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FileCollectionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FileCollectionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FileCollectionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> fileId = const Value.absent(),
                Value<String> collectionId = const Value.absent(),
                Value<String?> fileKeyWrappedJson = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<bool> removed = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FileCollectionsCompanion(
                fileId: fileId,
                collectionId: collectionId,
                fileKeyWrappedJson: fileKeyWrappedJson,
                hlc: hlc,
                removed: removed,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String fileId,
                required String collectionId,
                Value<String?> fileKeyWrappedJson = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<bool> removed = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FileCollectionsCompanion.insert(
                fileId: fileId,
                collectionId: collectionId,
                fileKeyWrappedJson: fileKeyWrappedJson,
                hlc: hlc,
                removed: removed,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FileCollectionsTable, FileCollectionRow>(table),
                  BaseReferences<
                    _$LibraryDb,
                    $FileCollectionsTable,
                    FileCollectionRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FileCollectionsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDb,
      $FileCollectionsTable,
      FileCollectionRow,
      $$FileCollectionsTableFilterComposer,
      $$FileCollectionsTableOrderingComposer,
      $$FileCollectionsTableAnnotationComposer,
      $$FileCollectionsTableCreateCompanionBuilder,
      $$FileCollectionsTableUpdateCompanionBuilder,
      (
        FileCollectionRow,
        BaseReferences<_$LibraryDb, $FileCollectionsTable, FileCollectionRow>,
      ),
      FileCollectionRow,
      PrefetchHooks Function()
    >;
typedef $$DevicesTableCreateCompanionBuilder = DevicesCompanion Function({
  required String id,
  Value<String> name,
  Value<String> platform,
  Value<int> createdMs,
  Value<int> lastSeenMs,
  Value<bool> isSelf,
  Value<String?> signKey,
  Value<int?> signedFromSeq,
  Value<String?> signedSince,
  Value<int> firstSeenMs,
  Value<int> refusedBatches,
  Value<int> refusedRecords,
  Value<int> rowid,
});
typedef $$DevicesTableUpdateCompanionBuilder = DevicesCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String> platform,
  Value<int> createdMs,
  Value<int> lastSeenMs,
  Value<bool> isSelf,
  Value<String?> signKey,
  Value<int?> signedFromSeq,
  Value<String?> signedSince,
  Value<int> firstSeenMs,
  Value<int> refusedBatches,
  Value<int> refusedRecords,
  Value<int> rowid,
});

class $$DevicesTableFilterComposer
    extends Composer<_$LibraryDb, $DevicesTable> {
  $$DevicesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get platform => $composableBuilder(
    column: $table.platform,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdMs => $composableBuilder(
    column: $table.createdMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastSeenMs => $composableBuilder(
    column: $table.lastSeenMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isSelf => $composableBuilder(
    column: $table.isSelf,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get signKey => $composableBuilder(
    column: $table.signKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get signedFromSeq => $composableBuilder(
    column: $table.signedFromSeq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get signedSince => $composableBuilder(
    column: $table.signedSince,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get firstSeenMs => $composableBuilder(
    column: $table.firstSeenMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get refusedBatches => $composableBuilder(
    column: $table.refusedBatches,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get refusedRecords => $composableBuilder(
    column: $table.refusedRecords,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DevicesTableOrderingComposer
    extends Composer<_$LibraryDb, $DevicesTable> {
  $$DevicesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get platform => $composableBuilder(
    column: $table.platform,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdMs => $composableBuilder(
    column: $table.createdMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastSeenMs => $composableBuilder(
    column: $table.lastSeenMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isSelf => $composableBuilder(
    column: $table.isSelf,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get signKey => $composableBuilder(
    column: $table.signKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get signedFromSeq => $composableBuilder(
    column: $table.signedFromSeq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get signedSince => $composableBuilder(
    column: $table.signedSince,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get firstSeenMs => $composableBuilder(
    column: $table.firstSeenMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get refusedBatches => $composableBuilder(
    column: $table.refusedBatches,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get refusedRecords => $composableBuilder(
    column: $table.refusedRecords,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DevicesTableAnnotationComposer
    extends Composer<_$LibraryDb, $DevicesTable> {
  $$DevicesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get platform =>
      $composableBuilder(column: $table.platform, builder: (column) => column);

  GeneratedColumn<int> get createdMs =>
      $composableBuilder(column: $table.createdMs, builder: (column) => column);

  GeneratedColumn<int> get lastSeenMs => $composableBuilder(
    column: $table.lastSeenMs,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isSelf =>
      $composableBuilder(column: $table.isSelf, builder: (column) => column);

  GeneratedColumn<String> get signKey =>
      $composableBuilder(column: $table.signKey, builder: (column) => column);

  GeneratedColumn<int> get signedFromSeq => $composableBuilder(
    column: $table.signedFromSeq,
    builder: (column) => column,
  );

  GeneratedColumn<String> get signedSince => $composableBuilder(
    column: $table.signedSince,
    builder: (column) => column,
  );

  GeneratedColumn<int> get firstSeenMs => $composableBuilder(
    column: $table.firstSeenMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get refusedBatches => $composableBuilder(
    column: $table.refusedBatches,
    builder: (column) => column,
  );

  GeneratedColumn<int> get refusedRecords => $composableBuilder(
    column: $table.refusedRecords,
    builder: (column) => column,
  );
}

class $$DevicesTableTableManager
    extends
        RootTableManager<
          _$LibraryDb,
          $DevicesTable,
          DeviceRow,
          $$DevicesTableFilterComposer,
          $$DevicesTableOrderingComposer,
          $$DevicesTableAnnotationComposer,
          $$DevicesTableCreateCompanionBuilder,
          $$DevicesTableUpdateCompanionBuilder,
          (DeviceRow, BaseReferences<_$LibraryDb, $DevicesTable, DeviceRow>),
          DeviceRow,
          PrefetchHooks Function()
        > {
  $$DevicesTableTableManager(_$LibraryDb db, $DevicesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DevicesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DevicesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DevicesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> platform = const Value.absent(),
                Value<int> createdMs = const Value.absent(),
                Value<int> lastSeenMs = const Value.absent(),
                Value<bool> isSelf = const Value.absent(),
                Value<String?> signKey = const Value.absent(),
                Value<int?> signedFromSeq = const Value.absent(),
                Value<String?> signedSince = const Value.absent(),
                Value<int> firstSeenMs = const Value.absent(),
                Value<int> refusedBatches = const Value.absent(),
                Value<int> refusedRecords = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DevicesCompanion(
                id: id,
                name: name,
                platform: platform,
                createdMs: createdMs,
                lastSeenMs: lastSeenMs,
                isSelf: isSelf,
                signKey: signKey,
                signedFromSeq: signedFromSeq,
                signedSince: signedSince,
                firstSeenMs: firstSeenMs,
                refusedBatches: refusedBatches,
                refusedRecords: refusedRecords,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> name = const Value.absent(),
                Value<String> platform = const Value.absent(),
                Value<int> createdMs = const Value.absent(),
                Value<int> lastSeenMs = const Value.absent(),
                Value<bool> isSelf = const Value.absent(),
                Value<String?> signKey = const Value.absent(),
                Value<int?> signedFromSeq = const Value.absent(),
                Value<String?> signedSince = const Value.absent(),
                Value<int> firstSeenMs = const Value.absent(),
                Value<int> refusedBatches = const Value.absent(),
                Value<int> refusedRecords = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DevicesCompanion.insert(
                id: id,
                name: name,
                platform: platform,
                createdMs: createdMs,
                lastSeenMs: lastSeenMs,
                isSelf: isSelf,
                signKey: signKey,
                signedFromSeq: signedFromSeq,
                signedSince: signedSince,
                firstSeenMs: firstSeenMs,
                refusedBatches: refusedBatches,
                refusedRecords: refusedRecords,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DevicesTable, DeviceRow>(table),
                  BaseReferences<_$LibraryDb, $DevicesTable, DeviceRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DevicesTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDb,
      $DevicesTable,
      DeviceRow,
      $$DevicesTableFilterComposer,
      $$DevicesTableOrderingComposer,
      $$DevicesTableAnnotationComposer,
      $$DevicesTableCreateCompanionBuilder,
      $$DevicesTableUpdateCompanionBuilder,
      (DeviceRow, BaseReferences<_$LibraryDb, $DevicesTable, DeviceRow>),
      DeviceRow,
      PrefetchHooks Function()
    >;
typedef $$SyncCursorsTableCreateCompanionBuilder =
    SyncCursorsCompanion Function({
      required String deviceId,
      required String lastKey,
      Value<int> rowid,
    });
typedef $$SyncCursorsTableUpdateCompanionBuilder =
    SyncCursorsCompanion Function({
      Value<String> deviceId,
      Value<String> lastKey,
      Value<int> rowid,
    });

class $$SyncCursorsTableFilterComposer
    extends Composer<_$LibraryDb, $SyncCursorsTable> {
  $$SyncCursorsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastKey => $composableBuilder(
    column: $table.lastKey,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncCursorsTableOrderingComposer
    extends Composer<_$LibraryDb, $SyncCursorsTable> {
  $$SyncCursorsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastKey => $composableBuilder(
    column: $table.lastKey,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncCursorsTableAnnotationComposer
    extends Composer<_$LibraryDb, $SyncCursorsTable> {
  $$SyncCursorsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<String> get lastKey =>
      $composableBuilder(column: $table.lastKey, builder: (column) => column);
}

class $$SyncCursorsTableTableManager
    extends
        RootTableManager<
          _$LibraryDb,
          $SyncCursorsTable,
          SyncCursorRow,
          $$SyncCursorsTableFilterComposer,
          $$SyncCursorsTableOrderingComposer,
          $$SyncCursorsTableAnnotationComposer,
          $$SyncCursorsTableCreateCompanionBuilder,
          $$SyncCursorsTableUpdateCompanionBuilder,
          (
            SyncCursorRow,
            BaseReferences<_$LibraryDb, $SyncCursorsTable, SyncCursorRow>,
          ),
          SyncCursorRow,
          PrefetchHooks Function()
        > {
  $$SyncCursorsTableTableManager(_$LibraryDb db, $SyncCursorsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncCursorsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncCursorsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncCursorsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> deviceId = const Value.absent(),
                Value<String> lastKey = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncCursorsCompanion(
                deviceId: deviceId,
                lastKey: lastKey,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String deviceId,
                required String lastKey,
                Value<int> rowid = const Value.absent(),
              }) => SyncCursorsCompanion.insert(
                deviceId: deviceId,
                lastKey: lastKey,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncCursorsTable, SyncCursorRow>(table),
                  BaseReferences<_$LibraryDb, $SyncCursorsTable, SyncCursorRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncCursorsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDb,
      $SyncCursorsTable,
      SyncCursorRow,
      $$SyncCursorsTableFilterComposer,
      $$SyncCursorsTableOrderingComposer,
      $$SyncCursorsTableAnnotationComposer,
      $$SyncCursorsTableCreateCompanionBuilder,
      $$SyncCursorsTableUpdateCompanionBuilder,
      (
        SyncCursorRow,
        BaseReferences<_$LibraryDb, $SyncCursorsTable, SyncCursorRow>,
      ),
      SyncCursorRow,
      PrefetchHooks Function()
    >;
typedef $$OutboxTableCreateCompanionBuilder = OutboxCompanion Function({
  Value<int> id,
  required String opJson,
  required String hlc,
  required int createdMs,
  Value<int?> uploadedSeq,
});
typedef $$OutboxTableUpdateCompanionBuilder = OutboxCompanion Function({
  Value<int> id,
  Value<String> opJson,
  Value<String> hlc,
  Value<int> createdMs,
  Value<int?> uploadedSeq,
});

class $$OutboxTableFilterComposer extends Composer<_$LibraryDb, $OutboxTable> {
  $$OutboxTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get opJson => $composableBuilder(
    column: $table.opJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdMs => $composableBuilder(
    column: $table.createdMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get uploadedSeq => $composableBuilder(
    column: $table.uploadedSeq,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OutboxTableOrderingComposer
    extends Composer<_$LibraryDb, $OutboxTable> {
  $$OutboxTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get opJson => $composableBuilder(
    column: $table.opJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdMs => $composableBuilder(
    column: $table.createdMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get uploadedSeq => $composableBuilder(
    column: $table.uploadedSeq,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OutboxTableAnnotationComposer
    extends Composer<_$LibraryDb, $OutboxTable> {
  $$OutboxTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get opJson =>
      $composableBuilder(column: $table.opJson, builder: (column) => column);

  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);

  GeneratedColumn<int> get createdMs =>
      $composableBuilder(column: $table.createdMs, builder: (column) => column);

  GeneratedColumn<int> get uploadedSeq => $composableBuilder(
    column: $table.uploadedSeq,
    builder: (column) => column,
  );
}

class $$OutboxTableTableManager
    extends
        RootTableManager<
          _$LibraryDb,
          $OutboxTable,
          OutboxRow,
          $$OutboxTableFilterComposer,
          $$OutboxTableOrderingComposer,
          $$OutboxTableAnnotationComposer,
          $$OutboxTableCreateCompanionBuilder,
          $$OutboxTableUpdateCompanionBuilder,
          (OutboxRow, BaseReferences<_$LibraryDb, $OutboxTable, OutboxRow>),
          OutboxRow,
          PrefetchHooks Function()
        > {
  $$OutboxTableTableManager(_$LibraryDb db, $OutboxTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OutboxTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OutboxTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OutboxTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> opJson = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<int> createdMs = const Value.absent(),
                Value<int?> uploadedSeq = const Value.absent(),
              }) => OutboxCompanion(
                id: id,
                opJson: opJson,
                hlc: hlc,
                createdMs: createdMs,
                uploadedSeq: uploadedSeq,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String opJson,
                required String hlc,
                required int createdMs,
                Value<int?> uploadedSeq = const Value.absent(),
              }) => OutboxCompanion.insert(
                id: id,
                opJson: opJson,
                hlc: hlc,
                createdMs: createdMs,
                uploadedSeq: uploadedSeq,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OutboxTable, OutboxRow>(table),
                  BaseReferences<_$LibraryDb, $OutboxTable, OutboxRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OutboxTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDb,
      $OutboxTable,
      OutboxRow,
      $$OutboxTableFilterComposer,
      $$OutboxTableOrderingComposer,
      $$OutboxTableAnnotationComposer,
      $$OutboxTableCreateCompanionBuilder,
      $$OutboxTableUpdateCompanionBuilder,
      (OutboxRow, BaseReferences<_$LibraryDb, $OutboxTable, OutboxRow>),
      OutboxRow,
      PrefetchHooks Function()
    >;
typedef $$KvTableCreateCompanionBuilder = KvCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$KvTableUpdateCompanionBuilder = KvCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$KvTableFilterComposer extends Composer<_$LibraryDb, $KvTable> {
  $$KvTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$KvTableOrderingComposer extends Composer<_$LibraryDb, $KvTable> {
  $$KvTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$KvTableAnnotationComposer extends Composer<_$LibraryDb, $KvTable> {
  $$KvTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$KvTableTableManager
    extends
        RootTableManager<
          _$LibraryDb,
          $KvTable,
          KvRow,
          $$KvTableFilterComposer,
          $$KvTableOrderingComposer,
          $$KvTableAnnotationComposer,
          $$KvTableCreateCompanionBuilder,
          $$KvTableUpdateCompanionBuilder,
          (KvRow, BaseReferences<_$LibraryDb, $KvTable, KvRow>),
          KvRow,
          PrefetchHooks Function()
        > {
  $$KvTableTableManager(_$LibraryDb db, $KvTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$KvTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$KvTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$KvTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => KvCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) => KvCompanion.insert(key: key, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$KvTable, KvRow>(table),
                  BaseReferences<_$LibraryDb, $KvTable, KvRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$KvTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDb,
      $KvTable,
      KvRow,
      $$KvTableFilterComposer,
      $$KvTableOrderingComposer,
      $$KvTableAnnotationComposer,
      $$KvTableCreateCompanionBuilder,
      $$KvTableUpdateCompanionBuilder,
      (KvRow, BaseReferences<_$LibraryDb, $KvTable, KvRow>),
      KvRow,
      PrefetchHooks Function()
    >;
typedef $$UploadQueueTableCreateCompanionBuilder =
    UploadQueueCompanion Function({
      Value<int> id,
      required String sourceKind,
      required String sourceId,
      Value<String> displayName,
      Value<int> sizeBytes,
      required String collectionId,
      Value<String> status,
      Value<int> attempts,
      Value<String?> lastError,
      Value<String?> fileId,
      Value<String?> tempPath,
      Value<String?> multipartUploadId,
      Value<String?> partsJson,
      required int createdMs,
      required int updatedMs,
      Value<int?> preparedMs,
      Value<int?> captureMs,
      Value<int?> tzOffsetMin,
      Value<int?> width,
      Value<int?> height,
      Value<String?> mediaKind,
      Value<int?> durationMs,
      Value<String?> mime,
      Value<String?> captureSource,
      Value<bool> previewHidden,
      Value<int?> operationId,
    });
typedef $$UploadQueueTableUpdateCompanionBuilder =
    UploadQueueCompanion Function({
      Value<int> id,
      Value<String> sourceKind,
      Value<String> sourceId,
      Value<String> displayName,
      Value<int> sizeBytes,
      Value<String> collectionId,
      Value<String> status,
      Value<int> attempts,
      Value<String?> lastError,
      Value<String?> fileId,
      Value<String?> tempPath,
      Value<String?> multipartUploadId,
      Value<String?> partsJson,
      Value<int> createdMs,
      Value<int> updatedMs,
      Value<int?> preparedMs,
      Value<int?> captureMs,
      Value<int?> tzOffsetMin,
      Value<int?> width,
      Value<int?> height,
      Value<String?> mediaKind,
      Value<int?> durationMs,
      Value<String?> mime,
      Value<String?> captureSource,
      Value<bool> previewHidden,
      Value<int?> operationId,
    });

class $$UploadQueueTableFilterComposer
    extends Composer<_$LibraryDb, $UploadQueueTable> {
  $$UploadQueueTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceKind => $composableBuilder(
    column: $table.sourceKind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get collectionId => $composableBuilder(
    column: $table.collectionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tempPath => $composableBuilder(
    column: $table.tempPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get multipartUploadId => $composableBuilder(
    column: $table.multipartUploadId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get partsJson => $composableBuilder(
    column: $table.partsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdMs => $composableBuilder(
    column: $table.createdMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedMs => $composableBuilder(
    column: $table.updatedMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get preparedMs => $composableBuilder(
    column: $table.preparedMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get captureMs => $composableBuilder(
    column: $table.captureMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tzOffsetMin => $composableBuilder(
    column: $table.tzOffsetMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mediaKind => $composableBuilder(
    column: $table.mediaKind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mime => $composableBuilder(
    column: $table.mime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get captureSource => $composableBuilder(
    column: $table.captureSource,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get previewHidden => $composableBuilder(
    column: $table.previewHidden,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$UploadQueueTableOrderingComposer
    extends Composer<_$LibraryDb, $UploadQueueTable> {
  $$UploadQueueTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceKind => $composableBuilder(
    column: $table.sourceKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get collectionId => $composableBuilder(
    column: $table.collectionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tempPath => $composableBuilder(
    column: $table.tempPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get multipartUploadId => $composableBuilder(
    column: $table.multipartUploadId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get partsJson => $composableBuilder(
    column: $table.partsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdMs => $composableBuilder(
    column: $table.createdMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedMs => $composableBuilder(
    column: $table.updatedMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get preparedMs => $composableBuilder(
    column: $table.preparedMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get captureMs => $composableBuilder(
    column: $table.captureMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tzOffsetMin => $composableBuilder(
    column: $table.tzOffsetMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mediaKind => $composableBuilder(
    column: $table.mediaKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mime => $composableBuilder(
    column: $table.mime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get captureSource => $composableBuilder(
    column: $table.captureSource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get previewHidden => $composableBuilder(
    column: $table.previewHidden,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UploadQueueTableAnnotationComposer
    extends Composer<_$LibraryDb, $UploadQueueTable> {
  $$UploadQueueTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sourceKind => $composableBuilder(
    column: $table.sourceKind,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<String> get collectionId => $composableBuilder(
    column: $table.collectionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  GeneratedColumn<String> get fileId =>
      $composableBuilder(column: $table.fileId, builder: (column) => column);

  GeneratedColumn<String> get tempPath =>
      $composableBuilder(column: $table.tempPath, builder: (column) => column);

  GeneratedColumn<String> get multipartUploadId => $composableBuilder(
    column: $table.multipartUploadId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get partsJson =>
      $composableBuilder(column: $table.partsJson, builder: (column) => column);

  GeneratedColumn<int> get createdMs =>
      $composableBuilder(column: $table.createdMs, builder: (column) => column);

  GeneratedColumn<int> get updatedMs =>
      $composableBuilder(column: $table.updatedMs, builder: (column) => column);

  GeneratedColumn<int> get preparedMs => $composableBuilder(
    column: $table.preparedMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get captureMs =>
      $composableBuilder(column: $table.captureMs, builder: (column) => column);

  GeneratedColumn<int> get tzOffsetMin => $composableBuilder(
    column: $table.tzOffsetMin,
    builder: (column) => column,
  );

  GeneratedColumn<int> get width =>
      $composableBuilder(column: $table.width, builder: (column) => column);

  GeneratedColumn<int> get height =>
      $composableBuilder(column: $table.height, builder: (column) => column);

  GeneratedColumn<String> get mediaKind =>
      $composableBuilder(column: $table.mediaKind, builder: (column) => column);

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get mime =>
      $composableBuilder(column: $table.mime, builder: (column) => column);

  GeneratedColumn<String> get captureSource => $composableBuilder(
    column: $table.captureSource,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get previewHidden => $composableBuilder(
    column: $table.previewHidden,
    builder: (column) => column,
  );

  GeneratedColumn<int> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => column,
  );
}

class $$UploadQueueTableTableManager
    extends
        RootTableManager<
          _$LibraryDb,
          $UploadQueueTable,
          UploadQueueRow,
          $$UploadQueueTableFilterComposer,
          $$UploadQueueTableOrderingComposer,
          $$UploadQueueTableAnnotationComposer,
          $$UploadQueueTableCreateCompanionBuilder,
          $$UploadQueueTableUpdateCompanionBuilder,
          (
            UploadQueueRow,
            BaseReferences<_$LibraryDb, $UploadQueueTable, UploadQueueRow>,
          ),
          UploadQueueRow,
          PrefetchHooks Function()
        > {
  $$UploadQueueTableTableManager(_$LibraryDb db, $UploadQueueTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UploadQueueTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UploadQueueTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UploadQueueTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> sourceKind = const Value.absent(),
                Value<String> sourceId = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                Value<String> collectionId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<String?> fileId = const Value.absent(),
                Value<String?> tempPath = const Value.absent(),
                Value<String?> multipartUploadId = const Value.absent(),
                Value<String?> partsJson = const Value.absent(),
                Value<int> createdMs = const Value.absent(),
                Value<int> updatedMs = const Value.absent(),
                Value<int?> preparedMs = const Value.absent(),
                Value<int?> captureMs = const Value.absent(),
                Value<int?> tzOffsetMin = const Value.absent(),
                Value<int?> width = const Value.absent(),
                Value<int?> height = const Value.absent(),
                Value<String?> mediaKind = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                Value<String?> mime = const Value.absent(),
                Value<String?> captureSource = const Value.absent(),
                Value<bool> previewHidden = const Value.absent(),
                Value<int?> operationId = const Value.absent(),
              }) => UploadQueueCompanion(
                id: id,
                sourceKind: sourceKind,
                sourceId: sourceId,
                displayName: displayName,
                sizeBytes: sizeBytes,
                collectionId: collectionId,
                status: status,
                attempts: attempts,
                lastError: lastError,
                fileId: fileId,
                tempPath: tempPath,
                multipartUploadId: multipartUploadId,
                partsJson: partsJson,
                createdMs: createdMs,
                updatedMs: updatedMs,
                preparedMs: preparedMs,
                captureMs: captureMs,
                tzOffsetMin: tzOffsetMin,
                width: width,
                height: height,
                mediaKind: mediaKind,
                durationMs: durationMs,
                mime: mime,
                captureSource: captureSource,
                previewHidden: previewHidden,
                operationId: operationId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String sourceKind,
                required String sourceId,
                Value<String> displayName = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                required String collectionId,
                Value<String> status = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<String?> fileId = const Value.absent(),
                Value<String?> tempPath = const Value.absent(),
                Value<String?> multipartUploadId = const Value.absent(),
                Value<String?> partsJson = const Value.absent(),
                required int createdMs,
                required int updatedMs,
                Value<int?> preparedMs = const Value.absent(),
                Value<int?> captureMs = const Value.absent(),
                Value<int?> tzOffsetMin = const Value.absent(),
                Value<int?> width = const Value.absent(),
                Value<int?> height = const Value.absent(),
                Value<String?> mediaKind = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                Value<String?> mime = const Value.absent(),
                Value<String?> captureSource = const Value.absent(),
                Value<bool> previewHidden = const Value.absent(),
                Value<int?> operationId = const Value.absent(),
              }) => UploadQueueCompanion.insert(
                id: id,
                sourceKind: sourceKind,
                sourceId: sourceId,
                displayName: displayName,
                sizeBytes: sizeBytes,
                collectionId: collectionId,
                status: status,
                attempts: attempts,
                lastError: lastError,
                fileId: fileId,
                tempPath: tempPath,
                multipartUploadId: multipartUploadId,
                partsJson: partsJson,
                createdMs: createdMs,
                updatedMs: updatedMs,
                preparedMs: preparedMs,
                captureMs: captureMs,
                tzOffsetMin: tzOffsetMin,
                width: width,
                height: height,
                mediaKind: mediaKind,
                durationMs: durationMs,
                mime: mime,
                captureSource: captureSource,
                previewHidden: previewHidden,
                operationId: operationId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UploadQueueTable, UploadQueueRow>(table),
                  BaseReferences<
                    _$LibraryDb,
                    $UploadQueueTable,
                    UploadQueueRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$UploadQueueTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDb,
      $UploadQueueTable,
      UploadQueueRow,
      $$UploadQueueTableFilterComposer,
      $$UploadQueueTableOrderingComposer,
      $$UploadQueueTableAnnotationComposer,
      $$UploadQueueTableCreateCompanionBuilder,
      $$UploadQueueTableUpdateCompanionBuilder,
      (
        UploadQueueRow,
        BaseReferences<_$LibraryDb, $UploadQueueTable, UploadQueueRow>,
      ),
      UploadQueueRow,
      PrefetchHooks Function()
    >;
typedef $$SourceItemsTableCreateCompanionBuilder =
    SourceItemsCompanion Function({
      required String sourceKind,
      required String sourceId,
      Value<String?> contentHash,
      Value<String?> fileId,
      Value<int?> backedUpMs,
      Value<String?> leftOut,
      Value<int> rowid,
    });
typedef $$SourceItemsTableUpdateCompanionBuilder =
    SourceItemsCompanion Function({
      Value<String> sourceKind,
      Value<String> sourceId,
      Value<String?> contentHash,
      Value<String?> fileId,
      Value<int?> backedUpMs,
      Value<String?> leftOut,
      Value<int> rowid,
    });

class $$SourceItemsTableFilterComposer
    extends Composer<_$LibraryDb, $SourceItemsTable> {
  $$SourceItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sourceKind => $composableBuilder(
    column: $table.sourceKind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get backedUpMs => $composableBuilder(
    column: $table.backedUpMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get leftOut => $composableBuilder(
    column: $table.leftOut,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SourceItemsTableOrderingComposer
    extends Composer<_$LibraryDb, $SourceItemsTable> {
  $$SourceItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sourceKind => $composableBuilder(
    column: $table.sourceKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get backedUpMs => $composableBuilder(
    column: $table.backedUpMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get leftOut => $composableBuilder(
    column: $table.leftOut,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SourceItemsTableAnnotationComposer
    extends Composer<_$LibraryDb, $SourceItemsTable> {
  $$SourceItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sourceKind => $composableBuilder(
    column: $table.sourceKind,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
    builder: (column) => column,
  );

  GeneratedColumn<String> get fileId =>
      $composableBuilder(column: $table.fileId, builder: (column) => column);

  GeneratedColumn<int> get backedUpMs => $composableBuilder(
    column: $table.backedUpMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get leftOut =>
      $composableBuilder(column: $table.leftOut, builder: (column) => column);
}

class $$SourceItemsTableTableManager
    extends
        RootTableManager<
          _$LibraryDb,
          $SourceItemsTable,
          SourceItemRow,
          $$SourceItemsTableFilterComposer,
          $$SourceItemsTableOrderingComposer,
          $$SourceItemsTableAnnotationComposer,
          $$SourceItemsTableCreateCompanionBuilder,
          $$SourceItemsTableUpdateCompanionBuilder,
          (
            SourceItemRow,
            BaseReferences<_$LibraryDb, $SourceItemsTable, SourceItemRow>,
          ),
          SourceItemRow,
          PrefetchHooks Function()
        > {
  $$SourceItemsTableTableManager(_$LibraryDb db, $SourceItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SourceItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SourceItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SourceItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> sourceKind = const Value.absent(),
                Value<String> sourceId = const Value.absent(),
                Value<String?> contentHash = const Value.absent(),
                Value<String?> fileId = const Value.absent(),
                Value<int?> backedUpMs = const Value.absent(),
                Value<String?> leftOut = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SourceItemsCompanion(
                sourceKind: sourceKind,
                sourceId: sourceId,
                contentHash: contentHash,
                fileId: fileId,
                backedUpMs: backedUpMs,
                leftOut: leftOut,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sourceKind,
                required String sourceId,
                Value<String?> contentHash = const Value.absent(),
                Value<String?> fileId = const Value.absent(),
                Value<int?> backedUpMs = const Value.absent(),
                Value<String?> leftOut = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SourceItemsCompanion.insert(
                sourceKind: sourceKind,
                sourceId: sourceId,
                contentHash: contentHash,
                fileId: fileId,
                backedUpMs: backedUpMs,
                leftOut: leftOut,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SourceItemsTable, SourceItemRow>(table),
                  BaseReferences<_$LibraryDb, $SourceItemsTable, SourceItemRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SourceItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDb,
      $SourceItemsTable,
      SourceItemRow,
      $$SourceItemsTableFilterComposer,
      $$SourceItemsTableOrderingComposer,
      $$SourceItemsTableAnnotationComposer,
      $$SourceItemsTableCreateCompanionBuilder,
      $$SourceItemsTableUpdateCompanionBuilder,
      (
        SourceItemRow,
        BaseReferences<_$LibraryDb, $SourceItemsTable, SourceItemRow>,
      ),
      SourceItemRow,
      PrefetchHooks Function()
    >;
typedef $$ThumbCacheTableCreateCompanionBuilder = ThumbCacheCompanion Function({
  required String fileId,
  required String kind,
  Value<int> bytes,
  Value<int> lastAccessMs,
  Value<int> rowid,
});
typedef $$ThumbCacheTableUpdateCompanionBuilder = ThumbCacheCompanion Function({
  Value<String> fileId,
  Value<String> kind,
  Value<int> bytes,
  Value<int> lastAccessMs,
  Value<int> rowid,
});

class $$ThumbCacheTableFilterComposer
    extends Composer<_$LibraryDb, $ThumbCacheTable> {
  $$ThumbCacheTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bytes => $composableBuilder(
    column: $table.bytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastAccessMs => $composableBuilder(
    column: $table.lastAccessMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ThumbCacheTableOrderingComposer
    extends Composer<_$LibraryDb, $ThumbCacheTable> {
  $$ThumbCacheTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bytes => $composableBuilder(
    column: $table.bytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastAccessMs => $composableBuilder(
    column: $table.lastAccessMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ThumbCacheTableAnnotationComposer
    extends Composer<_$LibraryDb, $ThumbCacheTable> {
  $$ThumbCacheTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get fileId =>
      $composableBuilder(column: $table.fileId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get bytes =>
      $composableBuilder(column: $table.bytes, builder: (column) => column);

  GeneratedColumn<int> get lastAccessMs => $composableBuilder(
    column: $table.lastAccessMs,
    builder: (column) => column,
  );
}

class $$ThumbCacheTableTableManager
    extends
        RootTableManager<
          _$LibraryDb,
          $ThumbCacheTable,
          ThumbCacheRow,
          $$ThumbCacheTableFilterComposer,
          $$ThumbCacheTableOrderingComposer,
          $$ThumbCacheTableAnnotationComposer,
          $$ThumbCacheTableCreateCompanionBuilder,
          $$ThumbCacheTableUpdateCompanionBuilder,
          (
            ThumbCacheRow,
            BaseReferences<_$LibraryDb, $ThumbCacheTable, ThumbCacheRow>,
          ),
          ThumbCacheRow,
          PrefetchHooks Function()
        > {
  $$ThumbCacheTableTableManager(_$LibraryDb db, $ThumbCacheTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ThumbCacheTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ThumbCacheTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ThumbCacheTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> fileId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int> bytes = const Value.absent(),
                Value<int> lastAccessMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ThumbCacheCompanion(
                fileId: fileId,
                kind: kind,
                bytes: bytes,
                lastAccessMs: lastAccessMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String fileId,
                required String kind,
                Value<int> bytes = const Value.absent(),
                Value<int> lastAccessMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ThumbCacheCompanion.insert(
                fileId: fileId,
                kind: kind,
                bytes: bytes,
                lastAccessMs: lastAccessMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ThumbCacheTable, ThumbCacheRow>(table),
                  BaseReferences<_$LibraryDb, $ThumbCacheTable, ThumbCacheRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ThumbCacheTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDb,
      $ThumbCacheTable,
      ThumbCacheRow,
      $$ThumbCacheTableFilterComposer,
      $$ThumbCacheTableOrderingComposer,
      $$ThumbCacheTableAnnotationComposer,
      $$ThumbCacheTableCreateCompanionBuilder,
      $$ThumbCacheTableUpdateCompanionBuilder,
      (
        ThumbCacheRow,
        BaseReferences<_$LibraryDb, $ThumbCacheTable, ThumbCacheRow>,
      ),
      ThumbCacheRow,
      PrefetchHooks Function()
    >;
typedef $$UnknownOpsTableCreateCompanionBuilder = UnknownOpsCompanion Function({
  required String hlc,
  required String type,
  required String opJson,
  Value<int> rowid,
});
typedef $$UnknownOpsTableUpdateCompanionBuilder = UnknownOpsCompanion Function({
  Value<String> hlc,
  Value<String> type,
  Value<String> opJson,
  Value<int> rowid,
});

class $$UnknownOpsTableFilterComposer
    extends Composer<_$LibraryDb, $UnknownOpsTable> {
  $$UnknownOpsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get opJson => $composableBuilder(
    column: $table.opJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $$UnknownOpsTableOrderingComposer
    extends Composer<_$LibraryDb, $UnknownOpsTable> {
  $$UnknownOpsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get opJson => $composableBuilder(
    column: $table.opJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UnknownOpsTableAnnotationComposer
    extends Composer<_$LibraryDb, $UnknownOpsTable> {
  $$UnknownOpsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get opJson =>
      $composableBuilder(column: $table.opJson, builder: (column) => column);
}

class $$UnknownOpsTableTableManager
    extends
        RootTableManager<
          _$LibraryDb,
          $UnknownOpsTable,
          UnknownOpRow,
          $$UnknownOpsTableFilterComposer,
          $$UnknownOpsTableOrderingComposer,
          $$UnknownOpsTableAnnotationComposer,
          $$UnknownOpsTableCreateCompanionBuilder,
          $$UnknownOpsTableUpdateCompanionBuilder,
          (
            UnknownOpRow,
            BaseReferences<_$LibraryDb, $UnknownOpsTable, UnknownOpRow>,
          ),
          UnknownOpRow,
          PrefetchHooks Function()
        > {
  $$UnknownOpsTableTableManager(_$LibraryDb db, $UnknownOpsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UnknownOpsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UnknownOpsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UnknownOpsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> hlc = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> opJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UnknownOpsCompanion(
                hlc: hlc,
                type: type,
                opJson: opJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String hlc,
                required String type,
                required String opJson,
                Value<int> rowid = const Value.absent(),
              }) => UnknownOpsCompanion.insert(
                hlc: hlc,
                type: type,
                opJson: opJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UnknownOpsTable, UnknownOpRow>(table),
                  BaseReferences<_$LibraryDb, $UnknownOpsTable, UnknownOpRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$UnknownOpsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDb,
      $UnknownOpsTable,
      UnknownOpRow,
      $$UnknownOpsTableFilterComposer,
      $$UnknownOpsTableOrderingComposer,
      $$UnknownOpsTableAnnotationComposer,
      $$UnknownOpsTableCreateCompanionBuilder,
      $$UnknownOpsTableUpdateCompanionBuilder,
      (
        UnknownOpRow,
        BaseReferences<_$LibraryDb, $UnknownOpsTable, UnknownOpRow>,
      ),
      UnknownOpRow,
      PrefetchHooks Function()
    >;
typedef $$LibrarySettingRowsTableCreateCompanionBuilder =
    LibrarySettingRowsCompanion Function({
      required String key,
      required String value,
      Value<String> hlc,
      Value<int> rowid,
    });
typedef $$LibrarySettingRowsTableUpdateCompanionBuilder =
    LibrarySettingRowsCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<String> hlc,
      Value<int> rowid,
    });

class $$LibrarySettingRowsTableFilterComposer
    extends Composer<_$LibraryDb, $LibrarySettingRowsTable> {
  $$LibrarySettingRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LibrarySettingRowsTableOrderingComposer
    extends Composer<_$LibraryDb, $LibrarySettingRowsTable> {
  $$LibrarySettingRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LibrarySettingRowsTableAnnotationComposer
    extends Composer<_$LibraryDb, $LibrarySettingRowsTable> {
  $$LibrarySettingRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);
}

class $$LibrarySettingRowsTableTableManager
    extends
        RootTableManager<
          _$LibraryDb,
          $LibrarySettingRowsTable,
          LibrarySettingRow,
          $$LibrarySettingRowsTableFilterComposer,
          $$LibrarySettingRowsTableOrderingComposer,
          $$LibrarySettingRowsTableAnnotationComposer,
          $$LibrarySettingRowsTableCreateCompanionBuilder,
          $$LibrarySettingRowsTableUpdateCompanionBuilder,
          (
            LibrarySettingRow,
            BaseReferences<
              _$LibraryDb,
              $LibrarySettingRowsTable,
              LibrarySettingRow
            >,
          ),
          LibrarySettingRow,
          PrefetchHooks Function()
        > {
  $$LibrarySettingRowsTableTableManager(
    _$LibraryDb db,
    $LibrarySettingRowsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LibrarySettingRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LibrarySettingRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LibrarySettingRowsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LibrarySettingRowsCompanion(
                key: key,
                value: value,
                hlc: hlc,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<String> hlc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LibrarySettingRowsCompanion.insert(
                key: key,
                value: value,
                hlc: hlc,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LibrarySettingRowsTable, LibrarySettingRow>(
                    table,
                  ),
                  BaseReferences<
                    _$LibraryDb,
                    $LibrarySettingRowsTable,
                    LibrarySettingRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LibrarySettingRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDb,
      $LibrarySettingRowsTable,
      LibrarySettingRow,
      $$LibrarySettingRowsTableFilterComposer,
      $$LibrarySettingRowsTableOrderingComposer,
      $$LibrarySettingRowsTableAnnotationComposer,
      $$LibrarySettingRowsTableCreateCompanionBuilder,
      $$LibrarySettingRowsTableUpdateCompanionBuilder,
      (
        LibrarySettingRow,
        BaseReferences<
          _$LibraryDb,
          $LibrarySettingRowsTable,
          LibrarySettingRow
        >,
      ),
      LibrarySettingRow,
      PrefetchHooks Function()
    >;
typedef $$FacesTableCreateCompanionBuilder = FacesCompanion Function({
  required String id,
  required String fileId,
  required int version,
  required double x,
  required double y,
  required double w,
  required double h,
  required double quality,
  required Uint8List vec,
  Value<int?> clusterId,
  Value<int> rowid,
});
typedef $$FacesTableUpdateCompanionBuilder = FacesCompanion Function({
  Value<String> id,
  Value<String> fileId,
  Value<int> version,
  Value<double> x,
  Value<double> y,
  Value<double> w,
  Value<double> h,
  Value<double> quality,
  Value<Uint8List> vec,
  Value<int?> clusterId,
  Value<int> rowid,
});

class $$FacesTableFilterComposer extends Composer<_$LibraryDb, $FacesTable> {
  $$FacesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get x => $composableBuilder(
    column: $table.x,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get y => $composableBuilder(
    column: $table.y,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get w => $composableBuilder(
    column: $table.w,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get h => $composableBuilder(
    column: $table.h,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get quality => $composableBuilder(
    column: $table.quality,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get vec => $composableBuilder(
    column: $table.vec,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get clusterId => $composableBuilder(
    column: $table.clusterId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FacesTableOrderingComposer extends Composer<_$LibraryDb, $FacesTable> {
  $$FacesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get x => $composableBuilder(
    column: $table.x,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get y => $composableBuilder(
    column: $table.y,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get w => $composableBuilder(
    column: $table.w,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get h => $composableBuilder(
    column: $table.h,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get quality => $composableBuilder(
    column: $table.quality,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get vec => $composableBuilder(
    column: $table.vec,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get clusterId => $composableBuilder(
    column: $table.clusterId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FacesTableAnnotationComposer
    extends Composer<_$LibraryDb, $FacesTable> {
  $$FacesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get fileId =>
      $composableBuilder(column: $table.fileId, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<double> get x =>
      $composableBuilder(column: $table.x, builder: (column) => column);

  GeneratedColumn<double> get y =>
      $composableBuilder(column: $table.y, builder: (column) => column);

  GeneratedColumn<double> get w =>
      $composableBuilder(column: $table.w, builder: (column) => column);

  GeneratedColumn<double> get h =>
      $composableBuilder(column: $table.h, builder: (column) => column);

  GeneratedColumn<double> get quality =>
      $composableBuilder(column: $table.quality, builder: (column) => column);

  GeneratedColumn<Uint8List> get vec =>
      $composableBuilder(column: $table.vec, builder: (column) => column);

  GeneratedColumn<int> get clusterId =>
      $composableBuilder(column: $table.clusterId, builder: (column) => column);
}

class $$FacesTableTableManager
    extends
        RootTableManager<
          _$LibraryDb,
          $FacesTable,
          FaceRow,
          $$FacesTableFilterComposer,
          $$FacesTableOrderingComposer,
          $$FacesTableAnnotationComposer,
          $$FacesTableCreateCompanionBuilder,
          $$FacesTableUpdateCompanionBuilder,
          (FaceRow, BaseReferences<_$LibraryDb, $FacesTable, FaceRow>),
          FaceRow,
          PrefetchHooks Function()
        > {
  $$FacesTableTableManager(_$LibraryDb db, $FacesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FacesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FacesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FacesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> fileId = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<double> x = const Value.absent(),
                Value<double> y = const Value.absent(),
                Value<double> w = const Value.absent(),
                Value<double> h = const Value.absent(),
                Value<double> quality = const Value.absent(),
                Value<Uint8List> vec = const Value.absent(),
                Value<int?> clusterId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FacesCompanion(
                id: id,
                fileId: fileId,
                version: version,
                x: x,
                y: y,
                w: w,
                h: h,
                quality: quality,
                vec: vec,
                clusterId: clusterId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String fileId,
                required int version,
                required double x,
                required double y,
                required double w,
                required double h,
                required double quality,
                required Uint8List vec,
                Value<int?> clusterId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FacesCompanion.insert(
                id: id,
                fileId: fileId,
                version: version,
                x: x,
                y: y,
                w: w,
                h: h,
                quality: quality,
                vec: vec,
                clusterId: clusterId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FacesTable, FaceRow>(table),
                  BaseReferences<_$LibraryDb, $FacesTable, FaceRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FacesTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDb,
      $FacesTable,
      FaceRow,
      $$FacesTableFilterComposer,
      $$FacesTableOrderingComposer,
      $$FacesTableAnnotationComposer,
      $$FacesTableCreateCompanionBuilder,
      $$FacesTableUpdateCompanionBuilder,
      (FaceRow, BaseReferences<_$LibraryDb, $FacesTable, FaceRow>),
      FaceRow,
      PrefetchHooks Function()
    >;
typedef $$FaceScansTableCreateCompanionBuilder = FaceScansCompanion Function({
  required String fileId,
  required int version,
  required int faceCount,
  Value<bool> shipped,
  Value<int> rowid,
});
typedef $$FaceScansTableUpdateCompanionBuilder = FaceScansCompanion Function({
  Value<String> fileId,
  Value<int> version,
  Value<int> faceCount,
  Value<bool> shipped,
  Value<int> rowid,
});

class $$FaceScansTableFilterComposer
    extends Composer<_$LibraryDb, $FaceScansTable> {
  $$FaceScansTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get faceCount => $composableBuilder(
    column: $table.faceCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get shipped => $composableBuilder(
    column: $table.shipped,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FaceScansTableOrderingComposer
    extends Composer<_$LibraryDb, $FaceScansTable> {
  $$FaceScansTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get faceCount => $composableBuilder(
    column: $table.faceCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get shipped => $composableBuilder(
    column: $table.shipped,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FaceScansTableAnnotationComposer
    extends Composer<_$LibraryDb, $FaceScansTable> {
  $$FaceScansTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get fileId =>
      $composableBuilder(column: $table.fileId, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<int> get faceCount =>
      $composableBuilder(column: $table.faceCount, builder: (column) => column);

  GeneratedColumn<bool> get shipped =>
      $composableBuilder(column: $table.shipped, builder: (column) => column);
}

class $$FaceScansTableTableManager
    extends
        RootTableManager<
          _$LibraryDb,
          $FaceScansTable,
          FaceScanRow,
          $$FaceScansTableFilterComposer,
          $$FaceScansTableOrderingComposer,
          $$FaceScansTableAnnotationComposer,
          $$FaceScansTableCreateCompanionBuilder,
          $$FaceScansTableUpdateCompanionBuilder,
          (
            FaceScanRow,
            BaseReferences<_$LibraryDb, $FaceScansTable, FaceScanRow>,
          ),
          FaceScanRow,
          PrefetchHooks Function()
        > {
  $$FaceScansTableTableManager(_$LibraryDb db, $FaceScansTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FaceScansTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FaceScansTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FaceScansTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> fileId = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> faceCount = const Value.absent(),
                Value<bool> shipped = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FaceScansCompanion(
                fileId: fileId,
                version: version,
                faceCount: faceCount,
                shipped: shipped,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String fileId,
                required int version,
                required int faceCount,
                Value<bool> shipped = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FaceScansCompanion.insert(
                fileId: fileId,
                version: version,
                faceCount: faceCount,
                shipped: shipped,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FaceScansTable, FaceScanRow>(table),
                  BaseReferences<_$LibraryDb, $FaceScansTable, FaceScanRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FaceScansTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDb,
      $FaceScansTable,
      FaceScanRow,
      $$FaceScansTableFilterComposer,
      $$FaceScansTableOrderingComposer,
      $$FaceScansTableAnnotationComposer,
      $$FaceScansTableCreateCompanionBuilder,
      $$FaceScansTableUpdateCompanionBuilder,
      (FaceScanRow, BaseReferences<_$LibraryDb, $FaceScansTable, FaceScanRow>),
      FaceScanRow,
      PrefetchHooks Function()
    >;
typedef $$MlShardsTableCreateCompanionBuilder = MlShardsCompanion Function({
  required String key,
  Value<int> rowid,
});
typedef $$MlShardsTableUpdateCompanionBuilder = MlShardsCompanion Function({
  Value<String> key,
  Value<int> rowid,
});

class $$MlShardsTableFilterComposer
    extends Composer<_$LibraryDb, $MlShardsTable> {
  $$MlShardsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MlShardsTableOrderingComposer
    extends Composer<_$LibraryDb, $MlShardsTable> {
  $$MlShardsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MlShardsTableAnnotationComposer
    extends Composer<_$LibraryDb, $MlShardsTable> {
  $$MlShardsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);
}

class $$MlShardsTableTableManager
    extends
        RootTableManager<
          _$LibraryDb,
          $MlShardsTable,
          MlShardRow,
          $$MlShardsTableFilterComposer,
          $$MlShardsTableOrderingComposer,
          $$MlShardsTableAnnotationComposer,
          $$MlShardsTableCreateCompanionBuilder,
          $$MlShardsTableUpdateCompanionBuilder,
          (MlShardRow, BaseReferences<_$LibraryDb, $MlShardsTable, MlShardRow>),
          MlShardRow,
          PrefetchHooks Function()
        > {
  $$MlShardsTableTableManager(_$LibraryDb db, $MlShardsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MlShardsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MlShardsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MlShardsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => MlShardsCompanion(key: key, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            Value<int> rowid = const Value.absent(),
          }) => MlShardsCompanion.insert(key: key, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MlShardsTable, MlShardRow>(table),
                  BaseReferences<_$LibraryDb, $MlShardsTable, MlShardRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MlShardsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDb,
      $MlShardsTable,
      MlShardRow,
      $$MlShardsTableFilterComposer,
      $$MlShardsTableOrderingComposer,
      $$MlShardsTableAnnotationComposer,
      $$MlShardsTableCreateCompanionBuilder,
      $$MlShardsTableUpdateCompanionBuilder,
      (MlShardRow, BaseReferences<_$LibraryDb, $MlShardsTable, MlShardRow>),
      MlShardRow,
      PrefetchHooks Function()
    >;
typedef $$MlTextsTableCreateCompanionBuilder = MlTextsCompanion Function({
  required String fileId,
  required int version,
  Value<String?> body,
  Value<bool> shipped,
  Value<int> rowid,
});
typedef $$MlTextsTableUpdateCompanionBuilder = MlTextsCompanion Function({
  Value<String> fileId,
  Value<int> version,
  Value<String?> body,
  Value<bool> shipped,
  Value<int> rowid,
});

class $$MlTextsTableFilterComposer
    extends Composer<_$LibraryDb, $MlTextsTable> {
  $$MlTextsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get shipped => $composableBuilder(
    column: $table.shipped,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MlTextsTableOrderingComposer
    extends Composer<_$LibraryDb, $MlTextsTable> {
  $$MlTextsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get shipped => $composableBuilder(
    column: $table.shipped,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MlTextsTableAnnotationComposer
    extends Composer<_$LibraryDb, $MlTextsTable> {
  $$MlTextsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get fileId =>
      $composableBuilder(column: $table.fileId, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<bool> get shipped =>
      $composableBuilder(column: $table.shipped, builder: (column) => column);
}

class $$MlTextsTableTableManager
    extends
        RootTableManager<
          _$LibraryDb,
          $MlTextsTable,
          MlTextRow,
          $$MlTextsTableFilterComposer,
          $$MlTextsTableOrderingComposer,
          $$MlTextsTableAnnotationComposer,
          $$MlTextsTableCreateCompanionBuilder,
          $$MlTextsTableUpdateCompanionBuilder,
          (MlTextRow, BaseReferences<_$LibraryDb, $MlTextsTable, MlTextRow>),
          MlTextRow,
          PrefetchHooks Function()
        > {
  $$MlTextsTableTableManager(_$LibraryDb db, $MlTextsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MlTextsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MlTextsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MlTextsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> fileId = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<String?> body = const Value.absent(),
                Value<bool> shipped = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MlTextsCompanion(
                fileId: fileId,
                version: version,
                body: body,
                shipped: shipped,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String fileId,
                required int version,
                Value<String?> body = const Value.absent(),
                Value<bool> shipped = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MlTextsCompanion.insert(
                fileId: fileId,
                version: version,
                body: body,
                shipped: shipped,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MlTextsTable, MlTextRow>(table),
                  BaseReferences<_$LibraryDb, $MlTextsTable, MlTextRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MlTextsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDb,
      $MlTextsTable,
      MlTextRow,
      $$MlTextsTableFilterComposer,
      $$MlTextsTableOrderingComposer,
      $$MlTextsTableAnnotationComposer,
      $$MlTextsTableCreateCompanionBuilder,
      $$MlTextsTableUpdateCompanionBuilder,
      (MlTextRow, BaseReferences<_$LibraryDb, $MlTextsTable, MlTextRow>),
      MlTextRow,
      PrefetchHooks Function()
    >;
typedef $$PersonsTableCreateCompanionBuilder = PersonsCompanion Function({
  required String id,
  Value<String> nameSealed,
  Value<String> nameHlc,
  Value<bool> hidden,
  Value<String> hiddenHlc,
  Value<String?> mergedInto,
  Value<String> mergedHlc,
  Value<String?> coverFaceId,
  Value<String> coverHlc,
  Value<int> rowid,
});
typedef $$PersonsTableUpdateCompanionBuilder = PersonsCompanion Function({
  Value<String> id,
  Value<String> nameSealed,
  Value<String> nameHlc,
  Value<bool> hidden,
  Value<String> hiddenHlc,
  Value<String?> mergedInto,
  Value<String> mergedHlc,
  Value<String?> coverFaceId,
  Value<String> coverHlc,
  Value<int> rowid,
});

class $$PersonsTableFilterComposer
    extends Composer<_$LibraryDb, $PersonsTable> {
  $$PersonsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nameSealed => $composableBuilder(
    column: $table.nameSealed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nameHlc => $composableBuilder(
    column: $table.nameHlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hidden => $composableBuilder(
    column: $table.hidden,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hiddenHlc => $composableBuilder(
    column: $table.hiddenHlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mergedInto => $composableBuilder(
    column: $table.mergedInto,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mergedHlc => $composableBuilder(
    column: $table.mergedHlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverFaceId => $composableBuilder(
    column: $table.coverFaceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverHlc => $composableBuilder(
    column: $table.coverHlc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PersonsTableOrderingComposer
    extends Composer<_$LibraryDb, $PersonsTable> {
  $$PersonsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nameSealed => $composableBuilder(
    column: $table.nameSealed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nameHlc => $composableBuilder(
    column: $table.nameHlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hidden => $composableBuilder(
    column: $table.hidden,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hiddenHlc => $composableBuilder(
    column: $table.hiddenHlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mergedInto => $composableBuilder(
    column: $table.mergedInto,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mergedHlc => $composableBuilder(
    column: $table.mergedHlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverFaceId => $composableBuilder(
    column: $table.coverFaceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverHlc => $composableBuilder(
    column: $table.coverHlc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PersonsTableAnnotationComposer
    extends Composer<_$LibraryDb, $PersonsTable> {
  $$PersonsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get nameSealed => $composableBuilder(
    column: $table.nameSealed,
    builder: (column) => column,
  );

  GeneratedColumn<String> get nameHlc =>
      $composableBuilder(column: $table.nameHlc, builder: (column) => column);

  GeneratedColumn<bool> get hidden =>
      $composableBuilder(column: $table.hidden, builder: (column) => column);

  GeneratedColumn<String> get hiddenHlc =>
      $composableBuilder(column: $table.hiddenHlc, builder: (column) => column);

  GeneratedColumn<String> get mergedInto => $composableBuilder(
    column: $table.mergedInto,
    builder: (column) => column,
  );

  GeneratedColumn<String> get mergedHlc =>
      $composableBuilder(column: $table.mergedHlc, builder: (column) => column);

  GeneratedColumn<String> get coverFaceId => $composableBuilder(
    column: $table.coverFaceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get coverHlc =>
      $composableBuilder(column: $table.coverHlc, builder: (column) => column);
}

class $$PersonsTableTableManager
    extends
        RootTableManager<
          _$LibraryDb,
          $PersonsTable,
          PersonRow,
          $$PersonsTableFilterComposer,
          $$PersonsTableOrderingComposer,
          $$PersonsTableAnnotationComposer,
          $$PersonsTableCreateCompanionBuilder,
          $$PersonsTableUpdateCompanionBuilder,
          (PersonRow, BaseReferences<_$LibraryDb, $PersonsTable, PersonRow>),
          PersonRow,
          PrefetchHooks Function()
        > {
  $$PersonsTableTableManager(_$LibraryDb db, $PersonsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PersonsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PersonsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PersonsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> nameSealed = const Value.absent(),
                Value<String> nameHlc = const Value.absent(),
                Value<bool> hidden = const Value.absent(),
                Value<String> hiddenHlc = const Value.absent(),
                Value<String?> mergedInto = const Value.absent(),
                Value<String> mergedHlc = const Value.absent(),
                Value<String?> coverFaceId = const Value.absent(),
                Value<String> coverHlc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PersonsCompanion(
                id: id,
                nameSealed: nameSealed,
                nameHlc: nameHlc,
                hidden: hidden,
                hiddenHlc: hiddenHlc,
                mergedInto: mergedInto,
                mergedHlc: mergedHlc,
                coverFaceId: coverFaceId,
                coverHlc: coverHlc,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> nameSealed = const Value.absent(),
                Value<String> nameHlc = const Value.absent(),
                Value<bool> hidden = const Value.absent(),
                Value<String> hiddenHlc = const Value.absent(),
                Value<String?> mergedInto = const Value.absent(),
                Value<String> mergedHlc = const Value.absent(),
                Value<String?> coverFaceId = const Value.absent(),
                Value<String> coverHlc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PersonsCompanion.insert(
                id: id,
                nameSealed: nameSealed,
                nameHlc: nameHlc,
                hidden: hidden,
                hiddenHlc: hiddenHlc,
                mergedInto: mergedInto,
                mergedHlc: mergedHlc,
                coverFaceId: coverFaceId,
                coverHlc: coverHlc,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PersonsTable, PersonRow>(table),
                  BaseReferences<_$LibraryDb, $PersonsTable, PersonRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PersonsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDb,
      $PersonsTable,
      PersonRow,
      $$PersonsTableFilterComposer,
      $$PersonsTableOrderingComposer,
      $$PersonsTableAnnotationComposer,
      $$PersonsTableCreateCompanionBuilder,
      $$PersonsTableUpdateCompanionBuilder,
      (PersonRow, BaseReferences<_$LibraryDb, $PersonsTable, PersonRow>),
      PersonRow,
      PrefetchHooks Function()
    >;
typedef $$FaceAssignmentsTableCreateCompanionBuilder =
    FaceAssignmentsCompanion Function({
      required String faceId,
      Value<String?> personId,
      Value<String> hlc,
      Value<int> rowid,
    });
typedef $$FaceAssignmentsTableUpdateCompanionBuilder =
    FaceAssignmentsCompanion Function({
      Value<String> faceId,
      Value<String?> personId,
      Value<String> hlc,
      Value<int> rowid,
    });

class $$FaceAssignmentsTableFilterComposer
    extends Composer<_$LibraryDb, $FaceAssignmentsTable> {
  $$FaceAssignmentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get faceId => $composableBuilder(
    column: $table.faceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get personId => $composableBuilder(
    column: $table.personId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FaceAssignmentsTableOrderingComposer
    extends Composer<_$LibraryDb, $FaceAssignmentsTable> {
  $$FaceAssignmentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get faceId => $composableBuilder(
    column: $table.faceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get personId => $composableBuilder(
    column: $table.personId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FaceAssignmentsTableAnnotationComposer
    extends Composer<_$LibraryDb, $FaceAssignmentsTable> {
  $$FaceAssignmentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get faceId =>
      $composableBuilder(column: $table.faceId, builder: (column) => column);

  GeneratedColumn<String> get personId =>
      $composableBuilder(column: $table.personId, builder: (column) => column);

  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);
}

class $$FaceAssignmentsTableTableManager
    extends
        RootTableManager<
          _$LibraryDb,
          $FaceAssignmentsTable,
          FaceAssignmentRow,
          $$FaceAssignmentsTableFilterComposer,
          $$FaceAssignmentsTableOrderingComposer,
          $$FaceAssignmentsTableAnnotationComposer,
          $$FaceAssignmentsTableCreateCompanionBuilder,
          $$FaceAssignmentsTableUpdateCompanionBuilder,
          (
            FaceAssignmentRow,
            BaseReferences<
              _$LibraryDb,
              $FaceAssignmentsTable,
              FaceAssignmentRow
            >,
          ),
          FaceAssignmentRow,
          PrefetchHooks Function()
        > {
  $$FaceAssignmentsTableTableManager(
    _$LibraryDb db,
    $FaceAssignmentsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FaceAssignmentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FaceAssignmentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FaceAssignmentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> faceId = const Value.absent(),
                Value<String?> personId = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FaceAssignmentsCompanion(
                faceId: faceId,
                personId: personId,
                hlc: hlc,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String faceId,
                Value<String?> personId = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FaceAssignmentsCompanion.insert(
                faceId: faceId,
                personId: personId,
                hlc: hlc,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FaceAssignmentsTable, FaceAssignmentRow>(table),
                  BaseReferences<
                    _$LibraryDb,
                    $FaceAssignmentsTable,
                    FaceAssignmentRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FaceAssignmentsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDb,
      $FaceAssignmentsTable,
      FaceAssignmentRow,
      $$FaceAssignmentsTableFilterComposer,
      $$FaceAssignmentsTableOrderingComposer,
      $$FaceAssignmentsTableAnnotationComposer,
      $$FaceAssignmentsTableCreateCompanionBuilder,
      $$FaceAssignmentsTableUpdateCompanionBuilder,
      (
        FaceAssignmentRow,
        BaseReferences<_$LibraryDb, $FaceAssignmentsTable, FaceAssignmentRow>,
      ),
      FaceAssignmentRow,
      PrefetchHooks Function()
    >;
typedef $$NearHashesTableCreateCompanionBuilder = NearHashesCompanion Function({
  required String fileId,
  required int version,
  required int dhash,
  required Uint8List gray,
  Value<int> rowid,
});
typedef $$NearHashesTableUpdateCompanionBuilder = NearHashesCompanion Function({
  Value<String> fileId,
  Value<int> version,
  Value<int> dhash,
  Value<Uint8List> gray,
  Value<int> rowid,
});

class $$NearHashesTableFilterComposer
    extends Composer<_$LibraryDb, $NearHashesTable> {
  $$NearHashesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dhash => $composableBuilder(
    column: $table.dhash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get gray => $composableBuilder(
    column: $table.gray,
    builder: (column) => ColumnFilters(column),
  );
}

class $$NearHashesTableOrderingComposer
    extends Composer<_$LibraryDb, $NearHashesTable> {
  $$NearHashesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dhash => $composableBuilder(
    column: $table.dhash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get gray => $composableBuilder(
    column: $table.gray,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$NearHashesTableAnnotationComposer
    extends Composer<_$LibraryDb, $NearHashesTable> {
  $$NearHashesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get fileId =>
      $composableBuilder(column: $table.fileId, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<int> get dhash =>
      $composableBuilder(column: $table.dhash, builder: (column) => column);

  GeneratedColumn<Uint8List> get gray =>
      $composableBuilder(column: $table.gray, builder: (column) => column);
}

class $$NearHashesTableTableManager
    extends
        RootTableManager<
          _$LibraryDb,
          $NearHashesTable,
          NearHashRow,
          $$NearHashesTableFilterComposer,
          $$NearHashesTableOrderingComposer,
          $$NearHashesTableAnnotationComposer,
          $$NearHashesTableCreateCompanionBuilder,
          $$NearHashesTableUpdateCompanionBuilder,
          (
            NearHashRow,
            BaseReferences<_$LibraryDb, $NearHashesTable, NearHashRow>,
          ),
          NearHashRow,
          PrefetchHooks Function()
        > {
  $$NearHashesTableTableManager(_$LibraryDb db, $NearHashesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$NearHashesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$NearHashesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$NearHashesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> fileId = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> dhash = const Value.absent(),
                Value<Uint8List> gray = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NearHashesCompanion(
                fileId: fileId,
                version: version,
                dhash: dhash,
                gray: gray,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String fileId,
                required int version,
                required int dhash,
                required Uint8List gray,
                Value<int> rowid = const Value.absent(),
              }) => NearHashesCompanion.insert(
                fileId: fileId,
                version: version,
                dhash: dhash,
                gray: gray,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$NearHashesTable, NearHashRow>(table),
                  BaseReferences<_$LibraryDb, $NearHashesTable, NearHashRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$NearHashesTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDb,
      $NearHashesTable,
      NearHashRow,
      $$NearHashesTableFilterComposer,
      $$NearHashesTableOrderingComposer,
      $$NearHashesTableAnnotationComposer,
      $$NearHashesTableCreateCompanionBuilder,
      $$NearHashesTableUpdateCompanionBuilder,
      (NearHashRow, BaseReferences<_$LibraryDb, $NearHashesTable, NearHashRow>),
      NearHashRow,
      PrefetchHooks Function()
    >;
typedef $$NearDismissalsTableCreateCompanionBuilder =
    NearDismissalsCompanion Function({
      required String fileA,
      required String fileB,
      Value<int> rowid,
    });
typedef $$NearDismissalsTableUpdateCompanionBuilder =
    NearDismissalsCompanion Function({
      Value<String> fileA,
      Value<String> fileB,
      Value<int> rowid,
    });

class $$NearDismissalsTableFilterComposer
    extends Composer<_$LibraryDb, $NearDismissalsTable> {
  $$NearDismissalsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get fileA => $composableBuilder(
    column: $table.fileA,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileB => $composableBuilder(
    column: $table.fileB,
    builder: (column) => ColumnFilters(column),
  );
}

class $$NearDismissalsTableOrderingComposer
    extends Composer<_$LibraryDb, $NearDismissalsTable> {
  $$NearDismissalsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get fileA => $composableBuilder(
    column: $table.fileA,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileB => $composableBuilder(
    column: $table.fileB,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$NearDismissalsTableAnnotationComposer
    extends Composer<_$LibraryDb, $NearDismissalsTable> {
  $$NearDismissalsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get fileA =>
      $composableBuilder(column: $table.fileA, builder: (column) => column);

  GeneratedColumn<String> get fileB =>
      $composableBuilder(column: $table.fileB, builder: (column) => column);
}

class $$NearDismissalsTableTableManager
    extends
        RootTableManager<
          _$LibraryDb,
          $NearDismissalsTable,
          NearDismissalRow,
          $$NearDismissalsTableFilterComposer,
          $$NearDismissalsTableOrderingComposer,
          $$NearDismissalsTableAnnotationComposer,
          $$NearDismissalsTableCreateCompanionBuilder,
          $$NearDismissalsTableUpdateCompanionBuilder,
          (
            NearDismissalRow,
            BaseReferences<_$LibraryDb, $NearDismissalsTable, NearDismissalRow>,
          ),
          NearDismissalRow,
          PrefetchHooks Function()
        > {
  $$NearDismissalsTableTableManager(_$LibraryDb db, $NearDismissalsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$NearDismissalsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$NearDismissalsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$NearDismissalsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> fileA = const Value.absent(),
                Value<String> fileB = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NearDismissalsCompanion(
                fileA: fileA,
                fileB: fileB,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String fileA,
                required String fileB,
                Value<int> rowid = const Value.absent(),
              }) => NearDismissalsCompanion.insert(
                fileA: fileA,
                fileB: fileB,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$NearDismissalsTable, NearDismissalRow>(table),
                  BaseReferences<
                    _$LibraryDb,
                    $NearDismissalsTable,
                    NearDismissalRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$NearDismissalsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDb,
      $NearDismissalsTable,
      NearDismissalRow,
      $$NearDismissalsTableFilterComposer,
      $$NearDismissalsTableOrderingComposer,
      $$NearDismissalsTableAnnotationComposer,
      $$NearDismissalsTableCreateCompanionBuilder,
      $$NearDismissalsTableUpdateCompanionBuilder,
      (
        NearDismissalRow,
        BaseReferences<_$LibraryDb, $NearDismissalsTable, NearDismissalRow>,
      ),
      NearDismissalRow,
      PrefetchHooks Function()
    >;
typedef $$ThumbPackEntriesTableCreateCompanionBuilder =
    ThumbPackEntriesCompanion Function({
      required String fileId,
      required String packId,
      required int byteOffset,
      required int byteLength,
      Value<int> rowid,
    });
typedef $$ThumbPackEntriesTableUpdateCompanionBuilder =
    ThumbPackEntriesCompanion Function({
      Value<String> fileId,
      Value<String> packId,
      Value<int> byteOffset,
      Value<int> byteLength,
      Value<int> rowid,
    });

class $$ThumbPackEntriesTableFilterComposer
    extends Composer<_$LibraryDb, $ThumbPackEntriesTable> {
  $$ThumbPackEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get packId => $composableBuilder(
    column: $table.packId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get byteOffset => $composableBuilder(
    column: $table.byteOffset,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get byteLength => $composableBuilder(
    column: $table.byteLength,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ThumbPackEntriesTableOrderingComposer
    extends Composer<_$LibraryDb, $ThumbPackEntriesTable> {
  $$ThumbPackEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get packId => $composableBuilder(
    column: $table.packId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get byteOffset => $composableBuilder(
    column: $table.byteOffset,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get byteLength => $composableBuilder(
    column: $table.byteLength,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ThumbPackEntriesTableAnnotationComposer
    extends Composer<_$LibraryDb, $ThumbPackEntriesTable> {
  $$ThumbPackEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get fileId =>
      $composableBuilder(column: $table.fileId, builder: (column) => column);

  GeneratedColumn<String> get packId =>
      $composableBuilder(column: $table.packId, builder: (column) => column);

  GeneratedColumn<int> get byteOffset => $composableBuilder(
    column: $table.byteOffset,
    builder: (column) => column,
  );

  GeneratedColumn<int> get byteLength => $composableBuilder(
    column: $table.byteLength,
    builder: (column) => column,
  );
}

class $$ThumbPackEntriesTableTableManager
    extends
        RootTableManager<
          _$LibraryDb,
          $ThumbPackEntriesTable,
          ThumbPackEntryRow,
          $$ThumbPackEntriesTableFilterComposer,
          $$ThumbPackEntriesTableOrderingComposer,
          $$ThumbPackEntriesTableAnnotationComposer,
          $$ThumbPackEntriesTableCreateCompanionBuilder,
          $$ThumbPackEntriesTableUpdateCompanionBuilder,
          (
            ThumbPackEntryRow,
            BaseReferences<
              _$LibraryDb,
              $ThumbPackEntriesTable,
              ThumbPackEntryRow
            >,
          ),
          ThumbPackEntryRow,
          PrefetchHooks Function()
        > {
  $$ThumbPackEntriesTableTableManager(
    _$LibraryDb db,
    $ThumbPackEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ThumbPackEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ThumbPackEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ThumbPackEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> fileId = const Value.absent(),
                Value<String> packId = const Value.absent(),
                Value<int> byteOffset = const Value.absent(),
                Value<int> byteLength = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ThumbPackEntriesCompanion(
                fileId: fileId,
                packId: packId,
                byteOffset: byteOffset,
                byteLength: byteLength,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String fileId,
                required String packId,
                required int byteOffset,
                required int byteLength,
                Value<int> rowid = const Value.absent(),
              }) => ThumbPackEntriesCompanion.insert(
                fileId: fileId,
                packId: packId,
                byteOffset: byteOffset,
                byteLength: byteLength,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ThumbPackEntriesTable, ThumbPackEntryRow>(table),
                  BaseReferences<
                    _$LibraryDb,
                    $ThumbPackEntriesTable,
                    ThumbPackEntryRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ThumbPackEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDb,
      $ThumbPackEntriesTable,
      ThumbPackEntryRow,
      $$ThumbPackEntriesTableFilterComposer,
      $$ThumbPackEntriesTableOrderingComposer,
      $$ThumbPackEntriesTableAnnotationComposer,
      $$ThumbPackEntriesTableCreateCompanionBuilder,
      $$ThumbPackEntriesTableUpdateCompanionBuilder,
      (
        ThumbPackEntryRow,
        BaseReferences<_$LibraryDb, $ThumbPackEntriesTable, ThumbPackEntryRow>,
      ),
      ThumbPackEntryRow,
      PrefetchHooks Function()
    >;
typedef $$ThumbPackIndexesTableCreateCompanionBuilder =
    ThumbPackIndexesCompanion Function({
      required String id,
      required bool usable,
      Value<int> rowid,
    });
typedef $$ThumbPackIndexesTableUpdateCompanionBuilder =
    ThumbPackIndexesCompanion Function({
      Value<String> id,
      Value<bool> usable,
      Value<int> rowid,
    });

class $$ThumbPackIndexesTableFilterComposer
    extends Composer<_$LibraryDb, $ThumbPackIndexesTable> {
  $$ThumbPackIndexesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get usable => $composableBuilder(
    column: $table.usable,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ThumbPackIndexesTableOrderingComposer
    extends Composer<_$LibraryDb, $ThumbPackIndexesTable> {
  $$ThumbPackIndexesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get usable => $composableBuilder(
    column: $table.usable,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ThumbPackIndexesTableAnnotationComposer
    extends Composer<_$LibraryDb, $ThumbPackIndexesTable> {
  $$ThumbPackIndexesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<bool> get usable =>
      $composableBuilder(column: $table.usable, builder: (column) => column);
}

class $$ThumbPackIndexesTableTableManager
    extends
        RootTableManager<
          _$LibraryDb,
          $ThumbPackIndexesTable,
          ThumbPackIndexRow,
          $$ThumbPackIndexesTableFilterComposer,
          $$ThumbPackIndexesTableOrderingComposer,
          $$ThumbPackIndexesTableAnnotationComposer,
          $$ThumbPackIndexesTableCreateCompanionBuilder,
          $$ThumbPackIndexesTableUpdateCompanionBuilder,
          (
            ThumbPackIndexRow,
            BaseReferences<
              _$LibraryDb,
              $ThumbPackIndexesTable,
              ThumbPackIndexRow
            >,
          ),
          ThumbPackIndexRow,
          PrefetchHooks Function()
        > {
  $$ThumbPackIndexesTableTableManager(
    _$LibraryDb db,
    $ThumbPackIndexesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ThumbPackIndexesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ThumbPackIndexesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ThumbPackIndexesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<bool> usable = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => ThumbPackIndexesCompanion(id: id, usable: usable, rowid: rowid),
          createCompanionCallback:
              ({
                required String id,
                required bool usable,
                Value<int> rowid = const Value.absent(),
              }) => ThumbPackIndexesCompanion.insert(
                id: id,
                usable: usable,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ThumbPackIndexesTable, ThumbPackIndexRow>(table),
                  BaseReferences<
                    _$LibraryDb,
                    $ThumbPackIndexesTable,
                    ThumbPackIndexRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ThumbPackIndexesTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDb,
      $ThumbPackIndexesTable,
      ThumbPackIndexRow,
      $$ThumbPackIndexesTableFilterComposer,
      $$ThumbPackIndexesTableOrderingComposer,
      $$ThumbPackIndexesTableAnnotationComposer,
      $$ThumbPackIndexesTableCreateCompanionBuilder,
      $$ThumbPackIndexesTableUpdateCompanionBuilder,
      (
        ThumbPackIndexRow,
        BaseReferences<_$LibraryDb, $ThumbPackIndexesTable, ThumbPackIndexRow>,
      ),
      ThumbPackIndexRow,
      PrefetchHooks Function()
    >;
typedef $$UploadOperationsTableCreateCompanionBuilder =
    UploadOperationsCompanion Function({
      Value<int> id,
      required String kind,
      required String name,
      Value<String?> groupKey,
      Value<String?> bookmarkId,
      required int createdMs,
      Value<int?> cancelledMs,
      Value<bool> removeUploaded,
    });
typedef $$UploadOperationsTableUpdateCompanionBuilder =
    UploadOperationsCompanion Function({
      Value<int> id,
      Value<String> kind,
      Value<String> name,
      Value<String?> groupKey,
      Value<String?> bookmarkId,
      Value<int> createdMs,
      Value<int?> cancelledMs,
      Value<bool> removeUploaded,
    });

class $$UploadOperationsTableFilterComposer
    extends Composer<_$LibraryDb, $UploadOperationsTable> {
  $$UploadOperationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get groupKey => $composableBuilder(
    column: $table.groupKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bookmarkId => $composableBuilder(
    column: $table.bookmarkId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdMs => $composableBuilder(
    column: $table.createdMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get cancelledMs => $composableBuilder(
    column: $table.cancelledMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get removeUploaded => $composableBuilder(
    column: $table.removeUploaded,
    builder: (column) => ColumnFilters(column),
  );
}

class $$UploadOperationsTableOrderingComposer
    extends Composer<_$LibraryDb, $UploadOperationsTable> {
  $$UploadOperationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get groupKey => $composableBuilder(
    column: $table.groupKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bookmarkId => $composableBuilder(
    column: $table.bookmarkId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdMs => $composableBuilder(
    column: $table.createdMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cancelledMs => $composableBuilder(
    column: $table.cancelledMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get removeUploaded => $composableBuilder(
    column: $table.removeUploaded,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UploadOperationsTableAnnotationComposer
    extends Composer<_$LibraryDb, $UploadOperationsTable> {
  $$UploadOperationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get groupKey =>
      $composableBuilder(column: $table.groupKey, builder: (column) => column);

  GeneratedColumn<String> get bookmarkId => $composableBuilder(
    column: $table.bookmarkId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdMs =>
      $composableBuilder(column: $table.createdMs, builder: (column) => column);

  GeneratedColumn<int> get cancelledMs => $composableBuilder(
    column: $table.cancelledMs,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get removeUploaded => $composableBuilder(
    column: $table.removeUploaded,
    builder: (column) => column,
  );
}

class $$UploadOperationsTableTableManager
    extends
        RootTableManager<
          _$LibraryDb,
          $UploadOperationsTable,
          UploadOperationRow,
          $$UploadOperationsTableFilterComposer,
          $$UploadOperationsTableOrderingComposer,
          $$UploadOperationsTableAnnotationComposer,
          $$UploadOperationsTableCreateCompanionBuilder,
          $$UploadOperationsTableUpdateCompanionBuilder,
          (
            UploadOperationRow,
            BaseReferences<
              _$LibraryDb,
              $UploadOperationsTable,
              UploadOperationRow
            >,
          ),
          UploadOperationRow,
          PrefetchHooks Function()
        > {
  $$UploadOperationsTableTableManager(
    _$LibraryDb db,
    $UploadOperationsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UploadOperationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UploadOperationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UploadOperationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> groupKey = const Value.absent(),
                Value<String?> bookmarkId = const Value.absent(),
                Value<int> createdMs = const Value.absent(),
                Value<int?> cancelledMs = const Value.absent(),
                Value<bool> removeUploaded = const Value.absent(),
              }) => UploadOperationsCompanion(
                id: id,
                kind: kind,
                name: name,
                groupKey: groupKey,
                bookmarkId: bookmarkId,
                createdMs: createdMs,
                cancelledMs: cancelledMs,
                removeUploaded: removeUploaded,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String kind,
                required String name,
                Value<String?> groupKey = const Value.absent(),
                Value<String?> bookmarkId = const Value.absent(),
                required int createdMs,
                Value<int?> cancelledMs = const Value.absent(),
                Value<bool> removeUploaded = const Value.absent(),
              }) => UploadOperationsCompanion.insert(
                id: id,
                kind: kind,
                name: name,
                groupKey: groupKey,
                bookmarkId: bookmarkId,
                createdMs: createdMs,
                cancelledMs: cancelledMs,
                removeUploaded: removeUploaded,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UploadOperationsTable, UploadOperationRow>(
                    table,
                  ),
                  BaseReferences<
                    _$LibraryDb,
                    $UploadOperationsTable,
                    UploadOperationRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$UploadOperationsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDb,
      $UploadOperationsTable,
      UploadOperationRow,
      $$UploadOperationsTableFilterComposer,
      $$UploadOperationsTableOrderingComposer,
      $$UploadOperationsTableAnnotationComposer,
      $$UploadOperationsTableCreateCompanionBuilder,
      $$UploadOperationsTableUpdateCompanionBuilder,
      (
        UploadOperationRow,
        BaseReferences<_$LibraryDb, $UploadOperationsTable, UploadOperationRow>,
      ),
      UploadOperationRow,
      PrefetchHooks Function()
    >;
typedef $$RestoreJobsTableCreateCompanionBuilder =
    RestoreJobsCompanion Function({
      Value<int> id,
      required String mode,
      required String label,
      Value<String?> targetPath,
      Value<String?> bookmark,
      Value<bool> sidecars,
      required String state,
      Value<String?> stopReason,
      required int createdMs,
    });
typedef $$RestoreJobsTableUpdateCompanionBuilder =
    RestoreJobsCompanion Function({
      Value<int> id,
      Value<String> mode,
      Value<String> label,
      Value<String?> targetPath,
      Value<String?> bookmark,
      Value<bool> sidecars,
      Value<String> state,
      Value<String?> stopReason,
      Value<int> createdMs,
    });

class $$RestoreJobsTableFilterComposer
    extends Composer<_$LibraryDb, $RestoreJobsTable> {
  $$RestoreJobsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetPath => $composableBuilder(
    column: $table.targetPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bookmark => $composableBuilder(
    column: $table.bookmark,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get sidecars => $composableBuilder(
    column: $table.sidecars,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stopReason => $composableBuilder(
    column: $table.stopReason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdMs => $composableBuilder(
    column: $table.createdMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RestoreJobsTableOrderingComposer
    extends Composer<_$LibraryDb, $RestoreJobsTable> {
  $$RestoreJobsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetPath => $composableBuilder(
    column: $table.targetPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bookmark => $composableBuilder(
    column: $table.bookmark,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get sidecars => $composableBuilder(
    column: $table.sidecars,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stopReason => $composableBuilder(
    column: $table.stopReason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdMs => $composableBuilder(
    column: $table.createdMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RestoreJobsTableAnnotationComposer
    extends Composer<_$LibraryDb, $RestoreJobsTable> {
  $$RestoreJobsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<String> get targetPath => $composableBuilder(
    column: $table.targetPath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get bookmark =>
      $composableBuilder(column: $table.bookmark, builder: (column) => column);

  GeneratedColumn<bool> get sidecars =>
      $composableBuilder(column: $table.sidecars, builder: (column) => column);

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<String> get stopReason => $composableBuilder(
    column: $table.stopReason,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdMs =>
      $composableBuilder(column: $table.createdMs, builder: (column) => column);
}

class $$RestoreJobsTableTableManager
    extends
        RootTableManager<
          _$LibraryDb,
          $RestoreJobsTable,
          RestoreJobRow,
          $$RestoreJobsTableFilterComposer,
          $$RestoreJobsTableOrderingComposer,
          $$RestoreJobsTableAnnotationComposer,
          $$RestoreJobsTableCreateCompanionBuilder,
          $$RestoreJobsTableUpdateCompanionBuilder,
          (
            RestoreJobRow,
            BaseReferences<_$LibraryDb, $RestoreJobsTable, RestoreJobRow>,
          ),
          RestoreJobRow,
          PrefetchHooks Function()
        > {
  $$RestoreJobsTableTableManager(_$LibraryDb db, $RestoreJobsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RestoreJobsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RestoreJobsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RestoreJobsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> mode = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<String?> targetPath = const Value.absent(),
                Value<String?> bookmark = const Value.absent(),
                Value<bool> sidecars = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<String?> stopReason = const Value.absent(),
                Value<int> createdMs = const Value.absent(),
              }) => RestoreJobsCompanion(
                id: id,
                mode: mode,
                label: label,
                targetPath: targetPath,
                bookmark: bookmark,
                sidecars: sidecars,
                state: state,
                stopReason: stopReason,
                createdMs: createdMs,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String mode,
                required String label,
                Value<String?> targetPath = const Value.absent(),
                Value<String?> bookmark = const Value.absent(),
                Value<bool> sidecars = const Value.absent(),
                required String state,
                Value<String?> stopReason = const Value.absent(),
                required int createdMs,
              }) => RestoreJobsCompanion.insert(
                id: id,
                mode: mode,
                label: label,
                targetPath: targetPath,
                bookmark: bookmark,
                sidecars: sidecars,
                state: state,
                stopReason: stopReason,
                createdMs: createdMs,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RestoreJobsTable, RestoreJobRow>(table),
                  BaseReferences<_$LibraryDb, $RestoreJobsTable, RestoreJobRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RestoreJobsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDb,
      $RestoreJobsTable,
      RestoreJobRow,
      $$RestoreJobsTableFilterComposer,
      $$RestoreJobsTableOrderingComposer,
      $$RestoreJobsTableAnnotationComposer,
      $$RestoreJobsTableCreateCompanionBuilder,
      $$RestoreJobsTableUpdateCompanionBuilder,
      (
        RestoreJobRow,
        BaseReferences<_$LibraryDb, $RestoreJobsTable, RestoreJobRow>,
      ),
      RestoreJobRow,
      PrefetchHooks Function()
    >;
typedef $$RestoreItemsTableCreateCompanionBuilder =
    RestoreItemsCompanion Function({
      Value<int> id,
      required int jobId,
      required String fileId,
      required String relPath,
      required int sizeBytes,
      Value<String> status,
      Value<String?> reason,
      Value<String?> reservedPath,
      Value<String?> finalPath,
      Value<bool> sidecarMissing,
    });
typedef $$RestoreItemsTableUpdateCompanionBuilder =
    RestoreItemsCompanion Function({
      Value<int> id,
      Value<int> jobId,
      Value<String> fileId,
      Value<String> relPath,
      Value<int> sizeBytes,
      Value<String> status,
      Value<String?> reason,
      Value<String?> reservedPath,
      Value<String?> finalPath,
      Value<bool> sidecarMissing,
    });

class $$RestoreItemsTableFilterComposer
    extends Composer<_$LibraryDb, $RestoreItemsTable> {
  $$RestoreItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get jobId => $composableBuilder(
    column: $table.jobId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get relPath => $composableBuilder(
    column: $table.relPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reservedPath => $composableBuilder(
    column: $table.reservedPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get finalPath => $composableBuilder(
    column: $table.finalPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get sidecarMissing => $composableBuilder(
    column: $table.sidecarMissing,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RestoreItemsTableOrderingComposer
    extends Composer<_$LibraryDb, $RestoreItemsTable> {
  $$RestoreItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get jobId => $composableBuilder(
    column: $table.jobId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get relPath => $composableBuilder(
    column: $table.relPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reservedPath => $composableBuilder(
    column: $table.reservedPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get finalPath => $composableBuilder(
    column: $table.finalPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get sidecarMissing => $composableBuilder(
    column: $table.sidecarMissing,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RestoreItemsTableAnnotationComposer
    extends Composer<_$LibraryDb, $RestoreItemsTable> {
  $$RestoreItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get jobId =>
      $composableBuilder(column: $table.jobId, builder: (column) => column);

  GeneratedColumn<String> get fileId =>
      $composableBuilder(column: $table.fileId, builder: (column) => column);

  GeneratedColumn<String> get relPath =>
      $composableBuilder(column: $table.relPath, builder: (column) => column);

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<String> get reservedPath => $composableBuilder(
    column: $table.reservedPath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get finalPath =>
      $composableBuilder(column: $table.finalPath, builder: (column) => column);

  GeneratedColumn<bool> get sidecarMissing => $composableBuilder(
    column: $table.sidecarMissing,
    builder: (column) => column,
  );
}

class $$RestoreItemsTableTableManager
    extends
        RootTableManager<
          _$LibraryDb,
          $RestoreItemsTable,
          RestoreItemRow,
          $$RestoreItemsTableFilterComposer,
          $$RestoreItemsTableOrderingComposer,
          $$RestoreItemsTableAnnotationComposer,
          $$RestoreItemsTableCreateCompanionBuilder,
          $$RestoreItemsTableUpdateCompanionBuilder,
          (
            RestoreItemRow,
            BaseReferences<_$LibraryDb, $RestoreItemsTable, RestoreItemRow>,
          ),
          RestoreItemRow,
          PrefetchHooks Function()
        > {
  $$RestoreItemsTableTableManager(_$LibraryDb db, $RestoreItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RestoreItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RestoreItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RestoreItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> jobId = const Value.absent(),
                Value<String> fileId = const Value.absent(),
                Value<String> relPath = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> reason = const Value.absent(),
                Value<String?> reservedPath = const Value.absent(),
                Value<String?> finalPath = const Value.absent(),
                Value<bool> sidecarMissing = const Value.absent(),
              }) => RestoreItemsCompanion(
                id: id,
                jobId: jobId,
                fileId: fileId,
                relPath: relPath,
                sizeBytes: sizeBytes,
                status: status,
                reason: reason,
                reservedPath: reservedPath,
                finalPath: finalPath,
                sidecarMissing: sidecarMissing,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int jobId,
                required String fileId,
                required String relPath,
                required int sizeBytes,
                Value<String> status = const Value.absent(),
                Value<String?> reason = const Value.absent(),
                Value<String?> reservedPath = const Value.absent(),
                Value<String?> finalPath = const Value.absent(),
                Value<bool> sidecarMissing = const Value.absent(),
              }) => RestoreItemsCompanion.insert(
                id: id,
                jobId: jobId,
                fileId: fileId,
                relPath: relPath,
                sizeBytes: sizeBytes,
                status: status,
                reason: reason,
                reservedPath: reservedPath,
                finalPath: finalPath,
                sidecarMissing: sidecarMissing,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RestoreItemsTable, RestoreItemRow>(table),
                  BaseReferences<
                    _$LibraryDb,
                    $RestoreItemsTable,
                    RestoreItemRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RestoreItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDb,
      $RestoreItemsTable,
      RestoreItemRow,
      $$RestoreItemsTableFilterComposer,
      $$RestoreItemsTableOrderingComposer,
      $$RestoreItemsTableAnnotationComposer,
      $$RestoreItemsTableCreateCompanionBuilder,
      $$RestoreItemsTableUpdateCompanionBuilder,
      (
        RestoreItemRow,
        BaseReferences<_$LibraryDb, $RestoreItemsTable, RestoreItemRow>,
      ),
      RestoreItemRow,
      PrefetchHooks Function()
    >;
typedef $$MlClipsTableCreateCompanionBuilder = MlClipsCompanion Function({
  required String fileId,
  required int version,
  Value<Uint8List?> vec,
  Value<double> scale,
  required int scannedMs,
  Value<bool> shipped,
  Value<int> rowid,
});
typedef $$MlClipsTableUpdateCompanionBuilder = MlClipsCompanion Function({
  Value<String> fileId,
  Value<int> version,
  Value<Uint8List?> vec,
  Value<double> scale,
  Value<int> scannedMs,
  Value<bool> shipped,
  Value<int> rowid,
});

class $$MlClipsTableFilterComposer
    extends Composer<_$LibraryDb, $MlClipsTable> {
  $$MlClipsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get vec => $composableBuilder(
    column: $table.vec,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get scale => $composableBuilder(
    column: $table.scale,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get scannedMs => $composableBuilder(
    column: $table.scannedMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get shipped => $composableBuilder(
    column: $table.shipped,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MlClipsTableOrderingComposer
    extends Composer<_$LibraryDb, $MlClipsTable> {
  $$MlClipsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get vec => $composableBuilder(
    column: $table.vec,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get scale => $composableBuilder(
    column: $table.scale,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get scannedMs => $composableBuilder(
    column: $table.scannedMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get shipped => $composableBuilder(
    column: $table.shipped,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MlClipsTableAnnotationComposer
    extends Composer<_$LibraryDb, $MlClipsTable> {
  $$MlClipsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get fileId =>
      $composableBuilder(column: $table.fileId, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<Uint8List> get vec =>
      $composableBuilder(column: $table.vec, builder: (column) => column);

  GeneratedColumn<double> get scale =>
      $composableBuilder(column: $table.scale, builder: (column) => column);

  GeneratedColumn<int> get scannedMs =>
      $composableBuilder(column: $table.scannedMs, builder: (column) => column);

  GeneratedColumn<bool> get shipped =>
      $composableBuilder(column: $table.shipped, builder: (column) => column);
}

class $$MlClipsTableTableManager
    extends
        RootTableManager<
          _$LibraryDb,
          $MlClipsTable,
          MlClipRow,
          $$MlClipsTableFilterComposer,
          $$MlClipsTableOrderingComposer,
          $$MlClipsTableAnnotationComposer,
          $$MlClipsTableCreateCompanionBuilder,
          $$MlClipsTableUpdateCompanionBuilder,
          (MlClipRow, BaseReferences<_$LibraryDb, $MlClipsTable, MlClipRow>),
          MlClipRow,
          PrefetchHooks Function()
        > {
  $$MlClipsTableTableManager(_$LibraryDb db, $MlClipsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MlClipsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MlClipsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MlClipsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> fileId = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<Uint8List?> vec = const Value.absent(),
                Value<double> scale = const Value.absent(),
                Value<int> scannedMs = const Value.absent(),
                Value<bool> shipped = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MlClipsCompanion(
                fileId: fileId,
                version: version,
                vec: vec,
                scale: scale,
                scannedMs: scannedMs,
                shipped: shipped,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String fileId,
                required int version,
                Value<Uint8List?> vec = const Value.absent(),
                Value<double> scale = const Value.absent(),
                required int scannedMs,
                Value<bool> shipped = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MlClipsCompanion.insert(
                fileId: fileId,
                version: version,
                vec: vec,
                scale: scale,
                scannedMs: scannedMs,
                shipped: shipped,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MlClipsTable, MlClipRow>(table),
                  BaseReferences<_$LibraryDb, $MlClipsTable, MlClipRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MlClipsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDb,
      $MlClipsTable,
      MlClipRow,
      $$MlClipsTableFilterComposer,
      $$MlClipsTableOrderingComposer,
      $$MlClipsTableAnnotationComposer,
      $$MlClipsTableCreateCompanionBuilder,
      $$MlClipsTableUpdateCompanionBuilder,
      (MlClipRow, BaseReferences<_$LibraryDb, $MlClipsTable, MlClipRow>),
      MlClipRow,
      PrefetchHooks Function()
    >;
typedef $$FileStoresTableCreateCompanionBuilder = FileStoresCompanion Function({
  required String fileId,
  required String storeId,
  required bool present,
  Value<String> hlc,
  Value<int> rowid,
});
typedef $$FileStoresTableUpdateCompanionBuilder = FileStoresCompanion Function({
  Value<String> fileId,
  Value<String> storeId,
  Value<bool> present,
  Value<String> hlc,
  Value<int> rowid,
});

class $$FileStoresTableFilterComposer
    extends Composer<_$LibraryDb, $FileStoresTable> {
  $$FileStoresTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get storeId => $composableBuilder(
    column: $table.storeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get present => $composableBuilder(
    column: $table.present,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FileStoresTableOrderingComposer
    extends Composer<_$LibraryDb, $FileStoresTable> {
  $$FileStoresTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get storeId => $composableBuilder(
    column: $table.storeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get present => $composableBuilder(
    column: $table.present,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FileStoresTableAnnotationComposer
    extends Composer<_$LibraryDb, $FileStoresTable> {
  $$FileStoresTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get fileId =>
      $composableBuilder(column: $table.fileId, builder: (column) => column);

  GeneratedColumn<String> get storeId =>
      $composableBuilder(column: $table.storeId, builder: (column) => column);

  GeneratedColumn<bool> get present =>
      $composableBuilder(column: $table.present, builder: (column) => column);

  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);
}

class $$FileStoresTableTableManager
    extends
        RootTableManager<
          _$LibraryDb,
          $FileStoresTable,
          FileStoreRow,
          $$FileStoresTableFilterComposer,
          $$FileStoresTableOrderingComposer,
          $$FileStoresTableAnnotationComposer,
          $$FileStoresTableCreateCompanionBuilder,
          $$FileStoresTableUpdateCompanionBuilder,
          (
            FileStoreRow,
            BaseReferences<_$LibraryDb, $FileStoresTable, FileStoreRow>,
          ),
          FileStoreRow,
          PrefetchHooks Function()
        > {
  $$FileStoresTableTableManager(_$LibraryDb db, $FileStoresTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FileStoresTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FileStoresTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FileStoresTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> fileId = const Value.absent(),
                Value<String> storeId = const Value.absent(),
                Value<bool> present = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FileStoresCompanion(
                fileId: fileId,
                storeId: storeId,
                present: present,
                hlc: hlc,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String fileId,
                required String storeId,
                required bool present,
                Value<String> hlc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FileStoresCompanion.insert(
                fileId: fileId,
                storeId: storeId,
                present: present,
                hlc: hlc,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FileStoresTable, FileStoreRow>(table),
                  BaseReferences<_$LibraryDb, $FileStoresTable, FileStoreRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FileStoresTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDb,
      $FileStoresTable,
      FileStoreRow,
      $$FileStoresTableFilterComposer,
      $$FileStoresTableOrderingComposer,
      $$FileStoresTableAnnotationComposer,
      $$FileStoresTableCreateCompanionBuilder,
      $$FileStoresTableUpdateCompanionBuilder,
      (
        FileStoreRow,
        BaseReferences<_$LibraryDb, $FileStoresTable, FileStoreRow>,
      ),
      FileStoreRow,
      PrefetchHooks Function()
    >;
typedef $$PlacementRulesTableCreateCompanionBuilder =
    PlacementRulesCompanion Function({
      required String scope,
      required String targetId,
      Value<String> stores,
      Value<String> hlc,
      Value<int> rowid,
    });
typedef $$PlacementRulesTableUpdateCompanionBuilder =
    PlacementRulesCompanion Function({
      Value<String> scope,
      Value<String> targetId,
      Value<String> stores,
      Value<String> hlc,
      Value<int> rowid,
    });

class $$PlacementRulesTableFilterComposer
    extends Composer<_$LibraryDb, $PlacementRulesTable> {
  $$PlacementRulesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetId => $composableBuilder(
    column: $table.targetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stores => $composableBuilder(
    column: $table.stores,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PlacementRulesTableOrderingComposer
    extends Composer<_$LibraryDb, $PlacementRulesTable> {
  $$PlacementRulesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetId => $composableBuilder(
    column: $table.targetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stores => $composableBuilder(
    column: $table.stores,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PlacementRulesTableAnnotationComposer
    extends Composer<_$LibraryDb, $PlacementRulesTable> {
  $$PlacementRulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => column);

  GeneratedColumn<String> get targetId =>
      $composableBuilder(column: $table.targetId, builder: (column) => column);

  GeneratedColumn<String> get stores =>
      $composableBuilder(column: $table.stores, builder: (column) => column);

  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);
}

class $$PlacementRulesTableTableManager
    extends
        RootTableManager<
          _$LibraryDb,
          $PlacementRulesTable,
          PlacementRuleRow,
          $$PlacementRulesTableFilterComposer,
          $$PlacementRulesTableOrderingComposer,
          $$PlacementRulesTableAnnotationComposer,
          $$PlacementRulesTableCreateCompanionBuilder,
          $$PlacementRulesTableUpdateCompanionBuilder,
          (
            PlacementRuleRow,
            BaseReferences<_$LibraryDb, $PlacementRulesTable, PlacementRuleRow>,
          ),
          PlacementRuleRow,
          PrefetchHooks Function()
        > {
  $$PlacementRulesTableTableManager(_$LibraryDb db, $PlacementRulesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlacementRulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlacementRulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlacementRulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> scope = const Value.absent(),
                Value<String> targetId = const Value.absent(),
                Value<String> stores = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlacementRulesCompanion(
                scope: scope,
                targetId: targetId,
                stores: stores,
                hlc: hlc,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String scope,
                required String targetId,
                Value<String> stores = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlacementRulesCompanion.insert(
                scope: scope,
                targetId: targetId,
                stores: stores,
                hlc: hlc,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PlacementRulesTable, PlacementRuleRow>(table),
                  BaseReferences<
                    _$LibraryDb,
                    $PlacementRulesTable,
                    PlacementRuleRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PlacementRulesTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDb,
      $PlacementRulesTable,
      PlacementRuleRow,
      $$PlacementRulesTableFilterComposer,
      $$PlacementRulesTableOrderingComposer,
      $$PlacementRulesTableAnnotationComposer,
      $$PlacementRulesTableCreateCompanionBuilder,
      $$PlacementRulesTableUpdateCompanionBuilder,
      (
        PlacementRuleRow,
        BaseReferences<_$LibraryDb, $PlacementRulesTable, PlacementRuleRow>,
      ),
      PlacementRuleRow,
      PrefetchHooks Function()
    >;
typedef $$DeletedContentsTableCreateCompanionBuilder =
    DeletedContentsCompanion Function({
      required String fingerprint,
      required bool deleted,
      Value<String> hlc,
      Value<int> rowid,
    });
typedef $$DeletedContentsTableUpdateCompanionBuilder =
    DeletedContentsCompanion Function({
      Value<String> fingerprint,
      Value<bool> deleted,
      Value<String> hlc,
      Value<int> rowid,
    });

class $$DeletedContentsTableFilterComposer
    extends Composer<_$LibraryDb, $DeletedContentsTable> {
  $$DeletedContentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get fingerprint => $composableBuilder(
    column: $table.fingerprint,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DeletedContentsTableOrderingComposer
    extends Composer<_$LibraryDb, $DeletedContentsTable> {
  $$DeletedContentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get fingerprint => $composableBuilder(
    column: $table.fingerprint,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DeletedContentsTableAnnotationComposer
    extends Composer<_$LibraryDb, $DeletedContentsTable> {
  $$DeletedContentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get fingerprint => $composableBuilder(
    column: $table.fingerprint,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);
}

class $$DeletedContentsTableTableManager
    extends
        RootTableManager<
          _$LibraryDb,
          $DeletedContentsTable,
          DeletedContentRow,
          $$DeletedContentsTableFilterComposer,
          $$DeletedContentsTableOrderingComposer,
          $$DeletedContentsTableAnnotationComposer,
          $$DeletedContentsTableCreateCompanionBuilder,
          $$DeletedContentsTableUpdateCompanionBuilder,
          (
            DeletedContentRow,
            BaseReferences<
              _$LibraryDb,
              $DeletedContentsTable,
              DeletedContentRow
            >,
          ),
          DeletedContentRow,
          PrefetchHooks Function()
        > {
  $$DeletedContentsTableTableManager(
    _$LibraryDb db,
    $DeletedContentsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DeletedContentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DeletedContentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DeletedContentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> fingerprint = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DeletedContentsCompanion(
                fingerprint: fingerprint,
                deleted: deleted,
                hlc: hlc,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String fingerprint,
                required bool deleted,
                Value<String> hlc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DeletedContentsCompanion.insert(
                fingerprint: fingerprint,
                deleted: deleted,
                hlc: hlc,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DeletedContentsTable, DeletedContentRow>(table),
                  BaseReferences<
                    _$LibraryDb,
                    $DeletedContentsTable,
                    DeletedContentRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DeletedContentsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDb,
      $DeletedContentsTable,
      DeletedContentRow,
      $$DeletedContentsTableFilterComposer,
      $$DeletedContentsTableOrderingComposer,
      $$DeletedContentsTableAnnotationComposer,
      $$DeletedContentsTableCreateCompanionBuilder,
      $$DeletedContentsTableUpdateCompanionBuilder,
      (
        DeletedContentRow,
        BaseReferences<_$LibraryDb, $DeletedContentsTable, DeletedContentRow>,
      ),
      DeletedContentRow,
      PrefetchHooks Function()
    >;
typedef $$LeavingCopiesTableCreateCompanionBuilder =
    LeavingCopiesCompanion Function({
      required String fileId,
      required String storeId,
      Value<int?> sinceMs,
      Value<String> hlc,
      Value<int> rowid,
    });
typedef $$LeavingCopiesTableUpdateCompanionBuilder =
    LeavingCopiesCompanion Function({
      Value<String> fileId,
      Value<String> storeId,
      Value<int?> sinceMs,
      Value<String> hlc,
      Value<int> rowid,
    });

class $$LeavingCopiesTableFilterComposer
    extends Composer<_$LibraryDb, $LeavingCopiesTable> {
  $$LeavingCopiesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get storeId => $composableBuilder(
    column: $table.storeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sinceMs => $composableBuilder(
    column: $table.sinceMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LeavingCopiesTableOrderingComposer
    extends Composer<_$LibraryDb, $LeavingCopiesTable> {
  $$LeavingCopiesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get storeId => $composableBuilder(
    column: $table.storeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sinceMs => $composableBuilder(
    column: $table.sinceMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LeavingCopiesTableAnnotationComposer
    extends Composer<_$LibraryDb, $LeavingCopiesTable> {
  $$LeavingCopiesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get fileId =>
      $composableBuilder(column: $table.fileId, builder: (column) => column);

  GeneratedColumn<String> get storeId =>
      $composableBuilder(column: $table.storeId, builder: (column) => column);

  GeneratedColumn<int> get sinceMs =>
      $composableBuilder(column: $table.sinceMs, builder: (column) => column);

  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);
}

class $$LeavingCopiesTableTableManager
    extends
        RootTableManager<
          _$LibraryDb,
          $LeavingCopiesTable,
          LeavingCopyRow,
          $$LeavingCopiesTableFilterComposer,
          $$LeavingCopiesTableOrderingComposer,
          $$LeavingCopiesTableAnnotationComposer,
          $$LeavingCopiesTableCreateCompanionBuilder,
          $$LeavingCopiesTableUpdateCompanionBuilder,
          (
            LeavingCopyRow,
            BaseReferences<_$LibraryDb, $LeavingCopiesTable, LeavingCopyRow>,
          ),
          LeavingCopyRow,
          PrefetchHooks Function()
        > {
  $$LeavingCopiesTableTableManager(_$LibraryDb db, $LeavingCopiesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LeavingCopiesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LeavingCopiesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LeavingCopiesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> fileId = const Value.absent(),
                Value<String> storeId = const Value.absent(),
                Value<int?> sinceMs = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LeavingCopiesCompanion(
                fileId: fileId,
                storeId: storeId,
                sinceMs: sinceMs,
                hlc: hlc,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String fileId,
                required String storeId,
                Value<int?> sinceMs = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LeavingCopiesCompanion.insert(
                fileId: fileId,
                storeId: storeId,
                sinceMs: sinceMs,
                hlc: hlc,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LeavingCopiesTable, LeavingCopyRow>(table),
                  BaseReferences<
                    _$LibraryDb,
                    $LeavingCopiesTable,
                    LeavingCopyRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LeavingCopiesTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDb,
      $LeavingCopiesTable,
      LeavingCopyRow,
      $$LeavingCopiesTableFilterComposer,
      $$LeavingCopiesTableOrderingComposer,
      $$LeavingCopiesTableAnnotationComposer,
      $$LeavingCopiesTableCreateCompanionBuilder,
      $$LeavingCopiesTableUpdateCompanionBuilder,
      (
        LeavingCopyRow,
        BaseReferences<_$LibraryDb, $LeavingCopiesTable, LeavingCopyRow>,
      ),
      LeavingCopyRow,
      PrefetchHooks Function()
    >;
typedef $$DeviceRevocationsTableCreateCompanionBuilder =
    DeviceRevocationsCompanion Function({
      required String targetId,
      required String revokerId,
      required String hlc,
      required int seenSeq,
      Value<int?> batchSeq,
      Value<String?> targetKey,
      Value<int?> targetSignedFrom,
      Value<int> rowid,
    });
typedef $$DeviceRevocationsTableUpdateCompanionBuilder =
    DeviceRevocationsCompanion Function({
      Value<String> targetId,
      Value<String> revokerId,
      Value<String> hlc,
      Value<int> seenSeq,
      Value<int?> batchSeq,
      Value<String?> targetKey,
      Value<int?> targetSignedFrom,
      Value<int> rowid,
    });

class $$DeviceRevocationsTableFilterComposer
    extends Composer<_$LibraryDb, $DeviceRevocationsTable> {
  $$DeviceRevocationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get targetId => $composableBuilder(
    column: $table.targetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get revokerId => $composableBuilder(
    column: $table.revokerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get seenSeq => $composableBuilder(
    column: $table.seenSeq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get batchSeq => $composableBuilder(
    column: $table.batchSeq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetKey => $composableBuilder(
    column: $table.targetKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get targetSignedFrom => $composableBuilder(
    column: $table.targetSignedFrom,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DeviceRevocationsTableOrderingComposer
    extends Composer<_$LibraryDb, $DeviceRevocationsTable> {
  $$DeviceRevocationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get targetId => $composableBuilder(
    column: $table.targetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get revokerId => $composableBuilder(
    column: $table.revokerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get seenSeq => $composableBuilder(
    column: $table.seenSeq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get batchSeq => $composableBuilder(
    column: $table.batchSeq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetKey => $composableBuilder(
    column: $table.targetKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get targetSignedFrom => $composableBuilder(
    column: $table.targetSignedFrom,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DeviceRevocationsTableAnnotationComposer
    extends Composer<_$LibraryDb, $DeviceRevocationsTable> {
  $$DeviceRevocationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get targetId =>
      $composableBuilder(column: $table.targetId, builder: (column) => column);

  GeneratedColumn<String> get revokerId =>
      $composableBuilder(column: $table.revokerId, builder: (column) => column);

  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);

  GeneratedColumn<int> get seenSeq =>
      $composableBuilder(column: $table.seenSeq, builder: (column) => column);

  GeneratedColumn<int> get batchSeq =>
      $composableBuilder(column: $table.batchSeq, builder: (column) => column);

  GeneratedColumn<String> get targetKey =>
      $composableBuilder(column: $table.targetKey, builder: (column) => column);

  GeneratedColumn<int> get targetSignedFrom => $composableBuilder(
    column: $table.targetSignedFrom,
    builder: (column) => column,
  );
}

class $$DeviceRevocationsTableTableManager
    extends
        RootTableManager<
          _$LibraryDb,
          $DeviceRevocationsTable,
          DeviceRevocationRow,
          $$DeviceRevocationsTableFilterComposer,
          $$DeviceRevocationsTableOrderingComposer,
          $$DeviceRevocationsTableAnnotationComposer,
          $$DeviceRevocationsTableCreateCompanionBuilder,
          $$DeviceRevocationsTableUpdateCompanionBuilder,
          (
            DeviceRevocationRow,
            BaseReferences<
              _$LibraryDb,
              $DeviceRevocationsTable,
              DeviceRevocationRow
            >,
          ),
          DeviceRevocationRow,
          PrefetchHooks Function()
        > {
  $$DeviceRevocationsTableTableManager(
    _$LibraryDb db,
    $DeviceRevocationsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DeviceRevocationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DeviceRevocationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DeviceRevocationsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> targetId = const Value.absent(),
                Value<String> revokerId = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<int> seenSeq = const Value.absent(),
                Value<int?> batchSeq = const Value.absent(),
                Value<String?> targetKey = const Value.absent(),
                Value<int?> targetSignedFrom = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DeviceRevocationsCompanion(
                targetId: targetId,
                revokerId: revokerId,
                hlc: hlc,
                seenSeq: seenSeq,
                batchSeq: batchSeq,
                targetKey: targetKey,
                targetSignedFrom: targetSignedFrom,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String targetId,
                required String revokerId,
                required String hlc,
                required int seenSeq,
                Value<int?> batchSeq = const Value.absent(),
                Value<String?> targetKey = const Value.absent(),
                Value<int?> targetSignedFrom = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DeviceRevocationsCompanion.insert(
                targetId: targetId,
                revokerId: revokerId,
                hlc: hlc,
                seenSeq: seenSeq,
                batchSeq: batchSeq,
                targetKey: targetKey,
                targetSignedFrom: targetSignedFrom,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DeviceRevocationsTable, DeviceRevocationRow>(
                    table,
                  ),
                  BaseReferences<
                    _$LibraryDb,
                    $DeviceRevocationsTable,
                    DeviceRevocationRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DeviceRevocationsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDb,
      $DeviceRevocationsTable,
      DeviceRevocationRow,
      $$DeviceRevocationsTableFilterComposer,
      $$DeviceRevocationsTableOrderingComposer,
      $$DeviceRevocationsTableAnnotationComposer,
      $$DeviceRevocationsTableCreateCompanionBuilder,
      $$DeviceRevocationsTableUpdateCompanionBuilder,
      (
        DeviceRevocationRow,
        BaseReferences<
          _$LibraryDb,
          $DeviceRevocationsTable,
          DeviceRevocationRow
        >,
      ),
      DeviceRevocationRow,
      PrefetchHooks Function()
    >;

class $LibraryDbManager {
  final _$LibraryDb _db;
  $LibraryDbManager(this._db);
  $$FilesTableTableManager get files =>
      $$FilesTableTableManager(_db, _db.files);
  $$CollectionsTableTableManager get collections =>
      $$CollectionsTableTableManager(_db, _db.collections);
  $$FileCollectionsTableTableManager get fileCollections =>
      $$FileCollectionsTableTableManager(_db, _db.fileCollections);
  $$DevicesTableTableManager get devices =>
      $$DevicesTableTableManager(_db, _db.devices);
  $$SyncCursorsTableTableManager get syncCursors =>
      $$SyncCursorsTableTableManager(_db, _db.syncCursors);
  $$OutboxTableTableManager get outbox =>
      $$OutboxTableTableManager(_db, _db.outbox);
  $$KvTableTableManager get kv => $$KvTableTableManager(_db, _db.kv);
  $$UploadQueueTableTableManager get uploadQueue =>
      $$UploadQueueTableTableManager(_db, _db.uploadQueue);
  $$SourceItemsTableTableManager get sourceItems =>
      $$SourceItemsTableTableManager(_db, _db.sourceItems);
  $$ThumbCacheTableTableManager get thumbCache =>
      $$ThumbCacheTableTableManager(_db, _db.thumbCache);
  $$UnknownOpsTableTableManager get unknownOps =>
      $$UnknownOpsTableTableManager(_db, _db.unknownOps);
  $$LibrarySettingRowsTableTableManager get librarySettingRows =>
      $$LibrarySettingRowsTableTableManager(_db, _db.librarySettingRows);
  $$FacesTableTableManager get faces =>
      $$FacesTableTableManager(_db, _db.faces);
  $$FaceScansTableTableManager get faceScans =>
      $$FaceScansTableTableManager(_db, _db.faceScans);
  $$MlShardsTableTableManager get mlShards =>
      $$MlShardsTableTableManager(_db, _db.mlShards);
  $$MlTextsTableTableManager get mlTexts =>
      $$MlTextsTableTableManager(_db, _db.mlTexts);
  $$PersonsTableTableManager get persons =>
      $$PersonsTableTableManager(_db, _db.persons);
  $$FaceAssignmentsTableTableManager get faceAssignments =>
      $$FaceAssignmentsTableTableManager(_db, _db.faceAssignments);
  $$NearHashesTableTableManager get nearHashes =>
      $$NearHashesTableTableManager(_db, _db.nearHashes);
  $$NearDismissalsTableTableManager get nearDismissals =>
      $$NearDismissalsTableTableManager(_db, _db.nearDismissals);
  $$ThumbPackEntriesTableTableManager get thumbPackEntries =>
      $$ThumbPackEntriesTableTableManager(_db, _db.thumbPackEntries);
  $$ThumbPackIndexesTableTableManager get thumbPackIndexes =>
      $$ThumbPackIndexesTableTableManager(_db, _db.thumbPackIndexes);
  $$UploadOperationsTableTableManager get uploadOperations =>
      $$UploadOperationsTableTableManager(_db, _db.uploadOperations);
  $$RestoreJobsTableTableManager get restoreJobs =>
      $$RestoreJobsTableTableManager(_db, _db.restoreJobs);
  $$RestoreItemsTableTableManager get restoreItems =>
      $$RestoreItemsTableTableManager(_db, _db.restoreItems);
  $$MlClipsTableTableManager get mlClips =>
      $$MlClipsTableTableManager(_db, _db.mlClips);
  $$FileStoresTableTableManager get fileStores =>
      $$FileStoresTableTableManager(_db, _db.fileStores);
  $$PlacementRulesTableTableManager get placementRules =>
      $$PlacementRulesTableTableManager(_db, _db.placementRules);
  $$DeletedContentsTableTableManager get deletedContents =>
      $$DeletedContentsTableTableManager(_db, _db.deletedContents);
  $$LeavingCopiesTableTableManager get leavingCopies =>
      $$LeavingCopiesTableTableManager(_db, _db.leavingCopies);
  $$DeviceRevocationsTableTableManager get deviceRevocations =>
      $$DeviceRevocationsTableTableManager(_db, _db.deviceRevocations);
}
