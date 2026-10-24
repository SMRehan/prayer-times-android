import 'dart:math' as math;

/// Bearing to the Kaaba from north, clockwise, in degrees (great circle).
double qiblaBearing(double latitude, double longitude) {
  const kaabaLat = 21.4225 * math.pi / 180;
  const kaabaLng = 39.8262 * math.pi / 180;
  final lat = latitude * math.pi / 180;
  final dLng = kaabaLng - longitude * math.pi / 180;
  final y = math.sin(dLng);
  final x = math.cos(lat) * math.tan(kaabaLat) - math.sin(lat) * math.cos(dLng);
  return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
}

/// Signed turn from the way the phone points to the Qibla, in degrees:
/// negative means turn left, positive turn right, within -180 to 180.
double qiblaTurn(double qibla, double heading) => ((qibla - heading + 540) % 360) - 180;

/// Knows when the phone starts facing the Qibla, so the haptic fires once
/// per alignment. It enters within [enter] degrees and only lets go beyond
/// [exit], so a wobble at the edge does not buzz again and again.
class QiblaAlignment {
  QiblaAlignment({this.enter = 3, this.exit = 6});

  final double enter;
  final double exit;
  bool _aligned = false;

  bool get aligned => _aligned;

  /// Feed it the turn from [qiblaTurn] (null when there is no heading).
  /// Returns true only on the reading that starts an alignment.
  bool update(double? turn) {
    if (turn == null) {
      _aligned = false;
      return false;
    }
    final was = _aligned;
    _aligned = _aligned ? turn.abs() <= exit : turn.abs() <= enter;
    return _aligned && !was;
  }
}
