import 'package:timezone/timezone.dart' as tz;

import '../../core/alerts/alert_plan.dart';
import '../../core/alerts/alert_settings.dart';
import '../../core/engine/day_times.dart';
import '../../core/engine/hijri.dart';
import '../../core/engine/jamaat.dart';
import '../../core/engine/periods.dart';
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
enum NextPhaseKind { start, jamaat, jamaatNow, preferredEnd, endingSoon, end }

class NextPhase {
  const NextPhase(this.kind, this.at, this.left);
  final NextPhaseKind kind;
  final DateTime at;
  final Duration left;

  /// Before the start: the start; then the jamaat (and "now" for 5 min); then the preferred end (when it comes
  /// before Ending soon); then Ending soon; then the end.
  static NextPhase? of(PrayerWindow w, DateTime? jamaat, DateTime now, PrayerPeriods periods) {
    NextPhase n(NextPhaseKind k, DateTime at) => NextPhase(k, at, at.difference(now));
    if (jamaat != null && jamaat.isAfter(w.start) && !now.isBefore(jamaat) && now.isBefore(jamaat.add(const Duration(minutes: 5)))) {
      return n(NextPhaseKind.jamaatNow, jamaat);
    }
    final next = periods.next(now);
    if (next == null) return null;
    return n(switch (next.target) {
      Target.start => NextPhaseKind.start,
      Target.jamaat => NextPhaseKind.jamaat,
      Target.pref => NextPhaseKind.preferredEnd,
      Target.soon => NextPhaseKind.endingSoon,
      Target.end => NextPhaseKind.end,
    }, next.at);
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
    required this.periods,
    this.next,
    this.span,
  });

  /// The stretch the strip and the sky show by default: from now to the prayer's end while it hasn't
  /// started (the grey before the start shrinks as time passes). Null once it has: just the prayer.
  final ({DateTime from, DateTime to})? span;

  /// What the pill counts to (DESIGN.md §9): the start, jamaat, preferred end or end.
  final NextPhase? next;

  final PrayerWindow window;
  final bool friday;

  /// The prayer's stretches (dark green, light green, yellow, red) and what the countdown aims at.
  final PrayerPeriods periods;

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

/// A stretch on the sky's lane: a prayer's time (with its jamaat and whether it is marked), or Duha.
class SkyMark {
  const SkyMark({required this.key, required this.start, required this.end, this.jamaat, this.marked = false});

  final TimeKey key;
  final DateTime start;
  final DateTime end;
  final DateTime? jamaat;
  final bool marked;

  bool get isPrayer => key.isPrayer;
}

class TodayModel {
  const TodayModel({
    this.sky = const [],
    this.skyTo,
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

  /// The sky's lane, in time order: last night's Isha, today's prayers and Duha, tomorrow's Fajr. Empty on
  /// other days.
  final List<SkyMark> sky;

  /// Where the sky ends: tomorrow's sunrise.
  final DateTime? skyTo;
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
  LiveWindows live = const LiveWindows(),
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
    final periods = PrayerPeriods(w, jamaat: j, warnMinutes: live.preferredBefore, soonMinutes: live.endBefore);
    hero = HeroModel(
      window: w,
      friday: source.date.isFriday,
      current: w.contains(now),
      periods: periods,
      next: NextPhase.of(w, j, now, periods),
      span: now.isBefore(w.start) ? (from: now, to: w.end) : null,
      jamaat: j,
      countdown: countdown,
      silent: autoSilentOn ? prayerSilentWindow(source, w, j, silentSettings, jamaat.schedule.jumuah) : null,
      status: statusFromMark(m[w.prayer.name]),
    );
  }

  SkyMark prayerMark(DayTimes d, Prayer p, Map<String, String> m) {
    final w = d.window(p);
    return SkyMark(key: p.key, start: w.start, end: w.end, jamaat: jamaat.jamaat(d, p), marked: m[p.name] != null);
  }

  final duhaEnd = day.ends[TimeKey.duha];
  final sky = !isToday
      ? const <SkyMark>[]
      : [
          prayerMark(yesterday, Prayer.isha, yesterdayMarks),
          prayerMark(day, Prayer.fajr, marks),
          if (duhaEnd != null) SkyMark(key: TimeKey.duha, start: day[TimeKey.duha], end: duhaEnd),
          for (final p in Prayer.values.where((p) => p != Prayer.fajr)) prayerMark(day, p, marks),
          prayerMark(tomorrow, Prayer.fajr, const {}),
        ];

  return TodayModel(
    sky: sky,
    skyTo: isToday ? tomorrow[TimeKey.sunrise] : null,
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
