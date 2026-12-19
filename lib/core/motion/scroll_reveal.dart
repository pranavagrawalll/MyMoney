import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/core/motion/motion_tokens.dart';

/// Viewport-aware reveal wrapper that triggers its entrance animation ONCE
/// when the child enters the visible screen area as the user scrolls.
///
/// Works efficiently across desktop & mobile scroll views using the ancestor
/// [ScrollPosition] listener (no heavy per-frame rebuilds) and settles
/// deterministically for widget tests and reduced-motion accessibility.
class ScrollReveal extends StatefulWidget {
  final Widget child;
  final int index;
  final Duration duration;
  final Offset beginOffset;
  final double beginScale;
  final Object? resetKey;

  const ScrollReveal({
    super.key,
    required this.child,
    this.index = 0,
    this.duration = MotionTokens.medium,
    this.beginOffset = const Offset(0, 16),
    this.beginScale = 0.975,
    this.resetKey,
  });

  @override
  State<ScrollReveal> createState() => _ScrollRevealState();
}

class _ScrollRevealState extends State<ScrollReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;
  ScrollPosition? _scrollPosition;
  Timer? _staggerTimer;
  bool _triggered = false;
  bool _checkScheduled = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    final curved = CurvedAnimation(
      parent: _controller,
      curve: MotionTokens.easeOut,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(curved);
    // Convert pixel beginOffset to a gentle fractional SlideTransition offset
    // so GPU-composited FadeTransition + SlideTransition avoid Opacity saveLayers.
    final dyFrac = widget.beginOffset.dy == 0
        ? 0.0
        : (widget.beginOffset.dy.sign *
            (widget.beginOffset.dy.abs() / 360.0).clamp(0.015, 0.06));
    final dxFrac = widget.beginOffset.dx == 0
        ? 0.0
        : (widget.beginOffset.dx.sign *
            (widget.beginOffset.dx.abs() / 360.0).clamp(0.015, 0.06));
    _slideAnimation = Tween<Offset>(
      begin: Offset(dxFrac, dyFrac),
      end: Offset.zero,
    ).animate(curved);
    _scheduleVisibilityCheck();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MotionTokens.reducedMotion(context)) {
      _markImmediateVisible();
      return;
    }
    _attachScrollListener();
    _scheduleVisibilityCheck();
  }

  @override
  void didUpdateWidget(covariant ScrollReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.resetKey != oldWidget.resetKey) {
      _staggerTimer?.cancel();
      _triggered = false;
      _controller.value = 0.0;
      _scheduleVisibilityCheck();
    }
  }

  void _attachScrollListener() {
    final scrollable = Scrollable.maybeOf(context);
    final pos = scrollable?.position;
    if (identical(pos, _scrollPosition)) return;
    _scrollPosition?.removeListener(_onScroll);
    _scrollPosition = pos;
    _scrollPosition?.addListener(_onScroll);
  }

  void _onScroll() {
    if (_triggered || !mounted) return;
    _checkVisibility();
  }

  void _scheduleVisibilityCheck() {
    if (_checkScheduled || _triggered) return;
    _checkScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _checkScheduled = false;
      if (mounted && !_triggered) {
        _checkVisibility();
      }
    });
  }

  void _markImmediateVisible() {
    _staggerTimer?.cancel();
    _triggered = true;
    _controller.value = 1.0;
  }

  void _checkVisibility() {
    if (_triggered || !mounted) return;
    if (MotionTokens.reducedMotion(context)) {
      _markImmediateVisible();
      return;
    }

    final renderObject = context.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) return;

    final viewportBounds = _resolveViewportBounds();
    if (viewportBounds == null) {
      _triggerReveal();
      return;
    }

    final topLeft = renderObject.localToGlobal(Offset.zero);
    final bottomRight = renderObject.localToGlobal(
      Offset(renderObject.size.width, renderObject.size.height),
    );
    final itemRect = Rect.fromPoints(topLeft, bottomRight);

    // Reveal as soon as any >= 10px slice enters the viewport.
    final intersection = itemRect.intersect(viewportBounds);
    if (!intersection.isEmpty &&
        intersection.height >= math.min(10.0, itemRect.height * 0.25) &&
        intersection.width > 0) {
      _triggerReveal();
    }
  }

  Rect? _resolveViewportBounds() {
    final scrollableCtx = Scrollable.maybeOf(context)?.context;
    if (scrollableCtx != null) {
      final ro = scrollableCtx.findRenderObject();
      if (ro is RenderBox && ro.hasSize) {
        final origin = ro.localToGlobal(Offset.zero);
        return origin & ro.size;
      }
    }
    final size = MediaQuery.maybeSizeOf(context);
    if (size != null) {
      return Offset.zero & size;
    }
    return null;
  }

  void _triggerReveal() {
    if (_triggered || !mounted) return;
    _triggered = true;
    _scrollPosition?.removeListener(_onScroll);
    _scrollPosition = null;

    final delay = MotionTokens.staggerDelayFor(widget.index);
    if (delay == Duration.zero) {
      _controller.forward();
    } else {
      _staggerTimer = Timer(delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _staggerTimer?.cancel();
    _scrollPosition?.removeListener(_onScroll);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MotionTokens.reducedMotion(context);
    if (reduced) return widget.child;

    return RepaintBoundary(
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: SlideTransition(
          position: _slideAnimation,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Scroll-triggered reveal specifically for charts and visual gauges: waits
/// until the chart enters the viewport, then drives `progress` smoothly from
/// `0.0 -> 1.0` (and re-plays when [revealKey] changes while visible).
class ScrollChartReveal extends StatefulWidget {
  final Object? revealKey;
  final Widget Function(BuildContext context, double progress) builder;
  final Duration duration;

  const ScrollChartReveal({
    super.key,
    this.revealKey,
    required this.builder,
    this.duration = MotionTokens.chart,
  });

  @override
  State<ScrollChartReveal> createState() => _ScrollChartRevealState();
}

class _ScrollChartRevealState extends State<ScrollChartReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  ScrollPosition? _scrollPosition;
  bool _hasEnteredView = false;
  bool _checkScheduled = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _scheduleCheck();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MotionTokens.reducedMotion(context)) {
      _hasEnteredView = true;
      _controller.value = 1.0;
      return;
    }
    final pos = Scrollable.maybeOf(context)?.position;
    if (!identical(pos, _scrollPosition)) {
      _scrollPosition?.removeListener(_onScroll);
      _scrollPosition = pos;
      _scrollPosition?.addListener(_onScroll);
    }
    _scheduleCheck();
  }

  @override
  void didUpdateWidget(covariant ScrollChartReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.revealKey != oldWidget.revealKey) {
      if (MotionTokens.reducedMotion(context)) {
        _controller.value = 1.0;
      } else if (_hasEnteredView) {
        _controller.forward(from: 0.0);
      } else {
        _scheduleCheck();
      }
    }
  }

  void _onScroll() {
    if (_hasEnteredView || !mounted) return;
    _checkVisibility();
  }

  void _scheduleCheck() {
    if (_checkScheduled || _hasEnteredView) return;
    _checkScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _checkScheduled = false;
      if (mounted && !_hasEnteredView) {
        _checkVisibility();
      }
    });
  }

  void _checkVisibility() {
    if (_hasEnteredView || !mounted) return;
    if (MotionTokens.reducedMotion(context)) {
      _hasEnteredView = true;
      _controller.value = 1.0;
      return;
    }
    final ro = context.findRenderObject();
    if (ro is! RenderBox || !ro.hasSize) return;
    final viewport = _resolveViewport();
    if (viewport == null) {
      _trigger();
      return;
    }
    final rect = ro.localToGlobal(Offset.zero) & ro.size;
    final inter = rect.intersect(viewport);
    if (!inter.isEmpty && inter.height >= math.min(12.0, rect.height * 0.2)) {
      _trigger();
    }
  }

  Rect? _resolveViewport() {
    final sCtx = Scrollable.maybeOf(context)?.context;
    if (sCtx != null) {
      final ro = sCtx.findRenderObject();
      if (ro is RenderBox && ro.hasSize) {
        return ro.localToGlobal(Offset.zero) & ro.size;
      }
    }
    final size = MediaQuery.maybeSizeOf(context);
    return size == null ? null : (Offset.zero & size);
  }

  void _trigger() {
    if (_hasEnteredView || !mounted) return;
    _hasEnteredView = true;
    _scrollPosition?.removeListener(_onScroll);
    _scrollPosition = null;
    _controller.forward(from: 0.0);
  }

  @override
  void dispose() {
    _scrollPosition?.removeListener(_onScroll);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MotionTokens.reducedMotion(context)) {
      return RepaintBoundary(child: widget.builder(context, 1.0));
    }
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final eased = MotionTokens.easeOut.transform(_controller.value);
          return widget.builder(context, eased);
        },
      ),
    );
  }
}
