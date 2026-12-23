import 'dart:math' as math;

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';

/// Draining circular countdown ring + Undo button with platform-aware
/// keyboard shortcut hints (shown only on macOS desktop).
class UndoDeleteBanner extends StatefulWidget {
  final String message;
  final Duration duration;
  final VoidCallback onUndo;
  final VoidCallback onTimeout;
  final Color accentColor;
  final String? shortcutHintOverride;

  const UndoDeleteBanner({
    super.key,
    required this.message,
    this.duration = const Duration(seconds: 4),
    required this.onUndo,
    required this.onTimeout,
    required this.accentColor,
    this.shortcutHintOverride,
  });

  /// Returns `'⌘Z'` only on native macOS; returns `null` on Android and Web.
  static String? shortcutHintForPlatform({
    required TargetPlatform platform,
    required bool isWeb,
  }) {
    if (isWeb) return null;
    if (platform == TargetPlatform.macOS) return '⌘Z';
    return null;
  }

  @override
  State<UndoDeleteBanner> createState() => _UndoDeleteBannerState();
}

class _UndoDeleteBannerState extends State<UndoDeleteBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _resolved = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && !_resolved) {
          _resolved = true;
          widget.onTimeout();
        }
      });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _triggerUndo() {
    if (_resolved) return;
    _resolved = true;
    _controller.stop();
    widget.onUndo();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF1A202C) : const Color(0xFF181D27);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      builder: (context, enter, child) {
        return Opacity(
          opacity: enter,
          child: Transform.translate(
            offset: Offset(0, 18 * (1.0 - enter)),
            child: Transform.scale(scale: 0.96 + 0.04 * enter, child: child),
          ),
        );
      },
      child: Material(
        color: Colors.transparent,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 480),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: widget.accentColor.withValues(alpha: 0.45),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.28),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _controller,
                builder: (_, _) {
                  final remaining = 1.0 - _controller.value;
                  final secsLeft =
                      (widget.duration.inMilliseconds * remaining / 1000.0)
                          .ceil()
                          .clamp(0, 99);
                  return SizedBox(
                    width: 26,
                    height: 26,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _CountdownRingPainter(
                              remainingFraction: remaining,
                              color: widget.accentColor,
                            ),
                          ),
                        ),
                        Text(
                          '$secsLeft',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.message,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Builder(
                builder: (_) {
                  final hint =
                      widget.shortcutHintOverride ??
                      UndoDeleteBanner.shortcutHintForPlatform(
                        platform: defaultTargetPlatform,
                        isWeb: kIsWeb,
                      );
                  if (hint == null || hint.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        hint,
                        maxLines: 1,
                        softWrap: false,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                },
              ),
              FilledButton(
                onPressed: _triggerUndo,
                style: FilledButton.styleFrom(
                  backgroundColor: widget.accentColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  minimumSize: const Size(0, 36),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  AppLocalizations.of(context).smartRuleUndo,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CountdownRingPainter extends CustomPainter {
  final double remainingFraction;
  final Color color;

  const _CountdownRingPainter({
    required this.remainingFraction,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 2;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white24
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
    final sweep = remainingFraction.clamp(0.0, 1.0) * 2 * math.pi;
    if (sweep > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CountdownRingPainter oldDelegate) =>
      oldDelegate.remainingFraction != remainingFraction;
}
