import 'package:timezone/timezone.dart' as tz;

import '../engine/day_times.dart';
import '../engine/jamaat.dart';
import '../engine/periods.dart';
import '../engine/prayer.dart';
import 'alert_settings.dart';

/// What an alert event does when its time comes. The Android side
/// (AlertReceiver.kt) switches on [name].
enum AlertKind {
  /// The prayer starts: adhan, beep or vibration, full-screen if allowed.
  adhan,

  /// Minutes before jamaat (before the khutbah on Friday).
  headsUp,

  /// The phone goes quiet for jamaat.
  silentStart,

  /// Sound comes back.
  silentEnd,

  /// After the silent window, if the prayer isn't marked.
  didYouPray,

  /// Before the prayer counts as late, if it isn't marked.
  endingSoon,

  /// The ongoing notification changes (DESIGN.md §13, NotifBar board).
  bar,

  /// Recompute the plan in the background.
  refresh,

  /// One of the user's own reminders (Reminders tab).
  reminder,

  /// Check where the phone is ("Update automatically"), 30 min before each phase.
  locationCheck,
}

/// A button on a notification. [action] is handled natively; `mark:*`
/// actions are queued for Dart.
class AlertAction {
  const AlertAction(this.action, this.label);

  /// `snooze`, `skipSilence`, `stop`, `qibla`, `open`, `mark:jamaat`,
  /// `mark:ontime`, `mark:late`, `dismiss`.
  final String action;
  final String label;

  Map<String, Object?> toJson() => {'action': action, 'label': label};
}

/// One scheduled moment.
class AlertEvent {
  const AlertEvent({
    required this.id,
    required this.at,
    required this.kind,
    this.key,
    this.title = '',
    this.text = '',
    this.actions = const [],
    this.data = const {},
  });

  /// Stable across rebuilds: `kind/2026-10-09/asr`.
  final String id;
  final DateTime at;
  final AlertKind kind;

  /// The mark key, `2026-10-09/asr`, when the event is about one prayer.
  final String? key;
  final String title;
  final String text;
  final List<AlertAction> actions;

  /// Kind-specific fields (sound, stream, silent mode, bar layout…).
  final Map<String, Object?> data;

  Map<String, Object?> toJson() => {
        'id': id,
        'at': at.millisecondsSinceEpoch,
        'kind': kind.name,
        'key': key,
        'title': title,
        'text': text,
        'actions': [for (final a in actions) a.toJson()],
        'data': data,
      };
}

/// The words in alerts, in the interface language. Built from the app's
/// localisations (alert_texts.dart), so this file stays pure Dart.
abstract class AlertTexts {
  String name(Prayer p, {required bool friday});
  String nameUr(Prayer p, {required bool friday});
  String time(DateTime t);
  String timeShort(DateTime t);
  String duration(Duration d);

  String timeFor(String prayer);
  String startedAt(String prayer, String time);
  String jamaatAt(String time);
  String jamaatAtIn(String time, String duration);
  String headsUpTitle(String prayer, String duration);
  String headsUpText(String jamaat, String from, String to);
  String headsUpTextNoSilent(String jamaat);
  String khutbahTitle(String duration);
  String khutbahText(String khutbah, String jamaat);
  String silentFor(String prayer, String from, String to);

  /// When auto-silent can't silence the phone (no Do Not Disturb access): title and text.
  String silentNoAccess(String prayer);
  String silentNoAccessText();
  String didYouPrayTitle(String prayer);
  String didYouPrayText(String prayer, String? preferred, String end);
  String endingSoonTitle(String prayer);
  String endingSoonText(String lateAt);
  String barJamaatTitle(String prayer, String time);
  String barJamaatText(String jamaat, String? from, String? to);
  String barNowTitle(String prayer);
  String barNowText(String? preferred, String end);
  String barDislikedTitle(String prayer);
  String barNotMarkedEnds(String prayer, String end);
  String barNextTitle(String prayer, String time);
  String barMarkedText(String prayer, String status, String? nextJamaat);
  String statusLabel(String status);
  String chipToJamaat();
  String chipEnds(String prayer);
  String chipTo(String prayer);
  String adhanPlaying();
  String flipHint();
  String actionSnooze();
  String actionSkipSilence();
  String actionWithJamaat();
  String actionOnTime();
  String actionNotYet();
  String actionPrayed();
  String actionPrayedLate();
  String actionStop();
  String actionAlreadyPrayed();
  String actionQibla();
  String actionOpenToday();
  String actionMadeUp();
  String liveStartsAt(String prayer, String time);
  String livePreferredUntil(String prayer, String time);
  String liveEnded(String prayer);
  String liveEndedText();
  String liveNextTitle(String prayer, String time);
}

/// Everything the planner needs; plain values so it can be unit-tested.
class PlanInput {
  const PlanInput({
    required this.days,
    required this.jamaat,
    required this.alerts,
    required this.silent,
    required this.adhanOn,
    required this.autoSilentOn,
    required this.marks,
    required this.now,
    required this.texts,
    this.jumuah,
  });

  /// Consecutive days from yesterday on (yesterday's Isha runs past midnight).
  final List<DayTimes> days;
  final JamaatResolver jamaat;
  final JumuahRule? jumuah;
  final AlertSettings alerts;
  final SilentSettings silent;
  final bool adhanOn;
  final bool autoSilentOn;

  /// Marks by key (`2026-10-09/asr` → `jamaat`).
  final Map<String, String> marks;
  final DateTime now;
  final AlertTexts texts;
}

/// Minutes before jamaat when the notification becomes a Live Update.
const liveBeforeJamaat = Duration(minutes: 15);

/// Builds the alert plan: every event after [PlanInput.now], in time order.
List<AlertEvent> buildAlertPlan(PlanInput p) {
  final out = <AlertEvent>[];
  final t = p.texts;
  final now = p.now;

  final bar = <AlertEvent>[];
  void add(AlertEvent e) {
    if (e.kind == AlertKind.bar) {
      bar.add(e);
    } else if (e.at.isAfter(now)) {
      out.add(e);
    }
  }

  // Every prayer window across the days, in order, for the bar's "next".
  final windows = <({DayTimes day, PrayerWindow w})>[
    for (final d in p.days)
      for (final pr in Prayer.values) (day: d, w: d.window(pr)),
  ];

  for (var i = 0; i < windows.length; i++) {
    final (:day, :w) = windows[i];
    final friday = day.date.isFriday;
    final prayer = w.prayer;
    final key = '${day.date.iso}/${prayer.name}';
    final slot = friday && prayer == Prayer.dhuhr ? AlertSlot.jumuah : AlertSlot.values.byName(prayer.name);
    final pref = p.alerts.slot(slot);
    final name = t.name(prayer, friday: friday);
    final jamaat = p.jamaat.jamaat(day, prayer);
    final marked = p.marks[key];
    final id = key;

    // Sounds: a beep when the prayer starts, the azan (or takbeer) the prayer's heads-up minutes before
    // jamaat, a beep the "before preferred ends" minutes before the preferred time ends and another the
    // "before the time ends" minutes before the end. Each has its own vibration (AlertReceiver, AdhanService).
    if (p.adhanOn && pref.type != AlertType.silent) {
      final stream = p.alerts.streamFor(slot);
      final lw = p.alerts.live;
      final isJumuah = friday && prayer == Prayer.dhuhr && p.jumuah != null;
      // Before jamaat (before the khutbah on Jumu'ah); with no jamaat time, at the start when asked to.
      DateTime? azanAt;
      if (jamaat != null) {
        final target = isJumuah ? _local(w, day, p.jumuah!.khutbah) : jamaat;
        azanAt = target.subtract(Duration(minutes: pref.headsUp));
        if (azanAt.isBefore(w.start)) azanAt = w.start;
      } else if (p.alerts.azanWithoutJamaat) {
        azanAt = w.start;
      }
      final beepType = pref.type == AlertType.vibrate ? AlertType.vibrate : AlertType.beep;

      void sound(String moment, DateTime at, AlertType type, String title, String text) {
        final azan = type == AlertType.adhan;
        add(AlertEvent(
          id: '${moment == 'start' ? 'adhan' : moment}/$id',
          at: at,
          kind: AlertKind.adhan,
          key: key,
          title: title,
          text: text,
          actions: azan
              ? [
                  AlertAction('stop', t.actionStop()),
                  AlertAction('snooze', t.actionSnooze()),
                  AlertAction('mark:ontime', t.actionAlreadyPrayed()),
                ]
              : const [],
          data: {
            'moment': moment,
            'prayer': prayer.name,
            'type': type.name,
            'style': pref.style.name,
            'stream': stream.name,
            'sound': pref.sound,
            'soundName': pref.soundName,
            'fullScreen': p.alerts.fullScreen && azan,
            'flipToStop': p.alerts.flipToStop,
            'nameUr': t.nameUr(prayer, friday: friday),
            'subtitle': t.startedAt(name, t.time(w.start)),
            'jamaatLine': jamaat == null ? null : t.jamaatAtIn(t.time(jamaat), t.duration(jamaat.difference(w.start))),
            'jamaatAt': jamaat?.millisecondsSinceEpoch,
            'playing': t.adhanPlaying(),
            'flipHint': p.alerts.flipToStop ? t.flipHint() : null,
          },
        ));
      }

      final jamaatText = jamaat == null ? t.startedAt(name, t.time(w.start)) : t.jamaatAt(t.time(jamaat));
      // The start: a beep, or the azan itself when it is due at once.
      sound('start', w.start, azanAt == w.start ? pref.type : beepType, t.timeFor(name), jamaatText);
      if (azanAt != null && azanAt.isAfter(w.start) && marked == null) {
        sound('azan', azanAt, pref.type, t.timeFor(name), jamaatText);
      }
      final prefEnd = w.preferredUntil;
      if (prefEnd != null && marked == null) {
        final at = prefEnd.subtract(Duration(minutes: lw.preferredBefore));
        if (at.isAfter(w.start) && at.isBefore(prefEnd)) {
          sound('prefBeep', at, beepType, t.barDislikedTitle(name), t.barNowText(t.time(prefEnd), t.time(w.end)));
        }
      }
      if (marked == null) {
        final at = w.end.subtract(Duration(minutes: lw.endBefore));
        if (at.isAfter(w.start) && at.isBefore(w.end)) {
          sound('endBeep', at, beepType, t.endingSoonTitle(name), t.endingSoonText(t.time(w.lateAt)));
        }
      }
    }

    // Silent window and the heads-up that announces it.
    final silent = p.autoSilentOn ? prayerSilentWindow(day, w, jamaat, p.silent, p.jumuah) : null;

    // With the live notification on, its phases stand in for the heads-up, "Did you pray?" and "Ending soon".
    final perPrayer = p.alerts.live.on;

    if (!perPrayer && jamaat != null && pref.headsUp > 0 && marked == null) {
      final isJumuah = friday && prayer == Prayer.dhuhr && p.jumuah != null;
      DateTime target = jamaat;
      if (isJumuah) {
        target = _local(w, day, p.jumuah!.khutbah);
      }
      final at = target.subtract(Duration(minutes: pref.headsUp));
      add(AlertEvent(
        id: 'headsUp/$id',
        at: at,
        kind: AlertKind.headsUp,
        key: key,
        title: isJumuah ? t.khutbahTitle(t.duration(Duration(minutes: pref.headsUp))) : t.headsUpTitle(name, t.duration(Duration(minutes: pref.headsUp))),
        text: isJumuah
            ? t.khutbahText(t.time(target), t.time(jamaat))
            : silent == null
                ? t.headsUpTextNoSilent(t.time(jamaat))
                : t.headsUpText(t.time(jamaat), t.timeShort(silent.from), t.timeShort(silent.to)),
        actions: [
          AlertAction('snooze', t.actionSnooze()),
          if (silent != null) AlertAction('skipSilence', t.actionSkipSilence()),
        ],
        data: {'nameUr': t.nameUr(prayer, friday: friday), 'silentId': silent == null ? null : 'silent/$id'},
      ));
    }

    if (silent != null) {
      add(AlertEvent(
        id: 'silentStart/$id',
        at: silent.from,
        kind: AlertKind.silentStart,
        key: key,
        title: t.silentFor(name, t.timeShort(silent.from), t.timeShort(silent.to)),
        data: {
          'mode': p.silent.mode.name,
          'silentId': 'silent/$id',
          'until': silent.to.millisecondsSinceEpoch,
          'noAccessTitle': t.silentNoAccess(name),
          'noAccessText': t.silentNoAccessText(),
        },
      ));
      add(AlertEvent(
        id: 'silentEnd/$id',
        at: silent.to,
        kind: AlertKind.silentEnd,
        key: key,
        data: {'silentId': 'silent/$id'},
      ));
    }

    // "Did you pray?" when sound comes back (or 15 min after jamaat).
    if (!perPrayer && jamaat != null && p.alerts.didYouPray && marked == null) {
      final at = silent?.to ?? jamaat.add(const Duration(minutes: 15));
      if (at.isBefore(w.end)) {
        add(AlertEvent(
          id: 'didYouPray/$id',
          at: at,
          kind: AlertKind.didYouPray,
          key: key,
          title: t.didYouPrayTitle(name),
          text: t.didYouPrayText(name, w.preferredUntil == null ? null : t.time(w.preferredUntil!), t.time(w.end)),
          actions: [
            AlertAction('mark:jamaat', t.actionWithJamaat()),
            AlertAction('mark:ontime', t.actionOnTime()),
            AlertAction('dismiss', t.actionNotYet()),
          ],
          data: {'nameUr': t.nameUr(prayer, friday: friday)},
        ));
      }
    }

    if (!perPrayer && p.alerts.endingSoon && marked == null && w.endingSoonFrom.isBefore(w.lateAt)) {
      add(AlertEvent(
        id: 'endingSoon/$id',
        at: w.endingSoonFrom,
        kind: AlertKind.endingSoon,
        key: key,
        title: t.endingSoonTitle(name),
        text: t.endingSoonText(t.time(w.lateAt)),
        actions: [AlertAction('mark:clock', t.actionPrayed()), AlertAction('mark:late', t.actionPrayedLate())],
        data: {'nameUr': t.nameUr(prayer, friday: friday)},
      ));
    }

    // The ongoing notification's states for this prayer.
    final next = i + 1 < windows.length ? windows[i + 1] : null;
    if (perPrayer) {
      // Always one notification: a prayer's flow begins when the one before it ends, or as soon as that
      // one is marked, with a quiet "next" state until its own windows start.
      final prev = i > 0 ? windows[i - 1] : null;
      final prevMarked = prev != null && p.marks['${prev.day.date.iso}/${prev.w.prayer.name}'] != null;
      final upcomingFrom = prev == null ? null : (prevMarked ? prev.w.start : prev.w.end);
      if (marked == null) _liveStates(p, add, w, jamaat, silent, key, name, friday, upcomingFrom: upcomingFrom);
    } else {
      _barStates(p, add, day, w, jamaat, silent, marked, next, key, name, friday);
    }
  }

  // Refresh once a day after midnight, from today on.
  for (final d in p.days.skip(1)) {
    add(AlertEvent(
      id: 'refresh/${d.date.iso}',
      at: _local(d.window(Prayer.fajr), d, const ClockTime(0, 5)),
      kind: AlertKind.refresh,
    ));
  }

  // The bar keeps the latest state that has already begun, so a plan built
  // mid-prayer shows the right notification at once.
  final pastBar = bar.where((e) => !e.at.isAfter(now)).toList()..sort((a, b) => a.at.compareTo(b.at));
  out.addAll(bar.where((e) => e.at.isAfter(now)));
  if (p.alerts.live.on) {
    // One notification per prayer: each prayer's latest phase that has begun.
    final latest = <String, AlertEvent>{};
    for (final e in pastBar) {
      latest[e.key ?? e.id] = e;
    }
    out.addAll(latest.values);
  } else if (pastBar.isNotEmpty) {
    out.add(pastBar.last);
  }

  out.sort((a, b) {
    final c = a.at.compareTo(b.at);
    return c != 0 ? c : a.kind.index.compareTo(b.kind.index);
  });
  return out;
}

void _barStates(
  PlanInput p,
  void Function(AlertEvent) add,
  DayTimes day,
  PrayerWindow w,
  DateTime? jamaat,
  ({DateTime from, DateTime to})? silent,
  String? marked,
  ({DayTimes day, PrayerWindow w})? next,
  String key,
  String name,
  bool friday,
) {
  final t = p.texts;
  final keep = p.alerts.keepNotification;
  final nameUr = t.nameUr(w.prayer, friday: friday);
  final nextName = next == null ? null : t.name(next.w.prayer, friday: next.day.date.isFriday);
  final nextJamaat = next == null ? null : p.jamaat.jamaat(next.day, next.w.prayer);

  Map<String, Object?> strip() => stripData(p.days, w, jamaat, w.start, p.alerts.live);

  // With the notification kept, every phase is a live update (Android 16's status-bar chip counting down),
  // as the Raycast menu bar always counts to the next moment; without it only the live moments show.
  void state(String phase, DateTime at, String title, String text, String chip, DateTime countTo,
      {bool live = false, String tone = 'plain', List<AlertAction> actions = const []}) {
    if (!keep && !live) {
      // Without "Keep prayer notification" only the live moments show, and
      // the first moment after one clears it.
      add(AlertEvent(id: 'bar/$key/$phase', at: at, kind: AlertKind.bar, key: key, data: {'clear': true}));
      return;
    }
    add(AlertEvent(
      id: 'bar/$key/$phase',
      at: at,
      kind: AlertKind.bar,
      key: key,
      title: title,
      text: text,
      actions: actions,
      data: {
        'phase': phase,
        'nameUr': nameUr,
        'chip': chip,
        'countTo': countTo.millisecondsSinceEpoch,
        'live': live || keep,
        // The chip's colour, as the menu bar icon's: green around jamaat, blue while it runs, orange in the
        // disliked time, red before it turns late.
        'tone': tone,
        'strip': strip(),
      },
    ));
  }

  /// The next moment after [from] the countdown aims at: the preferred end, the late time or the end.
  DateTime nextMoment(DateTime from) {
    final moments = [
      if (w.preferredUntil != null && w.preferredUntil!.isAfter(from)) w.preferredUntil!,
      if (w.lateAt.isAfter(from) && w.lateAt.isBefore(w.end)) w.lateAt,
      w.end,
    ]..sort();
    return moments.first;
  }

  final prayedActions = [
    AlertAction('mark:clock', t.actionPrayed()),
    AlertAction('qibla', t.actionQibla()),
  ];

  if (marked != null) {
    if (next != null) {
      state('marked', w.start, t.barNextTitle(nextName!, t.time(next.w.start)),
          t.barMarkedText(name, t.statusLabel(marked), nextJamaat == null ? null : t.time(nextJamaat)),
          t.chipTo(nextName), next.w.start,
          actions: [AlertAction('open', t.actionOpenToday()), AlertAction('qibla', t.actionQibla())]);
    }
    return;
  }

  if (jamaat != null && jamaat.isAfter(w.start)) {
    final liveFrom = jamaat.subtract(liveBeforeJamaat);
    final title = t.barJamaatTitle(name, t.time(jamaat));
    final text = t.barJamaatText(t.time(jamaat), silent == null ? null : t.timeShort(silent.from),
        silent == null ? null : t.timeShort(silent.to));
    final acts = [if (silent != null) AlertAction('skipSilence', t.actionSkipSilence()), AlertAction('qibla', t.actionQibla())];
    if (liveFrom.isAfter(w.start)) state('start', w.start, title, text, t.chipToJamaat(), jamaat, tone: 'green', actions: acts);
    state('beforeJamaat', liveFrom.isAfter(w.start) ? liveFrom : w.start, title, text, t.chipToJamaat(), jamaat,
        live: true, tone: 'green', actions: acts);
  }
  final afterJamaat = jamaat != null && jamaat.isAfter(w.start) ? jamaat : w.start;
  state('now', afterJamaat, t.barNowTitle(name),
      t.barNowText(w.preferredUntil == null ? null : t.time(w.preferredUntil!), t.time(w.end)), t.chipEnds(name),
      nextMoment(afterJamaat),
      tone: 'blue', actions: prayedActions);
  final pref = w.preferredUntil;
  if (pref != null && pref.isAfter(afterJamaat) && pref.isBefore(w.endingSoonFrom)) {
    state('disliked', pref, t.barDislikedTitle(name), t.barNotMarkedEnds(name, t.time(w.end)), t.chipEnds(name),
        nextMoment(pref),
        tone: 'orange', actions: prayedActions);
  }
  if (w.endingSoonFrom.isBefore(w.lateAt)) {
    state('ending', w.endingSoonFrom, t.endingSoonTitle(name), t.endingSoonText(t.time(w.lateAt)), t.chipEnds(name),
        w.lateAt,
        live: true,
        tone: 'red',
        actions: [
          AlertAction('mark:clock', t.actionPrayed()),
          AlertAction('mark:late', t.actionPrayedLate()),
          AlertAction('qibla', t.actionQibla()),
        ]);
  }
  if (next != null && next.w.start.isAfter(w.end)) {
    // A gap (after sunrise, after Isha ends): show the next prayer.
    state('gap', w.end, t.barNextTitle(nextName!, t.time(next.w.start)),
        nextJamaat == null ? '' : t.jamaatAt(t.time(nextJamaat)),
        t.chipTo(nextName), next.w.start,
        actions: [AlertAction('open', t.actionOpenToday()), AlertAction('qibla', t.actionQibla())]);
  }
}

/// A clock time on [day] in the place's zone.
/// The auto-silent window for one prayer: from the user's minutes before
/// jamaat to minutes after, never before the adhan. Friday's Dhuhr runs from
/// before the khutbah until after the last Jumu'ah jamaat.
({DateTime from, DateTime to})? prayerSilentWindow(
  DayTimes day,
  PrayerWindow w,
  DateTime? jamaat,
  SilentSettings silent,
  JumuahRule? jumuah,
) {
  if (jamaat == null) return null;
  final jumuahDay = day.date.isFriday && w.prayer == Prayer.dhuhr && jumuah != null;
  final rule = silent.ruleFor(jumuahDay ? 'jumuah' : w.prayer.name);
  if (!rule.on) return null;
  if (jumuahDay) {
    DateTime at(ClockTime c) => _local(w, day, c);
    var from = at(jumuah.khutbah).subtract(Duration(minutes: silent.jumuahBeforeKhutbah));
    if (from.isBefore(w.start)) from = w.start;
    return (from: from, to: at(jumuah.jamaats.last).add(Duration(minutes: silent.jumuahAfterLast)));
  }
  final s = silentWindow(w.start, tz.TZDateTime.from(jamaat, w.start.location), before: rule.before, after: rule.after);
  return (from: s.from, to: s.to);
}

tz.TZDateTime _local(PrayerWindow w, DayTimes day, ClockTime c) =>
    tz.TZDateTime(w.start.location, day.date.year, day.date.month, day.date.day, c.hour, c.minute);

/// One notification per prayer that changes as the prayer goes on (live = the Android 16 status-bar chip):
///
/// - x1 before the start until y1 after it: live, very light green
/// - x2 before jamaat until y1 after it: live, the app's own colour
/// - x3 before the preferred time ends: live, yellow
/// - x4 before the time ends: live, red
/// - between those: the same notification, not live
/// - after the time ends: a normal notification, never live
///
/// Marking the prayer anywhere ends its flow (the notification goes; nothing more is planned for it).
void _liveStates(
  PlanInput p,
  void Function(AlertEvent) add,
  PrayerWindow w,
  DateTime? jamaat,
  ({DateTime from, DateTime to})? silent,
  String key,
  String name,
  bool friday, {
  DateTime? upcomingFrom,
}) {
  final t = p.texts;
  final lw = p.alerts.live;
  Duration mins(int m) => Duration(minutes: m);
  final nameUr = t.nameUr(w.prayer, friday: friday);
  final jam = jamaat != null && jamaat.isAfter(w.start) && jamaat.isBefore(w.end) ? jamaat : null;
  final pref = w.preferredUntil;

  final periods = PrayerPeriods(w, jamaat: jam, warnMinutes: lw.preferredBefore, soonMinutes: lw.endBefore);

  /// The next moment after [from] the countdown aims at: jamaat, the preferred end, Ending soon, the end.
  DateTime nextMoment(DateTime from) => (periods.next(from) ?? (target: Target.end, at: w.end)).at;

  final strip = stripData(p.days, w, jam, upcomingFrom ?? w.start, lw);
  // Prayed (by the clock), with jamaat (also before jamaat), Qibla: three buttons at most. In the last minutes
  // "late" takes the place of jamaat. Before the start there is only Qibla.
  final prayedActions = [
    AlertAction('mark:clock', t.actionPrayed()),
    AlertAction('mark:jamaat', t.actionWithJamaat()),
    AlertAction('qibla', t.actionQibla()),
  ];
  final lateActions = [
    AlertAction('mark:clock', t.actionPrayed()),
    AlertAction('mark:late', t.actionPrayedLate()),
    AlertAction('qibla', t.actionQibla()),
  ];
  final nowTitle = t.barNowTitle(name);
  final nowText = t.barNowText(pref == null ? null : t.time(pref), t.time(w.end));

  AlertEvent phase(String id, DateTime at, String tone, String title, String text, DateTime countTo,
          List<AlertAction> actions, {bool live = false, bool ongoing = true, String chip = ''}) =>
      AlertEvent(
        id: 'bar/$key/$id',
        at: at,
        kind: AlertKind.bar,
        key: key,
        title: title,
        text: text,
        actions: actions,
        data: {
          'phase': id,
          'perPrayer': true,
          'nameUr': nameUr,
          'chip': chip,
          'countTo': countTo.millisecondsSinceEpoch,
          'live': live,
          'ongoing': ongoing,
          'tone': tone,
          'strip': strip,
        },
      );

  // Live from the user's minutes before its start until its time ends, in the period's colour (dark green,
  // light green from "before the preferred end", yellow from the preferred end, red from Ending soon),
  // counting down to each moment in turn: the start, jamaat, the preferred end, Ending soon, the end.
  // Nothing before that: the always-on notification shows what's next. Marking it anywhere ends it.
  final out = <AlertEvent>[
    if (lw.startBefore > 0)
      phase('approach', w.start.subtract(mins(lw.startBefore)), 'dark', t.liveStartsAt(name, t.time(w.start)),
          jam == null ? '' : t.jamaatAt(t.time(jam)), w.start, [AlertAction('qibla', t.actionQibla())],
          live: true, chip: t.chipTo(name)),
    phase('started', w.start, 'dark', nowTitle, nowText, nextMoment(w.start), prayedActions, live: true, chip: t.chipEnds(name)),
    if (jam != null)
      phase('afterJamaat', jam, 'dark', nowTitle, nowText, nextMoment(jam), prayedActions, live: true, chip: t.chipEnds(name)),
    if (periods.warn.isAfter(w.start) && periods.warn.isBefore(periods.prefEnd))
      phase('warn', periods.warn, 'light', nowTitle, nowText, nextMoment(periods.warn), prayedActions, live: true, chip: t.chipEnds(name)),
    if (periods.hasPref && periods.prefEnd.isAfter(w.start) && periods.prefEnd.isBefore(w.end))
      phase('disliked', periods.prefEnd, 'yellow', nowTitle, t.barNotMarkedEnds(name, t.time(w.end)), nextMoment(periods.prefEnd),
          prayedActions, live: true, chip: t.chipEnds(name)),
    if (periods.soon.isAfter(w.start) && periods.soon.isBefore(w.end))
      phase('ending', periods.soon, 'red', nowTitle, t.barNotMarkedEnds(name, t.time(w.end)), w.end, lateActions,
          live: true, chip: t.chipEnds(name)),
    // After the time ends: a normal notification, never live.
    phase('ended', w.end, 'plain', t.liveEnded(name), t.liveEndedText(), w.end,
        [AlertAction('mark:madeup', t.actionMadeUp()), AlertAction('mark:missed', t.statusLabel('missed'))],
        ongoing: false),
  ];

  // In time order; where two states begin together the later one in the list wins.
  final byTime = <int, AlertEvent>{};
  for (final e in out) {
    byTime[e.at.millisecondsSinceEpoch] = e;
  }
  final ordered = byTime.values.toList()..sort((a, b) => a.at.compareTo(b.at));
  ordered.forEach(add);
}

/// The smallest of a full day (sunrise to sunset), a full night (sunset to sunrise) or half and half
/// (noon to midnight, midnight to noon) that holds the whole prayer and now. Fajr before dawn: the night;
/// Asr: the day; Maghrib seen from the afternoon: noon to midnight.
({DateTime from, DateTime to}) skySpan(List<DayTimes> days, PrayerWindow w, DateTime now) {
  // A full day or night first; half and half only when neither holds both.
  final whole = <({DateTime from, DateTime to})>[];
  final halves = <({DateTime from, DateTime to})>[];
  final fullDays = <({DateTime from, DateTime to})>[];
  for (var i = 0; i < days.length; i++) {
    final d = days[i];
    whole.add((from: d[TimeKey.sunrise], to: d.sunset));
    if (i + 1 < days.length) whole.add((from: d.sunset, to: days[i + 1][TimeKey.sunrise]));
    halves.add((from: d[TimeKey.dhuhr], to: d[TimeKey.midnight]));
    if (i > 0) halves.add((from: days[i - 1][TimeKey.midnight], to: d[TimeKey.dhuhr]));
    // Last resort: midnight to midnight (night, day, night), e.g. Dhuhr seen before sunrise.
    if (i > 0) fullDays.add((from: days[i - 1][TimeKey.midnight], to: d[TimeKey.midnight]));
  }
  final from = now.isBefore(w.start) ? now : w.start;
  final to = now.isAfter(w.end) ? now : w.end;
  bool holds(({DateTime from, DateTime to}) s) => !s.from.isAfter(from) && !s.to.isBefore(to);
  return whole.where(holds).firstOrNull ??
      halves.where(holds).firstOrNull ??
      fullDays.where(holds).firstOrNull ??
      (from: from, to: to);
}

/// The phase strip for a notification, drawn natively as Today draws it: the span it covers ([skySpan],
/// as seen at [seenFrom]), the prayer's own segments with their kinds, and the jamaat.
Map<String, Object?> stripData(List<DayTimes> days, PrayerWindow w, DateTime? jamaat, DateTime seenFrom, LiveWindows live) {
  final span = skySpan(days, w, seenFrom);
  final periods = PrayerPeriods(w, jamaat: jamaat, warnMinutes: live.preferredBefore, soonMinutes: live.endBefore);
  return {
    'start': w.start.millisecondsSinceEpoch,
    'end': w.end.millisecondsSinceEpoch,
    'preferred': w.preferredUntil?.millisecondsSinceEpoch,
    'endingSoon': w.endingSoonFrom.millisecondsSinceEpoch,
    'jamaat': jamaat?.millisecondsSinceEpoch,
    'spanFrom': span.from.millisecondsSinceEpoch,
    'spanTo': span.to.millisecondsSinceEpoch,
    'late': w.lateAt.isBefore(w.end),
    // The four stretches (dark, light, yellow, red) as the strips draw them, and the jamaat marker.
    'warn': periods.warn.millisecondsSinceEpoch,
    'prefEnd': periods.prefEnd.millisecondsSinceEpoch,
    'soon': periods.soon.millisecondsSinceEpoch,
    'periods': [
      for (final s in periods.segments) [s.from.millisecondsSinceEpoch, s.to.millisecondsSinceEpoch, s.period.name],
    ],
  };
}
