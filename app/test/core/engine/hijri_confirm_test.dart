import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/engine/day_times.dart';
import 'package:prayertimes/core/engine/hijri.dart';
import 'package:prayertimes/data/settings_repository.dart';

void main() {
  // The last bundled announcement is Jumada al-Ula 1448 on 13 Oct 2026; Jumada al-Akhirah is only expected.
  const day = CivilDate(2026, 11, 15);

  test('a month past the last announcement is expected', () {
    final h = const PakistanHijri().of(day);
    expect((h.year, h.month, h.day), (1448, 6, 4));
    expect(h.expected, isTrue);
  });

  test('confirming the expected start drops "expected" and keeps the date', () {
    final h = PakistanHijri(confirmed: {(1448, 6): const CivilDate(2026, 11, 12)}).of(day);
    expect((h.year, h.month, h.day), (1448, 6, 4));
    expect(h.expected, isFalse);
  });

  test('confirming a day earlier moves the date on a day (a 29-day month before it)', () {
    final cal = PakistanHijri(confirmed: {(1448, 6): const CivilDate(2026, 11, 11)});
    expect((cal.of(day).month, cal.of(day).day, cal.of(day).expected), (6, 5, false));
    final before = cal.of(const CivilDate(2026, 11, 10));
    expect((before.month, before.day), (5, 29));
  });

  test('the next month is expected again after the confirmed one', () {
    final cal = PakistanHijri(confirmed: {(1448, 6): const CivilDate(2026, 11, 12)});
    final h = cal.of(const CivilDate(2026, 12, 12));
    expect(h.month, 7);
    expect(h.expected, isTrue);
  });

  test('the manual shift leaves a confirmed month alone', () {
    final h = PakistanHijri(adjustDays: 1, confirmed: {(1448, 6): const CivilDate(2026, 11, 12)}).of(day);
    expect((h.month, h.day, h.expected), (6, 4, false));
  });

  test('settings round-trip the confirmed starts and skip bad entries', () {
    final s = AppSettings.fromMap({
      'hijriConfirmed': {'1448-6': '2026-11-12', 'bad': '2026-11-12', '1448-13': '2026-11-12', '1448-7': 5},
    });
    expect(s.hijriConfirmed, {'1448-6': '2026-11-12', 'bad': '2026-11-12', '1448-13': '2026-11-12'});
    expect(PakistanHijri.parseConfirmed(s.hijriConfirmed), {(1448, 6): const CivilDate(2026, 11, 12)});
    expect(s.hijri.of(day).expected, isFalse);
  });

  test('the committee\'s date wins over one confirmed by hand for the same month', () {
    final h = PakistanHijri(confirmed: {(1448, 5): const CivilDate(2026, 10, 14)}).of(const CivilDate(2026, 10, 13));
    expect((h.month, h.day), (5, 1));
  });

  test('a month skipped between confirmed ones counts on as expected, never day 31', () {
    final cal = PakistanHijri(confirmed: {(1448, 7): const CivilDate(2026, 12, 11)});
    final h = cal.of(const CivilDate(2026, 11, 15));
    expect(h.day, lessThanOrEqualTo(30));
    expect(h.expected, isTrue);
  });

  test('the manual shift never moves a day into a confirmed month', () {
    final cal = PakistanHijri(adjustDays: -1, confirmed: {(1448, 6): const CivilDate(2026, 11, 12)});
    final a = cal.of(const CivilDate(2026, 11, 11));
    final b = cal.of(const CivilDate(2026, 11, 12));
    expect((a.month, a.day) == (b.month, b.day), isFalse);
  });
}
