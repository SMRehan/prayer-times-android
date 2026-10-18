import '../engine/day_times.dart';
import '../sync/mark_event.dart';

/// The choices "How did you pray?" offers for a prayer at [now], in order.
/// Same rules as the Raycast extension (build plan, milestone 4):
/// - with jamaat once the prayer has started and it has no jamaat time, or
///   once its set jamaat has begun;
/// - on time and late always;
/// - made up (qaza) and missed only after the prayer's time has ended.
/// Nothing is offered before the prayer starts.
List<MarkStatus> markChoices(PrayerWindow w, DateTime? jamaat, DateTime now) {
  if (now.isBefore(w.start)) return const [];
  final ended = !now.isBefore(w.end);
  final jamaatOpen = jamaat == null || !now.isBefore(jamaat);
  return [
    if (jamaatOpen) MarkStatus.jamaat,
    MarkStatus.ontime,
    MarkStatus.late,
    if (ended) MarkStatus.madeup,
    if (ended) MarkStatus.missed,
  ];
}

/// The status a mark gets when the user names none:
/// on time before the late boundary, late from it to the end, made up at or
/// after the end. Null before the prayer starts.
MarkStatus? clockStatus(PrayerWindow w, DateTime now) {
  if (now.isBefore(w.start)) return null;
  if (now.isBefore(w.lateAt)) return MarkStatus.ontime;
  if (now.isBefore(w.end)) return MarkStatus.late;
  return MarkStatus.madeup;
}
