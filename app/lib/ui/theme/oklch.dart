import 'dart:math' as math;

/// Converts CSS `oklch(L% C H)` colours to 8-bit sRGB.
///
/// Pure Dart (no `dart:ui`) so the token generator in `tool/` can use it.
class Oklch {
  /// Lightness 0–1, chroma, hue in degrees, alpha 0–1.
  const Oklch(this.l, this.c, this.h, [this.alpha = 1]);

  final double l;
  final double c;
  final double h;
  final double alpha;

  static final RegExp _pattern = RegExp(
    r'^oklch\(\s*([\d.]+)%\s+([\d.]+)\s+([\d.]+)\s*(?:/\s*([\d.]+%?))?\s*\)$',
  );

  /// Parses `oklch(33% 0.035 175)` or `oklch(33% 0.035 175 / 0.5)`.
  factory Oklch.parse(String css) {
    final m = _pattern.firstMatch(css.trim());
    if (m == null) {
      throw FormatException('Not an oklch() colour: $css');
    }
    var alpha = 1.0;
    final a = m.group(4);
    if (a != null) {
      alpha = a.endsWith('%')
          ? double.parse(a.substring(0, a.length - 1)) / 100
          : double.parse(a);
    }
    return Oklch(
      double.parse(m.group(1)!) / 100,
      double.parse(m.group(2)!),
      double.parse(m.group(3)!),
      alpha,
    );
  }

  /// Returns 0xAARRGGBB, clipping out-of-gamut channels.
  int toArgb() {
    final hr = h * math.pi / 180;
    final a = c * math.cos(hr);
    final b = c * math.sin(hr);

    final l_ = l + 0.3963377774 * a + 0.2158037573 * b;
    final m_ = l - 0.1055613458 * a - 0.0638541728 * b;
    final s_ = l - 0.0894841775 * a - 1.2914855480 * b;
    final lc = l_ * l_ * l_;
    final mc = m_ * m_ * m_;
    final sc = s_ * s_ * s_;

    final r = 4.0767416621 * lc - 3.3077115913 * mc + 0.2309699292 * sc;
    final g = -1.2684380046 * lc + 2.6097574011 * mc - 0.3413193965 * sc;
    final bl = -0.0041960863 * lc - 0.7034186147 * mc + 1.7076147010 * sc;

    int channel(double x) {
      final v = x <= 0.0031308 ? 12.92 * x : 1.055 * math.pow(x, 1 / 2.4) - 0.055;
      return (v.clamp(0.0, 1.0) * 255).round();
    }

    final alpha8 = (alpha.clamp(0.0, 1.0) * 255).round();
    return (alpha8 << 24) | (channel(r) << 16) | (channel(g) << 8) | channel(bl);
  }
}

/// WCAG 2.1 contrast ratio between two 0xAARRGGBB colours (alpha ignored).
double contrastRatio(int a, int b) {
  double lum(int argb) {
    double lin(int c8) {
      final c = c8 / 255;
      return c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
    }

    return 0.2126 * lin((argb >> 16) & 0xff) +
        0.7152 * lin((argb >> 8) & 0xff) +
        0.0722 * lin(argb & 0xff);
  }

  final la = lum(a);
  final lb = lum(b);
  final hi = math.max(la, lb);
  final lo = math.min(la, lb);
  return (hi + 0.05) / (lo + 0.05);
}
