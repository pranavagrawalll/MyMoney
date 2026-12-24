import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart' show HardwareKeyboard;
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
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
/// - Touch horizontal pan when zoomed in (or crosshair scrubbing at 1.0x)
/// - Hover inspection; touch tap selection and double-tap reset
/// - Compact `+` / `−` / `Reset` controls so desktop & mobile users can zoom
///   without interfering with page scrolling.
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
  bool get _supportsTouchScaleGestures =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  bool get _usesPhoneAdaptiveLayout =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  double _chartHeight(
    BuildContext context,
    double availableWidth,
    double parentMaxHeight,
  ) {
    if (!_usesPhoneAdaptiveLayout) return widget.height;

    final media = MediaQuery.of(context);
    final screenWidth = math.max(
      1.0,
      math.min(availableWidth, media.size.width - media.viewPadding.horizontal),
    );
    final screenHeight = math.max(
      1.0,
      media.size.height -
          media.viewPadding.vertical -
          media.viewInsets.vertical,
    );
    final widthScale = (screenWidth / 390).clamp(0.75, 1.3);
    final heightScale = (screenHeight / 844).clamp(0.65, 1.25);
    final aspectScale = math
        .sqrt(((screenWidth / screenHeight) / (390 / 844)).clamp(0.65, 1.5))
        .clamp(0.8, 1.2);
    final scale = math
        .pow(widthScale * heightScale * aspectScale, 1 / 3)
        .toDouble();
    final minHeight = math.max(150.0, widget.height * 0.8);
    final maxHeight = math.max(
      minHeight,
      math.min(360.0, widget.height * 1.25),
    );
    final availableMaxHeight = parentMaxHeight.isFinite
        ? math.min(maxHeight, parentMaxHeight)
        : maxHeight;
    final availableMinHeight = math.min(minHeight, availableMaxHeight);

    return (widget.height * scale)
        .clamp(availableMinHeight, availableMaxHeight)
        .toDouble();
  }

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
    final l10n = AppLocalizations.of(context);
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
        final canZoomOut = _zoom.canZoomOut();
        final canZoomIn = _zoom.canZoomIn(
          totalCount: widget.itemCount,
          minVisibleItems: widget.minVisibleItems,
        );
        final selectedGlobalIndex = _selectedGlobalIndex(window);
        final zoomLabel =
            '${_zoom.zoomLevel.toStringAsFixed(_zoom.zoomLevel < 1.0 ? 2 : (_zoom.zoomLevel >= 10 ? 0 : 1))}x';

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
                              tooltip: l10n.zoomOutTooltip,
                              icon: Icons.remove_rounded,
                              onPressed: canZoomOut
                                  ? () => _zoom.zoomOut(
                                      totalCount: widget.itemCount,
                                      minVisibleItems: widget.minVisibleItems,
                                    )
                                  : null,
                            ),
                            Tooltip(
                              message: _zoom.isZoomed
                                  ? l10n.resetZoomTooltip
                                  : l10n.defaultZoomTooltip,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(6),
                                onTap: _zoom.isZoomed ? _zoom.reset : null,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 4,
                                  ),
                                  child: Text(
                                    zoomLabel,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: _zoom.isZoomed
                                          ? theme.colorScheme.primary
                                          : theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            _ZoomIconButton(
                              tooltip: l10n.zoomInTooltip,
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
                                tooltip: l10n.resetZoomTooltip,
                                icon: Icons.fit_screen_rounded,
                                onPressed: _zoom.reset,
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            LayoutBuilder(
              builder: (context, viewportConstraints) {
                final chartHeight = _chartHeight(
                  context,
                  viewportConstraints.maxWidth,
                  viewportConstraints.maxHeight,
                );
                return SizedBox(
                  height: chartHeight,
                  width: double.infinity,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth;
                      return Semantics(
                        key: const Key('interactive-chart-data-semantics'),
                        container: true,
                        label: widget.title == null
                            ? l10n.chartInteractiveLabel
                            : l10n.chartTitleLabel(widget.title!),
                        value: selectedGlobalIndex == null
                            ? widget.subtitle ??
                                  l10n.chartDataPointCount(widget.itemCount)
                            : l10n.chartSelectedDataPoint(
                                selectedGlobalIndex + 1,
                                widget.itemCount,
                              ),
                        hint: widget.itemCount > 1
                            ? l10n.chartPointNavigationHint
                            : null,
                        liveRegion: _announceSelectedPoint,
                        customSemanticsActions: widget.itemCount > 1
                            ? {
                                CustomSemanticsAction(
                                  label: l10n.chartSelectPreviousPoint,
                                ): () =>
                                    _selectAccessiblePoint(-1, window),
                                CustomSemanticsAction(
                                  label: l10n.chartSelectNextPoint,
                                ): () =>
                                    _selectAccessiblePoint(1, window),
                              }
                            : const {},
                        child: Listener(
                          onPointerSignal: (event) {
                            if (widget.itemCount <= 1) return;
                            if (event is PointerScaleEvent) {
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
                              return;
                            }
                            if (event is PointerScrollEvent) {
                              final hk = HardwareKeyboard.instance;
                              final modifierHeld =
                                  hk.isControlPressed ||
                                  hk.isMetaPressed ||
                                  hk.isAltPressed;
                              if (!modifierHeld) return;
                              final dy = event.scrollDelta.dy;
                              if (dy.abs() < 0.1) return;
                              GestureBinding.instance.pointerSignalResolver
                                  .register(event, (resolved) {
                                    final scrollEvent =
                                        resolved as PointerScrollEvent;
                                    final factor =
                                        scrollEvent.scrollDelta.dy < 0
                                        ? 1.15
                                        : 1.0 / 1.15;
                                    final focal = _fractionForX(
                                      scrollEvent.localPosition.dx,
                                      width,
                                    );
                                    _zoom.zoomBy(
                                      factor,
                                      focalFraction: focal,
                                      totalCount: widget.itemCount,
                                      minVisibleItems: widget.minVisibleItems,
                                    );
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
                              onTapDown: _supportsTouchScaleGestures
                                  ? (details) => _updateHover(
                                      _visibleIndexForX(
                                        details.localPosition.dx,
                                        width,
                                        window,
                                      ),
                                      window,
                                    )
                                  : null,
                              onDoubleTap: _supportsTouchScaleGestures
                                  ? _zoom.isZoomed
                                        ? _zoom.reset
                                        : () => _zoom.zoomIn(
                                            totalCount: widget.itemCount,
                                            minVisibleItems:
                                                widget.minVisibleItems,
                                          )
                                  : null,
                              onScaleStart: _supportsTouchScaleGestures
                                  ? (details) {
                                      _lastScale = 1.0;
                                      _lastPanFocalX =
                                          details.localFocalPoint.dx;
                                      _isPinching = details.pointerCount >= 2;
                                    }
                                  : null,
                              onScaleUpdate: _supportsTouchScaleGestures
                                  ? (details) {
                                      if (details.pointerCount >= 2 ||
                                          (details.scale - 1.0).abs() > 0.015) {
                                        _isPinching = true;
                                        final stepScale =
                                            details.scale / _lastScale;
                                        _lastScale = details.scale;
                                        if (stepScale.isFinite &&
                                            stepScale > 0) {
                                          final focal = _fractionForX(
                                            details.localFocalPoint.dx,
                                            width,
                                          );
                                          _zoom.zoomBy(
                                            stepScale,
                                            focalFraction: focal,
                                            totalCount: widget.itemCount,
                                            minVisibleItems:
                                                widget.minVisibleItems,
                                          );
                                        }
                                        return;
                                      }
                                      if (!_isPinching && _zoom.isZoomed) {
                                        final prevX =
                                            _lastPanFocalX ??
                                            details.localFocalPoint.dx;
                                        final dx =
                                            details.localFocalPoint.dx - prevX;
                                        _lastPanFocalX =
                                            details.localFocalPoint.dx;
                                        final deltaFrac =
                                            -(dx / _plotWidth(width)) *
                                            _zoom.span;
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
                                    }
                                  : null,
                              onScaleEnd: _supportsTouchScaleGestures
                                  ? (_) {
                                      _lastScale = 1.0;
                                      _lastPanFocalX = null;
                                      _isPinching = false;
                                    }
                                  : null,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  RepaintBoundary(
                                    child: _zoom.isZoomedOut
                                        ? ClipRect(
                                            child: Align(
                                              alignment: Alignment.center,
                                              child: FractionallySizedBox(
                                                widthFactor: math.max(
                                                  _zoom.zoomOutScale.clamp(
                                                    0.25,
                                                    1.0,
                                                  ),
                                                  ((widget.leftPlotInset +
                                                              widget
                                                                  .rightPlotInset +
                                                              72.0) /
                                                          math.max(1.0, width))
                                                      .clamp(0.25, 1.0),
                                                ),
                                                heightFactor: 1.0,
                                                child: widget.builder(
                                                  context,
                                                  window,
                                                  activeVisibleIdx,
                                                ),
                                              ),
                                            ),
                                          )
                                        : widget.builder(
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
                );
              },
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
