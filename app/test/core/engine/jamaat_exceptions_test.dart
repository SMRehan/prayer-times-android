import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/engine/day_times.dart';
import 'package:prayertimes/core/engine/jamaat.dart';
import 'package:prayertimes/core/engine/prayer.dart';
import 'package:prayertimes/core/engine/rules.dart';
import 'package:prayertimes/core/jamaat/timetable.dart';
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
    expect(fmtTime(r.jamaat(times(const CivilDate(2026, 10, 9)), Prayer.isha)!), '08:00 PM');
  });

  test('the later of two overlapping exceptions wins (Isha 08:15 PM on Sat 17 Oct)', () {
    expect(fmtTime(r.jamaat(times(sat17), Prayer.isha)!), '08:15 PM');
  });

  test('outside the dates the rule applies again', () {
    expect(fmtTime(r.jamaat(times(const CivilDate(2026, 11, 2)), Prayer.isha)!), isNot('08:00 PM'));
  });

  test('other prayers are untouched', () {
    expect(fmtTime(r.jamaat(times(const CivilDate(2026, 10, 9)), Prayer.asr)!), '03:55 PM');
  });

  test('exceptions survive JSON, and bad entries are dropped', () {
    final json = schedule.toJson();
    (json['exceptions'] as List).add({'prayer': 'isha', 'from': 'bad', 'to': '2026-10-01', 'time': '20:00'});
    final back = JamaatSchedule.fromJson(json);
    expect(back.exceptions.length, 2);
    expect(back.exceptions.last.time, const ClockTime(20, 15));
  });

  test('the masjid timetable wins over the rules, exceptions win over the timetable, other days use the rules', () {
    final table = parseTimetableCsv('date,fajr,asr\n2026-10-09,05:40,04:05\n2026-10-10,05:41,04:04').timetable!;
    final withTable = JamaatSchedule.demo.withTimetable(table).withExceptions(const [
      JamaatException(prayer: Prayer.asr, from: CivilDate(2026, 10, 10), to: CivilDate(2026, 10, 10), time: ClockTime(16, 30)),
    ]);
    final r = JamaatResolver(withTable, times);
    expect(fmtTime(r.jamaat(times(const CivilDate(2026, 10, 9)), Prayer.fajr)!), '05:40 AM');
    expect(fmtTime(r.jamaat(times(const CivilDate(2026, 10, 9)), Prayer.asr)!), '04:05 PM');
    expect(fmtTime(r.jamaat(times(const CivilDate(2026, 10, 10)), Prayer.asr)!), '04:30 PM'); // exception
    // A prayer the table lacks, and a day it lacks, fall back to the rules.
    expect(fmtTime(r.jamaat(times(const CivilDate(2026, 10, 9)), Prayer.isha)!), '07:40 PM');
    expect(fmtTime(r.jamaat(times(const CivilDate(2026, 11, 2)), Prayer.asr)!), isNot('04:05 PM'));
    // Survives JSON.
    final back = JamaatSchedule.fromJson(withTable.toJson());
    expect(back.timetable!.days.length, 2);
    expect(back.exceptions.length, 1);
  });

  test("a Dhuhr exception is for the other days: Friday keeps its Jumu'ah time", () {
    final winter = JamaatSchedule.demo.withExceptions(const [
      JamaatException(prayer: Prayer.dhuhr, from: CivilDate(2026, 11, 1), to: CivilDate(2027, 2, 28), time: ClockTime(13, 15)),
    ]);
    final r = JamaatResolver(winter, times);
    expect(fmtTime(r.jamaat(times(const CivilDate(2026, 11, 6)), Prayer.dhuhr)!), '01:30 PM'); // Friday
    expect(fmtTime(r.jamaat(times(const CivilDate(2026, 11, 5)), Prayer.dhuhr)!), '01:15 PM'); // Thursday
  });
}
