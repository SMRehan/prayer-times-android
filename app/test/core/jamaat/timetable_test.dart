import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/engine/day_times.dart';
import 'package:prayertimes/core/engine/jamaat.dart';
import 'package:prayertimes/core/engine/prayer.dart';
import 'package:prayertimes/core/jamaat/timetable.dart';

void main() {
  test('a plain timetable: 12-hour times without AM or PM land in the right half of the day', () {
    final r = parseTimetableCsv('date,fajr,dhuhr,asr,maghrib,isha,jumuah\n2026-10-09,05:25,01:30,03:55,06:16,07:40,01:30\n2026-10-10,05:25,01:30,03:55,06:15,07:39,');
    final t = r.timetable!;
    expect(t.days.length, 2);
    expect(t.at(const CivilDate(2026, 10, 9), Prayer.fajr), const ClockTime(5, 25));
    expect(t.at(const CivilDate(2026, 10, 10), Prayer.dhuhr), const ClockTime(13, 30));
    expect(t.at(const CivilDate(2026, 10, 10), Prayer.isha), const ClockTime(19, 39));
    // Friday's Dhuhr uses the jumuah column.
    expect(t.at(const CivilDate(2026, 10, 9), Prayer.dhuhr), const ClockTime(13, 30));
    expect(t.first, const CivilDate(2026, 10, 9));
    expect(t.last, const CivilDate(2026, 10, 10));
  });

  test('start and jamaat columns together: only jamaat is used; semicolons and DD/MM/YYYY work', () {
    const csv = 'Date;Fajr Start;Fajr Jamaat;Asr Start;Asr Jamaat\n09/10/2026;05:11;05:25;03:41;03:55\n';
    final t = parseTimetableCsv(csv).timetable!;
    expect(t.at(const CivilDate(2026, 10, 9), Prayer.fajr), const ClockTime(5, 25));
    expect(t.at(const CivilDate(2026, 10, 9), Prayer.asr), const ClockTime(15, 55));
    expect(t.at(const CivilDate(2026, 10, 9), Prayer.dhuhr), isNull);
  });

  test('24-hour and AM/PM times', () {
    final t = parseTimetableCsv('date,fajr,asr,isha\n2026-12-01,05:20,16:05,07:50 PM\n').timetable!;
    expect(t.at(const CivilDate(2026, 12, 1), Prayer.asr), const ClockTime(16, 5));
    expect(t.at(const CivilDate(2026, 12, 1), Prayer.isha), const ClockTime(19, 50));
  });

  test('bad rows are counted, and a file with no usable rows says why', () {
    final r = parseTimetableCsv('date,fajr\n2026-10-09,05:25\nnot a date,05:26\n2026-10-11,soon\n');
    expect(r.timetable!.days.length, 1);
    expect(r.skippedRows, 2);
    expect(parseTimetableCsv('').problem, TimetableProblem.empty);
    expect(parseTimetableCsv('fajr,asr\n05:25,03:55').problem, TimetableProblem.noDateColumn);
    expect(parseTimetableCsv('date,notes\n2026-10-09,hello').problem, TimetableProblem.noPrayerColumns);
    expect(parseTimetableCsv('date,fajr\nx,y').problem, TimetableProblem.noRows);
  });

  test('JSON round-trip', () {
    final t = parseTimetableCsv('date,fajr\n2026-10-09,05:25\n', name: 'masjid.csv').timetable!;
    final back = JamaatTimetable.fromJson(t.toJson())!;
    expect(back.name, 'masjid.csv');
    expect(back.at(const CivilDate(2026, 10, 9), Prayer.fajr), const ClockTime(5, 25));
    expect(JamaatTimetable.fromJson({'days': {}}), isNull);
  });
}
