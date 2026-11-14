import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/engine/day_times.dart';
import '../../core/engine/prayer.dart';
import '../../core/sync/mark_event.dart';
import '../../core/tracker/mark_rules.dart';
import '../../data/settings_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/format.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/pressable.dart';
import '../../ui/widgets/status_glyph.dart';
import '../../ui/haptic.dart';

/// The glyph status for a stored mark.
Status statusOf(MarkStatus s) => switch (s) {
      MarkStatus.jamaat => Status.jamaat,
      MarkStatus.ontime => Status.onTime,
      MarkStatus.late => Status.late,
      MarkStatus.missed => Status.missed,
      MarkStatus.madeup => Status.madeUp,
      MarkStatus.none => Status.unmarked,
    };

String markLabel(L l, MarkStatus s) => switch (s) {
      MarkStatus.jamaat => l.statusJamaat,
      MarkStatus.ontime => l.statusOnTime,
      MarkStatus.late => l.statusLate,
      MarkStatus.missed => l.statusMissed,
      MarkStatus.madeup => l.statusMadeUp,
      MarkStatus.none => l.removeMark,
    };

/// The confirmation line after a mark ("Asr with jamaat. 27 times the reward").
String markedMessage(L l, MarkStatus s, String prayer) => switch (s) {
      MarkStatus.jamaat => l.markedJamaat(prayer),
      MarkStatus.ontime => l.markedOnTime(prayer),
      MarkStatus.late => l.markedLate(prayer),
      MarkStatus.madeup => l.markedMadeUp(prayer),
      MarkStatus.missed => l.markedMissed(prayer),
      MarkStatus.none => l.markedRemoved(prayer),
    };

/// The prayer's name as the user reads names, Jumu'ah on Fridays.
String prayerDisplayName(Prayer p, CivilDate date, AppSettings s) {
  final urdu = s.urduInterface || s.names == PrayerNameScript.arabic;
  return urdu ? PrayerNames.ar(p.key, friday: date.isFriday) : PrayerNames.en(p.key, friday: date.isFriday);
}

/// Marks a prayer, with the time it was prayed: now when it is within the
/// prayer's time, else the default for the status (data-and-backup.md).
Future<void> applyMark(WidgetRef ref, CivilDate date, Prayer prayer, MarkStatus status) async {
  final day = ref.read(dayTimesProvider(date));
  final w = day.window(prayer);
  final jamaat = ref.read(jamaatResolverProvider).jamaat(day, prayer);
  final now = ref.read(clockProvider).now();
  // The same rule as notifications, the watch and widgets (defaultPrayedAt).
  final prayedAt = defaultPrayedAt(status, start: w.start, end: w.end, jamaat: jamaat, lateAt: w.lateAt, at: now);
  await ref.read(marksRepositoryProvider).markHere('${date.iso}/${prayer.name}', status, prayedAt: prayedAt);
}

/// "How did you pray Asr?": the choices the rules allow now, the current
/// mark ticked, and Remove mark when there is one. Returns what was chosen.
Future<MarkStatus?> showMarkSheet(BuildContext context, WidgetRef ref, CivilDate date, Prayer prayer) async {
  final day = ref.read(dayTimesProvider(date));
  final w = day.window(prayer);
  final jamaat = ref.read(jamaatResolverProvider).jamaat(day, prayer);
  final now = ref.read(clockProvider).now();
  final marks = await ref.read(marksRepositoryProvider).between(date.iso, date.iso);
  final current = MarkStatus.tryParse(marks['${date.iso}/${prayer.name}']);
  var choices = markChoices(w, jamaat, now);
  // A prayer marked by another device or an older rule keeps its choice.
  if (current != null && current != MarkStatus.none && !choices.contains(current)) choices = [...choices, current];
  if (choices.isEmpty || !context.mounted) return null;
  final settings = ref.read(currentSettingsProvider);
  final name = prayerDisplayName(prayer, date, settings);

  final picked = await showModalBottomSheet<MarkStatus>(
    context: context,
    // Taller than the default 9/16 of the screen, so the choices never need a scroll.
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.c.surface,
    builder: (sheetContext) => _MarkSheet(
      title: L.of(sheetContext).howDidYouPray(name),
      subtitle: L.of(sheetContext).markSheetWhen(
        fmtDayShort(date, Localizations.localeOf(sheetContext).languageCode),
        ltr(fmtTime(w.start)),
        ltr(fmtTime(w.end)),
      ),
      choices: choices,
      current: current == MarkStatus.none ? null : current,
    ),
  );
  if (picked == null) return null;
  if (picked == MarkStatus.none) {
    Haptic.remove();
  } else {
    Haptic.settle();
  }
  await applyMark(ref, date, prayer, picked);
  return picked;
}

class _MarkSheet extends StatelessWidget {
  const _MarkSheet({required this.title, required this.subtitle, required this.choices, required this.current});

  final String title;
  final String subtitle;
  final List<MarkStatus> choices;
  final MarkStatus? current;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = L.of(context);
    String? note(MarkStatus s) => switch (s) {
          MarkStatus.jamaat => l.choiceJamaatNote,
          MarkStatus.late => l.choiceLateNote,
          MarkStatus.madeup => l.choiceMadeUpNote,
          MarkStatus.missed => l.choiceMissedNote,
          _ => null,
        };
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(header: true, child: Text(title, style: context.type.title.copyWith(color: c.ink))),
        Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 12),
          child: Text(subtitle, style: context.type.secondary.copyWith(color: c.ink2)),
        ),
        for (final s in choices)
          _ChoiceTile(
            status: s,
            label: markLabel(l, s),
            note: note(s),
            selected: current == s,
            onTap: () => Navigator.of(context).pop(s),
          ),
        if (current != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Pressable(
              onTap: () => Navigator.of(context).pop(MarkStatus.none),
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                alignment: Alignment.center,
                child: Text(l.removeMark, style: context.type.button.copyWith(color: c.danger)),
              ),
            ),
          ),
      ]),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({required this.status, required this.label, required this.note, required this.selected, required this.onTap});

  final MarkStatus status;
  final String label;
  final String? note;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Semantics(
      selected: selected,
      child: Pressable(
        onTap: onTap,
        semanticLabel: note == null ? label : '$label. $note',
        child: Container(
          margin: const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: selected ? c.rowNow : c.bg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? c.ink2 : c.line),
          ),
          child: ExcludeSemantics(
            child: Row(spacing: 14, children: [
              StatusGlyph(statusOf(status), size: 24),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(label, style: context.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w600)),
                  if (note != null) Text(note!, style: context.type.secondary.copyWith(color: c.ink2)),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
