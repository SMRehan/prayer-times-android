import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/engine/day_times.dart';
import 'package:prayertimes/core/engine/hijri.dart';
import 'package:prayertimes/core/engine/prayer.dart';
import 'package:prayertimes/core/status.dart';
import 'package:prayertimes/core/tracker/status_list.dart';

void main() {
  const today = CivilDate(2026, 10, 9);

  group('weekRange', () {
    test('is exactly 7 days ending today', () {
      final (first, last) = weekRange(today, 0);
      expect(last, today);
      expect(first, const CivilDate(2026, 10, 3));
      expect(first.daysUntil(last) + 1, 7);
    });

    test('earlier pages are the 7 days before, with no gap or overlap', () {
      final (first1, last1) = weekRange(today, 1);
      expect(last1, const CivilDate(2026, 10, 2));
      expect(first1.daysUntil(last1) + 1, 7);
      final (first0, _) = weekRange(today, 0);
      expect(last1.addDays(1), first0);
    });
  });

  group('statusEntries', () {
    test('marks keep their status; late and made up are separate from missed', () {
      final e = statusEntries(
        marks: const {
          '2026-10-08/fajr': 'missed',
          '2026-10-08/dhuhr': 'jamaat',
          '2026-10-08/asr': 'late',
          '2026-10-08/maghrib': 'ontime',
          '2026-10-08/isha': 'madeup',
        },
        from: const CivilDate(2026, 10, 8),
        to: const CivilDate(2026, 10, 8),
        today: today,
        since: const CivilDate(2026, 10, 1),
      );
      expect(e.map((x) => x.status), [Status.missed, Status.jamaat, Status.late, Status.onTime, Status.madeUp]);
      expect(e.every((x) => x.marked), isTrue);
    });

    test('a past prayer with no mark is missed, from the day tracking began', () {
      final e = statusEntries(
        marks: const {'2026-10-08/fajr': 'jamaat'},
        from: const CivilDate(2026, 10, 7),
        to: const CivilDate(2026, 10, 8),
        today: today,
        since: const CivilDate(2026, 10, 8),
      );
      // Oct 7 is before tracking began: nothing. Oct 8: Fajr marked, the other four are missed.
      expect(e.where((x) => x.date == const CivilDate(2026, 10, 7)), isEmpty);
      final missed = e.where((x) => x.status == Status.missed);
      expect(missed.length, 4);
      expect(missed.every((x) => !x.marked), isTrue);
    });

    test('today counts only the prayers whose time is over', () {
      final e = statusEntries(
        marks: const {},
        from: today,
        to: today,
        today: today,
        since: today,
        over: (d, p) => p == Prayer.fajr || p == Prayer.dhuhr,
      );
      expect(e.map((x) => x.prayer), [Prayer.fajr, Prayer.dhuhr]);
    });

    test('without a first mark only explicit marks count', () {
      final e = statusEntries(
        marks: const {'2026-10-08/fajr': 'missed'},
        from: const CivilDate(2026, 10, 8),
        to: const CivilDate(2026, 10, 8),
        today: today,
      );
      expect(e.length, 1);
    });

    test('made up is not missed: a prayer is missed only when not prayed and not made up', () {
      final e = statusEntries(
        marks: const {'2026-10-08/fajr': 'madeup'},
        from: const CivilDate(2026, 10, 8),
        to: const CivilDate(2026, 10, 8),
        today: today,
        since: const CivilDate(2026, 10, 8),
      );
      final counts = listCounts(e);
      expect(counts[Status.madeUp], 1);
      expect(counts[Status.missed], 4);
    });
  });

  group('lists', () {
    final entries = [
      PrayerEntry(const CivilDate(2026, 10, 6), Prayer.asr, Status.missed),
      PrayerEntry(const CivilDate(2026, 10, 6), Prayer.fajr, Status.missed),
      PrayerEntry(const CivilDate(2026, 10, 8), Prayer.fajr, Status.missed),
      PrayerEntry(const CivilDate(2026, 10, 3), Prayer.isha, Status.missed),
      PrayerEntry(const CivilDate(2026, 10, 7), Prayer.isha, Status.madeUp),
      PrayerEntry(const CivilDate(2026, 10, 9), Prayer.fajr, Status.jamaat),
    ];

    test('newest first puts the latest day at the top, Fajr to Isha within a day', () {
      final l = sortedFor(entries, Status.missed, ListSort.newestFirst);
      expect(l.map((e) => e.key), ['2026-10-08/fajr', '2026-10-06/fajr', '2026-10-06/asr', '2026-10-03/isha']);
    });

    test('oldest first reverses the days', () {
      final l = sortedFor(entries, Status.missed, ListSort.oldestFirst);
      expect(l.map((e) => e.key), ['2026-10-03/isha', '2026-10-06/fajr', '2026-10-06/asr', '2026-10-08/fajr']);
    });

    test('counts and the prayer filter', () {
      expect(listCounts(entries)[Status.missed], 4);
      expect(listCounts(entries)[Status.late], 0);
      final fajr = forPrayers(entries, {Prayer.fajr});
      expect(listCounts(fajr)[Status.missed], 2);
      expect(forPrayers(entries, {}).length, entries.length);
    });

    test('group by date keeps the sort order; by prayer goes Fajr to Isha', () {
      final sorted = sortedFor(entries, Status.missed, ListSort.newestFirst);
      final byDate = groupEntries(sorted, ListGroup.date);
      expect(byDate.map((g) => g.date), [const CivilDate(2026, 10, 8), const CivilDate(2026, 10, 6), const CivilDate(2026, 10, 3)]);
      expect(byDate[1].entries.length, 2);
      final byPrayer = groupEntries(sorted, ListGroup.prayer);
      expect(byPrayer.map((g) => g.prayer), [Prayer.fajr, Prayer.asr, Prayer.isha]);
      expect(byPrayer.first.entries.map((e) => e.date), [const CivilDate(2026, 10, 8), const CivilDate(2026, 10, 6)]);
    });
  });

  group('owedKeys: the one count behind the badge, the watch and the list', () {
    // Today is Fri 9 Oct; "over" says Fajr and Dhuhr have ended today and yesterday's Isha has too.
    bool over(CivilDate d, Prayer p) => d.compareTo(today) < 0 || p == Prayer.fajr || p == Prayer.dhuhr;

    test('nothing is owed before anything is marked, so a new install starts at zero', () {
      expect(owedKeys(marks: const {}, today: today, since: null, over: over), isEmpty);
    });

    test('counting starts on the first marked day, not before', () {
      final keys = owedKeys(
        marks: const {'2026-10-07/fajr': 'jamaat'},
        today: today,
        since: const CivilDate(2026, 10, 7),
        over: over,
      );
      expect(keys.where((k) => k.startsWith('2026-10-06')), isEmpty);
      // Oct 7: 4 unmarked, Oct 8: 5, Oct 9: Dhuhr (Fajr ended unmarked too): 2.
      expect(keys.length, 4 + 5 + 2);
      expect(keys.first, '2026-10-07/dhuhr');
    });

    test('a prayer whose time has not ended is not missed; ones that ended unmarked today are', () {
      final keys = owedKeys(marks: const {}, today: today, since: today, over: over);
      expect(keys, ['2026-10-09/fajr', '2026-10-09/dhuhr']);
    });

    test('marked missed counts once, made up and prayed do not, oldest first', () {
      final keys = owedKeys(
        marks: const {
          '2026-10-08/fajr': 'missed',
          '2026-10-08/dhuhr': 'madeup',
          '2026-10-08/asr': 'late',
          '2026-10-08/maghrib': 'ontime',
          '2026-10-08/isha': 'jamaat',
          '2026-10-09/fajr': 'jamaat',
          '2026-10-09/dhuhr': 'jamaat',
        },
        today: today,
        since: const CivilDate(2026, 10, 8),
        over: over,
      );
      expect(keys, ['2026-10-08/fajr']);
    });

    test('making a prayer up removes it from the count', () {
      const marks = {'2026-10-08/fajr': 'missed'};
      expect(owedKeys(marks: marks, today: const CivilDate(2026, 10, 8), since: const CivilDate(2026, 10, 8), over: (d, p) => p == Prayer.fajr), ['2026-10-08/fajr']);
      expect(
        owedKeys(marks: const {'2026-10-08/fajr': 'madeup'}, today: const CivilDate(2026, 10, 8), since: const CivilDate(2026, 10, 8), over: (d, p) => p == Prayer.fajr),
        isEmpty,
      );
    });

    test('the count equals what the list shows on All dates for Missed', () {
      const marks = {'2026-10-06/asr': 'missed', '2026-10-08/fajr': 'madeup'};
      const since = CivilDate(2026, 10, 6);
      final keys = owedKeys(marks: marks, today: today, since: since, over: over);
      final listed = sortedFor(
        statusEntries(marks: marks, from: since, to: today, today: today, since: since, over: over),
        Status.missed,
        ListSort.oldestFirst,
      );
      expect(listed.map((e) => e.key), keys);
    });
  });

  group('prayerOver', () {
    // A day whose prayer windows are 1h long from 05:00, 13:00, 16:30, 19:00, 20:30.
    DayTimes times(CivilDate d) => throw UnimplementedError();

    test('days before yesterday are over without asking the times', () {
      final f = prayerOver(today: today, now: DateTime(2026, 10, 9, 10), times: times);
      expect(f(const CivilDate(2026, 10, 7), Prayer.isha), isTrue);
    });
  });

  group('the Missed badge range', () {
    // A calendar where every Hijri month starts on the 1st of the Gregorian month, so the Hijri month is known.
    const hijri = _FirstOfMonth();
    const first = CivilDate(2026, 8, 1);
    bool over(CivilDate d, Prayer p) => d.compareTo(today) < 0;

    int count(MissedBadge b) => owedKeysFor(b, marks: const {}, today: today, since: first, hijri: hijri, over: over).length;

    test('last 7 days and last 30 days count 7 and 30 days of five prayers (today not ended)', () {
      expect(count(MissedBadge.last7), 6 * 5); // Oct 3..Oct 8 are over; today's prayers have not ended
      expect(count(MissedBadge.last30), 29 * 5);
    });

    test('this Hijri month counts from its first day', () {
      expect(missedBadgeStart(MissedBadge.hijriMonth, today, hijri), const CivilDate(2026, 10, 1));
      expect(count(MissedBadge.hijriMonth), 8 * 5); // Oct 1..Oct 8
    });

    test('all time counts from the first marked day; off counts nothing', () {
      expect(count(MissedBadge.allTime), 69 * 5); // Aug 1..Oct 8
      expect(count(MissedBadge.off), 0);
      expect(missedBadgeStart(MissedBadge.allTime, today, hijri), isNull);
    });

    test('a range never reaches before the first marked day', () {
      final n = owedKeysFor(MissedBadge.last30, marks: const {}, today: today, since: const CivilDate(2026, 10, 7), hijri: hijri, over: over).length;
      expect(n, 2 * 5); // Oct 7 and Oct 8 only
    });
  });
}

class _FirstOfMonth extends HijriCalendar {
  const _FirstOfMonth();

  @override
  HijriDate of(CivilDate date) => HijriDate(1448, date.month, date.day);
}
