
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/engine/day_times.dart';
import '../../core/engine/jamaat.dart';
import '../../core/engine/prayer.dart';
import '../../ui/format.dart';

/// One day of the monthly timetable: its number, weekday and five times.
class TimetableRow {
  const TimetableRow({required this.date, required this.times});

  final CivilDate date;

  /// Fajr to Isha; empty where the masjid has no jamaat time.
  final List<String> times;
}

/// Every day of [first]..[last] with start times, or jamaat times when
/// [jamaat] is true. Friday's Dhuhr is Jumu'ah (its first jamaat).
List<TimetableRow> timetableRows({
  required CivilDate first,
  required CivilDate last,
  required bool jamaat,
  required DayTimes Function(CivilDate) times,
  required JamaatResolver resolver,
  required TimeFormat format,
}) {
  final rows = <TimetableRow>[];
  for (var d = first; d.compareTo(last) <= 0; d = d.addDays(1)) {
    final day = times(d);
    rows.add(TimetableRow(
      date: d,
      times: [
        for (final p in Prayer.values)
          () {
            final t = jamaat ? resolver.jamaat(day, p) : day.window(p).start;
            return t == null ? '' : format.short(t);
          }(),
      ],
    ));
  }
  return rows;
}

/// The month as a one-page PDF. Names are English: the PDF fonts do not
/// shape Nastaliq.
Future<Uint8List> timetablePdf({
  required String title,
  required String subtitle,
  required String mode,
  required List<String> heads,
  required List<TimetableRow> rows,
  required List<String> weekdays,
  required String note,
}) async {
  final regular = pw.Font.ttf(await rootBundle.load('assets/fonts/IBMPlexSans-Regular.ttf'));
  final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/IBMPlexSans-SemiBold.ttf'));
  final doc = pw.Document();
  const green = PdfColor.fromInt(0xFF213B34);
  pw.Widget cell(String t, {bool head = false, bool right = true}) => pw.Container(
        alignment: right ? pw.Alignment.center : pw.Alignment.centerLeft,
        padding: const pw.EdgeInsets.symmetric(vertical: 3, horizontal: 4),
        child: pw.Text(t, style: pw.TextStyle(font: head ? bold : regular, fontSize: head ? 10 : 9.5, color: head ? PdfColors.white : PdfColors.black)),
      );
  doc.addPage(pw.Page(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(28),
    build: (_) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      pw.Text(title, style: pw.TextStyle(font: bold, fontSize: 18)),
      pw.Text('$subtitle · $mode', style: pw.TextStyle(font: regular, fontSize: 10, color: PdfColors.grey700)),
      pw.SizedBox(height: 10),
      pw.Table(
        columnWidths: {0: const pw.FixedColumnWidth(54)},
        border: const pw.TableBorder(horizontalInside: pw.BorderSide(color: PdfColors.grey300, width: 0.5)),
        children: [
          pw.TableRow(
            decoration: const pw.BoxDecoration(color: green),
            children: [cell('', head: true), for (final h in heads) cell(h, head: true)],
          ),
          for (final r in rows)
            pw.TableRow(
              decoration: pw.BoxDecoration(color: r.date.isFriday ? PdfColors.grey200 : null),
              children: [
                cell('${r.date.day} ${weekdays[r.date.weekday % 7]}', right: false),
                for (final t in r.times) cell(t),
              ],
            ),
        ],
      ),
      pw.SizedBox(height: 8),
      pw.Text(note, style: pw.TextStyle(font: regular, fontSize: 9, color: PdfColors.grey700)),
    ]),
  ));
  return doc.save();
}
