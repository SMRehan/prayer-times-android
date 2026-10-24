import 'package:timezone/timezone.dart' as tz;

import '../../core/alerts/alert_plan.dart';
import '../../core/alerts/alert_settings.dart';
import '../../core/engine/day_times.dart';
import '../../core/engine/hijri.dart';
import '../../core/engine/jamaat.dart';
import '../../core/engine/prayer.dart';
import '../../core/status.dart';

/// One row on Today's list.
class TodayRow {
  const TodayRow({
    required this.key,
    required this.friday,
    required this.start,
    this.jamaat,
    this.end,
    this.preferredUntil,
    required this.status,
    this.isNow = false,
    this.tomorrow = false,
  });

  final TimeKey key;
  final bool friday;
  final tz.TZDateTime start;
  final tz.TZDateTime? jamaat;
  final tz.TZDateTime? end;
  final tz.TZDateTime? preferredUntil;
  final Status status;
  final bool isNow;

  /// Tomorrow's Fajr, after the divider.
  final bool tomorrow;

  bool get isPrayer => key.isPrayer;
}

/// Where the jamaat countdown stands.
sealed class JamaatCountdown {
  const JamaatCountdown();
}

class JamaatIn extends JamaatCountdown {
  const JamaatIn(this.minutes);
  final int minutes;
}

/// From 0 to +5 min after the jamaat (DESIGN.md §9).
class JamaatNow extends JamaatCountdown {
  const JamaatNow();
}

class JamaatWas extends JamaatCountdown {
  const JamaatWas(this.at);
  final tz.TZDateTime at;
}

/// What the header's pill counts down to: the next moment of the prayer it shows.
enum NextPhaseKind { start, jamaat, jamaatNow, preferredEnd, end }

class NextPhase {
  const NextPhase(this.kind, this.at, this.left);
  final NextPhaseKind kind;
  final DateTime at;
  final Duration left;

  /// Before the start: the start; then the jamaat (and "now" for 5 min); then the preferred end; then the end.
  static NextPhase? of(PrayerWindow w, DateTime? jamaat, DateTime now) {
    NextPhase n(NextPhaseKind k, DateTime at) => NextPhase(k, at, at.difference(now));
    if (now.isBefore(w.start)) return n(NextPhaseKind.start, w.start);
    if (jamaat != null && jamaat.isAfter(w.start) && now.isBefore(jamaat)) return n(NextPhaseKind.jamaat, jamaat);
    if (jamaat != null && now.isBefore(jamaat.add(const Duration(minutes: 5))) && !now.isBefore(jamaat)) {
      return n(NextPhaseKind.jamaatNow, jamaat);
    }
    final pref = w.preferredUntil;
    if (pref != null && now.isBefore(pref)) return n(NextPhaseKind.preferredEnd, pref);
    if (now.isBefore(w.end)) return n(NextPhaseKind.end, w.end);
    return null;
  }
}

/// The prayer the header is about: the current one, or the next when the
/// time between prayers (after sunrise, after Isha ends) has none.
class HeroModel {
  const HeroModel({
    required this.window,
    required this.friday,
    required this.current,
    required this.jamaat,
    required this.countdown,
    required this.silent,
    required this.status,
    this.next,
    this.span,
  });

  /// The stretch of sky the strip and the arc share: a full day, a full night, or half and half.
  final ({DateTime from, DateTime to})? span;

  /// What the pill counts to (DESIGN.md §9): the start, jamaat, preferred end or end.
  final NextPhase? next;

  final PrayerWindow window;
  final bool friday;

  /// False when the header shows the next prayer.
  final bool current;
  final tz.TZDateTime? jamaat;
  final JamaatCountdown? countdown;
  final ({DateTime from, DateTime to})? silent;

  /// The prayer's mark, if any.
  final Status status;

  Prayer get prayer => window.prayer;
}

/// The night the arc shows after sunset or before sunrise: sunset to sunrise, with Isha and Fajr.
class NightModel {
  const NightModel({required this.from, required this.to, required this.isha, required this.fajr});

  final DateTime from;
  final DateTime to;
  final DateTime isha;
  final DateTime fajr;

  double fraction(DateTime t) => (t.difference(from).inSeconds / to.difference(from).inSeconds).clamp(0.0, 1.0);
}

class SunModel {
  const SunModel({required this.rise, required this.set, required this.now, this.night});

  final tz.TZDateTime rise;
  final tz.TZDateTime set;
  final DateTime now;

  /// Set when [now] is between sunset and sunrise: the arc then shows the night below the horizon.
  final NightModel? night;

  double fraction(DateTime t) {
    final total = set.difference(rise).inSeconds;
    return (t.difference(rise).inSeconds / total).clamp(0.0, 1.0);
  }

  Duration get toSunset => set.difference(now);
}

class TodayModel {
  const TodayModel({
    required this.place,
    required this.date,
    required this.hijri,
    required this.isToday,
    required this.daysFromToday,
    required this.rows,
    required this.hero,
    required this.sun,
    required this.dhuhr,
    required this.asr,
    required this.now,
  });

  final Place place;
  final CivilDate date;
  final HijriDate hijri;
  final bool isToday;
  final int daysFromToday;
  final List<TodayRow> rows;

  /// Null on other days.
  final HeroModel? hero;
  final SunModel sun;
  final tz.TZDateTime dhuhr;
  final tz.TZDateTime asr;
  final DateTime now;
}

/// Maps a stored mark to its glyph.
Status statusFromMark(String? mark) => switch (mark) {
      'jamaat' => Status.jamaat,
      'ontime' => Status.onTime,
      'late' => Status.late,
      'missed' => Status.missed,
      'madeup' => Status.madeUp,
      _ => Status.unmarked,
    };

/// Builds Today from the engine's output. Pure, so it is unit-tested.
TodayModel buildToday({
  required DayTimes yesterday,
  required DayTimes day,
  required DayTimes tomorrow,
  required JamaatResolver jamaat,
  required Map<String, String> marks,
  required Map<String, String> yesterdayMarks,
  required DateTime now,
  required CivilDate today,
  SilentSettings silentSettings = const SilentSettings(),
  bool autoSilentOn = true,
  HijriCalendar hijri = const PakistanHijri(),
  bool hijriAtMaghrib = false,
  Set<TimeKey>? extras,
  bool tomorrowFajr = true,
}) {
  final isToday = day.date == today;
  final friday = day.date.isFriday;

  PrayerWindow? current;
  var currentFromYesterday = false;
  if (isToday) {
    for (final w in day.windows.values) {
      if (w.contains(now)) current = w;
    }
    final lastNight = yesterday.window(Prayer.isha);
    if (current == null && lastNight.contains(now)) {
      current = lastNight;
      currentFromYesterday = true;
    }
  }

  Status statusFor(Prayer p, PrayerWindow w, Map<String, String> m) {
    final mark = m[p.name];
    if (mark != null) return statusFromMark(mark);
    if (!isToday) return day.date.compareTo(today) > 0 ? Status.later : Status.unmarked;
    if (w.contains(now)) return Status.now;
    return now.isBefore(w.start) ? Status.later : Status.unmarked;
  }

  final rows = <TodayRow>[];
  for (final key in TimeKey.values) {
    final prayer = Prayer.fromKey(key);
    if (prayer == null) {
      if (extras != null && !extras.contains(key)) continue;
      rows.add(TodayRow(key: key, friday: friday, start: day[key], end: day.ends[key], status: Status.extra));
      continue;
    }
    final w = day.window(prayer);
    final status = statusFor(prayer, w, marks);
    rows.add(TodayRow(
      key: key,
      friday: friday,
      start: w.start,
      jamaat: jamaat.jamaat(day, prayer),
      end: w.end,
      preferredUntil: w.preferredUntil,
      status: status,
      isNow: isToday && !currentFromYesterday && current == w,
    ));
  }
  final fajrTomorrow = tomorrow.window(Prayer.fajr);
  // Tomorrow's Fajr closes today's or a future day's list, never a past day's.
  if (tomorrowFajr && day.date.compareTo(today) >= 0) {
    rows.add(TodayRow(
      key: TimeKey.fajr,
      friday: false,
      start: fajrTomorrow.start,
      jamaat: jamaat.jamaat(tomorrow, Prayer.fajr),
      end: fajrTomorrow.end,
      preferredUntil: fajrTomorrow.preferredUntil,
      status: Status.later,
      tomorrow: true,
    ));
  }

  HeroModel? hero;
  if (isToday) {
    var w = current;
    var source = currentFromYesterday ? yesterday : day;
    // Once the current prayer is marked the header moves on to the next one, counting to its start.
    if (w != null && (currentFromYesterday ? yesterdayMarks : marks)[w.prayer.name] != null) {
      w = null;
      source = day;
    }
    if (w == null) {
      // Between prayers: show the next one (tomorrow's Fajr after Isha ends).
      w = day.windows.values.where((x) => now.isBefore(x.start)).firstOrNull;
      source = day;
      if (w == null) {
        w = tomorrow.window(Prayer.fajr);
        source = tomorrow;
      }
    }
    final j = jamaat.jamaat(source, w.prayer);
    JamaatCountdown? countdown;
    if (j != null) {
      final mins = j.difference(now).inSeconds / 60;
      if (mins > 0) {
        countdown = JamaatIn(mins.ceil());
      } else if (mins > -5) {
        countdown = const JamaatNow();
      } else {
        countdown = JamaatWas(j);
      }
    }
    final m = source == yesterday ? yesterdayMarks : (source == day ? marks : const <String, String>{});
    hero = HeroModel(
      window: w,
      friday: source.date.isFriday,
      current: w.contains(now),
      next: NextPhase.of(w, j, now),
      span: skySpan([yesterday, day, tomorrow], w, now),
      jamaat: j,
      countdown: countdown,
      silent: autoSilentOn ? prayerSilentWindow(source, w, j, silentSettings, jamaat.schedule.jumuah) : null,
      status: statusFromMark(m[w.prayer.name]),
    );
  }

  return TodayModel(
    place: day.place,
    date: day.date,
    // After Maghrib the Hijri day has begun: today shows tomorrow's Hijri date.
    hijri: hijri.of(isToday && hijriAtMaghrib && !now.isBefore(day.sunset) ? day.date.addDays(1) : day.date),
    isToday: isToday,
    daysFromToday: today.daysUntil(day.date),
    rows: rows,
    hero: hero,
    sun: SunModel(
      rise: day[TimeKey.sunrise],
      set: day.sunset,
      now: now,
      night: !isToday
          ? null
          : now.isBefore(day[TimeKey.sunrise])
              ? NightModel(from: yesterday.sunset, to: day[TimeKey.sunrise], isha: yesterday[TimeKey.isha], fajr: day[TimeKey.fajr])
              : !now.isBefore(day.sunset)
                  ? NightModel(from: day.sunset, to: tomorrow[TimeKey.sunrise], isha: day[TimeKey.isha], fajr: tomorrow[TimeKey.fajr])
                  : null,
    ),
    dhuhr: day[TimeKey.dhuhr],
    asr: day[TimeKey.asr],
    now: now,
  );
}

/// The smallest of a full day (sunrise to sunset), a full night (sunset to sunrise) or half and half
/// (noon to midnight, midnight to noon) that holds the whole prayer and now. Fajr before dawn: the night;
/// Asr: the day; Maghrib seen from the afternoon: noon to midnight.
({DateTime from, DateTime to}) skySpan(List<DayTimes> days, PrayerWindow w, DateTime now) {
  // A full day or night first; half and half only when neither holds both.
  final whole = <({DateTime from, DateTime to})>[];
  final halves = <({DateTime from, DateTime to})>[];
  final fullDays = <({DateTime from, DateTime to})>[];
  for (var i = 0; i < days.length; i++) {
    final d = days[i];
    whole.add((from: d[TimeKey.sunrise], to: d.sunset));
    if (i + 1 < days.length) whole.add((from: d.sunset, to: days[i + 1][TimeKey.sunrise]));
    halves.add((from: d[TimeKey.dhuhr], to: d[TimeKey.midnight]));
    if (i > 0) halves.add((from: days[i - 1][TimeKey.midnight], to: d[TimeKey.dhuhr]));
    // Last resort: midnight to midnight (night, day, night), e.g. Dhuhr seen before sunrise.
    if (i > 0) fullDays.add((from: days[i - 1][TimeKey.midnight], to: d[TimeKey.midnight]));
  }
  final from = now.isBefore(w.start) ? now : w.start;
  final to = now.isAfter(w.end) ? now : w.end;
  bool holds(({DateTime from, DateTime to}) s) => !s.from.isAfter(from) && !s.to.isBefore(to);
  return whole.where(holds).firstOrNull ??
      halves.where(holds).firstOrNull ??
      fullDays.where(holds).firstOrNull ??
      (from: from, to: to);
}
