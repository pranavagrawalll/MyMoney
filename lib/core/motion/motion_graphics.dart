import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:mymoney/core/motion/motion_tokens.dart';

/// Custom-drawn checkmark & circular burst motion graphic rendered via
/// [PathMetrics] progressive stroke drawing. Used for upload success and
/// transaction save feedback.
class AnimatedCheckmarkGraphic extends StatelessWidget {
  final Color color;
  final double size;
  final double strokeWidth;
  final Duration duration;

  const AnimatedCheckmarkGraphic({
    super.key,
    required this.color,
    this.size = 24,
    this.strokeWidth = 2.6,
    this.duration = const Duration(milliseconds: 420),
  });

  @override
  Widget build(BuildContext context) {
    final effectiveDuration = MotionTokens.resolveDuration(context, duration);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: effectiveDuration,
      curve: Curves.easeOutCubic,
      builder: (context, progress, _) {
        return SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _DrawnCheckmarkPainter(
              progress: progress,
              color: color,
              strokeWidth: strokeWidth,
            ),
          ),
        );
      },
    );
  }
}

class _DrawnCheckmarkPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double strokeWidth;

  const _DrawnCheckmarkPainter({
    required this.progress,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - strokeWidth;
    final p = progress.clamp(0.0, 1.0);

    // Phase 1 (0.0 -> 0.55): Circle ring arc sweeps cleanly.
    final ringFrac = (p / 0.55).clamp(0.0, 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      ringFrac * 2 * math.pi,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );

    // Phase 2 (0.35 -> 1.0): Crisp checkmark stroke draws sequentially.
    final checkFrac = ((p - 0.35) / 0.65).clamp(0.0, 1.0);
    if (checkFrac > 0) {
      final path = Path()
        ..moveTo(size.width * 0.27, size.height * 0.52)
        ..lineTo(size.width * 0.44, size.height * 0.68)
        ..lineTo(size.width * 0.75, size.height * 0.34);

      final checkPaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      for (final metric in path.computeMetrics()) {
        final extract = metric.extractPath(0, metric.length * checkFrac);
        canvas.drawPath(extract, checkPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DrawnCheckmarkPainter old) =>
      old.progress != progress || old.color != color;
}

/// Gentle finite halo & vertical micro-float accent for empty states
/// (settles cleanly so widget tests and desktop rendering remain 60fps+ crisp).
class BreathingAccentIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;

  const BreathingAccentIcon({
    super.key,
    required this.icon,
    required this.color,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    final reduced = MotionTokens.reducedMotion(context);
    if (reduced) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: size, color: color),
      );
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 950),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) {
        final wave = math.sin(t * math.pi * 2);
        final haloAlpha = 0.08 + 0.07 * math.sin(t * math.pi).clamp(0.0, 1.0);
        final dy = -3.0 * wave * (1.0 - t * 0.5);
        final scale = 0.92 + 0.08 * t;
        return Transform.translate(
          offset: Offset(0, dy),
          child: Transform.scale(
            scale: scale,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: color.withValues(alpha: haloAlpha),
                shape: BoxShape.circle,
                border: Border.all(
                  color: color.withValues(alpha: haloAlpha * 2),
                ),
              ),
              child: Icon(icon, size: size, color: color),
            ),
          ),
        );
      },
    );
  }
}

/// Subtle green/coral quote flash wrapper that reacts when [numericValue]
/// moves upward or downward, paired with smooth numeric transitions.
class AnimatedQuoteFlash extends StatefulWidget {
  final double? numericValue;
  final Widget child;
  final BorderRadius borderRadius;

  const AnimatedQuoteFlash({
    super.key,
    required this.numericValue,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(10)),
  });

  @override
  State<AnimatedQuoteFlash> createState() => _AnimatedQuoteFlashState();
}

class _AnimatedQuoteFlashState extends State<AnimatedQuoteFlash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double? _lastValue;
  bool? _wentUp;

  @override
  void initState() {
    super.initState();
    _lastValue = widget.numericValue;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
  }

  @override
  void didUpdateWidget(covariant AnimatedQuoteFlash oldWidget) {
    super.didUpdateWidget(oldWidget);
    final curr = widget.numericValue;
    final prev = _lastValue;
    if (curr != null && prev != null && (curr - prev).abs() > 0.0001) {
      _wentUp = curr > prev;
      _lastValue = curr;
      if (!MotionTokens.reducedMotion(context)) {
        _controller.forward(from: 0.0);
      }
    } else if (curr != null) {
      _lastValue = curr;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_wentUp == null || MotionTokens.reducedMotion(context)) {
      return widget.child;
    }
    final flashColor =
        _wentUp! ? const Color(0xFF159B70) : const Color(0xFFE16D55);

    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, childWidget) {
        final alpha = (1.0 - _controller.value) * 0.2;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: alpha <= 0.001
                ? Colors.transparent
                : flashColor.withValues(alpha: alpha),
            borderRadius: widget.borderRadius,
          ),
          child: childWidget,
        );
      },
    );
  }
}

/// Gentle finite warning glow wrapper for budgets approaching (>= 80%) or
/// exceeding (>= 100%) their limit.
class LimitWarningPulse extends StatelessWidget {
  final bool active;
  final Color warningColor;
  final BorderRadius borderRadius;
  final Widget child;

  const LimitWarningPulse({
    super.key,
    required this.active,
    required this.warningColor,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
  });

  @override
  Widget build(BuildContext context) {
    if (!active || MotionTokens.reducedMotion(context)) {
      return child;
    }
    return TweenAnimationBuilder<double>(
      key: ValueKey('warn_pulse_${warningColor.toARGB32()}'),
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeInOut,
      child: child,
      builder: (context, t, childWidget) {
        final pulse = math.sin(t * math.pi * 2).abs() * (1.0 - t * 0.55);
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            boxShadow: pulse <= 0.02
                ? null
                : [
                    BoxShadow(
                      color: warningColor.withValues(alpha: 0.22 * pulse),
                      blurRadius: 14 * pulse,
                      spreadRadius: 1.2 * pulse,
                    ),
                  ],
          ),
          child: childWidget,
        );
      },
    );
  }
}
