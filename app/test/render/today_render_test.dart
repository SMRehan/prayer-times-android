/// Renders Today at the board's moment (Fri 9 Oct 2026, 03:48 PM PKT,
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

  // A streak and an Islamic day: Sun 25 Oct 2026 is the first of the white days; four full days before it.
  for (final theme in [AppThemeName.classic, AppThemeName.night]) {
    final name = 'today_streak_islamic_${theme.name}';
    testWidgets(name, (tester) async {
      const days = ['2026-10-21', '2026-10-22', '2026-10-23', '2026-10-24'];
      const prayers = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
      // The streak reads the real table, so the marks are seeded (the per-day override is only for the list).
      final seed = {for (final d in days) for (final p in prayers) '$d/$p': 'jamaat', '2026-10-25/fajr': 'ontime', '2026-10-25/dhuhr': 'jamaat'};
      await pumpApp(
        tester,
        settings: AppSettings(theme: theme, school: School.shafii, names: PrayerNameScript.english),
        now: DateTime.parse('2026-10-25T15:48:00+05:00'),
        marks: const {
          '2026-10-25': {'fajr': 'ontime', 'dhuhr': 'jamaat'},
        },
        seedMarks: seed,
      );
      await expectLater(find.byType(PrayerApp), matchesGoldenFile('goldens/$name.png'));
    });
  }

  // Night: the arc turns over, sunset to sunrise, with the moon and "to Fajr".
  testWidgets('today_night_time', (tester) async {
    await pumpApp(
      tester,
      settings: const AppSettings(school: School.shafii, names: PrayerNameScript.english),
      now: DateTime.parse('2026-10-09T22:30:00+05:00'),
      marks: const {
        '2026-10-09': {'fajr': 'ontime', 'dhuhr': 'jamaat', 'asr': 'jamaat', 'maghrib': 'jamaat'},
      },
    );
    await expectLater(find.byType(PrayerApp), matchesGoldenFile('goldens/today_night_time.png'));
  });

  // Fajr: the strip and the arc show the whole night, Fajr near its end.
  testWidgets('today_fajr_time', (tester) async {
    await pumpApp(
      tester,
      settings: const AppSettings(school: School.shafii, names: PrayerNameScript.english),
      now: DateTime.parse('2026-10-09T05:30:00+05:00'),
    );
    await expectLater(find.byType(PrayerApp), matchesGoldenFile('goldens/today_fajr_time.png'));
  });

  // Landscape: the header beside the list, both readable (not a header filling the screen).
  for (final theme in [AppThemeName.classic, AppThemeName.night]) {
    final name = 'today_landscape_${theme.name}';
    testWidgets(name, (tester) async {
      await pumpApp(
        tester,
        settings: AppSettings(theme: theme, school: School.shafii),
        marks: const {
          '2026-10-09': {'fajr': 'ontime'},
        },
        width: 2400,
        height: 1080,
      );
      await expectLater(find.byType(PrayerApp), matchesGoldenFile('goldens/$name.png'));
    });
  }
}
