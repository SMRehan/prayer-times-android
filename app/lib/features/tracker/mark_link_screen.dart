import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/engine/day_times.dart';
import '../../core/engine/prayer.dart';
import '../../core/sync/mark_event.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/format.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/pressable.dart';
import '../../ui/widgets/settings_rows.dart';
import '../../ui/widgets/status_glyph.dart';
import '../shell/simple_screens.dart';
import 'mark_sheet.dart';

/// `prayertimes://mark?key=2026-10-09/asr&status=jamaat`: says what another
/// app asked for and saves only when the user agrees. With no status it
/// opens "How did you pray?" for that prayer.
class MarkLinkScreen extends ConsumerStatefulWidget {
  const MarkLinkScreen({super.key, required this.markKey, required this.status});

  final String markKey;
  final String status;

  @override
  ConsumerState<MarkLinkScreen> createState() => _MarkLinkScreenState();
}

class _MarkLinkScreenState extends ConsumerState<MarkLinkScreen> {
  @override
  void initState() {
    super.initState();
    if (MarkEvent.isValidKey(widget.markKey) && MarkStatus.tryParse(widget.status) == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final (date, prayer) = _parse();
        await showMarkSheet(context, ref, date, prayer);
        if (mounted) context.go('/today');
      });
    }
  }

  (CivilDate, Prayer) _parse() {
    final parts = widget.markKey.split('/');
    return (CivilDate.parse(parts[0]), Prayer.values.byName(parts[1]));
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final c = context.c;
    final status = MarkStatus.tryParse(widget.status);
    if (!MarkEvent.isValidKey(widget.markKey)) {
      return PageScaffold(title: l.markLinkTitle, back: true, children: [Note(l.markLinkBad)]);
    }
    if (status == null) return PageScaffold(title: l.markLinkTitle, children: const []);
    final (date, prayer) = _parse();
    final settings = ref.watch(currentSettingsProvider);
    final locale = Localizations.localeOf(context).languageCode;
    return PageScaffold(title: l.markLinkTitle, children: [
      Padding(
        padding: const EdgeInsets.all(4),
        child: Row(spacing: 12, children: [
          StatusGlyph(statusOf(status), size: 32),
          Expanded(
            child: Text(
              l.markLinkAsk(prayerDisplayName(prayer, date, settings), fmtDayShort(date, locale), markLabel(l, status)),
              style: context.type.body.copyWith(color: c.ink),
            ),
          ),
        ]),
      ),
      const SizedBox(height: 24),
      Row(spacing: 12, children: [
        Expanded(
          child: Pressable(
            onTap: () => context.go('/today'),
            child: Container(
              constraints: const BoxConstraints(minHeight: 52),
              alignment: Alignment.center,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: c.line)),
              child: Text(l.cancel, style: context.type.button.copyWith(color: c.ink)),
            ),
          ),
        ),
        Expanded(
          child: Pressable(
            onTap: () async {
              await applyMark(ref, date, prayer, status);
              if (context.mounted) context.go('/today');
            },
            child: Container(
              constraints: const BoxConstraints(minHeight: 52),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: controlAccent(c), borderRadius: BorderRadius.circular(16)),
              child: Text(l.save, style: context.type.button.copyWith(color: onControlAccent(c))),
            ),
          ),
        ),
      ]),
    ]);
  }
}
