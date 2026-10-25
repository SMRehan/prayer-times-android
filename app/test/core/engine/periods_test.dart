import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/engine/day_times.dart';
import 'package:prayertimes/core/engine/periods.dart';
import 'package:prayertimes/core/engine/prayer.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  tzdata.initializeTimeZones();
  tz.TZDateTime at(int h, int m) => tz.TZDateTime(tz.getLocation('Asia/Karachi'), 2026, 10, 9, h, m);

  PrayerWindow window({tz.TZDateTime? pref, int endH = 15, int endM = 56}) => PrayerWindow(
        prayer: Prayer.dhuhr,
        start: at(12, 5),
        end: at(endH, endM),
        preferredUntil: pref,
        lateAt: at(endH, endM),
        endingSoonFrom: at(endH, endM).subtract(const Duration(minutes: 30)),
      );

  String hm(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  // The design's example: Dhuhr 12:05 to 15:56, jamaat 13:30, preferred end 14:58.
  final p = PrayerPeriods(window(pref: at(14, 58)), jamaat: at(13, 30));

  test('dark green to the warning, light green to the preferred end, yellow to Ending soon, red to the end', () {
    expect(p.segments.map((s) => '${s.period.name} ${hm(s.from)}-${hm(s.to)}'),
        ['dark 12:05-14:43', 'light 14:43-14:58', 'yellow 14:58-15:26', 'red 15:26-15:56']);
  });

  test('the countdown aims at the start, jamaat, the preferred end, Ending soon, then the end', () {
    String? next(int h, int m) {
      final n = p.next(at(h, m));
      return n == null ? null : '${n.target.name} ${hm(n.at)}';
    }

    expect(next(11, 50), 'start 12:05');
    expect(next(13, 0), 'jamaat 13:30');
    expect(next(14, 0), 'pref 14:58');
    expect(next(15, 10), 'soon 15:26');
    expect(next(15, 40), 'end 15:56');
    expect(next(16, 5), isNull);
  });

  test('the stretch at a time', () {
    expect([for (final t in [at(13, 0), at(14, 50), at(15, 10), at(15, 40)]) p.at(t).name], ['dark', 'light', 'yellow', 'red']);
  });

  test('with no earlier preferred end the preferred time ends where Ending soon begins: dark, light, red', () {
    final q = PrayerPeriods(window(), jamaat: at(13, 30));
    expect(q.hasPref, isFalse);
    expect(q.segments.map((s) => s.period.name), ['dark', 'light', 'red']);
    expect(q.segments.map((s) => hm(s.to)), ['15:11', '15:26', '15:56']);
    // No "preferred ends" countdown: after jamaat it counts to Ending soon, where red begins.
    expect(q.next(at(14, 0))!.target, Target.soon);
  });

  test('a preferred end inside the Ending soon stretch stands: yellow to the end, no red', () {
    // Asr-like: preferred 15:45, end 15:56, Ending soon from 15:26.
    final q = PrayerPeriods(window(pref: at(15, 45)), jamaat: at(13, 30));
    expect(q.prefEnd, at(15, 45));
    expect(q.segments.map((s) => '${s.period.name} ${hm(s.from)}-${hm(s.to)}'),
        ['dark 12:05-15:30', 'light 15:30-15:45', 'yellow 15:45-15:56']);
    expect(q.at(at(15, 50)), Period.yellow);
    // The countdown runs to the preferred end, then to the end (no "Ending soon").
    expect(q.next(at(14, 0))!.target, Target.pref);
    expect(q.next(at(15, 50))!.target, Target.end);
  });

  test('a window shorter than Ending soon is red throughout', () {
    final q = PrayerPeriods(window(endH: 12, endM: 25), jamaat: at(12, 20));
    expect(q.segments.map((s) => s.period.name), ['red']);
    expect(q.next(at(12, 0))!.target, Target.start);
    expect(q.next(at(12, 10))!.target, Target.jamaat);
  });

  test('a jamaat outside the prayer is ignored', () {
    expect(PrayerPeriods(window(pref: at(14, 58)), jamaat: at(17, 0)).jamaat, isNull);
  });
}
