import 'package:drift/drift.dart';

import 'library_db.dart';
import 'media_rule.dart';

/// What deleting a set of collections together with their photos comes to.
class AlbumContents {
  const AlbumContents({
    required this.toTrash,
    required this.keptCount,
    required this.bytes,
  });

  final List<String> toTrash;

  /// Photos that stay because another collection still holds them.
  final int keptCount;
  final int bytes;
}

extension AlbumContentsQueries on LibraryDb {
  /// A photo stays when an album outside [doomed] holds it. A source outside
  /// counts only if a source inside held it too: every imported photo sits in
  /// one, so counting it for an album would leave nothing to delete, while the
  /// same photo under a second folder should survive losing the first.
  Future<AlbumContents> albumContents(Set<String> doomed) async {
    if (doomed.isEmpty) {
      return const AlbumContents(toTrash: [], keptCount: 0, bytes: 0);
    }
    final marks = List.filled(doomed.length, '?').join(', ');
    final rows = await customSelect(
      '''
      SELECT m.file_id, m.collection_id, c.kind, f.original_bytes
      FROM file_collections m
      JOIN collections c ON c.id = m.collection_id
      JOIN files f ON f.id = m.file_id
      WHERE m.removed = 0 AND c.deleted_hlc IS NULL AND f.deleted_hlc IS NULL
        AND f.trashed_ms IS NULL AND f.pair_role IS NULL AND $kMediaOnlySql
        AND m.file_id IN (
          SELECT file_id FROM file_collections
          WHERE removed = 0 AND collection_id IN ($marks)
        )
      ''',
      variables: [for (final id in doomed) Variable<String>(id)],
      readsFrom: {fileCollections, collections, files},
    ).get();
    final inSource = <String>{};
    final inAlbumOutside = <String>{};
    final inSourceOutside = <String>{};
    final sizes = <String, int>{};
    for (final r in rows) {
      final file = r.read<String>('file_id');
      final isSource = r.read<String>('kind') == 'source';
      sizes[file] = r.readNullable<int>('original_bytes') ?? 0;
      if (doomed.contains(r.read<String>('collection_id'))) {
        if (isSource) inSource.add(file);
      } else if (isSource) {
        inSourceOutside.add(file);
      } else {
        inAlbumOutside.add(file);
      }
    }
    final toTrash = <String>[];
    var kept = 0;
    var bytes = 0;
    for (final MapEntry(key: file, value: size) in sizes.entries) {
      final stays =
          inAlbumOutside.contains(file) ||
          (inSource.contains(file) && inSourceOutside.contains(file));
      if (stays) {
        kept++;
      } else {
        toTrash.add(file);
        bytes += size;
      }
    }
    return AlbumContents(toTrash: toTrash, keptCount: kept, bytes: bytes);
  }
}
