import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/engine/day_times.dart';
import 'package:prayertimes/core/engine/jamaat.dart';
import 'package:prayertimes/core/engine/rules.dart';
import 'package:prayertimes/data/settings_repository.dart';
import 'package:prayertimes/features/calendar_events/calendar_plan.dart';
import 'package:prayertimes/l10n/app_localizations.dart';
import 'package:prayertimes/ui/format.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  tzdata.initializeTimeZones();
  final l = lookupL(const Locale('en'));
  String hm(Object? ms) => fmtTime(tz.TZDateTime.fromMillisecondsSinceEpoch(tz.getLocation('Asia/Karachi'), ms as int));

  List<Map<String, Object?>> events(CalendarSpan span) {
    final s = AppSettings(school: School.shafii, names: PrayerNameScript.english, calendarSpan: span);
    DayTimes times(CivilDate d) => const PrayerEngine().compute(Place.karachi, d, s.rules);
    return calendarEvents([times(const CivilDate(2026, 10, 9))], JamaatResolver(s.jamaat, times), s, l);
  }

  test('silent window: Asr 03:53 to 04:10, titled and described (CalendarEvents board)', () {
    final asr = events(CalendarSpan.silent)[2];
    expect(asr['key'], '2026-10-09/asr');
    expect(asr['title'], 'Asr');
    expect('${hm(asr['start'])}–${hm(asr['end'])}', '03:53 PM–04:10 PM');
    expect(asr['description'], 'Jamaat 03:55 PM. Silent 03:53 to 04:10');
  });

  test("Friday's Jumu'ah runs from before the khutbah to after the last jamaat", () {
    final j = events(CalendarSpan.silent)[1];
    expect(j['title'], "Jumu'ah");
    expect('${hm(j['start'])}–${hm(j['end'])}', '01:00 PM–02:30 PM');
  });

  test('jamaat, 15 min, and the whole prayer time', () {
    final a = events(CalendarSpan.jamaat)[2];
    expect('${hm(a['start'])}–${hm(a['end'])}', '03:55 PM–04:10 PM');
    final w = events(CalendarSpan.whole)[2];
    expect('${hm(w['start'])}–${hm(w['end'])}', '03:41 PM–06:11 PM');
  });
}
