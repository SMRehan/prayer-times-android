import 'dart:math' as math;

import 'package:timezone/timezone.dart' as tz;

import '../jamaat/timetable.dart';
import 'day_times.dart';
import 'prayer.dart';
import 'rule_expr.dart';

/// A wall-clock time, e.g. 1:30 PM.
class ClockTime {
  const ClockTime(this.hour, this.minute);

  final int hour;
  final int minute;

  int get minutes => hour * 60 + minute;

  /// `13:30`
  String get hm => '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  static ClockTime? parse(Object? raw) {
    if (raw is! String) return null;
    final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(raw);
    if (m == null) return null;
    final h = int.parse(m[1]!), mi = int.parse(m[2]!);
    if (h > 23 || mi > 59) return null;
    return ClockTime(h, mi);
  }

  @override
  bool operator ==(Object other) => other is ClockTime && other.minutes == minutes;

  @override
  int get hashCode => minutes;
}

/// The base rule for a prayer's jamaat (docs/research/jamaat-times.md).
sealed class JamaatBase {
  const JamaatBase();
}

/// Always at the same clock time.
class FixedTime extends JamaatBase {
  const FixedTime(this.time);
  final ClockTime time;
}

/// N minutes after the prayer starts (the adhan).
class AfterStart extends JamaatBase {
  const AfterStart(this.minutes);
  final int minutes;
}

/// N minutes before sunrise (Fajr) or before the prayer's time ends.
class BeforeEnd extends JamaatBase {
  const BeforeEnd(this.minutes);
  final int minutes;
}

/// Once a week: the latest start that week plus N minutes, so the time only
/// moves on [weekStartsOn] (DateTime.saturday by default).
class Weekly extends JamaatBase {
  const Weekly(this.minutes, {this.weekStartsOn = DateTime.saturday});
  final int minutes;
  final int weekStartsOn;
}

/// Combined prayers, as most Shia masjids pray them: N minutes after the earlier prayer's jamaat
/// (Asr after Dhuhr's, Isha after Maghrib's).
class AfterJamaatOf extends JamaatBase {
  const AfterJamaatOf(this.minutes);
  final int minutes;

  /// The prayer this one follows, or null for a prayer that cannot be combined.
  static Prayer? earlier(Prayer p) => switch (p) {
        Prayer.asr => Prayer.dhuhr,
        Prayer.isha => Prayer.maghrib,
        _ => null,
      };
}

/// The jamaat time as a formula (rule_expr.dart): `ceil(start, 15) + 15` rounds the start up to 15 and adds
/// 15 minutes. The names it can use are in [JamaatResolver.expressionNames].
class Expression extends JamaatBase {
  const Expression(this.source);
  final String source;

  /// The longest formula kept.
  static const maxLength = 300;
}

enum RoundingMode { down, nearest, up }

class Rounding {
  const Rounding(this.step, this.mode);

  /// No rounding.
  static const none = Rounding(0, RoundingMode.nearest);

  /// 0, 5, 10 or 15 minutes.
  final int step;
  final RoundingMode mode;

  int apply(int minutes) {
    if (step <= 1) return minutes;
    final r = minutes % step;
    if (r == 0) return minutes;
    return switch (mode) {
      RoundingMode.down => minutes - r,
      RoundingMode.up => minutes - r + step,
      RoundingMode.nearest => r * 2 >= step ? minutes - r + step : minutes - r,
    };
  }
}

/// One prayer's jamaat rule: base, rounding and limits.
class JamaatRule {
  const JamaatRule(
    this.base, {
    this.rounding = Rounding.none,
    this.notBefore,
    this.notAfter,
    this.minAfterStart = 0,
  });

  final JamaatBase base;
  final Rounding rounding;
  final ClockTime? notBefore;
  final ClockTime? notAfter;

  /// Never less than this many minutes after the adhan. Protects the adhan
  /// and sunnah when a rule lands too close to the start.
  final int minAfterStart;

  Map<String, Object?> toJson() => {
        'base': switch (base) {
          FixedTime(:final time) => {'kind': 'fixed', 'time': time.hm},
          AfterStart(:final minutes) => {'kind': 'afterStart', 'minutes': minutes},
          BeforeEnd(:final minutes) => {'kind': 'beforeEnd', 'minutes': minutes},
          Weekly(:final minutes, :final weekStartsOn) => {'kind': 'weekly', 'minutes': minutes, 'weekStartsOn': weekStartsOn},
          AfterJamaatOf(:final minutes) => {'kind': 'afterJamaat', 'minutes': minutes},
          Expression(:final source) => {'kind': 'expr', 'source': source},
        },
        'round': rounding.step,
        'roundMode': rounding.mode.name,
        'notBefore': notBefore?.hm,
        'notAfter': notAfter?.hm,
        'minAfterStart': minAfterStart,
      };

  static JamaatRule? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final b = raw['base'];
    if (b is! Map) return null;
    int n(Object? v, int d) => v is num ? v.toInt() : d;
    final JamaatBase? base = switch (b['kind']) {
      'fixed' => ClockTime.parse(b['time']) == null ? null : FixedTime(ClockTime.parse(b['time'])!),
      'afterStart' => AfterStart(n(b['minutes'], 10).clamp(0, 180)),
      'beforeEnd' => BeforeEnd(n(b['minutes'], 30).clamp(0, 180)),
      'weekly' => Weekly(n(b['minutes'], 10).clamp(0, 180), weekStartsOn: n(b['weekStartsOn'], DateTime.saturday).clamp(1, 7)),
      'afterJamaat' => AfterJamaatOf(n(b['minutes'], 10).clamp(0, 180)),
      'expr' => b['source'] is String && (b['source'] as String).trim().isNotEmpty
          ? Expression((b['source'] as String).trim().substring(0, math.min((b['source'] as String).trim().length, Expression.maxLength)))
          : null,
      _ => null,
    };
    if (base == null) return null;
    final step = n(raw['round'], 0);
    return JamaatRule(
      base,
      rounding: Rounding(const [0, 5, 10, 15].contains(step) ? step : 0,
          RoundingMode.values.where((m) => m.name == raw['roundMode']).firstOrNull ?? RoundingMode.nearest),
      notBefore: ClockTime.parse(raw['notBefore']),
      notAfter: ClockTime.parse(raw['notAfter']),
      minAfterStart: n(raw['minAfterStart'], 0).clamp(0, 60),
    );
  }
}

/// Jumu'ah: the khutbah and up to three jamaats.
class JumuahRule {
  const JumuahRule({required this.khutbah, required this.jamaats});

  final ClockTime khutbah;
  final List<ClockTime> jamaats;
}

/// A dated change that wins over the rule: Ramadan, a season, or one day
/// (Jamaat board, "Exceptions").
class JamaatException {
  const JamaatException({required this.prayer, required this.from, required this.to, required this.time});

  final Prayer prayer;

  /// First and last day, inclusive.
  final CivilDate from;
  final CivilDate to;
  final ClockTime time;

  bool covers(CivilDate d) => d.compareTo(from) >= 0 && d.compareTo(to) <= 0;

  Map<String, Object?> toJson() => {'prayer': prayer.name, 'from': from.iso, 'to': to.iso, 'time': time.hm};

  static JamaatException? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final p = Prayer.values.where((x) => x.name == raw['prayer']).firstOrNull;
    final t = ClockTime.parse(raw['time']);
    final f = raw['from'], to = raw['to'];
    if (p == null || t == null || f is! String || to is! String) return null;
    try {
      return JamaatException(prayer: p, from: CivilDate.parse(f), to: CivilDate.parse(to), time: t);
    } catch (_) {
      return null;
    }
  }
}

/// A masjid's rules for all five prayers plus Jumu'ah.
class JamaatSchedule {
  const JamaatSchedule({required this.rules, this.jumuah, this.masjid, this.exceptions = const [], this.timetable});

  /// Dated changes, newest last; a later one wins where two overlap.
  final List<JamaatException> exceptions;

  /// The masjid's published timetable, if imported: wins over the rules on
  /// the days it covers.
  final JamaatTimetable? timetable;

  JamaatSchedule _copy({
    Map<Prayer, JamaatRule>? rules,
    Object? jumuah = _keep,
    Object? masjid = _keep,
    List<JamaatException>? exceptions,
    Object? timetable = _keep,
  }) =>
      JamaatSchedule(
        rules: rules ?? this.rules,
        jumuah: identical(jumuah, _keep) ? this.jumuah : jumuah as JumuahRule?,
        masjid: identical(masjid, _keep) ? this.masjid : masjid as String?,
        exceptions: exceptions ?? this.exceptions,
        timetable: identical(timetable, _keep) ? this.timetable : timetable as JamaatTimetable?,
      );

  JamaatSchedule withTimetable(JamaatTimetable? t) => _copy(timetable: t);

  static const _keep = Object();

  JamaatSchedule withExceptions(List<JamaatException> e) => _copy(exceptions: e);

  /// The masjid's name, as the user typed it.
  final String? masjid;

  /// The demo masjid on the Jamaat board.
  static const demo = JamaatSchedule(
    rules: {
      Prayer.fajr: JamaatRule(BeforeEnd(60), rounding: Rounding(5, RoundingMode.down), minAfterStart: 10),
      Prayer.dhuhr: JamaatRule(FixedTime(ClockTime(13, 30))),
      Prayer.asr: JamaatRule(AfterStart(15), rounding: Rounding(5, RoundingMode.down)),
      Prayer.maghrib: JamaatRule(AfterStart(5)),
      Prayer.isha: JamaatRule(Weekly(10), rounding: Rounding(5, RoundingMode.down)),
    },
    jumuah: JumuahRule(khutbah: ClockTime(13, 15), jamaats: [ClockTime(13, 30), ClockTime(14, 15)]),
  );

  final Map<Prayer, JamaatRule> rules;
  final JumuahRule? jumuah;

  JamaatSchedule withRule(Prayer p, JamaatRule? rule) {
    final next = {...rules};
    if (rule == null) {
      next.remove(p);
    } else {
      next[p] = rule;
    }
    return _copy(rules: next);
  }

  JamaatSchedule withMasjid(String? name) => _copy(masjid: name);

  JamaatSchedule withJumuah(JumuahRule? j) => _copy(jumuah: j);

  Map<String, Object?> toJson() => {
        'masjid': masjid,
        'rules': {for (final e in rules.entries) e.key.name: e.value.toJson()},
        'jumuah': jumuah == null
            ? null
            : {'khutbah': jumuah!.khutbah.hm, 'jamaats': [for (final j in jumuah!.jamaats) j.hm]},
        'exceptions': [for (final e in exceptions) e.toJson()],
        'timetable': timetable?.toJson(),
      };

  static JamaatSchedule fromJson(Object? raw, [JamaatSchedule fallback = demo]) {
    if (raw is! Map) return fallback;
    final rules = <Prayer, JamaatRule>{};
    final r = raw['rules'];
    if (r is Map) {
      for (final p in Prayer.values) {
        final rule = JamaatRule.fromJson(r[p.name]);
        if (rule != null) rules[p] = rule;
      }
    }
    JumuahRule? jumuah;
    final j = raw['jumuah'];
    if (j is Map) {
      final k = ClockTime.parse(j['khutbah']);
      final js = [for (final x in (j['jamaats'] as List? ?? const [])) ClockTime.parse(x)].whereType<ClockTime>().toList();
      if (k != null && js.isNotEmpty) jumuah = JumuahRule(khutbah: k, jamaats: js.take(3).toList());
    }
    return JamaatSchedule(
      rules: rules,
      jumuah: jumuah,
      masjid: raw['masjid'] as String?,
      exceptions: [for (final e in (raw['exceptions'] as List? ?? const [])) JamaatException.fromJson(e)]
          .whereType<JamaatException>()
          .toList(),
      timetable: JamaatTimetable.fromJson(raw['timetable']),
    );
  }
}

/// Works out jamaat times from a [JamaatSchedule].
class JamaatResolver {
  JamaatResolver(this.schedule, this.timesFor);

  final JamaatSchedule schedule;

  /// The engine's times for any date (needed by weekly rules).
  final DayTimes Function(CivilDate date) timesFor;

  /// The jamaat for [prayer] on [day], or null if the masjid has no rule.
  /// On Fridays Dhuhr gives Jumu'ah's first jamaat.
  tz.TZDateTime? jamaat(DayTimes day, Prayer prayer) {
    final window = day.window(prayer);
    final zone = window.start.location;
    tz.TZDateTime at(int minutesOfDay) =>
        tz.TZDateTime(zone, day.date.year, day.date.month, day.date.day).add(Duration(minutes: minutesOfDay));
    int minutesOf(tz.TZDateTime t) =>
        t.difference(tz.TZDateTime(zone, day.date.year, day.date.month, day.date.day)).inMinutes;

    // Friday's Dhuhr is Jumu'ah: the timetable's time, else the Jumu'ah rule;
    // a Dhuhr exception (winter time) is for the other days.
    // Elsewhere: exceptions win, then the masjid's timetable, then the rules.
    final jumuah = prayer == Prayer.dhuhr && day.date.isFriday && schedule.jumuah != null;
    if (!jumuah) {
      final exception = schedule.exceptions.where((e) => e.prayer == prayer && e.covers(day.date)).lastOrNull;
      if (exception != null) return at(exception.time.minutes);
    }
    final table = schedule.timetable?.at(day.date, prayer);
    if (table != null) return at(table.minutes);
    if (jumuah) return at(schedule.jumuah!.jamaats.first.minutes);
    final rule = schedule.rules[prayer];
    if (rule == null) return null;

    final startMin = minutesOf(window.start);
    // Round the base time first, then add (Raycast's floor5+15: 5:01 rounds to 5:00, then 5:15).
    int m;
    try {
      m = switch (rule.base) {
      FixedTime(:final time) => time.minutes,
      AfterStart(:final minutes) => rule.rounding.apply(startMin) + minutes,
      BeforeEnd(:final minutes) => rule.rounding.apply(minutesOf(window.end) - minutes),
      Weekly(:final minutes, :final weekStartsOn) =>
        rule.rounding.apply(_latestStartThisWeek(day.date, prayer, weekStartsOn)) + minutes,
      AfterJamaatOf(:final minutes) => () {
          final earlier = AfterJamaatOf.earlier(prayer);
          final e = earlier == null ? null : jamaat(day, earlier);
          return e == null ? -1 : minutesOf(e) + minutes;
        }(),
      Expression(:final source) => _evaluate(day, prayer, source),
    };
    } on ExprError {
      // A formula that does not work gives no jamaat time (the rule editor shows why).
      return null;
    }
    if (rule.base is AfterJamaatOf) {
      if (m < 0) return null;
      // Before this prayer's own start: kept only where the two share their time, i.e. the earlier
      // prayer's time runs into this one (Ja'fari: Dhuhr until sunset, Maghrib until midnight).
      final shared = day.window(AfterJamaatOf.earlier(prayer)!).end.isAfter(window.start);
      if (m < startMin && !shared) return null;
      return at(m);
    }
    if (rule.notBefore != null && m < rule.notBefore!.minutes) m = rule.notBefore!.minutes;
    if (rule.notAfter != null && m > rule.notAfter!.minutes) m = rule.notAfter!.minutes;
    if (m < startMin + rule.minAfterStart) m = startMin + rule.minAfterStart;
    return at(m);
  }

  /// The names a formula can use, all in minutes after midnight of the day unless noted: `start`, `end`,
  /// `preferred_end` (the end where the school has none), `fajr_start` ... `isha_start`, `fajr_end` ...
  /// `isha_end`, `sunrise`, `sunset`, `midnight`, `latest_start_week` (this prayer's latest start in the
  /// week, as the weekly rule uses), `weekday` (Monday 1 to Sunday 7), `is_friday` (1 or 0), `day`,
  /// `month`, and the jamaat of each earlier prayer (`fajr_jamaat`, `dhuhr_jamaat`, ...).
  static const expressionNames = [
    'start', 'end', 'preferred_end', 'sunrise', 'sunset', 'midnight', 'latest_start_week', 'weekday', 'is_friday',
    'day', 'month', 'fajr_start', 'dhuhr_start', 'asr_start', 'maghrib_start', 'isha_start', 'fajr_end', 'dhuhr_end',
    'asr_end', 'maghrib_end', 'isha_end', 'fajr_jamaat', 'dhuhr_jamaat', 'asr_jamaat', 'maghrib_jamaat',
  ];

  /// Why [source] gives no time for [prayer] on [day], or null when it works.
  String? expressionError(DayTimes day, Prayer prayer, String source) {
    try {
      _evaluate(day, prayer, source);
      return null;
    } on ExprError catch (e) {
      return e.toString();
    }
  }

  int _evaluate(DayTimes day, Prayer prayer, String source) {
    final zone = day.window(prayer).start.location;
    final midnight = tz.TZDateTime(zone, day.date.year, day.date.month, day.date.day);
    num mins(tz.TZDateTime t) => t.difference(midnight).inMinutes;
    final w = day.window(prayer);
    final names = <String, num Function()>{
      'start': () => mins(w.start),
      'end': () => mins(w.end),
      'preferred_end': () => mins(w.preferredEnd),
      'sunrise': () => mins(day[TimeKey.sunrise]),
      'sunset': () => mins(day.sunset),
      'midnight': () => mins(day[TimeKey.midnight]),
      'latest_start_week': () => _latestStartThisWeek(day.date, prayer, DateTime.saturday),
      'weekday': () => day.date.weekday,
      'is_friday': () => day.date.isFriday ? 1 : 0,
      'day': () => day.date.day,
      'month': () => day.date.month,
      for (final p in Prayer.values) ...{
        '${p.name}_start': () => mins(day.window(p).start),
        '${p.name}_end': () => mins(day.window(p).end),
        '${p.name}_jamaat': () {
          if (p.index >= prayer.index) throw ExprError("'${p.name}_jamaat' is only available to prayers after ${p.name}");
          final j = jamaat(day, p);
          if (j == null) throw ExprError('There is no jamaat time for ${p.name}');
          return mins(j);
        },
      },
    };
    final v = RuleExpression.cached(source).evaluate(names).round();
    if (v < 0 || v > 2 * 1440) throw ExprError('The result ($v minutes) is outside the day');
    return v;
  }

  int _latestStartThisWeek(CivilDate date, Prayer prayer, int weekStartsOn) {
    final back = (date.weekday - weekStartsOn) % 7;
    final first = date.addDays(-back);
    var latest = 0;
    for (var i = 0; i < 7; i++) {
      final d = first.addDays(i);
      final start = timesFor(d).window(prayer).start;
      final mins = start.hour * 60 + start.minute;
      if (mins > latest) latest = mins;
    }
    return latest;
  }
}

/// Auto-silent window: from [before] min before jamaat to [after] min after,
/// never starting before the adhan (review.md J1).
({tz.TZDateTime from, tz.TZDateTime to}) silentWindow(
  tz.TZDateTime start,
  tz.TZDateTime jamaat, {
  int before = 2,
  int after = 15,
}) {
  var from = jamaat.subtract(Duration(minutes: before));
  if (from.isBefore(start)) from = start;
  return (from: from, to: jamaat.add(Duration(minutes: after)));
}
