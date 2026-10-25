/// Writes widget feeds for a spread of settings to build/widget_gallery/, for the debug build's widget
/// gallery (DebugReceiver DEBUG_GALLERY), which draws every widget at many sizes and moments:
///   flutter test test/render/widget_gallery_feeds_test.dart
///   adb push build/widget_gallery /data/local/tmp/ && adb shell run-as app.prayertimes cp -r /data/local/tmp/widget_gallery files/gallery
@Tags(['render'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:prayertimes/core/engine/day_times.dart';
import 'package:prayertimes/core/engine/hijri.dart';
import 'package:prayertimes/core/engine/jamaat.dart';
import 'package:prayertimes/core/engine/prayer.dart';
import 'package:prayertimes/core/engine/rules.dart';
import 'package:prayertimes/data/settings_repository.dart';
import 'package:prayertimes/features/widgets/widget_feed.dart';
import 'package:prayertimes/l10n/app_localizations.dart';
import 'package:prayertimes/ui/theme/app_theme.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

void main() {
  tzdata.initializeTimeZones();

  // High latitude: twilight all night at midsummer. (Tromsø, where the sun doesn't set, fails in the engine.)
  const london = Place(name: 'London', nameUr: 'لندن', latitude: 51.5072, longitude: -0.1276, timeZone: 'Europe/London');
  const longCity = Place(
    name: 'Dera Ismail Khan Cantonment, Khyber Pakhtunkhwa',
    nameUr: 'ڈیرہ اسماعیل خان چھاؤنی، خیبر پختونخوا',
    latitude: 31.8314,
    longitude: 70.9019,
    timeZone: 'Asia/Karachi',
  );

  /// Name, settings, first day, marks.
  final variants = <(String, AppSettings, CivilDate, Map<String, String>)>[
    ('en_light', const AppSettings(school: School.shafii, names: PrayerNameScript.english, widgetLook: WidgetLook.light),
        const CivilDate(2026, 10, 25), const {'2026-10-25/fajr': 'jamaat'}),
    ('ur_rtl_digits', const AppSettings(urduInterface: true, urduDigits: true), const CivilDate(2026, 10, 25), const {}),
    ('arabic_24h_dark', const AppSettings(clock24: true, widgetLook: WidgetLook.dark, theme: AppThemeName.night),
        const CivilDate(2026, 10, 25), const {'2026-10-25/fajr': 'ontime', '2026-10-25/dhuhr': 'late'}),
    ('clear_no_jamaat', const AppSettings(names: PrayerNameScript.english, widgetLook: WidgetLook.clear, jamaat: JamaatSchedule(rules: {})),
        const CivilDate(2026, 10, 25), const {}),
    ('friday_long_city', const AppSettings(names: PrayerNameScript.english, place: longCity), const CivilDate(2026, 10, 30), {
      for (final p in Prayer.values) '2026-10-30/${p.name}': 'jamaat',
    }),
    ('london_summer', const AppSettings(names: PrayerNameScript.english, place: london, school: School.shafii),
        const CivilDate(2026, 6, 21), const {}),
  ];

  setUpAll(() async => initializeDateFormatting());

  test('write gallery feeds', () {
    final out = Directory('build/widget_gallery')..createSync(recursive: true);
    for (final (name, s, first, marks) in variants) {
      DayTimes times(CivilDate d) => const PrayerEngine().compute(s.place, d, s.rules);
      final days = [for (var i = -1; i < 3; i++) times(first.addDays(i))];
      final feed = buildWidgetFeed(
        days: days,
        jamaat: JamaatResolver(s.jamaat, times),
        marks: marks,
        settings: s,
        l: lookupL(Locale(s.urduInterface ? 'ur' : 'en')),
        hijri: const PakistanHijri(),
        now: days[1][TimeKey.fajr],
        brightness: s.widgetLook == WidgetLook.dark ? Brightness.dark : Brightness.light,
      );
      File('${out.path}/$name.json').writeAsStringSync(jsonEncode({...feed, 'galleryDay': first.iso}));
    }
    expect(out.listSync().length, greaterThanOrEqualTo(variants.length));
  });
}
