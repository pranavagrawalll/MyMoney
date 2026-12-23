import 'dart:io';

import 'package:excel/excel.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/finance_transaction.dart';
import 'package:mymoney/repositories/account_repository.dart';
import 'package:mymoney/repositories/transaction_repository.dart';
import 'package:mymoney/services/bank_statement_parser_service.dart';
import 'package:mymoney/services/statement_analysis_service.dart';
import 'package:mymoney/widgets/statement_analysis_screen.dart';
import 'package:mymoney/widgets/statement_import_flow.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory testDir;
  late AccountRepository accountRepo;
  late TransactionRepository txRepo;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    testDir = await Directory.systemTemp.createTemp('mymoney_stmt_import_');
    AppDatabase.setDatabasePathForTesting('${testDir.path}/mymoney.db');
  });

  tearDownAll(() async {
    await AppDatabase.instance.close();
    AppDatabase.setDatabasePathForTesting(null);
    if (await testDir.exists()) {
      await testDir.delete(recursive: true);
    }
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    await AppDatabase.instance.close();
    final db = await AppDatabase.instance.database;
    await db.delete('finance_transactions');
    await db.delete('accounts');
    debugDefaultTargetPlatformOverride = null;

    accountRepo = AccountRepository();
    txRepo = TransactionRepository();
    await accountRepo.addAccount(
      const FinanceAccount(
        id: 'acc_cash',
        name: 'Cash',
        type: 'Cash',
        balance: 1000,
      ),
    );
    await accountRepo.addAccount(
      const FinanceAccount(
        id: 'acc_card',
        name: 'Card',
        type: 'Card',
        balance: 5000,
      ),
    );
    await accountRepo.addAccount(
      const FinanceAccount(
        id: 'acc_upi',
        name: 'UPI',
        type: 'UPI',
        balance: 2000,
      ),
    );
  });

  tearDown(() async {
    await AppDatabase.instance.close();
  });

  group('BankStatementParserService', () {
    test('rejects statements larger than the import limit', () async {
      final oversized = Uint8List(
        BankStatementParserService.maxImportFileBytes + 1,
      );

      await expectLater(
        BankStatementParserService.parseBytes(
          bytes: oversized,
          fileName: 'large.csv',
        ),
        throwsArgumentError,
      );
    });

    test('parses bank CSV with preamble lines, Debit/Credit columns, and infers categories', () async {
      const csv = '''
Account Statement,Account No: 1234567890
Currency,INR
Date,Narration,Withdrawal Amt,Deposit Amt,Closing Balance
01/12/2026,NEFT/SALARY ACME CORP,,50000.00,60000.00
03/12/2026,"UPI/SWIGGY ORDER 9988","450.50",,59549.50
05/12/2026,"POS/AMAZON INDIA","1,250.00",,58299.50
''';
      final result = await BankStatementParserService.parseBytes(
        bytes: Uint8List.fromList(csv.codeUnits),
        fileName: 'hdfc_dec.csv',
      );

      expect(result.fileType, 'csv');
      expect(result.transactions.length, 3);
      expect(result.transactions[0].isIncome, isTrue);
      expect(result.transactions[0].amount, 50000.0);
      expect(result.transactions[0].category, 'Salary');

      expect(result.transactions[1].isIncome, isFalse);
      expect(result.transactions[1].amount, 450.50);
      expect(result.transactions[1].category, 'Food');
      expect(result.transactions[1].suggestedMethod, 'UPI');

      expect(result.transactions[2].amount, 1250.0);
      expect(result.transactions[2].category, 'Shopping');
      expect(result.transactions[2].suggestedMethod, 'Card');
    });

    test('parses Excel .xlsx statement bytes accurately', () async {
      final excel = Excel.createExcel();
      final sheet = excel[excel.getDefaultSheet()!];
      sheet.appendRow([
        TextCellValue('Txn Date'),
        TextCellValue('Description'),
        TextCellValue('Amount'),
        TextCellValue('Type'),
      ]);
      sheet.appendRow([
        TextCellValue('2026-12-02'),
        TextCellValue('UPI/ZOMATO DINING'),
        DoubleCellValue(620.0),
        TextCellValue('DR'),
      ]);
      sheet.appendRow([
        TextCellValue('2026-12-04'),
        TextCellValue('CLIENT PAYMENT CONSULTING'),
        DoubleCellValue(15000.0),
        TextCellValue('CR'),
      ]);
      final bytes = Uint8List.fromList(excel.encode()!);

      final result = await BankStatementParserService.parseBytes(
        bytes: bytes,
        fileName: 'bank_dec.xlsx',
      );

      expect(result.fileType, 'xlsx');
      expect(result.transactions.length, 2);
      expect(result.transactions[0].amount, 620.0);
      expect(result.transactions[0].isIncome, isFalse);
      expect(result.transactions[0].category, 'Food');
      expect(result.transactions[1].amount, 15000.0);
      expect(result.transactions[1].isIncome, isTrue);
    });

    test('parses PDF statement bytes via Syncfusion text extractor and running balance delta', () async {
      final pdfDoc = pw.Document();
      pdfDoc.addPage(
        pw.Page(
          build: (_) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('Date Description Withdrawal Deposit Balance'),
              pw.Text(
                '01/12/2026 OPENING SALARY CREDIT 0.00 25,000.00 35,000.00',
              ),
              pw.Text('02/12/2026 UBER TRIP AIRPORT 640.00 0.00 34,360.00'),
              pw.Text('04/12/2026 APOLLO PHARMACY 320.50 Dr 34,039.50'),
            ],
          ),
        ),
      );
      final pdfBytes = await pdfDoc.save();

      final result = await BankStatementParserService.parseBytes(
        bytes: pdfBytes,
        fileName: 'statement.pdf',
      );

      expect(result.fileType, 'pdf');
      expect(result.transactions.length, 3);
      expect(result.transactions[0].isIncome, isTrue);
      expect(result.transactions[0].amount, 25000.0);
      expect(result.transactions[1].isIncome, isFalse);
      expect(result.transactions[1].amount, 640.0);
      expect(result.transactions[1].category, 'Travel');
      expect(result.transactions[2].isIncome, isFalse);
      expect(result.transactions[2].amount, 320.50);
      expect(result.transactions[2].category, 'Health');
    });

    test('parses PhonePe PDF statement text (MMM DD YYYY, wrapped lines, DEBIT/CREDIT, whole-rupee and stripped glyph amounts)', () {
      const phonePeText = '''
Transaction Statement for +91 0000000000
Dec 01, 2026 - Dec 16, 2026
Date Transaction Details Type Amount
Dec 15, 2026
08:42 pm
Paid to Swiggy
Transaction ID T000000000000000000
UTR No. 000000000000
Paid by XXXXXX0000
DEBIT
INR 450
Dec 14, 2026
01:15 pm
Received from Sample User
Transaction ID T000000000000000000
UTR No. 000000000000
Credited to XX0000
CREDIT
?1,500
Dec 12, 2026 Paid to Uber India DEBIT 280.50
Page 1 of 1
This is a system generated statement
''';
      final result = BankStatementParserService.parsePdfExtractedText(
        phonePeText,
        fileName: 'PhonePe_Statement.pdf',
      );

      expect(result.transactions.length, 3);
      expect(result.transactions[0].date, DateTime(2026, 12, 15));
      expect(result.transactions[0].title, 'Paid to Swiggy');
      expect(result.transactions[0].isIncome, isFalse);
      expect(result.transactions[0].amount, 450.0);
      expect(result.transactions[0].category, 'Food');
      expect(result.transactions[0].suggestedMethod, 'UPI');

      expect(result.transactions[1].date, DateTime(2026, 12, 14));
      expect(result.transactions[1].title, 'Received from Sample User');
      expect(result.transactions[1].isIncome, isTrue);
      expect(result.transactions[1].amount, 1500.0);
      expect(result.transactions[1].suggestedMethod, 'UPI');

      expect(result.transactions[2].date, DateTime(2026, 12, 12));
      expect(result.transactions[2].title, 'Paid to Uber India');
      expect(result.transactions[2].isIncome, isFalse);
      expect(result.transactions[2].amount, 280.50);
      expect(result.transactions[2].category, 'Travel');
    });

    test('parses column-positioned PhonePe table binary PDF bytes cleanly via visual row clustering', () async {
      final pdfDoc = pw.Document();
      pdfDoc.addPage(
        pw.Page(
          build: (_) => pw.Stack(
            children: [
              // Put amounts column FIRST in PDF stream and dates LAST to simulate out-of-order stream.
              pw.Positioned(
                left: 410,
                top: 80,
                child: pw.Text('DEBIT Rs. 725'),
              ),
              pw.Positioned(
                left: 410,
                top: 140,
                child: pw.Text('CREDIT Rs. 2,000'),
              ),
              pw.Positioned(
                left: 160,
                top: 80,
                child: pw.Text('Paid to Zomato'),
              ),
              pw.Positioned(
                left: 160,
                top: 140,
                child: pw.Text('Received from Priya'),
              ),
              pw.Positioned(left: 20, top: 80, child: pw.Text('Dec 15, 2026')),
              pw.Positioned(left: 20, top: 140, child: pw.Text('Dec 16, 2026')),
            ],
          ),
        ),
      );
      final pdfBytes = await pdfDoc.save();

      final result = await BankStatementParserService.parseBytes(
        bytes: pdfBytes,
        fileName: 'PhonePe_Table.pdf',
      );

      expect(result.transactions.length, 2);
      expect(result.transactions[0].date, DateTime(2026, 12, 15));
      expect(result.transactions[0].title, 'Paid to Zomato');
      expect(result.transactions[0].isIncome, isFalse);
      expect(result.transactions[0].amount, 725.0);
      expect(result.transactions[1].date, DateTime(2026, 12, 16));
      expect(result.transactions[1].title, 'Received from Priya');
      expect(result.transactions[1].isIncome, isTrue);
      expect(result.transactions[1].amount, 2000.0);
    });

    test('detects exact-date and ±1 day duplicate matches by date, direction, and amount', () {
      final existing = [
        FinanceTransaction(
          id: 'ex_1',
          accountId: 'acc_upi',
          title: 'Swiggy Order',
          category: 'Food',
          paymentMethod: 'UPI',
          amount: 450.0,
          isIncome: false,
          date: DateTime(2026, 12, 10),
        ),
        FinanceTransaction(
          id: 'ex_2',
          accountId: 'acc_card',
          title: 'Metro Pass',
          category: 'Travel',
          paymentMethod: 'Card',
          amount: 800.0,
          isIncome: false,
          date: DateTime(2026, 12, 5),
        ),
      ];

      final exactDup = ParsedStatementTransaction(
        tempId: 'c1',
        date: DateTime(2026, 12, 10),
        title: 'SWIGGY',
        rawDescription: 'UPI/SWIGGY',
        category: 'Food',
        amount: 450.0,
        isIncome: false,
      );
      final nearDup = ParsedStatementTransaction(
        tempId: 'c2',
        date: DateTime(2026, 12, 11),
        title: 'SWIGGY LATE',
        rawDescription: 'UPI/SWIGGY',
        category: 'Food',
        amount: 450.0,
        isIncome: false,
      );
      final twoDaysAway = ParsedStatementTransaction(
        tempId: 'c3',
        date: DateTime(2026, 12, 12),
        title: 'SWIGGY',
        rawDescription: 'UPI/SWIGGY',
        category: 'Food',
        amount: 450.0,
        isIncome: false,
      );
      final oppositeType = ParsedStatementTransaction(
        tempId: 'c4',
        date: DateTime(2026, 12, 10),
        title: 'SWIGGY REFUND',
        rawDescription: 'REFUND',
        category: 'Shopping',
        amount: 450.0,
        isIncome: true,
      );

      final mExact = BankStatementParserService.findPotentialDuplicates(
        candidate: exactDup,
        existingTransactions: existing,
      );
      expect(mExact.length, 1);
      expect(mExact.first.isExactDate, isTrue);

      final mNear = BankStatementParserService.findPotentialDuplicates(
        candidate: nearDup,
        existingTransactions: existing,
      );
      expect(mNear.length, 1);
      expect(mNear.first.dayDifference, 1);
      expect(mNear.first.isExactDate, isFalse);

      expect(
        BankStatementParserService.findPotentialDuplicates(
          candidate: twoDaysAway,
          existingTransactions: existing,
        ),
        isEmpty,
      );
      expect(
        BankStatementParserService.findPotentialDuplicates(
          candidate: oppositeType,
          existingTransactions: existing,
        ),
        isEmpty,
      );
    });
  });

  group('TransactionRepository.importStatementBatch', () {
    test('commits inserts & duplicate replacements atomically and preserves Cash+Card+UPI balances', () async {
      final oldDup = FinanceTransaction(
        id: 'tx_existing_1',
        accountId: 'acc_cash',
        title: 'Old Coffee',
        category: 'Food',
        paymentMethod: 'Cash',
        amount: 150.0,
        isIncome: false,
        date: DateTime(2026, 12, 10),
      );
      // Apply initial cash expense cleanly: cash drops from 1000 to 850.
      await txRepo.addTransactionWithBalance(oldDup, 850.0);

      final batchResult = await txRepo.importStatementBatch(
        toInsert: [
          FinanceTransaction(
            id: 'tx_new_income',
            accountId: 'acc_upi',
            title: 'Freelance Payout',
            category: 'Work',
            paymentMethod: 'UPI',
            amount: 3000.0,
            isIncome: true,
            date: DateTime(2026, 12, 11),
          ),
          FinanceTransaction(
            id: 'tx_new_card',
            accountId: 'acc_card',
            title: 'Amazon Shopping',
            category: 'Shopping',
            paymentMethod: 'Card',
            amount: 1200.0,
            isIncome: false,
            date: DateTime(2026, 12, 12),
          ),
        ],
        toReplace: [
          // Reassign replaced duplicate from Cash (-150) to Card (-200).
          FinanceTransaction(
            id: 'tx_existing_1',
            accountId: 'acc_card',
            title: 'Starbucks Coffee',
            category: 'Food',
            paymentMethod: 'Card',
            amount: 200.0,
            isIncome: false,
            date: DateTime(2026, 12, 10),
          ),
        ],
      );

      expect(batchResult.inserted, 2);
      expect(batchResult.replaced, 1);

      final cash = await accountRepo.getAccountById('acc_cash');
      final card = await accountRepo.getAccountById('acc_card');
      final upi = await accountRepo.getAccountById('acc_upi');
      // Cash restored from 850 -> 1000
      expect(cash!.balance, 1000.0);
      // Card: 5000 - 1200 - 200 = 3600
      expect(card!.balance, 3600.0);
      // UPI: 2000 + 3000 = 5000
      expect(upi!.balance, 5000.0);

      final all = await txRepo.getTransactions();
      expect(all.length, 3);
      expect(
        all.firstWhere((t) => t.id == 'tx_existing_1').title,
        'Starbucks Coffee',
      );
    });

    test(
      'rolls back entire batch on invalid account so balances remain untouched',
      () async {
        await expectLater(
          () => txRepo.importStatementBatch(
            toInsert: [
              FinanceTransaction(
                id: 'good_tx',
                accountId: 'acc_upi',
                title: 'Valid Row',
                category: 'Work',
                paymentMethod: 'UPI',
                amount: 500.0,
                isIncome: true,
                date: DateTime(2026, 12, 12),
              ),
              FinanceTransaction(
                id: 'bad_tx',
                accountId: 'missing_account_id',
                title: 'Invalid Account Row',
                category: 'Other',
                paymentMethod: 'Cash',
                amount: 100.0,
                isIncome: false,
                date: DateTime(2026, 12, 12),
              ),
            ],
          ),
          throwsStateError,
        );

        expect((await accountRepo.getAccountById('acc_upi'))!.balance, 2000.0);
        expect(await txRepo.getTransactions(), isEmpty);
      },
    );
  });

  group('StatementAnalysisReport & StatementPdfExporter', () {
    test('computes cashflow metrics, categories, histogram, merchants and generates PDF bytes', () async {
      final parsed = ParsedStatementResult(
        fileName: 'test_stmt.csv',
        fileType: 'csv',
        transactions: [
          ParsedStatementTransaction(
            tempId: '1',
            date: DateTime(2026, 11, 1),
            title: 'Salary',
            rawDescription: 'NEFT/SALARY',
            category: 'Work',
            amount: 40000,
            isIncome: true,
          ),
          ParsedStatementTransaction(
            tempId: '2',
            date: DateTime(2026, 11, 5),
            title: 'Swiggy',
            rawDescription: 'UPI/SWIGGY',
            category: 'Food',
            amount: 1000,
            isIncome: false,
          ),
          ParsedStatementTransaction(
            tempId: '3',
            date: DateTime(2026, 12, 2),
            title: 'Swiggy',
            rawDescription: 'UPI/SWIGGY',
            category: 'Food',
            amount: 1500,
            isIncome: false,
          ),
          ParsedStatementTransaction(
            tempId: '4',
            date: DateTime(2026, 12, 3),
            title: 'Airtel Broadband',
            rawDescription: 'UPI/AIRTEL',
            category: 'Bills',
            amount: 1500,
            isIncome: false,
          ),
        ],
      );

      final report = StatementAnalysisReport.fromParsed(parsed);
      expect(report.totalIncome, 40000);
      expect(report.totalExpense, 4000);
      expect(report.netCashflow, 36000);
      expect(report.savingsRatePercent, closeTo(90.0, 0.01));
      expect(report.periodBuckets.length, 2); // 2026-11 and 2026-12
      expect(report.cumulativeCashflow.last.cumulative, 36000);
      expect(report.categoryBreakdown.first.category, 'Food');
      expect(report.categoryBreakdown.first.amount, 2500);
      expect(report.histogramBins, isNotEmpty);
      expect(report.topMerchants.first.merchant, 'Swiggy');
      expect(report.topMerchants.first.count, 2);

      final pdfBytes = await StatementPdfExporter.buildReportPdf(
        report: report,
        selectedSections: StatementReportSection.values.toSet(),
      );
      expect(pdfBytes.length, greaterThan(1000));
      // Valid PDF magic header "%PDF-"
      expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');

      // Database should remain completely untouched by Mode 2 analysis.
      expect(await txRepo.getTransactions(), isEmpty);
    });
  });

  group('Bank statement UI flows', () {
    testWidgets(
      'Mode 1 Auto Feed review flags duplicates, resolves Replace Existing, and updates DB atomically',
      (WidgetTester tester) async {
        final existing = FinanceTransaction(
          id: 'existing_dup_1',
          accountId: 'acc_upi',
          title: 'Swiggy Old',
          category: 'Food',
          paymentMethod: 'UPI',
          amount: 350.0,
          isIncome: false,
          date: DateTime(2026, 12, 10),
        );
        await tester.runAsync(
          () => txRepo.addTransactionWithBalance(existing, 1650.0),
        );

        final accounts = (await tester.runAsync(
          () => accountRepo.getAccounts(),
        ))!;
        final existingList = (await tester.runAsync(
          () => txRepo.getTransactions(),
        ))!;

        final parsed = ParsedStatementResult(
          fileName: 'dec.csv',
          fileType: 'csv',
          transactions: [
            ParsedStatementTransaction(
              tempId: 'r1',
              date: DateTime(2026, 12, 11),
              title: 'Swiggy New',
              rawDescription: 'UPI/SWIGGY',
              category: 'Food',
              amount: 350.0,
              isIncome: false,
              suggestedMethod: 'UPI',
            ),
            ParsedStatementTransaction(
              tempId: 'r2',
              date: DateTime(2026, 12, 12),
              title: 'Client Stipend',
              rawDescription: 'NEFT/STIPEND',
              category: 'Work',
              amount: 2500.0,
              isIncome: true,
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: StatementAutoFeedReviewScreen(
              parsed: parsed,
              accounts: accounts,
              existingTransactions: existingList,
              transactionRepository: txRepo,
              accentColor: const Color(0xFF193B66),
              cardColor: Colors.white,
            ),
          ),
        );
        await tester.pump();

        expect(find.text('1 Flagged Duplicates'), findsOneWidget);
        expect(find.textContaining('±1 day match'), findsOneWidget);

        // Change duplicate resolution from Skip -> Replace Existing.
        await tester.tap(find.text('Replace Existing'));
        await tester.pump();

        expect(find.text('Import (2)'), findsOneWidget);
        await tester.tap(find.text('Import (2)'));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 250)),
        );
        await tester.pump();

        final saved = (await tester.runAsync(() => txRepo.getTransactions()))!;
        expect(saved.length, 2);
        expect(
          saved.firstWhere((t) => t.id == 'existing_dup_1').title,
          'Swiggy New',
        );
        expect(
          (await tester.runAsync(() => accountRepo.getAccountById('acc_upi')))!
              .balance,
          1650.0 + 2500.0,
        );
      },
    );

    testWidgets(
      '2-Option Mode Popup and Section Picker dialog allow mode & chart selection',
      (WidgetTester tester) async {
        final parsed = ParsedStatementResult(
          fileName: 'bank_nov.csv',
          fileType: 'csv',
          transactions: [
            ParsedStatementTransaction(
              tempId: '1',
              date: DateTime(2026, 11, 15),
              title: 'Rent',
              rawDescription: 'NEFT RENT',
              category: 'Bills',
              amount: 12000,
              isIncome: false,
            ),
          ],
        );

        StatementImportMode? pickedMode;
        Set<StatementReportSection>? pickedSections;

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => Scaffold(
                body: Column(
                  children: [
                    ElevatedButton(
                      onPressed: () async {
                        pickedMode = await showStatementImportModeDialog(
                          context,
                          parsed,
                        );
                      },
                      child: const Text('Open Mode'),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        pickedSections = await showStatementReportSectionPicker(
                          context,
                        );
                      },
                      child: const Text('Open Sections'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Mode'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Auto feed'), findsOneWidget);
        expect(find.text('Analyse'), findsOneWidget);
        expect(find.text('Do nothing'), findsOneWidget);
        await tester.tap(find.text('Analyse'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(pickedMode, StatementImportMode.analyse);

        await tester.tap(find.text('Open Sections'));
        await tester.pump(const Duration(milliseconds: 300));
        // Uncheck Histogram before confirming.
        await tester.tap(
          find.text(StatementReportSection.amountHistogram.title),
        );
        await tester.pump();
        await tester.tap(find.text('View Analysis'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(pickedSections, isNotNull);
        expect(pickedSections!.length, 4);
        expect(
          pickedSections!.contains(StatementReportSection.amountHistogram),
          isFalse,
        );
      },
    );

    testWidgets(
      'Mode 2 Standalone Analysis renders selected sections & Export as PDF button cleanly',
      (WidgetTester tester) async {
        final parsed = ParsedStatementResult(
          fileName: 'analysis.csv',
          fileType: 'csv',
          transactions: [
            ParsedStatementTransaction(
              tempId: '1',
              date: DateTime(2026, 12, 1),
              title: 'Paycheck',
              rawDescription: 'SALARY',
              category: 'Work',
              amount: 10000,
              isIncome: true,
            ),
            ParsedStatementTransaction(
              tempId: '2',
              date: DateTime(2026, 12, 2),
              title: 'Groceries',
              rawDescription: 'BLINKIT',
              category: 'Food',
              amount: 1200,
              isIncome: false,
            ),
          ],
        );
        final report = StatementAnalysisReport.fromParsed(parsed);

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: StatementAnalysisScreen(
              report: report,
              parsedSource: parsed,
              initialSections: const {
                StatementReportSection.incomeExpenseBar,
                StatementReportSection.topMerchantsTable,
              },
              accentColor: const Color(0xFF193B66),
              cardColor: Colors.white,
              chartColor: const Color(0xFF3D78B8),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Export as PDF'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Executive Financial Insights'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Executive Financial Insights'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text(StatementReportSection.incomeExpenseBar.title),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          find.text(StatementReportSection.incomeExpenseBar.title),
          findsOneWidget,
        );

        // Open Customize modal and adjust granularity & bin count cleanly.
        await tester.tap(find.byTooltip('Customize charts & bins'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Customize Charts & PDF Report'), findsOneWidget);
        await tester.tap(find.text('Weekly').last);
        await tester.tap(find.text('8 bins'));
        await tester.tap(find.text('Apply'));
        await tester.pump(const Duration(milliseconds: 300));

        await tester.scrollUntilVisible(
          find.text(StatementReportSection.topMerchantsTable.title),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          find.text(StatementReportSection.topMerchantsTable.title),
          findsOneWidget,
        );
        await tester.scrollUntilVisible(
          find.textContaining('Largest Transactions'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        // Unselected sections should not render.
        expect(
          find.text(StatementReportSection.amountHistogram.title),
          findsNothing,
        );
        expect(find.text('BLINKIT'), findsNothing);
        expect(find.text('Groceries'), findsNWidgets(2));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
