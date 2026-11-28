import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../alerts/alert_controller.dart' show nativeApiProvider;
import '../../core/app_update.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/haptic.dart';
import '../../ui/theme/app_theme.dart';
import 'simple_screens.dart';

/// "Version 1.1.0 is out": one button that updates whichever of the phone and the watch is behind, at the
/// top of More and in About, and What's new.
class UpdateCard extends ConsumerWidget {
  const UpdateCard({super.key, required this.offer});

  final UpdateOffer offer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final c = context.c;
    final release = offer.release;
    return SettingsGroup(title: l.updateIsOut(release.name), children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: SizedBox(
          width: double.infinity,
          child: Text(offer.phone ? l.updateIsOutNote : l.updateWatchOnlyNote, style: context.type.secondary.copyWith(color: c.ink2)),
        ),
      ),
      UpdateNowRow(release: release, phone: offer.phone && release.phoneUrl != null, watch: offer.watch && release.watchUrl != null),
      LinkRow(label: l.updateWhatsNew, onTap: () => ref.read(nativeApiProvider).openUrl(release.pageUrl)),
    ]);
  }
}

/// Updates the watch first (sent to it, where it installs itself or asks with a notification), then the phone
/// (downloaded and installed here; updating the phone restarts the app, so it goes last). The line under the
/// label says what is happening and how it ended.
class UpdateNowRow extends ConsumerStatefulWidget {
  const UpdateNowRow({super.key, required this.release, required this.phone, required this.watch});

  final AppRelease release;
  final bool phone;
  final bool watch;

  @override
  ConsumerState<UpdateNowRow> createState() => _UpdateNowRowState();
}

class _UpdateNowRowState extends ConsumerState<UpdateNowRow> {
  String? _note;
  bool _error = false;
  bool _busy = false;

  Future<void> _go() async {
    if (_busy) return;
    final l = L.of(context);
    final native = ref.read(nativeApiProvider);
    final r = widget.release;
    Haptic.tap();
    void show(String note, {bool error = false}) {
      if (mounted) {
        setState(() {
          _note = note;
          _error = error;
        });
      }
    }

    setState(() => _busy = true);
    try {
      if (widget.watch) {
        show(l.updateSending);
        final sent = await native.sendWatchUpdate(url: r.watchUrl!, name: r.name, code: r.code);
        final failure = switch (sent) {
          'sent' => null,
          'noWatch' => l.updateNoWatch,
          'downloadFailed' || 'wrongFile' => l.updateDownloadFailed,
          _ => l.updateSendFailed,
        };
        if (failure != null) return show(failure, error: true);
        show(l.updateWatchSent);
      }
      if (widget.phone) {
        show(l.updatePhoneInstalling);
        final outcome = await native.installPhoneUpdate(url: r.phoneUrl!, code: r.code);
        switch (outcome) {
          case 'started':
            break;
          case 'needsPermission':
            show(l.updateNeedsPermission, error: true);
            await native.openSettings('unknownSources');
          case 'downloadFailed' || 'wrongFile':
            show(l.updateDownloadFailed, error: true);
          default:
            show(l.updatePhoneFailed, error: true);
        }
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final c = context.c;
    final (label, hint) = switch ((widget.phone, widget.watch)) {
      (true, true) => (l.updateBoth, l.updateBothNote),
      (true, false) => (l.updatePhone, l.updatePhoneNote),
      _ => (l.updateWatch, l.updateWatchNote),
    };
    return LinkRowCustom(
      onTap: _go,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: context.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w600)),
        Text(_note ?? hint, style: context.type.secondary.copyWith(color: _error ? c.danger : c.ink2)),
      ]),
    );
  }
}
