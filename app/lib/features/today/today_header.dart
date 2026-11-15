import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/engine/day_times.dart';
import '../../core/engine/prayer.dart';
import '../../core/sync/mark_event.dart';
import '../tracker/day_info.dart';
import '../tracker/mark_sheet.dart';
import '../tracker/islamic_dates_screen.dart' show islamicEventTitle;
import '../../data/settings_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/format.dart';
import '../../ui/icons.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/pressable.dart';
import '../../ui/widgets/status_glyph.dart';
import '../../ui/widgets/streak_chip.dart';
import 'date_picker_sheet.dart';
import 'phase_strip.dart';
import 'sky_strip.dart';
import '../../core/engine/moon.dart';
import '../../core/engine/solar.dart';
import 'today_model.dart';
import '../../ui/theme/period_colours.dart';
import '../../core/engine/periods.dart';
import '../../ui/haptic.dart';
import '../../core/alerts/alert_settings.dart' show SilentMode;
import '../alerts/alert_settings_screens.dart' show nativeStatusProvider;

/// The one coloured surface on Today: place, date, the current prayer and
/// its jamaat, the phase strip, the sun arc, alert status and Mark.
class TodayHeader extends ConsumerStatefulWidget {
  const TodayHeader({
    super.key,
    required this.model,
    required this.large,
    required this.topInset,
    this.scrollCompact = false,
    this.onScrollCompact,
    this.collapse = 0,
    this.inSliver = false,
    this.onFold,
  });

  /// How far the overview is folded by the list's scroll, 0 open to 1 folded: the strip, the arc and the
  /// status line shrink and fade with it, so the header moves with the finger.
  final double collapse;

  /// Pinned in the list (the list's scroll folds it): no swipe of its own and no size animation.
  final bool inSliver;

  /// The fold arrow in the list: open (false) or fold (true) by scrolling.
  final ValueChanged<bool>? onFold;

  final TodayModel model;

  /// Folded for now because the list below was scrolled (not the saved setting); [onScrollCompact]
  /// clears it when the header is opened by hand.
  final bool scrollCompact;
  final ValueChanged<bool>? onScrollCompact;

  /// Above 130% text (DESIGN.md §7).
  final bool large;
  final double topInset;

  @override
  ConsumerState<TodayHeader> createState() => _TodayHeaderState();
}

class _TodayHeaderState extends ConsumerState<TodayHeader> {
  String? _reward;
  Timer? _rewardTimer;

  /// Back from Settings (where Do Not Disturb access is granted): read the phone's permissions again.
  late final AppLifecycleListener _life = AppLifecycleListener(onResume: () => ref.invalidate(nativeStatusProvider));

  @override
  void initState() {
    super.initState();
    _life;
  }

  @override
  void dispose() {
    _life.dispose();
    _rewardTimer?.cancel();
    super.dispose();
  }

  Future<void> _mark(HeroModel hero, String name) async {
    final l = L.of(context);
    final s = hero.window.start;
    final date = CivilDate(s.year, s.month, s.day);
    MarkStatus? picked;
    if (hero.status != Status.unmarked) {
      Haptic.remove();
      await applyMark(ref, date, hero.prayer, MarkStatus.none);
      picked = MarkStatus.none;
    } else {
      picked = await showMarkSheet(context, ref, date, hero.prayer);
      if (picked != null) markHaptic();
    }
    if (picked == null || !mounted) return;
    _rewardTimer?.cancel();
    setState(() => _reward = markedMessage(l, picked!, name));
    _rewardTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _reward = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = L.of(context);
    final m = widget.model;
    final settings = ref.watch(currentSettingsProvider);
    final locale = Localizations.localeOf(context).languageCode;
    final urduUi = locale == 'ur';
    final urduNames = urduUi || settings.names == PrayerNameScript.arabic;
    final hero = m.hero;

    final onBrand2 = context.type.secondary.copyWith(color: c.onBrand2);

    final city = Pressable(
      semanticLabel: l.chooseCity(urduUi ? m.place.nameUr : m.place.name),
      onTap: () => context.push('/more/locations'),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          StrokeIcon(AppIcons.pin, color: c.onBrand, size: 16),
          Flexible(
            child: Text(
              urduUi ? m.place.nameUr : m.place.name,
              style: context.type.city.copyWith(color: c.onBrand),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          StrokeIcon(AppIcons.chevronDown, color: c.onBrand, size: 14),
        ],
      ),
    );

    final viewed = ref.read(viewedDateProvider.notifier);
    final hijri = m.hijri.expected ? l.expected(urduUi ? m.hijri.ur : m.hijri.en) : (urduUi ? m.hijri.ur : m.hijri.en);
    final date = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Pressable(
          semanticLabel: l.prevDay,
          minSize: 40,
          onTap: () => viewed.step(-1),
          child: SizedBox(
            width: 40,
            height: 48,
            child: Center(child: StrokeIcon(AppIcons.chevronStart, color: c.onBrand2, size: 18, mirror: true)),
          ),
        ),
        Flexible(
          child: Pressable(
            semanticLabel: '${l.pickDate}. ${fmtDayShort(m.date, locale)}, $hijri',
            onTap: () => _pickDate(context),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(fmtDayShort(m.date, locale), style: onBrand2.copyWith(color: c.onBrand, fontWeight: FontWeight.w600)),
                Text(hijri, style: onBrand2, textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
        Pressable(
          semanticLabel: l.nextDay,
          minSize: 40,
          onTap: () => viewed.step(1),
          child: SizedBox(
            width: 40,
            height: 48,
            child: Center(child: StrokeIcon(AppIcons.chevronEnd, color: c.onBrand2, size: 18, mirror: true)),
          ),
        ),
      ],
    );

    // The full-day streak and what is special about the day, in one line under the date.
    final streak = ref.watch(streakProvider);
    final events = ref.watch(islamicEventsForProvider(m.date));
    final dayNotes = [for (final e in events) islamicEventTitle(l, e.kind)];
    final children = <Widget>[
      if (widget.large) ...[city, date] else Row(children: [Expanded(child: Align(alignment: AlignmentDirectional.centerStart, child: city)), date]),
      if (streak > 0 || dayNotes.isNotEmpty)
        Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, spacing: 10, runSpacing: 6, children: [
          if (streak > 0) StreakChip(streak),
          if (dayNotes.isNotEmpty) Text(dayNotes.join(' · '), style: onBrand2, textAlign: TextAlign.center),
        ]),
    ];

    if (hero == null) {
      children.add(_otherDay(context, m, locale, urduUi));
    } else {
      final name = PrayerNames.en(hero.prayer.key, friday: hero.friday);
      final nameUr = PrayerNames.ar(hero.prayer.key, friday: hero.friday);
      final compact = settings.todayCompact || widget.scrollCompact;
      children.addAll([
        _heroRow(context, hero, name, nameUr, urduNames, compact),
        // Folded: the name, jamaat and Mark stay; the strip, the arc and the status line go, shrinking and
        // fading with the list's scroll.
        if (!compact)
          // Clipped top and bottom as it folds; the sky may paint into the side padding.
          ClipRect(
            clipper: const _VerticalClip(),
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: (1 - widget.collapse).clamp(0.0, 1.0),
              child: Opacity(
                opacity: (1 - widget.collapse * 1.6).clamp(0.0, 1.0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
                  PhaseStrip(
                    span: hero.span,
                    window: hero.window,
                    periods: hero.periods,
                    now: m.now,
                    prayerName: urduUi ? nameUr : name,
                    target: switch (hero.next?.kind) {
                      NextPhaseKind.start => Target.start,
                      NextPhaseKind.jamaat || NextPhaseKind.jamaatNow => Target.jamaat,
                      NextPhaseKind.preferredEnd => Target.pref,
                      NextPhaseKind.endingSoon => Target.soon,
                      NextPhaseKind.end => Target.end,
                      null => null,
                    },
                  ),
                  // In landscape the arc goes, so Mark fits beside the list without scrolling.
                  if (!widget.large && MediaQuery.sizeOf(context).width <= MediaQuery.sizeOf(context).height)
                    Column(spacing: 2, children: [
                      SkyStrip(
                        from: hero.span?.from ?? hero.window.start,
                        to: hero.span?.to ?? hero.window.end,
                        now: m.now,
                        place: m.place,
                        marks: m.sky,
                        current: hero.window.start,
                        skyTo: m.skyTo ?? hero.window.end,
                        name: (s) => s.key == TimeKey.duha
                            ? l.duhaShort
                            : (urduUi
                                ? PrayerNames.ar(s.key, friday: s.start.weekday == DateTime.friday)
                                : PrayerNames.en(s.key, friday: s.start.weekday == DateTime.friday)),
                        onTap: () => context.push('/more/sky'),
                      ),
                      _skyLine(context, m),
                    ]),
                  _statusRow(context, hero, settings),
                ]),
              ),
            ),
          ),
        if (_reward != null)
          AnimatedOpacity(
            opacity: 1,
            duration: Motion.feedback,
            child: Text(_reward!, style: onBrand2.copyWith(color: c.onBrand)),
          ),
        // Once the current prayer is marked the button gives way to Remove mark, until the next prayer.
        if (hero.current && hero.status != Status.unmarked)
          Pressable(
            onTap: () => _mark(hero, urduNames ? '\u2068$nameUr\u2069' : name),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              width: double.infinity,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: c.onBrand2.withValues(alpha: 0.5)),
              ),
              child: Text(l.removeMark, style: context.type.button.copyWith(color: c.onBrand), textAlign: TextAlign.center),
            ),
          )
        else if (hero.current)
          Pressable(
            onTap: () => _mark(hero, urduNames ? '\u2068$nameUr\u2069' : name),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              width: double.infinity,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(color: c.btnBg, borderRadius: BorderRadius.circular(16)),
              child: Text(
                // The names setting decides, as in the notifications; isolated so it reads right in an English sentence.
                l.markPrayed(urduNames ? '\u2068$nameUr\u2069' : name),
                style: context.type.button.copyWith(color: c.btnInk),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        _foldHandle(context, compact || widget.collapse > 0.5),
      ]);
    }

    return Semantics(
      container: true,
      label: hero?.current == false ? l.nextPrayer : l.currentPrayer,
      explicitChildNodes: true,
      child: GestureDetector(
        onVerticalDragEnd: hero == null || widget.inSliver
            ? null
            : (d) {
                final v = d.primaryVelocity ?? 0;
                if (v < -200 || v > 200) Haptic.settle();
                if (v < -200) _setCompact(true);
                if (v > 200) _setCompact(false);
              },
        child: Container(
        padding: EdgeInsets.fromLTRB(20, widget.topInset + 8, 20, hero == null ? 20 : 8),
        decoration: BoxDecoration(
          color: c.brand,
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        ),
        // Folding and opening (by hand or by scrolling the list) animate together with the list.
        // In the list the scroll drives the fold; elsewhere (landscape, large text) it animates on its own.
        child: widget.inSliver
            ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: children)
            : AnimatedSize(
                duration: Motion.reduced(context) ? Duration.zero : const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: children),
              ),
      ),
      ),
    );
  }

  /// Folds the header to one line or opens it again (also a swipe up or down on the header).
  Widget _foldHandle(BuildContext context, bool compact) {
    final c = context.c;
    final l = L.of(context);
    return Pressable(
      semanticLabel: compact ? l.headerShowMore : l.headerShowLess,
      minSize: 44,
      onTap: () {
        // In the list the fold arrow scrolls, and the list ticks; elsewhere tick here.
        if (!widget.inSliver || widget.onFold == null) Haptic.settle();
        _setCompact(!compact);
      },
      child: SizedBox(
        height: 28,
        child: Center(child: StrokeIcon(compact ? AppIcons.chevronDown : AppIcons.chevronUp, color: c.onBrand2, size: 20)),
      ),
    );
  }

  void _setCompact(bool v) {
    // In the list, the arrow folds and opens by scrolling (the saved fold stays for those who set it).
    if (widget.inSliver && widget.onFold != null && !ref.read(currentSettingsProvider).todayCompact) {
      widget.onFold!(v);
      return;
    }
    if (!v && widget.scrollCompact) widget.onScrollCompact?.call(false);
    if (!v && !ref.read(currentSettingsProvider).todayCompact) return;
    ref.read(settingsRepositoryProvider).set('todayCompact', v);
  }

  /// What the header counts to, in words, and the pill's colour (the period now is in).
  (String, Color)? _countdown(BuildContext context, HeroModel hero) {
    final c = context.c;
    final l = L.of(context);
    final next = hero.next;
    if (next == null) return null;
    String left() => fmtDuration(l, Duration(minutes: (next.left.inSeconds / 60).ceil()));
    final text = switch (next.kind) {
      NextPhaseKind.start => l.phaseStartsIn(left()),
      NextPhaseKind.jamaat => l.jamaatIn(left()),
      NextPhaseKind.jamaatNow => l.jamaatNow,
      NextPhaseKind.preferredEnd => l.phasePreferredEndsIn(left()),
      NextPhaseKind.endingSoon => l.phaseSoonIn(left()),
      NextPhaseKind.end => l.phaseEndsIn(left()),
    };
    return (text, periodColor(hero.periods.at(widget.model.now), c.brand));
  }

  Widget _pill(BuildContext context, (String, Color) countdown) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: countdown.$2, borderRadius: BorderRadius.circular(999)),
      child: Text(
        countdown.$1,
        style: context.type.secondary.copyWith(color: onPeriodColor(c.brand), fontWeight: FontWeight.w600),
        maxLines: 1,
        softWrap: false,
      ),
    );
  }

  /// The sun's height under the sky, and the moon's light once the sun is 6° down.
  Widget _skyLine(BuildContext context, TodayModel m) {
    final c = context.c;
    final l = L.of(context);
    final alt = sunAltitude(m.now.toUtc(), m.place.latitude, m.place.longitude);
    final sun = alt >= 0 ? l.sunUp('${alt.round()}') : l.sunDown('${(-alt).round()}');
    final moon = alt <= -6 ? ' · ${l.moonLit('${(MoonPhase.at(m.now.toUtc()).illumination * 100).round()}')}' : '';
    return Text(
      '$sun$moon',
      style: context.type.label.copyWith(color: c.onBrand2, fontFeatures: const [FontFeature.tabularFigures()]),
      textAlign: TextAlign.center,
    );
  }

  Widget _heroRow(BuildContext context, HeroModel hero, String name, String nameUr, bool urdu, bool compact) {
    final c = context.c;
    final l = L.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    // A fixed box for the title so the header doesn't jump between scripts.
    final heroSize = scaler.scale(34);
    final title = urdu
        ? Text(nameUr, style: context.names(AppText.urduHero).copyWith(color: c.onBrand), textDirection: TextDirection.rtl, locale: context.nameLocale)
        : Text(name, style: context.type.display.copyWith(fontSize: 34, height: 1.25, color: c.onBrand));
    final sub = hero.current ? l.started(ltr(fmtTime(hero.window.start))) : l.starts(ltr(fmtTime(hero.window.start)));
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(minHeight: heroSize * (urdu ? 1.9 : 1.25)),
                child: Align(alignment: AlignmentDirectional.bottomStart, child: title),
              ),
              // Folded, the countdown moves up beside "Starts 15:27", rising into place as the status line
              // fades out (in step with the fold, or over 220ms when it folds by itself).
              Row(spacing: 8, children: [
                Text(sub, style: context.type.secondary.copyWith(color: c.onBrand2)),
                if (_countdown(context, hero) case final cd?)
                  Flexible(
                    child: widget.inSliver
                        ? _folding(context, compact ? 1 : widget.collapse, cd)
                        : TweenAnimationBuilder<double>(
                            tween: Tween(end: compact ? 1 : 0),
                            duration: Motion.reduced(context) ? Duration.zero : const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            builder: (context, t, _) => _folding(context, t, cd),
                          ),
                  ),
              ]),
            ],
          ),
        ),
        if (hero.jamaat != null)
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(l.jamaat, style: context.type.label.copyWith(color: c.onBrand2)),
              Text(
                fmtTime(hero.jamaat!),
                textDirection: TextDirection.ltr,
                softWrap: false,
                style: context.type.display.copyWith(color: c.onBrand),
              ),
            ],
          ),
      ],
    );
  }

  /// The countdown beside the start time: hidden while the header is open, rising in as it folds ([fold] 0
  /// open to 1 folded); only its opacity and position change, so the header's height never jumps.
  Widget _folding(BuildContext context, double fold, (String, Color) cd) {
    final t = ((fold - 0.45) / 0.55).clamp(0.0, 1.0);
    final reduced = Motion.reduced(context);
    return ExcludeSemantics(
      excluding: t < 0.5,
      child: Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, reduced ? 0 : (1 - t) * 8),
          child: FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: _pill(context, cd)),
        ),
      ),
    );
  }

  Widget _statusRow(BuildContext context, HeroModel hero, AppSettings settings) {
    final c = context.c;
    final l = L.of(context);
    final style = context.type.secondary.copyWith(color: c.onBrand);
    // The next moment, whichever it is: the start, jamaat, preferred end or end.
    final next = hero.next;
    String left() => fmtDuration(l, Duration(minutes: (next!.left.inSeconds / 60).ceil()));
    final countdown = next == null
        ? null
        : switch (next.kind) {
            NextPhaseKind.start => l.phaseStartsIn(left()),
            NextPhaseKind.jamaat => l.jamaatIn(left()),
            NextPhaseKind.jamaatNow => l.jamaatNow,
            NextPhaseKind.preferredEnd => l.phasePreferredEndsIn(left()),
            NextPhaseKind.endingSoon => l.phaseSoonIn(left()),
            NextPhaseKind.end => l.phaseEndsIn(left()),
          };
    // The pill is in the colour of the period it is in, with the text made for it.
    final pill = periodColor(hero.periods.at(widget.model.now), c.brand);
    final silent = hero.silent;
    final adhanOn = settings.adhanOn;
    final silentOn = settings.autoSilentOn && silent != null;
    // Auto-silent is on but can't silence the phone: Do Not Disturb access is off (Vibrate works without it).
    final status = ref.watch(nativeStatusProvider).value;
    final noAccess = silentOn && status != null && status.available && !status.dnd && settings.silent.mode != SilentMode.vibrate;
    // One row: the pill at the start, Adhan and Silent at the end in their short form (the pill shrinks
    // to fit before anything wraps).
    return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        spacing: 10,
        children: [
          if (countdown != null)
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: pill, borderRadius: BorderRadius.circular(999)),
                  child: Text(countdown, style: style.copyWith(color: onPeriodColor(c.brand), fontWeight: FontWeight.w600)),
                ),
              ),
            )
          else
            const Spacer(),
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 10,
            children: [
              Pressable(
                minSize: 48,
                semanticLabel: adhanOn ? l.adhanOnAria : l.adhanOffAria,
                onTap: () => context.push('/more/notifications'),
                child: Row(mainAxisSize: MainAxisSize.min, spacing: 4, children: [
                  Stack(children: [
                    StrokeIcon(AppIcons.bell, color: adhanOn ? c.onBrand : c.onBrand2, size: 16),
                    if (!adhanOn) StrokeIcon(AppIcons.slash, color: c.onBrand2, size: 16),
                  ]),
                  Text(
                    adhanOn ? l.adhanOnShort : l.adhanOffShort,
                    style: style.copyWith(color: adhanOn ? c.onBrand : c.onBrand2),
                  ),
                ]),
              ),
              Pressable(
                minSize: 48,
                semanticLabel: noAccess
                    ? l.silentNeedsAccessAria
                    : silentOn
                        ? l.silentOnAria(fmtTimeShort(silent.from), fmtTimeShort(silent.to))
                        : l.silentOffAria,
                onTap: () => context.push('/more/auto-silent'),
                child: Row(mainAxisSize: MainAxisSize.min, spacing: 4, children: [
                  Stack(children: [
                    StrokeIcon(AppIcons.phone, color: silentOn ? c.onBrand : c.onBrand2, size: 16),
                    StrokeIcon(silentOn && !noAccess ? AppIcons.phoneSilent : AppIcons.slash, color: silentOn ? c.onBrand : c.onBrand2, size: 16),
                  ]),
                  Text(
                    noAccess
                        ? l.silentNeedsAccessShort
                        : silentOn
                            ? l.silentWindowShort(ltr(fmtTimeShort(silent.from)), ltr(fmtTimeShort(silent.to)))
                            : l.adhanOffShort,
                    style: style.copyWith(
                      color: noAccess ? periodColor(Period.yellow, c.brand) : (silentOn ? c.onBrand : c.onBrand2),
                      fontWeight: noAccess ? FontWeight.w600 : null,
                    ),
                  ),
                ]),
              ),
            ],
          ),
        ],
    );
  }

  Widget _otherDay(BuildContext context, TodayModel m, String locale, bool urduUi) {
    final c = context.c;
    final l = L.of(context);
    final n = m.daysFromToday;
    final when = n > 0 ? l.inDays(n) : l.daysAgo(-n);
    final hijri = urduUi ? m.hijri.ur : m.hijri.en;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 8,
      spacing: 12,
      alignment: WrapAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Text(fmtDayLong(m.date, locale), style: context.type.title.copyWith(color: c.onBrand)),
            Text('$hijri, $when', style: context.type.secondary.copyWith(color: c.onBrand2)),
          ],
        ),
        Pressable(
          onTap: () => ref.read(viewedDateProvider.notifier).show(null),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.btnBg, borderRadius: BorderRadius.circular(16)),
            child: Text(l.backToday, style: context.type.button.copyWith(color: c.btnInk)),
          ),
        ),
      ],
    );
  }

  Future<void> _pickDate(BuildContext context) async {
    final m = widget.model;
    final today = ref.read(todayDateProvider);
    final d = await showPrayerDatePicker(context, m.date);
    if (d == null) return;
    ref.read(viewedDateProvider.notifier).show(d == today ? null : d);
  }
}

/// Clips top and bottom only, so the sky can paint into the header's side padding while the overview folds.
class _VerticalClip extends CustomClipper<Rect> {
  const _VerticalClip();

  @override
  Rect getClip(Size size) => Rect.fromLTRB(-40, 0, size.width + 40, size.height);

  @override
  bool shouldReclip(_VerticalClip old) => false;
}
