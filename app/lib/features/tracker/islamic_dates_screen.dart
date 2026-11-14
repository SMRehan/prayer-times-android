import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/islamic/islamic_dates.dart';
import '../../data/settings_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/format.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/pressable.dart';
import '../shell/simple_screens.dart';

String islamicEventTitle(L l, IslamicEventKind k) => switch (k) {
      IslamicEventKind.whiteDays => l.evWhiteDays,
      IslamicEventKind.miraj => l.evMiraj,
      IslamicEventKind.barat => l.evBarat,
      IslamicEventKind.ramadan => l.evRamadan,
      IslamicEventKind.qadr => l.evQadr,
      IslamicEventKind.eidFitr => l.evEidFitr,
      IslamicEventKind.shawwalFasts => l.evShawwal,
      IslamicEventKind.firstTen => l.evFirstTen,
      IslamicEventKind.hajj => l.evHajj,
      IslamicEventKind.arafah => l.evArafah,
      IslamicEventKind.eidAdha => l.evEidAdha,
      IslamicEventKind.tashreeq => l.evTashreeq,
      IslamicEventKind.newYear => l.evNewYear,
      IslamicEventKind.ashura => l.evAshura,
      IslamicEventKind.milad => l.evMilad,
    };

/// "Sun 25 to Tue 27 Oct", "Mon 7 Jun", or "The night of Tue 5 Jan".
String islamicWhen(L l, IslamicEvent e, String locale) {
  if (e.kind.night && e.start == e.end) return l.theNightOf(fmtDayShort(e.start.addDays(-1), locale));
  if (e.start == e.end) return fmtDayShort(e.start, locale);
  return l.rangeTo(fmtDayShort(e.start, locale), fmtDayShort(e.end, locale));
}

enum _Filter { all, fasts, eids, nights }

/// Islamic dates (IslamicDates board): a year of month starts, fasts, Eids
/// and nights in the user's Hijri calendar, with filters.
class IslamicDatesScreen extends ConsumerStatefulWidget {
  const IslamicDatesScreen({super.key, this.month});

  /// Hijri month (1 to 12) to open on, from the calendar's month view.
  final int? month;

  @override
  ConsumerState<IslamicDatesScreen> createState() => _IslamicDatesState();
}

class _IslamicDatesState extends ConsumerState<IslamicDatesScreen> {
  _Filter filter = _Filter.all;

  /// Hijri month shown, or null for every month.
  late int? month = widget.month;

  bool _keep(IslamicEvent e) => switch (filter) {
        _Filter.all => true,
        _Filter.fasts => e.kind.tags.contains(IslamicTag.fast),
        _Filter.eids => e.kind == IslamicEventKind.eidFitr || e.kind == IslamicEventKind.eidAdha || e.kind == IslamicEventKind.milad,
        _Filter.nights => e.kind.night,
      };

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final c = context.c;
    final s = ref.watch(currentSettingsProvider);
    final today = ref.watch(todayDateProvider);
    final locale = Localizations.localeOf(context).languageCode;
    final urduUi = locale == 'ur';
    final year = islamicYear(today, ref.watch(hijriProvider));
    final source = s.hijriSource == HijriSource.pakistan ? l.srcPakistan.split(',').first : l.srcCalculated;

    Widget tag(IslamicTag t) {
      final (label, bg, ink) = switch (t) {
        IslamicTag.fast => (l.tagFast, c.jamaat.withValues(alpha: 0.16), c.jamaatText),
        IslamicTag.holiday => (l.tagHoliday, c.signal.withValues(alpha: 0.3), c.ink),
        IslamicTag.night => (l.tagNight, c.ink.withValues(alpha: 0.1), c.ink),
        IslamicTag.noFasting => (l.tagNoFasting, c.missed.withValues(alpha: 0.14), c.missed),
        IslamicTag.hajj => (l.tagHajj, c.sunken, c.ink2),
      };
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
        child: Text(label, style: context.type.caption.copyWith(color: ink, fontWeight: FontWeight.w600)),
      );
    }

    final filters = {_Filter.all: l.filterAll, _Filter.fasts: l.filterFasts, _Filter.eids: l.filterEids, _Filter.nights: l.filterNights};
    return PageScaffold(title: l.islamicDates, back: true, children: [
      Note(l.islamicSub('${year.first.hijri.year}', '${year.last.hijri.year}', source)),
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Row(spacing: 6, children: [
          for (final MapEntry(key: f, value: label) in filters.entries)
            Expanded(
              child: Semantics(
                selected: f == filter,
                button: true,
                child: Pressable(
                  onTap: () => setState(() => filter = f),
                  child: Container(
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: f == filter ? c.ink : c.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: f == filter ? null : Border.all(color: c.line),
                    ),
                    child: Text(label, style: context.type.button.copyWith(color: f == filter ? c.bg : c.ink, fontSize: 14)),
                  ),
                ),
              ),
            ),
        ]),
      ),
      SizedBox(
        height: 40,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final (m, name) in [
            (null, l.filterAll),
            for (final x in year.take(12)) (x.hijri.month, urduUi ? x.hijri.monthUr : x.hijri.monthEn),
          ])
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 6),
              child: Semantics(
                selected: m == month,
                button: true,
                child: Pressable(
                  onTap: () => setState(() => month = m),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: m == month ? c.ink : c.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: m == month ? null : Border.all(color: c.line),
                    ),
                    child: Text(name, style: context.type.button.copyWith(color: m == month ? c.bg : c.ink, fontSize: 14)),
                  ),
                ),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 16),
      if (filter == _Filter.all || filter == _Filter.fasts)
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 8, children: [
            tag(IslamicTag.fast),
            Expanded(child: Text(l.mondaysThursdays, style: context.type.secondary.copyWith(color: c.ink2))),
          ]),
        ),
      for (final m in year)
        if ((month == null || m.hijri.month == month) && (m.events.any(_keep) || filter == _Filter.all))
          SettingsGroup(
            title: '${urduUi ? m.hijri.monthUr : m.hijri.monthEn} ${m.hijri.year} · ${l.monthBegins(fmtDayShort(m.first, locale))}',
            children: [
              for (final e in m.events.where(_keep))
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
                    SizedBox(
                      width: 52,
                      child: Text(
                        e.kind.from == e.kind.to ? '${e.kind.from}' : '${e.kind.from}–${e.kind.to}',
                        style: context.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w600),
                      ),
                    ),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 2, children: [
                        Text(islamicEventTitle(l, e.kind), style: context.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w600)),
                        Text(islamicWhen(l, e, locale), style: context.type.secondary.copyWith(color: c.ink2)),
                        if (e.kind.tags.isNotEmpty) Wrap(spacing: 6, runSpacing: 4, children: [for (final t in e.kind.tags) tag(t)]),
                      ]),
                    ),
                  ]),
                ),
              if (m.events.where(_keep).isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Text(l.monthBegins(fmtDayLong(m.first, locale)), style: context.type.secondary.copyWith(color: c.ink2)),
                ),
            ],
          ),
      Note(l.islamicNote),
    ]);
  }
}
