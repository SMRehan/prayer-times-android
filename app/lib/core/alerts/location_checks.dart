import '../engine/day_times.dart';
import '../engine/jamaat.dart';
import '../engine/prayer.dart';
import 'alert_plan.dart';

/// How long before each phase the phone checks where it is.
const locationCheckLead = Duration(minutes: 30);

/// "Update automatically": a location check 30 min before each phase of each prayer (its start, its
/// jamaat, the end of its preferred time and its end), so the times have moved before the next one
/// matters. Checks within 10 min of each other are merged.
List<AlertEvent> locationChecks(List<DayTimes> days, JamaatResolver jamaat, DateTime now) {
  final at = <DateTime>[];
  for (final d in days) {
    for (final p in Prayer.values) {
      final w = d.window(p);
      for (final t in [w.start, jamaat.jamaat(d, p), w.preferredUntil, w.end]) {
        if (t == null) continue;
        final check = t.subtract(locationCheckLead);
        if (check.isAfter(now)) at.add(check);
      }
    }
  }
  at.sort();
  final out = <AlertEvent>[];
  for (final t in at) {
    if (out.isNotEmpty && t.difference(out.last.at) < const Duration(minutes: 10)) continue;
    out.add(AlertEvent(id: 'location/${t.toUtc().toIso8601String()}', at: t, kind: AlertKind.locationCheck));
  }
  return out;
}
