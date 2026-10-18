import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/engine/prayer.dart';
import '../../data/settings_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/format.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/settings_rows.dart';
import '../shell/simple_screens.dart';

/// Times shown (TimesShown board): extra times, the jamaat and ending
/// columns and tomorrow's Fajr.
class TimesShownScreen extends ConsumerWidget {
  const TimesShownScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final s = ref.watch(currentSettingsProvider);
    final repo = ref.read(settingsRepositoryProvider);
    final urdu = s.urduInterface || s.names == PrayerNameScript.urdu;

    void toggle(TimeKey k, bool on) {
      final next = [
        for (final key in TimeKey.values)
          if (!key.isPrayer && (key == k ? on : s.extras.contains(key.name))) key.name,
      ];
      repo.set('extras', next);
    }

    final extras = [
      (TimeKey.imsak, l.showImsakNote),
      (TimeKey.sunrise, l.showSunriseNote),
      (TimeKey.duha, l.showDuhaNote),
      (TimeKey.midnight, l.showMidnightNote),
      (TimeKey.qiyam, l.showQiyamNote),
    ];

    return PageScaffold(title: l.timesShown, back: true, children: [
      Note(l.timesShownIntro),
      SettingsGroup(title: l.tabToday, children: [
        SwitchRow(
          label: l.showJamaatColumn,
          note: l.showJamaatColumnNote,
          value: s.jamaatColumn,
          onChanged: (v) => repo.set('jamaatColumn', v),
        ),
        SwitchRow(
          label: l.showEndingTimes,
          note: l.showEndingTimesNote,
          value: s.endingTimes,
          onChanged: (v) => repo.set('endingTimes', v),
        ),
        SwitchRow(
          label: l.showTomorrowFajr,
          note: l.showTomorrowFajrNote,
          value: s.tomorrowFajr,
          onChanged: (v) => repo.set('tomorrowFajr', v),
        ),
      ]),
      SettingsGroup(title: l.timesShown, children: [
        for (final (k, note) in extras)
          SwitchRow(
            label: urdu ? '${PrayerNames.ur(k, friday: false)} · ${PrayerNames.en(k, friday: false)}' : PrayerNames.en(k, friday: false),
            note: note,
            value: s.extras.contains(k.name),
            onChanged: (v) => toggle(k, v),
          ),
      ]),
    ]);
  }
}

/// Language and numbers (LanguageNumbers board), with a live preview.
class LanguageNumbersScreen extends ConsumerWidget {
  const LanguageNumbersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final c = context.c;
    final s = ref.watch(currentSettingsProvider);
    final repo = ref.read(settingsRepositoryProvider);
    final day = ref.watch(dayTimesProvider(ref.watch(todayDateProvider)));
    final jamaat = ref.watch(jamaatResolverProvider);
    final format = s.timeFormat;
    final urduNames = s.urduInterface || s.names == PrayerNameScript.urdu;

    return PageScaffold(title: l.languageNumbers, back: true, children: [
      Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.line)),
        child: Column(children: [
          for (final p in [Prayer.asr, Prayer.maghrib, Prayer.isha])
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(children: [
                Expanded(
                  child: PrayerNameLabel(
                    urduNames ? PrayerNames.ur(p.key, friday: false) : PrayerNames.en(p.key, friday: false),
                    urdu: urduNames,
                  ),
                ),
                Text(ltr(format.time(day.window(p).start)), style: context.type.time.copyWith(color: c.ink2)),
                const SizedBox(width: 16),
                SizedBox(
                  width: 110,
                  child: Text(
                    ltr(jamaat.jamaat(day, p) == null ? '' : format.time(jamaat.jamaat(day, p)!)),
                    textAlign: TextAlign.end,
                    style: context.type.time.copyWith(color: c.ink, fontWeight: FontWeight.w600),
                  ),
                ),
              ]),
            ),
        ]),
      ),
      Note(l.languageNote),
      SettingsGroup(title: l.interface, children: [
        ChoiceRow(label: 'English', selected: !s.urduInterface, onTap: () => repo.set('urduInterface', false)),
        ChoiceRow(label: 'اردو', selected: s.urduInterface, onTap: () => repo.set('urduInterface', true)),
      ]),
      SettingsGroup(title: l.prayerNames, children: [
        ChoiceRow(label: l.namesUrdu, sub: 'عصر', selected: s.names == PrayerNameScript.urdu, onTap: () => repo.set('names', PrayerNameScript.urdu)),
        ChoiceRow(
          label: l.namesEnglish,
          sub: 'Asr',
          selected: s.names == PrayerNameScript.english,
          onTap: () => repo.set('names', PrayerNameScript.english),
        ),
      ]),
      SettingsGroup(title: l.digits, children: [
        ChoiceRow(label: '${l.digitsWestern} · 3:55', selected: !s.urduDigits, onTap: () => repo.set('urduDigits', false)),
        ChoiceRow(label: '${l.digitsUrdu} · ۳:۵۵', selected: s.urduDigits, onTap: () => repo.set('urduDigits', true)),
      ]),
      SettingsGroup(title: l.clock, children: [
        ChoiceRow(label: '${l.clock12} · ${ltr(s.urduInterface ? '3:55 سہ پہر' : '3:55 PM')}', selected: !s.clock24, onTap: () => repo.set('clock24', false)),
        ChoiceRow(label: '${l.clock24} · 15:55', selected: s.clock24, onTap: () => repo.set('clock24', true)),
        Note(l.clockUrduNote),
      ]),
    ]);
  }
}
