import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mymoney/models/cas_holding.dart';
import 'package:mymoney/models/category_rule.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/finance_transaction.dart';
import 'package:mymoney/models/household_group.dart';
import 'package:mymoney/models/lending_entry.dart';
import 'package:mymoney/models/transaction_split.dart';
import 'package:mymoney/services/bill_scan_service.dart';
import 'package:mymoney/services/cas_pdf_parser_service.dart';
import 'package:mymoney/services/currency_exchange_service.dart';
import 'package:mymoney/services/data_export_service.dart';
import 'package:mymoney/services/locale_service.dart';
import 'package:mymoney/services/multi_currency_ledger.dart';
import 'package:mymoney/services/smart_rules_engine.dart';

void main() {
  group('Lending & Loan Amortization', () {
    test('calculates simple and compound interest accurately', () {
      final start = DateTime(2025, 1, 1);
      final due = DateTime(2026, 1, 1); // 365 days = 1 year
      final simple = LendingEntry(
        id: 'l1',
        counterparty: 'Rahul',
        direction: LendingDirection.lent,
        principalAmount: 10000,
        interestRate: 10,
        interestType: LendingInterestType.simple,
        startDate: start,
        dueDate: due,
        repayments: [
          LendingRepayment(
            id: 'r1',
            lendingId: 'l1',
            amount: 4000,
            repaymentDate: DateTime(2025, 6, 1),
          ),
        ],
      );
      expect(simple.calculateInterest(asOf: due), closeTo(1000.0, 0.05));
      expect(simple.totalPayable(asOf: due), closeTo(11000.0, 0.05));
      expect(simple.remainingBalance(asOf: due), closeTo(7000.0, 0.05));

      final compound = simple.copyWith(
        interestType: LendingInterestType.compound,
      );
      final twoYears = DateTime(2027, 1, 1);
      expect(compound.calculateInterest(asOf: twoYears), closeTo(2100.0, 2.0));
    });

    test('triggers custom reminder window and overdue status', () {
      final due = DateTime(2026, 12, 26);
      final entry = LendingEntry(
        id: 'l2',
        counterparty: 'Amit',
        direction: LendingDirection.borrowed,
        principalAmount: 5000,
        startDate: DateTime(2026, 12, 1),
        dueDate: due,
        reminderDaysBefore: 3,
      );
      expect(entry.isWithinReminderWindow(asOf: DateTime(2026, 12, 23)), isTrue);
      expect(entry.isWithinReminderWindow(asOf: DateTime(2026, 12, 20)), isFalse);
      expect(entry.isOverdue(asOf: DateTime(2026, 12, 27)), isTrue);
    });

    test('computes EMI and full reducing-balance amortization schedule', () {
      final result = LoanAmortizationResult.calculate(
        principal: 100000,
        annualRatePercent: 12,
        tenureMonths: 12,
      );
      expect(result.emi, closeTo(8884.88, 0.1));
      expect(result.schedule.length, 12);
      expect(result.schedule.last.remainingBalance, 0.0);
      expect(result.totalInterest, greaterThan(6000));
    });
  });

  group('Split Transactions validation', () {
    test('accepts balanced splits and rejects mismatched totals', () {
      final ok = TransactionSplit.validateSplits(
        transactionTotal: 500,
        splits: const [
          TransactionSplit(
            id: 's1',
            transactionId: 'tx1',
            label: 'Groceries',
            category: 'Groceries',
            tags: ['home'],
            amount: 320,
          ),
          TransactionSplit(
            id: 's2',
            transactionId: 'tx1',
            label: 'Medicine',
            category: 'Health',
            amount: 180,
          ),
        ],
      );
      expect(ok, isNull);

      final shortErr = TransactionSplit.validateSplits(
        transactionTotal: 500,
        splits: const [
          TransactionSplit(
            id: 's1',
            transactionId: 'tx1',
            label: 'Groceries',
            category: 'Groceries',
            amount: 400,
          ),
        ],
      );
      expect(shortErr, contains('short by'));

      final overErr = TransactionSplit.validateSplits(
        transactionTotal: 500,
        splits: const [
          TransactionSplit(
            id: 's1',
            transactionId: 'tx1',
            label: 'Groceries',
            category: 'Groceries',
            amount: 600,
          ),
        ],
      );
      expect(overErr, contains('exceed total'));
    });
  });

  group('Smart Rules & AI Engine', () {
    test('cleans messy UPI merchant strings', () {
      expect(
        SmartRulesEngine.cleanPayeeName('UPI/DR/429812345/SWIGGY@ICICI/Food'),
        'Swiggy',
      );
      expect(
        SmartRulesEngine.cleanPayeeName('POS-DMART_SUPERMARKET-998877'),
        'Dmart Supermarket',
      );
    });

    test('prioritizes custom regex/prefix/contains rules over defaults', () {
      final rules = [
        const CategoryRule(
          id: 'r1',
          pattern: 'SWIGGY*',
          matchType: RuleMatchType.contains,
          category: 'Work Meals',
          tags: ['reimbursable'],
          priority: 10,
        ),
        const CategoryRule(
          id: 'r2',
          pattern: '^UBER',
          matchType: RuleMatchType.regex,
          category: 'Office Commute',
          priority: 5,
        ),
      ];
      final swiggy = SmartRulesEngine.suggest(
        text: 'UPI/DR/112233/SWIGGY@OKAXIS',
        customRules: rules,
      );
      expect(swiggy.category, 'Work Meals');
      expect(swiggy.tags, contains('reimbursable'));

      final uber = SmartRulesEngine.suggest(
        text: 'UBER INDIA TRIP',
        customRules: rules,
      );
      expect(uber.category, 'Office Commute');
    });
  });

  group('Multi-Currency Ledger FX', () {
    test('converts foreign accounts into base display currency', () {
      final snapshot = CurrencyRateSnapshot(
        base: 'INR',
        rateDate: '2026-12-23',
        rates: const {'INR': 1.0, 'USD': 0.012, 'EUR': 0.011},
        fetchedAt: DateTime(2026, 12, 23),
      );
      final converted = MultiCurrencyLedger.convertAmount(
        amount: 12,
        fromCurrency: 'USD',
        toCurrency: 'INR',
        snapshot: snapshot,
      );
      expect(converted, closeTo(1000.0, 0.01));

      final acc = const FinanceAccount(
        id: 'a1',
        name: 'USD Wallet',
        type: 'Bank',
        balance: 12,
        currency: 'USD',
      );
      expect(acc.currency, 'USD');
    });
  });

  group('CAS PDF Parser & XIRR', () {
    test('extracts CAMS folio, units, NAV, and calculates XIRR', () {
      const sampleCas = '''
      CAMS Consolidated Account Statement
      Folio No: 1234567/89
      HDFC Mutual Fund
      HDFC Index Fund Nifty 50 Direct - ISIN: INF179KC1KT4
      100.500 200.25 20125.13
      ''';
      final result = CasPdfParserService.parseExtractedText(
        text: sampleCas,
        fileName: 'cams_cas.pdf',
        asOfDate: DateTime(2026, 12, 1),
      );
      expect(result.sourceProvider, 'CAMS');
      expect(result.holdings.length, 1);
      expect(result.holdings.first.folio, '1234567/89');
      expect(result.holdings.first.isin, 'INF179KC1KT4');
      expect(result.holdings.first.currentValue, closeTo(20125.13, 0.01));

      final xirr = CasPdfParserService.calculateXirr([
        CasCashflow(date: DateTime(2025, 1, 1), amount: -10000),
        CasCashflow(date: DateTime(2026, 1, 1), amount: 11200),
      ]);
      expect(xirr, isNotNull);
      expect(xirr!, closeTo(12.0, 0.2));
    });
  });

  group('Household Group Splitting & Settle-Up', () {
    test('computes minimum settle-up transfers accurately', () {
      final group = HouseholdGroup(
        id: 'g1',
        name: 'Home',
        members: const ['Alice', 'Bob', 'Carol'],
        createdAt: DateTime(2026, 12, 1),
        expenses: [
          HouseholdExpense(
            id: 'e1',
            groupId: 'g1',
            description: 'Groceries',
            amount: 900,
            paidBy: 'Alice',
            splitAmong: const ['Alice', 'Bob', 'Carol'],
            expenseDate: DateTime(2026, 12, 2),
          ),
        ],
      );
      final balances = group.memberBalances;
      expect(balances['Alice'], closeTo(600, 0.01));
      expect(balances['Bob'], closeTo(-300, 0.01));
      expect(balances['Carol'], closeTo(-300, 0.01));
      final transfers = group.computeSettlements();
      expect(transfers.length, 2);
    });
  });

  group('Bill Scan OCR & Export', () {
    test('extracts merchant, date, total, and line items from real OCR text', () {
      const receipt = '''
      DMart SuperMarket
      Date: 15/12/2026
      Milk Packet 60.00
      Shampoo Bottle 240.00
      Grand Total: Rs. 300.00
      ''';
      final parsed = BillScanService.parseOcrText(receipt);
      expect(parsed.merchant.toLowerCase(), contains('dmart'));
      expect(parsed.amount, closeTo(300.0, 0.01));
      expect(parsed.date.day, 15);
      expect(parsed.lineItems.length, 2);
    });

    test('exports JSON, CSV, Excel, and PDF bytes', () async {
      final bundle = ExportDataBundle(
        startDate: DateTime(2026, 1, 1),
        endDate: DateTime(2026, 12, 31),
        sections: ExportSection.values.toSet(),
        transactions: [
          FinanceTransaction(
            id: 't1',
            title: 'Swiggy',
            category: 'Food',
            paymentMethod: 'UPI',
            amount: 420,
            isIncome: false,
            date: DateTime(2026, 12, 10),
          ),
        ],
      );
      final jsonBytes = await DataExportService.export(
        bundle: bundle,
        format: ExportFormat.json,
      );
      expect(jsonDecode(utf8.decode(jsonBytes))['transactions'], isNotEmpty);

      final csvBytes = await DataExportService.export(
        bundle: bundle,
        format: ExportFormat.csv,
      );
      expect(utf8.decode(csvBytes), contains('Swiggy'));

      final xlsxBytes = await DataExportService.export(
        bundle: bundle,
        format: ExportFormat.xlsx,
      );
      expect(xlsxBytes, isNotEmpty);

      final pdfBytes = await DataExportService.export(
        bundle: bundle,
        format: ExportFormat.pdf,
      );
      expect(pdfBytes.length, greaterThan(500));
    });
  });

  group('Locale Service', () {
    test('suggests regional language and currency defaults', () {
      expect(LocaleService.suggestFromRegion('MH').locale.languageCode, 'mr');
      expect(LocaleService.suggestFromRegion('DL').locale.languageCode, 'hi');
      expect(LocaleService.suggestFromRegion('US').currency, 'USD');
    });
  });
}
