import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/engine/day_times.dart';
import '../../core/engine/jamaat.dart';
import '../../core/engine/prayer.dart';
import '../../core/engine/rules.dart';
import '../../data/settings_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/format.dart';
import '../../ui/icons.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/pressable.dart';
import '../../ui/widgets/settings_rows.dart';
import '../alerts/alert_controller.dart';
import '../alerts/alert_settings_screens.dart';
import '../settings/location_screens.dart';
import '../settings/jamaat_screens.dart' show importTimetable;
import '../settings/rules_screens.dart';
import '../sync/sync_controller.dart';
import '../sync/sync_service.dart';
import '../shell/simple_screens.dart';

enum _JamaatPreset { timetable, common, self, home }

/// First-run setup (OnbWelcome, OnbLocation, OnbMethod, OnbJamaat,
/// OnbPermissions boards). Every step saves at once, so leaving half way
/// keeps what was chosen.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingState();
}

class _OnboardingState extends ConsumerState<OnboardingScreen> {
  int step = 0;
  _JamaatPreset preset = _JamaatPreset.common;
  bool placeChosen = false;
  bool _locating = false;
  bool _restoring = false;
  static const steps = 5;

  /// "Had the app before?": sign in to Google, pull the record and the
  /// settings from the user's other devices, then skip the rest of setup.
  Future<void> _restore() async {
    final l = L.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (!SyncService.configured) {
      messenger?.showSnackBar(SnackBar(content: Text(l.syncNotConfigured)));
      return;
    }
    setState(() => _restoring = true);
    final service = ref.read(syncServiceProvider);
    final email = await service.signIn();
    final outcome = email == null ? SyncOutcome.failed : await service.run();
    if (!mounted) return;
    setState(() => _restoring = false);
    if (outcome != SyncOutcome.done) {
      messenger?.showSnackBar(SnackBar(content: Text(l.restoreFailed)));
      return;
    }
    await ref.read(settingsRepositoryProvider).set('onboarded', true);
    messenger?.showSnackBar(SnackBar(content: Text(l.restoredDone)));
    if (mounted) context.go('/today');
  }

  Future<void> _finish() async {
    final repo = ref.read(settingsRepositoryProvider);
    final s = ref.read(currentSettingsProvider);
    switch (preset) {
      case _JamaatPreset.common:
        await repo.set('jamaat', JamaatSchedule(rules: JamaatSchedule.demo.rules, jumuah: JamaatSchedule.demo.jumuah, masjid: s.jamaat.masjid));
      case _JamaatPreset.home:
        await repo.set('jamaat', JamaatSchedule(rules: const {}, masjid: s.jamaat.masjid));
        await repo.set('autoSilentOn', false);
      case _JamaatPreset.self || _JamaatPreset.timetable:
        break;
    }
    await repo.set('onboarded', true);
    if (!mounted) return;
    context.go('/today');
    if (preset == _JamaatPreset.self) context.push('/more/jamaat');
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final c = context.c;
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;

    final body = switch (step) {
      0 => _welcome(context),
      1 => _place(context),
      2 => _school(context),
      3 => _jamaat(context),
      _ => _permissions(context),
    };

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayFor(c.bg),
      child: Material(
        color: c.bg,
        child: Column(children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(16, top + 24, 16, 24),
              children: [
                if (step > 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8, left: 4, right: 4),
                    child: Text(l.stepOf('${step + 1}', '$steps'), style: context.type.secondary.copyWith(color: c.ink2)),
                  ),
                ...body,
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(16, 12, 16, bottom + 16),
            decoration: BoxDecoration(color: c.bg, border: Border(top: BorderSide(color: c.line))),
            child: Row(spacing: 12, children: [
              if (step > 0)
                Expanded(
                  child: _Button(label: l.back, primary: false, onTap: () => setState(() => step--)),
                ),
              Expanded(
                flex: 2,
                child: _Button(
                  label: step == steps - 1 ? l.finish : l.next,
                  primary: true,
                  onTap: step == steps - 1 ? _finish : () => setState(() => step++),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _title(BuildContext context, String title, String note) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 8, children: [
          Semantics(header: true, child: Text(title, style: context.type.display.copyWith(color: context.c.ink, fontSize: 28))),
          Text(note, style: context.type.body.copyWith(color: context.c.ink2)),
        ]),
      );

  List<Widget> _welcome(BuildContext context) {
    final l = L.of(context);
    final s = ref.watch(currentSettingsProvider);
    final repo = ref.read(settingsRepositoryProvider);
    return [
      Padding(
        padding: const EdgeInsets.only(bottom: 24),
        child: Center(child: MasjidMark(color: context.c.ink, size: 56)),
      ),
      _title(context, l.appName, l.welcomeLine),
      SettingsGroup(title: l.prayerNames, children: [
        ChoiceRow(label: l.namesArabic, sub: 'عصر', selected: s.names == PrayerNameScript.arabic, onTap: () => repo.set('names', PrayerNameScript.arabic)),
        ChoiceRow(label: l.namesEnglish, sub: 'Asr', selected: s.names == PrayerNameScript.english, onTap: () => repo.set('names', PrayerNameScript.english)),
      ]),
      Pressable(
        onTap: _restoring ? null : _restore,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          alignment: AlignmentDirectional.centerStart,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            _restoring ? l.restoringFromDrive : l.hadAppBefore,
            style: context.type.body.copyWith(color: context.c.ink, fontWeight: FontWeight.w600, decoration: TextDecoration.underline),
          ),
        ),
      ),
    ];
  }

  List<Widget> _place(BuildContext context) {
    final l = L.of(context);
    final c = context.c;
    final s = ref.watch(currentSettingsProvider);
    final urduUi = Localizations.localeOf(context).languageCode == 'ur';
    return [
      _title(context, l.whereDoYouPray, l.whereNote),
      SettingsGroup(title: l.addPlace, children: [
        Pressable(
          onTap: _locating
              ? null
              : () async {
                  setState(() => _locating = true);
                  final p = await locateHere(context, ref);
                  if (p != null) {
                    await switchPlace(ref, p);
                    await ref.read(settingsRepositoryProvider).set('autoLocation', true);
                  }
                  if (mounted) {
                    setState(() {
                      _locating = false;
                      placeChosen = placeChosen || p != null;
                    });
                  }
                },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_locating ? l.locating : l.useCurrentLocation,
                  style: context.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w600)),
              Text(l.useMyLocationNote, style: context.type.secondary.copyWith(color: c.ink2)),
            ]),
          ),
        ),
        Pressable(
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => LocationSearchScreen(onPicked: (_) {
              Navigator.of(context).pop();
              setState(() => placeChosen = true);
            }),
          )),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.searchCity, style: context.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w600)),
              Text(l.searchCityNote, style: context.type.secondary.copyWith(color: c.ink2)),
            ]),
          ),
        ),
      ]),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Text(l.chosenPlace(urduUi ? s.place.nameUr : s.place.name),
            style: context.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w600)),
      ),
    ];
  }

  List<Widget> _school(BuildContext context) {
    final l = L.of(context);
    final s = ref.watch(currentSettingsProvider);
    final repo = ref.read(settingsRepositoryProvider);
    final date = ref.watch(todayDateProvider);
    String asr(School school) =>
        fmtTime(const PrayerEngine().compute(s.place, date, PrayerRules.forSchool(school)).window(Prayer.asr).start);
    return [
      _title(context, l.whichSchool, l.whichSchoolNote),
      SettingsGroup(title: l.school, children: [
        for (final school in School.values)
          ChoiceRow(
            label: '${schoolLabel(l, school)} · ${l.asrAt(ltr(asr(school)))}',
            sub: schoolNote(l, school),
            selected: s.school == school,
            onTap: () => repo.set('school', school),
          ),
      ]),
      Note(l.notSureSchool),
    ];
  }

  List<Widget> _jamaat(BuildContext context) {
    final l = L.of(context);
    return [
      _title(context, l.whenIsJamaat, l.whenIsJamaatNote),
      SettingsGroup(title: l.jamaatTimes, children: [
        for (final (p, label, note) in [
          (_JamaatPreset.timetable, l.presetTimetable, l.presetTimetableNote),
          (_JamaatPreset.common, l.presetCommon, l.presetCommonNote),
          (_JamaatPreset.self, l.presetSelf, l.presetSelfNote),
          (_JamaatPreset.home, l.presetHome, l.presetHomeNote),
        ])
          ChoiceRow(
            label: label,
            sub: note,
            selected: preset == p,
            onTap: () async {
              setState(() => preset = p);
              // Choosing the timetable asks for the file at once; backing out keeps the usual pattern.
              if (p == _JamaatPreset.timetable && !await importTimetable(context, ref) && mounted) {
                setState(() => preset = _JamaatPreset.common);
              }
            },
          ),
      ]),
    ];
  }

  List<Widget> _permissions(BuildContext context) {
    final l = L.of(context);
    final status = ref.watch(nativeStatusProvider).value;
    final native = ref.read(nativeApiProvider);
    Widget ask(String title, String why, bool ok, Future<void> Function() act) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(spacing: 12, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: context.type.body.copyWith(color: context.c.ink, fontWeight: FontWeight.w600)),
                Text(why, style: context.type.secondary.copyWith(color: context.c.ink2)),
              ]),
            ),
            StatusRowAction(ok: ok, okLabel: l.allowed, action: l.allow, onAction: () async {
              await act();
              ref.invalidate(nativeStatusProvider);
            }),
          ]),
        );
    return [
      _title(context, l.letAlertsArrive, l.letAlertsNote),
      if (status == null || !status.available)
        Note(l.letAlertsNote)
      else
        SettingsGroup(title: l.permNotifications, children: [
          ask(l.permNotifications, l.whyNotifications, status.notifications,
              () => status.sdk >= 33 ? native.requestNotifications() : native.openSettings('notifications')),
          ask(l.permExactAlarms, l.whyExact, status.exactAlarms, () => native.openSettings('exactAlarms')),
          ask(l.permBattery, l.whyBattery, status.battery, () => native.openSettings('battery')),
          ask(l.permDnd, l.whyDnd, status.dnd, () => native.openSettings('dnd')),
        ]),
    ];
  }
}

class _Button extends StatelessWidget {
  const _Button({required this.label, required this.primary, required this.onTap});

  final String label;
  final bool primary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Pressable(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: primary ? controlAccent(c) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: primary ? null : Border.all(color: c.line),
        ),
        child: Text(label, style: context.type.button.copyWith(color: primary ? onControlAccent(c) : c.ink)),
      ),
    );
  }
}
