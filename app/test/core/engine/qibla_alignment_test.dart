import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/engine/qibla.dart';

void main() {
  test('turn is signed and wraps through north', () {
    expect(qiblaTurn(268, 205), closeTo(63, 1e-9));
    expect(qiblaTurn(268, 330), closeTo(-62, 1e-9));
    expect(qiblaTurn(5, 355), closeTo(10, 1e-9));
    expect(qiblaTurn(355, 5), closeTo(-10, 1e-9));
  });

  test('fires once on entering, not while holding, and again after leaving', () {
    final a = QiblaAlignment();
    expect(a.update(20), isFalse);
    expect(a.update(2.9), isTrue);
    expect(a.aligned, isTrue);
    expect(a.update(1), isFalse);
    expect(a.update(-0.5), isFalse);
    expect(a.update(8), isFalse);
    expect(a.aligned, isFalse);
    expect(a.update(2), isTrue);
  });

  test('a wobble between 3 and 6 degrees does not buzz again', () {
    final a = QiblaAlignment();
    expect(a.update(1), isTrue);
    for (final t in [4.0, 5.5, -4.0, 3.2, 5.9]) {
      expect(a.update(t), isFalse);
      expect(a.aligned, isTrue);
    }
    expect(a.update(6.1), isFalse);
    expect(a.aligned, isFalse);
    // 4 degrees is outside the entering band
    expect(a.update(4), isFalse);
    expect(a.aligned, isFalse);
  });

  test('losing the heading lets go', () {
    final a = QiblaAlignment();
    a.update(0);
    expect(a.update(null), isFalse);
    expect(a.aligned, isFalse);
    expect(a.update(0), isTrue);
  });
}
