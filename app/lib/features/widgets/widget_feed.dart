import 'dart:ui';

import 'package:timezone/timezone.dart' as tz;

import '../../core/alerts/alert_plan.dart';
import '../../core/app_update.dart';
import '../../core/engine/day_times.dart';
import '../../core/engine/hijri.dart';
import '../../core/engine/jamaat.dart';
import '../../core/engine/periods.dart';
import '../../core/engine/prayer.dart';
import '../../core/engine/qibla.dart';
import '../../core/places/cities.dart';
import '../../core/tracker/tracker.dart';
import '../../data/settings_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/format.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/tokens.g.dart';
import '../../ui/widgets/settings_rows.dart' show controlAccent;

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
  Brightness brightness = Brightness.light,
  Map<String, String> weekMarks = const {},
  List<String> owed = const [],
}) {
  final urduNames = settings.urduInterface || settings.names == PrayerNameScript.arabic;
  final locale = settings.urduInterface ? 'ur' : 'en';
  final f = settings.timeFormat;
  final live = settings.alerts.live;
  String name(Prayer p, bool friday) =>
      urduNames ? PrayerNames.ar(p.key, friday: friday) : PrayerNames.en(p.key, friday: friday);
  String nameEn(Prayer p, bool friday) => PrayerNames.en(p.key, friday: friday);
  int ms(DateTime t) => t.millisecondsSinceEpoch;

  final palette = switch (settings.widgetLook) {
    WidgetLook.app => settings.effectiveTheme(brightness).palette,
    WidgetLook.light => palettes['classic']!,
    WidgetLook.dark || WidgetLook.clear => palettes['night']!,
  };
  String hex(Color c) => '#${c.toARGB32().toRadixString(16).padLeft(8, '0')}';

  return {
    'builtAt': ms(now),
    'place': settings.urduInterface ? settings.place.nameUr : settings.place.name,
    'urduNames': urduNames,
    'urduDigits': settings.urduDigits,
    'clock24': settings.clock24,
    // The always-on notification (drawn natively from this feed, refreshed each minute).
    'alwaysOn': settings.alerts.keepNotification || settings.alerts.live.on,
    'rtl': settings.urduInterface,
    'showHijri': settings.widgetHijri,
    'look': settings.widgetLook.name,
    // The widgets take the app's light or dark from the phone: the native side asks for a rebuild when
    // the phone's dark mode no longer matches 'isDark'.
    'followsSystem': settings.widgetLook == WidgetLook.app && settings.followSystem,
    'colors': {
      'isDark': palette.isDark,
      'bg': hex(palette.bg),
      'sunken': hex(palette.sunken),
      'track': hex(palette.track),
      // Rings, dividers and outlines on the watch: the text colour faded into the background, either theme.
      'prefText': hex(palette.prefText),
      'ring': hex(Color.lerp(palette.bg, palette.ink2, palette.isDark ? 0.42 : 0.38)!),
      'rowNow': hex(palette.rowNow),
      // What the watch's primary button uses: the phone's control colour, and the text on it.
      'control': hex(controlAccent(palette)),
      'onControl': hex(palette.isDark ? palette.onJamaat : palette.onBrand),
      'surface': hex(palette.surface),
      'surfaceAlpha': settings.widgetLook == WidgetLook.clear ? 0.55 : 1.0,
      'ink': hex(palette.ink),
      'ink2': hex(palette.ink2),
      'line': hex(palette.line),
      'brand': hex(palette.brand),
      'onBrand': hex(palette.onBrand),
      'onBrand2': hex(palette.onBrand2),
      'signal': hex(palette.signal),
      'phaseEnd': hex(palette.phaseEnd),
      // The four stretches of a prayer's time and the text on them (DESIGN.md §3.2).
      'periodDark': hex(palette.periodDark),
      'periodLight': hex(palette.periodLight),
      'periodYellow': hex(palette.periodYellow),
      'periodRed': hex(palette.periodRed),
      'onPeriod': hex(palette.onPeriod),
      // Both sets, for a card whose colour is not the theme's (the Smart countdown's dark teal on a light app).
      'periodDarkOnDark': hex(nightPalette.periodDark),
      'periodLightOnDark': hex(nightPalette.periodLight),
      'periodYellowOnDark': hex(nightPalette.periodYellow),
      'periodRedOnDark': hex(nightPalette.periodRed),
      'onPeriodOnDark': hex(nightPalette.onPeriod),
      'periodDarkOnLight': hex(classicPalette.periodDark),
      'periodLightOnLight': hex(classicPalette.periodLight),
      'periodYellowOnLight': hex(classicPalette.periodYellow),
      'periodRedOnLight': hex(classicPalette.periodRed),
      'onPeriodOnLight': hex(classicPalette.onPeriod),
      'onSignal': hex(palette.onSignal),
      'btnBg': hex(palette.btnBg),
      'btnInk': hex(palette.btnInk),
      'jamaat': hex(palette.jamaat),
      'onJamaat': hex(palette.onJamaat),
      'late': hex(palette.late),
      'lateFill': hex(palette.lateFill),
      'missed': hex(palette.missed),
      'madeup': hex(palette.madeup),
      'madeupFill': hex(palette.madeupFill),
      'now': hex(palette.now),
      'later': hex(palette.later),
    },
    // Templates: native code fills {minutes} and {hours}.
    'strings': _widgetStrings(l, settings),
    'watch': _watch(days, marks: {...weekMarks, ...marks}, owed: owed, settings: settings, phoneL: l, hijri: hijri, now: now),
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
          // "New date at Maghrib": from sunset the Hijri date is the next day's, as on Today.
          if (settings.hijriAtMaghrib) ...{
            'sunset': ms(d.sunset),
            'hijriAfterSunset': () {
              final h = hijri.of(d.date.addDays(1));
              return settings.urduInterface ? h.ur : h.en;
            }(),
          },
          'prayers': [
            for (final p in Prayer.values)
              () {
                final w = d.window(p);
                // The strip as Today shows it, seen from the end of the prayer before (Fajr: its own start).
                final prev = p.index == 0 ? null : d.window(Prayer.values[p.index - 1]).end;
                final friday = d.date.isFriday;
                final j = jamaat.jamaat(d, p);
                final key = '${d.date.iso}/${p.name}';
                final periods = PrayerPeriods(w, jamaat: j, warnMinutes: live.preferredBefore, soonMinutes: live.endBefore);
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
                  'endLabel': f.short(w.end),
                  // The preferred end: the school's earlier one, else the end itself (every prayer has one).
                  'prefLabel': f.short(w.preferredEnd),
                  'jamaatLabel': j == null ? '' : f.short(j),
                  'jamaatFull': j == null ? '' : l.wJamaatAt(f.time(j)),
                  'startFull': l.wStarts(f.time(w.start)),
                  'preferred': w.preferredUntil == null ? null : ms(w.preferredUntil!),
                  'silentFrom': silent == null ? null : ms(silent.from),
                  'silentTo': silent == null ? null : ms(silent.to),
                  'silentLabel': silent == null ? '' : l.wSilentFrom(f.short(silent.from)),
                  'mark': marks[key],
                  'markLabel': l.wMarkPrayed(urduNames && !settings.urduInterface ? nameEn(p, friday) : name(p, friday)),
                  'toStart': l.wToStart(name(p, friday)),
                  // Smart countdown: each moment's time in full (AM/PM unless 24-hour).
                  'startAt': f.time(w.start),
                  'jamaatAt': j == null ? '' : f.time(j),
                  // The school's earlier preferred end, when it has one. Ending soon is a setting, never a time shown.
                  'prefAt': periods.hasPref && periods.prefEnd.isAfter(periods.start) && periods.prefEnd.isBefore(periods.end)
                      ? f.time(periods.prefEnd)
                      : '',
                  'endAt': f.time(w.end),
                  'warn': ms(periods.warn),
                  'prefEnd': ms(periods.prefEnd),
                  'soon': ms(periods.soon),
                  'strip': stripData(days, w, j, prev != null && prev.isBefore(w.start) ? prev : w.start, live),
                };
              }(),
          ],
        },
    ],
  };
}

/// Three-letter Hijri month marks for the watch's month rail.
const _hijriAbbr = ['MUH', 'SAF', 'RB1', 'RB2', 'JM1', 'JM2', 'RAJ', 'SHA', 'RAM', 'SHW', 'DQA', 'DHJ'];

/// The templates native code fills ({minutes}, {hours}, {duration}, {n}).
Map<String, String> _widgetStrings(L l, AppSettings settings) => {
  'minutes': l.minutes(-1).replaceAll('-1', '{minutes}'),
  'hoursMinutes': l.hoursMinutes(-1, -2).replaceAll('-1', '{hours}').replaceAll('-2', '{minutes}'),
  'inAt': l.wInMinAt('{duration}', settings.jamaat.masjid ?? l.wTheMasjid),
  'in': l.wIn('{duration}'),
  'toJamaat': l.wToJamaat,
  'stale': l.wStale,
  'prayed': l.actionPrayed,
  'prayerStarted': l.wPrayerStarted('{prayer}'),
  'nextAt': l.wNextAt('{prayer}', '{time}'),
  'prayedCount': l.wPrayedCount('{n}'),
  // The status-bar chip's word, before the minutes ("Jamaat 4m").
  'chipStart': l.wChipStart,
  'chipJamaat': l.wChipJamaat,
  'chipPreferred': l.wChipPreferred,
  'chipEnds': l.wChipEnds,
  'chipSoon': l.wChipSoon,
  // The period colours' targets: the word in a block or pill, the short column label, and the sentence.
  'tgtPref': l.tgtPref,
  'tgtSoon': l.tgtSoon,
  'timeStart': l.timeStart,
  'timeJamaat': l.timeJamaat,
  'timePref': l.timePref,
  'timeSoon': l.timeSoon,
  'timeEnd': l.timeEnd,
  'inStarts': l.phaseStartsIn('{duration}'),
  'inJamaat': l.jamaatIn('{duration}'),
  'inPref': l.phasePreferredEndsIn('{duration}'),
  'inSoon': l.phaseSoonIn('{duration}'),
  'inEnds': l.phaseEndsIn('{duration}'),
  'missed': l.statusMissed,
  'madeUp': l.actionMadeUp,
  'qibla': l.actionQibla,
  // The notification's strip labels, as under Today's strip.
  'preferredUntil': l.preferredUntil,
  'preferred': l.wPreferredShort,
  'onTimeUntil': l.onTimeUntil,
  'ends': l.ends,
  'smartStarts': l.wSmartStarts,
  'smartJamaat': l.wSmartJamaat,
  'smartPreferred': l.wSmartPreferred,
  'smartEnds': l.wSmartEnds,
  'smartAt': l.wSmartAt('{time}'),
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
};

/// What only the watch needs: this week's glyphs, prayers to make up, the
/// Qibla, the Hijri month and the watch's own words.
Map<String, Object?> _watch(
  List<DayTimes> days, {
  required Map<String, String> marks,
  required List<String> owed,
  required AppSettings settings,
  required L phoneL,
  required HijriCalendar hijri,
  required DateTime now,
}) {
  // The watch's own words are always English; only prayer names follow the phone (English or Urdu script).
  final l = lookupL(const Locale('en'));
  final place = settings.place;
  final today = CivilDate.of(tz.TZDateTime.from(now, place.location));
  const locale = 'en';
  final urduNames = settings.urduInterface || settings.names == PrayerNameScript.arabic;
  final letters = l.watchDayLetters.split(',');
  final bearing = qiblaBearing(place.latitude, place.longitude);
  final month = hijriMonthOf(today, hijri);
  var jamaatCount = 0;
  final week = [
    for (var i = 6; i >= 0; i--)
      () {
        final d = today.addDays(-i);
        final statuses = [for (final p in Prayer.values) marks['${d.iso}/${p.name}'] ?? (i == 0 ? '' : 'unmarked')];
        jamaatCount += statuses.where((x) => x == 'jamaat').length;
        return {'letter': letters[d.weekday % 7], 'date': d.iso, 'statuses': statuses, 'today': i == 0};
      }(),
  ];
  String name(Prayer p, bool friday) =>
      urduNames ? PrayerNames.ar(p.key, friday: friday) : PrayerNames.en(p.key, friday: friday);
  // The latest release the phone found (More › About › Check for new versions): the watch compares it with
  // its own version and says when it is behind.
  final release = settings.updateCheck ? AppRelease.fromJson(settings.updateLatest) : null;
  return {
    if (release != null && release.watchUrl != null)
      'release': {'name': release.name, 'code': release.code, 'line': l.watchUpdateIsOut(release.name), 'note': l.watchUpdateNote},
    'week': week,
    'weekSummary': l.watchWeekSummary('$jamaatCount', '${owed.length}'),
    'owed': [
      for (final k in owed)
        () {
          final d = CivilDate.parse(k.split('/')[0]);
          final p = Prayer.values.byName(k.split('/')[1]);
          return {'key': k, 'name': name(p, d.isFriday), 'label': fmtDayShort(d, locale)};
        }(),
    ],
    'prefs': {
      'oneTap': settings.watchOneTap,
      'vibrateAdhan': settings.watchVibrate,
      'tapBeforeJamaat': settings.watchTapBefore,
      // The minutes the period colours turn on: before the preferred end (light green) and before the end (red).
      'preferredWarnMin': settings.alerts.live.preferredBefore,
      'endingSoonMin': settings.alerts.live.endBefore,
    },
    'qibla': {
      'bearing': bearing,
      'km': distanceKm(place.latitude, place.longitude, 21.4225, 39.8262).round(),
      // For the watch to turn its magnetic heading into true north.
      'lat': place.latitude,
      'lon': place.longitude,
    },
    'hijriMonth': {
      'title': '${month.hijri.monthEn} ${month.hijri.year}',
      'sub': l.rangeTo(fmtDayShort(month.first, locale), fmtDayShort(month.last, locale)),
      // Sunday-first grid offset of the 1st.
      'lead': month.first.weekday - 1,
      'length': month.first.daysUntil(month.last) + 1,
      'today': month.first.daysUntil(today) + 1,
      'letters': letters,
    },
    // Last month, this month and next, so the watch can page between them.
    'hijriMonths': [
      for (final m in [hijriMonthOf(month.first.addDays(-1), hijri), month, hijriMonthOf(month.last.addDays(1), hijri)])
        {
          'title': '${m.hijri.monthEn} ${m.hijri.year}',
          'abbr': _hijriAbbr[m.hijri.month - 1],
          'sub': l.rangeTo(fmtDayShort(m.first, locale), fmtDayShort(m.last, locale)),
          'first': m.first.iso,
          'lead': m.first.weekday - 1,
          'length': m.first.daysUntil(m.last) + 1,
          // 0 when today is not in this month.
          'today': (m.first.daysUntil(today) >= 0 && today.daysUntil(m.last) >= 0) ? m.first.daysUntil(today) + 1 : 0,
        },
    ],
    'dayLabels': {for (final d in days) d.date.iso: fmtDayShort(d.date, 'en')},
    'dayHijri': {for (final d in days) d.date.iso: hijri.of(d.date).en},
    if (settings.hijriAtMaghrib) 'dayHijriAfterSunset': {for (final d in days) d.date.iso: hijri.of(d.date.addDays(1)).en},
    'strings': {
      ..._widgetStrings(l, settings),
      'toStart': l.wToStart('{name}'),
      'preferredUntil': l.preferredUntilAt('{time}'),
      'dayJamaat': l.watchDayJamaat('{time}'),
      'dayPreferred': l.watchDayPreferred('{time}'),
      'dayStarts': l.watchDayStarts('{time}'),
      'updateReady': l.watchUpdateReady('{version}'),
      'updateNotAllowed': l.watchUpdateNotAllowed,
      'updateInstalling': l.watchUpdateInstalling,
      'prayed': l.watchPrayed,
      'howDidYouPray': l.watchHowDidYouPray,
      'withJamaat': l.statusJamaat,
      'onTime': l.statusOnTime,
      'late': l.statusLate,
      'madeUp': l.statusMadeUp,
      'missed': l.statusMissed,
      'unmark': l.removeMark,
      'swipeCancel': l.watchSwipeCancel,
      'toMakeUp': l.makeUpTitle,
      'markMadeUp': l.watchMarkMadeUp,
      // The action word, as on the phone's ended notification ("Made up"), not the status ("Made up (qaza)").
      'madeUpAction': l.actionMadeUp,
      'timeHasEnded': l.watchTimeHasEnded,
      'notMarked': l.notYetMarked,
      'nothingOwed': l.watchNothingOwed,
      'synced': l.watchSynced,
      'savedHere': l.watchSavedHere,
      'jamaatInShort': l.watchJamaatInShort('{minutes}'),
      'startsInShort': l.watchStartsInShort('{minutes}'),
      'undo': l.watchUndo,
      'change': l.watchChange,
      'next': l.watchNext,
      'today': l.watchToday,
      'thisWeek': l.watchThisWeek,
      'qibla': l.watchQibla,
      'facing': l.watchFacing,
      'turnLeft': l.watchTurnLeft('{deg}'),
      'turnRight': l.watchTurnRight('{deg}'),
      'adhanAt': l.watchAdhanAt('{time}'),
      'silentFrom': l.watchSilentFrom('{time}'),
      'jamaatIn': l.watchJamaatIn('{time}', '{minutes}'),
      'startsIn': l.watchStartsIn('{time}', '{minutes}'),
      'noPhone': l.watchNoPhone,
    },
  };
}
