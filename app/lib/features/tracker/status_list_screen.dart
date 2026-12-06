import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/engine/day_times.dart';
import '../../core/engine/prayer.dart';
import '../../core/sync/mark_event.dart';
import '../../core/tracker/status_list.dart';
import '../../core/tracker/tracker.dart';
import '../../data/settings_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/format.dart';
import '../../ui/icons.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/pressable.dart';
import '../../ui/widgets/status_glyph.dart';
import 'calendar_screen.dart';
import 'mark_sheet.dart';

/// The date ranges the list can show.
enum ListRange { last7, hijriMonth, last30, last3Months, all, custom }

/// Status for the `status` query value of `/calendar/list`; missed when absent or unknown.
Status listStatusFromQuery(String? raw) => switch (raw) {
      'jamaat' => Status.jamaat,
      'ontime' => Status.onTime,
      'late' => Status.late,
      'madeup' => Status.madeUp,
      _ => Status.missed,
    };

/// The `status` query value for [s].
String listStatusQuery(Status s) => switch (s) {
      Status.jamaat => 'jamaat',
      Status.onTime => 'ontime',
      Status.late => 'late',
      Status.madeUp => 'madeup',
      _ => 'missed',
    };

/// The route of the shared list page for [status]: on [from]..[to] when given, else on [range] when given, else
/// on the range of the Missed badge setting (the badge and the old make-up route open it that way).
String statusListRoute(Status status, {CivilDate? from, CivilDate? to, ListRange? range}) {
  final q = [
    'status=${listStatusQuery(status)}',
    if (from != null && to != null) ...['from=${from.iso}', 'to=${to.iso}'] else if (range != null) 'range=${range.name}',
  ];
  return '/calendar/list?${q.join('&')}';
}

/// The list range that matches a Missed badge setting.
ListRange listRangeFor(MissedBadge b) => switch (b) {
      MissedBadge.off || MissedBadge.last7 => ListRange.last7,
      MissedBadge.last30 => ListRange.last30,
      MissedBadge.hijriMonth => ListRange.hijriMonth,
      MissedBadge.allTime => ListRange.all,
    };

String _statusLabel(L l, Status s) => switch (s) {
      Status.jamaat => l.statusJamaat,
      Status.onTime => l.statusOnTime,
      Status.late => l.statusLate,
      Status.madeUp => l.statusMadeUp,
      _ => l.statusMissed,
    };

/// Short tile label ("Made up", not "Made up (qaza)"), as on the Week tiles.
String _tileLabel(L l, Status s) => s == Status.madeUp ? l.madeUpAction : _statusLabel(l, s);

String _note(L l, Status s) => switch (s) {
      Status.jamaat => l.statusNoteJamaat,
      Status.onTime => l.statusNoteOnTime,
      Status.late => l.statusNoteLate,
      Status.madeUp => l.statusNoteMadeUp,
      _ => l.statusNoteMissed,
    };

bool _urduNames(AppSettings s) => s.urduInterface || s.names == PrayerNameScript.arabic;

/// One list page for every status (Calendar tiles and "N prayers to make up"): the last 7 days by default,
/// newest first, with a range, prayer, sort and group filter.
class StatusListScreen extends ConsumerStatefulWidget {
  const StatusListScreen({super.key, this.status = Status.missed, this.from, this.to, this.range});

  final Status status;

  /// A custom range to open on (a paged-back Week tile).
  final CivilDate? from;
  final CivilDate? to;

  /// A named range to open on (this week's tiles: the last 7 days). With neither this nor [from]/[to], the list
  /// opens on the range of the Missed badge setting.
  final ListRange? range;

  @override
  ConsumerState<StatusListScreen> createState() => _StatusListScreenState();
}

class _StatusListScreenState extends ConsumerState<StatusListScreen> {
  late Status _status = widget.status;
  late ListRange _range = widget.from != null && widget.to != null
      ? ListRange.custom
      : widget.range ?? listRangeFor(ref.read(currentSettingsProvider).missedBadge);
  late (CivilDate, CivilDate)? _custom = widget.from != null && widget.to != null ? (widget.from!, widget.to!) : null;
  Set<Prayer> _prayers = {};
  ListSort _sort = ListSort.newestFirst;
  ListGroup _group = ListGroup.date;

  (CivilDate, CivilDate) _bounds(CivilDate today, CivilDate? since) {
    switch (_range) {
      case ListRange.last7:
        return weekRange(today, 0);
      case ListRange.hijriMonth:
        return (hijriMonthOf(today, ref.read(hijriProvider)).first, today);
      case ListRange.last30:
        return (today.addDays(-29), today);
      case ListRange.last3Months:
        return (today.addDays(-89), today);
      case ListRange.all:
        return (since ?? today, today);
      case ListRange.custom:
        return _custom ?? weekRange(today, 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final c = context.c;
    final locale = Localizations.localeOf(context).languageCode;
    final settings = ref.watch(currentSettingsProvider);
    final today = ref.watch(todayDateProvider);
    final now = ref.watch(nowProvider).value ?? ref.watch(clockProvider).now();
    final since = ref.watch(trackingSinceProvider).value;
    final marks = since == null ? const <String, String>{} : ref.watch(marksRangeProvider((since.iso, today.iso))).value ?? const {};
    final all = since == null
        ? const <PrayerEntry>[]
        : statusEntries(
            marks: marks,
            from: since,
            to: today,
            today: today,
            since: since,
            over: prayerOver(today: today, now: now, times: (d) => ref.read(dayTimesProvider(d))),
          );
    final (first, last) = _bounds(today, since);
    final inRange = [for (final e in all) if (e.date.compareTo(first) >= 0 && e.date.compareTo(last) <= 0) e];
    final filtered = forPrayers(inRange, _prayers);
    final counts = listCounts(filtered);
    final rows = sortedFor(filtered, _status, _sort);
    final groups = groupEntries(rows, _group);
    final older = _range == ListRange.all ? 0 : forPrayers(all, _prayers).where((e) => e.status == _status && e.date.compareTo(first) < 0).length;
    final top = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayFor(c.bg),
      child: Material(
        color: c.bg,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(height: top + 8),
          Row(children: [
            Pressable(
              semanticLabel: MaterialLocalizations.of(context).backButtonTooltip,
              onTap: () => context.canPop() ? context.pop() : context.go('/calendar'),
              child: SizedBox(width: 48, height: 48, child: Center(child: StrokeIcon(AppIcons.chevronStart, color: c.ink, mirror: true))),
            ),
            Expanded(
              child: Semantics(header: true, child: Text(l.statusListTitle, style: context.type.title.copyWith(color: c.ink))),
            ),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: _Tiles(counts: counts, selected: _status, onSelect: (s) => setState(() => _status = s)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Text(_note(l, _status), style: context.type.secondary.copyWith(color: c.ink2)),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 2),
            child: Row(spacing: 8, children: [
              _Chip(label: _rangeLabel(l, locale, first, last), active: _range != ListRange.last7, onTap: () => _pickRange(today, since, counts)),
              _Chip(label: _prayersLabel(l, settings), active: _prayers.isNotEmpty, onTap: () => _pickPrayers(inRange, settings)),
              _Chip(
                label: '${_sort == ListSort.newestFirst ? l.sortNewest : l.sortOldest}, ${_group == ListGroup.date ? l.groupDate : l.groupPrayer}',
                active: _sort != ListSort.newestFirst || _group != ListGroup.date,
                onTap: _pickSort,
              ),
            ]),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                if (groups.isEmpty) _Empty(status: _status) else for (final g in groups) _GroupView(group: g, settings: settings, onMadeUp: _madeUp),
                if (_range != ListRange.all) ...[
                  const SizedBox(height: 12),
                  if (older > 0)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                      child: Text(l.listMoreBefore(older, fmtDayShort(first, locale)), style: context.type.secondary.copyWith(color: c.ink2)),
                    ),
                  _AllDatesButton(onTap: () => setState(() => _range = ListRange.all)),
                ],
              ],
            ),
          ),
        ]),
      ),
    );
  }

  String _rangeLabel(L l, String locale, CivilDate first, CivilDate last) => switch (_range) {
        ListRange.last7 => l.rangeLast7,
        ListRange.hijriMonth => l.rangeHijriMonth,
        ListRange.last30 => l.rangeLast30,
        ListRange.last3Months => l.rangeLast3Months,
        ListRange.all => l.rangeAllDates,
        ListRange.custom => l.rangeTo(fmtDayShort(first, locale), fmtDayShort(last, locale)),
      };

  String _prayersLabel(L l, AppSettings s) {
    if (_prayers.isEmpty || _prayers.length == Prayer.values.length) return l.allPrayers;
    return [for (final p in Prayer.values) if (_prayers.contains(p)) PrayerNames.en(p.key)].join(', ');
  }

  Future<void> _madeUp(PrayerEntry e) async {
    final l = L.of(context);
    final settings = ref.read(currentSettingsProvider);
    final locale = Localizations.localeOf(context).languageCode;
    final prior = e.marked ? MarkStatus.missed : MarkStatus.none;
    await applyMark(ref, e.date, e.prayer, MarkStatus.madeup);
    if (!mounted) return;
    final name = _urduNames(settings) ? PrayerNames.en(e.prayer.key, friday: e.date.isFriday) : prayerDisplayName(e.prayer, e.date, settings);
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text(l.madeUpDone(name, fmtDayShort(e.date, locale))),
        action: SnackBarAction(label: l.undoAction, onPressed: () => applyMark(ref, e.date, e.prayer, prior)),
      ));
  }

  Future<void> _pickRange(CivilDate today, CivilDate? since, Map<Status, int> counts) async {
    final l = L.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final picked = await _sheet<ListRange>(
      context,
      (ctx) {
        final c = ctx.c;
        Widget row(ListRange r, String label, String sub) => _ChoiceRow(
              label: label,
              sub: sub,
              selected: r == _range,
              onTap: () => Navigator.pop(ctx, r),
            );
        final hijri = hijriMonthOf(today, ref.read(hijriProvider));
        return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(l.dateRangeTitle, style: ctx.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w600)),
          ),
          row(ListRange.last7, l.rangeLast7, l.rangeTo(fmtDayShort(weekRange(today, 0).$1, locale), l.dayToday)),
          row(ListRange.hijriMonth, l.rangeHijriMonth, l.rangeFromDate(fmtDayShort(hijri.first, locale))),
          row(ListRange.last30, l.rangeLast30, l.rangeFromDate(fmtDayShort(today.addDays(-29), locale))),
          row(ListRange.last3Months, l.rangeLast3Months, l.rangeFromDate(fmtDayShort(today.addDays(-89), locale))),
          row(ListRange.all, l.rangeAllDates, since == null ? '' : l.rangeSinceStarted(fmtDayShort(since, locale))),
          row(ListRange.custom, l.rangeCustom, l.rangeCustomSub),
        ]);
      },
    );
    if (picked == null || !mounted) return;
    if (picked == ListRange.custom) {
      final first = since ?? today.addDays(-29);
      final r = await showDateRangePicker(
        context: context,
        firstDate: DateTime(first.year, first.month, first.day),
        lastDate: DateTime(today.year, today.month, today.day),
      );
      if (r == null || !mounted) return;
      setState(() {
        _range = ListRange.custom;
        _custom = (CivilDate.of(r.start), CivilDate.of(r.end));
      });
    } else {
      setState(() => _range = picked);
    }
  }

  Future<void> _pickPrayers(List<PrayerEntry> inRange, AppSettings settings) async {
    final l = L.of(context);
    final byPrayer = {for (final p in Prayer.values) p: inRange.where((e) => e.prayer == p && e.status == _status).length};
    final result = await _sheet<Set<Prayer>>(context, (ctx) {
      var picked = {..._prayers};
      return StatefulBuilder(builder: (ctx, set) {
        final c = ctx.c;
        final total = picked.isEmpty ? byPrayer.values.fold(0, (a, b) => a + b) : picked.fold(0, (a, p) => a + byPrayer[p]!);
        return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 12, 4),
            child: Row(children: [
              Expanded(child: Text(l.prayersTitle, style: ctx.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w600))),
              Pressable(
                onTap: () => set(() => picked = {}),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  child: Text(l.prayersAll, style: ctx.type.button.copyWith(color: c.jamaat)),
                ),
              ),
            ]),
          ),
          for (final p in Prayer.values)
            _ChoiceRow(
              label: PrayerNames.en(p.key),
              arabic: _urduNames(settings) ? PrayerNames.ar(p.key) : null,
              trailing: '${byPrayer[p]}',
              selected: picked.isEmpty || picked.contains(p),
              checkbox: true,
              onTap: () => set(() {
                if (picked.isEmpty) picked = {...Prayer.values};
                picked.contains(p) ? picked.remove(p) : picked.add(p);
                if (picked.length == Prayer.values.length) picked = {};
              }),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
            child: Pressable(
              onTap: () => Navigator.pop(ctx, picked),
              child: Container(
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: c.btnBg, borderRadius: BorderRadius.circular(12)),
                child: Text(l.prayersShow(total), style: ctx.type.button.copyWith(color: c.btnInk)),
              ),
            ),
          ),
        ]);
      });
    });
    if (result != null && mounted) setState(() => _prayers = result);
  }

  Future<void> _pickSort() async {
    final l = L.of(context);
    await _sheet<void>(context, (ctx) {
      return StatefulBuilder(builder: (ctx, set) {
        final c = ctx.c;
        Widget title(String t) => Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
              child: Text(t, style: ctx.type.secondary.copyWith(color: c.ink2, fontWeight: FontWeight.w600)),
            );
        void apply(VoidCallback f) {
          setState(f);
          set(() {});
        }
        return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          title(l.sortTitle),
          _ChoiceRow(label: l.sortNewest, selected: _sort == ListSort.newestFirst, onTap: () => apply(() => _sort = ListSort.newestFirst)),
          _ChoiceRow(label: l.sortOldest, selected: _sort == ListSort.oldestFirst, onTap: () => apply(() => _sort = ListSort.oldestFirst)),
          title(l.groupTitle),
          _ChoiceRow(label: l.groupDate, selected: _group == ListGroup.date, onTap: () => apply(() => _group = ListGroup.date)),
          _ChoiceRow(label: l.groupPrayer, selected: _group == ListGroup.prayer, onTap: () => apply(() => _group = ListGroup.prayer)),
        ]);
      });
    });
  }
}

Future<T?> _sheet<T>(BuildContext context, WidgetBuilder builder) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.c.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(child: SingleChildScrollView(child: builder(ctx))),
    );

/// One tile per status with its count; the selected one is outlined.
class _Tiles extends StatelessWidget {
  const _Tiles({required this.counts, required this.selected, required this.onSelect});

  final Map<Status, int> counts;
  final Status selected;
  final ValueChanged<Status> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = L.of(context);
    return Row(spacing: 6, children: [
      for (final s in listStatuses)
        Expanded(
          child: Semantics(
            selected: s == selected,
            inMutuallyExclusiveGroup: true,
            button: true,
            label: l.statusCount(counts[s] ?? 0, _statusLabel(l, s)),
            excludeSemantics: true,
            child: Pressable(
              onTap: () => onSelect(s),
              child: Container(
                constraints: const BoxConstraints(minHeight: 72),
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: s == selected ? c.ink : c.line, width: s == selected ? 2 : 1),
                ),
                child: Column(spacing: 2, children: [
                  StatusGlyph(s, size: 18),
                  Text('${counts[s] ?? 0}', style: context.type.title.copyWith(color: c.ink, fontSize: 18, height: 1.2)),
                  Text(_tileLabel(l, s),
                      style: context.type.caption.copyWith(color: c.ink2, height: 1.2), textAlign: TextAlign.center, maxLines: 2),
                ]),
              ),
            ),
          ),
        ),
    ]);
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.active, required this.onTap});

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Pressable(
      onTap: onTap,
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? c.rowNow : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: active ? c.jamaat : c.line),
        ),
        child: Text(label, style: context.type.button.copyWith(color: c.ink, fontSize: 14), maxLines: 1),
      ),
    );
  }
}

class _AllDatesButton extends StatelessWidget {
  const _AllDatesButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Pressable(
      onTap: onTap,
      child: Container(
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: c.ink, width: 1.5)),
        child: Text(L.of(context).rangeAllDates, style: context.type.button.copyWith(color: c.ink)),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.status});

  final Status status;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = L.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 0),
      child: Column(spacing: 12, children: [
        StatusGlyph(status == Status.missed ? Status.onTime : status, size: 44),
        Text(status == Status.missed ? l.makeUpEmpty : l.listEmptyTitle,
            style: context.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w600), textAlign: TextAlign.center),
        Text(l.listEmptyBody, style: context.type.secondary.copyWith(color: c.ink2), textAlign: TextAlign.center),
      ]),
    );
  }
}

/// A radio or checkbox row in a sheet.
class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({required this.label, required this.selected, required this.onTap, this.sub, this.trailing, this.arabic, this.checkbox = false});

  final String label;
  final String? sub;
  final String? trailing;
  final String? arabic;
  final bool selected;
  final bool checkbox;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Semantics(
      checked: selected,
      inMutuallyExclusiveGroup: !checkbox,
      child: Pressable(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
          child: Row(spacing: 16, children: [
            Container(
              width: 20,
              height: 20,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: checkbox ? BoxShape.rectangle : BoxShape.circle,
                borderRadius: checkbox ? BorderRadius.circular(5) : null,
                color: checkbox && selected ? c.jamaat : Colors.transparent,
                border: Border.all(color: selected ? c.jamaat : c.ink2, width: !checkbox && selected ? 6 : 2),
              ),
              child: checkbox && selected ? Icon(Icons.check, size: 14, color: c.onJamaat) : null,
            ),
            if (arabic != null)
              SizedBox(width: 52, child: Text(arabic!, locale: context.nameLocale, style: context.names(AppText.urduList).copyWith(fontSize: 18, color: c.ink))),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: context.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w500)),
                if (sub != null && sub!.isNotEmpty) Text(sub!, style: context.type.secondary.copyWith(color: c.ink2)),
              ]),
            ),
            if (trailing != null) Text(trailing!, style: context.type.secondary.copyWith(color: c.ink2)),
          ]),
        ),
      ),
    );
  }
}

class _GroupView extends ConsumerWidget {
  const _GroupView({required this.group, required this.settings, required this.onMadeUp});

  final EntryGroup group;
  final AppSettings settings;
  final void Function(PrayerEntry) onMadeUp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final l = L.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final today = ref.watch(todayDateProvider);
    final hijri = ref.watch(hijriProvider);
    String hijriOf(CivilDate d) {
      final h = hijri.of(d);
      return '${h.day} ${locale == 'ur' ? h.monthUr : h.monthEn}';
    }

    String ago(CivilDate d) {
      final n = d.daysUntil(today);
      return n <= 0 ? l.dayToday : l.daysAgo(n);
    }

    final byPrayer = group.prayer != null;
    final headerStyle = context.type.secondary.copyWith(color: c.ink2, fontWeight: FontWeight.w600);
    final urdu = _urduNames(settings);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
          child: Semantics(
            header: true,
            child: Row(spacing: 8, crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
              if (byPrayer && urdu)
                Text(PrayerNames.ar(group.prayer!.key), locale: context.nameLocale, style: context.names(AppText.urduList).copyWith(fontSize: 18, color: c.ink))
              else
                Text(byPrayer ? PrayerNames.en(group.prayer!.key) : fmtDayShort(group.date!, locale), style: headerStyle.copyWith(color: c.ink)),
              Expanded(
                child: Text(byPrayer ? (urdu ? PrayerNames.en(group.prayer!.key) : '') : hijriOf(group.date!), style: headerStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              Text(byPrayer ? '${group.entries.length}' : ago(group.date!), style: headerStyle),
            ]),
          ),
        ),
        for (final e in group.entries)
          _EntryRow(
            entry: e,
            settings: settings,
            label: byPrayer ? fmtDayShort(e.date, locale) : (urdu ? PrayerNames.en(e.prayer.key, friday: e.date.isFriday) : prayerDisplayName(e.prayer, e.date, settings)),
            sub: byPrayer ? '${hijriOf(e.date)}, ${ago(e.date)}' : hijriOf(e.date),
            showArabic: !byPrayer && urdu,
            onMadeUp: () => onMadeUp(e),
          ),
      ]),
    );
  }
}

class _EntryRow extends ConsumerWidget {
  const _EntryRow({required this.entry, required this.settings, required this.label, required this.sub, required this.showArabic, required this.onMadeUp});

  final PrayerEntry entry;
  final AppSettings settings;
  final String label;
  final String sub;
  final bool showArabic;
  final VoidCallback onMadeUp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final c = context.c;
    final locale = Localizations.localeOf(context).languageCode;
    final missed = entry.status == Status.missed;
    final ended = missed ? fmtTime(ref.watch(dayTimesProvider(entry.date)).window(entry.prayer).end) : null;
    final line = l.prayerOnDay(
        _urduNames(settings) ? PrayerNames.en(entry.prayer.key, friday: entry.date.isFriday) : prayerDisplayName(entry.prayer, entry.date, settings),
        fmtDayShort(entry.date, locale));

    // The row and the Made up button are siblings: a Pressable with a label hides what is inside it from screen readers.
    return Container(
      decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(spacing: 12, children: [
        Expanded(
          child: Pressable(
            onTap: () => showMarkSheet(context, ref, entry.date, entry.prayer),
            semanticLabel: '$line, ${_statusLabel(l, entry.status)}',
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(spacing: 12, children: [
                StatusGlyph(entry.status, size: 22),
                if (showArabic)
                  SizedBox(
                    width: 52,
                    child: Text(PrayerNames.ar(entry.prayer.key, friday: entry.date.isFriday),
                        locale: context.nameLocale, style: context.names(AppText.urduList).copyWith(fontSize: 18, color: c.ink)),
                  ),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(label, style: context.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w500)),
                    Text(ended == null ? sub : '$sub, ${l.endedAt(ltr(ended))}', style: context.type.secondary.copyWith(color: c.ink2)),
                  ]),
                ),
              ]),
            ),
          ),
        ),
        if (missed)
          Pressable(
            onTap: onMadeUp,
            semanticLabel: '${l.madeUpAction}: $line',
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: c.ink, width: 1.5)),
              child: Text(l.madeUpAction, style: context.type.button.copyWith(color: c.ink)),
            ),
          ),
      ]),
    );
  }
}
