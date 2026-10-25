import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/engine/day_times.dart';
import '../../core/engine/hijri.dart';
import '../../core/engine/prayer.dart';
import '../../data/settings_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/format.dart';
import '../../ui/icons.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/pressable.dart';
import '../alerts/alert_controller.dart';
import 'timetable_model.dart';
import '../../ui/widgets/top_scrim.dart';

/// Monthly timetable (Monthly board): every day of a month with start or
/// jamaat times, shareable as a PDF.
class TimetableScreen extends ConsumerStatefulWidget {
  const TimetableScreen({super.key});

  @override
  ConsumerState<TimetableScreen> createState() => _TimetableState();
}

class _TimetableState extends ConsumerState<TimetableScreen> {
  bool jamaat = false;
  CivilDate? anchor;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final c = context.c;
    final s = ref.watch(currentSettingsProvider);
    final locale = Localizations.localeOf(context).languageCode;
    final urduUi = locale == 'ur';
    final today = ref.watch(todayDateProvider);
    final cal = ref.watch(hijriProvider);
    final month = (anchor ?? today);
    final first = CivilDate(month.year, month.month, 1);
    final last = (month.month == 12 ? CivilDate(month.year + 1, 1, 1) : CivilDate(month.year, month.month + 1, 1)).addDays(-1);
    DayTimes times(CivilDate d) => ref.read(dayTimesProvider(d));
    final rows = timetableRows(
      first: first,
      last: last,
      jamaat: jamaat,
      times: times,
      resolver: ref.watch(jamaatResolverProvider),
      format: s.timeFormat,
    );
    final urduNames = s.urduInterface || s.names == PrayerNameScript.arabic;
    final weekdays = [for (var i = 0; i < 7; i++) fmtDayShort(const CivilDate(2026, 10, 4).addDays(i), locale).split(' ').first];
    final h1 = cal.of(first);
    final h2 = cal.of(last);
    String hm(HijriDate h) => urduUi ? h.monthUr : h.monthEn;
    final range = h1.month == h2.month ? '${hm(h1)} ${h1.year}' : l.rangeTo(hm(h1), '${hm(h2)} ${h2.year}');
    final subtitle = l.placeAndHijri(urduUi ? s.place.nameUr : s.place.name, range);
    final title = '${fmtDayLong(first, locale).split(' ').last} ${first.year}';
    final top = MediaQuery.paddingOf(context).top;

    Widget seg(String label, bool on, VoidCallback tap) => Expanded(
          child: Semantics(
            selected: on,
            button: true,
            child: Pressable(
              onTap: tap,
              child: Container(
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: on ? c.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border: on ? Border.all(color: c.line) : null,
                ),
                child: Text(label, style: context.type.button.copyWith(color: on ? c.ink : c.ink2, fontSize: 14)),
              ),
            ),
          ),
        );

    return Material(
      color: c.bg,
      child: TopScrim(child: ListView(
        padding: EdgeInsets.fromLTRB(12, top + 8, 12, 24),
        children: [
          Row(children: [
            Pressable(
              semanticLabel: l.prevMonth,
              onTap: () => setState(() => anchor = first.addDays(-1)),
              child: SizedBox(width: 48, height: 48, child: Center(child: StrokeIcon(AppIcons.chevronStart, color: c.ink, mirror: true))),
            ),
            Expanded(
              child: Column(children: [
                Text(title, style: context.type.title.copyWith(color: c.ink)),
                Text(subtitle, style: context.type.secondary.copyWith(color: c.ink2), textAlign: TextAlign.center),
              ]),
            ),
            Pressable(
              semanticLabel: l.nextMonth,
              onTap: () => setState(() => anchor = last.addDays(1)),
              child: SizedBox(width: 48, height: 48, child: Center(child: StrokeIcon(AppIcons.chevronEnd, color: c.ink, mirror: true))),
            ),
            Pressable(
              semanticLabel: l.sharePdf,
              onTap: () async {
                final bytes = await timetablePdf(
                  title: title,
                  subtitle: '${s.place.name}, $range',
                  mode: jamaat ? l.jamaatTimes2 : l.startTimes,
                  heads: [for (final p in Prayer.values) PrayerNames.en(p.key, friday: false)],
                  rows: rows,
                  weekdays: weekdays,
                  note: l.timetableNote,
                );
                await ref.read(nativeApiProvider).shareBytes('timetable-${first.year}-${first.month.toString().padLeft(2, '0')}.pdf', bytes, 'application/pdf');
              },
              child: SizedBox(width: 48, height: 48, child: Center(child: Text('PDF', style: context.type.button.copyWith(color: c.ink, fontSize: 13)))),
            ),
          ]),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: c.sunken, borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              seg(l.startTimes, !jamaat, () => setState(() => jamaat = false)),
              seg(l.jamaatTimes2, jamaat, () => setState(() => jamaat = true)),
            ]),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: c.line)),
            clipBehavior: Clip.antiAlias,
            child: Column(children: [
              Container(
                height: 44,
                color: c.sunken,
                child: Row(children: [
                  const SizedBox(width: 56),
                  for (final p in Prayer.values)
                    Expanded(
                      child: Center(
                        child: urduNames
                            ? Text(PrayerNames.ar(p.key, friday: false),
                                locale: const Locale('ur'), style: AppText.urduList.copyWith(fontSize: 15, height: 1.6, color: c.ink))
                            : Text(PrayerNames.en(p.key, friday: false), style: context.type.caption.copyWith(color: c.ink, fontWeight: FontWeight.w600)),
                      ),
                    ),
                ]),
              ),
              for (final r in rows)
                Semantics(
                  label: '${fmtDayShort(r.date, locale)}: ${r.times.where((t) => t.isNotEmpty).join(', ')}',
                  excludeSemantics: true,
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: r.date == today ? c.rowNow : (r.date.isFriday ? c.bg : null),
                      border: Border(top: BorderSide(color: c.line)),
                    ),
                    child: Row(children: [
                      SizedBox(
                        width: 56,
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(start: 10),
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('${r.date.day}', style: context.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w600, height: 1.1, fontFamily: Fonts.plex)),
                            Text(weekdays[r.date.weekday % 7], style: context.type.caption.copyWith(color: c.ink2, height: 1.1)),
                          ]),
                        ),
                      ),
                      for (final t in r.times)
                        Expanded(
                          child: Center(child: Text(ltr(t), style: context.type.time.copyWith(color: c.ink, fontSize: 14))),
                        ),
                    ]),
                  ),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
            child: Text(l.timetableNote, style: context.type.secondary.copyWith(color: c.ink2)),
          ),
        ],
      )),
    );
  }
}
