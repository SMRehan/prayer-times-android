import '../engine/day_times.dart';
import '../engine/jamaat.dart';
import '../engine/prayer.dart';

/// What a reminder is timed from (AgendaAdd board): a prayer, or sunrise.
enum ReminderAnchor {
  fajr,
  sunrise,
  dhuhr,
  asr,
  maghrib,
  isha;

  Prayer? get prayer => switch (this) {
        fajr => Prayer.fajr,
        dhuhr => Prayer.dhuhr,
        asr => Prayer.asr,
        maghrib => Prayer.maghrib,
        isha => Prayer.isha,
        sunrise => null,
      };
}

/// A user's own reminder, timed from a prayer's start or its jamaat
/// (Reminders tab, Agenda and AgendaAdd boards).
class Reminder {
  const Reminder({
    required this.id,
    required this.title,
    this.anchor = ReminderAnchor.asr,
    this.fromJamaat = true,
    this.offset = -10,
    this.days = const {},
    this.alarm = false,
    this.on = true,
  });

  final String id;
  final String title;
  final ReminderAnchor anchor;

  /// From the jamaat rather than the start; falls back to the start on a
  /// day with no jamaat time.
  final bool fromJamaat;

  /// Minutes; negative is before.
  final int offset;

  /// Weekdays it repeats on, 1 (Mon) to 7 (Sun); empty is every day.
  final Set<int> days;

  /// Alarm sound rather than a notification.
  final bool alarm;
  final bool on;

  Reminder copyWith({
    String? title,
    ReminderAnchor? anchor,
    bool? fromJamaat,
    int? offset,
    Set<int>? days,
    bool? alarm,
    bool? on,
  }) =>
      Reminder(
        id: id,
        title: title ?? this.title,
        anchor: anchor ?? this.anchor,
        fromJamaat: fromJamaat ?? this.fromJamaat,
        offset: (offset ?? this.offset).clamp(-180, 180),
        days: days ?? this.days,
        alarm: alarm ?? this.alarm,
        on: on ?? this.on,
      );

  /// When it fires on [day], or null if it doesn't repeat that weekday.
  DateTime? at(DayTimes day, JamaatResolver jamaat) {
    if (days.isNotEmpty && !days.contains(day.date.weekday)) return null;
    final p = anchor.prayer;
    final DateTime base;
    if (p == null) {
      base = day[TimeKey.sunrise];
    } else {
      base = (fromJamaat ? jamaat.jamaat(day, p) : null) ?? day.window(p).start;
    }
    return base.add(Duration(minutes: offset));
  }

  /// The next time it fires after [now], looking a week ahead.
  DateTime? next(DateTime now, CivilDate today, DayTimes Function(CivilDate) times, JamaatResolver jamaat) {
    if (!on) return null;
    for (var i = 0; i < 8; i++) {
      final t = at(times(today.addDays(i)), jamaat);
      if (t != null && t.isAfter(now)) return t;
    }
    return null;
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'anchor': anchor.name,
        'fromJamaat': fromJamaat,
        'offset': offset,
        'days': days.toList()..sort(),
        'alarm': alarm,
        'on': on,
      };

  static Reminder? fromJson(Object? raw) {
    if (raw is! Map || raw['id'] is! String) return null;
    return Reminder(
      id: raw['id'] as String,
      title: raw['title'] as String? ?? '',
      anchor: ReminderAnchor.values.where((a) => a.name == raw['anchor']).firstOrNull ?? ReminderAnchor.asr,
      fromJamaat: raw['fromJamaat'] as bool? ?? true,
      offset: ((raw['offset'] as num?) ?? -10).toInt().clamp(-180, 180),
      days: {for (final d in (raw['days'] as List? ?? const [])) if (d is int && d >= 1 && d <= 7) d},
      alarm: raw['alarm'] as bool? ?? false,
      on: raw['on'] as bool? ?? true,
    );
  }
}
