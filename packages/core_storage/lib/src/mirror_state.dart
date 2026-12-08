import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'object_store.dart';

/// A pass that stopped before it could trust what it saw.
enum MirrorProblem {
  sourceUnreachable,
  sourceNoBundle,
  sourceOtherLibrary,
  sourceBundleUnreadable,
  sourceListingBroken,
  targetUnreachable,
  targetOtherLibrary,
  targetBundleUnreadable,
  targetListingBroken,
  copyFailed,
}

/// Why objects missing from the primary stay on the mirror for now.
enum DeleteHold {
  /// The primary holds no file objects at all. No confirmation lifts this.
  primaryEmpty,

  /// The primary holds less than half of what it held at its largest.
  primaryShrunk,

  /// More is missing from the primary than the floor allows in one go.
  tooMany,

  /// The mirror has op batches past anything the primary ever showed, so
  /// another device writes to it directly, or the primary lost its log's tail.
  foreignWriter,
}

/// A multipart copy under way, enough to continue it after a restart.
class MultipartProgress {
  MultipartProgress({
    required this.uploadId,
    required this.size,
    required this.partSize,
    this.sourceEtag,
    this.refusals = 0,
    List<PartEtag>? parts,
  }) : parts = parts ?? [];

  factory MultipartProgress.fromJson(Map<String, dynamic> json) =>
      MultipartProgress(
        uploadId: json['uploadId'] as String,
        size: (json['size'] as num).toInt(),
        partSize: (json['partSize'] as num).toInt(),
        sourceEtag: json['etag'] as String?,
        refusals: (json['refusals'] as num?)?.toInt() ?? 0,
        parts: [
          for (final p in json['parts'] as List)
            PartEtag.fromJson((p as Map).cast<String, dynamic>()),
        ],
      );

  final String uploadId;
  final int size;
  final int partSize;
  final String? sourceEtag;

  /// Passes in a row whose part or completion the target refused with an
  /// answer that is not about the connection or the credentials.
  int refusals;
  final List<PartEtag> parts;

  Map<String, dynamic> toJson() => {
    'uploadId': uploadId,
    'size': size,
    'partSize': partSize,
    'etag': sourceEtag,
    if (refusals > 0) 'refusals': refusals,
    'parts': [for (final p in parts) p.toJson()],
  };
}

/// What one device remembers about one mirror. Object keys in here are opaque
/// ids, the same ones the provider sees. Losing this file is safe: delete
/// timers start over, an unfinished multipart copy starts over and leaves an
/// upload behind on the provider.
class MirrorState {
  MirrorState();

  factory MirrorState.fromJson(Map<String, dynamic> json) {
    if (json['v'] != formatVersion) {
      throw const FormatException('unsupported mirror state version');
    }
    int count(String key) => (json[key] as num?)?.toInt() ?? 0;
    int? time(String key) => (json[key] as num?)?.toInt();
    return MirrorState()
      ..lastStartedMs = time('lastStartedMs')
      ..lastFinishedMs = time('lastFinishedMs')
      ..lastCompleteMs = time('lastCompleteMs')
      ..lastError = json['lastError'] as String?
      ..problem = _enumByName(MirrorProblem.values, json['problem'])
      ..hold = _enumByName(DeleteHold.values, json['hold'])
      ..heldDeletes = count('heldDeletes')
      ..approvedDeletes = count('approvedDeletes')
      ..sourceObjects = count('sourceObjects')
      ..sourceBytes = count('sourceBytes')
      ..targetObjects = count('targetObjects')
      ..targetBytes = count('targetBytes')
      ..missingObjects = count('missingObjects')
      ..missingBytes = count('missingBytes')
      ..failedObjects = count('failedObjects')
      ..conflicts = count('conflicts')
      ..deletedObjects = count('deletedObjects')
      ..highWaterFileObjects = count('highWaterFileObjects')
      ..pendingDeletes = {
        for (final e in (json['pendingDeletes'] as Map? ?? const {}).entries)
          e.key as String: (e.value as num).toInt(),
      }
      ..sourceTails = {
        for (final e in (json['sourceTails'] as Map? ?? const {}).entries)
          e.key as String: (e.value as num).toInt(),
      }
      ..multipart = {
        for (final e in (json['multipart'] as Map? ?? const {}).entries)
          e.key as String: MultipartProgress.fromJson(
            (e.value as Map).cast<String, dynamic>(),
          ),
      };
  }

  static const formatVersion = 1;

  int? lastStartedMs;
  int? lastFinishedMs;

  /// When a pass last ended with nothing left to copy.
  int? lastCompleteMs;

  /// Short text without object keys.
  String? lastError;
  MirrorProblem? problem;
  DeleteHold? hold;

  /// Objects the [hold] keeps on the mirror.
  int heldDeletes = 0;

  /// Up to this many objects may go although the floor would hold them,
  /// because someone confirmed it. They still wait out the delay.
  int approvedDeletes = 0;

  int sourceObjects = 0;
  int sourceBytes = 0;
  int targetObjects = 0;
  int targetBytes = 0;

  /// Still to copy when the last pass ended.
  int missingObjects = 0;
  int missingBytes = 0;

  /// Objects the last pass tried and could not copy.
  int failedObjects = 0;

  /// Objects that should never change and differ between the two sides. The
  /// mirror keeps its copy.
  int conflicts = 0;

  /// Objects removed from the mirror, ever.
  int deletedObjects = 0;

  /// The most file objects the primary has been seen with.
  int highWaterFileObjects = 0;

  /// Object key to the time a pass first found it gone from the primary.
  Map<String, int> pendingDeletes = {};

  /// Device id to the highest op seq ever seen on the primary.
  Map<String, int> sourceTails = {};

  Map<String, MultipartProgress> multipart = {};

  /// When the first waiting delete comes due, or null with none waiting.
  int? firstDeleteDueMs(int delayMs) {
    if (pendingDeletes.isEmpty) return null;
    var first = pendingDeletes.values.first;
    for (final v in pendingDeletes.values) {
      if (v < first) first = v;
    }
    return first + delayMs;
  }

  Map<String, dynamic> toJson() => {
    'v': formatVersion,
    'lastStartedMs': lastStartedMs,
    'lastFinishedMs': lastFinishedMs,
    'lastCompleteMs': lastCompleteMs,
    'lastError': lastError,
    'problem': problem?.name,
    'hold': hold?.name,
    'heldDeletes': heldDeletes,
    'approvedDeletes': approvedDeletes,
    'sourceObjects': sourceObjects,
    'sourceBytes': sourceBytes,
    'targetObjects': targetObjects,
    'targetBytes': targetBytes,
    'missingObjects': missingObjects,
    'missingBytes': missingBytes,
    'failedObjects': failedObjects,
    'conflicts': conflicts,
    'deletedObjects': deletedObjects,
    'highWaterFileObjects': highWaterFileObjects,
    'pendingDeletes': pendingDeletes,
    'sourceTails': sourceTails,
    'multipart': {for (final e in multipart.entries) e.key: e.value.toJson()},
  };

  static T? _enumByName<T extends Enum>(List<T> values, Object? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return null;
  }
}

/// The state is there and could not be read this time: a full descriptor
/// table, a permission, a disk that answered with an error. A pass that went on
/// with no state would save over the good one.
class MirrorStateUnreadable implements Exception {
  const MirrorStateUnreadable([this.errno]);

  final int? errno;

  @override
  String toString() =>
      'MirrorStateUnreadable${errno == null ? '' : '(errno $errno)'}';
}

abstract interface class MirrorStateStore {
  /// Throws [MirrorStateUnreadable] when a state is there and cannot be read.
  Future<MirrorState> load();
  Future<void> save(MirrorState state);
}

/// Keeps the state in this process only.
class MemoryMirrorStateStore implements MirrorStateStore {
  String? _json;

  @override
  Future<MirrorState> load() async {
    final json = _json;
    if (json == null) return MirrorState();
    return MirrorState.fromJson(jsonDecode(json) as Map<String, dynamic>);
  }

  @override
  Future<void> save(MirrorState state) async {
    _json = jsonEncode(state.toJson());
  }
}

/// One JSON file per mirror, replaced through a temp file and a rename. No file,
/// or one that holds no state this build reads, counts as no state. A file the
/// system will not read is [MirrorStateUnreadable], never no state.
///
/// Saves of one path run one after another, also across instances: a pass
/// saves from each of its copy workers after every part, and two writes through
/// the one temp file would truncate each other and fail the second rename.
class FileMirrorStateStore implements MirrorStateStore {
  FileMirrorStateStore(String path) : _file = File(path);

  final File _file;

  static final _saving = <String, Future<void>>{};

  @override
  Future<MirrorState> load() async {
    final List<int> bytes;
    try {
      bytes = await _file.readAsBytes();
    } on PathNotFoundException {
      return MirrorState();
    } on FileSystemException catch (e) {
      throw MirrorStateUnreadable(e.osError?.errorCode);
    } on IOException {
      throw const MirrorStateUnreadable();
    }
    try {
      final json = jsonDecode(utf8.decode(bytes));
      return MirrorState.fromJson((json as Map).cast<String, dynamic>());
    } on FormatException {
      return MirrorState();
    } on TypeError {
      return MirrorState();
    }
  }

  @override
  Future<void> save(MirrorState state) {
    final path = _file.path;
    final write = (_saving[path] ?? Future<void>.value()).then(
      (_) => _write(state),
    );
    final settled = write.then<void>((_) {}, onError: (Object _) {});
    _saving[path] = settled;
    unawaited(
      settled.then((_) {
        if (identical(_saving[path], settled)) _saving.remove(path);
      }),
    );
    return write;
  }

  /// Encodes [state] as it is when its turn comes.
  Future<void> _write(MirrorState state) async {
    await _file.parent.create(recursive: true);
    final tmp = File('${_file.path}.tmp');
    await tmp.writeAsString(jsonEncode(state.toJson()), flush: true);
    await tmp.rename(_file.path);
  }
}
