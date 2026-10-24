import 'dart:math';

import 'hlc.dart';

/// A mark's status as stored, synced and sent to automation. `none` unmarks.
enum MarkStatus {
  jamaat,
  ontime,
  late,
  missed,
  madeup,
  none;

  static MarkStatus? tryParse(String? raw) => values.where((s) => s.name == raw).firstOrNull;

  /// Whether a prayer marked this way has a time it was prayed.
  bool get prayed => this != missed && this != none;
}

/// One mark change, from a tap, the watch, or automation
/// (docs/design/data-and-backup.md, "Automation hooks").
class MarkEvent {
  const MarkEvent({
    required this.id,
    required this.key,
    required this.status,
    required this.prayedAt,
    required this.hlc,
  });

  /// A UUID per event, so a retried message is applied once.
  final String id;

  /// `2026-10-09/asr`; Friday stays `dhuhr`.
  final String key;
  final MarkStatus status;

  /// When the prayer was prayed; null for `missed` and `none`.
  final DateTime? prayedAt;

  /// When the change was made, and on which device.
  final Hlc hlc;

  String get device => hlc.device;

  static final keyPattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})/(fajr|dhuhr|asr|maghrib|isha)$');

  static bool isValidKey(String key) {
    final m = keyPattern.firstMatch(key);
    if (m == null) return false;
    final y = int.parse(m[1]!), mo = int.parse(m[2]!), d = int.parse(m[3]!);
    final date = DateTime.utc(y, mo, d);
    return date.year == y && date.month == mo && date.day == d;
  }

  /// The extras of a `MARKED` broadcast. All values are strings so Automate
  /// and Tasker read them without type juggling.
  Map<String, String> toExtras() => {
        'id': id,
        'key': key,
        'status': status.name,
        'prayed_at': prayedAt?.toUtc().toIso8601String() ?? '',
        'at': hlc.at,
        'device': device,
      };

  /// Reads a `MARK` broadcast or App Intent. Returns the reason when the
  /// event is malformed, so the receiver can log it.
  static (MarkEvent?, String?) fromExtras(Map<String, Object?> extras) {
    String? str(String name) {
      final v = extras[name];
      return v is String && v.isNotEmpty ? v : null;
    }

    final id = str('id');
    final key = str('key');
    final status = MarkStatus.tryParse(str('status'));
    final at = str('at');
    final device = str('device');
    if (id == null) return (null, 'missing id');
    if (key == null || !isValidKey(key)) return (null, 'bad key');
    if (status == null) return (null, 'bad status');
    if (at == null || device == null) return (null, 'missing at or device');
    final hlc = Hlc.tryParseAt(at, device);
    if (hlc == null) return (null, 'bad at');
    final rawPrayed = str('prayed_at');
    final prayedAt = rawPrayed == null ? null : DateTime.tryParse(rawPrayed);
    if (rawPrayed != null && prayedAt == null) return (null, 'bad prayed_at');
    return (
      MarkEvent(
        id: id,
        key: key,
        status: status,
        prayedAt: status.prayed ? prayedAt : null,
        hlc: hlc,
      ),
      null,
    );
  }
}

/// When a prayer counts as prayed (the automation contract, 18 and
/// 19 Oct 2026): jamaat (or the start) for `jamaat` and `ontime`; for
/// `late`, [at] or the end clamped to [lateAt] through one minute before
/// the end, one minute before the end when no time is known; for `madeup`,
/// [at], the time of the tap.
DateTime? defaultPrayedAt(
  MarkStatus status, {
  required DateTime start,
  required DateTime end,
  DateTime? jamaat,
  DateTime? lateAt,
  DateTime? at,
}) {
  final lastMinute = end.subtract(const Duration(minutes: 1));
  final late = lateAt ?? end;
  // On time: now while it is still on time; once late, the jamaat if it came before the late
  // boundary, else the start (Raycast, 25 Oct). With no clock, the jamaat or the start.
  DateTime onTime() {
    if (at != null && !at.isBefore(start) && at.isBefore(late)) return at;
    if (jamaat != null && jamaat.isBefore(late) && !jamaat.isBefore(start)) return jamaat;
    return start;
  }

  switch (status) {
    case MarkStatus.jamaat:
      // The jamaat once it has passed; before it, as on time.
      if (jamaat != null && (at == null || !at.isBefore(jamaat))) return jamaat;
      return onTime();
    case MarkStatus.ontime:
      return onTime();
    case MarkStatus.late:
      final t = at ?? lastMinute;
      final floor = lateAt ?? start;
      if (t.isBefore(floor)) return floor.isAfter(lastMinute) ? lastMinute : floor;
      return t.isAfter(lastMinute) ? lastMinute : t;
    case MarkStatus.madeup:
      return at ?? end;
    // Missed: no time.
    case MarkStatus.missed || MarkStatus.none:
      return null;
  }
}

/// A random (version 4) UUID.
String newEventId([Random? random]) {
  final r = random ?? Random.secure();
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
      '${h.substring(16, 20)}-${h.substring(20)}';
}
