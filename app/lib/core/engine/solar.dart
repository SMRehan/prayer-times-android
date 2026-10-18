import 'dart:math' as math;

/// Sun events for one civil date at one place, as UTC instants with
/// sub-second precision.
///
/// Uses the NOAA/Meeus low-precision solar position (about 0.01°) and
/// recomputes the sun's declination and the equation of time at each
/// event, iterating until it settles. This matches an ephemeris to within
/// a few seconds; the adhan package takes the declination at 0h UT and runs
/// up to 40 s early for Asr, which flips some minutes (see
/// test/core/engine/day_times_test.dart).
class SolarDay {
  SolarDay(int year, int month, int day, this.latitude, this.longitude)
      : _dayUtc = DateTime.utc(year, month, day);

  final double latitude;
  final double longitude;
  final DateTime _dayUtc;

  /// Altitude of the sun's upper limb at sunrise and sunset, with refraction.
  static const horizon = -0.833;

  DateTime? _transit;

  /// Solar noon: the sun at its highest point.
  DateTime get transit {
    if (_transit != null) return _transit!;
    var t = _dayUtc.add(const Duration(hours: 12));
    for (var i = 0; i < 3; i++) {
      t = _noonNear(t);
    }
    return _transit = t;
  }

  DateTime get sunrise => _event(horizon, evening: false)!;

  DateTime get sunset => _event(horizon, evening: true)!;

  /// When the sun is [degreesBelow] below the horizon, before noon.
  /// Null when it never gets that low (high latitudes in summer).
  DateTime? morningTwilight(double degreesBelow) => _event(-degreesBelow, evening: false);

  /// When the sun is [degreesBelow] below the horizon, after noon.
  DateTime? eveningTwilight(double degreesBelow) => _event(-degreesBelow, evening: true);

  /// Asr: when an object's shadow is [lengths] times its height plus its
  /// shadow at noon (1 for Shafi'i, Maliki, Hanbali, Ja'fari; 2 for Hanafi).
  DateTime asr(int lengths) {
    final noonDec = _SunPosition.at(transit).declination;
    final zenith = (latitude - noonDec).abs() * math.pi / 180;
    final altitude = math.atan(1 / (lengths + math.tan(zenith))) * 180 / math.pi;
    return _event(altitude, evening: true)!;
  }

  DateTime _noonNear(DateTime t) {
    final eot = _SunPosition.at(t).equationOfTime;
    final minutes = 720 - 4 * longitude - eot;
    return _dayUtc.add(Duration(microseconds: (minutes * 60e6).round()));
  }

  DateTime? _event(double altitude, {required bool evening}) {
    var t = transit;
    final phi = latitude * math.pi / 180;
    final sinAlt = math.sin(altitude * math.pi / 180);
    for (var i = 0; i < 4; i++) {
      final dec = _SunPosition.at(t).declination * math.pi / 180;
      final cosH = (sinAlt - math.sin(phi) * math.sin(dec)) / (math.cos(phi) * math.cos(dec));
      if (cosH < -1 || cosH > 1) return null;
      final hourAngle = math.acos(cosH) * 180 / math.pi;
      final minutes = 4 * hourAngle * (evening ? 1 : -1);
      t = _noonNear(t).add(Duration(microseconds: (minutes * 60e6).round()));
    }
    return t;
  }
}

/// The sun's altitude in degrees at [utc] for a place (no refraction).
double sunAltitude(DateTime utc, double latitude, double longitude) {
  final pos = _SunPosition.at(utc);
  final minutes = utc.hour * 60 + utc.minute + utc.second / 60;
  final solarTime = minutes + pos.equationOfTime + 4 * longitude;
  final hourAngle = (solarTime / 4 - 180) * math.pi / 180;
  final phi = latitude * math.pi / 180;
  final dec = pos.declination * math.pi / 180;
  final sinAlt = math.sin(phi) * math.sin(dec) + math.cos(phi) * math.cos(dec) * math.cos(hourAngle);
  return math.asin(sinAlt.clamp(-1.0, 1.0)) * 180 / math.pi;
}

/// Apparent solar declination (degrees) and equation of time (minutes).
class _SunPosition {
  const _SunPosition(this.declination, this.equationOfTime);

  factory _SunPosition.at(DateTime utc) {
    final jd = utc.millisecondsSinceEpoch / 86400000 + 2440587.5;
    final t = (jd - 2451545.0) / 36525;
    double rad(double d) => d * math.pi / 180;
    double deg(double r) => r * 180 / math.pi;

    final l0 = (280.46646 + t * (36000.76983 + 0.0003032 * t)) % 360;
    final m = 357.52911 + t * (35999.05029 - 0.0001537 * t);
    final e = 0.016708634 - t * (0.000042037 + 0.0000001267 * t);
    final mr = rad(m);
    final c = (1.914602 - t * (0.004817 + 0.000014 * t)) * math.sin(mr) +
        (0.019993 - 0.000101 * t) * math.sin(2 * mr) +
        0.000289 * math.sin(3 * mr);
    final omega = rad(125.04 - 1934.136 * t);
    final lambda = l0 + c - 0.00569 - 0.00478 * math.sin(omega);
    final eps0 = 23 + (26 + (21.448 - t * (46.815 + t * (0.00059 - t * 0.001813))) / 60) / 60;
    final eps = eps0 + 0.00256 * math.cos(omega);
    final dec = deg(math.asin(math.sin(rad(eps)) * math.sin(rad(lambda))));

    final y = math.pow(math.tan(rad(eps / 2)), 2).toDouble();
    final l0r = rad(l0);
    final eot = 4 *
        deg(y * math.sin(2 * l0r) -
            2 * e * math.sin(mr) +
            4 * e * y * math.sin(mr) * math.cos(2 * l0r) -
            0.5 * y * y * math.sin(4 * l0r) -
            1.25 * e * e * math.sin(2 * mr));
    return _SunPosition(dec, eot);
  }

  final double declination;
  final double equationOfTime;
}
