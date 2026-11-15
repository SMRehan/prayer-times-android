import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:prayertimes/core/engine/day_times.dart';
import 'package:prayertimes/core/engine/hijri.dart';
import 'package:prayertimes/core/engine/hijri_online.dart';
import 'package:prayertimes/data/hijri_online_service.dart';
import 'package:prayertimes/data/settings_repository.dart';
import 'package:prayertimes/features/settings/hijri_online_controller.dart';

/// jang.com.pk's header as served on 15 Nov 2026 (trimmed).
const _jangPage = '''
<div class="hdrTopRight"><ul>
  <li><a href="https://jang.com.pk/prayer-time"><img src="namaz.svg" alt="namaz" /> نماز کے اوقات</a></li>
  <li>اتوار 4؍ جمادی الثانی 1448ھ 15؍ نومبر 2026ء</li>
</ul></div>
<div class="hdrTopLeft"><ul><li>بانی: میرخلیل الرحمٰن</li></ul></div>
''';

String _jang(String line) => '<ul><li>نماز کے اوقات</li><li>$line</li></ul>';

const _feed = '''
{"\$schema": "./overrides.schema.json", "coverage_start": "2025-06-27", "months": {
  "1448-04-01": {"date": "2026-09-14", "sources": ["a", "b"]},
  "1448-05-01": {"date": "2026-10-13", "sources": ["a", "b"]},
  "1448-06-01": {"date": "2026-11-12", "sources": ["a", "b"], "note": "unknown fields are fine"},
  "1448-13-01": {"date": "2026-12-11"},
  "1448-07-02": {"date": "2026-12-11"},
  "1448-08-01": {"date": "2027-02-30"}
}}''';

void main() {
  group('Jang header', () {
    // Real header lines from Wayback snapshots of jang.com.pk around the 1448 decisions.
    final cases = <String, (CivilDate, int, int, int)>{
      'اتوار 4؍ جمادی الثانی 1448ھ 15؍ نومبر 2026ء': (const CivilDate(2026, 11, 15), 1448, 6, 4),
      'منگل یکم جمادی الاوّل 1448ھ 13؍ اکتوبر 2026ء': (const CivilDate(2026, 10, 13), 1448, 5, 1),
      'پیر 29؍ ربیع الثانی 1448ھ 12؍ اکتوبر 2026ء': (const CivilDate(2026, 10, 12), 1448, 4, 29),
      'پیر یکم؍ ربیع الثانی 1448ھ 14؍ ستمبر 2026ء': (const CivilDate(2026, 9, 14), 1448, 4, 1),
      'اتوار 30؍ ربیع الاول 1448ھ 13؍ ستمبر 2026ء': (const CivilDate(2026, 9, 13), 1448, 3, 30),
      'جمعہ30؍ صفر المظفر 1448ھ 14؍ اگست 2026ء': (const CivilDate(2026, 8, 14), 1448, 2, 30),
      'منگل 30 ؍ذوالحجہ 1447ھ 16 ؍جون 2026ء': (const CivilDate(2026, 6, 16), 1447, 12, 30),
      'بدھ یکم؍ محرم الحرام 1448ھ17؍جون 2026ء': (const CivilDate(2026, 6, 17), 1448, 1, 1),
      'پیر 29؍ ذوالحجہ 1447ھ15؍جون 2026ء': (const CivilDate(2026, 6, 15), 1447, 12, 29),
    };
    for (final MapEntry(key: line, value: (date, y, m, d)) in cases.entries) {
      test(line, () {
        final r = JangHeader.parseLine(line)!;
        expect(r.date, date);
        expect((r.hijri.year, r.hijri.month, r.hijri.day), (y, m, d));
      });
    }

    test('reads the date out of the page and skips the other header items', () {
      final r = JangHeader.parse(_jangPage)!;
      expect(r.starts, {(1448, 6): const CivilDate(2026, 11, 12)});
    });

    test('the 30th also proves the next month starts tomorrow', () {
      final r = JangHeader.parseLine('اتوار 30؍ ربیع الاول 1448ھ 13؍ ستمبر 2026ء')!;
      expect(r.starts, {(1448, 3): const CivilDate(2026, 8, 15), (1448, 4): const CivilDate(2026, 9, 14)});
      final dhulHijjah = JangHeader.parseLine('منگل 30 ؍ذوالحجہ 1447ھ 16 ؍جون 2026ء')!;
      expect(dhulHijjah.starts[(1448, 1)], const CivilDate(2026, 6, 17));
    });

    test('Urdu digits and other spellings read the same', () {
      final r = JangHeader.parseLine('اتوار ۴؍ جمادى الآخر ۱۴۴۸ھ ۱۵؍ نومبر ۲۰۲۶ء')!;
      expect((r.hijri.month, r.hijri.day, r.date), (6, 4, const CivilDate(2026, 11, 15)));
      expect(JangHeader.parseLine('ہفتہ 3؍ ذیقعد 1447ھ 21؍ اپریل 2026ء')!.hijri.month, 11);
    });

    test('nonsense is refused', () {
      expect(JangHeader.parse('<li>بانی: میرخلیل الرحمٰن</li>'), isNull);
      expect(JangHeader.parseLine('اتوار 4؍ جمادی الثانی 1448ھ 31؍ نومبر 2026ء'), isNull);
      expect(JangHeader.parseLine('اتوار 31؍ جمادی الثانی 1448ھ 15؍ نومبر 2026ء'), isNull);
      expect(JangHeader.parseLine('اتوار 4؍ ستمبر 1448ھ 15؍ نومبر 2026ء'), isNull);
    });
  });

  test('pakistan-hijri list: good entries only, unknown fields ignored', () {
    expect(HijriApiFeed.parse(_feed), {
      (1448, 4): const CivilDate(2026, 9, 14),
      (1448, 5): const CivilDate(2026, 10, 13),
      (1448, 6): const CivilDate(2026, 11, 12),
    });
    expect(HijriApiFeed.parse('not json'), isEmpty);
    expect(HijriApiFeed.parse('[1, 2]'), isEmpty);
  });

  group('checks on online starts', () {
    const today = CivilDate(2026, 11, 15);
    Map<(int, int), CivilDate> accept(Map<(int, int), CivilDate> c, {CivilDate day = today}) =>
        OnlineStartCheck.accept(c, known: PakistanHijri.announced, today: day);

    test('the real Jumada al-Akhirah start passes', () {
      expect(accept({(1448, 6): const CivilDate(2026, 11, 12)}), {(1448, 6): const CivilDate(2026, 11, 12)});
    });

    test('a start that makes the month before 31 or 28 days fails', () {
      expect(accept({(1448, 6): const CivilDate(2026, 11, 13)}), isEmpty);
      expect(accept({(1448, 6): const CivilDate(2026, 11, 10)}), isEmpty);
    });

    test('a bundled announcement is never moved', () {
      expect(accept({(1448, 5): const CivilDate(2026, 10, 14)}), isEmpty);
    });

    test('a start after tomorrow fails; tomorrow passes', () {
      expect(accept({(1448, 7): const CivilDate(2026, 12, 11)}), isEmpty);
      final dec10 = const CivilDate(2026, 12, 10);
      expect(
        OnlineStartCheck.accept(
          {(1448, 7): const CivilDate(2026, 12, 11)},
          known: {...PakistanHijri.announced, (1448, 6): const CivilDate(2026, 11, 12)},
          today: dec10,
        ),
        {(1448, 7): const CivilDate(2026, 12, 11)},
      );
    });

    test('a start far from the calculated calendar fails', () {
      expect(accept({(1448, 9): const CivilDate(2026, 11, 12)}), isEmpty);
    });

    test('a chain of new months is checked against itself', () {
      final known = {(1448, 5): const CivilDate(2026, 10, 13)};
      final ok = OnlineStartCheck.accept(
        {(1448, 6): const CivilDate(2026, 11, 12), (1448, 7): const CivilDate(2026, 12, 13)},
        known: known,
        today: const CivilDate(2026, 12, 20),
      );
      expect(ok, {(1448, 6): const CivilDate(2026, 11, 12)});
    });
  });

  group('engine', () {
    const day = CivilDate(2026, 11, 15);

    test('an online start counts as announced', () {
      final h = PakistanHijri(online: {(1448, 6): const CivilDate(2026, 11, 12)}).of(day);
      expect((h.month, h.day, h.expected), (6, 4, false));
    });

    test('an online start replaces one confirmed by hand', () {
      final cal = PakistanHijri(
        confirmed: {(1448, 6): const CivilDate(2026, 11, 11)},
        online: {(1448, 6): const CivilDate(2026, 11, 12)},
      );
      expect(cal.of(day).day, 4);
      expect(cal.knowsOnline(1448, 6), isTrue);
    });

    test('the bundled table wins over an online start', () {
      final cal = PakistanHijri(online: {(1448, 5): const CivilDate(2026, 10, 14)});
      expect(cal.of(const CivilDate(2026, 10, 13)).day, 1);
      expect(cal.knowsOnline(1448, 5), isFalse);
    });

    test('settings: stored online starts reach the engine only while Confirm online is on', () {
      final raw = {
        'hijriOnlineStarts': {
          '1448-6': {'starts': '2026-11-12', 'from': 'jang'},
          '1448-7': {'starts': 'bad'},
          'x': 3,
        },
        'hijriOnlineAt': 1794700000000,
        'hijriOnlineFrom': 'hijriApi',
      };
      final on = AppSettings.fromMap(raw);
      expect(on.hijriOnline, isTrue);
      expect(on.onlineStarts, {(1448, 6): (starts: const CivilDate(2026, 11, 12), from: HijriOnlineSource.jang)});
      expect(on.hijriOnlineFrom, HijriOnlineSource.hijriApi);
      expect(on.hijri.of(day).expected, isFalse);
      final off = AppSettings.fromMap({...raw, 'hijriOnline': false});
      expect(off.hijri.of(day).expected, isTrue);
      expect(AppSettings.fromMap({...raw, 'hijriOnlineFrom': 'none'}).hijriOnlineFrom, isNull);
    });

    test('a check is needed while the date is expected or only confirmed by hand', () {
      expect(HijriOnlineController.needed(const AppSettings(), day), isTrue);
      expect(HijriOnlineController.needed(const AppSettings(hijriConfirmed: {'1448-6': '2026-11-12'}), day), isTrue);
      final known = AppSettings.fromMap({
        'hijriOnlineStarts': {
          '1448-6': {'starts': '2026-11-12', 'from': 'jang'},
        },
      });
      expect(HijriOnlineController.needed(known, day), isFalse);
      // Tomorrow (shown after Maghrib) is past the month's 29th and only expected.
      expect(HijriOnlineController.needed(known, const CivilDate(2026, 12, 10)), isTrue);
      expect(HijriOnlineController.needed(const AppSettings(hijriOnline: false), day), isFalse);
      expect(HijriOnlineController.needed(const AppSettings(hijriSource: HijriSource.calculated), day), isFalse);
    });
  });

  group('service', () {
    const today = CivilDate(2026, 11, 15);
    HijriOnlineService service({String? jang, String? feed}) => HijriOnlineService(
      client: MockClient((r) async {
        final body = r.url.host == 'jang.com.pk' ? jang : feed;
        return body == null ? http.Response('down', 503) : http.Response.bytes(utf8.encode(body), 200);
      }),
    );

    test('Jang first', () async {
      final r = await service(jang: _jangPage, feed: _feed).check(known: PakistanHijri.announced, today: today);
      expect(r.from, HijriOnlineSource.jang);
      expect(r.starts, {(1448, 6): const CivilDate(2026, 11, 12)});
    });

    test('the list when Jang is down', () async {
      final r = await service(feed: _feed).check(known: PakistanHijri.announced, today: today);
      expect(r.from, HijriOnlineSource.hijriApi);
      expect(r.starts[(1448, 6)], const CivilDate(2026, 11, 12));
    });

    test('the list when Jang\'s header is days old or contradicts the bundled table', () async {
      final stale = _jang('اتوار 30؍ ربیع الاول 1448ھ 13؍ ستمبر 2026ء');
      expect(
        (await service(jang: stale, feed: _feed).check(known: PakistanHijri.announced, today: today)).from,
        HijriOnlineSource.hijriApi,
      );
      final wrong = _jang('اتوار 3؍ جمادی الاول 1448ھ 15؍ نومبر 2026ء');
      expect(
        (await service(jang: wrong, feed: _feed).check(known: PakistanHijri.announced, today: today)).from,
        HijriOnlineSource.hijriApi,
      );
    });

    test('neither: nothing, and the date stays expected', () async {
      final r = await service(
        jang: '<html>changed</html>',
        feed: 'oops',
      ).check(known: PakistanHijri.announced, today: today);
      expect(r.from, isNull);
      expect(r.starts, isEmpty);
    });
  });
}
