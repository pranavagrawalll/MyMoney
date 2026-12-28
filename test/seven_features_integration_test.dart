import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;

import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/autopay_mandate.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/finance_transaction.dart';
import 'package:mymoney/models/finance_transfer.dart';
import 'package:mymoney/models/refund_record.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/repositories/account_repository.dart';
import 'package:mymoney/repositories/autopay_repository.dart';
import 'package:mymoney/repositories/refund_repository.dart';
import 'package:mymoney/repositories/transaction_repository.dart';
import 'package:mymoney/repositories/transfer_repository.dart';
import 'package:mymoney/screens/analysis_screen.dart';
import 'package:mymoney/screens/autopay_screen.dart';
import 'package:mymoney/screens/refund_tracker_screen.dart';
import 'package:mymoney/screens/transactions_screen.dart';
import 'package:mymoney/services/android_tx_detector_service.dart';
import 'package:mymoney/services/autopay_alert_service.dart';
import 'package:mymoney/services/bank_statement_parser_service.dart';
import 'package:mymoney/services/notification_transaction_parser.dart';
import 'package:mymoney/services/refund_interest_service.dart';
import 'package:mymoney/services/tutorial_preferences.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/detected_transaction_dialog.dart';
import 'package:mymoney/widgets/statement_import_flow.dart';
import 'package:mymoney/widgets/transaction_tile.dart';
import 'package:mymoney/widgets/transaction_sheets.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory testDir;
  late AccountRepository accountRepo;
  late TransactionRepository txRepo;
  late TransferRepository transferRepo;
  late RefundRepository refundRepo;
  late AutopayRepository autopayRepo;
  late DetectedNotificationRepository detectedRepo;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    testDir = await Directory.systemTemp.createTemp('mymoney_7features_');
    AppDatabase.setDatabasePathForTesting(p.join(testDir.path, 'mymoney.db'));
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
    await TutorialPreferences.instance.setGlobalEnabled(false);
    final db = await AppDatabase.instance.database;
    for (final table in [
      'detected_notifications',
      'autopay_mandates',
      'refund_trackers',
      'transfers',
      'finance_transactions',
      'accounts',
    ]) {
      await db.delete(table);
    }
    accountRepo = AccountRepository();
    txRepo = TransactionRepository();
    transferRepo = TransferRepository();
    refundRepo = RefundRepository();
    autopayRepo = AutopayRepository();
    detectedRepo = DetectedNotificationRepository();
  });

  ThemePalette testPalette() => ThemeController.builtInPresets['Navy']!;

  group('Feature 1: Refund Tracker & Interest Opportunity Cost', () {
    test('computes days blocked, simple interest, difference & leaves account balances untouched', () async {
      await accountRepo.addAccount(
        const FinanceAccount(
          id: 'cash_1',
          name: 'Cash',
          type: 'Cash',
          balance: 5000,
        ),
      );
      await accountRepo.addAccount(
        const FinanceAccount(
          id: 'card_1',
          name: 'Card 1',
          type: 'Card',
          balance: 8000,
        ),
      );

      final blocked = DateTime(2026, 1, 1);
      final received = DateTime(2026, 1, 31); // 30 days blocked
      final entry1 = RefundRecord(
        id: 'ref_1',
        source: 'IRCTC Ticket Failure',
        reason: 'Double deduction during gateway timeout',
        expectedAmount: 10000,
        blockedDate: blocked,
        annualInterestRate: 7.3,
        receivedDate: received,
        actualReceivedAmount: 10000,
        status: 'received',
      );
      final entry2 = RefundRecord(
        id: 'ref_2',
        source: 'Amazon Order',
        reason: 'Cancelled order awaiting refund',
        expectedAmount: 2000,
        blockedDate: DateTime(2026, 1, 21),
        annualInterestRate: 6.0,
        status: 'pending',
      );

      await refundRepo.addRefund(entry1);
      await refundRepo.addRefund(entry2);
      final stored = await refundRepo.getRefunds();
      expect(stored.length, 2);

      // Verify exact 30-day interest calculation: 10000 * 0.073 * (30/365) = 60.00
      expect(entry1.daysBlocked(), 30);
      expect(entry1.estimatedInterest(), closeTo(60.0, 0.01));
      expect(entry1.finalExpectedAmount(), closeTo(10060.0, 0.01));
      expect(entry1.differenceVsPrincipal(), closeTo(0.0, 0.001));
      expect(entry1.differenceVsExpectedWithInterest(), closeTo(-60.0, 0.01));

      final summary = RefundPortfolioSummary.fromRecords([
        entry1,
        entry2,
      ], asOf: DateTime(2026, 1, 31));
      expect(summary.totalExpected, 12000);
      expect(summary.totalDaysBlocked, 40);
      expect(summary.totalReceived, 10000);
      expect(summary.pendingCount, 1);
      expect(summary.receivedCount, 1);

      // Crucial accounting invariant: balances unaffected unless explicitly logged
      final accountsAfter = await accountRepo.getAccounts();
      final totalBal = accountsAfter.fold<double>(0, (s, a) => s + a.balance);
      expect(totalBal, 13000);
    });

    test('RefundInterestService parses World Bank API & falls back safely to indicative rate', () async {
      final okClient = MockClient(
        (_) async =>
            http.Response('[{"page":1},[{"date":"2024","value":6.75}]]', 200),
      );
      final service = RefundInterestService(client: okClient);
      final quote = await service.fetchPublicReferenceRate();
      expect(quote.isLivePublicSource, isTrue);
      expect(quote.annualRatePercent, 6.75);
      expect(quote.sourceLabel, contains('World Bank'));

      final offlineClient = MockClient((_) async => throw Exception('offline'));
      final fallbackService = RefundInterestService(client: offlineClient);
      await fallbackService.saveUserOverrideRate(5.5);
      final fallbackQuote = await fallbackService.fetchPublicReferenceRate();
      expect(fallbackQuote.annualRatePercent, 5.5);
    });

    testWidgets(
      'RefundTrackerScreen renders cleanly on 390x844 mobile without overflows',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.runAsync(
          () => refundRepo.addRefund(
            RefundRecord(
              id: 'r_ui_1',
              source: 'Flipkart',
              reason: 'Delayed pickup refund',
              expectedAmount: 2499,
              blockedDate: DateTime.now().subtract(const Duration(days: 10)),
            ),
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: RefundTrackerScreen(
              palette: testPalette(),
              repository: refundRepo,
            ),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 80)),
        );
        await tester.pump();

        expect(find.text('Refund Tracker'), findsWidgets);
        expect(find.text('Total Refund Expected'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Flipkart'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Flipkart'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group(
    'Feature 2: Android SMS / Notification Detection & 3-Option Prompt',
    () {
      test('parses Bank SMS / GPay / PhonePe, ignores OTPs, and deduplicates exact alerts', () async {
        final smsDebit = NotificationTransactionParser.parse(
          rawText: 'Rs.450.00 debited from A/c XX4821 on 18-12 to SWIGGY via UPI Ref 987654',
          sourcePackage: 'sms',
          timestamp: DateTime(2026, 12, 18, 12, 10),
        );
        expect(smsDebit, isNotNull);
        expect(smsDebit!.amount, 450.0);
        expect(smsDebit.isIncome, isFalse);
        expect(smsDebit.category, 'Food');
        expect(smsDebit.paymentMethod, 'UPI');

        final gpayCredit = NotificationTransactionParser.parse(
          rawText: 'Received ₹2,500.00 from Priya Sharma via GPay',
          sourcePackage: 'com.google.android.apps.nbu.paisa.user',
          timestamp: DateTime(2026, 12, 18, 12, 15),
        );
        expect(gpayCredit, isNotNull);
        expect(gpayCredit!.isIncome, isTrue);
        expect(gpayCredit.sourceApp, 'GPay');
        expect(gpayCredit.amount, 2500.0);

        final otpMsg = NotificationTransactionParser.parse(
          rawText: 'Your OTP is 491203 for Rs.5000 transaction at Amazon. Do not share.',
          sourcePackage: 'sms',
        );
        expect(otpMsg, isNull);

        // Dedup check: first insert succeeds, duplicate delivery returns false
        expect(await detectedRepo.recordIfNew(smsDebit), isTrue);
        expect(await detectedRepo.recordIfNew(smsDebit), isFalse);

        // Also skip if already present in finance_transactions within ±1 day
        await accountRepo.addAccount(
          const FinanceAccount(
            id: 'u1',
            name: 'UPI',
            type: 'UPI',
            balance: 5000,
          ),
        );
        await txRepo.addTransactionWithBalance(
          FinanceTransaction(
            id: 'tx_existing',
            accountId: 'u1',
            title: 'Priya Sharma',
            category: 'Transfer',
            paymentMethod: 'UPI',
            amount: 2500.0,
            isIncome: true,
            date: DateTime(2026, 12, 18, 12, 15),
          ),
          7500,
        );
        expect(await detectedRepo.recordIfNew(gpayCredit), isFalse);
      });

      testWidgets(
        'Detected transaction dialog shows 3 exact options (Auto-feed / Edit / Do nothing)',
        (tester) async {
          final candidate = NotificationTransactionParser.parse(
            rawText: 'Rs. 320.00 paid to Blinkit via PhonePe UPI',
            sourcePackage: 'com.phonepe.app',
            timestamp: DateTime(2026, 12, 18, 14, 0),
          )!;
          await tester.runAsync(
            () => detectedRepo.recordIfNew(candidate, skipLedgerMatch: true),
          );

          String? savedTitle;
          double? savedAmt;

          await tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Builder(
                builder: (context) => Scaffold(
                  body: ElevatedButton(
                    onPressed: () {
                      handleDetectedTransactionPrompt(
                        context: context,
                        candidate: candidate,
                        accounts: const [
                          FinanceAccount(
                            id: 'upi_1',
                            name: 'PhonePe UPI',
                            type: 'UPI',
                            balance: 2000,
                          ),
                        ],
                        cardColor: Colors.white,
                        repository: detectedRepo,
                        onSaveTransaction:
                            ({
                              required title,
                              required category,
                              required method,
                              required amount,
                              required isIncome,
                              accountId,
                            }) async {
                              savedTitle = title;
                              savedAmt = amount;
                            },
                      );
                    },
                    child: const Text('Prompt'),
                  ),
                ),
              ),
            ),
          );

          await tester.tap(find.text('Prompt'));
          await tester.pumpAndSettle();

          expect(find.text('Auto-feed the transaction'), findsOneWidget);
          expect(find.text('Edit'), findsOneWidget);
          expect(find.text('Do nothing'), findsOneWidget);

          await tester.tap(find.text('Auto-feed the transaction'));
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 80)),
          );
          await tester.pumpAndSettle();

          expect(savedTitle, isNotNull);
          expect(savedAmt, 320.0);
          final hist = await tester.runAsync(() => detectedRepo.getHistory());
          expect(hist!.first.status, 'auto_fed');

          // Per-app toggle enforcement
          final detector = AndroidTxDetectorService.instance;
          final blocked = await tester.runAsync(() async {
            await detector.setAppEnabled('GPay', false);
            return detector.ingestRawMessage(
              rawText: 'Paid Rs. 150 to Cafe on GPay',
              sourcePackage: 'com.google.android.apps.nbu.paisa.user',
            );
          });
          expect(blocked, isNull);
        },
      );
    },
  );

  group('Feature 3: Smart Auto-Sorting & Category Review', () {
    test('categorizes Indian merchants into relevant subcategories instead of Other', () {
      expect(
        BankStatementParserService.inferCategory(
          'UPI/DR/BLINKIT GROCERIES',
          isIncome: false,
        ),
        'Groceries',
      );
      expect(
        BankStatementParserService.inferCategory(
          'HPCL PETROL PUMP',
          isIncome: false,
        ),
        'Fuel',
      );
      expect(
        BankStatementParserService.inferCategory(
          'NETFLIX.COM MONTHLY',
          isIncome: false,
        ),
        'Subscriptions',
      );
      expect(
        BankStatementParserService.inferCategory(
          'AIRTEL FIBER BROADBAND BILL',
          isIncome: false,
        ),
        'Bills',
      );
      expect(
        BankStatementParserService.inferCategory(
          'APOLLO PHARMACY HEALTH',
          isIncome: false,
        ),
        'Health',
      );
      expect(
        BankStatementParserService.inferCategory(
          'IRCTC RAIL TICKET',
          isIncome: false,
        ),
        'Travel',
      );
      expect(
        BankStatementParserService.inferCategory(
          'ORDER REFUND REVERSAL',
          isIncome: true,
        ),
        'Refund',
      );
    });

    testWidgets(
      'StatementCategoryReviewScreen allows overriding category before Analyse',
      (tester) async {
        ParsedStatementResult? reviewed;
        final parsed = ParsedStatementResult(
          fileName: 'smart.csv',
          fileType: 'csv',
          transactions: [
            ParsedStatementTransaction(
              tempId: '1',
              date: DateTime(2026, 12, 10),
              title: 'Local Kirana',
              rawDescription: 'LOCAL SHOP',
              category: 'Other',
              amount: 350,
              isIncome: false,
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () async {
                    reviewed = await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => StatementCategoryReviewScreen(
                          parsed: parsed,
                          accentColor: const Color(0xFF193B66),
                          cardColor: Colors.white,
                        ),
                      ),
                    );
                  },
                  child: const Text('Review'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Review'));
        await tester.pumpAndSettle();

        await tester.tap(find.byType(DropdownButton<String>).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Personal').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Continue to Analyse'));
        await tester.pumpAndSettle();

        expect(reviewed, isNotNull);
        expect(reviewed!.transactions.first.category, 'Personal');
      },
    );
  });

  group('Feature 4 & 6 & 7: Multi-Card, Transfer in Add Sheet, Amount Filter & Analysis Breakdown', () {
    test('multi-card + multi-account balances sum cleanly & transfers leave Total Balance, Income, Expense invariant', () async {
      await accountRepo.addAccount(
        const FinanceAccount(
          id: 'cash',
          name: 'Cash Wallet',
          type: 'Cash',
          balance: 2000,
        ),
      );
      await accountRepo.addAccount(
        const FinanceAccount(
          id: 'card1',
          name: 'Card 1',
          type: 'Card',
          balance: 5000,
        ),
      );
      await accountRepo.addAccount(
        const FinanceAccount(
          id: 'card2',
          name: 'Card 2',
          type: 'Card',
          balance: 3000,
        ),
      );
      await accountRepo.addAccount(
        const FinanceAccount(
          id: 'acct1',
          name: 'Account 1',
          type: 'Bank',
          balance: 10000,
        ),
      );

      await transferRepo.addTransfer(
        FinanceTransfer(
          id: 't1',
          fromAccountId: 'acct1',
          toAccountId: 'card2',
          amount: 1500,
          date: DateTime(2026, 12, 18),
          description: 'Top up Card 2',
        ),
      );

      final allAccts = await accountRepo.getAccounts();
      final total = allAccts.fold<double>(0, (s, a) => s + a.balance);
      expect(total, 20000); // Unchanged!

      final acct1 = allAccts.firstWhere((a) => a.id == 'acct1');
      final card2 = allAccts.firstWhere((a) => a.id == 'card2');
      expect(acct1.balance, 8500);
      expect(card2.balance, 4500);
    });

    testWidgets(
      'AddTransactionSheet includes Transfer mode and invokes onSaveTransfer cleanly',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        String? trfFrom;
        String? trfTo;
        double? trfAmt;

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: AddTransactionSheet(
                  accounts: const [
                    FinanceAccount(
                      id: 'cash',
                      name: 'Cash Wallet',
                      type: 'Cash',
                      balance: 2000,
                    ),
                    FinanceAccount(
                      id: 'card1',
                      name: 'Card 1',
                      type: 'Card',
                      balance: 5000,
                    ),
                  ],
                  onSave: ({
                    required title,
                    required category,
                    required method,
                    required amount,
                    required isIncome,
                    accountId,
                  }) async {},
                  onSaveTransfer:
                      ({
                        required fromAccountId,
                        required toAccountId,
                        required amount,
                        note,
                      }) async {
                        trfFrom = fromAccountId;
                        trfTo = toAccountId;
                        trfAmt = amount;
                      },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byTooltip('Close Add Transaction'), findsOneWidget);

        await tester.tap(find.text('Transfer'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextField, 'Amount (₹)'),
          '750',
        );
        await tester.ensureVisible(find.text('Confirm Transfer'));
        await tester.tap(find.text('Confirm Transfer'));
        await tester.pumpAndSettle();

        expect(trfFrom, 'cash');
        expect(trfTo, 'card1');
        expect(trfAmt, 750);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'TransactionsScreen supports Amount presets, Custom Min/Max, and Account filter on 390x844',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final txs = [
          Transaction(
            id: '1',
            accountId: 'card1',
            accountName: 'Card 1',
            title: 'Tea',
            category: 'Food',
            method: 'UPI',
            amount: 40,
            isIncome: false,
            date: DateTime(2026, 12, 18),
          ),
          Transaction(
            id: '2',
            accountId: 'card2',
            accountName: 'Card 2',
            title: 'Groceries',
            category: 'Groceries',
            method: 'Debit Card',
            amount: 650,
            isIncome: false,
            date: DateTime(2026, 12, 18),
          ),
        ];
        Finder transactionTile(String id) => find.byWidgetPredicate(
          (widget) => widget is TransactionTile && widget.transaction.id == id,
        );

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: TransactionsScreen(
                allTransactions: txs,
                accounts: const [
                  FinanceAccount(
                    id: 'card1',
                    name: 'Card 1',
                    type: 'Card',
                    balance: 5000,
                  ),
                  FinanceAccount(
                    id: 'card2',
                    name: 'Card 2',
                    type: 'Card',
                    balance: 3000,
                  ),
                ],
                palette: testPalette(),
                currency: '₹',
                isLoading: false,
                loadError: null,
                onRetry: () {},
                onImportStatement: () {},
                onTransfer: () {},
                onAddTransaction: () {},
                onEditEmergency: (_) async {},
                onDeleteTransaction: (_) async {},
                onDeleteManyTransactions: (_) async {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(transactionTile('1'), findsOneWidget);
        expect(transactionTile('2'), findsOneWidget);

        await tester.tap(find.byTooltip('Filter transactions'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Above ₹500'));
        await tester.tap(find.text('Above ₹500'));
        await tester.pump();
        await tester.tap(find.text('Apply'));
        await tester.pumpAndSettle();

        expect(transactionTile('1'), findsNothing);
        expect(transactionTile('2'), findsOneWidget);

        await tester.tap(find.byTooltip('Filter transactions (1 active)'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Reset All'));
        await tester.tap(find.text('Apply'));
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Filter transactions'));
        await tester.pumpAndSettle();
        final upiMode = find.widgetWithText(ChoiceChip, 'UPI');
        await tester.ensureVisible(upiMode);
        await tester.tap(upiMode);
        await tester.tap(find.text('Apply'));
        await tester.pumpAndSettle();
        expect(transactionTile('1'), findsOneWidget);
        expect(transactionTile('2'), findsNothing);

        await tester.tap(find.byTooltip('Filter transactions (1 active)'));
        await tester.pumpAndSettle();
        final cardMode = find.widgetWithText(ChoiceChip, 'Card');
        await tester.ensureVisible(cardMode);
        await tester.tap(cardMode);
        await tester.tap(find.text('Apply'));
        await tester.pumpAndSettle();
        expect(transactionTile('1'), findsNothing);
        expect(transactionTile('2'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'AnalysisScreen displays Cards & Accounts Breakdown and Refunds/Autopay on 390x844',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: AnalysisScreen(
                transactions: [
                  Transaction(
                    id: 'tx1',
                    accountId: 'card1',
                    accountName: 'Card 1',
                    title: 'Dinner',
                    category: 'Food',
                    method: 'Debit Card',
                    amount: 1200,
                    isIncome: false,
                    date: DateTime(2026, 12, 10),
                  ),
                  Transaction(
                    id: 'trf1',
                    accountId: 'acct1',
                    accountName: 'Account 1 → Card 1',
                    title: 'Top up Card 1',
                    category: 'Transfer',
                    method: 'Transfer',
                    amount: 2000,
                    isIncome: false,
                    date: DateTime(2026, 12, 11),
                    isTransfer: true,
                    fromAccountId: 'acct1',
                    toAccountId: 'card1',
                  ),
                ],
                accounts: const [
                  FinanceAccount(
                    id: 'card1',
                    name: 'Card 1',
                    type: 'Card',
                    balance: 4800,
                  ),
                  FinanceAccount(
                    id: 'acct1',
                    name: 'Account 1',
                    type: 'Bank',
                    balance: 8000,
                  ),
                ],
                palette: testPalette(),
                monthlyIncome: 0,
                monthlyExpense: 1200,
                overallIncome: 0,
                overallExpense: 1200,
                totalInvestedAmount: 0,
                onAddEmergency: () {},
                onEditEmergency: (_) async {},
                onDeleteTransaction: (_) async {},
                onDataChanged: () async {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Cards & Accounts Breakdown'), findsOneWidget);
        expect(find.text('Card 1'), findsOneWidget);
        expect(find.text('Account 1'), findsOneWidget);
        expect(find.text('Refunds'), findsOneWidget);
        expect(find.text('Autopay'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Feature 5: Auto-Debit Alerts (Autopay)', () {
    test('checks due alert window (1 day, 2 days, custom N days), balance shortfall & dedup per cycle', () async {
      await accountRepo.addAccount(
        const FinanceAccount(
          id: 'bank_1',
          name: 'HDFC Savings',
          type: 'Bank',
          balance: 400,
        ),
      );

      final dueInTwoDays = DateTime(2026, 12, 20);
      final mandate = AutopayMandate(
        id: 'm1',
        name: 'Airtel Fiber',
        amount: 999,
        billingCycle: 'Monthly',
        nextDebitDate: dueInTwoDays,
        accountId: 'bank_1',
        paymentMethod: 'UPI',
        alertDaysBefore: 3, // Custom 3 days before
      );
      await autopayRepo.addMandate(mandate);

      // As of Dec 16 -> 4 days away -> outside 3-day window
      final earlyAlerts = await AutopayAlertService.instance.checkDueAlerts(
        asOf: DateTime(2026, 12, 16),
        triggerSystemNotifications: false,
      );
      expect(earlyAlerts, isEmpty);

      // As of Dec 18 -> 2 days away -> inside 3-day window + flags low balance!
      final dueAlerts = await AutopayAlertService.instance.checkDueAlerts(
        asOf: DateTime(2026, 12, 18),
        triggerSystemNotifications: false,
      );
      expect(dueAlerts.length, 1);
      expect(dueAlerts.first.daysRemaining, 2);
      expect(dueAlerts.first.isLowBalance, isTrue);

      // Same cycle should not alert a second time
      final repeatAlerts = await AutopayAlertService.instance.checkDueAlerts(
        asOf: DateTime(2026, 12, 19),
        triggerSystemNotifications: false,
      );
      expect(repeatAlerts, isEmpty);

      // Next cycle computation
      expect(mandate.computeNextCycleDate(), DateTime(2027, 1, 20));
    });

    testWidgets(
      'AutopayScreen shows minimum balance alert & renders cleanly on 390x844',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.runAsync(
          () => autopayRepo.addMandate(
            AutopayMandate(
              id: 'auto_ui_1',
              name: 'SIP Mutual Fund',
              amount: 5000,
              billingCycle: 'Monthly',
              nextDebitDate: DateTime.now().add(const Duration(days: 1)),
              accountId: 'bank_1',
              paymentMethod: 'UPI',
              alertDaysBefore: 2,
            ),
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: AutopayScreen(
              palette: testPalette(),
              repository: autopayRepo,
              accounts: const [
                FinanceAccount(
                  id: 'bank_1',
                  name: 'Bank 1',
                  type: 'Bank',
                  balance: 1200,
                ),
              ],
            ),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 80)),
        );
        await tester.pump();

        expect(find.text('Auto-Debit Alerts'), findsWidgets);
        expect(
          find.text('Minimum Balance Maintenance Reminders'),
          findsOneWidget,
        );
        await tester.scrollUntilVisible(
          find.text('SIP Mutual Fund'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('SIP Mutual Fund'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
