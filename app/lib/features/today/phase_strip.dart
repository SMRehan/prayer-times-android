import 'package:flutter/material.dart';

import '../../core/engine/day_times.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/format.dart';
import '../../ui/theme/app_theme.dart';

/// The prayer's time as a strip: preferred, disliked (amber), ending soon
/// (red), with a marker at now (DESIGN.md §19).
class PhaseStrip extends StatelessWidget {
  const PhaseStrip({super.key, required this.window, required this.now, required this.prayerName});

  final PrayerWindow window;
  final DateTime now;
  final String prayerName;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = L.of(context);
    final segs = window.segments;
    final total = window.end.difference(window.start).inSeconds;
    final f = (now.difference(window.start).inSeconds / total).clamp(0.0, 1.0);
    final pref = window.preferredUntil;
    final label = context.type.label.copyWith(color: c.onBrand2);

    Color colour(PhaseKind k) => switch (k) {
          PhaseKind.preferred => c.onBrand2,
          PhaseKind.disliked || PhaseKind.late => c.signal,
          PhaseKind.endingSoon => c.phaseEnd,
        };

    final disliked = pref != null && !now.isBefore(pref) && now.isBefore(window.end) && pref.isBefore(window.endingSoonFrom);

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
                        for (final s in segs)
                          Expanded(
                            flex: s.length.inSeconds.clamp(1, 1 << 30),
                            child: DecoratedBox(
                              decoration: BoxDecoration(color: colour(s.kind), borderRadius: BorderRadius.circular(3)),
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
          if (disliked)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              decoration: BoxDecoration(color: c.signal, borderRadius: BorderRadius.circular(999)),
              child: Text(
                l.dislikedEndsIn(fmtDuration(l, window.end.difference(now))),
                style: label.copyWith(color: c.onSignal, fontWeight: FontWeight.w600),
              ),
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
