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

/// Manages fractional horizontal zoom and pan state across one or more
/// synchronized charts.
///
/// Supports BOTH:
/// - **Zoom in** (`1.0x` → `maxZoom`, default `5.0x`): narrows the visible
///   window `[startFraction, endFraction]` inside `0.0..1.0` and allows smooth
///   horizontal panning.
/// - **Zoom out** (`minZoom`, default `0.25x` → `1.0x`): keeps the full dataset
///   visible while exposing a horizontal overview scale `< 1.0x` so users can
///   inspect the entire history comfortably with breathing room.
class ChartZoomController extends ChangeNotifier {
  double _startFraction;
  double _endFraction;
  double _zoomOutScale;
  final double minSpan;
  final double minZoom;
  final double maxZoom;

  ChartZoomController({
    double initialStart = 0.0,
    double initialEnd = 1.0,
    this.minSpan = 0.03,
    this.minZoom = 0.25,
    this.maxZoom = 5.0,
  }) : _startFraction = initialStart.clamp(0.0, 0.99),
       _endFraction = initialEnd.clamp(0.01, 1.0),
       _zoomOutScale = 1.0 {
    if (_endFraction <= _startFraction) {
      _startFraction = 0.0;
      _endFraction = 1.0;
    }
  }

  double get startFraction => _startFraction;
  double get endFraction => _endFraction;
  double get span => (_endFraction - _startFraction).clamp(0.001, 1.0);

  /// Real zoom level across `[minZoom, maxZoom]` (default `0.25..5.0`).
  /// Values `< 1.0` represent zoomed-out full-history overview mode.
  double get zoomLevel {
    if (_zoomOutScale < 0.9995) {
      return _zoomOutScale.clamp(minZoom, 1.0);
    }
    return (1.0 / span).clamp(1.0, maxZoom);
  }

  /// Scale factor applied horizontally when zoomed out (`minZoom..1.0`).
  /// Always `1.0` when at default zoom or zoomed in.
  double get zoomOutScale => _zoomOutScale.clamp(minZoom, 1.0);

  bool get isZoomedIn => _startFraction > 0.0005 || _endFraction < 0.9995;
  bool get isZoomedOut => _zoomOutScale < 0.9995;
  bool get isZoomed => isZoomedIn || isZoomedOut;
  bool get isDefaultZoom => !isZoomed;

  double _effectiveMinSpan(int totalCount, {int minVisibleItems = 2}) {
    final byMaxZoom = (1.0 / maxZoom).clamp(0.02, 1.0);
    if (totalCount <= minVisibleItems) return byMaxZoom;
    final byItems = minVisibleItems / totalCount;
    return math.max(math.max(minSpan, byItems), byMaxZoom).clamp(0.02, 1.0);
  }

  /// Whether further zoom-out is allowed.
  bool canZoomOut() => zoomLevel > minZoom + 0.005;

  /// Whether further zoom-in is allowed for [totalCount].
  bool canZoomIn({int totalCount = 100, int minVisibleItems = 3}) {
    if (isZoomedOut) return true;
    final minAllowedSpan = _effectiveMinSpan(
      totalCount,
      minVisibleItems: minVisibleItems,
    );
    return span > minAllowedSpan + 0.005 && zoomLevel < maxZoom - 0.005;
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

    final currentZoom = zoomLevel;
    final nextZoom = (currentZoom * scaleFactor).clamp(minZoom, maxZoom);

    // Snap cleanly to 1.0x when crossing the boundary.
    if ((nextZoom - 1.0).abs() < 0.025) {
      if (isZoomed) reset();
      return;
    }

    // Zoom-out overview regime (0.25x .. <1.0x): full dataset visible.
    if (nextZoom < 1.0) {
      if ((nextZoom - _zoomOutScale).abs() < 1e-4 && !isZoomedIn) return;
      _zoomOutScale = nextZoom;
      _startFraction = 0.0;
      _endFraction = 1.0;
      notifyListeners();
      return;
    }

    // Zoom-in regime (>1.0x .. maxZoom): narrow fractional window.
    final wasZoomedOut = isZoomedOut;
    _zoomOutScale = 1.0;
    final focal = focalFraction.isFinite
        ? focalFraction.clamp(0.0, 1.0)
        : 0.5;
    final minAllowedSpan = _effectiveMinSpan(
      totalCount,
      minVisibleItems: minVisibleItems,
    );
    final currentSpan = wasZoomedOut ? 1.0 : span;
    final nextSpan = (1.0 / nextZoom).clamp(minAllowedSpan, 1.0);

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

    if (!wasZoomedOut &&
        (nextStart - _startFraction).abs() < 1e-6 &&
        (nextEnd - _endFraction).abs() < 1e-6) {
      return;
    }
    _startFraction = nextStart;
    _endFraction = nextEnd;
    notifyListeners();
  }

  /// Sets an exact zoom level in `[minZoom, maxZoom]`.
  void setZoomLevel(
    double targetZoom, {
    double focalFraction = 0.5,
    int totalCount = 100,
    int minVisibleItems = 3,
  }) {
    if (!targetZoom.isFinite || targetZoom <= 0) return;
    final factor = targetZoom / zoomLevel;
    zoomBy(
      factor,
      focalFraction: focalFraction,
      totalCount: totalCount,
      minVisibleItems: minVisibleItems,
    );
  }

  void zoomIn({
    double focalFraction = 0.5,
    int totalCount = 100,
    int minVisibleItems = 3,
  }) {
    final step = isZoomedOut ? 1.33 : 1.35;
    zoomBy(
      step,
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
    if (!deltaFraction.isFinite || !isZoomedIn) return;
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
    if (!isZoomedOut &&
        (s - _startFraction).abs() < 1e-6 &&
        (e - _endFraction).abs() < 1e-6) {
      return;
    }
    _zoomOutScale = 1.0;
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
    _zoomOutScale = 1.0;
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
    if (totalCount == 1 || isZoomedOut) {
      return ChartVisibleWindow(
        startIndex: 0,
        endIndex: totalCount - 1,
        totalCount: totalCount,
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
