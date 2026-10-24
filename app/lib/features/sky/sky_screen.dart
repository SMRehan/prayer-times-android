import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../app/providers.dart';
import '../../core/engine/day_times.dart';
import '../../core/tracker/tracker.dart';
import '../../core/engine/moon.dart';
import '../../core/engine/prayer.dart';
import '../../core/engine/solar.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/format.dart';
import '../../ui/theme/app_theme.dart';
import '../shell/simple_screens.dart';

String phaseName(L l, MoonPhase p) {
  final e = p.elongation;
  if (e < 10 || e > 350) return l.phaseNew;
  if (e < 80) return l.phaseWaxingCrescent;
  if (e < 100) return l.phaseFirstQuarter;
  if (e < 170) return l.phaseWaxingGibbous;
  if (e < 190) return l.phaseFull;
  if (e < 260) return l.phaseWaningGibbous;
  if (e < 280) return l.phaseLastQuarter;
  return l.phaseWaningCrescent;
}

/// Sun and moon (Sky board): the sun's path with the prayer times on it,
/// shadow length, the moon's phase and the next new moon, and daylight.
class SkyScreen extends ConsumerWidget {
  const SkyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final c = context.c;
    final locale = Localizations.localeOf(context).languageCode;
    final place = ref.watch(placeProvider);
    final date = ref.watch(todayDateProvider);
    final now = ref.watch(nowProvider).value ?? ref.watch(clockProvider).now();
    final day = ref.watch(dayTimesProvider(date));
    final weekAgo = ref.watch(dayTimesProvider(date.addDays(-7)));
    final alt = sunAltitude(now.toUtc(), place.latitude, place.longitude);
    final moon = MoonPhase.at(now.toUtc());
    final newMoon = tz.TZDateTime.from(nextNewMoon(now.toUtc()), place.location);
    final rise = day[TimeKey.sunrise];
    final length = day.sunset.difference(rise);
    final lengthWeekAgo = weekAgo.sunset.difference(weekAgo[TimeKey.sunrise]);
    final diff = length - lengthWeekAgo;
    final newMoonDay = CivilDate(newMoon.year, newMoon.month, newMoon.day);

    return PageScaffold(title: l.sunAndMoon, back: true, children: [
      Note(l.skyTitle(locale == 'ur' ? place.nameUr : place.name, fmtDayShort(date, locale))),
      SettingsGroup(title: l.sunLabel, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
          child: AspectRatio(
            aspectRatio: 1.7,
            child: CustomPaint(painter: _SunPathPainter(day: day, place: place, now: now, palette: c)),
          ),
        ),
        _Line(label: l.sunLabel, value: alt >= 0 ? l.sunUp('${alt.round()}') : l.sunDown('${(-alt).round()}')),
        _Line(
          label: l.shadowLabel,
          value: alt > 0.5 ? l.shadowTimes((1 / math.tan(alt * math.pi / 180)).toStringAsFixed(1)) : l.shadowNone,
        ),
      ]),
      SettingsGroup(title: l.moonLabel, children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(spacing: 16, children: [
            SizedBox(width: 56, height: 56, child: CustomPaint(painter: MoonPainter(phase: moon, palette: c))),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.moonPhaseLine(phaseName(l, moon), '${(moon.illumination * 100).round()}'),
                    style: context.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w600)),
                Text(
                  l.nextNewMoon(fmtDayShort(newMoonDay, locale), ltr(fmtTime(newMoon))),
                  style: context.type.secondary.copyWith(color: c.ink2),
                ),
              ]),
            ),
          ]),
        ),
      ]),
      _MonthMoons(date: date, place: place),
      SettingsGroup(title: l.daylight, children: [
        _Line(
          label: l.daylightLine(ltr(fmtTime(rise)), ltr(fmtTime(day.sunset)), fmtDuration(l, length)),
          value: diff.isNegative ? l.daylightChange(fmtDuration(l, -diff)) : l.daylightLonger(fmtDuration(l, diff)),
        ),
      ]),
    ]);
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: context.type.body.copyWith(color: context.c.ink)),
          Text(value, style: context.type.secondary.copyWith(color: context.c.ink2)),
        ]),
      );
}

/// The sun's altitude from midnight to midnight, the horizon, the prayer
/// times as dots and the sun now.
class _SunPathPainter extends CustomPainter {
  _SunPathPainter({required this.day, required this.place, required this.now, required this.palette});

  final DayTimes day;
  final Place place;
  final DateTime now;
  final AppPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final c = palette;
    final start = tz.TZDateTime(place.location, day.date.year, day.date.month, day.date.day);
    double altAt(DateTime t) => sunAltitude(t.toUtc(), place.latitude, place.longitude);
    const maxAlt = 90.0, minAlt = -40.0;
    double x(DateTime t) => t.difference(start).inMinutes / 1440 * size.width;
    double y(double a) => (maxAlt - a.clamp(minAlt, maxAlt)) / (maxAlt - minAlt) * size.height;
    final horizon = y(0);

    canvas.drawRect(Rect.fromLTWH(0, horizon, size.width, size.height - horizon), Paint()..color = c.sunken);
    canvas.drawLine(Offset(0, horizon), Offset(size.width, horizon), Paint()
      ..color = c.line
      ..strokeWidth = 1.5);

    final path = Path();
    for (var m = 0; m <= 1440; m += 10) {
      final t = start.add(Duration(minutes: m));
      final p = Offset(x(t), y(altAt(t)));
      m == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path, Paint()
      ..color = c.ink2
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);

    final style = TextStyle(fontFamily: Fonts.plex, fontSize: 10, color: c.ink2, fontWeight: FontWeight.w600);
    for (final k in [TimeKey.fajr, TimeKey.sunrise, TimeKey.dhuhr, TimeKey.asr, TimeKey.maghrib, TimeKey.isha]) {
      final t = day[k];
      final a = altAt(t);
      final p = Offset(x(t), y(a));
      canvas.drawCircle(p, 4, Paint()..color = c.ink);
      final tp = TextPainter(text: TextSpan(text: PrayerNames.en(k, friday: false), style: style), textDirection: TextDirection.ltr)
        ..layout();
      final above = a > 5;
      tp.paint(canvas, Offset((p.dx - tp.width / 2).clamp(0, size.width - tp.width), above ? p.dy - 18 : p.dy + 6));
    }
    if (!now.isBefore(start) && now.isBefore(start.add(const Duration(days: 1)))) {
      final p = Offset(x(now), y(altAt(now)));
      canvas.drawCircle(p, 8, Paint()..color = c.signal);
      canvas.drawCircle(p, 8, Paint()
        ..color = c.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5);
    }
  }

  @override
  bool shouldRepaint(_SunPathPainter old) => old.now != now || old.day != day || old.palette != palette;
}

/// The moon's lit part: a terminator ellipse between two half discs.
class MoonPainter extends CustomPainter {
  MoonPainter({required this.phase, required this.palette});

  final MoonPhase phase;
  final AppPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final c = palette;
    final r = size.shortestSide / 2;
    final center = size.center(Offset.zero);
    canvas.drawCircle(center, r, Paint()..color = c.sunken);
    final k = phase.illumination;
    final rx = r * (1 - 2 * k).abs();
    final lit = Path();
    final rect = Rect.fromCircle(center: center, radius: r);
    // The lit limb is on the right while waxing (northern hemisphere view).
    final right = phase.waxing;
    lit.addArc(rect, -math.pi / 2, right ? math.pi : -math.pi);
    final ellipse = Rect.fromCenter(center: center, width: rx * 2, height: r * 2);
    lit.arcTo(ellipse, math.pi / 2, (k > 0.5) == right ? math.pi : -math.pi, false);
    lit.close();
    // The lit part in the warm accent, so a full moon reads as bright in light and dark themes.
    canvas.drawPath(lit, Paint()..color = c.signal);
    canvas.drawCircle(center, r, Paint()
      ..color = c.line
      ..style = PaintingStyle.stroke);
  }

  @override
  bool shouldRepaint(MoonPainter old) => old.phase.elongation != phase.elongation || old.palette != palette;
}

/// This month's moon (Sky board): each day of the Hijri month with the moon as it looks that evening,
/// today ringed, and the white days (13th to 15th) marked.
class _MonthMoons extends ConsumerWidget {
  const _MonthMoons({required this.date, required this.place});

  final CivilDate date;
  final Place place;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final c = context.c;
    final locale = Localizations.localeOf(context).languageCode;
    final month = hijriMonthOf(date, ref.watch(hijriProvider));
    final length = month.first.daysUntil(month.last) + 1;
    final name = '${locale == 'ur' ? month.hijri.monthUr : month.hijri.monthEn} ${month.hijri.year}';
    return SettingsGroup(title: l.thisMonthsMoon(name), children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
        child: Wrap(
          runSpacing: 6,
          children: [
            for (var i = 0; i < length; i++)
              () {
                final d = month.first.addDays(i);
                // The moon an hour after sunset, when it is looked for.
                final evening = tz.TZDateTime(place.location, d.year, d.month, d.day, 19);
                final phase = MoonPhase.at(evening.toUtc());
                final today = d == date;
                final white = i >= 12 && i <= 14;
                return FractionallySizedBox(
                  widthFactor: 1 / 7,
                  child: Semantics(
                    label: '${i + 1}, ${fmtDayShort(d, locale)}, ${phaseName(l, phase)}${white ? ', ${l.evWhiteDays}' : ''}',
                    excludeSemantics: true,
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color: white ? c.signal.withValues(alpha: 0.22) : null,
                        borderRadius: BorderRadius.circular(10),
                        border: today ? Border.all(color: c.ink, width: 1.5) : null,
                      ),
                      child: Column(spacing: 4, children: [
                        SizedBox(width: 22, height: 22, child: CustomPaint(painter: MoonPainter(phase: phase, palette: c))),
                        Text('${i + 1}',
                            style: context.type.caption.copyWith(
                              color: c.ink,
                              fontWeight: today ? FontWeight.w700 : FontWeight.w500,
                              fontFamily: Fonts.plex,
                            )),
                      ]),
                    ),
                  ),
                );
              }(),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Text(l.whiteDaysNote, style: context.type.secondary.copyWith(color: c.ink2)),
      ),
    ]);
  }
}
