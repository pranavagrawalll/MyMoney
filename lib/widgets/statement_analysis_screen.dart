import 'dart:io';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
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
  final Set<StatementReportSection> initialSections;
  final Color accentColor;
  final Color cardColor;
  final Color chartColor;

  const StatementAnalysisScreen({
    super.key,
    required this.report,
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
  bool _exportingPdf = false;
  int? _selectedBarIndex;
  int? _selectedLineIndex;
  int? _selectedPieIndex;
  int? _selectedHistIndex;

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
  }

  String _fmtDate(DateTime? d) {
    if (d == null) return '—';
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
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
        report: widget.report,
        selectedSections: _sections,
      );
      if (!mounted) return;

      final action = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Export Analysis PDF'),
          content: const Text(
            'Choose how you want to export your standalone bank statement report:',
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

      final baseName = widget.report.fileName.replaceAll(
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

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Statement Analysis (Standalone)'),
        actions: [
          IconButton(
            tooltip: 'Choose sections',
            onPressed: _adjustSections,
            icon: const Icon(Icons.tune_rounded),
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
                    '${report.transactionCount} parsed transactions (${report.fileType.toUpperCase()})',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final narrow = constraints.maxWidth < 560;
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
              ];
              if (narrow) {
                return GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 2.1,
                  children: cards,
                );
              }
              return Row(
                children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    Expanded(child: cards[i]),
                    if (i != cards.length - 1) const SizedBox(width: 10),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          if (_sections.contains(StatementReportSection.incomeExpenseBar))
            _sectionCard(
              title: StatementReportSection.incomeExpenseBar.title,
              subtitle: report.periodBuckets.isEmpty
                  ? 'No period bars available.'
                  : _selectedBarIndex != null &&
                        _selectedBarIndex! < report.periodBuckets.length
                  ? '${report.periodBuckets[_selectedBarIndex!].label}: '
                        'In ₹${report.periodBuckets[_selectedBarIndex!].income.toStringAsFixed(0)} • '
                        'Out ₹${report.periodBuckets[_selectedBarIndex!].expense.toStringAsFixed(0)}'
                  : 'Tap or hover any period to inspect income vs expense',
              child: report.periodBuckets.isEmpty
                  ? const Text('No transactions to plot.')
                  : SizedBox(
                      height: 200,
                      child: _InteractivePaint(
                        itemCount: report.periodBuckets.length,
                        onIndex: (i) => setState(() => _selectedBarIndex = i),
                        painter: _PeriodBarChartPainter(
                          buckets: report.periodBuckets,
                          gridColor: theme.dividerColor,
                          labelColor: theme.colorScheme.onSurfaceVariant,
                          selectedIndex: _selectedBarIndex,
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
                        'Cumulative ₹${report.cumulativeCashflow[_selectedLineIndex!].cumulative.toStringAsFixed(0)}'
                  : 'Cumulative savings balance trajectory over time',
              child: report.cumulativeCashflow.isEmpty
                  ? const Text('No data to plot.')
                  : SizedBox(
                      height: 190,
                      child: _InteractivePaint(
                        itemCount: report.cumulativeCashflow.length,
                        onIndex: (i) => setState(() => _selectedLineIndex = i),
                        painter: _CumulativeCashflowLinePainter(
                          points: report.cumulativeCashflow,
                          lineColor: widget.chartColor,
                          gridColor: theme.dividerColor,
                          labelColor: theme.colorScheme.onSurfaceVariant,
                          selectedIndex: _selectedLineIndex,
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
                        '(${report.categoryBreakdown[_selectedPieIndex!].sharePercent.toStringAsFixed(1)}%)'
                  : 'Expense category shares across ₹${report.totalExpense.toStringAsFixed(0)} total spending',
              child: report.categoryBreakdown.isEmpty
                  ? const Text('No debit categories present.')
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final donut = SizedBox(
                          width: 170,
                          height: 170,
                          child: CustomPaint(
                            painter: _CategoryDonutPainter(
                              slices: report.categoryBreakdown,
                              palette: _piePalette,
                              selectedIndex: _selectedPieIndex,
                              centerText:
                                  '₹${report.totalExpense.toStringAsFixed(0)}',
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
                              InkWell(
                                onTap: () =>
                                    setState(() => _selectedPieIndex = i),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 11,
                                        height: 11,
                                        decoration: BoxDecoration(
                                          color:
                                              _piePalette[i %
                                                  _piePalette.length],
                                          borderRadius: BorderRadius.circular(
                                            3,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          report.categoryBreakdown[i].category,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '₹${report.categoryBreakdown[i].amount.toStringAsFixed(0)} '
                                        '(${report.categoryBreakdown[i].sharePercent.toStringAsFixed(1)}%)',
                                        style: const TextStyle(fontSize: 12),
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
                  : 'Transaction frequency across amount brackets',
              child: report.histogramBins.isEmpty
                  ? const Text('No data available.')
                  : SizedBox(
                      height: 170,
                      child: _InteractivePaint(
                        itemCount: report.histogramBins.length,
                        onIndex: (i) => setState(() => _selectedHistIndex = i),
                        painter: _AmountHistogramPainter(
                          bins: report.histogramBins,
                          barColor: widget.accentColor,
                          gridColor: theme.dividerColor,
                          labelColor: theme.colorScheme.onSurfaceVariant,
                          selectedIndex: _selectedHistIndex,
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
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: color,
            ),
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
  final ValueChanged<int?> onIndex;
  final CustomPainter painter;

  const _InteractivePaint({
    required this.itemCount,
    required this.onIndex,
    required this.painter,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        int indexAt(Offset p) => itemCount <= 1 || constraints.maxWidth <= 0
            ? 0
            : ((p.dx / constraints.maxWidth).clamp(0.0, 0.9999) * itemCount)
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

class _PeriodBarChartPainter extends CustomPainter {
  final List<PeriodCashflowBucket> buckets;
  final Color gridColor;
  final Color labelColor;
  final int? selectedIndex;

  const _PeriodBarChartPainter({
    required this.buckets,
    required this.gridColor,
    required this.labelColor,
    this.selectedIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (buckets.isEmpty) return;
    const padBottom = 22.0;
    const padTop = 8.0;
    final h = math.max(1.0, size.height - padBottom - padTop);
    for (var i = 0; i <= 3; i++) {
      final y = padTop + h * i / 3;
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        Paint()..color = gridColor.withValues(alpha: 0.5),
      );
    }

    final maxVal = buckets.fold<double>(
      1.0,
      (m, b) => math.max(m, math.max(b.income, b.expense)),
    );
    final slot = size.width / buckets.length;
    final barW = math.max(4.0, math.min(20.0, slot * 0.3));
    for (var i = 0; i < buckets.length; i++) {
      final b = buckets[i];
      final cx = slot * i + slot / 2;
      final incH = (b.income / maxVal) * h;
      final expH = (b.expense / maxVal) * h;
      final selected = selectedIndex == i;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - barW - 1.5, padTop + h - incH, barW, incH),
          const Radius.circular(3),
        ),
        Paint()
          ..color = const Color(0xFF159B70)
              .withValues(alpha: selected ? 1.0 : 0.85),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx + 1.5, padTop + h - expH, barW, expH),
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
          Offset((cx - 14).clamp(0, size.width - 36), size.height - 15),
          labelColor,
          bold: selected,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PeriodBarChartPainter oldDelegate) =>
      oldDelegate.buckets != buckets ||
      oldDelegate.selectedIndex != selectedIndex;
}

class _CumulativeCashflowLinePainter extends CustomPainter {
  final List<CumulativeCashflowPoint> points;
  final Color lineColor;
  final Color gridColor;
  final Color labelColor;
  final int? selectedIndex;

  const _CumulativeCashflowLinePainter({
    required this.points,
    required this.lineColor,
    required this.gridColor,
    required this.labelColor,
    this.selectedIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    const padTop = 10.0;
    const padBottom = 22.0;
    final rect = Rect.fromLTWH(
      8,
      padTop,
      math.max(1.0, size.width - 16),
      math.max(1.0, size.height - padTop - padBottom),
    );
    var minV = points.map((p) => p.cumulative).reduce(math.min);
    var maxV = points.map((p) => p.cumulative).reduce(math.max);
    minV = math.min(minV, 0.0);
    maxV = math.max(maxV, 0.0);
    final span = (maxV - minV) == 0 ? 1.0 : (maxV - minV);
    double yFor(double v) => rect.bottom - ((v - minV) / span) * rect.height;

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
      oldDelegate.selectedIndex != selectedIndex;
}

class _CategoryDonutPainter extends CustomPainter {
  final List<CategorySpendSlice> slices;
  final List<Color> palette;
  final int? selectedIndex;
  final String centerText;

  const _CategoryDonutPainter({
    required this.slices,
    required this.palette,
    required this.centerText,
    this.selectedIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final total = slices.fold<double>(0, (s, item) => s + item.amount);
    if (total <= 0) return;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 10;
    var startAngle = -math.pi / 2;

    for (var i = 0; i < slices.length; i++) {
      final sweep = (slices[i].amount / total) * math.pi * 2;
      final selected = selectedIndex == i;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweep,
        false,
        Paint()
          ..color = palette[i % palette.length]
          ..style = PaintingStyle.stroke
          ..strokeWidth = selected ? 26 : 22,
      );
      startAngle += sweep;
    }

    final tp = TextPainter(
      text: TextSpan(
        text: centerText,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: Color(0xFF193B66),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _CategoryDonutPainter oldDelegate) =>
      oldDelegate.slices != slices || oldDelegate.selectedIndex != selectedIndex;
}

class _AmountHistogramPainter extends CustomPainter {
  final List<AmountHistogramBin> bins;
  final Color barColor;
  final Color gridColor;
  final Color labelColor;
  final int? selectedIndex;

  const _AmountHistogramPainter({
    required this.bins,
    required this.barColor,
    required this.gridColor,
    required this.labelColor,
    this.selectedIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (bins.isEmpty) return;
    const padTop = 18.0;
    const padBottom = 22.0;
    final h = math.max(1.0, size.height - padTop - padBottom);
    final maxCount = bins.fold<int>(1, (m, b) => math.max(m, b.count));
    final slot = size.width / bins.length;
    final barW = math.max(12.0, slot * 0.62);

    for (var i = 0; i < bins.length; i++) {
      final b = bins[i];
      final bh = (b.count / maxCount) * h;
      final cx = slot * i + slot / 2;
      final selected = selectedIndex == i;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - barW / 2, padTop + h - bh, barW, math.max(2, bh)),
          const Radius.circular(4),
        ),
        Paint()..color = barColor.withValues(alpha: selected ? 1.0 : 0.78),
      );
      _drawMiniText(
        canvas,
        '${b.count}',
        Offset(cx - 5, math.max(0, padTop + h - bh - 14)),
        labelColor,
        bold: true,
      );
      _drawMiniText(
        canvas,
        b.label,
        Offset((cx - 18).clamp(0, size.width - 44), size.height - 15),
        labelColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AmountHistogramPainter oldDelegate) =>
      oldDelegate.bins != bins || oldDelegate.selectedIndex != selectedIndex;
}
