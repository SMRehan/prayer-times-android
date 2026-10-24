import '../../core/alerts/alert_plan.dart';
import '../../core/engine/day_times.dart';
import '../../core/engine/jamaat.dart';
import '../../core/engine/prayer.dart';
import '../../data/settings_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/format.dart';

/// The calendar events for [days] (CalendarEvents board): one per prayer,
/// keyed like marks so an edit replaces the same event. Each covers the
/// silent window, the jamaat's 15 minutes, or the whole prayer time.
List<Map<String, Object?>> calendarEvents(List<DayTimes> days, JamaatResolver jamaat, AppSettings s, L l) {
  final urdu = s.urduInterface || s.names == PrayerNameScript.arabic;
  final out = <Map<String, Object?>>[];
  for (final d in days) {
    for (final p in Prayer.values) {
      final w = d.window(p);
      final j = jamaat.jamaat(d, p);
      final silent = prayerSilentWindow(d, w, j, s.silent, s.jamaat.jumuah);
      final (DateTime start, DateTime end) = switch (s.calendarSpan) {
        CalendarSpan.silent when silent != null => (silent.from, silent.to),
        CalendarSpan.jamaat when j != null => (j, j.add(const Duration(minutes: 15))),
        CalendarSpan.whole => (w.start, w.end),
        _ => j != null ? (j, j.add(const Duration(minutes: 15))) : (w.start, w.start.add(const Duration(minutes: 15))),
      };
      final friday = d.date.isFriday;
      out.add({
        'key': '${d.date.iso}/${p.name}',
        'title': urdu ? PrayerNames.ar(p.key, friday: friday) : PrayerNames.en(p.key, friday: friday),
        'description': [
          if (j != null) l.eventJamaat(fmtTime(j)),
          if (silent != null) l.eventSilent(fmtTimeShort(silent.from), fmtTimeShort(silent.to)),
        ].join('. '),
        'start': start.millisecondsSinceEpoch,
        'end': end.millisecondsSinceEpoch,
      });
    }
  }
  return out;
}
