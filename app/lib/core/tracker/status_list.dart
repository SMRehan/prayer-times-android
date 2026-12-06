import '../engine/day_times.dart';
import '../engine/hijri.dart';
import '../engine/prayer.dart';
import '../status.dart';
import 'tracker.dart';

/// The Week view's range: 7 days ending [offset] weeks before today (0 is the last 7 days, today included).
(CivilDate, CivilDate) weekRange(CivilDate today, int offset) {
  final last = today.addDays(-7 * offset);
  return (last.addDays(-6), last);
}

/// The five statuses a list can show, in tile order. Missed is "not prayed and not made up".
const listStatuses = [Status.jamaat, Status.onTime, Status.late, Status.missed, Status.madeUp];

enum ListSort { newestFirst, oldestFirst }

enum ListGroup { date, prayer }

/// One prayer on one day with its status.
class PrayerEntry {
  const PrayerEntry(this.date, this.prayer, this.status, {this.marked = true});

  final CivilDate date;
  final Prayer prayer;

  /// One of [listStatuses].
  final Status status;

  /// False for a prayer whose time ended with no mark: shown as missed, not stored as a mark.
  final bool marked;

  String get key => '${date.iso}/${prayer.name}';
}

Status? _fromMark(String? m) => switch (m) {
      'jamaat' => Status.jamaat,
      'ontime' => Status.onTime,
      'late' => Status.late,
      'missed' => Status.missed,
      'madeup' => Status.madeUp,
      _ => null,
    };

/// Every prayer from [from] to [to] that has one of the five statuses. [marks] is keyed `YYYY-MM-DD/<prayer>`.
/// A prayer with no mark whose time is over counts as missed from the day tracking began ([since]), as in the
/// Week, Month and Year views. [over] says whether a prayer's time has ended; without it every prayer of a day
/// before [today] counts and none of today's. Without [since] only the marks count.
List<PrayerEntry> statusEntries({
  required Map<String, String> marks,
  required CivilDate from,
  required CivilDate to,
  required CivilDate today,
  CivilDate? since,
  bool Function(CivilDate day, Prayer prayer)? over,
}) {
  final out = <PrayerEntry>[];
  for (var d = from; d.compareTo(to) <= 0; d = d.addDays(1)) {
    for (final p in Prayer.values) {
      final s = _fromMark(marks['${d.iso}/${p.name}']);
      if (s != null) {
        out.add(PrayerEntry(d, p, s));
      } else if (since != null && d.compareTo(since) >= 0 && (over?.call(d, p) ?? d.compareTo(today) < 0)) {
        out.add(PrayerEntry(d, p, Status.missed, marked: false));
      }
    }
  }
  return out;
}

/// Whether a prayer's time has ended, for [statusEntries]: every prayer before yesterday has; yesterday's and
/// today's only once their own time is over, so the one on now and those to come are not missed.
bool Function(CivilDate day, Prayer prayer) prayerOver({
  required CivilDate today,
  required DateTime now,
  required DayTimes Function(CivilDate day) times,
}) =>
    (d, p) => d.compareTo(today.addDays(-1)) < 0 || !now.isBefore(times(d).window(p).end);

/// How far back the Calendar badge, the watch and the list's default range count prayers to make up
/// (Settings › Notifications › Missed badge).
enum MissedBadge { off, last7, last30, hijriMonth, allTime }

/// The first day [badge] counts from; null counts from the first marked day (all time, and off).
CivilDate? missedBadgeStart(MissedBadge badge, CivilDate today, HijriCalendar hijri) => switch (badge) {
      MissedBadge.last7 => today.addDays(-6),
      MissedBadge.last30 => today.addDays(-29),
      MissedBadge.hijriMonth => hijriMonthOf(today, hijri).first,
      MissedBadge.allTime || MissedBadge.off => null,
    };

/// [owedKeys] over the range [badge] chooses: the one count for the badge and the watch. Off counts nothing.
List<String> owedKeysFor(
  MissedBadge badge, {
  required Map<String, String> marks,
  required CivilDate today,
  required CivilDate? since,
  required HijriCalendar hijri,
  bool Function(CivilDate day, Prayer prayer)? over,
}) =>
    badge == MissedBadge.off
        ? const []
        : owedKeys(marks: marks, today: today, since: since, from: missedBadgeStart(badge, today, hijri), over: over);

/// The prayers still to make up, as mark keys (`YYYY-MM-DD/<prayer>`), oldest first: the one definition behind
/// the Calendar badge, the watch's list and the status list. A prayer is missed when it was marked missed, or its
/// time ended with no mark, from the first day anything was marked ([since]) on, or from [from] if later; a made up prayer is not.
/// Without [since] (nothing marked yet) nothing is owed, so a new install does not start with a count.
List<String> owedKeys({
  required Map<String, String> marks,
  required CivilDate today,
  required CivilDate? since,
  CivilDate? from,
  bool Function(CivilDate day, Prayer prayer)? over,
}) {
  if (since == null) return const [];
  // [from] only narrows: nothing is counted before the first marked day.
  final start = from != null && from.compareTo(since) > 0 ? from : since;
  return [
    for (final e in statusEntries(marks: marks, from: start, to: today, today: today, since: since, over: over))
      if (e.status == Status.missed) e.key,
  ];
}

/// Entries for the chosen [prayers] only (all five when it is empty).
List<PrayerEntry> forPrayers(Iterable<PrayerEntry> entries, Set<Prayer> prayers) =>
    prayers.isEmpty ? entries.toList() : [for (final e in entries) if (prayers.contains(e.prayer)) e];

/// How many entries each status has: the tile counts.
Map<Status, int> listCounts(Iterable<PrayerEntry> entries) {
  final counts = {for (final s in listStatuses) s: 0};
  for (final e in entries) {
    counts[e.status] = counts[e.status]! + 1;
  }
  return counts;
}

/// The entries with [status], ordered by date (then Fajr to Isha) in the chosen [sort].
List<PrayerEntry> sortedFor(Iterable<PrayerEntry> entries, Status status, ListSort sort) {
  final list = [for (final e in entries) if (e.status == status) e];
  list.sort((a, b) {
    final d = a.date.compareTo(b.date);
    if (d != 0) return sort == ListSort.newestFirst ? -d : d;
    return a.prayer.index.compareTo(b.prayer.index);
  });
  return list;
}

/// A run of entries under one heading: a day, or a prayer.
class EntryGroup {
  const EntryGroup({this.date, this.prayer, required this.entries});

  final CivilDate? date;
  final Prayer? prayer;
  final List<PrayerEntry> entries;
}

/// [sorted] (see [sortedFor]) in groups: one per day in the order given, or one per prayer, Fajr to Isha.
List<EntryGroup> groupEntries(List<PrayerEntry> sorted, ListGroup group) {
  if (group == ListGroup.prayer) {
    return [
      for (final p in Prayer.values)
        if (sorted.any((e) => e.prayer == p)) EntryGroup(prayer: p, entries: [for (final e in sorted) if (e.prayer == p) e]),
    ];
  }
  final out = <EntryGroup>[];
  for (final e in sorted) {
    if (out.isNotEmpty && out.last.date == e.date) {
      out.last.entries.add(e);
    } else {
      out.add(EntryGroup(date: e.date, entries: [e]));
    }
  }
  return out;
}
