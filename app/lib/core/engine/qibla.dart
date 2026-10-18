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
