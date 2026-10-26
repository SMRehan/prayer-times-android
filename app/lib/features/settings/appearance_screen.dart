import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/pressable.dart';
import '../../ui/widgets/settings_rows.dart';
import '../shell/simple_screens.dart';

String themeNote(L l, AppThemeName t) => switch (t) {
      AppThemeName.classic => l.themeNoteClassic,
      AppThemeName.white => l.themeNoteWhite,
      AppThemeName.dynamic => l.themeNoteDynamic,
      AppThemeName.night => l.themeNoteNight,
      AppThemeName.black => l.themeNoteBlack,
    };

/// A miniature Today in a theme's own colours (Themes board): header block,
/// the row being prayed highlighted, two more rows.
class ThemePreview extends StatelessWidget {
  const ThemePreview(this.name, {super.key});

  final AppThemeName name;

  @override
  Widget build(BuildContext context) {
    final p = name.palette;
    Widget bar(double w, Color color, {double h = 5}) =>
        Container(width: w, height: h, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(h / 2)));
    return ExcludeSemantics(
      child: Container(
        width: 56,
        height: 84,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: p.bg, borderRadius: BorderRadius.circular(10), border: Border.all(color: p.line)),
        child: Column(children: [
          Container(
            height: 28,
            color: p.brand,
            padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 3, children: [bar(24, p.onBrand, h: 6), bar(34, p.onBrand2)]),
          ),
          Padding(
            padding: const EdgeInsets.all(5),
            child: Column(spacing: 4, children: [
              for (final highlight in [false, true, false])
                Container(
                  height: 11,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(color: highlight ? p.rowNow : p.surface, borderRadius: BorderRadius.circular(3)),
                  alignment: AlignmentDirectional.centerStart,
                  child: bar(highlight ? 20 : 14, highlight ? p.ink : p.ink2, h: 3),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _ThemeRow extends StatelessWidget {
  const _ThemeRow({required this.theme, required this.label, required this.selected, required this.onTap});

  final AppThemeName theme;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final c = context.c;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: Pressable(
        button: false,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(spacing: 14, children: [
            ThemePreview(theme),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: context.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w600)),
                Text(themeNote(l, theme), style: context.type.secondary.copyWith(color: c.ink2)),
              ]),
            ),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: selected ? controlAccent(c) : c.later, width: selected ? 6 : 2),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Appearance (Appearance and Themes boards): follow the phone's dark
/// mode with a light and a dark theme, or one theme always; each with a
/// preview of Today in its colours.
class AppearanceScreen extends ConsumerWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final s = ref.watch(currentSettingsProvider);
    final repo = ref.read(settingsRepositoryProvider);
    final light = [AppThemeName.classic, AppThemeName.white, AppThemeName.dynamic];
    final dark = [AppThemeName.night, AppThemeName.black];

    return PageScaffold(title: l.appearance, back: true, children: [
      SettingsGroup(title: l.followSystemDark, children: [
        SwitchRow(
          label: l.followSystemDark,
          note: l.followSystemDarkNote(themeLabel(l, s.themeLight), themeLabel(l, s.themeDark)),
          value: s.followSystem,
          onChanged: (v) => repo.set('followSystem', v),
        ),
      ]),
      if (s.followSystem) ...[
        SettingsGroup(title: l.lightTheme, children: [
          for (final t in light)
            _ThemeRow(theme: t, label: themeLabel(l, t), selected: s.themeLight == t, onTap: () => repo.set('themeLight', t)),
        ]),
        SettingsGroup(title: l.darkTheme, children: [
          for (final t in dark)
            _ThemeRow(theme: t, label: themeLabel(l, t), selected: s.themeDark == t, onTap: () => repo.set('themeDark', t)),
        ]),
      ] else
        SettingsGroup(title: l.theme, children: [
          for (final t in AppThemeName.values)
            _ThemeRow(theme: t, label: themeLabel(l, t), selected: s.theme == t, onTap: () => repo.set('theme', t)),
        ]),
      SettingsGroup(title: l.hapticsTitle, children: [
        SwitchRow(label: l.hapticsTitle, note: l.hapticsNote, value: s.haptics, onChanged: (v) => repo.set('haptics', v)),
      ]),
      Note(l.appearanceNote),
    ]);
  }
}
