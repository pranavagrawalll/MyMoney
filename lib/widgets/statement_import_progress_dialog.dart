import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/services/bank_statement_parser_service.dart';

/// Engaging, animated progress screen shown while a PDF, Excel, or CSV
/// statement is read, checked for selectable text, scanned with OCR, or parsed.
class StatementImportProgressDialog extends StatefulWidget {
  final String fileName;
  final ValueNotifier<StatementImportProgress> progressNotifier;
  final Color accentColor;
  final VoidCallback onCancel;

  const StatementImportProgressDialog({
    super.key,
    required this.fileName,
    required this.progressNotifier,
    required this.accentColor,
    required this.onCancel,
  });

  @override
  State<StatementImportProgressDialog> createState() =>
      _StatementImportProgressDialogState();
}

class _StatementImportProgressDialogState
    extends State<StatementImportProgressDialog>
    with TickerProviderStateMixin {
  late final AnimationController _scanController;
  late final AnimationController _pulseController;
  Timer? _tipTimer;
  Timer? _milestoneTimer;
  int _tipIndex = 0;
  int _milestoneTick = 0;
  bool _cancelling = false;
  bool _reduceMotion = false;

  static const Color _emerald = Color(0xFF10B981);
  static const Color _emeraldDark = Color(0xFF065F46);

  @override
  void initState() {
    super.initState();
    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    widget.progressNotifier.addListener(_onProgressChanged);
    _tipTimer = Timer.periodic(const Duration(milliseconds: 3600), (_) {
      if (mounted) {
        setState(() => _tipIndex = (_tipIndex + 1) % 3);
      }
    });
    _milestoneTimer = Timer.periodic(const Duration(milliseconds: 2800), (_) {
      if (mounted && !_cancelling) {
        setState(() => _milestoneTick = (_milestoneTick + 1) % 4);
      }
    });
  }

  void _onProgressChanged() {
    if (widget.progressNotifier.value.progress >= 1.0) {
      _scanController.stop();
      _pulseController.stop();
      _tipTimer?.cancel();
      _milestoneTimer?.cancel();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations != _reduceMotion) {
      _reduceMotion = disableAnimations;
    }
    if (_reduceMotion || _cancelling) {
      _scanController.stop();
      _pulseController.stop();
      _scanController.value = 0.45;
      _pulseController.value = 0.5;
    } else {
      if (!_scanController.isAnimating) {
        _scanController.repeat();
      }
      if (!_pulseController.isAnimating) {
        _pulseController.repeat(reverse: true);
      }
    }
  }

  @override
  void dispose() {
    widget.progressNotifier.removeListener(_onProgressChanged);
    _tipTimer?.cancel();
    _milestoneTimer?.cancel();
    _scanController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  int _stageIndex(StatementImportStage stage) => switch (stage) {
    StatementImportStage.readingFile => 0,
    StatementImportStage.checkingText => 1,
    StatementImportStage.runningOcr => 2,
    StatementImportStage.parsingTransactions => 3,
    StatementImportStage.buildingPreview => 4,
  };

  IconData _iconForStage(StatementImportStage stage) => switch (stage) {
    StatementImportStage.readingFile => Icons.insert_drive_file_rounded,
    StatementImportStage.checkingText => Icons.text_snippet_rounded,
    StatementImportStage.runningOcr => Icons.document_scanner_rounded,
    StatementImportStage.parsingTransactions => Icons.auto_awesome_rounded,
    StatementImportStage.buildingPreview => Icons.analytics_rounded,
  };

  String _stageLabel(
    AppLocalizations l10n,
    StatementImportProgress progress,
  ) => switch (progress.stage) {
    StatementImportStage.readingFile => l10n.statementProgressStageReading,
    StatementImportStage.checkingText =>
      l10n.statementProgressStageCheckingText,
    StatementImportStage.runningOcr =>
      (progress.currentPage != null && progress.totalPages != null)
          ? l10n.statementProgressStageRunningOcr(
              progress.currentPage!,
              progress.totalPages!,
            )
          : l10n.statementProgressStageRunningOcrGeneric,
    StatementImportStage.parsingTransactions =>
      l10n.statementProgressStageParsing,
    StatementImportStage.buildingPreview => l10n.statementProgressStagePreview,
  };

  String _milestoneMessage(
    AppLocalizations l10n,
    StatementImportProgress progress,
  ) {
    if (_cancelling) return l10n.statementProgressCancelling;
    final p = progress.progress;
    final messages = [
      l10n.statementProgressStatusWarming,
      l10n.statementProgressStatusScanning,
      l10n.statementProgressStatusStitching,
      l10n.statementProgressStatusFinishing,
    ];
    if (p < 0.15) return messages[0];
    if (p >= 0.85) return messages[3];
    // Blend progress position with gentle rotation so the dialog feels alive.
    return messages[(1 + _milestoneTick) % messages.length];
  }

  String _tipForIndex(AppLocalizations l10n) => switch (_tipIndex) {
    0 => l10n.statementProgressTip1,
    1 => l10n.statementProgressTip2,
    _ => l10n.statementProgressTip3,
  };

  void _handleCancel() {
    if (_cancelling) return;
    setState(() => _cancelling = true);
    _scanController.stop();
    _pulseController.stop();
    widget.onCancel();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final opaqueSurface = theme.colorScheme.surface.withValues(alpha: 1.0);
    final primaryAccent = widget.accentColor.withValues(alpha: 1.0);
    final headerEnd =
        (Color.lerp(_emeraldDark, primaryAccent, 0.45) ?? _emeraldDark)
            .withValues(alpha: 1.0);
    final headerStart =
        (Color.lerp(_emerald, primaryAccent, 0.35) ?? _emerald)
            .withValues(alpha: 1.0);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleCancel();
      },
      child: Dialog(
        key: const ValueKey('statement_progress_dialog'),
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: opaqueSurface,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: headerEnd.withValues(alpha: isDark ? 0.38 : 0.24),
                  blurRadius: 32,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: Material(
              key: const ValueKey('statement_progress_surface'),
              color: opaqueSurface,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: BorderSide(
                  color: (isDark ? Colors.white : _emerald).withValues(
                    alpha: isDark ? 0.14 : 0.22,
                  ),
                ),
              ),
              child: ValueListenableBuilder<StatementImportProgress>(
              valueListenable: widget.progressNotifier,
              builder: (context, progress, _) {
                final targetValue = progress.progress.clamp(0.0, 1.0);
                final remaining = progress.remainingPages;
                final activeIdx = _stageIndex(progress.stage);
                final stageLabel = _cancelling
                    ? l10n.statementProgressCancelling
                    : _stageLabel(l10n, progress);
                final milestone = _milestoneMessage(l10n, progress);

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Animated emerald/accent scanning header banner
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [headerStart, headerEnd],
                        ),
                      ),
                      child: Row(
                        children: [
                          _ScanRadarBadge(
                            scanAnimation: _scanController,
                            pulseAnimation: _pulseController,
                            stageIcon: _cancelling
                                ? Icons.hourglass_bottom_rounded
                                : _iconForStage(progress.stage),
                            cancelling: _cancelling,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  l10n.statementProgressTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  widget.fileName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.85),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          // Live animated percentage pill
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.28),
                              ),
                            ),
                            child: TweenAnimationBuilder<double>(
                              tween: Tween<double>(end: progress.percent.toDouble()),
                              duration: const Duration(milliseconds: 260),
                              curve: Curves.easeOutCubic,
                              builder: (context, animatedPct, _) {
                                return Text(
                                  '${animatedPct.round()}%',
                                  key: const ValueKey(
                                    'statement_progress_percent',
                                  ),
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Body content
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 5-stage visual progress pipeline
                            _StageStepTrack(
                              activeIndex: activeIdx,
                              accentColor: _emerald,
                              cancelling: _cancelling,
                            ),
                            const SizedBox(height: 14),

                            // Current stage label + lively milestone subtitle
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: (_cancelling
                                            ? theme.colorScheme.error
                                            : _emerald)
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    _cancelling
                                        ? Icons.hourglass_bottom_rounded
                                        : _iconForStage(progress.stage),
                                    size: 16,
                                    color: _cancelling
                                        ? theme.colorScheme.error
                                        : _emeraldDark,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        stageLabel,
                                        key: const ValueKey(
                                          'statement_progress_stage',
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                      const SizedBox(height: 2),
                                      AnimatedSwitcher(
                                        duration: const Duration(
                                          milliseconds: 280,
                                        ),
                                        child: Text(
                                          milestone,
                                          key: ValueKey('milestone_$milestone'),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color: theme.colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),

                            // Shimmering animated progress bar
                            _GlowingProgressBar(
                              key: const ValueKey('statement_progress_bar'),
                              value: targetValue,
                              shimmerAnimation: _scanController,
                              startColor: _emerald,
                              endColor: primaryAccent,
                              cancelling: _cancelling,
                            ),

                            // Completed vs remaining pages context
                            if (progress.currentPage != null &&
                                progress.totalPages != null &&
                                remaining != null) ...[
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Icon(
                                    Icons.menu_book_rounded,
                                    size: 15,
                                    color: _emeraldDark,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      l10n.statementProgressPagesRemaining(
                                        progress.currentPage!,
                                        progress.totalPages!,
                                        remaining,
                                      ),
                                      key: const ValueKey(
                                        'statement_progress_remaining',
                                      ),
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ],

                            // Live animated counter pills
                            if (progress.linesFound > 0 ||
                                progress.transactionsFound > 0 ||
                                (progress.currentPage != null &&
                                    progress.totalPages != null)) ...[
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  if (progress.linesFound > 0)
                                    _AnimatedCounterPill(
                                      icon: Icons.subject_rounded,
                                      count: progress.linesFound,
                                      labelBuilder: (c) => l10n
                                          .statementProgressLinesFound(c),
                                      color: primaryAccent,
                                    ),
                                  if (progress.transactionsFound > 0)
                                    _AnimatedCounterPill(
                                      icon: Icons.receipt_long_rounded,
                                      count: progress.transactionsFound,
                                      labelBuilder: (c) =>
                                          l10n.statementProgressTxFound(c),
                                      color: _emeraldDark,
                                      highlight: true,
                                    ),
                                ],
                              ),
                            ],

                            const SizedBox(height: 14),
                            // Rotating helpful tip card
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 260),
                              child: Container(
                                key: ValueKey('statement_tip_$_tipIndex'),
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: _emerald.withValues(
                                    alpha: isDark ? 0.12 : 0.07,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: _emerald.withValues(
                                      alpha: isDark ? 0.24 : 0.18,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.verified_user_outlined,
                                      size: 16,
                                      color: isDark ? _emerald : _emeraldDark,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _tipForIndex(l10n),
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: theme
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                              height: 1.35,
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

                    // Footer with accessible Cancel action
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton.icon(
                            key: const ValueKey(
                              'statement_progress_cancel_button',
                            ),
                            onPressed: _cancelling ? null : _handleCancel,
                            icon: const Icon(Icons.close_rounded, size: 18),
                            label: Text(l10n.importCancel),
                            style: TextButton.styleFrom(
                              foregroundColor: _cancelling
                                  ? theme.colorScheme.onSurfaceVariant
                                  : theme.colorScheme.error,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ScanRadarBadge extends StatelessWidget {
  final Animation<double> scanAnimation;
  final Animation<double> pulseAnimation;
  final IconData stageIcon;
  final bool cancelling;

  const _ScanRadarBadge({
    required this.scanAnimation,
    required this.pulseAnimation,
    required this.stageIcon,
    required this.cancelling,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 54,
      height: 54,
      child: AnimatedBuilder(
        animation: Listenable.merge([scanAnimation, pulseAnimation]),
        builder: (context, _) {
          final pulse = 0.88 + pulseAnimation.value * 0.16;
          final scanY = (math.sin(scanAnimation.value * 2 * math.pi) + 1) / 2;

          return Stack(
            alignment: Alignment.center,
            children: [
              // Pulsing radar ring
              Transform.scale(
                scale: cancelling ? 1.0 : pulse,
                child: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(
                        alpha: cancelling ? 0.15 : 0.25,
                      ),
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              // Mini document card with moving laser scan beam
              Container(
                width: 40,
                height: 44,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.35),
                  ),
                ),
                child: Stack(
                  children: [
                    Center(
                      child: Icon(
                        stageIcon,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    if (!cancelling)
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 4 + scanY * 32,
                        child: Container(
                          height: 3,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.white.withValues(alpha: 0.0),
                                const Color(0xFFA7F3D0),
                                Colors.white,
                                const Color(0xFFA7F3D0),
                                Colors.white.withValues(alpha: 0.0),
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF6EE7B7)
                                    .withValues(alpha: 0.8),
                                blurRadius: 6,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StageStepTrack extends StatelessWidget {
  final int activeIndex;
  final Color accentColor;
  final bool cancelling;

  const _StageStepTrack({
    required this.activeIndex,
    required this.accentColor,
    required this.cancelling,
  });

  static const _icons = [
    Icons.insert_drive_file_rounded,
    Icons.text_snippet_rounded,
    Icons.document_scanner_rounded,
    Icons.auto_awesome_rounded,
    Icons.analytics_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeColor = cancelling ? theme.colorScheme.error : accentColor;
    final inactiveColor = theme.colorScheme.outlineVariant.withValues(
      alpha: 0.5,
    );

    return Row(
      children: [
        for (var i = 0; i < _icons.length; i++) ...[
          if (i > 0)
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                height: 3,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: i <= activeIndex ? activeColor : inactiveColor,
                ),
              ),
            ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            width: i == activeIndex ? 28 : 22,
            height: i == activeIndex ? 28 : 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < activeIndex
                  ? activeColor
                  : i == activeIndex
                  ? activeColor.withValues(alpha: 0.16)
                  : theme.colorScheme.surfaceContainerHighest,
              border: Border.all(
                color: i <= activeIndex ? activeColor : inactiveColor,
                width: i == activeIndex ? 2 : 1,
              ),
            ),
            child: Icon(
              i < activeIndex ? Icons.check_rounded : _icons[i],
              size: i == activeIndex ? 15 : 12,
              color: i < activeIndex
                  ? Colors.white
                  : i == activeIndex
                  ? activeColor
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

class _GlowingProgressBar extends StatelessWidget {
  final double value;
  final Animation<double> shimmerAnimation;
  final Color startColor;
  final Color endColor;
  final bool cancelling;

  const _GlowingProgressBar({
    super.key,
    required this.value,
    required this.shimmerAnimation,
    required this.startColor,
    required this.endColor,
    required this.cancelling,
  });

  @override
  Widget build(BuildContext context) {
    final trackColor = startColor.withValues(alpha: 0.14);
    final errorColor = Theme.of(context).colorScheme.error;

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: value.clamp(0.0, 1.0)),
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        builder: (context, animatedValue, _) {
          return SizedBox(
            height: 11,
            width: double.infinity,
            child: Stack(
              children: [
                Container(color: trackColor),
                FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: animatedValue <= 0 ? 0.02 : animatedValue,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: LinearGradient(
                        colors: cancelling
                            ? [errorColor.withValues(alpha: 0.7), errorColor]
                            : [startColor, endColor],
                      ),
                    ),
                    child: cancelling
                        ? null
                        : AnimatedBuilder(
                            animation: shimmerAnimation,
                            builder: (context, _) {
                              final alignX = -1.5 + shimmerAnimation.value * 3.0;
                              return DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  gradient: LinearGradient(
                                    begin: Alignment(alignX - 0.5, 0),
                                    end: Alignment(alignX + 0.5, 0),
                                    colors: [
                                      Colors.white.withValues(alpha: 0.0),
                                      Colors.white.withValues(alpha: 0.32),
                                      Colors.white.withValues(alpha: 0.0),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _AnimatedCounterPill extends StatelessWidget {
  final IconData icon;
  final int count;
  final String Function(int) labelBuilder;
  final Color color;
  final bool highlight;

  const _AnimatedCounterPill({
    required this.icon,
    required this.count,
    required this.labelBuilder,
    required this.color,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final displayColor = isDark && highlight
        ? const Color(0xFF34D399)
        : color;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: displayColor.withValues(alpha: highlight ? 0.14 : 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: displayColor.withValues(alpha: highlight ? 0.35 : 0.24),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: displayColor),
          const SizedBox(width: 6),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(end: count.toDouble()),
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            builder: (context, animatedCount, _) {
              return Text(
                labelBuilder(animatedCount.round()),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: displayColor,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
