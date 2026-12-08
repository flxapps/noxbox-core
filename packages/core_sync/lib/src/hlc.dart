import 'package:meta/meta.dart';

/// Hybrid logical clock timestamp.
///
/// Packed as `<wallMs 14 digits>-<counter 4 hex>-<nodeId>` so that plain
/// string comparison of packed values equals [compareTo].
@immutable
class Hlc implements Comparable<Hlc> {
  const Hlc(this.wallMs, this.counter, this.nodeId)
    : assert(wallMs >= 0 && wallMs <= maxWallMs),
      assert(counter >= 0 && counter <= maxCounter);

  /// Stand-in used on ops that [HlcClock] has not stamped yet.
  static const placeholder = Hlc(0, 0, '');

  static const maxWallMs = 99999999999999;
  static const maxCounter = 0xffff;

  final int wallMs;
  final int counter;
  final String nodeId;

  String pack() =>
      '${wallMs.toString().padLeft(14, '0')}-'
      '${counter.toRadixString(16).padLeft(4, '0')}-$nodeId';

  static Hlc parse(String packed) {
    final hlc = tryParse(packed);
    if (hlc == null) throw const FormatException('malformed hlc');
    return hlc;
  }

  /// Accepts only the canonical form: `int.tryParse` alone would also take
  /// signs and surrounding whitespace, which pack back to a different string
  /// and so break the "string order is causal order" guarantee.
  static Hlc? tryParse(String packed) {
    if (packed.length < 20 || packed[14] != '-' || packed[19] != '-') {
      return null;
    }
    final wallDigits = packed.substring(0, 14);
    final counterDigits = packed.substring(15, 19);
    if (!isDigits(wallDigits) || !_isHexDigits(counterDigits)) return null;
    return Hlc(
      int.parse(wallDigits),
      int.parse(counterDigits, radix: 16),
      packed.substring(20),
    );
  }

  /// True when [s] is non-empty and consists of ASCII decimal digits only.
  static bool isDigits(String s) {
    if (s.isEmpty) return false;
    for (final c in s.codeUnits) {
      if (c < 0x30 || c > 0x39) return false;
    }
    return true;
  }

  static bool _isHexDigits(String s) {
    if (s.isEmpty) return false;
    for (final c in s.codeUnits) {
      final digit = c >= 0x30 && c <= 0x39;
      final lower = c >= 0x61 && c <= 0x66;
      final upper = c >= 0x41 && c <= 0x46;
      if (!digit && !lower && !upper) return false;
    }
    return true;
  }

  @override
  int compareTo(Hlc other) {
    if (wallMs != other.wallMs) return wallMs.compareTo(other.wallMs);
    if (counter != other.counter) return counter.compareTo(other.counter);
    return nodeId.compareTo(other.nodeId);
  }

  bool operator >(Hlc other) => compareTo(other) > 0;
  bool operator <(Hlc other) => compareTo(other) < 0;

  @override
  bool operator ==(Object other) =>
      other is Hlc &&
      other.wallMs == wallMs &&
      other.counter == counter &&
      other.nodeId == nodeId;

  @override
  int get hashCode => Object.hash(wallMs, counter, nodeId);

  @override
  String toString() => pack();
}

/// Issues strictly increasing [Hlc] values for one node and folds in
/// timestamps seen from other nodes so that later local ticks dominate them.
///
/// A remote node whose wall clock runs far ahead drags every other node's
/// timestamps up to its value: after [observe], [tick] keeps that wall time
/// and advances the counter until the local clock catches up, which for a
/// device years ahead never happens. Sync stays correct (the order is still
/// total and causal) but `wallMs` stops meaning "when" for anything derived
/// from it, such as `trashed_ms`. Nothing is rejected on purpose: refusing a
/// far-ahead timestamp would make that device's edits win every conflict
/// against the edits made after them.
class HlcClock {
  HlcClock(this.nodeId, {int Function()? nowMs})
    : _nowMs = nowMs ?? _systemNowMs;

  static int _systemNowMs() => DateTime.now().millisecondsSinceEpoch;

  final String nodeId;
  final int Function() _nowMs;
  Hlc? _last;

  /// Greatest timestamp issued or observed so far.
  Hlc? get last => _last;

  /// A wall clock that went backwards (NTP step, time zone fix) is handled
  /// like a frozen one: the last wall time is kept and the counter advances.
  /// When the counter would overflow its four hex digits the wall time is
  /// moved forward one millisecond instead, so the result is still greater
  /// than everything issued or observed so far.
  Hlc tick() {
    final now = _nowMs();
    final last = _last;
    var wall = now;
    var counter = 0;
    if (last != null && last.wallMs >= now) {
      wall = last.wallMs;
      counter = last.counter + 1;
      if (counter > Hlc.maxCounter) {
        wall += 1;
        counter = 0;
      }
    }
    final next = Hlc(wall, counter, nodeId);
    _last = next;
    return next;
  }

  void observe(Hlc remote) {
    final last = _last;
    if (last == null || remote > last) _last = remote;
  }
}
