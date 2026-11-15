import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/engine/day_times.dart';
import 'package:prayertimes/core/engine/hijri.dart';
import 'package:prayertimes/core/engine/jamaat.dart';
import 'package:prayertimes/core/engine/prayer.dart';
import 'package:prayertimes/core/engine/rules.dart';
import 'package:prayertimes/core/status.dart';
import 'package:prayertimes/features/today/today_model.dart';
import 'package:prayertimes/ui/format.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

void main() {
  tzdata.initializeTimeZones();
  const engine = PrayerEngine();

  TodayModel at(String iso, {School school = School.shafii, Map<String, String> marks = const {}}) {
    final rules = PrayerRules.forSchool(school);
    DayTimes times(CivilDate d) => engine.compute(Place.karachi, d, rules);
    final now = DateTime.parse(iso);
    final today = CivilDate.of(now.toUtc().add(const Duration(hours: 5)));
    return buildToday(
      yesterday: times(today.addDays(-1)),
      day: times(today),
      tomorrow: times(today.addDays(1)),
      jamaat: JamaatResolver(JamaatSchedule.demo, times),
      marks: marks,
      yesterdayMarks: const {},
      now: now,
      today: today,
    );
  }

  group('the Today board, Fri 9 Oct 2026 at 03:48 PM', () {
    final m = at('2026-10-09T15:48:00+05:00', marks: {'fajr': 'ontime', 'dhuhr': 'jamaat'});

    test('Asr is current, jamaat 03:55 PM in 7 min, silent 03:53 to 04:10', () {
      final hero = m.hero!;
      expect(hero.prayer, Prayer.asr);
      expect(hero.current, isTrue);
      expect(fmtTime(hero.jamaat!), '03:55 PM');
      expect((hero.countdown! as JamaatIn).minutes, 7);
      expect(fmtTimeShort(hero.silent!.from), '03:53');
      expect(fmtTimeShort(hero.silent!.to), '04:10');
    });

    test('rows: eleven times plus tomorrow, jamaat column as on the board', () {
      final rows = m.rows;
      expect(rows.length, 11);
      String? jam(TimeKey k) => rows.firstWhere((r) => r.key == k && !r.tomorrow).jamaat?.let(fmtTime);
      expect(jam(TimeKey.fajr), '05:25 AM');
      expect(jam(TimeKey.dhuhr), '01:30 PM');
      expect(jam(TimeKey.asr), '03:55 PM');
      expect(jam(TimeKey.maghrib), '06:16 PM');
      expect(jam(TimeKey.isha), '07:40 PM');
      expect(fmtTime(rows.last.jamaat!), '05:25 AM');
      expect(rows.last.tomorrow, isTrue);
      expect(rows.where((r) => r.isNow).single.key, TimeKey.asr);
    });

    test('statuses: marks, now, later', () {
      Status s(TimeKey k) => m.rows.firstWhere((r) => r.key == k && !r.tomorrow).status;
      expect(s(TimeKey.fajr), Status.onTime);
      expect(s(TimeKey.dhuhr), Status.jamaat);
      expect(s(TimeKey.asr), Status.now);
      expect(s(TimeKey.maghrib), Status.later);
      expect(s(TimeKey.sunrise), Status.extra);
      expect(m.rows.first.friday, isTrue);
    });

    test('Hijri date is the Pakistani one', () {
      expect(m.hijri.en, '26 Rabi al-Thani 1448');
      expect(m.hijri.expected, isFalse);
    });

    test('2 h 23 min to sunset', () {
      expect(m.sun.toSunset.inMinutes, 143);
    });
  });

  test('jamaat now from 0 to +5 min, then "was"', () {
    expect(at('2026-10-09T15:57:00+05:00').hero!.countdown, isA<JamaatNow>());
    final was = at('2026-10-09T16:05:00+05:00').hero!.countdown;
    expect(was, isA<JamaatWas>());
    expect(fmtTime((was! as JamaatWas).at), '03:55 PM');
  });

  test('between sunrise and Dhuhr the header shows Jumu\'ah next, not marked', () {
    final m = at('2026-10-09T09:00:00+05:00');
    expect(m.hero!.prayer, Prayer.dhuhr);
    expect(m.hero!.current, isFalse);
    expect(m.hero!.friday, isTrue);
    expect(fmtTime(m.hero!.jamaat!), '01:30 PM');
  });

  test('after midnight, last night\'s Isha is still current until Fajr', () {
    final m = at('2026-10-10T02:00:00+05:00');
    expect(m.hero!.prayer, Prayer.isha);
    expect(m.hero!.current, isTrue);
    expect(m.rows.any((r) => r.isNow), isFalse);
  });

  test('Hanafi Asr starts 04:32 PM and its jamaat is 04:45 PM', () {
    final m = at('2026-10-09T16:40:00+05:00', school: School.hanafi);
    expect(fmtTime(m.hero!.window.start), '04:32 PM');
    expect(fmtTime(m.hero!.jamaat!), '04:45 PM');
  });

  group('Pakistani Hijri date', () {
    const h = PakistanHijri();
    test('announced months', () {
      expect(h.of(const CivilDate(2026, 9, 14)).en, '1 Rabi al-Thani 1448');
      expect(h.of(const CivilDate(2026, 10, 12)).en, '29 Rabi al-Thani 1448');
      expect(h.of(const CivilDate(2026, 10, 16)).en, '4 Jumada al-Ula 1448');
      expect(h.of(const CivilDate(2026, 10, 18)).en, '6 Jumada al-Ula 1448');
    });
    test('after the 29th of the last announced month it is expected', () {
      final d = h.of(const CivilDate(2026, 11, 11));
      expect(d.en, '30 Jumada al-Ula 1448');
      expect(d.expected, isTrue);
      expect(h.of(const CivilDate(2026, 11, 12)).en, '1 Jumada al-Akhirah 1448');
    });
  });

  test('jamaat rounding', () {
    expect(const Rounding(5, RoundingMode.down).apply(56), 55);
    expect(const Rounding(5, RoundingMode.up).apply(56), 60);
    expect(const Rounding(10, RoundingMode.nearest).apply(55), 60);
    expect(const Rounding(15, RoundingMode.nearest).apply(52), 45);
    expect(Rounding.none.apply(57), 57);
  });
  test('once the current prayer is marked the header moves to the next one, counting to its start', () {
    final m = at('2026-10-09T16:20:00+05:00', marks: {'fajr': 'ontime', 'dhuhr': 'jamaat', 'asr': 'jamaat'});
    expect(m.hero!.prayer, Prayer.maghrib);
    expect(m.hero!.current, isFalse);
    expect(m.hero!.next!.kind, NextPhaseKind.start);
  });

  test('the pill counts to the next phase: jamaat, the preferred end, Ending soon, then the end', () {
    NextPhaseKind kind(String iso) => at(iso, marks: {'fajr': 'ontime', 'dhuhr': 'jamaat'}).hero!.next!.kind;
    expect(kind('2026-10-09T15:48:00+05:00'), NextPhaseKind.jamaat);
    expect(kind('2026-10-09T15:57:00+05:00'), NextPhaseKind.jamaatNow);
    expect(kind('2026-10-09T16:10:00+05:00'), NextPhaseKind.preferredEnd);
    expect(kind('2026-10-09T17:00:00+05:00'), NextPhaseKind.endingSoon);
    expect(kind('2026-10-09T17:50:00+05:00'), NextPhaseKind.end);
  });


  test('the strip is the prayer once it has started, and runs from now to its end before that', () {
    final fajr = at('2026-10-09T05:30:00+05:00');
    expect(fajr.hero!.prayer, Prayer.fajr);
    expect(fajr.hero!.span, isNull, reason: 'inside Fajr: just the prayer');
    final asr = at('2026-10-09T15:48:00+05:00');
    expect(asr.hero!.span, isNull);
    final maghrib = at('2026-10-09T16:20:00+05:00', marks: {'asr': 'jamaat'});
    expect(maghrib.hero!.prayer, Prayer.maghrib);
    expect(maghrib.hero!.span!.from, DateTime.parse('2026-10-09T16:20:00+05:00'), reason: 'from now: the grey shrinks');
    expect(maghrib.hero!.span!.to, maghrib.hero!.window.end);
  });

  test('the sky lane runs from last night\'s Isha to tomorrow\'s Fajr in time order, with marks', () {
    final m = at('2026-10-09T13:45:00+05:00', marks: {'dhuhr': 'jamaat'});
    final keys = [for (final s in m.sky) s.key];
    expect(keys, [TimeKey.isha, TimeKey.fajr, TimeKey.duha, TimeKey.dhuhr, TimeKey.asr, TimeKey.maghrib, TimeKey.isha, TimeKey.fajr]);
    for (var i = 1; i < m.sky.length; i++) {
      expect(m.sky[i].start.isBefore(m.sky[i - 1].start), isFalse);
    }
    expect(m.sky.firstWhere((s) => s.key == TimeKey.dhuhr).marked, isTrue);
    expect(m.sky.firstWhere((s) => s.key == TimeKey.dhuhr).jamaat, isNotNull);
    expect(m.skyTo!.isAfter(m.sky.last.start), isTrue, reason: 'the sky ends at tomorrow\'s sunrise, after Fajr starts');
  });
}

extension<T> on T {
  R let<R>(R Function(T) f) => f(this);

}
