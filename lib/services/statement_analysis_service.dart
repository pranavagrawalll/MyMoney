import 'dart:math' as math;
import 'dart:typed_data';

import 'package:mymoney/services/bank_statement_parser_service.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

enum StatementReportSection {
  incomeExpenseBar,
  cumulativeCashflowLine,
  categoryDonutPie,
  amountHistogram,
  topMerchantsTable,
}

extension StatementReportSectionMeta on StatementReportSection {
  String get title => switch (this) {
    StatementReportSection.incomeExpenseBar => 'Income vs. Expense Bar Chart',
    StatementReportSection.cumulativeCashflowLine =>
      'Cumulative Net Cashflow / Savings Line Graph',
    StatementReportSection.categoryDonutPie =>
      'Category-Wise Spending Donut / Pie Chart',
    StatementReportSection.amountHistogram =>
      'Transaction Amount Distribution Histogram',
    StatementReportSection.topMerchantsTable =>
      'Top Merchants / Transactions Summary Table',
  };

  String get subtitle => switch (this) {
    StatementReportSection.incomeExpenseBar =>
      'Compare credits vs debits across days or months',
    StatementReportSection.cumulativeCashflowLine =>
      'Running net cashflow & savings trajectory over the statement period',
    StatementReportSection.categoryDonutPie =>
      'Share of spending grouped by merchant category',
    StatementReportSection.amountHistogram =>
      'Frequency distribution across transaction rupee brackets',
    StatementReportSection.topMerchantsTable =>
      'Highest-spend merchants and top transactions ranked',
  };
}

class PeriodCashflowBucket {
  final String label;
  final double income;
  final double expense;

  const PeriodCashflowBucket({
    required this.label,
    required this.income,
    required this.expense,
  });
}

class CumulativeCashflowPoint {
  final DateTime date;
  final String label;
  final double dailyNet;
  final double cumulative;

  const CumulativeCashflowPoint({
    required this.date,
    required this.label,
    required this.dailyNet,
    required this.cumulative,
  });
}

class CategorySpendSlice {
  final String category;
  final double amount;
  final double sharePercent;
  final int count;

  const CategorySpendSlice({
    required this.category,
    required this.amount,
    required this.sharePercent,
    required this.count,
  });
}

class AmountHistogramBin {
  final String label;
  final double minAmount;
  final double maxAmount;
  final int count;

  const AmountHistogramBin({
    required this.label,
    required this.minAmount,
    required this.maxAmount,
    required this.count,
  });
}

class MerchantSummaryRow {
  final String merchant;
  final String category;
  final int count;
  final double totalAmount;
  final bool isIncome;

  const MerchantSummaryRow({
    required this.merchant,
    required this.category,
    required this.count,
    required this.totalAmount,
    required this.isIncome,
  });
}

/// Pure in-memory financial analysis generated from an imported statement
/// without modifying any database records or account balances.
class StatementAnalysisReport {
  final String fileName;
  final String fileType;
  final int transactionCount;
  final double totalIncome;
  final double totalExpense;
  final double netCashflow;
  final double savingsRatePercent;
  final DateTime? startDate;
  final DateTime? endDate;
  final List<PeriodCashflowBucket> periodBuckets;
  final List<CumulativeCashflowPoint> cumulativeCashflow;
  final List<CategorySpendSlice> categoryBreakdown;
  final List<AmountHistogramBin> histogramBins;
  final List<MerchantSummaryRow> topMerchants;
  final List<ParsedStatementTransaction> largestTransactions;

  const StatementAnalysisReport({
    required this.fileName,
    required this.fileType,
    required this.transactionCount,
    required this.totalIncome,
    required this.totalExpense,
    required this.netCashflow,
    required this.savingsRatePercent,
    required this.startDate,
    required this.endDate,
    required this.periodBuckets,
    required this.cumulativeCashflow,
    required this.categoryBreakdown,
    required this.histogramBins,
    required this.topMerchants,
    required this.largestTransactions,
  });

  factory StatementAnalysisReport.fromParsed(ParsedStatementResult parsed) {
    final sorted = [...parsed.transactions]
      ..sort((a, b) => a.date.compareTo(b.date));

    var income = 0.0;
    var expense = 0.0;
    for (final tx in sorted) {
      if (tx.isIncome) {
        income += tx.amount;
      } else {
        expense += tx.amount;
      }
    }
    final net = income - expense;
    final savingsRate = income > 0 ? (net / income) * 100.0 : 0.0;

    final startDate = sorted.isEmpty ? null : sorted.first.date;
    final endDate = sorted.isEmpty ? null : sorted.last.date;

    // Choose monthly buckets if spanning multiple months, else daily buckets.
    final monthKeys = sorted
        .map((t) => '${t.date.year}-${t.date.month.toString().padLeft(2, '0')}')
        .toSet();
    final groupMonthly = monthKeys.length > 1;
    final bucketMap = <String, ({double income, double expense})>{};
    for (final t in sorted) {
      final key = groupMonthly
          ? '${t.date.year}-${t.date.month.toString().padLeft(2, '0')}'
          : '${t.date.day.toString().padLeft(2, '0')}/${t.date.month.toString().padLeft(2, '0')}';
      final prev = bucketMap[key] ?? (income: 0.0, expense: 0.0);
      bucketMap[key] = (
        income: prev.income + (t.isIncome ? t.amount : 0.0),
        expense: prev.expense + (!t.isIncome ? t.amount : 0.0),
      );
    }
    final periodBuckets = bucketMap.entries
        .map(
          (e) => PeriodCashflowBucket(
            label: e.key,
            income: e.value.income,
            expense: e.value.expense,
          ),
        )
        .toList();

    // Daily net & cumulative cashflow trajectory.
    final dailyNetMap = <DateTime, double>{};
    for (final t in sorted) {
      final day = DateTime(t.date.year, t.date.month, t.date.day);
      final delta = t.isIncome ? t.amount : -t.amount;
      dailyNetMap.update(day, (v) => v + delta, ifAbsent: () => delta);
    }
    final orderedDays = dailyNetMap.keys.toList()..sort();
    var running = 0.0;
    final cumulativePoints = <CumulativeCashflowPoint>[];
    for (final day in orderedDays) {
      final netDay = dailyNetMap[day]!;
      running += netDay;
      cumulativePoints.add(
        CumulativeCashflowPoint(
          date: day,
          label:
              '${day.day.toString().padLeft(2, '0')}/${day.month.toString().padLeft(2, '0')}',
          dailyNet: netDay,
          cumulative: running,
        ),
      );
    }

    // Expense category breakdown.
    final catTotals = <String, ({double total, int count})>{};
    for (final t in sorted) {
      if (t.isIncome) continue;
      final prev = catTotals[t.category] ?? (total: 0.0, count: 0);
      catTotals[t.category] = (
        total: prev.total + t.amount,
        count: prev.count + 1,
      );
    }
    final catEntries = catTotals.entries.toList()
      ..sort((a, b) => b.value.total.compareTo(a.value.total));
    final categoryBreakdown = catEntries
        .map(
          (e) => CategorySpendSlice(
            category: e.key,
            amount: e.value.total,
            sharePercent: expense > 0 ? (e.value.total / expense) * 100.0 : 0.0,
            count: e.value.count,
          ),
        )
        .toList();

    // Amount distribution histogram (6 bins across transaction amounts).
    final histogramBins = _buildHistogramBins(sorted);

    // Top merchants aggregated by normalized title + spend priority.
    final merchantAgg =
        <String, ({String display, String cat, int count, double total, bool inc})>{};
    for (final t in sorted) {
      final key = '${t.isIncome ? 'IN' : 'OUT'}:${t.title.toLowerCase()}';
      final prev = merchantAgg[key];
      if (prev == null) {
        merchantAgg[key] = (
          display: t.title,
          cat: t.category,
          count: 1,
          total: t.amount,
          inc: t.isIncome,
        );
      } else {
        merchantAgg[key] = (
          display: prev.display,
          cat: prev.cat,
          count: prev.count + 1,
          total: prev.total + t.amount,
          inc: prev.inc,
        );
      }
    }
    final sortedMerchants = merchantAgg.values.toList()
      ..sort((a, b) {
        if (a.inc != b.inc) return a.inc ? 1 : -1;
        return b.total.compareTo(a.total);
      });
    final topMerchants = sortedMerchants
        .take(12)
        .map(
          (m) => MerchantSummaryRow(
            merchant: m.display,
            category: m.cat,
            count: m.count,
            totalAmount: m.total,
            isIncome: m.inc,
          ),
        )
        .toList();

    final largestTransactions = [...sorted]
      ..sort((a, b) => b.amount.compareTo(a.amount));

    return StatementAnalysisReport(
      fileName: parsed.fileName,
      fileType: parsed.fileType,
      transactionCount: sorted.length,
      totalIncome: income,
      totalExpense: expense,
      netCashflow: net,
      savingsRatePercent: savingsRate,
      startDate: startDate,
      endDate: endDate,
      periodBuckets: periodBuckets,
      cumulativeCashflow: cumulativePoints,
      categoryBreakdown: categoryBreakdown,
      histogramBins: histogramBins,
      topMerchants: topMerchants,
      largestTransactions: largestTransactions.take(10).toList(),
    );
  }

  static List<AmountHistogramBin> _buildHistogramBins(
    List<ParsedStatementTransaction> txs,
  ) {
    if (txs.isEmpty) return const [];
    final amounts = txs.map((t) => t.amount).toList();
    final minVal = amounts.reduce(math.min);
    final maxVal = amounts.reduce(math.max);
    const binCount = 6;
    if ((maxVal - minVal).abs() < 1e-6) {
      return [
        AmountHistogramBin(
          label: _compactAmount(minVal),
          minAmount: minVal,
          maxAmount: maxVal,
          count: amounts.length,
        ),
      ];
    }
    final step = (maxVal - minVal) / binCount;
    final counts = List<int>.filled(binCount, 0);
    for (final a in amounts) {
      final idx = (((a - minVal) / (maxVal - minVal)) * binCount)
          .floor()
          .clamp(0, binCount - 1);
      counts[idx]++;
    }
    return [
      for (var i = 0; i < binCount; i++)
        AmountHistogramBin(
          label:
              '${_compactAmount(minVal + step * i)}-${_compactAmount(minVal + step * (i + 1))}',
          minAmount: minVal + step * i,
          maxAmount: minVal + step * (i + 1),
          count: counts[i],
        ),
    ];
  }

  static String _compactAmount(double v) {
    if (v >= 100000) return '${(v / 100000).toStringAsFixed(1)}L';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(1)}k';
    return v.toStringAsFixed(0);
  }
}

/// Generates a clean A4 PDF report containing the statement summary stats
/// and only the user-selected charts & tables.
class StatementPdfExporter {
  const StatementPdfExporter._();

  static const List<PdfColor> _pdfSliceColors = [
    PdfColor.fromInt(0xFF2878B5),
    PdfColor.fromInt(0xFFF39C35),
    PdfColor.fromInt(0xFF159B70),
    PdfColor.fromInt(0xFF9254C8),
    PdfColor.fromInt(0xFFE16D55),
    PdfColor.fromInt(0xFF16A6A1),
    PdfColor.fromInt(0xFFD65DB1),
    PdfColor.fromInt(0xFF8A6D3B),
  ];

  static String _fmtRs(double v) {
    final abs = v.abs().toStringAsFixed(2);
    return v < 0 ? '-Rs. $abs' : 'Rs. $abs';
  }

  static String _fmtDate(DateTime? d) {
    if (d == null) return '-';
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  static Future<Uint8List> buildReportPdf({
    required StatementAnalysisReport report,
    required Set<StatementReportSection> selectedSections,
  }) async {
    final doc = pw.Document(
      title: 'My Money - Statement Analysis (${report.fileName})',
      author: 'My Money',
    );

    final accent = const PdfColor.fromInt(0xFF193B66);
    final green = const PdfColor.fromInt(0xFF159B70);
    final red = const PdfColor.fromInt(0xFFE16D55);
    final border = const PdfColor.fromInt(0xFFDCE4EE);
    final lightBg = const PdfColor.fromInt(0xFFF4F7FB);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(26),
        footer: (ctx) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'My Money Statement Report - Page ${ctx.pageNumber} of ${ctx.pagesCount}',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
          ),
        ),
        build: (context) => [
          // Header Banner
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: accent,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'My Money - Bank Statement Analysis',
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'File: ${report.fileName} (${report.fileType.toUpperCase()})  |  '
                  'Period: ${_fmtDate(report.startDate)} - ${_fmtDate(report.endDate)}  |  '
                  '${report.transactionCount} transactions',
                  style: const pw.TextStyle(
                    fontSize: 10,
                    color: PdfColor.fromInt(0xFFD6E4F5),
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 14),

          // Summary Stat Row
          pw.Row(
            children: [
              _statBox('Total Income', _fmtRs(report.totalIncome), green, lightBg, border),
              pw.SizedBox(width: 8),
              _statBox('Total Expense', _fmtRs(report.totalExpense), red, lightBg, border),
              pw.SizedBox(width: 8),
              _statBox(
                'Net Cashflow',
                _fmtRs(report.netCashflow),
                report.netCashflow >= 0 ? green : red,
                lightBg,
                border,
              ),
              pw.SizedBox(width: 8),
              _statBox(
                'Savings Rate',
                '${report.savingsRatePercent.toStringAsFixed(1)}%',
                accent,
                lightBg,
                border,
              ),
            ],
          ),
          pw.SizedBox(height: 16),

          if (selectedSections.contains(StatementReportSection.incomeExpenseBar))
            _pdfCard(
              title: 'Income vs. Expense by Period',
              border: border,
              child: report.periodBuckets.isEmpty
                  ? pw.Text('No period data available.')
                  : _buildBarChartWidget(report.periodBuckets, green, red),
            ),

          if (selectedSections.contains(
            StatementReportSection.cumulativeCashflowLine,
          ))
            _pdfCard(
              title: 'Cumulative Net Cashflow / Savings Trajectory',
              border: border,
              child: report.cumulativeCashflow.isEmpty
                  ? pw.Text('No cashflow trajectory data available.')
                  : _buildCumulativeLineWidget(report.cumulativeCashflow, accent, green, red),
            ),

          if (selectedSections.contains(StatementReportSection.categoryDonutPie))
            _pdfCard(
              title: 'Category-Wise Spending Breakdown',
              border: border,
              child: report.categoryBreakdown.isEmpty
                  ? pw.Text('No expense categories found in statement.')
                  : _buildCategoryDonutSection(report.categoryBreakdown, report.totalExpense),
            ),

          if (selectedSections.contains(StatementReportSection.amountHistogram))
            _pdfCard(
              title: 'Transaction Amount Distribution Histogram',
              border: border,
              child: report.histogramBins.isEmpty
                  ? pw.Text('No amount distribution data available.')
                  : _buildHistogramWidget(report.histogramBins, accent),
            ),

          if (selectedSections.contains(
            StatementReportSection.topMerchantsTable,
          ))
            _pdfCard(
              title: 'Top Merchants & Frequent Payees',
              border: border,
              child: report.topMerchants.isEmpty
                  ? pw.Text('No merchant rows available.')
                  : pw.TableHelper.fromTextArray(
                      headerDecoration: pw.BoxDecoration(color: lightBg),
                      headerStyle: pw.TextStyle(
                        fontSize: 9,
                        fontWeight: pw.FontWeight.bold,
                        color: accent,
                      ),
                      cellStyle: const pw.TextStyle(fontSize: 9),
                      border: pw.TableBorder.all(color: border, width: 0.6),
                      headers: const [
                        '#',
                        'Merchant / Narration',
                        'Category',
                        'Type',
                        'Txns',
                        'Total Amount',
                      ],
                      data: [
                        for (var i = 0; i < report.topMerchants.length; i++)
                          [
                            '${i + 1}',
                            report.topMerchants[i].merchant,
                            report.topMerchants[i].category,
                            report.topMerchants[i].isIncome ? 'Credit' : 'Debit',
                            '${report.topMerchants[i].count}',
                            _fmtRs(report.topMerchants[i].totalAmount),
                          ],
                      ],
                    ),
            ),
        ],
      ),
    );

    return doc.save();
  }

  static pw.Widget _statBox(
    String label,
    String value,
    PdfColor valueColor,
    PdfColor bg,
    PdfColor border,
  ) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          color: bg,
          borderRadius: pw.BorderRadius.circular(6),
          border: pw.Border.all(color: border, width: 0.7),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              label,
              style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 11,
                fontWeight: pw.FontWeight.bold,
                color: valueColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static pw.Widget _pdfCard({
    required String title,
    required PdfColor border,
    required pw.Widget child,
  }) {
    return pw.Container(
      width: double.infinity,
      margin: const pw.EdgeInsets.only(bottom: 14),
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: border, width: 0.8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              color: const PdfColor.fromInt(0xFF193B66),
            ),
          ),
          pw.SizedBox(height: 8),
          child,
        ],
      ),
    );
  }

  static pw.Widget _buildBarChartWidget(
    List<PeriodCashflowBucket> buckets,
    PdfColor green,
    PdfColor red,
  ) {
    final visible = buckets.length > 10
        ? buckets.sublist(buckets.length - 10)
        : buckets;
    final maxVal = visible.fold<double>(
      1.0,
      (m, b) => math.max(m, math.max(b.income, b.expense)),
    );
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: double.infinity,
          height: 130,
          child: pw.CustomPaint(
            painter: (canvas, size) {
              const padB = 18.0;
              const padT = 8.0;
              final h = size.y - padB - padT;
              canvas.setStrokeColor(const PdfColor.fromInt(0xFFE3EAF2));
              canvas.setLineWidth(0.6);
              for (var g = 0; g <= 3; g++) {
                final y = padB + h * g / 3;
                canvas.drawLine(0, y, size.x, y);
                canvas.strokePath();
              }
              final slot = size.x / visible.length;
              final barW = math.max(5.0, math.min(18.0, slot * 0.28));
              for (var i = 0; i < visible.length; i++) {
                final b = visible[i];
                final cx = slot * i + slot / 2;
                final incH = (b.income / maxVal) * h;
                final expH = (b.expense / maxVal) * h;
                canvas.setFillColor(green);
                canvas.drawRect(cx - barW - 1, padB, barW, math.max(1.0, incH));
                canvas.fillPath();
                canvas.setFillColor(red);
                canvas.drawRect(cx + 1, padB, barW, math.max(1.0, expH));
                canvas.fillPath();
              }
            },
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            for (final b in visible)
              pw.Expanded(
                child: pw.Text(
                  b.label,
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700),
                ),
              ),
          ],
        ),
        pw.SizedBox(height: 4),
        pw.Row(
          children: [
            pw.Container(width: 8, height: 8, color: green),
            pw.SizedBox(width: 4),
            pw.Text('Income', style: const pw.TextStyle(fontSize: 8.5)),
            pw.SizedBox(width: 14),
            pw.Container(width: 8, height: 8, color: red),
            pw.SizedBox(width: 4),
            pw.Text('Expense', style: const pw.TextStyle(fontSize: 8.5)),
          ],
        ),
      ],
    );
  }

  static pw.Widget _buildCumulativeLineWidget(
    List<CumulativeCashflowPoint> series,
    PdfColor lineColor,
    PdfColor green,
    PdfColor red,
  ) {
    var minV = series.map((p) => p.cumulative).reduce(math.min);
    var maxV = series.map((p) => p.cumulative).reduce(math.max);
    minV = math.min(minV, 0.0);
    maxV = math.max(maxV, 0.0);
    final span = (maxV - minV) == 0 ? 1.0 : (maxV - minV);
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: double.infinity,
          height: 120,
          child: pw.CustomPaint(
            painter: (canvas, size) {
              const padV = 10.0;
              final h = size.y - padV * 2;
              double yFor(double v) => padV + ((v - minV) / span) * h;
              final zeroY = yFor(0);
              canvas.setStrokeColor(const PdfColor.fromInt(0xFF9FB0C4));
              canvas.setLineWidth(0.7);
              canvas.drawLine(0, zeroY, size.x, zeroY);
              canvas.strokePath();

              canvas.setStrokeColor(lineColor);
              canvas.setLineWidth(2.0);
              for (var i = 0; i < series.length; i++) {
                final x = series.length == 1
                    ? size.x / 2
                    : size.x * i / (series.length - 1);
                final y = yFor(series[i].cumulative);
                if (i == 0) {
                  canvas.moveTo(x, y);
                } else {
                  canvas.lineTo(x, y);
                }
              }
              canvas.strokePath();

              for (var i = 0; i < series.length; i++) {
                final x = series.length == 1
                    ? size.x / 2
                    : size.x * i / (series.length - 1);
                final y = yFor(series[i].cumulative);
                canvas.setFillColor(series[i].cumulative >= 0 ? green : red);
                canvas.drawEllipse(x, y, 2.5, 2.5);
                canvas.fillPath();
              }
            },
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Start: ${series.first.label} (${_fmtRs(series.first.cumulative)})',
              style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
            ),
            pw.Text(
              'End Net: ${series.last.label} (${_fmtRs(series.last.cumulative)})',
              style: pw.TextStyle(
                fontSize: 8.5,
                fontWeight: pw.FontWeight.bold,
                color: series.last.cumulative >= 0 ? green : red,
              ),
            ),
          ],
        ),
      ],
    );
  }

  static pw.Widget _buildCategoryDonutSection(
    List<CategorySpendSlice> slices,
    double totalExpense,
  ) {
    final top = slices.take(8).toList();
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.SizedBox(
          width: 116,
          height: 116,
          child: pw.CustomPaint(
            painter: (canvas, size) {
              final cx = size.x / 2;
              final cy = size.y / 2;
              final outerR = math.min(cx, cy) - 4;
              final innerR = outerR * 0.54;
              var startAngle = math.pi / 2;
              for (var i = 0; i < top.length; i++) {
                final sweep = totalExpense > 0
                    ? (top[i].amount / totalExpense) * 2 * math.pi
                    : 0.0;
                if (sweep <= 0) continue;
                canvas.setFillColor(_pdfSliceColors[i % _pdfSliceColors.length]);
                const steps = 28;
                final segSteps = math.max(3, (sweep / (2 * math.pi) * steps).ceil());
                canvas.moveTo(
                  cx + outerR * math.cos(startAngle),
                  cy + outerR * math.sin(startAngle),
                );
                for (var s = 1; s <= segSteps; s++) {
                  final a = startAngle - sweep * (s / segSteps);
                  canvas.lineTo(cx + outerR * math.cos(a), cy + outerR * math.sin(a));
                }
                for (var s = segSteps; s >= 0; s--) {
                  final a = startAngle - sweep * (s / segSteps);
                  canvas.lineTo(cx + innerR * math.cos(a), cy + innerR * math.sin(a));
                }
                canvas.closePath();
                canvas.fillPath();
                startAngle -= sweep;
              }
            },
          ),
        ),
        pw.SizedBox(width: 16),
        pw.Expanded(
          child: pw.Column(
            children: [
              for (var i = 0; i < top.length; i++)
                pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 4),
                  child: pw.Row(
                    children: [
                      pw.Container(
                        width: 9,
                        height: 9,
                        color: _pdfSliceColors[i % _pdfSliceColors.length],
                      ),
                      pw.SizedBox(width: 6),
                      pw.Expanded(
                        child: pw.Text(
                          top[i].category,
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                      ),
                      pw.Text(
                        '${top[i].sharePercent.toStringAsFixed(1)}%  (${_fmtRs(top[i].amount)})',
                        style: pw.TextStyle(
                          fontSize: 8.5,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildHistogramWidget(
    List<AmountHistogramBin> bins,
    PdfColor barColor,
  ) {
    final maxCount = bins.fold<int>(1, (m, b) => math.max(m, b.count));
    return pw.Column(
      children: [
        pw.SizedBox(
          width: double.infinity,
          height: 110,
          child: pw.CustomPaint(
            painter: (canvas, size) {
              const padB = 10.0;
              final h = size.y - padB - 6;
              final slot = size.x / bins.length;
              final barW = math.max(12.0, slot * 0.56);
              for (var i = 0; i < bins.length; i++) {
                final bh = (bins[i].count / maxCount) * h;
                final cx = slot * i + slot / 2;
                canvas.setFillColor(barColor);
                canvas.drawRect(cx - barW / 2, padB, barW, math.max(1.0, bh));
                canvas.fillPath();
              }
            },
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Row(
          children: [
            for (final bin in bins)
              pw.Expanded(
                child: pw.Column(
                  children: [
                    pw.Text(
                      '${bin.count}x',
                      style: pw.TextStyle(
                        fontSize: 8.5,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      bin.label,
                      textAlign: pw.TextAlign.center,
                      style: const pw.TextStyle(
                        fontSize: 7.5,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}
