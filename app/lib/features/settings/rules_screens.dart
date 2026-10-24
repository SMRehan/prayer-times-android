import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/engine/day_times.dart';
import '../../core/engine/prayer.dart';
import '../../core/engine/rules.dart';
import '../../data/settings_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/format.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/pressable.dart';
import '../shell/simple_screens.dart';

/// One rule in "Rules for each prayer": its field, the prayer it belongs to,
/// its label, its choices and which time it moves.
class RuleSpec {
  const RuleSpec(this.field, this.prayer, this.label, this.options, this.time);

  final String field;
  final Prayer? prayer;
  final String Function(L l) label;

  /// The enum values with their labels, in board order.
  final List<(Enum, String Function(L l))> options;

  /// The time this rule sets, read from a computed day.
  final DateTime? Function(DayTimes d)? time;
}

final ruleSpecs = <RuleSpec>[
  RuleSpec('fajrStart', Prayer.fajr, (l) => l.ruleStartsAt, [
    (FajrStart.method, (l) => l.optDawnMethod),
    (FajrStart.dawn18, (l) => l.optDawn18),
    (FajrStart.dawn15, (l) => l.optDawn15),
    (FajrStart.dawn19_5, (l) => l.optDawn19_5),
  ], (d) => d.window(Prayer.fajr).start),
  RuleSpec('fajrPreferred', Prayer.fajr, (l) => l.rulePreferredUntil, [
    (FajrPreferred.lightSpreads, (l) => l.optLightSpreads),
    (FajrPreferred.none, (l) => l.optNoPreferred),
  ], (d) => d.window(Prayer.fajr).preferredUntil),
  RuleSpec('dhuhrStart', Prayer.dhuhr, (l) => l.ruleStartsAt, [
    (DhuhrStart.transit, (l) => l.optTransit),
    (DhuhrStart.plus3, (l) => l.optPlus3),
    (DhuhrStart.plus5, (l) => l.optPlus5),
  ], (d) => d.window(Prayer.dhuhr).start),
  RuleSpec('dhuhrPreferred', Prayer.dhuhr, (l) => l.rulePreferredUntil, [
    (DhuhrPreferred.firstThird, (l) => l.optDhuhrThird),
    (DhuhrPreferred.firstHalf, (l) => l.optDhuhrHalf),
    (DhuhrPreferred.hourBeforeAsr, (l) => l.optDhuhrHourBeforeAsr),
    (DhuhrPreferred.shafiAsr, (l) => l.optDhuhrShafiAsr),
    (DhuhrPreferred.asrStart, (l) => l.optDhuhrAsrStart),
    (DhuhrPreferred.none, (l) => l.optNoPreferred),
  ], (d) => d.window(Prayer.dhuhr).preferredUntil),
  RuleSpec('asrStart', Prayer.asr, (l) => l.ruleStartsAt, [
    (AsrStart.oneShadow, (l) => l.optOneShadow),
    (AsrStart.twoShadows, (l) => l.optTwoShadows),
  ], (d) => d.window(Prayer.asr).start),
  RuleSpec('asrPreferred', Prayer.asr, (l) => l.rulePreferredUntil, [
    (AsrPreferred.sunYellow, (l) => l.optSunYellow),
    (AsrPreferred.shadowTwice, (l) => l.optShadowTwice),
    (AsrPreferred.none, (l) => l.optNoPreferred),
  ], (d) => d.window(Prayer.asr).preferredUntil),
  RuleSpec('maghribStart', Prayer.maghrib, (l) => l.ruleStartsAt, [
    (MaghribStart.sunset, (l) => l.optSunset),
    (MaghribStart.easternRedness, (l) => l.optEasternRedness),
  ], (d) => d.window(Prayer.maghrib).start),
  RuleSpec('maghribPreferred', Prayer.maghrib, (l) => l.rulePreferredUntil, [
    (MaghribPreferred.starsAppear, (l) => l.optStarsAppear),
    (MaghribPreferred.shortWindow, (l) => l.optShortWindow),
    (MaghribPreferred.ishaStarts, (l) => l.optIshaStarts),
    (MaghribPreferred.none, (l) => l.optNoPreferred),
  ], (d) => d.window(Prayer.maghrib).preferredUntil),
  RuleSpec('maghribEnd', Prayer.maghrib, (l) => l.ruleEndsAt, [
    (MaghribEnd.ishaStarts, (l) => l.optIshaStarts),
    (MaghribEnd.redTwilight15, (l) => l.optRed15),
    (MaghribEnd.redTwilight12, (l) => l.optRed12),
    (MaghribEnd.islamicMidnight, (l) => l.optMidnight),
  ], (d) => d.window(Prayer.maghrib).end),
  RuleSpec('ishaStart', Prayer.isha, (l) => l.ruleStartsAt, [
    (IshaStart.method, (l) => l.optDuskMethod),
    (IshaStart.dusk18, (l) => l.optDusk18),
    (IshaStart.dusk17, (l) => l.optDusk17),
    (IshaStart.dusk15, (l) => l.optDusk15),
    (IshaStart.after90, (l) => l.optIsha90),
  ], (d) => d.window(Prayer.isha).start),
  RuleSpec('ishaPreferred', Prayer.isha, (l) => l.rulePreferredUntil, [
    (IshaPreferred.islamicMidnight, (l) => l.optMidnight),
    (IshaPreferred.firstThird, (l) => l.optFirstThird),
    (IshaPreferred.none, (l) => l.optNoPreferred),
  ], (d) => d.window(Prayer.isha).preferredUntil),
  RuleSpec('ishaEnd', Prayer.isha, (l) => l.ruleEndsAt, [
    (IshaEnd.islamicMidnight, (l) => l.optMidnight),
    (IshaEnd.fajr, (l) => l.optFajr),
  ], (d) => d.window(Prayer.isha).end),
];

String schoolNote(L l, School s) => switch (s) {
      School.hanafi => l.schoolNoteHanafi,
      School.shafii => l.schoolNoteShafii,
      School.maliki => l.schoolNoteMaliki,
      School.hanbali => l.schoolNoteHanbali,
      School.jafari => l.schoolNoteJafari,
    };

/// Today's times computed with [overrides] on top of the school.
DayTimes _preview(WidgetRef ref, AppSettings s, Map<String, Object?> overrides) => const PrayerEngine().compute(
      s.place,
      ref.read(todayDateProvider),
      PrayerRules.forSchool(s.school).withOverrides(overrides),
    );

String _optionLabel(L l, RuleSpec spec, Object value) =>
    spec.options.firstWhere((o) => o.$1 == value, orElse: () => spec.options.first).$2(l);

/// Prayer time rules (Calculation board): school, today's preview, lateness,
/// method and a link to the rules for each prayer.
class PrayerTimeRulesScreen extends ConsumerWidget {
  const PrayerTimeRulesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final c = context.c;
    final s = ref.watch(currentSettingsProvider);
    final repo = ref.read(settingsRepositoryProvider);
    final rules = s.rules;
    final today = ref.watch(dayTimesProvider(ref.watch(todayDateProvider)));
    final urduUi = Localizations.localeOf(context).languageCode == 'ur';
    void override(String field, Enum value) {
      final next = {...s.ruleOverrides};
      if (PrayerRules.forSchool(s.school).valueOf(field) == value) {
        next.remove(field);
      } else {
        next[field] = value.name;
      }
      repo.set('rules', next);
    }

    final changed = s.ruleOverrides.keys.where((k) => ruleSpecs.any((r) => r.field == k)).length;
    final preview = [
      for (final f in ['asrStart', 'asrPreferred', 'maghribEnd', 'ishaPreferred', 'ishaEnd'])
        ruleSpecs.firstWhere((r) => r.field == f),
    ];

    return PageScaffold(title: l.prayerTimeRules, back: true, children: [
      SettingsGroup(title: l.schoolSetsEvery, children: [
        for (final school in School.values)
          ChoiceRow(
            label: schoolLabel(l, school),
            sub: schoolNote(l, school),
            selected: s.school == school,
            onTap: () => repo.set('school', school),
          ),
      ]),
      SettingsGroup(title: l.todayWith(urduUi ? s.place.nameUr : s.place.name, schoolLabel(l, s.school)), children: [
        for (final r in preview)
          _RuleLine(
            label: '${PrayerNames.en(r.prayer!.key, friday: false)}: ${r.label(l).toLowerCase()}',
            value: _optionLabel(l, r, rules.valueOf(r.field)),
            time: r.time!(today),
          ),
      ]),
      SettingsGroup(title: l.lateAfterLabel, children: [
        ChoiceRow(
          label: l.lateEndOfTime,
          selected: rules.lateAfter == LateAfter.endOfTime,
          onTap: () => override('lateAfter', LateAfter.endOfTime),
        ),
        ChoiceRow(
          label: l.lateEndOfPreferred,
          selected: rules.lateAfter == LateAfter.endOfPreferred,
          onTap: () => override('lateAfter', LateAfter.endOfPreferred),
        ),
        if (rules.lateAfter == LateAfter.endOfTime) Note(l.lateWarn),
      ]),
      SettingsGroup(title: l.methodLabel, children: [
        for (final m in Method.values)
          ChoiceRow(
            label: methodLabel(l, m),
            sub: methodAngles(l, m),
            selected: rules.method == m,
            onTap: () => override('method', m),
          ),
      ]),
      SettingsGroup(title: l.rulesEachPrayer, children: [
        LinkRow(
          label: l.rulesEachPrayer,
          value: changed == 0 ? l.allOnDefault : l.nChanged('$changed'),
          onTap: () => context.push('/more/rules/each'),
        ),
      ]),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Text(l.rulesPhaseNote, style: context.type.secondary.copyWith(color: c.ink2)),
      ),
    ]);
  }
}

class _RuleLine extends StatelessWidget {
  const _RuleLine({required this.label, required this.value, required this.time});

  final String label;
  final String value;
  final DateTime? time;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(spacing: 12, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: context.type.body.copyWith(color: c.ink)),
            Text(value, style: context.type.secondary.copyWith(color: c.ink2)),
          ]),
        ),
        if (time != null) Text(ltr(fmtTime(time!)), style: context.type.time.copyWith(color: c.ink, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

/// Rules for each prayer (PrayerRules board): every rule with School or
/// Changed, opening its choices with today's time for each.
class PrayerRulesScreen extends ConsumerWidget {
  const PrayerRulesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final s = ref.watch(currentSettingsProvider);
    final today = ref.watch(dayTimesProvider(ref.watch(todayDateProvider)));
    final rules = s.rules;
    final urdu = s.urduInterface || s.names == PrayerNameScript.arabic;

    return PageScaffold(title: l.rulesEachPrayer, back: true, children: [
      Note(l.rulesIntro(schoolLabel(l, s.school))),
      for (final p in Prayer.values)
        SettingsGroup(
          title: urdu ? PrayerNames.ar(p.key, friday: false) : PrayerNames.en(p.key, friday: false),
          children: [
            for (final r in ruleSpecs.where((r) => r.prayer == p))
              _RuleRow(
                label: r.label(l),
                value: _optionLabel(l, r, rules.valueOf(r.field)),
                changed: s.ruleOverrides.containsKey(r.field),
                time: r.time!(today),
                onTap: () => _pick(context, ref, r),
              ),
            if (p == Prayer.fajr) _FixedRow(label: l.ruleEndsAt, value: l.ruleFajrEndsSunrise, time: today.window(p).end),
            if (p == Prayer.dhuhr) _FixedRow(label: l.ruleEndsAt, value: l.ruleDhuhrEndsAsr, time: today.window(p).end),
            if (p == Prayer.asr) _FixedRow(label: l.ruleEndsAt, value: l.ruleAsrEndsSunset, time: today.window(p).end),
          ],
        ),
    ]);
  }

  Future<void> _pick(BuildContext context, WidgetRef ref, RuleSpec r) async {
    final l = L.of(context);
    final s = ref.read(currentSettingsProvider);
    final school = PrayerRules.forSchool(s.school);
    final def = school.valueOf(r.field) as Enum;
    final current = s.rules.valueOf(r.field);
    final picked = await showModalBottomSheet<Enum>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: context.c.surface,
      builder: (sheet) {
        final c = sheet.c;
        // School default first, then the other choices in board order.
        final ordered = [
          r.options.firstWhere((o) => o.$1 == def),
          ...r.options.where((o) => o.$1 != def),
        ];
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(0, 0, 0, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                '${PrayerNames.en(r.prayer!.key, friday: false)}: ${r.label(l).toLowerCase()}',
                style: sheet.type.title.copyWith(color: c.ink),
              ),
            ),
            for (final (value, label) in ordered)
              () {
                final t = r.time!(_preview(ref, s, {...s.ruleOverrides, r.field: value.name}));
                final text = value == def ? l.schoolDefault(label(l)) : label(l);
                return ChoiceRow(
                  label: t == null ? text : '$text · ${ltr(fmtTime(t))}',
                  selected: current == value,
                  onTap: () => Navigator.of(sheet).pop(value),
                );
              }(),
          ]),
        );
      },
    );
    if (picked == null) return;
    final next = {...s.ruleOverrides};
    if (picked == def) {
      next.remove(r.field);
    } else {
      next[r.field] = picked.name;
    }
    await ref.read(settingsRepositoryProvider).set('rules', next);
  }
}

class _RuleRow extends StatelessWidget {
  const _RuleRow({required this.label, required this.value, required this.changed, required this.time, required this.onTap});

  final String label;
  final String value;
  final bool changed;
  final DateTime? time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = L.of(context);
    return Pressable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(spacing: 12, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(spacing: 8, children: [
                Text(label, style: context.type.body.copyWith(color: c.ink)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                  decoration: BoxDecoration(
                    color: changed ? c.signal : c.sunken,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(changed ? l.tagChanged : l.tagSchool,
                      style: context.type.caption.copyWith(color: changed ? c.onSignal : c.ink2)),
                ),
              ]),
              Text(value, style: context.type.secondary.copyWith(color: c.ink2)),
            ]),
          ),
          if (time != null) Text(ltr(fmtTime(time!)), style: context.type.time.copyWith(color: c.ink)),
        ]),
      ),
    );
  }
}

class _FixedRow extends StatelessWidget {
  const _FixedRow({required this.label, required this.value, required this.time});

  final String label;
  final String value;
  final DateTime time;

  @override
  Widget build(BuildContext context) => _RuleLine(label: label, value: value, time: time);
}

String methodLabel(L l, Method m) => switch (m) {
      Method.karachi => l.methodKarachi,
      Method.jafari => l.methodJafari,
      Method.muslimWorldLeague => l.methodMwl,
      Method.egyptian => l.methodEgyptian,
      Method.ummAlQura => l.methodUmmAlQura,
      Method.dubai => l.methodDubai,
      Method.moonsightingCommittee => l.methodMoonsighting,
      Method.northAmerica => l.methodIsna,
      Method.kuwait => l.methodKuwait,
      Method.qatar => l.methodQatar,
      Method.singapore => l.methodSingapore,
      Method.tehran => l.methodTehran,
      Method.turkey => l.methodTurkey,
    };

/// "Fajr 18°, Isha 17°" or "Fajr 18.5°, Isha 90 min after sunset".
String methodAngles(L l, Method m) {
  String deg(double d) => d == d.roundToDouble() ? '${d.round()}' : '$d';
  final isha = m.ishaMinutes != null ? l.ishaAfterSunset('${m.ishaMinutes}') : l.ishaAngle(deg(m.ishaAngle));
  return '${l.fajrAngle(deg(m.fajrAngle))}, $isha';
}
