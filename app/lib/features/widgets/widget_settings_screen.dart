import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/settings_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/pressable.dart';
import '../../ui/widgets/settings_rows.dart';
import '../alerts/alert_controller.dart';
import '../shell/simple_screens.dart';

String widgetLookLabel(L l, WidgetLook look) => switch (look) {
      WidgetLook.app => l.lookAsApp,
      WidgetLook.light => l.lookLight,
      WidgetLook.dark => l.lookDark,
      WidgetLook.clear => l.lookClear,
    };

/// Widgets (WidgetSettings board): how all widgets look, and a way to add
/// each one. A change redraws the widgets at once through the alert sync.
class WidgetSettingsScreen extends ConsumerWidget {
  const WidgetSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final c = context.c;
    final s = ref.watch(currentSettingsProvider);
    final repo = ref.read(settingsRepositoryProvider);
    final native = ref.read(nativeApiProvider);

    Future<void> pin(String kind) async {
      final ok = await native.pinWidget(kind);
      if (!ok && context.mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(l.pinNotSupported)));
      }
    }

    Widget widgetRow(String title, String note, String kind) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(spacing: 12, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: context.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w600)),
                Text(note, style: context.type.secondary.copyWith(color: c.ink2)),
              ]),
            ),
            Pressable(
              onTap: () => pin(kind),
              semanticLabel: '${l.addWidget}: $title',
              // Centred in a fixed-height pill: even leading, so Plex's tall ascent doesn't push the label low.
              child: Container(
                height: 40,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(color: c.btnBg, borderRadius: BorderRadius.circular(20)),
                child: Text(l.addWidget,
                    style: context.type.button
                        .copyWith(color: c.btnInk, fontSize: 13, height: 1.2, leadingDistribution: TextLeadingDistribution.even)),
              ),
            ),
          ]),
        );

    return PageScaffold(title: l.widgetsTitle, back: true, children: [
      Note(l.widgetsIntro),
      SettingsGroup(title: l.widgetsTitle, children: [
        widgetRow(l.widgetNext, l.widgetNextNote, 'next'),
        widgetRow(l.widgetToday, l.widgetTodayNote, 'today'),
        widgetRow(l.widgetCountdown, l.widgetCountdownNote, 'countdown'),
        widgetRow(l.widgetSmart, l.widgetSmartNote, 'smart'),
        widgetRow(l.widgetTracker, l.widgetTrackerNote, 'tracker'),
      ]),
      SettingsGroup(title: l.widgetLook, children: [
        for (final look in WidgetLook.values)
          ChoiceRow(label: widgetLookLabel(l, look), selected: s.widgetLook == look, onTap: () => repo.set('widgetLook', look)),
      ]),
      SettingsGroup(title: l.widgetHijri, children: [
        SwitchRow(
          label: l.widgetHijri,
          note: l.widgetHijriNote,
          value: s.widgetHijri,
          onChanged: (v) => repo.set('widgetHijri', v),
        ),
      ]),
    ]);
  }
}
