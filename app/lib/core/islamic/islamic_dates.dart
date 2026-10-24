import '../engine/day_times.dart';
import '../engine/hijri.dart';
import '../tracker/tracker.dart';

/// What kind of day it is (IslamicDates board tags and filters).
enum IslamicTag { fast, holiday, night, noFasting, hajj }

/// The events the list knows, by Hijri month and day range.
enum IslamicEventKind {
  whiteDays(0, 13, 15, {IslamicTag.fast}),
  miraj(7, 27, 27, {IslamicTag.night}, night: true),
  barat(8, 15, 15, {IslamicTag.night}, night: true),
  ramadan(9, 1, 1, {IslamicTag.fast}),
  qadr(9, 21, 29, {IslamicTag.night}, night: true),
  eidFitr(10, 1, 1, {IslamicTag.holiday, IslamicTag.noFasting}),
  shawwalFasts(10, 2, 30, {IslamicTag.fast}),
  firstTen(12, 1, 9, {IslamicTag.fast}),
  hajj(12, 8, 13, {IslamicTag.hajj}),
  arafah(12, 9, 9, {IslamicTag.fast}),
  eidAdha(12, 10, 10, {IslamicTag.holiday, IslamicTag.noFasting}),
  tashreeq(12, 11, 13, {IslamicTag.noFasting}),
  newYear(1, 1, 1, {}),
  ashura(1, 9, 10, {IslamicTag.fast, IslamicTag.holiday}),
  milad(3, 12, 12, {IslamicTag.holiday});

  const IslamicEventKind(this.month, this.from, this.to, this.tags, {this.night = false});

  /// Hijri month, 1 to 12; 0 is every month (the white days).
  final int month;
  final int from;
  final int to;
  final Set<IslamicTag> tags;

  /// Observed on the night before the day (the Islamic day begins at sunset).
  final bool night;
}

class IslamicEvent {
  const IslamicEvent(this.kind, this.start, this.end);

  final IslamicEventKind kind;

  /// Gregorian days the event covers (the day after its night for night events).
  final CivilDate start;
  final CivilDate end;
}

class IslamicMonth {
  const IslamicMonth({required this.hijri, required this.first, required this.last, required this.events});

  final HijriDate hijri;
  final CivilDate first;
  final CivilDate last;
  final List<IslamicEvent> events;
}

/// The coming year of Islamic dates from [today] in the user's calendar.
/// The white days are listed for the current or next month only, as on
/// the board; every month's start is listed.
List<IslamicMonth> islamicYear(CivilDate today, HijriCalendar cal, {int months = 13}) {
  final out = <IslamicMonth>[];
  var day = today;
  var whiteShown = false;
  for (var i = 0; i < months; i++) {
    final m = hijriMonthOf(day, cal);
    final events = <IslamicEvent>[];
    for (final k in IslamicEventKind.values) {
      final inMonth = k.month == 0 || k.month == m.hijri.month;
      if (!inMonth) continue;
      if (k == IslamicEventKind.whiteDays && whiteShown) continue;
      final start = m.first.addDays(k.from - 1);
      var end = m.first.addDays(k.to - 1);
      if (end.compareTo(m.last) > 0) end = m.last;
      if (end.compareTo(today) < 0) continue;
      if (k == IslamicEventKind.whiteDays) whiteShown = true;
      events.add(IslamicEvent(k, start, end));
    }
    events.sort((a, b) => a.start.compareTo(b.start));
    out.add(IslamicMonth(hijri: m.hijri, first: m.first, last: m.last, events: events));
    day = m.last.addDays(1);
  }
  return out;
}

/// Every Islamic date in one Hijri month ([first] to [last], Hijri month [hijriMonth]), past days
/// included: what the calendar's month view marks.
List<IslamicEvent> islamicEventsInMonth(int hijriMonth, CivilDate first, CivilDate last) {
  final events = <IslamicEvent>[];
  for (final k in IslamicEventKind.values) {
    if (k.month != 0 && k.month != hijriMonth) continue;
    final start = first.addDays(k.from - 1);
    var end = first.addDays(k.to - 1);
    if (end.compareTo(last) > 0) end = last;
    if (start.compareTo(last) > 0) continue;
    events.add(IslamicEvent(k, start, end));
  }
  events.sort((a, b) => a.start.compareTo(b.start));
  return events;
}

/// The events that fall on [day].
List<IslamicEvent> islamicEventsOn(List<IslamicEvent> events, CivilDate day) =>
    [for (final e in events) if (e.start.compareTo(day) <= 0 && e.end.compareTo(day) >= 0) e];
