import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/settings_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/widgets/settings_rows.dart';
import '../alerts/alert_controller.dart';
import '../shell/simple_screens.dart';

/// The phone's calendars, once access is given.
final _calendarsProvider = FutureProvider.autoDispose<List<Map<String, Object?>>>((ref) => ref.read(nativeApiProvider).calendars());

/// Add to calendar (CalendarEvents board).
class CalendarEventsScreen extends ConsumerWidget {
  const CalendarEventsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final s = ref.watch(currentSettingsProvider);
    final repo = ref.read(settingsRepositoryProvider);
    final native = ref.read(nativeApiProvider);
    final calendars = ref.watch(_calendarsProvider).value ?? const [];
    final others = calendars.where((c) => c['local'] != true).toList();

    return PageScaffold(title: l.addToCalendar, back: true, children: [
      SettingsGroup(title: l.addToCalendar, children: [
        SwitchRow(
          label: l.showInCalendar,
          note: l.showInCalendarNote,
          value: s.calendarOn,
          onChanged: (on) async {
            if (on && !await native.calendarPermission()) {
              if (context.mounted) ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(l.calendarDenied)));
              return;
            }
            ref.invalidate(_calendarsProvider);
            await repo.set('calendarOn', on);
          },
        ),
      ]),
      if (s.calendarOn) ...[
        SettingsGroup(title: l.whichCalendar, children: [
          for (final cal in others)
            ChoiceRow(
              label: '${cal['name']}',
              sub: '${cal['account']}',
              selected: s.calendarId == (cal['id'] as num).toInt(),
              onTap: () => repo.set('calendarId', (cal['id'] as num).toInt()),
            ),
          ChoiceRow(label: l.phoneOnlyCalendar, sub: l.phoneOnlyCalendarNote, selected: s.calendarId < 0, onTap: () => repo.set('calendarId', -1)),
          if (others.isNotEmpty) Note(l.googleCalendarNote),
        ]),
        SettingsGroup(title: l.eventCovers, children: [
          for (final (span, label) in [
            (CalendarSpan.silent, l.coverSilent),
            (CalendarSpan.jamaat, l.coverJamaat),
            (CalendarSpan.whole, l.coverWhole),
          ])
            ChoiceRow(label: label, selected: s.calendarSpan == span, onTap: () => repo.set('calendarSpan', span)),
        ]),
        SettingsGroup(title: l.showAsBusy, children: [
          SwitchRow(label: l.showAsBusy, note: l.showAsBusyNote, value: s.calendarBusy, onChanged: (v) => repo.set('calendarBusy', v)),
        ]),
      ],
      Note(l.calendarNote),
    ]);
  }
}
