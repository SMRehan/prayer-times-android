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
import '../../ui/widgets/measure_size.dart';
import '../../ui/haptic.dart';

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

  /// The overview's height open and folded (measured from an unseen copy), for the pinned header that
  /// shrinks with the list's scroll.
  double? _openH, _foldedH;
  double get _range => _openH != null && _foldedH != null ? (_openH! - _foldedH!).clamp(0.0, double.infinity) : 0;

  /// Folded all the way by the list's scroll, and when the last settle tick was (one tick per fold).
  bool _wasFolded = false;

  /// The folding header is in use (portrait, normal text); the measured heights mean nothing otherwise.
  bool _pinned = false;
  DateTime _lastTick = DateTime.fromMillisecondsSinceEpoch(0);

  void _tick() {
    final t = DateTime.now();
    if (t.difference(_lastTick) < const Duration(milliseconds: 400)) return;
    _lastTick = t;
    Haptic.settle();
  }

  bool _onScroll(ScrollNotification n) {
    // A scroll let go halfway settles open or folded.
    if (_pinned && n is ScrollEndNotification && n.metrics.axis == Axis.vertical && _range > 0) {
      final px = n.metrics.pixels;
      if (px > 0.5 && px < _range - 0.5) {
        final to = px < _range / 2 ? 0.0 : _range;
        _tick();
        Future.microtask(() {
          if (_scroll.hasClients) _scroll.animateTo(to, duration: const Duration(milliseconds: 220), curve: Curves.easeOutCubic);
        });
      }
    }
    return false;
  }

  /// The fold arrow: scrolls the overview folded or open.
  void _fold(bool fold) {
    if (!_scroll.hasClients) return;
    _tick();
    _scroll.animateTo(fold ? _range : 0, duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic);
  }

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final s = _scroll.hasClients && _scroll.offset > 0;
      if (s != _scrolled) setState(() => _scrolled = s);
      // Folded or opened all the way by the scroll alone (a swipe or fling past the fold either way): one
      // settle tick as it lands. Opening ticks only after it was folded, so small scrolls stay quiet.
      // Not folding (landscape, large text): forget the fold, so the next one in portrait ticks.
      if (!_pinned) _wasFolded = false;
      if (_pinned && _range > 0 && _scroll.hasClients) {
        final folded = _scroll.offset >= _range - 0.5;
        final open = _scroll.offset <= 0.5;
        if (folded && !_wasFolded) {
          _wasFolded = true;
          _tick();
        } else if (open && _wasFolded) {
          _wasFolded = false;
          _tick();
        }
      }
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
    // A gentle buzz as the countdown moves on to its next moment (the start, jamaat, the preferred end...).
    ref.listen(todayModelProvider, (prev, next) {
      final a = prev?.hero, b = next.hero;
      if (a != null && b != null && a.window.start == b.window.start && a.next?.kind != b.next?.kind) Haptic.settle();
    });
    final settings = ref.watch(currentSettingsProvider);
    final urduUi = Localizations.localeOf(context).languageCode == 'ur';
    final urduNames = urduUi || settings.names == PrayerNameScript.arabic;
    final large = MediaQuery.textScalerOf(context).scale(16) / 16 > 1.3;
    final top = MediaQuery.paddingOf(context).top;

    final nextReminder = ref.watch(nextReminderProvider);
    final header = TodayHeader(model: model, large: large, topInset: large ? 0 : top);
    final size = MediaQuery.sizeOf(context);
    final landscape = size.width > size.height;
    // Portrait at normal text sizes: the overview is pinned in the list and folds with its scroll.
    final pinned = !large && !landscape && _openH != null && _foldedH != null;
    _pinned = pinned;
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
        if (pinned)
          SliverPersistentHeader(
            pinned: true,
            delegate: _FoldingHeader(
              min: _foldedH!,
              max: _openH! < _foldedH! ? _foldedH! : _openH!,
              child: (t) => TodayHeader(model: model, large: false, topInset: top, collapse: t, inSliver: true, onFold: _fold),
            ),
          ),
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
        // Unseen copies of the overview, open and folded, to size the pinned header.
        if (!large && !landscape)
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: Offstage(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                MeasureSize(
                  onChange: (s) {
                    if (mounted && s.height != _openH) setState(() => _openH = s.height);
                  },
                  child: TodayHeader(model: model, large: false, topInset: top, inSliver: true),
                ),
                MeasureSize(
                  onChange: (s) {
                    if (mounted && s.height != _foldedH) setState(() => _foldedH = s.height);
                  },
                  child: TodayHeader(model: model, large: false, topInset: top, collapse: 1, inSliver: true),
                ),
              ]),
            ),
          ),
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
            : pinned
                ? scrollArea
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

/// The overview pinned at the top of the list: open at the top of the list, folding with the scroll down
/// to the name, jamaat and Mark (min), in step with the finger.
class _FoldingHeader extends SliverPersistentHeaderDelegate {
  _FoldingHeader({required this.min, required this.max, required this.child});

  final double min;
  final double max;
  final Widget Function(double collapse) child;

  @override
  double get minExtent => min;

  @override
  double get maxExtent => max;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final t = max > min ? (shrinkOffset / (max - min)).clamp(0.0, 1.0) : 0.0;
    return ClipRect(
      child: OverflowBox(alignment: Alignment.topCenter, minHeight: 0, maxHeight: double.infinity, child: child(t)),
    );
  }

  @override
  bool shouldRebuild(_FoldingHeader old) => true;
}
