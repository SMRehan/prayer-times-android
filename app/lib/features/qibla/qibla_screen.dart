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
import '../../ui/widgets/top_scrim.dart';
import '../../ui/haptic.dart';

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
  final _alignment = QiblaAlignment();

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final c = context.c;
    final place = ref.watch(placeProvider);
    final urduUi = Localizations.localeOf(context).languageCode == 'ur';
    final qibla = qiblaBearing(place.latitude, place.longitude);
    // Listen only while this tab is the one on screen (a hidden tab keeps its widgets alive, and the sensor).
    final reading = TickerMode.valuesOf(context).enabled ? ref.watch(compassProvider).value : null;
    final heading = reading?.heading;
    final available = reading?.available ?? false;
    final diff = heading == null ? null : qiblaTurn(qibla, heading);
    // One small tap when the phone comes round to the Qibla (not again until it has moved off).
    if (_alignment.update(diff)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => Haptic.settle());
    }
    final aligned = _alignment.aligned;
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
        child: TopScrim(child: ListView(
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
                  Text(aligned ? '0°' : '${diff!.abs().round()}°',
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
                    cardinals: [l.dirN, l.dirE, l.dirS, l.dirW].map((w) => urduUi ? w : w[0].toUpperCase()).toList(),
                    between: const ['NE', 'SE', 'SW', 'NW'],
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
        )),
      ),
    );
  }
}

String _thousands(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

/// The dial (Qibla and WatchMore boards): a degree ring that turns with the
/// phone, the cardinal points inside it, a fixed crosshair, and the Kaaba
/// mark on the ring at the Qibla bearing. A small index at the top is the
/// way the phone points; it and the mark go green when they meet.
class _DialPainter extends CustomPainter {
  _DialPainter({
    required this.heading,
    required this.qibla,
    required this.palette,
    required this.aligned,
    required this.cardinals,
    required this.between,
  });

  final double heading;
  final double qibla;
  final AppPalette palette;
  final bool aligned;

  /// N, E, S, W.
  final List<String> cardinals;

  /// NE, SE, SW, NW.
  final List<String> between;

  void _text(Canvas canvas, String text, Offset at, double bearing, TextStyle style) {
    final tp = TextPainter(text: TextSpan(text: text, style: style), textDirection: TextDirection.ltr)..layout();
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(bearing * math.pi / 180);
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = palette;
    final center = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 16;
    double rad(double d) => d * math.pi / 180;
    Offset at(double bearing, double radius) =>
        center + Offset(radius * math.sin(rad(bearing)), -radius * math.cos(rad(bearing)));

    final bandOuter = r - 24;
    const bandWidth = 26.0;
    final face = bandOuter - bandWidth;
    final bandMid = bandOuter - bandWidth / 2;

    canvas.drawCircle(center, bandMid, Paint()
      ..color = c.sunken
      ..style = PaintingStyle.stroke
      ..strokeWidth = bandWidth);
    canvas.drawCircle(center, face, Paint()..color = c.surface);
    canvas.drawCircle(center, face, Paint()
      ..color = c.line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5);

    // Everything on the ring turns so north points to true north.
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rad(-heading));
    canvas.translate(-center.dx, -center.dy);

    for (var b = 0; b < 360; b += 5) {
      final big = b % 30 == 0;
      final mid = b % 15 == 0;
      canvas.drawLine(
        at(b.toDouble(), bandOuter - 2),
        at(b.toDouble(), bandOuter - (big ? 16 : mid ? 12 : 8)),
        Paint()
          ..color = big ? c.ink : c.ink2
          ..strokeWidth = big ? 2.5 : 1.5
          ..strokeCap = StrokeCap.round,
      );
    }
    final number = TextStyle(
      fontFamily: Fonts.plex,
      fontSize: 13,
      fontWeight: FontWeight.w500,
      color: c.ink2,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    for (var b = 0; b < 360; b += 30) {
      _text(canvas, '$b', at(b.toDouble(), r - 10), b.toDouble(), number);
    }
    for (var i = 0; i < 4; i++) {
      _text(
        canvas,
        cardinals[i],
        at(i * 90.0, face * 0.62),
        i * 90.0,
        TextStyle(
          fontFamily: Fonts.plex,
          fontFamilyFallback: const [Fonts.nastaliq],
          fontSize: 22,
          fontWeight: FontWeight.w600,
          color: i == 0 ? c.now : c.ink,
        ),
      );
      _text(
        canvas,
        between[i],
        at(45.0 + i * 90, face * 0.8),
        45.0 + i * 90,
        TextStyle(fontFamily: Fonts.plex, fontSize: 13, fontWeight: FontWeight.w600, color: c.ink2),
      );
    }

    // The Kaaba mark rides the ring at the Qibla bearing.
    final accent = aligned ? controlAccent(c) : c.signal;
    final k = at(qibla, bandMid);
    canvas.save();
    canvas.translate(k.dx, k.dy);
    canvas.rotate(rad(qibla));
    canvas.drawCircle(Offset.zero, 19, Paint()..color = c.surface);
    canvas.drawCircle(Offset.zero, 16, Paint()..color = accent);
    final glyph = aligned ? (c.isDark ? c.onJamaat : c.onBrand) : c.onSignal;
    final cube = Path()
      ..moveTo(-8, -6)
      ..lineTo(0, -9)
      ..lineTo(8, -6)
      ..lineTo(8, 4)
      ..lineTo(0, 7)
      ..lineTo(-8, 4)
      ..close();
    final stroke = Paint()
      ..color = glyph
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(cube, stroke);
    canvas.drawPath(Path()
      ..moveTo(-8, -2)
      ..lineTo(0, 1)
      ..lineTo(8, -2), stroke);
    canvas.restore();
    canvas.restore();

    // The crosshair stays put: it is the phone.
    final cross = Paint()
      ..color = c.ink
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    final arm = face * 0.5;
    canvas.drawLine(center + Offset(-arm, 0), center + Offset(arm, 0), cross);
    canvas.drawLine(center + Offset(0, -arm), center + Offset(0, arm), cross);

    // The phone's own direction: a fixed index above the ring.
    final tri = Path()
      ..moveTo(center.dx, center.dy - r - 1)
      ..lineTo(center.dx - 9, center.dy - r - 15)
      ..lineTo(center.dx + 9, center.dy - r - 15)
      ..close();
    canvas.drawPath(tri, Paint()..color = aligned ? controlAccent(c) : c.ink);
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.heading != heading || old.qibla != qibla || old.aligned != aligned || old.palette != palette;
}
