import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/engine/day_times.dart';
import 'package:prayertimes/core/engine/jamaat.dart';
import 'package:prayertimes/core/engine/prayer.dart';
import 'package:prayertimes/core/engine/rules.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

void main() {
  tzdata.initializeTimeZones();
  const day = CivilDate(2026, 10, 9);
  DayTimes Function(CivilDate) timesWith(PrayerRules rules) => (d) => const PrayerEngine().compute(Place.karachi, d, rules);
  final shafii = timesWith(PrayerRules.forSchool(School.shafii));
  int minutesOf(DateTime t) => t.hour * 60 + t.minute;

  test('round the start first, then add (floor5+15)', () {
    final w = shafii(day).window(Prayer.asr);
    final schedule = JamaatSchedule(rules: const {Prayer.asr: JamaatRule(AfterStart(15), rounding: Rounding(5, RoundingMode.down))});
    final j = JamaatResolver(schedule, shafii).jamaat(shafii(day), Prayer.asr)!;
    final start = minutesOf(w.start);
    expect(minutesOf(j), start - start % 5 + 15);
  });

  test('combined: Isha 10 min after Maghrib jamaat; dropped when it falls before Isha outside Ja\'fari', () {
    const schedule = JamaatSchedule(rules: {
      Prayer.maghrib: JamaatRule(AfterStart(5)),
      Prayer.isha: JamaatRule(AfterJamaatOf(10)),
    });
    final d = shafii(day);
    final maghrib = JamaatResolver(schedule, shafii).jamaat(d, Prayer.maghrib)!;
    final isha = JamaatResolver(schedule, shafii).jamaat(d, Prayer.isha);
    // Shafi'i Isha starts well after Maghrib + 15, so the combined jamaat is dropped.
    expect(maghrib.add(const Duration(minutes: 10)).isBefore(d.window(Prayer.isha).start), isTrue);
    expect(isha, isNull);
  });

  test('combined under Ja\'fari: kept, because Maghrib runs until midnight', () {
    final jafari = timesWith(PrayerRules.forSchool(School.jafari));
    const schedule = JamaatSchedule(rules: {
      Prayer.maghrib: JamaatRule(AfterStart(5)),
      Prayer.isha: JamaatRule(AfterJamaatOf(10)),
    });
    final d = jafari(day);
    final maghrib = JamaatResolver(schedule, jafari).jamaat(d, Prayer.maghrib)!;
    expect(JamaatResolver(schedule, jafari).jamaat(d, Prayer.isha), maghrib.add(const Duration(minutes: 10)));
  });

  test('a combined rule survives JSON', () {
    const rule = JamaatRule(AfterJamaatOf(10));
    expect(JamaatRule.fromJson(rule.toJson())!.base, isA<AfterJamaatOf>());
  });

  group('a formula as the rule', () {
    JamaatResolver resolver(Map<Prayer, JamaatRule> rules, [DayTimes Function(CivilDate)? times]) =>
        JamaatResolver(JamaatSchedule(rules: rules), times ?? shafii);

    test('ceil(start, 15) + 15 is the same as AfterStart(15) rounded up to 15, every day for a month', () {
      final byRule = resolver({Prayer.asr: const JamaatRule(AfterStart(15), rounding: Rounding(15, RoundingMode.up))});
      final byFormula = resolver({Prayer.asr: const JamaatRule(Expression('ceil(start, 15) + 15'))});
      for (var i = 0; i < 30; i++) {
        final d = day.addDays(i);
        expect(byFormula.jamaat(shafii(d), Prayer.asr), byRule.jamaat(shafii(d), Prayer.asr), reason: d.iso);
      }
    });

    test('it gives a quarter-hour time after the start', () {
      final w = shafii(day).window(Prayer.isha);
      final j = resolver({Prayer.isha: const JamaatRule(Expression('ceil(start, 15) + 15'))}).jamaat(shafii(day), Prayer.isha)!;
      expect(minutesOf(j) % 15, 0);
      expect(minutesOf(j) - minutesOf(w.start), inInclusiveRange(15, 29));
    });

    test('names: an earlier prayer\'s jamaat, the Friday flag and a time literal', () {
      final r = resolver({
        Prayer.dhuhr: const JamaatRule(FixedTime(ClockTime(13, 30))),
        Prayer.asr: const JamaatRule(Expression('dhuhr_jamaat + 180')),
        Prayer.isha: const JamaatRule(Expression('at(21, 0) if is_friday else at(20, 0)')),
      });
      final d = shafii(day); // Friday 9 Oct 2026
      expect(minutesOf(r.jamaat(d, Prayer.asr)!), 16 * 60 + 30);
      expect(minutesOf(r.jamaat(d, Prayer.isha)!), 21 * 60);
      expect(minutesOf(r.jamaat(shafii(day.addDays(1)), Prayer.isha)!), 20 * 60);
    });

    test('the limits still apply to the result', () {
      final r = resolver({
        Prayer.asr: const JamaatRule(Expression('at(15, 0)'), minAfterStart: 10),
        Prayer.maghrib: const JamaatRule(Expression('at(23, 0)'), notAfter: ClockTime(20, 0)),
      });
      final d = shafii(day);
      expect(minutesOf(r.jamaat(d, Prayer.asr)!), minutesOf(d.window(Prayer.asr).start) + 10, reason: 'before the adhan + 10');
      expect(minutesOf(r.jamaat(d, Prayer.maghrib)!), 20 * 60);
    });

    test('a broken formula gives no jamaat time, and the resolver says why', () {
      final r = resolver({
        Prayer.asr: const JamaatRule(Expression('ceil(start, 15) +')),
        Prayer.isha: const JamaatRule(Expression('dhuhr_jamaat + 5')), // dhuhr has no rule
        Prayer.fajr: const JamaatRule(Expression('asr_jamaat')), // a later prayer
      });
      final d = shafii(day);
      expect(r.jamaat(d, Prayer.asr), isNull);
      expect(r.jamaat(d, Prayer.isha), isNull);
      expect(r.jamaat(d, Prayer.fajr), isNull);
      expect(r.expressionError(d, Prayer.asr, 'ceil(start, 15) +'), contains('ends too soon'));
      expect(r.expressionError(d, Prayer.isha, 'dhuhr_jamaat + 5'), contains('no jamaat time for dhuhr'));
      expect(r.expressionError(d, Prayer.fajr, 'asr_jamaat'), contains('only available'));
      expect(r.expressionError(d, Prayer.asr, 'start * 100'), contains('outside the day'));
      expect(r.expressionError(d, Prayer.asr, 'ceil(start, 15) + 15'), isNull);
    });

    test('every name in the list works', () {
      final r = resolver({
        Prayer.fajr: const JamaatRule(FixedTime(ClockTime(5, 0))),
        Prayer.dhuhr: const JamaatRule(FixedTime(ClockTime(13, 0))),
        Prayer.asr: const JamaatRule(FixedTime(ClockTime(16, 0))),
        Prayer.maghrib: const JamaatRule(FixedTime(ClockTime(18, 0))),
        Prayer.isha: const JamaatRule(Expression('0')),
      });
      final d = shafii(day);
      for (final name in JamaatResolver.expressionNames) {
        // Prayer-order names are checked on Isha, which comes after every other prayer.
        expect(r.expressionError(d, Prayer.isha, name), isNull, reason: name);
      }
    });

    test('a formula survives JSON, and an empty one is dropped', () {
      final rule = JamaatRule.fromJson(const JamaatRule(Expression('ceil(start, 15) + 15'), notAfter: ClockTime(21, 0)).toJson())!;
      expect((rule.base as Expression).source, 'ceil(start, 15) + 15');
      expect(rule.notAfter, const ClockTime(21, 0));
      expect(JamaatRule.fromJson({'base': {'kind': 'expr', 'source': '  '}}), isNull);
    });
  });
}
