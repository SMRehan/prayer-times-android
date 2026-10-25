import 'day_times.dart';

/// The four stretches of a prayer's time (DESIGN.md §3.2): dark green until the preferred end is near,
/// light green until it ends, yellow after it, red for the last "Ending soon" minutes. Jamaat is a marker,
/// not a stretch.
enum Period { dark, light, yellow, red }

/// What a countdown aims at, in the order they come.
enum Target { start, jamaat, pref, soon, end }

/// One prayer's boundaries and stretches, from the preferred-end warning minutes and the Ending soon minutes.
///
/// A school's earlier preferred end always stands, even inside the Ending soon stretch: yellow runs from it
/// to the end, and red begins only where Ending soon is later than the preferred end. With no earlier
/// preferred end the preferred time is taken to end where Ending soon begins: dark green, light green, red.
/// Every boundary lies inside the prayer; a window shorter than Ending soon is red throughout.
class PrayerPeriods {
  factory PrayerPeriods(PrayerWindow w, {DateTime? jamaat, int warnMinutes = 15, int soonMinutes = 30}) {
    DateTime clamp(DateTime t, DateTime lo, DateTime hi) => t.isBefore(lo) ? lo : (t.isAfter(hi) ? hi : t);
    final start = w.start;
    final end = w.end;
    final soonAt = clamp(end.subtract(Duration(minutes: soonMinutes)), start, end);
    final pref = w.preferredUntil;
    final hasPref = pref != null;
    final prefEnd = hasPref ? clamp(pref, start, end) : soonAt;
    // Red starts at Ending soon, unless the preferred end is later: then yellow runs to the end.
    final red = soonAt.isAfter(prefEnd) || !hasPref ? soonAt : end;
    final warn = clamp(prefEnd.subtract(Duration(minutes: warnMinutes)), start, prefEnd);
    final jam = jamaat != null && jamaat.isAfter(start) && jamaat.isBefore(end) ? jamaat : null;
    return PrayerPeriods._(start, warn, prefEnd, red, end, jam, hasPref);
  }

  const PrayerPeriods._(this.start, this.warn, this.prefEnd, this.soon, this.end, this.jamaat, this.hasPref);

  final DateTime start;

  /// Dark green ends and light green begins.
  final DateTime warn;

  /// Light green ends and yellow begins.
  final DateTime prefEnd;

  /// Red begins (Ending soon), or the end when yellow runs to it.
  final DateTime soon;
  final DateTime end;

  /// Inside the prayer, or null.
  final DateTime? jamaat;

  /// The school has an earlier preferred end: it is a time to show and a moment to count to.
  final bool hasPref;

  /// The stretches in order, without empty ones.
  List<({DateTime from, DateTime to, Period period})> get segments => [
        for (final s in [
          (from: start, to: warn, period: Period.dark),
          (from: warn, to: prefEnd, period: Period.light),
          (from: prefEnd, to: soon, period: Period.yellow),
          (from: soon, to: end, period: Period.red),
        ])
          if (s.to.isAfter(s.from)) s,
      ];

  /// The stretch [t] is in; the first before the start, the last after the end.
  Period at(DateTime t) {
    if (soon.isBefore(end) && !t.isBefore(soon)) return Period.red;
    if (!t.isBefore(prefEnd) && prefEnd.isAfter(start)) return Period.yellow;
    if (!t.isBefore(warn)) return Period.light;
    return Period.dark;
  }

  /// The next moment a countdown aims at after [now]: the start, jamaat, the preferred end (when the school
  /// has one), Ending soon (only where red begins there), the end. Null once the time is over.
  ({Target target, DateTime at})? next(DateTime now) {
    if (now.isBefore(start)) return (target: Target.start, at: start);
    if (jamaat != null && now.isBefore(jamaat!)) return (target: Target.jamaat, at: jamaat!);
    if (hasPref && prefEnd.isAfter(start) && prefEnd.isBefore(end) && now.isBefore(prefEnd)) {
      return (target: Target.pref, at: prefEnd);
    }
    if (soon.isAfter(start) && soon.isBefore(end) && now.isBefore(soon)) return (target: Target.soon, at: soon);
    if (now.isBefore(end)) return (target: Target.end, at: end);
    return null;
  }
}
