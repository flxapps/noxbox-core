import 'db/library_db.dart';
import 'db/queries.dart';

/// The database already belongs to a different library or device.
///
/// A restored support directory on a new installation, or an onboarding run
/// against another bucket on top of an existing index, would otherwise mix
/// two libraries' rows. The caller decides whether to wipe and rebind.
class IdentityMismatch implements Exception {
  const IdentityMismatch(this.field);

  /// `libraryId` or `deviceId`.
  final String field;

  @override
  String toString() => 'IdentityMismatch($field)';
}

/// Binds a database to one library and one device through two kv rows.
abstract final class LibraryIdentity {
  /// Writes both ids on first use; afterwards every call checks them and
  /// throws [IdentityMismatch] when a stored value differs. A matching
  /// call changes nothing.
  static Future<void> ensure(
    LibraryDb db, {
    required String libraryId,
    required String deviceId,
  }) {
    return db.transaction(() async {
      final storedLibrary = await db.kvGet(KvKeys.libraryId);
      final storedDevice = await db.kvGet(KvKeys.deviceId);
      if (storedLibrary != null && storedLibrary != libraryId) {
        throw const IdentityMismatch('libraryId');
      }
      if (storedDevice != null && storedDevice != deviceId) {
        throw const IdentityMismatch('deviceId');
      }
      if (storedLibrary == null) await db.kvSet(KvKeys.libraryId, libraryId);
      if (storedDevice == null) await db.kvSet(KvKeys.deviceId, deviceId);
    });
  }

  /// Replaces the stored ids. Only for an explicit sign-out or a deliberate
  /// move to another library, after the library tables were cleared.
  static Future<void> rebind(
    LibraryDb db, {
    required String libraryId,
    required String deviceId,
  }) {
    return db.transaction(() async {
      await db.kvDelete(KvKeys.libraryId);
      await db.kvDelete(KvKeys.deviceId);
      await db.kvSet(KvKeys.libraryId, libraryId);
      await db.kvSet(KvKeys.deviceId, deviceId);
    });
  }

  static Future<({String? libraryId, String? deviceId})> read(
    LibraryDb db,
  ) async => (
    libraryId: await db.kvGet(KvKeys.libraryId),
    deviceId: await db.kvGet(KvKeys.deviceId),
  );
}
