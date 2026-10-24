import '../../core/engine/prayer.dart';
import '../../core/reminders/reminder.dart';
import '../../l10n/app_localizations.dart';

/// "10 min before Asr jamaat · every day" (Agenda board).
String describeReminder(L l, Reminder r, {required bool urduNames, List<String>? weekdayNames}) {
  final key = switch (r.anchor) {
    ReminderAnchor.fajr => TimeKey.fajr,
    ReminderAnchor.sunrise => TimeKey.sunrise,
    ReminderAnchor.dhuhr => TimeKey.dhuhr,
    ReminderAnchor.asr => TimeKey.asr,
    ReminderAnchor.maghrib => TimeKey.maghrib,
    ReminderAnchor.isha => TimeKey.isha,
  };
  final name = urduNames ? PrayerNames.ar(key, friday: false) : PrayerNames.en(key, friday: false);
  final anchor = r.fromJamaat && r.anchor.prayer != null ? l.anchorJamaat(name) : name;
  final offset = r.offset == 0
      ? l.atTheTime
      : r.offset < 0
          ? l.minBefore('${-r.offset}')
          : l.minAfter('${r.offset}');
  final days = r.days.isEmpty || r.days.length == 7
      ? l.everyDay
      : (r.days.toList()..sort()).map((d) => (weekdayNames ?? _en)[d - 1]).join(', ');
  return l.reminderRule(offset, anchor, days);
}

const _en = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
