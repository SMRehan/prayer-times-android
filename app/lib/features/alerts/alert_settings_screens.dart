import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/alerts/alert_plan.dart';
import '../../core/alerts/alert_settings.dart';
import '../../core/engine/day_times.dart';
import '../../core/engine/prayer.dart';
import '../../core/tracker/status_list.dart' show MissedBadge;
import '../../data/settings_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../platform/native_api.dart';
import '../../ui/format.dart';
import '../../ui/icons.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/pressable.dart';
import '../../ui/widgets/settings_rows.dart';
import '../shell/simple_screens.dart';
import 'alert_controller.dart';

/// Permission and plan health, refreshed when a screen opens or the app
/// comes back from Android's settings.
final nativeStatusProvider = FutureProvider.autoDispose<NativeStatus>((ref) => ref.read(nativeApiProvider).status());

/// Whether prayer names are written in Urdu.
bool urduNames(AppSettings s) => s.urduInterface || s.names == PrayerNameScript.arabic;

/// The slot's prayer name as the user reads names.
String slotName(AlertSlot s, AppSettings settings) {
  final urdu = urduNames(settings);
  final (key, friday) = switch (s) {
    AlertSlot.fajr => (TimeKey.fajr, false),
    AlertSlot.dhuhr => (TimeKey.dhuhr, false),
    AlertSlot.jumuah => (TimeKey.dhuhr, true),
    AlertSlot.asr => (TimeKey.asr, false),
    AlertSlot.maghrib => (TimeKey.maghrib, false),
    AlertSlot.isha => (TimeKey.isha, false),
  };
  return urdu ? PrayerNames.ar(key, friday: friday) : PrayerNames.en(key, friday: friday);
}

String alertTypeLabel(L l, AlertType t) => switch (t) {
      AlertType.adhan => l.typeAdhan,
      AlertType.beep => l.typeBeep,
      AlertType.vibrate => l.typeVibrate,
      AlertType.silent => l.typeSilent,
    };

/// Re-reads permissions whenever the app returns to the foreground.
class _ResumeRefresh extends ConsumerStatefulWidget {
  const _ResumeRefresh({required this.child});

  final Widget child;

  @override
  ConsumerState<_ResumeRefresh> createState() => _ResumeRefreshState();
}

class _ResumeRefreshState extends ConsumerState<_ResumeRefresh> {
  late final AppLifecycleListener _listener;

  @override
  void initState() {
    super.initState();
    _listener = AppLifecycleListener(onResume: () => ref.invalidate(nativeStatusProvider));
  }

  @override
  void dispose() {
    _listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final s = ref.watch(currentSettingsProvider);
    final a = s.alerts;
    final repo = ref.read(settingsRepositoryProvider);
    void save(AlertSettings next) => repo.set('alerts', next);

    String extra(AlertSlot slot) {
      final h = a.slot(slot).headsUp;
      if (h == 0) return l.headsUpNone;
      return slot == AlertSlot.jumuah ? l.headsUpBeforeKhutbah('$h') : l.headsUpBefore('$h');
    }

    String typeLine(AlertSlot slot) {
      final p = a.slot(slot);
      final type = alertTypeLabel(l, p.type);
      return p.type == AlertType.adhan && p.soundName != null ? '$type · ${p.soundName}' : type;
    }

    return _ResumeRefresh(
      child: PageScaffold(title: l.notifications, back: true, children: [
        SettingsGroup(title: l.adhanAndAlerts, children: [
          SwitchRow(
            label: l.adhanAndAlerts,
            note: l.adhanAndAlertsNote,
            value: s.adhanOn,
            onChanged: (v) => repo.set('adhanOn', v),
          ),
        ]),
        SettingsGroup(title: l.eachPrayer, children: [
          for (final slot in AlertSlot.values)
            _SlotRow(
              name: slotName(slot, s),
              urdu: urduNames(s),
              alert: typeLine(slot),
              extra: extra(slot),
              onTap: () => context.push('/more/notifications/${slot.name}'),
            ),
        ]),
        // How far back the Calendar badge, the watch and the list count prayers to make up.
        SettingsGroup(title: l.missedBadgeTitle, children: [
          for (final (badge, label) in [
            (MissedBadge.off, l.missedBadgeOff),
            (MissedBadge.last7, l.rangeLast7),
            (MissedBadge.last30, l.rangeLast30),
            (MissedBadge.hijriMonth, l.rangeHijriMonth),
            (MissedBadge.allTime, l.rangeAllDates),
          ])
            ChoiceRow(
              label: label,
              sub: badge == MissedBadge.off ? l.missedBadgeNote : null,
              selected: s.missedBadge == badge,
              onTap: () => repo.set('missedBadge', badge),
            ),
        ]),
        SettingsGroup(title: l.playAs, children: [
          for (final (stream, title, volume, note) in [
            (AlertStream.alarm, l.streamAlarm, l.streamAlarmVolume, l.streamAlarmNote),
            (AlertStream.notification, l.streamNotification, l.streamNotificationVolume, l.streamNotificationNote),
            (AlertStream.media, l.streamMedia, l.streamMediaVolume, l.streamMediaNote),
          ])
            ChoiceRow(
              label: '$title · $volume',
              sub: note,
              selected: a.stream == stream,
              onTap: () => save(a.copyWith(stream: stream)),
            ),
          SwitchRow(
            label: l.fajrAsAlarm,
            note: l.fajrAsAlarmNote,
            value: a.fajrAsAlarm,
            onChanged: (v) => save(a.copyWith(fajrAsAlarm: v)),
          ),
        ]),
        SettingsGroup(title: l.liveTitle, children: [
          SwitchRow(
            label: l.liveOnLabel,
            note: l.liveOnNote,
            value: a.live.on,
            onChanged: (v) => save(a.copyWith(live: a.live.copyWith(on: v))),
          ),
          if (a.live.on) ...[
            StepperRow(
              label: l.liveStartBefore,
              note: l.liveStartBeforeNote('${a.live.startBefore}'),
              value: a.live.startBefore,
              min: 0,
              max: 60,
              lessLabel: l.decrease,
              moreLabel: l.increase,
              onChanged: (v) => save(a.copyWith(live: a.live.copyWith(startBefore: v))),
            ),
            // The beep before the preferred time ends.
            StepperRow(
              label: l.livePreferredBefore,
              note: l.livePreferredBeforeNote('${a.live.preferredBefore}'),
              value: a.live.preferredBefore,
              min: 0,
              max: 90,
              lessLabel: l.decrease,
              moreLabel: l.increase,
              onChanged: (v) => save(a.copyWith(live: a.live.copyWith(preferredBefore: v))),
            ),
            // Live from these minutes before the start until the end, red for the minutes before the end,
            // with a beep as it turns red; the jamaat and preferred-end moments need no settings of their own.
            StepperRow(
              label: l.liveEndBefore,
              note: l.liveEndBeforeNote('${a.live.endBefore}'),
              value: a.live.endBefore,
              min: 0,
              max: 90,
              lessLabel: l.decrease,
              moreLabel: l.increase,
              onChanged: (v) => save(a.copyWith(live: a.live.copyWith(endBefore: v))),
            ),
          ],
        ]),
        SettingsGroup(title: l.notifications, children: [
          SwitchRow(
            label: l.azanWithoutJamaat,
            note: l.azanWithoutJamaatNote,
            value: a.azanWithoutJamaat,
            onChanged: (v) => save(a.copyWith(azanWithoutJamaat: v)),
          ),
          SwitchRow(
            label: l.fullScreen,
            note: l.fullScreenNote,
            value: a.fullScreen,
            onChanged: (v) => save(a.copyWith(fullScreen: v)),
          ),
          if (!a.live.on)
            SwitchRow(
              label: l.endingSoonToggle,
              note: l.endingSoonNote,
              value: a.endingSoon,
              onChanged: (v) => save(a.copyWith(endingSoon: v)),
            ),
          if (!a.live.on)
            SwitchRow(
              label: l.didYouPrayToggle,
              note: l.didYouPrayNote,
              value: a.didYouPray,
              onChanged: (v) => save(a.copyWith(didYouPray: v)),
            ),
          SwitchRow(
            label: l.flipToStop,
            note: l.flipToStopNote,
            value: a.flipToStop,
            onChanged: (v) => save(a.copyWith(flipToStop: v)),
          ),
          SwitchRow(
            label: l.keepNotification,
            note: l.keepNotificationNote,
            value: a.keepNotification,
            onChanged: (v) => save(a.copyWith(keepNotification: v)),
          ),
        ]),
        const _Reliability(),
        SettingsGroup(title: l.alertLogTitle, children: [
          LinkRow(label: l.alertLogLink, onTap: () => context.push('/more/notifications/log')),
        ]),
      ]),
    );
  }
}

class _SlotRow extends StatelessWidget {
  const _SlotRow({required this.name, required this.urdu, required this.alert, required this.extra, required this.onTap});

  final String name;
  final bool urdu;
  final String alert;
  final String extra;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return LinkRowCustom(
      onTap: onTap,
      semanticLabel: '$name. $alert. $extra',
      child: Row(spacing: 12, children: [
        SizedBox(width: 84, child: PrayerNameLabel(name, urdu: urdu)),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(alert, style: context.type.body.copyWith(color: c.ink)),
            Text(extra, style: context.type.secondary.copyWith(color: c.ink2)),
          ]),
        ),
      ]),
    );
  }
}

/// Alerts not arriving? Each permission the alerts depend on, with a way to fix it.
class _Reliability extends ConsumerWidget {
  const _Reliability();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final status = ref.watch(nativeStatusProvider).value;
    if (status == null || !status.available) return const SizedBox.shrink();
    final native = ref.read(nativeApiProvider);
    StatusRow row(String label, bool ok, String kind) => StatusRow(
          label: label,
          ok: ok,
          okLabel: l.allowed,
          action: l.allow,
          onAction: () => kind == 'notifications' && status.sdk >= 33
              ? native.requestNotifications().then((_) => ref.invalidate(nativeStatusProvider))
              : native.openSettings(kind),
        );
    final next = status.nextAlert;
    return SettingsGroup(title: l.reliability, children: [
      row(l.permNotifications, status.notifications, 'notifications'),
      row(l.permExactAlarms, status.exactAlarms, 'exactAlarms'),
      row(l.permBattery, status.battery, 'battery'),
      if (status.sdk >= 34) row(l.permFullScreen, status.fullScreen, 'fullScreen'),
      Note(next == null ? l.noAlertsPlanned : l.nextAlertAt(ltr('${fmtDayShort(_civil(next), Localizations.localeOf(context).languageCode)} ${fmtTime(next)}'))),
    ]);
  }
}

/// One prayer's sound and heads-up (AdhanSounds board).
class SlotSoundScreen extends ConsumerStatefulWidget {
  const SlotSoundScreen({super.key, required this.slot});

  final AlertSlot slot;

  @override
  ConsumerState<SlotSoundScreen> createState() => _SlotSoundState();
}

class _SlotSoundState extends ConsumerState<SlotSoundScreen> {
  AlertSlot get slot => widget.slot;

  /// The option being played (full, takbeer or file), cleared when it ends.
  String? _playing;
  Timer? _ends;
  late final NativeApi _native = ref.read(nativeApiProvider);

  @override
  void dispose() {
    _ends?.cancel();
    unawaited(_native.stopPreview());
    super.dispose();
  }

  Future<void> _toggle(String option, {String? raw, String? uri}) async {
    _ends?.cancel();
    if (_playing == option) {
      setState(() => _playing = null);
      await _native.stopPreview();
      return;
    }
    setState(() => _playing = option);
    final ms = await _native.previewSound(raw: raw, uri: uri);
    if (!mounted) return;
    if (ms == 0) {
      setState(() => _playing = null);
      return;
    }
    _ends = Timer(Duration(milliseconds: ms + 200), () {
      if (mounted) setState(() => _playing = null);
    });
  }

  Widget _play(String option, {String? raw, String? uri}) {
    final l = L.of(context);
    final c = context.c;
    final on = _playing == option;
    return Semantics(
      button: true,
      label: on ? l.stopSound : l.playSound,
      child: Pressable(
        onTap: () => unawaited(_toggle(option, raw: raw, uri: uri)),
        minSize: 44,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(shape: BoxShape.circle, color: on ? c.ink : c.sunken),
          child: Center(child: StrokeIcon(on ? AppIcons.stop : AppIcons.play, color: on ? c.bg : c.ink, size: 18)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = ref.watch(currentSettingsProvider);
    final a = s.alerts;
    final p = a.slot(slot);
    final repo = ref.read(settingsRepositoryProvider);
    void save(SlotAlert next) => repo.set('alerts', a.withSlot(slot, next));
    final native = _native;
    final jumuah = slot == AlertSlot.jumuah;

    return PageScaffold(title: l.soundFor(slotName(slot, s)), back: true, children: [
      SettingsGroup(title: l.sound, children: [
        for (final t in AlertType.values)
          ChoiceRow(label: alertTypeLabel(l, t), selected: p.type == t, onTap: () => save(p.copyWith(type: t))),
      ]),
      if (p.type == AlertType.adhan)
        SettingsGroup(title: l.adhanStyleTitle, children: [
          ChoiceRow(
            leading: _play('full', raw: slot == AlertSlot.fajr ? 'adhan_fajr' : 'adhan_full'),
            label: l.adhanFull,
            sub: l.adhanFullNote,
            selected: p.sound == null && p.style == AdhanStyle.full,
            onTap: () => save(p.copyWith(style: AdhanStyle.full, clearSound: true)),
          ),
          ChoiceRow(
            leading: _play('takbeer', raw: 'adhan_takbeer'),
            label: l.adhanTakbeer,
            sub: l.adhanTakbeerNote,
            selected: p.sound == null && p.style == AdhanStyle.takbeer,
            onTap: () => save(p.copyWith(style: AdhanStyle.takbeer, clearSound: true)),
          ),
          ChoiceRow(
            leading: _play('hayya', raw: 'adhan_hayya'),
            label: l.adhanHayya,
            sub: l.adhanHayyaNote,
            selected: p.sound == null && p.style == AdhanStyle.hayya,
            onTap: () => save(p.copyWith(style: AdhanStyle.hayya, clearSound: true)),
          ),
          ChoiceRow(
            leading: p.sound == null
                ? Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: context.c.sunken),
                    child: Center(child: StrokeIcon(AppIcons.plus, color: context.c.ink2, size: 18)),
                  )
                : _play('file', uri: p.sound),
            label: l.chooseSoundFile,
            sub: p.sound == null ? null : (p.soundName ?? p.sound!),
            selected: p.sound != null,
            onTap: () async {
              final picked = await native.pickSound();
              if (picked != null) save(p.copyWith(sound: picked.uri, soundName: picked.name));
            },
          ),
        ]),
      SettingsGroup(title: l.headsUp, children: [
        StepperRow(
          label: jumuah ? l.beforeKhutbah : l.beforeJamaat,
          note: p.headsUp == 0
              ? l.headsUpNone
              : jumuah
                  ? l.headsUpBeforeKhutbah('${p.headsUp}')
                  : l.headsUpBefore('${p.headsUp}'),
          value: p.headsUp,
          min: 0,
          max: 120,
          step: 5,
          lessLabel: l.decrease,
          moreLabel: l.increase,
          onChanged: (v) => save(p.copyWith(headsUp: v)),
        ),
      ]),
      if (p.type != AlertType.silent)
        SettingsGroup(title: l.playTest, children: [
          LinkRow(label: l.playTest, onTap: () => unawaited(_test(ref))),
        ]),
    ]);
  }

  /// Replays this slot's next adhan event in two seconds, marked as a test.
  Future<void> _test(WidgetRef ref) async {
    final plan = await ref.read(alertSyncProvider).push();
    final prayer = slot == AlertSlot.jumuah ? 'dhuhr' : slot.name;
    final matching = plan.where((e) {
      if (e.kind != AlertKind.adhan || e.key == null) return false;
      if (!e.key!.endsWith('/$prayer')) return false;
      final friday = _civilKey(e.key!).isFriday;
      return slot == AlertSlot.jumuah ? friday : (slot != AlertSlot.dhuhr || !friday);
    }).toList();
    if (matching.isEmpty) return;
    // The azan itself, not the beep at the start (the first event of the prayer).
    final azan = matching.where((e) => e.data['type'] == 'adhan').firstOrNull;
    final json = (azan ?? matching.first).toJson();
    if (azan == null) {
      final data = {...(json['data'] as Map? ?? const {}), 'type': AlertType.adhan.name, 'moment': 'azan'};
      json['data'] = data;
    }
    await ref.read(nativeApiProvider).testAlert({...json, 'delayMs': 2000});
  }
}

class AutoSilentScreen extends ConsumerWidget {
  const AutoSilentScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final s = ref.watch(currentSettingsProvider);
    final sil = s.silent;
    final repo = ref.read(settingsRepositoryProvider);
    void save(SilentSettings next) => repo.set('silent', next);
    final status = ref.watch(nativeStatusProvider).value;
    final c = context.c;

    return _ResumeRefresh(
      child: PageScaffold(title: l.autoSilent, back: true, children: [
        SettingsGroup(title: l.silenceForJamaat, children: [
          SwitchRow(
            label: l.silenceForJamaat,
            note: l.silenceForJamaatNote,
            value: s.autoSilentOn,
            onChanged: (v) => repo.set('autoSilentOn', v),
          ),
        ]),
        if (s.autoSilentOn) const _TodayWindows(),
        if (s.autoSilentOn)
          SettingsGroup(title: l.eachPrayer, children: [
            for (final slot in AlertSlot.values)
              () {
                final rule = sil.ruleFor(slot.name);
                final jumuah = slot == AlertSlot.jumuah;
                return _SlotRow(
                  name: slotName(slot, s),
                  urdu: urduNames(s),
                  alert: rule.on ? l.silentOn : l.silentOffForPrayer,
                  extra: !rule.on
                      ? ''
                      : jumuah
                          ? l.silentJumuahLine('${sil.jumuahBeforeKhutbah}', '${sil.jumuahAfterLast}')
                          : l.silentTimingLine('${rule.before}', '${rule.after}'),
                  onTap: () => context.push('/more/auto-silent/${slot.name}'),
                );
              }(),
          ]),
        SettingsGroup(title: l.timing, children: [
          StepperRow(
            label: l.silentStart,
            note: l.silentStartNote('${sil.before}'),
            value: sil.before,
            min: 0,
            max: 30,
            lessLabel: l.decrease,
            moreLabel: l.increase,
            onChanged: (v) => save(sil.copyWith(before: v)),
          ),
          StepperRow(
            label: l.silentStay,
            note: l.silentStayNote('${sil.after}'),
            value: sil.after,
            min: 5,
            max: 60,
            step: 5,
            lessLabel: l.decrease,
            moreLabel: l.increase,
            onChanged: (v) => save(sil.copyWith(after: v)),
          ),
          StepperRow(
            label: l.silentJumuahBefore,
            note: l.minutesShort('${sil.jumuahBeforeKhutbah}'),
            value: sil.jumuahBeforeKhutbah,
            min: 0,
            max: 60,
            step: 5,
            lessLabel: l.decrease,
            moreLabel: l.increase,
            onChanged: (v) => save(sil.copyWith(jumuahBeforeKhutbah: v)),
          ),
          StepperRow(
            label: l.silentJumuahAfter,
            note: l.minutesShort('${sil.jumuahAfterLast}'),
            value: sil.jumuahAfterLast,
            min: 5,
            max: 60,
            step: 5,
            lessLabel: l.decrease,
            moreLabel: l.increase,
            onChanged: (v) => save(sil.copyWith(jumuahAfterLast: v)),
          ),
        ]),
        SettingsGroup(title: l.silentMode, children: [
          for (final (mode, label) in [
            (SilentMode.dnd, l.modeDnd),
            (SilentMode.vibrate, l.modeVibrate),
            (SilentMode.silent, l.modeSilent),
          ])
            ChoiceRow(label: label, selected: sil.mode == mode, onTap: () => save(sil.copyWith(mode: mode))),
        ]),
        if (status != null && status.available)
          status.dnd
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(l.dndAllowed, style: context.type.secondary.copyWith(color: c.ink2)),
                )
              : SettingsGroup(title: l.permDnd, children: [
                  Note(l.dndNeeded),
                  StatusRow(
                    label: l.permDnd,
                    ok: false,
                    okLabel: l.allowed,
                    action: l.allow,
                    onAction: () => ref.read(nativeApiProvider).openSettings('dnd'),
                  ),
                ]),
      ]),
    );
  }
}

/// Today's silent windows with Done, Now, In x min or Later.
class _TodayWindows extends ConsumerWidget {
  const _TodayWindows();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final c = context.c;
    final s = ref.watch(currentSettingsProvider);
    final date = ref.watch(todayDateProvider);
    final now = ref.watch(nowProvider).value ?? ref.watch(clockProvider).now();
    final day = ref.watch(dayTimesProvider(date));
    final resolver = ref.watch(jamaatResolverProvider);
    final rows = <Widget>[];
    for (final prayer in Prayer.values) {
      final w = day.window(prayer);
      final win = prayerSilentWindow(day, w, resolver.jamaat(day, prayer), s.silent, s.jamaat.jumuah);
      if (win == null) continue;
      final friday = date.isFriday && prayer == Prayer.dhuhr;
      final urdu = urduNames(s);
      final name = urdu ? PrayerNames.ar(prayer.key, friday: friday) : PrayerNames.en(prayer.key, friday: friday);
      final String tag;
      final bool soon;
      if (!now.isBefore(win.to)) {
        tag = l.silentDone;
        soon = false;
      } else if (!now.isBefore(win.from)) {
        tag = l.silentNow;
        soon = true;
      } else if (win.from.difference(now) <= const Duration(hours: 1)) {
        tag = l.silentInMin(fmtDuration(l, win.from.difference(now)));
        soon = true;
      } else {
        tag = l.silentLater;
        soon = false;
      }
      final done = tag == l.silentDone;
      rows.add(Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(spacing: 12, children: [
          SizedBox(width: 84, child: PrayerNameLabel(name, urdu: urdu, muted: done)),
          Expanded(
            child: Text(l.silentWindowShort(ltr(fmtTimeShort(win.from)), ltr(fmtTime(win.to))),
                style: context.type.body.copyWith(color: done ? c.ink2 : c.ink)),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: soon ? c.signal : (done ? c.sunken : Colors.transparent),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(tag, style: context.type.caption.copyWith(color: soon ? c.onSignal : c.ink2)),
          ),
        ]),
      ));
    }
    if (rows.isEmpty) return const SizedBox.shrink();
    return SettingsGroup(title: l.todayHeading, children: rows);
  }
}

CivilDate _civil(DateTime t) => CivilDate(t.year, t.month, t.day);

CivilDate _civilKey(String key) {
  final d = key.split('/').first.split('-').map(int.parse).toList();
  return CivilDate(d[0], d[1], d[2]);
}

/// One prayer's auto-silent rule: on or off, and its own minutes or the general timing.
class AutoSilentPrayerScreen extends ConsumerWidget {
  const AutoSilentPrayerScreen({super.key, required this.slot});

  final AlertSlot slot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final s = ref.watch(currentSettingsProvider);
    final sil = s.silent;
    final repo = ref.read(settingsRepositoryProvider);
    final stored = sil.prayers[slot.name] ?? PrayerSilent(before: sil.before, after: sil.after);
    final rule = sil.ruleFor(slot.name);
    void save(PrayerSilent next) => repo.set('silent', sil.withPrayer(slot.name, next));
    final name = slotName(slot, s);
    final jumuah = slot == AlertSlot.jumuah;

    return PageScaffold(title: name, back: true, children: [
      SettingsGroup(title: l.autoSilent, children: [
        SwitchRow(
          label: l.silenceThisPrayer(name),
          note: jumuah
              ? l.silentJumuahLine('${sil.jumuahBeforeKhutbah}', '${sil.jumuahAfterLast}')
              : l.silentTimingLine('${rule.before}', '${rule.after}'),
          value: rule.on,
          onChanged: (v) => save(stored.copyWith(on: v)),
        ),
      ]),
      if (rule.on && !jumuah)
        SettingsGroup(title: l.timing, children: [
          SwitchRow(
            label: l.silentOwnTiming,
            note: stored.custom ? null : l.silentUsesGeneral('${sil.before}', '${sil.after}'),
            value: stored.custom,
            onChanged: (v) => save(stored.copyWith(custom: v, before: rule.before, after: rule.after)),
          ),
          if (stored.custom) ...[
            StepperRow(
              label: l.silentStart,
              note: l.silentStartNote('${stored.before}'),
              value: stored.before,
              min: 0,
              max: 30,
              lessLabel: l.decrease,
              moreLabel: l.increase,
              onChanged: (v) => save(stored.copyWith(before: v)),
            ),
            StepperRow(
              label: l.silentStay,
              note: l.silentStayNote('${stored.after}'),
              value: stored.after,
              min: 5,
              max: 60,
              step: 5,
              lessLabel: l.decrease,
              moreLabel: l.increase,
              onChanged: (v) => save(stored.copyWith(after: v)),
            ),
          ],
        ]),
    ]);
  }
}
