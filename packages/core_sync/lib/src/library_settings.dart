import 'db/library_db.dart';
import 'db/queries.dart';

/// Keys of the library-wide settings that `librarySettingUpdated` ops
/// replicate, and the values each key accepts. The op and the table carry
/// plain strings; the typed readers below parse them and fall back to the
/// default on anything they do not recognise.
abstract final class LibrarySettings {
  /// Days a trashed file stays before the automatic purge may delete it,
  /// stored as a decimal string.
  static const trashRetentionDays = 'trash.retentionDays';
  static const defaultTrashRetentionDays = 30;
  static const allowedTrashRetentionDays = [7, 14, 30, 60, 90];
}

/// Parses a stored `trash.retentionDays` value. Anything that is not one of
/// [LibrarySettings.allowedTrashRetentionDays] (missing, garbled, a number
/// outside the list, a value a newer build added) reads as the default, so
/// no stored value can ever make the purge run early.
int parseTrashRetentionDays(String? raw) {
  final days = raw == null ? null : int.tryParse(raw);
  if (days == null ||
      !LibrarySettings.allowedTrashRetentionDays.contains(days)) {
    return LibrarySettings.defaultTrashRetentionDays;
  }
  return days;
}

/// Current trash retention in days; see [parseTrashRetentionDays].
Future<int> trashRetentionDays(LibraryDb db) async => parseTrashRetentionDays(
  await db.librarySetting(LibrarySettings.trashRetentionDays),
);

/// Emits the retention in days now and after every change, each value once.
Stream<int> watchTrashRetentionDays(LibraryDb db) => db
    .watchLibrarySetting(LibrarySettings.trashRetentionDays)
    .map(parseTrashRetentionDays)
    .distinct();
