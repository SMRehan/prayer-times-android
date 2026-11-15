import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/location/location_update.dart';
import '../../l10n/app_localizations.dart';
import '../../platform/native_api.dart';
import '../settings/location_screens.dart' show cityIndexProvider;
import 'alert_sync.dart';

final nativeApiProvider = Provider<NativeApi>((ref) => NativeApi());

final alertSyncProvider = Provider<AlertSync>((ref) {
  final clock = ref.watch(clockProvider);
  return AlertSync(
    ref.watch(databaseProvider),
    ref.watch(nativeApiProvider),
    clock: clock.now,
    marks: ref.watch(marksRepositoryProvider),
  );
});

/// Where a notification asked to go (`/qibla`, `/today`), for the router.
class RouteRequest extends Notifier<String?> {
  @override
  String? build() => null;

  void request(String? route) => state = route;
}

final routeRequestProvider = NotifierProvider<RouteRequest, String?>(RouteRequest.new);

/// Keeps Android's alert plan current while the app runs: at start, after
/// any settings or marks change, and when native code queued work.
final alertControllerProvider = Provider<AlertController>((ref) {
  final c = AlertController(ref);
  ref.onDispose(c.dispose);
  c.start();
  return c;
});

class AlertController {
  AlertController(this.ref);

  final Ref ref;
  Timer? _debounce;
  StreamSubscription<Object?>? _marks;
  bool _running = false;
  bool _again = false;

  AlertSync get sync => ref.read(alertSyncProvider);

  void start() {
    final native = ref.read(nativeApiProvider);
    native.listen((method, args) async {
      switch (method) {
        case 'background':
          if (args == 'location') await _checkLocation();
          await refresh();
        case 'openRoute':
          if (args is String) ref.read(routeRequestProvider.notifier).request(args);
      }
    });
    native.launchRoute().then((r) {
      if (r != null) ref.read(routeRequestProvider.notifier).request(r);
    });
    ref.listen(settingsProvider, (_, _) => schedule(), fireImmediately: false);
    // Every mark, old ones too: the feed's watch week and owed list depend on the past (making up a prayer
    // from last week must reach the watch and the widgets).
    _marks = ref
        .read(marksRepositoryProvider)
        .watchBetween('0000-01-01', '9999-12-31')
        .skip(1)
        .listen((_) => schedule());
    refresh();
  }

  /// "Update automatically" while the app is open: the same check the background run makes.
  Future<void> _checkLocation() async {
    final s = ref.read(currentSettingsProvider);
    if (!s.autoLocation) return;
    final fix = await ref.read(nativeApiProvider).currentLocation();
    final next = movedTo(fix, s.place, await ref.read(cityIndexProvider.future), lookupL(const Locale('en')).myLocation);
    if (next == null) return;
    final repo = ref.read(settingsRepositoryProvider);
    await repo.set('places', placesAfterSwitch(s.place, s.savedPlaces, next));
    await repo.set('place', next);
  }

  /// Rebuilds soon; several changes in a row cost one rebuild.
  void schedule() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), refresh);
  }

  Future<void> refresh() async {
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    try {
      await sync.processQueue();
      await sync.push();
    } catch (e, s) {
      debugPrint('alert refresh failed: $e\n$s');
    } finally {
      _running = false;
      if (_again) {
        _again = false;
        unawaited(refresh());
      }
    }
  }

  void dispose() {
    _debounce?.cancel();
    _marks?.cancel();
  }
}
