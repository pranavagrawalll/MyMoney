import 'package:material_ui/material_ui.dart';

/// Shared motion tokens for My Money ensuring crisp, consistent timing and
/// curves while respecting system reduced-motion accessibility settings.
abstract final class MotionTokens {
  static const Duration fast = Duration(milliseconds: 240);
  static const Duration normal = Duration(milliseconds: 400);
  static const Duration medium = Duration(milliseconds: 540);
  static const Duration slow = Duration(milliseconds: 720);
  static const Duration chart = Duration(milliseconds: 850);
  static const Duration staggerStep = Duration(milliseconds: 45);
  static const Duration maxStaggerDelay = Duration(milliseconds: 320);

  static const Curve easeOut = Cubic(0.22, 1.0, 0.36, 1.0);
  static const Curve springPop = Curves.easeOutBack;
  static const Curve smoothInOut = Curves.easeInOutCubic;

  /// True when the user has enabled reduced-motion accessibility settings.
  static bool reducedMotion(BuildContext context) {
    return MediaQuery.maybeOf(context)?.disableAnimations ?? false;
  }

  /// Resolves [duration] to [Duration.zero] when reduced motion is active.
  static Duration resolveDuration(BuildContext context, Duration duration) {
    return reducedMotion(context) ? Duration.zero : duration;
  }

  /// Computes a bounded stagger delay for list/grid items at [index].
  static Duration staggerDelayFor(int index) {
    if (index <= 0) return Duration.zero;
    final ms = (index * staggerStep.inMilliseconds).clamp(
      0,
      maxStaggerDelay.inMilliseconds,
    );
    return Duration(milliseconds: ms);
  }
}
