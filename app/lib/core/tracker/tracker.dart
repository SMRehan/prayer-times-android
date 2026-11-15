import '../engine/day_times.dart';
import '../engine/hijri.dart';
import '../engine/prayer.dart';
import '../status.dart';

/// One day in the tracker: a status for each of the five prayers.
class TrackerDay {
  const TrackerDay(this.date, this.statuses, {this.tracked = true});

  /// False before the first day anything was marked: such days are not
  /// shown as missed.
  final bool tracked;

  final CivilDate date;

  /// Fajr to Isha, in order.
  final List<Status> statuses;

  /// What to draw: a prayer whose time ended without a mark is missed on a tracked day, so it is red, not grey.
  List<Status> get shown => [for (final s in statuses) s == Status.unmarked && tracked ? Status.missed : s];

  /// Prayers prayed in any way (with jamaat, on time, late or made up).
  int get prayed => statuses.where(isPrayed).length;

  /// A past day with nothing prayed: all missed or nothing marked (DESIGN.md §13).
  bool get zero => tracked && statuses.every((s) => s == Status.missed || s == Status.unmarked);
}

bool isPrayed(Status s) => s == Status.jamaat || s == Status.onTime || s == Status.late || s == Status.madeUp;

Status _fromMark(String? m) => switch (m) {
      'jamaat' => Status.jamaat,
      'ontime' => Status.onTime,
      'late' => Status.late,
      'missed' => Status.missed,
      'madeup' => Status.madeUp,
      _ => Status.unmarked,
    };

/// Builds the tracker days from [from] to [to] inclusive. [marks] is keyed
/// `YYYY-MM-DD/<prayer>`. On [today], a prayer not yet marked is "now" while
/// it is current and "later" before it starts; future days are all "later".
List<TrackerDay> trackerDays({
  required CivilDate from,
  required CivilDate to,
  required CivilDate today,
  required Map<String, String> marks,
  DayTimes? todayTimes,
  DateTime? now,
  CivilDate? since,
}) {
  final out = <TrackerDay>[];
  for (var d = from; d.compareTo(to) <= 0; d = d.addDays(1)) {
    final statuses = <Status>[];
    for (final p in Prayer.values) {
      final m = marks['${d.iso}/${p.name}'];
      if (m != null && m != 'none') {
        statuses.add(_fromMark(m));
      } else if (d.compareTo(today) > 0) {
        statuses.add(Status.later);
      } else if (d == today && todayTimes != null && now != null) {
        final w = todayTimes.window(p);
        statuses.add(now.isBefore(w.start) ? Status.later : (w.contains(now) ? Status.now : Status.unmarked));
      } else {
        statuses.add(Status.unmarked);
      }
    }
    out.add(TrackerDay(d, statuses, tracked: since != null && d.compareTo(since) >= 0));
  }
  return out;
}

/// Counts of each status, for the Week and Month summaries. A prayer whose time ended without a
/// mark counts as missed on a tracked day (as the Raycast extension does).
Map<Status, int> statusCounts(Iterable<TrackerDay> days) {
  final counts = {for (final s in [Status.jamaat, Status.onTime, Status.late, Status.missed, Status.madeUp]) s: 0};
  for (final d in days) {
    for (var s in d.statuses) {
      if (s == Status.unmarked && d.tracked) s = Status.missed;
      if (counts.containsKey(s)) counts[s] = counts[s]! + 1;
    }
  }
  return counts;
}

/// The Gregorian dates of the Hijri month that contains [date].
({CivilDate first, CivilDate last, HijriDate hijri}) hijriMonthOf(CivilDate date, HijriCalendar cal) {
  final h = cal.of(date);
  final first = date.addDays(-(h.day - 1));
  var last = first;
  for (var i = 1; i <= 30; i++) {
    final next = first.addDays(i);
    final hn = cal.of(next);
    if (hn.month != h.month) break;
    last = next;
  }
  return (first: first, last: last, hijri: cal.of(first));
}

/// How prayers were prayed: counts by status.
class StatusTally {
  const StatusTally({this.jamaat = 0, this.onTime = 0, this.late = 0, this.missed = 0, this.madeUp = 0});

  final int jamaat;
  final int onTime;
  final int late;
  final int missed;
  final int madeUp;

  int get total => jamaat + onTime + late + missed + madeUp;

  /// Prayed in time: with jamaat or on time.
  int get inTime => jamaat + onTime;

  StatusTally add(String status) => StatusTally(
        jamaat: jamaat + (status == 'jamaat' ? 1 : 0),
        onTime: onTime + (status == 'ontime' ? 1 : 0),
        late: late + (status == 'late' ? 1 : 0),
        missed: missed + (status == 'missed' ? 1 : 0),
        madeUp: madeUp + (status == 'madeup' ? 1 : 0),
      );

  /// A share of the total, 0 to 1; 0 when nothing is marked.
  double share(int part) => total == 0 ? 0 : part / total;
}

/// A year of marks by month (Jan = index 0) and by prayer (Fajr = 0), for
/// the Year view's Months and Prayers pages. [marks] is keyed
/// `YYYY-MM-DD/<prayer>`; marks from other years are ignored. As in the Week and Month views, a prayer
/// with no mark counts as missed once its time is over, from the day tracking began ([since]); the prayer
/// on now and those still to come do not. [over] says whether a prayer's time has ended; without it
/// every prayer of a day before [today] counts and none of today's. Without [since] or [today] only the
/// marks count.
({List<StatusTally> months, List<StatusTally> prayers, StatusTally all}) yearStats(
  int year,
  Map<String, String> marks, {
  CivilDate? since,
  CivilDate? today,
  bool Function(CivilDate day, Prayer prayer)? over,
}) {
  final months = List.filled(12, const StatusTally());
  final prayers = List.filled(5, const StatusTally());
  var all = const StatusTally();
  for (final e in marks.entries) {
    final parts = e.key.split('/');
    if (parts.length != 2 || !parts[0].startsWith('$year-')) continue;
    final month = int.tryParse(parts[0].substring(5, 7));
    final prayer = Prayer.values.where((p) => p.name == parts[1]).firstOrNull;
    if (month == null || month < 1 || month > 12 || prayer == null) continue;
    months[month - 1] = months[month - 1].add(e.value);
    prayers[prayer.index] = prayers[prayer.index].add(e.value);
    all = all.add(e.value);
  }
  if (since != null && today != null) {
    final jan1 = CivilDate(year, 1, 1);
    var d = since.compareTo(jan1) > 0 ? since : jan1;
    for (; d.year == year && d.compareTo(today) <= 0; d = d.addDays(1)) {
      for (final p in Prayer.values) {
        final m = marks['${d.iso}/${p.name}'];
        if (m != null && m != 'none') continue;
        if (!(over?.call(d, p) ?? d.compareTo(today) < 0)) continue;
        months[d.month - 1] = months[d.month - 1].add('missed');
        prayers[p.index] = prayers[p.index].add('missed');
        all = all.add('missed');
      }
    }
  }
  return (months: months, prayers: prayers, all: all);
}

/// The days a summary counts: every day before [today], plus today once all five are prayed, so an
/// unfinished day doesn't drag the totals down (Raycast's "last 7 days").
List<TrackerDay> countedDays(Iterable<TrackerDay> days, CivilDate today) =>
    [for (final d in days) if (d.date.compareTo(today) < 0 || (d.date == today && d.prayed == 5)) d];

/// Consecutive days, ending at the last of [days], with all five prayers prayed.
int fullDayStreak(List<TrackerDay> days) {
  var n = 0;
  for (var i = days.length - 1; i >= 0 && days[i].prayed == 5; i--) {
    n++;
  }
  return n;
}
