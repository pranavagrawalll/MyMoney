import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/page_tutorial_overlay.dart';
import 'package:mymoney/widgets/app_animations.dart';
import 'package:mymoney/widgets/charts/chart_theme_helpers.dart';
import 'package:mymoney/widgets/charts/chart_zoom_controller.dart';
import 'package:mymoney/widgets/charts/interactive_chart_viewport.dart';
import 'package:mymoney/widgets/transaction_tile.dart';
import 'package:mymoney/widgets/undo_delete_toast.dart';

/// Emergency spending screen / panel with budget-exclusion guardrails,
/// interactive zoomable trend visualization, and mandatory-reason log.
class EmergencyScreen extends StatefulWidget {
  final List<Transaction> allTransactions;
  final ThemePalette palette;
  final String currency;
  final VoidCallback onAddEmergency;
  final Future<void> Function(Transaction) onEditEmergency;
  final Future<void> Function(Transaction) onDeleteTransaction;
  final bool embedded;

  const EmergencyScreen({
    super.key,
    required this.allTransactions,
    required this.palette,
    this.currency = '₹',
    required this.onAddEmergency,
    required this.onEditEmergency,
    required this.onDeleteTransaction,
    this.embedded = false,
  });

  @override
  State<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends State<EmergencyScreen> {
  final ChartZoomController _zoomController = ChartZoomController();
  Transaction? _pendingDelete;
  final Set<String> _committedDeletedIds = {};
  int _undoToken = 0;

  @override
  void dispose() {
    if (_pendingDelete != null) {
      unawaited(widget.onDeleteTransaction(_pendingDelete!));
    }
    _zoomController.dispose();
    super.dispose();
  }

  Future<void> _handleDelete(Transaction tx) async {
    if (widget.embedded) {
      await widget.onDeleteTransaction(tx);
      return;
    }
    final prev = _pendingDelete;
    if (prev != null && prev.id != tx.id) {
      _committedDeletedIds.add(prev.id);
      await widget.onDeleteTransaction(prev);
    }
    if (!mounted) return;
    setState(() {
      _pendingDelete = tx;
      _undoToken++;
    });
  }

  void _undoPendingDelete() {
    if (_pendingDelete == null) return;
    setState(() => _pendingDelete = null);
  }

  List<_EmergencyMonthPoint> _monthlySeries(List<Transaction> items) {
    if (items.isEmpty) return const [];
    final sorted = [...items]..sort((a, b) => a.date.compareTo(b.date));
    final first = DateTime(sorted.first.date.year, sorted.first.date.month, 1);
    final now = DateTime.now();
    final last = DateTime(now.year, now.month, 1);
    final totals = <String, double>{};
    for (final tx in items) {
      final key =
          '${tx.date.year}-${tx.date.month.toString().padLeft(2, '0')}';
      totals.update(key, (v) => v + tx.amount, ifAbsent: () => tx.amount);
    }
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final points = <_EmergencyMonthPoint>[];
    var cursor = first;
    while (!cursor.isAfter(last)) {
      final key =
          '${cursor.year}-${cursor.month.toString().padLeft(2, '0')}';
      points.add(
        _EmergencyMonthPoint(
          label: '${months[cursor.month - 1]} ${cursor.year % 100}',
          amount: totals[key] ?? 0.0,
        ),
      );
      cursor = DateTime(cursor.year, cursor.month + 1, 1);
    }
    return points;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final emergencyTransactions =
        widget.allTransactions
            .where(
              (item) =>
                  item.isEmergency && !_committedDeletedIds.contains(item.id),
            )
            .toList()
          ..sort((a, b) => b.date.compareTo(a.date));
    final visibleEmergency = _pendingDelete == null
        ? emergencyTransactions
        : emergencyTransactions
            .where((t) => t.id != _pendingDelete!.id)
            .toList();
    final total = visibleEmergency.fold<double>(
      0,
      (sum, item) => sum + item.amount,
    );
    final now = DateTime.now();
    final monthlyTotal = visibleEmergency
        .where(
          (item) => item.date.year == now.year && item.date.month == now.month,
        )
        .fold<double>(0, (sum, item) => sum + item.amount);
    final series = _monthlySeries(visibleEmergency);

    final content = SingleChildScrollView(
      padding: widget.embedded
          ? const EdgeInsets.only(bottom: 100)
          : const EdgeInsets.fromLTRB(22, 16, 22, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TutorialAnchor(
            id: 'emergency.header',
            child: Wrap(
              spacing: 12,
              runSpacing: 10,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!widget.embedded)
                      Text(
                        AppLocalizations.of(context).emergencySpendingTitle,
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: widget.palette.accent,
                        ),
                      ),
                    Text(
                      AppLocalizations.of(context).emergencySpendingSubtitle,
                      style: TextStyle(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                FilledButton.icon(
                  onPressed: widget.onAddEmergency,
                  icon: const Icon(Icons.add),
                  label: Text(AppLocalizations.of(context).addEmergencyBtn),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          TutorialAnchor(
            id: 'emergency.list',
            child: Row(
              children: [
                Expanded(
                  child: _statBox(
                    'This month',
                    '${widget.currency}${monthlyTotal.toStringAsFixed(0)}',
                    theme,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _statBox(
                    'All emergency spend',
                    '${widget.currency}${total.toStringAsFixed(0)}',
                    theme,
                  ),
                ),
              ],
            ),
          ),
          if (series.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: widget.palette.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: theme.colorScheme.outline.withValues(alpha: 0.4),
                ),
              ),
              child: AnimatedChartReveal(
                revealKey: '${series.length}_${total.round()}',
                builder: (context, progress) => InteractiveChartViewport(
                  controller: _zoomController,
                  itemCount: series.length,
                  minVisibleItems: math.min(2, series.length),
                  height: 205,
                  leftPlotInset: 48,
                  rightPlotInset: 10,
                  title: 'Emergency Spend Trend',
                  subtitle: 'Monthly timeline • Pinch, wheel or use + / − to zoom',
                  tooltipBuilder: (context, window, visIdx, anchorX) {
                    final slice = series.sublist(
                      window.startIndex,
                      window.endIndex + 1,
                    );
                    final item = slice[visIdx];
                    return ChartFloatingTooltip(
                      title: item.label,
                      anchorFractionX: anchorX,
                      rows: [
                        (
                          label: 'Emergency Spend',
                          value: '${widget.currency}${item.amount.toStringAsFixed(0)}',
                          color: theme.colorScheme.error,
                        ),
                      ],
                    );
                  },
                  builder: (context, window, hoveredVisIdx) {
                    final visible = series.sublist(
                      window.startIndex,
                      window.endIndex + 1,
                    );
                    return CustomPaint(
                      painter: _EmergencyBarPainter(
                        points: visible,
                        barColor: theme.brightness == Brightness.dark
                            ? const Color(0xFFFF7A6B)
                            : const Color(0xFFE16D55),
                        gridColor: theme.dividerColor,
                        labelColor: theme.colorScheme.onSurfaceVariant,
                        selectedIndex: hoveredVisIdx,
                        revealProgress: progress,
                      ),
                      child: const SizedBox.expand(),
                    );
                  },
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          if (visibleEmergency.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: widget.palette.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: theme.colorScheme.outline.withValues(alpha: 0.38),
                ),
              ),
              child: Column(
                children: [
                  BreathingAccentIcon(
                    icon: Icons.emergency_outlined,
                    color: widget.palette.accent,
                    size: 34,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    AppLocalizations.of(context).noEmergencyPayments,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppLocalizations.of(context).noEmergencyPaymentsHint,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else
            ...emergencyTransactions.map(
              (item) => AnimatedDeletableItem(
                isDeleted: _pendingDelete?.id == item.id,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TransactionTile(
                      transaction: item,
                      palette: widget.palette,
                      currency: widget.currency,
                      selectable: false,
                      isCollapsed: _pendingDelete?.id == item.id,
                      onEditEmergency: () => widget.onEditEmergency(item),
                      onDelete: () => _handleDelete(item),
                    ),
                    if ((item.emergencyReason ?? '').isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                        child: Text(
                          'Reason: ${item.emergencyReason}',
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );

    if (widget.embedded) return content;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyZ, meta: true):
            _undoPendingDelete,
        const SingleActivator(LogicalKeyboardKey.keyZ, control: true):
            _undoPendingDelete,
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(AppLocalizations.of(context).emergencySpendingTitle),
        ),
        body: SafeArea(
          child: Stack(
            children: [
              Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1050),
                  child: content,
                ),
              ),
              if (_pendingDelete != null)
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 18,
                  child: Center(
                    child: UndoDeleteBanner(
                      key: ValueKey('emergency_undo_$_undoToken'),
                      duration: const Duration(seconds: 4),
                      message: '"${_pendingDelete!.title}" deleted',
                      accentColor: widget.palette.accent,
                      onUndo: _undoPendingDelete,
                      onTimeout: () {
                        final tx = _pendingDelete;
                        if (tx != null) {
                          setState(() {
                            _committedDeletedIds.add(tx.id);
                            _pendingDelete = null;
                          });
                          unawaited(widget.onDeleteTransaction(tx));
                        }
                      },
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statBox(String label, String value, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: widget.palette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.38),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmergencyMonthPoint {
  final String label;
  final double amount;

  const _EmergencyMonthPoint({required this.label, required this.amount});
}

class _EmergencyBarPainter extends CustomPainter {
  final List<_EmergencyMonthPoint> points;
  final Color barColor;
  final Color gridColor;
  final Color labelColor;
  final int? selectedIndex;
  final double revealProgress;

  _EmergencyBarPainter({
    required this.points,
    required this.barColor,
    required this.gridColor,
    required this.labelColor,
    required this.selectedIndex,
    this.revealProgress = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    const left = 48.0;
    const top = 10.0;
    const bottom = 26.0;
    const right = 10.0;
    final w = math.max(1.0, size.width - left - right);
    final h = math.max(1.0, size.height - top - bottom);

    final bounds = ChartMath.safeBounds(
      points.map((e) => e.amount),
      fallbackMin: 0,
      fallbackMax: 1000,
      includeZero: true,
    );
    final maxVal = math.max(1.0, bounds.max);
    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.35)
      ..strokeWidth = 1;

    for (var i = 0; i <= 3; i++) {
      final frac = i / 3;
      final y = top + h * (1 - frac);
      canvas.drawLine(Offset(left, y), Offset(left + w, y), gridPaint);
      _paintText(
        canvas,
        ChartMath.compactAmount(maxVal * frac),
        Offset(2, y - 6),
        labelColor,
      );
    }

    final slot = w / points.length;
    final barW = math.min(34.0, math.max(6.0, slot * 0.56));
    final tickIndices = ChartMath.pickTickIndices(points.length, maxTicks: 6).toSet();

    final prog = revealProgress.clamp(0.0, 1.0);
    var lastLabelRight = -1000.0;
    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final barProg = ChartMath.staggeredBarProgress(prog, i, points.length);
      final cx = left + slot * i + slot / 2;
      final bh = (p.amount / maxVal).clamp(0.0, 1.0) * h * barProg;
      final selected = selectedIndex == i;
      final rect = RRect.fromRectAndCorners(
        Rect.fromLTWH(cx - barW / 2, top + h - bh, barW, math.max(2.0, bh)),
        topLeft: const Radius.circular(5),
        topRight: const Radius.circular(5),
      );
      canvas.drawRRect(
        rect,
        Paint()..color = selected ? barColor : barColor.withValues(alpha: 0.8),
      );
      if (selected) {
        canvas.drawLine(
          Offset(cx, top),
          Offset(cx, top + h),
          Paint()
            ..color = labelColor.withValues(alpha: 0.35)
            ..strokeWidth = 1,
        );
      }
      if (tickIndices.contains(i)) {
        lastLabelRight = ChartMath.paintCenteredXLabel(
          canvas,
          text: p.label,
          centerX: cx,
          y: top + h + 6,
          minLeft: left,
          maxRight: left + w,
          color: labelColor,
          lastRight: lastLabelRight,
          bold: selected,
        );
      }
    }
  }

  void _paintText(
    Canvas canvas,
    String text,
    Offset offset,
    Color color, {
    bool bold = false,
  }) {
    final tp = TextPainter(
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
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _EmergencyBarPainter old) =>
      old.points != points ||
      old.selectedIndex != selectedIndex ||
      old.revealProgress != revealProgress;
}
