import 'package:flutter/services.dart';

/// The app's haptics, in one place. [enabled] follows the Haptics setting; Android's own touch-feedback
/// setting still decides whether they are felt.
class Haptic {
  const Haptic._();

  static bool enabled = true;

  /// A tap on a button, row or tab: a light tick.
  static void tap() {
    if (enabled) HapticFeedback.selectionClick();
  }

  /// A switch: a firmer tick turning on, a lighter one turning off.
  static void toggle(bool on) {
    if (!enabled) return;
    on ? HapticFeedback.mediumImpact() : HapticFeedback.lightImpact();
  }

  /// Something settling into place: the Today header opening or folding, a prayer reaching its next moment.
  static void settle() {
    if (enabled) HapticFeedback.lightImpact();
  }

  /// A deliberate action done: a prayer marked with jamaat.
  static void confirm() {
    if (enabled) HapticFeedback.mediumImpact();
  }

  /// A mark taken back: two light ticks.
  static void remove() {
    if (!enabled) return;
    HapticFeedback.lightImpact();
    Future<void>.delayed(const Duration(milliseconds: 90), HapticFeedback.lightImpact);
  }

  /// Something that did not work: a formula that cannot be evaluated.
  static void error() {
    if (enabled) HapticFeedback.heavyImpact();
  }
}
