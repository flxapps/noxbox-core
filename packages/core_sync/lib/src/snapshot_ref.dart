import 'package:core_storage/core_storage.dart';

import 'hlc.dart';

/// One snapshot under `snapshots/`, named by the packed HLC of the newest op
/// it includes and by the device that wrote it. Two devices can hold the same
/// newest op and different amounts of everything else, so the writer keeps
/// their snapshots from colliding. `~` sorts after the digits, hex and hyphens
/// of an HLC, so plain string order still orders by HLC first.
///
/// Three forms exist, and all stay readable:
///
/// - `snapshots/<hlc>~<writer>/manifest` plus `snapshots/<hlc>~<writer>/<n>`:
///   the write format. The manifest holds the cursors and the chunk count, the
///   chunks hold the rows. It is written last, so its presence says the chunks
///   were uploaded.
/// - `snapshots/<hlc>~<writer>`: one object with everything in it.
/// - `snapshots/<hlc>`: the same without a writer, which is then null.
class SnapshotRef {
  const SnapshotRef({
    required this.key,
    required this.hlc,
    this.writer,
    this.chunked = false,
    this.storedChunks = 0,
  });

  /// The object to read first: the manifest, or the single object.
  final String key;
  final Hlc hlc;
  final String? writer;
  final bool chunked;

  /// Chunk objects the listing found next to the manifest.
  final int storedChunks;

  static const separator = '~';
  static const _manifest = 'manifest';

  /// Null for anything under the prefix that is not the first object of a
  /// snapshot, chunks included.
  static SnapshotRef? parse(String key, {String prefix = 'snapshots/'}) {
    final name = _nameOf(key, prefix);
    if (name == null) return null;
    final rest = key.substring(prefix.length + name.length);
    final chunked = rest == '/$_manifest';
    if (rest.isNotEmpty && !chunked) return null;
    final cut = name.indexOf(separator);
    final hlc = Hlc.tryParse(cut < 0 ? name : name.substring(0, cut));
    if (hlc == null) return null;
    final writer = cut < 0 ? null : name.substring(cut + separator.length);
    if (writer != null && writer.isEmpty) return null;
    return SnapshotRef(key: key, hlc: hlc, writer: writer, chunked: chunked);
  }

  /// Manifest key of the snapshot [writer] writes at [packedHlc].
  static String manifestKeyFor(
    String packedHlc,
    String writer, {
    String prefix = 'snapshots/',
  }) => '$prefix$packedHlc$separator$writer/$_manifest';

  /// Key of chunk [n]; only for a [chunked] snapshot.
  String chunkKey(int n) =>
      '${key.substring(0, key.length - _manifest.length)}$n';

  /// HLC in the name of any object that belongs to a snapshot, or null. Part
  /// of an unfinished upload counts too, which is what lets pruning remove it.
  static Hlc? hlcOfObject(String key, {String prefix = 'snapshots/'}) {
    final name = _nameOf(key, prefix);
    if (name == null) return null;
    final cut = name.indexOf(separator);
    return Hlc.tryParse(cut < 0 ? name : name.substring(0, cut));
  }

  /// The writer in the name of any object that belongs to a snapshot, null
  /// for one without a writer and for anything else.
  static String? writerOfObject(String key, {String prefix = 'snapshots/'}) {
    final name = _nameOf(key, prefix);
    if (name == null) return null;
    final cut = name.indexOf(separator);
    if (cut < 0) return null;
    final writer = name.substring(cut + separator.length);
    return writer.isEmpty ? null : writer;
  }

  /// The path segment after [prefix]. [Hlc.tryParse] takes everything after
  /// the counter as the node id, so writer and chunk have to come off first.
  static String? _nameOf(String key, String prefix) {
    if (!key.startsWith(prefix)) return null;
    final name = key.substring(prefix.length);
    final slash = name.indexOf('/');
    return slash < 0 ? name : name.substring(0, slash);
  }
}

/// Every snapshot in [store], one list per distinct HLC, newest HLC first. A
/// list has more than one entry only when several devices wrote at that HLC;
/// its order is key order, which every device sees alike. A manifest counts
/// even when chunks are missing; [SnapshotRef.storedChunks] tells.
Future<List<List<SnapshotRef>>> listSnapshotsByHlc(
  ObjectStore store, {
  String prefix = 'snapshots/',
}) async {
  final heads = <SnapshotRef>[];
  final chunks = <String, int>{};
  await for (final o in store.listAll(prefix: prefix)) {
    final ref = SnapshotRef.parse(o.key, prefix: prefix);
    if (ref != null) {
      heads.add(ref);
    } else {
      final name = SnapshotRef._nameOf(o.key, prefix)!;
      chunks[name] = (chunks[name] ?? 0) + 1;
    }
  }
  final byHlc = <String, List<SnapshotRef>>{};
  for (final ref in heads) {
    final counted = SnapshotRef(
      key: ref.key,
      hlc: ref.hlc,
      writer: ref.writer,
      chunked: ref.chunked,
      storedChunks: chunks[SnapshotRef._nameOf(ref.key, prefix)] ?? 0,
    );
    (byHlc[ref.hlc.pack()] ??= []).add(counted);
  }
  final groups = byHlc.values.toList()
    ..sort((a, b) => b.first.hlc.compareTo(a.first.hlc));
  for (final group in groups) {
    group.sort((a, b) => a.key.compareTo(b.key));
  }
  return groups;
}

/// Which of two cursor maps saves a bootstrap more replay: more devices first,
/// then more batches in total. Positive when [a] is the more complete.
int compareCursorMaps(Map<String, int> a, Map<String, int> b) {
  final byDevices = a.length.compareTo(b.length);
  if (byDevices != 0) return byDevices;
  int total(Map<String, int> m) => m.values.fold(0, (sum, seq) => sum + seq);
  return total(a).compareTo(total(b));
}

/// Per device, the lowest cursor across [maps]; a device missing from any of
/// them is left out. What holds for every map holds for whichever of them a
/// reader ends up using.
Map<String, int> cursorFloor(List<Map<String, int>> maps) {
  if (maps.isEmpty) return const {};
  final floor = Map<String, int>.of(maps.first);
  for (final map in maps.skip(1)) {
    floor.removeWhere((id, _) => !map.containsKey(id));
    for (final e in floor.entries.toList()) {
      final other = map[e.key]!;
      if (other < e.value) floor[e.key] = other;
    }
  }
  return floor;
}

/// [groups] without the snapshots [writers] wrote, and without groups that
/// leaves empty.
List<List<SnapshotRef>> withoutWriters(
  List<List<SnapshotRef>> groups,
  Set<String> writers,
) {
  if (writers.isEmpty) return groups;
  return [
    for (final group in groups)
      if (group.where((r) => !writers.contains(r.writer)).toList()
          case final kept when kept.isNotEmpty)
        kept,
  ];
}
