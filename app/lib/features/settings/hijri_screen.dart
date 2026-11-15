import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/engine/day_times.dart';
import '../../core/engine/hijri.dart';
import '../../core/engine/hijri_online.dart';
import '../../data/settings_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/format.dart';
import '../../ui/haptic.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/pressable.dart';
import '../../ui/widgets/settings_rows.dart';
import '../shell/simple_screens.dart';
import 'hijri_online_controller.dart';

/// Hijri date (HijriSettings board): which calendar, the month start to confirm while it is only
/// expected, whether to confirm it online, a manual shift and whether the date changes at Maghrib.
class HijriSettingsScreen extends ConsumerStatefulWidget {
  const HijriSettingsScreen({super.key});

  @override
  ConsumerState<HijriSettingsScreen> createState() => _HijriSettingsState();
}

class _HijriSettingsState extends ConsumerState<HijriSettingsScreen> {
  /// The day picked as the month's first, in days from the expected one (−1, 0 or +1).
  int _pick = 0;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final c = context.c;
    final s = ref.watch(currentSettingsProvider);
    final repo = ref.read(settingsRepositoryProvider);
    final today = ref.watch(todayDateProvider);
    final locale = Localizations.localeOf(context).languageCode;
    String show(HijriDate h) => locale == 'ur' ? h.ur : h.en;
    String monthName(int m) => locale == 'ur' ? HijriDate.monthsUr[m - 1] : HijriDate.monthsEn[m - 1];
    final current = s.hijri.of(today);

    String preview(HijriSource src) {
      final cal = switch (src) {
        HijriSource.pakistan => AppSettings(
            hijriAdjust: s.hijriAdjust,
            hijriConfirmed: s.hijriConfirmed,
            hijriOnline: s.hijriOnline,
            hijriOnlineStarts: s.hijriOnlineStarts,
          ).hijri,
        HijriSource.calculated => CalculatedHijri(adjustDays: s.hijriAdjust),
      };
      final h = cal.of(today);
      return h.expected ? l.expected(show(h)) : show(h);
    }

    final pakistan = s.hijriSource == HijriSource.pakistan;
    final key = PakistanHijri.monthKey(current.year, current.month);
    final confirmedStart = s.hijriConfirmed[key];
    final online = pakistan ? s.onlineStarts[(current.year, current.month)] : null;
    final onlineKnown = pakistan && (s.hijri as PakistanHijri).knowsOnline(current.year, current.month);
    final busy = ref.watch(hijriOnlineBusyProvider);

    // The month is only expected: offer its first day, the day before and the day after, and confirm one.
    List<Widget> confirmGroup() {
      final expectedStart = today.addDays(-(current.day - 1));
      HijriDate withDay(int day) => HijriDate(current.year, current.month, day);
      // A month has 29 or 30 days: only starts that leave the month before 29 or 30 days long are offered.
      final prevLength = s.hijri.of(expectedStart.addDays(-1)).day;
      final options = [
        for (final off in const [-1, 0, 1])
          if (current.day - off >= 1 && current.day - off <= 30 && prevLength + off >= 29 && prevLength + off <= 30) off,
      ];
      final pick = options.contains(_pick) ? _pick : 0;
      final start = expectedStart.addDays(pick);
      return [
        SettingsGroup(title: l.hijriMonthBeganAsk(monthName(current.month)), children: [
          for (final off in options)
            ChoiceRow(
              label: off == 0
                  ? l.expected(fmtDayShort(expectedStart.addDays(off), locale))
                  : fmtDayShort(expectedStart.addDays(off), locale),
              sub: off == 0 ? l.hijriTodayIs(show(withDay(current.day))) : l.hijriTodayWouldBe(show(withDay(current.day - off))),
              selected: off == pick,
              onTap: () => setState(() => _pick = off),
            ),
        ]),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
          child: Text(l.hijriConfirmNote, style: context.type.secondary.copyWith(color: c.ink2)),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: Pressable(
            onTap: () {
              Haptic.confirm();
              repo.set('hijriConfirmed', {...s.hijriConfirmed, key: start.iso});
              setState(() => _pick = 0);
            },
            child: Container(
              constraints: const BoxConstraints(minHeight: 52),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(color: c.brand, borderRadius: BorderRadius.circular(16)),
              child: Text(
                l.hijriConfirmDay(fmtDayShort(start, locale)),
                style: context.type.button.copyWith(color: c.onBrand),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ];
    }

    // The month was confirmed by hand: say so, with a way to take it back.
    List<Widget> confirmedGroup(CivilDate start) {
      final next = current.month == 12 ? 1 : current.month + 1;
      return [
        SettingsGroup(title: '${monthName(current.month)} ${current.year}', children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 16, end: 4),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(l.hijriBegan(fmtDayShort(start, locale)), style: context.type.body.copyWith(color: c.ink)),
                  Text(l.hijriConfirmedByYou, style: context.type.secondary.copyWith(color: c.ink2)),
                ]),
              ),
              Pressable(
                minSize: 48,
                semanticLabel: l.hijriChange,
                onTap: () {
                  Haptic.tap();
                  repo.set('hijriConfirmed', {...s.hijriConfirmed}..remove(key));
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  child: Text(l.hijriChange, style: context.type.body.copyWith(color: c.jamaatText, fontWeight: FontWeight.w600)),
                ),
              ),
            ]),
          ),
        ]),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 24),
          child: Text(l.hijriNextExpected(monthName(next)), style: context.type.secondary.copyWith(color: c.ink2)),
        ),
      ];
    }

    // The month start came from online: say from where. Turning Confirm online off takes it back.
    List<Widget> onlineGroup(({CivilDate starts, HijriOnlineSource from}) o) => [
          SettingsGroup(title: '${monthName(current.month)} ${current.year}', children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.hijriBegan(fmtDayShort(o.starts, locale)), style: context.type.body.copyWith(color: c.ink)),
                Text(o.from == HijriOnlineSource.jang ? l.hijriFromJang : l.hijriFromList,
                    style: context.type.secondary.copyWith(color: c.ink2)),
              ]),
            ),
          ]),
        ];

    // Confirm online: the switch, and when it's on, the last check with a way to check now.
    List<Widget> onlineSettings() {
      final at = s.hijriOnlineAt;
      String when(DateTime t) {
        final d = CivilDate.of(t);
        return d == CivilDate.of(DateTime.now()) ? fmtTime(t) : '${fmtDayShort(d, locale)} ${fmtTime(t)}';
      }

      final status = at == null
          ? l.hijriOnlineNotYet
          : switch (s.hijriOnlineFrom) {
              HijriOnlineSource.jang => l.hijriOnlineFromJang(when(at)),
              HijriOnlineSource.hijriApi => l.hijriOnlineFromList(when(at)),
              null => l.hijriOnlineFailed(when(at)),
            };
      return [
        SettingsGroup(title: l.hijriOnline, children: [
          SwitchRow(
            label: l.hijriOnline,
            note: l.hijriOnlineNote,
            value: s.hijriOnline,
            onChanged: (v) => repo.set('hijriOnline', v),
          ),
          if (s.hijriOnline)
            StatusRow(
              label: status,
              ok: busy,
              okLabel: l.hijriOnlineChecking,
              action: l.hijriOnlineCheckNow,
              onAction: () {
                Haptic.tap();
                ref.read(hijriOnlineControllerProvider).now();
              },
            ),
        ]),
      ];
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
      if (pakistan && current.expected && !(s.hijri as PakistanHijri).knows(current.year, current.month)) ...confirmGroup(),
      if (pakistan && !current.expected && onlineKnown && online != null) ...onlineGroup(online),
      if (pakistan && !current.expected && !onlineKnown && confirmedStart != null) ...confirmedGroup(CivilDate.parse(confirmedStart)),
      if (pakistan) ...onlineSettings(),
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
