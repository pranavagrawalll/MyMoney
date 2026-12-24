import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:mymoney/utils/currency_formatter.dart';
import 'package:mymoney/widgets/app_animations.dart';
import 'package:mymoney/widgets/charts/chart_theme_helpers.dart';
import 'package:mymoney/widgets/charts/chart_zoom_controller.dart';
import 'package:mymoney/widgets/charts/interactive_chart_viewport.dart';
import 'package:mymoney/widgets/dashboard_layouts/dashboard_shared_widgets.dart';

const double _cashflowPlotInset = 10.0;

/// Preset 3: Analytics Suite (Agentix)
/// Dense multi-series zoomable area chart, radial gauges, and stacked category bars.
class AnalyticsSuiteDashboardLayout extends StatefulWidget {
  final DashboardViewData data;
  final bool wide;

  const AnalyticsSuiteDashboardLayout({
    super.key,
    required this.data,
    required this.wide,
  });

  @override
  State<AnalyticsSuiteDashboardLayout> createState() =>
      _AnalyticsSuiteDashboardLayoutState();
}

class _AnalyticsSuiteDashboardLayoutState
    extends State<AnalyticsSuiteDashboardLayout> {
  final ChartZoomController _zoomController = ChartZoomController();

  @override
  void dispose() {
    _zoomController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final wide = widget.wide;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final palette = data.palette;
    final incomeColor = isDark
        ? const Color(0xFF4CD995)
        : const Color(0xFF159B70);
    final expenseColor = isDark
        ? const Color(0xFFFF7A6B)
        : const Color(0xFFE16D55);

    final dailyPoints = _buildCashflowSeries(data);
    final categories = data.topExpenseCategories();
    final savingsPct = data.savingsRatePercent;
    final budgetUsedPct = data.budgetUsedPercent;

    final areaCard = Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Cashflow Trajectory (Zoom & Pan)',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15.5,
              color: palette.accent,
            ),
          ),
          const SizedBox(height: 10),
          InteractiveChartViewport(
            controller: _zoomController,
            itemCount: dailyPoints.length,
            minVisibleItems: 3,
            height: 185,
            leftPlotInset: _cashflowPlotInset,
            rightPlotInset: _cashflowPlotInset,
            showZoomControls: true,
            tooltipBuilder: (ctx, window, visIdx, anchorX) {
              final slice = dailyPoints.sublist(
                window.startIndex,
                window.endIndex + 1,
              );
              if (slice.isEmpty) return const SizedBox.shrink();
              final pt = slice[visIdx.clamp(0, slice.length - 1)];
              return ChartFloatingTooltip(
                title: pt.label,
                anchorFractionX: anchorX,
                rows: [
                  (
                    label: 'Net',
                    value: CurrencyFormatter.format(
                      pt.net,
                      currency: data.currency,
                      showPositiveSign: true,
                    ),
                    color: pt.net >= 0 ? incomeColor : expenseColor,
                  ),
                ],
              );
            },
            builder: (ctx, window, hoveredVisIdx) {
              final slice = dailyPoints.sublist(
                window.startIndex,
                window.endIndex + 1,
              );
              return AnimatedChartReveal(
                revealKey:
                    '${dailyPoints.length}_${slice.fold<int>(0, (s, p) => s + p.net.round())}',
                builder: (context, progress) => CustomPaint(
                  size: Size.infinite,
                  painter: _AreaMultiSeriesPainter(
                    points: slice,
                    primaryColor: palette.accent,
                    secondaryColor: palette.chart,
                    leftInset: _cashflowPlotInset,
                    rightInset: _cashflowPlotInset,
                    revealProgress: progress,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );

    final gaugesCard = Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Health Gauges',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: palette.accent,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _RadialMetric(
                  label: 'Savings Rate',
                  percent: savingsPct.clamp(0.0, 100.0),
                  color: incomeColor,
                  trackColor: incomeColor.withValues(alpha: 0.16),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _RadialMetric(
                  label: 'Budget Used',
                  percent: budgetUsedPct,
                  color: budgetUsedPct > 85 ? expenseColor : palette.chart,
                  trackColor: palette.chart.withValues(alpha: 0.16),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final stackedCatsCard = Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Top Expense Allocation',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: palette.accent,
            ),
          ),
          const SizedBox(height: 12),
          if (categories.isEmpty)
            Text(
              'Record expenses to view stacked allocation.',
              style: TextStyle(
                fontSize: 12.5,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          else ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: SizedBox(
                height: 12,
                child: Row(
                  children: categories.map((c) {
                    return Expanded(
                      flex: math.max(1, c.amount.round()),
                      child: Container(color: c.color),
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: categories.map((c) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: c.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${c.category}: ${CurrencyFormatter.format(c.amount, currency: data.currency)}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DashboardHeroBalanceCard(data: data, glassBorder: true),
        const SizedBox(height: 14),
        DashboardQuickActionsBar(data: data),
        const SizedBox(height: 16),
        if (wide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 7, child: areaCard),
              const SizedBox(width: 16),
              Expanded(flex: 5, child: gaugesCard),
            ],
          )
        else ...[
          areaCard,
          const SizedBox(height: 14),
          gaugesCard,
        ],
        const SizedBox(height: 16),
        ScrollReveal(index: 1, child: stackedCatsCard),
        const SizedBox(height: 24),
        ScrollReveal(index: 2, child: DashboardAccountsSection(data: data)),
        const SizedBox(height: 24),
        ScrollReveal(index: 3, child: DashboardRecentSection(data: data)),
      ],
    );
  }

  List<({String label, double income, double expense, double net})>
  _buildCashflowSeries(DashboardViewData data) {
    final map = <String, ({double inc, double exp})>{};
    final now = DateTime.now();
    for (var i = 13; i >= 0; i--) {
      final d = DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(Duration(days: i));
      final key = '${d.day}/${d.month}';
      map[key] = (inc: 0.0, exp: 0.0);
    }
    for (final tx in data.recentTransactions) {
      if (tx.isTransfer) continue;
      final key = '${tx.date.day}/${tx.date.month}';
      if (map.containsKey(key)) {
        final prev = map[key]!;
        map[key] = (
          inc: prev.inc + (tx.isIncome ? tx.amount : 0.0),
          exp: prev.exp + (tx.isIncome ? 0.0 : tx.amount),
        );
      }
    }
    var running = 0.0;
    return map.entries.map((e) {
      running += e.value.inc - e.value.exp;
      return (
        label: e.key,
        income: e.value.inc,
        expense: e.value.exp,
        net: running,
      );
    }).toList();
  }
}

class _RadialMetric extends StatelessWidget {
  final String label;
  final double percent;
  final Color color;
  final Color trackColor;

  const _RadialMetric({
    required this.label,
    required this.percent,
    required this.color,
    required this.trackColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: 84,
          height: 84,
          child: AnimatedChartReveal(
            revealKey: '${label}_${percent.toStringAsFixed(1)}',
            builder: (context, progress) => CustomPaint(
              painter: DonutRingPainter(
                fraction: (percent / 100.0).clamp(0.0, 1.0),
                color: color,
                trackColor: trackColor,
                strokeWidth: 9,
                revealProgress: progress,
              ),
              child: Center(
                child: Text(
                  '${(percent * progress).toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: color,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _AreaMultiSeriesPainter extends CustomPainter {
  final List<({String label, double income, double expense, double net})>
  points;
  final Color primaryColor;
  final Color secondaryColor;
  final double leftInset;
  final double rightInset;
  final double revealProgress;

  const _AreaMultiSeriesPainter({
    required this.points,
    required this.primaryColor,
    required this.secondaryColor,
    required this.leftInset,
    required this.rightInset,
    this.revealProgress = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final plotLeft = leftInset;
    final plotRight = size.width - rightInset;
    final plotWidth = math.max(1.0, plotRight - plotLeft);
    final vals = points.map((p) => p.net).toList();
    var minV = vals.reduce(math.min);
    var maxV = vals.reduce(math.max);
    if ((maxV - minV).abs() < 1) {
      minV -= 10;
      maxV += 10;
    }

    final prog = revealProgress.clamp(0.0, 1.0);
    canvas.save();
    if (prog < 1.0) {
      canvas.clipRect(
        Rect.fromLTWH(plotLeft, 0, plotWidth * prog, size.height),
      );
    }

    final linePath = Path();
    final areaPath = Path();
    for (var i = 0; i < points.length; i++) {
      final x = points.length == 1
          ? plotLeft + plotWidth / 2
          : plotLeft + (i / (points.length - 1)) * plotWidth;
      final norm = (points[i].net - minV) / (maxV - minV);
      final y = size.height - 12 - norm * (size.height - 24);
      if (i == 0) {
        linePath.moveTo(x, y);
        areaPath.moveTo(x, size.height - 12);
        areaPath.lineTo(x, y);
      } else {
        linePath.lineTo(x, y);
        areaPath.lineTo(x, y);
      }
    }
    areaPath.lineTo(plotRight, size.height - 12);
    areaPath.close();

    final areaPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          primaryColor.withValues(alpha: 0.34),
          secondaryColor.withValues(alpha: 0.03),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawPath(areaPath, areaPaint);
    canvas.drawPath(
      linePath,
      Paint()
        ..color = primaryColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AreaMultiSeriesPainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.primaryColor != primaryColor ||
      oldDelegate.revealProgress != revealProgress;
}
