import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show BooleanExpressionOperators;
import 'package:flutter/foundation.dart';

import '../../core/sync/hlc.dart';
import '../../core/sync/mark_event.dart';
import '../db/app_db.dart';
import '../marks_repository.dart';
import '../settings_repository.dart';
import 'device_file.dart';

/// A file in the sync folder.
class RemoteFile {
  const RemoteFile({required this.id, required this.name, required this.modified});

  final String id;
  final String name;
  final DateTime modified;
}

/// Where device files live: the Drive app data folder in the app, a map in
/// tests. Nothing here knows about Drive.
abstract class SyncStore {
  Future<List<RemoteFile>> list();
  Future<Uint8List> download(String id);

  /// Creates [name], or replaces the file [id] when given.
  Future<void> upload(String name, Uint8List bytes, {String? id});
  Future<void> delete(String id);
}

/// Another device that shares the record.
class SyncedDevice {
  const SyncedDevice({required this.id, required this.name, required this.lastExport});

  final String id;
  final String name;
  final DateTime lastExport;
}

class SyncReport {
  const SyncReport({required this.at, required this.applied, required this.devices, required this.skipped});

  final DateTime at;

  /// Changes from other devices that won here.
  final int applied;
  final List<SyncedDevice> devices;

  /// Files that couldn't be read (newer format, damaged).
  final List<String> skipped;
}

/// Backup and sync (docs/design/data-and-backup.md): every device writes
/// only its own file; everyone reads everyone; per key the highest clock
/// wins, ties to the device id. Pull first, then write our file, so it
/// always carries what this device has seen.
class SyncEngine {
  SyncEngine({
    required this.db,
    required this.store,
    required this.marks,
    required this.settings,
    required this.tmp,
    required this.deviceName,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final AppDatabase db;
  final SyncStore store;
  final MarksRepository marks;
  final SettingsRepository settings;
  final Directory tmp;
  final String deviceName;
  final DateTime Function() _now;

  /// Daily merged copies kept for "Restore a day".
  static const historyDays = 30;

  /// Removals are kept this long so every device sees them, then dropped.
  static const keepDeletedFor = Duration(days: 90);

  Future<SyncReport> sync() async {
    final clock = await marks.clock;
    final files = await store.list();
    var applied = 0;
    final devices = <SyncedDevice>[];
    final skipped = <String>[];

    for (final f in files) {
      final m = DeviceFile.syncPattern.firstMatch(f.name);
      if (m == null || m[1] == clock.device) continue;
      try {
        final file = DeviceFile.decode(tmp, await store.download(f.id));
        devices.add(SyncedDevice(id: file.meta.deviceId, name: file.meta.deviceName, lastExport: file.meta.exportedAt));
        applied += await _merge(file.rows, clock);
      } on FormatException catch (e) {
        debugPrint('sync: skipped ${f.name}: $e');
        skipped.add(f.name);
      }
    }

    await _pruneDeleted();
    final own = await _export(clock.device);
    final existing = files.where((f) => f.name == DeviceFile.nameFor(clock.device)).firstOrNull;
    await store.upload(DeviceFile.nameFor(clock.device), own, id: existing?.id);
    await _history(files, own);
    return SyncReport(at: _now(), applied: applied, devices: devices, skipped: skipped);
  }

  /// The daily copies in Drive, newest first, as ISO dates.
  Future<List<String>> historyDates() async => [
        for (final f in await store.list())
          if (DeviceFile.historyPattern.firstMatch(f.name) case final m?) m[1]!,
      ]..sort((a, b) => b.compareTo(a));

  /// Puts every mark back the way it was in that day's copy. The restored
  /// marks are new changes on this device, so they win everywhere on the
  /// next sync. Marks made after the copy for other prayers stay.
  Future<int> restoreDay(String isoDate) async {
    final f = (await store.list()).where((f) => f.name == DeviceFile.historyName(isoDate)).firstOrNull;
    if (f == null) return 0;
    final copy = DeviceFile.decode(tmp, await store.download(f.id));
    final now = await db.select(db.marks).get();
    final current = {for (final m in now) m.key: m.status};
    var restored = 0;
    for (final r in copy.rows.where((r) => r.entity == 'mark' && MarkEvent.isValidKey(r.id))) {
      final v = (jsonDecode(r.value) as Map).cast<String, Object?>();
      final status = r.deleted ? MarkStatus.none : MarkStatus.tryParse(v['status'] as String?);
      if (status == null || (current[r.id] ?? 'none') == status.name) continue;
      await marks.markHere(r.id, status, prayedAt: DateTime.tryParse(v['prayed_at'] as String? ?? ''));
      restored++;
    }
    return restored;
  }

  Future<int> _merge(List<ChangeRow> rows, HlcClock clock) async {
    var applied = 0;
    for (final r in rows) {
      final hlc = Hlc.tryParse(r.hlc);
      if (hlc == null) continue;
      switch (r.entity) {
        case 'mark':
          if (!MarkEvent.isValidKey(r.id)) continue;
          final v = (jsonDecode(r.value) as Map).cast<String, Object?>();
          final status = r.deleted ? MarkStatus.none : MarkStatus.tryParse(v['status'] as String?);
          if (status == null) continue;
          final prayed = DateTime.tryParse(v['prayed_at'] as String? ?? '');
          final event = MarkEvent(id: 'sync:${r.hlc}', key: r.id, status: status, prayedAt: prayed, hlc: hlc);
          if (await marks.applyChange(event) == ApplyResult.applied) applied++;
        case 'setting':
          if (await settings.applyChange(r.id, r.value, hlc, clock)) applied++;
      }
    }
    return applied;
  }

  Future<void> _pruneDeleted() async {
    final cutoff = _now().subtract(keepDeletedFor).millisecondsSinceEpoch;
    final rows = await (db.select(db.changes)..where((c) => c.deleted.equals(true))).get();
    for (final r in rows) {
      final h = Hlc.tryParse(r.hlc);
      if (h != null && h.wall < cutoff) {
        await (db.delete(db.changes)..where((c) => c.entity.equals(r.entity) & c.id.equals(r.id))).go();
      }
    }
  }

  Future<Uint8List> _export(String deviceId) async {
    final rows = await db.select(db.changes).get();
    return DeviceFile(
      DeviceMeta(deviceId: deviceId, deviceName: deviceName, exportedAt: _now()),
      [for (final r in rows) ChangeRow(entity: r.entity, id: r.id, value: r.value, deleted: r.deleted, hlc: r.hlc)],
    ).encode(tmp);
  }

  /// One merged copy a day, the last [historyDays] days. This device's
  /// file after a pull is the merged record.
  Future<void> _history(List<RemoteFile> files, Uint8List merged) async {
    final today = _isoDate(_now());
    final histories = [
      for (final f in files)
        if (DeviceFile.historyPattern.firstMatch(f.name) case final m?) (f, m[1]!),
    ];
    if (!histories.any((h) => h.$2 == today)) {
      await store.upload(DeviceFile.historyName(today), merged);
    }
    final oldest = _isoDate(_now().subtract(const Duration(days: historyDays)));
    for (final (f, date) in histories) {
      if (date.compareTo(oldest) < 0) await store.delete(f.id);
    }
  }

  static String _isoDate(DateTime t) =>
      '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';
}

/// Marks as a spreadsheet: one row per marked prayer.
String marksCsv(List<Mark> marks) {
  final b = StringBuffer('date,prayer,status,prayed_at\r\n');
  for (final m in marks..sort((a, b) => a.key.compareTo(b.key))) {
    final parts = m.key.split('/');
    final prayed = m.prayedAt == null ? '' : DateTime.fromMillisecondsSinceEpoch(m.prayedAt!, isUtc: true).toIso8601String();
    b.write('${parts[0]},${parts[1]},${m.status},$prayed\r\n');
  }
  return b.toString();
}
