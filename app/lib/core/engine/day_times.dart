import 'package:timezone/timezone.dart' as tz;

import 'prayer.dart';
import 'rules.dart';
import 'solar.dart';

/// A place the times are computed for.
class Place {
  const Place({
    required this.name,
    required this.nameUr,
    required this.latitude,
    required this.longitude,
    required this.timeZone,
  });

  final String name;
  final String nameUr;
  final double latitude;
  final double longitude;

  /// IANA zone, e.g. `Asia/Karachi`.
  final String timeZone;

  /// The zone, or Karachi's if the database doesn't know the name (a
  /// device can report a zone newer than the bundled data).
  tz.Location get location {
    try {
      return tz.getLocation(timeZone);
    } on tz.LocationNotFoundException {
      return tz.getLocation('Asia/Karachi');
    }
  }

  Map<String, Object?> toJson() =>
      {'name': name, 'nameUr': nameUr, 'lat': latitude, 'lon': longitude, 'zone': timeZone};

  static Place fromJson(Object? raw, [Place fallback = karachi]) {
    if (raw is! Map) return fallback;
    final lat = raw['lat'], lon = raw['lon'], zone = raw['zone'];
    if (lat is! num || lon is! num || zone is! String) return fallback;
    return Place(
      name: raw['name'] as String? ?? '',
      nameUr: raw['nameUr'] as String? ?? raw['name'] as String? ?? '',
      latitude: lat.toDouble(),
      longitude: lon.toDouble(),
      timeZone: zone,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Place && other.latitude == latitude && other.longitude == longitude && other.name == name;

  @override
  int get hashCode => Object.hash(name, latitude, longitude);

  static const karachi = Place(
    name: 'Karachi',
    nameUr: 'کراچی',
    latitude: 24.8607,
    longitude: 67.0011,
    timeZone: 'Asia/Karachi',
  );
}

/// A civil date (no time, no zone).
class CivilDate implements Comparable<CivilDate> {
  const CivilDate(this.year, this.month, this.day);

  factory CivilDate.of(DateTime t) => CivilDate(t.year, t.month, t.day);

  /// From `YYYY-MM-DD`, as in mark keys.
  factory CivilDate.parse(String iso) {
    final p = iso.split('-').map(int.parse).toList();
    return CivilDate(p[0], p[1], p[2]);
  }

  final int year;
  final int month;
  final int day;

  DateTime get _utc => DateTime.utc(year, month, day);

  /// 1 = Monday … 7 = Sunday.
  int get weekday => _utc.weekday;

  bool get isFriday => weekday == DateTime.friday;

  CivilDate addDays(int n) => CivilDate.of(_utc.add(Duration(days: n)));

  int daysUntil(CivilDate other) => other._utc.difference(_utc).inDays;

  /// `2026-10-09`, the date part of mark keys.
  String get iso =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';

  @override
  int compareTo(CivilDate other) => _utc.compareTo(other._utc);

  @override
  bool operator ==(Object other) =>
      other is CivilDate && other.year == year && other.month == month && other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => iso;
}

/// One prayer's time: when it starts and ends, until when it is preferred,
/// when it counts as late and when "Ending soon" begins (DESIGN.md §19).
class PrayerWindow {
  const PrayerWindow({
    required this.prayer,
    required this.start,
    required this.end,
    required this.preferredUntil,
    required this.lateAt,
    required this.endingSoonFrom,
  });

  final Prayer prayer;
  final tz.TZDateTime start;
  final tz.TZDateTime end;

  /// Null when the rule is "No preferred end".
  final tz.TZDateTime? preferredUntil;

  /// Every prayer has a preferred end: the earlier one where the school has it, else the end itself
  /// (Raycast's `preferredEnd`).
  tz.TZDateTime get preferredEnd => preferredUntil ?? end;

  /// Marks after this count as late.
  final tz.TZDateTime lateAt;

  /// Start of the red "Ending soon" part of the strip.
  final tz.TZDateTime endingSoonFrom;

  bool contains(DateTime t) => !t.isBefore(start) && t.isBefore(end);

  /// The phase strip, in order, without empty parts.
  List<PhaseSegment> get segments {
    final out = <PhaseSegment>[];
    void add(PhaseKind kind, DateTime from, DateTime to) {
      if (to.isAfter(from)) out.add(PhaseSegment(kind, from, to));
    }

    final pref = preferredUntil;
    final normalEnd = pref != null && pref.isBefore(endingSoonFrom) ? pref : endingSoonFrom;
    add(PhaseKind.preferred, start, normalEnd);
    if (pref != null) add(PhaseKind.disliked, pref, endingSoonFrom);
    add(PhaseKind.endingSoon, endingSoonFrom, lateAt);
    add(PhaseKind.late, lateAt, end);
    return out;
  }
}

/// Parts of the phase strip under the Today header.
enum PhaseKind {
  /// Start to the preferred end (or to "Ending soon" when there is none).
  preferred,

  /// Preferred end to "Ending soon": amber.
  disliked,

  /// The last [PrayerRules.endingSoonMinutes] before it counts as late: red.
  endingSoon,

  /// Counted as late but still valid (only with "End of its preferred time").
  late,
}

class PhaseSegment {
  const PhaseSegment(this.kind, this.from, this.to);

  final PhaseKind kind;
  final DateTime from;
  final DateTime to;

  Duration get length => to.difference(from);
}

/// Everything Today shows for one date: the eleven times and the five
/// prayer windows.
class DayTimes {
  const DayTimes({
    required this.date,
    required this.place,
    required this.times,
    required this.ends,
    required this.windows,
    required this.sunset,
  });

  final CivilDate date;
  final Place place;

  /// Start of each row on Today, minute-rounded, in the place's zone.
  final Map<TimeKey, tz.TZDateTime> times;

  /// "Ends" column: prayers, plus Duha and Qiyam.
  final Map<TimeKey, tz.TZDateTime> ends;

  final Map<Prayer, PrayerWindow> windows;

  /// Sunset (equals Maghrib's start unless Maghrib waits for the redness).
  final tz.TZDateTime sunset;

  tz.TZDateTime operator [](TimeKey key) => times[key]!;

  PrayerWindow window(Prayer p) => windows[p]!;
}

/// Computes a day's times. Pure: same input, same output.
class PrayerEngine {
  const PrayerEngine();

  /// Minutes after sunrise when Duha starts. Matches the boards (6:27 → 6:51).
  static const duhaAfterSunrise = Duration(minutes: 24);

  /// Duha ends this long before Dhuhr (the sun at its zenith is disliked).
  static const duhaBeforeDhuhr = Duration(minutes: 10);

  /// Imsak, before Fajr.
  static const imsakBeforeFajr = Duration(minutes: 10);

  DayTimes compute(Place place, CivilDate date, PrayerRules rules) {
    final zone = place.location;
    final sun = SolarDay(date.year, date.month, date.day, place.latitude, place.longitude);
    final prev = date.addDays(-1);
    final next = date.addDays(1);
    final sunNext = SolarDay(next.year, next.month, next.day, place.latitude, place.longitude);

    final fajrAngle = _fajrAngle(rules);
    final ishaAngle = switch (rules.ishaStart) {
      IshaStart.dusk18 => 18.0,
      IshaStart.dusk17 => 17.0,
      IshaStart.dusk15 => 15.0,
      IshaStart.method || IshaStart.after90 => rules.method.ishaAngle,
    };

    final sunrise = sun.sunrise;
    final sunset = sun.sunset;
    final prevSunset = SolarDay(prev.year, prev.month, prev.day, place.latitude, place.longitude).sunset;
    final fajr = _safeFajr(sun, prevSunset, fajrAngle);
    final fajrNext = _safeFajr(sunNext, sunset, fajrAngle);
    final dhuhrSafety = switch (rules.dhuhrStart) {
      DhuhrStart.transit => 0,
      DhuhrStart.plus3 => 3,
      DhuhrStart.plus5 => 5,
    };
    final dhuhr = sun.transit.add(Duration(minutes: dhuhrSafety));
    final asr = sun.asr(rules.asrStart == AsrStart.twoShadows ? 2 : 1);
    final maghrib = switch (rules.maghribStart) {
      MaghribStart.sunset => sunset,
      MaghribStart.easternRedness => sun.eveningTwilight(rules.method.maghribAngle ?? 4) ?? sunset,
    };
    final ishaMinutes = switch (rules.ishaStart) {
      IshaStart.after90 => 90,
      IshaStart.method => rules.method.ishaMinutes,
      _ => null,
    };
    final isha = ishaMinutes != null
        ? sunset.add(Duration(minutes: ishaMinutes))
        : _safeIsha(sun, sunset, sunNext.sunrise, ishaAngle);

    final night = fajrNext.difference(sunset);
    final midnight = sunset.add(night ~/ 2);
    final firstThird = sunset.add(night ~/ 3);
    final qiyam = sunset.add(night * 2 ~/ 3);

    tz.TZDateTime local(DateTime utc) => tz.TZDateTime.from(_roundMinute(utc), zone);

    final maghribEnd = switch (rules.maghribEnd) {
      MaghribEnd.ishaStarts => isha,
      MaghribEnd.redTwilight15 => _safeIsha(sun, sunset, sunNext.sunrise, 15),
      MaghribEnd.redTwilight12 => _safeIsha(sun, sunset, sunNext.sunrise, 12),
      MaghribEnd.islamicMidnight => midnight,
    };
    final ishaEnd = rules.ishaEnd == IshaEnd.fajr ? fajrNext : midnight;

    final DateTime? fajrPref = switch (rules.fajrPreferred) {
      FajrPreferred.lightSpreads => sunrise.subtract(const Duration(minutes: 30)),
      FajrPreferred.none => null,
    };
    final DateTime? dhuhrPref = switch (rules.dhuhrPreferred) {
      DhuhrPreferred.firstThird => dhuhr.add(asr.difference(dhuhr) ~/ 3),
      DhuhrPreferred.firstHalf => dhuhr.add(asr.difference(dhuhr) ~/ 2),
      DhuhrPreferred.hourBeforeAsr => asr.subtract(const Duration(hours: 1)),
      DhuhrPreferred.shafiAsr => sun.asr(1),
      DhuhrPreferred.asrStart => asr,
      DhuhrPreferred.none => null,
    };
    final DateTime? asrPref = switch (rules.asrPreferred) {
      AsrPreferred.sunYellow => sunset.subtract(const Duration(minutes: 20)),
      // Only a preferred end when Asr starts at one shadow length.
      AsrPreferred.shadowTwice => rules.asrStart == AsrStart.oneShadow ? sun.asr(2) : null,
      AsrPreferred.none => null,
    };
    final DateTime? maghribPref = switch (rules.maghribPreferred) {
      MaghribPreferred.starsAppear => sunset.add(const Duration(minutes: 35)),
      MaghribPreferred.shortWindow => sunset.add(const Duration(minutes: 25)),
      MaghribPreferred.ishaStarts => isha,
      MaghribPreferred.none => null,
    };
    final DateTime? ishaPref = switch (rules.ishaPreferred) {
      IshaPreferred.islamicMidnight => rules.ishaEnd == IshaEnd.islamicMidnight ? null : midnight,
      IshaPreferred.firstThird => firstThird,
      IshaPreferred.none => null,
    };

    PrayerWindow window(Prayer p, DateTime start, DateTime end, DateTime? pref) {
      final s = local(start);
      final e = local(end);
      var pr = pref == null ? null : local(pref);
      // A preferred end outside the prayer's time means nothing.
      if (pr != null && (!pr.isAfter(s) || !pr.isBefore(e))) pr = null;
      final late = rules.lateAfter == LateAfter.endOfPreferred && pr != null ? pr : e;
      var soon = late.subtract(Duration(minutes: rules.endingSoonMinutes));
      if (soon.isBefore(s)) soon = s;
      return PrayerWindow(
        prayer: p,
        start: s,
        end: e,
        preferredUntil: pr,
        lateAt: late,
        endingSoonFrom: soon,
      );
    }

    final windows = {
      Prayer.fajr: window(Prayer.fajr, fajr, sunrise, fajrPref),
      Prayer.dhuhr: window(Prayer.dhuhr, dhuhr, rules.dhuhrEnd == DhuhrEnd.sunset ? sunset : asr, dhuhrPref),
      Prayer.asr: window(Prayer.asr, asr, sunset, asrPref),
      Prayer.maghrib: window(Prayer.maghrib, maghrib, maghribEnd, maghribPref),
      Prayer.isha: window(Prayer.isha, isha, ishaEnd, ishaPref),
    };

    final times = <TimeKey, tz.TZDateTime>{
      TimeKey.imsak: local(fajr.subtract(imsakBeforeFajr)),
      TimeKey.fajr: windows[Prayer.fajr]!.start,
      TimeKey.sunrise: local(sunrise),
      TimeKey.duha: local(sunrise.add(duhaAfterSunrise)),
      TimeKey.dhuhr: windows[Prayer.dhuhr]!.start,
      TimeKey.asr: windows[Prayer.asr]!.start,
      TimeKey.maghrib: windows[Prayer.maghrib]!.start,
      TimeKey.isha: windows[Prayer.isha]!.start,
      TimeKey.midnight: local(midnight),
      TimeKey.qiyam: local(qiyam),
    };
    final ends = <TimeKey, tz.TZDateTime>{
      for (final w in windows.values) w.prayer.key: w.end,
      TimeKey.duha: local(dhuhr.subtract(duhaBeforeDhuhr)),
      TimeKey.qiyam: local(fajrNext),
    };

    return DayTimes(
      date: date,
      place: place,
      times: times,
      ends: ends,
      windows: windows,
      sunset: local(sunset),
    );
  }

  /// Dawn at [angle], never earlier than the middle of the night (the
  /// "middle of the night" high-latitude rule, as adhan uses by default).
  static DateTime _safeFajr(SolarDay sun, DateTime prevSunset, double angle) {
    final sunrise = sun.sunrise;
    final safe = sunrise.subtract(sunrise.difference(prevSunset) ~/ 2);
    final t = sun.morningTwilight(angle);
    return t == null || t.isBefore(safe) ? safe : t;
  }

  /// Dusk at [angle], never later than the middle of the night.
  static DateTime _safeIsha(SolarDay sun, DateTime sunset, DateTime nextSunrise, double angle) {
    final night = nextSunrise.difference(sunset);
    final safe = sunset.add(night ~/ 2);
    final t = sun.eveningTwilight(angle);
    return t == null || t.isAfter(safe) ? safe : t;
  }

  static double _fajrAngle(PrayerRules rules) {
    // An older stored 18° under Ja'fari meant the method's own 16°.
    if (rules.method == Method.jafari && rules.fajrStart == FajrStart.dawn18) return 16;
    return switch (rules.fajrStart) {
      FajrStart.method => rules.method.fajrAngle,
      FajrStart.dawn18 => 18,
      FajrStart.dawn15 => 15,
      FajrStart.dawn19_5 => 19.5,
    };
  }

  /// Rounds to the nearest minute, the way adhan does (30 s rounds up).
  static DateTime _roundMinute(DateTime t) {
    final truncated = DateTime.utc(t.year, t.month, t.day, t.hour, t.minute);
    return t.second >= 30 ? truncated.add(const Duration(minutes: 1)) : truncated;
  }
}
