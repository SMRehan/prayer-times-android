import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../core/engine/day_times.dart';
import '../../core/engine/moon.dart';
import '../../core/engine/periods.dart';
import '../../core/engine/solar.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/format.dart';
import '../../ui/haptic.dart';
import '../../ui/icons.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/period_colours.dart';
import 'today_model.dart';

/// The sky under the phase strip (DESIGN.md §18): the sun's height across the whole day, from last night's
/// Isha to tomorrow's sunrise, with a lane of every prayer's time (jamaat marked with the masjid), their
/// times, and the sun or, once it is 6° down, the moon in its real phase at now.
///
/// By default it shows exactly the strip's stretch ([from] to [to]) at the strip's scale, so start, jamaat,
/// now and end sit straight under the same points on the strip. The first swipe zooms out to 48px an hour
/// around the finger and pans the rest of the day; "Now" zooms back. Doesn't mirror in RTL: time runs left
/// to right, like the sky.
class SkyStrip extends StatefulWidget {
  const SkyStrip({
    super.key,
    required this.from,
    required this.to,
    required this.now,
    required this.place,
    required this.marks,
    required this.current,
    required this.skyTo,
    required this.name,
    this.onTap,
  });

  /// The strip's stretch: what the sky shows by default.
  final DateTime from;
  final DateTime to;
  final DateTime now;
  final Place place;

  /// The lane, in time order (last night's Isha first).
  final List<SkyMark> marks;

  /// The prayer the header is about: its stretch is a step stronger on the lane.
  final DateTime current;

  /// Where the sky ends: tomorrow's sunrise.
  final DateTime skyTo;

  /// A lane label for a stretch (Dhuhr on a Friday is Jumu'ah).
  final String Function(SkyMark mark) name;
  final VoidCallback? onTap;

  @override
  State<SkyStrip> createState() => _SkyStripState();
}

class _SkyStripState extends State<SkyStrip> with TickerProviderStateMixin {
  /// Zoomed out: 48px an hour.
  static const _zoomedPxPerMin = 48 / 60;

  /// How far the sky paints past its own edges, into the header's side padding.
  static const bleed = 20.0;

  late final AnimationController _zoom = AnimationController(vsync: this, duration: Motion.move);
  late final AnimationController _fling = AnimationController.unbounded(vsync: this);
  double _width = 0;

  /// Zoomed out (or on the way): the view is [_px] pixels a minute with [_anchorT] (minutes from the sky's
  /// start) under the x [_anchorX].
  bool _zoomed = false;
  double _anchorX = 0, _anchorT = 0;

  /// Zooming out starts from this scale (the strip's, or wherever a zoom back was interrupted).
  double? _zoomFromPx;

  /// Zooming back: from this view to the strip's.
  double _backPx = 0, _backLeft = 0;
  bool _goingBack = false;
  double _flingLast = 0;

  /// Where the Now pill sits and points, kept still while zooming back.
  ({int side, bool right}) _pill = (side: 0, right: false);

  DateTime get _skyFrom => widget.marks.isEmpty ? widget.from : widget.marks.first.start;
  double _min(DateTime t) => t.difference(_skyFrom).inSeconds / 60;

  double get _alignedPx => _width / math.max(1.0, widget.to.difference(widget.from).inSeconds / 60);
  double get _alignedLeft => _min(widget.from);

  /// The view now: pixels a minute and the time (minutes from the sky's start) at x 0.
  (double px, double left) get _view {
    final reduced = Motion.reduced(context);
    if (_goingBack) {
      final t = reduced ? 1.0 : Motion.enter.transform(_zoom.value);
      return (_lerp(_backPx, _alignedPx, t), _lerp(_backLeft, _alignedLeft, t));
    }
    if (!_zoomed) return (_alignedPx, _alignedLeft);
    final t = reduced ? 1.0 : Motion.enter.transform(_zoom.value);
    final px = _lerp(_zoomFromPx ?? _alignedPx, _zoomedPxPerMin, t);
    return (px, _clampLeft(_anchorT - _anchorX / px, px));
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  double _clampLeft(double left, double px) {
    final maxLeft = _min(widget.skyTo) - _width / px;
    return left.clamp(0.0, math.max(0.0, maxLeft));
  }

  @override
  void initState() {
    super.initState();
    _zoom.addListener(() => setState(() {}));
    _zoom.addStatusListener((s) {
      if (s == AnimationStatus.completed && _goingBack) setState(() => _goingBack = false);
    });
    _fling.addListener(() {
      final (px, _) = _view;
      final d = _fling.value - _flingLast;
      _flingLast = _fling.value;
      setState(() => _anchorT = _clampAnchor(_anchorT - d / px, px));
    });
  }

  double _clampAnchor(double anchorT, double px) => _clampLeft(anchorT - _anchorX / px, px) + _anchorX / px;

  @override
  void didUpdateWidget(SkyStrip old) {
    super.didUpdateWidget(old);
    // A new prayer, or a new day (the sky's start moved, so stored times would drift): back to the strip's view.
    final newDay = old.marks.isNotEmpty && widget.marks.isNotEmpty && old.marks.first.start != widget.marks.first.start;
    if ((old.to != widget.to || newDay) && (_zoomed || _goingBack)) {
      _fling.stop();
      _zoom.stop();
      _zoomed = false;
      _goingBack = false;
    }
  }

  @override
  void dispose() {
    _zoom.dispose();
    _fling.dispose();
    super.dispose();
  }

  void _dragStart(DragStartDetails d) {
    _fling.stop();
    final (px, left) = _view;
    if (_zoomed && !_goingBack) {
      // Keep the time under the finger where it is.
      _anchorT = left + d.localPosition.dx / px;
      _anchorX = d.localPosition.dx;
      return;
    }
    // The first swipe zooms out around the finger, from the scale on screen (a zoom back may be under way).
    _zoomFromPx = px;
    _goingBack = false;
    _zoomed = true;
    _anchorX = d.localPosition.dx;
    _anchorT = left + d.localPosition.dx / px;
    Haptic.tap();
    _zoom.forward(from: 0);
  }

  void _dragUpdate(DragUpdateDetails d) {
    final (px, _) = _view;
    setState(() => _anchorT = _clampAnchor(_anchorT - d.delta.dx / px, px));
  }

  void _dragEnd(DragEndDetails d) {
    final v = d.velocity.pixelsPerSecond.dx;
    if (v.abs() < 50) return;
    _flingLast = 0;
    _fling.value = 0;
    _fling.animateWith(ClampingScrollSimulation(position: 0, velocity: v));
  }

  void _back() {
    _fling.stop();
    final (px, left) = _view;
    _backPx = px;
    _backLeft = left;
    _zoomed = false;
    _goingBack = true;
    Haptic.tap();
    _zoom.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = L.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final label = context.type.label;
    final rowH = (TextPainter(text: TextSpan(text: '0', style: label), textDirection: TextDirection.ltr, textScaler: scaler)..layout()).height;
    final height = _SkyPainter.laneY + _SkyPainter.laneH + 6 + rowH * 2 + 6;
    final showBack = _zoomed || _goingBack && _zoom.value < 0.5;
    // The Now pill sits on the side now is off to, pointing at it; with now on screen it has no arrow.
    final (vpx, vleft) = _width > 0 ? _view : (1.0, 0.0);
    final nowX = (_min(widget.now) - vleft) * vpx;
    final nowSide = nowX < 0 ? -1 : (nowX > _width ? 1 : 0);
    // With now on screen the pill keeps clear of the sun or moon: it goes to the other half. While zooming
    // back it stays where it was tapped.
    if (!_goingBack) _pill = (side: nowSide, right: nowSide > 0 || (nowSide == 0 && nowX < _width / 2));
    final pillRight = _pill.right;
    final nowLocal = tz.TZDateTime.from(widget.now, widget.place.location);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: LayoutBuilder(builder: (context, box) {
        _width = box.maxWidth;
        final (px, left) = _view;
        return SizedBox(
          height: height,
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned.fill(
              child: Semantics(
                button: widget.onTap != null,
                label: l.sunAndMoon,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onTap == null
                      ? null
                      : () {
                          Haptic.tap();
                          widget.onTap!();
                        },
                  onHorizontalDragStart: _dragStart,
                  onHorizontalDragUpdate: _dragUpdate,
                  onHorizontalDragEnd: _dragEnd,
                  child: CustomPaint(
                    painter: _SkyPainter(
                      px: px,
                      left: left,
                      skyFrom: _skyFrom,
                      skyTo: widget.skyTo,
                      now: widget.now,
                      place: widget.place,
                      zone: widget.place.location,
                      marks: widget.marks,
                      current: widget.current,
                      span: (from: widget.from, to: widget.to),
                      zoomed: _zoomed || _goingBack,
                      name: widget.name,
                      dayLabel: (d) => fmtDayShort(CivilDate(d.year, d.month, d.day), Localizations.localeOf(context).languageCode),
                      textScaler: scaler,
                      label: label,
                      rowH: rowH,
                      brand: c.brand,
                      onBrand: c.onBrand,
                      onBrand2: c.onBrand2,
                      track: c.track,
                      sun: c.signal,
                      jamaat: periodColor(Period.light, c.brand),
                    ),
                  ),
                ),
              ),
            ),
            if (showBack)
              Positioned(
                left: pillRight ? null : -4,
                right: pillRight ? -4 : null,
                top: 0,
                child: _NowPill(
                  side: _pill.side,
                  text: l.skyNow(fmtTime(nowLocal)),
                  semantic: l.skyBackToNow(fmtTime(nowLocal)),
                  onTap: _back,
                ),
              ),
          ]),
        );
      }),
    );
  }
}

/// "Now 06:40": zooms the sky back to the strip's view. The button alternative to swiping back (§7).
class _NowPill extends StatelessWidget {
  const _NowPill({required this.side, required this.text, required this.semantic, required this.onTap});

  /// Where now is: −1 off to the left, 1 off to the right (the arrow points at it), 0 on screen (no arrow).
  final int side;

  final String text;
  final String semantic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Semantics(
      button: true,
      label: semantic,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          // A 48px target around a 32px pill.
          padding: const EdgeInsets.all(8),
          child: Container(
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(color: c.onBrand, borderRadius: BorderRadius.circular(999)),
            child: Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: [
              if (side < 0) StrokeIcon(AppIcons.chevronStart, color: c.brand, size: 14),
              Text(text, style: context.type.label.copyWith(color: c.brand, fontWeight: FontWeight.w600, fontFeatures: const [FontFeature.tabularFigures()])),
              if (side > 0) StrokeIcon(AppIcons.chevronEnd, color: c.brand, size: 14),
            ]),
          ),
        ),
      ),
    );
  }
}

class _SkyPainter extends CustomPainter {
  _SkyPainter({
    required this.px,
    required this.left,
    required this.skyFrom,
    required this.skyTo,
    required this.now,
    required this.place,
    required this.zone,
    required this.marks,
    required this.current,
    required this.span,
    required this.zoomed,
    required this.name,
    required this.dayLabel,
    required this.textScaler,
    required this.label,
    required this.rowH,
    required this.brand,
    required this.onBrand,
    required this.onBrand2,
    required this.track,
    required this.sun,
    required this.jamaat,
  });

  static const curveTop = 10.0, curveH = 60.0, laneY = 84.0, laneH = 24.0;

  /// Deep night is drawn flat: Fajr and Isha (18° down) are where the curve leaves and meets the floor.
  static const floor = -20.0;

  final double px, left;
  final DateTime skyFrom, skyTo, now, current;
  final Place place;
  final tz.Location zone;
  final List<SkyMark> marks;
  final ({DateTime from, DateTime to}) span;
  final bool zoomed;
  final String Function(SkyMark) name;

  /// A date's short label for the midnight line: "Mon 16 Nov".
  final String Function(DateTime) dayLabel;
  final TextScaler textScaler;
  final TextStyle label;
  final double rowH;
  final Color brand, onBrand, onBrand2, track, sun, jamaat;

  double _min(DateTime t) => t.difference(skyFrom).inSeconds / 60;
  double x(DateTime t) => (_min(t) - left) * px;
  DateTime _at(double minutes) => skyFrom.add(Duration(seconds: (minutes * 60).round()));
  double _alt(DateTime t) => sunAltitude(t.toUtc(), place.latitude, place.longitude);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    const b = _SkyStripState.bleed;
    // Paint into the header's side padding, fading out over 24px at both edges (§5).
    final bounds = Rect.fromLTRB(-b, -12, w + b, size.height + 4);
    canvas.saveLayer(bounds, Paint());

    // The day's highest sun sets the top, so the curve fills its height.
    var ceil = 10.0;
    for (var m = 0.0; m <= _min(skyTo); m += 30) {
      ceil = math.max(ceil, _alt(_at(m)) + 2);
    }
    double y(double alt) => curveTop + curveH * (1 - (alt.clamp(floor, ceil) - floor) / (ceil - floor));

    final t0 = math.max(0.0, left - b / px), t1 = math.min(_min(skyTo), left + (w + b) / px);
    final step = math.max(1.0, 3 / px);
    final curve = Path();
    for (var m = t0; m <= t1 + step; m += step) {
      final mm = math.min(m, t1);
      final p = Offset((mm - left) * px, y(_alt(_at(mm))));
      m == t0 ? curve.moveTo(p.dx, p.dy) : curve.lineTo(p.dx, p.dy);
    }

    // Horizon.
    final horizon = y(0);
    final dash = Paint()
      ..color = track
      ..strokeWidth = 1;
    for (var dx = -b; dx < w + b; dx += 6) {
      canvas.drawLine(Offset(dx, horizon), Offset(dx + 2, horizon), dash);
    }

    // Midnight: a hairline, so the night past 00:00 reads as the next day.
    // The place's midnight, not the phone's.
    final local = tz.TZDateTime.from(skyFrom, zone);
    final midnights = [
      for (var d = tz.TZDateTime(zone, local.year, local.month, local.day + 1); d.isBefore(skyTo); d = tz.TZDateTime(zone, d.year, d.month, d.day + 1)) d,
    ];
    for (final m in midnights) {
      canvas.drawLine(Offset(x(m), 0), Offset(x(m), laneY - 4), Paint()
        ..color = onBrand2.withValues(alpha: 0.3)
        ..strokeWidth = 1);
      // The new day's date beside it, below the Now pill's row (the night curve lies flat further down).
      final tp = _text(dayLabel(m), label.copyWith(color: onBrand2, fontSize: (label.fontSize ?? 12) - 1));
      tp.paint(canvas, Offset(x(m) + 4, 42));
    }

    // A dotted guide from each prayer's start on the curve down to the lane.
    final guide = Paint()
      ..color = onBrand2.withValues(alpha: 0.35)
      ..strokeWidth = 1;
    for (final m in marks.where((m) => m.isPrayer)) {
      final gx = x(m.start);
      for (var gy = y(_alt(m.start)); gy < laneY; gy += 4) {
        canvas.drawLine(Offset(gx, gy), Offset(gx, math.min(gy + 1, laneY)), guide);
      }
    }

    // The curve, and the part of the day already gone.
    canvas.drawPath(curve, Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(-b, 0, x(now), size.height));
    canvas.drawPath(curve, Paint()
      ..color = onBrand2
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round);
    canvas.restore();

    // Zoomed out: a bracket over the stretch the strip shows.
    if (zoomed) {
      final a = x(span.from), e = x(span.to), by = laneY - 14;
      canvas.drawPath(
        Path()
          ..moveTo(a, by + 5)
          ..lineTo(a, by)
          ..lineTo(e, by)
          ..lineTo(e, by + 5),
        Paint()
          ..color = onBrand.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    // The lane: every prayer muted (the strip carries the current one's colours), the current one a step
    // stronger, past ones dimmer, a tick on marked ones; Duha a dashed outline (a time, not a prayer).
    // Just past the fade at the visible start edge.
    const visibleFrom = 6.0;
    for (final m in marks) {
      final x0 = x(m.start) + 1, x1 = x(m.end) - 1;
      if (x1 < -b || x0 > w + b) continue;
      final r = RRect.fromLTRBR(x0, laneY, x1, laneY + laneH, const Radius.circular(6));
      if (!m.isPrayer) {
        _dashedRRect(canvas, r.deflate(0.5), onBrand2.withValues(alpha: 0.5));
      } else {
        final isNow = m.start == current;
        final alpha = isNow ? 0.24 : (m.end.isBefore(now) || m.marked ? 0.08 : 0.14);
        canvas.drawRRect(r, Paint()..color = onBrand.withValues(alpha: alpha));
      }
      if (m.isPrayer && m.marked) {
        final tick = Path()
          ..moveTo(x1 - 16, laneY + laneH / 2)
          ..lineTo(x1 - 12, laneY + laneH / 2 + 4)
          ..lineTo(x1 - 6, laneY + laneH / 2 - 4);
        canvas.drawPath(tick, Paint()
          ..color = onBrand2
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
      }
      // The name sticks to the visible start edge while its stretch is partly off; left out when it
      // doesn't fit in the part still visible.
      final tp = _text(name(m), label.copyWith(color: m.isPrayer ? onBrand : onBrand2, fontWeight: FontWeight.w600));
      final room = x1 - (m.marked ? 20 : 6);
      var nx = math.max(x0 + 6, math.min(visibleFrom, room - tp.width));
      // Clear of the jamaat's disc on the lane's top edge.
      final jx = m.jamaat == null ? null : x(m.jamaat!);
      if (jx != null && jx + 10 > nx && jx - 10 < nx + tp.width) nx = jx + 11;
      if (nx + tp.width <= room && nx >= 0) tp.paint(canvas, Offset(nx, laneY + (laneH - tp.height) / 2));
    }
    // Jamaat: the masjid in a disc on the lane's top edge, as on the strip.
    for (final m in marks.where((m) => m.jamaat != null)) {
      final jx = x(m.jamaat!);
      if (jx < -b - 10 || jx > w + b + 10) continue;
      canvas.drawCircle(Offset(jx, laneY), 8.5, Paint()..color = onBrand);
      canvas.drawCircle(Offset(jx, laneY), 8.5, Paint()
        ..color = brand
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5);
      _masjid(canvas, Offset(jx, laneY), 11.5, brand);
    }

    // Two rows of times: starts in full and ends dimmer (where an end isn't the next prayer's start);
    // under them each jamaat after the masjid glyph, so it never relies on the colour alone. A label that
    // would touch the one before is nudged along, never on top of it.
    final row1 = laneY + laneH + 4, row2 = row1 + rowH + 2;
    final starts = {for (final m in marks.where((m) => m.isPrayer)) m.start};
    final times = <(DateTime, TextPainter)>[
      for (final m in marks.where((m) => m.isPrayer)) ...[
        (m.start, _text(fmtTime(m.start), label.copyWith(color: onBrand, fontWeight: FontWeight.w600))),
        if (!starts.contains(m.end)) (m.end, _text(fmtTime(m.end), label.copyWith(color: onBrand2))),
      ],
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    // In the strip's view the times stay inside its edges, as the strip's own do.
    double fit(double at, double wid) {
      final lx = at - wid / 2;
      return zoomed || at < -0.5 || at > w + 0.5 ? lx : lx.clamp(0.0, math.max(0.0, w - wid));
    }
    var last = double.negativeInfinity;
    for (final (t, tp) in times) {
      var lx = fit(x(t), tp.width);
      if (lx < last + 4) lx = last + 4;
      last = lx + tp.width;
      if (lx > w + b || last < -b) continue;
      tp.paint(canvas, Offset(lx, row1));
    }
    last = double.negativeInfinity;
    for (final m in marks.where((m) => m.jamaat != null)) {
      final tp = _text(fmtTime(m.jamaat!), label.copyWith(color: jamaat, fontWeight: FontWeight.w500));
      final glyph = rowH * 0.8;
      final wid = glyph + 3 + tp.width;
      var lx = fit(x(m.jamaat!), wid);
      if (lx < last + 6) lx = last + 6;
      last = lx + wid;
      if (lx > w + b || last < -b) continue;
      _masjid(canvas, Offset(lx + glyph / 2, row2 + rowH / 2), glyph, jamaat);
      tp.paint(canvas, Offset(lx + glyph + 3, row2));
    }

    // Now: the sun while it is up (or in twilight), the moon in its real phase once the sun is 6° down.
    final alt = _alt(now);
    final cx = x(now), cy = y(alt);
    canvas.drawLine(Offset(cx, cy), Offset(cx, laneY + laneH), Paint()
      ..color = onBrand.withValues(alpha: 0.5)
      ..strokeWidth = 1.5);
    if (alt > -6) {
      canvas.drawCircle(Offset(cx, cy), 8, Paint()..color = sun);
      canvas.drawCircle(Offset(cx, cy), 8, Paint()
        ..color = brand
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
    } else {
      paintMoon(canvas, Offset(cx, cy), 9, MoonPhase.at(now.toUtc()), lit: onBrand, dark: Color.lerp(brand, onBrand, 0.28)!, ring: brand);
    }

    // Fade both edges into the header.
    for (final (from, to) in [(-b, -b + 24), (w + b, w + b - 24)]) {
      final r = Rect.fromLTRB(math.min(from, to), bounds.top, math.max(from, to), bounds.bottom);
      canvas.drawRect(
        r,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = LinearGradient(colors: [const Color(0x00000000), const Color(0xFF000000)])
              .createShader(Rect.fromLTRB(from, 0, to, 1)),
      );
    }
    canvas.restore();
  }

  TextPainter _text(String s, TextStyle style) => TextPainter(
        text: TextSpan(text: s, style: style.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
        textDirection: TextDirection.ltr,
        textScaler: textScaler,
        maxLines: 1,
      )..layout();

  static void _masjid(Canvas canvas, Offset centre, double size, Color colour) {
    canvas.save();
    canvas.translate(centre.dx - size / 2, centre.dy - size / 2);
    canvas.scale(size / 24);
    canvas.drawPath(masjidPath(), Paint()..color = colour);
    canvas.restore();
  }

  static void _dashedRRect(Canvas canvas, RRect r, Color colour) {
    final paint = Paint()
      ..color = colour
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final metric in (Path()..addRRect(r)).computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 6) {
        canvas.drawPath(metric.extractPath(d, math.min(d + 3, metric.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_SkyPainter old) => true;
}

/// The moon at [phase]: a disc with its lit part, waxing lit on the right (as seen from the north).
void paintMoon(Canvas canvas, Offset c, double r, MoonPhase phase, {required Color lit, required Color dark, required Color ring}) {
  canvas.drawCircle(c, r + 1.5, Paint()..color = ring);
  canvas.drawCircle(c, r, Paint()..color = dark);
  final p = phase.elongation / 360;
  final rx = r * math.cos(2 * math.pi * p).abs();
  final waxing = phase.waxing;
  final crescent = p < 0.25 || p > 0.75;
  final top = Offset(c.dx, c.dy - r), bottom = Offset(c.dx, c.dy + r);
  final path = Path()
    ..moveTo(top.dx, top.dy)
    ..arcToPoint(bottom, radius: Radius.circular(r), clockwise: waxing)
    ..arcToPoint(top, radius: Radius.elliptical(math.max(rx, 0.01), r), clockwise: waxing ? !crescent : crescent)
    ..close();
  canvas.drawPath(path, Paint()..color = lit);
}
