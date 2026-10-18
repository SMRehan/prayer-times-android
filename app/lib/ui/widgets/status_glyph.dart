import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/status.dart';
import '../theme/app_theme.dart';

export '../../core/status.dart';

/// Draws a status glyph. Changes fill in over 200ms from 95% scale with a
/// light haptic on the same frame (marking-motivation.md); under reduced
/// motion it cross-fades only.
class StatusGlyph extends StatelessWidget {
  const StatusGlyph(this.status, {super.key, this.size = 22, this.label});

  final Status status;
  final double size;

  /// Accessible name; defaults to the status label.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final p = context.c;
    final reduced = Motion.reduced(context);
    return Semantics(
      label: label ?? status.label,
      image: true,
      child: SizedBox.square(
        dimension: size,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          switchInCurve: Motion.mark,
          switchOutCurve: Curves.linear,
          transitionBuilder: (child, anim) {
            final fade = FadeTransition(opacity: anim, child: child);
            if (reduced) return fade;
            return ScaleTransition(scale: Tween(begin: 0.95, end: 1.0).animate(anim), child: fade);
          },
          child: CustomPaint(
            key: ValueKey(status),
            size: Size.square(size),
            painter: _GlyphPainter(status, p),
          ),
        ),
      ),
    );
  }
}

/// Fires the light tick that goes with a mark (the only haptic in the app).
void markHaptic({bool jamaat = false}) {
  jamaat ? HapticFeedback.mediumImpact() : HapticFeedback.lightImpact();
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.status, this.p);

  final Status status;
  final AppPalette p;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    canvas.save();
    canvas.scale(s);
    Paint stroke(Color c, [double w = 2]) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Paint fill(Color c) => Paint()..color = c;
    const centre = Offset(12, 12);

    switch (status) {
      case Status.jamaat:
        canvas.drawCircle(centre, 11, fill(p.jamaat));
        final dome = Path()
          ..moveTo(8.4, 17.2)
          ..lineTo(8.4, 13.9)
          ..arcToPoint(const Offset(15.6, 13.9), radius: const Radius.circular(3.6))
          ..lineTo(15.6, 17.2)
          ..close();
        canvas.drawPath(dome, fill(p.onJamaat));
        final lines = stroke(p.onJamaat, 1.6);
        canvas.drawLine(const Offset(12, 6.6), const Offset(12, 8.9), lines);
        canvas.drawLine(const Offset(6.3, 17.2), const Offset(6.3, 11.8), lines);
        canvas.drawLine(const Offset(17.7, 17.2), const Offset(17.7, 11.8), lines);
        canvas.drawLine(const Offset(4.8, 17.4), const Offset(19.2, 17.4), lines);
      case Status.onTime:
        canvas.drawCircle(centre, 10, stroke(p.jamaat));
        canvas.drawPath(
          Path()
            ..moveTo(7.5, 12.5)
            ..lineTo(10.5, 15.5)
            ..lineTo(16.5, 9),
          stroke(p.jamaat, 2.2),
        );
      case Status.late:
        canvas.drawCircle(centre, 10, fill(p.lateFill));
        canvas.drawCircle(centre, 10, stroke(p.late));
        canvas.drawPath(
          Path()
            ..moveTo(12, 7)
            ..lineTo(12, 12)
            ..lineTo(15, 14),
          stroke(p.late),
        );
      case Status.missed:
        _dashedCircle(canvas, centre, 10, stroke(p.missed)..strokeCap = StrokeCap.butt);
        final x = stroke(p.missed);
        canvas.drawLine(const Offset(9, 9), const Offset(15, 15), x);
        canvas.drawLine(const Offset(15, 9), const Offset(9, 15), x);
      case Status.madeUp:
        canvas.drawCircle(centre, 10, stroke(p.madeup));
        canvas.drawPath(
          Path()
            ..moveTo(10, 8)
            ..lineTo(7, 11)
            ..lineTo(10, 14)
            ..moveTo(7, 11)
            ..lineTo(13, 11)
            ..arcToPoint(const Offset(13, 17), radius: const Radius.circular(3))
            ..lineTo(11, 17),
          stroke(p.madeup),
        );
      case Status.now:
        canvas.drawCircle(centre, 10, stroke(p.now));
        canvas.drawCircle(centre, 4.5, fill(p.now));
      case Status.later:
      case Status.unmarked:
        canvas.drawCircle(centre, 10, stroke(p.later));
      case Status.extra:
        canvas.drawCircle(centre, 3, fill(p.later));
    }
    canvas.restore();
  }

  // stroke-dasharray="3 3" on r=10.
  void _dashedCircle(Canvas canvas, Offset c, double r, Paint paint) {
    final path = Path()..addOval(Rect.fromCircle(center: c, radius: r));
    for (final metric in path.computeMetrics()) {
      for (double d = 0; d < metric.length; d += 6) {
        canvas.drawPath(metric.extractPath(d, d + 3), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) => old.status != status || old.p != p;
}
