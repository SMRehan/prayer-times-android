import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/engine/day_times.dart';
import '../../core/engine/prayer.dart';
import '../../core/sync/mark_event.dart';
import '../../data/settings_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/format.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/pressable.dart';
import '../../ui/widgets/status_glyph.dart';
import '../shell/simple_screens.dart';
import 'calendar_screen.dart';
import 'mark_sheet.dart';

/// Prayers made up in the last 30 days, newest first.
final _recentlyMadeUpProvider = StreamProvider<List<String>>((ref) {
  final today = ref.watch(todayDateProvider);
  return ref
      .watch(marksRepositoryProvider)
      .watchBetween(today.addDays(-30).iso, today.iso)
      .map((m) => ([for (final e in m.entries) if (e.value == 'madeup') e.key]..sort(compareMarkKeys)).reversed.toList());
});

CivilDate _dateOf(String key) {
  final d = key.split('/').first.split('-').map(int.parse).toList();
  return CivilDate(d[0], d[1], d[2]);
}

/// To make up (MakeUp board): missed prayers oldest first, each with Made up.
class MakeUpScreen extends ConsumerWidget {
  const MakeUpScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final c = context.c;
    final owed = ref.watch(owedProvider).value ?? const [];
    final recent = ref.watch(_recentlyMadeUpProvider).value ?? const [];
    final settings = ref.watch(currentSettingsProvider);

    return PageScaffold(title: l.makeUpTitle, back: true, children: [
      if (owed.isEmpty)
        Note(l.makeUpEmpty)
      else
        SettingsGroup(title: l.owedOldestFirst(owed.length), children: [
          for (final k in owed) _OwedRow(keyName: k, settings: settings),
        ]),
      if (recent.isNotEmpty)
        SettingsGroup(title: l.madeUpRecently, children: [
          for (final k in recent) _OwedRow(keyName: k, settings: settings, done: true),
        ]),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Text(l.makeUpNote, style: context.type.secondary.copyWith(color: c.ink2)),
      ),
    ]);
  }
}

class _OwedRow extends ConsumerWidget {
  const _OwedRow({required this.keyName, required this.settings, this.done = false});

  final String keyName;
  final AppSettings settings;
  final bool done;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final c = context.c;
    final locale = Localizations.localeOf(context).languageCode;
    final date = _dateOf(keyName);
    final prayer = Prayer.values.byName(keyName.split('/').last);
    final today = ref.watch(todayDateProvider);
    final ago = date.daysUntil(today);
    final h = ref.watch(hijriProvider).of(date);
    final urdu = settings.urduInterface || settings.names == PrayerNameScript.arabic;
    final name = prayerDisplayName(prayer, date, settings);
    final enName = PrayerNames.en(prayer.key, friday: date.isFriday);
    final line = l.prayerOnDay(urdu ? enName : name, fmtDayShort(date, locale));
    final sub = '${locale == 'ur' ? '${h.day} ${h.monthUr}' : '${h.day} ${h.monthEn}'}, ${l.daysAgo(ago)}';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(spacing: 12, children: [
        StatusGlyph(done ? Status.madeUp : Status.missed, size: 22),
        if (urdu)
          SizedBox(
            width: 52,
            child: Text(name, locale: context.nameLocale, style: context.names(AppText.urduList).copyWith(fontSize: 18, color: c.ink)),
          ),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(line, style: context.type.body.copyWith(color: c.ink)),
            Text(sub, style: context.type.secondary.copyWith(color: c.ink2)),
          ]),
        ),
        if (!done)
          Pressable(
            onTap: () => applyMark(ref, date, prayer, MarkStatus.madeup),
            semanticLabel: '${l.madeUpAction}: $line',
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(color: c.btnBg, borderRadius: BorderRadius.circular(20)),
              child: Text(l.madeUpAction, style: context.type.button.copyWith(color: c.btnInk)),
            ),
          ),
      ]),
    );
  }
}
