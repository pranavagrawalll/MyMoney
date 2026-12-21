import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:mymoney/core/motion/motion_tokens.dart';
import 'package:mymoney/core/motion/scroll_reveal.dart';

export 'package:mymoney/core/motion/motion_graphics.dart';
export 'package:mymoney/core/motion/motion_tokens.dart';
export 'package:mymoney/core/motion/scroll_reveal.dart';

/// Small button/icon press feedback that scales the node down on pointer
/// down and springs back on release. Uses a direct gesture arena so it works
/// without wrapping everything in an InkWell.
class PressScaleButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final double scaleDown;
  final Duration duration;

  const PressScaleButton({
    super.key,
    required this.child,
    this.onPressed,
    this.scaleDown = 0.96,
    this.duration = MotionTokens.fast,
  });

  @override
  State<PressScaleButton> createState() => _PressScaleButtonState();
}

class _PressScaleButtonState extends State<PressScaleButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _scale = Tween<double>(
      begin: 1.0,
      end: widget.scaleDown,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
  }

  void _down() {
    if (MotionTokens.reducedMotion(context)) return;
    _controller.value = 1.0;
    _controller.forward(from: 0.0);
  }

  void _up() {
    _controller.reverse();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onPressed,
      onTapDown: (_) => _down(),
      onTapUp: (_) => _up(),
      onTapCancel: _up,
      child: ScaleTransition(
        scale: _scale,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onPressed,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Animated, non-blocking inline note used by edit sheets (e.g. profile form)
/// while the keyboard is open or the user is mid-interaction. Returns to
/// [child] when [isBusy] flips false so no stacked overlays leak.
class AnimatedBusyNote extends StatelessWidget {
  final bool isBusy;
  final String message;
  final Widget child;

  const AnimatedBusyNote({
    super.key,
    required this.isBusy,
    required this.message,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: MotionTokens.resolveDuration(context, MotionTokens.fast),
      curve: MotionTokens.easeOut,
      alignment: Alignment.topCenter,
      child: isBusy
          ? Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      message,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            )
          : child,
    );
  }
}

/// Returns [child] when [mounted] is true, otherwise a zero-size placeholder
/// guarding against stale `context`/overlay use after an async gap.
Widget guardAfterAsync(Widget child, bool mounted) =>
    mounted ? child : const SizedBox.shrink();

/// Smooth slide + fade page route used across MyMoney secondary screens so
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
    return ScrollReveal(index: index, beginOffset: beginOffset, child: child);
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
    final target = isDeleted ? 0.0 : 1.0;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 1.0, end: target),
      duration: effectiveDuration,
      curve: MotionTokens.easeOut,
      child: child,
      builder: (context, progress, child) => ClipRect(
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: progress,
          child: IgnorePointer(
            ignoring: isDeleted,
            child: ExcludeSemantics(
              excluding: isDeleted,
              child: Opacity(
                opacity: progress,
                child: Transform.translate(
                  offset: Offset(16 * (1 - progress), 0),
                  child: RepaintBoundary(child: child),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class FintechShimmer extends StatefulWidget {
  const FintechShimmer({super.key, required this.child});

  final Widget child;

  @override
  State<FintechShimmer> createState() => _FintechShimmerState();
}

class _FintechShimmerState extends State<FintechShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1250),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MotionTokens.reducedMotion(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MotionTokens.reducedMotion(context)) return widget.child;
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final shift = _controller.value * 2.8;
        return RepaintBoundary(
          child: ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (bounds) => LinearGradient(
              begin: Alignment(-1.5 + shift, -0.5),
              end: Alignment(-0.5 + shift, 0.5),
              colors: const [
                Color(0xFFE9E6DF),
                Color(0xFFFAF8F4),
                Color(0xFFE9E6DF),
              ],
              stops: const [0.25, 0.5, 0.75],
            ).createShader(bounds),
            child: child,
          ),
        );
      },
    );
  }
}

class DashboardLoadingSkeleton extends StatelessWidget {
  const DashboardLoadingSkeleton({super.key});

  @override
  Widget build(BuildContext context) => FintechShimmer(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SkeletonBlock(width: 156, height: 22),
        const SizedBox(height: 8),
        const _SkeletonBlock(width: 234, height: 14),
        const SizedBox(height: 22),
        const _SkeletonBlock(height: 132, radius: 22),
        const SizedBox(height: 16),
        Row(
          children: const [
            Expanded(child: _SkeletonBlock(height: 66, radius: 16)),
            SizedBox(width: 10),
            Expanded(child: _SkeletonBlock(height: 66, radius: 16)),
            SizedBox(width: 10),
            Expanded(child: _SkeletonBlock(height: 66, radius: 16)),
          ],
        ),
        const SizedBox(height: 22),
        const _SkeletonBlock(width: 120, height: 16),
        const SizedBox(height: 12),
        for (var index = 0; index < 3; index++) ...[
          const _SkeletonBlock(height: 56, radius: 14),
          if (index < 2) const SizedBox(height: 9),
        ],
      ],
    ),
  );
}

class _SkeletonBlock extends StatelessWidget {
  const _SkeletonBlock({this.width, required this.height, this.radius = 8});

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}

class FintechListLoadingSkeleton extends StatelessWidget {
  const FintechListLoadingSkeleton({super.key, this.itemCount = 4});

  final int itemCount;

  @override
  Widget build(BuildContext context) => FintechShimmer(
    child: Column(
      children: [
        for (var index = 0; index < itemCount; index++) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const _SkeletonBlock(width: 38, height: 38, radius: 19),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SkeletonBlock(width: 126, height: 12),
                      SizedBox(height: 8),
                      _SkeletonBlock(width: 82, height: 9),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const _SkeletonBlock(width: 62, height: 13),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}

class FintechEmptyStateMotion extends StatelessWidget {
  const FintechEmptyStateMotion({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final duration = MotionTokens.resolveDuration(context, MotionTokens.normal);
    if (duration == Duration.zero) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duration,
      curve: MotionTokens.easeOut,
      child: child,
      builder: (context, progress, child) => Opacity(
        opacity: progress,
        child: Transform.translate(
          offset: Offset(0, 8 * (1 - progress)),
          child: Transform.scale(scale: 0.98 + (0.02 * progress), child: child),
        ),
      ),
    );
  }
}
