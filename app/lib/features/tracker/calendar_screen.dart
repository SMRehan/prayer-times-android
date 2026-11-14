import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/engine/day_times.dart';
import '../../core/engine/hijri.dart';
import '../../core/engine/prayer.dart';
import '../../core/sync/mark_event.dart';
import '../../core/islamic/islamic_dates.dart';
import '../../core/tracker/tracker.dart';
import 'islamic_dates_screen.dart';
import '../../data/settings_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/format.dart';
import '../../ui/icons.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/pressable.dart';
import '../../ui/widgets/status_glyph.dart';
import 'day_info.dart';
import 'mark_sheet.dart';
import '../../ui/widgets/top_scrim.dart';
import '../../ui/haptic.dart';

/// Marks between two ISO dates, live.
final marksRangeProvider = StreamProvider.family<Map<String, String>, (String, String)>(
  (ref, r) => ref.watch(marksRepositoryProvider).watchBetween(r.$1, r.$2),
);

/// Keys of prayers marked missed, oldest first: the make-up list.
final owedProvider = StreamProvider<List<String>>(
  (ref) => ref.watch(marksRepositoryProvider).watchWithStatus('missed').map((keys) => keys..sort(compareMarkKeys)),
);

/// Orders mark keys by date, then Fajr to Isha.
int compareMarkKeys(String a, String b) {
  final d = a.split('/').first.compareTo(b.split('/').first);
  if (d != 0) return d;
  return Prayer.values.byName(a.split('/').last).index.compareTo(Prayer.values.byName(b.split('/').last).index);
}

/// The first day anything was marked; red "nothing prayed" days start here.
final trackingSinceProvider = StreamProvider<CivilDate?>((ref) => ref
    .watch(marksRepositoryProvider)
    .watchFirstDate()
    .map((iso) => iso == null ? null : CivilDate.parse(iso)));

enum CalendarMode { week, month, year }

class _CalendarState {
  const _CalendarState({this.mode = CalendarMode.week, this.weekOffset = 0, this.selected});

  final CalendarMode mode;

  /// Weeks back from the one ending today.
  final int weekOffset;

  /// The day the Month panel shows; null is today.
  final CivilDate? selected;

  _CalendarState copyWith({CalendarMode? mode, int? weekOffset, CivilDate? selected}) =>
      _CalendarState(mode: mode ?? this.mode, weekOffset: weekOffset ?? this.weekOffset, selected: selected ?? this.selected);
}

class _CalendarController extends Notifier<_CalendarState> {
  @override
  _CalendarState build() => const _CalendarState();

  void mode(CalendarMode m) => state = state.copyWith(mode: m);
  void week(int offset) => state = state.copyWith(weekOffset: offset);
  void select(CivilDate d) => state = state.copyWith(selected: d);
}

final _calendarProvider = NotifierProvider<_CalendarController, _CalendarState>(_CalendarController.new);

bool _urduNames(AppSettings s) => s.urduInterface || s.names == PrayerNameScript.arabic;

String _shortName(Prayer p, bool friday, AppSettings s) =>
    _urduNames(s) ? PrayerNames.ar(p.key, friday: friday) : PrayerNames.en(p.key, friday: friday);

/// Colour of one prayer in the Month strips and the legend.
Color statusColor(AppPalette c, Status s) => switch (s) {
      Status.jamaat => c.jamaat,
      Status.onTime => c.jamaat.withValues(alpha: 0.5),
      Status.late => c.late,
      Status.missed => c.missed,
      Status.madeUp => c.madeup,
      Status.now => c.now,
      _ => c.line,
    };

class CalendarScreen extends ConsumerWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final c = context.c;
    final st = ref.watch(_calendarProvider);
    final owed = ref.watch(owedProvider).value ?? const [];
    final settings = ref.watch(currentSettingsProvider);
    final top = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayFor(c.bg),
      child: Material(
        color: c.bg,
        child: TopScrim(child: ListView(
          padding: EdgeInsets.fromLTRB(16, top + 8, 16, 24),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
              child: Semantics(header: true, child: Text(l.tabCalendar, style: context.type.title.copyWith(color: c.ink))),
            ),
            if (owed.isNotEmpty) _OwedLine(owed: owed, settings: settings),
            _ModeSwitch(mode: st.mode, onChanged: ref.read(_calendarProvider.notifier).mode),
            const SizedBox(height: 16),
            switch (st.mode) {
              CalendarMode.week => _WeekView(offset: st.weekOffset),
              CalendarMode.month => _MonthView(selected: st.selected),
              CalendarMode.year => const _YearView(),
            },
          ],
        )),
      ),
    );
  }
}

/// "2 prayers to make up · Fajr, Isha", opening the make-up list.
class _OwedLine extends StatelessWidget {
  const _OwedLine({required this.owed, required this.settings});

  final List<String> owed;
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final c = context.c;
    final names = <String>{};
    for (final k in owed) {
      final p = Prayer.values.byName(k.split('/').last);
      names.add(_urduNames(settings) ? PrayerNames.ar(p.key, friday: false) : PrayerNames.en(p.key, friday: false));
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Pressable(
        onTap: () => context.push('/calendar/make-up'),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: c.missed.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(spacing: 12, children: [
            StatusGlyph(Status.missed, size: 20),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.owedLine(owed.length), style: context.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w600)),
                _urduNames(settings)
                    ? Text(names.join('، '),
                        locale: context.nameLocale,
                        textDirection: TextDirection.rtl,
                        style: context.names(AppText.urduList).copyWith(fontSize: 15, color: c.ink2, height: 1.9))
                    : Text(names.join(', '), style: context.type.secondary.copyWith(color: c.ink2)),
              ]),
            ),
            StrokeIcon(AppIcons.chevronEnd, color: c.ink2, size: 18, mirror: true),
          ]),
        ),
      ),
    );
  }
}

class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({required this.mode, required this.onChanged});

  final CalendarMode mode;
  final ValueChanged<CalendarMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final c = context.c;
    final labels = {CalendarMode.week: l.tabWeek, CalendarMode.month: l.tabMonth, CalendarMode.year: l.tabYear};
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: c.sunken, borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        for (final m in CalendarMode.values)
          Expanded(
            child: Semantics(
              selected: m == mode,
              inMutuallyExclusiveGroup: true,
              child: Pressable(
                onTap: () => onChanged(m),
                child: Container(
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: m == mode ? c.surface : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    border: m == mode ? Border.all(color: c.line) : null,
                  ),
                  child: Text(labels[m]!,
                      style: context.type.button.copyWith(color: m == mode ? c.ink : c.ink2)),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

/// Arrow, title and subtitle, arrow: for paging weeks and months.
class _PagerHeader extends StatelessWidget {
  const _PagerHeader({required this.title, required this.subtitle, required this.onPrev, this.onNext});

  final String title;
  final String subtitle;
  final VoidCallback onPrev;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = L.of(context);
    Widget arrow(String path, String label, VoidCallback? onTap) => Pressable(
          semanticLabel: label,
          onTap: onTap,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(child: StrokeIcon(path, color: onTap == null ? c.line : c.ink, mirror: true)),
          ),
        );
    return Row(children: [
      arrow(AppIcons.chevronStart, l.prevDay, onPrev),
      Expanded(
        child: Column(children: [
          Text(title, style: context.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w600), textAlign: TextAlign.center),
          Text(subtitle, style: context.type.secondary.copyWith(color: c.ink2), textAlign: TextAlign.center),
        ]),
      ),
      arrow(AppIcons.chevronEnd, l.nextDay, onNext),
    ]);
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.counts});

  final Map<Status, int> counts;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = L.of(context);
    final labels = {
      Status.jamaat: l.statusJamaat,
      Status.onTime: l.statusOnTime,
      Status.late: l.statusLate,
      Status.missed: l.statusMissed,
      Status.madeUp: l.statusMadeUp,
    };
    return Row(spacing: 6, children: [
      for (final MapEntry(key: s, value: n) in counts.entries)
        Expanded(
          child: Semantics(
            label: '$n ${labels[s]}',
            excludeSemantics: true,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.line)),
              child: Column(spacing: 4, children: [
                StatusGlyph(s, size: 18),
                Text('$n', style: context.type.title.copyWith(color: c.ink, fontSize: 18, height: 1.2)),
                Text(labels[s]!,
                    style: context.type.caption.copyWith(color: c.ink2, height: 1.2),
                    textAlign: TextAlign.center,
                    maxLines: 2),
              ]),
            ),
          ),
        ),
    ]);
  }
}

class _WeekView extends ConsumerWidget {
  const _WeekView({required this.offset});

  final int offset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final c = context.c;
    final locale = Localizations.localeOf(context).languageCode;
    final settings = ref.watch(currentSettingsProvider);
    final today = ref.watch(todayDateProvider);
    final now = ref.watch(nowProvider).value ?? ref.watch(clockProvider).now();
    // This week: the 7 days before today, plus today. Earlier pages: the 7 days before that.
    final last = offset == 0 ? today : today.addDays(-8 - 7 * (offset - 1));
    final first = offset == 0 ? today.addDays(-7) : last.addDays(-6);
    final marks = ref.watch(marksRangeProvider((first.iso, last.iso))).value ?? const {};
    final days = trackerDays(
      from: first,
      to: last,
      today: today,
      marks: marks,
      todayTimes: ref.watch(dayTimesProvider(today)),
      now: now,
      since: ref.watch(trackingSinceProvider).value,
    );
    final hijri = ref.watch(hijriProvider);
    final h1 = hijri.of(first);
    final h2 = hijri.of(last);
    final urduUi = locale == 'ur';
    String hName(HijriDate h) => urduUi ? h.monthUr : h.monthEn;
    final hijriRange = h1.month == h2.month
        ? '${h1.day}–${h2.day} ${hName(h2)} ${h2.year}'
        : l.rangeTo('${h1.day} ${hName(h1)}', '${h2.day} ${hName(h2)} ${h2.year}');

    final nameStyle = _urduNames(settings)
        ? context.names(AppText.urduList).copyWith(fontSize: 14, color: c.ink2, height: 1.8)
        : context.type.caption.copyWith(color: c.ink2, fontWeight: FontWeight.w600);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _PagerHeader(
        title: l.rangeTo(fmtDayShort(first, locale), fmtDayShort(last, locale)),
        subtitle: hijriRange,
        onPrev: () => ref.read(_calendarProvider.notifier).week(offset + 1),
        onNext: offset == 0 ? null : () => ref.read(_calendarProvider.notifier).week(offset - 1),
      ),
      const SizedBox(height: 12),
      _Stats(counts: statusCounts(countedDays(days, today))),
      if (offset == 0) _Streak(today: today),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.line)),
        child: Column(children: [
          ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(children: [
                const SizedBox(width: 72),
                for (final p in Prayer.values)
                  Expanded(child: Center(child: Text(_shortName(p, false, settings), style: nameStyle, maxLines: 1))),
              ]),
            ),
          ),
          for (final d in days)
            _WeekRow(
              day: d,
              label: fmtDayShort(d.date, locale).split(' ').take(2).join(' '),
              isToday: d.date == today,
              settings: settings,
              onTap: () {
                ref.read(viewedDateProvider.notifier).show(d.date == today ? null : d.date);
                context.go('/today');
              },
              onPrayer: (p) => showMarkSheet(context, ref, d.date, p),
            ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
        child: Text(l.weekHint, style: context.type.secondary.copyWith(color: c.ink2)),
      ),
    ]);
  }
}

/// The full-day streak: days in a row with all five prayed, up to yesterday (or today once it is complete).
class _Streak extends ConsumerWidget {
  const _Streak({required this.today});

  final CivilDate today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final c = context.c;
    final n = ref.watch(streakProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
      child: Text(n == 0 ? l.streakNone : l.streakDays(n), style: context.type.secondary.copyWith(color: c.ink2)),
    );
  }
}

class _WeekRow extends StatelessWidget {
  const _WeekRow({required this.day, required this.label, required this.isToday, required this.settings, required this.onTap, required this.onPrayer});

  final TrackerDay day;
  final String label;
  final bool isToday;
  final AppSettings settings;

  /// Open the day on Today.
  final VoidCallback onTap;

  /// Open "How did you pray?" for one prayer.
  final void Function(Prayer) onPrayer;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = L.of(context);
    String word(Status s) => switch (s) {
          Status.jamaat => l.statusJamaat,
          Status.onTime => l.statusOnTime,
          Status.late => l.statusLate,
          Status.missed => l.statusMissed,
          Status.madeUp => l.statusMadeUp,
          Status.now => l.silentNow,
          Status.later => l.laterToday,
          _ => l.notYetMarked,
        };
    String aria(int i) =>
        '$label, ${_shortName(Prayer.values[i], day.date.isFriday, settings)}: ${word(day.statuses[i])}';
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      height: 48,
      decoration: BoxDecoration(color: isToday ? c.rowNow : Colors.transparent, borderRadius: BorderRadius.circular(10)),
      child: Row(children: [
        SizedBox(
          width: 72,
          child: Semantics(
            button: true,
            label: label,
            excludeSemantics: true,
            child: Pressable(
              onTap: onTap,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(label,
                    style: context.type.secondary.copyWith(
                      color: day.zero && !isToday ? c.missed : c.ink,
                      fontWeight: isToday ? FontWeight.w600 : FontWeight.w400,
                    )),
              ),
            ),
          ),
        ),
        for (var i = 0; i < 5; i++)
          Expanded(
            child: Semantics(
              button: true,
              label: aria(i),
              excludeSemantics: true,
              child: Pressable(
                onTap: () => onPrayer(Prayer.values[i]),
                minSize: 44,
                child: Center(child: StatusGlyph(day.statuses[i], size: 22)),
              ),
            ),
          ),
      ]),
    );
  }
}

class _MonthView extends ConsumerWidget {
  const _MonthView({required this.selected});

  final CivilDate? selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final c = context.c;
    final locale = Localizations.localeOf(context).languageCode;
    final urduUi = locale == 'ur';
    final today = ref.watch(todayDateProvider);
    final sel = selected ?? today;
    final now = ref.watch(nowProvider).value ?? ref.watch(clockProvider).now();
    final cal = ref.watch(hijriProvider);
    final month = hijriMonthOf(sel, cal);
    final marks = ref.watch(marksRangeProvider((month.first.iso, month.last.iso))).value ?? const {};
    final days = trackerDays(
      from: month.first,
      to: month.last,
      today: today,
      marks: marks,
      todayTimes: ref.watch(dayTimesProvider(today)),
      now: now,
      since: ref.watch(trackingSinceProvider).value,
    );
    final events = islamicEventsInMonth(month.hijri.month, month.first, month.last);
    final past = days.where((d) => d.date.compareTo(today) <= 0);
    final counts = statusCounts(past);
    final prayed = past.fold(0, (n, d) => n + d.prayed);
    final title = '${urduUi ? month.hijri.monthUr : month.hijri.monthEn} ${month.hijri.year}';
    final subtitle = l.rangeTo(fmtDayShort(month.first, locale), fmtDayShort(month.last, locale));
    final notifier = ref.read(_calendarProvider.notifier);

    // Monday-first grid; DateTime.weekday is 1 (Mon) to 7 (Sun).
    final lead = DateTime(month.first.year, month.first.month, month.first.day).weekday - 1;
    final weekdays = [
      for (var i = 0; i < 7; i++)
        fmtDayShort(const CivilDate(2026, 10, 5).addDays(i), locale).split(' ').first,
    ];

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _PagerHeader(
        title: title,
        subtitle: subtitle,
        onPrev: () => notifier.select(month.first.addDays(-1)),
        onNext: month.last.compareTo(today.addDays(400)) > 0 ? null : () => notifier.select(month.last.addDays(1)),
      ),
      const SizedBox(height: 8),
      Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.line)),
        child: Column(children: [
          ExcludeSemantics(
            child: Row(children: [
              for (final w in weekdays)
                Expanded(child: Center(child: Text(w, style: context.type.caption.copyWith(color: c.ink2)))),
            ]),
          ),
          const SizedBox(height: 4),
          for (var row = 0; row * 7 < lead + days.length; row++)
            Row(children: [
              for (var col = 0; col < 7; col++)
                Expanded(
                  child: () {
                    final i = row * 7 + col - lead;
                    if (i < 0 || i >= days.length) return const SizedBox(height: 56);
                    final d = days[i];
                    return _MonthCell(
                      events: islamicEventsOn(events, d.date),
                      day: d,
                      hijriDay: i + 1,
                      isToday: d.date == today,
                      isSelected: d.date == sel,
                      isPast: d.date.compareTo(today) <= 0,
                      onTap: () => notifier.select(d.date),
                    );
                  }(),
                ),
            ]),
        ]),
      ),
      const SizedBox(height: 12),
      for (final e in islamicEventsOn(events, sel)) _EventCard(event: e, locale: locale),
      _DayPanel(date: sel, day: days.firstWhere((d) => d.date == sel)),
      const SizedBox(height: 20),
      Divider(height: 1, color: c.line),
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 14, 4, 16),
        child: Text(l.monthSummary(prayed, past.length * 5, counts[Status.jamaat] ?? 0),
            style: context.type.secondary.copyWith(color: c.ink2)),
      ),
      _IslamicLink(today: today, hijriMonth: month.hijri.month),
      const _TimetableLink(),
    ]);
  }
}

/// An Islamic date on the selected day, right under the calendar.
class _EventCard extends StatelessWidget {
  const _EventCard({required this.event, required this.locale});

  final IslamicEvent event;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = L.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(color: c.signal.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(16), border: Border.all(color: c.signal)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Container(width: 8, height: 8, decoration: BoxDecoration(color: c.signal, shape: BoxShape.circle)),
        ),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 2, children: [
            Text(islamicEventTitle(l, event.kind), style: context.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w600)),
            Text(islamicWhen(l, event, locale), style: context.type.secondary.copyWith(color: c.ink2)),
          ]),
        ),
      ]),
    );
  }
}

class _MonthCell extends StatelessWidget {
  const _MonthCell({
    this.events = const [],
    required this.day,
    required this.hijriDay,
    required this.isToday,
    required this.isSelected,
    required this.isPast,
    required this.onTap,
  });

  final TrackerDay day;

  /// Islamic dates on this day: the cell gets an amber dot.
  final List<IslamicEvent> events;
  final int hijriDay;
  final bool isToday;
  final bool isSelected;
  final bool isPast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = L.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final zero = isPast && !isToday && day.zero;
    // Any missed prayer tints the day red (a prayer whose time ended unmarked is missed); nothing prayed is stronger.
    final missed = isPast && day.tracked && day.statuses.any((s) => s == Status.missed || s == Status.unmarked);
    return Semantics(
      selected: isSelected,
      button: true,
      label: ['${fmtDayLong(day.date, locale)}, $hijriDay', for (final e in events) islamicEventTitle(l, e.kind)].join(', '),
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        minSize: 44,
        child: Container(
          height: 56,
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: zero
                ? c.missed.withValues(alpha: 0.18)
                : missed
                    ? c.missed.withValues(alpha: 0.09)
                    : (isToday ? c.rowNow : Colors.transparent),
            borderRadius: BorderRadius.circular(10),
            border: isSelected ? Border.all(color: c.ink, width: 1.5) : null,
          ),
          foregroundDecoration: events.isEmpty
              ? null
              : BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  gradient: RadialGradient(
                    center: const Alignment(0.72, -0.72),
                    radius: 0.09,
                    colors: [c.signal, c.signal, c.signal.withValues(alpha: 0)],
                    stops: const [0, 0.98, 1],
                  ),
                ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, spacing: 2, children: [
            Text('$hijriDay',
                style: context.type.body.copyWith(
                  color: missed ? c.missed : c.ink,
                  fontWeight: isToday ? FontWeight.w600 : FontWeight.w500,
                  height: 1.1,
                  fontFamily: Fonts.plex,
                )),
            Text('${day.date.day}', style: context.type.caption.copyWith(color: c.ink2, fontSize: 10, height: 1.1, fontFamily: Fonts.plex)),
            if (isPast && day.tracked)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(spacing: 1.5, children: [
                  for (final s in day.statuses)
                    Expanded(
                      child: Container(
                        height: 4,
                        decoration: BoxDecoration(color: statusColor(c, s), borderRadius: BorderRadius.circular(1)),
                      ),
                    ),
                ]),
              )
            else
              const SizedBox(height: 4),
          ]),
        ),
      ),
    );
  }
}

/// The selected day's five prayers with times and marks; tap one to mark it.
class _DayPanel extends ConsumerWidget {
  const _DayPanel({required this.date, required this.day});

  final CivilDate date;
  final TrackerDay day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final c = context.c;
    final locale = Localizations.localeOf(context).languageCode;
    final settings = ref.watch(currentSettingsProvider);
    final times = ref.watch(dayTimesProvider(date));
    final resolver = ref.watch(jamaatResolverProvider);
    final today = ref.watch(todayDateProvider);
    final now = ref.watch(nowProvider).value ?? ref.watch(clockProvider).now();
    final h = ref.watch(hijriProvider).of(date);
    final isPast = date.compareTo(today) < 0;
    final zero = isPast && day.zero;

    return Container(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(date == today ? '${l.dayToday}, ${fmtDayLong(date, locale)}' : fmtDayLong(date, locale),
              style: context.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w600)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: Text(locale == 'ur' ? h.ur : h.en, style: context.type.secondary.copyWith(color: c.ink2)),
        ),
        if (zero)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Text(l.zeroDayNote, style: context.type.secondary.copyWith(color: c.missed)),
          ),
        for (var i = 0; i < 5; i++)
          () {
            final p = Prayer.values[i];
            final w = times.window(p);
            final j = resolver.jamaat(times, p);
            final started = !now.isBefore(w.start);
            final name = _shortName(p, date.isFriday, settings);
            return Pressable(
              onTap: started ? () => showMarkSheet(context, ref, date, p) : null,
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(spacing: 12, children: [
                  StatusGlyph(day.statuses[i], size: 22),
                  Expanded(
                    child: _urduNames(settings)
                        ? Text(name, locale: context.nameLocale, style: context.names(AppText.urduList).copyWith(fontSize: 18, color: c.ink))
                        : Text(name, style: context.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w500)),
                  ),
                  Text(ltr(fmtTime(w.start)), style: context.type.time.copyWith(color: c.ink2, fontSize: 14)),
                  SizedBox(
                    width: 84,
                    child: j == null
                        ? const SizedBox.shrink()
                        : Row(mainAxisAlignment: MainAxisAlignment.end, spacing: 4, children: [
                            MasjidMark(color: c.ink2),
                            Text(ltr(fmtTime(j)),
                                style: context.type.time.copyWith(color: c.ink, fontSize: 14, fontWeight: FontWeight.w600)),
                          ]),
                  ),
                ]),
              ),
            );
          }(),
        if (zero || (isPast && day.statuses.contains(Status.unmarked)))
          Pressable(
            onTap: () async {
              for (var i = 0; i < 5; i++) {
                if (day.statuses[i] == Status.unmarked) await applyMark(ref, date, Prayer.values[i], MarkStatus.missed);
              }
            },
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              alignment: Alignment.center,
              child: Text(l.addRestToMakeUp, style: context.type.button.copyWith(color: c.ink)),
            ),
          ),
        Pressable(
          onTap: () {
            ref.read(viewedDateProvider.notifier).show(date == today ? null : date);
            context.go('/today');
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            alignment: Alignment.center,
            child: Text(l.openOnToday, style: context.type.button.copyWith(color: c.ink2)),
          ),
        ),
      ]),
    );
  }
}

/// The Year page (TrackerYear board): Months, Every day or Prayers, the
/// choice remembered. All three show this Gregorian year so far.
class _YearView extends ConsumerWidget {
  const _YearView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final c = context.c;
    final s = ref.watch(currentSettingsProvider);
    final today = ref.watch(todayDateProvider);
    final marks = ref.watch(marksRangeProvider(('${today.year}-01-01', '${today.year}-12-31'))).value ?? const {};
    final now = ref.watch(clockProvider).now();
    final stats = yearStats(
      today.year,
      marks,
      since: ref.watch(trackingSinceProvider).value,
      today: today,
      // A prayer is missed once its time is over: the days before yesterday always are; yesterday's Isha and
      // today's prayers only when their own time has ended (the one on now and those to come are not).
      over: (d, p) => d.compareTo(today.addDays(-1)) < 0 || !now.isBefore(ref.read(dayTimesProvider(d)).window(p).end),
    );
    final pct = '${(stats.all.share(stats.all.inTime) * 100).round()}%';
    final views = {YearView.months: l.yearViewMonths, YearView.days: l.yearViewDays, YearView.prayers: l.yearViewPrayers};

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(l.yearSoFar('${today.year}'), style: context.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w600), textAlign: TextAlign.center),
      Text(stats.all.total == 0 ? l.noDataYet : l.yearShare(pct), style: context.type.secondary.copyWith(color: c.ink2), textAlign: TextAlign.center),
      const SizedBox(height: 12),
      Row(spacing: 6, children: [
        for (final MapEntry(key: v, value: label) in views.entries)
          Expanded(
            child: Semantics(
              selected: v == s.yearView,
              button: true,
              child: Pressable(
                onTap: () => ref.read(settingsRepositoryProvider).set('yearView', v),
                child: Container(
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: v == s.yearView ? c.ink : c.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: v == s.yearView ? null : Border.all(color: c.line),
                  ),
                  child: Text(label, style: context.type.button.copyWith(color: v == s.yearView ? c.bg : c.ink, fontSize: 14)),
                ),
              ),
            ),
          ),
      ]),
      const SizedBox(height: 16),
      switch (s.yearView) {
        YearView.months => _MonthsBars(stats: stats.months, year: today.year, today: today),
        YearView.days => const _YearDays(),
        YearView.prayers => _PrayerBars(stats: stats.prayers),
      },
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
        child: Text(l.yearNote, style: context.type.secondary.copyWith(color: c.ink2)),
      ),
    ]);
  }
}

/// A stacked bar: with jamaat, on time, late, made up, missed.
class _StackedBar extends StatelessWidget {
  const _StackedBar({required this.tally});

  final StatusTally tally;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SizedBox(
      height: 10,
      width: double.infinity,
      child: CustomPaint(
        painter: _BarPainter(
          parts: [
            (tally.jamaat, c.jamaat),
            (tally.onTime, c.jamaat.withValues(alpha: 0.5)),
            (tally.late, c.late),
            (tally.madeUp, c.madeup),
            (tally.missed, c.missed),
          ],
          track: c.line,
        ),
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter({required this.parts, required this.track});

  final List<(int, Color)> parts;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(5));
    canvas.save();
    canvas.clipRRect(r);
    canvas.drawRect(Offset.zero & size, Paint()..color = track);
    final total = parts.fold<int>(0, (n, p) => n + p.$1);
    if (total > 0) {
      var x = 0.0;
      for (final (n, color) in parts) {
        if (n == 0) continue;
        final w = size.width * n / total;
        canvas.drawRect(Rect.fromLTWH(x, 0, w, size.height), Paint()..color = color);
        x += w;
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BarPainter old) => old.track != track || old.parts.toString() != parts.toString();
}

class _MonthsBars extends StatelessWidget {
  const _MonthsBars({required this.stats, required this.year, required this.today});

  final List<StatusTally> stats;
  final int year;
  final CivilDate today;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final c = context.c;
    final locale = Localizations.localeOf(context).languageCode;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.line)),
      child: Column(children: [
        for (var m = 1; m <= today.month; m++)
          () {
            final t = stats[m - 1];
            final name = fmtDayShort(CivilDate(year, m, 1), locale).split(' ').last;
            return Semantics(
              label: l.monthStats(name, '${t.jamaat}', '${t.onTime}', '${t.late}', '${t.missed}'),
              excludeSemantics: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(spacing: 10, children: [
                  SizedBox(width: 36, child: Text(name, style: context.type.secondary.copyWith(color: c.ink2))),
                  Expanded(child: _StackedBar(tally: t)),
                  SizedBox(
                    width: 44,
                    child: Text(t.total == 0 ? '—' : '${(t.share(t.inTime) * 100).round()}%',
                        textAlign: TextAlign.end, style: context.type.secondary.copyWith(color: c.ink, fontWeight: FontWeight.w600)),
                  ),
                ]),
              ),
            );
          }(),
        const _Legend(),
      ]),
    );
  }
}

class _PrayerBars extends ConsumerWidget {
  const _PrayerBars({required this.stats});

  final List<StatusTally> stats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final c = context.c;
    final s = ref.watch(currentSettingsProvider);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.line)),
      child: Column(children: [
        for (final p in Prayer.values)
          () {
            final t = stats[p.index];
            final name = _shortName(p, false, s);
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 6, children: [
                Row(children: [
                  Expanded(
                    child: _urduNames(s)
                        ? Text(name, locale: context.nameLocale, style: context.names(AppText.urduList).copyWith(fontSize: 18, color: c.ink, height: 1.8))
                        : Text(name, style: context.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w600)),
                  ),
                  Text(t.total == 0 ? '—' : l.withJamaatShare('${(t.share(t.jamaat) * 100).round()}%'),
                      style: context.type.secondary.copyWith(color: c.ink2)),
                ]),
                _StackedBar(tally: t),
              ]),
            );
          }(),
        const _Legend(),
      ]),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = L.of(context);
    Widget item(Color color, String label) => Row(mainAxisSize: MainAxisSize.min, spacing: 4, children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
          Text(label, style: context.type.caption.copyWith(color: c.ink2)),
        ]);
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Wrap(spacing: 12, runSpacing: 4, children: [
        item(c.jamaat, l.statusJamaat),
        item(c.jamaat.withValues(alpha: 0.5), l.statusOnTime),
        item(c.late, l.statusLate),
        item(c.madeup, l.statusMadeUp),
        item(c.missed, l.statusMissed),
      ]),
    );
  }
}

/// Twelve months of this Gregorian year, one square per day.
class _YearDays extends ConsumerWidget {
  const _YearDays();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final c = context.c;
    final locale = Localizations.localeOf(context).languageCode;
    final today = ref.watch(todayDateProvider);
    final first = CivilDate(today.year, 1, 1);
    final last = CivilDate(today.year, 12, 31);
    final marks = ref.watch(marksRangeProvider((first.iso, last.iso))).value ?? const {};
    final since = ref.watch(trackingSinceProvider).value;
    final days = {for (final d in trackerDays(from: first, to: last, today: today, marks: marks, since: since)) d.date: d};
    final notifier = ref.read(_calendarProvider.notifier);

    Color fill(TrackerDay d) {
      if (d.date.compareTo(today) > 0 || !d.tracked) return c.sunken;
      if (d.zero) return d.date == today ? c.sunken : c.missed.withValues(alpha: 0.6);
      return c.jamaat.withValues(alpha: 0.2 + 0.16 * d.prayed);
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('${today.year}', style: context.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w600), textAlign: TextAlign.center),
      const SizedBox(height: 8),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.line)),
        child: Column(spacing: 6, children: [
          for (var m = 1; m <= 12; m++)
            Row(children: [
              SizedBox(
                width: 40,
                child: Text(fmtDayShort(CivilDate(today.year, m, 1), locale).split(' ').last,
                    style: context.type.caption.copyWith(color: c.ink2)),
              ),
              Expanded(
                child: Row(spacing: 1.5, children: [
                  for (var d = 1; d <= 31; d++)
                    Expanded(
                      child: () {
                        final date = CivilDate(today.year, m, d);
                        final td = days[date];
                        if (td == null || date.month != m) return const SizedBox(height: 12);
                        return GestureDetector(
                          onTap: () {
                            Haptic.tap();
                            notifier.select(date);
                            notifier.mode(CalendarMode.month);
                          },
                          child: Container(
                            height: 12,
                            decoration: BoxDecoration(
                              color: fill(td),
                              borderRadius: BorderRadius.circular(2),
                              border: date == today ? Border.all(color: c.ink, width: 1) : null,
                            ),
                          ),
                        );
                      }(),
                    ),
                ]),
              ),
            ]),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
        child: Text(l.yearHint, style: context.type.secondary.copyWith(color: c.ink2)),
      ),
    ]);
  }
}

/// The next white-day fasts and a link to every Islamic date (Calendar board).
class _IslamicLink extends ConsumerWidget {
  const _IslamicLink({required this.today, this.hijriMonth});

  final CivilDate today;

  /// The month on screen: the dates list opens on it.
  final int? hijriMonth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final c = context.c;
    final locale = Localizations.localeOf(context).languageCode;
    final year = islamicYear(today, ref.watch(hijriProvider), months: 2);
    final white = [for (final m in year) ...m.events].where((e) => e.kind == IslamicEventKind.whiteDays).firstOrNull;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Pressable(
        onTap: () => context.push(hijriMonth == null ? '/calendar/islamic' : '/calendar/islamic?month=$hijriMonth'),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.line)),
          child: Row(spacing: 12, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (white != null)
                  Text(l.nextWhiteDays(islamicWhen(l, white, locale)), style: context.type.body.copyWith(color: c.ink)),
                Text(l.allDates, style: context.type.secondary.copyWith(color: c.ink2, fontWeight: FontWeight.w600)),
              ]),
            ),
            StrokeIcon(AppIcons.chevronEnd, color: c.ink2, size: 18, mirror: true),
          ]),
        ),
      ),
    );
  }
}

/// The monthly timetable (Monthly board).
class _TimetableLink extends StatelessWidget {
  const _TimetableLink();

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Pressable(
        onTap: () => context.push('/calendar/timetable'),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.line)),
          child: Row(spacing: 12, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.monthlyTimetable, style: context.type.body.copyWith(color: c.ink)),
                Text(l.monthlyTimetableNote, style: context.type.secondary.copyWith(color: c.ink2)),
              ]),
            ),
            StrokeIcon(AppIcons.chevronEnd, color: c.ink2, size: 18, mirror: true),
          ]),
        ),
      ),
    );
  }
}
