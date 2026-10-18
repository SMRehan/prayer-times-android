import 'package:flutter/widgets.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../data/db/app_db.dart';
import '../features/alerts/alert_sync.dart';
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
  await sync.processQueue();
  await sync.push();
}
