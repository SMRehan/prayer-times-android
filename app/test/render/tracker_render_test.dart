/// Renders the Calendar (Week, Month, Year) and the status list with the Week
/// board's marks, for comparing with CalendarWeek, Calendar and StatusList.dc.html.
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

/// A year of plausible marks, Jan to 8 Oct, from a fixed seed.
Map<String, String> yearMarks() {
  var seed = 7;
  double rnd() {
    seed = (seed * 9301 + 49297) % 233280;
    return seed / 233280;
  }

  const prayers = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
  final out = <String, String>{};
  for (var d = DateTime(2026, 1, 1); d.isBefore(DateTime(2026, 10, 9)); d = d.add(const Duration(days: 1))) {
    final iso = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    for (final p in prayers) {
      final r = rnd();
      out['$iso/$p'] = r < 0.45 ? 'jamaat' : r < 0.8 ? 'ontime' : r < 0.9 ? 'late' : r < 0.96 ? 'missed' : 'madeup';
    }
  }
  return out;
}

Future<void> tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).first);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(setUpRender);

  for (final v in YearView.values) {
    testWidgets('year_${v.name}', (tester) async {
      await pumpApp(
        tester,
        settings: AppSettings(school: School.shafii, yearView: v),
        route: '/calendar',
        seedMarks: yearMarks(),
        height: 3000,
      );
      await tap(tester, 'Year');
      await expectLater(find.byType(PrayerApp), matchesGoldenFile('goldens/year_${v.name}.png'));
    });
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

  // A streak shows as an amber pill at the top of Calendar, in every mode.
  testWidgets('calendar_week_streak', (tester) async {
    const prayers = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
    await pumpApp(
      tester,
      settings: const AppSettings(school: School.shafii),
      route: '/calendar',
      seedMarks: {
        for (final d in ['2026-10-04', '2026-10-05', '2026-10-06', '2026-10-07', '2026-10-08']) for (final p in prayers) '$d/$p': 'jamaat',
        '2026-10-09/fajr': 'ontime',
      },
      height: 3000,
    );
    await expectLater(find.byType(PrayerApp), matchesGoldenFile('goldens/calendar_week_streak.png'));
  });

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

  for (final jamaat in [false, true]) {
    testWidgets('timetable_${jamaat ? 'jamaat' : 'start'}', (tester) async {
      await pumpApp(tester, settings: const AppSettings(school: School.shafii), route: '/calendar/timetable', height: 3300);
      if (jamaat) await tap(tester, 'Jamaat times');
      await expectLater(find.byType(PrayerApp), matchesGoldenFile('goldens/timetable_${jamaat ? 'jamaat' : 'start'}.png'));
    });
  }

  // The shared status list (StatusList board): "N prayers to make up" and the old make-up route open it on Missed.
  for (final (name, route, theme) in [
    ('make_up_classic', '/calendar/make-up', AppThemeName.classic),
    ('status_list_jamaat_classic', '/calendar/list?status=jamaat', AppThemeName.classic),
    ('status_list_missed_night', '/calendar/list?status=missed', AppThemeName.night),
  ]) {
    testWidgets(name, (tester) async {
      await pumpApp(
        tester,
        settings: AppSettings(theme: theme, school: School.shafii),
        route: route,
        seedMarks: boardMarks(),
        height: 2400,
      );
      await expectLater(find.byType(PrayerApp), matchesGoldenFile('goldens/$name.png'));
    });
  }

  testWidgets('mark_sheet_after_jamaat', (tester) async {
    // English names: the button and the confirmation are found by their English text.
    await pumpApp(
      tester,
      settings: const AppSettings(school: School.shafii, names: PrayerNameScript.english),
      now: DateTime.parse('2026-10-09T15:58:00+05:00'),
    );
    await tap(tester, 'Mark Asr prayed');
    await expectLater(find.byType(PrayerApp), matchesGoldenFile('goldens/mark_sheet.png'));
    await tap(tester, 'With jamaat');
    expect(find.text('Asr with jamaat. 27 times the reward'), findsOneWidget);
  });

  testWidgets('calendar_week_classic_en', (tester) async {
    await pumpApp(
      tester,
      settings: const AppSettings(school: School.shafii, names: PrayerNameScript.english),
      route: '/calendar',
      seedMarks: boardMarks(),
      height: 3400,
    );
    await expectLater(find.byType(PrayerApp), matchesGoldenFile('goldens/calendar_week_classic_en.png'));
  });
}
