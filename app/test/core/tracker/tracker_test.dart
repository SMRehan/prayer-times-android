import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/engine/day_times.dart';
import 'package:prayertimes/core/engine/hijri.dart';
import 'package:prayertimes/core/status.dart';
import 'package:prayertimes/core/tracker/tracker.dart';

void main() {
  const today = CivilDate(2026, 10, 9);

  test('marks, unmarked past prayers and future days', () {
    final days = trackerDays(
      from: const CivilDate(2026, 10, 8),
      to: const CivilDate(2026, 10, 10),
      today: const CivilDate(2026, 10, 9),
      marks: const {'2026-10-08/fajr': 'missed', '2026-10-08/dhuhr': 'jamaat', '2026-10-08/isha': 'madeup'},
      since: const CivilDate(2026, 10, 8),
    );
    expect(days.first.statuses,
        [Status.missed, Status.jamaat, Status.unmarked, Status.unmarked, Status.madeUp]);
    expect(days.first.prayed, 2);
    expect(days.first.zero, isFalse);
    expect(days.last.statuses, everyElement(Status.later));
  });

  test('a day with nothing prayed is a zero day', () {
    final days = trackerDays(
        from: today, to: today, today: const CivilDate(2026, 10, 10), marks: const {'2026-10-09/fajr': 'missed'}, since: today);
    expect(days.single.zero, isTrue);
  });

  test('days before the first mark are not red', () {
    final days = trackerDays(from: today, to: today, today: const CivilDate(2026, 10, 10), marks: const {}, since: today.addDays(1));
    expect(days.single.zero, isFalse);
  });

  test('counts', () {
    final days = trackerDays(
      from: today,
      to: today,
      today: today.addDays(1),
      marks: const {'2026-10-09/fajr': 'ontime', '2026-10-09/dhuhr': 'jamaat', '2026-10-09/asr': 'jamaat'},
    );
    final c = statusCounts(days);
    expect(c[Status.jamaat], 2);
    expect(c[Status.onTime], 1);
    expect(c[Status.missed], 0);
  });

  test('Hijri month range: Rabi al-Thani 1448 is 14 Sep to 12 Oct 2026 (Calendar board)', () {
    final m = hijriMonthOf(today, const PakistanHijri());
    expect(m.first, const CivilDate(2026, 9, 14));
    expect(m.last, const CivilDate(2026, 10, 12));
    expect(m.hijri.day, 1);
  });
}
