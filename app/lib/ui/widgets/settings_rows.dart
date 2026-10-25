import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'pressable.dart';
import '../haptic.dart';

/// Selected controls (switch track, radio ring): the brand colour, lifted to
/// light teal on dark themes (DESIGN.md §16) so it stays visible.
Color controlAccent(AppPalette c) => c.isDark ? c.jamaat : c.brand;

/// What sits on [controlAccent]: the switch knob.
Color onControlAccent(AppPalette c) => c.isDark ? c.bg : c.onBrand;

/// A prayer name in a settings row: Nastaliq when the name is Urdu.
class PrayerNameLabel extends StatelessWidget {
  const PrayerNameLabel(this.name, {super.key, required this.urdu, this.muted = false});

  final String name;
  final bool urdu;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final color = muted ? context.c.ink2 : context.c.ink;
    if (urdu) {
      // Sits at the row's start; the RTL text alone would hug the far edge.
      return Align(
        alignment: AlignmentDirectional.centerStart,
        widthFactor: 1,
        child: Text(name,
            locale: context.nameLocale,
            textDirection: TextDirection.rtl,
            style: context.names(AppText.urduList).copyWith(fontSize: 18, color: color)),
      );
    }
    return Text(name, style: context.type.body.copyWith(color: color, fontWeight: FontWeight.w600));
  }
}

/// A row with a label, an optional note and an on/off switch (Settings boards).
class SwitchRow extends StatelessWidget {
  const SwitchRow({super.key, required this.label, this.note, required this.value, required this.onChanged});

  final String label;
  final String? note;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final enabled = onChanged != null;
    return Semantics(
      toggled: value,
      enabled: enabled,
      child: Pressable(
        button: false,
        haptic: false,
        onTap: enabled
            ? () {
                Haptic.toggle(!value);
                onChanged!(!value);
              }
            : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(spacing: 12, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: context.type.body.copyWith(color: enabled ? c.ink : c.ink2)),
                if (note != null) Text(note!, style: context.type.secondary.copyWith(color: c.ink2)),
              ]),
            ),
            ExcludeSemantics(child: _Switch(on: value, enabled: enabled)),
          ]),
        ),
      ),
    );
  }
}

/// Just the switch, for rows that lay out their own text.
class SwitchRowCompact extends StatelessWidget {
  const SwitchRowCompact({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Pressable(
        button: false,
        haptic: false,
        onTap: () {
          Haptic.toggle(!value);
          onChanged(!value);
        },
        child: Center(child: _Switch(on: value, enabled: true)),
      );
}

/// The board's switch: filled track and knob when on, outlined when off.
class _Switch extends StatelessWidget {
  const _Switch({required this.on, required this.enabled});

  final bool on;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final reduced = Motion.reduced(context);
    final duration = reduced ? Duration.zero : Motion.feedback;
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: AnimatedContainer(
        duration: duration,
        width: 52,
        height: 32,
        decoration: BoxDecoration(
          color: on ? controlAccent(c) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: on ? null : Border.all(color: c.later, width: 2),
        ),
        child: AnimatedAlign(
          duration: duration,
          curve: Motion.enter,
          alignment: on ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: on ? 4 : 6),
            child: AnimatedContainer(
              duration: duration,
              width: on ? 24 : 16,
              height: on ? 24 : 16,
              decoration: BoxDecoration(shape: BoxShape.circle, color: on ? onControlAccent(c) : c.later),
            ),
          ),
        ),
      ),
    );
  }
}

/// A row with a value changed by − and + buttons, for minutes.
class StepperRow extends StatelessWidget {
  const StepperRow({
    super.key,
    required this.label,
    required this.note,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.lessLabel,
    required this.moreLabel,
    this.step = 1,
  });

  final String label;

  /// Shows the current value in words ("2 min before jamaat…").
  final String note;
  final int value;
  final int min;
  final int max;
  final int step;
  final ValueChanged<int> onChanged;
  final String lessLabel;
  final String moreLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Widget button(String glyph, String semantic, int? next) => Pressable(
          semanticLabel: '$semantic, $label',
          onTap: next == null ? null : () => onChanged(next),
          child: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: next == null ? c.line : c.later, width: 1.5),
            ),
            child: Text(glyph,
                style: context.type.title.copyWith(color: next == null ? c.line : c.ink, height: 1)),
          ),
        );
    return Semantics(
      value: note,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(spacing: 8, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: context.type.body.copyWith(color: c.ink)),
              Text(note, style: context.type.secondary.copyWith(color: c.ink2)),
            ]),
          ),
          button('−', lessLabel, value - step >= min ? value - step : null),
          button('+', moreLabel, value + step <= max ? value + step : null),
        ]),
      ),
    );
  }
}

/// A status line with an action on the right, for permissions.
class StatusRow extends StatelessWidget {
  const StatusRow({super.key, required this.label, required this.ok, required this.okLabel, this.action, this.onAction});

  final String label;
  final bool ok;
  final String okLabel;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(spacing: 12, children: [
        Expanded(child: Text(label, style: context.type.body.copyWith(color: c.ink))),
        StatusRowAction(ok: ok, okLabel: okLabel, action: action, onAction: onAction),
      ]),
    );
  }
}

/// "Allowed", or a button that fixes it.
class StatusRowAction extends StatelessWidget {
  const StatusRowAction({super.key, required this.ok, required this.okLabel, this.action, this.onAction});

  final bool ok;
  final String okLabel;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    if (ok) return Text(okLabel, style: context.type.secondary.copyWith(color: c.ink2));
    return Pressable(
      onTap: onAction,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(color: c.btnBg, borderRadius: BorderRadius.circular(20)),
        child: Text(action ?? '', style: context.type.button.copyWith(color: c.btnInk)),
      ),
    );
  }
}
