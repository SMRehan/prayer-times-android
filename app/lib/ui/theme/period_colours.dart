import 'package:flutter/painting.dart';

import '../../core/engine/periods.dart';
import 'tokens.g.dart';

/// A period's colour for text, a strip or a pill on [bg]: the dark theme's set on a dark background, the light
/// theme's on a light one (DESIGN.md §3.2). Today's header is the brand colour, dark green in Classic.
Color periodColor(Period p, Color bg) {
  final pal = bg.computeLuminance() < 0.4 ? nightPalette : classicPalette;
  return switch (p) {
    Period.dark => pal.periodDark,
    Period.light => pal.periodLight,
    Period.yellow => pal.periodYellow,
    Period.red => pal.periodRed,
  };
}

/// The text on [periodColor] for the same background.
Color onPeriodColor(Color bg) => (bg.computeLuminance() < 0.4 ? nightPalette : classicPalette).onPeriod;
