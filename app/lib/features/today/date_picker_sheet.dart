import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/engine/day_times.dart';
import '../../core/engine/hijri.dart';
import '../../core/tracker/tracker.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/format.dart';
import '../../ui/icons.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/pressable.dart';
import '../../ui/widgets/settings_rows.dart';

/// Choose a date (TodayDatePicker board): a Gregorian or Hijri month grid
/// with the other calendar's day under each number.
Future<CivilDate?> showPrayerDatePicker(BuildContext context, CivilDate initial) => showModalBottomSheet<CivilDate>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.c.surface,
      builder: (_) => _DatePicker(initial: initial),
    );

class _DatePicker extends ConsumerStatefulWidget {
  const _DatePicker({required this.initial});

  final CivilDate initial;

  @override
  ConsumerState<_DatePicker> createState() => _DatePickerState();
}

class _DatePickerState extends ConsumerState<_DatePicker> {
  late CivilDate selected = widget.initial;

  /// Any day inside the month on show.
  late CivilDate showing = widget.initial;
  bool hijriGrid = false;

  ({CivilDate first, CivilDate last}) _month(HijriCalendar cal) {
    if (hijriGrid) {
      final m = hijriMonthOf(showing, cal);
      return (first: m.first, last: m.last);
    }
    final first = CivilDate(showing.year, showing.month, 1);
    final next = showing.month == 12 ? CivilDate(showing.year + 1, 1, 1) : CivilDate(showing.year, showing.month + 1, 1);
    return (first: first, last: next.addDays(-1));
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final c = context.c;
    final locale = Localizations.localeOf(context).languageCode;
    final urduUi = locale == 'ur';
    final cal = ref.watch(hijriProvider);
    final today = ref.watch(todayDateProvider);
    final month = _month(cal);
    final h = cal.of(month.first);
    final hLast = cal.of(month.last);
    final title = hijriGrid
        ? '${urduUi ? h.monthUr : h.monthEn} ${h.year}'
        : '${fmtDayLong(month.first, locale).split(' ').last} ${month.first.year}';
    final subtitle = hijriGrid
        ? l.rangeTo(fmtDayShort(month.first, locale), fmtDayShort(month.last, locale))
        : h.month == hLast.month
            ? '${urduUi ? h.monthUr : h.monthEn} ${h.year}'
            : l.rangeTo(urduUi ? h.monthUr : h.monthEn, '${urduUi ? hLast.monthUr : hLast.monthEn} ${hLast.year}');
    final lead = month.first.weekday % 7;
    final count = month.first.daysUntil(month.last) + 1;
    final weekdays = [for (var i = 0; i < 7; i++) fmtDayShort(const CivilDate(2026, 10, 4).addDays(i), locale).split(' ').first];
    final sh = cal.of(selected);
    final diff = today.daysUntil(selected);
    final rel = diff == 0 ? l.todayWord : (diff > 0 ? l.inDays(diff) : l.daysAgo(-diff));

    Widget seg(String label, bool on, VoidCallback tap) => Expanded(
          child: Semantics(
            selected: on,
            button: true,
            child: Pressable(
              onTap: tap,
              child: Container(
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: on ? c.surface : Colors.transparent, borderRadius: BorderRadius.circular(10), border: on ? Border.all(color: c.line) : null),
                child: Text(label, style: context.type.button.copyWith(color: on ? c.ink : c.ink2, fontSize: 14)),
              ),
            ),
          ),
        );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(l.pickDate, style: context.type.title.copyWith(color: c.ink)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: c.sunken, borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            seg(l.calGregorian, !hijriGrid, () => setState(() => hijriGrid = false)),
            seg(l.calHijri, hijriGrid, () => setState(() => hijriGrid = true)),
          ]),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Pressable(
            semanticLabel: l.prevMonth,
            onTap: () => setState(() => showing = month.first.addDays(-1)),
            child: SizedBox(width: 48, height: 48, child: Center(child: StrokeIcon(AppIcons.chevronStart, color: c.ink, mirror: true))),
          ),
          Expanded(
            child: Column(children: [
              Text(title, style: context.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w600)),
              Text(subtitle, style: context.type.secondary.copyWith(color: c.ink2)),
            ]),
          ),
          Pressable(
            semanticLabel: l.nextMonth,
            onTap: () => setState(() => showing = month.last.addDays(1)),
            child: SizedBox(width: 48, height: 48, child: Center(child: StrokeIcon(AppIcons.chevronEnd, color: c.ink, mirror: true))),
          ),
        ]),
        ExcludeSemantics(
          child: Row(children: [
            for (final w in weekdays) Expanded(child: Center(child: Text(w, style: context.type.caption.copyWith(color: c.ink2)))),
          ]),
        ),
        for (var row = 0; row * 7 < lead + count; row++)
          Row(children: [
            for (var col = 0; col < 7; col++)
              Expanded(
                child: () {
                  final i = row * 7 + col - lead;
                  if (i < 0 || i >= count) return const SizedBox(height: 52);
                  final d = month.first.addDays(i);
                  final hd = cal.of(d);
                  final isSel = d == selected;
                  final isToday = d == today;
                  final main = hijriGrid ? '${hd.day}' : '${d.day}';
                  final other = hijriGrid ? '${d.day}' : '${hd.day}';
                  return Semantics(
                    selected: isSel,
                    button: true,
                    label: '${fmtDayLong(d, locale)}, ${urduUi ? hd.ur : hd.en}${isToday ? ', ${l.todayWord}' : ''}',
                    excludeSemantics: true,
                    child: Pressable(
                      onTap: () => setState(() => selected = d),
                      minSize: 44,
                      child: Container(
                        height: 52,
                        margin: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: isSel ? controlAccent(c) : Colors.transparent,
                          shape: BoxShape.circle,
                          border: isToday && !isSel ? Border.all(color: c.now, width: 2) : null,
                        ),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Text(main,
                              style: context.type.body.copyWith(
                                color: isSel ? onControlAccent(c) : c.ink,
                                fontWeight: isSel || isToday ? FontWeight.w600 : FontWeight.w500,
                                fontFamily: Fonts.plex,
                                height: 1.1,
                              )),
                          Text(other,
                              style: context.type.caption.copyWith(
                                color: isSel ? onControlAccent(c) : c.ink2,
                                fontSize: 10,
                                height: 1.1,
                                fontFamily: Fonts.plex,
                              )),
                        ]),
                      ),
                    ),
                  );
                }(),
              ),
          ]),
        const SizedBox(height: 8),
        Text(l.chosenDay(fmtDayLong(selected, locale), urduUi ? sh.ur : sh.en, rel),
            style: context.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        Row(spacing: 12, children: [
          Expanded(
            child: Pressable(
              onTap: () => Navigator.pop(context),
              child: Container(
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: c.line)),
                child: Text(l.cancel, style: context.type.button.copyWith(color: c.ink)),
              ),
            ),
          ),
          Expanded(
            child: Pressable(
              onTap: () => Navigator.pop(context, selected),
              child: Container(
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: controlAccent(c), borderRadius: BorderRadius.circular(16)),
                child: Text(l.showTimes, style: context.type.button.copyWith(color: onControlAccent(c))),
              ),
            ),
          ),
        ]),
      ]),
    );
  }
}
