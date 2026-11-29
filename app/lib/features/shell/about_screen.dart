import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/app_update.dart';
import '../../core/engine/day_times.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/format.dart';
import '../../ui/haptic.dart';
import '../../ui/widgets/settings_rows.dart';
import '../alerts/alert_controller.dart' show nativeApiProvider;
import 'app_update_controller.dart';
import 'simple_screens.dart';
import 'update_card.dart';

/// About: the version, new versions, what the app can and cannot promise, and credits.
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  /// Shown until Android says which version is installed (and in tests).
  static const version = '1.0.0';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final s = ref.watch(currentSettingsProvider);
    final installed = ref.watch(installedVersionProvider).value;
    final update = ref.watch(appUpdateProvider);
    final watch = ref.watch(watchVersionProvider).value;
    final latest = s.updateCheck ? AppRelease.fromJson(s.updateLatest) : null;
    final busy = ref.watch(appUpdateBusyProvider);
    final locale = Localizations.localeOf(context).languageCode;
    String when(DateTime t) {
      final d = CivilDate.of(t);
      return d == CivilDate.of(DateTime.now()) ? fmtTime(t) : '${fmtDayShort(d, locale)} ${fmtTime(t)}';
    }

    final at = s.updateCheckedAt;
    final status = at == null
        ? l.updateNotChecked
        : s.updateCheckFailed
            ? l.updateCheckFailed(when(at))
            : l.updateUpToDate(when(at));
    return PageScaffold(title: l.aboutApp, back: true, children: [
      Note([
        l.aboutVersion(installed?.name ?? version),
        if (watch?.name case final w? when w.isNotEmpty) l.aboutWatchVersion(w),
      ].join(' · ')),
      if (update != null) UpdateCard(offer: update),
      SettingsGroup(title: l.groupUpdates, children: [
        SwitchRow(
          label: l.updateCheck,
          note: l.updateCheckNote,
          value: s.updateCheck,
          onChanged: (v) => ref.read(settingsRepositoryProvider).set('updateCheck', v),
        ),
        // A connected watch that doesn't report its version (before 1.1.1) may be behind: it can still be sent.
        if (update == null && watch != null && watch.connected && watch.code == null && latest?.watchUrl != null)
          Padding(padding: const EdgeInsets.all(8), child: UpdateNowRow(release: latest!, phone: false, watch: true)),
        if (update != null) LinkRow(label: l.updateWhatsNew, onTap: () => ref.read(nativeApiProvider).openUrl(update.release.pageUrl)),
        if (s.updateCheck && update == null)
          StatusRow(
            label: status,
            ok: busy,
            okLabel: l.updateChecking,
            action: l.updateCheckNow,
            onAction: () {
              Haptic.tap();
              ref.read(appUpdateControllerProvider).now();
            },
          ),
      ]),
      SettingsGroup(title: l.disclaimers, children: [
        Note(l.disclaimerTimes),
        Note(l.disclaimerJamaat),
        Note(l.disclaimerHijri),
        Note(l.disclaimerQibla),
        Note(l.disclaimerLocation),
        Note(l.disclaimerRuling),
      ]),
      SettingsGroup(title: l.credits, children: [
        Note(l.creditIcon),
      ]),
    ]);
  }
}
