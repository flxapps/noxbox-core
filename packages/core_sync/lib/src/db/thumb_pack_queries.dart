import 'dart:math' as math;

import 'package:drift/drift.dart';

import 'library_db.dart';
import 'media_rule.dart';

/// A file the pack builder may take, with what the plan needs to place it.
class PackCandidate {
  const PackCandidate({
    required this.fileId,
    required this.captureMs,
    required this.tzOffsetMin,
    required this.thumbBytes,
  });

  final String fileId;
  final int? captureMs;
  final int? tzOffsetMin;

  /// From the file's row; 0 when it does not say.
  final int thumbBytes;
}

/// One thumbnail's place in a pack.
class PackSlotRow {
  const PackSlotRow(this.fileId, this.byteOffset, this.byteLength);

  final String fileId;
  final int byteOffset;
  final int byteLength;
}

extension ThumbPackQueries on LibraryDb {
  Future<List<ThumbPackEntryRow>> allThumbPackEntries() =>
      select(thumbPackEntries).get();

  /// Every index dealt with, id to whether it was usable.
  Future<Map<String, bool>> thumbPackIndexRows() async => {
    for (final r in await select(thumbPackIndexes).get()) r.id: r.usable,
  };

  Future<void> rememberThumbPackIndex(String id, {required bool usable}) =>
      into(thumbPackIndexes).insert(
        ThumbPackIndexesCompanion.insert(id: id, usable: usable),
        mode: InsertMode.insertOrReplace,
      );

  /// Records what one index says. Entries of [replaces] go, and those indexes
  /// count as dealt with even if a listing still shows them. A file two packs
  /// hold stays with the smaller pack id, so devices that apply the two indexes
  /// in a different order end up agreeing.
  Future<void> applyThumbPackIndex(
    String id, {
    required List<String> replaces,
    required List<PackSlotRow> slots,
  }) => transaction(() async {
    await batch((b) {
      for (final old in replaces) {
        b.deleteWhere(thumbPackEntries, (e) => e.packId.equals(old));
        b.insert(
          thumbPackIndexes,
          ThumbPackIndexesCompanion.insert(id: old, usable: true),
          mode: InsertMode.insertOrIgnore,
        );
      }
      b.insert(
        thumbPackIndexes,
        ThumbPackIndexesCompanion.insert(id: id, usable: true),
        mode: InsertMode.insertOrReplace,
      );
      for (final s in slots) {
        b.customStatement(
          'INSERT INTO thumb_pack_entries '
          '(file_id, pack_id, byte_offset, byte_length) VALUES (?, ?, ?, ?) '
          'ON CONFLICT(file_id) DO UPDATE SET pack_id = excluded.pack_id, '
          'byte_offset = excluded.byte_offset, '
          'byte_length = excluded.byte_length '
          'WHERE excluded.pack_id < thumb_pack_entries.pack_id',
          [s.fileId, id, s.byteOffset, s.byteLength],
        );
      }
    });
  });

  /// Forgets indexes the bucket no longer lists, with what they said.
  Future<void> forgetThumbPackIndexes(List<String> ids) =>
      transaction(() async {
        for (var i = 0; i < ids.length; i += 500) {
          final part = ids.sublist(i, math.min(i + 500, ids.length));
          await (delete(
            thumbPackEntries,
          )..where((e) => e.packId.isIn(part))).go();
          await (delete(thumbPackIndexes)..where((x) => x.id.isIn(part))).go();
        }
      });

  Future<void> dropThumbPackEntries(String packId) =>
      (delete(thumbPackEntries)..where((e) => e.packId.equals(packId))).go();

  Future<void> dropThumbPackEntry(String fileId, String packId) => (delete(
    thumbPackEntries,
  )..where((e) => e.fileId.equals(fileId) & e.packId.equals(packId))).go();

  Future<Set<String>> thumbPackIdsInUse() async {
    final rows = await customSelect(
      'SELECT DISTINCT pack_id FROM thumb_pack_entries',
      readsFrom: {thumbPackEntries},
    ).get();
    return {for (final r in rows) r.read<String>('pack_id')};
  }

  /// Complete files in no pack, outside the trash. The hidden half of a pair
  /// never shows in a grid and stays out. So do hidden files, so that reading a
  /// neighbour in a pack does not bring one along.
  Future<List<PackCandidate>> filesToPack() async {
    final rows = await customSelect(
      '''
      SELECT f.id, f.capture_ms, f.tz_offset_min, f.thumb_s_bytes FROM files f
      WHERE f.deleted_hlc IS NULL AND f.trashed_ms IS NULL
        AND f.meta_json IS NOT NULL AND f.created_hlc <> ''
        AND f.pair_role IS NULL AND f.hidden = 0 AND $kMediaOnlySql
        AND NOT EXISTS (
          SELECT 1 FROM thumb_pack_entries e WHERE e.file_id = f.id
        )
      ''',
      readsFrom: {files, thumbPackEntries},
    ).get();
    return [
      for (final r in rows)
        PackCandidate(
          fileId: r.read<String>('id'),
          captureMs: r.readNullable<int>('capture_ms'),
          tzOffsetMin: r.readNullable<int>('tz_offset_min'),
          thumbBytes: r.read<int>('thumb_s_bytes'),
        ),
    ];
  }

  /// Packs that still hold the blob of a tombstoned file. A file without a row
  /// counts as alive: its ops may simply not have arrived here.
  Future<List<String>> thumbPacksHoldingDeleted() async {
    final rows = await customSelect(
      '''
      SELECT DISTINCT e.pack_id FROM thumb_pack_entries e
      JOIN files f ON f.id = e.file_id
      WHERE f.deleted_hlc IS NOT NULL
      ''',
      readsFrom: {files, thumbPackEntries},
    ).get();
    return [for (final r in rows) r.read<String>('pack_id')];
  }

  /// What a rewrite of [packId] keeps, in pack order.
  Future<List<PackSlotRow>> liveSlotsOfThumbPack(String packId) async {
    final rows = await customSelect(
      '''
      SELECT e.file_id, e.byte_offset, e.byte_length
      FROM thumb_pack_entries e
      LEFT JOIN files f ON f.id = e.file_id
      WHERE e.pack_id = ? AND f.deleted_hlc IS NULL
      ORDER BY e.byte_offset
      ''',
      variables: [Variable.withString(packId)],
      readsFrom: {files, thumbPackEntries},
    ).get();
    return [
      for (final r in rows)
        PackSlotRow(
          r.read<String>('file_id'),
          r.read<int>('byte_offset'),
          r.read<int>('byte_length'),
        ),
    ];
  }
}
