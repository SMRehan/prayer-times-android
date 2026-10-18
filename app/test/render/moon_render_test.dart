/// The moon drawing at eight phases, waxing on the right.
@Tags(['render'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/engine/moon.dart';
import 'package:prayertimes/features/sky/sky_screen.dart';
import 'package:prayertimes/ui/theme/tokens.g.dart';

void main() {
  testWidgets('moon_phases', (tester) async {
    tester.view
      ..physicalSize = const Size(880, 120)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final palette = palettes.values.first;
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: Colors.white,
        child: Row(children: [
          for (final e in [20.0, 60.0, 90.0, 135.0, 180.0, 225.0, 270.0, 330.0])
            Padding(
              padding: const EdgeInsets.all(10),
              child: SizedBox(width: 90, height: 90, child: CustomPaint(painter: MoonPainter(phase: MoonPhase(elongation: e), palette: palette))),
            ),
        ]),
      ),
    ));
    await expectLater(find.byType(Row), matchesGoldenFile('goldens/moon_phases.png'));
  });
}
