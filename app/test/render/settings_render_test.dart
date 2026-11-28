/// Renders the milestone 5 screens (settings, rules, jamaat, places, Hijri,
/// Qibla, Sun and moon, onboarding) for comparing with their boards.
@Tags(['render'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/app/app.dart';
import 'package:prayertimes/core/engine/day_times.dart';
import 'package:prayertimes/core/engine/jamaat.dart';
import 'package:prayertimes/core/engine/prayer.dart';
import 'package:prayertimes/core/engine/rules.dart';
import 'package:prayertimes/data/settings_repository.dart';
import 'package:prayertimes/features/shell/app_update_controller.dart';
import 'package:prayertimes/ui/theme/app_theme.dart';

import 'harness.dart';

void main() {
  setUpAll(setUpRender);

  const lahore = Place(name: 'Lahore', nameUr: 'لاہور', latitude: 31.5204, longitude: 74.3587, timeZone: 'Asia/Karachi');
  const makkah = Place(name: 'Makkah', nameUr: 'مکہ مکرمہ', latitude: 21.4225, longitude: 39.8262, timeZone: 'Asia/Riyadh');

  const screens = {
    'more': '/more',
    'rules': '/more/rules',
    'rules_each': '/more/rules/each',
    'jamaat': '/more/jamaat',
    'jamaat_isha': '/more/jamaat/isha',
    'jumuah': '/more/jamaat/jumuah',
    'locations': '/more/locations',
    'location_search': '/more/locations/search',
    'hijri': '/more/hijri',
    'qibla': '/qibla',
    'sky': '/more/sky',
    'welcome': '/welcome',
    'times_shown': '/more/times-shown',
    'language': '/more/language',
    'jamaat_exception': '/more/jamaat/exception',
    'widgets': '/more/widgets',
    'about': '/more/about',
    'appearance': '/more/appearance',
    'calendar_events': '/more/calendar-events',
    'watch_settings': '/more/watch',
  };
  for (final MapEntry(key: name, value: route) in screens.entries) {
    for (final theme in [AppThemeName.classic, AppThemeName.night]) {
      final file = '${name}_${theme.name}';
      testWidgets(file, (tester) async {
        await pumpApp(
          tester,
          settings: AppSettings(
            theme: theme,
            school: School.shafii,
            savedPlaces: const [lahore, makkah],
            jamaat: JamaatSchedule.demo.withExceptions(const [
              JamaatException(prayer: Prayer.dhuhr, from: CivilDate(2026, 11, 1), to: CivilDate(2027, 2, 28), time: ClockTime(13, 15)),
              JamaatException(prayer: Prayer.isha, from: CivilDate(2026, 10, 17), to: CivilDate(2026, 10, 17), time: ClockTime(20, 15)),
            ]),
          ),
          route: route,
          height: 4400,
        );
        await expectLater(find.byType(PrayerApp), matchesGoldenFile('goldens/$file.png'));
      });
    }
  }
  testWidgets('appearance_follow', (tester) async {
    await pumpApp(
      tester,
      settings: const AppSettings(school: School.shafii, followSystem: true),
      route: '/more/appearance',
      height: 3200,
    );
    await expectLater(find.byType(PrayerApp), matchesGoldenFile('goldens/appearance_follow.png'));
  });

  testWidgets('more_classic_en', (tester) async {
    await pumpApp(tester, settings: const AppSettings(school: School.shafii, names: PrayerNameScript.english), route: '/more', height: 3000);
    await expectLater(find.byType(PrayerApp), matchesGoldenFile('goldens/more_classic_en.png'));
  });

  // 15 Nov 2026: Jumada al-Akhirah is only expected (the last announcement is Jumada al-Ula), so Hijri
  // date offers the month's first day to confirm; once confirmed it says so, with Change.
  for (final confirmed in [false, true]) {
    testWidgets('hijri_${confirmed ? 'confirmed' : 'confirm'}', (tester) async {
      await pumpApp(
        tester,
        settings: AppSettings(school: School.shafii, hijriConfirmed: confirmed ? const {'1448-6': '2026-11-12'} : const {}),
        now: DateTime.parse('2026-11-15T06:50:00+05:00'),
        route: '/more/hijri',
        height: 2800,
      );
      await expectLater(find.byType(PrayerApp), matchesGoldenFile('goldens/hijri_${confirmed ? 'confirmed' : 'confirm'}.png'));
    });
  }

  // A new version is out: a card at the top of More and in About, a dot on the More tab.
  for (final (name, route) in [('more_update', '/more'), ('about_update', '/more/about')]) {
    testWidgets(name, (tester) async {
      await pumpApp(
        tester,
        settings: AppSettings(
          school: School.shafii,
          updateLatest: const {
            'name': '1.1.0',
            'code': 12,
            'page': 'https://github.com/SMRehan/prayer-times-android/releases/tag/v1.1.0',
            'phone': 'https://github.com/SMRehan/prayer-times-android/releases/download/v1.1.0/prayer-times-phone-12.apk',
            'watch': 'https://github.com/SMRehan/prayer-times-android/releases/download/v1.1.0/prayer-times-watch-12.apk',
          },
          updateCheckedAt: DateTime.parse('2026-10-09T15:40:00+05:00'),
        ),
        route: route,
        height: 3400,
        overrides: [
          installedVersionProvider.overrideWith((ref) async => (name: '1.0.0', code: 5)),
          watchVersionProvider.overrideWith((ref) async => (connected: true, code: 5, name: '1.0.0')),
        ],
      );
      await expectLater(find.byType(PrayerApp), matchesGoldenFile('goldens/$name.png'));
    });
  }
}
