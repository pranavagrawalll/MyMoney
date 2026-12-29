import 'dart:convert';
import 'dart:typed_data';

import 'package:mymoney/services/bank_statement_parser_service.dart';
import 'package:mymoney/services/statement_analysis_service.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class CaCategorySummary {
  final String category;
  final double totalDebit;
  final double totalCredit;
  final int count;

  const CaCategorySummary({
    required this.category,
    required this.totalDebit,
    required this.totalCredit,
    required this.count,
  });

  double get net => totalCredit - totalDebit;
}

class CaLedgerEntry {
  final DateTime date;
  final String title;
  final String narration;
  final String category;
  final String flag; // Normal | Transfer | Investment | Emergency
  final double debit;
  final double credit;
  final double runningBalance;

  const CaLedgerEntry({
    required this.date,
    required this.title,
    required this.narration,
    required this.category,
    required this.flag,
    required this.debit,
    required this.credit,
    required this.runningBalance,
  });
}

/// Structured CA-style accounting & review report generated from an imported
/// or analyzed bank/UPI statement.
class CaStatementReport {
  static const String disclaimer =
      'Disclaimer: This CA-style detailed report is automatically generated from imported statement data for accounting and review convenience only. Verify all figures, classifications, and tax treatments against official bank statements and a qualified Chartered Accountant (CA).';

  final String fileName;
  final String fileType;
  final DateTime generatedAt;
  final DateTime? startDate;
  final DateTime? endDate;
  final double? openingBalance;
  final double? closingBalance;
  final int transactionCount;
  final int creditCount;
  final int debitCount;
  final double totalCredits;
  final double totalDebits;
  final double netCashflow;
  final double transferVolume;
  final double investmentOutflow;
  final double emergencyOutflow;
  final List<CaCategorySummary> categorySummaries;
  final List<MerchantSummaryRow> topMerchants;
  final List<CaLedgerEntry> ledgerEntries;

  const CaStatementReport({
    required this.fileName,
    required this.fileType,
    required this.generatedAt,
    required this.startDate,
    required this.endDate,
    this.openingBalance,
    this.closingBalance,
    required this.transactionCount,
    required this.creditCount,
    required this.debitCount,
    required this.totalCredits,
    required this.totalDebits,
    required this.netCashflow,
    required this.transferVolume,
    required this.investmentOutflow,
    required this.emergencyOutflow,
    required this.categorySummaries,
    required this.topMerchants,
    required this.ledgerEntries,
  });

  factory CaStatementReport.fromParsed(
    ParsedStatementResult parsed, {
    double? openingBalance,
    DateTime? generatedAt,
  }) {
    final sorted = [...parsed.transactions]
      ..sort((a, b) => a.date.compareTo(b.date));

    var credits = 0.0;
    var debits = 0.0;
    var creditCount = 0;
    var debitCount = 0;
    var transferVolume = 0.0;
    var investmentOutflow = 0.0;
    var emergencyOutflow = 0.0;
    var running = openingBalance ?? 0.0;

    final catMap =
        <String, ({double debit, double credit, int count})>{};
    final merchantMap =
        <String, ({String cat, int count, double total, bool isIncome})>{};
    final ledger = <CaLedgerEntry>[];

    for (final tx in sorted) {
      final debit = tx.isIncome ? 0.0 : tx.amount;
      final credit = tx.isIncome ? tx.amount : 0.0;
      running += credit - debit;

      if (tx.isIncome) {
        credits += tx.amount;
        creditCount++;
      } else {
        debits += tx.amount;
        debitCount++;
      }

      final flag = _classifyFlag(tx);
      if (flag == 'Transfer') {
        transferVolume += tx.amount;
      } else if (flag == 'Investment' && !tx.isIncome) {
        investmentOutflow += tx.amount;
      } else if (flag == 'Emergency' && !tx.isIncome) {
        emergencyOutflow += tx.amount;
      }

      final prevCat = catMap[tx.category] ?? (debit: 0.0, credit: 0.0, count: 0);
      catMap[tx.category] = (
        debit: prevCat.debit + debit,
        credit: prevCat.credit + credit,
        count: prevCat.count + 1,
      );

      final mKey = '${tx.title.toLowerCase()}|${tx.isIncome ? "c" : "d"}';
      final prevM = merchantMap[mKey];
      merchantMap[mKey] = (
        cat: prevM?.cat ?? tx.category,
        count: (prevM?.count ?? 0) + 1,
        total: (prevM?.total ?? 0.0) + tx.amount,
        isIncome: tx.isIncome,
      );

      ledger.add(
        CaLedgerEntry(
          date: tx.date,
          title: tx.title,
          narration: tx.rawDescription,
          category: tx.category,
          flag: flag,
          debit: debit,
          credit: credit,
          runningBalance: double.parse(running.toStringAsFixed(2)),
        ),
      );
    }

    final categories = catMap.entries
        .map(
          (e) => CaCategorySummary(
            category: e.key,
            totalDebit: double.parse(e.value.debit.toStringAsFixed(2)),
            totalCredit: double.parse(e.value.credit.toStringAsFixed(2)),
            count: e.value.count,
          ),
        )
        .toList()
      ..sort(
        (a, b) => (b.totalDebit + b.totalCredit).compareTo(
          a.totalDebit + a.totalCredit,
        ),
      );

    final merchants = merchantMap.entries
        .map(
          (e) => MerchantSummaryRow(
            merchant: sorted
                .firstWhere(
                  (t) =>
                      '${t.title.toLowerCase()}|${t.isIncome ? "c" : "d"}' ==
                      e.key,
                )
                .title,
            category: e.value.cat,
            count: e.value.count,
            totalAmount: double.parse(e.value.total.toStringAsFixed(2)),
            isIncome: e.value.isIncome,
          ),
        )
        .toList()
      ..sort((a, b) => b.totalAmount.compareTo(a.totalAmount));

    return CaStatementReport(
      fileName: parsed.fileName,
      fileType: parsed.fileType,
      generatedAt: generatedAt ?? DateTime.now(),
      startDate: sorted.isEmpty ? null : sorted.first.date,
      endDate: sorted.isEmpty ? null : sorted.last.date,
      openingBalance: openingBalance,
      closingBalance: openingBalance == null
          ? null
          : double.parse((openingBalance + credits - debits).toStringAsFixed(2)),
      transactionCount: sorted.length,
      creditCount: creditCount,
      debitCount: debitCount,
      totalCredits: double.parse(credits.toStringAsFixed(2)),
      totalDebits: double.parse(debits.toStringAsFixed(2)),
      netCashflow: double.parse((credits - debits).toStringAsFixed(2)),
      transferVolume: double.parse(transferVolume.toStringAsFixed(2)),
      investmentOutflow: double.parse(investmentOutflow.toStringAsFixed(2)),
      emergencyOutflow: double.parse(emergencyOutflow.toStringAsFixed(2)),
      categorySummaries: categories,
      topMerchants: merchants.take(25).toList(),
      ledgerEntries: ledger,
    );
  }

  static String _classifyFlag(ParsedStatementTransaction tx) {
    final combined = '${tx.category} ${tx.rawDescription}'.toLowerCase();
    if (tx.category.toLowerCase() == 'transfer' ||
        RegExp(r'\bself\s*transfer\b').hasMatch(combined)) {
      return 'Transfer';
    }
    if (tx.category.toLowerCase() == 'investment' ||
        RegExp(r'\b(sip|mutual fund|zerodha|groww|upstox|nse|bse|sgb|ppf|nps)\b')
            .hasMatch(combined)) {
      return 'Investment';
    }
    if (RegExp(r'\b(emergency|icu|ambulance|urgent medical)\b')
        .hasMatch(combined)) {
      return 'Emergency';
    }
    return 'Normal';
  }
}

class CaStatementReportExporter {
  const CaStatementReportExporter._();

  static String _fmtDate(DateTime? d) {
    if (d == null) return 'N/A';
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  static String _fmtAmount(double v) => v.toStringAsFixed(2);

  static String _csvCell(String raw) {
    if (raw.contains(',') || raw.contains('"') || raw.contains('\n')) {
      return '"${raw.replaceAll('"', '""')}"';
    }
    return raw;
  }

  static String buildCsv(CaStatementReport report) {
    final buf = StringBuffer();
    buf.writeln('MyMoney CA-Style Detailed Statement Report');
    buf.writeln('Source File,${_csvCell(report.fileName)}');
    buf.writeln('File Type,${_csvCell(report.fileType.toUpperCase())}');
    buf.writeln(
      'Statement Period,${_fmtDate(report.startDate)} to ${_fmtDate(report.endDate)}',
    );
    buf.writeln('Generated At,${report.generatedAt.toIso8601String()}');
    buf.writeln('Total Credits (INR),${_fmtAmount(report.totalCredits)}');
    buf.writeln('Total Debits (INR),${_fmtAmount(report.totalDebits)}');
    buf.writeln('Net Cashflow (INR),${_fmtAmount(report.netCashflow)}');
    buf.writeln('Transaction Count,${report.transactionCount}');
    buf.writeln();
    buf.writeln('CATEGORY SUMMARY');
    buf.writeln('Category,Transactions,Debits (INR),Credits (INR),Net (INR)');
    for (final c in report.categorySummaries) {
      buf.writeln(
        '${_csvCell(c.category)},${c.count},${_fmtAmount(c.totalDebit)},${_fmtAmount(c.totalCredit)},${_fmtAmount(c.net)}',
      );
    }
    buf.writeln();
    buf.writeln('CHRONOLOGICAL LEDGER');
    buf.writeln(
      'Date,Narration / Particulars,Category,Flag,Debit (INR),Credit (INR),Running Computed Balance (INR)',
    );
    for (final row in report.ledgerEntries) {
      buf.writeln(
        '${_fmtDate(row.date)},${_csvCell(row.narration)},${_csvCell(row.category)},${row.flag},${_fmtAmount(row.debit)},${_fmtAmount(row.credit)},${_fmtAmount(row.runningBalance)}',
      );
    }
    buf.writeln();
    buf.writeln(_csvCell(CaStatementReport.disclaimer));
    return buf.toString();
  }

  static String buildText(CaStatementReport report) {
    final buf = StringBuffer();
    buf.writeln('==============================================================');
    buf.writeln('           MYMONEY — CA-STYLE DETAILED STATEMENT REPORT       ');
    buf.writeln('==============================================================');
    buf.writeln('Source File      : ${report.fileName} (${report.fileType.toUpperCase()})');
    buf.writeln('Statement Period : ${_fmtDate(report.startDate)} to ${_fmtDate(report.endDate)}');
    buf.writeln('Generated At     : ${report.generatedAt.toLocal()}');
    if (report.openingBalance != null) {
      buf.writeln('Opening Balance  : INR ${_fmtAmount(report.openingBalance!)}');
    }
    if (report.closingBalance != null) {
      buf.writeln('Closing Balance  : INR ${_fmtAmount(report.closingBalance!)}');
    }
    buf.writeln('--------------------------------------------------------------');
    buf.writeln('EXECUTIVE SUMMARY & CASHFLOW RECONCILIATION');
    buf.writeln('Total Credits    : INR ${_fmtAmount(report.totalCredits)} (${report.creditCount} txns)');
    buf.writeln('Total Debits     : INR ${_fmtAmount(report.totalDebits)} (${report.debitCount} txns)');
    buf.writeln('Net Cashflow     : INR ${_fmtAmount(report.netCashflow)}');
    buf.writeln('Flagged Transfer : INR ${_fmtAmount(report.transferVolume)}');
    buf.writeln('Flagged Invest.  : INR ${_fmtAmount(report.investmentOutflow)}');
    buf.writeln('Flagged Emerg.   : INR ${_fmtAmount(report.emergencyOutflow)}');
    buf.writeln('Reconciliation   : Credits - Debits = INR ${_fmtAmount(report.totalCredits - report.totalDebits)}');
    buf.writeln('--------------------------------------------------------------');
    buf.writeln('CATEGORY SUMMARY');
    for (final c in report.categorySummaries) {
      buf.writeln(
        '${c.category.padRight(18)} | Txns: ${c.count.toString().padLeft(3)} | Dr: ${_fmtAmount(c.totalDebit).padLeft(10)} | Cr: ${_fmtAmount(c.totalCredit).padLeft(10)}',
      );
    }
    buf.writeln('--------------------------------------------------------------');
    buf.writeln('CHRONOLOGICAL LEDGER');
    for (final row in report.ledgerEntries) {
      buf.writeln(
        '${_fmtDate(row.date)} | ${row.category.padRight(13)} | ${row.flag.padRight(10)} | Dr ${_fmtAmount(row.debit).padLeft(9)} | Cr ${_fmtAmount(row.credit).padLeft(9)} | Bal ${_fmtAmount(row.runningBalance).padLeft(10)} | ${row.title}',
      );
    }
    buf.writeln('--------------------------------------------------------------');
    buf.writeln(CaStatementReport.disclaimer);
    return buf.toString();
  }

  static String buildJson(CaStatementReport report) {
    return const JsonEncoder.withIndent('  ').convert({
      'reportType': 'ca_style_detailed_statement_report',
      'fileName': report.fileName,
      'fileType': report.fileType,
      'generatedAt': report.generatedAt.toIso8601String(),
      'statementPeriod': {
        'start': report.startDate?.toIso8601String(),
        'end': report.endDate?.toIso8601String(),
      },
      'openingBalance': report.openingBalance,
      'closingBalance': report.closingBalance,
      'reconciliation': {
        'transactionCount': report.transactionCount,
        'creditCount': report.creditCount,
        'debitCount': report.debitCount,
        'totalCredits': report.totalCredits,
        'totalDebits': report.totalDebits,
        'netCashflow': report.netCashflow,
        'transferVolume': report.transferVolume,
        'investmentOutflow': report.investmentOutflow,
        'emergencyOutflow': report.emergencyOutflow,
      },
      'categorySummaries': report.categorySummaries
          .map(
            (c) => {
              'category': c.category,
              'count': c.count,
              'totalDebit': c.totalDebit,
              'totalCredit': c.totalCredit,
              'net': c.net,
            },
          )
          .toList(),
      'topMerchants': report.topMerchants
          .map(
            (m) => {
              'merchant': m.merchant,
              'category': m.category,
              'count': m.count,
              'totalAmount': m.totalAmount,
              'isIncome': m.isIncome,
            },
          )
          .toList(),
      'ledgerEntries': report.ledgerEntries
          .map(
            (r) => {
              'date': r.date.toIso8601String(),
              'title': r.title,
              'narration': r.narration,
              'category': r.category,
              'flag': r.flag,
              'debit': r.debit,
              'credit': r.credit,
              'runningBalance': r.runningBalance,
            },
          )
          .toList(),
      'disclaimer': CaStatementReport.disclaimer,
    });
  }

  static Future<Uint8List> buildPdf(CaStatementReport report) async {
    final doc = pw.Document();
    const headerBg = PdfColor.fromInt(0xFF193B66);
    const zebraBg = PdfColor.fromInt(0xFFF4F6FA);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: headerBg,
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'MyMoney — CA-Style Detailed Statement Report',
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 15,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'Source: ${report.fileName} (${report.fileType.toUpperCase()})  |  Period: ${_fmtDate(report.startDate)} - ${_fmtDate(report.endDate)}',
                  style: const pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 9,
                  ),
                ),
                pw.Text(
                  'Generated: ${_fmtDate(report.generatedAt)}  |  Transactions: ${report.transactionCount}',
                  style: const pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 8.5,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 12),
          pw.Text(
            'Executive Summary & Cashflow Reconciliation',
            style: pw.TextStyle(fontSize: 11.5, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: const ['Metric', 'Amount (INR)', 'Notes'],
            headerStyle: pw.TextStyle(
              color: PdfColors.white,
              fontSize: 8.5,
              fontWeight: pw.FontWeight.bold,
            ),
            headerDecoration: const pw.BoxDecoration(color: headerBg),
            cellStyle: const pw.TextStyle(fontSize: 8.5),
            data: [
              ['Total Credits / Inflows', _fmtAmount(report.totalCredits), '${report.creditCount} credit row(s)'],
              ['Total Debits / Outflows', _fmtAmount(report.totalDebits), '${report.debitCount} debit row(s)'],
              ['Net Cashflow (Credits - Debits)', _fmtAmount(report.netCashflow), report.netCashflow >= 0 ? 'Net surplus' : 'Net deficit'],
              ['Flagged Transfers', _fmtAmount(report.transferVolume), 'Review for non-income/non-expense contra'],
              ['Flagged Investments', _fmtAmount(report.investmentOutflow), 'Principal outflow (not savings)'],
              ['Flagged Emergency Items', _fmtAmount(report.emergencyOutflow), 'Excluded from standard budget limits'],
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Text(
            'Category-Wise Summary',
            style: pw.TextStyle(fontSize: 11.5, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: const ['Category', 'Count', 'Debit (INR)', 'Credit (INR)', 'Net (INR)'],
            headerStyle: pw.TextStyle(
              color: PdfColors.white,
              fontSize: 8.5,
              fontWeight: pw.FontWeight.bold,
            ),
            headerDecoration: const pw.BoxDecoration(color: headerBg),
            cellStyle: const pw.TextStyle(fontSize: 8),
            oddRowDecoration: const pw.BoxDecoration(color: zebraBg),
            data: report.categorySummaries
                .map(
                  (c) => [
                    c.category,
                    '${c.count}',
                    _fmtAmount(c.totalDebit),
                    _fmtAmount(c.totalCredit),
                    _fmtAmount(c.net),
                  ],
                )
                .toList(),
          ),
          pw.SizedBox(height: 12),
          pw.Text(
            'Chronological Ledger (${report.ledgerEntries.length} rows)',
            style: pw.TextStyle(fontSize: 11.5, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: const ['Date', 'Particulars', 'Category', 'Flag', 'Debit', 'Credit', 'Balance'],
            headerStyle: pw.TextStyle(
              color: PdfColors.white,
              fontSize: 7.5,
              fontWeight: pw.FontWeight.bold,
            ),
            headerDecoration: const pw.BoxDecoration(color: headerBg),
            cellStyle: const pw.TextStyle(fontSize: 7),
            oddRowDecoration: const pw.BoxDecoration(color: zebraBg),
            columnWidths: const {
              0: pw.FlexColumnWidth(1.3),
              1: pw.FlexColumnWidth(2.8),
              2: pw.FlexColumnWidth(1.3),
              3: pw.FlexColumnWidth(1.1),
              4: pw.FlexColumnWidth(1.2),
              5: pw.FlexColumnWidth(1.2),
              6: pw.FlexColumnWidth(1.3),
            },
            data: report.ledgerEntries
                .map(
                  (r) => [
                    _fmtDate(r.date),
                    r.title,
                    r.category,
                    r.flag,
                    r.debit > 0 ? _fmtAmount(r.debit) : '-',
                    r.credit > 0 ? _fmtAmount(r.credit) : '-',
                    _fmtAmount(r.runningBalance),
                  ],
                )
                .toList(),
          ),
          pw.SizedBox(height: 14),
          pw.Container(
            padding: const pw.EdgeInsets.all(8),
            decoration: pw.BoxDecoration(
              color: zebraBg,
              border: pw.Border.all(color: PdfColors.grey400),
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Text(
              CaStatementReport.disclaimer,
              style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey800),
            ),
          ),
        ],
      ),
    );

    return Uint8List.fromList(await doc.save());
  }
}
