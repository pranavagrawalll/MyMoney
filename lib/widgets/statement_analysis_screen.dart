import 'dart:io';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/services/bank_statement_parser_service.dart';
import 'package:mymoney/services/statement_analysis_service.dart';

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
  int? _selectedBarIndex;
  int? _selectedLineIndex;
  int? _selectedPieIndex;
  int? _selectedHistIndex;
  int? _selectedWeekdayIndex;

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
    setState(() {
      _config = next;
      if (widget.parsedSource != null) {
        _activeReport = StatementAnalysisReport.fromParsed(
          widget.parsedSource!,
          config: next,
        );
      }
      _selectedBarIndex = null;
      _selectedLineIndex = null;
      _selectedPieIndex = null;
      _selectedHistIndex = null;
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
                      onChanged: (v) =>
                          setModalState(() => draft = draft.copyWith(donutStyle: v)),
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
            if (Platform.isMacOS || Platform.isWindows || Platform.isLinux)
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

      if (action == 'open') {
        final tempFile = File('${Directory.systemTemp.path}/$outName');
        await tempFile.writeAsBytes(bytes, flush: true);
        if (Platform.isMacOS) {
          await Process.run('open', [tempFile.path]);
        } else if (Platform.isLinux) {
          await Process.run('xdg-open', [tempFile.path]);
        } else if (Platform.isWindows) {
          await Process.run('cmd', ['/c', 'start', '', tempFile.path]);
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Opened $outName in system PDF viewer')),
          );
        }
      } else {
        if (!kIsWeb && Platform.isMacOS) {
          final savedPath = await const MethodChannel(
            'mymoney/native_file_dialog',
          ).invokeMethod<String>('savePdfFile', {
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not export PDF: $error')),
        );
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
                            onSelected: (_) => _applyConfig(
                              _config.copyWith(granularity: g),
                            ),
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
              subtitle:
                  'Key cashflow, merchant & spending patterns computed automatically from this file',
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
                  : _selectedBarIndex != null &&
                        _selectedBarIndex! < report.periodBuckets.length
                  ? '${report.periodBuckets[_selectedBarIndex!].label}: '
                        'In ₹${report.periodBuckets[_selectedBarIndex!].income.toStringAsFixed(0)} • '
                        'Out ₹${report.periodBuckets[_selectedBarIndex!].expense.toStringAsFixed(0)} • '
                        'Net ${report.periodBuckets[_selectedBarIndex!].net >= 0 ? '+' : '-'}₹${report.periodBuckets[_selectedBarIndex!].net.abs().toStringAsFixed(0)}'
                  : 'Tap or hover any period to inspect credits, debits, and net cashflow',
              child: report.periodBuckets.isEmpty
                  ? const Text('No transactions to plot.')
                  : SizedBox(
                      height: 220,
                      child: _InteractivePaint(
                        itemCount: report.periodBuckets.length,
                        leftInset: 50,
                        onIndex: (i) => setState(() => _selectedBarIndex = i),
                        painter: _PeriodBarChartPainter(
                          buckets: report.periodBuckets,
                          gridColor: theme.dividerColor,
                          labelColor: theme.colorScheme.onSurfaceVariant,
                          selectedIndex: _selectedBarIndex,
                          showGrid: _config.showGridLines,
                          showAverage: _config.showAverageLine,
                        ),
                      ),
                    ),
            ),
          if (_sections.contains(
            StatementReportSection.cumulativeCashflowLine,
          ))
            _sectionCard(
              title: StatementReportSection.cumulativeCashflowLine.title,
              subtitle: report.cumulativeCashflow.isEmpty
                  ? 'No cashflow trajectory available.'
                  : _selectedLineIndex != null &&
                        _selectedLineIndex! < report.cumulativeCashflow.length
                  ? '${report.cumulativeCashflow[_selectedLineIndex!].label}: '
                        'Day Net ${report.cumulativeCashflow[_selectedLineIndex!].dailyNet >= 0 ? '+' : '-'}₹${report.cumulativeCashflow[_selectedLineIndex!].dailyNet.abs().toStringAsFixed(0)} • '
                        'Cumulative ₹${report.cumulativeCashflow[_selectedLineIndex!].cumulative.toStringAsFixed(0)}'
                  : 'Cumulative balance trajectory with Peak ${report.peakCashflow != null ? '₹${report.peakCashflow!.toStringAsFixed(0)}' : '—'} / Low ${report.troughCashflow != null ? '₹${report.troughCashflow!.toStringAsFixed(0)}' : '—'}',
              child: report.cumulativeCashflow.isEmpty
                  ? const Text('No data to plot.')
                  : SizedBox(
                      height: 210,
                      child: _InteractivePaint(
                        itemCount: report.cumulativeCashflow.length,
                        leftInset: 50,
                        onIndex: (i) => setState(() => _selectedLineIndex = i),
                        painter: _CumulativeCashflowLinePainter(
                          points: report.cumulativeCashflow,
                          lineColor: widget.chartColor,
                          gridColor: theme.dividerColor,
                          labelColor: theme.colorScheme.onSurfaceVariant,
                          selectedIndex: _selectedLineIndex,
                          showGrid: _config.showGridLines,
                        ),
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
                  : 'Tap any slice or row • ₹${report.totalExpense.toStringAsFixed(0)} total spending across ${report.categoryBreakdown.length} categories',
              child: report.categoryBreakdown.isEmpty
                  ? const Text('No debit categories present.')
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        const chartSize = Size(205, 205);
                        final donut = SizedBox(
                          width: chartSize.width,
                          height: chartSize.height,
                          child: MouseRegion(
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
                              onTapDown: (d) {
                                final hit = _hitTestCategorySlice(
                                  d.localPosition,
                                  chartSize,
                                  report.categoryBreakdown,
                                  report.totalExpense,
                                );
                                setState(() {
                                  _selectedPieIndex =
                                      (hit != null && hit == _selectedPieIndex)
                                      ? null
                                      : hit;
                                });
                              },
                              child: CustomPaint(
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
                                ),
                              ),
                            ),
                          ),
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
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                          child: LinearProgressIndicator(
                                            value: (slice.sharePercent / 100)
                                                .clamp(0.0, 1.0),
                                            minHeight: 4,
                                            color: color,
                                            backgroundColor: color.withValues(
                                              alpha: 0.14,
                                            ),
                                          ),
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
                  : _selectedHistIndex != null &&
                        _selectedHistIndex! < report.histogramBins.length
                  ? 'Bracket ₹${report.histogramBins[_selectedHistIndex!].label}: '
                        '${report.histogramBins[_selectedHistIndex!].count} transactions'
                  : '${report.histogramBins.length}-bracket transaction size distribution',
              child: report.histogramBins.isEmpty
                  ? const Text('No data available.')
                  : SizedBox(
                      height: 185,
                      child: _InteractivePaint(
                        itemCount: report.histogramBins.length,
                        leftInset: 34,
                        onIndex: (i) => setState(() => _selectedHistIndex = i),
                        painter: _AmountHistogramPainter(
                          bins: report.histogramBins,
                          barColor: widget.accentColor,
                          gridColor: theme.dividerColor,
                          labelColor: theme.colorScheme.onSurfaceVariant,
                          selectedIndex: _selectedHistIndex,
                          showGrid: _config.showGridLines,
                        ),
                      ),
                    ),
            ),
          if (_config.includeWeekdayBreakdown && report.weekdaySpend.isNotEmpty)
            _sectionCard(
              title: 'Day-of-Week Outflow Pattern',
              subtitle: _selectedWeekdayIndex != null &&
                      _selectedWeekdayIndex! < report.weekdaySpend.length
                  ? '${report.weekdaySpend[_selectedWeekdayIndex!].dayName}: '
                        '₹${report.weekdaySpend[_selectedWeekdayIndex!].totalExpense.toStringAsFixed(0)} '
                        'across ${report.weekdaySpend[_selectedWeekdayIndex!].count} debits'
                  : 'Weekday vs weekend spending distribution (Mon – Sun)',
              child: SizedBox(
                height: 165,
                child: _InteractivePaint(
                  itemCount: report.weekdaySpend.length,
                  leftInset: 48,
                  onIndex: (i) => setState(() => _selectedWeekdayIndex = i),
                  painter: _WeekdayBarPainter(
                    days: report.weekdaySpend,
                    weekdayColor: widget.accentColor,
                    weekendColor: const Color(0xFFF39C35),
                    gridColor: theme.dividerColor,
                    labelColor: theme.colorScheme.onSurfaceVariant,
                    selectedIndex: _selectedWeekdayIndex,
                    showGrid: _config.showGridLines,
                  ),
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
    return Card(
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
    );
  }
}

class _InteractivePaint extends StatelessWidget {
  final int itemCount;
  final double leftInset;
  final ValueChanged<int?> onIndex;
  final CustomPainter painter;

  const _InteractivePaint({
    required this.itemCount,
    this.leftInset = 0,
    required this.onIndex,
    required this.painter,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final plotWidth = math.max(1.0, constraints.maxWidth - leftInset);
        int indexAt(Offset p) => itemCount <= 1 || plotWidth <= 0
            ? 0
            : (((p.dx - leftInset) / plotWidth).clamp(0.0, 0.9999) * itemCount)
                  .floor();
        return MouseRegion(
          cursor: SystemMouseCursors.precise,
          onExit: (_) => onIndex(null),
          onHover: (e) => onIndex(indexAt(e.localPosition)),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => onIndex(indexAt(d.localPosition)),
            onPanUpdate: (d) => onIndex(indexAt(d.localPosition)),
            child: CustomPaint(
              painter: painter,
              child: const SizedBox.expand(),
            ),
          ),
        );
      },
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

  const _PeriodBarChartPainter({
    required this.buckets,
    required this.gridColor,
    required this.labelColor,
    this.selectedIndex,
    this.showGrid = true,
    this.showAverage = true,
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
    for (var i = 0; i < buckets.length; i++) {
      final b = buckets[i];
      final cx = rect.left + slot * i + slot / 2;
      final incH = (b.income / maxVal) * rect.height;
      final expH = (b.expense / maxVal) * rect.height;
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
      if (buckets.length <= 10 ||
          i == 0 ||
          i == buckets.length ~/ 2 ||
          i == buckets.length - 1) {
        _drawMiniText(
          canvas,
          b.label,
          Offset((cx - 14).clamp(rect.left, rect.right - 36), size.height - 15),
          labelColor,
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
      oldDelegate.showAverage != showAverage;
}

class _CumulativeCashflowLinePainter extends CustomPainter {
  final List<CumulativeCashflowPoint> points;
  final Color lineColor;
  final Color gridColor;
  final Color labelColor;
  final int? selectedIndex;
  final bool showGrid;

  const _CumulativeCashflowLinePainter({
    required this.points,
    required this.lineColor,
    required this.gridColor,
    required this.labelColor,
    this.selectedIndex,
    this.showGrid = true,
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
    Offset ptAt(int i) => Offset(
      rect.left + slot * i + slot / 2,
      yFor(points[i].cumulative),
    );

    if (points.length >= 2) {
      final fill = Path()..moveTo(ptAt(0).dx, zeroY);
      for (var i = 0; i < points.length; i++) {
        final pt = ptAt(i);
        fill.lineTo(pt.dx, pt.dy);
      }
      fill.lineTo(ptAt(points.length - 1).dx, zeroY);
      fill.close();
      canvas.drawPath(
        fill,
        Paint()..color = lineColor.withValues(alpha: 0.14),
      );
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

    for (final idx in {0, points.length ~/ 2, points.length - 1}) {
      final pt = ptAt(idx);
      _drawMiniText(
        canvas,
        points[idx].label,
        Offset((pt.dx - 14).clamp(rect.left, rect.right - 34), size.height - 15),
        labelColor,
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
      oldDelegate.showGrid != showGrid;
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
  });

  @override
  void paint(Canvas canvas, Size size) {
    final total = slices.fold<double>(0, (s, item) => s + item.amount);
    if (total <= 0) return;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 12;
    var startAngle = -math.pi / 2;

    for (var i = 0; i < slices.length; i++) {
      final sweep = (slices[i].amount / total) * math.pi * 2;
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
      if (slices[i].sharePercent >= 6.0) {
        final mid = startAngle + sweep / 2;
        final labelR = donutStyle ? r * 0.77 : r * 0.65;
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
              text: '${focusTitle.length > 13 ? '${focusTitle.substring(0, 11)}..' : focusTitle}\n',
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
      oldDelegate.separatorColor != separatorColor;
}

class _AmountHistogramPainter extends CustomPainter {
  final List<AmountHistogramBin> bins;
  final Color barColor;
  final Color gridColor;
  final Color labelColor;
  final int? selectedIndex;
  final bool showGrid;

  const _AmountHistogramPainter({
    required this.bins,
    required this.barColor,
    required this.gridColor,
    required this.labelColor,
    this.selectedIndex,
    this.showGrid = true,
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

    for (var i = 0; i < bins.length; i++) {
      final b = bins[i];
      final bh = (b.count / maxCount) * rect.height;
      final cx = rect.left + slot * i + slot / 2;
      final selected = selectedIndex == i;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - barW / 2, rect.bottom - bh, barW, math.max(2, bh)),
          const Radius.circular(4),
        ),
        Paint()..color = barColor.withValues(alpha: selected ? 1.0 : 0.78),
      );
      _drawMiniText(
        canvas,
        '${b.count}',
        Offset(cx - 5, math.max(0, rect.bottom - bh - 14)),
        labelColor,
        bold: true,
      );
      _drawMiniText(
        canvas,
        b.label,
        Offset((cx - 18).clamp(rect.left, rect.right - 44), size.height - 15),
        labelColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AmountHistogramPainter oldDelegate) =>
      oldDelegate.bins != bins ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.showGrid != showGrid;
}

class _WeekdayBarPainter extends CustomPainter {
  final List<WeekdaySpendBucket> days;
  final Color weekdayColor;
  final Color weekendColor;
  final Color gridColor;
  final Color labelColor;
  final int? selectedIndex;
  final bool showGrid;

  const _WeekdayBarPainter({
    required this.days,
    required this.weekdayColor,
    required this.weekendColor,
    required this.gridColor,
    required this.labelColor,
    this.selectedIndex,
    this.showGrid = true,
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
    final maxExp = days.fold<double>(1.0, (m, d) => math.max(m, d.totalExpense));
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
    final barW = math.max(14.0, slot * 0.48);
    for (var i = 0; i < days.length; i++) {
      final d = days[i];
      final bh = (d.totalExpense / maxExp) * rect.height;
      final cx = rect.left + slot * i + slot / 2;
      final selected = selectedIndex == i;
      final color = i >= 5 ? weekendColor : weekdayColor;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - barW / 2, rect.bottom - bh, barW, math.max(2, bh)),
          const Radius.circular(4),
        ),
        Paint()..color = color.withValues(alpha: selected ? 1.0 : 0.85),
      );
      _drawMiniText(
        canvas,
        d.dayName,
        Offset(cx - 11, size.height - 15),
        labelColor,
        bold: selected,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WeekdayBarPainter oldDelegate) =>
      oldDelegate.days != days ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.showGrid != showGrid;
}
