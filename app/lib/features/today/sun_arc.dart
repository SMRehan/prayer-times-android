import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/engine/day_times.dart';
import '../../core/engine/solar.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/haptic.dart';

/// The sun's height across the same span as the phase strip above it (a full day, a full night, or half
/// and half), so the sun (or the moon, once it is down) sits straight above the strip's marker. The
/// dashed line is the horizon: by day the curve rides above it, at night it dips below (DESIGN.md §18).
/// Doesn't mirror in RTL: time runs left to right like the strip.
class SunArc extends StatelessWidget {
  const SunArc({super.key, required this.from, required this.to, required this.now, required this.place, this.onTap});

  final DateTime from;
  final DateTime to;
  final DateTime now;
  final Place place;
  final VoidCallback? onTap;

  double _alt(DateTime t) => sunAltitude(t.toUtc(), place.latitude, place.longitude);

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = L.of(context);
    final altNow = _alt(now);
    final label = altNow >= 0 ? l.sunUp('${altNow.round()}') : l.sunDown('${(-altNow).round()}');
    final style = context.type.label.copyWith(color: c.onBrand2, fontFeatures: const [FontFeature.tabularFigures()]);
    final total = to.difference(from);
    const samples = 48;
    final alts = [
      for (var i = 0; i <= samples; i++) _alt(from.add(total * (i / samples))),
    ];
    final f = (now.difference(from).inSeconds / total.inSeconds).clamp(0.0, 1.0);
    return Semantics(
      button: onTap != null,
      label: '${l.sunAndMoon}. $label',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap == null
            ? null
            : () {
                Haptic.tap();
                onTap!();
              },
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
                  painter: _HeightPainter(
                    alts: alts,
                    now: f,
                    altNow: altNow,
                    track: c.track,
                    done: c.onBrand2,
                    sun: c.signal,
                    moon: c.onBrand,
                    ring: c.brand,
                  ),
                ),
              ),
              Text(label, style: style, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeightPainter extends CustomPainter {
  _HeightPainter({
    required this.alts,
    required this.now,
    required this.altNow,
    required this.track,
    required this.done,
    required this.sun,
    required this.moon,
    required this.ring,
  });

  /// The sun's altitude, evenly spaced from the prayer's start to its end.
  final List<double> alts;

  /// Where now falls in the prayer, 0 to 1 (the strip's marker).
  final double now;
  final double altNow;
  final Color track;
  final Color done;
  final Color sun;
  final Color moon;
  final Color ring;

  @override
  void paint(Canvas canvas, Size size) {
    const pad = 7.0; // room for the dot at the top and bottom
    // Fitted to this prayer's own rise and fall (at least 20° tall, so a near-flat stretch stays flat),
    // with the horizon kept in view.
    var low = math.min(0.0, alts.reduce(math.min)), high = math.max(0.0, alts.reduce(math.max));
    if (high - low < 20) {
      final mid = (high + low) / 2;
      low = mid - 10;
      high = mid + 10;
    }
    double y(double alt) => pad + (size.height - 2 * pad) * (1 - (alt.clamp(low, high) - low) / (high - low));
    Offset at(int i) => Offset(size.width * i / (alts.length - 1), y(alts[i]));

    final horizon = y(0);
    final dash = Paint()
      ..color = track
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 6) {
      canvas.drawLine(Offset(x, horizon), Offset(math.min(x + 2, size.width), horizon), dash);
    }

    final curve = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < alts.length; i++) {
      curve.lineTo(at(i).dx, at(i).dy);
    }
    canvas.drawPath(
      curve,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    // The part of the prayer already gone.
    final dot = Offset(size.width * now, y(altNow));
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, dot.dx, size.height));
    canvas.drawPath(
      curve,
      Paint()
        ..color = done
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();

    if (altNow >= 0) {
      canvas.drawCircle(dot, 7, Paint()..color = sun);
      canvas.drawCircle(
        dot,
        7,
        Paint()
          ..color = ring
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    } else {
      // A crescent: the moon with a bite in the header's colour.
      canvas.drawCircle(dot, 7, Paint()..color = moon);
      canvas.drawCircle(dot.translate(3.5, -2.5), 5.5, Paint()..color = ring);
    }
  }

  @override
  bool shouldRepaint(_HeightPainter old) => old.now != now || old.altNow != altNow || old.alts != alts || old.track != track;
}
