import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/engine/day_times.dart';
import '../../core/engine/hijri.dart';
import '../../data/hijri_online_service.dart';
import '../../data/settings_repository.dart';

final hijriOnlineServiceProvider = Provider<HijriOnlineService>((ref) => HijriOnlineService());

/// True while an online Hijri check runs, for Settings › Hijri date.
class HijriOnlineBusy extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool v) => state = v;
}

final hijriOnlineBusyProvider = NotifierProvider<HijriOnlineBusy, bool>(HijriOnlineBusy.new);

/// When the app is open: confirm the month start online (Settings › Hijri date › Confirm online) at
/// start, when the app comes back, every half hour while it stays open, and at once when the setting is
/// turned on. It only asks while the date (today's or tomorrow's) is expected or only confirmed by hand,
/// at most every two hours (half an hour after a failed check).
final hijriOnlineControllerProvider = Provider<HijriOnlineController>((ref) {
  final c = HijriOnlineController(ref);
  ref.onDispose(c.dispose);
  c.start();
  return c;
});

class HijriOnlineController {
  HijriOnlineController(this.ref);

  final Ref ref;
  Timer? _first;
  Timer? _tick;

  static const _afterSuccess = Duration(hours: 2);
  static const _afterFailure = Duration(minutes: 30);

  void start() {
    ref.listen(settingsProvider, (prev, next) {
      final a = prev?.value, b = next.value;
      if (a != null && b != null && !a.hijriOnline && b.hijriOnline) now();
    });
    _first = Timer(const Duration(seconds: 3), maybeCheck);
    _tick = Timer.periodic(const Duration(minutes: 30), (_) => maybeCheck());
  }

  /// Today's date in Pakistan, whose committee and newspaper the sources follow.
  CivilDate get _pakistanToday => CivilDate.of(ref.read(clockProvider).now().toUtc().add(const Duration(hours: 5)));

  /// True when the date needs confirming: today's or tomorrow's month is only expected, or only
  /// confirmed by hand.
  static bool needed(AppSettings s, CivilDate today) {
    if (!s.hijriOnline || s.hijriSource != HijriSource.pakistan) return false;
    final cal = s.hijri;
    if (cal is! PakistanHijri) return false;
    for (final d in [today, today.addDays(1)]) {
      final h = cal.of(d);
      if (h.expected) return true;
      final ym = (h.year, h.month);
      final onlyByHand = cal.confirmed.containsKey(ym) && !cal.knowsOnline(h.year, h.month) && !PakistanHijri.announced.containsKey(ym);
      if (onlyByHand) return true;
    }
    return false;
  }

  /// Checks if the date needs it and the last check isn't too recent.
  Future<void> maybeCheck() async {
    final s = ref.read(currentSettingsProvider);
    if (ref.read(settingsProvider).value == null || !needed(s, _pakistanToday)) return;
    final at = s.hijriOnlineAt;
    if (at != null) {
      final wait = s.hijriOnlineFrom == null ? _afterFailure : _afterSuccess;
      if (ref.read(clockProvider).now().difference(at) < wait) return;
    }
    await now();
  }

  /// Checks now (the setting was turned on, or Check now was tapped).
  Future<void> now() async {
    final s = ref.read(currentSettingsProvider);
    if (!s.hijriOnline || ref.read(hijriOnlineBusyProvider)) return;
    final busy = ref.read(hijriOnlineBusyProvider.notifier);
    busy.set(true);
    try {
      final previous = s.onlineStarts;
      final result = await ref
          .read(hijriOnlineServiceProvider)
          .check(
            known: {for (final e in previous.entries) e.key: e.value.starts, ...PakistanHijri.announced},
            today: _pakistanToday,
          );
      final repo = ref.read(settingsRepositoryProvider);
      if (result.starts.isNotEmpty) {
        final from = result.from!.name;
        final cutoff = _pakistanToday.addDays(-730);
        await repo.set('hijriOnlineStarts', {
          for (final MapEntry(:key, :value) in s.hijriOnlineStarts.entries)
            if ((value['starts'] ?? '').compareTo(cutoff.iso) >= 0) key: value,
          for (final MapEntry(key: (y, m), :value) in result.starts.entries)
            PakistanHijri.monthKey(y, m): {'starts': value.iso, 'from': from},
        });
      }
      await repo.set('hijriOnlineAt', ref.read(clockProvider).now().millisecondsSinceEpoch);
      await repo.set('hijriOnlineFrom', result.from?.name ?? 'none');
    } finally {
      busy.set(false);
    }
  }

  void dispose() {
    _first?.cancel();
    _tick?.cancel();
  }
}
