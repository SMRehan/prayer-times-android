import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/engine/hijri.dart';
import '../../data/settings_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/format.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/settings_rows.dart';
import '../shell/simple_screens.dart';

/// Hijri date (HijriSettings board): which calendar, a manual shift and
/// whether the date changes at Maghrib.
class HijriSettingsScreen extends ConsumerWidget {
  const HijriSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final c = context.c;
    final s = ref.watch(currentSettingsProvider);
    final repo = ref.read(settingsRepositoryProvider);
    final today = ref.watch(todayDateProvider);
    final locale = Localizations.localeOf(context).languageCode;
    String show(HijriDate h) => locale == 'ur' ? h.ur : h.en;
    final current = s.hijri.of(today);

    String preview(HijriSource src) {
      final cal = switch (src) {
        HijriSource.pakistan => PakistanHijri(adjustDays: s.hijriAdjust),
        HijriSource.calculated => CalculatedHijri(adjustDays: s.hijriAdjust),
      };
      final h = cal.of(today);
      return h.expected ? l.expected(show(h)) : show(h);
    }

    return PageScaffold(title: l.hijriDate, back: true, children: [
      SettingsGroup(title: l.hijriToday(fmtDayLong(today, locale)), children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(current.expected ? l.expected(current.en) : current.en, style: context.type.title.copyWith(color: c.ink)),
            Text(current.ur,
                locale: const Locale('ur'),
                textDirection: TextDirection.rtl,
                style: AppText.urduList.copyWith(fontSize: 18, color: c.ink2)),
          ]),
        ),
      ]),
      SettingsGroup(title: l.follow, children: [
        ChoiceRow(
          label: '${l.srcPakistan} · ${preview(HijriSource.pakistan)}',
          sub: l.srcPakistanNote,
          selected: s.hijriSource == HijriSource.pakistan,
          onTap: () => repo.set('hijriSource', HijriSource.pakistan),
        ),
        ChoiceRow(
          label: '${l.srcCalculated} · ${preview(HijriSource.calculated)}',
          sub: l.srcCalculatedNote,
          selected: s.hijriSource == HijriSource.calculated,
          onTap: () => repo.set('hijriSource', HijriSource.calculated),
        ),
      ]),
      SettingsGroup(title: l.adjustByHand, children: [
        StepperRow(
          label: l.adjustByHand,
          note: s.hijriAdjust == 0 ? l.adjustByHandNote : l.adjustDays(s.hijriAdjust > 0 ? '+${s.hijriAdjust}' : '−${-s.hijriAdjust}'),
          value: s.hijriAdjust,
          min: -2,
          max: 2,
          lessLabel: l.decrease,
          moreLabel: l.increase,
          onChanged: (v) => repo.set('hijriAdjust', v),
        ),
        SwitchRow(
          label: l.newDateAtMaghrib,
          note: l.newDateAtMaghribNote,
          value: s.hijriAtMaghrib,
          onChanged: (v) => repo.set('hijriAtMaghrib', v),
        ),
      ]),
    ]);
  }
}
