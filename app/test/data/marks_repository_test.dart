import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/sync/hlc.dart';
import 'package:prayertimes/core/sync/mark_event.dart';
import 'package:prayertimes/data/db/app_db.dart';
import 'package:prayertimes/data/marks_repository.dart';

void main() {
  late AppDatabase db;
  late MarksRepository repo;
  var now = DateTime.utc(2026, 10, 9, 11).millisecondsSinceEpoch;

  setUp(() {
    db = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    repo = MarksRepository(db, physicalClock: () => now);
  });
  tearDown(() => db.close());

  MarkEvent remote(String status, int wall, {String id = 'e1', String device = 'mac', String key = '2026-10-09/asr'}) =>
      MarkEvent(
        id: id,
        key: key,
        status: MarkStatus.tryParse(status)!,
        prayedAt: DateTime.utc(2026, 10, 9, 10, 58),
        hlc: Hlc(wall, 0, device),
      );

  test('a local mark writes the mark, the change row and a MARKED event', () async {
    final e = await repo.markHere('2026-10-09/asr', MarkStatus.jamaat, prayedAt: DateTime.utc(2026, 10, 9, 10, 58));
    expect(e.device, startsWith('phone-'));
    expect(await repo.watchDay('2026-10-09').first, {'asr': 'jamaat'});
    final change = await db.select(db.changes).getSingle();
    expect(change.entity, 'mark');
    expect(change.value, '{"status":"jamaat","prayed_at":"2026-10-09T10:58:00.000Z"}');
    expect(change.deleted, isFalse);
  });

  test('firstDate is the earliest marked day, null with no marks', () async {
    expect(await repo.firstDate(), isNull);
    await repo.markHere('2026-10-09/asr', MarkStatus.jamaat);
    await repo.markHere('2026-10-03/fajr', MarkStatus.missed);
    expect(await repo.firstDate(), '2026-10-03');
  });

  test('the device id is made once and kept', () async {
    final first = await repo.deviceId;
    final again = await MarksRepository(db).deviceId;
    expect(again, first);
  });

  test('unmark removes the mark and leaves a deleted change', () async {
    await repo.markHere('2026-10-09/asr', MarkStatus.ontime, prayedAt: DateTime.utc(2026, 10, 9, 11));
    await repo.unmark('2026-10-09/asr');
    expect(await repo.watchDay('2026-10-09').first, isEmpty);
    expect((await db.select(db.changes).getSingle()).deleted, isTrue);
  });

  test('remote events: applied, duplicate, stale, own, future', () async {
    expect(await repo.applyRemote(remote('late', now - 1000)), ApplyResult.applied);
    expect(await repo.watchDay('2026-10-09').first, {'asr': 'late'});
    expect(await repo.applyRemote(remote('late', now - 1000)), ApplyResult.duplicate);
    expect(await repo.applyRemote(remote('missed', now - 5000, id: 'e2')), ApplyResult.stale);
    expect(await repo.watchDay('2026-10-09').first, {'asr': 'late'});

    final own = await repo.deviceId;
    expect(await repo.applyRemote(remote('jamaat', now, id: 'e3', device: own)), ApplyResult.own);

    final ahead = now + const Duration(days: 2).inMilliseconds;
    expect(await repo.applyRemote(remote('jamaat', ahead, id: 'e4')), ApplyResult.future);
    expect(await repo.watchDay('2026-10-09').first, {'asr': 'late'});
  });

  test('a local mark after a remote one wins even with a slow phone clock', () async {
    await repo.applyRemote(remote('missed', now + 60000));
    now -= 3600000; // the phone's clock is an hour behind
    await repo.markHere('2026-10-09/asr', MarkStatus.madeup, prayedAt: DateTime.utc(2026, 10, 9, 15));
    expect(await repo.watchDay('2026-10-09').first, {'asr': 'madeup'});
    // and a late-arriving older remote event can't undo it
    expect(await repo.applyRemote(remote('missed', now + 30000, id: 'old')), ApplyResult.stale);
  });

  test('the clock resumes from the change table after a restart', () async {
    await repo.applyRemote(remote('late', now + 60000));
    final fresh = MarksRepository(db, physicalClock: () => now);
    final e = await fresh.markHere('2026-10-09/asr', MarkStatus.jamaat);
    expect(e.hlc.wall, now + 60000);
    expect(await fresh.watchDay('2026-10-09').first, {'asr': 'jamaat'});
  });

  test('seen ids older than 30 days are dropped', () async {
    await repo.applyRemote(remote('late', now - 1000));
    now += const Duration(days: 31).inMilliseconds;
    await repo.applyRemote(remote('jamaat', now, id: 'e9'));
    final ids = (await db.select(db.seenEvents).get()).map((r) => r.id);
    expect(ids, ['e9']);
  });
}
