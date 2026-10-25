import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/engine/day_times.dart';
import '../../core/engine/prayer.dart';
import '../../core/reminders/reminder.dart';
import '../../data/settings_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/format.dart';
import '../../ui/icons.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/pressable.dart';
import '../../ui/widgets/settings_rows.dart';
import '../shell/simple_screens.dart';
import 'reminder_text.dart';
import '../../ui/widgets/top_scrim.dart';

bool _urdu(AppSettings s) => s.urduInterface || s.names == PrayerNameScript.arabic;

List<String> _weekdays(String locale) => [
      for (var i = 0; i < 7; i++) fmtDayShort(const CivilDate(2026, 10, 5).addDays(i), locale).split(' ').first,
    ];

/// "today 3:45 PM" or "Mon 12 Oct, 4:33 AM".
String whenLabel(DateTime t, CivilDate today, String locale) {
  final d = CivilDate(t.year, t.month, t.day);
  return d == today ? ltr(fmtTime(t)) : '${fmtDayShort(d, locale)}, ${ltr(fmtTime(t))}';
}

/// The next reminder to fire and when, for Today's footer.
final nextReminderProvider = Provider<(Reminder, DateTime)?>((ref) {
  final s = ref.watch(currentSettingsProvider);
  final now = ref.watch(nowProvider).value ?? ref.watch(clockProvider).now();
  final today = ref.watch(todayDateProvider);
  final jamaat = ref.watch(jamaatResolverProvider);
  (Reminder, DateTime)? best;
  for (final r in s.reminders) {
    final t = r.next(now, today, (d) => ref.read(dayTimesProvider(d)), jamaat);
    if (t != null && (best == null || t.isBefore(best.$2))) best = (r, t);
  }
  return best;
});

/// Reminders tab (Agenda board).
class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final c = context.c;
    final s = ref.watch(currentSettingsProvider);
    final repo = ref.read(settingsRepositoryProvider);
    final now = ref.watch(nowProvider).value ?? ref.watch(clockProvider).now();
    final today = ref.watch(todayDateProvider);
    final jamaat = ref.watch(jamaatResolverProvider);
    final locale = Localizations.localeOf(context).languageCode;
    final top = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayFor(c.bg),
      child: Material(
        color: c.bg,
        child: TopScrim(child: ListView(
          padding: EdgeInsets.fromLTRB(16, top + 8, 16, 24),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
              child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                Expanded(child: Semantics(header: true, child: Text(l.tabReminders, style: context.type.title.copyWith(color: c.ink)))),
                // A solid button level with the title (Agenda board).
                Pressable(
                  semanticLabel: l.newReminder,
                  onTap: () => context.push('/reminders/new'),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(color: controlAccent(c), borderRadius: BorderRadius.circular(16)),
                    child: Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: [
                      StrokeIcon(AppIcons.plus, color: onControlAccent(c), size: 16),
                      Text(l.editReminder, style: context.type.button.copyWith(color: onControlAccent(c), fontSize: 14)),
                    ]),
                  ),
                ),
              ]),
            ),
            Note(s.reminders.isEmpty ? l.remindersEmpty : l.remindersIntro),
            if (s.reminders.isNotEmpty)
              SettingsGroup(title: l.tabReminders, children: [
                for (final r in s.reminders)
                  () {
                    final next = r.next(now, today, (d) => ref.read(dayTimesProvider(d)), jamaat);
                    return LinkRowCustom(
                      onTap: () => context.push('/reminders/${r.id}'),
                      child: Row(spacing: 12, children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(r.title, style: context.type.body.copyWith(color: r.on ? c.ink : c.ink2, fontWeight: FontWeight.w600)),
                            Text(describeReminder(l, r, urduNames: _urdu(s), weekdayNames: _weekdays(locale)),
                                style: context.type.secondary.copyWith(color: c.ink2)),
                            Text(
                              !r.on || next == null ? l.reminderOff : l.nextReminder(whenLabel(next, today, locale)),
                              style: context.type.secondary.copyWith(color: r.on ? c.ink : c.ink2),
                            ),
                          ]),
                        ),
                        ExcludeSemantics(
                          child: SizedBox(
                            width: 60,
                            child: SwitchRowCompact(
                              value: r.on,
                              onChanged: (v) => repo.set('reminders', [for (final x in s.reminders) x.id == r.id ? x.copyWith(on: v) : x]),
                            ),
                          ),
                        ),
                      ]),
                    );
                  }(),
              ]),
          ],
        )),
      ),
    );
  }
}

/// New or edit reminder (AgendaAdd board), with today's time shown live.
class ReminderEditScreen extends ConsumerStatefulWidget {
  const ReminderEditScreen({super.key, required this.id});

  /// `new`, or an existing reminder's id.
  final String id;

  @override
  ConsumerState<ReminderEditScreen> createState() => _ReminderEditState();
}

class _ReminderEditState extends ConsumerState<ReminderEditScreen> {
  late Reminder r;
  late final TextEditingController title;
  bool isNew = true;

  @override
  void initState() {
    super.initState();
    r = Reminder(id: widget.id == 'new' ? _newId() : widget.id, title: '');
    title = TextEditingController();
    _adopt(ref.read(currentSettingsProvider).reminders);
  }

  /// Picks up the saved reminder once settings have loaded.
  void _adopt(List<Reminder> all) {
    if (!isNew || widget.id == 'new') return;
    final existing = all.where((x) => x.id == widget.id).firstOrNull;
    if (existing == null) return;
    isNew = false;
    r = existing;
    title.text = existing.title;
  }

  static String _newId() => List.generate(8, (_) => Random.secure().nextInt(16).toRadixString(16)).join();

  @override
  void dispose() {
    title.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = L.of(context);
    final s = ref.read(currentSettingsProvider);
    final next = r.copyWith(title: title.text.trim().isEmpty ? l.reminderTitleHint : title.text.trim());
    final list = isNew ? [...s.reminders, next] : [for (final x in s.reminders) x.id == next.id ? next : x];
    await ref.read(settingsRepositoryProvider).set('reminders', list);
    if (mounted) context.pop();
  }

  Future<void> _delete() async {
    final s = ref.read(currentSettingsProvider);
    await ref.read(settingsRepositoryProvider).set('reminders', s.reminders.where((x) => x.id != r.id).toList());
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final c = context.c;
    final s = ref.watch(currentSettingsProvider);
    _adopt(s.reminders);
    final locale = Localizations.localeOf(context).languageCode;
    final today = ref.watch(todayDateProvider);
    final now = ref.watch(nowProvider).value ?? ref.watch(clockProvider).now();
    final jamaat = ref.watch(jamaatResolverProvider);
    final todayAt = r.at(ref.watch(dayTimesProvider(today)), jamaat);
    final next = r.copyWith(on: true).next(now, today, (d) => ref.read(dayTimesProvider(d)), jamaat);
    final weekdays = _weekdays(locale);
    final anchors = {
      ReminderAnchor.fajr: TimeKey.fajr,
      ReminderAnchor.sunrise: TimeKey.sunrise,
      ReminderAnchor.dhuhr: TimeKey.dhuhr,
      ReminderAnchor.asr: TimeKey.asr,
      ReminderAnchor.maghrib: TimeKey.maghrib,
      ReminderAnchor.isha: TimeKey.isha,
    };

    Widget chip(String label, bool on, VoidCallback onTap, {bool urdu = false}) => Semantics(
          selected: on,
          button: true,
          child: Pressable(
            onTap: onTap,
            minSize: 44,
            child: Container(
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? controlAccent(c) : c.surface,
                borderRadius: BorderRadius.circular(22),
                border: on ? null : Border.all(color: c.line),
              ),
              child: Text(label,
                  style: (urdu ? AppText.urduList.copyWith(fontSize: 16, height: 1.8) : context.type.button)
                      .copyWith(color: on ? onControlAccent(c) : c.ink)),
            ),
          ),
        );

    return PageScaffold(title: isNew ? l.newReminder : l.editReminder, back: true, children: [
      SettingsGroup(title: l.reminderTitle, children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: TextField(
            controller: title,
            style: context.type.body.copyWith(color: c.ink),
            cursorColor: c.ink,
            decoration: InputDecoration(border: InputBorder.none, hintText: l.reminderTitleHint, hintStyle: context.type.body.copyWith(color: c.ink2)),
          ),
        ),
      ]),
      SettingsGroup(title: l.timedFrom, children: [
        for (final row in [anchors.entries.take(3), anchors.entries.skip(3)])
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Row(spacing: 8, children: [
              for (final MapEntry(key: a, value: k) in row)
                Expanded(
                  child: chip(_urdu(s) ? PrayerNames.ar(k, friday: false) : PrayerNames.en(k, friday: false), r.anchor == a,
                      () => setState(() => r = r.copyWith(anchor: a)),
                      urdu: _urdu(s)),
                ),
            ]),
          ),
        const SizedBox(height: 12),
        if (r.anchor.prayer != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Row(spacing: 8, children: [
              Expanded(child: chip(l.prayerStart, !r.fromJamaat, () => setState(() => r = r.copyWith(fromJamaat: false)))),
              Expanded(child: chip(l.jamaat, r.fromJamaat, () => setState(() => r = r.copyWith(fromJamaat: true)))),
            ]),
          ),
        StepperRow(
          label: r.offset == 0 ? l.atTheTime : (r.offset < 0 ? l.minBefore('${-r.offset}') : l.minAfter('${r.offset}')),
          note: describeReminder(l, r, urduNames: _urdu(s), weekdayNames: weekdays),
          value: r.offset,
          min: -180,
          max: 180,
          step: 5,
          lessLabel: l.decrease,
          moreLabel: l.increase,
          onChanged: (v) => setState(() => r = r.copyWith(offset: v)),
        ),
      ]),
      SettingsGroup(title: l.repeat, children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(spacing: 4, children: [
            for (var i = 1; i <= 7; i++)
              Expanded(
                child: chip(weekdays[i - 1].characters.first, r.days.isEmpty || r.days.contains(i), () {
                  final all = r.days.isEmpty ? {1, 2, 3, 4, 5, 6, 7} : {...r.days};
                  all.contains(i) ? all.remove(i) : all.add(i);
                  setState(() => r = r.copyWith(days: all.length == 7 ? <int>{} : all));
                }),
              ),
          ]),
        ),
      ]),
      SettingsGroup(title: l.alertAs, children: [
        ChoiceRow(label: l.asNotification, selected: !r.alarm, onTap: () => setState(() => r = r.copyWith(alarm: false))),
        ChoiceRow(label: l.asAlarm, selected: r.alarm, onTap: () => setState(() => r = r.copyWith(alarm: true))),
      ]),
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
        child: Text(
          todayAt != null && todayAt.isAfter(now)
              ? l.firesTodayAt(ltr(fmtTime(todayAt)))
              : next == null
                  ? l.notToday
                  : l.firesNextAt(whenLabel(next, today, locale)),
          style: context.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w600),
        ),
      ),
      Pressable(
        onTap: _save,
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: controlAccent(c), borderRadius: BorderRadius.circular(16)),
          child: Text(l.saveReminder, style: context.type.button.copyWith(color: onControlAccent(c))),
        ),
      ),
      if (!isNew)
        Pressable(
          onTap: _delete,
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            alignment: Alignment.center,
            child: Text(l.deleteReminder, style: context.type.button.copyWith(color: c.danger)),
          ),
        ),
    ]);
  }
}
