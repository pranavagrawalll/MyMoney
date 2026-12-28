import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/utils/currency_formatter.dart';
import 'package:mymoney/widgets/app_animations.dart';
import 'package:mymoney/widgets/charts/chart_theme_helpers.dart';
import 'package:mymoney/widgets/charts/chart_zoom_controller.dart';
import 'package:mymoney/widgets/charts/interactive_chart_viewport.dart';

typedef AnalysisTransactionData = ({
  DateTime date,
  double amount,
  bool isIncome,
  String category,
  bool isEmergency,
  bool isInvestment,
});

enum _AnalysisGranularity { daily, weekly, monthly }

class FinancialAnalysisCharts extends StatefulWidget {
  final List<AnalysisTransactionData> transactions;
  final Color accentColor;
  final Color cardColor;
  final Color chartColor;
  final String currency;

  const FinancialAnalysisCharts({
    super.key,
    required this.transactions,
    required this.accentColor,
    required this.cardColor,
    required this.chartColor,
    this.currency = '₹',
  });

  @override
  State<FinancialAnalysisCharts> createState() =>
      _FinancialAnalysisChartsState();
}

enum _PieBreakdownMode { categories, flowTypes, income }

class _FinancialAnalysisChartsState extends State<FinancialAnalysisCharts> {
  String _scope = 'Overall'; // 'Monthly', '3M', '6M', 'Overall'
  _AnalysisGranularity _granularity = _AnalysisGranularity.monthly;
  _PieBreakdownMode _pieMode = _PieBreakdownMode.categories;
  int _histogramBinCount = 6;
  bool _donutStyle = true;
  bool _cumulativeLineMode = true;
  bool _showAverageLine = true;
  bool _showAreaFill = true;
  bool _includeInvestments = true;
  bool _includeEmergency = true;
  bool _showBar = true;
  bool _showLine = true;
  bool _showPie = true;
  bool _showHistogram = true;
  bool _showWeekday = true;

  int? _selectedPieSlice;

  final ChartZoomController _barZoom = ChartZoomController();
  final ChartZoomController _lineZoom = ChartZoomController();
  final ChartZoomController _histZoom = ChartZoomController();
  final ChartZoomController _weekdayZoom = ChartZoomController();
  final TransformationController _pieTransform = TransformationController();
  double _pieScale = 1.0;

  bool get _supportsTouchScaleGestures =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void dispose() {
    _barZoom.dispose();
    _lineZoom.dispose();
    _histZoom.dispose();
    _weekdayZoom.dispose();
    _pieTransform.dispose();
    super.dispose();
  }

  String _localizedScope(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return switch (_scope) {
      'Monthly' => l10n.scopeMonthly,
      '3M' => l10n.scope3M,
      '6M' => l10n.scope6M,
      _ => l10n.scopeOverall,
    };
  }

  void _setPieScale(double targetScale) {
    final clamped = targetScale.clamp(0.25, 4.0);
    if ((clamped - 1.0).abs() < 0.02) {
      _pieTransform.value = Matrix4.identity();
      setState(() => _pieScale = 1.0);
      return;
    }
    const cx = 102.5;
    const cy = 102.5;
    _pieTransform.value = Matrix4.identity()
      ..translateByDouble(cx, cy, 0.0, 1.0)
      ..scaleByDouble(clamped, clamped, 1.0, 1.0)
      ..translateByDouble(-cx, -cy, 0.0, 1.0);
    setState(() => _pieScale = clamped);
  }

  static const List<Color> _piePalette = [
    Color(0xFF2878B5),
    Color(0xFFF39C35),
    Color(0xFF159B70),
    Color(0xFF9254C8),
    Color(0xFFE16D55),
    Color(0xFF16A6A1),
    Color(0xFFD65DB1),
    Color(0xFF8A6D3B),
  ];

  List<AnalysisTransactionData> get _filteredBaseTransactions {
    return widget.transactions.where((t) {
      if (!_includeInvestments && t.isInvestment) return false;
      if (!_includeEmergency && t.isEmergency) return false;
      return true;
    }).toList();
  }

  List<AnalysisTransactionData> get _scopedTransactions {
    final now = DateTime.now();
    final base = _filteredBaseTransactions;
    switch (_scope) {
      case 'Monthly':
        return base
            .where((t) => t.date.year == now.year && t.date.month == now.month)
            .toList();
      case '3M':
        final cutoff = DateTime(now.year, now.month - 3, now.day);
        return base.where((t) => !t.date.isBefore(cutoff)).toList();
      case '6M':
        final cutoff = DateTime(now.year, now.month - 6, now.day);
        return base.where((t) => !t.date.isBefore(cutoff)).toList();
      default:
        return base;
    }
  }

  List<_PeriodCashflow> get _periodSeries {
    final source = _scope == 'Overall'
        ? _filteredBaseTransactions
        : _scopedTransactions;
    final map = <String, ({double income, double expense})>{};
    for (final t in source) {
      if (t.isInvestment && t.isIncome) {
        // SELL proceeds are not ordinary income.
        continue;
      }
      final key = switch (_granularity) {
        _AnalysisGranularity.daily =>
          '${t.date.year}-${t.date.month.toString().padLeft(2, '0')}-${t.date.day.toString().padLeft(2, '0')}',
        _AnalysisGranularity.weekly => () {
          final mon = t.date.subtract(Duration(days: t.date.weekday - 1));
          return '${mon.year}-${mon.month.toString().padLeft(2, '0')}-${mon.day.toString().padLeft(2, '0')}';
        }(),
        _AnalysisGranularity.monthly =>
          '${t.date.year}-${t.date.month.toString().padLeft(2, '0')}',
      };
      final prev = map[key] ?? (income: 0.0, expense: 0.0);
      map[key] = (
        income: prev.income + (t.isIncome ? t.amount : 0.0),
        expense: prev.expense + (!t.isIncome ? t.amount : 0.0),
      );
    }
    final keys = map.keys.toList()..sort();
    return keys
        .map(
          (k) => _PeriodCashflow(
            label: k,
            income: map[k]!.income,
            expense: map[k]!.expense,
          ),
        )
        .toList();
  }

  List<_PieCategory> get _pieCategories {
    final totals =
        <String, ({double total, int count, double minAmt, double maxAmt})>{};
    for (final t in _scopedTransactions) {
      if (_pieMode == _PieBreakdownMode.income) {
        if (!t.isIncome || t.isInvestment) continue;
      } else {
        if (t.isIncome) continue;
      }
      final label = switch (_pieMode) {
        _PieBreakdownMode.categories =>
          t.isInvestment
              ? 'Investment • ${t.category}'
              : (t.isEmergency ? 'Emergency • ${t.category}' : t.category),
        _PieBreakdownMode.flowTypes =>
          t.isInvestment
              ? 'Investments'
              : (t.isEmergency ? 'Emergency' : 'Regular Spend'),
        _PieBreakdownMode.income => t.category,
      };
      final prev = totals[label];
      if (prev == null) {
        totals[label] = (
          total: t.amount,
          count: 1,
          minAmt: t.amount,
          maxAmt: t.amount,
        );
      } else {
        totals[label] = (
          total: prev.total + t.amount,
          count: prev.count + 1,
          minAmt: math.min(prev.minAmt, t.amount),
          maxAmt: math.max(prev.maxAmt, t.amount),
        );
      }
    }
    final sorted = totals.entries.toList()
      ..sort((a, b) => b.value.total.compareTo(a.value.total));
    return [
      for (var i = 0; i < sorted.length; i++)
        _PieCategory(
          label: sorted[i].key,
          amount: sorted[i].value.total,
          count: sorted[i].value.count,
          minAmount: sorted[i].value.minAmt,
          maxAmount: sorted[i].value.maxAmt,
          color: _piePalette[i % _piePalette.length],
        ),
    ];
  }

  int? _hitTestPieSlice(
    Offset localPos,
    Size boxSize,
    List<_PieCategory> slices,
    double total,
  ) {
    if (slices.isEmpty || total <= 0) return null;
    final center = Offset(boxSize.width / 2, boxSize.height / 2);
    final delta = localPos - center;
    final radius = math.min(boxSize.width, boxSize.height) / 2 - 6;
    final dist = delta.distance;
    if (dist > radius + 8) return null;
    if (_donutStyle && dist < radius * 0.48) return null;
    var angle = math.atan2(delta.dy, delta.dx) + math.pi / 2;
    if (angle < 0) angle += 2 * math.pi;
    var accum = 0.0;
    for (var i = 0; i < slices.length; i++) {
      final sweep = (slices[i].amount / total) * 2 * math.pi;
      if (angle >= accum && angle <= accum + sweep) {
        return i;
      }
      accum += sweep;
    }
    return null;
  }

  List<_HistogramBucket> get _histogramBuckets {
    final amounts = _scopedTransactions
        .where((t) => !t.isIncome && t.amount > 0)
        .map((t) => t.amount)
        .toList();
    if (amounts.isEmpty) return [];

    final minVal = amounts.reduce(math.min);
    final maxVal = amounts.reduce(math.max);
    final binCount = _histogramBinCount.clamp(4, 10);
    if (maxVal <= minVal) {
      return [
        _HistogramBucket(low: minVal, high: maxVal, count: amounts.length),
      ];
    }
    final step = (maxVal - minVal) / binCount;
    final counts = List<int>.filled(binCount, 0);
    for (final val in amounts) {
      final idx = (((val - minVal) / (maxVal - minVal)) * binCount)
          .floor()
          .clamp(0, binCount - 1)
          .toInt();
      counts[idx]++;
    }
    return [
      for (var i = 0; i < binCount; i++)
        _HistogramBucket(
          low: minVal + step * i,
          high: minVal + step * (i + 1),
          count: counts[i],
        ),
    ];
  }

  List<({String day, double total, int count})> get _weekdaySpend {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final totals = List<double>.filled(7, 0);
    final counts = List<int>.filled(7, 0);
    for (final t in _scopedTransactions) {
      if (t.isIncome) continue;
      final idx = (t.date.weekday - 1).clamp(0, 6);
      totals[idx] += t.amount;
      counts[idx]++;
    }
    return [
      for (var i = 0; i < 7; i++)
        (day: names[i], total: totals[i], count: counts[i]),
    ];
  }

  Future<void> _openCustomizeDialog() async {
    var gran = _granularity;
    var bins = _histogramBinCount;
    var donut = _donutStyle;
    var avgLine = _showAverageLine;
    var areaFill = _showAreaFill;
    var incInv = _includeInvestments;
    var incEmg = _includeEmergency;
    var sBar = _showBar;
    var sLine = _showLine;
    var sPie = _showPie;
    var sHist = _showHistogram;
    var sWeek = _showWeekday;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          final l10n = AppLocalizations.of(context);
          return AlertDialog(
            title: Text(l10n.customizeVisualAnalytics),
            content: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.timeGranularityLabel,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final g in _AnalysisGranularity.values)
                          ChoiceChip(
                            label: Text(
                              g.name[0].toUpperCase() + g.name.substring(1),
                            ),
                            selected: gran == g,
                            onSelected: (_) => setModalState(() => gran = g),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.histogramBracketsLabel,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final count in [4, 6, 8, 10])
                          ChoiceChip(
                            label: Text('$count bins'),
                            selected: bins == count,
                            onSelected: (_) =>
                                setModalState(() => bins = count),
                          ),
                      ],
                    ),
                    const Divider(height: 18),
                    Text(
                      l10n.visibleChartsLabel,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: sBar,
                      title: Text(l10n.chartBarLabel),
                      onChanged: (v) => setModalState(() => sBar = v ?? true),
                    ),
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: sLine,
                      title: Text(l10n.chartLineLabel),
                      onChanged: (v) => setModalState(() => sLine = v ?? true),
                    ),
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: sPie,
                      title: Text(l10n.chartPieLabel),
                      onChanged: (v) => setModalState(() => sPie = v ?? true),
                    ),
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: sHist,
                      title: Text(l10n.chartHistogramLabel),
                      onChanged: (v) => setModalState(() => sHist = v ?? true),
                    ),
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: sWeek,
                      title: Text(l10n.chartWeekdayLabel),
                      onChanged: (v) => setModalState(() => sWeek = v ?? true),
                    ),
                    const Divider(height: 18),
                    SwitchListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.donutStyleLabel),
                      value: donut,
                      onChanged: (v) => setModalState(() => donut = v),
                    ),
                    SwitchListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.showDashedAvgLabel),
                      value: avgLine,
                      onChanged: (v) => setModalState(() => avgLine = v),
                    ),
                    SwitchListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.areaShadingLabel),
                      value: areaFill,
                      onChanged: (v) => setModalState(() => areaFill = v),
                    ),
                    SwitchListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.includeInvBuyLabel),
                      value: incInv,
                      onChanged: (v) => setModalState(() => incInv = v),
                    ),
                    SwitchListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.includeEmergencyLabel),
                      value: incEmg,
                      onChanged: (v) => setModalState(() => incEmg = v),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () {
                  _barZoom.reset();
                  _lineZoom.reset();
                  _histZoom.reset();
                  _weekdayZoom.reset();
                  setState(() {
                    _granularity = gran;
                    _histogramBinCount = bins;
                    _donutStyle = donut;
                    _showAverageLine = avgLine;
                    _showAreaFill = areaFill;
                    _includeInvestments = incInv;
                    _includeEmergency = incEmg;
                    _showBar = sBar;
                    _showLine = sLine;
                    _showPie = sPie;
                    _showHistogram = sHist;
                    _showWeekday = sWeek;
                    _selectedPieSlice = null;
                  });
                  Navigator.of(ctx).pop();
                },
                child: Text(l10n.applyLabel),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final periods = _periodSeries;
    final pie = _pieCategories;
    final hist = _histogramBuckets;
    final weekday = _weekdaySpend;
    final totalPie = pie.fold<double>(0, (s, c) => s + c.amount);

    final cumulativeSavings = <double>[];
    var running = 0.0;
    for (final p in periods) {
      running += p.net;
      cumulativeSavings.add(running);
    }
    final lineSeries = _cumulativeLineMode
        ? cumulativeSavings
        : periods.map((p) => p.net).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Text(
              'Visual Analytics',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SegmentedButton<String>(
                  segments: [
                    ButtonSegment(
                      value: 'Monthly',
                      label: Text(
                        AppLocalizations.of(context).scopeMonthly,
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                    ButtonSegment(
                      value: '3M',
                      label: Text(
                        AppLocalizations.of(context).scope3M,
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                    ButtonSegment(
                      value: '6M',
                      label: Text(
                        AppLocalizations.of(context).scope6M,
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                    ButtonSegment(
                      value: 'Overall',
                      label: Text(
                        AppLocalizations.of(context).scopeOverall,
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                  ],
                  selected: {_scope},
                  onSelectionChanged: (v) {
                    _barZoom.reset();
                    _lineZoom.reset();
                    _histZoom.reset();
                    _weekdayZoom.reset();
                    setState(() {
                      _scope = v.first;
                      _selectedPieSlice = null;
                    });
                  },
                ),
                OutlinedButton.icon(
                  onPressed: _openCustomizeDialog,
                  icon: const Icon(Icons.tune_rounded, size: 17),
                  label: Text(AppLocalizations.of(context).customizeLabel),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),

        // 1. Bar Graph: Income vs Expenses
        if (_showBar) ...[
          _chartCard(
            context,
            title: AppLocalizations.of(context).barGraphIncomeVsExpenses(
              '${_granularity.name[0].toUpperCase()}${_granularity.name.substring(1)}',
            ),
            subtitle: _showAverageLine
                ? AppLocalizations.of(context).barGraphLegendAvg
                : AppLocalizations.of(context).barGraphLegend,
            child: periods.isEmpty
                ? _EmptyChartNote(
                    AppLocalizations.of(context).emptyBarGraphHint,
                  )
                : AnimatedChartReveal(
                    revealKey:
                        'bar_${_scope}_${_granularity.name}_${periods.length}',
                    builder: (context, progress) => InteractiveChartViewport(
                      controller: _barZoom,
                      itemCount: periods.length,
                      minVisibleItems: math.min(2, periods.length),
                      height: 255,
                      leftPlotInset: 48,
                      rightPlotInset: 6,
                      tooltipBuilder: (context, window, visIdx, anchorX) {
                        final visible = periods.sublist(
                          window.startIndex,
                          window.endIndex + 1,
                        );
                        final m = visible[visIdx];
                        final isDark = theme.brightness == Brightness.dark;
                        final up = isDark
                            ? const Color(0xFF4CD995)
                            : const Color(0xFF159B70);
                        final down = isDark
                            ? const Color(0xFFFF7A6B)
                            : const Color(0xFFE16D55);
                        final marginPct = m.income > 0
                            ? ((m.net / m.income) * 100)
                            : null;
                        return ChartFloatingTooltip(
                          title: m.label,
                          anchorFractionX: anchorX,
                          deltaPercent: marginPct,
                          deltaLabel: marginPct == null ? null : 'margin',
                          rows: [
                            (
                              label: 'Income',
                              value:
                                  '${widget.currency}${m.income.toStringAsFixed(0)}',
                              color: up,
                            ),
                            (
                              label: 'Expense',
                              value:
                                  '${widget.currency}${m.expense.toStringAsFixed(0)}',
                              color: down,
                            ),
                            (
                              label: 'Net',
                              value: CurrencyFormatter.format(
                                m.net,
                                currency: widget.currency,
                                showPositiveSign: true,
                              ),
                              color: m.net >= 0 ? up : down,
                            ),
                          ],
                        );
                      },
                      builder: (context, window, hoveredVisIdx) {
                        final visible = periods.sublist(
                          window.startIndex,
                          window.endIndex + 1,
                        );
                        return CustomPaint(
                          painter: _GroupedBarPainter(
                            series: visible,
                            gridColor: theme.dividerColor,
                            labelColor: theme.colorScheme.onSurfaceVariant,
                            currency: widget.currency,
                            showAverageLine: _showAverageLine,
                            selectedIndex: hoveredVisIdx,
                            revealProgress: progress,
                          ),
                          child: const SizedBox.expand(),
                        );
                      },
                    ),
                  ),
          ),
          const SizedBox(height: 14),
        ],

        // 2. Line Graph: Cumulative or Period Savings Trend
        if (_showLine) ...[
          _chartCard(
            context,
            title: AppLocalizations.of(context).lineGraphSavingsTrend,
            subtitle: _cumulativeLineMode
                ? AppLocalizations.of(context).lineGraphCumulativeSubtitle
                : AppLocalizations.of(context)
                      .lineGraphPerPeriodSubtitle(_granularity.name),
            trailing: SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: true,
                  label: Text(
                    AppLocalizations.of(context).cumulativeLabel,
                    maxLines: 1,
                    softWrap: false,
                  ),
                ),
                ButtonSegment(
                  value: false,
                  label: Text(
                    AppLocalizations.of(context).perPeriodLabel,
                    maxLines: 1,
                    softWrap: false,
                  ),
                ),
              ],
              selected: {_cumulativeLineMode},
              onSelectionChanged: (v) =>
                  setState(() => _cumulativeLineMode = v.first),
            ),
            child: periods.isEmpty
                ? _EmptyChartNote(
                    AppLocalizations.of(context).emptyLineGraphHint,
                  )
                : AnimatedChartReveal(
                    revealKey:
                        'line_${_scope}_${_granularity.name}_$_cumulativeLineMode',
                    builder: (context, progress) => InteractiveChartViewport(
                      controller: _lineZoom,
                      itemCount: periods.length,
                      minVisibleItems: math.min(2, periods.length),
                      height: 255,
                      leftPlotInset: 48,
                      rightPlotInset: 8,
                      tooltipBuilder: (context, window, visIdx, anchorX) {
                        final globalIdx = window.startIndex + visIdx;
                        final p = periods[globalIdx];
                        final cum = cumulativeSavings[globalIdx];
                        final isDark = theme.brightness == Brightness.dark;
                        final up = isDark
                            ? const Color(0xFF4CD995)
                            : const Color(0xFF159B70);
                        final down = isDark
                            ? const Color(0xFFFF7A6B)
                            : const Color(0xFFE16D55);
                        return ChartFloatingTooltip(
                          title: p.label,
                          anchorFractionX: anchorX,
                          rows: [
                            (
                              label: 'Period Net',
                              value: CurrencyFormatter.format(
                                p.net,
                                currency: widget.currency,
                                showPositiveSign: true,
                              ),
                              color: p.net >= 0 ? up : down,
                            ),
                            (
                              label: 'Cumulative',
                              value: CurrencyFormatter.format(
                                cum,
                                currency: widget.currency,
                                showPositiveSign: true,
                              ),
                              color: widget.chartColor,
                            ),
                          ],
                        );
                      },
                      builder: (context, window, hoveredVisIdx) {
                        final visibleValues = lineSeries.sublist(
                          window.startIndex,
                          window.endIndex + 1,
                        );
                        final visibleLabels = periods
                            .sublist(window.startIndex, window.endIndex + 1)
                            .map((p) => p.label)
                            .toList();
                        return CustomPaint(
                          painter: _SavingsLinePainter(
                            values: visibleValues,
                            labels: visibleLabels,
                            lineColor: widget.chartColor,
                            gridColor: theme.dividerColor,
                            labelColor: theme.colorScheme.onSurfaceVariant,
                            currency: widget.currency,
                            showAverageLine: _showAverageLine,
                            showAreaFill: _showAreaFill,
                            selectedIndex: hoveredVisIdx,
                            revealProgress: progress,
                          ),
                          child: const SizedBox.expand(),
                        );
                      },
                    ),
                  ),
          ),
          const SizedBox(height: 14),
        ],

        // 3. Pie / Donut Chart: Detailed Breakdown
        if (_showPie) ...[
          _chartCard(
            context,
            title: switch (_pieMode) {
              _PieBreakdownMode.categories => AppLocalizations.of(
                context,
              ).pieChartExpenseDistribution(_localizedScope(context)),
              _PieBreakdownMode.flowTypes => AppLocalizations.of(
                context,
              ).pieChartOutflowTypes(_localizedScope(context)),
              _PieBreakdownMode.income => AppLocalizations.of(
                context,
              ).pieChartIncomeSources(_localizedScope(context)),
            },
            subtitle: AppLocalizations.of(context).pieChartSubtitle,
            trailing: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SegmentedButton<_PieBreakdownMode>(
                style: ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  padding: const WidgetStatePropertyAll(
                    EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  ),
                ),
                segments: [
                  ButtonSegment(
                    value: _PieBreakdownMode.categories,
                    label: Text(
                      AppLocalizations.of(context).categoriesTab,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ButtonSegment(
                    value: _PieBreakdownMode.flowTypes,
                    label: Text(
                      AppLocalizations.of(context).channelsTab,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ButtonSegment(
                    value: _PieBreakdownMode.income,
                    label: Text(
                      AppLocalizations.of(context).incomeLabel,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                selected: {_pieMode},
                onSelectionChanged: (v) => setState(() {
                  _pieMode = v.first;
                  _selectedPieSlice = null;
                }),
              ),
            ),
            child: pie.isEmpty
                ? _EmptyChartNote(
                    _pieMode == _PieBreakdownMode.income
                        ? AppLocalizations.of(context).noIncomePeriod
                        : AppLocalizations.of(context).noExpensesPeriod,
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Align(
                        alignment: Alignment.centerRight,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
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
                              InkWell(
                                borderRadius: BorderRadius.circular(6),
                                onTap: _pieScale > 0.26
                                    ? () => _setPieScale(_pieScale / 1.3)
                                    : null,
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: Icon(
                                    Icons.remove_rounded,
                                    size: 16,
                                    color: _pieScale > 0.26
                                        ? theme.colorScheme.onSurface
                                        : theme.disabledColor,
                                  ),
                                ),
                              ),
                              Tooltip(
                                message: (_pieScale - 1.0).abs() > 0.02
                                    ? AppLocalizations.of(context)
                                          .resetZoomTooltip
                                    : AppLocalizations.of(context)
                                          .defaultZoomTooltip,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(6),
                                  onTap: (_pieScale - 1.0).abs() > 0.02
                                      ? () => _setPieScale(1.0)
                                      : null,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 4,
                                    ),
                                    child: Text(
                                      '${_pieScale.toStringAsFixed(_pieScale < 1.0 ? 2 : 1)}x',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color:
                                                (_pieScale - 1.0).abs() > 0.02
                                                ? theme.colorScheme.primary
                                                : theme
                                                      .colorScheme
                                                      .onSurfaceVariant,
                                          ),
                                    ),
                                  ),
                                ),
                              ),
                              InkWell(
                                borderRadius: BorderRadius.circular(6),
                                onTap: _pieScale < 3.95
                                    ? () => _setPieScale(_pieScale * 1.3)
                                    : null,
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: Icon(
                                    Icons.add_rounded,
                                    size: 16,
                                    color: _pieScale < 3.95
                                        ? theme.colorScheme.onSurface
                                        : theme.disabledColor,
                                  ),
                                ),
                              ),
                              if ((_pieScale - 1.0).abs() > 0.02)
                                InkWell(
                                  borderRadius: BorderRadius.circular(6),
                                  onTap: () => _setPieScale(1.0),
                                  child: const Padding(
                                    padding: EdgeInsets.all(4),
                                    child: Icon(
                                      Icons.fit_screen_rounded,
                                      size: 16,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          const chartSize = Size(205, 205);
                          final pieContent = MouseRegion(
                            cursor: SystemMouseCursors.click,
                            onHover: (e) {
                              final hit = _hitTestPieSlice(
                                e.localPosition,
                                chartSize,
                                pie,
                                totalPie,
                              );
                              if (hit != _selectedPieSlice) {
                                setState(() => _selectedPieSlice = hit);
                              }
                            },
                            onExit: (_) =>
                                setState(() => _selectedPieSlice = null),
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTapDown: _supportsTouchScaleGestures
                                  ? (d) {
                                      final hit = _hitTestPieSlice(
                                        d.localPosition,
                                        chartSize,
                                        pie,
                                        totalPie,
                                      );
                                      setState(() {
                                        _selectedPieSlice =
                                            (hit != null &&
                                                hit == _selectedPieSlice)
                                            ? null
                                            : hit;
                                      });
                                    }
                                  : null,
                              child: AnimatedChartReveal(
                                revealKey:
                                    'pie_${_scope}_${_pieMode.name}_$_donutStyle',
                                builder: (context, progress) => CustomPaint(
                                  painter: _PieChartPainter(
                                    slices: pie,
                                    total: totalPie,
                                    selectedIndex: _selectedPieSlice,
                                    donutStyle: _donutStyle,
                                    centerColor: widget.cardColor,
                                    textColor: theme.colorScheme.onSurface,
                                    subTextColor:
                                        theme.colorScheme.onSurfaceVariant,
                                    currency: widget.currency,
                                    revealProgress: progress,
                                  ),
                                ),
                              ),
                            ),
                          );
                          final pieView = _supportsTouchScaleGestures
                              ? InteractiveViewer(
                                  transformationController: _pieTransform,
                                  minScale: 0.25,
                                  maxScale: 4.0,
                                  panEnabled: (_pieScale - 1.0).abs() > 0.02,
                                  trackpadScrollCausesScale: false,
                                  onInteractionEnd: (_) {
                                    final scale = _pieTransform.value
                                        .getMaxScaleOnAxis();
                                    if ((scale - _pieScale).abs() > 0.02) {
                                      setState(() => _pieScale = scale);
                                    }
                                  },
                                  child: pieContent,
                                )
                              : Transform(
                                  transform: _pieTransform.value,
                                  child: pieContent,
                                );
                          final chart = ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: SizedBox(
                              width: chartSize.width,
                              height: chartSize.height,
                              child: pieView,
                            ),
                          );
                          final legend = Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (var i = 0; i < pie.length; i++)
                                InkWell(
                                  borderRadius: BorderRadius.circular(8),
                                  onTap: () => setState(
                                    () => _selectedPieSlice =
                                        _selectedPieSlice == i ? null : i,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 5,
                                      horizontal: 4,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              width: 10,
                                              height: 10,
                                              decoration: BoxDecoration(
                                                color: pie[i].color,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            const SizedBox(width: 7),
                                            Expanded(
                                              child: Text(
                                                '${pie[i].label} (${pie[i].count} txn${pie[i].count == 1 ? '' : 's'} • avg ${widget.currency}${pie[i].average.toStringAsFixed(0)})',
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight:
                                                      _selectedPieSlice == i
                                                      ? FontWeight.bold
                                                      : FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              '${widget.currency}${pie[i].amount.toStringAsFixed(0)} (${(pie[i].amount / totalPie * 100).toStringAsFixed(1)}%)',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        AnimatedFractionBar(
                                          fraction: (pie[i].amount / totalPie)
                                              .clamp(0.0, 1.0),
                                          color: pie[i].color,
                                          trackColor: pie[i].color.withValues(
                                            alpha: 0.14,
                                          ),
                                          height: 4,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          );
                          if (constraints.maxWidth < 480) {
                            return Column(
                              children: [
                                Center(child: chart),
                                const SizedBox(height: 12),
                                legend,
                              ],
                            );
                          }
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              chart,
                              const SizedBox(width: 18),
                              Expanded(child: legend),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 10),
                      Builder(
                        builder: (context) {
                          final idx =
                              (_selectedPieSlice != null &&
                                  _selectedPieSlice! < pie.length)
                              ? _selectedPieSlice!
                              : 0;
                          final s = pie[idx];
                          final share = totalPie > 0
                              ? (s.amount / totalPie * 100)
                              : 0.0;
                          return Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: s.color.withValues(alpha: 0.09),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: s.color.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Text(
                              '${_selectedPieSlice == null ? 'Top Category' : 'Selected'}: ${s.label}  •  '
                              'Total ${widget.currency}${s.amount.toStringAsFixed(0)} (${share.toStringAsFixed(1)}%)  •  '
                              '${s.count} txns  •  Avg ${widget.currency}${s.average.toStringAsFixed(0)}  •  '
                              'Min ${widget.currency}${s.minAmount.toStringAsFixed(0)} / Max ${widget.currency}${s.maxAmount.toStringAsFixed(0)}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 14),
        ],

        // 4. Histogram: Transaction Amount Distribution
        if (_showHistogram) ...[
          _chartCard(
            context,
            title: AppLocalizations.of(context)
                .chartHistogramTitle(_localizedScope(context)),
            subtitle: AppLocalizations.of(context)
                .chartHistogramSubtitle(hist.length),
            child: hist.isEmpty
                ? _EmptyChartNote(
                    AppLocalizations.of(context).chartHistogramEmpty,
                  )
                : AnimatedChartReveal(
                    revealKey: 'hist_${_scope}_$_histogramBinCount',
                    builder: (context, progress) => InteractiveChartViewport(
                      controller: _histZoom,
                      itemCount: hist.length,
                      minVisibleItems: math.min(2, hist.length),
                      height: 225,
                      leftPlotInset: 34,
                      rightPlotInset: 6,
                      tooltipBuilder: (context, window, visIdx, anchorX) {
                        final visible = hist.sublist(
                          window.startIndex,
                          window.endIndex + 1,
                        );
                        final b = visible[visIdx];
                        final globalIdx = window.startIndex + visIdx;
                        final l10n = AppLocalizations.of(context);
                        return ChartFloatingTooltip(
                          title: l10n.chartBandLabel(globalIdx + 1),
                          anchorFractionX: anchorX,
                          rows: [
                            (
                              label: l10n.chartRangeLabel,
                              value:
                                  '${widget.currency}${b.low.toStringAsFixed(0)} – ${widget.currency}${b.high.toStringAsFixed(0)}',
                              color: widget.chartColor,
                            ),
                            (
                              label: l10n.chartTransactionsLabel,
                              value: l10n.chartDebitCount(b.count),
                              color: null,
                            ),
                          ],
                        );
                      },
                      builder: (context, window, hoveredVisIdx) {
                        final visible = hist.sublist(
                          window.startIndex,
                          window.endIndex + 1,
                        );
                        return CustomPaint(
                          painter: _HistogramPainter(
                            buckets: visible,
                            barColor: widget.chartColor,
                            gridColor: theme.dividerColor,
                            labelColor: theme.colorScheme.onSurfaceVariant,
                            currency: widget.currency,
                            selectedIndex: hoveredVisIdx,
                            revealProgress: progress,
                          ),
                          child: const SizedBox.expand(),
                        );
                      },
                    ),
                  ),
          ),
          const SizedBox(height: 14),
        ],

        // 5. Day-of-Week Outflow Pattern
        if (_showWeekday)
          _chartCard(
            context,
            title: AppLocalizations.of(context)
                .chartWeekdayTitle(_localizedScope(context)),
            subtitle: AppLocalizations.of(context).chartWeekdaySubtitle,
            child: AnimatedChartReveal(
              revealKey: 'weekday_$_scope',
              builder: (context, progress) => InteractiveChartViewport(
                controller: _weekdayZoom,
                itemCount: weekday.length,
                minVisibleItems: math.min(2, weekday.length),
                height: 215,
                leftPlotInset: 48,
                rightPlotInset: 6,
                tooltipBuilder: (context, window, visIdx, anchorX) {
                  final visible = weekday.sublist(
                    window.startIndex,
                    window.endIndex + 1,
                  );
                  final d = visible[visIdx];
                  final l10n = AppLocalizations.of(context);
                  return ChartFloatingTooltip(
                    title: d.day,
                    anchorFractionX: anchorX,
                    rows: [
                      (
                        label: l10n.chartSpendLabel,
                        value:
                            '${widget.currency}${d.total.toStringAsFixed(0)}',
                        color: widget.accentColor,
                      ),
                      (
                        label: l10n.chartCountLabel,
                        value: l10n.chartDebitCount(d.count),
                        color: null,
                      ),
                    ],
                  );
                },
                builder: (context, window, hoveredVisIdx) {
                  final visible = weekday.sublist(
                    window.startIndex,
                    window.endIndex + 1,
                  );
                  final visStart = window.startIndex;
                  return CustomPaint(
                    painter: _AnalysisWeekdayPainter(
                      days: visible,
                      startDayOffset: visStart,
                      weekdayColor: widget.accentColor,
                      weekendColor: const Color(0xFFF39C35),
                      gridColor: theme.dividerColor,
                      labelColor: theme.colorScheme.onSurfaceVariant,
                      currency: widget.currency,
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
    );
  }

  Widget _chartCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    Widget? trailing,
    required Widget child,
  }) {
    final theme = Theme.of(context);
    return ScrollReveal(
      child: LiquidGlassSurface(
        borderRadius: BorderRadius.circular(18),
        tintColor: widget.cardColor,
        accentColor: widget.accentColor,
        padding: const EdgeInsets.all(18),
        child: SizedBox(
          width: double.infinity,
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: widget.accentColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
        ),
      ),
    );
  }
}

class _EmptyChartNote extends StatelessWidget {
  final String text;
  const _EmptyChartNote(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Text(text, style: Theme.of(context).textTheme.bodySmall),
  );
}

class _PeriodCashflow {
  final String label;
  final double income;
  final double expense;
  const _PeriodCashflow({
    required this.label,
    required this.income,
    required this.expense,
  });
  double get net => income - expense;
}

class _PieCategory {
  final String label;
  final double amount;
  final int count;
  final double minAmount;
  final double maxAmount;
  final Color color;
  const _PieCategory({
    required this.label,
    required this.amount,
    required this.count,
    required this.minAmount,
    required this.maxAmount,
    required this.color,
  });

  double get average => count == 0 ? 0 : amount / count;
}

class _HistogramBucket {
  final double low;
  final double high;
  final int count;
  const _HistogramBucket({
    required this.low,
    required this.high,
    required this.count,
  });
}

String _compactMoney(String currency, double v) {
  final sign = v < 0 ? '-' : '';
  final abs = v.abs();
  if (abs >= 100000) {
    return '$sign$currency${(abs / 100000).toStringAsFixed(1)}L';
  }
  if (abs >= 1000) return '$sign$currency${(abs / 1000).toStringAsFixed(1)}k';
  return '$sign$currency${abs.toStringAsFixed(0)}';
}

void _paintAxisLabel(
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
        fontSize: 9.5,
        color: color,
        fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, offset);
}

class _GroupedBarPainter extends CustomPainter {
  final List<_PeriodCashflow> series;
  final Color gridColor;
  final Color labelColor;
  final String currency;
  final bool showAverageLine;
  final int? selectedIndex;
  final double revealProgress;

  const _GroupedBarPainter({
    required this.series,
    required this.gridColor,
    required this.labelColor,
    required this.currency,
    this.showAverageLine = true,
    this.selectedIndex,
    this.revealProgress = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (series.isEmpty) return;
    const leftAxis = 48.0;
    const rightAxis = 6.0;
    const bottomPad = 20.0;
    final rect = Rect.fromLTWH(
      leftAxis,
      8,
      math.max(1.0, size.width - leftAxis - rightAxis),
      math.max(1.0, size.height - bottomPad - 8),
    );

    var maxVal = 0.0;
    for (final m in series) {
      maxVal = math.max(maxVal, math.max(m.income, m.expense));
    }
    if (maxVal <= 0) maxVal = 1.0;

    for (var i = 0; i <= 3; i++) {
      final y = rect.top + rect.height * i / 3;
      canvas.drawLine(
        Offset(rect.left, y),
        Offset(rect.right, y),
        Paint()..color = gridColor.withValues(alpha: 0.5),
      );
      _paintAxisLabel(
        canvas,
        _compactMoney(currency, maxVal * (1 - i / 3)),
        Offset(2, y - 6),
        labelColor,
      );
    }

    if (showAverageLine) {
      final avgExp =
          series.map((e) => e.expense).reduce((a, b) => a + b) / series.length;
      final avgY = rect.bottom - (avgExp / maxVal) * rect.height;
      for (double x = rect.left; x < rect.right; x += 6) {
        canvas.drawLine(
          Offset(x, avgY),
          Offset(math.min(x + 3.5, rect.right), avgY),
          Paint()
            ..color = const Color(0xFFE16D55).withValues(alpha: 0.65)
            ..strokeWidth = 1.1,
        );
      }
    }

    final slot = rect.width / series.length;
    final barW = math.max(4.0, math.min(20.0, slot * 0.34));

    final ticks = ChartMath.pickTickIndices(series.length, maxTicks: 6).toSet();
    final prog = revealProgress.clamp(0.0, 1.0);
    var lastLabelRight = -1000.0;
    for (var i = 0; i < series.length; i++) {
      final m = series[i];
      final barProg = ChartMath.staggeredBarProgress(prog, i, series.length);
      final cx = rect.left + slot * i + slot / 2;
      final incH = (m.income / maxVal) * rect.height * barProg;
      final expH = (m.expense / maxVal) * rect.height * barProg;
      final isSel = selectedIndex == i;

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - barW - 1, rect.bottom - incH, barW, incH),
          const Radius.circular(3),
        ),
        Paint()
          ..color = const Color(0xFF159B70)
              .withValues(alpha: isSel ? 1.0 : 0.8),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx + 1, rect.bottom - expH, barW, expH),
          const Radius.circular(3),
        ),
        Paint()
          ..color = const Color(0xFFE16D55)
              .withValues(alpha: isSel ? 1.0 : 0.8),
      );

      if (ticks.contains(i)) {
        final lbl = m.label.length > 5 ? m.label.substring(2) : m.label;
        lastLabelRight = ChartMath.paintCenteredXLabel(
          canvas,
          text: lbl,
          centerX: cx,
          y: size.height - 14,
          minLeft: rect.left,
          maxRight: rect.right,
          color: labelColor,
          lastRight: lastLabelRight,
          bold: isSel,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GroupedBarPainter oldDelegate) =>
      oldDelegate.series != series ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.showAverageLine != showAverageLine ||
      oldDelegate.revealProgress != revealProgress;
}

class _SavingsLinePainter extends CustomPainter {
  final List<double> values;
  final List<String> labels;
  final Color lineColor;
  final Color gridColor;
  final Color labelColor;
  final String currency;
  final bool showAverageLine;
  final bool showAreaFill;
  final int? selectedIndex;
  final double revealProgress;

  const _SavingsLinePainter({
    required this.values,
    required this.labels,
    required this.lineColor,
    required this.gridColor,
    required this.labelColor,
    required this.currency,
    this.showAverageLine = true,
    this.showAreaFill = true,
    this.selectedIndex,
    this.revealProgress = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    const leftAxis = 48.0;
    const padTop = 10.0;
    const padBottom = 20.0;
    final rect = Rect.fromLTWH(
      leftAxis,
      padTop,
      math.max(1.0, size.width - leftAxis - 8),
      math.max(1.0, size.height - padTop - padBottom),
    );
    final minV = math.min(0.0, values.reduce(math.min));
    final maxV = math.max(0.0, values.reduce(math.max));
    final span = maxV == minV ? 1.0 : maxV - minV;

    double yFor(double v) => rect.bottom - ((v - minV) / span) * rect.height;

    for (var i = 0; i <= 3; i++) {
      final y = rect.top + rect.height * i / 3;
      canvas.drawLine(
        Offset(rect.left, y),
        Offset(rect.right, y),
        Paint()..color = gridColor.withValues(alpha: 0.45),
      );
      _paintAxisLabel(
        canvas,
        _compactMoney(currency, maxV - span * i / 3),
        Offset(2, y - 6),
        labelColor,
      );
    }

    final zeroY = yFor(0).clamp(rect.top, rect.bottom);
    canvas.drawLine(
      Offset(rect.left, zeroY),
      Offset(rect.right, zeroY),
      Paint()
        ..color = gridColor
        ..strokeWidth = 1.2,
    );

    final isDark = labelColor.computeLuminance() > 0.5;
    final upTone = isDark ? const Color(0xFF4CD995) : const Color(0xFF159B70);
    final downTone = isDark ? const Color(0xFFFF7A6B) : const Color(0xFFE16D55);
    final avgVal = values.reduce((a, b) => a + b) / values.length;
    final avgY = yFor(avgVal).clamp(rect.top, rect.bottom);
    final baselineY = showAverageLine ? avgY : zeroY;

    if (showAverageLine && avgVal.isFinite) {
      final avgColor = isDark
          ? const Color(0xFFCBD5E1)
          : const Color(0xFF475569);
      for (double x = rect.left; x < rect.right; x += 6) {
        canvas.drawLine(
          Offset(x, avgY),
          Offset(math.min(x + 3.5, rect.right), avgY),
          Paint()
            ..color = avgColor.withValues(alpha: 0.72)
            ..strokeWidth = 1.2,
        );
      }
      _paintAxisLabel(
        canvas,
        'Avg ${_compactMoney(currency, avgVal)}',
        Offset(rect.left + 4, (avgY - 13).clamp(rect.top, rect.bottom - 14)),
        avgColor,
        bold: true,
      );
    }

    final slot = rect.width / values.length;
    Offset at(int i) =>
        Offset(rect.left + slot * i + slot / 2, yFor(values[i]));

    if (values.length > 1) {
      final prog = revealProgress.clamp(0.0, 1.0);
      canvas.save();
      if (prog < 1.0) {
        canvas.clipRect(
          Rect.fromLTWH(rect.left, 0, rect.width * prog, size.height),
        );
      }
      if (showAreaFill) {
        final fill = Path()..moveTo(at(0).dx, baselineY);
        for (var i = 0; i < values.length; i++) {
          fill.lineTo(at(i).dx, at(i).dy);
        }
        fill.lineTo(at(values.length - 1).dx, baselineY);
        fill.close();

        if (baselineY > rect.top + 0.5) {
          canvas.save();
          canvas.clipRect(
            Rect.fromLTRB(rect.left, rect.top, rect.right, baselineY),
          );
          canvas.drawPath(
            fill,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  upTone.withValues(alpha: 0.25),
                  upTone.withValues(alpha: 0.03),
                ],
              ).createShader(
                Rect.fromLTRB(rect.left, rect.top, rect.right, baselineY),
              ),
          );
          canvas.restore();
        }
        if (rect.bottom > baselineY + 0.5) {
          canvas.save();
          canvas.clipRect(
            Rect.fromLTRB(rect.left, baselineY, rect.right, rect.bottom),
          );
          canvas.drawPath(
            fill,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  downTone.withValues(alpha: 0.03),
                  downTone.withValues(alpha: 0.25),
                ],
              ).createShader(
                Rect.fromLTRB(rect.left, baselineY, rect.right, rect.bottom),
              ),
          );
          canvas.restore();
        }
      }

      final path = Path()..moveTo(at(0).dx, at(0).dy);
      for (var i = 1; i < values.length; i++) {
        path.lineTo(at(i).dx, at(i).dy);
      }
      final strokePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round;

      canvas.save();
      canvas.clipRect(
        Rect.fromLTRB(rect.left - 2, rect.top - 2, rect.right + 2, baselineY),
      );
      canvas.drawPath(path, strokePaint..color = upTone);
      canvas.restore();

      canvas.save();
      canvas.clipRect(
        Rect.fromLTRB(
          rect.left - 2,
          baselineY,
          rect.right + 2,
          rect.bottom + 2,
        ),
      );
      canvas.drawPath(path, strokePaint..color = downTone);
      canvas.restore();

      canvas.restore();
    }

    final lineTicks = ChartMath.pickTickIndices(
      values.length,
      maxTicks: 6,
    ).toSet();
    var lastLabelRight = -1000.0;
    for (var i = 0; i < values.length; i++) {
      final pt = at(i);
      final isSel = selectedIndex == i;
      if (isSel) {
        canvas.drawLine(
          Offset(pt.dx, rect.top),
          Offset(pt.dx, rect.bottom),
          Paint()..color = Colors.blueGrey.withValues(alpha: 0.7),
        );
      }
      canvas.drawCircle(
        pt,
        isSel ? 5.5 : 3.5,
        Paint()
          ..color = values[i] >= (showAverageLine ? avgVal : 0)
              ? upTone
              : downTone,
      );
      if (lineTicks.contains(i)) {
        final raw = i < labels.length ? labels[i] : '';
        final lbl = raw.length > 5 ? raw.substring(2) : raw;
        lastLabelRight = ChartMath.paintCenteredXLabel(
          canvas,
          text: lbl,
          centerX: pt.dx,
          y: size.height - 14,
          minLeft: rect.left,
          maxRight: rect.right,
          color: labelColor,
          lastRight: lastLabelRight,
          bold: isSel,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SavingsLinePainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.showAverageLine != showAverageLine ||
      oldDelegate.showAreaFill != showAreaFill ||
      oldDelegate.revealProgress != revealProgress;
}

class _PieChartPainter extends CustomPainter {
  final List<_PieCategory> slices;
  final double total;
  final int? selectedIndex;
  final bool donutStyle;
  final Color centerColor;
  final Color textColor;
  final Color subTextColor;
  final String currency;
  final double revealProgress;

  const _PieChartPainter({
    required this.slices,
    required this.total,
    required this.selectedIndex,
    this.donutStyle = true,
    required this.centerColor,
    required this.textColor,
    required this.subTextColor,
    required this.currency,
    this.revealProgress = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (slices.isEmpty || total <= 0) return;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 10;
    final prog = revealProgress.clamp(0.0, 1.0);
    var startAngle = -math.pi / 2;

    for (var i = 0; i < slices.length; i++) {
      final sweep = (slices[i].amount / total) * 2 * math.pi * prog;
      final isSel = selectedIndex == i;
      final r = isSel ? radius + 6 : radius;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r),
        startAngle,
        sweep,
        true,
        Paint()..color = slices[i].color,
      );
      if (slices.length > 1) {
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: r),
          startAngle,
          sweep,
          true,
          Paint()
            ..color = centerColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
        );
      }

      // Draw % share only when both percentage and physical arc span have comfortable room.
      final pct = (slices[i].amount / total) * 100.0;
      final labelR = donutStyle ? r * 0.77 : r * 0.65;
      if (pct >= 6.0 && (sweep * labelR) >= 20.0) {
        final mid = startAngle + sweep / 2;
        final pt = Offset(
          center.dx + labelR * math.cos(mid),
          center.dy + labelR * math.sin(mid),
        );
        final tp = TextPainter(
          text: TextSpan(
            text: '${pct.toStringAsFixed(0)}%',
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(pt.dx - tp.width / 2, pt.dy - tp.height / 2));
      }

      startAngle += sweep;
    }

    if (donutStyle) {
      canvas.drawCircle(center, radius * 0.54, Paint()..color = centerColor);

      final hasSel = selectedIndex != null && selectedIndex! < slices.length;
      final focusTitle = hasSel ? slices[selectedIndex!].label : 'Total';
      final focusAmt = hasSel
          ? '$currency${slices[selectedIndex!].amount.toStringAsFixed(0)}'
          : '$currency${total.toStringAsFixed(0)}';
      final totalTxns = slices.fold<int>(0, (sum, s) => sum + s.count);
      final focusSub = hasSel
          ? '${(slices[selectedIndex!].amount / total * 100).toStringAsFixed(1)}% • ${slices[selectedIndex!].count}x'
          : '$totalTxns txns';

      final tp = TextPainter(
        textAlign: TextAlign.center,
        maxLines: 3,
        text: TextSpan(
          children: [
            TextSpan(
              text:
                  '${focusTitle.length > 13 ? '${focusTitle.substring(0, 11)}..' : focusTitle}\n',
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                color: subTextColor,
              ),
            ),
            TextSpan(
              text: '$focusAmt\n',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: textColor,
              ),
            ),
            TextSpan(
              text: focusSub,
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: subTextColor,
              ),
            ),
          ],
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: radius * 0.95);
      tp.paint(
        canvas,
        Offset(center.dx - tp.width / 2, center.dy - tp.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PieChartPainter oldDelegate) =>
      oldDelegate.slices != slices ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.donutStyle != donutStyle ||
      oldDelegate.centerColor != centerColor ||
      oldDelegate.subTextColor != subTextColor ||
      oldDelegate.revealProgress != revealProgress;
}

class _HistogramPainter extends CustomPainter {
  final List<_HistogramBucket> buckets;
  final Color barColor;
  final Color gridColor;
  final Color labelColor;
  final String currency;
  final int? selectedIndex;
  final double revealProgress;

  const _HistogramPainter({
    required this.buckets,
    required this.barColor,
    required this.gridColor,
    required this.labelColor,
    required this.currency,
    this.selectedIndex,
    this.revealProgress = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (buckets.isEmpty) return;
    const leftAxis = 34.0;
    const rightAxis = 6.0;
    const padTop = 16.0;
    const padBottom = 20.0;
    final rect = Rect.fromLTWH(
      leftAxis,
      padTop,
      math.max(1.0, size.width - leftAxis - rightAxis),
      math.max(1.0, size.height - padTop - padBottom),
    );
    final maxCount = buckets.map((b) => b.count).reduce(math.max);
    final safeMax = maxCount == 0 ? 1 : maxCount;

    for (var i = 0; i <= 2; i++) {
      final y = rect.top + rect.height * i / 2;
      canvas.drawLine(
        Offset(rect.left, y),
        Offset(rect.right, y),
        Paint()..color = gridColor.withValues(alpha: 0.5),
      );
      _paintAxisLabel(
        canvas,
        '${(safeMax * (1 - i / 2)).round()}',
        Offset(4, y - 6),
        labelColor,
      );
    }

    final slot = rect.width / buckets.length;
    final prog = revealProgress.clamp(0.0, 1.0);
    var lastLabelRight = -1000.0;
    for (var i = 0; i < buckets.length; i++) {
      final b = buckets[i];
      final barProg = ChartMath.staggeredBarProgress(prog, i, buckets.length);
      final h = (b.count / safeMax) * rect.height * barProg;
      final barRect = Rect.fromLTWH(
        rect.left + i * slot + slot * 0.14,
        rect.bottom - h,
        math.max(6.0, slot * 0.72),
        math.max(2.0, h),
      );
      final isSel = selectedIndex == i;
      canvas.drawRRect(
        RRect.fromRectAndRadius(barRect, const Radius.circular(4)),
        Paint()..color = barColor.withValues(alpha: isSel ? 1.0 : 0.78),
      );
      final cx = rect.left + i * slot + slot / 2;
      if (slot >= 18.0) {
        final countTp = TextPainter(
          text: TextSpan(
            text: '${b.count}',
            style: TextStyle(
              fontSize: 10,
              color: labelColor,
              fontWeight: FontWeight.w700,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        countTp.paint(
          canvas,
          Offset(
            (cx - countTp.width / 2)
                .clamp(
                  rect.left,
                  math.max(rect.left, rect.right - countTp.width),
                )
                .toDouble(),
            math.max(0.0, rect.bottom - h - 14),
          ),
        );
      }
      lastLabelRight = ChartMath.paintCenteredXLabel(
        canvas,
        text: _compactMoney(currency, b.high),
        centerX: cx,
        y: size.height - 14,
        minLeft: rect.left,
        maxRight: rect.right,
        color: labelColor,
        lastRight: lastLabelRight,
        bold: isSel,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HistogramPainter oldDelegate) =>
      oldDelegate.buckets != buckets ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.barColor != barColor ||
      oldDelegate.revealProgress != revealProgress;
}

class _AnalysisWeekdayPainter extends CustomPainter {
  final List<({String day, double total, int count})> days;
  final int startDayOffset;
  final Color weekdayColor;
  final Color weekendColor;
  final Color gridColor;
  final Color labelColor;
  final String currency;
  final int? selectedIndex;
  final double revealProgress;

  const _AnalysisWeekdayPainter({
    required this.days,
    this.startDayOffset = 0,
    required this.weekdayColor,
    required this.weekendColor,
    required this.gridColor,
    required this.labelColor,
    required this.currency,
    this.selectedIndex,
    this.revealProgress = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (days.isEmpty) return;
    const leftAxis = 48.0;
    const rightAxis = 6.0;
    const padTop = 10.0;
    const padBottom = 20.0;
    final rect = Rect.fromLTWH(
      leftAxis,
      padTop,
      math.max(1.0, size.width - leftAxis - rightAxis),
      math.max(1.0, size.height - padTop - padBottom),
    );
    final maxExp = math.max(1.0, days.map((d) => d.total).reduce(math.max));
    for (var i = 0; i <= 2; i++) {
      final y = rect.top + rect.height * i / 2;
      canvas.drawLine(
        Offset(rect.left, y),
        Offset(rect.right, y),
        Paint()..color = gridColor.withValues(alpha: 0.45),
      );
      _paintAxisLabel(
        canvas,
        _compactMoney(currency, maxExp * (1 - i / 2)),
        Offset(2, y - 6),
        labelColor,
      );
    }

    final slot = rect.width / days.length;
    final barW = math.min(34.0, math.max(14.0, slot * 0.48));
    final prog = revealProgress.clamp(0.0, 1.0);
    var lastLabelRight = -1000.0;
    for (var i = 0; i < days.length; i++) {
      final d = days[i];
      final globalDay = i + startDayOffset;
      final barProg = ChartMath.staggeredBarProgress(prog, i, days.length);
      final h = (d.total / maxExp) * rect.height * barProg;
      final cx = rect.left + slot * i + slot / 2;
      final isSel = selectedIndex == i;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - barW / 2, rect.bottom - h, barW, math.max(2, h)),
          const Radius.circular(4),
        ),
        Paint()
          ..color = (globalDay >= 5 ? weekendColor : weekdayColor).withValues(
            alpha: isSel ? 1.0 : 0.84,
          ),
      );
      lastLabelRight = ChartMath.paintCenteredXLabel(
        canvas,
        text: d.day,
        centerX: cx,
        y: size.height - 14,
        minLeft: rect.left,
        maxRight: rect.right,
        color: labelColor,
        lastRight: lastLabelRight,
        bold: isSel,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AnalysisWeekdayPainter oldDelegate) =>
      oldDelegate.days != days ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.revealProgress != revealProgress;
}
