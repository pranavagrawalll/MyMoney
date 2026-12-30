import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:mymoney/l10n/app_localizations.dart';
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

enum StatementPeriodGranularity { auto, daily, weekly, monthly }

extension StatementReportSectionMeta on StatementReportSection {
  String localizedTitle(AppLocalizations localizations) => switch (this) {
    StatementReportSection.incomeExpenseBar =>
      localizations.statementSectionIncomeExpenseTitle,
    StatementReportSection.cumulativeCashflowLine =>
      localizations.statementSectionCashflowTitle,
    StatementReportSection.categoryDonutPie =>
      localizations.statementSectionCategoryTitle,
    StatementReportSection.amountHistogram =>
      localizations.statementSectionHistogramTitle,
    StatementReportSection.topMerchantsTable =>
      localizations.statementSectionMerchantsTitle,
  };

  String localizedSubtitle(AppLocalizations localizations) => switch (this) {
    StatementReportSection.incomeExpenseBar =>
      localizations.statementSectionIncomeExpenseSubtitle,
    StatementReportSection.cumulativeCashflowLine =>
      localizations.statementSectionCashflowSubtitle,
    StatementReportSection.categoryDonutPie =>
      localizations.statementSectionCategorySubtitle,
    StatementReportSection.amountHistogram =>
      localizations.statementSectionHistogramSubtitle,
    StatementReportSection.topMerchantsTable =>
      localizations.statementSectionMerchantsSubtitle,
  };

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
      'Compare credits vs debits across customizable days, weeks, or months',
    StatementReportSection.cumulativeCashflowLine =>
      'Running net cashflow, peak/trough & savings trajectory',
    StatementReportSection.categoryDonutPie =>
      'Share of spending grouped by merchant category',
    StatementReportSection.amountHistogram =>
      'Frequency distribution across configurable rupee brackets',
    StatementReportSection.topMerchantsTable =>
      'Ranked merchants, largest transactions & cashflow insights',
  };
}

class StatementAnalysisConfig {
  final StatementPeriodGranularity granularity;
  final int histogramBins;
  final int topMerchantLimit;
  final bool donutStyle;
  final bool showGridLines;
  final bool showAverageLine;
  final bool includeExecutiveInsights;
  final bool includeLargestTransactions;
  final bool includeWeekdayBreakdown;

  const StatementAnalysisConfig({
    this.granularity = StatementPeriodGranularity.auto,
    this.histogramBins = 6,
    this.topMerchantLimit = 12,
    this.donutStyle = true,
    this.showGridLines = true,
    this.showAverageLine = true,
    this.includeExecutiveInsights = true,
    this.includeLargestTransactions = true,
    this.includeWeekdayBreakdown = true,
  });

  StatementAnalysisConfig copyWith({
    StatementPeriodGranularity? granularity,
    int? histogramBins,
    int? topMerchantLimit,
    bool? donutStyle,
    bool? showGridLines,
    bool? showAverageLine,
    bool? includeExecutiveInsights,
    bool? includeLargestTransactions,
    bool? includeWeekdayBreakdown,
  }) {
    return StatementAnalysisConfig(
      granularity: granularity ?? this.granularity,
      histogramBins: histogramBins ?? this.histogramBins,
      topMerchantLimit: topMerchantLimit ?? this.topMerchantLimit,
      donutStyle: donutStyle ?? this.donutStyle,
      showGridLines: showGridLines ?? this.showGridLines,
      showAverageLine: showAverageLine ?? this.showAverageLine,
      includeExecutiveInsights:
          includeExecutiveInsights ?? this.includeExecutiveInsights,
      includeLargestTransactions:
          includeLargestTransactions ?? this.includeLargestTransactions,
      includeWeekdayBreakdown:
          includeWeekdayBreakdown ?? this.includeWeekdayBreakdown,
    );
  }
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

  double get net => income - expense;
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

class WeekdaySpendBucket {
  final String dayName;
  final double totalExpense;
  final int count;

  const WeekdaySpendBucket({
    required this.dayName,
    required this.totalExpense,
    required this.count,
  });
}

/// Pure in-memory financial analysis generated from an imported statement
/// without modifying any database records or account balances.
class StatementAnalysisReport {
  final String fileName;
  final String fileType;
  final StatementAnalysisConfig config;
  final int transactionCount;
  final int incomeCount;
  final int expenseCount;
  final double totalIncome;
  final double totalExpense;
  final double netCashflow;
  final double savingsRatePercent;
  final double avgDailySpend;
  final double medianExpense;
  final double averageExpense;
  final double? peakCashflow;
  final double? troughCashflow;
  final DateTime? startDate;
  final DateTime? endDate;
  final List<PeriodCashflowBucket> periodBuckets;
  final List<CumulativeCashflowPoint> cumulativeCashflow;
  final List<CategorySpendSlice> categoryBreakdown;
  final List<AmountHistogramBin> histogramBins;
  final List<MerchantSummaryRow> topMerchants;
  final List<ParsedStatementTransaction> largestTransactions;
  final List<WeekdaySpendBucket> weekdaySpend;
  final List<String> insights;
  final List<String>? pdfInsightsOverride;
  List<String> get pdfInsightLines => pdfInsightsOverride ?? insights;

  const StatementAnalysisReport({
    required this.fileName,
    required this.fileType,
    this.config = const StatementAnalysisConfig(),
    required this.transactionCount,
    this.incomeCount = 0,
    this.expenseCount = 0,
    required this.totalIncome,
    required this.totalExpense,
    required this.netCashflow,
    required this.savingsRatePercent,
    this.avgDailySpend = 0,
    this.medianExpense = 0,
    this.averageExpense = 0,
    this.peakCashflow,
    this.troughCashflow,
    required this.startDate,
    required this.endDate,
    required this.periodBuckets,
    required this.cumulativeCashflow,
    required this.categoryBreakdown,
    required this.histogramBins,
    required this.topMerchants,
    required this.largestTransactions,
    this.weekdaySpend = const [],
    this.insights = const [],
    this.pdfInsightsOverride,
  });

  /// Builds a [StatementAnalysisReport] asynchronously, offloading pure
  /// aggregation to a background isolate for larger statements so the UI
  /// stays smooth and responsive.
  static Future<StatementAnalysisReport> fromParsedAsync(
    ParsedStatementResult parsed, {
    StatementAnalysisConfig config = const StatementAnalysisConfig(),
    AppLocalizations? localizations,
  }) async {
    await Future<void>.delayed(Duration.zero);
    final baseReport = parsed.transactions.length >= 250
        ? await compute(_buildStatementAnalysisReportInBackground, (
            parsed: parsed,
            config: config,
          ))
        : StatementAnalysisReport.fromParsed(parsed, config: config);

    if (localizations == null) return baseReport;

    final localizedInsights = <String>[];
    if (baseReport.categoryBreakdown.isNotEmpty) {
      final topCat = baseReport.categoryBreakdown.first;
      localizedInsights.add(
        localizations.statementInsightTopCategory(
          topCat.category,
          topCat.sharePercent.toStringAsFixed(1),
          topCat.count,
        ),
      );
    }
    if (baseReport.topMerchants.isNotEmpty &&
        !baseReport.topMerchants.first.isIncome) {
      final m = baseReport.topMerchants.first;
      localizedInsights.add(
        localizations.statementInsightHighestPayee(
          m.merchant,
          m.count,
          m.totalAmount.toStringAsFixed(0),
        ),
      );
    }
    if (baseReport.periodBuckets.isNotEmpty) {
      final highestOut = [...baseReport.periodBuckets]
        ..sort((a, b) => b.expense.compareTo(a.expense));
      localizedInsights.add(
        localizations.statementInsightPeakOutflow(
          highestOut.first.label,
          highestOut.first.expense.toStringAsFixed(0),
        ),
      );
    }
    if (baseReport.totalExpense > 0) {
      final weekdayTotal = baseReport.weekdaySpend
          .take(5)
          .fold<double>(0, (a, b) => a + b.totalExpense);
      final weekendTotal = baseReport.weekdaySpend.length >= 7
          ? baseReport.weekdaySpend[5].totalExpense +
                baseReport.weekdaySpend[6].totalExpense
          : 0.0;
      final weekendPct = (weekendTotal / baseReport.totalExpense) * 100.0;
      localizedInsights.add(
        localizations.statementInsightWeekdayWeekend(
          weekdayTotal.toStringAsFixed(0),
          weekendTotal.toStringAsFixed(0),
          weekendPct.toStringAsFixed(1),
        ),
      );
    }
    if (baseReport.totalIncome > 0 && baseReport.totalExpense > 0) {
      final spanDays =
          (baseReport.startDate != null && baseReport.endDate != null)
          ? math.max(
              1,
              baseReport.endDate!.difference(baseReport.startDate!).inDays + 1,
            )
          : 1;
      localizedInsights.add(
        localizations.statementInsightCoverage(
          (baseReport.totalIncome / baseReport.totalExpense).toStringAsFixed(2),
          spanDays,
        ),
      );
    }

    return StatementAnalysisReport(
      fileName: baseReport.fileName,
      fileType: baseReport.fileType,
      config: baseReport.config,
      transactionCount: baseReport.transactionCount,
      incomeCount: baseReport.incomeCount,
      expenseCount: baseReport.expenseCount,
      totalIncome: baseReport.totalIncome,
      totalExpense: baseReport.totalExpense,
      netCashflow: baseReport.netCashflow,
      savingsRatePercent: baseReport.savingsRatePercent,
      avgDailySpend: baseReport.avgDailySpend,
      medianExpense: baseReport.medianExpense,
      averageExpense: baseReport.averageExpense,
      peakCashflow: baseReport.peakCashflow,
      troughCashflow: baseReport.troughCashflow,
      startDate: baseReport.startDate,
      endDate: baseReport.endDate,
      periodBuckets: baseReport.periodBuckets,
      cumulativeCashflow: baseReport.cumulativeCashflow,
      categoryBreakdown: baseReport.categoryBreakdown,
      histogramBins: baseReport.histogramBins,
      topMerchants: baseReport.topMerchants,
      largestTransactions: baseReport.largestTransactions,
      weekdaySpend: baseReport.weekdaySpend,
      insights: localizedInsights,
      pdfInsightsOverride: baseReport.pdfInsightsOverride,
    );
  }

  factory StatementAnalysisReport.fromParsed(
    ParsedStatementResult parsed, {
    StatementAnalysisConfig config = const StatementAnalysisConfig(),
    AppLocalizations? localizations,
  }) {
    final sorted = [...parsed.transactions]
      ..sort((a, b) => a.date.compareTo(b.date));

    var income = 0.0;
    var expense = 0.0;
    var incCount = 0;
    var expCount = 0;
    final expenseAmounts = <double>[];
    for (final tx in sorted) {
      if (tx.isIncome) {
        income += tx.amount;
        incCount++;
      } else {
        expense += tx.amount;
        expCount++;
        expenseAmounts.add(tx.amount);
      }
    }
    expenseAmounts.sort();
    final medianExp = expenseAmounts.isEmpty
        ? 0.0
        : expenseAmounts.length.isOdd
        ? expenseAmounts[expenseAmounts.length ~/ 2]
        : (expenseAmounts[expenseAmounts.length ~/ 2 - 1] +
                  expenseAmounts[expenseAmounts.length ~/ 2]) /
              2.0;
    final avgExp = expenseAmounts.isEmpty
        ? 0.0
        : expense / expenseAmounts.length;

    final net = income - expense;
    final savingsRate = income > 0 ? (net / income) * 100.0 : 0.0;

    final startDate = sorted.isEmpty ? null : sorted.first.date;
    final endDate = sorted.isEmpty ? null : sorted.last.date;
    final spanDays = (startDate != null && endDate != null)
        ? math.max(1, endDate.difference(startDate).inDays + 1)
        : 1;
    final avgDaily = expense / spanDays;

    // Determine effective period bucket granularity.
    final monthKeys = sorted
        .map((t) => '${t.date.year}-${t.date.month.toString().padLeft(2, '0')}')
        .toSet();
    final effGranularity = switch (config.granularity) {
      StatementPeriodGranularity.auto =>
        monthKeys.length > 1
            ? StatementPeriodGranularity.monthly
            : StatementPeriodGranularity.daily,
      _ => config.granularity,
    };

    final bucketMap = <String, ({double income, double expense})>{};
    for (final t in sorted) {
      final key = switch (effGranularity) {
        StatementPeriodGranularity.monthly =>
          '${t.date.year}-${t.date.month.toString().padLeft(2, '0')}',
        StatementPeriodGranularity.weekly => () {
          final mon = t.date.subtract(Duration(days: t.date.weekday - 1));
          return '${mon.day.toString().padLeft(2, '0')}/${mon.month.toString().padLeft(2, '0')}';
        }(),
        _ =>
          '${t.date.day.toString().padLeft(2, '0')}/${t.date.month.toString().padLeft(2, '0')}',
      };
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
    double? peak;
    double? trough;
    final cumulativePoints = <CumulativeCashflowPoint>[];
    for (final day in orderedDays) {
      final netDay = dailyNetMap[day]!;
      running += netDay;
      peak = peak == null ? running : math.max(peak, running);
      trough = trough == null ? running : math.min(trough, running);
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

    // Amount distribution histogram (configurable bin count).
    final histogramBins = _buildHistogramBins(
      sorted,
      binCount: config.histogramBins.clamp(3, 12),
    );

    // Top merchants aggregated by normalized title + spend priority.
    final merchantAgg =
        <
          String,
          ({String display, String cat, int count, double total, bool inc})
        >{};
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
    final merchantLimit = config.topMerchantLimit <= 0
        ? sortedMerchants.length
        : config.topMerchantLimit;
    final topMerchants = sortedMerchants
        .take(merchantLimit)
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

    // Weekday spending pattern (Mon..Sun)
    const dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final daySums = List<double>.filled(7, 0.0);
    final dayCounts = List<int>.filled(7, 0);
    for (final t in sorted) {
      if (t.isIncome) continue;
      final idx = (t.date.weekday - 1).clamp(0, 6);
      daySums[idx] += t.amount;
      dayCounts[idx]++;
    }
    final weekdaySpend = [
      for (var i = 0; i < 7; i++)
        WeekdaySpendBucket(
          dayName: dayLabels[i],
          totalExpense: daySums[i],
          count: dayCounts[i],
        ),
    ];

    // Automated financial insights
    final insights = <String>[];
    final englishInsights = <String>[];
    if (categoryBreakdown.isNotEmpty) {
      final topCat = categoryBreakdown.first;
      englishInsights.add(
        'Top expense category: ${topCat.category} (${topCat.sharePercent.toStringAsFixed(1)}% of spending across ${topCat.count} txns).',
      );
      insights.add(
        localizations?.statementInsightTopCategory(
              topCat.category,
              topCat.sharePercent.toStringAsFixed(1),
              topCat.count,
            ) ??
            englishInsights.last,
      );
    }
    if (topMerchants.isNotEmpty && !topMerchants.first.isIncome) {
      final m = topMerchants.first;
      englishInsights.add(
        'Highest spend payee: ${m.merchant} (${m.count}x, total Rs. ${m.totalAmount.toStringAsFixed(0)}).',
      );
      insights.add(
        localizations?.statementInsightHighestPayee(
              m.merchant,
              m.count,
              m.totalAmount.toStringAsFixed(0),
            ) ??
            englishInsights.last,
      );
    }
    if (periodBuckets.isNotEmpty) {
      final highestOut = [...periodBuckets]
        ..sort((a, b) => b.expense.compareTo(a.expense));
      englishInsights.add(
        'Peak outflow period: ${highestOut.first.label} (Rs. ${highestOut.first.expense.toStringAsFixed(0)} spent).',
      );
      insights.add(
        localizations?.statementInsightPeakOutflow(
              highestOut.first.label,
              highestOut.first.expense.toStringAsFixed(0),
            ) ??
            englishInsights.last,
      );
    }
    if (expense > 0) {
      final weekdayTotal = daySums.take(5).fold<double>(0, (a, b) => a + b);
      final weekendTotal = daySums[5] + daySums[6];
      final weekendPct = (weekendTotal / expense) * 100.0;
      englishInsights.add(
        'Weekday vs Weekend spend: Rs. ${weekdayTotal.toStringAsFixed(0)} weekday vs Rs. ${weekendTotal.toStringAsFixed(0)} weekend (${weekendPct.toStringAsFixed(1)}%).',
      );
      insights.add(
        localizations?.statementInsightWeekdayWeekend(
              weekdayTotal.toStringAsFixed(0),
              weekendTotal.toStringAsFixed(0),
              weekendPct.toStringAsFixed(1),
            ) ??
            englishInsights.last,
      );
    }
    if (income > 0 && expense > 0) {
      englishInsights.add(
        'Cashflow coverage ratio: ${(income / expense).toStringAsFixed(2)}x inflows over outflows over $spanDays day(s).',
      );
      insights.add(
        localizations?.statementInsightCoverage(
              (income / expense).toStringAsFixed(2),
              spanDays,
            ) ??
            englishInsights.last,
      );
    }

    return StatementAnalysisReport(
      fileName: parsed.fileName,
      fileType: parsed.fileType,
      config: config,
      transactionCount: sorted.length,
      incomeCount: incCount,
      expenseCount: expCount,
      totalIncome: income,
      totalExpense: expense,
      netCashflow: net,
      savingsRatePercent: savingsRate,
      avgDailySpend: avgDaily,
      medianExpense: medianExp,
      averageExpense: avgExp,
      peakCashflow: peak,
      troughCashflow: trough,
      startDate: startDate,
      endDate: endDate,
      periodBuckets: periodBuckets,
      cumulativeCashflow: cumulativePoints,
      categoryBreakdown: categoryBreakdown,
      histogramBins: histogramBins,
      topMerchants: topMerchants,
      largestTransactions: largestTransactions.take(10).toList(),
      weekdaySpend: weekdaySpend,
      insights: insights,
      pdfInsightsOverride: englishInsights,
    );
  }

  static List<AmountHistogramBin> _buildHistogramBins(
    List<ParsedStatementTransaction> txs, {
    int binCount = 6,
  }) {
    if (txs.isEmpty) return const [];
    final amounts = txs.map((t) => t.amount).toList();
    final minVal = amounts.reduce(math.min);
    final maxVal = amounts.reduce(math.max);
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
      final idx = (((a - minVal) / (maxVal - minVal)) * binCount).floor().clamp(
        0,
        binCount - 1,
      );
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

/// Generates an executive-grade multi-page A4 PDF report with summary KPIs,
/// automated insights, Y-axis labeled vector charts, and merchant/transaction tables.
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

  static String _fmtCompactRs(double v) {
    final sign = v < 0 ? '-' : '';
    final abs = v.abs();
    if (abs >= 100000) return '${sign}Rs.${(abs / 100000).toStringAsFixed(1)}L';
    if (abs >= 1000) return '${sign}Rs.${(abs / 1000).toStringAsFixed(1)}k';
    return '${sign}Rs.${abs.toStringAsFixed(0)}';
  }

  static String _fmtDate(DateTime? d) {
    if (d == null) return '-';
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  static Future<Uint8List> buildReportPdf({
    required StatementAnalysisReport report,
    required Set<StatementReportSection> selectedSections,
    StatementAnalysisConfig? configOverride,
  }) async {
    final cfg = configOverride ?? report.config;
    final doc = pw.Document(
      title: 'MyMoney - Financial Audit Report (${report.fileName})',
      author: 'MyMoney',
    );

    const accent = PdfColor.fromInt(0xFF193B66);
    const green = PdfColor.fromInt(0xFF159B70);
    const red = PdfColor.fromInt(0xFFE16D55);
    const border = PdfColor.fromInt(0xFFDCE4EE);
    const lightBg = PdfColor.fromInt(0xFFF4F7FB);
    const zebraBg = PdfColor.fromInt(0xFFF9FBFD);

    final generatedAt = DateTime.now();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(26, 26, 26, 30),
        header: (ctx) => ctx.pageNumber == 1
            ? pw.SizedBox()
            : pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 10),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'MyMoney - Statement Financial Report (${report.fileName})',
                      style: const pw.TextStyle(
                        fontSize: 8.5,
                        color: PdfColors.grey600,
                      ),
                    ),
                    pw.Text(
                      '${_fmtDate(report.startDate)} - ${_fmtDate(report.endDate)}',
                      style: const pw.TextStyle(
                        fontSize: 8.5,
                        color: PdfColors.grey600,
                      ),
                    ),
                  ],
                ),
              ),
        footer: (ctx) => pw.Container(
          padding: const pw.EdgeInsets.only(top: 6),
          decoration: const pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: border, width: 0.5)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Generated locally by MyMoney on ${_fmtDate(generatedAt)} (Read-only report)',
                style: const pw.TextStyle(
                  fontSize: 8,
                  color: PdfColors.grey600,
                ),
              ),
              pw.Text(
                'Page ${ctx.pageNumber} of ${ctx.pagesCount}',
                style: pw.TextStyle(
                  fontSize: 8.5,
                  fontWeight: pw.FontWeight.bold,
                  color: accent,
                ),
              ),
            ],
          ),
        ),
        build: (context) => [
          // Executive Header Banner
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: accent,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'MyMoney  |  EXECUTIVE STATEMENT AUDIT',
                        style: const pw.TextStyle(
                          fontSize: 8.5,
                          color: PdfColor.fromInt(0xFFAEC7E6),
                          letterSpacing: 1.1,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'Financial Cashflow & Spending Report',
                        style: pw.TextStyle(
                          fontSize: 18,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.white,
                        ),
                      ),
                      pw.SizedBox(height: 5),
                      pw.Text(
                        'Source: ${report.fileName} (${report.fileType.toUpperCase()})   |   '
                        'Period: ${_fmtDate(report.startDate)} - ${_fmtDate(report.endDate)}',
                        style: const pw.TextStyle(
                          fontSize: 9.5,
                          color: PdfColor.fromInt(0xFFE3EEF9),
                        ),
                      ),
                    ],
                  ),
                ),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: pw.BoxDecoration(
                    color: const PdfColor.fromInt(0xFF28558C),
                    borderRadius: pw.BorderRadius.circular(5),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        '${report.transactionCount} Txns',
                        style: pw.TextStyle(
                          fontSize: 11,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.white,
                        ),
                      ),
                      pw.Text(
                        '${report.incomeCount} In / ${report.expenseCount} Out',
                        style: const pw.TextStyle(
                          fontSize: 8,
                          color: PdfColor.fromInt(0xFFD6E4F5),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 12),

          // Primary 4 KPI Row
          pw.Row(
            children: [
              _statBox(
                'Total Income (${report.incomeCount})',
                _fmtRs(report.totalIncome),
                green,
                lightBg,
                border,
              ),
              pw.SizedBox(width: 8),
              _statBox(
                'Total Expense (${report.expenseCount})',
                _fmtRs(report.totalExpense),
                red,
                lightBg,
                border,
              ),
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
          pw.SizedBox(height: 8),

          // Secondary Ticket & Cashflow KPI Row
          pw.Row(
            children: [
              _statBox(
                'Avg Daily Spend',
                _fmtRs(report.avgDailySpend),
                accent,
                lightBg,
                border,
              ),
              pw.SizedBox(width: 8),
              _statBox(
                'Avg / Median Debit',
                '${_fmtCompactRs(report.averageExpense)} / ${_fmtCompactRs(report.medianExpense)}',
                accent,
                lightBg,
                border,
              ),
              pw.SizedBox(width: 8),
              _statBox(
                'Peak Cumulative',
                report.peakCashflow == null
                    ? '-'
                    : _fmtRs(report.peakCashflow!),
                green,
                lightBg,
                border,
              ),
              pw.SizedBox(width: 8),
              _statBox(
                'Lowest Cumulative',
                report.troughCashflow == null
                    ? '-'
                    : _fmtRs(report.troughCashflow!),
                red,
                lightBg,
                border,
              ),
            ],
          ),
          pw.SizedBox(height: 14),

          if (cfg.includeExecutiveInsights && report.pdfInsightLines.isNotEmpty)
            pw.Container(
              width: double.infinity,
              margin: const pw.EdgeInsets.only(bottom: 14),
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: lightBg,
                borderRadius: pw.BorderRadius.circular(6),
                border: pw.Border.all(color: border, width: 0.8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Executive Financial Insights',
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                      color: accent,
                    ),
                  ),
                  pw.SizedBox(height: 6),
                  for (final line in report.pdfInsightLines)
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 3),
                      child: pw.Row(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            '- ',
                            style: pw.TextStyle(
                              fontSize: 9.5,
                              fontWeight: pw.FontWeight.bold,
                              color: accent,
                            ),
                          ),
                          pw.Expanded(
                            child: pw.Text(
                              line,
                              style: const pw.TextStyle(fontSize: 9.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),

          if (selectedSections.contains(
            StatementReportSection.incomeExpenseBar,
          ))
            _pdfCard(
              title: 'Income vs. Expense by Period',
              subtitle:
                  'Period cashflows (${report.periodBuckets.length} bucket(s)) with scaled rupee axis',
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
              subtitle:
                  'Running balance evolution from ${_fmtDate(report.startDate)} to ${_fmtDate(report.endDate)}',
              border: border,
              child: report.cumulativeCashflow.isEmpty
                  ? pw.Text('No cashflow trajectory data available.')
                  : _buildCumulativeLineWidget(
                      report.cumulativeCashflow,
                      accent,
                      green,
                      red,
                    ),
            ),

          if (selectedSections.contains(
            StatementReportSection.categoryDonutPie,
          ))
            _pdfCard(
              title: 'Category-Wise Spending Breakdown',
              subtitle:
                  '${report.categoryBreakdown.length} category group(s) totaling ${_fmtRs(report.totalExpense)}',
              border: border,
              child: report.categoryBreakdown.isEmpty
                  ? pw.Text('No expense categories found in statement.')
                  : _buildCategoryDonutSection(
                      report.categoryBreakdown,
                      report.totalExpense,
                      donut: cfg.donutStyle,
                    ),
            ),

          if (selectedSections.contains(StatementReportSection.amountHistogram))
            _pdfCard(
              title: 'Transaction Amount Distribution Histogram',
              subtitle:
                  '${report.histogramBins.length}-bracket transaction size distribution',
              border: border,
              child: report.histogramBins.isEmpty
                  ? pw.Text('No amount distribution data available.')
                  : _buildHistogramWidget(report.histogramBins, accent),
            ),

          if (cfg.includeWeekdayBreakdown && report.weekdaySpend.isNotEmpty)
            _pdfCard(
              title: 'Day-of-Week Outflow Pattern',
              subtitle: 'Spend intensity from Monday through Sunday',
              border: border,
              child: _buildWeekdayBarWidget(report.weekdaySpend, accent),
            ),

          if (selectedSections.contains(
            StatementReportSection.topMerchantsTable,
          ))
            _pdfCard(
              title: 'Top Merchants & Frequent Payees',
              subtitle:
                  'Ranked counterparties (${report.topMerchants.length} listed)',
              border: border,
              child: report.topMerchants.isEmpty
                  ? pw.Text('No merchant rows available.')
                  : pw.TableHelper.fromTextArray(
                      headerDecoration: const pw.BoxDecoration(color: lightBg),
                      oddRowDecoration: const pw.BoxDecoration(color: zebraBg),
                      headerStyle: pw.TextStyle(
                        fontSize: 9,
                        fontWeight: pw.FontWeight.bold,
                        color: accent,
                      ),
                      cellStyle: const pw.TextStyle(fontSize: 8.8),
                      cellAlignments: {
                        0: pw.Alignment.center,
                        4: pw.Alignment.centerRight,
                        5: pw.Alignment.centerRight,
                      },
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
                            report.topMerchants[i].isIncome
                                ? 'Credit'
                                : 'Debit',
                            '${report.topMerchants[i].count}',
                            _fmtRs(report.topMerchants[i].totalAmount),
                          ],
                      ],
                    ),
            ),

          if (cfg.includeLargestTransactions &&
              report.largestTransactions.isNotEmpty)
            _pdfCard(
              title:
                  'Top ${report.largestTransactions.length} Largest Transactions',
              subtitle: 'Highest single-ticket inflows & outflows in period',
              border: border,
              child: pw.TableHelper.fromTextArray(
                headerDecoration: const pw.BoxDecoration(color: lightBg),
                oddRowDecoration: const pw.BoxDecoration(color: zebraBg),
                headerStyle: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                  color: accent,
                ),
                cellStyle: const pw.TextStyle(fontSize: 8.8),
                cellAlignments: {4: pw.Alignment.centerRight},
                border: pw.TableBorder.all(color: border, width: 0.6),
                headers: const ['Date', 'Title', 'Category', 'Type', 'Amount'],
                data: [
                  for (final t in report.largestTransactions)
                    [
                      _fmtDate(t.date),
                      t.title,
                      t.category,
                      t.isIncome ? 'Credit' : 'Debit',
                      _fmtRs(t.amount),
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
        padding: const pw.EdgeInsets.all(9),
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
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
            ),
            pw.SizedBox(height: 3),
            pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 10.5,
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
    required String subtitle,
    required PdfColor border,
    required pw.Widget child,
  }) {
    return pw.Container(
      width: double.infinity,
      margin: const pw.EdgeInsets.only(bottom: 13),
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
              fontSize: 11.5,
              fontWeight: pw.FontWeight.bold,
              color: const PdfColor.fromInt(0xFF193B66),
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            subtitle,
            style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey600),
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
    final visible = buckets.length > 12
        ? buckets.sublist(buckets.length - 12)
        : buckets;
    final maxVal = visible.fold<double>(
      1.0,
      (m, b) => math.max(m, math.max(b.income, b.expense)),
    );
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Container(
              width: 48,
              height: 128,
              child: pw.Column(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    _fmtCompactRs(maxVal),
                    style: const pw.TextStyle(
                      fontSize: 7.5,
                      color: PdfColors.grey700,
                    ),
                  ),
                  pw.Text(
                    _fmtCompactRs(maxVal * 0.5),
                    style: const pw.TextStyle(
                      fontSize: 7.5,
                      color: PdfColors.grey700,
                    ),
                  ),
                  pw.Text(
                    'Rs.0',
                    style: const pw.TextStyle(
                      fontSize: 7.5,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(width: 6),
            pw.Expanded(
              child: pw.SizedBox(
                height: 128,
                child: pw.CustomPaint(
                  painter: (canvas, size) {
                    const padB = 4.0;
                    const padT = 6.0;
                    final h = size.y - padB - padT;
                    canvas.setStrokeColor(const PdfColor.fromInt(0xFFE3EAF2));
                    canvas.setLineWidth(0.6);
                    for (var g = 0; g <= 4; g++) {
                      final y = padB + h * g / 4;
                      canvas.drawLine(0, y, size.x, y);
                      canvas.strokePath();
                    }
                    final slot = size.x / visible.length;
                    final barW = math.max(4.5, math.min(18.0, slot * 0.28));
                    for (var i = 0; i < visible.length; i++) {
                      final b = visible[i];
                      final cx = slot * i + slot / 2;
                      final incH = (b.income / maxVal) * h;
                      final expH = (b.expense / maxVal) * h;
                      canvas.setFillColor(green);
                      canvas.drawRect(
                        cx - barW - 1,
                        padB,
                        barW,
                        math.max(1.0, incH),
                      );
                      canvas.fillPath();
                      canvas.setFillColor(red);
                      canvas.drawRect(cx + 1, padB, barW, math.max(1.0, expH));
                      canvas.fillPath();
                    }
                  },
                ),
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 4),
        pw.Padding(
          padding: const pw.EdgeInsets.only(left: 54),
          child: pw.Row(
            children: [
              for (final b in visible)
                pw.Expanded(
                  child: pw.Text(
                    b.label,
                    textAlign: pw.TextAlign.center,
                    style: const pw.TextStyle(
                      fontSize: 7.2,
                      color: PdfColors.grey700,
                    ),
                  ),
                ),
            ],
          ),
        ),
        pw.SizedBox(height: 6),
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
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Container(
              width: 50,
              height: 120,
              child: pw.Column(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    _fmtCompactRs(maxV),
                    style: const pw.TextStyle(
                      fontSize: 7.5,
                      color: PdfColors.grey700,
                    ),
                  ),
                  pw.Text(
                    _fmtCompactRs((maxV + minV) / 2),
                    style: const pw.TextStyle(
                      fontSize: 7.5,
                      color: PdfColors.grey700,
                    ),
                  ),
                  pw.Text(
                    _fmtCompactRs(minV),
                    style: const pw.TextStyle(
                      fontSize: 7.5,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(width: 6),
            pw.Expanded(
              child: pw.SizedBox(
                height: 120,
                child: pw.CustomPaint(
                  painter: (canvas, size) {
                    const padV = 8.0;
                    final h = size.y - padV * 2;
                    double yFor(double v) => padV + ((v - minV) / span) * h;
                    canvas.setStrokeColor(const PdfColor.fromInt(0xFFE3EAF2));
                    canvas.setLineWidth(0.5);
                    for (var g = 0; g <= 3; g++) {
                      final y = padV + h * g / 3;
                      canvas.drawLine(0, y, size.x, y);
                      canvas.strokePath();
                    }
                    final zeroY = yFor(0);
                    canvas.setStrokeColor(const PdfColor.fromInt(0xFF9FB0C4));
                    canvas.setLineWidth(0.8);
                    canvas.drawLine(0, zeroY, size.x, zeroY);
                    canvas.strokePath();

                    if (series.length >= 2) {
                      canvas.setFillColor(const PdfColor.fromInt(0xFFE9F1FA));
                      canvas.moveTo(0, zeroY);
                      for (var i = 0; i < series.length; i++) {
                        final x = size.x * i / (series.length - 1);
                        canvas.lineTo(x, yFor(series[i].cumulative));
                      }
                      canvas.lineTo(size.x, zeroY);
                      canvas.closePath();
                      canvas.fillPath();
                    }

                    canvas.setStrokeColor(lineColor);
                    canvas.setLineWidth(1.9);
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
                      canvas.setFillColor(
                        series[i].cumulative >= 0 ? green : red,
                      );
                      canvas.drawEllipse(x, y, 2.2, 2.2);
                      canvas.fillPath();
                    }
                  },
                ),
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 4),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Start: ${series.first.label} (${_fmtRs(series.first.cumulative)})',
              style: const pw.TextStyle(
                fontSize: 8.5,
                color: PdfColors.grey700,
              ),
            ),
            pw.Text(
              'Peak: ${_fmtRs(maxV)}',
              style: const pw.TextStyle(
                fontSize: 8.5,
                color: PdfColors.grey700,
              ),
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
    double totalExpense, {
    bool donut = true,
  }) {
    final top = slices.take(8).toList();
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.SizedBox(
          width: 130,
          height: 130,
          child: pw.Stack(
            alignment: pw.Alignment.center,
            children: [
              pw.CustomPaint(
                size: const PdfPoint(130, 130),
                painter: (canvas, size) {
                  final cx = size.x / 2;
                  final cy = size.y / 2;
                  final outerR = math.min(cx, cy) - 4;
                  final innerR = donut ? outerR * 0.56 : 0.0;
                  var startAngle = math.pi / 2;
                  for (var i = 0; i < top.length; i++) {
                    final sweep = totalExpense > 0
                        ? (top[i].amount / totalExpense) * 2 * math.pi
                        : 0.0;
                    if (sweep <= 0) continue;
                    canvas.setFillColor(
                      _pdfSliceColors[i % _pdfSliceColors.length],
                    );
                    const steps = 28;
                    final segSteps = math.max(
                      3,
                      (sweep / (2 * math.pi) * steps).ceil(),
                    );
                    canvas.moveTo(
                      cx + outerR * math.cos(startAngle),
                      cy + outerR * math.sin(startAngle),
                    );
                    for (var s = 1; s <= segSteps; s++) {
                      final a = startAngle - sweep * (s / segSteps);
                      canvas.lineTo(
                        cx + outerR * math.cos(a),
                        cy + outerR * math.sin(a),
                      );
                    }
                    if (donut) {
                      for (var s = segSteps; s >= 0; s--) {
                        final a = startAngle - sweep * (s / segSteps);
                        canvas.lineTo(
                          cx + innerR * math.cos(a),
                          cy + innerR * math.sin(a),
                        );
                      }
                    } else {
                      canvas.lineTo(cx, cy);
                    }
                    canvas.closePath();
                    canvas.fillPath();
                    if (top.length > 1) {
                      canvas.setStrokeColor(PdfColors.white);
                      canvas.setLineWidth(1.4);
                      canvas.moveTo(
                        cx + innerR * math.cos(startAngle),
                        cy + innerR * math.sin(startAngle),
                      );
                      canvas.lineTo(
                        cx + outerR * math.cos(startAngle),
                        cy + outerR * math.sin(startAngle),
                      );
                      canvas.strokePath();
                    }
                    startAngle -= sweep;
                  }
                },
              ),
              if (donut)
                pw.Column(
                  mainAxisSize: pw.MainAxisSize.min,
                  children: [
                    pw.Text(
                      'TOTAL OUT',
                      style: const pw.TextStyle(
                        fontSize: 6.5,
                        color: PdfColors.grey600,
                      ),
                    ),
                    pw.Text(
                      _fmtCompactRs(totalExpense),
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: const PdfColor.fromInt(0xFF193B66),
                      ),
                    ),
                    pw.Text(
                      '${slices.length} cat.',
                      style: const pw.TextStyle(
                        fontSize: 6.8,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
        pw.SizedBox(width: 16),
        pw.Expanded(
          child: pw.Column(
            children: [
              for (var i = 0; i < top.length; i++)
                () {
                  final s = top[i];
                  final avg = s.count > 0 ? s.amount / s.count : 0.0;
                  final sliceColor =
                      _pdfSliceColors[i % _pdfSliceColors.length];
                  return pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 5),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Row(
                          children: [
                            pw.Container(
                              width: 8,
                              height: 8,
                              color: sliceColor,
                            ),
                            pw.SizedBox(width: 6),
                            pw.Expanded(
                              child: pw.Text(
                                '${s.category} (${s.count}x, avg ${_fmtCompactRs(avg)})',
                                style: const pw.TextStyle(fontSize: 8.5),
                              ),
                            ),
                            pw.Text(
                              '${s.sharePercent.toStringAsFixed(1)}%  |  ${_fmtRs(s.amount)}',
                              style: pw.TextStyle(
                                fontSize: 8.5,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        pw.SizedBox(height: 2),
                        () {
                          final fillFlex = math.max(
                            1,
                            (s.sharePercent.clamp(0.0, 100.0) * 10).round(),
                          );
                          final restFlex = math.max(0, 1000 - fillFlex);
                          return pw.Row(
                            children: [
                              pw.Expanded(
                                flex: fillFlex,
                                child: pw.Container(
                                  height: 3.5,
                                  color: sliceColor,
                                ),
                              ),
                              if (restFlex > 0)
                                pw.Expanded(
                                  flex: restFlex,
                                  child: pw.Container(
                                    height: 3.5,
                                    color: const PdfColor.fromInt(0xFFEDF2F7),
                                  ),
                                ),
                            ],
                          );
                        }(),
                      ],
                    ),
                  );
                }(),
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
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Container(
              width: 30,
              height: 108,
              child: pw.Column(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    '$maxCount',
                    style: const pw.TextStyle(
                      fontSize: 7.5,
                      color: PdfColors.grey700,
                    ),
                  ),
                  pw.Text(
                    '${(maxCount / 2).round()}',
                    style: const pw.TextStyle(
                      fontSize: 7.5,
                      color: PdfColors.grey700,
                    ),
                  ),
                  pw.Text(
                    '0',
                    style: const pw.TextStyle(
                      fontSize: 7.5,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(width: 6),
            pw.Expanded(
              child: pw.SizedBox(
                height: 108,
                child: pw.CustomPaint(
                  painter: (canvas, size) {
                    const padB = 4.0;
                    final h = size.y - padB - 6;
                    canvas.setStrokeColor(const PdfColor.fromInt(0xFFE3EAF2));
                    canvas.setLineWidth(0.5);
                    for (var g = 0; g <= 2; g++) {
                      final y = padB + h * g / 2;
                      canvas.drawLine(0, y, size.x, y);
                      canvas.strokePath();
                    }
                    final slot = size.x / bins.length;
                    final barW = math.max(10.0, slot * 0.56);
                    for (var i = 0; i < bins.length; i++) {
                      final bh = (bins[i].count / maxCount) * h;
                      final cx = slot * i + slot / 2;
                      canvas.setFillColor(barColor);
                      canvas.drawRect(
                        cx - barW / 2,
                        padB,
                        barW,
                        math.max(1.0, bh),
                      );
                      canvas.fillPath();
                    }
                  },
                ),
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 4),
        pw.Padding(
          padding: const pw.EdgeInsets.only(left: 36),
          child: pw.Row(
            children: [
              for (final bin in bins)
                pw.Expanded(
                  child: pw.Column(
                    children: [
                      pw.Text(
                        '${bin.count}x',
                        style: pw.TextStyle(
                          fontSize: 8.2,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        bin.label,
                        textAlign: pw.TextAlign.center,
                        style: const pw.TextStyle(
                          fontSize: 7,
                          color: PdfColors.grey700,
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

  static pw.Widget _buildWeekdayBarWidget(
    List<WeekdaySpendBucket> days,
    PdfColor accent,
  ) {
    final maxExp = days.fold<double>(
      1.0,
      (m, d) => math.max(m, d.totalExpense),
    );
    return pw.Column(
      children: [
        pw.SizedBox(
          width: double.infinity,
          height: 82,
          child: pw.CustomPaint(
            painter: (canvas, size) {
              const padB = 4.0;
              final h = size.y - padB - 4;
              final slot = size.x / days.length;
              final barW = math.max(14.0, slot * 0.45);
              for (var i = 0; i < days.length; i++) {
                final bh = (days[i].totalExpense / maxExp) * h;
                final cx = slot * i + slot / 2;
                canvas.setFillColor(
                  i >= 5 ? const PdfColor.fromInt(0xFFF39C35) : accent,
                );
                canvas.drawRect(cx - barW / 2, padB, barW, math.max(1.0, bh));
                canvas.fillPath();
              }
            },
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Row(
          children: [
            for (final d in days)
              pw.Expanded(
                child: pw.Column(
                  children: [
                    pw.Text(
                      d.dayName,
                      style: pw.TextStyle(
                        fontSize: 8.5,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      '${_fmtCompactRs(d.totalExpense)} (${d.count})',
                      textAlign: pw.TextAlign.center,
                      style: const pw.TextStyle(
                        fontSize: 7.2,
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

StatementAnalysisReport _buildStatementAnalysisReportInBackground(
  ({ParsedStatementResult parsed, StatementAnalysisConfig config}) input,
) {
  return StatementAnalysisReport.fromParsed(
    input.parsed,
    config: input.config,
  );
}
