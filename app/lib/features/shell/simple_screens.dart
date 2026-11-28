import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/engine/rules.dart';
import '../../data/settings_repository.dart';
import '../../l10n/app_localizations.dart';
import '../sync/sync_controller.dart';
import 'app_update_controller.dart';
import 'update_card.dart';
import '../../ui/icons.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/pressable.dart';
import '../../ui/widgets/settings_rows.dart';
import '../../ui/widgets/top_scrim.dart';

/// A page with a title and content, on the page colour.
class PageScaffold extends StatelessWidget {
  const PageScaffold({super.key, required this.title, required this.children, this.back = false});

  final String title;
  final List<Widget> children;

  /// Pushed screens under More show a back arrow that returns to More.
  final bool back;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayFor(c.bg),
      child: Material(
        color: c.bg,
        child: TopScrim(child: ListView(
          padding: EdgeInsets.fromLTRB(16, top + 8, 16, 24),
          children: [
            Row(children: [
              if (back)
                Pressable(
                  semanticLabel: MaterialLocalizations.of(context).backButtonTooltip,
                  onTap: () => context.pop(),
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: Center(child: StrokeIcon(AppIcons.chevronStart, color: c.ink, mirror: true)),
                  ),
                ),
              Expanded(
                child: Padding(
                  padding: EdgeInsetsDirectional.only(start: back ? 4 : 4, top: 12, bottom: 12),
                  child: Semantics(header: true, child: Text(title, style: context.type.title.copyWith(color: c.ink))),
                ),
              ),
            ]),
            const SizedBox(height: 8),
            ...children,
          ],
        )),
      ),
    );
  }
}

/// Plain text block in `ink2`.
class Note extends StatelessWidget {
  const Note(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: Text(text, style: context.type.body.copyWith(color: context.c.ink2, fontWeight: FontWeight.w400)),
      );
}

/// A screen that lands in a later milestone.
class LaterScreen extends StatelessWidget {
  const LaterScreen({super.key, required this.title, required this.milestone});

  final String title;
  final int milestone;

  @override
  Widget build(BuildContext context) =>
      PageScaffold(title: title, back: true, children: [Note(L.of(context).comingIn(milestone))]);
}

/// A settings group: a card around rows, with a heading above it.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
          child: Semantics(
            header: true,
            child: Text(title, style: context.type.secondary.copyWith(color: c.ink2, fontWeight: FontWeight.w600)),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: c.line),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) Divider(height: 1, thickness: 1, color: c.line, indent: 16, endIndent: 16),
              children[i],
            ],
          ]),
        ),
      ]),
    );
  }
}

/// A single-choice row with a radio ring (Settings boards).
class ChoiceRow extends StatelessWidget {
  const ChoiceRow({super.key, required this.label, required this.selected, required this.onTap, this.sub, this.leading});

  /// Shown before the label (a play button).
  final Widget? leading;
  final String label;
  final String? sub;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: Pressable(
        button: false,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(spacing: 12, children: [
            if (leading != null) leading!,
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: context.type.body.copyWith(color: c.ink)),
                if (sub != null) Text(sub!, style: context.type.secondary.copyWith(color: c.ink2)),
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

/// A row that opens another screen.
class LinkRow extends StatelessWidget {
  const LinkRow({super.key, required this.label, this.value, required this.onTap});

  final String label;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Pressable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        // The label takes the room; the value sits by the arrow (at most 45% of the row), so every
        // arrow lines up at the end.
        child: LayoutBuilder(
          builder: (context, box) => Row(spacing: 12, children: [
            Expanded(child: Text(label, style: context.type.body.copyWith(color: c.ink))),
            if (value != null)
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: box.maxWidth * 0.45),
                child: Text(value!,
                    style: context.type.secondary.copyWith(color: c.ink2), overflow: TextOverflow.ellipsis, textAlign: TextAlign.end),
              ),
            StrokeIcon(AppIcons.chevronEnd, color: c.ink2, size: 18, mirror: true),
          ]),
        ),
      ),
    );
  }
}

/// A row with any content that opens another screen.
class LinkRowCustom extends StatelessWidget {
  const LinkRowCustom({super.key, required this.child, required this.onTap, this.semanticLabel});

  final Widget child;
  final VoidCallback onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Pressable(
      onTap: onTap,
      semanticLabel: semanticLabel,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(spacing: 12, children: [
          Expanded(child: semanticLabel == null ? child : ExcludeSemantics(child: child)),
          StrokeIcon(AppIcons.chevronEnd, color: c.ink2, size: 18, mirror: true),
        ]),
      ),
    );
  }
}

String themeLabel(L l, AppThemeName t) => switch (t) {
      AppThemeName.classic => l.themeClassic,
      AppThemeName.white => l.themeWhite,
      AppThemeName.dynamic => l.themeDynamic,
      AppThemeName.night => l.themeNight,
      AppThemeName.black => l.themeBlack,
    };

String schoolLabel(L l, School s) => switch (s) {
      School.hanafi => l.schoolHanafi,
      School.shafii => l.schoolShafii,
      School.maliki => l.schoolMaliki,
      School.hanbali => l.schoolHanbali,
      School.jafari => l.schoolJafari,
    };

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final s = ref.watch(currentSettingsProvider);
    final urduUi = Localizations.localeOf(context).languageCode == 'ur';
    final h = s.hijriSource.name == 'pakistan' ? l.srcPakistan.split(',').first : l.srcCalculated;
    final update = ref.watch(appUpdateProvider);
    return PageScaffold(title: l.moreSettings, children: [
      if (update != null) UpdateCard(release: update),
      SettingsGroup(title: l.groupPrayerTimes, children: [
        LinkRow(label: l.prayerTimeRules, value: schoolLabel(l, s.school), onTap: () => context.push('/more/rules')),
        LinkRow(
          label: l.timesShown,
          value: l.nTimes('${5 + s.extras.length}'),
          onTap: () => context.push('/more/times-shown'),
        ),
        LinkRow(
          label: l.jamaatTimes,
          value: s.jamaat.masjid ?? l.masjidTimetable,
          onTap: () => context.push('/more/jamaat'),
        ),
        LinkRow(
          label: l.locations,
          value: urduUi ? s.place.nameUr : s.place.name,
          onTap: () => context.push('/more/locations'),
        ),
      ]),
      SettingsGroup(title: l.groupAlerts, children: [
        LinkRow(
          label: l.notifications,
          value: s.adhanOn ? l.adhanOnShort : l.adhanOffShort,
          onTap: () => context.push('/more/notifications'),
        ),
        LinkRow(
          label: l.autoSilent,
          value: s.autoSilentOn ? l.atJamaat : l.adhanOffShort,
          onTap: () => context.push('/more/auto-silent'),
        ),
      ]),
      SettingsGroup(title: l.groupLook, children: [
        LinkRow(label: l.appearance, value: themeLabel(l, s.theme), onTap: () => context.push('/more/appearance')),
        LinkRow(
          label: l.languageNumbers,
          value: s.names == PrayerNameScript.arabic ? l.namesArabic : l.namesEnglish,
          onTap: () => context.push('/more/language'),
        ),
        LinkRow(label: l.hijriDate, value: h, onTap: () => context.push('/more/hijri')),
        LinkRow(label: l.watchSettingsTitle, onTap: () => context.push('/more/watch')),
        LinkRow(label: l.sunAndMoonRow, onTap: () => context.push('/more/sky')),
      ]),
      SettingsGroup(title: l.yourRecord, children: [
        LinkRow(label: l.exportCsv, onTap: () => ref.read(syncServiceProvider).exportCsv()),
        LinkRow(
          label: l.addToCalendar,
          value: s.calendarOn ? l.adhanOnShort : l.adhanOffShort,
          onTap: () => context.push('/more/calendar-events'),
        ),
      ]),
      SettingsGroup(title: l.groupWidgets, children: [
        LinkRow(label: l.widgetsTitle, onTap: () => context.push('/more/widgets')),
      ]),
      SettingsGroup(title: l.groupAbout, children: [
        LinkRow(label: l.aboutApp, onTap: () => context.push('/more/about')),
      ]),
    ]);
  }
}
