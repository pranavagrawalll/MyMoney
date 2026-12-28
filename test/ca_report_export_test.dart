import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/autopay_mandate.dart';
import 'package:mymoney/models/cas_holding.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/finance_transaction.dart';
import 'package:mymoney/models/finance_transfer.dart';
import 'package:mymoney/models/investment_transaction.dart';
import 'package:mymoney/models/lending_entry.dart';
import 'package:mymoney/models/refund_record.dart';
import 'package:mymoney/models/safekeeping_entry.dart';
import 'package:mymoney/screens/export_data_screen.dart';
import 'package:mymoney/services/data_export_service.dart';

ExportDataBundle _sampleBundle({required ReportType reportType}) {
  final now = DateTime(2026, 12, 20);
  return ExportDataBundle(
    startDate: DateTime(2026, 12, 1),
    endDate: DateTime(2026, 12, 31),
    sections: ExportSection.values.toSet(),
    reportType: reportType,
    accounts: const [
      FinanceAccount(id: 'cash', name: 'Cash Wallet', type: 'Cash', balance: 5000),
      FinanceAccount(id: 'upi', name: 'UPI Bank', type: 'UPI', balance: 25000),
      FinanceAccount(id: 'card', name: 'Credit Card', type: 'Card', balance: -2000),
    ],
    transactions: [
      FinanceTransaction(
        id: 't1',
        accountId: 'upi',
        title: 'Salary Credit',
        category: 'Salary',
        paymentMethod: 'UPI',
        amount: 60000,
        isIncome: true,
        date: now,
      ),
      FinanceTransaction(
        id: 't2',
        accountId: 'upi',
        title: 'Office Laptop Accessory',
        category: 'Business',
        paymentMethod: 'UPI',
        amount: 2400,
        isIncome: false,
        date: now,
        billGstin: '27AAPFU0939F1ZV',
        billInvoiceNumber: 'INV-101',
        isBillScanned: true,
        billAttachmentName: 'inv101.pdf',
      ),
      FinanceTransaction(
        id: 't3',
        accountId: 'cash',
        title: 'Misc Cash Spend',
        category: 'Other',
        paymentMethod: 'Cash',
        amount: 800,
        isIncome: false,
        date: now,
      ),
      FinanceTransaction(
        id: 't4',
        accountId: 'upi',
        title: 'Hospital Checkup',
        category: 'Medical',
        paymentMethod: 'UPI',
        amount: 1500,
        isIncome: false,
        date: now,
        isEmergency: true,
        emergencyReason: 'Sudden fever visit',
      ),
      // Duplicate pair
      FinanceTransaction(
        id: 't5',
        accountId: 'upi',
        title: 'Coffee Shop',
        category: 'Food',
        paymentMethod: 'UPI',
        amount: 250,
        isIncome: false,
        date: now,
      ),
      FinanceTransaction(
        id: 't6',
        accountId: 'upi',
        title: 'Coffee Shop',
        category: 'Food',
        paymentMethod: 'UPI',
        amount: 250,
        isIncome: false,
        date: now,
      ),
    ],
    transfers: [
      FinanceTransfer(
        id: 'tr1',
        fromAccountId: 'upi',
        toAccountId: 'cash',
        amount: 3000,
        date: now,
        description: 'ATM Withdrawal',
      ),
    ],
    investments: [
      InvestmentTransaction(
        id: 'inv1',
        accountId: 'upi',
        assetName: 'Gold Bees',
        assetType: 'GOLD',
        transactionType: 'BUY',
        quantity: 10,
        quantityUnit: 'units',
        unitPrice: 600,
        totalAmount: 6000,
        date: now,
        paymentMethod: 'UPI',
      ),
    ],
    casHoldings: [
      CasHolding(
        id: 'c1',
        folio: '12345',
        schemeName: 'Nifty 50 Index',
        amc: 'Sample AMC',
        units: 100,
        nav: 120,
        investedValue: 10000,
        currentValue: 12000,
        asOfDate: now,
      ),
    ],
    refunds: [
      RefundRecord(
        id: 'r1',
        source: 'Merchant XYZ',
        reason: 'Failed UPI',
        expectedAmount: 999,
        blockedDate: DateTime(2026, 12, 1),
        rbiTransactionType: RbiTransactionType.upiMerchant,
        utrRef: 'UTR999888',
      ),
    ],
    lendingEntries: [
      LendingEntry(
        id: 'l1',
        counterparty: 'Amit',
        direction: LendingDirection.lent,
        principalAmount: 4000,
        startDate: now,
      ),
    ],
    safekeepingEntries: [
      SafekeepingEntry(
        id: 's1',
        counterparty: 'Priya',
        direction: SafekeepingDirection.given,
        amount: 1500,
        date: now,
      ),
    ],
    autopayMandates: [
      AutopayMandate(
        id: 'a1',
        name: 'Cloud Backup',
        amount: 199,
        billingCycle: 'Monthly',
        nextDebitDate: DateTime(2026, 12, 30),
      ),
    ],
  );
}

void main() {
  group('DataExportService Regular vs CA Report', () {
    test('CA Report JSON enforces accounting separations, schedules, and disclaimer', () async {
      final bundle = _sampleBundle(reportType: ReportType.ca);
      final bytes = await DataExportService.export(
        bundle: bundle,
        format: ExportFormat.json,
      );
      final decoded = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;

      expect(decoded['report_type'], 'ca_report');
      expect(decoded['disclaimer'], contains('does not constitute a statutory audit'));

      final summary = decoded['executive_accounting_summary'] as Map<String, dynamic>;
      // Liquid balance = Cash (5000) + UPI (25000) + Card (-2000) = 28000 (NO investments/lending!)
      expect(summary['closing_liquid_balance'], 28000);
      expect(summary['emergency_expense_excluded_from_budgets'], 1500);
      expect((summary['internal_transfers_excluded_from_pl'] as Map)['volume'], 3000);
      expect((summary['investments_separate'] as Map)['net_invested_principal'], 6000);

      final compliance = decoded['tax_and_compliance_schedules'] as Map<String, dynamic>;
      expect((compliance['gstin_and_bill_references'] as List).length, 1);
      expect((compliance['safekeeping'] as List).length, 1);
      expect((compliance['autopay_mandates'] as List).length, 1);

      final checklist = (decoded['audit_reconciliation_checklist'] as List)
          .cast<Map<String, dynamic>>();
      final areas = checklist.map((e) => e['area'] as String).toList();
      expect(areas, contains('Uncategorized / General Entries'));
      expect(areas, contains('Missing Receipts (>= 500)'));
      expect(areas, contains('Potential Duplicate Entries'));
      expect(areas, contains('Internal Transfer Reconciliation'));
    });

    test('CA Report generates valid bytes across CSV, XLSX, PDF, and TXT', () async {
      final bundle = _sampleBundle(reportType: ReportType.ca);
      final csv = utf8.decode(
        await DataExportService.export(bundle: bundle, format: ExportFormat.csv),
      );
      expect(csv, contains('# MYMONEY CA REPORT'));
      expect(csv, contains('# TRANSFER RECONCILIATION'));
      expect(csv, contains('27AAPFU0939F1ZV'));
      expect(csv, contains('# AUDIT & RECONCILIATION CHECKLIST'));

      final txt = utf8.decode(
        await DataExportService.export(bundle: bundle, format: ExportFormat.txt),
      );
      expect(txt, contains('MYMONEY CHARTERED ACCOUNTANT (CA) REPORT'));
      expect(txt, contains('TRANSFER RECONCILIATION'));
      expect(txt, contains('Disclaimer:'));

      final xlsx = await DataExportService.export(
        bundle: bundle,
        format: ExportFormat.xlsx,
      );
      expect(xlsx.isNotEmpty, isTrue);

      final pdf = await DataExportService.export(
        bundle: bundle,
        format: ExportFormat.pdf,
      );
      expect(pdf.length, greaterThan(500));
    });

    test('Regular Report keeps existing structure unchanged', () async {
      final bundle = _sampleBundle(reportType: ReportType.regular);
      final decoded = jsonDecode(
        utf8.decode(
          await DataExportService.export(
            bundle: bundle,
            format: ExportFormat.json,
          ),
        ),
      ) as Map<String, dynamic>;
      expect(decoded.containsKey('report_type'), isFalse);
      expect(decoded.containsKey('transactions'), isTrue);
      expect(decoded.containsKey('analysis'), isTrue);
    });
  });

  group('ExportDataScreen Report Type, Format & Save Destination', () {
    testWidgets('lets user pick CA Report, choose format, and invokes save handler', (
      tester,
    ) async {
      ReportType? capturedReportType;
      String? capturedFileName;
      String? capturedDialogTitle;
      Uint8List? capturedBytes;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: ExportDataScreen(
            dataLoader: ({
              required startDate,
              required endDate,
              required sections,
              required reportType,
            }) async {
              capturedReportType = reportType;
              return _sampleBundle(reportType: reportType);
            },
            saveFileHandler: ({
              required dialogTitle,
              required fileName,
              required bytes,
            }) async {
              capturedDialogTitle = dialogTitle;
              capturedFileName = fileName;
              capturedBytes = bytes;
              return '/custom/user/folder/$fileName';
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('export_report_type_regular')), findsOneWidget);
      expect(find.byKey(const ValueKey('export_report_type_ca')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('export_report_type_ca')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('export_ca_schedules_card')),
        200,
      );
      expect(find.byKey(const ValueKey('export_ca_schedules_card')), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('export_format_csv')),
        -200,
      );
      await tester.tap(find.byKey(const ValueKey('export_format_csv')));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('export_generate_button')),
        200,
      );
      await tester.tap(find.byKey(const ValueKey('export_generate_button')));
      await tester.pumpAndSettle();

      expect(capturedReportType, ReportType.ca);
      expect(capturedDialogTitle, contains('CA Report'));
      expect(capturedFileName, endsWith('.csv'));
      expect(capturedFileName, contains('ca_report'));
      expect(utf8.decode(capturedBytes!), contains('# MYMONEY CA REPORT'));
      expect(find.textContaining('/custom/user/folder/'), findsAtLeastNWidgets(1));
    });
  });
}
