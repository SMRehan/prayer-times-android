import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/engine/day_times.dart';
import '../../l10n/app_localizations.dart';
import '../../platform/native_api.dart';
import '../../ui/format.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/pressable.dart';
import '../shell/simple_screens.dart';

/// What the alert system will do next and what it did: the planned events from the stored plan and the
/// recent ones with their outcome (played, skipped because marked, too late, ...). For finding out why an
/// alert did not arrive.
class AlertLogScreen extends ConsumerStatefulWidget {
  const AlertLogScreen({super.key});

  @override
  ConsumerState<AlertLogScreen> createState() => _AlertLogState();
}

class _AlertLogState extends ConsumerState<AlertLogScreen> {
  AlertLogData? _data;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final d = await NativeApi().alertLog();
    if (!mounted) return;
    setState(() {
      _data = d;
      _loaded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final c = context.c;
    final locale = Localizations.localeOf(context).languageCode;
    final today = ref.watch(todayDateProvider);

    String when(DateTime t) {
      final d = CivilDate(t.year, t.month, t.day);
      final day = d == today ? '' : '${fmtDayShort(d, locale)}  ';
      return '$day${fmtTime(t)}';
    }

    Widget row(AlertLogRow r, {required bool fired}) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
            SizedBox(
              width: 104,
              child: Text(when(fired ? (r.firedAt ?? r.at) : r.at),
                  textDirection: TextDirection.ltr, style: context.type.time.copyWith(color: c.ink)),
            ),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(r.title.isEmpty ? r.kind : r.title, style: context.type.body.copyWith(color: c.ink)),
                Text(
                  [
                    r.kind,
                    if (r.detail.isNotEmpty) r.detail,
                    if (r.type.isNotEmpty) r.type,
                    if (r.replay) 'replay',
                  ].join(' · '),
                  textDirection: TextDirection.ltr,
                  style: context.type.secondary.copyWith(color: c.ink2),
                ),
                if (fired && r.outcome != null)
                  Text(r.outcome!,
                      textDirection: TextDirection.ltr,
                      style: context.type.secondary.copyWith(
                        color: r.outcome!.startsWith('skipped') ? c.danger : c.ink,
                        fontWeight: FontWeight.w600,
                      )),
              ]),
            ),
          ]),
        );

    final data = _data;
    return PageScaffold(title: l.alertLogTitle, back: true, children: [
      Note(l.alertLogIntro),
      SettingsGroup(title: l.alertLogComing, children: [
        if (!_loaded)
          const SizedBox(height: 48)
        else if (data == null || data.planned.isEmpty)
          Padding(padding: const EdgeInsets.all(16), child: Text(l.alertLogNothing, style: context.type.body.copyWith(color: c.ink2)))
        else
          for (final r in data.planned) row(r, fired: false),
      ]),
      SettingsGroup(title: l.alertLogRecent, children: [
        if (!_loaded)
          const SizedBox(height: 48)
        else if (data == null || data.fired.isEmpty)
          Padding(padding: const EdgeInsets.all(16), child: Text(l.alertLogNothing, style: context.type.body.copyWith(color: c.ink2)))
        else
          for (final r in data.fired) row(r, fired: true),
      ]),
      Pressable(
        onTap: _load,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          alignment: Alignment.center,
          child: Text(l.alertLogRefresh, style: context.type.button.copyWith(color: c.ink)),
        ),
      ),
    ]);
  }
}
