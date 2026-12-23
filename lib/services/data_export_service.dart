import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:mymoney/models/cas_holding.dart';
import 'package:mymoney/models/category_rule.dart';
import 'package:mymoney/models/finance_transaction.dart';
import 'package:mymoney/models/investment_transaction.dart';
import 'package:mymoney/models/lending_entry.dart';
import 'package:mymoney/models/refund_record.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

enum ExportFormat { pdf, xlsx, csv, json }

enum ExportSection {
  transactions,
  analysis,
  investments,
  refundStatus,
  duplicates,
  lendingLedger,
  tagsAndRules,
}

class ExportDataBundle {
  final DateTime startDate;
  final DateTime endDate;
  final Set<ExportSection> sections;
  final String currencySymbol;
  final List<FinanceTransaction> transactions;
  final List<InvestmentTransaction> investments;
  final List<CasHolding> casHoldings;
  final List<RefundRecord> refunds;
  final List<LendingEntry> lendingEntries;
  final List<CategoryRule> rules;

  const ExportDataBundle({
    required this.startDate,
    required this.endDate,
    required this.sections,
    this.currencySymbol = '₹',
    this.transactions = const [],
    this.investments = const [],
    this.casHoldings = const [],
    this.refunds = const [],
    this.lendingEntries = const [],
    this.rules = const [],
  });

  List<FinanceTransaction> get filteredTransactions => transactions
      .where(
        (t) =>
            !t.date.isBefore(startDate) &&
            !t.date.isAfter(endDate.add(const Duration(days: 1))),
      )
      .toList();

  /// Identifies duplicate transactions by same day, amount, and normalized title.
  List<FinanceTransaction> get duplicateTransactions {
    final seen = <String, int>{};
    for (final tx in filteredTransactions) {
      final key =
          '${tx.date.year}-${tx.date.month}-${tx.date.day}|${tx.amount.toStringAsFixed(2)}|${tx.title.toLowerCase().trim()}';
      seen[key] = (seen[key] ?? 0) + 1;
    }
    return filteredTransactions.where((tx) {
      final key =
          '${tx.date.year}-${tx.date.month}-${tx.date.day}|${tx.amount.toStringAsFixed(2)}|${tx.title.toLowerCase().trim()}';
      return (seen[key] ?? 0) > 1;
    }).toList();
  }
}

class DataExportService {
  const DataExportService._();

  static Future<Uint8List> export({
    required ExportDataBundle bundle,
    required ExportFormat format,
  }) async {
    return switch (format) {
      ExportFormat.json => Uint8List.fromList(utf8.encode(buildJson(bundle))),
      ExportFormat.csv => Uint8List.fromList(utf8.encode(buildCsv(bundle))),
      ExportFormat.xlsx => buildExcel(bundle),
      ExportFormat.pdf => await buildPdf(bundle),
    };
  }

  static String buildJson(ExportDataBundle bundle) {
    final txs = bundle.filteredTransactions;
    final payload = <String, dynamic>{
      'generated_at': DateTime.now().toIso8601String(),
      'range': {
        'start': bundle.startDate.toIso8601String(),
        'end': bundle.endDate.toIso8601String(),
      },
      if (bundle.sections.contains(ExportSection.transactions))
        'transactions': txs
            .map(
              (t) => {
                'id': t.id,
                'date': t.date.toIso8601String(),
                'title': t.title,
                'category': t.category,
                'type': t.isIncome ? 'income' : 'expense',
                'amount': t.amount,
                'payment_method': t.paymentMethod,
                'tags': t.tags,
              },
            )
            .toList(),
      if (bundle.sections.contains(ExportSection.analysis))
        'analysis': _categoryTotals(txs),
      if (bundle.sections.contains(ExportSection.investments))
        'investments': {
          'ledger': bundle.investments
              .map(
                (i) => {
                  'asset': i.assetName,
                  'type': i.assetType,
                  'action': i.transactionType,
                  'qty': i.quantity,
                  'total': i.totalAmount,
                  'date': i.date.toIso8601String(),
                },
              )
              .toList(),
          'cas_holdings': bundle.casHoldings
              .map(
                (c) => {
                  'folio': c.folio,
                  'scheme': c.schemeName,
                  'units': c.units,
                  'nav': c.nav,
                  'invested': c.investedValue,
                  'current': c.currentValue,
                },
              )
              .toList(),
        },
      if (bundle.sections.contains(ExportSection.refundStatus))
        'refunds': bundle.refunds
            .map(
              (r) => {
                'source': r.source,
                'amount': r.expectedAmount,
                'status': r.status,
                'blocked_date': r.blockedDate.toIso8601String(),
              },
            )
            .toList(),
      if (bundle.sections.contains(ExportSection.duplicates))
        'duplicates': bundle.duplicateTransactions
            .map(
              (t) => {
                'date': t.date.toIso8601String(),
                'title': t.title,
                'amount': t.amount,
              },
            )
            .toList(),
      if (bundle.sections.contains(ExportSection.lendingLedger))
        'lending_ledger': bundle.lendingEntries
            .map(
              (l) => {
                'counterparty': l.counterparty,
                'direction': l.direction.name,
                'principal': l.principalAmount,
                'interest_rate': l.interestRate,
                'remaining': l.remainingBalance(),
                'due_date': l.dueDate?.toIso8601String(),
                'settled': l.isSettled,
              },
            )
            .toList(),
      if (bundle.sections.contains(ExportSection.tagsAndRules))
        'rules': bundle.rules
            .map(
              (r) => {
                'pattern': r.pattern,
                'match_type': r.matchType.name,
                'category': r.category,
                'tags': r.tags,
              },
            )
            .toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  static String buildCsv(ExportDataBundle bundle) {
    final buf = StringBuffer();
    String esc(Object? v) {
      final s = (v ?? '').toString().replaceAll('"', '""');
      return '"$s"';
    }

    if (bundle.sections.contains(ExportSection.transactions)) {
      buf.writeln('# TRANSACTIONS');
      buf.writeln('Date,Title,Category,Type,Amount,Payment Method,Tags');
      for (final t in bundle.filteredTransactions) {
        buf.writeln(
          [
            esc(t.date.toIso8601String().split('T').first),
            esc(t.title),
            esc(t.category),
            esc(t.isIncome ? 'Income' : 'Expense'),
            t.amount.toStringAsFixed(2),
            esc(t.paymentMethod),
            esc(t.tags ?? ''),
          ].join(','),
        );
      }
      buf.writeln();
    }
    if (bundle.sections.contains(ExportSection.analysis)) {
      buf.writeln('# CATEGORY BREAKDOWN');
      buf.writeln('Category,Total Expense');
      for (final e in _categoryTotals(bundle.filteredTransactions).entries) {
        buf.writeln('${esc(e.key)},${e.value.toStringAsFixed(2)}');
      }
      buf.writeln();
    }
    if (bundle.sections.contains(ExportSection.lendingLedger)) {
      buf.writeln('# LENT / BORROWED');
      buf.writeln('Counterparty,Direction,Principal,Remaining,Due Date,Status');
      for (final l in bundle.lendingEntries) {
        buf.writeln(
          [
            esc(l.counterparty),
            esc(l.direction.name.toUpperCase()),
            l.principalAmount.toStringAsFixed(2),
            l.remainingBalance().toStringAsFixed(2),
            esc(l.dueDate?.toIso8601String().split('T').first ?? ''),
            esc(l.isSettled ? 'Settled' : 'Active'),
          ].join(','),
        );
      }
      buf.writeln();
    }
    return buf.toString();
  }

  static Uint8List buildExcel(ExportDataBundle bundle) {
    final excel = Excel.createExcel();
    final defaultSheet = excel.getDefaultSheet();
    if (bundle.sections.contains(ExportSection.transactions)) {
      final sheet = excel['Transactions'];
      sheet.appendRow([
        TextCellValue('Date'),
        TextCellValue('Title'),
        TextCellValue('Category'),
        TextCellValue('Type'),
        TextCellValue('Amount'),
        TextCellValue('Method'),
        TextCellValue('Tags'),
      ]);
      for (final t in bundle.filteredTransactions) {
        sheet.appendRow([
          TextCellValue(t.date.toIso8601String().split('T').first),
          TextCellValue(t.title),
          TextCellValue(t.category),
          TextCellValue(t.isIncome ? 'Income' : 'Expense'),
          DoubleCellValue(t.amount),
          TextCellValue(t.paymentMethod),
          TextCellValue(t.tags ?? ''),
        ]);
      }
    }
    if (bundle.sections.contains(ExportSection.analysis)) {
      final sheet = excel['Analysis'];
      sheet.appendRow([TextCellValue('Category'), TextCellValue('Amount')]);
      for (final e in _categoryTotals(bundle.filteredTransactions).entries) {
        sheet.appendRow([TextCellValue(e.key), DoubleCellValue(e.value)]);
      }
    }
    if (bundle.sections.contains(ExportSection.lendingLedger)) {
      final sheet = excel['Lending'];
      sheet.appendRow([
        TextCellValue('Person'),
        TextCellValue('Direction'),
        TextCellValue('Principal'),
        TextCellValue('Remaining'),
        TextCellValue('Status'),
      ]);
      for (final l in bundle.lendingEntries) {
        sheet.appendRow([
          TextCellValue(l.counterparty),
          TextCellValue(l.direction.name.toUpperCase()),
          DoubleCellValue(l.principalAmount),
          DoubleCellValue(l.remainingBalance()),
          TextCellValue(l.isSettled ? 'Settled' : 'Active'),
        ]);
      }
    }
    if (bundle.sections.contains(ExportSection.investments)) {
      final sheet = excel['Investments'];
      sheet.appendRow([
        TextCellValue('Asset'),
        TextCellValue('Type'),
        TextCellValue('Action'),
        TextCellValue('Qty'),
        TextCellValue('Total'),
      ]);
      for (final i in bundle.investments) {
        sheet.appendRow([
          TextCellValue(i.assetName),
          TextCellValue(i.assetType),
          TextCellValue(i.transactionType),
          DoubleCellValue(i.quantity),
          DoubleCellValue(i.totalAmount),
        ]);
      }
    }
    if (defaultSheet != null && excel.sheets.length > 1) {
      excel.delete(defaultSheet);
    }
    return Uint8List.fromList(excel.encode() ?? const []);
  }

  static Future<Uint8List> buildPdf(ExportDataBundle bundle) async {
    final doc = pw.Document();
    final txs = bundle.filteredTransactions;
    final income = txs
        .where((t) => t.isIncome)
        .fold<double>(0, (s, t) => s + t.amount);
    final expense = txs
        .where((t) => !t.isIncome)
        .fold<double>(0, (s, t) => s + t.amount);
    final categories = _categoryTotals(txs);
    final maxCat = categories.values.fold<double>(
      1,
      (m, v) => v > m ? v : m,
    );

    final emerald = PdfColor.fromHex('#064635');
    final emeraldLight = PdfColor.fromHex('#E6F4EF');

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (ctx) => [
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: emerald,
              borderRadius: pw.BorderRadius.circular(10),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'MyMoney Financial Report',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      '${bundle.startDate.toIso8601String().split('T').first}  to  ${bundle.endDate.toIso8601String().split('T').first}',
                      style: const pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
                pw.Text(
                  'INR',
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          if (bundle.sections.contains(ExportSection.analysis)) ...[
            pw.Text(
              'Summary & Category Analysis',
              style: pw.TextStyle(
                fontSize: 14,
                fontWeight: pw.FontWeight.bold,
                color: emerald,
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Row(
              children: [
                pw.Expanded(
                  child: _pdfKpi('Income', 'Rs ${income.toStringAsFixed(0)}', emeraldLight),
                ),
                pw.SizedBox(width: 8),
                pw.Expanded(
                  child: _pdfKpi('Expense', 'Rs ${expense.toStringAsFixed(0)}', PdfColors.red50),
                ),
                pw.SizedBox(width: 8),
                pw.Expanded(
                  child: _pdfKpi('Net', 'Rs ${(income - expense).toStringAsFixed(0)}', PdfColors.grey100),
                ),
              ],
            ),
            pw.SizedBox(height: 12),
            // Embedded bar chart for category spending
            for (final entry in categories.entries.take(10))
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 6),
                child: pw.Row(
                  children: [
                    pw.SizedBox(
                      width: 90,
                      child: pw.Text(entry.key, style: const pw.TextStyle(fontSize: 9)),
                    ),
                    pw.Expanded(
                      child: pw.Stack(
                        children: [
                          pw.Container(
                            height: 12,
                            decoration: pw.BoxDecoration(
                              color: PdfColors.grey200,
                              borderRadius: pw.BorderRadius.circular(3),
                            ),
                          ),
                          pw.Container(
                            height: 12,
                            width: 240 * (entry.value / maxCat).clamp(0.02, 1.0),
                            decoration: pw.BoxDecoration(
                              color: emerald,
                              borderRadius: pw.BorderRadius.circular(3),
                            ),
                          ),
                        ],
                      ),
                    ),
                    pw.SizedBox(width: 8),
                    pw.SizedBox(
                      width: 64,
                      child: pw.Text(
                        'Rs ${entry.value.toStringAsFixed(0)}',
                        textAlign: pw.TextAlign.right,
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ),
                  ],
                ),
              ),
            pw.SizedBox(height: 14),
          ],
          if (bundle.sections.contains(ExportSection.transactions)) ...[
            pw.Text(
              'Transactions (${txs.length})',
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
                color: emerald,
              ),
            ),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 9,
                color: PdfColors.white,
              ),
              headerDecoration: pw.BoxDecoration(color: emerald),
              cellStyle: const pw.TextStyle(fontSize: 8),
              headers: ['Date', 'Title', 'Category', 'Type', 'Amount'],
              data: txs
                  .take(150)
                  .map(
                    (t) => [
                      t.date.toIso8601String().split('T').first,
                      t.title,
                      t.category,
                      t.isIncome ? 'IN' : 'OUT',
                      'Rs ${t.amount.toStringAsFixed(0)}',
                    ],
                  )
                  .toList(),
            ),
            pw.SizedBox(height: 14),
          ],
          if (bundle.sections.contains(ExportSection.lendingLedger) &&
              bundle.lendingEntries.isNotEmpty) ...[
            pw.Text(
              'Lent / Borrowed Ledger (Separate from Total Balance)',
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
                color: emerald,
              ),
            ),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 9,
                color: PdfColors.white,
              ),
              headerDecoration: pw.BoxDecoration(color: emerald),
              cellStyle: const pw.TextStyle(fontSize: 8),
              headers: ['Person', 'Type', 'Principal', 'Remaining', 'Status'],
              data: bundle.lendingEntries
                  .map(
                    (l) => [
                      l.counterparty,
                      l.direction.name.toUpperCase(),
                      'Rs ${l.principalAmount.toStringAsFixed(0)}',
                      'Rs ${l.remainingBalance().toStringAsFixed(0)}',
                      l.isSettled ? 'Settled' : 'Active',
                    ],
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
    return doc.save();
  }

  static pw.Widget _pdfKpi(String label, String value, PdfColor bg) =>
      pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          color: bg,
          borderRadius: pw.BorderRadius.circular(6),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label, style: const pw.TextStyle(fontSize: 9)),
            pw.SizedBox(height: 3),
            pw.Text(
              value,
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
            ),
          ],
        ),
      );

  static Map<String, double> _categoryTotals(List<FinanceTransaction> txs) {
    final map = <String, double>{};
    for (final t in txs) {
      if (t.isIncome) continue;
      map[t.category] = (map[t.category] ?? 0) + t.amount;
    }
    final sorted = map.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return {for (final e in sorted) e.key: e.value};
  }
}
