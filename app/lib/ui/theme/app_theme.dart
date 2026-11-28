import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tokens.g.dart';

export 'tokens.g.dart';

/// The five themes (DESIGN.md §3.2).
enum AppThemeName {
  classic,
  white,
  dynamic,
  night,
  black;

  AppPalette get palette => palettes[name]!;
}

/// Gives widgets the semantic tokens: `context.c.brand`.
class AppColors extends ThemeExtension<AppColors> {
  const AppColors(this.p);

  final AppPalette p;

  @override
  AppColors copyWith({AppPalette? p}) => AppColors(p ?? this.p);

  // Themes cross-fade over 150ms (DESIGN.md §6) through AnimatedTheme.
  @override
  AppColors lerp(AppColors? other, double t) => other == null ? this : AppColors(AppPalette.lerp(p, other.p, t));
}

extension AppColorsX on BuildContext {
  AppPalette get c => Theme.of(this).extension<AppColors>()!.p;
}

/// Font families bundled in assets/fonts.
abstract final class Fonts {
  static const plex = 'IBMPlexSans';
  static const nastaliq = 'NotoNastaliqUrdu';

  /// Arabic prayer names in the English interface (Naskh keeps Arabic letter shapes; bundled so every
  /// phone, and the render tests, draw the same face).
  static const naskh = 'NotoNaskhArabic';
}

/// The type scale (DESIGN.md §2). Colours are applied by the caller.
abstract final class AppText {
  static const _tabular = [FontFeature.tabularFigures()];

  static const display = TextStyle(
    fontFamily: Fonts.plex,
    fontSize: 28,
    height: 1.1,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.56,
    fontFeatures: _tabular,
  );

  static const title = TextStyle(
    fontFamily: Fonts.plex,
    fontSize: 22,
    height: 1.25,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.22,
  );

  static const body = TextStyle(fontFamily: Fonts.plex, fontSize: 16, height: 1.4, fontWeight: FontWeight.w500);

  static const button = TextStyle(fontFamily: Fonts.plex, fontSize: 16, height: 1.4, fontWeight: FontWeight.w600);

  static const city = TextStyle(fontFamily: Fonts.plex, fontSize: 15, height: 1.4, fontWeight: FontWeight.w500);

  static const time = TextStyle(
    fontFamily: Fonts.plex,
    fontSize: 15,
    height: 1.35,
    fontWeight: FontWeight.w400,
    fontFeatures: _tabular,
  );

  static const secondary = TextStyle(fontFamily: Fonts.plex, fontSize: 13, height: 1.4, fontWeight: FontWeight.w400);

  static const caption = TextStyle(fontFamily: Fonts.plex, fontSize: 12, height: 1.3, fontWeight: FontWeight.w500);

  static const label = TextStyle(fontFamily: Fonts.plex, fontSize: 12, height: 1.4, fontWeight: FontWeight.w400);

  /// Urdu prayer name in the Today header.
  static const urduHero = TextStyle(fontFamily: Fonts.nastaliq, fontSize: 34, height: 2.2, fontWeight: FontWeight.w600);

  /// Urdu prayer name in lists (16 for times that are not prayers).
  static const urduList = TextStyle(fontFamily: Fonts.nastaliq, fontSize: 20, height: 2.0, fontWeight: FontWeight.w400);

  /// Urdu interface text.
  static const urduUi = TextStyle(fontFamily: Fonts.nastaliq, fontSize: 15, height: 2.0, fontWeight: FontWeight.w400);
}

/// The type scale for the current interface language. In Urdu, interface
/// text is Noto Nastaliq at 15px or more with line height 2.0 or more
/// (DESIGN.md §2); times and the display figure stay in IBM Plex Sans for
/// their digits.
class AppType {
  const AppType._(this.display, this.title, this.body, this.button, this.city, this.time, this.secondary,
      this.caption, this.label);

  final TextStyle display, title, body, button, city, time, secondary, caption, label;

  /// Arabic prayer names inside English text fall back to the bundled Noto Naskh Arabic: Nastaliq
  /// would give Arabic letters their Urdu shapes (ه drawn as ھ).
  static final latin = AppType._(_fb(AppText.display), _fb(AppText.title), _fb(AppText.body), _fb(AppText.button),
      _fb(AppText.city), _fb(AppText.time), _fb(AppText.secondary), _fb(AppText.caption), _fb(AppText.label));

  static TextStyle _fb(TextStyle s) => s.copyWith(fontFamilyFallback: const [Fonts.naskh]);

  static final urdu = AppType._(_fb(AppText.display), _ur(AppText.title), _ur(AppText.body), _ur(AppText.button),
      _ur(AppText.city), _fb(AppText.time), _ur(AppText.secondary), _ur(AppText.caption), _ur(AppText.label));

  static TextStyle _ur(TextStyle s) => s.copyWith(
        fontFamily: Fonts.nastaliq,
        fontFamilyFallback: const [Fonts.plex],
        fontSize: s.fontSize! < 15 ? 15 : s.fontSize,
        height: s.height! < 2.0 ? 2.0 : s.height,
        fontWeight: s.fontWeight == FontWeight.w600 ? FontWeight.w600 : FontWeight.w400,
        letterSpacing: 0,
      );
}

extension AppTypeContext on BuildContext {
  bool get _urduUi => Localizations.maybeLocaleOf(this)?.languageCode == 'ur';

  /// A prayer name in Arabic script, from one of the Urdu name styles: Nastaliq in the Urdu interface;
  /// with Arabic names in the English interface, the bundled Noto Naskh Arabic, so the letters keep
  /// their Arabic shapes (Nastaliq draws ظهر as ظھر).
  TextStyle names(TextStyle urdu) => _urduUi
      ? urdu
      : urdu.copyWith(fontFamily: Fonts.plex, fontFamilyFallback: const [Fonts.naskh], height: 1.5, fontSize: urdu.fontSize! * 0.95);

  /// The locale for a prayer name, so the system picks the matching Arabic-script face.
  Locale get nameLocale => _urduUi ? const Locale('ur') : const Locale('ar');

  /// The type scale for this context's language.
  AppType get type => Localizations.maybeLocaleOf(this)?.languageCode == 'ur' ? AppType.urdu : AppType.latin;
}

/// Motion tokens (DESIGN.md §6).
abstract final class Motion {
  static const feedback = Duration(milliseconds: 150);
  static const move = Duration(milliseconds: 300);
  static const rare = Duration(milliseconds: 500);
  static const enter = Cubic(0.16, 1, 0.3, 1);
  static const mark = Cubic(0.23, 1, 0.32, 1);

  /// True when the system asks for no animations.
  static bool reduced(BuildContext context) => MediaQuery.disableAnimationsOf(context);
}

ThemeData buildTheme(AppPalette p) {
  final brightness = p.isDark ? Brightness.dark : Brightness.light;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: p.brand,
    onPrimary: p.onBrand,
    secondary: p.jamaat,
    onSecondary: p.onJamaat,
    error: p.danger,
    onError: p.bg,
    surface: p.bg,
    onSurface: p.ink,
    onSurfaceVariant: p.ink2,
    outline: p.line,
    surfaceContainerHighest: p.sunken,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.bg,
    fontFamily: Fonts.plex,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    textTheme: const TextTheme(
      bodyLarge: AppText.body,
      bodyMedium: AppText.secondary,
      titleLarge: AppText.title,
      labelSmall: AppText.caption,
    ).apply(bodyColor: p.ink, displayColor: p.ink),
    extensions: [AppColors(p)],
  );
}

/// Status and navigation bar icons that read on the given background.
SystemUiOverlayStyle overlayFor(Color background) {
  final dark = ThemeData.estimateBrightnessForColor(background) == Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarContrastEnforced: false,
    statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
    statusBarBrightness: dark ? Brightness.dark : Brightness.light,
    systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
  );
}
