import 'package:meta/meta.dart';

/// One device removing another for good, as one `deviceRevoked` op or as the
/// notice its author also writes under `devices/revoked/`.
@immutable
class Revocation {
  const Revocation({
    required this.target,
    required this.by,
    required this.hlc,
    required this.seenSeq,
    this.batchSeq,
    this.targetKey,
    this.targetSignedFrom,
  });

  /// The device removed.
  final String target;

  /// The device that removed it: the log the op came from, never a field the
  /// op itself carries.
  final String by;

  /// Packed HLC of the op. Identifies it; decides nothing.
  final String hlc;

  /// The last seq of [target]'s log that [by] had applied when it removed it.
  /// That much of the log stays; nothing after it applies.
  final int seenSeq;

  /// The seq of [by]'s batch that carried the op. Null for a notice, and for
  /// an op a snapshot carried without it, until the batch itself is read.
  final int? batchSeq;

  /// [target]'s public key as [by] had pinned it, base64. A device that never
  /// saw [target]'s record pins this one instead of whatever the record says
  /// by then.
  final String? targetKey;

  /// The first seq [target] signed, as [by] had pinned it with [targetKey].
  final int? targetSignedFrom;

  @override
  bool operator ==(Object other) =>
      other is Revocation &&
      other.target == target &&
      other.by == by &&
      other.hlc == hlc;

  @override
  int get hashCode => Object.hash(target, by, hlc);

  @override
  String toString() =>
      'Revocation($target by $by at $hlc, seen $seenSeq, '
      'batch $batchSeq)';
}

/// Which removals hold and how much of each removed device's log still
/// applies. A pure function of the set of removals, so every device that has
/// read the same ones agrees, whatever order it read them in.
///
/// The rules:
///
/// - A removal by a device that nobody removed holds.
/// - A removal by a removed device holds only when the batch that carried it
///   is within what still applies of that device's log. A notice, which has
///   no place in a log, does not hold then.
/// - Two devices that removed each other, each in a batch the other had not
///   seen, both stay removed. Neither can be told from a device that waited to
///   see its own removal and then lied about what it had seen, so the app does
///   not pick one. A removal by a third device that nobody removed settles it.
/// - What still applies of a removed device's log is the most any of the
///   removals that hold says its author had applied: when two devices remove
///   one at once, nothing either of them took from it is taken back.
/// - A removal counts toward what applies of a log only when it holds without
///   leaning on itself. A device's removal of itself counts for nothing, and
///   neither do removals that hold each other up in a circle: otherwise a
///   removed device would name a later point in its own log and write on.
class RevocationState {
  RevocationState._(this.valid, this.cutoffs, this.targetKeys);

  static final empty = RevocationState._(const {}, const {}, const {});

  /// The removals that hold.
  final Set<Revocation> valid;

  /// Per removed device, the last seq of its log that applies.
  final Map<String, int> cutoffs;

  /// Per removed device, the key and first signed seq its earliest removal
  /// that names a key gives.
  final Map<String, ({String key, int? signedFrom})> targetKeys;

  bool isRevoked(String deviceId) => cutoffs.containsKey(deviceId);

  /// Null for a device nobody removed.
  int? cutoffOf(String deviceId) => cutoffs[deviceId];

  /// The removals of [deviceId] that hold, oldest first.
  List<Revocation> of(String deviceId) => [
    for (final r in valid)
      if (r.target == deviceId) r,
  ]..sort((a, b) => a.hlc.compareTo(b.hlc));

  static RevocationState resolve(Iterable<Revocation> rows) {
    final others = [
      for (final r in rows)
        if (r.target != r.by) r,
    ];
    // A removal known only from its notice has no place in a log, so nothing
    // can say whether its author was still in when it wrote it. It counts only
    // while no removal at all names its author, valid or not.
    final targeted = {for (final r in others) r.target};
    final all = {
      for (final r in others)
        if (r.batchSeq != null || !targeted.contains(r.by)) r,
    };
    if (all.isEmpty) return empty;
    // Whether a removal holds depends on which removals of its author hold,
    // so the answer is closed in on from both sides: [sure] grows from what
    // holds whatever else does, [open] shrinks from everything. Where the two
    // meet, every removal is decided. A circle that leaves some undecided
    // counts as removing, which removes more rather than less, but never
    // moves a cutoff that a decided removal has set.
    var open = all;
    var sure = _grounded(all, open);
    for (var round = 0; round <= all.length + 1; round++) {
      final next = _grounded(all, sure);
      if (_same(next, open)) break;
      open = next;
      sure = _grounded(all, open);
    }
    return _build(sure, open);
  }

  /// The removals that hold when only [assumed] may stand against their
  /// authors: those nothing in [assumed] undoes, and from there every one
  /// whose batch lies within what a removal already held leaves of its
  /// author's log.
  static Set<Revocation> _grounded(
    Set<Revocation> all,
    Set<Revocation> assumed,
  ) {
    final against = <String, List<Revocation>>{};
    for (final o in assumed) {
      (against[o.target] ??= []).add(o);
    }
    final held = <Revocation>{};
    final reach = <String, int>{};
    final grown = <String>[];
    void hold(Revocation r) {
      held.add(r);
      final c = reach[r.target];
      if (c == null || r.seenSeq > c) {
        reach[r.target] = r.seenSeq;
        grown.add(r.target);
      }
    }

    // By author, what does not hold yet, the lowest batch last.
    final waiting = <String, List<Revocation>>{};
    for (final r in all) {
      if (_unopposed(r, against[r.by] ?? const [])) {
        hold(r);
      } else if (r.batchSeq != null) {
        (waiting[r.by] ??= []).add(r);
      }
    }
    for (final list in waiting.values) {
      list.sort((a, b) => b.batchSeq!.compareTo(a.batchSeq!));
    }
    while (grown.isNotEmpty) {
      final device = grown.removeLast();
      final list = waiting[device];
      if (list == null) continue;
      final cutoff = reach[device]!;
      while (list.isNotEmpty && list.last.batchSeq! <= cutoff) {
        hold(list.removeLast());
      }
    }
    return held;
  }

  /// Whether none of [against], removals of [r]'s author, undoes [r]: there
  /// is none, or each is the other half of two devices removing each other in
  /// batches the other had not seen.
  static bool _unopposed(Revocation r, List<Revocation> against) {
    for (final o in against) {
      final b = o.batchSeq;
      if (r.batchSeq == null ||
          o.by != r.target ||
          b == null ||
          b <= r.seenSeq) {
        return false;
      }
    }
    return true;
  }

  static RevocationState _build(Set<Revocation> sure, Set<Revocation> valid) {
    int byHlc(Revocation a, Revocation b) => a.hlc.compareTo(b.hlc);
    final decided = sure.toList()..sort(byHlc);
    final undecided = [
      for (final r in valid)
        if (!sure.contains(r)) r,
    ]..sort(byHlc);
    final cutoffs = <String, int>{};
    final keys = <String, ({String key, int? signedFrom})>{};
    void take(Revocation r, {required bool raises}) {
      final c = cutoffs[r.target];
      if (c == null || raises && r.seenSeq > c) cutoffs[r.target] = r.seenSeq;
      final k = r.targetKey;
      if (k != null && k.isNotEmpty) {
        keys.putIfAbsent(
          r.target,
          () => (key: k, signedFrom: r.targetSignedFrom),
        );
      }
    }

    for (final r in decided) {
      take(r, raises: true);
    }
    final settled = cutoffs.keys.toSet();
    for (final r in undecided) {
      take(r, raises: !settled.contains(r.target));
    }
    return RevocationState._(
      Set.unmodifiable({...sure, ...valid}),
      Map.unmodifiable(cutoffs),
      Map.unmodifiable(keys),
    );
  }

  static bool _same(Set<Revocation> a, Set<Revocation> b) =>
      a.length == b.length && a.containsAll(b);
}
