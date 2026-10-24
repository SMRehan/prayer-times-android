/// Renders Today at the board's moment (Fri 9 Oct 2026, 3:48 PM PKT,
/// Shafi'i, Fajr on time, Dhuhr with jamaat) to PNGs for comparing with
/// design/canvas/project/Main.dc.html. Regenerate with
/// `flutter test --update-goldens --tags render`.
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

  for (final theme in [AppThemeName.classic, AppThemeName.night]) {
    for (final english in [false, true]) {
      final name = 'today_${theme.name}${english ? '_en' : ''}';
      testWidgets(name, (tester) async {
        await pumpApp(
          tester,
          settings: AppSettings(theme: theme, school: School.shafii, names: english ? PrayerNameScript.english : PrayerNameScript.arabic),
          marks: const {
            '2026-10-09': {'fajr': 'ontime', 'dhuhr': 'jamaat'},
          },
        );
        await expectLater(find.byType(PrayerApp), matchesGoldenFile('goldens/$name.png'));
      });
    }
  }

  for (final theme in [AppThemeName.classic, AppThemeName.night]) {
    final name = 'today_compact_${theme.name}';
    testWidgets(name, (tester) async {
      await pumpApp(
        tester,
        settings: AppSettings(theme: theme, school: School.shafii, names: PrayerNameScript.english, todayCompact: true),
        marks: const {
          '2026-10-09': {'fajr': 'ontime', 'dhuhr': 'jamaat'},
        },
      );
      await expectLater(find.byType(PrayerApp), matchesGoldenFile('goldens/$name.png'));
    });
  }
}
