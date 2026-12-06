import 'dart:convert';
import 'dart:ui' show Brightness;

import 'package:drift/drift.dart' show BooleanExpressionOperators;

import '../core/alerts/alert_settings.dart';
import '../core/engine/day_times.dart';
import '../core/engine/hijri.dart';
import '../core/engine/hijri_online.dart';
import '../core/engine/jamaat.dart';
import '../core/engine/rules.dart';
import '../core/reminders/reminder.dart';
import '../core/sync/hlc.dart';
import '../core/tracker/status_list.dart' show MissedBadge;
import '../ui/format.dart';
import '../ui/theme/app_theme.dart';
import 'db/app_db.dart';

/// The Calendar's Year page (TrackerYear board).
enum YearView { months, days, prayers }

/// What a calendar event covers (CalendarEvents board).
enum CalendarSpan { silent, jamaat, whole }

/// How the home-screen widgets look (Widget setup board).
enum WidgetLook { app, light, dark, clear }

/// Hijri calendars the app can follow.
enum HijriSource { pakistan, calculated }

/// How prayer names are written.
/// How prayer names are written. The app's own text is always English (an app
/// language choice is a future feature); only the names change.
enum PrayerNameScript { arabic, english }

/// The settings milestones 1 and 2 use. Unknown or missing keys fall back
/// to the defaults, so older databases keep working.
class AppSettings {
  const AppSettings({
    this.theme = AppThemeName.classic,
    this.school = School.hanafi,
    this.names = PrayerNameScript.arabic,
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
    this.hijriConfirmed = const {},
    this.hijriAtMaghrib = true,
    this.hijriOnline = true,
    this.hijriOnlineStarts = const {},
    this.hijriOnlineAt,
    this.hijriOnlineFrom,
    this.updateCheck = true,
    this.updateLatest,
    this.updateCheckedAt,
    this.updateCheckFailed = false,
    this.onboarded = true,
    this.extras = defaultExtras,
    this.jamaatColumn = true,
    this.endingTimes = true,
    this.tomorrowFajr = true,
    this.todayCompact = false,
    this.urduDigits = false,
    this.clock24 = false,
    this.widgetLook = WidgetLook.app,
    this.widgetHijri = true,
    this.automation = false,
    this.syncOn = false,
    this.syncEmail,
    this.syncLast,
    this.syncDevices = const [],
    this.syncError,
    this.reminders = const [],
    this.calendarOn = false,
    this.calendarId = -1,
    this.calendarSpan = CalendarSpan.silent,
    this.calendarBusy = true,
    this.yearView = YearView.days,
    this.missedBadge = MissedBadge.last7,
    this.followSystem = false,
    this.watchOneTap = true,
    this.watchVibrate = false,
    this.haptics = true,
    this.watchTapBefore = false,
    this.themeLight = AppThemeName.classic,
    this.themeDark = AppThemeName.night,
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

  /// Month starts confirmed by hand while the committee's date wasn't in the app: `"1448-6"` → `"2026-11-12"`.
  final Map<String, String> hijriConfirmed;

  /// The Hijri day begins at sunset.
  final bool hijriAtMaghrib;

  /// Confirm the Pakistani month start online: Daily Jang's header first, the pakistan-hijri list if
  /// Jang can't be read, and "expected" as before when neither works.
  final bool hijriOnline;

  /// Month starts learnt online: `"1448-6"` → `{"starts": "2026-11-12", "from": "jang"}`. Kept on this
  /// device only; each device checks for itself.
  final Map<String, Map<String, String>> hijriOnlineStarts;

  /// The last online check: when, and which source answered (null when neither did).
  final DateTime? hijriOnlineAt;
  final HijriOnlineSource? hijriOnlineFrom;

  /// Look for a new version on GitHub (More › About). Each device checks for itself; nothing is synced.
  final bool updateCheck;

  /// The latest release the last check found, as [AppRelease.toJson], or null when there is none.
  final Map<String, Object?>? updateLatest;

  /// When the last check ran, and whether it failed to reach GitHub.
  final DateTime? updateCheckedAt;
  final bool updateCheckFailed;

  /// [hijriOnlineStarts] as the engine takes them. Bad entries are skipped.
  OnlineStarts get onlineStarts {
    final out = <(int, int), ({CivilDate starts, HijriOnlineSource from})>{};
    final starts = PakistanHijri.parseConfirmed({for (final e in hijriOnlineStarts.entries) e.key: e.value['starts']});
    for (final MapEntry(:key, :value) in starts.entries) {
      final from = _enum(HijriOnlineSource.values, hijriOnlineStarts[PakistanHijri.monthKey(key.$1, key.$2)]?['from'], HijriOnlineSource.jang);
      out[key] = (starts: value, from: from);
    }
    return out;
  }

  /// Setup finished. A new install (no stored value) starts on Welcome.
  final bool onboarded;

  /// Times shown: extra times by TimeKey name, the jamaat and ending
  /// columns, and tomorrow's Fajr after Isha.
  final List<String> extras;
  final bool jamaatColumn;
  final bool endingTimes;
  final bool tomorrowFajr;

  /// Today's header folded to one line, so every prayer fits without scrolling.
  final bool todayCompact;

  /// Language and numbers: Urdu digits (۳:۵۵) and the 24-hour clock.
  final bool urduDigits;
  final bool clock24;

  /// Home-screen widgets: look and whether they show the Hijri date.
  final WidgetLook widgetLook;
  final bool widgetHijri;

  /// Automation hooks (MARK, MARKED, TIMES). Off by default, so no other
  /// app can mark prayers until the user turns it on.
  final bool automation;

  /// Backup and sync: on, the Google account, the last good sync, the
  /// other devices seen then (`name|ISO date`), and the last error.
  final bool syncOn;
  final String? syncEmail;
  final DateTime? syncLast;
  final List<String> syncDevices;
  final String? syncError;

  /// The Reminders tab.
  final List<Reminder> reminders;

  /// Add to calendar, on this device only: the calendar (-1 is a local one
  /// on the phone), what each event covers and whether it shows as busy.
  final bool calendarOn;
  final int calendarId;
  final CalendarSpan calendarSpan;
  final bool calendarBusy;

  /// The Calendar's Year page: months, every day or prayers. Remembered here.
  final YearView yearView;

  /// How far back the Calendar badge, the watch and the list's default range count prayers to make up.
  final MissedBadge missedBadge;

  /// Follow the phone's dark mode: [themeLight] by day, [themeDark] in dark
  /// mode. Off, [theme] is used always.
  final bool followSystem;

  /// The watch's Prayed button marks at once, chosen by the clock, instead of asking.
  final bool watchOneTap;

  /// Watch-local alerts: vibrate at the adhan, tap ten minutes before jamaat. Off, since the watch mirrors the phone.
  final bool watchVibrate;

  /// A short vibration on taps, switches and marks.
  final bool haptics;
  final bool watchTapBefore;
  final AppThemeName themeLight;
  final AppThemeName themeDark;

  /// The theme to draw now, given the phone's brightness.
  AppThemeName effectiveTheme(Brightness brightness) =>
      !followSystem ? theme : (brightness == Brightness.dark ? themeDark : themeLight);

  TimeFormat get timeFormat => TimeFormat(h24: clock24, urduDigits: urduDigits, urduDayParts: urduInterface && !clock24);

  HijriCalendar get hijri => switch (hijriSource) {
        HijriSource.pakistan => PakistanHijri(
            adjustDays: hijriAdjust,
            confirmed: PakistanHijri.parseConfirmed(hijriConfirmed),
            online: hijriOnline ? {for (final e in onlineStarts.entries) e.key: e.value.starts} : const {},
          ),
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
      // Reserved for an app-language setting later; the app's text is English for now.
      urduInterface: false,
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
      hijriConfirmed: {
        if (m['hijriConfirmed'] case final Map<String, Object?> c)
          for (final MapEntry(:key, :value) in c.entries)
            if (value is String) key: value,
      },
      hijriAtMaghrib: m['hijriAtMaghrib'] as bool? ?? d.hijriAtMaghrib,
      hijriOnline: m['hijriOnline'] as bool? ?? d.hijriOnline,
      hijriOnlineStarts: {
        if (m['hijriOnlineStarts'] case final Map<String, Object?> o)
          for (final MapEntry(:key, :value) in o.entries)
            if (value case {'starts': final String starts, 'from': final String from}) key: {'starts': starts, 'from': from},
      },
      hijriOnlineAt: m['hijriOnlineAt'] is num ? DateTime.fromMillisecondsSinceEpoch((m['hijriOnlineAt'] as num).toInt()) : null,
      hijriOnlineFrom: HijriOnlineSource.values.where((v) => v.name == m['hijriOnlineFrom']).firstOrNull,
      updateCheck: m['updateCheck'] as bool? ?? d.updateCheck,
      updateLatest: m['updateLatest'] is Map ? Map<String, Object?>.from(m['updateLatest'] as Map) : null,
      updateCheckedAt: m['updateCheckedAt'] is num ? DateTime.fromMillisecondsSinceEpoch((m['updateCheckedAt'] as num).toInt()) : null,
      updateCheckFailed: m['updateCheckFailed'] as bool? ?? false,
      onboarded: m['onboarded'] as bool? ?? false,
      extras: (m['extras'] as List?)?.whereType<String>().toList() ?? defaultExtras,
      jamaatColumn: m['jamaatColumn'] as bool? ?? d.jamaatColumn,
      endingTimes: m['endingTimes'] as bool? ?? d.endingTimes,
      tomorrowFajr: m['tomorrowFajr'] as bool? ?? d.tomorrowFajr,
      todayCompact: m['todayCompact'] as bool? ?? d.todayCompact,
      urduDigits: m['urduDigits'] as bool? ?? d.urduDigits,
      clock24: m['clock24'] as bool? ?? d.clock24,
      widgetLook: _enum(WidgetLook.values, m['widgetLook'], d.widgetLook),
      widgetHijri: m['widgetHijri'] as bool? ?? d.widgetHijri,
      automation: m['automation'] as bool? ?? d.automation,
      syncOn: m['syncOn'] as bool? ?? d.syncOn,
      syncEmail: m['syncEmail'] as String?,
      syncLast: m['syncLast'] is num ? DateTime.fromMillisecondsSinceEpoch((m['syncLast'] as num).toInt()) : null,
      syncDevices: (m['syncDevices'] as List?)?.whereType<String>().toList() ?? const [],
      syncError: m['syncError'] as String?,
      calendarOn: m['calendarOn'] as bool? ?? d.calendarOn,
      calendarId: (m['calendarId'] as num? ?? -1).toInt(),
      calendarSpan: _enum(CalendarSpan.values, m['calendarSpan'], d.calendarSpan),
      calendarBusy: m['calendarBusy'] as bool? ?? d.calendarBusy,
      yearView: _enum(YearView.values, m['yearView'], d.yearView),
      missedBadge: _enum(MissedBadge.values, m['missedBadge'], d.missedBadge),
      followSystem: m['followSystem'] as bool? ?? d.followSystem,
      watchOneTap: m['watchOneTap'] as bool? ?? d.watchOneTap,
      watchVibrate: m['watchVibrate'] as bool? ?? d.watchVibrate,
      haptics: m['haptics'] as bool? ?? d.haptics,
      watchTapBefore: m['watchTapBefore'] as bool? ?? d.watchTapBefore,
      themeLight: _enum(AppThemeName.values, m['themeLight'], d.themeLight),
      themeDark: _enum(AppThemeName.values, m['themeDark'], d.themeDark),
      reminders: [for (final r in (m['reminders'] as List? ?? const [])) Reminder.fromJson(r)].whereType<Reminder>().toList(),
    );
  }
}

class SettingsRepository {
  SettingsRepository(this._db, {this.clock});

  final AppDatabase _db;

  /// The device's clock (shared with marks). Without one, changes are not
  /// recorded for sync (tests, the background isolate before it opens).
  final Future<HlcClock> Function()? clock;

  /// Settings that follow the user to their other devices. Alerts, widgets,
  /// automation and the device's own place-following stay on each device.
  static const synced = {
    'school', 'rules', 'jamaat', 'place', 'places', 'names', 'hijriSource', 'hijriAdjust', 'hijriConfirmed', 'hijriAtMaghrib', 'hijriOnline',
    'extras', 'jamaatColumn', 'endingTimes', 'tomorrowFajr', 'urduDigits', 'clock24', 'reminders',
  };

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

  Future<void> set(String key, Object value) async {
    final stored = switch (value) {
      Enum() => value.name,
      AlertSettings() => value.toJson(),
      SilentSettings() => value.toJson(),
      Place() => value.toJson(),
      List<Place>() => [for (final p in value) p.toJson()],
      List<Reminder>() => [for (final r in value) r.toJson()],
      JamaatSchedule() => value.toJson(),
      _ => value,
    };
    final json = jsonEncode(stored);
    final c = synced.contains(key) ? await clock?.call() : null;
    await _db.transaction(() async {
      await _db.into(_db.settings).insertOnConflictUpdate(
            SettingsCompanion.insert(key: key, value: json, updatedAt: DateTime.now().millisecondsSinceEpoch),
          );
      if (c != null) {
        await _db.into(_db.changes).insertOnConflictUpdate(
              ChangesCompanion.insert(entity: 'setting', id: key, value: json, hlc: c.tick().encoded),
            );
      }
    });
  }

  /// Merges a setting from another device's file: newer clock wins.
  Future<bool> applyChange(String key, String json, Hlc hlc, HlcClock c) async {
    if (!synced.contains(key) || hlc.device == c.device) return false;
    return _db.transaction(() async {
      if (!c.receive(hlc)) return false;
      final current =
          await (_db.select(_db.changes)..where((ch) => ch.entity.equals('setting') & ch.id.equals(key))).getSingleOrNull();
      if (current != null && !(hlc > Hlc.parse(current.hlc))) return false;
      await _db.into(_db.settings).insertOnConflictUpdate(
            SettingsCompanion.insert(key: key, value: json, updatedAt: DateTime.now().millisecondsSinceEpoch),
          );
      await _db.into(_db.changes).insertOnConflictUpdate(
            ChangesCompanion.insert(entity: 'setting', id: key, value: json, hlc: hlc.encoded),
          );
      return true;
    });
  }
}
