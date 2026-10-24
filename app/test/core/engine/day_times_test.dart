import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/engine/day_times.dart';
import 'package:prayertimes/core/engine/prayer.dart';
import 'package:prayertimes/core/engine/rules.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

String hm(DateTime? t) {
  if (t == null) return '';
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '${h.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}';
}

void main() {
  tzdata.initializeTimeZones();

  const engine = PrayerEngine();
  const fri9Oct = CivilDate(2026, 10, 9);

  group('Karachi, Fri 9 Oct 2026, University of Islamic Sciences', () {
    final shafii = engine.compute(Place.karachi, fri9Oct, PrayerRules.forSchool(School.shafii));
    final hanafi = engine.compute(Place.karachi, fri9Oct, PrayerRules.forSchool(School.hanafi));

    test('the six reference times', () {
      expect(hm(shafii[TimeKey.fajr]), '05:11 AM');
      expect(hm(shafii[TimeKey.sunrise]), '06:27 AM');
      expect(hm(shafii[TimeKey.dhuhr]), '12:19 PM');
      expect(hm(shafii[TimeKey.asr]), '03:41 PM');
      expect(hm(hanafi[TimeKey.asr]), '04:32 PM');
      expect(hm(shafii[TimeKey.maghrib]), '06:11 PM');
      expect(hm(shafii[TimeKey.isha]), '07:27 PM');
    });

    test('times are in Karachi time whatever the device zone', () {
      expect(shafii[TimeKey.fajr].timeZoneOffset, const Duration(hours: 5));
      expect(shafii[TimeKey.fajr].location.name, 'Asia/Karachi');
    });

    test('the extra times on Today match the board', () {
      expect(hm(shafii[TimeKey.imsak]), '05:01 AM');
      expect(hm(shafii[TimeKey.duha]), '06:51 AM');
      expect(hm(shafii.ends[TimeKey.duha]), '12:09 PM');
      expect(hm(shafii[TimeKey.midnight]), '11:41 PM');
      expect(hm(shafii[TimeKey.qiyam]), '01:32 AM');
      expect(hm(shafii.ends[TimeKey.qiyam]), '05:12 AM');
    });

    test("Shafi'i windows: ends and preferred-until column", () {
      final w = shafii.windows;
      expect(hm(w[Prayer.fajr]!.end), '06:27 AM');
      expect(hm(w[Prayer.fajr]!.preferredUntil), '05:57 AM');
      expect(hm(w[Prayer.dhuhr]!.end), '03:41 PM');
      expect(w[Prayer.dhuhr]!.preferredUntil, isNull);
      expect(hm(w[Prayer.asr]!.end), '06:11 PM');
      expect(hm(w[Prayer.asr]!.preferredUntil), '04:32 PM');
      expect(hm(w[Prayer.maghrib]!.end), '07:14 PM');
      expect(w[Prayer.maghrib]!.preferredUntil, isNull);
      expect(hm(w[Prayer.isha]!.end), '05:12 AM');
      expect(hm(w[Prayer.isha]!.preferredUntil), '09:51 PM');
    });

    test('Hanafi windows match the Calculation board', () {
      final w = hanafi.windows;
      expect(hm(w[Prayer.dhuhr]!.end), '04:32 PM');
      expect(hm(w[Prayer.asr]!.preferredUntil), '05:51 PM');
      expect(hm(w[Prayer.maghrib]!.preferredUntil), '06:46 PM');
      expect(hm(w[Prayer.maghrib]!.end), '07:27 PM');
      expect(hm(w[Prayer.isha]!.preferredUntil), '11:41 PM');
    });

    test("Ja'fari: Maghrib at the eastern redness, until Islamic midnight", () {
      final j = engine.compute(Place.karachi, fri9Oct, PrayerRules.forSchool(School.jafari));
      // Leva Institute: sun 4° below. The board says 06:29 PM, which is 5°.
      expect(hm(j[TimeKey.maghrib]), '06:25 PM');
      expect(hm(j.window(Prayer.maghrib).end), hm(j[TimeKey.midnight]));
      expect(hm(j.window(Prayer.asr).end), '06:11 PM');
      // Dhuhr runs to sunset and is preferred until Asr starts; the others have no earlier preferred end.
      expect(hm(j.window(Prayer.dhuhr).end), hm(j.sunset));
      expect(hm(j.window(Prayer.dhuhr).preferredUntil!), hm(j[TimeKey.asr]));
      expect([Prayer.fajr, Prayer.asr, Prayer.maghrib, Prayer.isha].every((p) => j.window(p).preferredUntil == null), isTrue);
      // Every prayer still has a preferred end: the end itself.
      expect(j.window(Prayer.fajr).preferredEnd, j.window(Prayer.fajr).end);
    });

    test('Hanafi: Fajr has no earlier preferred end; Dhuhr preferred until the one-shadow Asr, valid until the two-shadow Asr', () {
      final h = engine.compute(Place.karachi, fri9Oct, PrayerRules.forSchool(School.hanafi));
      final s = engine.compute(Place.karachi, fri9Oct, PrayerRules.forSchool(School.shafii));
      expect(h.window(Prayer.fajr).preferredUntil, isNull);
      expect(h.window(Prayer.fajr).preferredEnd, h.window(Prayer.fajr).end);
      expect(hm(h.window(Prayer.dhuhr).preferredUntil!), hm(s[TimeKey.asr]));
      expect(hm(h.window(Prayer.dhuhr).end), hm(h[TimeKey.asr]));
      expect(s.window(Prayer.fajr).preferredUntil, isNotNull, reason: "Shafi'i keeps a Fajr preferred end");
    });

    test('rule options on the Prayer rules board', () {
      PrayerRules r(PrayerRules Function(PrayerRules) f) => f(PrayerRules.forSchool(School.shafii));
      DayTimes d(PrayerRules rules) => engine.compute(Place.karachi, fri9Oct, rules);
      // The board shows 05:24 and 05:04; the sun reaches 15° at 5:24:38 and
      // 19.5° at 5:04:47, so both round up.
      expect(hm(d(r((x) => x.copyWith(fajrStart: FajrStart.dawn15)))[TimeKey.fajr]), '05:25 AM');
      expect(hm(d(r((x) => x.copyWith(fajrStart: FajrStart.dawn19_5)))[TimeKey.fajr]), '05:05 AM');
      expect(hm(d(r((x) => x.copyWith(dhuhrStart: DhuhrStart.plus3)))[TimeKey.dhuhr]), '12:22 PM');
      expect(hm(d(r((x) => x.copyWith(dhuhrStart: DhuhrStart.plus5)))[TimeKey.dhuhr]), '12:24 PM');
      expect(hm(d(r((x) => x.copyWith(maghribEnd: MaghribEnd.redTwilight12))).window(Prayer.maghrib).end), '07:00 PM');
      expect(hm(d(r((x) => x.copyWith(maghribPreferred: MaghribPreferred.shortWindow))).window(Prayer.maghrib).preferredUntil), '06:36 PM');
      expect(hm(d(r((x) => x.copyWith(ishaEnd: IshaEnd.islamicMidnight))).window(Prayer.isha).end), '11:41 PM');
    });

    test('ending soon is 30 min before the end by default', () {
      final asr = shafii.window(Prayer.asr);
      expect(hm(asr.lateAt), '06:11 PM');
      expect(hm(asr.endingSoonFrom), '05:41 PM');
      expect(asr.segments.map((s) => s.kind), [PhaseKind.preferred, PhaseKind.disliked, PhaseKind.endingSoon]);
    });

    test('late after the preferred end moves the countdown', () {
      final rules = PrayerRules.forSchool(School.shafii).copyWith(lateAfter: LateAfter.endOfPreferred);
      final asr = engine.compute(Place.karachi, fri9Oct, rules).window(Prayer.asr);
      expect(hm(asr.lateAt), '04:32 PM');
      expect(hm(asr.endingSoonFrom), '04:02 PM');
      expect(asr.segments.map((s) => s.kind), [PhaseKind.preferred, PhaseKind.endingSoon, PhaseKind.late]);
    });

    test('Hanafi Asr: the ending-soon part covers the late preferred end', () {
      final asr = hanafi.window(Prayer.asr);
      expect(hm(asr.endingSoonFrom), '05:41 PM');
      final segs = asr.segments;
      expect(segs.first.kind, PhaseKind.preferred);
      expect(hm(segs.first.to), '05:41 PM');
      expect(segs.map((s) => s.kind).contains(PhaseKind.disliked), isFalse);
    });
  });

  // The future-day board's Asr (03:37), midnight (11:39) and Qiyam (01:30)
  // are a minute off the sun's real position, so only the rest are checked.
  test('Fri 16 Oct 2026 matches the future-day board', () {
    final d = engine.compute(Place.karachi, const CivilDate(2026, 10, 16), PrayerRules.forSchool(School.shafii));
    expect(hm(d[TimeKey.fajr]), '05:14 AM');
    expect(hm(d[TimeKey.sunrise]), '06:30 AM');
    expect(hm(d[TimeKey.duha]), '06:54 AM');
    expect(hm(d[TimeKey.dhuhr]), '12:18 PM');
    expect(hm(d[TimeKey.asr]), '03:36 PM');
    expect(hm(d[TimeKey.maghrib]), '06:04 PM');
    expect(hm(d[TimeKey.isha]), '07:20 PM');
    expect(hm(d[TimeKey.midnight]), '11:40 PM');
    expect(hm(d[TimeKey.qiyam]), '01:31 AM');
  });

  group('Dhuhr preferred time', () {
    PrayerWindow dhuhr(DhuhrPreferred p) {
      final rules = PrayerRules.forSchool(School.hanafi).copyWith(dhuhrPreferred: p);
      return engine.compute(Place.karachi, fri9Oct, rules).window(Prayer.dhuhr);
    }

    test('none by default, so nothing changes for existing users', () {
      expect(dhuhr(DhuhrPreferred.none).preferredUntil, isNull);
      expect(PrayerRules.forSchool(School.shafii).dhuhrPreferred, DhuhrPreferred.none);
    });

    test('first half and first third fall inside its time, the third before the half', () {
      final third = dhuhr(DhuhrPreferred.firstThird);
      final half = dhuhr(DhuhrPreferred.firstHalf);
      expect(third.preferredUntil!.isAfter(third.start), isTrue);
      expect(half.preferredUntil!.isBefore(half.end), isTrue);
      expect(third.preferredUntil!.isBefore(half.preferredUntil!), isTrue);
      // halfway to Asr, give or take a minute of rounding
      final mid = half.start.add(half.end.difference(half.start) ~/ 2);
      expect(half.preferredUntil!.difference(mid).inMinutes.abs(), lessThanOrEqualTo(1));
    });

    test('an hour before Asr', () {
      final w = dhuhr(DhuhrPreferred.hourBeforeAsr);
      expect(w.end.difference(w.preferredUntil!).inMinutes, 60);
    });

    test('it comes from the saved overrides and sets the late time when late follows preferred', () {
      final rules = PrayerRules.forSchool(School.hanafi)
          .withOverrides({'dhuhrPreferred': 'firstHalf', 'lateAfter': 'endOfPreferred'});
      expect(rules.dhuhrPreferred, DhuhrPreferred.firstHalf);
      final w = engine.compute(Place.karachi, fri9Oct, rules).window(Prayer.dhuhr);
      expect(w.lateAt, w.preferredUntil);
    });

    test('the preferred end is never after the end, for any choice', () {
      for (final p in DhuhrPreferred.values) {
        final w = dhuhr(p);
        if (w.preferredUntil != null) {
          expect(w.preferredUntil!.isBefore(w.end), isTrue, reason: '$p');
          expect(w.preferredUntil!.isAfter(w.start), isTrue, reason: '$p');
        }
      }
    });
  });
}
