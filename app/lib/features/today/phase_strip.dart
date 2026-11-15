import 'package:flutter/material.dart';

import '../../core/engine/day_times.dart';
import '../../core/engine/periods.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/format.dart';
import '../../ui/icons.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/period_colours.dart';

/// The prayer's time as a strip in the four period colours (dark green, light green, yellow, red) with the
/// masjid at jamaat and a marker at now, over the times it turns on, each under its own point, the one the
/// countdown aims at highlighted (DESIGN.md §19). Doesn't mirror in RTL, like the sky under it. Before the prayer starts the strip runs from now
/// ([span]), so the grey up to the start shrinks as time passes.
class PhaseStrip extends StatelessWidget {
  const PhaseStrip({
    super.key,
    required this.window,
    required this.periods,
    required this.now,
    required this.prayerName,
    this.target,
    this.span,
  });

  final PrayerWindow window;
  final PrayerPeriods periods;

  /// What the countdown aims at, highlighted among the times. Null: none.
  final Target? target;

  /// The stretch the strip covers (the sky's too): the prayer sits inside it, with a muted part before its
  /// start ("not yet"). Null: just the prayer.
  final ({DateTime from, DateTime to})? span;
  final DateTime now;
  final String prayerName;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = L.of(context);
    // Time runs left to right in every language, as in the sky below it, so the two line up; the words
    // keep the interface's own direction.
    final textDir = Directionality.of(context);
    final from = span?.from ?? window.start;
    final to = span?.to ?? window.end;
    final total = to.difference(from).inSeconds;
    final f = (now.difference(from).inSeconds / total).clamp(0.0, 1.0);
    final before = window.start.difference(from).inSeconds;
    final after = to.difference(window.end).inSeconds;
    final outside = c.onBrand2.withValues(alpha: 0.22);
    final label = context.type.label.copyWith(color: c.onBrand2);
    final jamaat = periods.jamaat;
    double at(DateTime t) => (t.difference(from).inSeconds / total).clamp(0.0, 1.0);

    // The part before now in full, the part still to come at 45%.
    List<Widget> stretch(({DateTime from, DateTime to, Period period}) s) {
      final col = periodColor(s.period, c.brand);
      Widget bar(DateTime a, DateTime b, Color colour) => Expanded(
            flex: b.difference(a).inSeconds.clamp(1, 1 << 30),
            child: DecoratedBox(decoration: BoxDecoration(color: colour, borderRadius: BorderRadius.circular(3))),
          );
      if (!now.isBefore(s.to)) return [bar(s.from, s.to, col)];
      if (!now.isAfter(s.from)) return [bar(s.from, s.to, col.withValues(alpha: 0.45))];
      return [bar(s.from, now, col), bar(now, s.to, col.withValues(alpha: 0.45))];
    }

    final cells = <(Target, String, String, DateTime)>[
      (Target.start, l.timeStart, fmtTime(periods.start), periods.start),
      if (jamaat != null) (Target.jamaat, l.timeJamaat, fmtTime(jamaat), jamaat),
      // Ending soon is a setting, not a time: it is never a cell, and no cell is highlighted while counting to it.
      if (periods.hasPref && periods.prefEnd.isAfter(periods.start) && periods.prefEnd.isBefore(periods.end))
        (Target.pref, l.timePref, fmtTime(periods.prefEnd), periods.prefEnd),
      (Target.end, l.timeEnd, fmtTime(periods.end), periods.end),
    ];

    return Semantics(
      label: window.preferredUntil != null
          ? l.phaseAria(prayerName, fmtTime(window.preferredUntil!), fmtTime(window.end))
          : l.phaseAriaNoPref(prayerName, fmtTime(window.end)),
      container: true,
      excludeSemantics: true,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          SizedBox(
            height: 18,
            child: LayoutBuilder(builder: (context, box) {
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    top: 6,
                    bottom: 6,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 2,
                      children: [
                        // Not started yet: a muted stretch up to the prayer's start.
                        if (before > 0)
                          Expanded(
                            flex: before,
                            child: DecoratedBox(
                              decoration: BoxDecoration(color: outside, borderRadius: BorderRadius.circular(3)),
                            ),
                          ),
                        for (final s in periods.segments) ...stretch(s),
                        // Over: muted again after the prayer's end.
                        if (after > 0)
                          Expanded(
                            flex: after,
                            child: DecoratedBox(
                              decoration: BoxDecoration(color: outside, borderRadius: BorderRadius.circular(3)),
                            ),
                          ),
                      ],
                    ),
                  ),
                  // Jamaat: the masjid in a disc on the strip.
                  if (jamaat != null)
                    PositionedDirectional(
                      start: at(jamaat) * box.maxWidth - 8,
                      top: 1,
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(color: c.onBrand, shape: BoxShape.circle),
                        alignment: Alignment.center,
                        child: MasjidMark(color: c.brand, size: 11),
                      ),
                    ),
                  PositionedDirectional(
                    start: f * box.maxWidth - 4,
                    top: 0,
                    child: Container(
                      width: 8,
                      height: 18,
                      decoration: BoxDecoration(color: c.brand, borderRadius: BorderRadius.circular(4)),
                      alignment: Alignment.center,
                      child: Container(
                        width: 4,
                        height: 14,
                        decoration: BoxDecoration(color: c.onBrand, borderRadius: BorderRadius.circular(2)),
                      ),
                    ),
                  ),
                ],
              );
            }),
          ),
          // The times the colours turn on, each under its own point; the one the countdown aims at is
          // highlighted. Before the start, Start and End always show and Jamaat and Pref. join once there
          // is room; after it, the countdown's own time is placed first. A label that would touch one
          // already placed is left out, never moved, so every time stays under its point.
          LayoutBuilder(builder: (context, box) {
            final width = box.maxWidth;
            final dir = textDir;
            final scaler = MediaQuery.textScalerOf(context);
            final nameStyle = label.copyWith(fontSize: (label.fontSize ?? 12) - 1);
            final bold = label.copyWith(color: c.onBrand, fontWeight: FontWeight.w700);
            Size measure(String text, TextStyle style) =>
                (TextPainter(text: TextSpan(text: text, style: style), textDirection: dir, textScaler: scaler)..layout()).size;
            double textWidth(String text, TextStyle style) => measure(text, style).width;
            final order = now.isBefore(periods.start)
                ? [Target.start, Target.end, Target.jamaat, Target.pref]
                : [?target, Target.start, Target.end, Target.jamaat, Target.pref];
            final placed = <({Target t, String name, String time, double left, double w})>[];
            for (final t in order.toSet()) {
              final cell = cells.where((x) => x.$1 == t).firstOrNull;
              if (cell == null) continue;
              final (_, name, time, at0) = cell;
              final w = 12 + [textWidth(name, nameStyle), textWidth(time, bold)].reduce((a, b) => a > b ? a : b);
              final left = (at(at0) * width - w / 2).clamp(0.0, (width - w).clamp(0.0, double.infinity));
              if (placed.any((q) => left < q.left + q.w + 2 && q.left < left + w + 2)) continue;
              placed.add((t: t, name: name, time: time, left: left, w: w));
            }
            // Two lines and the highlight's padding; the same height whichever labels fit.
            final rowHeight = measure('0', nameStyle).height + measure('0', bold).height + 4;
            return SizedBox(
              height: rowHeight,
              child: Stack(clipBehavior: Clip.none, children: [
                for (final q in placed)
                  PositionedDirectional(
                    start: q.left,
                    top: 0,
                    width: q.w,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      decoration: BoxDecoration(
                        color: q.t == target ? c.onBrand.withValues(alpha: 0.14) : null,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(q.name, style: nameStyle, maxLines: 1, softWrap: false, textDirection: textDir),
                        Text.rich(_time(q.time, q.t == target ? bold : label), maxLines: 1),
                      ]),
                    ),
                  ),
              ]),
            );
          }),
        ],
      ),
      ),
    );
  }

  /// Times never split across lines and keep their reading order in RTL.
  /// A WidgetSpan doesn't inherit the enclosing Text.rich style, so [style]
  /// is passed in.
  static WidgetSpan _time(String t, TextStyle style) => WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: Text(
          t,
          textDirection: TextDirection.ltr,
          softWrap: false,
          style: style.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      );
}
