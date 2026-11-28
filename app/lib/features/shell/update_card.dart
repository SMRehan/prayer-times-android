import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../alerts/alert_controller.dart' show nativeApiProvider;
import '../../core/app_update.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/haptic.dart';
import '../../ui/theme/app_theme.dart';
import 'simple_screens.dart';

/// "Version 1.1.0 is out": what to do about a new release, at the top of More and in About. The phone APK
/// opens in the browser, which downloads it; Android then asks before installing over the app. The watch
/// app is sent to the watch from here.
class UpdateCard extends ConsumerWidget {
  const UpdateCard({super.key, required this.release});

  final AppRelease release;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final c = context.c;
    final native = ref.read(nativeApiProvider);
    return SettingsGroup(title: l.updateIsOut(release.name), children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Text(l.updateIsOutNote, style: context.type.secondary.copyWith(color: c.ink2)),
      ),
      if (release.phoneUrl case final url?) LinkRow(label: l.updateDownloadPhone, onTap: () => native.openUrl(url)),
      LinkRow(label: l.updateWhatsNew, onTap: () => native.openUrl(release.pageUrl)),
      if (release.watchUrl != null) SendToWatchRow(release: release),
    ]);
  }
}

/// Downloads the release's watch app and sends it to the watch, which then offers "Tap to install". The
/// line under the label says what happened.
class SendToWatchRow extends ConsumerStatefulWidget {
  const SendToWatchRow({super.key, required this.release});

  final AppRelease release;

  @override
  ConsumerState<SendToWatchRow> createState() => _SendToWatchRowState();
}

class _SendToWatchRowState extends ConsumerState<SendToWatchRow> {
  String? _outcome;
  bool _busy = false;

  Future<void> _send() async {
    final url = widget.release.watchUrl;
    if (_busy || url == null) return;
    Haptic.tap();
    setState(() => _busy = true);
    final outcome = await ref.read(nativeApiProvider).sendWatchUpdate(url: url, name: widget.release.name, code: widget.release.code);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _outcome = outcome;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final c = context.c;
    final note = _busy
        ? l.updateSending
        : switch (_outcome) {
            'sent' => l.updateSent,
            'noWatch' => l.updateNoWatch,
            'downloadFailed' || 'wrongFile' => l.updateDownloadFailed,
            'sendFailed' => l.updateSendFailed,
            _ => l.updateSendToWatchNote,
          };
    return LinkRowCustom(
      onTap: _send,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l.updateSendToWatch, style: context.type.body.copyWith(color: c.ink)),
        Text(note, style: context.type.secondary.copyWith(color: _outcome == 'sent' || _outcome == null || _busy ? c.ink2 : c.danger)),
      ]),
    );
  }
}
