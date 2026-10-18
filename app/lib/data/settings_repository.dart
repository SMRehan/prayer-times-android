import 'dart:convert';

import '../core/alerts/alert_settings.dart';
import '../core/engine/day_times.dart';
import '../core/engine/hijri.dart';
import '../core/engine/jamaat.dart';
import '../core/engine/rules.dart';
import '../ui/format.dart';
import '../ui/theme/app_theme.dart';
import 'db/app_db.dart';

/// How the home-screen widgets look (Widget setup board).
enum WidgetLook { app, light, dark, clear }

/// Hijri calendars the app can follow.
enum HijriSource { pakistan, calculated }

/// How prayer names are written.
enum PrayerNameScript { urdu, english }

/// The settings milestones 1 and 2 use. Unknown or missing keys fall back
/// to the defaults, so older databases keep working.
class AppSettings {
  const AppSettings({
    this.theme = AppThemeName.classic,
    this.school = School.hanafi,
    this.names = PrayerNameScript.urdu,
    this.urduInterface = false,
    this.adhanOn = true,
    this.autoSilentOn = true,
    this.alerts = const AlertSettings(),
    this.silent = const SilentSettings(),
    this.place = Place.karachi,
    this.jamaat = JamaatSchedule.demo,
    this.ruleOverrides = const {},
    this.savedPlaces = const [],
    this.autoLocation = false,
    this.hijriSource = HijriSource.pakistan,
    this.hijriAdjust = 0,
    this.hijriAtMaghrib = true,
    this.onboarded = true,
    this.extras = defaultExtras,
    this.jamaatColumn = true,
    this.endingTimes = true,
    this.tomorrowFajr = true,
    this.urduDigits = false,
    this.clock24 = false,
    this.widgetLook = WidgetLook.app,
    this.widgetHijri = true,
  });

  /// Times that are not prayers, shown on Today by default (TimesShown board).
  static const defaultExtras = ['imsak', 'sunrise', 'duha', 'midnight', 'qiyam'];

  final AppThemeName theme;
  final School school;
  final PrayerNameScript names;
  final bool urduInterface;
  final bool adhanOn;
  final bool autoSilentOn;
  final AlertSettings alerts;
  final SilentSettings silent;

  /// Where times are computed for (Locations).
  final Place place;

  /// The masjid's jamaat rules (Jamaat).
  final JamaatSchedule jamaat;

  /// Single rules changed from the school's default (Rules for each prayer).
  final Map<String, Object?> ruleOverrides;

  /// Other places the user keeps (Locations › Saved).
  final List<Place> savedPlaces;

  /// Move the times to where the phone is when the app opens.
  final bool autoLocation;

  /// Which Hijri calendar to follow, and a manual shift of −2 to +2 days.
  final HijriSource hijriSource;
  final int hijriAdjust;

  /// The Hijri day begins at sunset.
  final bool hijriAtMaghrib;

  /// Setup finished. A new install (no stored value) starts on Welcome.
  final bool onboarded;

  /// Times shown: extra times by TimeKey name, the jamaat and ending
  /// columns, and tomorrow's Fajr after Isha.
  final List<String> extras;
  final bool jamaatColumn;
  final bool endingTimes;
  final bool tomorrowFajr;

  /// Language and numbers: Urdu digits (۳:۵۵) and the 24-hour clock.
  final bool urduDigits;
  final bool clock24;

  /// Home-screen widgets: look and whether they show the Hijri date.
  final WidgetLook widgetLook;
  final bool widgetHijri;

  TimeFormat get timeFormat => TimeFormat(h24: clock24, urduDigits: urduDigits, urduDayParts: urduInterface && !clock24);

  HijriCalendar get hijri => switch (hijriSource) {
        HijriSource.pakistan => PakistanHijri(adjustDays: hijriAdjust),
        HijriSource.calculated => CalculatedHijri(adjustDays: hijriAdjust),
      };

  PrayerRules get rules => PrayerRules.forSchool(school).withOverrides(ruleOverrides);

  static T _enum<T extends Enum>(List<T> values, Object? raw, T fallback) =>
      values.where((v) => v.name == raw).firstOrNull ?? fallback;

  factory AppSettings.fromMap(Map<String, Object?> m) {
    const d = AppSettings();
    return AppSettings(
      theme: _enum(AppThemeName.values, m['theme'], d.theme),
      school: _enum(School.values, m['school'], d.school),
      names: _enum(PrayerNameScript.values, m['names'], d.names),
      urduInterface: m['urduInterface'] as bool? ?? d.urduInterface,
      adhanOn: m['adhanOn'] as bool? ?? d.adhanOn,
      autoSilentOn: m['autoSilentOn'] as bool? ?? d.autoSilentOn,
      alerts: AlertSettings.fromJson(m['alerts']),
      silent: SilentSettings.fromJson(m['silent']),
      place: Place.fromJson(m['place']),
      jamaat: JamaatSchedule.fromJson(m['jamaat']),
      ruleOverrides: (m['rules'] as Map?)?.cast<String, Object?>() ?? const {},
      savedPlaces: [
        for (final p in (m['places'] as List? ?? const [])) Place.fromJson(p),
      ],
      autoLocation: m['autoLocation'] as bool? ?? d.autoLocation,
      hijriSource: _enum(HijriSource.values, m['hijriSource'], d.hijriSource),
      hijriAdjust: (m['hijriAdjust'] as num? ?? 0).toInt().clamp(-2, 2),
      hijriAtMaghrib: m['hijriAtMaghrib'] as bool? ?? d.hijriAtMaghrib,
      onboarded: m['onboarded'] as bool? ?? false,
      extras: (m['extras'] as List?)?.whereType<String>().toList() ?? defaultExtras,
      jamaatColumn: m['jamaatColumn'] as bool? ?? d.jamaatColumn,
      endingTimes: m['endingTimes'] as bool? ?? d.endingTimes,
      tomorrowFajr: m['tomorrowFajr'] as bool? ?? d.tomorrowFajr,
      urduDigits: m['urduDigits'] as bool? ?? d.urduDigits,
      clock24: m['clock24'] as bool? ?? d.clock24,
      widgetLook: _enum(WidgetLook.values, m['widgetLook'], d.widgetLook),
      widgetHijri: m['widgetHijri'] as bool? ?? d.widgetHijri,
    );
  }
}

class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  Future<AppSettings> read() async {
    final rows = await _db.select(_db.settings).get();
    return AppSettings.fromMap({for (final r in rows) r.key: jsonDecode(r.value)});
  }

  Stream<AppSettings> watch() {
    return _db.select(_db.settings).watch().map((rows) {
      final m = {for (final r in rows) r.key: jsonDecode(r.value)};
      return AppSettings.fromMap(m);
    });
  }

  Future<void> set(String key, Object value) {
    final stored = switch (value) {
      Enum() => value.name,
      AlertSettings() => value.toJson(),
      SilentSettings() => value.toJson(),
      Place() => value.toJson(),
      List<Place>() => [for (final p in value) p.toJson()],
      JamaatSchedule() => value.toJson(),
      _ => value,
    };
    return _db.into(_db.settings).insertOnConflictUpdate(
          SettingsCompanion.insert(
            key: key,
            value: jsonEncode(stored),
            updatedAt: DateTime.now().millisecondsSinceEpoch,
          ),
        );
  }
}
