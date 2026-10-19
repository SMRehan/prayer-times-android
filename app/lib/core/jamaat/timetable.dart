import '../engine/day_times.dart';
import '../engine/jamaat.dart';
import '../engine/prayer.dart';

/// A masjid's published timetable: a jamaat time for given days
/// (Jamaat board, "Masjid timetable"). Where it has a time it wins over the
/// rules; days it doesn't cover fall back to them.
class JamaatTimetable {
  const JamaatTimetable({required this.days, this.name, this.importedAt});

  /// `YYYY-MM-DD` to the five prayers' jamaat (a prayer may be missing). The
  /// optional `jumuah` is the first Jumu'ah jamaat, used for Friday's Dhuhr.
  final Map<String, Map<String, ClockTime>> days;

  /// The file's name, as picked.
  final String? name;
  final DateTime? importedAt;

  bool get isEmpty => days.isEmpty;

  CivilDate? get first => days.isEmpty ? null : CivilDate.parse((days.keys.toList()..sort()).first);
  CivilDate? get last => days.isEmpty ? null : CivilDate.parse((days.keys.toList()..sort()).last);

  /// The time for [prayer] on [date], or null when the table has none.
  ClockTime? at(CivilDate date, Prayer prayer) {
    final d = days[date.iso];
    if (d == null) return null;
    if (prayer == Prayer.dhuhr && date.isFriday && d['jumuah'] != null) return d['jumuah'];
    return d[prayer.name];
  }

  Map<String, Object?> toJson() => {
        'name': name,
        'at': importedAt?.millisecondsSinceEpoch,
        'days': {
          for (final e in days.entries) e.key: {for (final p in e.value.entries) p.key: p.value.hm},
        },
      };

  static JamaatTimetable? fromJson(Object? raw) {
    if (raw is! Map || raw['days'] is! Map) return null;
    final days = <String, Map<String, ClockTime>>{};
    for (final e in (raw['days'] as Map).entries) {
      if (e.key is! String || e.value is! Map) continue;
      final times = <String, ClockTime>{};
      for (final p in (e.value as Map).entries) {
        final t = ClockTime.parse(p.value);
        if (p.key is String && t != null) times[p.key as String] = t;
      }
      if (times.isNotEmpty) days[e.key as String] = times;
    }
    if (days.isEmpty) return null;
    final at = raw['at'];
    return JamaatTimetable(
      days: days,
      name: raw['name'] as String?,
      importedAt: at is num ? DateTime.fromMillisecondsSinceEpoch(at.toInt()) : null,
    );
  }
}

/// What reading a timetable file found.
class TimetableImport {
  const TimetableImport({required this.timetable, required this.skippedRows, required this.problem});

  final JamaatTimetable? timetable;

  /// Data rows that couldn't be read (bad date or no times).
  final int skippedRows;

  /// Why nothing was imported, when [timetable] is null.
  final TimetableProblem? problem;
}

enum TimetableProblem { empty, noDateColumn, noPrayerColumns, noRows }

const _aliases = {
  'fajr': ['fajr', 'fajar', 'fajr', 'subh', 'sehri'],
  'dhuhr': ['dhuhr', 'zuhr', 'zohr', 'duhr', 'dhuhur', 'zuhar'],
  'asr': ['asr', 'asar'],
  'maghrib': ['maghrib', 'magrib', 'maghreb'],
  'isha': ['isha', 'esha', 'isha\'a', 'ishaa'],
  'jumuah': ['jumuah', 'jummah', 'jumah', 'jumma', 'juma', 'jumua', 'friday'],
};

/// Reads a masjid timetable from CSV text. A header row names a date
/// column and the prayers (`date,fajr,dhuhr,asr,maghrib,isha` and optionally
/// `jumuah`). Columns with "start", "adhan" or "azan" in the name are
/// start times and ignored; if some columns say "jamaat" or "iqama" only
/// those are used, else every prayer column is. Dates are `YYYY-MM-DD`,
/// `DD/MM/YYYY` or `DD-MM-YYYY`. 12-hour times need no AM or PM: Fajr
/// before noon, Dhuhr 11 to 12 as is and 1 to 6 as afternoon, Asr, Maghrib
/// and Isha as evening.
TimetableImport parseTimetableCsv(String text, {String? name, DateTime? now}) {
  final lines = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n').split('\n').where((l) => l.trim().isNotEmpty).toList();
  if (lines.isEmpty) return const TimetableImport(timetable: null, skippedRows: 0, problem: TimetableProblem.empty);
  final delim = [',', ';', '\t'].map((d) => (d, lines.first.split(d).length)).reduce((a, b) => b.$2 > a.$2 ? b : a).$1;
  List<String> cells(String line) => [for (final c in line.split(delim)) c.trim().replaceAll('"', '')];

  final head = cells(lines.first).map((h) => h.toLowerCase()).toList();
  final dateCol = head.indexWhere((h) => h == 'date' || h.startsWith('date') || h == 'day' || h == 'gregorian');
  if (dateCol < 0) return const TimetableImport(timetable: null, skippedRows: 0, problem: TimetableProblem.noDateColumn);

  final hasJamaatWords = head.any((h) => h.contains('jamaat') || h.contains('jamat') || h.contains('iqama') || h.contains('iqamah'));
  final cols = <int, String>{};
  for (var i = 0; i < head.length; i++) {
    if (i == dateCol) continue;
    final h = head[i];
    if (h.contains('start') || h.contains('adhan') || h.contains('azan') || h.contains('athan')) continue;
    if (hasJamaatWords && !(h.contains('jamaat') || h.contains('jamat') || h.contains('iqama') || h.contains('iqamah'))) continue;
    for (final e in _aliases.entries) {
      if (e.value.any((a) => h.contains(a))) {
        cols[i] = e.key;
        break;
      }
    }
  }
  if (cols.isEmpty) return const TimetableImport(timetable: null, skippedRows: 0, problem: TimetableProblem.noPrayerColumns);

  final days = <String, Map<String, ClockTime>>{};
  var skipped = 0;
  for (final line in lines.skip(1)) {
    final c = cells(line);
    final date = c.length > dateCol ? _parseDate(c[dateCol]) : null;
    if (date == null) {
      skipped++;
      continue;
    }
    final times = <String, ClockTime>{};
    for (final e in cols.entries) {
      if (e.key >= c.length) continue;
      final t = _parseTime(c[e.key], e.value);
      if (t != null) times[e.value] = t;
    }
    if (times.isEmpty) {
      skipped++;
      continue;
    }
    days[date.iso] = times;
  }
  if (days.isEmpty) return TimetableImport(timetable: null, skippedRows: skipped, problem: TimetableProblem.noRows);
  return TimetableImport(
    timetable: JamaatTimetable(days: days, name: name, importedAt: now ?? DateTime.now()),
    skippedRows: skipped,
    problem: null,
  );
}

CivilDate? _parseDate(String raw) {
  final s = raw.trim();
  final iso = RegExp(r'^(\d{4})[-/.](\d{1,2})[-/.](\d{1,2})').firstMatch(s);
  final dmy = RegExp(r'^(\d{1,2})[-/.](\d{1,2})[-/.](\d{4})').firstMatch(s);
  int y, m, d;
  if (iso != null) {
    y = int.parse(iso[1]!);
    m = int.parse(iso[2]!);
    d = int.parse(iso[3]!);
  } else if (dmy != null) {
    d = int.parse(dmy[1]!);
    m = int.parse(dmy[2]!);
    y = int.parse(dmy[3]!);
  } else {
    return null;
  }
  final check = DateTime.utc(y, m, d);
  if (check.year != y || check.month != m || check.day != d) return null;
  return CivilDate(y, m, d);
}

ClockTime? _parseTime(String raw, String prayer) {
  final m = RegExp(r'^(\d{1,2})[:.](\d{2})\s*([AaPp][Mm])?$').firstMatch(raw.trim());
  if (m == null) return null;
  var h = int.parse(m[1]!);
  final min = int.parse(m[2]!);
  if (min > 59 || h > 23) return null;
  final ap = m[3]?.toLowerCase();
  if (ap != null) {
    if (h > 12 || h == 0) return null;
    h = ap == 'pm' ? (h % 12) + 12 : h % 12;
  } else if (h < 12) {
    final afternoon = switch (prayer) {
      'dhuhr' || 'jumuah' => h >= 1 && h <= 6,
      'asr' || 'maghrib' || 'isha' => true,
      _ => false,
    };
    if (afternoon) h += 12;
  }
  return ClockTime(h, min);
}
