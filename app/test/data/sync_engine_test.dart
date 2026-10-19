import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/engine/rules.dart';
import 'package:prayertimes/core/sync/mark_event.dart';
import 'package:prayertimes/data/db/app_db.dart';
import 'package:prayertimes/data/marks_repository.dart';
import 'package:prayertimes/data/settings_repository.dart';
import 'package:prayertimes/data/sync/device_file.dart';
import 'package:prayertimes/data/sync/sync_engine.dart';

/// The Drive app folder, in memory.
class MemoryStore implements SyncStore {
  final files = <String, (String name, Uint8List bytes, DateTime at)>{};
  var _next = 0;

  @override
  Future<List<RemoteFile>> list() async =>
      [for (final e in files.entries) RemoteFile(id: e.key, name: e.value.$1, modified: e.value.$3)];

  @override
  Future<Uint8List> download(String id) async => files[id]!.$2;

  @override
  Future<void> upload(String name, Uint8List bytes, {String? id}) async {
    files[id ?? 'f${_next++}'] = (name, bytes, DateTime.now());
  }

  @override
  Future<void> delete(String id) async => files.remove(id);
}

/// One device: its database, repositories and engine, with its own clock.
class Device {
  Device(this.name, MemoryStore store, Directory tmp, {required int Function() wall, required int seed}) {
    db = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    marks = MarksRepository(db, physicalClock: wall, random: Random(seed));
    settings = SettingsRepository(db, clock: () => marks.clock);
    engine = SyncEngine(db: db, store: store, marks: marks, settings: settings, tmp: tmp, deviceName: name, now: () => DateTime.fromMillisecondsSinceEpoch(wall()));
  }

  final String name;
  late final AppDatabase db;
  late final MarksRepository marks;
  late final SettingsRepository settings;
  late final SyncEngine engine;

  Future<String?> mark(String key) async => (await marks.between(key.split('/')[0], key.split('/')[0]))[key];
}

void main() {
  late Directory tmp;
  late MemoryStore store;
  var wall = DateTime.utc(2026, 10, 9, 10).millisecondsSinceEpoch;
  int clock() => wall;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('sync');
    store = MemoryStore();
    wall = DateTime.utc(2026, 10, 9, 10).millisecondsSinceEpoch;
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  test('a device file round-trips, and a newer format is refused', () {
    final file = DeviceFile(
      DeviceMeta(deviceId: 'phone-7f3a', deviceName: 'Phone', exportedAt: DateTime.utc(2026, 10, 9)),
      const [ChangeRow(entity: 'mark', id: '2026-10-09/asr', value: '{"status":"jamaat"}', deleted: false, hlc: '2026-10-09T11:00:00.000Z-0000|phone-7f3a')],
    );
    final back = DeviceFile.decode(tmp, file.encode(tmp));
    expect(back.meta.deviceId, 'phone-7f3a');
    expect(back.rows.single.id, '2026-10-09/asr');
    expect(() => DeviceFile.decode(tmp, Uint8List.fromList(utf8Garbage)), throwsFormatException);
  });

  test('phone and tablet end with the same marks and settings', () async {
    final phone = Device('Phone', store, tmp, wall: clock, seed: 1);
    final tablet = Device('Tablet', store, tmp, wall: clock, seed: 2);
    await phone.marks.markHere('2026-10-09/fajr', MarkStatus.ontime);
    await phone.settings.set('school', School.shafii);
    wall += 1000;
    await tablet.marks.markHere('2026-10-09/asr', MarkStatus.jamaat);

    await phone.engine.sync();
    final r = await tablet.engine.sync();
    await phone.engine.sync();

    expect(r.applied, 2);
    expect(r.devices.single.name, 'Phone');
    for (final d in [phone, tablet]) {
      expect(await d.mark('2026-10-09/fajr'), 'ontime');
      expect(await d.mark('2026-10-09/asr'), 'jamaat');
      expect((await d.settings.read()).school, School.shafii);
    }
  });

  test('the later change wins, and an unmark travels', () async {
    final phone = Device('Phone', store, tmp, wall: clock, seed: 1);
    final tablet = Device('Tablet', store, tmp, wall: clock, seed: 2);
    await phone.marks.markHere('2026-10-09/asr', MarkStatus.ontime);
    await phone.engine.sync();
    await tablet.engine.sync();
    wall += 60000;
    await tablet.marks.markHere('2026-10-09/asr', MarkStatus.jamaat);
    wall += 60000;
    await phone.marks.markHere('2026-10-09/fajr', MarkStatus.late);
    await phone.marks.unmark('2026-10-09/fajr');
    await tablet.engine.sync();
    await phone.engine.sync();
    await tablet.engine.sync();
    expect(await phone.mark('2026-10-09/asr'), 'jamaat');
    expect(await tablet.mark('2026-10-09/fajr'), isNull);
  });

  test('per-device settings stay on the device', () async {
    final phone = Device('Phone', store, tmp, wall: clock, seed: 1);
    final tablet = Device('Tablet', store, tmp, wall: clock, seed: 2);
    await phone.settings.set('adhanOn', false);
    await phone.engine.sync();
    await tablet.engine.sync();
    expect((await tablet.settings.read()).adhanOn, isTrue);
  });

  test('one history copy a day, older than 30 days removed', () async {
    final phone = Device('Phone', store, tmp, wall: clock, seed: 1);
    await store.upload(DeviceFile.historyName('2026-08-01'), Uint8List(0));
    await phone.engine.sync();
    await phone.engine.sync();
    final names = (await store.list()).map((f) => f.name).toList()..sort();
    expect(names, ['history-2026-10-09.sqlite', DeviceFile.nameFor(await phone.marks.deviceId)]);
  });

  test('a damaged file from another device is skipped, not fatal', () async {
    final phone = Device('Phone', store, tmp, wall: clock, seed: 1);
    await store.upload('sync-tablet-0000.sqlite', Uint8List.fromList(utf8Garbage));
    final r = await phone.engine.sync();
    expect(r.skipped, ['sync-tablet-0000.sqlite']);
  });

  test('restore a day brings back that day\'s settings, keeps marks, and wins on the next sync', () async {
    final phone = Device('Phone', store, tmp, wall: clock, seed: 1);
    final tablet = Device('Tablet', store, tmp, wall: clock, seed: 2);
    await phone.settings.set('school', School.hanafi);
    await phone.engine.sync(); // history-2026-10-09: Hanafi
    wall += 60000;
    await phone.settings.set('school', School.shafii);
    await phone.marks.markHere('2026-10-09/asr', MarkStatus.jamaat);
    expect(await phone.engine.historyDates(), ['2026-10-09']);
    expect(await phone.engine.restoreDay('2026-10-09'), 1);
    expect((await phone.settings.read()).school, School.hanafi);
    expect(await phone.mark('2026-10-09/asr'), 'jamaat');
    await phone.engine.sync();
    await tablet.engine.sync();
    expect((await tablet.settings.read()).school, School.hanafi);
  });

  test('CSV export', () {
    final csv = marksCsv([const Mark(key: '2026-10-09/asr', status: 'jamaat', prayedAt: 1791543300000, hlc: 'x')]);
    expect(csv, 'date,prayer,status,prayed_at\r\n2026-10-09,asr,jamaat,2026-10-09T10:55:00.000Z\r\n');
  });
}

final utf8Garbage = 'not a sqlite file at all'.codeUnits;
