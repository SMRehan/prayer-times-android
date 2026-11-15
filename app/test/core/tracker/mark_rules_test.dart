import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/engine/day_times.dart';
import 'package:prayertimes/core/engine/prayer.dart';
import 'package:prayertimes/core/engine/rules.dart';
import 'package:prayertimes/core/sync/mark_event.dart';
import 'package:prayertimes/core/tracker/mark_rules.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

void main() {
  tzdata.initializeTimeZones();
  // Fri 9 Oct 2026, Karachi, Shafi'i, as on the Today board; Asr ends 06:11 PM.
  final day = const PrayerEngine().compute(Place.karachi, const CivilDate(2026, 10, 9), PrayerRules.forSchool(School.shafii));
  final asr = day.window(Prayer.asr);
  final jamaat = DateTime.parse('2026-10-09T15:55:00+05:00');
  DateTime t(String hm) => DateTime.parse('2026-10-09T$hm:00+05:00');

  group('markChoices', () {
    test('nothing before the prayer starts', () {
      expect(markChoices(asr, jamaat, t('15:00')), isEmpty);
    });
    test('started, jamaat still ahead: with jamaat is offered too', () {
      expect(markChoices(asr, jamaat, t('15:48')), [MarkStatus.jamaat, MarkStatus.ontime, MarkStatus.late]);
    });
    test('once jamaat has begun, with jamaat is offered first', () {
      expect(markChoices(asr, jamaat, t('15:55')), [MarkStatus.jamaat, MarkStatus.ontime, MarkStatus.late]);
    });
    test('no jamaat time: with jamaat from the start', () {
      expect(markChoices(asr, null, asr.start).first, MarkStatus.jamaat);
    });
    test('after the end: made up and missed join', () {
      expect(markChoices(asr, jamaat, t('19:00')),
          [MarkStatus.jamaat, MarkStatus.ontime, MarkStatus.late, MarkStatus.madeup, MarkStatus.missed]);
    });
  });

  group('clockStatus', () {
    test('before the start: none', () => expect(clockStatus(asr, t('15:00')), isNull));
    test('before the late boundary: on time', () => expect(clockStatus(asr, t('16:00')), MarkStatus.ontime));
    test('at or after the end: made up', () => expect(clockStatus(asr, asr.end), MarkStatus.madeup));
    test('between the late boundary and the end: late', () {
      final rules = PrayerRules.forSchool(School.shafii).copyWith(lateAfter: LateAfter.endOfPreferred);
      final w = const PrayerEngine().compute(Place.karachi, const CivilDate(2026, 10, 9), rules).window(Prayer.asr);
      expect(clockStatus(w, w.lateAt), MarkStatus.late);
      expect(clockStatus(w, w.lateAt.subtract(const Duration(minutes: 1))), MarkStatus.ontime);
    });
  });
}
