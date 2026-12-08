import 'hlc.dart';
import 'library_settings.dart';

/// Outcome of [TrashPurgePolicy.decide]: either a cutoff (files trashed
/// before it may be purged) or a reason why no purge may run now.
class PurgeDecision {
  const PurgeDecision.run(this.cutoffMs) : skipReason = null;
  const PurgeDecision.skip(this.skipReason) : cutoffMs = null;

  final int? cutoffMs;
  final String? skipReason;

  bool get allowed => cutoffMs != null;
}

/// Decides whether the trash may be purged and from which cutoff.
///
/// `trashedMs` is the trashing device's HLC wall time, so a wrong clock on
/// either end can make a purge early: the purging device's clock running
/// ahead, or the trashing device's clock having run behind when it
/// stamped the op. The cutoff is always below "now", so a `trashedMs`
/// stamped in the future never qualifies on its own.
///
/// With a server clock ([serverOffsetMs] known, measured from the storage
/// backend's `Date` header) "now" is the local clock corrected by that
/// offset. A local clock more than [skewLimitMs] off the server is treated
/// as broken and nothing is purged, because an offset that large says the
/// device stamped its own ops with the wrong time too and a purge would be
/// acting on a clock nobody else shares.
///
/// Without a server clock "now" is the local clock alone; a newer HLC from
/// a remote device never moves it, so one device set far ahead cannot
/// empty the trash of the others. The local clock has to agree with the
/// newest timestamp another device produced to within [skewLimitMs] in
/// either direction when such a timestamp exists; other devices that were
/// never heard from block the purge; a single-device library has nothing
/// to compare against and purges on its own clock.
///
/// The retention is the library setting `trash.retentionDays`, passed as
/// [retentionDays] (what `trashRetentionDays(db)` returns, already limited
/// to the allowed values) or as [retentionMs]; without either the default
/// of [defaultRetentionDays] applies.
abstract final class TrashPurgePolicy {
  static const dayMs = 24 * 60 * 60 * 1000;
  static const defaultRetentionDays = LibrarySettings.defaultTrashRetentionDays;
  static const defaultRetentionMs = defaultRetentionDays * dayMs;
  static const defaultSkewLimitMs = dayMs;

  static PurgeDecision decide({
    required int localNowMs,
    required String? newestRemoteHlc,
    required bool otherDevicesExist,
    int? serverOffsetMs,
    int? retentionDays,
    int? retentionMs,
    int skewLimitMs = defaultSkewLimitMs,
  }) {
    assert(
      retentionDays == null || retentionMs == null,
      'retentionDays and retentionMs are two spellings of one value',
    );
    final retention = retentionDays != null
        ? retentionDays * dayMs
        : retentionMs ?? defaultRetentionMs;
    if (serverOffsetMs != null) {
      if (serverOffsetMs.abs() > skewLimitMs) {
        return const PurgeDecision.skip('local clock far off server time');
      }
      return PurgeDecision.run(localNowMs + serverOffsetMs - retention);
    }
    final remote = newestRemoteHlc == null
        ? null
        : Hlc.tryParse(newestRemoteHlc);
    if (remote != null) {
      if (localNowMs - remote.wallMs > skewLimitMs) {
        return const PurgeDecision.skip(
          'local clock ahead of every other device',
        );
      }
      if (remote.wallMs - localNowMs > skewLimitMs) {
        return const PurgeDecision.skip('local clock behind another device');
      }
    } else if (otherDevicesExist) {
      return const PurgeDecision.skip('no timestamp from another device');
    }
    return PurgeDecision.run(localNowMs - retention);
  }
}
