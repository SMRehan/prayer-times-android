import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../l10n/app_localizations.dart';
import '../reminders/reminders_screen.dart';
import '../../core/engine/prayer.dart';
import '../tracker/mark_sheet.dart';
import 'today_model.dart';
import '../../data/settings_repository.dart';
import '../../ui/format.dart';
import '../../ui/theme/app_theme.dart';
import 'today_header.dart';
import 'today_list.dart';

/// Today: the header stays put and the list scrolls under a pinned column
/// header. Above 130% text the whole screen scrolls as one (DESIGN.md §7).
class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  final _scroll = ScrollController();
  bool _scrolled = false;

  /// The overview folds while the list is scrolled up and opens again at the top (or on a pull down).
  bool _scrollCompact = false;

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    var fold = _scrollCompact;
    if (n is ScrollUpdateNotification && n.dragDetails != null) {
      final d = n.scrollDelta ?? 0;
      if (d > 2) fold = true;
      if (d < -2 && n.metrics.pixels <= 8) fold = false;
    } else if (n is OverscrollNotification && n.dragDetails != null) {
      // A list too short to scroll still folds and opens with the gesture.
      if (n.overscroll > 0) fold = true;
      if (n.overscroll < 0) fold = false;
    } else if (n is ScrollEndNotification && n.metrics.pixels <= 0) {
      fold = false;
    }
    if (fold != _scrollCompact) setState(() => _scrollCompact = fold);
    return false;
  }

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final s = _scroll.hasClients && _scroll.offset > 0;
      if (s != _scrolled) setState(() => _scrolled = s);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final model = ref.watch(todayModelProvider);
    final settings = ref.watch(currentSettingsProvider);
    final urduUi = Localizations.localeOf(context).languageCode == 'ur';
    final urduNames = urduUi || settings.names == PrayerNameScript.arabic;
    final large = MediaQuery.textScalerOf(context).scale(16) / 16 > 1.3;
    final top = MediaQuery.paddingOf(context).top;

    final nextReminder = ref.watch(nextReminderProvider);
    final header = TodayHeader(
      model: model,
      large: large,
      topInset: large ? 0 : top,
      scrollCompact: _scrollCompact && !large,
      onScrollCompact: (v) => setState(() => _scrollCompact = v),
    );
    final rows = <Widget>[
      for (final r in model.rows) ...[
        if (r.tomorrow) const TomorrowDivider(),
        TodayRowTile(
          row: r,
          urduNames: urduNames,
          showEnglishSub: !urduUi,
          onTap: _canMark(r, model) ? () => _openSheet(r, model) : null,
          showJamaat: settings.jamaatColumn,
          showEnds: settings.endingTimes,
        ),
      ],
      // After the last row (tomorrow's Fajr): go on to the next day.
      NextDayLink(
        label: L.of(context).goToNextDay(fmtDayShort(model.date.addDays(1), Localizations.localeOf(context).languageCode)),
        onTap: () => ref.read(viewedDateProvider.notifier).step(1),
      ),
      if (model.isToday)
        ReminderFooter(
          onTap: () => context.go('/reminders'),
          next: nextReminder == null
              ? null
              : L.of(context).nextReminderFooter(
                  nextReminder.$1.title,
                  whenLabel(nextReminder.$2, model.date, Localizations.localeOf(context).languageCode),
                ),
        ),
      const SizedBox(height: 32),
    ];

    final list = CustomScrollView(
      controller: _scroll,
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        // In landscape the header sits beside the list instead.
        if (large && MediaQuery.sizeOf(context).width <= MediaQuery.sizeOf(context).height) SliverToBoxAdapter(child: header),
        PinnedHeaderSliver(child: TodayColumnHeader(showFade: _scrolled && (!large || _headerGone()))),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList.separated(
            itemCount: rows.length,
            itemBuilder: (_, i) => rows[i],
            separatorBuilder: (_, _) => const SizedBox(height: 2),
          ),
        ),
      ],
    );

    final scrollArea = Stack(
      children: [
        Semantics(label: 'Today', container: true, child: NotificationListener<ScrollNotification>(onNotification: _onScroll, child: list)),
        // 24px fade above the nav: there is more below.
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 24,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [c.bg.withValues(alpha: 0), c.bg],
                ),
              ),
            ),
          ),
        ),
      ],
    );

    // Landscape: the header is taller than the screen, so it sits beside the list (scrolling on its own
    // if it must) instead of above it, where it left no room for the prayers.
    final size = MediaQuery.sizeOf(context);
    final landscape = size.width > size.height;
    final body = landscape
        ? SafeArea(
            top: false,
            bottom: false,
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                width: (size.width * 0.46).clamp(300.0, 460.0),
                child: SingleChildScrollView(
                  child: TodayHeader(model: model, large: false, topInset: top),
                ),
              ),
              Expanded(child: Padding(padding: EdgeInsets.only(top: top), child: scrollArea)),
            ]),
          )
        : large
            ? Column(children: [
                Container(height: top, color: c.brand),
                Expanded(child: scrollArea),
              ])
            : Column(children: [header, Expanded(child: scrollArea)]);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayFor(c.brand),
      child: ColoredBox(color: c.bg, child: body),
    );
  }

  /// A prayer row can be marked once the prayer has started.
  bool _canMark(TodayRow r, TodayModel m) {
    final p = Prayer.fromKey(r.key);
    return p != null && !m.now.isBefore(r.start);
  }

  Future<void> _openSheet(TodayRow r, TodayModel m) async {
    final date = r.tomorrow ? m.date.addDays(1) : m.date;
    await showMarkSheet(context, ref, date, Prayer.fromKey(r.key)!);
  }

  bool _headerGone() => _scroll.hasClients && _scroll.offset > 200;
}
