import 'dart:io';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/services/bank_statement_parser_service.dart';
import 'package:mymoney/services/statement_analysis_service.dart';
import 'package:mymoney/utils/currency_formatter.dart';
import 'package:mymoney/widgets/app_animations.dart';
import 'package:mymoney/widgets/charts/chart_theme_helpers.dart';
import 'package:mymoney/widgets/charts/chart_zoom_controller.dart';
import 'package:mymoney/widgets/charts/interactive_chart_viewport.dart';

/// Prompts the user to select which charts & tables to include in the
/// standalone Mode 2 financial analysis report.
Future<Set<StatementReportSection>?> showStatementReportSectionPicker(
  BuildContext context, {
  Set<StatementReportSection>? initialSelection,
}) {
  final selected = Set<StatementReportSection>.from(
    initialSelection ?? StatementReportSection.values,
  );
  return showDialog<Set<StatementReportSection>>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setModalState) {
        return AlertDialog(
          title: const Text('Choose Report Sections'),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Select the charts and summary tables to render on screen and include in your PDF export.',
                    style: TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  for (final section in StatementReportSection.values)
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: selected.contains(section),
                      title: Text(
                        section.title,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        section.subtitle,
                        style: const TextStyle(fontSize: 11),
                      ),
                      onChanged: (checked) {
                        setModalState(() {
                          if (checked ?? false) {
                            selected.add(section);
                          } else {
                            selected.remove(section);
                          }
                        });
                      },
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => setModalState(() {
                if (selected.length == StatementReportSection.values.length) {
                  selected.clear();
                } else {
                  selected.addAll(StatementReportSection.values);
                }
              }),
              child: Text(
                selected.length == StatementReportSection.values.length
                    ? 'Clear all'
                    : 'Select all',
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: selected.isEmpty
                  ? null
                  : () => Navigator.of(dialogContext).pop(selected),
              child: const Text('View Analysis'),
            ),
          ],
        );
      },
    ),
  );
}

class StatementAnalysisScreen extends StatefulWidget {
  final StatementAnalysisReport report;
  final ParsedStatementResult? parsedSource;
  final Set<StatementReportSection> initialSections;
  final Color accentColor;
  final Color cardColor;
  final Color chartColor;

  const StatementAnalysisScreen({
    super.key,
    required this.report,
    this.parsedSource,
    required this.initialSections,
    required this.accentColor,
    required this.cardColor,
    required this.chartColor,
  });

  @override
  State<StatementAnalysisScreen> createState() =>
      _StatementAnalysisScreenState();
}

class _StatementAnalysisScreenState extends State<StatementAnalysisScreen> {
  late Set<StatementReportSection> _sections;
  late StatementAnalysisConfig _config;
  late StatementAnalysisReport _activeReport;
  bool _exportingPdf = false;
  int? _selectedPieIndex;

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

  void _setPieScale(double targetScale) {
    final clamped = targetScale.clamp(1.0, 2.8);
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

  @override
  void initState() {
    super.initState();
    _sections = Set<StatementReportSection>.from(widget.initialSections);
    _config = widget.report.config;
    _activeReport = widget.report;
  }

  void _applyConfig(StatementAnalysisConfig next) {
    _barZoom.reset();
    _lineZoom.reset();
    _histZoom.reset();
    _weekdayZoom.reset();
    setState(() {
      _config = next;
      if (widget.parsedSource != null) {
        _activeReport = StatementAnalysisReport.fromParsed(
          widget.parsedSource!,
          config: next,
        );
      }
      _selectedPieIndex = null;
    });
  }

  String _fmtDate(DateTime? d) {
    if (d == null) return '—';
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  Future<void> _openCustomizationDialog() async {
    var draft = _config;
    final canRecompute = widget.parsedSource != null;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setModalState) {
          return AlertDialog(
            title: const Text('Customize Charts & PDF Report'),
            content: SizedBox(
              width: 450,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (canRecompute) ...[
                      const Text(
                        'Time Period Grouping',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final g in StatementPeriodGranularity.values)
                            ChoiceChip(
                              label: Text(
                                g.name[0].toUpperCase() + g.name.substring(1),
                              ),
                              selected: draft.granularity == g,
                              onSelected: (_) => setModalState(
                                () => draft = draft.copyWith(granularity: g),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Histogram Brackets',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final bins in [4, 6, 8, 10])
                            ChoiceChip(
                              label: Text('$bins bins'),
                              selected: draft.histogramBins == bins,
                              onSelected: (_) => setModalState(
                                () =>
                                    draft = draft.copyWith(histogramBins: bins),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Top Merchants Limit',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final lim in [5, 12, 25, 0])
                            ChoiceChip(
                              label: Text(lim == 0 ? 'All' : 'Top $lim'),
                              selected: draft.topMerchantLimit == lim,
                              onSelected: (_) => setModalState(
                                () => draft = draft.copyWith(
                                  topMerchantLimit: lim,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const Divider(height: 18),
                    ],
                    SwitchListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Donut ring style (off = full Pie)'),
                      value: draft.donutStyle,
                      onChanged: (v) => setModalState(
                        () => draft = draft.copyWith(donutStyle: v),
                      ),
                    ),
                    SwitchListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Show axis gridlines & rupee scales'),
                      value: draft.showGridLines,
                      onChanged: (v) => setModalState(
                        () => draft = draft.copyWith(showGridLines: v),
                      ),
                    ),
                    SwitchListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Show average benchmark line'),
                      value: draft.showAverageLine,
                      onChanged: (v) => setModalState(
                        () => draft = draft.copyWith(showAverageLine: v),
                      ),
                    ),
                    SwitchListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Include Executive Insights box'),
                      value: draft.includeExecutiveInsights,
                      onChanged: (v) => setModalState(
                        () =>
                            draft = draft.copyWith(includeExecutiveInsights: v),
                      ),
                    ),
                    SwitchListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Include Day-of-Week Outflow chart'),
                      value: draft.includeWeekdayBreakdown,
                      onChanged: (v) => setModalState(
                        () =>
                            draft = draft.copyWith(includeWeekdayBreakdown: v),
                      ),
                    ),
                    SwitchListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Include Top 10 Largest Transactions'),
                      value: draft.includeLargestTransactions,
                      onChanged: (v) => setModalState(
                        () => draft = draft.copyWith(
                          includeLargestTransactions: v,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  _applyConfig(draft);
                  Navigator.of(dialogContext).pop();
                },
                child: const Text('Apply'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _adjustSections() async {
    final updated = await showStatementReportSectionPicker(
      context,
      initialSelection: _sections,
    );
    if (updated != null && mounted) {
      setState(() => _sections = updated);
    }
  }

  Future<void> _exportPdf() async {
    if (_exportingPdf) return;
    setState(() => _exportingPdf = true);
    try {
      final bytes = await StatementPdfExporter.buildReportPdf(
        report: _activeReport,
        selectedSections: _sections,
        configOverride: _config,
      );
      if (!mounted) return;

      final action = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Export Detailed PDF Report'),
          content: const Text(
            'Your customized standalone executive report (KPI grid, insights, Y-axis vector graphs, and merchant tables) is ready:',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            if (!kIsWeb &&
                (defaultTargetPlatform == TargetPlatform.macOS ||
                    defaultTargetPlatform == TargetPlatform.windows ||
                    defaultTargetPlatform == TargetPlatform.linux))
              OutlinedButton.icon(
                onPressed: () => Navigator.of(ctx).pop('open'),
                icon: const Icon(Icons.open_in_new_rounded),
                label: const Text('Open / Print PDF'),
              ),
            FilledButton.icon(
              onPressed: () => Navigator.of(ctx).pop('save'),
              icon: const Icon(Icons.save_alt_rounded),
              label: const Text('Save PDF File'),
            ),
          ],
        ),
      );
      if (!mounted || action == null) return;

      final baseName = _activeReport.fileName.replaceAll(
        RegExp(r'\.[^.]+$'),
        '',
      );
      final outName = '${baseName}_analysis.pdf';

      if (action == 'open' && !kIsWeb) {
        final tempFile = File('${Directory.systemTemp.path}/$outName');
        await tempFile.writeAsBytes(bytes, flush: true);
        if (defaultTargetPlatform == TargetPlatform.macOS) {
          await Process.run('open', [tempFile.path]);
        } else if (defaultTargetPlatform == TargetPlatform.linux) {
          await Process.run('xdg-open', [tempFile.path]);
        } else if (defaultTargetPlatform == TargetPlatform.windows) {
          await Process.run('cmd', ['/c', 'start', '', tempFile.path]);
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Opened $outName in system PDF viewer')),
          );
        }
      } else {
        if (!kIsWeb && defaultTargetPlatform == TargetPlatform.macOS) {
          final savedPath =
              await const MethodChannel('mymoney/native_file_dialog')
                  .invokeMethod<String>('savePdfFile', {
                    'fileName': outName,
                    'bytes': bytes,
                  });
          if (savedPath != null && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('PDF report saved: $savedPath')),
            );
          }
        } else {
          final savedUri = await FilePicker.saveFile(
            dialogTitle: 'Save Statement Analysis Report',
            fileName: outName,
            bytes: bytes,
            mimeType: 'application/pdf',
          );
          if (savedUri != null && mounted) {
            final location = savedUri.scheme == 'file'
                ? savedUri.toFilePath()
                : savedUri.toString();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('PDF report saved: $location')),
            );
          }
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not export PDF: $error')));
      }
    } finally {
      if (mounted) setState(() => _exportingPdf = false);
    }
  }

  int? _hitTestCategorySlice(
    Offset localPos,
    Size boxSize,
    List<CategorySpendSlice> slices,
    double total,
  ) {
    if (slices.isEmpty || total <= 0) return null;
    final center = Offset(boxSize.width / 2, boxSize.height / 2);
    final delta = localPos - center;
    final radius = math.min(boxSize.width, boxSize.height) / 2 - 10;
    final dist = delta.distance;
    if (dist > radius + 12) return null;
    if (_config.donutStyle && dist < radius * 0.48) return null;
    var angle = math.atan2(delta.dy, delta.dx) + math.pi / 2;
    if (angle < 0) angle += 2 * math.pi;
    var accum = 0.0;
    for (var i = 0; i < slices.length; i++) {
      final sweep = (slices[i].amount / total) * 2 * math.pi;
      if (angle >= accum && angle <= accum + sweep) return i;
      accum += sweep;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final report = _activeReport;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Statement Analysis (Standalone)'),
        actions: [
          IconButton(
            tooltip: 'Customize charts & bins',
            onPressed: _openCustomizationDialog,
            icon: const Icon(Icons.tune_rounded),
          ),
          IconButton(
            tooltip: 'Choose report sections',
            onPressed: _adjustSections,
            icon: const Icon(Icons.checklist_rounded),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: _exportingPdf ? null : _exportPdf,
              icon: _exportingPdf
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.picture_as_pdf_outlined, size: 18),
              label: const Text('Export as PDF'),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Card(
            color: widget.cardColor,
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.analytics_outlined, color: widget.accentColor),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          report.fileName,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: widget.accentColor,
                          ),
                        ),
                      ),
                      Chip(
                        label: const Text('Read-only • DB untouched'),
                        backgroundColor: widget.chartColor.withValues(
                          alpha: 0.12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Period: ${_fmtDate(report.startDate)} – ${_fmtDate(report.endDate)}  •  '
                    '${report.transactionCount} txns (${report.incomeCount} Credits, ${report.expenseCount} Debits) • '
                    '${report.fileType.toUpperCase()}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (widget.parsedSource != null) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final g in StatementPeriodGranularity.values)
                          ChoiceChip(
                            label: Text(
                              g.name[0].toUpperCase() + g.name.substring(1),
                              style: const TextStyle(fontSize: 11),
                            ),
                            visualDensity: VisualDensity.compact,
                            selected: _config.granularity == g,
                            onSelected: (_) =>
                                _applyConfig(_config.copyWith(granularity: g)),
                          ),
                        ActionChip(
                          avatar: const Icon(Icons.tune_rounded, size: 15),
                          label: const Text(
                            'Customize',
                            style: TextStyle(fontSize: 11),
                          ),
                          visualDensity: VisualDensity.compact,
                          onPressed: _openCustomizationDialog,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 780
                  ? 3
                  : (constraints.maxWidth >= 460 ? 2 : 1);
              final cards = [
                _metricCard(
                  'Total Income',
                  '₹${report.totalIncome.toStringAsFixed(0)}',
                  const Color(0xFF159B70),
                ),
                _metricCard(
                  'Total Expense',
                  '₹${report.totalExpense.toStringAsFixed(0)}',
                  const Color(0xFFE16D55),
                ),
                _metricCard(
                  'Net Cashflow',
                  '${report.netCashflow >= 0 ? '+' : '-'}₹${report.netCashflow.abs().toStringAsFixed(0)}',
                  report.netCashflow >= 0
                      ? const Color(0xFF159B70)
                      : const Color(0xFFE16D55),
                ),
                _metricCard(
                  'Savings Rate',
                  '${report.savingsRatePercent.toStringAsFixed(1)}%',
                  widget.accentColor,
                ),
                _metricCard(
                  'Avg Daily Spend',
                  '₹${report.avgDailySpend.toStringAsFixed(0)}',
                  widget.chartColor,
                ),
                _metricCard(
                  'Median / Avg Debit',
                  '₹${report.medianExpense.toStringAsFixed(0)} / ₹${report.averageExpense.toStringAsFixed(0)}',
                  widget.accentColor,
                ),
              ];
              return GridView.count(
                crossAxisCount: cols,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: cols == 1 ? 3.8 : 2.5,
                children: cards,
              );
            },
          ),
          const SizedBox(height: 14),
          if (_config.includeExecutiveInsights && report.insights.isNotEmpty)
            _sectionCard(
              title: 'Executive Financial Insights',
              subtitle: 'Key cashflow, merchant & spending patterns computed automatically from this file',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final item in report.insights)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.insights_rounded,
                            size: 16,
                            color: widget.chartColor,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              item,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          if (_sections.contains(StatementReportSection.incomeExpenseBar))
            _sectionCard(
              title: StatementReportSection.incomeExpenseBar.title,
              subtitle: report.periodBuckets.isEmpty
                  ? 'No period bars available.'
                  : 'Pinch, scroll wheel or use + / − to zoom; hover or tap any bar for exact breakdown',
              child: report.periodBuckets.isEmpty
                  ? const Text('No transactions to plot.')
                  : AnimatedChartReveal(
                      revealKey:
                          'stmt_bar_${report.periodBuckets.length}_${_config.granularity.name}',
                      builder: (context, progress) => InteractiveChartViewport(
                        controller: _barZoom,
                        itemCount: report.periodBuckets.length,
                        minVisibleItems: math.min(
                          2,
                          report.periodBuckets.length,
                        ),
                        height: 225,
                        leftPlotInset: 50,
                        rightPlotInset: 6,
                        tooltipBuilder: (context, window, visIdx, anchorX) {
                          final visible = report.periodBuckets.sublist(
                            window.startIndex,
                            window.endIndex + 1,
                          );
                          final b = visible[visIdx];
                          final margin = b.income > 0
                              ? (b.net / b.income) * 100
                              : null;
                          return ChartFloatingTooltip(
                            title: b.label,
                            anchorFractionX: anchorX,
                            deltaPercent: margin,
                            deltaLabel: margin == null ? null : 'margin',
                            rows: [
                              (
                                label: 'In',
                                value: '₹${b.income.toStringAsFixed(0)}',
                                color: const Color(0xFF159B70),
                              ),
                              (
                                label: 'Out',
                                value: '₹${b.expense.toStringAsFixed(0)}',
                                color: const Color(0xFFE16D55),
                              ),
                              (
                                label: 'Net',
                                value: CurrencyFormatter.format(
                                  b.net,
                                  showPositiveSign: true,
                                ),
                                color: b.net >= 0
                                    ? const Color(0xFF159B70)
                                    : const Color(0xFFE16D55),
                              ),
                            ],
                          );
                        },
                        builder: (context, window, hoveredVisIdx) {
                          final visible = report.periodBuckets.sublist(
                            window.startIndex,
                            window.endIndex + 1,
                          );
                          return CustomPaint(
                            painter: _PeriodBarChartPainter(
                              buckets: visible,
                              gridColor: theme.dividerColor,
                              labelColor: theme.colorScheme.onSurfaceVariant,
                              selectedIndex: hoveredVisIdx,
                              showGrid: _config.showGridLines,
                              showAverage: _config.showAverageLine,
                              revealProgress: progress,
                            ),
                            child: const SizedBox.expand(),
                          );
                        },
                      ),
                    ),
            ),
          if (_sections.contains(StatementReportSection.cumulativeCashflowLine))
            _sectionCard(
              title: StatementReportSection.cumulativeCashflowLine.title,
              subtitle: report.cumulativeCashflow.isEmpty
                  ? 'No cashflow trajectory available.'
                  : 'Peak ${report.peakCashflow != null ? '₹${report.peakCashflow!.toStringAsFixed(0)}' : '—'} • Low ${report.troughCashflow != null ? '₹${report.troughCashflow!.toStringAsFixed(0)}' : '—'}',
              child: report.cumulativeCashflow.isEmpty
                  ? const Text('No data to plot.')
                  : AnimatedChartReveal(
                      revealKey:
                          'stmt_line_${report.cumulativeCashflow.length}',
                      builder: (context, progress) => InteractiveChartViewport(
                        controller: _lineZoom,
                        itemCount: report.cumulativeCashflow.length,
                        minVisibleItems: math.min(
                          2,
                          report.cumulativeCashflow.length,
                        ),
                        height: 215,
                        leftPlotInset: 50,
                        rightPlotInset: 8,
                        tooltipBuilder: (context, window, visIdx, anchorX) {
                          final visible = report.cumulativeCashflow.sublist(
                            window.startIndex,
                            window.endIndex + 1,
                          );
                          final pt = visible[visIdx];
                          return ChartFloatingTooltip(
                            title: pt.label,
                            anchorFractionX: anchorX,
                            rows: [
                              (
                                label: 'Day Net',
                                value: CurrencyFormatter.format(
                                  pt.dailyNet,
                                  showPositiveSign: true,
                                ),
                                color: pt.dailyNet >= 0
                                    ? const Color(0xFF159B70)
                                    : const Color(0xFFE16D55),
                              ),
                              (
                                label: 'Cumulative',
                                value: '₹${pt.cumulative.toStringAsFixed(0)}',
                                color: widget.chartColor,
                              ),
                            ],
                          );
                        },
                        builder: (context, window, hoveredVisIdx) {
                          final visible = report.cumulativeCashflow.sublist(
                            window.startIndex,
                            window.endIndex + 1,
                          );
                          return CustomPaint(
                            painter: _CumulativeCashflowLinePainter(
                              points: visible,
                              lineColor: widget.chartColor,
                              gridColor: theme.dividerColor,
                              labelColor: theme.colorScheme.onSurfaceVariant,
                              selectedIndex: hoveredVisIdx,
                              showGrid: _config.showGridLines,
                              revealProgress: progress,
                            ),
                            child: const SizedBox.expand(),
                          );
                        },
                      ),
                    ),
            ),
          if (_sections.contains(StatementReportSection.categoryDonutPie))
            _sectionCard(
              title: StatementReportSection.categoryDonutPie.title,
              subtitle: report.categoryBreakdown.isEmpty
                  ? 'No expense categories found in statement.'
                  : _selectedPieIndex != null &&
                        _selectedPieIndex! < report.categoryBreakdown.length
                  ? '${report.categoryBreakdown[_selectedPieIndex!].category}: '
                        '₹${report.categoryBreakdown[_selectedPieIndex!].amount.toStringAsFixed(0)} '
                        '(${report.categoryBreakdown[_selectedPieIndex!].sharePercent.toStringAsFixed(1)}% • '
                        '${report.categoryBreakdown[_selectedPieIndex!].count} txns • '
                        'avg ₹${(report.categoryBreakdown[_selectedPieIndex!].amount / math.max(1, report.categoryBreakdown[_selectedPieIndex!].count)).toStringAsFixed(0)})'
                  : 'Pinch/scroll/tap slices • ₹${report.totalExpense.toStringAsFixed(0)} total spending across ${report.categoryBreakdown.length} categories',
              child: report.categoryBreakdown.isEmpty
                  ? const Text('No debit categories present.')
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        const chartSize = Size(205, 205);
                        final pieContent = MouseRegion(
                          cursor: SystemMouseCursors.click,
                          onHover: (e) {
                            final hit = _hitTestCategorySlice(
                              e.localPosition,
                              chartSize,
                              report.categoryBreakdown,
                              report.totalExpense,
                            );
                            if (hit != _selectedPieIndex) {
                              setState(() => _selectedPieIndex = hit);
                            }
                          },
                          onExit: (_) =>
                              setState(() => _selectedPieIndex = null),
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTapDown: _supportsTouchScaleGestures
                                ? (d) {
                                    final hit = _hitTestCategorySlice(
                                      d.localPosition,
                                      chartSize,
                                      report.categoryBreakdown,
                                      report.totalExpense,
                                    );
                                    setState(() {
                                      _selectedPieIndex =
                                          (hit != null &&
                                              hit == _selectedPieIndex)
                                          ? null
                                          : hit;
                                    });
                                  }
                                : null,
                            child: AnimatedChartReveal(
                              revealKey:
                                  'stmt_pie_${report.categoryBreakdown.length}_${_config.donutStyle}',
                              builder: (context, progress) => CustomPaint(
                                painter: _CategoryDonutPainter(
                                  slices: report.categoryBreakdown,
                                  palette: _piePalette,
                                  selectedIndex: _selectedPieSliceOrDefault(
                                    _selectedPieIndex,
                                    report.categoryBreakdown.length,
                                  ),
                                  donutStyle: _config.donutStyle,
                                  separatorColor: widget.cardColor,
                                  textColor: theme.colorScheme.onSurface,
                                  subTextColor:
                                      theme.colorScheme.onSurfaceVariant,
                                  totalAmount: report.totalExpense,
                                  totalCount: report.expenseCount,
                                  revealProgress: progress,
                                ),
                              ),
                            ),
                          ),
                        );
                        final pieView = _supportsTouchScaleGestures
                            ? InteractiveViewer(
                                transformationController: _pieTransform,
                                minScale: 1.0,
                                maxScale: 2.8,
                                panEnabled: _pieScale > 1.02,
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
                        final donut = Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              margin: const EdgeInsets.only(bottom: 6),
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
                                    onTap: _pieScale > 1.02
                                        ? () => _setPieScale(_pieScale / 1.3)
                                        : null,
                                    child: Padding(
                                      padding: const EdgeInsets.all(4),
                                      child: Icon(
                                        Icons.remove_rounded,
                                        size: 16,
                                        color: _pieScale > 1.02
                                            ? theme.colorScheme.onSurface
                                            : theme.disabledColor,
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    child: Text(
                                      '${_pieScale.toStringAsFixed(1)}x',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                  InkWell(
                                    borderRadius: BorderRadius.circular(6),
                                    onTap: _pieScale < 2.75
                                        ? () => _setPieScale(_pieScale * 1.3)
                                        : null,
                                    child: Padding(
                                      padding: const EdgeInsets.all(4),
                                      child: Icon(
                                        Icons.add_rounded,
                                        size: 16,
                                        color: _pieScale < 2.75
                                            ? theme.colorScheme.onSurface
                                            : theme.disabledColor,
                                      ),
                                    ),
                                  ),
                                  if (_pieScale > 1.02)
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
                            ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: SizedBox(
                                width: chartSize.width,
                                height: chartSize.height,
                                child: pieView,
                              ),
                            ),
                          ],
                        );
                        final legend = Column(
                          children: [
                            for (
                              var i = 0;
                              i < report.categoryBreakdown.length;
                              i++
                            )
                              () {
                                final slice = report.categoryBreakdown[i];
                                final color =
                                    _piePalette[i % _piePalette.length];
                                final avg = slice.count > 0
                                    ? slice.amount / slice.count
                                    : 0.0;
                                return InkWell(
                                  borderRadius: BorderRadius.circular(8),
                                  onTap: () => setState(
                                    () => _selectedPieIndex =
                                        _selectedPieIndex == i ? null : i,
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
                                              width: 11,
                                              height: 11,
                                              decoration: BoxDecoration(
                                                color: color,
                                                borderRadius:
                                                    BorderRadius.circular(3),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                '${slice.category} (${slice.count} txn${slice.count == 1 ? '' : 's'} • avg ₹${avg.toStringAsFixed(0)})',
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight:
                                                      _selectedPieIndex == i
                                                      ? FontWeight.w800
                                                      : FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              '₹${slice.amount.toStringAsFixed(0)} '
                                              '(${slice.sharePercent.toStringAsFixed(1)}%)',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        AnimatedFractionBar(
                                          fraction: (slice.sharePercent / 100)
                                              .clamp(0.0, 1.0),
                                          color: color,
                                          trackColor: color.withValues(
                                            alpha: 0.14,
                                          ),
                                          height: 4,
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }(),
                          ],
                        );
                        if (constraints.maxWidth < 480) {
                          return Column(
                            children: [
                              Center(child: donut),
                              const SizedBox(height: 12),
                              legend,
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            donut,
                            const SizedBox(width: 18),
                            Expanded(child: legend),
                          ],
                        );
                      },
                    ),
            ),
          if (_sections.contains(StatementReportSection.amountHistogram))
            _sectionCard(
              title: StatementReportSection.amountHistogram.title,
              subtitle: report.histogramBins.isEmpty
                  ? 'No bins available.'
                  : '${report.histogramBins.length}-bracket transaction size distribution • Zoomable',
              child: report.histogramBins.isEmpty
                  ? const Text('No data available.')
                  : AnimatedChartReveal(
                      revealKey: 'stmt_hist_${report.histogramBins.length}',
                      builder: (context, progress) => InteractiveChartViewport(
                        controller: _histZoom,
                        itemCount: report.histogramBins.length,
                        minVisibleItems: math.min(
                          2,
                          report.histogramBins.length,
                        ),
                        height: 190,
                        leftPlotInset: 34,
                        rightPlotInset: 6,
                        tooltipBuilder: (context, window, visIdx, anchorX) {
                          final visible = report.histogramBins.sublist(
                            window.startIndex,
                            window.endIndex + 1,
                          );
                          final b = visible[visIdx];
                          return ChartFloatingTooltip(
                            title: 'Bracket ₹${b.label}',
                            anchorFractionX: anchorX,
                            rows: [
                              (
                                label: 'Transactions',
                                value: '${b.count}',
                                color: widget.accentColor,
                              ),
                            ],
                          );
                        },
                        builder: (context, window, hoveredVisIdx) {
                          final visible = report.histogramBins.sublist(
                            window.startIndex,
                            window.endIndex + 1,
                          );
                          return CustomPaint(
                            painter: _AmountHistogramPainter(
                              bins: visible,
                              barColor: widget.accentColor,
                              gridColor: theme.dividerColor,
                              labelColor: theme.colorScheme.onSurfaceVariant,
                              selectedIndex: hoveredVisIdx,
                              showGrid: _config.showGridLines,
                              revealProgress: progress,
                            ),
                            child: const SizedBox.expand(),
                          );
                        },
                      ),
                    ),
            ),
          if (_config.includeWeekdayBreakdown && report.weekdaySpend.isNotEmpty)
            _sectionCard(
              title: 'Day-of-Week Outflow Pattern',
              subtitle: 'Weekday vs weekend spending distribution (Mon – Sun) • Zoomable',
              child: AnimatedChartReveal(
                revealKey: 'stmt_weekday_${report.weekdaySpend.length}',
                builder: (context, progress) => InteractiveChartViewport(
                  controller: _weekdayZoom,
                  itemCount: report.weekdaySpend.length,
                  minVisibleItems: math.min(2, report.weekdaySpend.length),
                  height: 175,
                  leftPlotInset: 48,
                  rightPlotInset: 6,
                  tooltipBuilder: (context, window, visIdx, anchorX) {
                    final visible = report.weekdaySpend.sublist(
                      window.startIndex,
                      window.endIndex + 1,
                    );
                    final d = visible[visIdx];
                    return ChartFloatingTooltip(
                      title: d.dayName,
                      anchorFractionX: anchorX,
                      rows: [
                        (
                          label: 'Spend',
                          value: '₹${d.totalExpense.toStringAsFixed(0)}',
                          color: widget.accentColor,
                        ),
                        (label: 'Debits', value: '${d.count}', color: null),
                      ],
                    );
                  },
                  builder: (context, window, hoveredVisIdx) {
                    final visible = report.weekdaySpend.sublist(
                      window.startIndex,
                      window.endIndex + 1,
                    );
                    return CustomPaint(
                      painter: _WeekdayBarPainter(
                        days: visible,
                        startDayOffset: window.startIndex,
                        weekdayColor: widget.accentColor,
                        weekendColor: const Color(0xFFF39C35),
                        gridColor: theme.dividerColor,
                        labelColor: theme.colorScheme.onSurfaceVariant,
                        selectedIndex: hoveredVisIdx,
                        showGrid: _config.showGridLines,
                        revealProgress: progress,
                      ),
                      child: const SizedBox.expand(),
                    );
                  },
                ),
              ),
            ),
          if (_sections.contains(StatementReportSection.topMerchantsTable))
            _sectionCard(
              title: StatementReportSection.topMerchantsTable.title,
              subtitle:
                  'Top merchants & payees ranked by total amount (${report.topMerchants.length} shown)',
              child: report.topMerchants.isEmpty
                  ? const Text('No merchant rows available.')
                  : SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        headingRowHeight: 38,
                        dataRowMinHeight: 38,
                        dataRowMaxHeight: 46,
                        columns: const [
                          DataColumn(label: Text('#')),
                          DataColumn(label: Text('Merchant')),
                          DataColumn(label: Text('Category')),
                          DataColumn(label: Text('Type')),
                          DataColumn(numeric: true, label: Text('Txns')),
                          DataColumn(numeric: true, label: Text('Total')),
                        ],
                        rows: [
                          for (var i = 0; i < report.topMerchants.length; i++)
                            DataRow(
                              cells: [
                                DataCell(Text('${i + 1}')),
                                DataCell(Text(report.topMerchants[i].merchant)),
                                DataCell(Text(report.topMerchants[i].category)),
                                DataCell(
                                  Text(
                                    report.topMerchants[i].isIncome
                                        ? 'Credit'
                                        : 'Debit',
                                    style: TextStyle(
                                      color: report.topMerchants[i].isIncome
                                          ? const Color(0xFF159B70)
                                          : const Color(0xFFE16D55),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Text('${report.topMerchants[i].count}'),
                                ),
                                DataCell(
                                  Text(
                                    '₹${report.topMerchants[i].totalAmount.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
            ),
          if (_config.includeLargestTransactions &&
              report.largestTransactions.isNotEmpty)
            _sectionCard(
              title:
                  'Top ${report.largestTransactions.length} Largest Transactions',
              subtitle: 'Highest single-ticket inflows & outflows in statement',
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  headingRowHeight: 36,
                  dataRowMinHeight: 36,
                  dataRowMaxHeight: 44,
                  columns: const [
                    DataColumn(label: Text('Date')),
                    DataColumn(label: Text('Title')),
                    DataColumn(label: Text('Category')),
                    DataColumn(label: Text('Type')),
                    DataColumn(numeric: true, label: Text('Amount')),
                  ],
                  rows: [
                    for (final tx in report.largestTransactions)
                      DataRow(
                        cells: [
                          DataCell(Text(_fmtDate(tx.date))),
                          DataCell(Text(tx.title)),
                          DataCell(Text(tx.category)),
                          DataCell(
                            Text(
                              tx.isIncome ? 'Credit' : 'Debit',
                              style: TextStyle(
                                color: tx.isIncome
                                    ? const Color(0xFF159B70)
                                    : const Color(0xFFE16D55),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          DataCell(
                            Text(
                              '₹${tx.amount.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _metricCard(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: widget.cardColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: color,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return ScrollReveal(
      child: Card(
        color: widget.cardColor,
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 14),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: widget.accentColor,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

void _drawMiniText(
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

String _compactRupee(double v) {
  final sign = v < 0 ? '-' : '';
  final abs = v.abs();
  if (abs >= 100000) return '$sign₹${(abs / 100000).toStringAsFixed(1)}L';
  if (abs >= 1000) return '$sign₹${(abs / 1000).toStringAsFixed(1)}k';
  return '$sign₹${abs.toStringAsFixed(0)}';
}

class _PeriodBarChartPainter extends CustomPainter {
  final List<PeriodCashflowBucket> buckets;
  final Color gridColor;
  final Color labelColor;
  final int? selectedIndex;
  final bool showGrid;
  final bool showAverage;
  final double revealProgress;

  const _PeriodBarChartPainter({
    required this.buckets,
    required this.gridColor,
    required this.labelColor,
    this.selectedIndex,
    this.showGrid = true,
    this.showAverage = true,
    this.revealProgress = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (buckets.isEmpty) return;
    const leftAxis = 50.0;
    const padBottom = 22.0;
    const padTop = 10.0;
    final rect = Rect.fromLTWH(
      leftAxis,
      padTop,
      math.max(1.0, size.width - leftAxis),
      math.max(1.0, size.height - padBottom - padTop),
    );
    final maxVal = buckets.fold<double>(
      1.0,
      (m, b) => math.max(m, math.max(b.income, b.expense)),
    );
    for (var i = 0; i <= 3; i++) {
      final y = rect.top + rect.height * i / 3;
      if (showGrid) {
        canvas.drawLine(
          Offset(rect.left, y),
          Offset(rect.right, y),
          Paint()..color = gridColor.withValues(alpha: 0.48),
        );
      }
      final axisVal = maxVal * (1 - i / 3);
      _drawMiniText(
        canvas,
        _compactRupee(axisVal),
        Offset(2, y - 6),
        labelColor,
      );
    }

    if (showAverage) {
      final avgExp =
          buckets.map((b) => b.expense).reduce((a, b) => a + b) /
          buckets.length;
      final avgY = rect.bottom - (avgExp / maxVal) * rect.height;
      for (double x = rect.left; x < rect.right; x += 6) {
        canvas.drawLine(
          Offset(x, avgY),
          Offset(math.min(x + 3.5, rect.right), avgY),
          Paint()
            ..color = const Color(0xFFE16D55).withValues(alpha: 0.6)
            ..strokeWidth = 1.1,
        );
      }
    }

    final slot = rect.width / buckets.length;
    final barW = math.max(4.0, math.min(20.0, slot * 0.3));
    final ticks = ChartMath.pickTickIndices(
      buckets.length,
      maxTicks: 6,
    ).toSet();
    final prog = revealProgress.clamp(0.0, 1.0);
    var lastLabelRight = -1000.0;
    for (var i = 0; i < buckets.length; i++) {
      final b = buckets[i];
      final barProg = ChartMath.staggeredBarProgress(prog, i, buckets.length);
      final cx = rect.left + slot * i + slot / 2;
      final incH = (b.income / maxVal) * rect.height * barProg;
      final expH = (b.expense / maxVal) * rect.height * barProg;
      final selected = selectedIndex == i;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - barW - 1.5, rect.bottom - incH, barW, incH),
          const Radius.circular(3),
        ),
        Paint()
          ..color = const Color(0xFF159B70)
              .withValues(alpha: selected ? 1.0 : 0.85),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx + 1.5, rect.bottom - expH, barW, expH),
          const Radius.circular(3),
        ),
        Paint()
          ..color = const Color(0xFFE16D55)
              .withValues(alpha: selected ? 1.0 : 0.85),
      );
      if (ticks.contains(i)) {
        lastLabelRight = ChartMath.paintCenteredXLabel(
          canvas,
          text: b.label,
          centerX: cx,
          y: size.height - 15,
          minLeft: rect.left,
          maxRight: rect.right,
          color: labelColor,
          lastRight: lastLabelRight,
          bold: selected,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PeriodBarChartPainter oldDelegate) =>
      oldDelegate.buckets != buckets ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.showGrid != showGrid ||
      oldDelegate.showAverage != showAverage ||
      oldDelegate.revealProgress != revealProgress;
}

class _CumulativeCashflowLinePainter extends CustomPainter {
  final List<CumulativeCashflowPoint> points;
  final Color lineColor;
  final Color gridColor;
  final Color labelColor;
  final int? selectedIndex;
  final bool showGrid;
  final double revealProgress;

  const _CumulativeCashflowLinePainter({
    required this.points,
    required this.lineColor,
    required this.gridColor,
    required this.labelColor,
    this.selectedIndex,
    this.showGrid = true,
    this.revealProgress = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    const leftAxis = 50.0;
    const padTop = 10.0;
    const padBottom = 22.0;
    final rect = Rect.fromLTWH(
      leftAxis,
      padTop,
      math.max(1.0, size.width - leftAxis - 8),
      math.max(1.0, size.height - padTop - padBottom),
    );
    var minV = points.map((p) => p.cumulative).reduce(math.min);
    var maxV = points.map((p) => p.cumulative).reduce(math.max);
    minV = math.min(minV, 0.0);
    maxV = math.max(maxV, 0.0);
    final span = (maxV - minV) == 0 ? 1.0 : (maxV - minV);
    double yFor(double v) => rect.bottom - ((v - minV) / span) * rect.height;

    for (var i = 0; i <= 3; i++) {
      final y = rect.top + rect.height * i / 3;
      if (showGrid) {
        canvas.drawLine(
          Offset(rect.left, y),
          Offset(rect.right, y),
          Paint()..color = gridColor.withValues(alpha: 0.45),
        );
      }
      final val = maxV - span * i / 3;
      _drawMiniText(canvas, _compactRupee(val), Offset(2, y - 6), labelColor);
    }

    final zeroY = yFor(0).clamp(rect.top, rect.bottom);
    canvas.drawLine(
      Offset(rect.left, zeroY),
      Offset(rect.right, zeroY),
      Paint()
        ..color = gridColor
        ..strokeWidth = 1.2,
    );

    final slot = rect.width / points.length;
    Offset ptAt(int i) =>
        Offset(rect.left + slot * i + slot / 2, yFor(points[i].cumulative));

    final prog = revealProgress.clamp(0.0, 1.0);
    canvas.save();
    if (prog < 1.0) {
      canvas.clipRect(
        Rect.fromLTWH(rect.left, 0, rect.width * prog, size.height),
      );
    }
    if (points.length >= 2) {
      final fill = Path()..moveTo(ptAt(0).dx, zeroY);
      for (var i = 0; i < points.length; i++) {
        final pt = ptAt(i);
        fill.lineTo(pt.dx, pt.dy);
      }
      fill.lineTo(ptAt(points.length - 1).dx, zeroY);
      fill.close();
      canvas.drawPath(fill, Paint()..color = lineColor.withValues(alpha: 0.14));
    }

    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final pt = ptAt(i);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
    canvas.restore();

    var lastLabelRight = -1000.0;
    for (final idx in ChartMath.pickTickIndices(points.length, maxTicks: 6)) {
      final pt = ptAt(idx);
      lastLabelRight = ChartMath.paintCenteredXLabel(
        canvas,
        text: points[idx].label,
        centerX: pt.dx,
        y: size.height - 15,
        minLeft: rect.left,
        maxRight: rect.right,
        color: labelColor,
        lastRight: lastLabelRight,
      );
    }

    if (selectedIndex != null && selectedIndex! < points.length) {
      final pt = ptAt(selectedIndex!);
      canvas.drawLine(
        Offset(pt.dx, rect.top),
        Offset(pt.dx, rect.bottom),
        Paint()..color = Colors.blueGrey.withValues(alpha: 0.7),
      );
      canvas.drawCircle(pt, 4.5, Paint()..color = lineColor);
    }
  }

  @override
  bool shouldRepaint(covariant _CumulativeCashflowLinePainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.showGrid != showGrid ||
      oldDelegate.revealProgress != revealProgress;
}

int? _selectedPieSliceOrDefault(int? idx, int len) =>
    (idx != null && idx >= 0 && idx < len) ? idx : null;

class _CategoryDonutPainter extends CustomPainter {
  final List<CategorySpendSlice> slices;
  final List<Color> palette;
  final int? selectedIndex;
  final bool donutStyle;
  final Color separatorColor;
  final Color textColor;
  final Color subTextColor;
  final double totalAmount;
  final int totalCount;
  final double revealProgress;

  const _CategoryDonutPainter({
    required this.slices,
    required this.palette,
    required this.separatorColor,
    required this.textColor,
    required this.subTextColor,
    required this.totalAmount,
    required this.totalCount,
    this.donutStyle = true,
    this.selectedIndex,
    this.revealProgress = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final total = slices.fold<double>(0, (s, item) => s + item.amount);
    if (total <= 0) return;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 12;
    final prog = revealProgress.clamp(0.0, 1.0);
    var startAngle = -math.pi / 2;

    for (var i = 0; i < slices.length; i++) {
      final sweep = (slices[i].amount / total) * math.pi * 2 * prog;
      final selected = selectedIndex == i;
      final color = palette[i % palette.length];
      final r = selected ? radius + 6 : radius;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r),
        startAngle,
        sweep,
        true,
        Paint()..color = color,
      );
      if (slices.length > 1) {
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: r),
          startAngle,
          sweep,
          true,
          Paint()
            ..color = separatorColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
        );
      }
      final labelR = donutStyle ? r * 0.77 : r * 0.65;
      if (slices[i].sharePercent >= 6.0 && (sweep * labelR) >= 20.0) {
        final mid = startAngle + sweep / 2;
        final pt = Offset(
          center.dx + labelR * math.cos(mid),
          center.dy + labelR * math.sin(mid),
        );
        final tp = TextPainter(
          text: TextSpan(
            text: '${slices[i].sharePercent.toStringAsFixed(0)}%',
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, pt - Offset(tp.width / 2, tp.height / 2));
      }
      startAngle += sweep;
    }

    if (donutStyle) {
      canvas.drawCircle(center, radius * 0.54, Paint()..color = separatorColor);
      final hasSel = selectedIndex != null && selectedIndex! < slices.length;
      final focusTitle = hasSel ? slices[selectedIndex!].category : 'Total Out';
      final focusAmt = hasSel
          ? '₹${slices[selectedIndex!].amount.toStringAsFixed(0)}'
          : '₹${totalAmount.toStringAsFixed(0)}';
      final focusSub = hasSel
          ? '${slices[selectedIndex!].sharePercent.toStringAsFixed(1)}% • ${slices[selectedIndex!].count}x'
          : '$totalCount txns';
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
      tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _CategoryDonutPainter oldDelegate) =>
      oldDelegate.slices != slices ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.donutStyle != donutStyle ||
      oldDelegate.separatorColor != separatorColor ||
      oldDelegate.revealProgress != revealProgress;
}

class _AmountHistogramPainter extends CustomPainter {
  final List<AmountHistogramBin> bins;
  final Color barColor;
  final Color gridColor;
  final Color labelColor;
  final int? selectedIndex;
  final bool showGrid;
  final double revealProgress;

  const _AmountHistogramPainter({
    required this.bins,
    required this.barColor,
    required this.gridColor,
    required this.labelColor,
    this.selectedIndex,
    this.showGrid = true,
    this.revealProgress = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (bins.isEmpty) return;
    const leftAxis = 34.0;
    const padTop = 18.0;
    const padBottom = 22.0;
    final rect = Rect.fromLTWH(
      leftAxis,
      padTop,
      math.max(1.0, size.width - leftAxis),
      math.max(1.0, size.height - padTop - padBottom),
    );
    final maxCount = bins.fold<int>(1, (m, b) => math.max(m, b.count));

    for (var g = 0; g <= 2; g++) {
      final y = rect.top + rect.height * g / 2;
      if (showGrid) {
        canvas.drawLine(
          Offset(rect.left, y),
          Offset(rect.right, y),
          Paint()..color = gridColor.withValues(alpha: 0.45),
        );
      }
      _drawMiniText(
        canvas,
        '${(maxCount * (1 - g / 2)).round()}',
        Offset(4, y - 6),
        labelColor,
      );
    }

    final slot = rect.width / bins.length;
    final barW = math.max(10.0, slot * 0.62);
    final prog = revealProgress.clamp(0.0, 1.0);
    var lastLabelRight = -1000.0;

    for (var i = 0; i < bins.length; i++) {
      final b = bins[i];
      final barProg = ChartMath.staggeredBarProgress(prog, i, bins.length);
      final bh = (b.count / maxCount) * rect.height * barProg;
      final cx = rect.left + slot * i + slot / 2;
      final selected = selectedIndex == i;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - barW / 2, rect.bottom - bh, barW, math.max(2, bh)),
          const Radius.circular(4),
        ),
        Paint()..color = barColor.withValues(alpha: selected ? 1.0 : 0.78),
      );
      if (slot >= 18.0) {
        final tp = TextPainter(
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
        tp.paint(
          canvas,
          Offset(
            (cx - tp.width / 2)
                .clamp(rect.left, math.max(rect.left, rect.right - tp.width))
                .toDouble(),
            math.max(0.0, rect.bottom - bh - 14),
          ),
        );
      }
      lastLabelRight = ChartMath.paintCenteredXLabel(
        canvas,
        text: b.label,
        centerX: cx,
        y: size.height - 15,
        minLeft: rect.left,
        maxRight: rect.right,
        color: labelColor,
        lastRight: lastLabelRight,
        bold: selected,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AmountHistogramPainter oldDelegate) =>
      oldDelegate.bins != bins ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.showGrid != showGrid ||
      oldDelegate.revealProgress != revealProgress;
}

class _WeekdayBarPainter extends CustomPainter {
  final List<WeekdaySpendBucket> days;
  final int startDayOffset;
  final Color weekdayColor;
  final Color weekendColor;
  final Color gridColor;
  final Color labelColor;
  final int? selectedIndex;
  final bool showGrid;
  final double revealProgress;

  const _WeekdayBarPainter({
    required this.days,
    this.startDayOffset = 0,
    required this.weekdayColor,
    required this.weekendColor,
    required this.gridColor,
    required this.labelColor,
    this.selectedIndex,
    this.showGrid = true,
    this.revealProgress = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (days.isEmpty) return;
    const leftAxis = 48.0;
    const padTop = 10.0;
    const padBottom = 22.0;
    final rect = Rect.fromLTWH(
      leftAxis,
      padTop,
      math.max(1.0, size.width - leftAxis),
      math.max(1.0, size.height - padTop - padBottom),
    );
    final maxExp = days.fold<double>(
      1.0,
      (m, d) => math.max(m, d.totalExpense),
    );
    for (var g = 0; g <= 2; g++) {
      final y = rect.top + rect.height * g / 2;
      if (showGrid) {
        canvas.drawLine(
          Offset(rect.left, y),
          Offset(rect.right, y),
          Paint()..color = gridColor.withValues(alpha: 0.45),
        );
      }
      _drawMiniText(
        canvas,
        _compactRupee(maxExp * (1 - g / 2)),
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
      final barProg = ChartMath.staggeredBarProgress(prog, i, days.length);
      final bh = (d.totalExpense / maxExp) * rect.height * barProg;
      final cx = rect.left + slot * i + slot / 2;
      final selected = selectedIndex == i;
      final color = (i + startDayOffset) >= 5 ? weekendColor : weekdayColor;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - barW / 2, rect.bottom - bh, barW, math.max(2, bh)),
          const Radius.circular(4),
        ),
        Paint()..color = color.withValues(alpha: selected ? 1.0 : 0.85),
      );
      lastLabelRight = ChartMath.paintCenteredXLabel(
        canvas,
        text: d.dayName,
        centerX: cx,
        y: size.height - 15,
        minLeft: rect.left,
        maxRight: rect.right,
        color: labelColor,
        lastRight: lastLabelRight,
        bold: selected,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WeekdayBarPainter oldDelegate) =>
      oldDelegate.days != days ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.showGrid != showGrid ||
      oldDelegate.revealProgress != revealProgress;
}
