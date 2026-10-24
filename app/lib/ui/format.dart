import 'package:intl/intl.dart';

import '../core/engine/day_times.dart';
import '../l10n/app_localizations.dart';

/// The format chosen in Settings › Language and numbers. PrayerApp sets it
/// from the settings before each build.
TimeFormat appTimeFormat = const TimeFormat();

/// `3:55 PM`, `15:55` or `3:55 سہ پہر`: one time format everywhere (DESIGN.md §2).
String fmtTime(DateTime t) => appTimeFormat.time(t);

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

  /// `03:55 PM`, `15:55`, or `03:55 سہ پہر`: hours always two digits.
  String time(DateTime t) {
    if (h24) return digits('${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}');
    final hm = short(t);
    if (urduDayParts) return '$hm ${dayPart(t.hour)}';
    return '$hm ${t.hour < 12 ? 'AM' : 'PM'}';
  }

  /// `03:53`, for ranges where the part of day is clear.
  String short(DateTime t) {
    if (h24) return digits('${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}');
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return digits('${h.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}');
  }

  /// صبح، دوپہر، سہ پہر، شام، رات (LanguageNumbers board).
  static String dayPart(int hour) => switch (hour) {
        >= 4 && < 12 => 'صبح',
        >= 12 && < 15 => 'دوپہر',
        >= 15 && < 18 => 'سہ پہر',
        >= 18 && < 20 => 'شام',
        _ => 'رات',
      };

  @override
  bool operator ==(Object other) =>
      other is TimeFormat && other.h24 == h24 && other.urduDigits == urduDigits && other.urduDayParts == urduDayParts;

  @override
  int get hashCode => Object.hash(h24, urduDigits, urduDayParts);
}

/// Wraps a time or number in a left-to-right isolate so `3:41 PM` keeps its
/// order inside an Urdu sentence. Invisible in English.
String ltr(String s) => '\u2066$s\u2069';

/// A time in a narrow column next to a prayer's name: the Urdu 12-hour
/// clock drops its part-of-day word there, the prayer already says it.
String fmtTimeColumn(DateTime t) => appTimeFormat.urduDayParts ? appTimeFormat.short(t) : appTimeFormat.time(t);

/// `3:53`, for ranges where AM/PM is clear from context.
String fmtTimeShort(DateTime t) => appTimeFormat.short(t);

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
