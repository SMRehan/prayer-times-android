/// Shared setup for render tests: fixed clock, real fonts, a phone-sized view.
library;

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:prayertimes/app/app.dart';
import 'package:prayertimes/app/providers.dart';
import 'package:prayertimes/core/clock.dart';
import 'package:prayertimes/core/sync/mark_event.dart';
import 'package:prayertimes/data/db/app_db.dart';
import 'package:prayertimes/data/settings_repository.dart';
import 'package:prayertimes/features/alerts/alert_controller.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// The Today board's moment: Fri 9 Oct 2026, 03:48 PM PKT.
final boardNow = DateTime.parse('2026-10-09T15:48:00+05:00');

class FixedClock implements Clock {
  const FixedClock(this.at);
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
  // Arabic prayer names in the English interface (a variable font, one file).
  final naskh = FontLoader('NotoNaskhArabic')..addFont(rootBundle.load('assets/fonts/NotoNaskhArabic.ttf'));
  await naskh.load();
}

Future<void> setUpRender() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  // The Qibla board's reading: facing 280°, accuracy high, phone flat.
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockStreamHandler(
    const EventChannel('app.prayertimes/compass'),
    MockStreamHandler.inline(onListen: (args, sink) {
      sink.success({'available': true, 'heading': 280.0, 'accuracy': 3, 'flat': true});
    }),
  );
  tzdata.initializeTimeZones();
  await initializeDateFormatting();
  await _loadFonts();
}

/// Pumps the whole app at [now] with [settings] and goes to [route].
Future<void> pumpApp(
  WidgetTester tester, {
  required AppSettings settings,
  DateTime? now,
  String? route,
  Map<String, Map<String, String>> marks = const {},
  Map<String, String> seedMarks = const {},
  double height = 2400,
  double width = 1080,
  List<Override> overrides = const [],
}) async {
  final at = now ?? boardNow;
  tester.view
    ..physicalSize = Size(width, height)
    ..devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      databaseProvider.overrideWith((ref) {
        final db = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
        ref.onDispose(db.close);
        return db;
      }),
      clockProvider.overrideWithValue(FixedClock(at)),
      // Not started (no native calls), but disposed like the real one so its debounce timer never
      // outlives the test.
      alertControllerProvider.overrideWith((ref) {
        final c = AlertController(ref);
        ref.onDispose(c.dispose);
        return c;
      }),
      nowProvider.overrideWith((ref) => Stream.value(at)),
      settingsProvider.overrideWith((ref) => Stream.value(settings)),
      marksForDayProvider.overrideWith((ref, date) => Stream.value(marks[date.iso] ?? const {})),
      ...overrides,
    ],
    child: const PrayerApp(),
  ));
  await tester.pumpAndSettle();
  if (seedMarks.isNotEmpty) {
    final container = ProviderScope.containerOf(tester.element(find.byType(PrayerApp)));
    final repo = container.read(marksRepositoryProvider);
    for (final e in seedMarks.entries) {
      await repo.markHere(e.key, MarkStatus.tryParse(e.value)!);
    }
    await tester.pumpAndSettle();
  }
  // The router is app-wide, so a test always says where it starts.
  final container = ProviderScope.containerOf(tester.element(find.byType(PrayerApp)));
  container.read(routeRequestProvider.notifier).request(route ?? '/today');
  await tester.pumpAndSettle();
}
