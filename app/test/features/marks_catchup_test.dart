import 'dart:convert';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/sync/mark_event.dart';
import 'package:prayertimes/data/db/app_db.dart';
import 'package:prayertimes/data/marks_repository.dart';
import 'package:prayertimes/features/alerts/alert_sync.dart';
import 'package:prayertimes/platform/native_api.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// Records what Dart would broadcast, and serves a queue.
class FakeNative extends NativeApi {
  List<Map<String, Object?>> queue = [];
  final answers = <({String? json, String? error})>[];

  @override
  Future<List<Map<String, Object?>>> takeQueue() async {
    final q = queue;
    queue = [];
    return q;
  }

  @override
  Future<void> broadcastMarks({String? json, String? error}) async => answers.add((json: json, error: error));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  late AppDatabase db;
  late FakeNative native;
  late AlertSync sync;
  var now = DateTime.utc(2026, 11, 12, 6).millisecondsSinceEpoch;

  setUp(() {
    db = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    native = FakeNative();
    sync = AlertSync(db, native, marks: MarksRepository(db, physicalClock: () => now));
  });
  tearDown(() => db.close());

  Map<String, Object?> body() => jsonDecode(native.answers.single.json!) as Map<String, Object?>;
  List<Map<String, Object?>> sent() => (body()['marks'] as List).cast<Map<String, Object?>>();

  MarkEvent fromMac(String key, String status, int wall) => MarkEvent.fromExtras({
        'id': 'mac-$key-$wall',
        'key': key,
        'status': status,
        'at': '${DateTime.fromMillisecondsSinceEpoch(wall, isUtc: true).toIso8601String()}-0000',
        'device': 'mac',
      }).$1!;

  group('ownChanges', () {
    test("sends this phone's marks in the window, unmarks as none, in the hub's shape", () async {
      await sync.marks.markHere('2026-11-12/fajr', MarkStatus.madeup, prayedAt: DateTime.utc(2026, 11, 12, 1, 12, 40));
      await sync.marks.markHere('2026-11-11/isha', MarkStatus.ontime, prayedAt: DateTime.utc(2026, 11, 11, 14));
      now += 1000;
      await sync.marks.markHere('2026-11-11/isha', MarkStatus.none);
      await sync.marks.markHere('2026-11-08/asr', MarkStatus.ontime, prayedAt: DateTime.utc(2026, 11, 8, 10));

      final own = await sync.marks.ownChanges('2026-11-10', '2026-11-12');
      expect(own.map((m) => m['key']), ['2026-11-11/isha', '2026-11-12/fajr']);
      expect(own[0], {'key': '2026-11-11/isha', 'status': 'none', 'prayedAt': null, 'at': isA<String>()});
      expect(own[1], {
        'key': '2026-11-12/fajr',
        'status': 'madeup',
        'prayedAt': '2026-11-12T01:12:40.000Z',
        'at': matches(RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3}Z-\d{4}$')),
      });
    });

    test('leaves out a mark whose latest change came from another device', () async {
      await sync.marks.markHere('2026-11-12/dhuhr', MarkStatus.ontime);
      expect(await sync.marks.applyRemote(fromMac('2026-11-12/dhuhr', 'jamaat', now + 60000)), ApplyResult.applied);
      await sync.marks.applyRemote(fromMac('2026-11-12/asr', 'late', now + 60000));
      expect(await sync.marks.ownChanges('2026-11-12', '2026-11-12'), isEmpty);
    });
  });

  group('catchupRange', () {
    test('keeps a short window and cuts a long one to the last 10 days', () {
      expect(AlertSync.catchupRange('2026-11-10', '2026-11-12'), ('2026-11-10', '2026-11-12'));
      expect(AlertSync.catchupRange('2026-10-30', '2026-11-12'), ('2026-11-03', '2026-11-12'));
      expect(AlertSync.catchupRange('2026-11-12', '2026-11-12'), ('2026-11-12', '2026-11-12'));
    });

    test('refuses missing, malformed, unreal or reversed dates', () {
      expect(AlertSync.catchupRange(null, '2026-11-12'), isNull);
      expect(AlertSync.catchupRange('2026-11-1', '2026-11-12'), isNull);
      expect(AlertSync.catchupRange('2026-02-30', '2026-03-02'), isNull);
      expect(AlertSync.catchupRange('2026-11-13', '2026-11-12'), isNull);
    });
  });

  group('MARKS through the queue', () {
    test('answers once, after applying the hub marks queued in the same run', () async {
      await sync.marks.markHere('2026-11-12/asr', MarkStatus.ontime);
      await sync.marks.markHere('2026-11-12/fajr', MarkStatus.madeup, prayedAt: DateTime.utc(2026, 11, 12, 1));
      final mac = fromMac('2026-11-12/asr', 'jamaat', now + 60000);
      native.queue = [
        {'type': 'marks_request', 'from': '2026-11-10', 'to': '2026-11-12'},
        {'type': 'remote', 'extras': {...mac.toExtras(), 'prayed_at': ''}},
      ];
      await sync.processQueue();
      expect(body()['catchup'], isTrue);
      // Asr is the Mac's now, so only Fajr is the phone's own.
      expect(sent().map((m) => m['key']), ['2026-11-12/fajr']);
    });

    test('answers an empty list when the phone has nothing of its own', () async {
      native.queue = [{'type': 'marks_request', 'from': '2026-11-10', 'to': '2026-11-12'}];
      await sync.processQueue();
      expect(sent(), isEmpty);
    });

    test('answers an error for a bad window', () async {
      native.queue = [{'type': 'marks_request', 'from': 'yesterday', 'to': '2026-11-12'}];
      await sync.processQueue();
      expect(native.answers.single.json, isNull);
      expect(native.answers.single.error, contains('YYYY-MM-DD'));
    });

    test('a 10-day window of five prayers fits the hub cap of 50', () async {
      for (var d = 1; d <= 12; d++) {
        for (final p in ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha']) {
          await sync.marks.markHere('2026-11-${d.toString().padLeft(2, '0')}/$p', MarkStatus.ontime);
        }
      }
      native.queue = [{'type': 'marks_request', 'from': '2026-10-30', 'to': '2026-11-12'}];
      await sync.processQueue();
      expect(sent(), hasLength(50));
      expect(sent().first['key'], '2026-11-03/asr');
    });
  });
}
