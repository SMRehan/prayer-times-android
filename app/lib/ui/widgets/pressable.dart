import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../haptic.dart';

/// Scales to 0.97 on press and back on release, 150ms (DESIGN.md §6).
/// Keeps at least a 48×48 hit area.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    required this.onTap,
    this.semanticLabel,
    this.button = true,
    this.minSize = 48,
    this.haptic = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final bool button;
  final double minSize;

  /// A light tick on tap; off for controls that give their own (switches).
  final bool haptic;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = Motion.reduced(context);
    return Semantics(
      button: widget.button,
      label: widget.semanticLabel,
      excludeSemantics: widget.semanticLabel != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.onTap == null ? null : (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: widget.onTap == null
            ? null
            : () {
                if (widget.haptic) Haptic.tap();
                widget.onTap!();
              },
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: widget.minSize, minHeight: widget.minSize),
          child: AnimatedScale(
            scale: _down && !reduced ? 0.97 : 1,
            duration: Motion.feedback,
            curve: Motion.enter,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
