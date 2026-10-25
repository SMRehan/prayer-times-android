import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import '../core/clock.dart';
import '../core/engine/day_times.dart';
import '../core/engine/hijri.dart';
import '../core/engine/jamaat.dart';
import '../core/engine/prayer.dart';
import '../core/engine/rules.dart';
import '../data/db/app_db.dart';
import '../data/marks_repository.dart';
import '../platform/native_api.dart';
import '../data/settings_repository.dart';
import '../features/today/today_model.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final settingsRepositoryProvider = Provider(
  (ref) => SettingsRepository(ref.watch(databaseProvider), clock: () => ref.read(marksRepositoryProvider).clock),
);

/// One repository (one clock) for the whole app. Local marks are
/// announced as `MARKED` for automation.
final marksRepositoryProvider = Provider((ref) {
  final native = NativeApi();
  return MarksRepository(ref.watch(databaseProvider), onLocal: (e) => native.broadcastMarked(e.toExtras()));
});

final settingsProvider = StreamProvider<AppSettings>((ref) => ref.watch(settingsRepositoryProvider).watch());

/// Settings, or the defaults while the database opens (no spinner on Today).
final currentSettingsProvider = Provider<AppSettings>(
  (ref) => ref.watch(settingsProvider).value ?? const AppSettings(),
);

final clockProvider = Provider<Clock>((ref) => clockFromEnvironment());

/// Ticks on every minute boundary: countdowns and the progress bar update
/// once a minute and never animate (DESIGN.md §6).
final nowProvider = StreamProvider<DateTime>((ref) {
  final clock = ref.watch(clockProvider);
  final controller = StreamController<DateTime>();
  Timer? timer;
  void schedule() {
    final now = clock.now();
    controller.add(now);
    final next = Duration(seconds: 60 - now.second, milliseconds: -now.millisecond);
    timer = Timer(next + const Duration(milliseconds: 20), schedule);
  }

  schedule();
  ref.onDispose(() {
    timer?.cancel();
    controller.close();
  });
  return controller.stream;
});

/// The Hijri calendar the user follows.
final hijriProvider = Provider<HijriCalendar>((ref) {
  final s = ref.watch(currentSettingsProvider);
  return s.hijri;
});

/// The place times are shown for (Locations).
final placeProvider = Provider<Place>((ref) => ref.watch(currentSettingsProvider.select((s) => s.place)));

final rulesProvider = Provider<PrayerRules>((ref) => ref.watch(currentSettingsProvider).rules);

final jamaatScheduleProvider = Provider<JamaatSchedule>((ref) => ref.watch(currentSettingsProvider.select((s) => s.jamaat)));

/// Engine output per date, cached while the rules and place stay the same.
final dayTimesProvider = Provider.family<DayTimes, CivilDate>((ref, date) {
  return const PrayerEngine().compute(ref.watch(placeProvider), date, ref.watch(rulesProvider));
});

final jamaatResolverProvider = Provider<JamaatResolver>((ref) {
  return JamaatResolver(ref.watch(jamaatScheduleProvider), (d) => ref.read(dayTimesProvider(d)));
});

/// Today's civil date in the place's zone.
final todayDateProvider = Provider<CivilDate>((ref) {
  final now = ref.watch(nowProvider).value ?? ref.watch(clockProvider).now();
  final zone = ref.watch(placeProvider).location;
  return CivilDate.of(tz.TZDateTime.from(now, zone));
});

/// The date Today is showing; null follows the real today.
class ViewedDate extends Notifier<CivilDate?> {
  @override
  CivilDate? build() => null;

  void show(CivilDate? date) => state = date;

  void step(int days) {
    final CivilDate today = ref.read(todayDateProvider);
    final next = (state ?? today).addDays(days);
    state = next == today ? null : next;
  }
}

final viewedDateProvider = NotifierProvider<ViewedDate, CivilDate?>(ViewedDate.new);

final marksForDayProvider = StreamProvider.family<Map<String, String>, CivilDate>(
  (ref, date) => ref.watch(marksRepositoryProvider).watchDay(date.iso),
);

final todayModelProvider = Provider<TodayModel>((ref) {
  final today = ref.watch(todayDateProvider);
  final date = ref.watch(viewedDateProvider) ?? today;
  final now = ref.watch(nowProvider).value ?? ref.watch(clockProvider).now();
  return buildToday(
    yesterday: ref.watch(dayTimesProvider(date.addDays(-1))),
    day: ref.watch(dayTimesProvider(date)),
    tomorrow: ref.watch(dayTimesProvider(date.addDays(1))),
    jamaat: ref.watch(jamaatResolverProvider),
    marks: ref.watch(marksForDayProvider(date)).value ?? const {},
    yesterdayMarks: ref.watch(marksForDayProvider(date.addDays(-1))).value ?? const {},
    now: now,
    today: today,
    silentSettings: ref.watch(currentSettingsProvider.select((s) => s.silent)),
    autoSilentOn: ref.watch(currentSettingsProvider.select((s) => s.autoSilentOn)),
    live: ref.watch(currentSettingsProvider.select((s) => s.alerts.live)),
    hijri: ref.watch(hijriProvider),
    hijriAtMaghrib: ref.watch(currentSettingsProvider.select((s) => s.hijriAtMaghrib)),
    extras: {
      for (final k in TimeKey.values)
        if (ref.watch(currentSettingsProvider.select((s) => s.extras)).contains(k.name)) k,
    },
    tomorrowFajr: ref.watch(currentSettingsProvider.select((s) => s.tomorrowFajr)),
  );
});
