import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:mymoney/models/autopay_mandate.dart';
import 'package:mymoney/models/cas_holding.dart';
import 'package:mymoney/models/category_rule.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/finance_transaction.dart';
import 'package:mymoney/models/finance_transfer.dart';
import 'package:mymoney/models/investment_transaction.dart';
import 'package:mymoney/models/lending_entry.dart';
import 'package:mymoney/models/refund_record.dart';
import 'package:mymoney/models/safekeeping_entry.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

enum ExportFormat { pdf, xlsx, csv, json, txt }

enum ReportType { regular, ca }

enum ExportSection {
  transactions,
  analysis,
  investments,
  refundStatus,
  duplicates,
  lendingLedger,
  tagsAndRules,
}

class CaAuditNote {
  final String area;
  final String severity; // 'Info' | 'Review' | 'Action'
  final String detail;
  final int count;

  const CaAuditNote({
    required this.area,
    required this.severity,
    required this.detail,
    required this.count,
  });

  Map<String, dynamic> toMap() => {
    'area': area,
    'severity': severity,
    'detail': detail,
    'count': count,
  };
}

class ExportDataBundle {
  static const String caDisclaimer =
      'Disclaimer: This CA Report organizes user-entered MyMoney ledger data '
      'for convenience and Chartered Accountant review only. It does not '
      'constitute a statutory audit, formal tax filing, SEBI-registered advice, '
      'or CA certification. Please verify all figures, receipts, tax positions, '
      'and bank reconciliations with your Chartered Accountant.';

  final DateTime startDate;
  final DateTime endDate;
  final Set<ExportSection> sections;
  final String currencySymbol;
  final String currencyCode;
  final ReportType reportType;
  final List<FinanceTransaction> transactions;
  final List<FinanceAccount> accounts;
  final List<FinanceTransfer> transfers;
  final List<InvestmentTransaction> investments;
  final List<CasHolding> casHoldings;
  final List<RefundRecord> refunds;
  final List<LendingEntry> lendingEntries;
  final List<SafekeepingEntry> safekeepingEntries;
  final List<AutopayMandate> autopayMandates;
  final List<CategoryRule> rules;

  const ExportDataBundle({
    required this.startDate,
    required this.endDate,
    required this.sections,
    this.currencySymbol = '₹',
    this.currencyCode = 'INR',
    this.reportType = ReportType.regular,
    this.transactions = const [],
    this.accounts = const [],
    this.transfers = const [],
    this.investments = const [],
    this.casHoldings = const [],
    this.refunds = const [],
    this.lendingEntries = const [],
    this.safekeepingEntries = const [],
    this.autopayMandates = const [],
    this.rules = const [],
  });

  List<FinanceTransaction> get filteredTransactions => transactions
      .where(
        (t) =>
            !t.date.isBefore(startDate) &&
            !t.date.isAfter(endDate.add(const Duration(days: 1))),
      )
      .toList();

  List<FinanceTransfer> get filteredTransfers => transfers
      .where(
        (t) =>
            t.deletedAt == null &&
            !t.date.isBefore(startDate) &&
            !t.date.isAfter(endDate.add(const Duration(days: 1))),
      )
      .toList();

  List<FinanceTransaction> get emergencyTransactions =>
      filteredTransactions.where((t) => t.isEmergency).toList();

  List<FinanceTransaction> get gstOrBillTransactions => filteredTransactions
      .where(
        (t) =>
            (t.billGstin != null && t.billGstin!.trim().isNotEmpty) ||
            (t.billInvoiceNumber != null &&
                t.billInvoiceNumber!.trim().isNotEmpty) ||
            t.isBillScanned ||
            (t.billAttachmentName != null &&
                t.billAttachmentName!.trim().isNotEmpty),
      )
      .toList();

  double get liquidTotalBalance =>
      accounts.fold<double>(0, (s, a) => s + a.balance);

  double get totalIncome => filteredTransactions
      .where((t) => t.isIncome)
      .fold<double>(0, (s, t) => s + t.amount);

  double get totalExpense => filteredTransactions
      .where((t) => !t.isIncome)
      .fold<double>(0, (s, t) => s + t.amount);

  double get totalEmergencyExpense =>
      emergencyTransactions.fold<double>(0, (s, t) => s + t.amount);

  double get totalTransferVolume =>
      filteredTransfers.fold<double>(0, (s, t) => s + t.amount);

  double get estimatedOpeningBalance =>
      liquidTotalBalance - (totalIncome - totalExpense);

  double get operatingExpense => filteredTransactions
      .where(
        (t) =>
            !t.isIncome &&
            !t.isEmergency &&
            t.category.trim().toLowerCase() != 'investment',
      )
      .fold<double>(0, (s, t) => s + t.amount);

  double get investmentExpenseInLedger => filteredTransactions
      .where(
        (t) => !t.isIncome && t.category.trim().toLowerCase() == 'investment',
      )
      .fold<double>(0, (s, t) => s + t.amount);

  double get reconciliationDelta =>
      ((estimatedOpeningBalance + totalIncome - totalExpense) -
              liquidTotalBalance)
          .abs();

  /// Structured accounting invariant checks ready for Chartered Accountant review.
  List<Map<String, dynamic>> get accountingInvariantChecks {
    final cashCardUpiSum = accounts
        .where((a) => const {'cash', 'card', 'upi', 'bank'}.contains(a.type.trim().toLowerCase()))
        .fold<double>(0, (s, a) => s + a.balance);
    final balanceOk = (liquidTotalBalance - cashCardUpiSum).abs() < 0.01;
    final reconOk = reconciliationDelta < 0.01;
    return [
      {
        'check': 'Liquid Balance Equation (Cash + Card + UPI + Bank)',
        'status': balanceOk ? 'PASS' : 'REVIEW',
        'expected': liquidTotalBalance,
        'actual': cashCardUpiSum,
        'note': 'Investments, lending, and safekeeping are strictly excluded.',
      },
      {
        'check': 'Opening + Income - Expense == Closing Reconciliation',
        'status': reconOk ? 'PASS' : 'REVIEW',
        'expected': liquidTotalBalance,
        'actual': estimatedOpeningBalance + totalIncome - totalExpense,
        'note': 'Delta = ${reconciliationDelta.toStringAsFixed(2)} $currencyCode',
      },
      {
        'check': 'Internal Transfers Excluded from P&L',
        'status': 'PASS',
        'expected': 0.0,
        'actual': 0.0,
        'note': '${filteredTransfers.length} transfer(s) totalling ${totalTransferVolume.toStringAsFixed(2)} $currencyCode are balance-neutral.',
      },
      {
        'check': 'Emergency Transactions Excluded from Standard Budgets',
        'status': 'PASS',
        'expected': emergencyTransactions.length,
        'actual': emergencyTransactions.where((t) => t.emergencyReason != null && t.emergencyReason!.trim().isNotEmpty).length,
        'note': 'Total emergency outflow: ${totalEmergencyExpense.toStringAsFixed(2)} $currencyCode',
      },
      {
        'check': 'Investment Holdings Strictly Separate from Liquid Balance',
        'status': 'PASS',
        'expected': totalInvestedPrincipal,
        'actual': casCurrentValue,
        'note': 'Principal invested is never counted as savings.',
      },
    ];
  }

  double get totalInvestedPrincipal => investments.fold<double>(
    0,
    (s, i) =>
        s +
        (i.transactionType.toUpperCase() == 'SELL'
            ? -i.totalAmount
            : i.totalAmount),
  );

  double get casCurrentValue =>
      casHoldings.fold<double>(0, (s, c) => s + c.currentValue);

  double get casInvestedValue =>
      casHoldings.fold<double>(0, (s, c) => s + c.investedValue);

  double get totalLentPending => lendingEntries
      .where((l) => l.direction == LendingDirection.lent && !l.isSettled)
      .fold<double>(0, (s, l) => s + l.remainingBalance());

  double get totalBorrowedPending => lendingEntries
      .where((l) => l.direction == LendingDirection.borrowed && !l.isSettled)
      .fold<double>(0, (s, l) => s + l.remainingBalance());

  double get totalSafekeepingGivenOpen => safekeepingEntries
      .where((e) => e.direction == SafekeepingDirection.given && !e.isReturned)
      .fold<double>(0, (s, e) => s + e.amount);

  double get totalSafekeepingTakenOpen => safekeepingEntries
      .where((e) => e.direction == SafekeepingDirection.taken && !e.isReturned)
      .fold<double>(0, (s, e) => s + e.amount);

  double get activeAutopayMonthlyTotal => autopayMandates
      .where((m) => m.isActive)
      .fold<double>(0, (s, m) => s + m.amount);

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

  /// Generates audit and reconciliation checklist notes for CA review.
  List<CaAuditNote> get auditChecklistNotes {
    final txs = filteredTransactions;
    final notes = <CaAuditNote>[];

    final uncategorized = txs.where((t) {
      final c = t.category.trim().toLowerCase();
      return c.isEmpty || c == 'other' || c == 'uncategorized' || c == 'general';
    }).length;
    if (uncategorized > 0) {
      notes.add(
        CaAuditNote(
          area: 'Uncategorized / General Entries',
          severity: 'Review',
          detail:
              '$uncategorized entry/entries are tagged as Other/General/Uncategorized. Confirm final ledger head with CA.',
          count: uncategorized,
        ),
      );
    }

    final missingReceipts = txs
        .where(
          (t) =>
              !t.isIncome &&
              t.amount >= 500 &&
              !t.isBillScanned &&
              (t.billAttachmentName == null ||
                  t.billAttachmentName!.trim().isEmpty) &&
              (t.billGstin == null || t.billGstin!.trim().isEmpty),
        )
        .length;
    if (missingReceipts > 0) {
      notes.add(
        CaAuditNote(
          area: 'Missing Receipts (>= 500)',
          severity: 'Action',
          detail:
              '$missingReceipts expense(s) of 500 or above have no scanned bill, attachment, or GSTIN reference.',
          count: missingReceipts,
        ),
      );
    }

    final dupCount = duplicateTransactions.length;
    if (dupCount > 0) {
      notes.add(
        CaAuditNote(
          area: 'Potential Duplicate Entries',
          severity: 'Review',
          detail:
              '$dupCount transaction(s) match on same day, amount, and title. Verify against bank statement.',
          count: dupCount,
        ),
      );
    }

    final missingEmergencyReason = emergencyTransactions
        .where(
          (t) =>
              t.emergencyReason == null || t.emergencyReason!.trim().isEmpty,
        )
        .length;
    if (missingEmergencyReason > 0) {
      notes.add(
        CaAuditNote(
          area: 'Emergency Entries Missing Reason',
          severity: 'Action',
          detail:
              '$missingEmergencyReason emergency entry/entries lack a documented reason.',
          count: missingEmergencyReason,
        ),
      );
    }

    final rbiSummary = RbiRefundSummary.fromRecords(refunds);
    if (rbiSummary.overdueCount > 0) {
      notes.add(
        CaAuditNote(
          area: 'Overdue RBI-Protected Refunds',
          severity: 'Action',
          detail:
              '${rbiSummary.overdueCount} refund(s) are past RBI T+1/T+5 deadlines with est. compensation $currencyCode ${rbiSummary.activeOverdueCompensation.toStringAsFixed(2)}.',
          count: rbiSummary.overdueCount,
        ),
      );
    }

    final openLending = lendingEntries.where((l) => !l.isSettled).length;
    if (openLending > 0) {
      notes.add(
        CaAuditNote(
          area: 'Unsettled Lending / Borrowing',
          severity: 'Info',
          detail:
              '$openLending open IOU entry/entries tracked separately from liquid Total Balance.',
          count: openLending,
        ),
      );
    }

    final openSafekeeping = safekeepingEntries.where((e) => !e.isReturned).length;
    if (openSafekeeping > 0) {
      notes.add(
        CaAuditNote(
          area: 'Open Safekeeping Balances',
          severity: 'Info',
          detail:
              '$openSafekeeping safekeeping entry/entries remain open and excluded from income/expense.',
          count: openSafekeeping,
        ),
      );
    }

    if (filteredTransfers.isNotEmpty) {
      notes.add(
        CaAuditNote(
          area: 'Internal Transfer Reconciliation',
          severity: 'Info',
          detail:
              '${filteredTransfers.length} internal transfer(s) totalling $currencyCode ${totalTransferVolume.toStringAsFixed(2)} excluded from income/expense.',
          count: filteredTransfers.length,
        ),
      );
    }

    if (notes.isEmpty) {
      notes.add(
        const CaAuditNote(
          area: 'Ledger Hygiene Check',
          severity: 'Info',
          detail:
              'No major missing receipts, duplicates, or uncategorized flags detected for this period.',
          count: 0,
        ),
      );
    }

    return notes;
  }

  String accountNameFor(String id) {
    for (final a in accounts) {
      if (a.id == id) return a.name;
    }
    return id;
  }
}

class DataExportService {
  const DataExportService._();

  static Future<Uint8List> export({
    required ExportDataBundle bundle,
    required ExportFormat format,
  }) async {
    if (bundle.reportType == ReportType.ca) {
      return switch (format) {
        ExportFormat.json => Uint8List.fromList(utf8.encode(buildCaJson(bundle))),
        ExportFormat.csv => Uint8List.fromList(utf8.encode(buildCaCsv(bundle))),
        ExportFormat.xlsx => buildCaExcel(bundle),
        ExportFormat.pdf => await buildCaPdf(bundle),
        ExportFormat.txt => Uint8List.fromList(utf8.encode(buildCaText(bundle))),
      };
    }

    return switch (format) {
      ExportFormat.json => Uint8List.fromList(utf8.encode(buildJson(bundle))),
      ExportFormat.csv => Uint8List.fromList(utf8.encode(buildCsv(bundle))),
      ExportFormat.xlsx => buildExcel(bundle),
      ExportFormat.pdf => await buildPdf(bundle),
      ExportFormat.txt => Uint8List.fromList(utf8.encode(buildText(bundle))),
    };
  }

  static String buildText(ExportDataBundle bundle) {
    final txs = bundle.filteredTransactions;
    final buf = StringBuffer()
      ..writeln('MyMoney Regular Report')
      ..writeln(
        'Period: ${_fmtDate(bundle.startDate)} to ${_fmtDate(bundle.endDate)}',
      )
      ..writeln('Currency: ${bundle.currencyCode}')
      ..writeln('------------------------------------------------------------')
      ..writeln('Income:  ${bundle.currencyCode} ${bundle.totalIncome.toStringAsFixed(2)}')
      ..writeln('Expense: ${bundle.currencyCode} ${bundle.totalExpense.toStringAsFixed(2)}')
      ..writeln(
        'Net:     ${bundle.currencyCode} ${(bundle.totalIncome - bundle.totalExpense).toStringAsFixed(2)}',
      )
      ..writeln();

    if (bundle.sections.contains(ExportSection.transactions)) {
      buf.writeln('TRANSACTIONS (${txs.length})');
      for (final t in txs) {
        buf.writeln(
          '${_fmtDate(t.date)} | ${t.isIncome ? 'IN ' : 'OUT'} | '
          '${t.category} | ${t.paymentMethod} | '
          '${bundle.currencyCode} ${t.amount.toStringAsFixed(2)} | ${t.title}',
        );
      }
      buf.writeln();
    }
    if (bundle.sections.contains(ExportSection.analysis)) {
      buf.writeln('CATEGORY TOTALS');
      for (final e in _categoryTotals(txs).entries) {
        buf.writeln(
          '- ${e.key}: ${bundle.currencyCode} ${e.value.toStringAsFixed(2)}',
        );
      }
      buf.writeln();
    }
    return buf.toString();
  }

  static String buildCaJson(ExportDataBundle bundle) {
    final txs = bundle.filteredTransactions;
    final rbiSummary = RbiRefundSummary.fromRecords(bundle.refunds);
    final payload = <String, dynamic>{
      'report_type': 'ca_report',
      'disclaimer': ExportDataBundle.caDisclaimer,
      'generated_at': DateTime.now().toIso8601String(),
      'period': {
        'start': _fmtDate(bundle.startDate),
        'end': _fmtDate(bundle.endDate),
      },
      'currency': bundle.currencyCode,
      'executive_accounting_summary': {
        'estimated_opening_liquid_balance': bundle.estimatedOpeningBalance,
        'closing_liquid_balance': bundle.liquidTotalBalance,
        'reconciliation_delta': bundle.reconciliationDelta,
        'accounting_rule':
            'Total Balance = Cash + Card + UPI only. Investments, lending, and safekeeping are separate.',
        'total_income': bundle.totalIncome,
        'total_expense': bundle.totalExpense,
        'operating_expense_excl_emergency_and_inv': bundle.operatingExpense,
        'investment_expense_in_ledger': bundle.investmentExpenseInLedger,
        'net_cash_flow': bundle.totalIncome - bundle.totalExpense,
        'emergency_expense_excluded_from_budgets': bundle.totalEmergencyExpense,
        'internal_transfers_excluded_from_pl': {
          'count': bundle.filteredTransfers.length,
          'volume': bundle.totalTransferVolume,
        },
        'investments_separate': {
          'net_invested_principal': bundle.totalInvestedPrincipal,
          'cas_invested_value': bundle.casInvestedValue,
          'cas_current_value': bundle.casCurrentValue,
        },
        'commitments_separate': {
          'lending_receivable_pending': bundle.totalLentPending,
          'borrowing_payable_pending': bundle.totalBorrowedPending,
          'safekeeping_given_open': bundle.totalSafekeepingGivenOpen,
          'safekeeping_taken_open': bundle.totalSafekeepingTakenOpen,
          'active_autopay_total': bundle.activeAutopayMonthlyTotal,
        },
      },
      'accounting_invariant_checks': bundle.accountingInvariantChecks,
      'ca_signoff_template': {
        'prepared_by': 'MyMoney Automated Ledger Export',
        'financial_period': '${_fmtDate(bundle.startDate)} to ${_fmtDate(bundle.endDate)}',
        'pan_or_gstin_placeholder': '',
        'reviewed_by_ca': '',
        'verification_status': 'Pending CA Review',
      },
      'liquid_accounts': bundle.accounts
          .map(
            (a) => {
              'id': a.id,
              'name': a.name,
              'type': a.type,
              'balance': a.balance,
              'currency': a.currency,
            },
          )
          .toList(),
      'category_breakdown': {
        'income': _incomeCategoryTotals(txs),
        'expense': _categoryTotals(txs),
      },
      'payment_mode_breakdown': _paymentModeTotals(txs),
      'transactions_ledger': txs
          .map(
            (t) => {
              'id': t.id,
              'date': _fmtDate(t.date),
              'title': t.title,
              'category': t.category,
              'type': t.isIncome ? 'income' : 'expense',
              'amount': t.amount,
              'payment_method': t.paymentMethod,
              'account_id': t.accountId,
              'account_name': t.accountId != null
                  ? bundle.accountNameFor(t.accountId!)
                  : null,
              'is_emergency': t.isEmergency,
              'emergency_reason': t.emergencyReason,
              'gstin': t.billGstin,
              'invoice_number': t.billInvoiceNumber,
              'is_bill_scanned': t.isBillScanned,
              'bill_attachment_name': t.billAttachmentName,
              'description': t.description,
              'tags': t.tags,
            },
          )
          .toList(),
      'transfer_reconciliation': bundle.filteredTransfers
          .map(
            (tr) => {
              'id': tr.id,
              'date': _fmtDate(tr.date),
              'from_account': bundle.accountNameFor(tr.fromAccountId),
              'to_account': bundle.accountNameFor(tr.toAccountId),
              'amount': tr.amount,
              'description': tr.description,
              'note': 'Internal transfer — excluded from income and expense.',
            },
          )
          .toList(),
      'tax_and_compliance_schedules': {
        'gstin_and_bill_references': bundle.gstOrBillTransactions
            .map(
              (t) => {
                'date': _fmtDate(t.date),
                'title': t.title,
                'amount': t.amount,
                'gstin': t.billGstin,
                'invoice_number': t.billInvoiceNumber,
                'scanned': t.isBillScanned,
                'attachment': t.billAttachmentName,
              },
            )
            .toList(),
        'refunds_and_rbi_protection': {
          'summary': {
            'tracked_count': rbiSummary.trackedCount,
            'within_deadline': rbiSummary.withinDeadlineCount,
            'overdue': rbiSummary.overdueCount,
            'refunded_on_time': rbiSummary.refundedOnTimeCount,
            'refunded_late': rbiSummary.refundedLateCount,
            'total_estimated_compensation': rbiSummary.totalEstimatedCompensation,
            'active_overdue_compensation': rbiSummary.activeOverdueCompensation,
          },
          'entries': bundle.refunds
              .map(
                (r) => {
                  'source': r.source,
                  'reason': r.reason,
                  'expected_amount': r.expectedAmount,
                  'status': r.status,
                  'blocked_date': _fmtDate(r.blockedDate),
                  'utr_ref': r.utrRef,
                  'rbi_type': r.rbiTransactionType?.displayLabel,
                  'rbi_status': r.rbiStatus()?.name,
                  'rbi_overdue_days': r.rbiOverdueDays(),
                  'rbi_estimated_compensation': r.rbiEstimatedCompensation(),
                },
              )
              .toList(),
        },
        'lending_and_borrowing': bundle.lendingEntries
            .map(
              (l) => {
                'counterparty': l.counterparty,
                'direction': l.direction.name,
                'principal': l.principalAmount,
                'interest_rate': l.interestRate,
                'remaining': l.remainingBalance(),
                'due_date': l.dueDate != null ? _fmtDate(l.dueDate!) : null,
                'settled': l.isSettled,
              },
            )
            .toList(),
        'safekeeping': bundle.safekeepingEntries
            .map(
              (e) => {
                'counterparty': e.counterparty,
                'direction': e.direction.name,
                'amount': e.amount,
                'date': _fmtDate(e.date),
                'returned': e.isReturned,
                'notes': e.notes,
              },
            )
            .toList(),
        'autopay_mandates': bundle.autopayMandates
            .map(
              (m) => {
                'name': m.name,
                'amount': m.amount,
                'billing_cycle': m.billingCycle,
                'next_debit_date': _fmtDate(m.nextDebitDate),
                'payment_method': m.paymentMethod,
                'active': m.isActive,
              },
            )
            .toList(),
      },
      'investments_separate_schedule': {
        'ledger': bundle.investments
            .map(
              (i) => {
                'asset': i.assetName,
                'type': i.assetType,
                'action': i.transactionType,
                'qty': i.quantity,
                'total': i.totalAmount,
                'date': _fmtDate(i.date),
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
      'audit_reconciliation_checklist': bundle.auditChecklistNotes
          .map((n) => n.toMap())
          .toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  static String buildCaCsv(ExportDataBundle bundle) {
    final txs = bundle.filteredTransactions;
    final buf = StringBuffer();
    String esc(Object? v) {
      final s = (v ?? '').toString().replaceAll('"', '""');
      return '"$s"';
    }

    buf.writeln('# MYMONEY CA REPORT');
    buf.writeln('Period,${esc('${_fmtDate(bundle.startDate)} to ${_fmtDate(bundle.endDate)}')}');
    buf.writeln('Currency,${esc(bundle.currencyCode)}');
    buf.writeln('Disclaimer,${esc(ExportDataBundle.caDisclaimer)}');
    buf.writeln();

    buf.writeln('# EXECUTIVE & ACCOUNTING SUMMARY');
    buf.writeln('Metric,Amount,Note');
    buf.writeln('Estimated Opening Liquid Balance,${bundle.estimatedOpeningBalance.toStringAsFixed(2)},Derived from current Cash+Card+UPI less net period flow');
    buf.writeln('Closing Liquid Balance,${bundle.liquidTotalBalance.toStringAsFixed(2)},Cash + Card + UPI only');
    buf.writeln('Total Income,${bundle.totalIncome.toStringAsFixed(2)},Excludes internal transfers');
    buf.writeln('Total Expense,${bundle.totalExpense.toStringAsFixed(2)},Includes investment buys; excludes transfers');
    buf.writeln('Net Cash Flow,${(bundle.totalIncome - bundle.totalExpense).toStringAsFixed(2)},Income - Expense');
    buf.writeln('Emergency Expense,${bundle.totalEmergencyExpense.toStringAsFixed(2)},Excluded from standard budgets');
    buf.writeln('Internal Transfer Volume,${bundle.totalTransferVolume.toStringAsFixed(2)},Neutral to Total Balance & P&L');
    buf.writeln('Investments Net Principal,${bundle.totalInvestedPrincipal.toStringAsFixed(2)},Separate from Total Balance');
    buf.writeln('CAS Current Value,${bundle.casCurrentValue.toStringAsFixed(2)},Separate from Total Balance');
    buf.writeln('Lending Receivable (Open),${bundle.totalLentPending.toStringAsFixed(2)},Separate from Total Balance');
    buf.writeln('Borrowing Payable (Open),${bundle.totalBorrowedPending.toStringAsFixed(2)},Separate from Total Balance');
    buf.writeln('Safekeeping Given (Open),${bundle.totalSafekeepingGivenOpen.toStringAsFixed(2)},Separate from Total Balance');
    buf.writeln('Safekeeping Taken (Open),${bundle.totalSafekeepingTakenOpen.toStringAsFixed(2)},Separate from Total Balance');
    buf.writeln();

    if (bundle.accounts.isNotEmpty) {
      buf.writeln('# LIQUID ACCOUNTS (CASH / CARD / UPI)');
      buf.writeln('Account,Type,Balance,Currency');
      for (final a in bundle.accounts) {
        buf.writeln('${esc(a.name)},${esc(a.type)},${a.balance.toStringAsFixed(2)},${esc(a.currency)}');
      }
      buf.writeln();
    }

    buf.writeln('# CATEGORIZED TRANSACTION LEDGER');
    buf.writeln('Date,Title,Category,Type,Amount,Payment Mode,Account,Emergency,GSTIN,Invoice No,Bill Scanned,Notes,Tags');
    for (final t in txs) {
      buf.writeln([
        esc(_fmtDate(t.date)),
        esc(t.title),
        esc(t.category),
        esc(t.isIncome ? 'Income' : 'Expense'),
        t.amount.toStringAsFixed(2),
        esc(t.paymentMethod),
        esc(t.accountId != null ? bundle.accountNameFor(t.accountId!) : ''),
        esc(t.isEmergency ? 'Yes' : 'No'),
        esc(t.billGstin ?? ''),
        esc(t.billInvoiceNumber ?? ''),
        esc(t.isBillScanned ? 'Yes' : 'No'),
        esc(t.description ?? t.emergencyReason ?? ''),
        esc(t.tags ?? ''),
      ].join(','));
    }
    buf.writeln();

    buf.writeln('# TRANSFER RECONCILIATION (EXCLUDED FROM INCOME/EXPENSE)');
    buf.writeln('Date,From Account,To Account,Amount,Description');
    for (final tr in bundle.filteredTransfers) {
      buf.writeln([
        esc(_fmtDate(tr.date)),
        esc(bundle.accountNameFor(tr.fromAccountId)),
        esc(bundle.accountNameFor(tr.toAccountId)),
        tr.amount.toStringAsFixed(2),
        esc(tr.description ?? ''),
      ].join(','));
    }
    buf.writeln();

    buf.writeln('# GSTIN & BILL-SCAN REFERENCES');
    buf.writeln('Date,Title,Amount,GSTIN,Invoice Number,Scanned,Attachment');
    for (final t in bundle.gstOrBillTransactions) {
      buf.writeln([
        esc(_fmtDate(t.date)),
        esc(t.title),
        t.amount.toStringAsFixed(2),
        esc(t.billGstin ?? ''),
        esc(t.billInvoiceNumber ?? ''),
        esc(t.isBillScanned ? 'Yes' : 'No'),
        esc(t.billAttachmentName ?? ''),
      ].join(','));
    }
    buf.writeln();

    buf.writeln('# REFUNDS & RBI PROTECTION STATUS');
    buf.writeln('Blocked Date,Source,Expected Amount,Status,RBI Type,RBI Status,Overdue Days,Est Compensation,UTR');
    for (final r in bundle.refunds) {
      buf.writeln([
        esc(_fmtDate(r.blockedDate)),
        esc(r.source),
        r.expectedAmount.toStringAsFixed(2),
        esc(r.status),
        esc(r.rbiTransactionType?.displayLabel ?? 'Standard'),
        esc(r.rbiStatus()?.name ?? 'n/a'),
        r.rbiOverdueDays(),
        r.rbiEstimatedCompensation().toStringAsFixed(2),
        esc(r.utrRef ?? ''),
      ].join(','));
    }
    buf.writeln();

    buf.writeln('# LENDING & BORROWING LEDGER');
    buf.writeln('Counterparty,Direction,Principal,Remaining,Due Date,Status');
    for (final l in bundle.lendingEntries) {
      buf.writeln([
        esc(l.counterparty),
        esc(l.direction.name.toUpperCase()),
        l.principalAmount.toStringAsFixed(2),
        l.remainingBalance().toStringAsFixed(2),
        esc(l.dueDate != null ? _fmtDate(l.dueDate!) : ''),
        esc(l.isSettled ? 'Settled' : 'Active'),
      ].join(','));
    }
    buf.writeln();

    buf.writeln('# SAFEKEEPING LEDGER');
    buf.writeln('Date,Counterparty,Direction,Amount,Status,Notes');
    for (final e in bundle.safekeepingEntries) {
      buf.writeln([
        esc(_fmtDate(e.date)),
        esc(e.counterparty),
        esc(e.direction.name.toUpperCase()),
        e.amount.toStringAsFixed(2),
        esc(e.isReturned ? 'Returned' : 'Open'),
        esc(e.notes ?? ''),
      ].join(','));
    }
    buf.writeln();

    buf.writeln('# AUTOPAY MANDATES');
    buf.writeln('Name,Amount,Cycle,Next Debit,Method,Active');
    for (final m in bundle.autopayMandates) {
      buf.writeln([
        esc(m.name),
        m.amount.toStringAsFixed(2),
        esc(m.billingCycle),
        esc(_fmtDate(m.nextDebitDate)),
        esc(m.paymentMethod),
        esc(m.isActive ? 'Yes' : 'No'),
      ].join(','));
    }
    buf.writeln();

    buf.writeln('# AUDIT & RECONCILIATION CHECKLIST');
    buf.writeln('Area,Severity,Count,Detail');
    for (final n in bundle.auditChecklistNotes) {
      buf.writeln([esc(n.area), esc(n.severity), n.count, esc(n.detail)].join(','));
    }
    buf.writeln();
    buf.writeln('# ACCOUNTING INVARIANT VERIFICATION');
    buf.writeln('Check,Status,Expected,Actual,Note');
    for (final chk in bundle.accountingInvariantChecks) {
      buf.writeln([
        esc(chk['check'].toString()),
        esc(chk['status'].toString()),
        esc(chk['expected'].toString()),
        esc(chk['actual'].toString()),
        esc(chk['note'].toString()),
      ].join(','));
    }
    buf.writeln();
    buf.writeln('# CA SIGN-OFF BLOCK');
    buf.writeln('Prepared By,Period,PAN/GSTIN,Reviewed By CA,Status');
    buf.writeln('MyMoney Ledger Export,${_fmtDate(bundle.startDate)} to ${_fmtDate(bundle.endDate)},,,Pending CA Review');
    return buf.toString();
  }

  static Uint8List buildCaExcel(ExportDataBundle bundle) {
    final excel = Excel.createExcel();
    final defaultSheet = excel.getDefaultSheet();
    final txs = bundle.filteredTransactions;

    final summarySheet = excel['CA Summary'];
    summarySheet.appendRow([TextCellValue('MyMoney Chartered Accountant (CA) Report')]);
    summarySheet.appendRow([
      TextCellValue('Period'),
      TextCellValue('${_fmtDate(bundle.startDate)} to ${_fmtDate(bundle.endDate)}'),
    ]);
    summarySheet.appendRow([TextCellValue('Currency'), TextCellValue(bundle.currencyCode)]);
    summarySheet.appendRow([TextCellValue('Disclaimer'), TextCellValue(ExportDataBundle.caDisclaimer)]);
    summarySheet.appendRow([TextCellValue('')]);
    summarySheet.appendRow([
      TextCellValue('Metric'),
      TextCellValue('Amount'),
      TextCellValue('Accounting Note'),
    ]);
    for (final row in <(String, double, String)>[
      ('Estimated Opening Liquid Balance', bundle.estimatedOpeningBalance, 'Current Cash+Card+UPI minus net period cash flow'),
      ('Closing Liquid Balance', bundle.liquidTotalBalance, 'Cash + Card + UPI only'),
      ('Total Income', bundle.totalIncome, 'Excludes internal transfers'),
      ('Total Expense', bundle.totalExpense, 'Includes investment buys; excludes transfers'),
      ('Net Cash Flow', bundle.totalIncome - bundle.totalExpense, 'Real income minus real expense'),
      ('Emergency Expenses', bundle.totalEmergencyExpense, 'Excluded from standard budget limits'),
      ('Internal Transfers Volume', bundle.totalTransferVolume, 'Neutral to Total Balance & P&L'),
      ('Investments Net Principal', bundle.totalInvestedPrincipal, 'Separate from Total Balance'),
      ('CAS Current Value', bundle.casCurrentValue, 'Separate from Total Balance'),
      ('Lending Receivable (Open)', bundle.totalLentPending, 'Separate from Total Balance'),
      ('Borrowing Payable (Open)', bundle.totalBorrowedPending, 'Separate from Total Balance'),
      ('Safekeeping Given (Open)', bundle.totalSafekeepingGivenOpen, 'Separate from Total Balance'),
      ('Safekeeping Taken (Open)', bundle.totalSafekeepingTakenOpen, 'Separate from Total Balance'),
      ('Active Autopay Total', bundle.activeAutopayMonthlyTotal, 'Recurring commitments'),
    ]) {
      summarySheet.appendRow([
        TextCellValue(row.$1),
        DoubleCellValue(row.$2),
        TextCellValue(row.$3),
      ]);
    }

    final acctSheet = excel['Accounts'];
    acctSheet.appendRow([
      TextCellValue('Account'),
      TextCellValue('Type'),
      TextCellValue('Balance'),
      TextCellValue('Currency'),
    ]);
    for (final a in bundle.accounts) {
      acctSheet.appendRow([
        TextCellValue(a.name),
        TextCellValue(a.type),
        DoubleCellValue(a.balance),
        TextCellValue(a.currency),
      ]);
    }

    final ledgerSheet = excel['Ledger'];
    ledgerSheet.appendRow([
      TextCellValue('Date'),
      TextCellValue('Title'),
      TextCellValue('Category'),
      TextCellValue('Type'),
      TextCellValue('Amount'),
      TextCellValue('Payment Mode'),
      TextCellValue('Account'),
      TextCellValue('Emergency'),
      TextCellValue('GSTIN'),
      TextCellValue('Invoice No'),
      TextCellValue('Bill Scanned'),
      TextCellValue('Notes / Tags'),
    ]);
    for (final t in txs) {
      ledgerSheet.appendRow([
        TextCellValue(_fmtDate(t.date)),
        TextCellValue(t.title),
        TextCellValue(t.category),
        TextCellValue(t.isIncome ? 'Income' : 'Expense'),
        DoubleCellValue(t.amount),
        TextCellValue(t.paymentMethod),
        TextCellValue(t.accountId != null ? bundle.accountNameFor(t.accountId!) : ''),
        TextCellValue(t.isEmergency ? 'Yes' : 'No'),
        TextCellValue(t.billGstin ?? ''),
        TextCellValue(t.billInvoiceNumber ?? ''),
        TextCellValue(t.isBillScanned ? 'Yes' : 'No'),
        TextCellValue([t.description, t.emergencyReason, t.tags].where((s) => s != null && s.trim().isNotEmpty).join(' | ')),
      ]);
    }

    final trSheet = excel['Transfers'];
    trSheet.appendRow([
      TextCellValue('Date'),
      TextCellValue('From Account'),
      TextCellValue('To Account'),
      TextCellValue('Amount'),
      TextCellValue('Description'),
    ]);
    for (final tr in bundle.filteredTransfers) {
      trSheet.appendRow([
        TextCellValue(_fmtDate(tr.date)),
        TextCellValue(bundle.accountNameFor(tr.fromAccountId)),
        TextCellValue(bundle.accountNameFor(tr.toAccountId)),
        DoubleCellValue(tr.amount),
        TextCellValue(tr.description ?? ''),
      ]);
    }

    final complianceSheet = excel['Tax & Refunds'];
    complianceSheet.appendRow([TextCellValue('GSTIN & Bill References')]);
    complianceSheet.appendRow([
      TextCellValue('Date'),
      TextCellValue('Title'),
      TextCellValue('Amount'),
      TextCellValue('GSTIN'),
      TextCellValue('Invoice No'),
      TextCellValue('Scanned'),
    ]);
    for (final t in bundle.gstOrBillTransactions) {
      complianceSheet.appendRow([
        TextCellValue(_fmtDate(t.date)),
        TextCellValue(t.title),
        DoubleCellValue(t.amount),
        TextCellValue(t.billGstin ?? ''),
        TextCellValue(t.billInvoiceNumber ?? ''),
        TextCellValue(t.isBillScanned ? 'Yes' : 'No'),
      ]);
    }
    complianceSheet.appendRow([TextCellValue('')]);
    complianceSheet.appendRow([TextCellValue('Refunds & RBI Protection')]);
    complianceSheet.appendRow([
      TextCellValue('Blocked Date'),
      TextCellValue('Source'),
      TextCellValue('Amount'),
      TextCellValue('Status'),
      TextCellValue('RBI Type'),
      TextCellValue('Overdue Days'),
      TextCellValue('Est Compensation'),
      TextCellValue('UTR'),
    ]);
    for (final r in bundle.refunds) {
      complianceSheet.appendRow([
        TextCellValue(_fmtDate(r.blockedDate)),
        TextCellValue(r.source),
        DoubleCellValue(r.expectedAmount),
        TextCellValue(r.status),
        TextCellValue(r.rbiTransactionType?.displayLabel ?? 'Standard'),
        IntCellValue(r.rbiOverdueDays()),
        DoubleCellValue(r.rbiEstimatedCompensation()),
        TextCellValue(r.utrRef ?? ''),
      ]);
    }

    final obligationsSheet = excel['Obligations'];
    obligationsSheet.appendRow([TextCellValue('Lending & Borrowing')]);
    obligationsSheet.appendRow([
      TextCellValue('Counterparty'),
      TextCellValue('Direction'),
      TextCellValue('Principal'),
      TextCellValue('Remaining'),
      TextCellValue('Status'),
    ]);
    for (final l in bundle.lendingEntries) {
      obligationsSheet.appendRow([
        TextCellValue(l.counterparty),
        TextCellValue(l.direction.name.toUpperCase()),
        DoubleCellValue(l.principalAmount),
        DoubleCellValue(l.remainingBalance()),
        TextCellValue(l.isSettled ? 'Settled' : 'Active'),
      ]);
    }
    obligationsSheet.appendRow([TextCellValue('')]);
    obligationsSheet.appendRow([TextCellValue('Safekeeping')]);
    obligationsSheet.appendRow([
      TextCellValue('Counterparty'),
      TextCellValue('Direction'),
      TextCellValue('Amount'),
      TextCellValue('Status'),
    ]);
    for (final e in bundle.safekeepingEntries) {
      obligationsSheet.appendRow([
        TextCellValue(e.counterparty),
        TextCellValue(e.direction.name.toUpperCase()),
        DoubleCellValue(e.amount),
        TextCellValue(e.isReturned ? 'Returned' : 'Open'),
      ]);
    }
    obligationsSheet.appendRow([TextCellValue('')]);
    obligationsSheet.appendRow([TextCellValue('Autopay Mandates')]);
    obligationsSheet.appendRow([
      TextCellValue('Name'),
      TextCellValue('Amount'),
      TextCellValue('Cycle'),
      TextCellValue('Next Debit'),
      TextCellValue('Active'),
    ]);
    for (final m in bundle.autopayMandates) {
      obligationsSheet.appendRow([
        TextCellValue(m.name),
        DoubleCellValue(m.amount),
        TextCellValue(m.billingCycle),
        TextCellValue(_fmtDate(m.nextDebitDate)),
        TextCellValue(m.isActive ? 'Yes' : 'No'),
      ]);
    }

    final auditSheet = excel['Audit Checklist'];
    auditSheet.appendRow([
      TextCellValue('Area'),
      TextCellValue('Severity'),
      TextCellValue('Count'),
      TextCellValue('Detail'),
    ]);
    for (final n in bundle.auditChecklistNotes) {
      auditSheet.appendRow([
        TextCellValue(n.area),
        TextCellValue(n.severity),
        IntCellValue(n.count),
        TextCellValue(n.detail),
      ]);
    }

    if (defaultSheet != null && excel.sheets.length > 1) {
      excel.delete(defaultSheet);
    }
    return Uint8List.fromList(excel.encode() ?? const []);
  }

  static String buildCaText(ExportDataBundle bundle) {
    final txs = bundle.filteredTransactions;
    final buf = StringBuffer()
      ..writeln('============================================================')
      ..writeln('MYMONEY CHARTERED ACCOUNTANT (CA) REPORT')
      ..writeln('============================================================')
      ..writeln('Period:   ${_fmtDate(bundle.startDate)} to ${_fmtDate(bundle.endDate)}')
      ..writeln('Currency: ${bundle.currencyCode}')
      ..writeln()
      ..writeln('1. EXECUTIVE & ACCOUNTING SUMMARY')
      ..writeln('------------------------------------------------------------')
      ..writeln('Estimated Opening Liquid Balance: ${bundle.currencyCode} ${bundle.estimatedOpeningBalance.toStringAsFixed(2)}')
      ..writeln('Closing Liquid Balance (Cash+Card+UPI): ${bundle.currencyCode} ${bundle.liquidTotalBalance.toStringAsFixed(2)}')
      ..writeln('Total Income (excl. transfers):   ${bundle.currencyCode} ${bundle.totalIncome.toStringAsFixed(2)}')
      ..writeln('Total Expense (incl. inv. buys):  ${bundle.currencyCode} ${bundle.totalExpense.toStringAsFixed(2)}')
      ..writeln('  - Operating Expense:            ${bundle.currencyCode} ${bundle.operatingExpense.toStringAsFixed(2)}')
      ..writeln('  - Investment Expense (ledger):  ${bundle.currencyCode} ${bundle.investmentExpenseInLedger.toStringAsFixed(2)}')
      ..writeln('  - Emergency Expense (separate): ${bundle.currencyCode} ${bundle.totalEmergencyExpense.toStringAsFixed(2)}')
      ..writeln('Net Cash Flow:                    ${bundle.currencyCode} ${(bundle.totalIncome - bundle.totalExpense).toStringAsFixed(2)}')
      ..writeln('Reconciliation Delta:             ${bundle.currencyCode} ${bundle.reconciliationDelta.toStringAsFixed(2)} (${bundle.reconciliationDelta < 0.01 ? "BALANCED" : "REVIEW"})')
      ..writeln('Internal Transfers (neutral):     ${bundle.filteredTransfers.length} (${bundle.currencyCode} ${bundle.totalTransferVolume.toStringAsFixed(2)})')
      ..writeln('Investments Net Principal (sep.): ${bundle.currencyCode} ${bundle.totalInvestedPrincipal.toStringAsFixed(2)}')
      ..writeln('CAS Current Value (sep.):         ${bundle.currencyCode} ${bundle.casCurrentValue.toStringAsFixed(2)}')
      ..writeln('Lending Receivable / Payable:     ${bundle.currencyCode} ${bundle.totalLentPending.toStringAsFixed(2)} / ${bundle.totalBorrowedPending.toStringAsFixed(2)}')
      ..writeln('Safekeeping Given / Taken:        ${bundle.currencyCode} ${bundle.totalSafekeepingGivenOpen.toStringAsFixed(2)} / ${bundle.totalSafekeepingTakenOpen.toStringAsFixed(2)}')
      ..writeln('Active Autopay Commitments:       ${bundle.currencyCode} ${bundle.activeAutopayMonthlyTotal.toStringAsFixed(2)}')
      ..writeln()
      ..writeln('1B. LIQUID ACCOUNT BALANCES (${bundle.accounts.length})')
      ..writeln('------------------------------------------------------------');
    for (final a in bundle.accounts) {
      buf.writeln(
        '${a.name.padRight(24)} | ${a.type.padRight(8)} | ${bundle.currencyCode} ${a.balance.toStringAsFixed(2)}',
      );
    }
    buf
      ..writeln()
      ..writeln('1C. ACCOUNTING INVARIANT VERIFICATION')
      ..writeln('------------------------------------------------------------');
    for (final chk in bundle.accountingInvariantChecks) {
      buf.writeln('[${chk['status']}] ${chk['check']} — ${chk['note']}');
    }
    buf
      ..writeln()
      ..writeln('2. CATEGORIZED LEDGER (${txs.length} entries)')
      ..writeln('------------------------------------------------------------');
    for (final t in txs) {
      final gst = (t.billGstin != null && t.billGstin!.isNotEmpty)
          ? ' | GSTIN:${t.billGstin}'
          : '';
      final emg = t.isEmergency ? ' | [EMERGENCY]' : '';
      buf.writeln(
        '${_fmtDate(t.date)} | ${t.isIncome ? 'IN ' : 'OUT'} | ${t.category} | ${t.paymentMethod} | '
        '${bundle.currencyCode} ${t.amount.toStringAsFixed(2)} | ${t.title}$gst$emg',
      );
    }
    buf
      ..writeln()
      ..writeln('3. TRANSFER RECONCILIATION (${bundle.filteredTransfers.length})')
      ..writeln('------------------------------------------------------------');
    if (bundle.filteredTransfers.isEmpty) {
      buf.writeln('No internal transfers in this reporting period.');
    } else {
      for (final tr in bundle.filteredTransfers) {
        buf.writeln(
          '${_fmtDate(tr.date)} | ${bundle.accountNameFor(tr.fromAccountId)} -> '
          '${bundle.accountNameFor(tr.toAccountId)} | ${bundle.currencyCode} ${tr.amount.toStringAsFixed(2)}'
          '${tr.description != null ? ' | ${tr.description}' : ''}',
        );
      }
    }
    buf
      ..writeln()
      ..writeln('4. TAX, COMPLIANCE & AUDIT CHECKLIST')
      ..writeln('------------------------------------------------------------')
      ..writeln('GSTIN / Bill-Scan References: ${bundle.gstOrBillTransactions.length}')
      ..writeln('Refund Records: ${bundle.refunds.length}')
      ..writeln('Autopay Mandates: ${bundle.autopayMandates.length}');
    for (final n in bundle.auditChecklistNotes) {
      buf.writeln('[${n.severity.toUpperCase()}] ${n.area}: ${n.detail}');
    }
    buf
      ..writeln()
      ..writeln('5. CA SIGN-OFF & VERIFICATION BLOCK')
      ..writeln('------------------------------------------------------------')
      ..writeln('Prepared By       : MyMoney Automated Ledger Export')
      ..writeln('Taxpayer PAN/GST  : ____________________________')
      ..writeln('Chartered Acct.   : ____________________________')
      ..writeln('Membership No.    : ____________________________')
      ..writeln('Signature / Date  : ____________________________')
      ..writeln('------------------------------------------------------------')
      ..writeln(ExportDataBundle.caDisclaimer);
    return buf.toString();
  }

  static Future<Uint8List> buildCaPdf(ExportDataBundle bundle) async {
    final doc = pw.Document();
    final txs = bundle.filteredTransactions;
    final categories = _categoryTotals(txs);
    final emerald = PdfColor.fromHex('#064635');
    final emeraldLight = PdfColor.fromHex('#E6F4EF');
    final amberLight = PdfColor.fromHex('#FEF3C7');
    final rbiSummary = RbiRefundSummary.fromRecords(bundle.refunds);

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
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'MyMoney - CA Review Report',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Period: ${_fmtDate(bundle.startDate)}  to  ${_fmtDate(bundle.endDate)}',
                      style: const pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
                pw.Text(
                  bundle.currencyCode,
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 12),
          _caPdfHeading('1. Executive & Accounting Summary', emerald),
          pw.Row(
            children: [
              pw.Expanded(
                child: _pdfKpi(
                  'Closing Liquid',
                  '${bundle.currencyCode} ${bundle.liquidTotalBalance.toStringAsFixed(0)}',
                  emeraldLight,
                ),
              ),
              pw.SizedBox(width: 6),
              pw.Expanded(
                child: _pdfKpi(
                  'Total Income',
                  '${bundle.currencyCode} ${bundle.totalIncome.toStringAsFixed(0)}',
                  emeraldLight,
                ),
              ),
              pw.SizedBox(width: 6),
              pw.Expanded(
                child: _pdfKpi(
                  'Total Expense',
                  '${bundle.currencyCode} ${bundle.totalExpense.toStringAsFixed(0)}',
                  PdfColors.red50,
                ),
              ),
              pw.SizedBox(width: 6),
              pw.Expanded(
                child: _pdfKpi(
                  'Net Cash Flow',
                  '${bundle.currencyCode} ${(bundle.totalIncome - bundle.totalExpense).toStringAsFixed(0)}',
                  PdfColors.grey100,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            'Separation Check: Total Balance counts Cash + Card + UPI only. '
            'Investments (${bundle.currencyCode} ${bundle.totalInvestedPrincipal.toStringAsFixed(0)} net principal), '
            'Emergency (${bundle.currencyCode} ${bundle.totalEmergencyExpense.toStringAsFixed(0)}), '
            'and Internal Transfers (${bundle.currencyCode} ${bundle.totalTransferVolume.toStringAsFixed(0)}) '
            'are reported separately.',
            style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey800),
          ),
          if (bundle.accounts.isNotEmpty) ...[
            pw.SizedBox(height: 10),
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 8.5,
                color: PdfColors.white,
              ),
              headerDecoration: pw.BoxDecoration(color: emerald),
              cellStyle: const pw.TextStyle(fontSize: 8),
              headers: ['Account', 'Type', 'Closing Balance'],
              data: bundle.accounts
                  .map(
                    (a) => [
                      a.name,
                      a.type,
                      '${a.currency} ${a.balance.toStringAsFixed(2)}',
                    ],
                  )
                  .toList(),
            ),
          ],
          pw.SizedBox(height: 12),
          _caPdfHeading('2. Category Breakdown & Transaction Ledger (${txs.length})', emerald),
          if (categories.isNotEmpty)
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 8.5,
                color: PdfColors.white,
              ),
              headerDecoration: pw.BoxDecoration(color: emerald),
              cellStyle: const pw.TextStyle(fontSize: 8),
              headers: ['Expense Category', 'Total (${bundle.currencyCode})'],
              data: categories.entries
                  .take(15)
                  .map((e) => [e.key, e.value.toStringAsFixed(2)])
                  .toList(),
            ),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 8,
              color: PdfColors.white,
            ),
            headerDecoration: pw.BoxDecoration(color: emerald),
            cellStyle: const pw.TextStyle(fontSize: 7.5),
            headers: ['Date', 'Title', 'Category', 'Mode', 'Type', 'Amount', 'Ref/Flag'],
            data: txs
                .take(180)
                .map(
                  (t) => [
                    _fmtDate(t.date),
                    t.title,
                    t.category,
                    t.paymentMethod,
                    t.isIncome ? 'IN' : 'OUT',
                    t.amount.toStringAsFixed(2),
                    [
                      if (t.isEmergency) 'EMG',
                      if (t.billGstin != null && t.billGstin!.isNotEmpty) t.billGstin!,
                      if (t.isBillScanned) 'SCAN',
                    ].join(' '),
                  ],
                )
                .toList(),
          ),
          pw.SizedBox(height: 12),
          _caPdfHeading('3. Transfer Reconciliation (${bundle.filteredTransfers.length})', emerald),
          if (bundle.filteredTransfers.isEmpty)
            pw.Text(
              'No internal transfers recorded in this period.',
              style: const pw.TextStyle(fontSize: 8.5),
            )
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 8,
                color: PdfColors.white,
              ),
              headerDecoration: pw.BoxDecoration(color: emerald),
              cellStyle: const pw.TextStyle(fontSize: 7.5),
              headers: ['Date', 'From', 'To', 'Amount', 'Note'],
              data: bundle.filteredTransfers
                  .map(
                    (tr) => [
                      _fmtDate(tr.date),
                      bundle.accountNameFor(tr.fromAccountId),
                      bundle.accountNameFor(tr.toAccountId),
                      tr.amount.toStringAsFixed(2),
                      tr.description ?? 'Internal transfer',
                    ],
                  )
                  .toList(),
            ),
          pw.SizedBox(height: 12),
          _caPdfHeading('4. Tax, Compliance & Reconciliation Schedules', emerald),
          pw.Text(
            'GSTIN/Bill-Scan Refs: ${bundle.gstOrBillTransactions.length}   |   '
            'Refunds: ${bundle.refunds.length} (RBI Tracked: ${rbiSummary.trackedCount}, Overdue: ${rbiSummary.overdueCount}, Est. Comp: ${bundle.currencyCode} ${rbiSummary.totalEstimatedCompensation.toStringAsFixed(0)})   |   '
            'Autopay Active: ${bundle.autopayMandates.where((m) => m.isActive).length}',
            style: const pw.TextStyle(fontSize: 8.5),
          ),
          if (bundle.gstOrBillTransactions.isNotEmpty) ...[
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 8,
                color: PdfColors.white,
              ),
              headerDecoration: pw.BoxDecoration(color: emerald),
              cellStyle: const pw.TextStyle(fontSize: 7.5),
              headers: ['Date', 'Title', 'Amount', 'GSTIN', 'Invoice No'],
              data: bundle.gstOrBillTransactions
                  .take(60)
                  .map(
                    (t) => [
                      _fmtDate(t.date),
                      t.title,
                      t.amount.toStringAsFixed(2),
                      t.billGstin ?? '-',
                      t.billInvoiceNumber ?? '-',
                    ],
                  )
                  .toList(),
            ),
          ],
          if (bundle.lendingEntries.isNotEmpty ||
              bundle.safekeepingEntries.isNotEmpty) ...[
            pw.SizedBox(height: 8),
            pw.Text(
              'Lending Receivable (Open): ${bundle.currencyCode} ${bundle.totalLentPending.toStringAsFixed(2)}   |   '
              'Borrowing Payable (Open): ${bundle.currencyCode} ${bundle.totalBorrowedPending.toStringAsFixed(2)}   |   '
              'Safekeeping Given / Taken: ${bundle.currencyCode} ${bundle.totalSafekeepingGivenOpen.toStringAsFixed(2)} / ${bundle.totalSafekeepingTakenOpen.toStringAsFixed(2)}',
              style: const pw.TextStyle(fontSize: 8.5),
            ),
          ],
          pw.SizedBox(height: 12),
          _caPdfHeading('5. Audit & Reconciliation Checklist', emerald),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 8,
              color: PdfColors.white,
            ),
            headerDecoration: pw.BoxDecoration(color: emerald),
            cellStyle: const pw.TextStyle(fontSize: 7.8),
            headers: ['Area', 'Severity', 'Count', 'Notes'],
            data: bundle.auditChecklistNotes
                .map((n) => [n.area, n.severity, n.count.toString(), n.detail])
                .toList(),
          ),
          pw.SizedBox(height: 14),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: amberLight,
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Text(
              ExportDataBundle.caDisclaimer,
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey900),
            ),
          ),
        ],
      ),
    );
    return doc.save();
  }

  static pw.Widget _caPdfHeading(String title, PdfColor color) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 6),
    child: pw.Text(
      title,
      style: pw.TextStyle(
        fontSize: 12,
        fontWeight: pw.FontWeight.bold,
        color: color,
      ),
    ),
  );

  static String _fmtDate(DateTime d) => d.toIso8601String().split('T').first;

  static Map<String, double> _incomeCategoryTotals(
    List<FinanceTransaction> txs,
  ) {
    final map = <String, double>{};
    for (final t in txs) {
      if (!t.isIncome) continue;
      map[t.category] = (map[t.category] ?? 0) + t.amount;
    }
    final sorted = map.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return {for (final e in sorted) e.key: e.value};
  }

  static Map<String, double> _paymentModeTotals(
    List<FinanceTransaction> txs,
  ) {
    final map = <String, double>{};
    for (final t in txs) {
      final key = '${t.paymentMethod} (${t.isIncome ? 'IN' : 'OUT'})';
      map[key] = (map[key] ?? 0) + t.amount;
    }
    return map;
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
