import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:prayertimes/core/engine/day_times.dart';
import 'package:prayertimes/core/engine/hijri.dart';
import 'package:prayertimes/core/engine/jamaat.dart';
import 'package:prayertimes/core/engine/rules.dart';
import 'package:prayertimes/data/settings_repository.dart';
import 'package:prayertimes/features/widgets/widget_feed.dart';
import 'package:prayertimes/l10n/app_localizations.dart';
import 'package:prayertimes/ui/theme/app_theme.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

void main() {
  setUpAll(() async {
    tzdata.initializeTimeZones();
    await initializeDateFormatting();
  });

  Map<String, Object?> feed(AppSettings s) {
    DayTimes times(CivilDate d) => const PrayerEngine().compute(Place.karachi, d, s.rules);
    return buildWidgetFeed(
      days: [times(const CivilDate(2026, 10, 9)), times(const CivilDate(2026, 10, 10))],
      jamaat: JamaatResolver(s.jamaat, times),
      marks: const {'2026-10-09/fajr': 'ontime'},
      settings: s,
      l: lookupL(const Locale('en')),
      hijri: const PakistanHijri(),
      now: DateTime.parse('2026-10-09T15:48:00+05:00'),
    );
  }

  test('the Widgets board day: Jumu\'ah, Asr jamaat 03:55, silent from 03:53, Fajr marked', () {
    final f = feed(const AppSettings(school: School.shafii));
    final day = (f['days'] as List).first as Map;
    expect(day['label'], 'Fri 9 Oct');
    expect(day['hijri'], '26 Rabi al-Thani 1448');
    final p = (day['prayers'] as List).cast<Map>();
    expect(p[1]['nameEn'], "Jumu'ah");
    expect(p[2]['jamaatLabel'], '03:55');
    expect(p[2]['jamaatFull'], 'Jamaat 03:55 PM');
    expect(p[2]['silentLabel'], 'Silent 03:53');
    expect(p[0]['mark'], 'ontime');
    expect(p[2]['markLabel'], 'Mark Asr prayed'); // the board: English name in the English sentence
    expect(p[2]['name'], 'عصر');
  });

  test('templates keep their placeholders for native code', () {
    final s = (feed(const AppSettings())['strings'] as Map);
    expect(s['minutes'], '{minutes} min');
    expect(s['hoursMinutes'], '{hours} h {minutes} min');
    expect(s['inAt'], 'In {duration} at the masjid');
  });

  test('the watch speaks English even when the phone is in Urdu; names follow the phone', () {
    DayTimes times(CivilDate d) => const PrayerEngine().compute(Place.karachi, d, const AppSettings().rules);
    const s = AppSettings(urduInterface: true);
    final f = buildWidgetFeed(
      days: [times(const CivilDate(2026, 10, 9))],
      jamaat: JamaatResolver(s.jamaat, times),
      marks: const {},
      settings: s,
      l: lookupL(const Locale('ur')),
      hijri: const PakistanHijri(),
      now: DateTime.parse('2026-10-09T15:48:00+05:00'),
    );
    final w = f['watch'] as Map;
    final strings = w['strings'] as Map;
    expect(strings['prayed'], 'Prayed');
    expect(strings['minutes'], '{minutes} min');
    expect(strings['preferredUntil'], 'Preferred until {time}');
    expect((w['dayLabels'] as Map)['2026-10-09'], 'Fri 9 Oct');
    expect((w['hijriMonth'] as Map)['title'], contains('Rabi al-Thani'));
    // the prayer names still follow the phone
    final p = (((f['days'] as List).first as Map)['prayers'] as List).cast<Map>();
    expect(p[2]['name'], 'عصر');
  });

  test('the watch gets last month, this month and next, with today in the middle one', () {
    final f = feed(const AppSettings());
    final months = ((f['watch'] as Map)['hijriMonths'] as List).cast<Map>();
    expect(months, hasLength(3));
    expect(months.map((m) => m['abbr']), ['RB1', 'RB2', 'JM1']);
    expect(months[0]['today'], 0);
    expect(months[1]['today'], greaterThan(0));
    expect(months[2]['today'], 0);
    expect(months[1]['length'], inInclusiveRange(29, 30));
    final p = (((f['days'] as List).first as Map)['prayers'] as List).cast<Map>();
    expect(p[0]['prefLabel'], isNotEmpty);
  });

  test('the watch gets the phone theme: a light face for Classic, a dark one for Night', () {
    Map colors(AppThemeName t) => (feed(AppSettings(theme: t))['colors'] as Map);
    final classic = colors(AppThemeName.classic);
    final night = colors(AppThemeName.night);
    expect(classic['isDark'], isFalse);
    expect(night['isDark'], isTrue);
    // never the brand green as the face
    expect(classic['bg'], isNot(classic['brand']));
    for (final key in ['bg', 'sunken', 'ring', 'control', 'onControl', 'prefText', 'ink', 'ink2', 'jamaat']) {
      expect(classic[key], matches(RegExp(r'^#[0-9A-Fa-f]{8}$')), reason: key);
      expect(night[key], matches(RegExp(r'^#[0-9A-Fa-f]{8}$')), reason: key);
    }
    expect(classic['bg'], isNot(night['bg']));
    // light face, dark text; dark face, light text
    int lum(String hex) {
      final v = int.parse(hex.substring(3), radix: 16); // #AARRGGBB
      return (((v >> 16) & 255) * 299 + ((v >> 8) & 255) * 587 + (v & 255) * 114) ~/ 1000;
    }
    expect(lum(classic['bg'] as String), greaterThan(lum(classic['ink'] as String)));
    expect(lum(night['bg'] as String), lessThan(lum(night['ink'] as String)));
  });

  test('English names everywhere; see-through is translucent', () {
    final f = feed(const AppSettings(names: PrayerNameScript.english, widgetLook: WidgetLook.clear));
    final p = (((f['days'] as List).first as Map)['prayers'] as List).cast<Map>();
    expect(p[2]['markLabel'], 'Mark Asr prayed');
    expect((f['colors'] as Map)['surfaceAlpha'], 0.55);
  });

  test('the watch section: week, owed, Qibla and the Hijri month (WatchDay and WatchMore boards)', () {
    DayTimes times(CivilDate d) => const PrayerEngine().compute(Place.karachi, d, const AppSettings().rules);
    final f = buildWidgetFeed(
      days: [times(const CivilDate(2026, 10, 9))],
      jamaat: JamaatResolver(JamaatSchedule.demo, times),
      marks: const {},
      settings: const AppSettings(),
      l: lookupL(const Locale('en')),
      hijri: const PakistanHijri(),
      now: DateTime.parse('2026-10-09T15:48:00+05:00'),
      weekMarks: const {'2026-10-08/fajr': 'missed', '2026-10-08/dhuhr': 'jamaat'},
      owed: const ['2026-10-08/fajr'],
    );
    final w = f['watch'] as Map;
    final week = (w['week'] as List).cast<Map>();
    expect(week.length, 7);
    expect(week.last['letter'], 'F');
    expect(week[5]['statuses'], ['missed', 'jamaat', 'unmarked', 'unmarked', 'unmarked']);
    expect(w['weekSummary'], '1 with jamaat, 1 to make up');
    expect(((w['owed'] as List).single as Map)['label'], 'Thu 8 Oct');
    expect(((w['qibla'] as Map)['bearing'] as double).round(), 268);
    final m = w['hijriMonth'] as Map;
    expect(m['title'], 'Rabi al-Thani 1448');
    expect(m['today'], 26);
    expect(m['lead'], 0); // 1 Rabi al-Thani is Mon 14 Sep: weeks start on Monday
  });

  test('with "new date at Maghrib" each day carries sunset and the next Hijri date; without, neither', () {
    final on = feed(const AppSettings(hijriAtMaghrib: true));
    final day = (on['days'] as List).first as Map<String, Object?>;
    expect(day['sunset'], isA<int>());
    expect(day['hijriAfterSunset'], isNot(day['hijri']));
    expect((on['watch'] as Map)['dayHijriAfterSunset'], isA<Map<Object?, Object?>>());
    final off = feed(const AppSettings(hijriAtMaghrib: false));
    expect(((off['days'] as List).first as Map).containsKey('sunset'), isFalse);
  });

  test('the feed says whether the widgets follow the phone\'s dark mode', () {
    expect(feed(const AppSettings(followSystem: true))['followsSystem'], isTrue);
    expect(feed(const AppSettings(followSystem: false))['followsSystem'], isFalse);
  });
}
