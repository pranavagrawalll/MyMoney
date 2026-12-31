import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:mymoney/services/investment_historical_price_service.dart';
import 'package:mymoney/services/technical_indicators.dart';
import 'package:mymoney/widgets/charts/chart_theme_helpers.dart';

class MarketOverlaySeries {
  final String label;
  final Color color;
  final List<double?> values;

  const MarketOverlaySeries({
    required this.label,
    required this.color,
    required this.values,
  });
}

(double, double) _expandPriceBounds(
  double minVal,
  double maxVal,
  List<MarketOverlaySeries> overlays,
  BollingerBandsResult? bollinger,
) {
  var lo = minVal.isFinite ? minVal : 0.0;
  var hi = maxVal.isFinite ? maxVal : 100.0;
  for (final s in overlays) {
    for (final v in s.values) {
      if (v != null && v.isFinite) {
        if (v < lo) lo = v;
        if (v > hi) hi = v;
      }
    }
  }
  if (bollinger != null) {
    for (final v in bollinger.upper) {
      if (v != null && v.isFinite && v > hi) hi = v;
    }
    for (final v in bollinger.lower) {
      if (v != null && v.isFinite && v < lo) lo = v;
    }
  }
  final rawSpan = hi - lo;
  final padSpan = rawSpan <= 1e-9
      ? math.max(1.0, hi.abs() * 0.06)
      : rawSpan * 0.12;
  return (lo - padSpan, hi + padSpan);
}

void _drawChartText(
  Canvas canvas,
  String text,
  Offset offset,
  Color color, {
  bool bold = false,
}) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontSize: 10,
        color: color,
        fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  painter.paint(canvas, offset);
}

String _formatCompactVolume(double volume) {
  if (!volume.isFinite || volume <= 0) return '0';
  if (volume >= 10000000) {
    return '${(volume / 10000000).toStringAsFixed(2)}Cr';
  }
  if (volume >= 100000) {
    return '${(volume / 100000).toStringAsFixed(1)}L';
  }
  if (volume >= 1000) {
    return '${(volume / 1000).toStringAsFixed(1)}K';
  }
  return volume.toStringAsFixed(0);
}

/// Converts a candle series' volume values into accurate per-bar volumes.
/// If an intraday feed reports strictly monotonically non-decreasing cumulative
/// session volume, this converts it into per-candle delta volume so bars reflect
/// real bar-by-bar activity instead of a flat rising staircase.
List<double> computeEffectiveVolumeSeries(
  List<HistoricalPricePoint> points, {
  required bool isIntraday,
}) {
  final raw = [
    for (final p in points)
      (p.volume != null && p.volume!.isFinite && p.volume! > 0)
          ? p.volume!
          : 0.0,
  ];
  if (!isIntraday || raw.length < 4) return raw;
  var positiveCount = 0;
  var strictlyIncreasingSteps = 0;
  var monotonic = true;
  double? prev;
  for (final v in raw) {
    if (v <= 0) continue;
    positiveCount++;
    if (prev != null) {
      if (v < prev) {
        monotonic = false;
        break;
      }
      if (v > prev) strictlyIncreasingSteps++;
    }
    prev = v;
  }
  final firstPos = raw.firstWhere((v) => v > 0, orElse: () => 0.0);
  final lastPos = raw.lastWhere((v) => v > 0, orElse: () => 0.0);
  final looksCumulative =
      monotonic &&
      positiveCount >= 4 &&
      strictlyIncreasingSteps >= 3 &&
      firstPos > 0 &&
      lastPos > firstPos * 3.0;
  if (!looksCumulative) return raw;
  final deltas = List<double>.filled(raw.length, 0.0);
  double? prevCum;
  for (var i = 0; i < raw.length; i++) {
    final v = raw[i];
    if (v <= 0) continue;
    if (prevCum == null) {
      deltas[i] = v;
    } else {
      deltas[i] = math.max(0.0, v - prevCum);
    }
    prevCum = v;
  }
  return deltas;
}

bool _nullableListEquals(List<double?> a, List<double?> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool _overlayListEquals(
  List<MarketOverlaySeries> a,
  List<MarketOverlaySeries> b,
) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i].label != b[i].label ||
        a[i].color != b[i].color ||
        !_nullableListEquals(a[i].values, b[i].values)) {
      return false;
    }
  }
  return true;
}

bool _bollingerEquals(BollingerBandsResult? a, BollingerBandsResult? b) {
  if (identical(a, b)) return true;
  if (a == null || b == null) return false;
  return _nullableListEquals(a.upper, b.upper) &&
      _nullableListEquals(a.middle, b.middle) &&
      _nullableListEquals(a.lower, b.lower);
}

bool _macdEquals(MacdResult a, MacdResult b) {
  if (identical(a, b)) return true;
  return _nullableListEquals(a.macdLine, b.macdLine) &&
      _nullableListEquals(a.signalLine, b.signalLine) &&
      _nullableListEquals(a.histogram, b.histogram);
}

void _drawNullableSeries(
  Canvas canvas,
  Rect priceRect,
  double slot,
  double Function(double) yFor,
  List<double?> values,
  Color color,
  double strokeWidth,
) {
  final path = Path();
  var started = false;
  var segmentPoints = 0;
  Offset? singlePoint;
  for (var i = 0; i < values.length; i++) {
    final v = values[i];
    if (v == null || !v.isFinite) {
      if (segmentPoints == 1 && singlePoint != null) {
        canvas.drawCircle(
          singlePoint,
          strokeWidth * 1.35,
          Paint()..color = color,
        );
      }
      started = false;
      segmentPoints = 0;
      singlePoint = null;
      continue;
    }
    final pt = Offset(priceRect.left + slot * i + slot / 2, yFor(v));
    if (!started) {
      path.moveTo(pt.dx, pt.dy);
      started = true;
      segmentPoints = 1;
      singlePoint = pt;
    } else {
      path.lineTo(pt.dx, pt.dy);
      segmentPoints++;
    }
  }
  if (segmentPoints == 1 && singlePoint != null) {
    canvas.drawCircle(
      singlePoint,
      strokeWidth * 1.35,
      Paint()..color = color,
    );
  }
  if (values.any((v) => v != null && v.isFinite)) {
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }
}

void _drawBollingerOverlay(
  Canvas canvas,
  Rect priceRect,
  double slot,
  double Function(double) yFor,
  BollingerBandsResult bollinger,
) {
  final n = bollinger.upper.length;
  final bandColor = Colors.indigo.shade500;
  final upperPts = <Offset>[];
  final lowerPts = <Offset>[];
  for (var i = 0; i < n; i++) {
    final u = bollinger.upper[i];
    final l = bollinger.lower[i];
    if (u != null && l != null && u.isFinite && l.isFinite) {
      final cx = priceRect.left + slot * i + slot / 2;
      upperPts.add(Offset(cx, yFor(u)));
      lowerPts.add(Offset(cx, yFor(l)));
    }
  }
  if (upperPts.length >= 2) {
    final fillPath = Path()..addPolygon(upperPts, false);
    for (var i = lowerPts.length - 1; i >= 0; i--) {
      fillPath.lineTo(lowerPts[i].dx, lowerPts[i].dy);
    }
    fillPath.close();
    canvas.drawPath(
      fillPath,
      Paint()
        ..color = bandColor.withValues(alpha: 0.08)
        ..style = PaintingStyle.fill,
    );
  }
  _drawNullableSeries(
    canvas,
    priceRect,
    slot,
    yFor,
    bollinger.upper,
    bandColor,
    1.3,
  );
  _drawNullableSeries(
    canvas,
    priceRect,
    slot,
    yFor,
    bollinger.middle,
    bandColor.withValues(alpha: 0.65),
    1.1,
  );
  _drawNullableSeries(
    canvas,
    priceRect,
    slot,
    yFor,
    bollinger.lower,
    bandColor,
    1.3,
  );
}

void _drawOverlays(
  Canvas canvas,
  Rect priceRect,
  double slot,
  double Function(double) yFor,
  List<MarketOverlaySeries> overlays,
  BollingerBandsResult? bollinger,
) {
  if (bollinger != null) {
    _drawBollingerOverlay(canvas, priceRect, slot, yFor, bollinger);
  }
  for (final s in overlays) {
    _drawNullableSeries(canvas, priceRect, slot, yFor, s.values, s.color, 1.6);
  }
}

void _drawPriceMarkerAndAxes(
  Canvas canvas,
  Size size,
  Rect priceRect,
  double rightAxisWidth,
  double bottomAxisHeight,
  double slot,
  List<HistoricalPricePoint> points,
  double Function(double) yFor,
  Color labelColor,
  int? selectedIndex,
  bool isIntraday, {
  List<double>? effectiveVolumes,
  bool showGrid = true,
  bool showTooltip = true,
}) {
  if (points.isEmpty) return;
  final isDark = labelColor.computeLuminance() > 0.5;
  final upTone = isDark ? const Color(0xFF4CD995) : Colors.green.shade700;
  final downTone = isDark ? const Color(0xFFFF7A6B) : Colors.red.shade700;
  final latest = points.last;
  final latestY = yFor(latest.price).clamp(priceRect.top, priceRect.bottom);
  final latestUp = points.length < 2 || latest.price >= points.first.price;
  final markerColor = latestUp ? upTone : downTone;
  for (double x = priceRect.left; x < priceRect.right; x += 7) {
    canvas.drawLine(
      Offset(x, latestY),
      Offset(math.min(x + 4, priceRect.right), latestY),
      Paint()
        ..color = markerColor.withValues(alpha: 0.65)
        ..strokeWidth = 1.1,
    );
  }
  final clampedPillTop = (latestY - 9)
      .clamp(priceRect.top, math.max(priceRect.top, priceRect.bottom - 18))
      .toDouble();
  final pillRect = RRect.fromRectAndRadius(
    Rect.fromLTWH(priceRect.right + 3, clampedPillTop, rightAxisWidth - 5, 18),
    const Radius.circular(4),
  );
  canvas.drawRRect(pillRect, Paint()..color = markerColor);
  _drawChartText(
    canvas,
    latest.price.toStringAsFixed(latest.price >= 1000 ? 0 : 2),
    Offset(priceRect.right + 7, clampedPillTop + 3),
    Colors.white,
    bold: true,
  );

  // Adaptive non-overlapping X ticks using measured text width so timestamps never collide.
  final maxTicks = isIntraday ? 6 : (priceRect.width >= 480 ? 6 : 4);
  final xIndices = ChartMath.pickTickIndices(points.length, maxTicks: maxTicks);
  var lastLabelRight = -1000.0;
  for (final idx in xIndices) {
    final d = points[idx].date;
    final label = isIntraday
        ? '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}'
        : '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
    final tickX = priceRect.left + slot * idx + slot / 2;
    if (isIntraday && showGrid) {
      canvas.drawLine(
        Offset(tickX, priceRect.top),
        Offset(tickX, priceRect.bottom),
        Paint()
          ..color = labelColor.withValues(alpha: 0.14)
          ..strokeWidth = 0.7,
      );
    }
    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          fontSize: 10,
          color: labelColor,
          fontWeight: FontWeight.w500,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final cx = (tickX - tp.width / 2)
        .clamp(
          priceRect.left,
          math.max(priceRect.left, priceRect.right - tp.width),
        )
        .toDouble();
    if (cx >= lastLabelRight + 10.0) {
      tp.paint(canvas, Offset(cx, size.height - 15));
      lastLabelRight = cx + tp.width;
    }
  }

  if (selectedIndex != null &&
      selectedIndex >= 0 &&
      selectedIndex < points.length) {
    final p = points[selectedIndex];
    final cx = priceRect.left + slot * selectedIndex + slot / 2;
    final cy = yFor(p.price).clamp(priceRect.top, priceRect.bottom);
    final crossPaint = Paint()
      ..color = Colors.blueGrey.withValues(alpha: 0.75)
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(cx, priceRect.top),
      Offset(cx, size.height - bottomAxisHeight),
      crossPaint,
    );
    canvas.drawLine(
      Offset(priceRect.left, cy),
      Offset(priceRect.right, cy),
      crossPaint,
    );
    canvas.drawCircle(Offset(cx, cy), 4, Paint()..color = markerColor);

    if (showTooltip) {
      final d = p.date;
      final when = isIntraday
          ? '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}'
          : '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
      final displayVol = (effectiveVolumes != null &&
              selectedIndex >= 0 &&
              selectedIndex < effectiveVolumes.length)
          ? effectiveVolumes[selectedIndex]
          : (p.volume ?? 0.0);
      final volText = displayVol > 0
          ? '  V:${_formatCompactVolume(displayVol)}'
          : '';
      final hud = p.hasOhlc
          ? '$when  O:${p.open!.toStringAsFixed(1)}  H:${p.high!.toStringAsFixed(1)}  L:${p.low!.toStringAsFixed(1)}  C:${p.price.toStringAsFixed(1)}$volText'
          : '$when  ₹${p.price.toStringAsFixed(2)}$volText';
      final tp = TextPainter(
        text: TextSpan(
          text: hud,
          style: const TextStyle(
            fontSize: 10,
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final boxTop = math.max(priceRect.top + 4, priceRect.bottom - 24);
      final boxRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          priceRect.left + 6,
          boxTop,
          math.min(math.max(20.0, priceRect.width - 12), tp.width + 14),
          20,
        ),
        const Radius.circular(6),
      );
      canvas.drawRRect(
        boxRect,
        Paint()..color = const Color(0xFF193B66).withValues(alpha: 0.88),
      );
      tp.paint(canvas, Offset(priceRect.left + 13, boxTop + 4));
    }
  }
}

class MarketCandlestickChartPainter extends CustomPainter {
  const MarketCandlestickChartPainter({
    required this.points,
    required this.gridColor,
    required this.labelColor,
    required this.selectedIndex,
    required this.isIntraday,
    this.overlays = const [],
    this.bollinger,
    this.showVolume = true,
    this.showGrid = true,
    this.hollowBullish = false,
    this.showTooltip = true,
    this.revealProgress = 1.0,
  });

  final List<HistoricalPricePoint> points;
  final Color gridColor;
  final Color labelColor;
  final int? selectedIndex;
  final bool isIntraday;
  final List<MarketOverlaySeries> overlays;
  final BollingerBandsResult? bollinger;
  final bool showVolume;
  final bool showGrid;
  final bool hollowBullish;
  final bool showTooltip;
  final double revealProgress;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    const padTop = 10.0;
    const padLeft = 6.0;
    const rightAxisWidth = 72.0;
    const bottomAxisHeight = 20.0;
    final effectiveVolumes = computeEffectiveVolumeSeries(
      points,
      isIntraday: isIntraday,
    );
    final positiveVolumes =
        effectiveVolumes.where((v) => v.isFinite && v > 0).toList()..sort();
    final hasVolume = showVolume && positiveVolumes.isNotEmpty;
    final totalChartHeight = math.max(
      1.0,
      size.height - padTop - bottomAxisHeight,
    );
    final priceHeight = hasVolume ? totalChartHeight * 0.72 : totalChartHeight;
    final priceRect = Rect.fromLTWH(
      padLeft,
      padTop,
      math.max(1.0, size.width - padLeft - rightAxisWidth),
      math.max(1.0, priceHeight),
    );
    final volumeTop = priceRect.bottom + 8;
    final volumeHeight = math.max(
      0.0,
      size.height - bottomAxisHeight - volumeTop,
    );

    double rawMin = double.infinity;
    double rawMax = double.negativeInfinity;
    final maxVol = positiveVolumes.isEmpty ? 0.0 : positiveVolumes.last;
    // Prevent a single extreme auction/outlier spike from crushing normal bars
    // flat, while keeping normal datasets strictly linear (0..maxVol).
    double scaleMaxVol = maxVol;
    if (positiveVolumes.length >= 8) {
      final p95Idx = ((positiveVolumes.length - 1) * 0.95).floor();
      final p95 = positiveVolumes[p95Idx];
      if (p95 > 0 && maxVol > p95 * 2.0) {
        scaleMaxVol = p95 * 1.35;
      }
    }
    for (final p in points) {
      final lo = p.low ?? p.price;
      final hi = p.high ?? p.price;
      if (lo < rawMin) rawMin = lo;
      if (hi > rawMax) rawMax = hi;
      if (p.price < rawMin) rawMin = p.price;
      if (p.price > rawMax) rawMax = p.price;
    }
    final (minVal, maxVal) = _expandPriceBounds(
      rawMin,
      rawMax,
      overlays,
      bollinger,
    );
    final span = math.max(1e-6, maxVal - minVal);
    double yFor(double v) =>
        priceRect.bottom - ((v - minVal) / span) * priceRect.height;

    final latestY = yFor(points.last.price)
        .clamp(priceRect.top, priceRect.bottom);
    for (var i = 0; i <= 3; i++) {
      final y = priceRect.top + priceRect.height * i / 3;
      if (showGrid) {
        canvas.drawLine(
          Offset(priceRect.left, y),
          Offset(priceRect.right, y),
          Paint()
            ..color = gridColor.withValues(alpha: 0.55)
            ..strokeWidth = 0.8,
        );
      }
      if ((y - latestY).abs() >= 16.0) {
        final labelVal = maxVal - (span * i / 3);
        _drawChartText(
          canvas,
          '₹${labelVal.toStringAsFixed(labelVal >= 1000 ? 0 : 2)}',
          Offset(priceRect.right + 6, y - 6),
          labelColor,
        );
      }
    }

    final slot = priceRect.width / points.length;
    final bodyWidth = slot < 2.4
        ? math.max(0.85, slot * 0.72)
        : math.max(2.0, math.min(16.0, slot * 0.62));
    final wickWidth = slot < 2.4 ? 0.85 : 1.3;
    final hasAnyOhlc = points.any((p) => p.hasOhlc);
    final isDark = labelColor.computeLuminance() > 0.5;
    final upTone = isDark ? const Color(0xFF4CD995) : Colors.green.shade700;
    final downTone = isDark ? const Color(0xFFFF7A6B) : Colors.red.shade700;
    final prog = revealProgress.clamp(0.0, 1.0);
    canvas.save();
    if (prog < 1.0) {
      canvas.clipRect(
        Rect.fromLTWH(priceRect.left, 0, priceRect.width * prog, size.height),
      );
    }

    if (!hasAnyOhlc && points.length > 1) {
      for (var i = 1; i < points.length; i++) {
        final cx1 = priceRect.left + slot * (i - 1) + slot / 2;
        final cx2 = priceRect.left + slot * i + slot / 2;
        final up = points[i].price >= points[i - 1].price;
        canvas.drawLine(
          Offset(cx1, yFor(points[i - 1].price)),
          Offset(cx2, yFor(points[i].price)),
          Paint()
            ..color = (up ? upTone : downTone).withValues(alpha: 0.85)
            ..strokeWidth = 2.0,
        );
      }
    }

    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final cx = priceRect.left + slot * i + slot / 2;
      final closeY = yFor(p.price);

      final prevPrice = i > 0 ? points[i - 1].price : p.price;
      final isBullishBar = p.hasOhlc ? p.price >= p.open! : p.price >= prevPrice;
      final barColor = isBullishBar ? upTone : downTone;

      if (p.hasOhlc) {
        final open = p.open!;
        final high = p.high!;
        final low = p.low!;

        canvas.drawLine(
          Offset(cx, yFor(high)),
          Offset(cx, yFor(low)),
          Paint()
            ..color = barColor
            ..strokeWidth = wickWidth,
        );

        final openY = yFor(open);
        final topY = math.min(openY, closeY);
        final botY = math.max(openY, closeY);
        final bodyHeight = math.max(2.0, botY - topY);
        final bodyRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - bodyWidth / 2, topY, bodyWidth, bodyHeight),
          const Radius.circular(1.2),
        );
        if (isBullishBar && hollowBullish && bodyWidth >= 2.5) {
          canvas.drawRRect(
            bodyRect,
            Paint()
              ..color = barColor
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2,
          );
        } else {
          canvas.drawRRect(bodyRect, Paint()..color = barColor);
        }
      } else {
        canvas.drawCircle(Offset(cx, closeY), 3.0, Paint()..color = barColor);
      }

      // Render accurate, properly aligned volume bars beneath every point
      // (even when OHLC is unavailable) inside the dedicated volume sub-pane.
      final vol = effectiveVolumes[i];
      if (hasVolume &&
          vol.isFinite &&
          vol > 0 &&
          scaleMaxVol > 0 &&
          volumeHeight > 4) {
        final isCappedSpike = vol > scaleMaxVol;
        final ratio = (vol / scaleMaxVol).clamp(0.0, 1.0);
        final vHeight = math.max(2.0, ratio * volumeHeight);
        final volBarWidth = math.max(1.2, bodyWidth * 0.90);
        final barRect = Rect.fromLTWH(
          cx - volBarWidth / 2,
          volumeTop + volumeHeight - vHeight,
          volBarWidth,
          vHeight,
        );
        final isSelected = selectedIndex == i;
        canvas.drawRect(
          barRect,
          Paint()..color = barColor.withValues(alpha: isSelected ? 0.92 : 0.48),
        );
        if (isSelected) {
          canvas.drawRect(
            barRect,
            Paint()
              ..color = barColor
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.0,
          );
        }
        if (isCappedSpike) {
          // Subtle indicator line showing this bar exceeded the visual p95 cap.
          canvas.drawLine(
            Offset(barRect.left, volumeTop),
            Offset(barRect.right, volumeTop),
            Paint()
              ..color = barColor
              ..strokeWidth = 1.5,
          );
        }
      }
    }

    if (hasVolume && scaleMaxVol > 0 && volumeHeight > 10) {
      final dividerY = volumeTop - 3;
      canvas.drawLine(
        Offset(priceRect.left, dividerY),
        Offset(priceRect.right, dividerY),
        Paint()
          ..color = gridColor.withValues(alpha: 0.45)
          ..strokeWidth = 0.8,
      );
      if (volumeHeight >= 28 && showGrid) {
        final midY = volumeTop + volumeHeight * 0.5;
        for (double x = priceRect.left; x < priceRect.right; x += 6) {
          canvas.drawLine(
            Offset(x, midY),
            Offset(math.min(x + 3, priceRect.right), midY),
            Paint()
              ..color = gridColor.withValues(alpha: 0.35)
              ..strokeWidth = 0.6,
          );
        }
      }
      _drawChartText(
        canvas,
        'Vol ${_formatCompactVolume(scaleMaxVol)}',
        Offset(priceRect.right + 6, volumeTop),
        labelColor.withValues(alpha: 0.85),
      );
      if (volumeHeight >= 34) {
        final bottomVolLabel = scaleMaxVol < maxVol
            ? 'Peak ${_formatCompactVolume(maxVol)}'
            : '0';
        _drawChartText(
          canvas,
          bottomVolLabel,
          Offset(priceRect.right + 6, volumeTop + volumeHeight - 10),
          labelColor.withValues(alpha: 0.65),
        );
      }
    }

    _drawOverlays(canvas, priceRect, slot, yFor, overlays, bollinger);
    canvas.restore();
    _drawPriceMarkerAndAxes(
      canvas,
      size,
      priceRect,
      rightAxisWidth,
      bottomAxisHeight,
      slot,
      points,
      yFor,
      labelColor,
      selectedIndex,
      isIntraday,
      effectiveVolumes: effectiveVolumes,
      showGrid: showGrid,
      showTooltip: showTooltip,
    );
  }

  @override
  bool shouldRepaint(covariant MarketCandlestickChartPainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.gridColor != gridColor ||
      oldDelegate.labelColor != labelColor ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.isIntraday != isIntraday ||
      !_overlayListEquals(oldDelegate.overlays, overlays) ||
      !_bollingerEquals(oldDelegate.bollinger, bollinger) ||
      oldDelegate.showVolume != showVolume ||
      oldDelegate.showGrid != showGrid ||
      oldDelegate.hollowBullish != hollowBullish ||
      oldDelegate.showTooltip != showTooltip ||
      oldDelegate.revealProgress != revealProgress;
}

class MarketLineChartPainter extends CustomPainter {
  const MarketLineChartPainter({
    required this.points,
    required this.average,
    required this.gridColor,
    required this.labelColor,
    required this.selectedIndex,
    required this.isIntraday,
    this.overlays = const [],
    this.bollinger,
    this.showGrid = true,
    this.showAverageLine = true,
    this.showAreaFill = true,
    this.showTooltip = true,
    this.revealProgress = 1.0,
  });

  final List<HistoricalPricePoint> points;
  final double average;
  final Color gridColor;
  final Color labelColor;
  final int? selectedIndex;
  final bool isIntraday;
  final List<MarketOverlaySeries> overlays;
  final BollingerBandsResult? bollinger;
  final bool showGrid;
  final bool showAverageLine;
  final bool showAreaFill;
  final bool showTooltip;
  final double revealProgress;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    const padTop = 10.0;
    const padLeft = 6.0;
    const rightAxisWidth = 72.0;
    const bottomAxisHeight = 20.0;
    final priceRect = Rect.fromLTWH(
      padLeft,
      padTop,
      math.max(1.0, size.width - padLeft - rightAxisWidth),
      math.max(1.0, size.height - padTop - bottomAxisHeight),
    );

    double rawMin = double.infinity;
    double rawMax = double.negativeInfinity;
    for (final p in points) {
      if (p.price < rawMin) rawMin = p.price;
      if (p.price > rawMax) rawMax = p.price;
    }
    final (minVal, maxVal) = _expandPriceBounds(
      rawMin,
      rawMax,
      overlays,
      bollinger,
    );
    final span = math.max(1e-6, maxVal - minVal);
    double yFor(double v) =>
        priceRect.bottom - ((v - minVal) / span) * priceRect.height;

    final latestY = yFor(points.last.price)
        .clamp(priceRect.top, priceRect.bottom);
    for (var i = 0; i <= 3; i++) {
      final y = priceRect.top + priceRect.height * i / 3;
      if (showGrid) {
        canvas.drawLine(
          Offset(priceRect.left, y),
          Offset(priceRect.right, y),
          Paint()
            ..color = gridColor.withValues(alpha: 0.55)
            ..strokeWidth = 0.8,
        );
      }
      if ((y - latestY).abs() >= 16.0) {
        final labelVal = maxVal - (span * i / 3);
        _drawChartText(
          canvas,
          '₹${labelVal.toStringAsFixed(labelVal >= 1000 ? 0 : 2)}',
          Offset(priceRect.right + 6, y - 6),
          labelColor,
        );
      }
    }

    final effectiveAverage = average.isFinite
        ? average
        : (points.map((p) => p.price).reduce((a, b) => a + b) / points.length);
    final avgY = yFor(effectiveAverage).clamp(priceRect.top, priceRect.bottom);
    final isDark = labelColor.computeLuminance() > 0.5;
    final upTone = isDark ? const Color(0xFF4CD995) : Colors.green.shade700;
    final downTone = isDark ? const Color(0xFFFF7A6B) : Colors.red.shade700;
    final avgLineColor = isDark
        ? const Color(0xFFCBD5E1)
        : const Color(0xFF475569);

    if (showAverageLine && effectiveAverage.isFinite) {
      for (double x = priceRect.left; x < priceRect.right; x += 6) {
        canvas.drawLine(
          Offset(x, avgY),
          Offset(math.min(x + 3.5, priceRect.right), avgY),
          Paint()
            ..color = avgLineColor.withValues(alpha: 0.72)
            ..strokeWidth = 1.2,
        );
      }
      final avgText =
          'Avg ₹${effectiveAverage.toStringAsFixed(effectiveAverage >= 1000 ? 0 : 2)}';
      final tp = TextPainter(
        text: TextSpan(
          text: avgText,
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            color: isDark ? Colors.white : const Color(0xFF1E293B),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final pillTop = (avgY - 16)
          .clamp(priceRect.top + 2, math.max(priceRect.top + 2, priceRect.bottom - 18))
          .toDouble();
      final pillRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(priceRect.left + 4, pillTop, tp.width + 10, 15),
        const Radius.circular(4),
      );
      canvas.drawRRect(
        pillRect,
        Paint()
          ..color = (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0))
              .withValues(alpha: 0.92),
      );
      tp.paint(canvas, Offset(priceRect.left + 9, pillTop + 2));
    }

    final slot = priceRect.width / points.length;
    Offset pointAt(int index) => Offset(
      priceRect.left + slot * index + slot / 2,
      yFor(points[index].price),
    );

    final isUp = points.length < 2 || points.last.price >= points.first.price;
    final flatColor = isUp ? upTone : downTone;
    final prog = revealProgress.clamp(0.0, 1.0);
    canvas.save();
    if (prog < 1.0) {
      canvas.clipRect(
        Rect.fromLTWH(priceRect.left, 0, priceRect.width * prog, size.height),
      );
    }

    if (showAreaFill && points.length >= 2) {
      final areaPath = Path();
      final firstPt = pointAt(0);
      areaPath.moveTo(firstPt.dx, avgY);
      for (var i = 0; i < points.length; i++) {
        final pt = pointAt(i);
        areaPath.lineTo(pt.dx, pt.dy);
      }
      final lastPt = pointAt(points.length - 1);
      areaPath.lineTo(lastPt.dx, avgY);
      areaPath.close();

      if (avgY > priceRect.top + 0.5) {
        canvas.save();
        canvas.clipRect(
          Rect.fromLTRB(priceRect.left, priceRect.top, priceRect.right, avgY),
        );
        canvas.drawPath(
          areaPath,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                upTone.withValues(alpha: 0.28),
                upTone.withValues(alpha: 0.04),
              ],
            ).createShader(
              Rect.fromLTRB(
                priceRect.left,
                priceRect.top,
                priceRect.right,
                avgY,
              ),
            ),
        );
        canvas.restore();
      }

      if (priceRect.bottom > avgY + 0.5) {
        canvas.save();
        canvas.clipRect(
          Rect.fromLTRB(priceRect.left, avgY, priceRect.right, priceRect.bottom),
        );
        canvas.drawPath(
          areaPath,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                downTone.withValues(alpha: 0.04),
                downTone.withValues(alpha: 0.28),
              ],
            ).createShader(
              Rect.fromLTRB(
                priceRect.left,
                avgY,
                priceRect.right,
                priceRect.bottom,
              ),
            ),
        );
        canvas.restore();
      }
    }

    final linePath = Path();
    for (var i = 0; i < points.length; i++) {
      final pt = pointAt(i);
      if (i == 0) {
        linePath.moveTo(pt.dx, pt.dy);
      } else {
        linePath.lineTo(pt.dx, pt.dy);
      }
    }
    if (points.length >= 2) {
      final strokePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      // Above-average portion in Green
      canvas.save();
      canvas.clipRect(
        Rect.fromLTRB(
          priceRect.left - 2,
          priceRect.top - 2,
          priceRect.right + 2,
          avgY,
        ),
      );
      canvas.drawPath(linePath, strokePaint..color = upTone);
      canvas.restore();

      // Below-average portion in Red
      canvas.save();
      canvas.clipRect(
        Rect.fromLTRB(
          priceRect.left - 2,
          avgY,
          priceRect.right + 2,
          priceRect.bottom + 2,
        ),
      );
      canvas.drawPath(linePath, strokePaint..color = downTone);
      canvas.restore();
    } else if (points.length == 1) {
      canvas.drawCircle(pointAt(0), 4, Paint()..color = flatColor);
    }

    _drawOverlays(canvas, priceRect, slot, yFor, overlays, bollinger);
    canvas.restore();
    _drawPriceMarkerAndAxes(
      canvas,
      size,
      priceRect,
      rightAxisWidth,
      bottomAxisHeight,
      slot,
      points,
      yFor,
      labelColor,
      selectedIndex,
      isIntraday,
      showGrid: showGrid,
      showTooltip: showTooltip,
    );
  }

  @override
  bool shouldRepaint(covariant MarketLineChartPainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.average != average ||
      oldDelegate.gridColor != gridColor ||
      oldDelegate.labelColor != labelColor ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.isIntraday != isIntraday ||
      !_overlayListEquals(oldDelegate.overlays, overlays) ||
      !_bollingerEquals(oldDelegate.bollinger, bollinger) ||
      oldDelegate.showGrid != showGrid ||
      oldDelegate.showAverageLine != showAverageLine ||
      oldDelegate.showAreaFill != showAreaFill ||
      oldDelegate.showTooltip != showTooltip ||
      oldDelegate.revealProgress != revealProgress;
}

class MarketRsiChartPainter extends CustomPainter {
  const MarketRsiChartPainter({
    required this.values,
    required this.gridColor,
    required this.labelColor,
    required this.lineColor,
    required this.selectedIndex,
  });

  final List<double?> values;
  final Color gridColor;
  final Color labelColor;
  final Color lineColor;
  final int? selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    const padLeft = 6.0;
    const padTop = 6.0;
    const padBottom = 6.0;
    const rightAxisWidth = 72.0;
    final rect = Rect.fromLTWH(
      padLeft,
      padTop,
      math.max(1.0, size.width - padLeft - rightAxisWidth),
      math.max(1.0, size.height - padTop - padBottom),
    );
    double yFor(double v) =>
        rect.bottom - (v.clamp(0.0, 100.0) / 100.0) * rect.height;

    final y70 = yFor(70);
    final y30 = yFor(30);
    canvas.drawRect(
      Rect.fromLTRB(rect.left, y70, rect.right, y30),
      Paint()..color = lineColor.withValues(alpha: 0.06),
    );
    for (final level in [70.0, 50.0, 30.0]) {
      final y = yFor(level);
      canvas.drawLine(
        Offset(rect.left, y),
        Offset(rect.right, y),
        Paint()
          ..color =
              (level == 70
                      ? Colors.red
                      : level == 30
                      ? Colors.green
                      : gridColor)
                  .withValues(alpha: 0.5)
          ..strokeWidth = 0.8,
      );
      _drawChartText(
        canvas,
        level.toStringAsFixed(0),
        Offset(rect.right + 6, y - 6),
        labelColor,
      );
    }

    final slot = rect.width / values.length;
    _drawNullableSeries(canvas, rect, slot, yFor, values, lineColor, 1.8);

    if (selectedIndex != null &&
        selectedIndex! >= 0 &&
        selectedIndex! < values.length) {
      final cx = rect.left + slot * selectedIndex! + slot / 2;
      canvas.drawLine(
        Offset(cx, rect.top),
        Offset(cx, rect.bottom),
        Paint()
          ..color = Colors.blueGrey.withValues(alpha: 0.75)
          ..strokeWidth = 1.0,
      );
      final v = values[selectedIndex!];
      if (v != null && v.isFinite) {
        canvas.drawCircle(Offset(cx, yFor(v)), 3.5, Paint()..color = lineColor);
      }
    }
  }

  @override
  bool shouldRepaint(covariant MarketRsiChartPainter oldDelegate) =>
      !_nullableListEquals(oldDelegate.values, values) ||
      oldDelegate.gridColor != gridColor ||
      oldDelegate.labelColor != labelColor ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.selectedIndex != selectedIndex;
}

class MarketMacdChartPainter extends CustomPainter {
  const MarketMacdChartPainter({
    required this.macd,
    required this.gridColor,
    required this.labelColor,
    required this.selectedIndex,
  });

  final MacdResult macd;
  final Color gridColor;
  final Color labelColor;
  final int? selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final n = macd.macdLine.length;
    if (n == 0) return;
    const padLeft = 6.0;
    const padTop = 6.0;
    const padBottom = 6.0;
    const rightAxisWidth = 72.0;
    final rect = Rect.fromLTWH(
      padLeft,
      padTop,
      math.max(1.0, size.width - padLeft - rightAxisWidth),
      math.max(1.0, size.height - padTop - padBottom),
    );

    double minV = 0.0;
    double maxV = 0.0;
    for (var i = 0; i < n; i++) {
      for (final v in [
        macd.macdLine[i],
        macd.signalLine[i],
        macd.histogram[i],
      ]) {
        if (v != null && v.isFinite) {
          if (v < minV) minV = v;
          if (v > maxV) maxV = v;
        }
      }
    }
    final pad = (maxV - minV) == 0 ? 1.0 : (maxV - minV) * 0.1;
    minV -= pad;
    maxV += pad;
    final span = math.max(1e-6, maxV - minV);
    double yFor(double v) => rect.bottom - ((v - minV) / span) * rect.height;

    final zeroY = yFor(0).clamp(rect.top, rect.bottom);
    canvas.drawLine(
      Offset(rect.left, zeroY),
      Offset(rect.right, zeroY),
      Paint()
        ..color = gridColor.withValues(alpha: 0.75)
        ..strokeWidth = 0.9,
    );
    if ((zeroY - rect.top).abs() >= 14.0) {
      _drawChartText(
        canvas,
        maxV.toStringAsFixed(1),
        Offset(rect.right + 6, rect.top - 2),
        labelColor,
      );
    }
    _drawChartText(canvas, '0', Offset(rect.right + 6, zeroY - 6), labelColor);
    if ((rect.bottom - zeroY).abs() >= 14.0) {
      _drawChartText(
        canvas,
        minV.toStringAsFixed(1),
        Offset(rect.right + 6, rect.bottom - 10),
        labelColor,
      );
    }

    final slot = rect.width / n;
    final barWidth = math.max(1.5, math.min(9.0, slot * 0.55));
    for (var i = 0; i < n; i++) {
      final h = macd.histogram[i];
      if (h == null || !h.isFinite) continue;
      final cx = rect.left + slot * i + slot / 2;
      final hy = yFor(h);
      final top = math.min(zeroY, hy);
      final bottom = math.max(zeroY, hy);
      canvas.drawRect(
        Rect.fromLTRB(cx - barWidth / 2, top, cx + barWidth / 2, bottom),
        Paint()
          ..color = (h >= 0 ? Colors.green.shade700 : Colors.red.shade700)
              .withValues(alpha: 0.45),
      );
    }

    _drawNullableSeries(
      canvas,
      rect,
      slot,
      yFor,
      macd.macdLine,
      Colors.blue.shade600,
      1.6,
    );
    _drawNullableSeries(
      canvas,
      rect,
      slot,
      yFor,
      macd.signalLine,
      Colors.orange.shade700,
      1.5,
    );

    if (selectedIndex != null && selectedIndex! >= 0 && selectedIndex! < n) {
      final cx = rect.left + slot * selectedIndex! + slot / 2;
      canvas.drawLine(
        Offset(cx, rect.top),
        Offset(cx, rect.bottom),
        Paint()
          ..color = Colors.blueGrey.withValues(alpha: 0.75)
          ..strokeWidth = 1.0,
      );
    }
  }

  @override
  bool shouldRepaint(covariant MarketMacdChartPainter oldDelegate) =>
      !_macdEquals(oldDelegate.macd, macd) ||
      oldDelegate.gridColor != gridColor ||
      oldDelegate.labelColor != labelColor ||
      oldDelegate.selectedIndex != selectedIndex;
}

const double marketAggregationPlotInset = 4.0;

class MarketBarChartPainter extends CustomPainter {
  const MarketBarChartPainter({
    required this.values,
    required this.average,
    required this.gridColor,
    this.selectedIndex,
    this.revealProgress = 1.0,
  });

  final List<double> values;
  final double average;
  final Color gridColor;
  final int? selectedIndex;
  final double revealProgress;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final plotLeft = marketAggregationPlotInset;
    final plotRight = size.width - marketAggregationPlotInset;
    final plotWidth = math.max(1.0, plotRight - plotLeft);
    const topPad = 14.0;
    const bottomPad = 4.0;
    final usableHeight = math.max(1.0, size.height - topPad - bottomPad);
    final baselineY = size.height - bottomPad;

    for (var i = 0; i <= 3; i++) {
      final y = topPad + usableHeight * i / 3;
      canvas.drawLine(
        Offset(plotLeft, y),
        Offset(plotRight, y),
        Paint()..color = gridColor.withValues(alpha: 0.65),
      );
    }

    final maxValue = values.reduce(math.max);
    final slot = plotWidth / values.length;
    final barWidth = math.min(34.0, math.max(6.0, slot * 0.62)).toDouble();
    final prog = revealProgress.clamp(0.0, 1.0);

    if (maxValue > 0 && average.isFinite && average > 0) {
      final avgY =
          (baselineY - (average / maxValue).clamp(0.0, 1.0) * usableHeight)
              .clamp(topPad, baselineY);
      final dashPaint = Paint()
        ..color = Colors.blueGrey.withValues(alpha: 0.55)
        ..strokeWidth = 1.0;
      for (double x = plotLeft; x < plotRight; x += 8) {
        canvas.drawLine(
          Offset(x, avgY),
          Offset(math.min(x + 4.5, plotRight), avgY),
          dashPaint,
        );
      }
    }

    for (var i = 0; i < values.length; i++) {
      final barProg = ChartMath.staggeredBarProgress(prog, i, values.length);
      final height = maxValue <= 0
          ? 0.0
          : (values[i] / maxValue).clamp(0.0, 1.0) * usableHeight * barProg;
      final clampedHeight = math.max(3.0, height);
      final barLeft = plotLeft + i * slot + (slot - barWidth) / 2;
      final rect = Rect.fromLTWH(
        barLeft,
        baselineY - clampedHeight,
        barWidth,
        clampedHeight,
      );
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          rect,
          topLeft: const Radius.circular(5),
          topRight: const Radius.circular(5),
        ),
        Paint()
          ..color =
              (values[i] >= average
                      ? Colors.green.shade700
                      : Colors.red.shade700)
                  .withValues(alpha: selectedIndex == i ? 1 : .82),
      );
      if (selectedIndex == i) {
        canvas.drawLine(
          Offset(rect.center.dx, topPad),
          Offset(rect.center.dx, baselineY),
          Paint()
            ..color = values[i] >= average
                ? Colors.green.shade700
                : Colors.red.shade700
            ..strokeWidth = 1.2,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant MarketBarChartPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.average != average ||
      oldDelegate.gridColor != gridColor ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.revealProgress != revealProgress;
}

class MarketMovementChartPainter extends CustomPainter {
  const MarketMovementChartPainter({
    required this.values,
    required this.gridColor,
    this.selectedIndex,
    this.revealProgress = 1.0,
  });

  final List<double> values;
  final Color gridColor;
  final int? selectedIndex;
  final double revealProgress;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final plotLeft = marketAggregationPlotInset;
    final plotRight = size.width - marketAggregationPlotInset;
    final plotWidth = math.max(1.0, plotRight - plotLeft);
    final middle = size.height / 2;
    canvas.drawLine(
      Offset(plotLeft, middle),
      Offset(plotRight, middle),
      Paint()
        ..color = gridColor
        ..strokeWidth = 1,
    );
    final maxAbs = values.map((value) => value.abs()).reduce(math.max);
    final safeMax = maxAbs <= 1e-9 ? 1.0 : maxAbs;
    final slot = plotWidth / values.length;
    final prog = revealProgress.clamp(0.0, 1.0);
    for (var i = 0; i < values.length; i++) {
      final value = values[i];
      final barProg = ChartMath.staggeredBarProgress(prog, i, values.length);
      final height =
          (value.abs() / safeMax).clamp(0.0, 1.0) *
          (size.height * .42) *
          barProg;
      final rect = Rect.fromLTWH(
        plotLeft + i * slot + slot * .12,
        value >= 0 ? middle - height : middle,
        math.min(34.0, math.max(1.5, slot * .76)).toDouble(),
        math.max(1.5, height),
      );
      canvas.drawRect(
        rect,
        Paint()
          ..color = value >= 0 ? Colors.green.shade700 : Colors.red.shade700,
      );
      if (selectedIndex == i) {
        canvas.drawRect(
          rect.inflate(2),
          Paint()
            ..color = Colors.green.withValues(alpha: .28)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant MarketMovementChartPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.gridColor != gridColor ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.revealProgress != revealProgress;
}

const List<Color> marketComparisonColors = [
  Color(0xFF2878B5), // Blue
  Color(0xFFF39C35), // Orange
  Color(0xFF9254C8), // Purple
  Color(0xFF16A6A1), // Teal
  Color(0xFF8A6D3B), // Brown
];

class MarketComparisonLegend extends StatelessWidget {
  const MarketComparisonLegend({
    super.key,
    required this.series,
    this.keys,
    this.localizedNames,
  });

  final Map<String, List<HistoricalPricePoint>> series;
  final List<String>? keys;
  final Map<String, String>? localizedNames;

  @override
  Widget build(BuildContext context) {
    final names = keys ?? const ['Gold 24K', 'Silver'];
    return Wrap(
      spacing: 14,
      children: [
        for (var i = 0; i < names.length; i++)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color:
                      marketComparisonColors[i % marketComparisonColors.length],
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                '${localizedNames?[names[i]] ?? names[i]} (${series[names[i]]?.length ?? 0})',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
      ],
    );
  }
}

class MarketComparisonChartPainter extends CustomPainter {
  const MarketComparisonChartPainter({
    required this.series,
    required this.gridColor,
    this.selectedIndex,
    this.revealProgress = 1.0,
  });

  final Map<String, List<double>> series;
  final Color gridColor;
  final int? selectedIndex;
  final double revealProgress;

  @override
  void paint(Canvas canvas, Size size) {
    const pad = 12.0;
    final rect = Rect.fromLTRB(
      pad,
      pad,
      math.max(pad + 1, size.width - pad),
      math.max(pad + 1, size.height - pad),
    );
    for (var i = 0; i <= 3; i++) {
      final y = rect.top + rect.height * i / 3;
      canvas.drawLine(
        Offset(rect.left, y),
        Offset(rect.right, y),
        Paint()..color = gridColor,
      );
    }
    final allValues = series.values
        .expand((values) => values)
        .where((v) => v.isFinite)
        .toList();
    if (allValues.isEmpty) return;
    final minValue = math.min(100.0, allValues.reduce(math.min)).toDouble();
    final maxValue = math.max(100.0, allValues.reduce(math.max)).toDouble();
    final span = (maxValue - minValue).abs() <= 1e-9
        ? 1.0
        : (maxValue - minValue).toDouble();
    final prog = revealProgress.clamp(0.0, 1.0);
    canvas.save();
    if (prog < 1.0) {
      canvas.clipRect(
        Rect.fromLTWH(rect.left, 0, rect.width * prog, size.height),
      );
    }
    var seriesIndex = 0;
    for (final entry in series.entries) {
      final values = entry.value;
      final lineColor =
          marketComparisonColors[seriesIndex % marketComparisonColors.length];
      seriesIndex++;
      if (values.length < 2) continue;
      Offset at(int i) => Offset(
        rect.left + rect.width * i / (values.length - 1),
        rect.bottom - (values[i] - minValue) / span * rect.height,
      );
      for (var i = 1; i < values.length; i++) {
        if (!values[i - 1].isFinite || !values[i].isFinite) continue;
        final a = at(i - 1);
        final b = at(i);
        canvas.drawLine(
          a,
          b,
          Paint()
            ..color = lineColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..strokeCap = StrokeCap.round,
        );
      }
      if (selectedIndex != null &&
          selectedIndex! < values.length &&
          values[selectedIndex!].isFinite) {
        final selected = at(selectedIndex!);
        canvas.drawLine(
          Offset(selected.dx, rect.top),
          Offset(selected.dx, rect.bottom),
          Paint()
            ..color = gridColor
            ..strokeWidth = 1.2,
        );
        canvas.drawCircle(selected, 4.5, Paint()..color = lineColor);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant MarketComparisonChartPainter oldDelegate) =>
      oldDelegate.series != series ||
      oldDelegate.gridColor != gridColor ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.revealProgress != revealProgress;
}
