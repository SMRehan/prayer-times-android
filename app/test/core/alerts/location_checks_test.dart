import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/alerts/alert_plan.dart';
import 'package:prayertimes/core/alerts/location_checks.dart';
import 'package:prayertimes/core/engine/day_times.dart';
import 'package:prayertimes/core/engine/jamaat.dart';
import 'package:prayertimes/core/engine/prayer.dart';
import 'package:prayertimes/core/places/cities.dart';
import 'package:prayertimes/core/engine/rules.dart';
import 'package:prayertimes/core/location/location_update.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

void main() {
  tzdata.initializeTimeZones();
  const engine = PrayerEngine();
  final rules = PrayerRules.forSchool(School.shafii);
  DayTimes times(CivilDate d) => engine.compute(Place.karachi, d, rules);

  test('a check 30 min before each phase: start, jamaat, preferred end, end', () {
    final day = times(const CivilDate(2026, 10, 9));
    final jr = JamaatResolver(JamaatSchedule.demo, times);
    final now = DateTime.parse('2026-10-09T00:00:00+05:00');
    final checks = locationChecks([day], jr, now);
    expect(checks.every((e) => e.kind == AlertKind.locationCheck), isTrue);
    final asr = day.window(Prayer.asr);
    bool has(DateTime t) => checks.any((e) => e.at.difference(t.subtract(locationCheckLead)).inMinutes.abs() < 10);
    expect(has(asr.start), isTrue);
    expect(has(asr.end), isTrue);
    expect(has(asr.preferredUntil!), isTrue);
    for (var i = 1; i < checks.length; i++) {
      expect(checks[i].at.difference(checks[i - 1].at).inMinutes, greaterThanOrEqualTo(10));
    }
  });

  test('the place moves only when the phone is 25 km or more away', () {
    final index = CityIndex.parse('[]');
    expect(movedTo({'lat': 24.87, 'lon': 67.05, 'zone': 'Asia/Karachi'}, Place.karachi, index, 'My location'), isNull);
    expect(movedTo({'lat': 33.68, 'lon': 73.05, 'zone': 'Asia/Karachi', 'name': 'Islamabad'}, Place.karachi, index, 'My location')?.name,
        'Islamabad');
    expect(movedTo({'error': 'permission'}, Place.karachi, index, 'My location'), isNull);
  });
}
