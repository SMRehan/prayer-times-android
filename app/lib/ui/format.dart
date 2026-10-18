import 'package:intl/intl.dart';

import '../core/engine/day_times.dart';
import '../l10n/app_localizations.dart';

/// `3:55 PM`: one time format per screen (DESIGN.md §2). Western digits and
/// AM/PM until Language and numbers lands (milestone 5).
String fmtTime(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '$h:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}';
}

/// Wraps a time or number in a left-to-right isolate so `3:41 PM` keeps its
/// order inside an Urdu sentence. Invisible in English.
String ltr(String s) => '\u2066$s\u2069';

/// `3:53`, for ranges where AM/PM is clear from context.
String fmtTimeShort(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '$h:${t.minute.toString().padLeft(2, '0')}';
}

/// `7 min`, `2 h 23 min`.
String fmtDuration(L l, Duration d) {
  final total = d.inMinutes < 0 ? 0 : d.inMinutes;
  final h = total ~/ 60;
  final m = total % 60;
  return h == 0 ? l.minutes(m) : l.hoursMinutes(h, m);
}

/// `Fri 9 Oct`
String fmtDayShort(CivilDate d, String locale) =>
    DateFormat('EEE d MMM', locale).format(DateTime(d.year, d.month, d.day));

/// `Friday 16 October`
String fmtDayLong(CivilDate d, String locale) =>
    DateFormat('EEEE d MMMM', locale).format(DateTime(d.year, d.month, d.day));
