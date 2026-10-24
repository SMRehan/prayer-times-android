import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/engine/day_times.dart';
import 'package:prayertimes/core/engine/prayer.dart';
import 'package:prayertimes/core/engine/rules.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

void main() {
  tzdata.initializeTimeZones();
  const day = CivilDate(2026, 10, 9);
  DayTimes with_(Method m) =>
      const PrayerEngine().compute(Place.karachi, day, PrayerRules.forSchool(School.shafii).copyWith(method: m));

  test('every method gives Fajr before sunrise and Isha after sunset', () {
    for (final m in Method.values) {
      final d = with_(m);
      expect(d[TimeKey.fajr].isBefore(d[TimeKey.sunrise]), isTrue, reason: m.name);
      expect(d[TimeKey.isha].isAfter(d.sunset), isTrue, reason: m.name);
    }
  });

  test('angles order the times: ISNA 15° Fajr is later than Karachi 18°, Egyptian 19.5° earlier', () {
    expect(with_(Method.northAmerica)[TimeKey.fajr].isAfter(with_(Method.karachi)[TimeKey.fajr]), isTrue);
    expect(with_(Method.egyptian)[TimeKey.fajr].isBefore(with_(Method.karachi)[TimeKey.fajr]), isTrue);
  });

  test('Umm al-Qura: Isha 90 min after sunset', () {
    final d = with_(Method.ummAlQura);
    expect(d[TimeKey.isha].difference(d.sunset).inMinutes, 90);
  });
}
