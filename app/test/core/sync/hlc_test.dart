import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/sync/hlc.dart';

void main() {
  group('Hlc', () {
    test('at is fixed width and round-trips', () {
      final h = Hlc(DateTime.utc(2026, 10, 9, 10, 58).millisecondsSinceEpoch, 3, 'phone-7f3a');
      expect(h.at, '2026-10-09T10:58:00.000Z-0003');
      expect(Hlc.tryParseAt(h.at, 'phone-7f3a'), h);
      expect(Hlc.parse(h.encoded), h);
    });

    test('orders by wall, counter, then device', () {
      const a = Hlc(1000, 0, 'phone-b');
      const b = Hlc(1000, 1, 'phone-a');
      const c = Hlc(1000, 1, 'phone-b');
      const d = Hlc(1001, 0, 'mac');
      final sorted = [d, c, a, b]..sort();
      expect(sorted, [a, b, c, d]);
      // String order of the stored form agrees.
      final enc = [d, c, a, b].map((h) => h.encoded).toList()..sort();
      expect(enc, [a, b, c, d].map((h) => h.encoded).toList());
    });

    test('rejects malformed stamps', () {
      expect(Hlc.tryParseAt('2026-10-09T10:58:00Z', 'x'), isNull);
      expect(Hlc.tryParseAt('2026-10-09T10:58:00.000Z-0001', ''), isNull);
      expect(Hlc.tryParseAt('2026-10-09T10:58:00.000Z-0001', 'a|b'), isNull);
    });
  });

  group('HlcClock', () {
    test('never runs backwards when the wall clock does', () {
      var now = 5000;
      final clock = HlcClock('phone-1', physical: () => now);
      final t1 = clock.tick();
      now = 4000;
      final t2 = clock.tick();
      expect(t2 > t1, isTrue);
      expect(t2.wall, 5000);
      expect(t2.counter, 1);
    });

    test('moves past a newer remote stamp', () {
      const now = 5000;
      final clock = HlcClock('phone-1', physical: () => now);
      expect(clock.receive(const Hlc(9000, 4, 'mac')), isTrue);
      final t = clock.tick();
      expect(t > const Hlc(9000, 4, 'mac'), isTrue);
    });

    test('refuses a remote stamp more than a day ahead', () {
      const now = 5000;
      final clock = HlcClock('phone-1', physical: () => now);
      final ahead = now + const Duration(days: 1, minutes: 1).inMilliseconds;
      expect(clock.receive(Hlc(ahead, 0, 'mac')), isFalse);
      expect(clock.tick().wall, now);
    });
  });
}
