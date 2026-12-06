import 'dart:convert';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:prayertimes/core/sync/mark_event.dart';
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

  test('the feed sent to the watch stays small with years of unmarked history', () async {
    // One mark three years back: every prayer since is unmarked, which v1.1.8 listed for the watch and pushed the
    // `/feed` Data Layer item past its 100 KB limit, so the watch stopped getting ticks.
    await initializeDateFormatting();
    String? feed;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('app.prayertimes/native'),
      (call) async {
        if (call.method == 'setWidgetFeed') feed = call.arguments as String;
        return null;
      },
    );
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('app.prayertimes/native'), null));
    final now = DateTime.utc(2026, 12, 6, 10);
    final timed = AlertSync(db, NativeApi(), clock: () => now, marks: sync.marks);
    await sync.marks.markHere('2023-12-01/fajr', MarkStatus.jamaat);
    await sync.marks.markHere('2026-12-06/fajr', MarkStatus.ontime);
    await timed.push();
    expect(feed, isNotNull);
    final watch = (jsonDecode(feed!) as Map)['watch'] as Map;
    expect(watch.containsKey('owed'), isFalse);
    expect(watch.containsKey('week'), isFalse);
    // The watch gets the feed cut to 4 days from yesterday (WearSync.forWatch): well under the Data Layer's
    // 100 KB item limit, which the widgets' full fortnight (about 5 KB a day) came close to on its own.
    final forWatch = (jsonDecode(feed!) as Map)..['days'] = ((jsonDecode(feed!) as Map)['days'] as List).take(4).toList();
    expect(utf8.encode(jsonEncode(forWatch)).length, lessThan(40 * 1024));
  });
}
