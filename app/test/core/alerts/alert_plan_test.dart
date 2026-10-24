import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/alerts/alert_plan.dart';
import 'package:prayertimes/core/alerts/alert_settings.dart';
import 'package:prayertimes/core/engine/day_times.dart';
import 'package:prayertimes/core/engine/jamaat.dart';
import 'package:prayertimes/core/engine/rules.dart';
import 'package:prayertimes/features/alerts/alert_texts.dart';
import 'package:prayertimes/l10n/app_localizations.dart';
import 'package:prayertimes/ui/format.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

void main() {
  tzdata.initializeTimeZones();
  const engine = PrayerEngine();
  final rules = PrayerRules.forSchool(School.shafii);
  DayTimes times(CivilDate d) => engine.compute(Place.karachi, d, rules);
  final texts = LocalizedAlertTexts(lookupL(const Locale('en')), urduNames: false);

  List<AlertEvent> plan({
    String now = '2026-10-09T15:48:00+05:00',
    AlertSettings alerts = const AlertSettings(),
    Map<String, String> marks = const {},
    bool autoSilent = true,
  }) {
    final start = const CivilDate(2026, 10, 8);
    return buildAlertPlan(PlanInput(
      days: [for (var i = 0; i < 4; i++) times(start.addDays(i))],
      jamaat: JamaatResolver(JamaatSchedule.demo, times),
      jumuah: JamaatSchedule.demo.jumuah,
      alerts: alerts,
      silent: const SilentSettings(),
      adhanOn: true,
      autoSilentOn: autoSilent,
      marks: marks,
      now: DateTime.parse(now),
      texts: texts,
    ));
  }

  String hm(DateTime t) => const TimeFormat().time(t.toUtc().add(const Duration(hours: 5)));
  AlertEvent byId(List<AlertEvent> p, String id) => p.firstWhere((e) => e.id == id);

  test('Asr at 3:48 PM: silent 3:53 to 4:10, then did you pray, then ending soon', () {
    final p = plan();
    expect(p.first.kind, AlertKind.bar, reason: 'the current bar state comes first');
    expect(p.first.id, 'bar/2026-10-09/asr/beforeJamaat');
    expect(p.first.data['live'], isTrue);

    final start = byId(p, 'silentStart/2026-10-09/asr');
    expect(hm(start.at), '3:53 PM');
    expect(start.title, 'Silent for Asr jamaat, \u20663:53\u2069 to \u20664:10\u2069');
    expect(hm(byId(p, 'silentEnd/2026-10-09/asr').at), '4:10 PM');
    final ask = byId(p, 'didYouPray/2026-10-09/asr');
    expect(hm(ask.at), '4:10 PM');
    expect(ask.title, 'Did you pray Asr?');
    expect(ask.actions.map((a) => a.action), ['mark:jamaat', 'mark:ontime', 'dismiss']);
    final ending = byId(p, 'endingSoon/2026-10-09/asr');
    expect(hm(ending.at), '5:41 PM');
    expect(ending.text, 'Not marked yet. Counts as late after \u20666:11 PM\u2069.');
    expect(p.where((e) => e.id == 'headsUp/2026-10-09/asr'), isEmpty, reason: '3:45 PM is past');
  });

  test('Maghrib: adhan at 6:11 PM (beep by default), heads-up 5 min before jamaat', () {
    final p = plan();
    final adhan = byId(p, 'adhan/2026-10-09/maghrib');
    expect(hm(adhan.at), '6:11 PM');
    expect(adhan.data['type'], 'beep');
    expect(adhan.data['fullScreen'], isFalse);
    final heads = byId(p, 'headsUp/2026-10-09/maghrib');
    expect(hm(heads.at), '6:11 PM');
    expect(heads.title, 'Maghrib jamaat in 5 min');
  });

  test('the adhan event carries the chosen style for the native player', () {
    final p = plan();
    expect(byId(p, 'adhan/2026-10-09/maghrib').data['style'], 'full');
  });

  test('Fajr plays on the alarm stream even when alerts use notifications', () {
    final p = plan(alerts: const AlertSettings(stream: AlertStream.notification));
    expect(byId(p, 'adhan/2026-10-10/fajr').data['stream'], 'alarm');
    expect(byId(p, 'adhan/2026-10-10/isha').data['stream'] ?? byId(p, 'adhan/2026-10-09/isha').data['stream'],
        'notification');
  });

  test('a marked prayer gets no prompts and the bar moves to the next prayer', () {
    final p = plan(marks: {'2026-10-09/asr': 'jamaat'});
    expect(p.where((e) => e.key == '2026-10-09/asr' && e.kind != AlertKind.bar && !e.kind.name.startsWith('silent')),
        isEmpty);
    expect(p.first.id, 'bar/2026-10-09/asr/marked');
    expect(p.first.data['live'], isNull, reason: 'cleared: Keep prayer notification is off');
  });

  test('with Keep prayer notification the bar shows the marked state', () {
    final p = plan(marks: {'2026-10-09/asr': 'jamaat'}, alerts: const AlertSettings(keepNotification: true));
    expect(p.first.title, 'Next: Maghrib \u20666:11 PM\u2069');
    expect(p.first.text, 'Asr: With jamaat. Jamaat \u20666:16 PM\u2069.');
  });

  group('the live notification (status-bar chip), as the Raycast menu bar', () {
    List<AlertEvent> bars(List<AlertEvent> p, String prayer) =>
        p.where((e) => e.kind == AlertKind.bar && e.id.contains('/$prayer/') && e.id.startsWith('bar/2026-10-09')).toList();

    test('with Keep prayer notification every phase is a live update, tinted by state', () {
      final p = plan(alerts: const AlertSettings(keepNotification: true));
      final asr = bars(p, 'asr');
      expect(asr, isNotEmpty);
      expect(asr.every((e) => e.data['live'] == true), isTrue);
      expect(byId(p, 'bar/2026-10-09/asr/beforeJamaat').data['tone'], 'green');
      expect(byId(p, 'bar/2026-10-09/asr/now').data['tone'], 'blue');
      expect(byId(p, 'bar/2026-10-09/asr/ending').data['tone'], 'red');
    });

    test('without it only the moments that matter are live, as before', () {
      final p = plan();
      expect(byId(p, 'bar/2026-10-09/asr/beforeJamaat').data['live'], isTrue);
      expect(byId(p, 'bar/2026-10-09/asr/ending').data['live'], isTrue);
      expect(p.where((e) => e.kind == AlertKind.bar && e.id.endsWith('/now')).every((e) => e.data['clear'] == true || e.data['live'] != true),
          isTrue);
    });

    test('after jamaat it counts to the next moment: the preferred end, then the end', () {
      final p = plan(alerts: const AlertSettings(keepNotification: true));
      final now = byId(p, 'bar/2026-10-09/asr/now');
      final pref = (now.data['strip'] as Map)['preferred'] as int;
      final end = (now.data['strip'] as Map)['end'] as int;
      expect(now.data['countTo'], pref);
      expect(pref, lessThan(end));
    });
  });

  test('Jumu\'ah: heads-up 45 min before the khutbah, silent from 1:00 to 2:30 PM', () {
    final p = plan(now: '2026-10-09T09:00:00+05:00');
    final heads = byId(p, 'headsUp/2026-10-09/dhuhr');
    expect(hm(heads.at), '12:30 PM');
    expect(heads.title, "Jumu'ah khutbah in 45 min");
    expect(hm(byId(p, 'silentStart/2026-10-09/dhuhr').at), '1:00 PM');
    expect(hm(byId(p, 'silentEnd/2026-10-09/dhuhr').at), '2:30 PM');
  });

  test('without auto-silent there are no silent events and the prompt comes 15 min after jamaat', () {
    final p = plan(autoSilent: false);
    expect(p.where((e) => e.kind == AlertKind.silentStart), isEmpty);
    expect(hm(byId(p, 'didYouPray/2026-10-09/asr').at), '4:10 PM');
    expect(hm(byId(p, 'didYouPray/2026-10-09/maghrib').at), '6:31 PM');
  });

  test('events are in time order, with a refresh after each midnight', () {
    final p = plan();
    for (var i = 1; i < p.length; i++) {
      expect(p[i].at.isBefore(p[i - 1].at), isFalse, reason: '${p[i - 1].id} then ${p[i].id}');
    }
    expect(hm(byId(p, 'refresh/2026-10-10').at), '12:05 AM');
  });
}
