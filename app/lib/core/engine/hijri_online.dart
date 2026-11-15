import 'dart:convert';

import 'day_times.dart';
import 'hijri.dart';

/// Where an online month start came from (Settings › Hijri date › Confirm online).
enum HijriOnlineSource {
  /// Daily Jang's website header, which prints the day's Pakistani Hijri date as text.
  jang,

  /// The pakistan-hijri list of announced month starts (github.com/pakistan-hijri/hijri-api).
  hijriApi,
}

/// A month start learnt online: (Hijri year, month) → first day, and where it came from.
typedef OnlineStarts = Map<(int, int), ({CivilDate starts, HijriOnlineSource from})>;

/// One reading of Jang's header: the Gregorian day it is for and the Hijri date it gives that day.
class JangReading {
  const JangReading(this.date, this.hijri);

  final CivilDate date;
  final HijriDate hijri;

  /// The month starts this reading proves: the current month's first day, and, on the 30th, tomorrow
  /// as the next month's first day (a month never has 31 days).
  Map<(int, int), CivilDate> get starts {
    final out = {(hijri.year, hijri.month): date.addDays(-(hijri.day - 1))};
    if (hijri.day == 30) {
      final (y, m) = hijri.month == 12 ? (hijri.year + 1, 1) : (hijri.year, hijri.month + 1);
      out[(y, m)] = date.addDays(1);
    }
    return out;
  }
}

/// Reads the Pakistani Hijri date from jang.com.pk's page header, which reads like
/// `اتوار 4؍ جمادی الثانی 1448ھ 15؍ نومبر 2026ء` (docs/research/hijri-pakistan.md). The text is typed by
/// hand each morning, so spacing, the `؍` mark and the month spelling vary; the 1st is written `یکم`.
abstract final class JangHeader {
  static final _item = RegExp(r'<li[^>]*>([^<]*[0-9۰-۹٠-٩]{4}\s*[ھہ][^<]*)</li>');
  static final _line = RegExp(r'(یکم|\d{1,2})\s*([^\d]+?)\s*(\d{4})\s*[ھہ]\s*(\d{1,2})\s*([^\d]+?)\s*(\d{4})');

  /// The header's reading, or null when the page has none that parses.
  static JangReading? parse(String html) {
    for (final m in _item.allMatches(html)) {
      final r = parseLine(m.group(1)!);
      if (r != null) return r;
    }
    return null;
  }

  /// One header line, e.g. `پیر یکم؍ ربیع الثانی 1448ھ 14؍ ستمبر 2026ء`.
  static JangReading? parseLine(String text) {
    final m = _line.firstMatch(_normalise(text));
    if (m == null) return null;
    final day = m.group(1) == 'یکم' ? 1 : int.parse(m.group(1)!);
    final month = _hijriMonth(m.group(2)!);
    final year = int.parse(m.group(3)!);
    final gDay = int.parse(m.group(4)!);
    final gMonth = _gregorianMonth(m.group(5)!);
    final gYear = int.parse(m.group(6)!);
    if (month == null || gMonth == null || day < 1 || day > 30 || year < 1400 || year > 1600) return null;
    if (gDay < 1 || gDay > 31 || gYear < 2000 || gYear > 2200) return null;
    final date = CivilDate.of(DateTime.utc(gYear, gMonth, gDay));
    if (date.day != gDay) return null; // 31 November and the like
    return JangReading(date, HijriDate(year, month, day));
  }

  /// ASCII digits, one letter form for each Urdu letter, no vowel marks, `؍` as a space.
  static String _normalise(String s) {
    final b = StringBuffer();
    for (final r in s.runes) {
      if (r >= 0x06F0 && r <= 0x06F9) {
        b.writeCharCode(0x30 + r - 0x06F0); // Urdu digits
      } else if (r >= 0x0660 && r <= 0x0669) {
        b.writeCharCode(0x30 + r - 0x0660); // Arabic digits
      } else if ((r >= 0x064B && r <= 0x065F) || r == 0x0670) {
        continue; // vowel marks (the shadda in اوّل, the small alif in اولیٰ)
      } else if (r == 0x060D || r == 0x00A0) {
        b.write(' ');
      } else {
        b.writeCharCode(switch (r) {
          0x064A || 0x0649 => 0x06CC, // ي ى → ی
          0x0643 => 0x06A9, // ك → ک
          0x0622 || 0x0623 || 0x0625 => 0x0627, // آ أ إ → ا
          0x0629 => 0x06C1, // ة → ہ
          _ => r,
        });
      }
    }
    return b.toString().replaceAll('&nbsp;', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static int? _hijriMonth(String raw) {
    final s = raw.replaceAll(' ', '').replaceAll('ه', 'ہ').replaceAll('ھ', 'ہ');
    const prefixes = [
      ('محرم', 1),
      ('صفر', 2),
      ('ربیعالاول', 3),
      ('ربیعالثانی', 4),
      ('ربیعالاخر', 4),
      ('جمادیالاول', 5),
      ('جمادیالثانی', 6),
      ('جمادیالاخر', 6),
      ('رجب', 7),
      ('شعبان', 8),
      ('رمضان', 9),
      ('شوال', 10),
      ('ذوالقعد', 11),
      ('ذیقعد', 11),
      ('ذیالقعد', 11),
      ('ذوالحج', 12),
      ('ذیالحج', 12),
    ];
    for (final (p, m) in prefixes) {
      if (s.startsWith(p)) return m;
    }
    return null;
  }

  static int? _gregorianMonth(String raw) {
    final s = raw.replaceAll(' ', '');
    const prefixes = [
      'جنوری',
      'فروری',
      'مارچ',
      'اپریل',
      'مئ',
      'جون',
      'جولائ',
      'اگست',
      'ستمبر',
      'اکتوبر',
      'نومبر',
      'دسمبر',
    ];
    for (var i = 0; i < prefixes.length; i++) {
      if (s.startsWith(prefixes[i])) return i + 1;
    }
    return null;
  }
}

/// Reads pakistan-hijri's `overrides.json`: `{"months": {"1448-06-01": {"date": "2026-11-12", ...}}}`.
/// Unknown fields are ignored; entries that don't parse are skipped.
abstract final class HijriApiFeed {
  static final _key = RegExp(r'^(\d{4})-(0[1-9]|1[0-2])-01$');

  static Map<(int, int), CivilDate> parse(String json) {
    final Object? root;
    try {
      root = jsonDecode(json);
    } on FormatException {
      return const {};
    }
    final months = root is Map ? root['months'] : null;
    if (months is! Map) return const {};
    final out = <(int, int), CivilDate>{};
    for (final MapEntry(:key, :value) in months.entries) {
      final k = _key.firstMatch('$key');
      final date = value is Map ? value['date'] : null;
      if (k == null || date is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date)) continue;
      final p = CivilDate.parse(date);
      final d = CivilDate.of(DateTime.utc(p.year, p.month, p.day));
      if (d.iso != date) continue; // 2026-02-30 and the like
      out[(int.parse(k.group(1)!), int.parse(k.group(2)!))] = d;
    }
    return out;
  }
}

/// The checks every online month start passes before the app uses it.
abstract final class OnlineStartCheck {
  /// The [candidates] that pass, given the month starts already known ([known]: the bundled table and
  /// earlier online starts). A start passes when it isn't in the future (tomorrow is allowed: Jang's
  /// "30th" proves it), lies within three days of the calculated calendar's first day, and leaves every
  /// known neighbouring month 29 or 30 days long. Candidates are checked in date order, so a chain of new
  /// months is checked against itself too.
  static Map<(int, int), CivilDate> accept(
    Map<(int, int), CivilDate> candidates, {
    required Map<(int, int), CivilDate> known,
    required CivilDate today,
  }) {
    final table = {...known};
    final out = <(int, int), CivilDate>{};
    final sorted = candidates.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
    for (final MapEntry(key: ym, value: start) in sorted) {
      if (today.addDays(1).compareTo(start) < 0) continue;
      if (start.daysUntil(today) > 400) continue;
      if (!_nearTabular(ym, start)) continue;
      final (y, m) = ym;
      final prev = table[m == 1 ? (y - 1, 12) : (y, m - 1)];
      final next = table[m == 12 ? (y + 1, 1) : (y, m + 1)];
      if (prev != null && !_monthLength(prev.daysUntil(start))) continue;
      if (next != null && !_monthLength(start.daysUntil(next))) continue;
      // The bundled announcements are checked by hand; an online start never moves one.
      if (PakistanHijri.announced[ym] case final bundled? when bundled != start) continue;
      table[ym] = start;
      out[ym] = start;
    }
    return out;
  }

  static bool _monthLength(int days) => days == 29 || days == 30;

  static bool _nearTabular((int, int) ym, CivilDate start) {
    for (var off = -3; off <= 3; off++) {
      final t = PakistanHijri.tabular(start.addDays(off));
      if ((t.year, t.month, t.day) == (ym.$1, ym.$2, 1)) return true;
    }
    return false;
  }
}
