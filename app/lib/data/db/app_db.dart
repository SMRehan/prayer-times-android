import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_db.g.dart';

/// Key-value settings. Values are JSON strings so new settings need no
/// migration. Per-device settings carry the device id in the key.
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// One row per prayer marked: the working record Today and the tracker read.
/// The key is `2026-10-09/asr` (Friday keeps `dhuhr`), the same key the
/// change table and automation use. An unmark deletes the row.
class Marks extends Table {
  TextColumn get key => text()();

  /// `jamaat`, `ontime`, `late`, `missed` or `madeup`.
  TextColumn get status => text()();

  /// When it was prayed, ms since epoch (UTC). Null for `missed`.
  IntColumn get prayedAt => integer().nullable()();

  /// The clock stamp of the change that set this row (`at|device`).
  TextColumn get hlc => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// The latest change per key, the rows a device's Drive file carries
/// (docs/design/data-and-backup.md, "On each device").
class Changes extends Table {
  /// `mark`, `setting`, `jamaat_rule`, …
  TextColumn get entity => text()();
  TextColumn get id => text()();

  /// JSON. Marks: `{"status": "jamaat", "prayed_at": "2026-10-09T10:58:00.000Z"}`.
  TextColumn get value => text()();

  /// An unmark or removal; kept 90 days, then dropped.
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  /// `at|device`; sorts as the merge order.
  TextColumn get hlc => text()();

  @override
  Set<Column<Object>> get primaryKey => {entity, id};
}

/// Event ids already applied, so a retried automation message applies once.
class SeenEvents extends Table {
  TextColumn get id => text()();
  IntColumn get seenAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(tables: [Settings, Marks, Changes, SeenEvents])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _open());

  static QueryExecutor _open() => driftDatabase(name: 'prayertimes');

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        // From v2 on: `dart run drift_dev make-migrations` writes
        // app_db.steps.dart and this becomes `onUpgrade: stepByStep(...)`.
        onUpgrade: (m, from, to) async {},
      );
}
