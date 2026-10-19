import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../alerts/alert_controller.dart';
import 'sync_service.dart';

final syncServiceProvider = Provider<SyncService>((ref) => SyncService(
      db: ref.watch(databaseProvider),
      marks: ref.watch(marksRepositoryProvider),
      settings: ref.watch(settingsRepositoryProvider),
      native: ref.watch(nativeApiProvider),
    ));

/// True while a sync runs, for the Backup and sync screen.
class SyncBusy extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool v) => state = v;
}

final syncBusyProvider = NotifierProvider<SyncBusy, bool>(SyncBusy.new);

/// When the app is open: sync at start, 30 s after a mark, 10 min after a
/// settings change (docs/design/data-and-backup.md, "When things move").
final syncControllerProvider = Provider<SyncController>((ref) {
  final c = SyncController(ref);
  ref.onDispose(c.dispose);
  c.start();
  return c;
});

class SyncController {
  SyncController(this.ref);

  final Ref ref;
  Timer? _timer;
  StreamSubscription<Object?>? _marks;

  void start() {
    if (!SyncService.configured) return;
    _marks = ref.read(marksRepositoryProvider).watchBetween('0000-01-01', '9999-12-31').skip(1).listen((_) => later(const Duration(seconds: 30)));
    ref.listen(settingsProvider, (prev, next) {
      final a = prev?.value, b = next.value;
      if (a == null || b == null || !b.syncOn) return;
      // Its own bookkeeping (last sync, devices, error) doesn't count.
      if (a.syncLast != b.syncLast || a.syncDevices.join() != b.syncDevices.join() || a.syncError != b.syncError) return;
      later(const Duration(minutes: 10));
    });
    later(const Duration(seconds: 5));
  }

  /// Runs once after [delay]; a sooner request replaces a later one.
  void later(Duration delay) {
    _timer?.cancel();
    _timer = Timer(delay, now);
  }

  Future<SyncOutcome> now() async {
    _timer?.cancel();
    final busy = ref.read(syncBusyProvider.notifier);
    if (ref.read(syncBusyProvider)) return SyncOutcome.done;
    busy.set(true);
    try {
      return await ref.read(syncServiceProvider).run();
    } finally {
      busy.set(false);
    }
  }

  void dispose() {
    _timer?.cancel();
    _marks?.cancel();
  }
}
