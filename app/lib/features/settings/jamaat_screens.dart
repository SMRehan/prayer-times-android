import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/engine/day_times.dart';
import '../../core/engine/jamaat.dart';
import '../../core/engine/prayer.dart';
import '../../core/jamaat/timetable.dart';
import '../../core/tracker/tracker.dart';
import '../../data/settings_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/format.dart';
import '../../ui/icons.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/pressable.dart';
import '../../ui/widgets/settings_rows.dart';
import '../alerts/alert_controller.dart';
import '../shell/simple_screens.dart';
import 'formula_docs.dart';
import '../../ui/haptic.dart';

/// `1:30 PM` for a wall-clock time.
String fmtClock(ClockTime t) => fmtTime(DateTime(2000, 1, 1, t.hour, t.minute));

/// One line describing a rule, as on the Jamaat board.
String describeRule(L l, Prayer p, JamaatRule? r) {
  if (r == null) return l.noJamaat;
  return switch (r.base) {
    FixedTime(:final time) => l.ruleFixedAt(ltr(fmtClock(time))),
    AfterStart(:final minutes) => l.ruleAfterStart('$minutes'),
    BeforeEnd(:final minutes) => p == Prayer.fajr ? l.ruleBeforeSunrise('$minutes') : l.ruleBeforeEnd('$minutes'),
    Weekly(:final minutes) => l.ruleWeekly('$minutes'),
    AfterJamaatOf(:final minutes) => l.ruleAfterJamaatOf('$minutes', p == Prayer.asr ? PrayerNames.en(TimeKey.dhuhr) : PrayerNames.en(TimeKey.maghrib)),
    Expression(:final source) => source,
  };
}

/// Rounding and limits in one line.
String describeLimits(L l, JamaatRule? r) {
  if (r == null) return '';
  final parts = <String>[
    // A formula rounds as it says; a fixed time does not round.
    if (r.base is! FixedTime && r.base is! Expression)
      r.rounding.step == 0
          ? l.noRounding
          : switch (r.rounding.mode) {
              RoundingMode.down => l.roundedDown('${r.rounding.step}'),
              RoundingMode.up => l.roundedUp('${r.rounding.step}'),
              RoundingMode.nearest => l.roundedNearest('${r.rounding.step}'),
            },
    if (r.minAfterStart > 0) l.atLeastAfter('${r.minAfterStart}'),
  ];
  return parts.join('; ');
}

bool _urdu(AppSettings s) => s.urduInterface || s.names == PrayerNameScript.arabic;

String _name(Prayer p, AppSettings s, {bool friday = false}) =>
    _urdu(s) ? PrayerNames.ar(p.key, friday: friday) : PrayerNames.en(p.key, friday: friday);

/// Jamaat times (Jamaat board): the masjid, each prayer's rule and today's time.
class JamaatScreen extends ConsumerWidget {
  const JamaatScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final s = ref.watch(currentSettingsProvider);
    final today = ref.watch(todayDateProvider);
    final day = ref.watch(dayTimesProvider(today));
    final resolver = ref.watch(jamaatResolverProvider);
    final j = s.jamaat.jumuah;

    Widget row(String name, String rule, String limits, String? time, VoidCallback onTap) => LinkRowCustom(
          onTap: onTap,
          semanticLabel: [name, rule, limits, ?time].where((x) => x.isNotEmpty).join('. '),
          child: Row(spacing: 12, children: [
            SizedBox(width: 56, child: PrayerNameLabel(name, urdu: _urdu(s))),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(rule, style: context.type.body.copyWith(color: context.c.ink)),
                if (limits.isNotEmpty) Text(limits, style: context.type.secondary.copyWith(color: context.c.ink2)),
              ]),
            ),
            if (time != null)
              Text(ltr(time), style: context.type.time.copyWith(color: context.c.ink, fontWeight: FontWeight.w600)),
          ]),
        );

    // Today's time for a prayer on a weekday, so Friday shows Dhuhr's rule.
    String? todayTime(Prayer p) {
      if (p == Prayer.dhuhr && today.isFriday && j != null) {
        final notFriday = JamaatResolver(s.jamaat.withJumuah(null), (d) => ref.read(dayTimesProvider(d)));
        return notFriday.jamaat(day, p)?.let(fmtTime);
      }
      return resolver.jamaat(day, p)?.let(fmtTime);
    }

    return PageScaffold(title: l.jamaatTimes, back: true, children: [
      SettingsGroup(title: l.masjidName, children: [
        _MasjidField(initial: s.jamaat.masjid ?? '', onSaved: (v) {
          ref.read(settingsRepositoryProvider).set('jamaat', s.jamaat.withMasjid(v.trim().isEmpty ? null : v.trim()));
        }),
      ]),
      SettingsGroup(title: l.eachPrayer, children: [
        for (final p in Prayer.values) ...[
          row(_name(p, s), describeRule(l, p, s.jamaat.rules[p]), describeLimits(l, s.jamaat.rules[p]), todayTime(p),
              () => context.push('/more/jamaat/${p.name}')),
          if (p == Prayer.dhuhr)
            row(
              _name(p, s, friday: true),
              j == null
                  ? l.jumuahSameAsDhuhr
                  : l.jumuahRule(ltr(fmtClock(j.khutbah)), j.jamaats.map((t) => ltr(fmtClock(t))).join(', ')),
              '',
              j == null ? null : fmtClock(j.jamaats.first),
              () => context.push('/more/jamaat/jumuah'),
            ),
        ],
      ]),
      SettingsGroup(title: l.masjidTimetableTitle, children: [
        _TimetableRows(schedule: s.jamaat),
      ]),
      SettingsGroup(title: l.exceptionsTitle, children: [
        for (final (i, e) in s.jamaat.exceptions.indexed)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 4, 8),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(l.exceptionLine(_name(e.prayer, s), ltr(fmtClock(e.time))),
                      style: context.type.body.copyWith(color: context.c.ink, fontWeight: FontWeight.w600)),
                  Text(
                    e.from == e.to
                        ? l.oneDay(fmtDayShort(e.from, Localizations.localeOf(context).languageCode))
                        : l.rangeTo(
                            fmtDayShort(e.from, Localizations.localeOf(context).languageCode),
                            fmtDayShort(e.to, Localizations.localeOf(context).languageCode),
                          ),
                    style: context.type.secondary.copyWith(color: context.c.ink2),
                  ),
                ]),
              ),
              Pressable(
                semanticLabel: l.removeException,
                onTap: () => ref.read(settingsRepositoryProvider).set(
                      'jamaat',
                      s.jamaat.withExceptions([...s.jamaat.exceptions]..removeAt(i)),
                    ),
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: Center(child: Text('×', style: context.type.title.copyWith(color: context.c.ink2))),
                ),
              ),
            ]),
          ),
        LinkRow(label: l.addException, onTap: () => context.push('/more/jamaat/exception')),
      ]),
      Note(l.jamaatIntro),
    ]);
  }
}

/// A new exception: which prayer, which days, what time.
class JamaatExceptionScreen extends ConsumerStatefulWidget {
  const JamaatExceptionScreen({super.key});

  @override
  ConsumerState<JamaatExceptionScreen> createState() => _JamaatExceptionState();
}

class _JamaatExceptionState extends ConsumerState<JamaatExceptionScreen> {
  Prayer prayer = Prayer.isha;
  late CivilDate from = ref.read(todayDateProvider);
  late CivilDate to = from;
  ClockTime time = const ClockTime(20, 30);

  Future<CivilDate?> _pickDate(CivilDate initial) async {
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime(initial.year, initial.month, initial.day),
      firstDate: DateTime(initial.year - 1),
      lastDate: DateTime(initial.year + 2),
    );
    return d == null ? null : CivilDate.of(d);
  }

  /// The next Ramadan in the user's Hijri calendar, or this one if it is on.
  ({CivilDate first, CivilDate last, int year})? _ramadan() {
    final cal = ref.read(hijriProvider);
    var d = ref.read(todayDateProvider);
    for (var i = 0; i < 400; i++, d = d.addDays(1)) {
      final h = cal.of(d);
      if (h.month == 9) {
        final m = hijriMonthOf(d, cal);
        return (first: m.first, last: m.last, year: h.year);
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final c = context.c;
    final s = ref.watch(currentSettingsProvider);
    final locale = Localizations.localeOf(context).languageCode;
    final ramadan = _ramadan();

    return PageScaffold(title: l.newException, back: true, children: [
      SettingsGroup(title: l.prayerLabel, children: [
        for (final p in Prayer.values)
          ChoiceRow(label: _name(p, s), selected: prayer == p, onTap: () => setState(() => prayer = p)),
      ]),
      SettingsGroup(title: l.timeLabel, children: [
        LinkRow(
          label: l.fromDay,
          value: fmtDayShort(from, locale),
          onTap: () async {
            final d = await _pickDate(from);
            if (d == null) return;
            setState(() {
              from = d;
              if (to.compareTo(d) < 0) to = d;
            });
          },
        ),
        LinkRow(
          label: l.toDay,
          value: fmtDayShort(to, locale),
          onTap: () async {
            final d = await _pickDate(to);
            if (d != null && d.compareTo(from) >= 0) setState(() => to = d);
          },
        ),
        if (ramadan != null)
          LinkRow(
            label: l.wholeRamadan('${ramadan.year}'),
            value: l.rangeTo(fmtDayShort(ramadan.first, locale), fmtDayShort(ramadan.last, locale)),
            onTap: () => setState(() {
              from = ramadan.first;
              to = ramadan.last;
            }),
          ),
        LinkRow(
          label: l.jamaat,
          value: ltr(fmtClock(time)),
          onTap: () async {
            final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: time.hour, minute: time.minute));
            if (t != null) setState(() => time = ClockTime(t.hour, t.minute));
          },
        ),
      ]),
      Pressable(
        onTap: () async {
          final e = JamaatException(prayer: prayer, from: from, to: to, time: time);
          await ref.read(settingsRepositoryProvider).set('jamaat', s.jamaat.withExceptions([...s.jamaat.exceptions, e]));
          if (context.mounted) context.pop();
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: controlAccent(c), borderRadius: BorderRadius.circular(16)),
          child: Text(l.saveException, style: context.type.button.copyWith(color: onControlAccent(c))),
        ),
      ),
    ]);
  }
}

extension _Let<T> on T {
  R let<R>(R Function(T) f) => f(this);
}

class _MasjidField extends StatefulWidget {
  const _MasjidField({required this.initial, required this.onSaved});

  final String initial;
  final ValueChanged<String> onSaved;

  @override
  State<_MasjidField> createState() => _MasjidFieldState();
}

class _MasjidFieldState extends State<_MasjidField> {
  late final _ctl = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: TextField(
        controller: _ctl,
        style: context.type.body.copyWith(color: c.ink),
        cursorColor: c.ink,
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: L.of(context).masjidNameHint,
          hintStyle: context.type.body.copyWith(color: c.ink2),
        ),
        textInputAction: TextInputAction.done,
        onSubmitted: widget.onSaved,
        onTapOutside: (_) {
          FocusScope.of(context).unfocus();
          widget.onSaved(_ctl.text);
        },
      ),
    );
  }
}

enum _Kind { fixed, after, before, weekly, none, combined, expression }

/// One prayer's jamaat rule (JamaatEdit board), with the next 14 days.
class JamaatEditScreen extends ConsumerStatefulWidget {
  const JamaatEditScreen({super.key, required this.prayer});

  final Prayer prayer;

  @override
  ConsumerState<JamaatEditScreen> createState() => _JamaatEditState();
}

class _JamaatEditState extends ConsumerState<JamaatEditScreen> {
  late _Kind kind;
  late ClockTime fixed;
  late int minutes;
  late Rounding rounding;
  ClockTime? notBefore;
  ClockTime? notAfter;
  late int minAfter;
  final _exprCtl = TextEditingController();
  bool _errBuzzed = false;

  @override
  void dispose() {
    _exprCtl.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    final r = ref.read(currentSettingsProvider).jamaat.rules[widget.prayer];
    kind = switch (r?.base) {
      FixedTime() => _Kind.fixed,
      AfterStart() => _Kind.after,
      BeforeEnd() => _Kind.before,
      Weekly() => _Kind.weekly,
      AfterJamaatOf() => _Kind.combined,
      Expression() => _Kind.expression,
      null => _Kind.none,
    };
    _exprCtl.text = switch (r?.base) { Expression(:final source) => source, _ => 'ceil(start, 15) + 15' };
    fixed = switch (r?.base) { FixedTime(:final time) => time, _ => const ClockTime(13, 30) };
    minutes = switch (r?.base) {
      AfterStart(:final minutes) || BeforeEnd(:final minutes) || Weekly(:final minutes) || AfterJamaatOf(:final minutes) => minutes,
      _ => 15,
    };
    rounding = r?.rounding ?? Rounding.none;
    notBefore = r?.notBefore;
    notAfter = r?.notAfter;
    minAfter = r?.minAfterStart ?? 0;
  }

  JamaatRule? get draft {
    final JamaatBase base;
    switch (kind) {
      case _Kind.none:
        return null;
      case _Kind.fixed:
        base = FixedTime(fixed);
      case _Kind.after:
        base = AfterStart(minutes);
      case _Kind.before:
        base = BeforeEnd(minutes);
      case _Kind.weekly:
        base = Weekly(minutes);
      case _Kind.combined:
        base = AfterJamaatOf(minutes);
      case _Kind.expression:
        base = Expression(_exprCtl.text.trim());
    }
    return JamaatRule(base, rounding: rounding, notBefore: notBefore, notAfter: notAfter, minAfterStart: minAfter);
  }

  Future<ClockTime?> _pickTime(ClockTime initial) async {
    final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: initial.hour, minute: initial.minute));
    return t == null ? null : ClockTime(t.hour, t.minute);
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final c = context.c;
    final s = ref.watch(currentSettingsProvider);
    final p = widget.prayer;
    final name = _name(p, s);
    final today = ref.watch(todayDateProvider);
    final locale = Localizations.localeOf(context).languageCode;
    final schedule = s.jamaat.withRule(p, draft).withJumuah(null);
    final resolver = JamaatResolver(schedule, (d) => ref.read(dayTimesProvider(d)));

    final earlierName = AfterJamaatOf.earlier(p) == null ? '' : _name(AfterJamaatOf.earlier(p)!, s);
    final kinds = [
      (_Kind.fixed, l.kindFixed, l.kindFixedNote),
      (_Kind.after, l.kindAfter, l.kindAfterNote),
      (_Kind.before, l.kindBefore, l.kindBeforeNote),
      (_Kind.weekly, l.kindWeekly, l.kindWeeklyNote),
      (_Kind.expression, l.kindExpression, l.kindExpressionNote),
      // Combined prayers: Asr after Dhuhr's jamaat, Isha after Maghrib's.
      if (AfterJamaatOf.earlier(p) != null) (_Kind.combined, l.kindCombined, l.kindCombinedNote(earlierName)),
      (_Kind.none, l.kindNone, l.kindNoneNote),
    ];
    final rounds = [
      (0, RoundingMode.nearest, l.roundOff),
      (5, RoundingMode.down, '${l.roundDown} 5'),
      (5, RoundingMode.nearest, '${l.roundNearest} 5'),
      (5, RoundingMode.up, '${l.roundUp} 5'),
      (15, RoundingMode.down, '${l.roundDown} 15'),
      (15, RoundingMode.nearest, '${l.roundNearest} 15'),
      (15, RoundingMode.up, '${l.roundUp} 15'),
    ];

    final days = <(CivilDate, DateTime?)>[
      for (var i = 0; i < 14; i++)
        () {
          final d = today.addDays(i);
          return (d, resolver.jamaat(ref.read(dayTimesProvider(d)), p));
        }(),
    ];

    return PageScaffold(title: l.jamaatRuleTitle(name), back: true, children: [
      SettingsGroup(title: l.howMasjidSets, children: [
        for (final (k, label, note) in kinds)
          ChoiceRow(label: label, sub: note, selected: kind == k, onTap: () => setState(() => kind = k)),
      ]),
      if (kind == _Kind.fixed)
        SettingsGroup(title: l.timeLabel, children: [
          LinkRow(
            label: l.timeLabel,
            value: ltr(fmtClock(fixed)),
            onTap: () async {
              final t = await _pickTime(fixed);
              if (t != null) setState(() => fixed = t);
            },
          ),
        ]),
      if (kind == _Kind.expression)
        SettingsGroup(title: l.exprFormula, children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 16, end: 4, top: 4, bottom: 4),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: TextField(
              controller: _exprCtl,
              onChanged: (_) => setState(() {}),
              minLines: 1,
              maxLines: 4,
              maxLength: Expression.maxLength,
              autocorrect: false,
              enableSuggestions: false,
              textDirection: TextDirection.ltr,
              style: context.type.time.copyWith(color: c.ink),
              decoration: InputDecoration(
                hintText: l.exprHint,
                hintStyle: context.type.time.copyWith(color: c.ink2),
                border: InputBorder.none,
                counterText: '',
              ),
            )),
              Pressable(
                semanticLabel: l.fdTitle,
                onTap: () async {
                  final picked = await showFormulaDocs(context);
                  if (picked != null) setState(() => _exprCtl.text = picked);
                },
                child: Center(child: StrokeIcon(AppIcons.info, color: c.ink2, size: 22)),
              ),
            ]),
          ),
          () {
            final text = _exprCtl.text.trim();
            final err = text.isEmpty
                ? RuleExpressionHint.empty
                : resolver.expressionError(ref.read(dayTimesProvider(today)), p, text);
            // A buzz when a formula stops working (once, not on every key).
            final broken = err != null && err != RuleExpressionHint.empty;
            if (broken && !_errBuzzed) {
              WidgetsBinding.instance.addPostFrameCallback((_) => Haptic.error());
            }
            _errBuzzed = broken;
            if (err == null) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Text(err == RuleExpressionHint.empty ? l.exprNoTime : err,
                  textDirection: TextDirection.ltr, style: context.type.secondary.copyWith(color: c.danger)),
            );
          }(),
        ]),
      if (kind == _Kind.combined)
        SettingsGroup(title: l.minutesLabel, children: [
          StepperRow(
            label: l.minutesLabel,
            note: l.ruleAfterJamaatOf('$minutes', earlierName),
            value: minutes,
            min: 0,
            max: 120,
            step: 5,
            lessLabel: l.decrease,
            moreLabel: l.increase,
            onChanged: (v) => setState(() => minutes = v),
          ),
        ]),
      if (kind == _Kind.after || kind == _Kind.before || kind == _Kind.weekly) ...[
        SettingsGroup(title: l.minutesLabel, children: [
          StepperRow(
            label: l.minutesLabel,
            note: switch (kind) {
              _Kind.after => l.ruleAfterStart('$minutes'),
              _Kind.before => p == Prayer.fajr ? l.ruleBeforeSunrise('$minutes') : l.ruleBeforeEnd('$minutes'),
              _ => l.ruleWeekly('$minutes'),
            },
            value: minutes,
            min: 0,
            max: 180,
            step: 5,
            lessLabel: l.decrease,
            moreLabel: l.increase,
            onChanged: (v) => setState(() => minutes = v),
          ),
        ]),
        SettingsGroup(title: l.roundResult, children: [
          for (final (step, mode, label) in rounds)
            ChoiceRow(
              label: label,
              selected: rounding.step == step && (step == 0 || rounding.mode == mode),
              onTap: () => setState(() => rounding = step == 0 ? Rounding.none : Rounding(step, mode)),
            ),
        ]),
      ],
      if (kind != _Kind.none) ...[
        SettingsGroup(title: l.limits, children: [
          _OptionalTimeRow(
            label: l.neverBefore,
            value: notBefore,
            onPick: () async {
              final t = await _pickTime(notBefore ?? fixed);
              if (t != null) setState(() => notBefore = t);
            },
            onClear: () => setState(() => notBefore = null),
          ),
          _OptionalTimeRow(
            label: l.neverAfter,
            value: notAfter,
            onPick: () async {
              final t = await _pickTime(notAfter ?? fixed);
              if (t != null) setState(() => notAfter = t);
            },
            onClear: () => setState(() => notAfter = null),
          ),
          StepperRow(
            label: l.minAfterAdhan,
            note: l.minAfterAdhanNote('$minAfter'),
            value: minAfter,
            min: 0,
            max: 60,
            step: 5,
            lessLabel: l.decrease,
            moreLabel: l.increase,
            onChanged: (v) => setState(() => minAfter = v),
          ),
        ]),
        SettingsGroup(title: l.next14Days, children: [
          for (var i = 0; i < days.length; i++)
            () {
              final (d, t) = days[i];
              final changed = i > 0 && days[i - 1].$2 != null && t != null &&
                  (days[i - 1].$2!.hour * 60 + days[i - 1].$2!.minute) != (t.hour * 60 + t.minute);
              return Container(
                color: changed ? c.lateFill : null,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(children: [
                  Expanded(child: Text(fmtDayShort(d, locale), style: context.type.body.copyWith(color: c.ink))),
                  if (changed)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 12),
                      child: Text(l.changesTag, style: context.type.caption.copyWith(color: c.ink2)),
                    ),
                  Text(t == null ? '—' : ltr(fmtTime(t)), style: context.type.time.copyWith(color: c.ink)),
                ]),
              );
            }(),
        ]),
      ],
      if (s.jamaat.timetable != null) Note(l.timetableWins),
      Pressable(
        onTap: () async {
          await ref.read(settingsRepositoryProvider).set('jamaat', s.jamaat.withRule(p, draft));
          if (context.mounted) context.pop();
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: controlAccent(c), borderRadius: BorderRadius.circular(16)),
          child: Text(l.saveRule(name), style: context.type.button.copyWith(color: onControlAccent(c))),
        ),
      ),
    ]);
  }
}

/// A marker for an empty formula, so it is told from a formula's own errors.
abstract final class RuleExpressionHint {
  static const empty = '\u0000empty';
}

class _OptionalTimeRow extends StatelessWidget {
  const _OptionalTimeRow({required this.label, required this.value, required this.onPick, required this.onClear});

  final String label;
  final ClockTime? value;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final c = context.c;
    return Pressable(
      onTap: onPick,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(spacing: 12, children: [
          Expanded(child: Text(label, style: context.type.body.copyWith(color: c.ink))),
          Text(value == null ? l.roundOff : ltr(fmtClock(value!)),
              style: context.type.body.copyWith(color: value == null ? c.ink2 : c.ink, fontWeight: FontWeight.w600)),
          if (value != null)
            Pressable(
              onTap: onClear,
              semanticLabel: '${l.removeLabel} $label',
              child: SizedBox(width: 32, height: 32, child: Center(child: Text('×', style: context.type.title.copyWith(color: c.ink2)))),
            ),
        ]),
      ),
    );
  }
}

/// Jumu'ah: the khutbah and up to three jamaats, or the same as Dhuhr.
class JumuahEditScreen extends ConsumerStatefulWidget {
  const JumuahEditScreen({super.key});

  @override
  ConsumerState<JumuahEditScreen> createState() => _JumuahEditState();
}

class _JumuahEditState extends ConsumerState<JumuahEditScreen> {
  late bool own;
  late ClockTime khutbah;
  late List<ClockTime> jamaats;

  @override
  void initState() {
    super.initState();
    final j = ref.read(currentSettingsProvider).jamaat.jumuah;
    own = j != null;
    khutbah = j?.khutbah ?? const ClockTime(13, 15);
    jamaats = [...?j?.jamaats];
    if (jamaats.isEmpty) jamaats = [const ClockTime(13, 30)];
  }

  Future<ClockTime?> _pick(ClockTime t) async {
    final r = await showTimePicker(context: context, initialTime: TimeOfDay(hour: t.hour, minute: t.minute));
    return r == null ? null : ClockTime(r.hour, r.minute);
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final c = context.c;
    final s = ref.watch(currentSettingsProvider);
    final name = _name(Prayer.dhuhr, s, friday: true);
    return PageScaffold(title: l.jamaatRuleTitle(name), back: true, children: [
      SettingsGroup(title: l.howMasjidSets, children: [
        SwitchRow(label: l.jumuahHasOwn, value: own, onChanged: (v) => setState(() => own = v)),
      ]),
      if (own)
        SettingsGroup(title: l.timeLabel, children: [
          LinkRow(
            label: l.khutbah,
            value: ltr(fmtClock(khutbah)),
            onTap: () async {
              final t = await _pick(khutbah);
              if (t != null) setState(() => khutbah = t);
            },
          ),
          for (var i = 0; i < jamaats.length; i++)
            _OptionalTimeRow(
              label: l.jamaatN('${i + 1}'),
              value: jamaats[i],
              onPick: () async {
                final t = await _pick(jamaats[i]);
                if (t != null) setState(() => jamaats[i] = t);
              },
              onClear: jamaats.length == 1 ? () {} : () => setState(() => jamaats.removeAt(i)),
            ),
          if (jamaats.length < 3)
            LinkRow(
              label: l.addJamaat,
              onTap: () async {
                final t = await _pick(ClockTime((jamaats.last.hour + 1).clamp(0, 23), jamaats.last.minute));
                if (t != null) setState(() => jamaats = [...jamaats, t]..sort((a, b) => a.minutes.compareTo(b.minutes)));
              },
            ),
        ]),
      Pressable(
        onTap: () async {
          final rule = own ? JumuahRule(khutbah: khutbah, jamaats: jamaats) : null;
          await ref.read(settingsRepositoryProvider).set('jamaat', s.jamaat.withJumuah(rule));
          if (context.mounted) context.pop();
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: controlAccent(c), borderRadius: BorderRadius.circular(16)),
          child: Text(l.saveRule(name), style: context.type.button.copyWith(color: onControlAccent(c))),
        ),
      ),
    ]);
  }
}

/// Import, replace or remove the masjid's timetable (Jamaat board).
class _TimetableRows extends ConsumerWidget {
  const _TimetableRows({required this.schedule});

  final JamaatSchedule schedule;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final c = context.c;
    final locale = Localizations.localeOf(context).languageCode;
    final t = schedule.timetable;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (t != null && !t.isEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Text(
            l.timetableImported(
              t.importedAt == null ? '' : fmtDayShort(CivilDate.of(t.importedAt!), locale),
              fmtDayShort(t.first!, locale),
              fmtDayShort(t.last!, locale),
              '${t.days.length}',
            ),
            style: context.type.secondary.copyWith(color: c.ink2),
          ),
        )
      else
        Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 0), child: Text(l.importTimetableNote, style: context.type.secondary.copyWith(color: c.ink2))),
      LinkRow(label: l.importTimetable, onTap: () => importTimetable(context, ref)),
      if (t != null)
        Pressable(
          onTap: () => ref.read(settingsRepositoryProvider).set('jamaat', schedule.withTimetable(null)),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            alignment: AlignmentDirectional.centerStart,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(l.timetableRemove, style: context.type.body.copyWith(color: c.danger)),
          ),
        ),
    ]);
  }
}

/// Picks a CSV and keeps it as the masjid's timetable, telling the user
/// what was read. Returns true when a timetable was imported.
Future<bool> importTimetable(BuildContext context, WidgetRef ref) async {
  final l = L.of(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  final picked = await ref.read(nativeApiProvider).pickText();
  if (picked == null) return false;
  final r = parseTimetableCsv(picked.text, name: picked.name);
  final t = r.timetable;
  if (t == null) {
    messenger?.showSnackBar(SnackBar(
      content: Text(switch (r.problem) {
        TimetableProblem.empty => l.timetableEmpty,
        TimetableProblem.noDateColumn => l.timetableNoDate,
        TimetableProblem.noPrayerColumns => l.timetableNoPrayers,
        _ => l.timetableNoRows,
      }),
    ));
    return false;
  }
  final s = ref.read(currentSettingsProvider);
  await ref.read(settingsRepositoryProvider).set('jamaat', s.jamaat.withTimetable(t));
  messenger?.showSnackBar(SnackBar(
    content: Text(r.skippedRows == 0 ? l.timetableOk('${t.days.length}') : l.timetableSkipped('${t.days.length}', '${r.skippedRows}')),
  ));
  return true;
}
