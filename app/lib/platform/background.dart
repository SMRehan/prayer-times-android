import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../core/location/location_update.dart';
import '../core/places/cities.dart';
import '../data/db/app_db.dart';
import '../features/alerts/alert_sync.dart';
import '../data/settings_repository.dart';
import '../features/sync/sync_service.dart';
import '../l10n/app_localizations.dart';
import 'native_api.dart';

/// Run by BackgroundRunner.kt without the app on screen: applies marks from
/// notifications and automation, then rebuilds the alert plan.
@pragma('vm:entry-point')
Future<void> backgroundMain([List<String> args = const []]) async {
  WidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  // As main.dart does: the plan's and the feed's dates are formatted per locale.
  await initializeDateFormatting();
  final native = NativeApi();
  final db = AppDatabase();
  try {
    // Started from a callback handle (the way a release build does it) there are no arguments: ask native.
    final reason = args.isNotEmpty ? args.first : await native.backgroundReason();
    await runBackgroundWork(db, native, reason: reason);
  } catch (e, s) {
    debugPrint('background work failed: $e\n$s');
  } finally {
    await db.close();
    await native.backgroundDone();
  }
}

/// The work itself, shared with the app's own engine when it is open.
Future<void> runBackgroundWork(AppDatabase db, NativeApi native, {String reason = ''}) async {
  // "Update automatically": the check 30 min before a phase. Moving the place first means the plan
  // pushed below already has the new times.
  if (reason == 'location') await _checkLocation(db, native);
  final sync = AlertSync(db, native);
  final changed = await sync.processQueue();
  await sync.push();
  // Backup and sync: after marks from notifications or automation, and on
  // the nightly rebuild, so other devices see them without opening the app.
  final drive = SyncService(
    db: db,
    marks: sync.marks,
    settings: SettingsRepository(db, clock: () => sync.marks.clock),
    native: native,
  );
  if (changed > 0 || DateTime.now().hour < 4) {
    await drive.run();
    // Marks or settings from other devices came in after the feed was written: write it again, so the
    // widgets and the watch show them now and not after the next rebuild.
    if (drive.lastApplied > 0) await sync.push();
  }
}

Future<void> _checkLocation(AppDatabase db, NativeApi native) async {
  final repo = SettingsRepository(db);
  final s = await repo.read();
  if (!s.autoLocation) return;
  final index = CityIndex.parse(await rootBundle.loadString('assets/cities.json'));
  final next = movedTo(await native.currentLocation(), s.place, index, lookupL(const Locale('en')).myLocation);
  if (next == null) return;
  await repo.set('places', placesAfterSwitch(s.place, s.savedPlaces, next));
  await repo.set('place', next);
}
