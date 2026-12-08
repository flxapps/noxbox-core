import 'package:core_sync/core_sync.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  group('Hlc', () {
    test('pack/parse round trip', () {
      final h = Hlc(1700000000123, 0xab, nodeA);
      expect(h.pack(), '01700000000123-00ab-$nodeA');
      expect(Hlc.parse(h.pack()), h);
      expect(Hlc.parse(h.pack()).hashCode, h.hashCode);
      expect(Hlc.tryParse('garbage'), isNull);
      expect(
        () => Hlc.parse('01700000000123_00ab-$nodeA'),
        throwsFormatException,
      );
    });

    test('ordering across wall, counter and node matches string order', () {
      final values = [
        Hlc(10, 0, nodeB),
        Hlc(10, 0, nodeA),
        Hlc(9, 0xffff, nodeC),
        Hlc(10, 1, nodeA),
        Hlc(11, 0, nodeA),
      ];
      final sorted = [...values]..sort();
      expect(sorted, [
        Hlc(9, 0xffff, nodeC),
        Hlc(10, 0, nodeA),
        Hlc(10, 0, nodeB),
        Hlc(10, 1, nodeA),
        Hlc(11, 0, nodeA),
      ]);
      final packed = [for (final v in values) v.pack()]..sort();
      expect(packed, [for (final v in sorted) v.pack()]);
    });
  });

  group('HlcClock', () {
    test('tick is strictly monotonic under a frozen wall clock', () {
      final clock = HlcClock(nodeA, nowMs: () => 5000);
      final a = clock.tick();
      final b = clock.tick();
      final c = clock.tick();
      expect(a, Hlc(5000, 0, nodeA));
      expect(b, Hlc(5000, 1, nodeA));
      expect(c, Hlc(5000, 2, nodeA));
      expect(a < b && b < c, isTrue);
    });

    test('tick follows the wall clock when it advances', () {
      var now = 5000;
      final clock = HlcClock(nodeA, nowMs: () => now);
      clock.tick();
      now = 6000;
      expect(clock.tick(), Hlc(6000, 0, nodeA));
    });

    test('observe moves the clock forward past a remote timestamp', () {
      final clock = HlcClock(nodeA, nowMs: () => 5000);
      clock.tick();
      final remote = Hlc(9000, 3, nodeB);
      clock.observe(remote);
      expect(clock.last, remote);
      final next = clock.tick();
      expect(next, Hlc(9000, 4, nodeA));
      expect(next > remote, isTrue);
      clock.observe(Hlc(100, 0, nodeC));
      expect(clock.last, next);
    });
  });
}
