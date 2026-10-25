import 'package:flutter/services.dart';

/// The app's haptics, in one place. Android's own touch-feedback setting still decides whether they are felt.
class Haptic {
  const Haptic._();

  /// A tap on a button, row or tab: a light tick.
  static void tap() => HapticFeedback.selectionClick();

  /// A switch: a firmer tick turning on, a lighter one turning off.
  static void toggle(bool on) => on ? HapticFeedback.mediumImpact() : HapticFeedback.lightImpact();

  /// Something settling into place: the Today header opening or folding.
  static void settle() => HapticFeedback.lightImpact();

  /// A deliberate action done: a prayer marked, a mark removed.
  static void confirm() => HapticFeedback.mediumImpact();
}
