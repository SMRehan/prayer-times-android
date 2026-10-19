import 'dart:io';
import 'dart:typed_data';

import 'package:sqlite3/sqlite3.dart';

/// One change row, as kept in the change table and in device files.
class ChangeRow {
  const ChangeRow({required this.entity, required this.id, required this.value, required this.deleted, required this.hlc});

  final String entity;
  final String id;

  /// JSON.
  final String value;
  final bool deleted;

  /// `at|device`.
  final String hlc;
}

/// Who wrote a device file, and when.
class DeviceMeta {
  const DeviceMeta({required this.deviceId, required this.deviceName, required this.exportedAt, this.formatVersion = DeviceFile.formatVersion});

  final String deviceId;
  final String deviceName;
  final DateTime exportedAt;
  final int formatVersion;
}

/// A device's file in the Drive app folder (docs/design/data-and-backup.md):
/// a SQLite file with a `meta` table and that device's `changes`. This is
/// the documented contract other readers use, not the app's own tables.
///
/// Format 1:
/// - `meta(key TEXT PRIMARY KEY, value TEXT)`: `format_version`,
///   `device_id`, `device_name`, `exported_at` (ISO 8601, UTC).
/// - `changes(entity TEXT, id TEXT, value TEXT, deleted INTEGER, hlc TEXT,
///   PRIMARY KEY (entity, id))`: the latest change per key.
class DeviceFile {
  const DeviceFile(this.meta, this.rows);

  static const formatVersion = 1;

  final DeviceMeta meta;
  final List<ChangeRow> rows;

  /// Device files are `sync-<device id>.sqlite`; daily merged copies are
  /// `history-<YYYY-MM-DD>.sqlite`.
  static String nameFor(String deviceId) => 'sync-$deviceId.sqlite';
  static String historyName(String isoDate) => 'history-$isoDate.sqlite';
  static final syncPattern = RegExp(r'^sync-(.+)\.sqlite$');
  static final historyPattern = RegExp(r'^history-(\d{4}-\d{2}-\d{2})\.sqlite$');

  /// Writes the file through a scratch path in [tmp] and returns its bytes.
  Uint8List encode(Directory tmp) {
    final path = '${tmp.path}/out-${DateTime.now().microsecondsSinceEpoch}.sqlite';
    final db = sqlite3.open(path);
    try {
      db.execute('CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
      db.execute('CREATE TABLE changes (entity TEXT NOT NULL, id TEXT NOT NULL, value TEXT NOT NULL, '
          'deleted INTEGER NOT NULL DEFAULT 0, hlc TEXT NOT NULL, PRIMARY KEY (entity, id))');
      final m = db.prepare('INSERT INTO meta VALUES (?, ?)');
      m.execute(['format_version', '${meta.formatVersion}']);
      m.execute(['device_id', meta.deviceId]);
      m.execute(['device_name', meta.deviceName]);
      m.execute(['exported_at', meta.exportedAt.toUtc().toIso8601String()]);
      m.close();
      db.execute('BEGIN');
      final c = db.prepare('INSERT INTO changes VALUES (?, ?, ?, ?, ?)');
      for (final r in rows) {
        c.execute([r.entity, r.id, r.value, r.deleted ? 1 : 0, r.hlc]);
      }
      c.close();
      db.execute('COMMIT');
    } finally {
      db.close();
    }
    final f = File(path);
    final bytes = f.readAsBytesSync();
    f.deleteSync();
    return bytes;
  }

  /// Reads a device file. Throws [FormatException] for a file from a newer
  /// app or that isn't a device file.
  static DeviceFile decode(Directory tmp, Uint8List bytes) {
    final path = '${tmp.path}/in-${DateTime.now().microsecondsSinceEpoch}.sqlite';
    final f = File(path)..writeAsBytesSync(bytes);
    try {
      final db = sqlite3.open(path, mode: OpenMode.readOnly);
      try {
        final meta = {for (final r in db.select('SELECT key, value FROM meta')) r['key'] as String: r['value'] as String};
        final version = int.tryParse(meta['format_version'] ?? '') ?? 0;
        if (version < 1 || version > formatVersion) throw FormatException('device file format $version');
        final rows = [
          for (final r in db.select('SELECT entity, id, value, deleted, hlc FROM changes'))
            ChangeRow(
              entity: r['entity'] as String,
              id: r['id'] as String,
              value: r['value'] as String,
              deleted: (r['deleted'] as int) != 0,
              hlc: r['hlc'] as String,
            ),
        ];
        return DeviceFile(
          DeviceMeta(
            deviceId: meta['device_id'] ?? '',
            deviceName: meta['device_name'] ?? '',
            exportedAt: DateTime.tryParse(meta['exported_at'] ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0),
            formatVersion: version,
          ),
          rows,
        );
      } finally {
        db.close();
      }
    } on SqliteException catch (e) {
      throw FormatException('not a device file: ${e.message}');
    } finally {
      if (f.existsSync()) f.deleteSync();
    }
  }
}
