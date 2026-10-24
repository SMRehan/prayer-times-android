import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/engine/moon.dart';
import 'package:prayertimes/core/engine/solar.dart';

void main() {
  test('next new moon after 9 Oct 2026 is 10 Oct 2026 about 15:50 UTC (Sky board: 08:50 PM PKT)', () {
    final n = nextNewMoon(DateTime.utc(2026, 10, 9, 10));
    expect(n.difference(DateTime.utc(2026, 10, 10, 15, 50)).inMinutes.abs(), lessThan(90));
  });

  test('9 Oct 2026, 03:48 PM PKT: waning crescent about 2% lit', () {
    final p = MoonPhase.at(DateTime.utc(2026, 10, 9, 10, 48));
    expect(p.waxing, isFalse);
    expect(p.illumination, closeTo(0.02, 0.02));
  });

  test('full moon 26 Oct 2026 is nearly fully lit', () {
    expect(MoonPhase.at(DateTime.utc(2026, 10, 26, 4)).illumination, greaterThan(0.97));
  });

  test('sun altitude in Karachi at solar noon 9 Oct 2026 is about 59°', () {
    // 90 − 24.86 + (−6.3) ≈ 58.8
    expect(sunAltitude(DateTime.utc(2026, 10, 9, 7, 19), 24.8607, 67.0011), closeTo(58.8, 0.5));
  });
}
