import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/app_update.dart';
import '../../data/app_update_service.dart';
import '../alerts/alert_controller.dart' show nativeApiProvider;

final appUpdateServiceProvider = Provider<AppUpdateService>((ref) => AppUpdateService());

/// The installed version (name and code), from Android; null where there is no Android (tests).
final installedVersionProvider = FutureProvider<({String name, int code})?>((ref) => ref.read(nativeApiProvider).appVersion());

/// The connected watch's version, as it last told the phone; refreshed when the app comes back.
final watchVersionProvider = FutureProvider<({bool connected, int? code, String? name})>((ref) => ref.read(nativeApiProvider).watchVersion());

/// What to offer: the latest release found, when the phone or the watch is behind it. Null when both are
/// up to date, the check is off, or nothing is known yet.
final appUpdateProvider = Provider<UpdateOffer?>((ref) {
  final s = ref.watch(currentSettingsProvider);
  if (!s.updateCheck) return null;
  final watch = ref.watch(watchVersionProvider).value;
  return UpdateOffer.of(
    AppRelease.fromJson(s.updateLatest),
    phoneCode: ref.watch(installedVersionProvider).value?.code,
    watchCode: watch?.code,
  );
});

/// True while a check runs, for More › About.
class AppUpdateBusy extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool v) => state = v;
}

final appUpdateBusyProvider = NotifierProvider<AppUpdateBusy, bool>(AppUpdateBusy.new);

/// Looks for a new version on GitHub while the app is open: a few seconds after it starts, when it comes
/// back, and at once when the setting is turned on; at most once a day (six hours after a failed check).
final appUpdateControllerProvider = Provider<AppUpdateController>((ref) {
  final c = AppUpdateController(ref);
  ref.onDispose(c.dispose);
  c.start();
  return c;
});

class AppUpdateController {
  AppUpdateController(this.ref);

  final Ref ref;
  Timer? _first;

  static const _afterSuccess = Duration(hours: 24);
  static const _afterFailure = Duration(hours: 6);

  void start() {
    ref.listen(settingsProvider, (prev, next) {
      final a = prev?.value, b = next.value;
      if (a != null && b != null && !a.updateCheck && b.updateCheck) now();
    });
    _first = Timer(const Duration(seconds: 5), maybeCheck);
  }

  /// Checks when the last check is old enough.
  Future<void> maybeCheck() async {
    final s = ref.read(currentSettingsProvider);
    if (ref.read(settingsProvider).value == null || !s.updateCheck) return;
    final at = s.updateCheckedAt;
    if (at != null && ref.read(clockProvider).now().difference(at) < (s.updateCheckFailed ? _afterFailure : _afterSuccess)) return;
    await now();
  }

  /// Checks now (the setting was turned on, or Check now was tapped).
  Future<void> now() async {
    final s = ref.read(currentSettingsProvider);
    if (!s.updateCheck || ref.read(appUpdateBusyProvider)) return;
    // Without Android there is nothing to compare with, so no request is made.
    if (await ref.read(installedVersionProvider.future) == null) return;
    final busy = ref.read(appUpdateBusyProvider.notifier);
    busy.set(true);
    try {
      final result = await ref.read(appUpdateServiceProvider).check();
      final repo = ref.read(settingsRepositoryProvider);
      // A failed check keeps what the last good one found.
      if (!result.failed) await repo.set('updateLatest', result.release?.toJson() ?? const <String, Object?>{});
      await repo.set('updateCheckedAt', ref.read(clockProvider).now().millisecondsSinceEpoch);
      await repo.set('updateCheckFailed', result.failed);
    } finally {
      busy.set(false);
    }
  }

  void dispose() => _first?.cancel();
}
