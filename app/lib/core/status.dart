/// The one status glyph set (DESIGN.md §4).
enum Status {
  jamaat,
  onTime,
  late,
  missed,
  madeUp,
  now,
  later,

  /// Past and not marked: a plain ring, labelled differently from "later".
  unmarked,

  /// A time that is not a prayer (Sunrise, Midnight): a 6px dot.
  extra;

  String get label => switch (this) {
        Status.jamaat => 'With jamaat',
        Status.onTime => 'On time',
        Status.late => 'Late',
        Status.missed => 'Missed',
        Status.madeUp => 'Made up (qaza)',
        Status.now => 'Now',
        Status.later => 'Later today',
        // Its time ended without a mark: shown and read as missed (Raycast alignment).
        Status.unmarked => 'Missed',
        Status.extra => 'Time, not a prayer',
      };
}
