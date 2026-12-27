import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/models/page_tutorial.dart';
import 'package:mymoney/services/permission_onboarding_service.dart';
import 'package:mymoney/services/tutorial_preferences.dart';
import 'package:mymoney/theme/app_theme.dart';

/// Shared registry mapping tutorial target identifiers (e.g. `analysis.sections`)
/// to live widget [GlobalKey]s so [PageTutorialOverlay] can spotlight real UI
/// elements and position its coachmark card near them.
class TutorialTargetRegistry extends ChangeNotifier {
  TutorialTargetRegistry._();

  static final TutorialTargetRegistry instance = TutorialTargetRegistry._();

  final Map<String, GlobalKey> _keys = <String, GlobalKey>{};

  void register(String id, GlobalKey key) {
    final trimmed = id.trim();
    if (trimmed.isEmpty) return;
    if (identical(_keys[trimmed], key)) return;
    _keys[trimmed] = key;
    // Defer notification so registering inside initState/build never triggers
    // setState-during-build warnings.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      notifyListeners();
    });
  }

  void unregister(String id, GlobalKey key) {
    final trimmed = id.trim();
    if (trimmed.isEmpty) return;
    if (!identical(_keys[trimmed], key)) return;
    _keys.remove(trimmed);
  }

  GlobalKey? keyFor(String? id) {
    if (id == null) return null;
    final trimmed = id.trim();
    if (trimmed.isEmpty) return null;
    return _keys[trimmed];
  }
}

/// Wraps a widget so [PageTutorialOverlay] can spotlight it by [id].
///
/// Uses a private [GlobalKey] per mounted state instance so tab transitions
/// and dual-mounted widgets never collide.
class TutorialAnchor extends StatefulWidget {
  final String id;
  final Widget child;

  const TutorialAnchor({
    super.key,
    required this.id,
    required this.child,
  });

  @override
  State<TutorialAnchor> createState() => _TutorialAnchorState();
}

class _TutorialAnchorState extends State<TutorialAnchor> {
  final GlobalKey _anchorKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    TutorialTargetRegistry.instance.register(widget.id, _anchorKey);
  }

  @override
  void didUpdateWidget(covariant TutorialAnchor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) {
      TutorialTargetRegistry.instance.unregister(oldWidget.id, _anchorKey);
      TutorialTargetRegistry.instance.register(widget.id, _anchorKey);
    }
  }

  @override
  void dispose() {
    TutorialTargetRegistry.instance.unregister(widget.id, _anchorKey);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return KeyedSubtree(
      key: _anchorKey,
      child: widget.child,
    );
  }
}

/// A spotlight-backed, contextually positioned coachmark overlay displayed for
/// the currently active page when its tutorial is enabled.
///
/// - Dims the background with a semi-transparent dark scrim and cuts out a
///   rounded highlight around the active step's target widget when available.
/// - Positions the card near the target element (above or below), clamping
///   inside the safe viewport so it never clips or overflows.
/// - Gracefully falls back to the step's [TutorialStep.fallbackAlignment] when
///   a target is unmounted or off-screen.
/// - Provides **Next** / **Done** to step through the current page's tips.
/// - Provides **Skip** to disable tutorials **only** for this `pageKey`.
class PageTutorialOverlay extends StatefulWidget {
  final String pageKey;
  final ThemePalette palette;
  final TutorialPreferences? preferences;
  final VoidCallback? onChanged;
  final EdgeInsetsGeometry margin;

  /// Optional explicit target keys overriding [TutorialTargetRegistry.instance]
  /// (handy for isolated widget tests).
  final Map<String, GlobalKey>? targetKeys;

  /// Optional override for the spotlight scrim color.
  final Color? backdropColor;

  /// Optional listenable that suppresses the tutorial while `true`.
  /// Defaults to [PermissionOnboardingService.instance.promptActiveListenable]
  /// so permission dialogs always complete before tutorials appear.
  final ValueListenable<bool>? blockedByPermission;

  const PageTutorialOverlay({
    super.key,
    required this.pageKey,
    required this.palette,
    this.preferences,
    this.onChanged,
    this.margin = const EdgeInsets.fromLTRB(16, 12, 16, 16),
    this.targetKeys,
    this.backdropColor,
    this.blockedByPermission,
  });

  @override
  State<PageTutorialOverlay> createState() => _PageTutorialOverlayState();
}

class _PageTutorialOverlayState extends State<PageTutorialOverlay> {
  final GlobalKey _overlayKey = GlobalKey();
  int _stepIndex = 0;
  Rect? _spotlightRect;
  bool _measurementScheduled = false;

  TutorialPreferences get _prefs =>
      widget.preferences ?? TutorialPreferences.instance;

  ValueListenable<bool> get _permissionGate =>
      widget.blockedByPermission ??
      PermissionOnboardingService.instance.promptActiveListenable;

  late Listenable _combinedListenable;

  @override
  void initState() {
    super.initState();
    _combinedListenable = Listenable.merge([_prefs, _permissionGate]);
    TutorialTargetRegistry.instance.addListener(_scheduleMeasure);
    _scheduleMeasure();
  }

  @override
  void didUpdateWidget(covariant PageTutorialOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.preferences != widget.preferences ||
        oldWidget.blockedByPermission != widget.blockedByPermission) {
      _combinedListenable = Listenable.merge([_prefs, _permissionGate]);
    }
    if (oldWidget.pageKey != widget.pageKey) {
      _stepIndex = 0;
      _spotlightRect = null;
    }
    _scheduleMeasure();
  }

  @override
  void dispose() {
    TutorialTargetRegistry.instance.removeListener(_scheduleMeasure);
    super.dispose();
  }

  void _scheduleMeasure() {
    if (_measurementScheduled || !mounted) return;
    _measurementScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measurementScheduled = false;
      if (!mounted) return;
      _measureActiveTarget();
    });
  }

  GlobalKey? _resolveTargetKey(TutorialStep step) {
    final id = step.targetId;
    if (id == null || id.trim().isEmpty) return null;
    final explicit = widget.targetKeys?[id];
    if (explicit != null) return explicit;
    return TutorialTargetRegistry.instance.keyFor(id);
  }

  Rect? _computeSpotlightRectForStep(TutorialStep step) {
    final overlayBox =
        _overlayKey.currentContext?.findRenderObject() as RenderBox?;
    if (overlayBox == null || !overlayBox.hasSize) return null;

    final overlaySize = overlayBox.size;
    final viewportRect = Offset.zero & overlaySize;
    Rect? nextRect;

    final targetKey = _resolveTargetKey(step);
    final targetContext = targetKey?.currentContext;
    if (targetContext == null || !targetContext.mounted) {
      if (step.fallbackSpotlightFraction != null) {
        final f = step.fallbackSpotlightFraction!;
        return Rect.fromLTWH(
          f.left * overlaySize.width,
          f.top * overlaySize.height,
          f.width * overlaySize.width,
          f.height * overlaySize.height,
        );
      }
      return null;
    }
    final targetBox = targetContext.findRenderObject() as RenderBox?;
    if (targetBox != null && targetBox.hasSize && targetBox.attached) {
      try {
        final topLeft = overlayBox.globalToLocal(
          targetBox.localToGlobal(Offset.zero),
        );
        final raw = topLeft & targetBox.size;
        if (!raw.isEmpty &&
            raw.left.isFinite &&
            raw.top.isFinite &&
            raw.width.isFinite &&
            raw.height.isFinite &&
            raw.overlaps(viewportRect)) {
          final padded = raw.inflate(6);
          final clamped = Rect.fromLTRB(
            padded.left.clamp(4.0, overlaySize.width - 4.0),
            padded.top.clamp(4.0, overlaySize.height - 4.0),
            padded.right.clamp(4.0, overlaySize.width - 4.0),
            padded.bottom.clamp(4.0, overlaySize.height - 4.0),
          );
          if (clamped.width >= 12 && clamped.height >= 12) {
            nextRect = clamped;
          }
        }
      } catch (_) {
        nextRect = null;
      }
    }

    if (nextRect == null && step.fallbackSpotlightFraction != null) {
      final f = step.fallbackSpotlightFraction!;
      nextRect = Rect.fromLTWH(
        f.left * overlaySize.width,
        f.top * overlaySize.height,
        f.width * overlaySize.width,
        f.height * overlaySize.height,
      );
    }

    return nextRect;
  }

  void _measureActiveTarget() {
    final tutorial = PageTutorials.byKey(widget.pageKey);
    if (tutorial == null ||
        tutorial.steps.isEmpty ||
        _permissionGate.value ||
        !_prefs.shouldShowForPage(widget.pageKey)) {
      if (_spotlightRect != null) {
        setState(() => _spotlightRect = null);
      }
      return;
    }

    final safeIndex = _stepIndex.clamp(0, tutorial.steps.length - 1);
    final step = tutorial.steps[safeIndex];
    final nextRect = _computeSpotlightRectForStep(step);

    if (_spotlightRect != nextRect) {
      setState(() => _spotlightRect = nextRect);
    }
  }

  Future<void> _handleSkip() async {
    await _prefs.skipPage(widget.pageKey);
    widget.onChanged?.call();
  }

  Future<void> _handleNext(PageTutorial tutorial) async {
    if (_stepIndex < tutorial.steps.length - 1) {
      final nextIndex = _stepIndex + 1;
      final nextStep = tutorial.steps[nextIndex];
      final targetContext = _resolveTargetKey(nextStep)?.currentContext;
      if (targetContext != null) {
        // Bring off-screen anchored widgets into view so the spotlight highlights
        // the real element cleanly and re-dims the previous step.
        try {
          Scrollable.ensureVisible(
            targetContext,
            alignment: 0.25,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
          );
        } catch (_) {
          // Non-scrollable ancestor or isolated test tree.
        }
      }
      final immediateRect = _computeSpotlightRectForStep(nextStep);
      setState(() {
        _stepIndex = nextIndex;
        // Immediately switch spotlight to the new step (re-dimming the previous
        // step's target right away).
        _spotlightRect = immediateRect;
      });
      _scheduleMeasure();
      // Re-measure after the smooth scroll finishes so below-the-fold targets
      // lock to their exact final viewport rect.
      Future<void>.delayed(const Duration(milliseconds: 260), () {
        if (!mounted || _stepIndex != nextIndex) return;
        _measureActiveTarget();
      });
      return;
    }
    await _prefs.completePage(widget.pageKey);
    widget.onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final tutorial = PageTutorials.byKey(widget.pageKey);
    if (tutorial == null || tutorial.steps.isEmpty) {
      return const SizedBox.shrink();
    }

    return ListenableBuilder(
      listenable: _combinedListenable,
      builder: (context, _) {
        if (_permissionGate.value ||
            !_prefs.shouldShowForPage(widget.pageKey)) {
          return const SizedBox.shrink();
        }

        _scheduleMeasure();

        final safeIndex = _stepIndex.clamp(0, tutorial.steps.length - 1);
        final step = tutorial.steps[safeIndex];
        final isLast = safeIndex == tutorial.steps.length - 1;
        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        final accent = widget.palette.accent;
        final progress = (safeIndex + 1) / tutorial.steps.length;
        final resolvedBackdrop = widget.backdropColor ??
            Colors.black.withValues(alpha: isDark ? 0.64 : 0.52);

        final resolvedMargin = widget.margin.resolve(Directionality.of(context));

        return LayoutBuilder(
          key: _overlayKey,
          builder: (context, constraints) {
            final safePadding = MediaQuery.paddingOf(context);
            final maxW = constraints.maxWidth;
            final maxH = constraints.maxHeight;

            final minLeft = (safePadding.left + resolvedMargin.left)
                .clamp(8.0, (maxW - 120.0).clamp(8.0, maxW));
            final maxRight = (maxW - safePadding.right - resolvedMargin.right)
                .clamp(minLeft + 100.0, maxW - 8.0);
            final availableWidth = (maxRight - minLeft).clamp(180.0, maxW);
            final cardWidth = availableWidth.clamp(0.0, 420.0);

            final minTop = safePadding.top + resolvedMargin.top;
            final maxBottom =
                (maxH - safePadding.bottom - resolvedMargin.bottom)
                    .clamp(minTop + 80.0, maxH - 8.0);
            final safeHeight = (maxBottom - minTop).clamp(80.0, maxH);
            final estimatedCardHeight =
                (step.tip != null && step.tip!.trim().isNotEmpty ? 228.0 : 188.0)
                    .clamp(120.0, safeHeight);

            final spotlight = _spotlightRect;
            final cardPosition = _computeCardPosition(
              spotlight: spotlight,
              step: step,
              cardWidth: cardWidth,
              estimatedCardHeight: estimatedCardHeight,
              minLeft: minLeft,
              maxRight: maxRight,
              minTop: minTop,
              maxBottom: maxBottom,
            );

            final showPointerAboveCard = spotlight != null &&
                cardPosition.dy >= spotlight.bottom - 2;
            final showPointerBelowCard = spotlight != null &&
                cardPosition.dy + estimatedCardHeight <= spotlight.top + 8;

            final pointerOffsetX = spotlight == null
                ? cardWidth / 2
                : (spotlight.center.dx - cardPosition.dx)
                    .clamp(22.0, (cardWidth - 22.0).clamp(22.0, cardWidth));

            final cardWidget = ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: cardWidth,
                maxHeight: safeHeight,
              ),
              child: Material(
                color: widget.palette.card,
                elevation: 14,
                shadowColor: Colors.black.withValues(alpha: 0.36),
                borderRadius: BorderRadius.circular(18),
                clipBehavior: Clip.antiAlias,
                child: Container(
                  key: ValueKey('tutorial_card_${widget.pageKey}'),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: accent.withValues(alpha: 0.48),
                      width: 1.3,
                    ),
                  ),
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LinearProgressIndicator(
                          value: progress,
                          minHeight: 3,
                          backgroundColor: accent.withValues(alpha: 0.12),
                          valueColor: AlwaysStoppedAnimation<Color>(accent),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(7),
                                    decoration: BoxDecoration(
                                      color: accent.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      step.icon,
                                      size: 18,
                                      color: accent,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${tutorial.pageTitle} Guide • ${safeIndex + 1} of ${tutorial.steps.length}',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: accent,
                                            letterSpacing: 0.2,
                                          ),
                                        ),
                                        const SizedBox(height: 1),
                                        Text(
                                          step.title,
                                          style: TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w800,
                                            color: theme.colorScheme.onSurface,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 180),
                                child: Text(
                                  step.description,
                                  key: ValueKey(
                                    'tutorial_desc_${widget.pageKey}_$safeIndex',
                                  ),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    height: 1.38,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              if (step.tip != null &&
                                  step.tip!.trim().isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: accent.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                        Icons.tips_and_updates_outlined,
                                        size: 14,
                                        color: accent,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          step.tip!,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: theme.colorScheme.onSurface,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Flexible(
                                    child: Wrap(
                                      spacing: 5,
                                      runSpacing: 4,
                                      children: List.generate(
                                        tutorial.steps.length,
                                        (dotIdx) => AnimatedContainer(
                                          duration:
                                              const Duration(milliseconds: 180),
                                          width: dotIdx == safeIndex ? 16 : 6,
                                          height: 6,
                                          decoration: BoxDecoration(
                                            color: dotIdx == safeIndex
                                                ? accent
                                                : accent.withValues(
                                                    alpha: 0.24,
                                                  ),
                                            borderRadius:
                                                BorderRadius.circular(99),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  TextButton(
                                    key: ValueKey(
                                      'tutorial_skip_${widget.pageKey}',
                                    ),
                                    onPressed: _handleSkip,
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    child: const Text('Skip'),
                                  ),
                                  const SizedBox(width: 6),
                                  FilledButton(
                                    key: ValueKey(
                                      'tutorial_next_${widget.pageKey}',
                                    ),
                                    onPressed: () => _handleNext(tutorial),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: accent,
                                      foregroundColor:
                                          theme.colorScheme.onPrimary,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 8,
                                      ),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    child: Text(isLast ? 'Done' : 'Next'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );

            return Stack(
              children: [
                // Dimmed scrim with spotlight cutout around the active target.
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {},
                    child: CustomPaint(
                      key: ValueKey('tutorial_backdrop_${widget.pageKey}'),
                      painter: SpotlightBackdropPainter(
                        spotlight: spotlight,
                        backdropColor: resolvedBackdrop,
                        borderColor: accent,
                      ),
                    ),
                  ),
                ),
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  left: cardPosition.dx,
                  top: cardPosition.dy,
                  width: cardWidth,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (showPointerAboveCard)
                        Padding(
                          padding: EdgeInsets.only(left: pointerOffsetX - 8),
                          child: CustomPaint(
                            size: const Size(16, 8),
                            painter: _PointerTrianglePainter(
                              color: widget.palette.card,
                              borderColor: accent.withValues(alpha: 0.48),
                              pointUp: true,
                            ),
                          ),
                        ),
                      cardWidget,
                      if (showPointerBelowCard)
                        Padding(
                          padding: EdgeInsets.only(left: pointerOffsetX - 8),
                          child: CustomPaint(
                            size: const Size(16, 8),
                            painter: _PointerTrianglePainter(
                              color: widget.palette.card,
                              borderColor: accent.withValues(alpha: 0.48),
                              pointUp: false,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Offset _computeCardPosition({
    required Rect? spotlight,
    required TutorialStep step,
    required double cardWidth,
    required double estimatedCardHeight,
    required double minLeft,
    required double maxRight,
    required double minTop,
    required double maxBottom,
  }) {
    final maxLeft = (maxRight - cardWidth).clamp(minLeft, maxRight);
    final maxTop = (maxBottom - estimatedCardHeight).clamp(minTop, maxBottom);

    if (spotlight != null) {
      const gap = 12.0;
      final spaceAbove = (spotlight.top - minTop - gap).clamp(0.0, maxBottom);
      final spaceBelow = (maxBottom - spotlight.bottom - gap).clamp(0.0, maxBottom);

      final placeAbove = step.preferAbove
          ? (spaceAbove >= estimatedCardHeight || spaceAbove > spaceBelow)
          : (spaceBelow < estimatedCardHeight && spaceAbove > spaceBelow);

      final idealLeft = spotlight.center.dx - (cardWidth / 2);
      final left = idealLeft.clamp(minLeft, maxLeft);

      final idealTop = placeAbove
          ? spotlight.top - estimatedCardHeight - gap
          : spotlight.bottom + gap;
      final top = idealTop.clamp(minTop, maxTop);
      return Offset(left, top);
    }

    // Graceful fallback when no live target widget is mounted/visible.
    final ax = (step.fallbackAlignment.x + 1.0) / 2.0;
    final ay = (step.fallbackAlignment.y + 1.0) / 2.0;
    final left = (minLeft + (maxLeft - minLeft) * ax).clamp(minLeft, maxLeft);
    final top = (minTop + (maxTop - minTop) * ay).clamp(minTop, maxTop);
    return Offset(left, top);
  }
}

/// Paints the dark translucent scrim around [spotlight] using 4 strictly
/// non-overlapping rectangles (top, bottom, left, right bands).
///
/// Avoiding `PathOperation.difference` and `BlendMode.clear` guarantees zero
/// dark pixels are ever painted over the active target widget on Flutter Web
/// (CanvasKit / skwasm / HTML) as well as native platforms.
class SpotlightBackdropPainter extends CustomPainter {
  final Rect? spotlight;
  final Color backdropColor;
  final Color borderColor;

  const SpotlightBackdropPainter({
    required this.spotlight,
    required this.backdropColor,
    required this.borderColor,
  });

  /// Returns non-overlapping scrim rectangles covering [size] except for
  /// [target]. When [target] is null or empty, returns the single full rect.
  static List<Rect> buildScrimRegions(Size size, Rect? target) {
    final full = Offset.zero & size;
    if (target == null || target.isEmpty) {
      return <Rect>[full];
    }

    final t = Rect.fromLTRB(
      target.left.clamp(0.0, size.width),
      target.top.clamp(0.0, size.height),
      target.right.clamp(0.0, size.width),
      target.bottom.clamp(0.0, size.height),
    );
    if (t.isEmpty) return <Rect>[full];

    final regions = <Rect>[];
    // Top band
    if (t.top > 0) {
      regions.add(Rect.fromLTRB(0, 0, size.width, t.top));
    }
    // Bottom band
    if (t.bottom < size.height) {
      regions.add(Rect.fromLTRB(0, t.bottom, size.width, size.height));
    }
    // Left band
    if (t.left > 0) {
      regions.add(Rect.fromLTRB(0, t.top, t.left, t.bottom));
    }
    // Right band
    if (t.right < size.width) {
      regions.add(Rect.fromLTRB(t.right, t.top, size.width, t.bottom));
    }
    return regions;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final backdropPaint = Paint()
      ..color = backdropColor
      ..style = PaintingStyle.fill;

    final target = spotlight;
    final regions = buildScrimRegions(size, target);
    for (final rect in regions) {
      canvas.drawRect(rect, backdropPaint);
    }

    if (target == null || target.isEmpty) return;

    final cutoutRRect = RRect.fromRectAndRadius(
      target,
      const Radius.circular(14),
    );

    // Subtle outer glow framing the un-dimmed target widget.
    final glowPaint = Paint()
      ..color = borderColor.withValues(alpha: 0.36)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;
    canvas.drawRRect(cutoutRRect.inflate(2.5), glowPaint);

    // Crisp highlight border directly around the bright target widget.
    final ringPaint = Paint()
      ..color = borderColor.withValues(alpha: 0.95)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    canvas.drawRRect(cutoutRRect, ringPaint);
  }

  @override
  bool shouldRepaint(covariant SpotlightBackdropPainter oldDelegate) {
    return oldDelegate.spotlight != spotlight ||
        oldDelegate.backdropColor != backdropColor ||
        oldDelegate.borderColor != borderColor;
  }
}

class _PointerTrianglePainter extends CustomPainter {
  final Color color;
  final Color borderColor;
  final bool pointUp;

  const _PointerTrianglePainter({
    required this.color,
    required this.borderColor,
    required this.pointUp,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    if (pointUp) {
      path.moveTo(0, size.height);
      path.lineTo(size.width / 2, 0);
      path.lineTo(size.width, size.height);
    } else {
      path.moveTo(0, 0);
      path.lineTo(size.width / 2, size.height);
      path.lineTo(size.width, 0);
    }
    path.close();

    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant _PointerTrianglePainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.pointUp != pointUp;
  }
}
