import 'package:adhan/adhan.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/engine/day_times.dart';
import 'package:prayertimes/core/engine/prayer.dart';
import 'package:prayertimes/core/engine/rules.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// Every day of 2026 in four Pakistani and Gulf cities: the engine stays
/// within one minute of the adhan package (with adhan's +1 min Dhuhr
/// adjustment for Karachi taken off, since the engine shows the true noon).
void main() {
  tzdata.initializeTimeZones();
  const engine = PrayerEngine();
  final places = [
    Place.karachi,
    const Place(name: 'Lahore', nameUr: 'لاہور', latitude: 31.5204, longitude: 74.3587, timeZone: 'Asia/Karachi'),
    const Place(name: 'Peshawar', nameUr: 'پشاور', latitude: 34.0151, longitude: 71.5249, timeZone: 'Asia/Karachi'),
    const Place(name: 'Makkah', nameUr: 'مکہ', latitude: 21.3891, longitude: 39.8579, timeZone: 'Asia/Riyadh'),
  ];

  for (final place in places) {
    test('${place.name}: within 1 min of adhan all year', () {
      var worst = 0;
      for (var d = const CivilDate(2026, 1, 1); d.year == 2026; d = d.addDays(1)) {
        for (final school in [School.shafii, School.hanafi]) {
          final params = CalculationMethod.karachi.getParameters()
            ..madhab = school == School.hanafi ? Madhab.hanafi : Madhab.shafi;
          final ref = PrayerTimes.utc(Coordinates(place.latitude, place.longitude), DateComponents(d.year, d.month, d.day), params);
          final mine = engine.compute(place, d, PrayerRules.forSchool(school));
          final pairs = {
            TimeKey.fajr: ref.fajr,
            TimeKey.sunrise: ref.sunrise,
            TimeKey.dhuhr: ref.dhuhr.subtract(const Duration(minutes: 1)),
            TimeKey.asr: ref.asr,
            TimeKey.maghrib: ref.maghrib,
            TimeKey.isha: ref.isha,
          };
          for (final e in pairs.entries) {
            final diff = mine[e.key].difference(e.value).inMinutes.abs();
            if (diff > worst) worst = diff;
            expect(diff, lessThanOrEqualTo(1), reason: '${place.name} $d ${school.name} ${e.key.name}: ${mine[e.key]} vs ${e.value}');
          }
        }
      }
      expect(worst, lessThanOrEqualTo(1));
    });
  }
}
