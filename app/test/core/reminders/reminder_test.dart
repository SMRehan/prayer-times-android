import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/engine/day_times.dart';
import 'package:prayertimes/core/engine/jamaat.dart';
import 'package:prayertimes/core/engine/rules.dart';
import 'package:prayertimes/core/reminders/reminder.dart';
import 'package:prayertimes/ui/format.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

void main() {
  tzdata.initializeTimeZones();
  final rules = PrayerRules.forSchool(School.shafii);
  DayTimes times(CivilDate d) => const PrayerEngine().compute(Place.karachi, d, rules);
  final jamaat = JamaatResolver(JamaatSchedule.demo, times);
  const fri = CivilDate(2026, 10, 9);

  test('10 min before Asr jamaat fires at 03:45 PM (AgendaAdd board)', () {
    const r = Reminder(id: 'a', title: 'Leave for the masjid');
    expect(fmtTime(r.at(times(fri), jamaat)!), '03:45 PM');
  });

  test('from the start, and from sunrise', () {
    const fajr = Reminder(id: 'b', title: 'Suhoor', anchor: ReminderAnchor.fajr, fromJamaat: false, offset: -40);
    const adhkar = Reminder(id: 'c', title: 'Adhkar', anchor: ReminderAnchor.sunrise, offset: 15);
    expect(fmtTime(fajr.at(times(fri), jamaat)!), '04:31 AM');
    expect(fmtTime(adhkar.at(times(fri), jamaat)!), '06:42 AM');
  });

  test('weekdays: a Monday and Thursday reminder skips Friday; next finds Monday', () {
    const r = Reminder(id: 'd', title: 'Suhoor', anchor: ReminderAnchor.fajr, fromJamaat: false, offset: -40, days: {1, 4});
    expect(r.at(times(fri), jamaat), isNull);
    final next = r.next(DateTime.parse('2026-10-09T15:48:00+05:00'), fri, times, jamaat)!;
    expect(next.toUtc().day, 11); // Mon 12 Oct 4:3x AM PKT is Sun 11 Oct UTC
  });

  test('off has no next; JSON round-trips', () {
    const r = Reminder(id: 'e', title: 'Kahf', anchor: ReminderAnchor.fajr, days: {5}, alarm: true, on: false);
    expect(r.next(DateTime(2026, 10, 9), fri, times, jamaat), isNull);
    final back = Reminder.fromJson(r.toJson())!;
    expect(back.days, {5});
    expect(back.alarm, isTrue);
    expect(back.on, isFalse);
  });
}
