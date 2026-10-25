import 'package:flutter/material.dart';

import '../../core/engine/day_times.dart';
import '../../core/engine/periods.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/format.dart';
import '../../ui/icons.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/period_colours.dart';

/// The prayer's time as a strip in the four period colours (dark green, light green, yellow, red) with the
/// masjid at jamaat and a marker at now, over a row of the times it turns on, the one the countdown aims at
/// highlighted (DESIGN.md §19).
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

  /// The stretch the strip covers (the sun arc's too): the prayer sits inside it, with a muted part
  /// before its start ("not yet") and after its end ("over"). Null: just the prayer.
  final ({DateTime from, DateTime to})? span;
  final DateTime now;
  final String prayerName;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = L.of(context);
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

    final cells = <(Target, String, String)>[
      (Target.start, l.timeStart, fmtTime(periods.start)),
      if (jamaat != null) (Target.jamaat, l.timeJamaat, fmtTime(jamaat)),
      // Ending soon is a setting, not a time: it is never a cell, and no cell is highlighted while counting to it.
      if (periods.hasPref && periods.prefEnd.isAfter(periods.start) && periods.prefEnd.isBefore(periods.end))
        (Target.pref, l.timePref, fmtTime(periods.prefEnd)),
      (Target.end, l.timeEnd, fmtTime(periods.end)),
    ];

    return Semantics(
      label: window.preferredUntil != null
          ? l.phaseAria(prayerName, fmtTime(window.preferredUntil!), fmtTime(window.end))
          : l.phaseAriaNoPref(prayerName, fmtTime(window.end)),
      container: true,
      excludeSemantics: true,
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
          // The times the colours turn on; the one the countdown aims at is highlighted.
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (t, name, time) in cells)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: t == target ? c.onBrand.withValues(alpha: 0.14) : null,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(name, style: label.copyWith(fontSize: (label.fontSize ?? 12) - 1)),
                    Text.rich(
                      _time(time, t == target ? label.copyWith(color: c.onBrand, fontWeight: FontWeight.w700) : label),
                    ),
                  ]),
                ),
            ],
          ),
        ],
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
