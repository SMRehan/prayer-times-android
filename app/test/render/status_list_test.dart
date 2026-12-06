/// The Week view's 7 days and the shared status list: tiles open it, "to make up" opens it, Made up and Undo.
@Tags(['render'])
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/app/app.dart';
import 'package:prayertimes/app/providers.dart';
import 'package:prayertimes/core/engine/rules.dart';
import 'package:prayertimes/core/tracker/status_list.dart' show MissedBadge;
import 'package:prayertimes/data/settings_repository.dart';
import 'package:prayertimes/features/tracker/calendar_screen.dart' show owedProvider;
import 'package:prayertimes/features/tracker/status_list_screen.dart';

import 'harness.dart';
import 'tracker_render_test.dart' show boardMarks;

const _settings = AppSettings(school: School.shafii, names: PrayerNameScript.english);

Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).first);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(setUpRender);

  testWidgets('week view shows exactly 7 days, today first, the earliest last', (tester) async {
    await pumpApp(tester, settings: _settings, route: '/calendar', seedMarks: boardMarks(), height: 3400);
    // Fri 9 Oct (today) back to Sat 3 Oct; Fri 2 Oct, the old 8th row, is gone.
    const days = ['Fri 9', 'Thu 8', 'Wed 7', 'Tue 6', 'Mon 5', 'Sun 4', 'Sat 3'];
    final tops = [for (final d in days) tester.getTopLeft(find.text(d)).dy];
    expect(tops, orderedEquals([...tops]..sort()));
    expect(find.text('Fri 2'), findsNothing);
  });

  testWidgets('a status tile opens the list with that status selected, on the last 7 days', (tester) async {
    await pumpApp(tester, settings: _settings, route: '/calendar', seedMarks: boardMarks(), height: 3400);
    await tester.tap(find.bySemanticsLabel(RegExp(r'^\d+ With jamaat$')));
    await tester.pumpAndSettle();
    expect(find.byType(StatusListScreen), findsOneWidget);
    expect(find.text('Last 7 days'), findsOneWidget);
    expect(find.text('Prayed with jamaat.'), findsOneWidget);
    // Only the Made up tile label: no row has a Made up button.
    expect(find.text('Made up'), findsOneWidget);
  });

  testWidgets('the old make-up route opens the list on Missed, newest first, with a Made up button per row', (tester) async {
    await pumpApp(tester, settings: _settings, route: '/calendar/make-up', seedMarks: boardMarks(), height: 3400);
    expect(find.byType(StatusListScreen), findsOneWidget);
    expect(find.textContaining('Not prayed and not made up yet'), findsOneWidget);
    // Last 7 days: only Thu 8 Oct Fajr was missed; the older ones are behind All dates.
    expect(find.text('Made up'), findsNWidgets(2)); // the tile label and the one row button
    expect(find.textContaining('more before'), findsOneWidget);
    await _tapText(tester, 'All dates');
    expect(find.text('Made up').evaluate().length, greaterThan(2));
    // Fri 2 Oct is above Thu 1 Oct: the latest day is at the top.
    expect(tester.getTopLeft(find.text('Fri 2 Oct').first).dy, lessThan(tester.getTopLeft(find.text('Thu 1 Oct').first).dy));
  });

  testWidgets('Made up marks the prayer made up and Undo puts it back', (tester) async {
    await pumpApp(tester, settings: _settings, route: '/calendar/list?status=missed', seedMarks: boardMarks(), height: 3400);
    final container = ProviderScope.containerOf(tester.element(find.byType(PrayerApp)));
    final repo = container.read(marksRepositoryProvider);
    expect((await repo.between('2026-10-08', '2026-10-08'))['2026-10-08/fajr'], 'missed');
    await tester.tap(find.bySemanticsLabel(RegExp(r'^Made up: Fajr, Thu 8 Oct')));
    await tester.pumpAndSettle();
    expect((await repo.between('2026-10-08', '2026-10-08'))['2026-10-08/fajr'], 'madeup');
    expect(find.textContaining('marked made up'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect((await repo.between('2026-10-08', '2026-10-08'))['2026-10-08/fajr'], 'missed');
  });

  testWidgets('sort and group chips change the order and the grouping', (tester) async {
    await pumpApp(tester, settings: _settings, route: '/calendar/list?status=missed', seedMarks: boardMarks(), height: 3400);
    await _tapText(tester, 'All dates');
    await _tapText(tester, 'Newest first, By date');
    await _tapText(tester, 'Oldest first');
    await _tapText(tester, 'By prayer');
    await tester.tapAt(const Offset(10, 10)); // close the sheet
    await tester.pumpAndSettle();
    expect(find.text('Oldest first, By prayer'), findsOneWidget);
  });

  testWidgets('a paged-back week tile opens the list on that week', (tester) async {
    await pumpApp(tester, settings: _settings, route: '/calendar/list?status=missed&from=2026-09-26&to=2026-10-02', seedMarks: boardMarks(), height: 3400);
    expect(find.text('Sat 26 Sep to Fri 2 Oct'), findsOneWidget);
  });

  testWidgets('the Calendar badge and the list count the same prayers to make up (badge and list)', (tester) async {
    await pumpApp(
      tester,
      settings: const AppSettings(school: School.shafii, names: PrayerNameScript.english, missedBadge: MissedBadge.allTime),
      route: '/calendar/list?status=missed',
      seedMarks: boardMarks(),
      height: 3400,
    );
    final container = ProviderScope.containerOf(tester.element(find.byType(PrayerApp)));
    final owed = container.read(owedProvider);
    // boardNow is Fri 9 Oct, 15:48: Fajr and Dhuhr have ended, Asr is on now (not missed), Maghrib and Isha are to come.
    expect(owed.where((k) => k.startsWith('2026-10-09')), isEmpty); // both are marked in the board
    expect(owed, contains('2026-10-08/fajr'));
    expect(owed, contains('2026-09-22/fajr')); // unmarked and ended, after the first marked day (21 Sep)
    expect(owed, isNot(contains('2026-09-20/fajr'))); // before anything was marked
    final dates = [for (final k in owed) k.split('/').first];
    expect(dates, orderedEquals([...dates]..sort())); // oldest first
    // The nav badge shows that number.
    expect(find.bySemanticsLabel(RegExp('Calendar, ${owed.length} prayers to make up')), findsOneWidget);
    // The list, on All dates, shows the same number on its Missed tile.
    await _tapText(tester, 'All dates');
    expect(find.bySemanticsLabel(RegExp('^${owed.length} Missed\\b')), findsOneWidget);
  });

  testWidgets("today's ended but unmarked prayers count; the one on now does not", (tester) async {
    await pumpApp(tester, settings: _settings, route: '/calendar', seedMarks: const {'2026-10-08/isha': 'jamaat'});
    final container = ProviderScope.containerOf(tester.element(find.byType(PrayerApp)));
    final owed = container.read(owedProvider);
    // Tracking starts Oct 8: Oct 8 Fajr..Maghrib (4) + today's Fajr and Dhuhr (ended); not Asr (on now).
    expect(owed, [
      '2026-10-08/fajr', '2026-10-08/dhuhr', '2026-10-08/asr', '2026-10-08/maghrib',
      '2026-10-09/fajr', '2026-10-09/dhuhr',
    ]);
  });

  testWidgets("the Missed tile counts today's ended but unmarked prayers, as the grid shows them", (tester) async {
    // Tracking starts Oct 8. boardNow is Fri 9 Oct 15:48: Fajr and Dhuhr have ended unmarked (Asr is on now).
    await pumpApp(tester, settings: _settings, route: '/calendar', seedMarks: const {'2026-10-08/isha': 'jamaat'});
    // Oct 8: Fajr, Dhuhr, Asr, Maghrib unmarked (4) + today's Fajr and Dhuhr (2).
    expect(find.bySemanticsLabel(RegExp(r'^6 Missed$')), findsOneWidget);
    // The list agrees.
    await tester.tap(find.bySemanticsLabel(RegExp(r'^6 Missed$')));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp(r'^6 Missed$')), findsOneWidget);
  });

  // First mark Fri 1 Aug 2026; boardNow is Fri 9 Oct 15:48 (today's Fajr and Dhuhr have ended, Asr is on now).
  const earlyMark = {'2026-08-01/fajr': 'jamaat'};
  for (final (badge, owed) in [
    (MissedBadge.off, 0),
    (MissedBadge.last7, 6 * 5 + 2), // Oct 3 to Oct 8, plus today's two
    (MissedBadge.last30, 29 * 5 + 2), // Sep 10 to Oct 8, plus today's two
    (MissedBadge.allTime, 4 + 68 * 5 + 2), // Aug 1 (4 left), Aug 2 to Oct 8, plus today's two
  ]) {
    testWidgets('Missed badge ${badge.name}: the Calendar badge counts $owed', (tester) async {
      await pumpApp(
        tester,
        settings: AppSettings(school: School.shafii, names: PrayerNameScript.english, missedBadge: badge),
        route: '/calendar',
        seedMarks: earlyMark,
      );
      expect(ProviderScope.containerOf(tester.element(find.byType(PrayerApp))).read(owedProvider).length, owed);
      expect(find.bySemanticsLabel(RegExp('^Calendar, $owed prayers to make up')), owed == 0 ? findsNothing : findsOneWidget);
    });
  }

  testWidgets("the badge's route opens the list on the setting's range", (tester) async {
    await pumpApp(
      tester,
      settings: const AppSettings(school: School.shafii, names: PrayerNameScript.english, missedBadge: MissedBadge.last30),
      route: '/calendar/make-up',
      seedMarks: earlyMark,
    );
    expect(find.text('Last 30 days'), findsOneWidget);
  });

  testWidgets('a Week tile opens the last 7 days whatever the setting says', (tester) async {
    await pumpApp(
      tester,
      settings: const AppSettings(school: School.shafii, names: PrayerNameScript.english, missedBadge: MissedBadge.allTime),
      route: '/calendar',
      seedMarks: earlyMark,
    );
    await tester.tap(find.bySemanticsLabel(RegExp(r'^\d+ Missed$')));
    await tester.pumpAndSettle();
    expect(find.text('Last 7 days'), findsOneWidget);
  });

  testWidgets('Settings › Notifications offers the Missed badge range and saves it', (tester) async {
    await pumpApp(tester, settings: _settings, route: '/more/notifications', height: 6000);
    expect(find.text('Missed badge'), findsOneWidget);
    final container = ProviderScope.containerOf(tester.element(find.byType(PrayerApp)));
    await tester.tap(find.text('All dates').last);
    await tester.pumpAndSettle();
    expect((await container.read(settingsRepositoryProvider).read()).missedBadge, MissedBadge.allTime);
    await tester.tap(find.text('Off').last);
    await tester.pumpAndSettle();
    expect((await container.read(settingsRepositoryProvider).read()).missedBadge, MissedBadge.off);
  });
}
