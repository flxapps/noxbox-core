/// Keys in a file's metadata `ext` that join the files of one capture: a Live
/// Photo's still and clip, an edit and the original under it.
abstract final class PairKeys {
  static const id = 'livePairId';
  static const role = 'pairRole';
}

/// Values of [PairKeys.role]. A file with any role, also one this build has
/// not heard of, shows only through the file it belongs to; that file carries
/// the id and no role.
abstract final class PairRole {
  static const clip = 'clip';
  static const original = 'original';

  /// The photo with its blur fixed at the strength chosen, shown everywhere
  /// in place of the file it belongs to.
  static const fixed = 'fixed';

  /// The same fix at full strength, kept so the strength can change without
  /// running the models again.
  static const fixFull = 'fixFull';
}

/// When a trash or a delete leaves a file's companions where they are.
enum CompanionKeep {
  /// Companions always go along.
  never,

  /// Another file of the pair is in the library and not in the trash.
  liveOther,

  /// Another file of the pair exists, in the trash or not.
  anyOther,
}

/// The `ext` patch for a stored metadata document that joins it to [pairId].
/// With [role] null an earlier role is dropped, so the file shows on its own.
Map<String, Object?> pairPatch(
  Map<String, dynamic> stored, {
  required String pairId,
  String? role,
}) {
  final ext = stored['ext'];
  return {
    'ext': {
      if (ext is Map) ...ext.cast<String, Object?>(),
      PairKeys.id: pairId,
      PairKeys.role: ?role,
    }..removeWhere((key, _) => key == PairKeys.role && role == null),
  };
}
