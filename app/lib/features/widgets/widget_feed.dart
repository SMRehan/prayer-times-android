import 'dart:ui';

import 'package:timezone/timezone.dart' as tz;

import '../../core/alerts/alert_plan.dart';
import '../../core/engine/day_times.dart';
import '../../core/engine/hijri.dart';
import '../../core/engine/jamaat.dart';
import '../../core/engine/prayer.dart';
import '../../data/settings_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/format.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/tokens.g.dart';

/// Days of times handed to the widgets; the feed is rebuilt with the alert
/// plan (on every change, at app start and nightly).
const widgetDays = 14;

/// Everything the native widgets need to draw themselves at any moment
/// without the app running: times, marks, ready-made labels and colours.
/// Native code picks "now" and the countdown from the clock (WidgetFeed.kt).
Map<String, Object?> buildWidgetFeed({
  required List<DayTimes> days,
  required JamaatResolver jamaat,
  required Map<String, String> marks,
  required AppSettings settings,
  required L l,
  required HijriCalendar hijri,
  required DateTime now,
}) {
  final urduNames = settings.urduInterface || settings.names == PrayerNameScript.urdu;
  final locale = settings.urduInterface ? 'ur' : 'en';
  final f = settings.timeFormat;
  String name(Prayer p, bool friday) =>
      urduNames ? PrayerNames.ur(p.key, friday: friday) : PrayerNames.en(p.key, friday: friday);
  String nameEn(Prayer p, bool friday) => PrayerNames.en(p.key, friday: friday);
  int ms(DateTime t) => t.millisecondsSinceEpoch;

  final palette = switch (settings.widgetLook) {
    WidgetLook.app => settings.theme.palette,
    WidgetLook.light => palettes['classic']!,
    WidgetLook.dark || WidgetLook.clear => palettes['night']!,
  };
  String hex(Color c) => '#${c.toARGB32().toRadixString(16).padLeft(8, '0')}';

  return {
    'builtAt': ms(now),
    'place': settings.urduInterface ? settings.place.nameUr : settings.place.name,
    'urduNames': urduNames,
    'urduDigits': settings.urduDigits,
    'rtl': settings.urduInterface,
    'showHijri': settings.widgetHijri,
    'look': settings.widgetLook.name,
    'colors': {
      'surface': hex(palette.surface),
      'surfaceAlpha': settings.widgetLook == WidgetLook.clear ? 0.55 : 1.0,
      'ink': hex(palette.ink),
      'ink2': hex(palette.ink2),
      'line': hex(palette.line),
      'brand': hex(palette.brand),
      'onBrand': hex(palette.onBrand),
      'onBrand2': hex(palette.onBrand2),
      'signal': hex(palette.signal),
      'onSignal': hex(palette.onSignal),
      'btnBg': hex(palette.btnBg),
      'btnInk': hex(palette.btnInk),
      'jamaat': hex(palette.jamaat),
      'onJamaat': hex(palette.onJamaat),
      'late': hex(palette.late),
      'lateFill': hex(palette.lateFill),
      'missed': hex(palette.missed),
      'madeup': hex(palette.madeup),
      'now': hex(palette.now),
      'later': hex(palette.later),
    },
    // Templates: native code fills {minutes} and {hours}.
    'strings': {
      'minutes': l.minutes(-1).replaceAll('-1', '{minutes}'),
      'hoursMinutes': l.hoursMinutes(-1, -2).replaceAll('-1', '{hours}').replaceAll('-2', '{minutes}'),
      'inAt': l.wInMinAt('{duration}', settings.jamaat.masjid ?? l.wTheMasjid),
      'in': l.wIn('{duration}'),
      'toJamaat': l.wToJamaat,
      'left': l.wLeft,
      'today': l.widgetToday,
      'ofFive': l.wOfFive('{n}'),
      'allMarked': l.wAllMarked,
      'statusJamaat': l.statusJamaat,
      'statusOnTime': l.statusOnTime,
      'statusLate': l.statusLate,
      'statusMissed': l.statusMissed,
      'statusMadeUp': l.statusMadeUp,
      'statusNow': l.silentNow,
      'statusLater': l.laterToday,
    },
    'days': [
      for (final d in days)
        {
          'date': d.date.iso,
          // Midnight in the place's zone: the widgets' day changes here.
          'dayStart': ms(tz.TZDateTime(d.place.location, d.date.year, d.date.month, d.date.day)),
          'label': fmtDayShort(d.date, locale),
          'hijri': () {
            final h = hijri.of(d.date);
            return settings.urduInterface ? h.ur : h.en;
          }(),
          'prayers': [
            for (final p in Prayer.values)
              () {
                final w = d.window(p);
                final friday = d.date.isFriday;
                final j = jamaat.jamaat(d, p);
                final key = '${d.date.iso}/${p.name}';
                final silent = settings.autoSilentOn
                    ? prayerSilentWindow(d, w, j, settings.silent, settings.jamaat.jumuah)
                    : null;
                return {
                  'key': key,
                  'name': name(p, friday),
                  'nameEn': nameEn(p, friday),
                  'start': ms(w.start),
                  'end': ms(w.end),
                  'lateAt': ms(w.lateAt),
                  'jamaat': j == null ? null : ms(j),
                  'startLabel': f.short(w.start),
                  'jamaatLabel': j == null ? '' : f.short(j),
                  'jamaatFull': j == null ? '' : l.wJamaatAt(f.time(j)),
                  'startFull': l.wStarts(f.time(w.start)),
                  'silentFrom': silent == null ? null : ms(silent.from),
                  'silentLabel': silent == null ? '' : l.wSilentFrom(f.short(silent.from)),
                  'mark': marks[key],
                  'markLabel': l.wMarkPrayed(urduNames && !settings.urduInterface ? nameEn(p, friday) : name(p, friday)),
                  'toStart': l.wToStart(name(p, friday)),
                };
              }(),
          ],
        },
    ],
  };
}
