/// Renders Notifications, a prayer's sound and Auto-silent for comparing
/// with Notifications, AdhanSounds and AutoSilent.dc.html.
@Tags(['render'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/app/app.dart';
import 'package:prayertimes/core/engine/rules.dart';
import 'package:prayertimes/data/settings_repository.dart';
import 'package:prayertimes/ui/theme/app_theme.dart';

import 'harness.dart';

void main() {
  setUpAll(setUpRender);

  const screens = {
    'notifications': '/more/notifications',
    'sound_asr': '/more/notifications/asr',
    'auto_silent': '/more/auto-silent',
  };
  for (final MapEntry(key: name, value: route) in screens.entries) {
    for (final theme in [AppThemeName.classic, AppThemeName.night]) {
      final file = '${name}_${theme.name}';
      testWidgets(file, (tester) async {
        await pumpApp(
          tester,
          settings: AppSettings(theme: theme, school: School.shafii),
          route: route,
          height: 4200,
        );
        await expectLater(find.byType(PrayerApp), matchesGoldenFile('goldens/$file.png'));
      });
    }
  }
  testWidgets('auto_silent_classic_en', (tester) async {
    await pumpApp(
      tester,
      settings: const AppSettings(school: School.shafii, names: PrayerNameScript.english),
      route: '/more/auto-silent',
      height: 4200,
    );
    await expectLater(find.byType(PrayerApp), matchesGoldenFile('goldens/auto_silent_classic_en.png'));
  });
}
