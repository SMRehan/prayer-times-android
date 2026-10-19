import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/engine/day_times.dart';
import 'package:prayertimes/core/engine/hijri.dart';
import 'package:prayertimes/core/islamic/islamic_dates.dart';

void main() {
  // The IslamicDates board: Pakistan dates seen from Fri 9 Oct 2026.
  final year = islamicYear(const CivilDate(2026, 10, 14), const PakistanHijri());

  test('the next white days are 13 to 15 Jumada al-Ula: Sun 25 to Tue 27 Oct', () {
    final first = year.first;
    expect(first.hijri.month, 5);
    expect(first.first, const CivilDate(2026, 10, 13));
    final white = first.events.single;
    expect(white.kind, IslamicEventKind.whiteDays);
    expect(white.start, const CivilDate(2026, 10, 25));
    expect(white.end, const CivilDate(2026, 10, 27));
  });

  test('white days are listed once; Ramadan, both Eids and Ashura are in the year', () {
    final all = [for (final m in year) ...m.events.map((e) => e.kind)];
    expect(all.where((k) => k == IslamicEventKind.whiteDays).length, 1);
    for (final k in [IslamicEventKind.ramadan, IslamicEventKind.eidFitr, IslamicEventKind.eidAdha, IslamicEventKind.ashura, IslamicEventKind.miraj]) {
      expect(all, contains(k));
    }
  });

  test('Ramadan 1448 starts in February 2027', () {
    final r = year.firstWhere((m) => m.hijri.month == 9);
    expect(r.first.year, 2027);
    expect(r.first.month, 2);
  });
}
