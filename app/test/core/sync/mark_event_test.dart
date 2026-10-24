import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/sync/hlc.dart';
import 'package:prayertimes/core/sync/mark_event.dart';

void main() {
  final hlc = Hlc(DateTime.utc(2026, 10, 9, 11).millisecondsSinceEpoch, 0, 'phone-7f3a');

  test('extras round-trip', () {
    final e = MarkEvent(
      id: newEventId(),
      key: '2026-10-09/asr',
      status: MarkStatus.jamaat,
      prayedAt: DateTime.utc(2026, 10, 9, 10, 58),
      hlc: hlc,
    );
    final x = e.toExtras();
    expect(x['prayed_at'], '2026-10-09T10:58:00.000Z');
    expect(x['at'], '2026-10-09T11:00:00.000Z-0000');
    expect(x['device'], 'phone-7f3a');
    final (back, error) = MarkEvent.fromExtras(x);
    expect(error, isNull);
    expect(back!.key, e.key);
    expect(back.status, MarkStatus.jamaat);
    expect(back.prayedAt, e.prayedAt);
    expect(back.hlc, hlc);
  });

  test('missed and none carry no prayed_at', () {
    final (e, _) = MarkEvent.fromExtras({
      'id': 'a',
      'key': '2026-10-09/fajr',
      'status': 'missed',
      'prayed_at': '2026-10-09T00:20:00Z',
      'at': hlc.at,
      'device': 'mac',
    });
    expect(e!.prayedAt, isNull);
  });

  test('rejects bad input with a reason', () {
    Map<String, Object?> base() =>
        {'id': 'a', 'key': '2026-10-09/asr', 'status': 'late', 'at': hlc.at, 'device': 'mac'};
    expect(MarkEvent.fromExtras(base()..['key'] = '2026-10-09/jumuah').$2, 'bad key');
    expect(MarkEvent.fromExtras(base()..['key'] = '2026-02-30/asr').$2, 'bad key');
    expect(MarkEvent.fromExtras(base()..['status'] = 'prayed').$2, 'bad status');
    expect(MarkEvent.fromExtras(base()..remove('id')).$2, 'missing id');
    expect(MarkEvent.fromExtras(base()..['at'] = 'yesterday').$2, 'bad at');
    expect(MarkEvent.fromExtras(base()..['prayed_at'] = 'soon').$2, 'bad prayed_at');
  });

  test('default prayed_at follows the contract', () {
    final start = DateTime.utc(2026, 10, 9, 10, 41);
    final jamaat = DateTime.utc(2026, 10, 9, 10, 55);
    final lateAt = DateTime.utc(2026, 10, 9, 12, 32);
    final end = DateTime.utc(2026, 10, 9, 13, 11);
    final lastMinute = DateTime.utc(2026, 10, 9, 13, 10);
    DateTime? d(MarkStatus s, {DateTime? j, DateTime? at}) =>
        defaultPrayedAt(s, start: start, end: end, jamaat: j, lateAt: lateAt, at: at);
    expect(d(MarkStatus.ontime, j: jamaat), jamaat);
    expect(d(MarkStatus.ontime), start);
    expect(d(MarkStatus.jamaat, j: jamaat), jamaat);
    // On time: now while still on time; once late, the jamaat (before the late boundary) or the start.
    final onTimeNow = DateTime.utc(2026, 10, 9, 11, 30);
    expect(d(MarkStatus.ontime, j: jamaat, at: onTimeNow), onTimeNow);
    expect(d(MarkStatus.ontime, j: jamaat, at: DateTime.utc(2026, 10, 9, 12, 40)), jamaat);
    expect(d(MarkStatus.ontime, at: DateTime.utc(2026, 10, 9, 12, 40)), start);
    // With jamaat: the jamaat once passed, else as on time.
    expect(d(MarkStatus.jamaat, j: jamaat, at: onTimeNow), jamaat);
    final beforeJamaat = DateTime.utc(2026, 10, 9, 10, 50);
    expect(d(MarkStatus.jamaat, j: jamaat, at: beforeJamaat), beforeJamaat);
    // Made up: now.
    expect(d(MarkStatus.madeup, at: DateTime.utc(2026, 10, 9, 15, 0)), DateTime.utc(2026, 10, 9, 15, 0));
    expect(d(MarkStatus.missed), isNull);
    expect(d(MarkStatus.none), isNull);
    // Late: no time known is one minute before the end.
    expect(d(MarkStatus.late), lastMinute);
    // Late: a time inside [late boundary, end - 1 min] is kept; outside is clamped.
    final inside = DateTime.utc(2026, 10, 9, 12, 50);
    expect(d(MarkStatus.late, at: inside), inside);
    expect(d(MarkStatus.late, at: DateTime.utc(2026, 10, 9, 11, 0)), lateAt);
    expect(d(MarkStatus.late, at: DateTime.utc(2026, 10, 9, 14, 0)), lastMinute);
    // Made up is prayed at the time of the tap.
    final tap = DateTime.utc(2026, 10, 9, 15, 0);
    expect(d(MarkStatus.madeup, at: tap), tap);
  });

  test('event ids are v4 UUIDs', () {
    expect(newEventId(), matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
  });
}
