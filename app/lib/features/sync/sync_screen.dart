import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/engine/day_times.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/format.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/pressable.dart';
import '../../ui/widgets/settings_rows.dart';
import '../shell/simple_screens.dart';
import 'sync_controller.dart';
import 'sync_service.dart';

/// Backup and sync (Sync board): Drive on or off, devices, Sync now,
/// Restore a day, CSV export, and under Advanced the automation hooks.
class SyncScreen extends ConsumerWidget {
  const SyncScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final c = context.c;
    final s = ref.watch(currentSettingsProvider);
    final busy = ref.watch(syncBusyProvider);
    final repo = ref.read(settingsRepositoryProvider);
    final service = ref.read(syncServiceProvider);
    final locale = Localizations.localeOf(context).languageCode;

    String when(DateTime t) {
      final today = DateTime.now();
      final sameDay = t.year == today.year && t.month == today.month && t.day == today.day;
      return sameDay ? ltr(fmtTime(t)) : '${fmtDayShort(CivilDate.of(t), locale)}, ${ltr(fmtTime(t))}';
    }

    final error = s.syncError ?? '';
    final status = !s.syncOn
        ? l.keepInDriveOff
        : error == 'signedOut'
            ? l.syncSignedOut
            : error.isNotEmpty
                ? l.syncFailed
                : s.syncLast == null
                    ? l.notSyncedYet
                    : l.syncedAt(when(s.syncLast!));

    Widget button(String label, VoidCallback? onTap) => Pressable(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            alignment: Alignment.center,
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            decoration: BoxDecoration(color: c.btnBg, borderRadius: BorderRadius.circular(16)),
            child: Text(label, style: context.type.button.copyWith(color: onTap == null ? c.ink2 : c.btnInk)),
          ),
        );

    return PageScaffold(title: l.backupSync, back: true, children: [
      SettingsGroup(title: l.backupSync, children: [
        SwitchRow(
          label: l.keepInDrive,
          note: s.syncOn ? (s.syncEmail ?? '') : null,
          value: s.syncOn,
          onChanged: SyncService.configured
              ? (on) async {
                  if (on) {
                    if (await service.signIn() != null) await ref.read(syncControllerProvider).now();
                  } else {
                    await service.signOut();
                  }
                }
              : null,
        ),
        Note(SyncService.configured ? status : l.syncNotConfigured),
        if (s.syncOn && error == 'signedOut')
          button(l.signInAgain, () async {
            if (await service.signIn() != null) await ref.read(syncControllerProvider).now();
          })
        else if (s.syncOn)
          button(busy ? l.syncing : l.syncNow, busy ? null : () => ref.read(syncControllerProvider).now()),
      ]),
      if (s.syncOn)
        SettingsGroup(title: l.sharingRecord, children: [
          _DeviceRow(name: l.thisPhone, note: s.syncLast == null ? '' : l.deviceSynced(when(s.syncLast!))),
          for (final d in s.syncDevices)
            () {
              final parts = d.split('|');
              final at = DateTime.tryParse(parts.length > 1 ? parts[1] : '')?.toLocal();
              return _DeviceRow(name: parts[0], note: at == null ? '' : l.deviceSynced(when(at)));
            }(),
        ]),
      SettingsGroup(title: l.yourRecord, children: [
        if (s.syncOn)
          LinkRowCustom(onTap: () => _restore(context, ref), child: _DeviceRow(name: l.restoreDay, note: l.restoreDayNote, inset: false)),
        LinkRowCustom(onTap: service.exportCsv, child: _DeviceRow(name: l.exportCsv, note: l.exportCsvNote, inset: false)),
      ]),
      SettingsGroup(title: l.advanced, children: [
        SwitchRow(
          label: l.automationTitle,
          note: l.automationNote,
          value: s.automation,
          onChanged: (v) => repo.set('automation', v),
        ),
        if (s.automation)
          for (final hook in [l.hookMark, l.hookMarked, l.hookTimes, l.hookLink]) _HookRow(text: hook),
      ]),
    ]);
  }

  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    final l = L.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final service = ref.read(syncServiceProvider);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final dates = await service.historyDates();
    if (!context.mounted) return;
    if (dates.isEmpty) {
      messenger?.showSnackBar(SnackBar(content: Text(l.noCopies)));
      return;
    }
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: context.c.surface,
      builder: (sheet) => ListView(shrinkWrap: true, children: [
        for (final d in dates)
          ChoiceRow(label: fmtDayLong(CivilDate.parse(d), locale), selected: false, onTap: () => Navigator.pop(sheet, d)),
      ]),
    );
    if (picked == null || !context.mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        content: Text(l.restoreConfirm(fmtDayLong(CivilDate.parse(picked), locale))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: Text(l.cancel)),
          TextButton(onPressed: () => Navigator.pop(d, true), child: Text(l.restore)),
        ],
      ),
    );
    if (ok != true) return;
    final n = await service.restoreDay(picked);
    messenger?.showSnackBar(SnackBar(content: Text(l.restoredN('$n'))));
  }
}

class _DeviceRow extends StatelessWidget {
  const _DeviceRow({required this.name, required this.note, this.inset = true});

  final String name;
  final String note;

  /// False inside a row that has its own padding.
  final bool inset;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: inset ? const EdgeInsets.symmetric(horizontal: 16, vertical: 10) : EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(name, style: context.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w600)),
        if (note.isNotEmpty) Text(note, style: context.type.secondary.copyWith(color: c.ink2)),
      ]),
    );
  }
}

/// One hook, with a button that copies its name or link.
class _HookRow extends StatelessWidget {
  const _HookRow({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = L.of(context);
    final copyable = RegExp(r'(app\.prayertimes\.[A-Z_]+|prayertimes://\S+)').firstMatch(text)?.group(0) ?? text;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 8, 8),
      child: Row(spacing: 8, children: [
        Expanded(child: Text(text, style: context.type.secondary.copyWith(color: c.ink))),
        Pressable(
          semanticLabel: '${l.copy}: $copyable',
          onTap: () async {
            await Clipboard.setData(ClipboardData(text: copyable));
            if (context.mounted) ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(l.copied)));
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Text(l.copy, style: context.type.button.copyWith(color: c.ink, fontSize: 13)),
          ),
        ),
      ]),
    );
  }
}
