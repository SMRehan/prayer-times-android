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
    bool live = false,
    SilentSettings silent = const SilentSettings(),
  }) {
    final start = const CivilDate(2026, 10, 8);
    return buildAlertPlan(PlanInput(
      days: [for (var i = 0; i < 4; i++) times(start.addDays(i))],
      jamaat: JamaatResolver(JamaatSchedule.demo, times),
      jumuah: JamaatSchedule.demo.jumuah,
      alerts: alerts.copyWith(live: alerts.live.copyWith(on: live)),
      silent: silent,
      adhanOn: true,
      autoSilentOn: autoSilent,
      marks: marks,
      now: DateTime.parse(now),
      texts: texts,
    ));
  }

  String hm(DateTime t) => const TimeFormat().time(t.toUtc().add(const Duration(hours: 5)));
  AlertEvent byId(List<AlertEvent> p, String id) => p.firstWhere((e) => e.id == id);

  group('one live notification per prayer (live notification on)', () {
    List<AlertEvent> asr(List<AlertEvent> p) =>
        p.where((e) => e.kind == AlertKind.bar && e.key == '2026-10-09/asr').toList();
    String phase(AlertEvent e) => e.data['phase'] as String;

    test('Asr is live from 15 min before its start until its end, then a normal notice', () {
      final p = asr(plan(now: '2026-10-09T12:00:00+05:00', live: true));
      expect(p.map(phase), ['approach', 'started', 'afterJamaat', 'warn', 'disliked', 'ending', 'ended']);
      expect(p.map((e) => hm(e.at)), ['03:26 PM', '03:41 PM', '03:55 PM', '04:17 PM', '04:32 PM', '05:41 PM', '06:11 PM']);
      // The period colours: dark green, light green 15 min before the preferred end, yellow, red from Ending soon.
      expect(p.map((e) => e.data['tone']), ['dark', 'dark', 'dark', 'light', 'yellow', 'red', 'plain']);
      expect(p.map((e) => e.data['live']), [true, true, true, true, true, true, false]);
      // The countdown aims at each moment in turn: the start, jamaat, the preferred end, Ending soon, the end.
      int ms(int i) => p[i].at.millisecondsSinceEpoch;
      expect(p.map((e) => e.data['countTo']), [ms(1), ms(2), ms(4), ms(4), ms(5), ms(6), ms(6)]);
      expect(p.every((e) => e.data['perPrayer'] == true), isTrue);
      expect(p.last.data['ongoing'], isFalse, reason: 'after the end it is an ordinary notification');
      expect(p.last.actions.map((a) => a.action), ['mark:madeup', 'mark:missed']);
      expect(p.first.title, 'Asr at \u206603:41 PM\u2069');
    });

    test('nothing before the minutes before the start, even once the prayer before is marked', () {
      final p = plan(now: '2026-10-09T07:00:00+05:00', live: true, marks: {'2026-10-09/fajr': 'ontime'});
      final dhuhr = p.where((e) => e.kind == AlertKind.bar && e.key == '2026-10-09/dhuhr').toList();
      expect(dhuhr.first.data['phase'], 'approach');
      expect(hm(dhuhr.first.at), '12:04 PM', reason: '15 min before 12:19 PM');
    });

    test('the windows follow the settings', () {
      const lw = LiveWindows(startBefore: 30, jamaatBefore: 20, preferredBefore: 5, endBefore: 10);
      final p = asr(plan(now: '2026-10-09T12:00:00+05:00', live: true, alerts: const AlertSettings(live: lw)));
      String at(String id) => hm(p.firstWhere((e) => phase(e) == id).at);
      expect(at('approach'), '03:11 PM');
      expect(at('ending'), '06:01 PM');
    });

    test('it stands in for heads-up, Did you pray? and Ending soon', () {
      final p = plan(now: '2026-10-09T12:00:00+05:00', live: true);
      expect(p.where((e) => const {AlertKind.headsUp, AlertKind.didYouPray, AlertKind.endingSoon}.contains(e.kind)), isEmpty);
    });

    test('on a rebuild each prayer keeps its own current phase', () {
      final p = plan(live: true);
      final current = p.where((e) => e.kind == AlertKind.bar && !e.at.isAfter(DateTime.parse('2026-10-09T15:48:00+05:00')));
      expect(current.where((e) => e.key == '2026-10-09/asr').map(phase), ['started'], reason: '03:48 PM: started, jamaat at 03:55');
      expect(current.where((e) => e.key == '2026-10-09/dhuhr').map(phase), ['ended']);
    });

    test('marking the prayer ends its flow', () {
      final p = plan(now: '2026-10-09T12:00:00+05:00', live: true, marks: {'2026-10-09/asr': 'jamaat'});
      expect(asr(p), isEmpty);
      expect(p.where((e) => e.kind == AlertKind.bar && e.key == '2026-10-09/maghrib'), isNotEmpty);
    });
  });

  test('auto-silent per prayer: one prayer off, another with its own minutes', () {
    final sil = const SilentSettings()
        .withPrayer('maghrib', const PrayerSilent(on: false))
        .withPrayer('isha', const PrayerSilent(custom: true, before: 10, after: 30));
    final p = plan(silent: sil);
    expect(p.where((e) => e.id == 'silentStart/2026-10-09/maghrib'), isEmpty);
    final isha = byId(p, 'silentStart/2026-10-09/isha');
    final ishaEnd = byId(p, 'silentEnd/2026-10-09/isha');
    expect(ishaEnd.at.difference(isha.at).inMinutes, 40, reason: '10 min before jamaat to 30 after');
    expect(byId(p, 'silentEnd/2026-10-09/asr').at.difference(byId(p, 'silentStart/2026-10-09/asr').at).inMinutes, 17,
        reason: 'Asr keeps the general 2 + 15');
  });

  test('a rule survives a save and load', () {
    final sil = const SilentSettings().withPrayer('fajr', const PrayerSilent(on: false, custom: true, before: 5, after: 20));
    final back = SilentSettings.fromJson(sil.toJson());
    expect(back.ruleFor('fajr').on, isFalse);
    expect(back.ruleFor('fajr').before, 5);
    expect(back.ruleFor('dhuhr').on, isTrue);
  });

  test('Asr at 03:48 PM: silent 03:53 to 04:10, then did you pray, then ending soon', () {
    final p = plan();
    expect(p.first.kind, AlertKind.bar, reason: 'the current bar state comes first');
    expect(p.first.id, 'bar/2026-10-09/asr/beforeJamaat');
    expect(p.first.data['live'], isTrue);

    final start = byId(p, 'silentStart/2026-10-09/asr');
    expect(hm(start.at), '03:53 PM');
    expect(start.title, 'Silent for Asr jamaat, \u206603:53\u2069 to \u206604:10\u2069');
    expect(hm(byId(p, 'silentEnd/2026-10-09/asr').at), '04:10 PM');
    final ask = byId(p, 'didYouPray/2026-10-09/asr');
    expect(hm(ask.at), '04:10 PM');
    expect(ask.title, 'Did you pray Asr?');
    expect(ask.actions.map((a) => a.action), ['mark:jamaat', 'mark:ontime', 'dismiss']);
    final ending = byId(p, 'endingSoon/2026-10-09/asr');
    expect(hm(ending.at), '05:41 PM');
    expect(ending.text, 'Not marked yet. Counts as late after \u206606:11 PM\u2069.');
    expect(p.where((e) => e.id == 'headsUp/2026-10-09/asr'), isEmpty, reason: '03:45 PM is past');
  });

  test('Maghrib: adhan at 06:11 PM (beep by default), heads-up 5 min before jamaat', () {
    final p = plan();
    final adhan = byId(p, 'adhan/2026-10-09/maghrib');
    expect(hm(adhan.at), '06:11 PM');
    expect(adhan.data['type'], 'beep');
    expect(adhan.data['fullScreen'], isFalse);
    final heads = byId(p, 'headsUp/2026-10-09/maghrib');
    expect(hm(heads.at), '06:11 PM');
    expect(heads.title, 'Maghrib jamaat in 5 min');
  });

  group('sounds', () {
    const asr = '2026-10-09/asr';
    List<AlertEvent> sounds(List<AlertEvent> p) => p.where((e) => e.key == asr && e.kind == AlertKind.adhan).toList();

    test('Asr: a beep at the start, the azan before jamaat, then a beep before the preferred end and the end', () {
      final p = sounds(plan(now: '2026-10-09T12:00:00+05:00'));
      expect(p.map((e) => e.data['moment']), ['start', 'azan', 'prefBeep', 'endBeep']);
      expect(p.map((e) => hm(e.at)), ['03:41 PM', '03:45 PM', '04:17 PM', '05:41 PM']);
      expect(p.map((e) => e.data['type']), ['beep', 'adhan', 'beep', 'beep']);
      // Only the azan has actions and takes the screen.
      expect(p.map((e) => e.actions.isNotEmpty), [false, true, false, false]);
      expect(p.map((e) => e.data['fullScreen']), [false, true, false, false]);
    });

    test('a prayer marked before its azan gets only its start sound', () {
      final p = sounds(plan(now: '2026-10-09T12:00:00+05:00', marks: {asr: 'jamaat'}));
      expect(p.map((e) => e.data['moment']), ['start']);
    });

    test('a prayer set to vibrate vibrates at every moment', () {
      final p = sounds(plan(
        now: '2026-10-09T12:00:00+05:00',
        alerts: const AlertSettings().withSlot(AlertSlot.asr, const SlotAlert(type: AlertType.vibrate)),
      ));
      expect(p.map((e) => e.data['type']).toSet(), {'vibrate'});
    });

    test('the beeps follow the minutes set for the card', () {
      final p = sounds(plan(
        now: '2026-10-09T12:00:00+05:00',
        alerts: const AlertSettings(live: LiveWindows(preferredBefore: 5, endBefore: 10)),
      ));
      expect(hm(p.firstWhere((e) => e.data['moment'] == 'prefBeep').at), '04:27 PM');
      expect(hm(p.firstWhere((e) => e.data['moment'] == 'endBeep').at), '06:01 PM');
    });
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
    expect(p.first.title, 'Next: Maghrib \u206606:11 PM\u2069');
    expect(p.first.text, 'Asr: With jamaat. Jamaat \u206606:16 PM\u2069.');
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

  test('Jumu\'ah: heads-up 45 min before the khutbah, silent from 01:00 to 02:30 PM', () {
    final p = plan(now: '2026-10-09T09:00:00+05:00');
    final heads = byId(p, 'headsUp/2026-10-09/dhuhr');
    expect(hm(heads.at), '12:30 PM');
    expect(heads.title, "Jumu'ah khutbah in 45 min");
    expect(hm(byId(p, 'silentStart/2026-10-09/dhuhr').at), '01:00 PM');
    expect(hm(byId(p, 'silentEnd/2026-10-09/dhuhr').at), '02:30 PM');
  });

  test('without auto-silent there are no silent events and the prompt comes 15 min after jamaat', () {
    final p = plan(autoSilent: false);
    expect(p.where((e) => e.kind == AlertKind.silentStart), isEmpty);
    expect(hm(byId(p, 'didYouPray/2026-10-09/asr').at), '04:10 PM');
    expect(hm(byId(p, 'didYouPray/2026-10-09/maghrib').at), '06:31 PM');
  });

  test('events are in time order, with a refresh after each midnight', () {
    final p = plan();
    for (var i = 1; i < p.length; i++) {
      expect(p[i].at.isBefore(p[i - 1].at), isFalse, reason: '${p[i - 1].id} then ${p[i].id}');
    }
    expect(hm(byId(p, 'refresh/2026-10-10').at), '12:05 AM');
  });
}
