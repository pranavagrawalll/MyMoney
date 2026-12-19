import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:mymoney/core/motion/motion_tokens.dart';
import 'package:mymoney/core/motion/scroll_reveal.dart';

export 'package:mymoney/core/motion/motion_graphics.dart';
export 'package:mymoney/core/motion/motion_tokens.dart';
export 'package:mymoney/core/motion/scroll_reveal.dart';

/// Smooth slide + fade page route used across My Money secondary screens so
/// opening Budgets, Refunds, Autopay, Emergency, or Statement Analysis feels
/// cohesive and fluid while respecting reduced-motion accessibility.
class AnimatedScreenRoute<T> extends PageRouteBuilder<T> {
  AnimatedScreenRoute({required WidgetBuilder builder, super.settings})
    : super(
        transitionDuration: MotionTokens.normal,
        reverseTransitionDuration: const Duration(milliseconds: 320),
        pageBuilder: (context, animation, secondaryAnimation) =>
            builder(context),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          if (MotionTokens.reducedMotion(context)) {
            return child;
          }
          final curved = CurvedAnimation(
            parent: animation,
            curve: MotionTokens.easeOut,
            reverseCurve: Curves.easeInCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.03, 0.015),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      );
}

/// Smooth tab/mode transition container that fades, scales subtly, and slides
/// upward slightly whenever [activeKey] changes without keeping outgoing ghost
/// subtrees in the widget tree.
class AnimatedTabStage extends StatefulWidget {
  final Key activeKey;
  final Widget child;
  final Duration duration;

  const AnimatedTabStage({
    super.key,
    required this.activeKey,
    required this.child,
    this.duration = MotionTokens.normal,
  });

  @override
  State<AnimatedTabStage> createState() => _AnimatedTabStageState();
}

class _AnimatedTabStageState extends State<AnimatedTabStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..value = 1.0;
    final curved = CurvedAnimation(
      parent: _controller,
      curve: MotionTokens.easeOut,
    );
    _fade = Tween<double>(begin: 0.0, end: 1.0).animate(curved);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.015),
      end: Offset.zero,
    ).animate(curved);
  }

  @override
  void didUpdateWidget(covariant AnimatedTabStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.activeKey != oldWidget.activeKey) {
      if (MotionTokens.reducedMotion(context)) {
        _controller.value = 1.0;
      } else {
        _controller
          ..duration = widget.duration
          ..forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MotionTokens.reducedMotion(context)) {
      return KeyedSubtree(key: widget.activeKey, child: widget.child);
    }
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: RepaintBoundary(
          child: KeyedSubtree(key: widget.activeKey, child: widget.child),
        ),
      ),
    );
  }
}

/// Viewport-aware staggered entrance animation powered by [ScrollReveal].
class AnimatedEntrance extends StatelessWidget {
  final int index;
  final Widget child;
  final Offset beginOffset;

  const AnimatedEntrance({
    super.key,
    this.index = 0,
    required this.child,
    this.beginOffset = const Offset(0, 14),
  });

  @override
  Widget build(BuildContext context) {
    return ScrollReveal(
      index: index,
      beginOffset: beginOffset,
      child: child,
    );
  }
}

/// Animates numeric metrics (balances, totals, percentages) smoothly while
/// respecting reduced-motion accessibility.
class AnimatedMetricValue extends StatelessWidget {
  final double value;
  final Widget Function(BuildContext context, double animatedValue) builder;
  final Duration duration;

  const AnimatedMetricValue({
    super.key,
    required this.value,
    required this.builder,
    this.duration = MotionTokens.slow,
  });

  @override
  Widget build(BuildContext context) {
    final safeTarget = value.isFinite ? value : 0.0;
    final effectiveDuration = MotionTokens.resolveDuration(context, duration);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: safeTarget),
      duration: effectiveDuration,
      curve: MotionTokens.easeOut,
      builder: (context, animated, _) => builder(context, animated),
    );
  }
}

/// Scroll-triggered graph reveal animation powered by [ScrollChartReveal] so
/// charts begin animating only when entering the visible viewport.
class AnimatedChartReveal extends StatelessWidget {
  final Object? revealKey;
  final Widget Function(BuildContext context, double progress) builder;
  final Duration duration;

  const AnimatedChartReveal({
    super.key,
    this.revealKey,
    required this.builder,
    this.duration = MotionTokens.chart,
  });

  @override
  Widget build(BuildContext context) {
    return ScrollChartReveal(
      revealKey: revealKey,
      duration: duration,
      builder: builder,
    );
  }
}

/// Rounded, animated progress bar replacing static [LinearProgressIndicator]s
/// across dashboards, budgets, and analysis breakdowns.
class AnimatedFractionBar extends StatelessWidget {
  final double fraction;
  final Color color;
  final Color trackColor;
  final double height;
  final BorderRadius borderRadius;

  const AnimatedFractionBar({
    super.key,
    required this.fraction,
    required this.color,
    required this.trackColor,
    this.height = 8,
    this.borderRadius = const BorderRadius.all(Radius.circular(999)),
  });

  @override
  Widget build(BuildContext context) {
    final safeTarget = fraction.isFinite ? fraction.clamp(0.0, 1.0) : 0.0;
    final effectiveDuration = MotionTokens.resolveDuration(
      context,
      MotionTokens.slow,
    );
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: safeTarget),
      duration: effectiveDuration,
      curve: MotionTokens.easeOut,
      builder: (context, value, _) {
        return ClipRRect(
          borderRadius: borderRadius,
          child: SizedBox(
            height: height,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: trackColor),
                FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: math.max(0.0, value.clamp(0.0, 1.0)),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: borderRadius,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Collapses any row smoothly with horizontal slide + opacity fade + height
/// shrink before committing deletion, and springs cleanly back on Undo.
class AnimatedDeletableItem extends StatelessWidget {
  final bool isDeleted;
  final Widget child;
  final Duration duration;

  const AnimatedDeletableItem({
    super.key,
    required this.isDeleted,
    required this.child,
    this.duration = MotionTokens.normal,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveDuration = MotionTokens.resolveDuration(context, duration);
    if (effectiveDuration == Duration.zero) {
      return isDeleted ? const SizedBox.shrink() : child;
    }
    return AnimatedSize(
      duration: effectiveDuration,
      curve: MotionTokens.easeOut,
      alignment: Alignment.topCenter,
      child: isDeleted
          ? const SizedBox.shrink()
          : AnimatedSlide(
              duration: MotionTokens.fast,
              curve: MotionTokens.easeOut,
              offset: isDeleted ? const Offset(0.06, 0) : Offset.zero,
              child: AnimatedOpacity(
                duration: MotionTokens.fast,
                opacity: isDeleted ? 0.0 : 1.0,
                child: child,
              ),
            ),
    );
  }
}
