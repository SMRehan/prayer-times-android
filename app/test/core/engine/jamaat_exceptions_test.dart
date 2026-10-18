import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/engine/day_times.dart';
import 'package:prayertimes/core/engine/jamaat.dart';
import 'package:prayertimes/core/engine/prayer.dart';
import 'package:prayertimes/core/engine/rules.dart';
import 'package:prayertimes/ui/format.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

void main() {
  tzdata.initializeTimeZones();
  final rules = PrayerRules.forSchool(School.shafii);
  DayTimes times(CivilDate d) => const PrayerEngine().compute(Place.karachi, d, rules);
  const sat17 = CivilDate(2026, 10, 17);
  final schedule = JamaatSchedule.demo.withExceptions(const [
    JamaatException(prayer: Prayer.isha, from: CivilDate(2026, 10, 1), to: CivilDate(2026, 10, 31), time: ClockTime(20, 0)),
    JamaatException(prayer: Prayer.isha, from: sat17, to: sat17, time: ClockTime(20, 15)),
  ]);
  final r = JamaatResolver(schedule, times);

  test('an exception wins over the rule on the days it covers', () {
    expect(fmtTime(r.jamaat(times(const CivilDate(2026, 10, 9)), Prayer.isha)!), '8:00 PM');
  });

  test('the later of two overlapping exceptions wins (Isha 8:15 PM on Sat 17 Oct)', () {
    expect(fmtTime(r.jamaat(times(sat17), Prayer.isha)!), '8:15 PM');
  });

  test('outside the dates the rule applies again', () {
    expect(fmtTime(r.jamaat(times(const CivilDate(2026, 11, 2)), Prayer.isha)!), isNot('8:00 PM'));
  });

  test('other prayers are untouched', () {
    expect(fmtTime(r.jamaat(times(const CivilDate(2026, 10, 9)), Prayer.asr)!), '3:55 PM');
  });

  test('exceptions survive JSON, and bad entries are dropped', () {
    final json = schedule.toJson();
    (json['exceptions'] as List).add({'prayer': 'isha', 'from': 'bad', 'to': '2026-10-01', 'time': '20:00'});
    final back = JamaatSchedule.fromJson(json);
    expect(back.exceptions.length, 2);
    expect(back.exceptions.last.time, const ClockTime(20, 15));
  });
}
