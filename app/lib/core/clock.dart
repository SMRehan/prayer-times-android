/// The app's notion of "now", so tests and demos can pin it.
abstract class Clock {
  DateTime now();
}

class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}

/// A clock that starts at [start] and then runs at real speed. Used for
/// `--dart-define=DEMO_NOW=2026-10-09T15:48:00+05:00` to reproduce a board.
class OffsetClock implements Clock {
  OffsetClock(DateTime start) : _offset = start.difference(DateTime.now());

  final Duration _offset;

  @override
  DateTime now() => DateTime.now().add(_offset);
}

/// Reads DEMO_NOW from the build, or uses the system clock.
Clock clockFromEnvironment() {
  const demo = String.fromEnvironment('DEMO_NOW');
  if (demo.isEmpty) return const SystemClock();
  return OffsetClock(DateTime.parse(demo));
}
