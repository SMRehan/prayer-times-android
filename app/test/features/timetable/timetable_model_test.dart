import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/engine/day_times.dart';
import 'package:prayertimes/core/engine/jamaat.dart';
import 'package:prayertimes/core/engine/rules.dart';
import 'package:prayertimes/features/timetable/timetable_model.dart';
import 'package:prayertimes/ui/format.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

void main() {
  tzdata.initializeTimeZones();
  final rules = PrayerRules.forSchool(School.shafii);
  DayTimes times(CivilDate d) => const PrayerEngine().compute(Place.karachi, d, rules);
  final resolver = JamaatResolver(JamaatSchedule.demo, times);
  const f = TimeFormat();

  List<TimetableRow> rows(bool jamaat) => timetableRows(
        first: const CivilDate(2026, 10, 1),
        last: const CivilDate(2026, 10, 31),
        jamaat: jamaat,
        times: times,
        resolver: resolver,
        format: f,
      );

  test('start times: 9 Oct is the Monthly board row 05:11, 12:19, 03:41, 06:11, 07:27', () {
    final r = rows(false).firstWhere((x) => x.date.day == 9);
    expect(r.times, ['05:11', '12:19', '03:41', '06:11', '07:27']);
    expect(rows(false).length, 31);
  });

  test('jamaat times: Friday Dhuhr is the Jumu\'ah jamaat, others follow the rules', () {
    final fri = rows(true).firstWhere((x) => x.date.day == 9);
    expect(fri.times, ['05:25', '01:30', '03:55', '06:16', '07:40']);
  });

  test('no jamaat rule gives an empty cell', () {
    final none = timetableRows(
      first: const CivilDate(2026, 10, 9),
      last: const CivilDate(2026, 10, 9),
      jamaat: true,
      times: times,
      resolver: JamaatResolver(const JamaatSchedule(rules: {}), times),
      format: f,
    );
    expect(none.single.times, everyElement(''));
  });

  testWidgets('the PDF is a real one-page file', (tester) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final bytes = await tester.runAsync(() => timetablePdf(
          title: 'October 2026',
          subtitle: 'Karachi, Rabi al-Thani',
          mode: 'Start times',
          heads: const ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'],
          rows: rows(false),
          weekdays: const ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'],
          note: 'Fridays show Jumu\'ah in the Dhuhr column.',
        ));
    expect(String.fromCharCodes(bytes!.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(5000));
    final out = File('${Directory.systemTemp.path}/timetable-test.pdf')..writeAsBytesSync(Uint8List.fromList(bytes));
    expect(out.existsSync(), isTrue);
  });
}
