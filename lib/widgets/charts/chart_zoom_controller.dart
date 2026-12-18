import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// Inclusive index window inside a dataset returned by [ChartZoomController.slice].
class ChartVisibleWindow {
  final int startIndex;
  final int endIndex;
  final int totalCount;

  const ChartVisibleWindow({
    required this.startIndex,
    required this.endIndex,
    required this.totalCount,
  });

  int get visibleCount =>
      totalCount == 0 ? 0 : math.max(0, endIndex - startIndex + 1);

  bool get isEmpty => totalCount <= 0;
  bool get isSinglePoint => visibleCount == 1;
}

/// Manages fractional horizontal zoom and pan state `[startFraction, endFraction]`
/// across one or more synchronized charts.
class ChartZoomController extends ChangeNotifier {
  double _startFraction;
  double _endFraction;
  final double minSpan;

  ChartZoomController({
    double initialStart = 0.0,
    double initialEnd = 1.0,
    this.minSpan = 0.03,
  }) : _startFraction = initialStart.clamp(0.0, 0.99),
       _endFraction = initialEnd.clamp(0.01, 1.0) {
    if (_endFraction <= _startFraction) {
      _startFraction = 0.0;
      _endFraction = 1.0;
    }
  }

  double get startFraction => _startFraction;
  double get endFraction => _endFraction;
  double get span => (_endFraction - _startFraction).clamp(0.001, 1.0);
  double get zoomLevel => (1.0 / span).clamp(1.0, 100.0);
  bool get isZoomed => _startFraction > 0.0005 || _endFraction < 0.9995;

  double _effectiveMinSpan(int totalCount, {int minVisibleItems = 2}) {
    if (totalCount <= minVisibleItems) return 1.0;
    final byItems = minVisibleItems / totalCount;
    return math.max(minSpan, byItems).clamp(0.02, 1.0);
  }

  /// Zooms in (`scaleFactor > 1`) or out (`scaleFactor < 1`) anchored at
  /// normalized viewport X position [focalFraction] in `0.0..1.0`.
  void zoomBy(
    double scaleFactor, {
    double focalFraction = 0.5,
    int totalCount = 100,
    int minVisibleItems = 3,
  }) {
    if (!scaleFactor.isFinite || scaleFactor <= 0) return;
    final focal = focalFraction.isFinite
        ? focalFraction.clamp(0.0, 1.0)
        : 0.5;
    final minAllowedSpan = _effectiveMinSpan(
      totalCount,
      minVisibleItems: minVisibleItems,
    );
    final currentSpan = span;
    final nextSpan = (currentSpan / scaleFactor).clamp(minAllowedSpan, 1.0);
    if ((nextSpan - currentSpan).abs() < 1e-6 &&
        (nextSpan >= 0.9999 || nextSpan <= minAllowedSpan + 1e-6)) {
      if (nextSpan >= 0.9999 && isZoomed) {
        reset();
      }
      return;
    }

    final anchorDataPos = _startFraction + focal * currentSpan;
    var nextStart = anchorDataPos - focal * nextSpan;
    var nextEnd = nextStart + nextSpan;

    if (nextStart < 0.0) {
      nextEnd = math.min(1.0, nextEnd - nextStart);
      nextStart = 0.0;
    }
    if (nextEnd > 1.0) {
      nextStart = math.max(0.0, nextStart - (nextEnd - 1.0));
      nextEnd = 1.0;
    }

    if ((nextStart - _startFraction).abs() < 1e-6 &&
        (nextEnd - _endFraction).abs() < 1e-6) {
      return;
    }
    _startFraction = nextStart;
    _endFraction = nextEnd;
    notifyListeners();
  }

  void zoomIn({
    double focalFraction = 0.5,
    int totalCount = 100,
    int minVisibleItems = 3,
  }) {
    zoomBy(
      1.35,
      focalFraction: focalFraction,
      totalCount: totalCount,
      minVisibleItems: minVisibleItems,
    );
  }

  void zoomOut({
    double focalFraction = 0.5,
    int totalCount = 100,
    int minVisibleItems = 3,
  }) {
    zoomBy(
      1.0 / 1.35,
      focalFraction: focalFraction,
      totalCount: totalCount,
      minVisibleItems: minVisibleItems,
    );
  }

  /// Shifts the zoomed window by [deltaFraction] (positive pans right/forward).
  void panByFraction(double deltaFraction) {
    if (!deltaFraction.isFinite || !isZoomed) return;
    final currentSpan = span;
    var nextStart = (_startFraction + deltaFraction).clamp(0.0, 1.0 - currentSpan);
    var nextEnd = (nextStart + currentSpan).clamp(currentSpan, 1.0);
    if (nextEnd > 1.0) {
      nextEnd = 1.0;
      nextStart = (1.0 - currentSpan).clamp(0.0, 1.0);
    }
    if ((nextStart - _startFraction).abs() < 1e-6 &&
        (nextEnd - _endFraction).abs() < 1e-6) {
      return;
    }
    _startFraction = nextStart;
    _endFraction = nextEnd;
    notifyListeners();
  }

  /// Sets an exact fractional window `[startFraction, endFraction]`.
  void setWindow(double startFraction, double endFraction) {
    final s = startFraction.isFinite ? startFraction.clamp(0.0, 0.98) : 0.0;
    final e = endFraction.isFinite
        ? endFraction.clamp(s + 0.01, 1.0)
        : 1.0;
    if ((s - _startFraction).abs() < 1e-6 && (e - _endFraction).abs() < 1e-6) {
      return;
    }
    _startFraction = s;
    _endFraction = e;
    notifyListeners();
  }

  /// Focuses on the most recent [visibleCount] items out of [totalCount].
  void showLastItems(int visibleCount, int totalCount) {
    if (totalCount <= 0 || visibleCount <= 0 || visibleCount >= totalCount) {
      reset();
      return;
    }
    final start = ((totalCount - visibleCount) / totalCount).clamp(0.0, 0.98);
    setWindow(start, 1.0);
  }

  void reset() {
    if (!isZoomed) return;
    _startFraction = 0.0;
    _endFraction = 1.0;
    notifyListeners();
  }

  /// Maps current normalized fractions into concrete list indices safely.
  ChartVisibleWindow slice(int totalCount, {int minVisibleItems = 2}) {
    if (totalCount <= 0) {
      return const ChartVisibleWindow(
        startIndex: 0,
        endIndex: -1,
        totalCount: 0,
      );
    }
    if (totalCount == 1) {
      return const ChartVisibleWindow(
        startIndex: 0,
        endIndex: 0,
        totalCount: 1,
      );
    }
    final effectiveMin = math.min(totalCount, math.max(1, minVisibleItems));
    var start = (_startFraction * totalCount).floor().clamp(0, totalCount - 1);
    var end = ((_endFraction * totalCount).ceil() - 1).clamp(start, totalCount - 1);
    while ((end - start + 1) < effectiveMin) {
      if (start > 0) {
        start--;
      } else if (end < totalCount - 1) {
        end++;
      } else {
        break;
      }
    }
    return ChartVisibleWindow(
      startIndex: start,
      endIndex: end,
      totalCount: totalCount,
    );
  }
}
