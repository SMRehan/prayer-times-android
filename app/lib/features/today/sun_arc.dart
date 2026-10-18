import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../ui/format.dart';
import '../../ui/theme/app_theme.dart';
import 'today_model.dart';

/// Thin sun arc from sunrise to sunset with the sun at now and Dhuhr and Asr
/// ticks (DESIGN.md §18). Doesn't mirror in RTL: east stays on the left.
class SunArc extends StatelessWidget {
  const SunArc({super.key, required this.sun, required this.dhuhr, required this.asr, this.onTap});

  final SunModel sun;
  final DateTime dhuhr;
  final DateTime asr;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = L.of(context);
    final left = sun.toSunset;
    final toSet = left.inMinutes <= 0
        ? (left.inMinutes > -1 ? l.sunsetNow : l.afterSunset)
        : l.toSunset(fmtDuration(l, left));
    final style = context.type.label.copyWith(color: c.onBrand2, fontFeatures: const [FontFeature.tabularFigures()]);
    return Semantics(
      button: onTap != null,
      label: '${l.sunAndMoon}. $toSet',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Column(
            spacing: 2,
            children: [
              SizedBox(
                height: 40,
                width: double.infinity,
                child: CustomPaint(
                  painter: _ArcPainter(
                    now: sun.fraction(sun.now),
                    dhuhr: sun.fraction(dhuhr),
                    asr: sun.fraction(asr),
                    track: c.track,
                    done: c.onBrand2,
                    sunFill: c.signal,
                    ring: c.brand,
                  ),
                ),
              ),
              Row(
                children: [
                  Text(fmtTime(sun.rise), style: style, softWrap: false),
                  Expanded(child: Text(toSet, style: style, textAlign: TextAlign.center)),
                  Text(fmtTime(sun.set), style: style, softWrap: false),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  _ArcPainter({
    required this.now,
    required this.dhuhr,
    required this.asr,
    required this.track,
    required this.done,
    required this.sunFill,
    required this.ring,
  });

  final double now;
  final double dhuhr;
  final double asr;
  final Color track;
  final Color done;
  final Color sunFill;
  final Color ring;

  @override
  void paint(Canvas canvas, Size size) {
    // Board geometry: viewBox 350×40, quadratic (0,34) (175,-22) (350,34).
    final sx = size.width / 350;
    Offset at(double f) => Offset(350 * f * sx, 34 - 112 * f * (1 - f));

    final base = Paint()
      ..color = track
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 6) {
      canvas.drawLine(Offset(x, 34), Offset((x + 2).clamp(0, size.width), 34), base);
    }
    final arc = Path()
      ..moveTo(0, 34)
      ..quadraticBezierTo(175 * sx, -22, 350 * sx, 34);
    canvas.drawPath(
      arc,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    // The part already travelled: de Casteljau split at `now`.
    final q1 = Offset(175 * now * sx, 34 + (-22 - 34) * now);
    final end = at(now);
    canvas.drawPath(
      Path()
        ..moveTo(0, 34)
        ..quadraticBezierTo(q1.dx, q1.dy, end.dx, end.dy),
      Paint()
        ..color = done
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
    final tick = Paint()..color = done;
    canvas.drawCircle(at(dhuhr), 3, tick);
    canvas.drawCircle(at(asr), 3, tick);
    canvas.drawCircle(end, 7, Paint()..color = sunFill);
    canvas.drawCircle(
      end,
      7,
      Paint()
        ..color = ring
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_ArcPainter old) =>
      old.now != now || old.dhuhr != dhuhr || old.asr != asr || old.track != track || old.ring != ring;
}
