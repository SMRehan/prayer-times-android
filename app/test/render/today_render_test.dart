/// Renders Today at the board's moment (Fri 9 Oct 2026, 3:48 PM PKT,
/// Shafi'i, Fajr on time, Dhuhr with jamaat) to PNGs for comparing with
/// design/canvas/project/Main.dc.html. Regenerate with
/// `flutter test --update-goldens --tags render`.
@Tags(['render'])
library;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:prayertimes/app/app.dart';
import 'package:prayertimes/app/providers.dart';
import 'package:prayertimes/core/clock.dart';
import 'package:prayertimes/core/engine/rules.dart';
import 'package:prayertimes/data/settings_repository.dart';
import 'package:prayertimes/ui/theme/app_theme.dart';
import 'package:timezone/data/latest_10y.dart' as tzdata;

class _FixedClock implements Clock {
  const _FixedClock(this.at);
  final DateTime at;
  @override
  DateTime now() => at;
}

Future<void> _loadFonts() async {
  final families = {
    'IBMPlexSans': ['Regular', 'Medium', 'SemiBold'],
    'NotoNastaliqUrdu': ['Regular', 'SemiBold'],
  };
  for (final MapEntry(key: family, value: weights) in families.entries) {
    final loader = FontLoader(family);
    for (final w in weights) {
      loader.addFont(rootBundle.load('assets/fonts/$family-$w.ttf'));
    }
    await loader.load();
  }
}

void main() {
  setUpAll(() async {
    tzdata.initializeTimeZones();
    await initializeDateFormatting();
    await _loadFonts();
  });

  final now = DateTime.parse('2026-10-09T15:48:00+05:00');

  for (final theme in [AppThemeName.classic, AppThemeName.night]) {
    for (final urdu in [false, true]) {
      final name = 'today_${theme.name}${urdu ? '_ur' : ''}';
      testWidgets(name, (tester) async {
        tester.view
          ..physicalSize = const Size(1080, 2400)
          ..devicePixelRatio = 2.625;
        addTearDown(tester.view.reset);
        final settings = AppSettings(theme: theme, school: School.shafii, urduInterface: urdu);
        await tester.pumpWidget(ProviderScope(
          overrides: [
            clockProvider.overrideWithValue(_FixedClock(now)),
            nowProvider.overrideWith((ref) => Stream.value(now)),
            settingsProvider.overrideWith((ref) => Stream.value(settings)),
            marksForDayProvider.overrideWith((ref, date) => Stream.value(
                  date.iso == '2026-10-09' ? {'fajr': 'ontime', 'dhuhr': 'jamaat'} : const {},
                )),
          ],
          child: const PrayerApp(),
        ));
        await tester.pumpAndSettle();
        await expectLater(find.byType(PrayerApp), matchesGoldenFile('goldens/$name.png'));
      });
    }
  }
}
