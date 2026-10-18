import 'package:intl/intl.dart';

import '../core/engine/day_times.dart';
import '../l10n/app_localizations.dart';

/// `3:55 PM`: one time format per screen (DESIGN.md §2). Western digits and
/// AM/PM until Language and numbers lands (milestone 5).
String fmtTime(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '$h:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}';
}

/// How times are written (Settings › Language and numbers): 12- or
/// 24-hour, Western or Urdu digits; the Urdu 12-hour clock uses part-of-day
/// words instead of AM/PM (DESIGN.md §11).
class TimeFormat {
  const TimeFormat({this.h24 = false, this.urduDigits = false, this.urduDayParts = false});

  final bool h24;
  final bool urduDigits;
  final bool urduDayParts;

  static const _urdu = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];

  String digits(String s) => urduDigits ? s.replaceAllMapped(RegExp(r'\d'), (m) => _urdu[int.parse(m[0]!)]) : s;

  String number(int n) => digits('$n');

  /// `3:55 PM`, `15:55`, or `3:55 سہ پہر`.
  String time(DateTime t) {
    if (h24) return digits('${t.hour}:${t.minute.toString().padLeft(2, '0')}');
    final hm = short(t);
    if (urduDayParts) return '$hm ${dayPart(t.hour)}';
    return '$hm ${t.hour < 12 ? 'AM' : 'PM'}';
  }

  /// `3:53`, for ranges where the part of day is clear.
  String short(DateTime t) {
    if (h24) return digits('${t.hour}:${t.minute.toString().padLeft(2, '0')}');
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return digits('$h:${t.minute.toString().padLeft(2, '0')}');
  }

  static String dayPart(int hour) => switch (hour) {
        >= 4 && < 12 => 'صبح',
        >= 12 && < 16 => 'دوپہر',
        >= 16 && < 19 => 'سہ پہر',
        _ => 'رات',
      };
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
