import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/engine/day_times.dart';
import '../../core/islamic/islamic_dates.dart';
import '../../core/tracker/tracker.dart';
import 'calendar_screen.dart' show marksRangeProvider, trackingSinceProvider;

/// Days in a row with all five prayed, up to yesterday (or today once it is complete).
final streakProvider = Provider<int>((ref) {
  final today = ref.watch(todayDateProvider);
  final from = today.addDays(-400);
  final marks = ref.watch(marksRangeProvider((from.iso, today.iso))).value ?? const {};
  final days = trackerDays(
    from: from,
    to: today,
    today: today,
    marks: marks,
    todayTimes: ref.watch(dayTimesProvider(today)),
    now: ref.watch(nowProvider).value ?? ref.watch(clockProvider).now(),
    since: ref.watch(trackingSinceProvider).value,
  );
  return fullDayStreak(countedDays(days, today));
});

/// The Islamic dates that fall on [date] in the user's Hijri calendar.
final islamicEventsForProvider = Provider.family<List<IslamicEvent>, CivilDate>((ref, date) {
  final month = hijriMonthOf(date, ref.watch(hijriProvider));
  return islamicEventsOn(islamicEventsInMonth(month.hijri.month, month.first, month.last), date);
});
