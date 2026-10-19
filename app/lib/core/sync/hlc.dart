/// Hybrid logical clock (docs/design/data-and-backup.md, "Merge rule").
///
/// A stamp is wall time in ms (UTC), a counter for changes within the same
/// millisecond, and the device that made it. Stamps order by wall, then
/// counter, then device id, so every device settles a conflict the
/// same way.
class Hlc implements Comparable<Hlc> {
  const Hlc(this.wall, this.counter, this.device);

  final int wall;
  final int counter;
  final String device;

  /// The `at` field sent with a mark event: `2026-10-09T10:58:00.123Z-0000`.
  /// Fixed width, so stamps sort as strings.
  String get at {
    final iso = DateTime.fromMillisecondsSinceEpoch(wall, isUtc: true).toIso8601String();
    return '$iso-${counter.toString().padLeft(4, '0')}';
  }

  /// How a stamp is stored: `at|device`. Sorts the same as [compareTo].
  String get encoded => '$at|$device';

  static final _at = RegExp(r'^(\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3}Z)-(\d{4})$');

  /// Parses an `at` field; null when it isn't one.
  static Hlc? tryParseAt(String at, String device) {
    final m = _at.firstMatch(at);
    if (m == null || device.isEmpty || device.contains('|')) return null;
    final wall = DateTime.tryParse(m[1]!)?.millisecondsSinceEpoch;
    if (wall == null) return null;
    return Hlc(wall, int.parse(m[2]!), device);
  }

  /// [parse], or null for a malformed stamp (rows from other devices' files).
  static Hlc? tryParse(String encoded) {
    final i = encoded.indexOf('|');
    return i < 0 ? null : tryParseAt(encoded.substring(0, i), encoded.substring(i + 1));
  }

  static Hlc parse(String encoded) {
    final i = encoded.indexOf('|');
    final hlc = i < 0 ? null : tryParseAt(encoded.substring(0, i), encoded.substring(i + 1));
    if (hlc == null) throw FormatException('Not a clock stamp', encoded);
    return hlc;
  }

  @override
  int compareTo(Hlc other) {
    if (wall != other.wall) return wall.compareTo(other.wall);
    if (counter != other.counter) return counter.compareTo(other.counter);
    return device.compareTo(other.device);
  }

  bool operator >(Hlc other) => compareTo(other) > 0;

  @override
  bool operator ==(Object other) => other is Hlc && compareTo(other) == 0;

  @override
  int get hashCode => Object.hash(wall, counter, device);

  @override
  String toString() => encoded;
}

/// This device's clock. It never runs backwards and moves forward to the
/// latest stamp it has seen, so a phone with a slow clock can't lose a newer
/// mark.
class HlcClock {
  HlcClock(this.device, {Hlc? last, int Function()? physical})
      : _last = last ?? Hlc(0, 0, device),
        _physical = physical ?? (() => DateTime.now().millisecondsSinceEpoch);

  final String device;
  final int Function() _physical;
  Hlc _last;

  /// Remote stamps further ahead than this are refused.
  static const maxDrift = Duration(days: 1);

  Hlc get last => _last;

  /// A stamp for a change made on this device.
  Hlc tick() {
    final now = _physical();
    final wall = now > _last.wall ? now : _last.wall;
    final counter = wall == _last.wall ? _last.counter + 1 : 0;
    return _last = Hlc(wall, counter, device);
  }

  /// Folds in a stamp from another device. Returns false, and leaves the
  /// clock alone, when [remote] is more than a day ahead of this device.
  bool receive(Hlc remote) {
    final now = _physical();
    if (remote.wall - now > maxDrift.inMilliseconds) return false;
    final wall = [now, _last.wall, remote.wall].reduce((a, b) => a > b ? a : b);
    final int counter;
    if (wall == _last.wall && wall == remote.wall) {
      counter = (_last.counter > remote.counter ? _last.counter : remote.counter) + 1;
    } else if (wall == _last.wall) {
      counter = _last.counter + 1;
    } else if (wall == remote.wall) {
      counter = remote.counter + 1;
    } else {
      counter = 0;
    }
    _last = Hlc(wall, counter, device);
    return true;
  }
}
