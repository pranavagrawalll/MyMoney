import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:mymoney/core/motion/motion_graphics.dart';
import 'package:mymoney/core/motion/motion_tokens.dart';
import 'package:mymoney/l10n/app_localizations.dart';

typedef StatementFilePickerFn =
    Future<({String name, Uint8List bytes})?> Function();

enum _UploadStage { idle, hoverDrop, uploading, done }

/// Animated dashed statement import drop zone modeled after Upload Animation V2:
/// Dashed Drop Box -> Progress Pill (% filename) -> Green Checkmark Pill.
Future<({String name, Uint8List bytes})?> showAnimatedStatementDropZoneDialog({
  required BuildContext context,
  required StatementFilePickerFn onPickFile,
  required Color accentColor,
}) async {
  final themes = InheritedTheme.capture(
    from: context,
    to: Navigator.of(context, rootNavigator: true).context,
  );
  final route = DialogRoute<({String name, Uint8List bytes})>(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.black.withValues(alpha: 0.56),
    themes: themes,
    builder: (dialogContext) => _AnimatedDropZoneDialog(
      onPickFile: onPickFile,
      accentColor: accentColor,
    ),
  );
  final navigator = Navigator.of(context, rootNavigator: true);
  final popFuture = navigator.push(route);
  final result = await popFuture;
  // Wait for the exit animation to fully remove this dialog from the overlay
  // so subsequent progress/mode dialogs never stack on top of "Uploaded 100%".
  try {
    await route.completed;
  } catch (_) {
    // Route already completed/disposed.
  }
  return result;
}

class _AnimatedDropZoneDialog extends StatefulWidget {
  final StatementFilePickerFn onPickFile;
  final Color accentColor;

  const _AnimatedDropZoneDialog({
    required this.onPickFile,
    required this.accentColor,
  });

  @override
  State<_AnimatedDropZoneDialog> createState() =>
      _AnimatedDropZoneDialogState();
}

class _AnimatedDropZoneDialogState extends State<_AnimatedDropZoneDialog>
    with SingleTickerProviderStateMixin {
  _UploadStage _stage = _UploadStage.idle;
  String? _fileName;
  Uint8List? _bytes;
  String? _errorMessage;
  bool _isPopping = false;
  late final AnimationController _progressController;

  void _popOnce([({String name, Uint8List bytes})? result]) {
    if (_isPopping || !mounted) return;
    _isPopping = true;
    Navigator.of(context).pop(result);
  }

  @override
  void initState() {
    super.initState();
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
  }

  @override
  void dispose() {
    _progressController.dispose();
    super.dispose();
  }

  Future<void> _selectAndAnimate() async {
    if (_stage == _UploadStage.uploading || _stage == _UploadStage.done) return;
    setState(() {
      _stage = _UploadStage.hoverDrop;
      _errorMessage = null;
    });
    final ({String name, Uint8List bytes})? picked;
    try {
      picked = await widget.onPickFile();
    } catch (error) {
      if (!mounted) return;
      final localizations = AppLocalizations.of(context);
      setState(() {
        _stage = _UploadStage.idle;
        _errorMessage =
            error is ArgumentError &&
                error.message == 'Statement file must be 20 MB or smaller.'
            ? localizations.statementImportFileTooLarge
            : localizations.statementImportNoRead;
      });
      return;
    }
    if (!mounted) return;
    if (picked == null) {
      setState(() => _stage = _UploadStage.idle);
      return;
    }

    setState(() {
      _fileName = picked!.name;
      _bytes = picked.bytes;
      _stage = _UploadStage.uploading;
    });
    _progressController.reset();
    await _progressController.forward();
    if (!mounted) return;
    setState(() => _stage = _UploadStage.done);
    // Keep the green confirmation brief and yield so the next progress dialog
    // paints immediately without looking stuck at 100%.
    await Future<void>.delayed(const Duration(milliseconds: 90));
    if (mounted && _bytes != null && _fileName != null) {
      _popOnce((name: _fileName!, bytes: _bytes!));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = AppLocalizations.of(context);
    final isDone = _stage == _UploadStage.done;
    final isUploading = _stage == _UploadStage.uploading;
    final isHover = _stage == _UploadStage.hoverDrop;

    final screenWidth = MediaQuery.sizeOf(context).width;
    final maxDropWidth = math.min(400.0, math.max(180.0, screenWidth - 128.0));
    final targetWidth = isDone
        ? math.min(190.0, maxDropWidth)
        : maxDropWidth;

    return AlertDialog(
      title: Text(localizations.importBankStatementTitle),
      content: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxDropWidth),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                localizations.importBankStatementDescription,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: MouseRegion(
                  onEnter: (_) {
                    if (_stage == _UploadStage.idle) {
                      setState(() => _stage = _UploadStage.hoverDrop);
                    }
                  },
                  onExit: (_) {
                    if (_stage == _UploadStage.hoverDrop) {
                      setState(() => _stage = _UploadStage.idle);
                    }
                  },
                  child: InkWell(
                    onTap: _selectAndAnimate,
                    borderRadius: BorderRadius.circular(isDone ? 999 : 22),
                    child: AnimatedScale(
                      scale: isHover ? 1.015 : 1.0,
                      duration: const Duration(milliseconds: 240),
                      curve: MotionTokens.easeOut,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 340),
                        curve: Curves.easeOutCubic,
                        width: targetWidth,
                        height: 78,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: isDone
                              ? const Color(0xFF159B70)
                              : isHover
                              ? widget.accentColor.withValues(alpha: 0.12)
                              : theme.colorScheme.surfaceContainerHighest
                                    .withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(
                            isDone ? 999 : 22,
                          ),
                        ),
                        child: CustomPaint(
                          painter: isDone || isUploading
                              ? null
                              : _DashedBorderPainter(
                                  color: isHover
                                      ? widget.accentColor
                                      : theme.colorScheme.outline,
                                  radius: 22,
                                ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                            ),
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 240),
                              switchInCurve: Curves.easeOutBack,
                              child: isDone
                                  ? TweenAnimationBuilder<double>(
                                      key: const ValueKey('upload_done'),
                                      tween: Tween<double>(
                                        begin: 0.72,
                                        end: 1.0,
                                      ),
                                      duration: const Duration(
                                        milliseconds: 300,
                                      ),
                                      curve: Curves.elasticOut,
                                      builder: (context, scale, child) =>
                                          Transform.scale(
                                            scale: scale,
                                            child: child,
                                          ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          const AnimatedCheckmarkGraphic(
                                            color: Colors.white,
                                            size: 22,
                                            strokeWidth: 2.3,
                                          ),
                                          const SizedBox(width: 8),
                                          Flexible(
                                            child: Text(
                                              localizations.importUploaded,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 15,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  : isUploading
                                  ? AnimatedBuilder(
                                      key: const ValueKey('uploading'),
                                      animation: _progressController,
                                      builder: (_, _) {
                                        final pct =
                                            (_progressController.value * 100)
                                                .round();
                                        return Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Row(
                                              children: [
                                                Transform.translate(
                                                  offset: Offset(
                                                    0,
                                                    -2.5 *
                                                        (1.0 -
                                                            ((_progressController.value *
                                                                        2) -
                                                                    1.0)
                                                                .abs()),
                                                  ),
                                                  child: Icon(
                                                    Icons.cloud_upload_outlined,
                                                    size: 18,
                                                    color: widget.accentColor,
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Text(
                                                    _fileName ??
                                                        localizations
                                                            .importDefaultStatementFilename,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      fontSize: 13,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 6),
                                                Text(
                                                  '$pct%',
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    color: widget.accentColor,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 8),
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              child: LinearProgressIndicator(
                                                value:
                                                    _progressController.value,
                                                minHeight: 6,
                                                color: widget.accentColor,
                                              ),
                                            ),
                                          ],
                                        );
                                      },
                                    )
                                  : Row(
                                      key: const ValueKey('upload_idle'),
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        AnimatedScale(
                                          scale: isHover ? 1.14 : 1.0,
                                          duration: const Duration(
                                            milliseconds: 180,
                                          ),
                                          child: Icon(
                                            Icons.upload_file_rounded,
                                            color: widget.accentColor,
                                            size: 22,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Flexible(
                                          child: Text(
                                            isHover
                                                ? localizations
                                                      .importReleaseOrTap
                                                : localizations
                                                      .importDropOrBrowse,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w600,
                                              color: isHover
                                                  ? widget.accentColor
                                                  : theme.colorScheme.onSurface,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorMessage!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isPopping ? null : () => _popOnce(),
          child: Text(localizations.importCancel),
        ),
      ],
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;

  const _DashedBorderPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(0.8),
      Radius.circular(radius > 0.8 ? radius - 0.8 : 0.0),
    );
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..color = color.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    const dashLen = 6.0;
    const gapLen = 4.0;
    for (final metric in path.computeMetrics()) {
      var dist = 0.0;
      while (dist < metric.length) {
        final next = (dist + dashLen).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(dist, next), paint);
        dist = next + gapLen;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color;
}
