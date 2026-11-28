import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../ui/icons.dart';
import '../ui/theme/app_theme.dart';
import '../ui/haptic.dart';

/// The five tabs (Nav.dc.html): Today, Qibla, Calendar, Reminders, More.
class AppNavBar extends StatelessWidget {
  const AppNavBar({super.key, required this.index, required this.onSelect, this.owed = 0, this.update = false});

  final int index;
  final ValueChanged<int> onSelect;

  /// Prayers to make up: a badge on Calendar.
  final int owed;

  /// A new version is out: a dot on More.
  final bool update;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = L.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    final urdu = Localizations.localeOf(context).languageCode == 'ur';
    final tabs = [
      (AppIcons.today, l.tabToday),
      (AppIcons.qibla, l.tabQibla),
      (AppIcons.calendar, l.tabCalendar),
      (AppIcons.bell, l.tabReminders),
      (AppIcons.more, l.tabMore),
    ];
    return Semantics(
      container: true,
      label: l.navLabel,
      child: Container(
        decoration: BoxDecoration(color: c.navBg, border: Border(top: BorderSide(color: c.line))),
        padding: EdgeInsets.only(bottom: bottom),
        child: SizedBox(
          height: 72,
          child: Row(
            children: [
              for (var i = 0; i < tabs.length; i++)
                Expanded(child: _tab(context, i, tabs[i].$1, tabs[i].$2, urdu, l)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tab(BuildContext context, int i, String icon, String label, bool urdu, L l) {
    final c = context.c;
    final on = i == index;
    final ink = on ? c.navActiveInk : c.navInk;
    final badge = i == 2 && owed > 0;
    final dot = i == 4 && update;
    return Semantics(
      button: true,
      selected: on,
      label: badge ? l.calendarOwed(owed) : dot ? l.navMoreUpdate : label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          Haptic.tap();
          onSelect(i);
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 4,
          children: [
            SizedBox(
              width: 52,
              height: 30,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: on ? c.navActiveBg : Colors.transparent,
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                  ),
                  StrokeIcon(icon, color: ink),
                  if (badge)
                    PositionedDirectional(
                      top: -4,
                      start: 32,
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 18),
                        height: 18,
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        decoration: BoxDecoration(
                          color: c.badge,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(color: c.navBg, width: 2),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '$owed',
                          style: context.type.caption.copyWith(color: c.onBadge, fontWeight: FontWeight.w600, height: 1.1),
                        ),
                      ),
                    ),
                  if (dot)
                    PositionedDirectional(
                      top: -2,
                      start: 34,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: c.badge,
                          shape: BoxShape.circle,
                          border: Border.all(color: c.navBg, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.visible,
              softWrap: false,
              style: (urdu ? AppText.urduUi.copyWith(fontSize: 12) : context.type.caption).copyWith(
                color: ink,
                fontWeight: on ? FontWeight.w600 : FontWeight.w500,
                height: urdu ? 1.6 : 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
