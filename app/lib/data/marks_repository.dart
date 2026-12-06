import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';

import '../core/sync/hlc.dart';
import '../core/sync/mark_event.dart';
import 'db/app_db.dart';

/// What happened to an event (applied, stale or duplicate).
enum ApplyResult {
  applied,

  /// A newer change for the key is already here.
  stale,

  /// This event id was applied before.
  duplicate,

  /// The event came from this device and looped back.
  own,

  /// The sender's clock is more than a day ahead.
  future,
}

/// Marks keyed `2026-10-09/asr`. Taps, the watch and automation all go
/// through [apply], so every change lands in the marks table, the change
/// table and the clock the same way.
class MarksRepository {
  MarksRepository(this._db, {int Function()? physicalClock, Random? random, this.onLocal})
      : _physical = physicalClock ?? (() => DateTime.now().millisecondsSinceEpoch),
        _random = random ?? Random.secure();

  /// Told about every mark made on this device, to announce it as `MARKED`.
  void Function(MarkEvent event)? onLocal;

  final AppDatabase _db;
  final int Function() _physical;
  final Random _random;
  Future<HlcClock>? _clock;

  /// How long applied event ids are remembered.
  static const seenFor = Duration(days: 30);

  static const deviceIdKey = 'deviceId';

  Future<HlcClock> get clock => _clock ??= _openClock();

  Future<String> get deviceId async => (await clock).device;

  /// This phone's own latest change to every mark dated [from]..[to]
  /// (YYYY-MM-DD, inclusive), unmarks included as `none`, in the hub's mark
  /// shape, so an automation can re-send marks it missed from the `MARKED`
  /// broadcast. A mark whose latest
  /// change came from another device carries that device's stamp and is left
  /// out: the hub already has it.
  Future<List<Map<String, Object?>>> ownChanges(String from, String to) async {
    final me = await deviceId;
    final rows = await (_db.select(_db.changes)
          ..where((c) => c.entity.equals('mark') & c.id.isBiggerOrEqualValue('$from/') & c.id.isSmallerThanValue('$to/~'))
          ..orderBy([(c) => OrderingTerm.asc(c.id)]))
        .get();
    final out = <Map<String, Object?>>[];
    for (final r in rows) {
      final hlc = Hlc.tryParse(r.hlc);
      if (hlc == null || hlc.device != me || !MarkEvent.isValidKey(r.id)) continue;
      final value = jsonDecode(r.value) as Map<String, Object?>;
      final status = r.deleted ? 'none' : value['status'] as String?;
      out.add({'key': r.id, 'status': status, 'prayedAt': status == 'none' ? null : value['prayed_at'], 'at': hlc.at});
    }
    return out;
  }

  Future<HlcClock> _openClock() async {
    final device = await _db.transaction(() async {
      final row = await (_db.select(_db.settings)..where((s) => s.key.equals(deviceIdKey))).getSingleOrNull();
      if (row != null) return jsonDecode(row.value) as String;
      final suffix = List.generate(4, (_) => _random.nextInt(16).toRadixString(16)).join();
      final id = 'phone-$suffix';
      await _db.into(_db.settings).insert(SettingsCompanion.insert(
            key: deviceIdKey,
            value: jsonEncode(id),
            updatedAt: _physical(),
          ));
      return id;
    });
    final latest = await _db
        .customSelect('SELECT MAX(hlc) AS h FROM changes', readsFrom: {_db.changes})
        .map((r) => r.read<String?>('h'))
        .getSingle();
    final last = latest == null ? null : Hlc.parse(latest);
    return HlcClock(
      device,
      last: last == null ? null : Hlc(last.wall, last.counter, device),
      physical: _physical,
    );
  }

  /// Marks for one date, by prayer name (`fajr`, `dhuhr`, …).
  Stream<Map<String, String>> watchDay(String isoDate) {
    final q = _db.select(_db.marks)..where((m) => m.key.like('$isoDate/%'));
    return q.watch().map((rows) => {for (final r in rows) r.key.split('/').last: r.status});
  }

  /// Marks from [fromIso] to [toIso] inclusive, by key.
  Future<Map<String, String>> between(String fromIso, String toIso) async {
    final q = _db.select(_db.marks)
      ..where((m) => m.key.isBiggerOrEqualValue(fromIso) & m.key.isSmallerThanValue('$toIso/~'));
    return {for (final r in await q.get()) r.key: r.status};
  }

  /// Every mark from [fromIso] to [toIso], updated as they change.
  Stream<Map<String, String>> watchBetween(String fromIso, String toIso) {
    final q = _db.select(_db.marks)
      ..where((m) => m.key.isBiggerOrEqualValue(fromIso) & m.key.isSmallerThanValue('$toIso/~'));
    return q.watch().map((rows) => {for (final r in rows) r.key: r.status});
  }

  /// The date of the earliest mark (YYYY-MM-DD), or null with none.
  Stream<String?> watchFirstDate() {
    final q = _db.select(_db.marks)
      ..orderBy([(m) => OrderingTerm.asc(m.key)])
      ..limit(1);
    return q.watch().map((rows) => rows.isEmpty ? null : rows.first.key.split('/').first);
  }

  /// The date of the earliest mark (YYYY-MM-DD) now, or null with none.
  Future<String?> firstDate() async {
    final q = _db.select(_db.marks)
      ..orderBy([(m) => OrderingTerm.asc(m.key)])
      ..limit(1);
    final rows = await q.get();
    return rows.isEmpty ? null : rows.first.key.split('/').first;
  }

  /// Keys of every prayer marked [status], oldest first.
  Future<List<String>> withStatus(String status) async {
    final q = _db.select(_db.marks)
      ..where((m) => m.status.equals(status))
      ..orderBy([(m) => OrderingTerm.asc(m.key)]);
    return [for (final r in await q.get()) r.key];
  }

  /// Keys of every prayer marked [status], oldest first, updated as they change.
  Stream<List<String>> watchWithStatus(String status) {
    final q = _db.select(_db.marks)
      ..where((m) => m.status.equals(status))
      ..orderBy([(m) => OrderingTerm.asc(m.key)]);
    return q.watch().map((rows) => [for (final r in rows) r.key]);
  }

  /// Marks or unmarks a prayer on this device. Returns the event, which the
  /// platform layer announces as `MARKED`.
  Future<MarkEvent> markHere(String key, MarkStatus status, {DateTime? prayedAt}) async {
    if (!MarkEvent.isValidKey(key)) throw ArgumentError.value(key, 'key');
    final c = await clock;
    final event = MarkEvent(
      id: newEventId(_random),
      key: key,
      status: status,
      prayedAt: status.prayed ? prayedAt : null,
      hlc: c.tick(),
    );
    await _write(event);
    onLocal?.call(event);
    return event;
  }

  Future<MarkEvent> mark(String key, String status, DateTime prayedAt) =>
      markHere(key, MarkStatus.tryParse(status)!, prayedAt: prayedAt);

  Future<MarkEvent> unmark(String key) => markHere(key, MarkStatus.none);

  /// Merges a change row from another device's Drive file: last writer
  /// wins by clock, with no event-id bookkeeping (a file is read whole on
  /// every sync, so its rows come again and again).
  Future<ApplyResult> applyChange(MarkEvent event) async {
    final c = await clock;
    if (event.device == c.device) return ApplyResult.own;
    return _db.transaction(() async {
      if (!c.receive(event.hlc)) return ApplyResult.future;
      final current = await (_db.select(_db.changes)
            ..where((ch) => ch.entity.equals('mark') & ch.id.equals(event.key)))
          .getSingleOrNull();
      if (current != null && !(event.hlc > Hlc.parse(current.hlc))) return ApplyResult.stale;
      await _write(event);
      return ApplyResult.applied;
    });
  }

  /// Applies an event from the watch, another device or automation.
  Future<ApplyResult> applyRemote(MarkEvent event) async {
    final c = await clock;
    if (event.device == c.device) return ApplyResult.own;
    return _db.transaction(() async {
      final seen = await (_db.select(_db.seenEvents)..where((s) => s.id.equals(event.id))).getSingleOrNull();
      if (seen != null) return ApplyResult.duplicate;
      if (!c.receive(event.hlc)) return ApplyResult.future;
      final now = _physical();
      await _db.into(_db.seenEvents).insert(SeenEventsCompanion.insert(id: event.id, seenAt: now));
      await (_db.delete(_db.seenEvents)..where((s) => s.seenAt.isSmallerThanValue(now - seenFor.inMilliseconds)))
          .go();
      final current = await (_db.select(_db.changes)
            ..where((ch) => ch.entity.equals('mark') & ch.id.equals(event.key)))
          .getSingleOrNull();
      if (current != null && !(event.hlc > Hlc.parse(current.hlc))) return ApplyResult.stale;
      await _write(event);
      return ApplyResult.applied;
    });
  }

  Future<void> _write(MarkEvent e) => _db.transaction(() async {
        final hlc = e.hlc.encoded;
        if (e.status == MarkStatus.none) {
          await (_db.delete(_db.marks)..where((m) => m.key.equals(e.key))).go();
        } else {
          await _db.into(_db.marks).insertOnConflictUpdate(MarksCompanion.insert(
                key: e.key,
                status: e.status.name,
                prayedAt: Value(e.prayedAt?.toUtc().millisecondsSinceEpoch),
                hlc: hlc,
              ));
        }
        await _db.into(_db.changes).insertOnConflictUpdate(ChangesCompanion.insert(
              entity: 'mark',
              id: e.key,
              value: jsonEncode({
                'status': e.status.name,
                'prayed_at': e.prayedAt?.toUtc().toIso8601String(),
              }),
              deleted: Value(e.status == MarkStatus.none),
              hlc: hlc,
            ));
      });
}
