import 'dart:math' as math;

/// The moon's phase at an instant (low precision, about an hour for new
/// moon times; enough for "about 8:50 PM").
class MoonPhase {
  const MoonPhase({required this.elongation});

  /// Moon's ecliptic longitude minus the sun's, 0 to 360: 0 new, 180 full.
  final double elongation;

  /// Lit fraction, 0 to 1.
  double get illumination => (1 - math.cos(elongation * math.pi / 180)) / 2;

  bool get waxing => elongation < 180;

  /// Days since the last new moon.
  double get age => elongation / 360 * 29.530588;

  factory MoonPhase.at(DateTime utc) => MoonPhase(elongation: moonElongation(utc));
}

double _norm(double d) => (d % 360 + 360) % 360;

/// Elongation of the moon from the sun in degrees, 0 to 360.
double moonElongation(DateTime utc) {
  final d = utc.millisecondsSinceEpoch / 86400000 + 2440587.5 - 2451545.0;
  double s(double deg) => math.sin(deg * math.pi / 180);
  final ms = 357.529 + 0.98560028 * d;
  final sun = 280.459 + 0.98564736 * d + 1.915 * s(ms) + 0.020 * s(2 * ms);
  final l = 218.316 + 13.176396 * d;
  final m = 134.963 + 13.064993 * d;
  final f = 93.272 + 13.229350 * d;
  final dd = 297.850 + 12.190749 * d;
  final moon = l +
      6.289 * s(m) +
      1.274 * s(2 * dd - m) +
      0.658 * s(2 * dd) +
      0.214 * s(2 * m) -
      0.186 * s(ms) -
      0.114 * s(2 * f);
  return _norm(moon - sun);
}

/// The next new moon after [utc].
DateTime nextNewMoon(DateTime utc) {
  var a = utc;
  var prev = moonElongation(a);
  for (var i = 0; i < 31 * 4; i++) {
    final b = a.add(const Duration(hours: 6));
    final e = moonElongation(b);
    if (e < prev) {
      // Wrapped past 360: bisect between a and b.
      var lo = a, hi = b;
      for (var k = 0; k < 20; k++) {
        final mid = lo.add(hi.difference(lo) ~/ 2);
        if (moonElongation(mid) > 180) {
          lo = mid;
        } else {
          hi = mid;
        }
      }
      return hi;
    }
    a = b;
    prev = e;
  }
  return a;
}
