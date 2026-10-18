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

  test('the Widgets board day: Jumu\'ah, Asr jamaat 3:55, silent from 3:53, Fajr marked', () {
    final f = feed(const AppSettings(school: School.shafii));
    final day = (f['days'] as List).first as Map;
    expect(day['label'], 'Fri 9 Oct');
    expect(day['hijri'], '26 Rabi al-Thani 1448');
    final p = (day['prayers'] as List).cast<Map>();
    expect(p[1]['nameEn'], "Jumu'ah");
    expect(p[2]['jamaatLabel'], '3:55');
    expect(p[2]['jamaatFull'], 'Jamaat 3:55 PM');
    expect(p[2]['silentLabel'], 'Silent 3:53');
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

  test('English names everywhere; see-through is translucent', () {
    final f = feed(const AppSettings(names: PrayerNameScript.english, widgetLook: WidgetLook.clear));
    final p = (((f['days'] as List).first as Map)['prayers'] as List).cast<Map>();
    expect(p[2]['markLabel'], 'Mark Asr prayed');
    expect((f['colors'] as Map)['surfaceAlpha'], 0.55);
  });
}
