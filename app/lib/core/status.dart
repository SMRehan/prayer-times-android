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
        Status.unmarked => 'Not marked',
        Status.extra => 'Time, not a prayer',
      };
}
