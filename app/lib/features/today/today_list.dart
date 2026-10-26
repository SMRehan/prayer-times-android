import 'package:flutter/material.dart';

import '../../core/engine/prayer.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/format.dart';
import '../../ui/icons.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/pressable.dart';
import '../../ui/widgets/status_glyph.dart';
import 'today_model.dart';
import '../../ui/haptic.dart';

/// Widths of the two time columns, scaled with the text (Main.dc.html).
({double start, double end}) timeColumns(TextScaler s) =>
    (start: (s.scale(15) * 5.3).roundToDouble() + 6, end: (s.scale(13) * 5.5).roundToDouble());

/// The pinned column header: Prayer, Start · Jamaat, Ends · Preferred.
class TodayColumnHeader extends StatelessWidget {
  const TodayColumnHeader({super.key, required this.showFade});

  /// The 12px fade under the header, shown once the list has scrolled.
  final bool showFade;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = L.of(context);
    final cols = timeColumns(MediaQuery.textScalerOf(context));
    final style = context.type.caption.copyWith(color: c.ink2, height: 1.35);
    return ExcludeSemantics(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            color: c.bg,
            padding: const EdgeInsets.fromLTRB(28, 12, 28, 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 12,
              children: [
                const SizedBox(width: 22),
                Expanded(child: Text(l.colPrayer, style: style)),
                SizedBox(
                  width: cols.start,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(l.colStart, style: style),
                    Row(mainAxisAlignment: MainAxisAlignment.end, spacing: 4, children: [
                      MasjidMark(color: c.jamaatText),
                      Text(l.colJamaat, style: style.copyWith(color: c.jamaatText)),
                    ]),
                  ]),
                ),
                Transform.translate(
                  offset: Offset(Directionality.of(context) == TextDirection.rtl ? 4 : -4, 0),
                  child: SizedBox(
                    width: cols.end,
                    // Preferred comes before the end in time, so it sits above it on every row.
                    child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Row(mainAxisAlignment: MainAxisAlignment.end, spacing: 4, children: [
                        _prefSquare(c),
                        Text(l.colPreferred, style: style.copyWith(color: c.prefText)),
                      ]),
                      Text(l.colEnds, style: style),
                    ]),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: null,
            bottom: -12,
            height: 12,
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: showFade ? 1 : 0,
                duration: Motion.feedback,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [c.bg, c.bg.withValues(alpha: 0)],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Widget _prefSquare(AppPalette c) => Container(
      width: 7,
      height: 7,
      decoration: BoxDecoration(color: c.signal, borderRadius: BorderRadius.circular(2)),
    );

/// "Sat 10 Oct" with a chevron, under the last row: opens the next day.
class NextDayLink extends StatelessWidget {
  const NextDayLink({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Pressable(
      semanticLabel: label,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(color: c.sunken, borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          Expanded(child: Text(label, style: context.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w600))),
          StrokeIcon(AppIcons.chevronEnd, color: c.ink2, size: 18, mirror: true),
        ]),
      ),
    );
  }
}

/// The "Tomorrow" divider before tomorrow's Fajr.
class TomorrowDivider extends StatelessWidget {
  const TomorrowDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      constraints: const BoxConstraints(minHeight: 32),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(spacing: 12, children: [
        Text(L.of(context).tomorrow, style: context.type.caption.copyWith(color: c.ink2, fontWeight: FontWeight.w600)),
        Expanded(child: Container(height: 1, color: c.line)),
      ]),
    );
  }
}

/// One time on Today.
class TodayRowTile extends StatelessWidget {
  const TodayRowTile({
    super.key,
    required this.row,
    required this.urduNames,
    required this.showEnglishSub,
    this.onTap,
    this.showJamaat = true,
    this.showEnds = true,
  });

  /// Times shown › Jamaat column and Ending times.
  final bool showJamaat;
  final bool showEnds;

  final TodayRow row;

  /// Opens "How did you pray?" for a prayer that has started.
  final VoidCallback? onTap;
  final bool urduNames;
  final bool showEnglishSub;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = L.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final cols = timeColumns(scaler);
    final extra = !row.isPrayer;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final nameInk = extra ? c.ink2 : c.ink;
    final en = PrayerNames.en(row.key, friday: row.friday);
    final ur = PrayerNames.ar(row.key, friday: row.friday);
    final timeStyle = context.type.time.copyWith(fontSize: extra ? 13 : 15, color: c.ink2);

    final name = urduNames
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            spacing: 8,
            children: [
              Text(
                ur,
                locale: context.nameLocale,
                textDirection: TextDirection.rtl,
                style: context.names(AppText.urduList).copyWith(fontSize: extra ? 16 : 20, color: nameInk),
              ),
              if (showEnglishSub) Flexible(child: Text(en, style: context.type.label.copyWith(color: c.ink2))),
            ],
          )
        : Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              en,
              style: context.type.body.copyWith(
                fontSize: extra ? 14 : 16,
                fontWeight: extra ? FontWeight.w400 : FontWeight.w500,
                color: nameInk,
              ),
            ),
          );

    final startCol = SizedBox(
      width: cols.start,
      child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(fmtTimeColumn(row.start), style: timeStyle, softWrap: false),
        if (row.jamaat != null && showJamaat)
          Semantics(
            label: l.jamaatAt(fmtTime(row.jamaat!)),
            excludeSemantics: true,
            child: Row(mainAxisAlignment: MainAxisAlignment.end, spacing: 4, children: [
              MasjidMark(color: c.jamaatText),
              Text(
                fmtTimeColumn(row.jamaat!),
                softWrap: false,
                style: context.type.time.copyWith(fontWeight: FontWeight.w600, color: nameInk),
              ),
            ]),
          ),
      ]),
    );
    final endCol = SizedBox(
      width: cols.end,
      child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        if (row.preferredUntil != null && showEnds)
          Semantics(
            label: l.preferredUntilAt(fmtTime(row.preferredUntil!)),
            excludeSemantics: true,
            child: Row(mainAxisAlignment: MainAxisAlignment.end, spacing: 4, children: [
              _prefSquare(c),
              Text(
                fmtTimeColumn(row.preferredUntil!),
                softWrap: false,
                style: context.type.time.copyWith(fontSize: 12, color: c.prefText),
              ),
            ]),
          ),
        if (row.end != null && showEnds)
          Semantics(
            label: l.endsAt(fmtTime(row.end!)),
            excludeSemantics: true,
            child: Text(fmtTimeColumn(row.end!), style: timeStyle, softWrap: false),
          ),
      ]),
    );

    final tile = Container(
      constraints: BoxConstraints(minHeight: extra ? 36 : 50),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: row.isNow ? c.rowNow : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        spacing: 12,
        children: [
          SizedBox(
            width: 22,
            child: Center(child: StatusGlyph(row.status)),
          ),
          Expanded(child: name),
          // Times keep left-to-right order; in RTL the columns swap sides.
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: rtl ? [endCol, startCol] : [startCol, endCol],
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return tile;
    return Pressable(onTap: onTap, button: true, child: tile);
  }
}

/// Link to Reminders at the foot of Today.
class ReminderFooter extends StatelessWidget {
  const ReminderFooter({super.key, required this.onTap, this.next});

  final VoidCallback onTap;

  /// "Leave for the masjid, 3:45 PM"; null shows the empty line.
  final String? next;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = L.of(context);
    final style = context.type.caption.copyWith(color: c.ink2, height: 1.4);
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: () {
          Haptic.tap();
          onTap();
        },
        behavior: HitTestBehavior.opaque,
        child: Container(
          margin: const EdgeInsets.only(top: 8),
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
          child: Row(spacing: 12, children: [
            StrokeIcon(AppIcons.alarm, color: c.ink2, size: 18),
            Expanded(child: Text(next ?? l.noReminders, style: style, maxLines: 1, overflow: TextOverflow.ellipsis)),
            Text(l.allReminders, style: style.copyWith(color: c.ink, fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }
}
