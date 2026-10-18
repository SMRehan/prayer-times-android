import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/engine/qibla.dart';
import '../../core/places/cities.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/settings_rows.dart';

/// One compass reading.
class CompassReading {
  const CompassReading({required this.available, this.heading, this.accuracy = 0, this.flat = true});

  final bool available;

  /// Degrees from true north, clockwise.
  final double? heading;

  /// Android's sensor status: 3 high, 2 medium, 1 low, 0 unreliable.
  final int accuracy;
  final bool flat;
}

const _compass = EventChannel('app.prayertimes/compass');

/// Headings for the current place; ends with `available: false` without a sensor.
final compassProvider = StreamProvider.autoDispose<CompassReading>((ref) {
  final place = ref.watch(placeProvider);
  return _compass
      .receiveBroadcastStream({'lat': place.latitude, 'lon': place.longitude})
      .map((e) {
        final m = (e as Map).cast<String, Object?>();
        return CompassReading(
          available: m['available'] as bool? ?? false,
          heading: (m['heading'] as num?)?.toDouble(),
          accuracy: m['accuracy'] as int? ?? 0,
          flat: m['flat'] as bool? ?? true,
        );
      })
      .handleError((Object _) {});
});

String compassWord(L l, double deg) {
  final words = [l.dirN, l.dirNE, l.dirE, l.dirSE, l.dirS, l.dirSW, l.dirW, l.dirNW];
  return words[((deg + 22.5) % 360 ~/ 45)];
}

/// Qibla board: a dial that turns with the phone, the Kaaba marker at the
/// Qibla bearing, how far to turn, and accuracy.
class QiblaScreen extends ConsumerStatefulWidget {
  const QiblaScreen({super.key});

  @override
  ConsumerState<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends ConsumerState<QiblaScreen> {
  bool _wasAligned = false;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final c = context.c;
    final place = ref.watch(placeProvider);
    final urduUi = Localizations.localeOf(context).languageCode == 'ur';
    final qibla = qiblaBearing(place.latitude, place.longitude);
    final reading = ref.watch(compassProvider).value;
    final heading = reading?.heading;
    final available = reading?.available ?? false;
    final diff = heading == null ? null : ((qibla - heading + 540) % 360) - 180;
    final aligned = diff != null && diff.abs() <= 3;
    if (aligned && !_wasAligned) HapticFeedback.mediumImpact();
    _wasAligned = aligned;
    final km = distanceKm(place.latitude, place.longitude, 21.4225, 39.8262).round();
    final top = MediaQuery.paddingOf(context).top;
    final accent = aligned ? controlAccent(c) : c.ink;

    final String status;
    if (reading != null && !available) {
      status = l.noCompass('${qibla.round()}');
    } else if (reading != null && !reading.flat) {
      status = l.holdFlat;
    } else if (reading != null && reading.accuracy < 2) {
      status = l.accuracyLow;
    } else {
      status = l.accuracyGood;
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayFor(c.bg),
      child: Material(
        color: c.bg,
        child: ListView(
          padding: EdgeInsets.fromLTRB(16, top + 8, 16, 24),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 12, 4, 16),
              child: Semantics(header: true, child: Text(l.tabQibla, style: context.type.title.copyWith(color: c.ink))),
            ),
            if (heading != null)
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(l.youFace, style: context.type.secondary.copyWith(color: c.ink2)),
                    Text('${heading.round()}° ${compassWord(l, heading)}',
                        style: context.type.title.copyWith(color: c.ink, fontFamily: Fonts.plex)),
                  ]),
                ),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(aligned ? l.facingQibla : (diff! < 0 ? l.turnLeft : l.turnRight),
                      style: context.type.secondary.copyWith(color: aligned ? accent : c.ink2)),
                  Text(aligned ? '0°' : '${diff.abs().round()}°',
                      style: context.type.title.copyWith(color: accent, fontFamily: Fonts.plex)),
                ]),
              ]),
            const SizedBox(height: 16),
            Semantics(
              label: heading == null
                  ? l.qiblaFrom('${qibla.round()}', compassWord(l, qibla))
                  : aligned
                      ? '${l.facingQibla}, ${qibla.round()}°'
                      : '${l.youFace} ${heading.round()}°. ${diff! < 0 ? l.turnLeft : l.turnRight} ${diff.abs().round()}°',
              child: AspectRatio(
                aspectRatio: 1,
                child: CustomPaint(
                  painter: _DialPainter(
                    heading: heading ?? 0,
                    qibla: qibla,
                    palette: c,
                    aligned: aligned,
                    labels: [l.dirN, l.dirE, l.dirS, l.dirW].map((w) => urduUi ? w : w[0].toUpperCase()).toList(),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(status, style: context.type.secondary.copyWith(color: c.ink2), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(l.qiblaFrom('${qibla.round()}', compassWord(l, qibla)),
                style: context.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w600), textAlign: TextAlign.center),
            Text(l.kmToKaaba(urduUi ? place.nameUr : place.name, _thousands(km)),
                style: context.type.secondary.copyWith(color: c.ink2), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

String _thousands(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

class _DialPainter extends CustomPainter {
  _DialPainter({required this.heading, required this.qibla, required this.palette, required this.aligned, required this.labels});

  final double heading;
  final double qibla;
  final AppPalette palette;
  final bool aligned;

  /// N, E, S, W.
  final List<String> labels;

  @override
  void paint(Canvas canvas, Size size) {
    final c = palette;
    final center = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    double rad(double d) => d * math.pi / 180;
    Offset at(double bearing, double radius) =>
        center + Offset(radius * math.sin(rad(bearing)), -radius * math.cos(rad(bearing)));

    // The Kaaba rides just outside the dial; the dial itself is inset.
    final d = r - 26;
    canvas.drawCircle(center, d, Paint()..color = c.surface);
    canvas.drawCircle(center, d, Paint()
      ..color = c.line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5);

    // The dial turns so north points to true north.
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rad(-heading));
    canvas.translate(-center.dx, -center.dy);
    for (var b = 0; b < 360; b += 2) {
      final major = b % 10 == 0;
      canvas.drawLine(
        at(b.toDouble(), d - 6),
        at(b.toDouble(), d - (major ? 22 : 14)),
        Paint()
          ..color = major ? c.ink2 : c.line
          ..strokeWidth = major ? 2 : 1,
      );
    }
    for (var i = 0; i < 4; i++) {
      final b = i * 90.0;
      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(
            fontFamily: Fonts.plex,
            fontFamilyFallback: const [Fonts.nastaliq],
            fontSize: i == 0 ? 22 : 18,
            fontWeight: FontWeight.w600,
            color: i == 0 ? c.missed : c.ink,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final p = at(b, d - 42);
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(rad(b));
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }
    // Qibla line and the Kaaba marker.
    final accent = aligned ? controlAccent(c) : c.now;
    canvas.drawLine(center, at(qibla, d - 8), Paint()
      ..color = accent
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round);
    final k = at(qibla, r - 12);
    canvas.save();
    canvas.translate(k.dx, k.dy);
    canvas.rotate(rad(qibla));
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-11, -11, 22, 22), const Radius.circular(3)),
      Paint()..color = const Color(0xFF161A19),
    );
    if (c.isDark) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-11, -11, 22, 22), const Radius.circular(3)),
        Paint()
          ..color = c.ink2
          ..style = PaintingStyle.stroke,
      );
    }
    canvas.drawRect(const Rect.fromLTWH(-11, -5, 22, 3), Paint()..color = c.signal);
    canvas.restore();
    canvas.restore();

    // The phone's own direction: a fixed index at the top.
    final tri = Path()
      ..moveTo(center.dx, center.dy - d + 14)
      ..lineTo(center.dx - 9, center.dy - d)
      ..lineTo(center.dx + 9, center.dy - d)
      ..close();
    canvas.drawPath(tri, Paint()..color = aligned ? controlAccent(c) : c.ink);
    canvas.drawCircle(center, 6, Paint()..color = c.ink);
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.heading != heading || old.qibla != qibla || old.aligned != aligned || old.palette != palette;
}
