import 'dart:convert';
import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'package:timezone/timezone.dart' as tz;

import '../../core/alerts/alert_plan.dart';
import '../../core/alerts/location_checks.dart';
import '../../core/engine/day_times.dart';
import '../../core/engine/jamaat.dart';
import '../../core/engine/prayer.dart';
import '../../core/engine/rules.dart';
import '../../core/sync/mark_event.dart';
import '../../core/tracker/mark_rules.dart';
import '../../core/tracker/status_list.dart';
import '../../data/db/app_db.dart';
import '../../data/marks_repository.dart';
import '../../data/settings_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../platform/native_api.dart';
import '../../ui/format.dart';
import '../../platform/background.dart' show backgroundMain;
import '../calendar_events/calendar_plan.dart';
import '../reminders/reminder_text.dart';
import '../widgets/widget_feed.dart';
import 'alert_texts.dart';

/// Days of alerts handed to Android at a time. The plan is rebuilt every
/// night, on every change, and whenever the app opens.
const planDays = 14;

/// Where the times are computed for, and the masjid's rules. Both become
/// settings in milestone 5; until then they come from here.
Place placeFor(AppSettings s) => s.place;
JamaatSchedule scheduleFor(AppSettings s) => s.jamaat;
PrayerRules rulesFor(AppSettings s) => s.rules;

/// Keeps the native alert plan in step with settings and marks.
class AlertSync {
  AlertSync(this.db, this.native, {this.clock, MarksRepository? marks}) : marks = marks ?? announcing(db, native);

  /// A repository that announces local marks as `MARKED` (when automation is on).
  static MarksRepository announcing(AppDatabase db, NativeApi native) =>
      MarksRepository(db, onLocal: (e) => native.broadcastMarked(e.toExtras()));

  final AppDatabase db;
  final NativeApi native;
  final DateTime Function()? clock;

  late final settings = SettingsRepository(db);
  final MarksRepository marks;

  /// Applies marks queued by notifications and automation.
  Future<int> processQueue() async {
    final queue = await native.takeQueue();
    if (queue.isEmpty) return 0;
    final s = await settings.read();
    var applied = 0;
    // Answered after everything else in this run, so the marks an automation
    // sent just before are applied first.
    final requests = <Map<String, Object?>>[];
    for (final item in queue) {
      if (item['type'] == 'marks_request') {
        requests.add(item);
        continue;
      }
      if (item['type'] == 'remote') {
        if (await applyAutomation(s, (item['extras'] as Map?)?.cast<String, Object?>() ?? const {})) applied++;
        continue;
      }
      if (item['type'] != 'mark') continue;
      final key = item['key'] as String?;
      // "Prayed" on a notification: the clock decides (on time, late, made up), as in Raycast.
      final status = item['status'] == 'clock' && key != null && MarkEvent.isValidKey(key)
          ? clockStatusFor(s, key)
          : MarkStatus.tryParse(item['status'] as String?);
      if (key == null || status == null || !MarkEvent.isValidKey(key)) continue;
      await marks.markHere(key, status, prayedAt: prayedAtFor(s, key, status));
      applied++;
    }
    for (final r in requests) {
      await answerMarks(r['from'] as String?, r['to'] as String?);
    }
    return applied;
  }

  /// The most days a catch-up carries: 5 marks a day, and the hub takes at
  /// most 50 marks per request.
  static const catchupDays = 10;

  /// [from]..[to] as asked, cut to the last [catchupDays] days; null when
  /// either is not a real YYYY-MM-DD date or they are the wrong way round.
  static (String, String)? catchupRange(String? from, String? to) {
    DateTime? day(String? v) {
      if (v == null || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(v)) return null;
      final d = DateTime.tryParse('${v}T00:00:00Z');
      return d != null && d.toIso8601String().startsWith(v) ? d : null;
    }

    final f = day(from), t = day(to);
    if (f == null || t == null || f.isAfter(t)) return null;
    final earliest = t.subtract(const Duration(days: catchupDays - 1));
    final start = f.isBefore(earliest) ? earliest : f;
    return (start.toIso8601String().substring(0, 10), to!);
  }

  /// Answers a `MARKS` request with the hub's catch-up body: this phone's
  /// own changes in the hub's window (the hub's days, not the phone's, which
  /// can differ while travelling).
  Future<void> answerMarks(String? from, String? to) async {
    final range = catchupRange(from, to);
    if (range == null) {
      await native.broadcastMarks(error: 'from and to must be YYYY-MM-DD dates, from not after to');
      return;
    }
    final own = await marks.ownChanges(range.$1, range.$2);
    await native.broadcastMarks(json: jsonEncode({'catchup': true, 'marks': own}));
  }

  /// A `MARK` broadcast. The full form (id, at, device) merges by clock like
  /// another device; the short form (key and status, for a quick Tasker
  /// task) is a mark made here and is announced back as `MARKED`.
  Future<bool> applyAutomation(AppSettings s, Map<String, Object?> extras) async {
    final full = extras['at'] != null && extras['device'] != null;
    if (full) {
      final (event, error) = MarkEvent.fromExtras(extras);
      if (event == null) {
        debugPrint('MARK ignored: $error');
        return false;
      }
      return await marks.applyRemote(event) == ApplyResult.applied;
    }
    final key = extras['key'] as String?;
    final status = MarkStatus.tryParse(extras['status'] as String?);
    if (key == null || status == null || !MarkEvent.isValidKey(key)) {
      debugPrint('MARK ignored: bad key or status');
      return false;
    }
    final given = DateTime.tryParse(extras['prayed_at'] as String? ?? '');
    await marks.markHere(key, status, prayedAt: given ?? prayedAtFor(s, key, status));
    return true;
  }

  /// The status the clock gives [key] now: on time before the late boundary, late until the end,
  /// made up after it.
  MarkStatus? clockStatusFor(AppSettings s, String key) {
    final parts = key.split('/');
    final d = parts[0].split('-').map(int.parse).toList();
    final day = const PrayerEngine().compute(placeFor(s), CivilDate(d[0], d[1], d[2]), rulesFor(s));
    return clockStatus(day.window(Prayer.values.byName(parts[1])), clock?.call() ?? DateTime.now());
  }

  /// When a prayer marked without a time counts as prayed (data-and-backup.md).
  DateTime? prayedAtFor(AppSettings s, String key, MarkStatus status) {
    final parts = key.split('/');
    final d = parts[0].split('-').map(int.parse).toList();
    final date = CivilDate(d[0], d[1], d[2]);
    final prayer = Prayer.values.byName(parts[1]);
    const engine = PrayerEngine();
    DayTimes times(CivilDate x) => engine.compute(placeFor(s), x, rulesFor(s));
    final day = times(date);
    final w = day.window(prayer);
    final jamaat = JamaatResolver(scheduleFor(s), times).jamaat(day, prayer);
    return defaultPrayedAt(
      status,
      start: w.start,
      end: w.end,
      jamaat: jamaat,
      lateAt: w.lateAt,
      at: clock?.call() ?? DateTime.now(),
    );
  }

  /// Prayers to make up in the Missed badge's range, as mark keys, oldest first (see [owedKeysFor]).
  @visibleForTesting
  Future<List<String>> owedFor(AppSettings s, CivilDate today, DateTime now, DayTimes Function(CivilDate) times) async {
    final first = await marks.firstDate();
    if (first == null) return const [];
    final since = CivilDate.parse(first);
    return owedKeysFor(
      s.missedBadge,
      hijri: s.hijri,
      marks: await marks.between(first, today.iso),
      today: today,
      since: since,
      over: prayerOver(today: today, now: now, times: times),
    );
  }

  /// Rebuilds the plan and hands it to Android.
  Future<List<AlertEvent>> push() async {
    final s = await settings.read();
    final now = clock?.call() ?? DateTime.now();
    final place = placeFor(s);
    final zone = place.location;
    final today = CivilDate.of(tz.TZDateTime.from(now, zone));
    const engine = PrayerEngine();
    final rules = rulesFor(s);
    DayTimes times(CivilDate d) => engine.compute(place, d, rules);
    final days = [for (var i = -1; i < planDays; i++) times(today.addDays(i))];
    final schedule = scheduleFor(s);
    final marked = await marks.between(today.addDays(-1).iso, today.addDays(planDays).iso);
    final l = lookupL(Locale(s.urduInterface ? 'ur' : 'en'));
    // Times in notifications follow the app's clock setting, as on Today.
    final texts = LocalizedAlertTexts(
      l,
      urduNames: s.urduInterface || s.names == PrayerNameScript.arabic,
      format: TimeFormat(h24: s.clock24, urduDigits: s.urduDigits),
    );
    final plan = buildAlertPlan(PlanInput(
      days: days,
      jamaat: JamaatResolver(schedule, times),
      jumuah: schedule.jumuah,
      alerts: s.alerts,
      silent: s.silent,
      adhanOn: s.adhanOn,
      autoSilentOn: s.autoSilentOn,
      marks: marked,
      now: now,
      texts: texts,
    ));
    // The user's own reminders over the same days.
    final jr = JamaatResolver(schedule, times);
    for (final r in s.reminders.where((r) => r.on)) {
      for (final d in days) {
        final at = r.at(d, jr);
        if (at == null || !at.isAfter(now)) continue;
        plan.add(AlertEvent(
          id: 'reminder/${r.id}/${d.date.iso}',
          at: at,
          kind: AlertKind.reminder,
          title: r.title,
          text: describeReminder(l, r, urduNames: s.urduInterface || s.names == PrayerNameScript.arabic),
          data: {'alarm': r.alarm, 'type': 'beep', 'stream': 'alarm', 'fullScreen': false},
        ));
      }
    }
    if (s.autoLocation) plan.addAll(locationChecks(days, jr, now));
    plan.sort((a, b) => a.at.compareTo(b.at));
    await native.setPlan({
      'builtAt': now.millisecondsSinceEpoch,
      'events': [for (final e in plan) e.toJson()],
      'marked': marked.keys.toList(),
      'channels': {
        'adhan': l.channelAdhan,
        'headsUp': l.channelHeadsUp,
        'prompts': l.channelPrompts,
        'bar': l.channelBar,
        'silent': l.channelSilent,
        'reminders': l.channelReminders,
      },
      'look': {'brand': s.theme.palette.brand.toARGB32()},
    });
    // Connect another app is always on.
    await native.setAutomation(true);
    // The no-screen engine (BackgroundRunner.kt) starts from this handle: a release build has no library to
    // look up by name, and using the function here keeps it in that build.
    final handle = PluginUtilities.getCallbackHandle(backgroundMain)?.toRawHandle();
    if (handle != null) await native.setBackgroundHandle(handle);
    // Add to calendar: 14 days from today, on this device only.
    if (s.calendarOn) {
      await native.syncCalendar({
        'calendar': s.calendarId,
        'busy': s.calendarBusy,
        'events': calendarEvents(days.skip(1).take(14).toList(), jr, s, l),
      });
    } else {
      await native.clearCalendar();
    }
    await native.setWidgetFeed(buildWidgetFeed(
      // From yesterday, so last night's Isha is there until Fajr.
      days: days.take(widgetDays + 1).toList(),
      jamaat: JamaatResolver(schedule, times),
      marks: marked,
      settings: s,
      l: l,
      hijri: s.hijri,
      now: now,
      // Android's own answer: the no-screen engine's platformBrightness is always light, which flipped the
      // watch's and the widgets' theme whenever a background run rebuilt the feed.
      brightness: switch (await native.systemIsDark()) {
        true => Brightness.dark,
        false => Brightness.light,
        null => PlatformDispatcher.instance.platformBrightness,
      },
      weekMarks: await marks.between(today.addDays(-7).iso, today.iso),
      // The same count as the Calendar badge and the status list (status_list.dart): marked missed, or ended unmarked.
      owed: await owedFor(s, today, now, times),
    ));
    return plan;
  }
}
