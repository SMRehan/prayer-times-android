import 'package:flutter/widgets.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../data/db/app_db.dart';
import '../features/alerts/alert_sync.dart';
import '../data/settings_repository.dart';
import '../features/sync/sync_service.dart';
import 'native_api.dart';

/// Run by BackgroundRunner.kt without the app on screen: applies marks from
/// notifications and automation, then rebuilds the alert plan.
@pragma('vm:entry-point')
Future<void> backgroundMain(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  final native = NativeApi();
  final db = AppDatabase();
  try {
    await runBackgroundWork(db, native);
  } catch (e, s) {
    debugPrint('background work failed: $e\n$s');
  } finally {
    await db.close();
    await native.backgroundDone();
  }
}

/// The work itself, shared with the app's own engine when it is open.
Future<void> runBackgroundWork(AppDatabase db, NativeApi native) async {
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
  if (changed > 0 || DateTime.now().hour < 4) await drive.run();
}
