import 'day_times.dart';

/// A Hijri date.
class HijriDate {
  const HijriDate(this.year, this.month, this.day, {this.expected = false});

  final int year;

  /// 1 (Muharram) to 12 (Dhu al-Hijjah).
  final int month;
  final int day;

  /// True when the month start has not been announced yet (DESIGN.md §14).
  final bool expected;

  static const monthsEn = [
    'Muharram', 'Safar', 'Rabi al-Awwal', 'Rabi al-Thani', 'Jumada al-Ula', 'Jumada al-Akhirah',
    'Rajab', "Sha'ban", 'Ramadan', 'Shawwal', "Dhu al-Qa'dah", 'Dhu al-Hijjah',
  ];

  static const monthsUr = [
    'محرم', 'صفر', 'ربیع الاول', 'ربیع الثانی', 'جمادی الاول', 'جمادی الثانی',
    'رجب', 'شعبان', 'رمضان', 'شوال', 'ذوالقعدہ', 'ذوالحجہ',
  ];

  String get monthEn => monthsEn[month - 1];
  String get monthUr => monthsUr[month - 1];

  /// `26 Rabi al-Thani 1448`
  String get en => '$day $monthEn $year';

  /// `26 ربیع الثانی 1448`
  String get ur => '$day $monthUr $year';
}

/// Pakistan's Hijri date (docs/research/hijri-pakistan.md).
///
/// Uses month starts announced by the Central Ruet-e-Hilal Committee where
/// known (bundled now; the hosted feed replaces this table later) and the
/// tabular calendar after the last announced month, marked "expected".
/// The offline crescent-visibility forecast comes with the Hijri settings
/// (milestone 5).
/// A source of Hijri dates (Hijri date settings).
abstract class HijriCalendar {
  const HijriCalendar();

  HijriDate of(CivilDate date);
}

/// The tabular (calculated) calendar, known years ahead.
class CalculatedHijri extends HijriCalendar {
  const CalculatedHijri({this.adjustDays = 0});

  final int adjustDays;

  @override
  HijriDate of(CivilDate date) => PakistanHijri.tabular(date.addDays(-adjustDays));
}

class PakistanHijri extends HijriCalendar {
  const PakistanHijri({this.adjustDays = 0});

  /// Manual adjustment, −2 to +2 days.
  final int adjustDays;

  /// (Hijri year, month) → first day, as announced.
  static final Map<(int, int), CivilDate> announced = {
    (1448, 3): const CivilDate(2026, 8, 15),
    (1448, 4): const CivilDate(2026, 9, 14),
    (1448, 5): const CivilDate(2026, 10, 13),
  };

  @override
  HijriDate of(CivilDate date) {
    final d = date.addDays(-adjustDays);
    final starts = announced.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
    if (d.compareTo(starts.first.value) < 0) {
      final t = tabular(d);
      return HijriDate(t.year, t.month, t.day);
    }
    for (var i = starts.length - 1; i >= 0; i--) {
      final start = starts[i].value;
      if (d.compareTo(start) < 0) continue;
      var (y, m) = starts[i].key;
      var offset = start.daysUntil(d);
      if (i < starts.length - 1 || offset < 29) return HijriDate(y, m, offset + 1);
      // Past the 29th of the last announced month: until the committee
      // announces, count on from it (a full month first, then the tabular
      // lengths) and say "expected".
      var length = 30;
      while (offset >= length) {
        offset -= length;
        m += 1;
        if (m > 12) {
          m = 1;
          y += 1;
        }
        length = _tabularLength(y, m);
      }
      return HijriDate(y, m, offset + 1, expected: true);
    }
    throw StateError('unreachable');
  }

  /// Month length in the tabular calendar: odd months 30, even 29, and
  /// Dhu al-Hijjah 30 in leap years.
  static int _tabularLength(int year, int month) {
    if (month.isOdd) return 30;
    if (month == 12 && (11 * year + 14) % 30 < 11) return 30;
    return 29;
  }

  /// The arithmetic (tabular) Islamic calendar, civil epoch.
  static HijriDate tabular(CivilDate date) {
    final jd = _julianDay(date.year, date.month, date.day);
    final l0 = jd - 1948440 + 10632;
    final n = (l0 - 1) ~/ 10631;
    var l = l0 - 10631 * n + 354;
    final j = ((10985 - l) ~/ 5316) * ((50 * l) ~/ 17719) + (l ~/ 5670) * ((43 * l) ~/ 15238);
    l = l - ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) - (j ~/ 16) * ((15238 * j) ~/ 43) + 29;
    final month = (24 * l) ~/ 709;
    final day = l - (709 * month) ~/ 24;
    final year = 30 * n + j - 30;
    return HijriDate(year, month, day);
  }

  static int _julianDay(int y, int m, int d) {
    final a = (14 - m) ~/ 12;
    final yy = y + 4800 - a;
    final mm = m + 12 * a - 3;
    return d + (153 * mm + 2) ~/ 5 + 365 * yy + yy ~/ 4 - yy ~/ 100 + yy ~/ 400 - 32045;
  }
}
