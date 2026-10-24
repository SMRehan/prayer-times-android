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
}
