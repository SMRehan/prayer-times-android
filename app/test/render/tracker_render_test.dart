/// Renders the Calendar (Week, Month, Year) and To make up with the Week
/// board's marks, for comparing with CalendarWeek, Calendar and MakeUp.dc.html.
@Tags(['render'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/app/app.dart';
import 'package:prayertimes/core/engine/rules.dart';
import 'package:prayertimes/data/settings_repository.dart';
import 'package:prayertimes/ui/theme/app_theme.dart';

import 'harness.dart';

/// The Week board: J jamaat, O on time, L late, M missed, R made up.
Map<String, String> boardMarks() {
  const grid = {
    '2026-10-03': 'JJOJO',
    '2026-10-04': 'OJJJJ',
    '2026-10-05': 'LOJJO',
    '2026-10-06': 'OJJOR',
    '2026-10-07': 'JOJJJ',
    '2026-10-08': 'MJOJJ',
    '2026-10-09': 'OJ',
  };
  const word = {'J': 'jamaat', 'O': 'ontime', 'L': 'late', 'M': 'missed', 'R': 'madeup'};
  const prayers = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
  return {
    for (final MapEntry(key: d, value: m) in grid.entries)
      for (var i = 0; i < m.length; i++) '$d/${prayers[i]}': word[m[i]]!,
    '2026-09-21/isha': 'missed',
    '2026-09-25/fajr': 'missed',
    '2026-09-25/dhuhr': 'missed',
    '2026-09-25/asr': 'missed',
    '2026-09-25/maghrib': 'missed',
    '2026-09-25/isha': 'missed',
  };
}

void main() {
  setUpAll(setUpRender);

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).first);
    await tester.pumpAndSettle();
  }

  for (final theme in [AppThemeName.classic, AppThemeName.night]) {
    for (final (mode, label) in [('week', null), ('month', 'Month'), ('year', 'Year')]) {
      final file = 'calendar_${mode}_${theme.name}';
      testWidgets(file, (tester) async {
        await pumpApp(
          tester,
          settings: AppSettings(theme: theme, school: School.shafii),
          route: '/calendar',
          seedMarks: boardMarks(),
          height: 3400,
        );
        if (label != null) await tap(tester, label);
        await expectLater(find.byType(PrayerApp), matchesGoldenFile('goldens/$file.png'));
      });
    }
  }

  testWidgets('islamic_dates_classic', (tester) async {
    await pumpApp(tester, settings: const AppSettings(school: School.shafii), route: '/calendar/islamic', height: 6000);
    await expectLater(find.byType(PrayerApp), matchesGoldenFile('goldens/islamic_dates_classic.png'));
  });

  testWidgets('date_picker', (tester) async {
    await pumpApp(tester, settings: const AppSettings(school: School.shafii));
    await tester.tap(find.bySemanticsLabel(RegExp('Choose a date')));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(RegExp('Friday 16 October')));
    await tester.pumpAndSettle();
    await expectLater(find.byType(PrayerApp), matchesGoldenFile('goldens/date_picker.png'));
    await tap(tester, 'Show times');
    expect(find.text('Fri 16 Oct'), findsOneWidget);
  });

  testWidgets('make_up_classic', (tester) async {
    await pumpApp(
      tester,
      settings: const AppSettings(school: School.shafii),
      route: '/calendar/make-up',
      seedMarks: boardMarks(),
      height: 2400,
    );
    await expectLater(find.byType(PrayerApp), matchesGoldenFile('goldens/make_up_classic.png'));
  });

  testWidgets('mark_sheet_after_jamaat', (tester) async {
    await pumpApp(
      tester,
      settings: const AppSettings(school: School.shafii),
      now: DateTime.parse('2026-10-09T15:58:00+05:00'),
    );
    await tap(tester, 'Mark Asr prayed');
    await expectLater(find.byType(PrayerApp), matchesGoldenFile('goldens/mark_sheet.png'));
    await tap(tester, 'With jamaat');
    expect(find.text('Asr with jamaat. 27 times the reward'), findsOneWidget);
  });

  testWidgets('calendar_week_classic_ur', (tester) async {
    await pumpApp(
      tester,
      settings: const AppSettings(school: School.shafii, urduInterface: true),
      route: '/calendar',
      seedMarks: boardMarks(),
      height: 3400,
    );
    await expectLater(find.byType(PrayerApp), matchesGoldenFile('goldens/calendar_week_classic_ur.png'));
  });
}
