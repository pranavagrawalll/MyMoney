import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/widgets/charts/chart_zoom_controller.dart';

typedef ZoomableChartBuilder = Widget Function(
  BuildContext context,
  ChartVisibleWindow window,
  int? hoveredVisibleIndex,
);

/// Universal zoom/pan/inspect wrapper for MyMoney charts.
///
/// Supports:
/// - Touch & trackpad pinch-to-zoom (`onScaleUpdate` / `PointerScaleEvent`)
/// - Desktop mouse-wheel zoom around the hovered X coordinate (`PointerScrollEvent`)
/// - Horizontal pan dragging when zoomed in (or crosshair scrubbing at 1.0x)
/// - Hover & tap index inspection + Double-tap reset
/// - Compact `+` / `−` / `Reset` controls so desktop & mobile users always have
///   obvious, zero-fail zoom control without interfering with page scrolling.
class InteractiveChartViewport extends StatefulWidget {
  final int itemCount;
  final int minVisibleItems;
  final double height;
  final double leftPlotInset;
  final double rightPlotInset;
  final ChartZoomController? controller;
  final ZoomableChartBuilder builder;
  final Widget Function(
    BuildContext context,
    ChartVisibleWindow window,
    int visibleIndex,
    double anchorFractionX,
  )?
  tooltipBuilder;
  final String? title;
  final String? subtitle;
  final bool showZoomControls;
  final List<Widget> headerTrailing;
  final ValueChanged<int?>? onGlobalIndexChanged;

  const InteractiveChartViewport({
    super.key,
    required this.itemCount,
    required this.builder,
    this.minVisibleItems = 2,
    this.height = 230,
    this.leftPlotInset = 44,
    this.rightPlotInset = 10,
    this.controller,
    this.tooltipBuilder,
    this.title,
    this.subtitle,
    this.showZoomControls = true,
    this.headerTrailing = const [],
    this.onGlobalIndexChanged,
  });

  @override
  State<InteractiveChartViewport> createState() =>
      _InteractiveChartViewportState();
}

class _InteractiveChartViewportState extends State<InteractiveChartViewport> {
  late ChartZoomController _internalController;
  int? _hoveredVisibleIndex;
  bool _announceSelectedPoint = false;
  double _lastScale = 1.0;
  double? _lastPanFocalX;
  bool _isPinching = false;

  ChartZoomController get _zoom => widget.controller ?? _internalController;

  @override
  void initState() {
    super.initState();
    _internalController = ChartZoomController();
  }

  @override
  void dispose() {
    _internalController.dispose();
    super.dispose();
  }

  double _plotWidth(double totalWidth) =>
      math.max(1.0, totalWidth - widget.leftPlotInset - widget.rightPlotInset);

  double _fractionForX(double localX, double totalWidth) {
    final w = _plotWidth(totalWidth);
    return ((localX - widget.leftPlotInset) / w).clamp(0.0, 1.0);
  }

  int? _visibleIndexForX(
    double localX,
    double totalWidth,
    ChartVisibleWindow window,
  ) {
    if (window.visibleCount <= 0) return null;
    if (window.visibleCount == 1) return 0;
    final frac = ((localX - widget.leftPlotInset) / _plotWidth(totalWidth))
        .clamp(0.0, 0.99999);
    return (frac * window.visibleCount).floor().clamp(
      0,
      window.visibleCount - 1,
    );
  }

  void _updateHover(
    int? visIdx,
    ChartVisibleWindow window, {
    bool announce = false,
  }) {
    if (visIdx == _hoveredVisibleIndex && announce == _announceSelectedPoint) {
      return;
    }
    setState(() {
      _hoveredVisibleIndex = visIdx;
      _announceSelectedPoint = announce;
    });
    if (widget.onGlobalIndexChanged != null) {
      if (visIdx == null || window.visibleCount <= 0) {
        widget.onGlobalIndexChanged!(null);
      } else {
        widget.onGlobalIndexChanged!(
          (window.startIndex + visIdx).clamp(0, window.totalCount - 1),
        );
      }
    }
  }

  int? _selectedGlobalIndex(ChartVisibleWindow window) {
    final visibleIndex = _hoveredVisibleIndex;
    if (visibleIndex == null || visibleIndex >= window.visibleCount) {
      return null;
    }
    return window.startIndex + visibleIndex;
  }

  void _selectAccessiblePoint(int direction, ChartVisibleWindow window) {
    if (window.visibleCount == 0) return;
    final selectedIndex = _selectedGlobalIndex(window);
    final nextIndex = selectedIndex == null
        ? (direction > 0 ? window.startIndex : window.endIndex)
        : (selectedIndex + direction)
              .clamp(window.startIndex, window.endIndex)
              .toInt();
    _updateHover(nextIndex - window.startIndex, window, announce: true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: _zoom,
      builder: (context, _) {
        final window = _zoom.slice(
          widget.itemCount,
          minVisibleItems: widget.minVisibleItems,
        );
        final activeVisibleIdx =
            _hoveredVisibleIndex != null &&
                _hoveredVisibleIndex! < window.visibleCount
            ? _hoveredVisibleIndex
            : null;
        final canZoomOut = _zoom.isZoomed;
        final canZoomIn = window.visibleCount > widget.minVisibleItems;
        final selectedGlobalIndex = _selectedGlobalIndex(window);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.title != null ||
                widget.showZoomControls ||
                widget.headerTrailing.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    if (widget.title != null)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.title!,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (widget.subtitle != null)
                            Text(
                              widget.subtitle!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ...widget.headerTrailing,
                    if (widget.showZoomControls && widget.itemCount > 1)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest
                              .withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: theme.colorScheme.outline.withValues(
                              alpha: 0.28,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _ZoomIconButton(
                              tooltip: 'Zoom out',
                              icon: Icons.remove_rounded,
                              onPressed: canZoomOut
                                  ? () => _zoom.zoomOut(
                                      totalCount: widget.itemCount,
                                      minVisibleItems: widget.minVisibleItems,
                                    )
                                  : null,
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              child: Text(
                                '${_zoom.zoomLevel.toStringAsFixed(_zoom.zoomLevel >= 10 ? 0 : 1)}x',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: _zoom.isZoomed
                                      ? theme.colorScheme.primary
                                      : theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                            _ZoomIconButton(
                              tooltip: 'Zoom in',
                              icon: Icons.add_rounded,
                              onPressed: canZoomIn
                                  ? () => _zoom.zoomIn(
                                      totalCount: widget.itemCount,
                                      minVisibleItems: widget.minVisibleItems,
                                    )
                                  : null,
                            ),
                            if (_zoom.isZoomed)
                              _ZoomIconButton(
                                tooltip: 'Reset zoom',
                                icon: Icons.fit_screen_rounded,
                                onPressed: _zoom.reset,
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            SizedBox(
              height: widget.height,
              width: double.infinity,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  return Semantics(
                    key: const Key('interactive-chart-data-semantics'),
                    container: true,
                    label: widget.title == null
                        ? 'Interactive chart'
                        : '${widget.title} chart',
                    value: selectedGlobalIndex == null
                        ? widget.subtitle ?? '${widget.itemCount} data points'
                        : 'Data point ${selectedGlobalIndex + 1} of ${widget.itemCount}',
                    hint: widget.itemCount > 1
                        ? 'Use the previous and next data point accessibility actions to inspect the chart.'
                        : null,
                    liveRegion: _announceSelectedPoint,
                    customSemanticsActions: widget.itemCount > 1
                        ? {
                            CustomSemanticsAction(
                              label: 'Select previous data point',
                            ): () =>
                                _selectAccessiblePoint(-1, window),
                            CustomSemanticsAction(
                              label: 'Select next data point',
                            ): () =>
                                _selectAccessiblePoint(1, window),
                          }
                        : const {},
                    child: Listener(
                      onPointerSignal: (event) {
                        if (widget.itemCount <= 1) return;
                        if (event is PointerScrollEvent) {
                          final dy = event.scrollDelta.dy;
                          final dx = event.scrollDelta.dx;
                          final isVertical = dy.abs() >= dx.abs();
                          // Do not hijack unzoomed downward page scroll on desktop.
                          if (isVertical && !_zoom.isZoomed && dy > 0) {
                            return;
                          }
                          GestureBinding.instance.pointerSignalResolver
                              .register(event, (resolved) {
                                final scroll = resolved as PointerScrollEvent;
                                if (scroll.scrollDelta.dy.abs() >=
                                    scroll.scrollDelta.dx.abs()) {
                                  final deltaY = scroll.scrollDelta.dy;
                                  if (deltaY == 0) return;
                                  final focal = _fractionForX(
                                    scroll.localPosition.dx,
                                    width,
                                  );
                                  // Scroll up (< 0) zooms in; scroll down (> 0) zooms out.
                                  final factor = deltaY < 0 ? 1.18 : 1.0 / 1.18;
                                  _zoom.zoomBy(
                                    factor,
                                    focalFraction: focal,
                                    totalCount: widget.itemCount,
                                    minVisibleItems: widget.minVisibleItems,
                                  );
                                } else if (_zoom.isZoomed &&
                                    scroll.scrollDelta.dx != 0) {
                                  final dxFrac =
                                      (scroll.scrollDelta.dx /
                                          _plotWidth(width)) *
                                      _zoom.span;
                                  _zoom.panByFraction(dxFrac);
                                }
                              });
                        } else if (event is PointerScaleEvent) {
                          GestureBinding.instance.pointerSignalResolver
                              .register(event, (resolved) {
                                final scaleEvent =
                                    resolved as PointerScaleEvent;
                                if (scaleEvent.scale.isFinite &&
                                    scaleEvent.scale > 0) {
                                  final focal = _fractionForX(
                                    scaleEvent.localPosition.dx,
                                    width,
                                  );
                                  _zoom.zoomBy(
                                    scaleEvent.scale,
                                    focalFraction: focal,
                                    totalCount: widget.itemCount,
                                    minVisibleItems: widget.minVisibleItems,
                                  );
                                }
                              });
                        }
                      },
                      child: MouseRegion(
                        cursor: _zoom.isZoomed
                            ? SystemMouseCursors.grab
                            : SystemMouseCursors.precise,
                        onExit: (_) => _updateHover(null, window),
                        onHover: (event) {
                          _updateHover(
                            _visibleIndexForX(
                              event.localPosition.dx,
                              width,
                              window,
                            ),
                            window,
                          );
                        },
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapDown: (details) => _updateHover(
                            _visibleIndexForX(
                              details.localPosition.dx,
                              width,
                              window,
                            ),
                            window,
                          ),
                          onDoubleTap: _zoom.isZoomed
                              ? _zoom.reset
                              : () => _zoom.zoomIn(
                                  totalCount: widget.itemCount,
                                  minVisibleItems: widget.minVisibleItems,
                                ),
                          onScaleStart: (details) {
                            _lastScale = 1.0;
                            _lastPanFocalX = details.localFocalPoint.dx;
                            _isPinching = details.pointerCount >= 2;
                          },
                          onScaleUpdate: (details) {
                            if (details.pointerCount >= 2 ||
                                (details.scale - 1.0).abs() > 0.015) {
                              _isPinching = true;
                              final stepScale = details.scale / _lastScale;
                              _lastScale = details.scale;
                              if (stepScale.isFinite && stepScale > 0) {
                                final focal = _fractionForX(
                                  details.localFocalPoint.dx,
                                  width,
                                );
                                _zoom.zoomBy(
                                  stepScale,
                                  focalFraction: focal,
                                  totalCount: widget.itemCount,
                                  minVisibleItems: widget.minVisibleItems,
                                );
                              }
                              return;
                            }
                            if (!_isPinching && _zoom.isZoomed) {
                              final prevX =
                                  _lastPanFocalX ?? details.localFocalPoint.dx;
                              final dx = details.localFocalPoint.dx - prevX;
                              _lastPanFocalX = details.localFocalPoint.dx;
                              final deltaFrac =
                                  -(dx / _plotWidth(width)) * _zoom.span;
                              _zoom.panByFraction(deltaFrac);
                            } else if (!_isPinching) {
                              _updateHover(
                                _visibleIndexForX(
                                  details.localFocalPoint.dx,
                                  width,
                                  window,
                                ),
                                window,
                              );
                            }
                          },
                          onScaleEnd: (_) {
                            _lastScale = 1.0;
                            _lastPanFocalX = null;
                            _isPinching = false;
                          },
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              RepaintBoundary(
                                child: widget.builder(
                                  context,
                                  window,
                                  activeVisibleIdx,
                                ),
                              ),
                              if (activeVisibleIdx != null &&
                                  widget.tooltipBuilder != null &&
                                  window.visibleCount > 0)
                                widget.tooltipBuilder!(
                                  context,
                                  window,
                                  activeVisibleIdx,
                                  window.visibleCount <= 1
                                      ? 0.5
                                      : activeVisibleIdx /
                                            (window.visibleCount - 1),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ZoomIconButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;

  const _ZoomIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: SizedBox.square(
        dimension: 48,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onPressed,
          child: Center(
            child: Icon(
              icon,
              size: 16,
              color: onPressed == null
                  ? Theme.of(context).disabledColor
                  : Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
