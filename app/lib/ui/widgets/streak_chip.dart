import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../icons.dart';
import '../theme/app_theme.dart';

/// The full-day streak as an amber pill, the same on Today and Calendar.
class StreakChip extends StatelessWidget {
  const StreakChip(this.days, {super.key});

  final int days;

  @override
  Widget build(BuildContext context) {
    final label = L.of(context).streakShort(days);
    const ink = Color(0xFF2A1D03);
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(color: context.c.signal, borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: [
          const StrokeIcon(AppIcons.streak, color: ink, size: 16),
          Text(label, style: context.type.caption.copyWith(color: ink, fontWeight: FontWeight.w700)),
        ]),
      ),
    );
  }
}
