/// Renders the milestone 5 screens (settings, rules, jamaat, places, Hijri,
/// Qibla, Sun and moon, onboarding) for comparing with their boards.
@Tags(['render'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/app/app.dart';
import 'package:prayertimes/core/engine/day_times.dart';
import 'package:prayertimes/core/engine/rules.dart';
import 'package:prayertimes/data/settings_repository.dart';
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
  };
  for (final MapEntry(key: name, value: route) in screens.entries) {
    for (final theme in [AppThemeName.classic, AppThemeName.night]) {
      final file = '${name}_${theme.name}';
      testWidgets(file, (tester) async {
        await pumpApp(
          tester,
          settings: AppSettings(theme: theme, school: School.shafii, savedPlaces: const [lahore, makkah]),
          route: route,
          height: 4400,
        );
        await expectLater(find.byType(PrayerApp), matchesGoldenFile('goldens/$file.png'));
      });
    }
  }
  testWidgets('more_classic_ur', (tester) async {
    await pumpApp(tester, settings: const AppSettings(school: School.shafii, urduInterface: true), route: '/more', height: 3000);
    await expectLater(find.byType(PrayerApp), matchesGoldenFile('goldens/more_classic_ur.png'));
  });
}
