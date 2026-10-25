import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/engine/day_times.dart';
import 'package:prayertimes/core/engine/hijri.dart';
import 'package:prayertimes/core/status.dart';
import 'package:prayertimes/core/tracker/tracker.dart';
import 'package:prayertimes/core/engine/prayer.dart';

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

  test('an ended prayer with no mark counts as missed on a tracked day, not before tracking began', () {
    List<TrackerDay> days(CivilDate? since) => trackerDays(
          from: today,
          to: today,
          today: today.addDays(1),
          marks: const {'2026-10-09/fajr': 'ontime', '2026-10-09/dhuhr': 'jamaat', '2026-10-09/asr': 'jamaat'},
          since: since,
        );
    expect(statusCounts(days(today))[Status.missed], 2, reason: 'Maghrib and Isha were never marked');
    expect(statusCounts(days(null))[Status.missed], 0);
  });

  test('counted days and the full-day streak: today joins only once all five are prayed', () {
    const all = {'fajr': 'jamaat', 'dhuhr': 'ontime', 'asr': 'jamaat', 'maghrib': 'jamaat', 'isha': 'late'};
    final marks = {
      for (final d in ['2026-10-06', '2026-10-07', '2026-10-08'])
        for (final e in all.entries) '$d/${e.key}': e.value,
      '2026-10-09/fajr': 'jamaat',
    };
    final days = trackerDays(from: const CivilDate(2026, 10, 2), to: today, today: today, marks: marks);
    final counted = countedDays(days, today);
    expect(counted.last.date, const CivilDate(2026, 10, 8), reason: 'today has one of five');
    expect(fullDayStreak(counted), 3);
    final done = trackerDays(from: const CivilDate(2026, 10, 2), to: today, today: today, marks: {
      ...marks,
      for (final e in all.entries) '2026-10-09/${e.key}': e.value,
    });
    expect(fullDayStreak(countedDays(done, today)), 4);
  });

  test('Hijri month range: Rabi al-Thani 1448 is 14 Sep to 12 Oct 2026 (Calendar board)', () {
    final m = hijriMonthOf(today, const PakistanHijri());
    expect(m.first, const CivilDate(2026, 9, 14));
    expect(m.last, const CivilDate(2026, 10, 12));
    expect(m.hijri.day, 1);
  });

  test('year stats by month and by prayer', () {
    final y = yearStats(2026, const {
      '2026-01-03/fajr': 'jamaat',
      '2026-01-03/dhuhr': 'ontime',
      '2026-01-04/fajr': 'late',
      '2026-02-01/isha': 'missed',
      '2025-12-31/isha': 'jamaat', // another year: ignored
      '2026-02-01/asr': 'madeup',
    });
    expect(y.all.total, 5);
    expect(y.months[0].jamaat, 1);
    expect(y.months[0].inTime, 2);
    expect(y.months[0].total, 3);
    expect(y.months[1].missed, 1);
    expect(y.months[1].madeUp, 1);
    expect(y.prayers[0].total, 2); // fajr
    expect(y.prayers[0].share(y.prayers[0].jamaat), 0.5);
    expect(const StatusTally().share(0), 0);
  });

  test('year stats count unmarked past prayers as missed from the day tracking began, not today or before', () {
    final y = yearStats(
      2026,
      const {
        '2026-01-03/fajr': 'jamaat',
        '2026-01-04/fajr': 'madeup',
        '2026-01-04/dhuhr': 'none', // a removed mark is unmarked
        '2026-01-05/fajr': 'ontime', // today: its other four are still to come
      },
      since: const CivilDate(2026, 1, 3),
      today: const CivilDate(2026, 1, 5),
    );
    // Jan 3: four unmarked; Jan 4: four unmarked (the removed mark is one of them); Jan 5 (today) adds nothing.
    expect(y.all.missed, 8);
    expect(y.months[0].missed, 8);
    expect(y.prayers[1].missed, 2, reason: 'dhuhr on the 3rd and the 4th');
    expect(y.all.total, 3 + 8);
    // With a clock for today: Fajr's time is over, the prayer on now (dhuhr) and the rest are not.
    final live = yearStats(
      2026,
      const {'2026-01-05/isha': 'ontime'},
      since: const CivilDate(2026, 1, 5),
      today: const CivilDate(2026, 1, 5),
      over: (d, p) => p == Prayer.fajr,
    );
    expect(live.all.missed, 1);
    expect(live.prayers[0].missed, 1);
    // Nothing before tracking began and nothing without a start.
    expect(yearStats(2026, const {'2026-01-03/fajr': 'jamaat'}, since: const CivilDate(2026, 1, 3), today: const CivilDate(2026, 1, 3)).all.missed, 0);
    expect(yearStats(2026, const {'2026-01-03/fajr': 'jamaat'}).all.missed, 0);
  });
}
