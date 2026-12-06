import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/engine/day_times.dart';
import 'package:prayertimes/core/sync/mark_event.dart';
import 'package:prayertimes/core/tracker/status_list.dart' show MissedBadge;
import 'package:prayertimes/data/db/app_db.dart';
import 'package:prayertimes/data/marks_repository.dart';
import 'package:prayertimes/data/settings_repository.dart';
import 'package:prayertimes/features/alerts/alert_sync.dart';
import 'package:prayertimes/platform/native_api.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  late AppDatabase db;
  late AlertSync sync;
  late List<MarkEvent> announced;

  setUp(() {
    db = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    announced = [];
    sync = AlertSync(db, NativeApi(), marks: MarksRepository(db, onLocal: announced.add));
  });
  tearDown(() => db.close());

  const s = AppSettings();
  Future<String?> statusOf(String key) async => (await sync.marks.between(key.split('/')[0], key.split('/')[0]))[key];

  test('full form from another app merges by clock and is not announced back', () async {
    final extras = {
      'id': '0b5c1f2e-0000-4000-8000-000000000001',
      'key': '2026-10-09/asr',
      'status': 'jamaat',
      'prayed_at': '2026-10-09T10:55:00.000Z',
      'at': '2026-10-09T11:00:00.000Z-0000',
      'device': 'mac',
    };
    expect(await sync.applyAutomation(s, extras), isTrue);
    expect(await statusOf('2026-10-09/asr'), 'jamaat');
    expect(announced, isEmpty);
    // A retry with the same id applies once.
    expect(await sync.applyAutomation(s, extras), isFalse);
  });

  test('an older event loses to a newer local mark', () async {
    await sync.marks.markHere('2026-10-09/asr', MarkStatus.ontime);
    final ok = await sync.applyAutomation(s, {
      'id': '0b5c1f2e-0000-4000-8000-000000000002',
      'key': '2026-10-09/asr',
      'status': 'late',
      'at': '2020-01-01T00:00:00.000Z-0000',
      'device': 'google',
    });
    expect(ok, isFalse);
    expect(await statusOf('2026-10-09/asr'), 'ontime');
  });

  test('short form (key and status) marks here, with a default time, and is announced', () async {
    expect(await sync.applyAutomation(s, {'key': '2026-10-09/fajr', 'status': 'ontime'}), isTrue);
    expect(await statusOf('2026-10-09/fajr'), 'ontime');
    expect(announced.single.key, '2026-10-09/fajr');
    expect(announced.single.prayedAt, isNotNull);
    expect(announced.single.toExtras()['device'], startsWith('phone-'));
  });

  test('bad input is ignored', () async {
    expect(await sync.applyAutomation(s, {'key': '2026-13-40/asr', 'status': 'ontime'}), isFalse);
    expect(await sync.applyAutomation(s, {'key': '2026-10-09/asr', 'status': 'prayed'}), isFalse);
    expect(await sync.applyAutomation(s, {'key': '2026-10-09/asr', 'status': 'ontime', 'at': 'nonsense', 'device': 'mac', 'id': 'x'}), isFalse);
  });

  group('the watch feed owed list is the Calendar badge count', () {
    // Windows: every prayer ends one hour after it starts, from 05:00; Fri 9 Oct, 15:00 local: Fajr..Asr started.
    final engine = PrayerEngine();
    final place = placeFor(s);
    DayTimes times(CivilDate d) => engine.compute(place, d, rulesFor(s));
    const today = CivilDate(2026, 10, 9);
    final noon = DateTime.utc(2026, 10, 9, 7); // 12:00 in Lahore: Fajr over, Dhuhr just starting

    test('nothing marked yet: nothing owed, not hundreds on day one', () async {
      expect(await sync.owedFor(s, today, noon, times), isEmpty);
    });

    test('unmarked past prayers count from the first marked day; made up ones do not', () async {
      await sync.marks.markHere('2026-10-08/isha', MarkStatus.jamaat);
      await sync.marks.markHere('2026-10-08/fajr', MarkStatus.missed);
      await sync.marks.markHere('2026-10-08/dhuhr', MarkStatus.madeup);
      final owed = await sync.owedFor(const AppSettings(missedBadge: MissedBadge.allTime), today, noon, times);
      expect(owed, ['2026-10-08/fajr', '2026-10-08/asr', '2026-10-08/maghrib', '2026-10-09/fajr']);
    });

    test('the watch counts the same range as the badge setting', () async {
      // Marked since 1 Oct: 8 days later most of the past is unmarked.
      await sync.marks.markHere('2026-10-01/isha', MarkStatus.jamaat);
      final all = await sync.owedFor(const AppSettings(missedBadge: MissedBadge.allTime), today, noon, times);
      final week = await sync.owedFor(const AppSettings(missedBadge: MissedBadge.last7), today, noon, times);
      expect(all.length, greaterThan(week.length));
      expect(week.first, startsWith('2026-10-03/')); // 7 days ending today: Oct 3 to Oct 9
      expect(await sync.owedFor(const AppSettings(missedBadge: MissedBadge.off), today, noon, times), isEmpty);
    });
  });
}
