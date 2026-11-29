import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../alerts/alert_controller.dart' show nativeApiProvider;
import '../../core/app_update.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/haptic.dart';
import '../../ui/icons.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/pressable.dart';

/// "Version 1.1.3 is out · Update phone and watch": one tappable line at the top of More and in About. A tap
/// updates whichever of the phone and the watch is behind; the line then says what is happening.
class UpdateCard extends StatelessWidget {
  const UpdateCard({super.key, required this.offer});

  final UpdateOffer offer;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 24),
        child: UpdateNowRow(
          release: offer.release,
          phone: offer.phone && offer.release.phoneUrl != null,
          watch: offer.watch && offer.release.watchUrl != null,
        ),
      );
}

/// Updates the watch first (sent to it, where it installs itself or asks with a notification), then the phone
/// (downloaded and installed in the app; updating the phone restarts it, so it goes last). If the in-app phone
/// update fails, the next tap opens the download in the browser instead.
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
  bool _browserNext = false;

  void _show(String note, {bool error = false}) {
    if (!mounted) return;
    setState(() {
      _note = note;
      _error = error;
    });
  }

  Future<void> _go() async {
    if (_busy) return;
    final l = L.of(context);
    final native = ref.read(nativeApiProvider);
    final r = widget.release;
    Haptic.tap();
    if (_browserNext && r.phoneUrl != null) {
      await native.openUrl(r.phoneUrl!);
      return;
    }
    setState(() => _busy = true);
    try {
      if (widget.watch) {
        _show(l.updateSending);
        final sent = await native.sendWatchUpdate(url: r.watchUrl!, name: r.name, code: r.code);
        final failure = switch (sent) {
          'sent' => null,
          'noWatch' => l.updateNoWatch,
          'downloadFailed' || 'wrongFile' => l.updateDownloadFailed,
          _ => l.updateSendFailed,
        };
        if (failure != null) return _show(failure, error: true);
        _show(l.updateWatchSent);
      }
      if (widget.phone) {
        _show(l.updatePhoneInstalling);
        switch (await native.installPhoneUpdate(url: r.phoneUrl!, code: r.code)) {
          case 'started':
            break;
          case 'needsPermission':
            _show(l.updateNeedsPermission, error: true);
            await native.openSettings('unknownSources');
          case 'wrongSigner':
            _show(l.updateWrongSigner, error: true);
          default:
            _browserNext = true;
            _show(l.updateBrowserFallback, error: true);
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
    final action = switch ((widget.phone, widget.watch)) {
      (true, true) => l.updateBoth,
      (true, false) => l.updatePhone,
      _ => l.updateWatch,
    };
    final text = _note ?? l.updateBanner(widget.release.name, action);
    return Semantics(
      button: true,
      label: text,
      excludeSemantics: true,
      child: Pressable(
        onTap: _go,
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: c.line),
          ),
          child: Row(spacing: 12, children: [
            Container(width: 8, height: 8, decoration: BoxDecoration(color: c.badge, shape: BoxShape.circle)),
            Expanded(
              child: Text(
                text,
                maxLines: _note == null ? 1 : 2,
                overflow: TextOverflow.ellipsis,
                style: context.type.body.copyWith(color: _error ? c.danger : c.ink, fontWeight: FontWeight.w600),
              ),
            ),
            if (_busy)
              SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: c.ink2))
            else
              StrokeIcon(AppIcons.chevronEnd, color: c.ink2, size: 18, mirror: true),
          ]),
        ),
      ),
    );
  }
}
