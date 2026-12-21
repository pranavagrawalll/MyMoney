import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/core/motion/motion_tokens.dart';

/// Numeric and adaptive axis formatting helpers safe for empty, flat, or extreme
/// outlier datasets.
class ChartMath {
  ChartMath._();

  static ({double min, double max}) safeBounds(
    Iterable<double> values, {
    double fallbackMin = 0,
    double fallbackMax = 100,
    double paddingFraction = 0.08,
    bool includeZero = false,
  }) {
    var minVal = double.infinity;
    var maxVal = double.negativeInfinity;
    for (final v in values) {
      if (!v.isFinite) continue;
      if (v < minVal) minVal = v;
      if (v > maxVal) maxVal = v;
    }
    if (!minVal.isFinite || !maxVal.isFinite) {
      return (min: fallbackMin, max: fallbackMax);
    }
    if (includeZero) {
      if (minVal > 0) minVal = 0;
      if (maxVal < 0) maxVal = 0;
    }
    var span = maxVal - minVal;
    if (span <= 1e-9) {
      final pad = math.max(1.0, maxVal.abs() * 0.08);
      return (min: minVal - pad, max: maxVal + pad);
    }
    final pad = span * paddingFraction.clamp(0.0, 0.35);
    return (
      min: includeZero && minVal == 0 ? 0.0 : minVal - pad,
      max: includeZero && maxVal == 0 ? 0.0 : maxVal + pad,
    );
  }

  /// Picks a human-friendly grid step count (`<= maxTicks`) that prevents
  /// X-axis label collisions regardless of zoom factor.
  static List<int> pickTickIndices(int visibleCount, {int maxTicks = 6}) {
    if (visibleCount <= 0) return const [];
    if (visibleCount == 1) return const [0];
    if (visibleCount <= maxTicks) {
      return List<int>.generate(visibleCount, (i) => i);
    }
    final step = math.max(1, ((visibleCount - 1) / (maxTicks - 1)).ceil());
    final indices = <int>[];
    for (var i = 0; i < visibleCount; i += step) {
      indices.add(i);
    }
    if (indices.last != visibleCount - 1) {
      if (visibleCount - 1 - indices.last < (step / 2)) {
        indices[indices.length - 1] = visibleCount - 1;
      } else {
        indices.add(visibleCount - 1);
      }
    }
    return indices;
  }

  static String compactAmount(double value, {String symbol = '₹'}) {
    if (!value.isFinite) return '${symbol}0';
    final sign = value < 0 ? '-' : '';
    final abs = value.abs();
    if (abs >= 10000000) {
      return '$sign$symbol${(abs / 10000000).toStringAsFixed(2)}Cr';
    }
    if (abs >= 100000) {
      return '$sign$symbol${(abs / 100000).toStringAsFixed(1)}L';
    }
    if (abs >= 1000) {
      return '$sign$symbol${(abs / 1000).toStringAsFixed(1)}k';
    }
    if (abs >= 100 || abs == abs.roundToDouble()) {
      return '$sign$symbol${abs.toStringAsFixed(0)}';
    }
    return '$sign$symbol${abs.toStringAsFixed(2)}';
  }

  /// Computes a staggered per-bar reveal progress (`0.0 -> 1.0`) so bar charts
  /// and histograms cascade smoothly from baseline without stalling long series.
  static double staggeredBarProgress(
    double revealProgress,
    int index,
    int count,
  ) {
    final p = revealProgress.clamp(0.0, 1.0);
    if (p >= 0.999) return 1.0;
    if (count <= 1) return p;
    final spread = math.min(0.42, count * 0.032);
    final start = (index / (count - 1)) * spread;
    return ((p - start) / math.max(0.12, 1.0 - spread)).clamp(0.0, 1.0);
  }

  /// Paints a horizontally centered X-axis label only if it clears [lastRight]
  /// by [minGap] pixels, returning the updated right edge.
  static double paintCenteredXLabel(
    Canvas canvas, {
    required String text,
    required double centerX,
    required double y,
    required double minLeft,
    required double maxRight,
    required Color color,
    required double lastRight,
    bool bold = false,
    double fontSize = 10,
    double minGap = 8.0,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: fontSize,
          color: color,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final clampedLeft = (centerX - tp.width / 2)
        .clamp(minLeft, math.max(minLeft, maxRight - tp.width))
        .toDouble();
    if (clampedLeft < lastRight + minGap) {
      return lastRight;
    }
    tp.paint(canvas, Offset(clampedLeft, y));
    return clampedLeft + tp.width;
  }
}

/// Crisp, accessible floating tooltip badge rendered on hover or tap inside
/// any chart without overflowing container boundaries.
class ChartFloatingTooltip extends StatelessWidget {
  final String title;
  final List<({String label, String value, Color? color})> rows;
  final double? deltaPercent;
  final String? deltaLabel;
  final double anchorFractionX;

  const ChartFloatingTooltip({
    super.key,
    required this.title,
    required this.rows,
    this.deltaPercent,
    this.deltaLabel,
    this.anchorFractionX = 0.5,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final alignRight = anchorFractionX < 0.45;
    final upColor = isDark ? const Color(0xFF4CD995) : const Color(0xFF0E8F5B);
    final downColor = isDark
        ? const Color(0xFFFF7A6B)
        : const Color(0xFFC83A2B);

    final badge = deltaPercent == null
        ? null
        : (
            color: deltaPercent! >= 0 ? upColor : downColor,
            text:
                '${deltaPercent! >= 0 ? '+' : ''}${deltaPercent!.toStringAsFixed(2)}%${deltaLabel == null ? '' : ' $deltaLabel'}',
          );

    final reduceMotion = kIsWeb || MediaQuery.of(context).disableAnimations;
    final glideDuration = reduceMotion
        ? Duration.zero
        : MotionTokens.resolveDuration(context, MotionTokens.fast);

    return AnimatedAlign(
      duration: glideDuration,
      curve: MotionTokens.easeOut,
      alignment: alignRight ? Alignment.topRight : Alignment.topLeft,
      child: IgnorePointer(
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: reduceMotion ? 1.0 : 0.94, end: 1.0),
          duration: glideDuration,
          curve: MotionTokens.easeOut,
          builder: (context, scale, childWidget) => reduceMotion
              ? childWidget!
              : Transform.scale(
                  scale: scale,
                  child: Opacity(
                    opacity: ((scale - 0.94) / 0.06).clamp(0.0, 1.0),
                    child: childWidget,
                  ),
                ),
          child: Container(
            margin: const EdgeInsets.all(8),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            constraints: const BoxConstraints(maxWidth: 235),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: theme.colorScheme.outline.withValues(alpha: 0.5),
              ),
              boxShadow: kIsWeb
                  ? null
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: isDark ? 0.35 : 0.08,
                        ),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (badge != null) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: badge.color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          badge.text,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: badge.color,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                ...rows.map(
                  (row) => Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (row.color != null) ...[
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: row.color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                        ],
                        Text(
                          '${row.label}: ',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        Flexible(
                          child: Text(
                            row.value,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
