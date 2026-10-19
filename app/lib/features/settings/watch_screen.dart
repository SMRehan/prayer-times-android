import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../l10n/app_localizations.dart';
import '../shell/simple_screens.dart';

/// Watch settings (WatchSettings board): what the Prayed button does.
class WatchSettingsScreen extends ConsumerWidget {
  const WatchSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final s = ref.watch(currentSettingsProvider);
    final repo = ref.read(settingsRepositoryProvider);
    return PageScaffold(title: l.watchSettingsTitle, back: true, children: [
      SettingsGroup(title: l.watchPrayedButton, children: [
        ChoiceRow(
          label: l.watchAskHow,
          sub: l.watchAskHowNote,
          selected: !s.watchOneTap,
          onTap: () => repo.set('watchOneTap', false),
        ),
        ChoiceRow(
          label: l.watchOneTapTitle,
          sub: l.watchOneTapNote,
          selected: s.watchOneTap,
          onTap: () => repo.set('watchOneTap', true),
        ),
      ]),
      Note(l.watchSettingsNote),
    ]);
  }
}
