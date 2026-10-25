import 'package:flutter/material.dart';

import '../../core/engine/day_times.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/format.dart';
import '../../ui/theme/app_theme.dart';

/// The prayer's time as a strip: preferred, disliked (amber), ending soon
/// (red), with a marker at now (DESIGN.md §19).
class PhaseStrip extends StatelessWidget {
  const PhaseStrip({super.key, required this.window, required this.now, required this.prayerName, this.span});

  final PrayerWindow window;

  /// The stretch the strip covers (the sun arc's too): the prayer sits inside it, with a muted part
  /// before its start ("not yet") and after its end ("over"). Null: just the prayer.
  final ({DateTime from, DateTime to})? span;
  final DateTime now;
  final String prayerName;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = L.of(context);
    final segs = window.segments;
    final from = span?.from ?? window.start;
    final to = span?.to ?? window.end;
    final total = to.difference(from).inSeconds;
    final f = (now.difference(from).inSeconds / total).clamp(0.0, 1.0);
    final before = window.start.difference(from).inSeconds;
    final after = to.difference(window.end).inSeconds;
    final outside = c.onBrand2.withValues(alpha: 0.22);
    final pref = window.preferredUntil;
    final label = context.type.label.copyWith(color: c.onBrand2);

    // The strip always ends in red: the last stretch before the prayer's time is over. With "late after
    // the preferred end", the warning before it counts as late is yellow and the late stretch red.
    final hasLate = window.lateAt.isBefore(window.end);
    Color colour(PhaseKind k) => switch (k) {
          PhaseKind.preferred => c.onBrand2,
          PhaseKind.disliked => c.signal,
          PhaseKind.endingSoon => hasLate ? c.signal : c.phaseEnd,
          PhaseKind.late => c.phaseEnd,
        };


    return Semantics(
      label: pref != null
          ? l.phaseAria(prayerName, fmtTime(pref), fmtTime(window.end))
          : l.phaseAriaNoPref(prayerName, fmtTime(window.end)),
      container: true,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          SizedBox(
            height: 14,
            child: LayoutBuilder(builder: (context, box) {
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    top: 4,
                    bottom: 4,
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
                        for (final s in segs)
                          Expanded(
                            flex: s.length.inSeconds.clamp(1, 1 << 30),
                            child: DecoratedBox(
                              decoration: BoxDecoration(color: colour(s.kind), borderRadius: BorderRadius.circular(3)),
                            ),
                          ),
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
                  PositionedDirectional(
                    start: f * box.maxWidth - 4,
                    top: -2,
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                child: Text.rich(
                  TextSpan(children: [
                    TextSpan(text: '${pref != null ? l.preferredUntil : l.onTimeUntil} '),
                    _time(fmtTime(pref ?? window.endingSoonFrom), label),
                  ]),
                  style: label,
                ),
              ),
              const SizedBox(width: 8),
              Text.rich(
                TextSpan(children: [TextSpan(text: '${l.ends} '), _time(fmtTime(window.end), label)]),
                style: label,
                textAlign: TextAlign.end,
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
