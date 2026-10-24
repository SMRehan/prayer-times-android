/// Renders Reminders and a reminder's editor for comparing with the
/// Agenda and AgendaAdd boards.
@Tags(['render'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/app/app.dart';
import 'package:prayertimes/core/engine/rules.dart';
import 'package:prayertimes/core/reminders/reminder.dart';
import 'package:prayertimes/data/settings_repository.dart';
import 'package:prayertimes/ui/theme/app_theme.dart';

import 'harness.dart';

const boardReminders = [
  Reminder(id: 'masjid', title: 'Leave for the masjid'),
  Reminder(id: 'suhoor', title: 'Suhoor', anchor: ReminderAnchor.fajr, fromJamaat: false, offset: -40, days: {1, 4}),
  Reminder(id: 'kahf', title: 'Surah Al-Kahf', anchor: ReminderAnchor.fajr, fromJamaat: false, offset: 30, days: {5}),
  Reminder(id: 'adhkar', title: 'Morning adhkar', anchor: ReminderAnchor.sunrise, fromJamaat: false, offset: 15, on: false),
];

void main() {
  setUpAll(setUpRender);

  for (final (name, route) in [('reminders', '/reminders'), ('reminder_edit', '/reminders/masjid')]) {
    for (final theme in [AppThemeName.classic, AppThemeName.night]) {
      final file = '${name}_${theme.name}';
      testWidgets(file, (tester) async {
        await pumpApp(
          tester,
          settings: AppSettings(theme: theme, school: School.shafii, reminders: boardReminders),
          route: route,
          height: 3600,
        );
        await expectLater(find.byType(PrayerApp), matchesGoldenFile('goldens/$file.png'));
      });
    }
  }

  testWidgets('today_footer_reminder', (tester) async {
    await pumpApp(
      tester,
      settings: const AppSettings(school: School.shafii, reminders: boardReminders),
      now: DateTime.parse('2026-10-09T15:30:00+05:00'),
      height: 3600,
    );
    // The time is wrapped in direction isolates, so match the parts.
    expect(find.textContaining(RegExp(r'Leave for the masjid, .03:45 PM')), findsOneWidget);
  });
}
