import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/auth/services/auth_service.dart';
import 'package:mymoney/features/auth/widgets/welcome_splash_screen.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/screens/launcher_view_screen.dart';
import 'package:mymoney/screens/more_screen.dart';
import 'package:mymoney/services/bank_statement_parser_service.dart';
import 'package:mymoney/services/statement_analysis_service.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/statement_analysis_screen.dart';
import 'package:mymoney/widgets/statement_drop_zone_dialog.dart';
import 'package:mymoney/widgets/statement_import_progress_dialog.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PDF/OCR accuracy vs CSV/XLS', () {
    test('does not misread running balances, account/UTR numbers, or summary totals as debits', () {
      const ocrText = '''
Statement of Account
Account No: 50100982123456
IFSC Code: HDFC0001234
Opening Balance 1,00,000.00 Cr
Date Narration Ref No Withdrawal Deposit Closing Balance
01/12/2026 NEFT SALARY ACME REF 982123456789 0.00 50,000.00 1,50,000.00 Cr
02/12/2026 UPI/432100982345/SWIGGY A/c 501009821234 450.00 0.00 1,49,550.00 Cr
03/12/2026 UPI/432100982346/AMAZON INDIA 1,250.50 1,48,299.50 Cr
04/12/2026 NEFT REFUND FLIPKART 2,000.00 1,50,299.50 Cr
05/12/2026 A/c 982000000000.00 1,50,299.50
06/12/2026 UBER TRIP 300.00 1,49,999.50 Cr
Statement Summary Total Debit 9,82,00,000.00 Total Credit 52,000.00 Closing Balance 1,49,999.50
Generated on 16/12/2026
''';

      final result = BankStatementParserService.parsePdfExtractedText(
        ocrText,
        fileName: 'bank_statement.pdf',
      );

      // Should have 5 real transactions (01, 02, 03, 04, 06).
      // Row 05 has only an account number + repeated running balance -> skipped.
      // Summary total 9,82,00,000.00 -> never appended to row 06.
      expect(
        result.transactions.length,
        5,
        reason:
            'txs=${result.transactions.map((t) => '${t.date.day}:${t.isIncome ? '+' : '-'}${t.amount}').toList()} warnings=${result.warnings}',
      );
      expect(result.totalIncome, closeTo(52000.0, 0.01));
      expect(result.totalExpense, closeTo(2000.50, 0.01));

      expect(result.transactions[0].isIncome, isTrue);
      expect(result.transactions[0].amount, closeTo(50000.0, 0.01));
      expect(result.transactions[1].isIncome, isFalse);
      expect(result.transactions[1].amount, closeTo(450.0, 0.01));
      expect(result.transactions[2].isIncome, isFalse);
      expect(result.transactions[2].amount, closeTo(1250.50, 0.01));
      expect(result.transactions[3].isIncome, isTrue);
      expect(result.transactions[3].amount, closeTo(2000.0, 0.01));
      expect(result.transactions[4].isIncome, isFalse);
      expect(result.transactions[4].amount, closeTo(300.0, 0.01));
    });

    test('column-positioned tabular PDF matches CSV transaction count, income, and expense exactly', () async {
      const csv = '''
Date,Description,Withdrawal,Deposit,Balance
01/12/2026,NEFT SALARY,,50000.00,150000.00
02/12/2026,UPI SWIGGY,450.00,,149550.00
03/12/2026,REFUND MYNTRA,,1200.00,150750.00
04/12/2026,AMAZON ORDER,2300.50,,148449.50
''';
      final csvResult = BankStatementParserService.parseCsvString(
        csv,
        fileName: 'statement.csv',
      );

      // Build an equivalent column-positioned PDF where Debit and Credit occupy
      // distinct X coordinates with blank opposing cells (just like real banks).
      final doc = pw.Document();
      doc.addPage(
        pw.Page(
          build: (_) => pw.Stack(
            children: [
              // Header row
              pw.Positioned(left: 20, top: 40, child: pw.Text('Date')),
              pw.Positioned(left: 100, top: 40, child: pw.Text('Description')),
              pw.Positioned(left: 270, top: 40, child: pw.Text('Withdrawal')),
              pw.Positioned(left: 360, top: 40, child: pw.Text('Deposit')),
              pw.Positioned(left: 450, top: 40, child: pw.Text('Balance')),

              // Row 1: Credit (Withdrawal blank)
              pw.Positioned(left: 20, top: 70, child: pw.Text('01/12/2026')),
              pw.Positioned(left: 100, top: 70, child: pw.Text('NEFT SALARY')),
              pw.Positioned(left: 360, top: 70, child: pw.Text('50,000.00')),
              pw.Positioned(left: 450, top: 70, child: pw.Text('1,50,000.00')),

              // Row 2: Debit (Deposit blank)
              pw.Positioned(left: 20, top: 96, child: pw.Text('02/12/2026')),
              pw.Positioned(left: 100, top: 96, child: pw.Text('UPI SWIGGY')),
              pw.Positioned(left: 270, top: 96, child: pw.Text('450.00')),
              pw.Positioned(left: 450, top: 96, child: pw.Text('1,49,550.00')),

              // Row 3: Credit (Withdrawal blank)
              pw.Positioned(left: 20, top: 122, child: pw.Text('03/12/2026')),
              pw.Positioned(left: 100, top: 122, child: pw.Text('REFUND MYNTRA')),
              pw.Positioned(left: 360, top: 122, child: pw.Text('1,200.00')),
              pw.Positioned(left: 450, top: 122, child: pw.Text('1,50,750.00')),

              // Row 4: Debit (Deposit blank)
              pw.Positioned(left: 20, top: 148, child: pw.Text('04/12/2026')),
              pw.Positioned(left: 100, top: 148, child: pw.Text('AMAZON ORDER')),
              pw.Positioned(left: 270, top: 148, child: pw.Text('2,300.50')),
              pw.Positioned(left: 450, top: 148, child: pw.Text('1,48,449.50')),
            ],
          ),
        ),
      );
      final pdfBytes = await doc.save();

      final pdfResult = await BankStatementParserService.parseBytes(
        bytes: pdfBytes,
        fileName: 'statement.pdf',
      );

      expect(pdfResult.transactions.length, csvResult.transactions.length);
      expect(pdfResult.totalIncome, closeTo(csvResult.totalIncome, 0.01));
      expect(pdfResult.totalExpense, closeTo(csvResult.totalExpense, 0.01));
    });

    test('multi-page tabular PDF preserves single-row continuation page and skips summary/opening rows', () async {
      const csv = '''
Date,Description,Withdrawal,Deposit,Balance
01/12/2026,Opening Balance,,,100000.00
01/12/2026,NEFT SALARY,,50000.00,150000.00
02/12/2026,UPI SWIGGY,450.00,,149550.00
03/12/2026,AMAZON INDIA ORDER,1250.50,,148299.50
''';
      final csvResult = BankStatementParserService.parseCsvString(
        csv,
        fileName: 'multi.csv',
      );

      final doc = pw.Document();
      // Page 1: opening balance + 2 transactions + page footer
      doc.addPage(
        pw.Page(
          build: (_) => pw.Stack(
            children: [
              pw.Positioned(left: 20, top: 40, child: pw.Text('Date')),
              pw.Positioned(left: 100, top: 40, child: pw.Text('Description')),
              pw.Positioned(left: 270, top: 40, child: pw.Text('Withdrawal')),
              pw.Positioned(left: 360, top: 40, child: pw.Text('Deposit')),
              pw.Positioned(left: 450, top: 40, child: pw.Text('Balance')),

              pw.Positioned(left: 20, top: 70, child: pw.Text('01/12/2026')),
              pw.Positioned(left: 100, top: 70, child: pw.Text('Opening Balance')),
              pw.Positioned(left: 450, top: 70, child: pw.Text('1,00,000.00')),

              pw.Positioned(left: 20, top: 96, child: pw.Text('01/12/2026')),
              pw.Positioned(left: 100, top: 96, child: pw.Text('NEFT SALARY')),
              pw.Positioned(left: 360, top: 96, child: pw.Text('50,000.00')),
              pw.Positioned(left: 450, top: 96, child: pw.Text('1,50,000.00')),

              pw.Positioned(left: 20, top: 122, child: pw.Text('02/12/2026')),
              pw.Positioned(left: 100, top: 122, child: pw.Text('UPI SWIGGY')),
              pw.Positioned(left: 270, top: 122, child: pw.Text('450.00')),
              pw.Positioned(left: 450, top: 122, child: pw.Text('1,49,550.00')),

              pw.Positioned(left: 20, top: 180, child: pw.Text('Page 1 of 2')),
            ],
          ),
        ),
      );
      // Page 2: repeated header + ONLY 1 transaction row + summary total
      doc.addPage(
        pw.Page(
          build: (_) => pw.Stack(
            children: [
              pw.Positioned(left: 20, top: 40, child: pw.Text('Date')),
              pw.Positioned(left: 100, top: 40, child: pw.Text('Description')),
              pw.Positioned(left: 270, top: 40, child: pw.Text('Withdrawal')),
              pw.Positioned(left: 360, top: 40, child: pw.Text('Deposit')),
              pw.Positioned(left: 450, top: 40, child: pw.Text('Balance')),

              pw.Positioned(left: 20, top: 70, child: pw.Text('03/12/2026')),
              pw.Positioned(left: 100, top: 70, child: pw.Text('AMAZON INDIA ORDER')),
              pw.Positioned(left: 270, top: 70, child: pw.Text('1,250.50')),
              pw.Positioned(left: 450, top: 70, child: pw.Text('1,48,299.50')),

              pw.Positioned(
                left: 20,
                top: 120,
                child: pw.Text('Total Debit 1,700.50 Total Credit 50,000.00'),
              ),
              pw.Positioned(left: 20, top: 145, child: pw.Text('Closing Balance 1,48,299.50')),
            ],
          ),
        ),
      );
      final pdfBytes = await doc.save();

      final pdfResult = await BankStatementParserService.parseBytes(
        bytes: pdfBytes,
        fileName: 'multi.pdf',
      );

      expect(pdfResult.transactions.length, 3);
      expect(pdfResult.transactions.length, csvResult.transactions.length);
      expect(pdfResult.totalIncome, closeTo(csvResult.totalIncome, 0.01));
      expect(pdfResult.totalExpense, closeTo(csvResult.totalExpense, 0.01));
      expect(
        pdfResult.totalIncome - pdfResult.totalExpense,
        closeTo(csvResult.totalIncome - csvResult.totalExpense, 0.01),
      );
    });

    test('reconciles reversed Deposit/Withdrawal columns using running balance delta', () {
      const text = '''
Opening Balance 10,000.00 Cr
Date Narration Deposit Withdrawal Balance
01/12/2026 SALARY CREDIT 5,000.00 0.00 15,000.00 Cr
02/12/2026 GROCERY STORE 0.00 1,200.00 13,800.00 Cr
''';
      final result = BankStatementParserService.parsePdfExtractedText(
        text,
        fileName: 'reversed_cols.pdf',
      );
      expect(result.transactions.length, 2);
      expect(result.transactions[0].isIncome, isTrue);
      expect(result.transactions[0].amount, closeTo(5000.0, 0.01));
      expect(result.transactions[1].isIncome, isFalse);
      expect(result.transactions[1].amount, closeTo(1200.0, 0.01));
    });

    test('reverse-chronological PDF statement never flips consecutive debits into credits', () {
      const text = '''
Date Narration Withdrawal Deposit Balance
04/12/2026 COFFEE SHOP 500.00 0.00 14,000.00 Cr
03/12/2026 CAB RIDE 500.00 0.00 14,500.00 Cr
02/12/2026 FREELANCE PAY 0.00 5,000.00 15,000.00 Cr
01/12/2026 OPENING BALANCE 0.00 0.00 10,000.00 Cr
''';
      final result = BankStatementParserService.parsePdfExtractedText(
        text,
        fileName: 'newest_first.pdf',
      );
      expect(result.transactions.length, 3);
      expect(result.totalIncome, closeTo(5000.0, 0.01));
      expect(result.totalExpense, closeTo(1000.0, 0.01));
      expect(result.totalIncome - result.totalExpense, closeTo(4000.0, 0.01));
    });

    test('reverse-chronological 2-token PDF statement preserves debit/credit signs accurately', () {
      const text = '''
Date Narration Amount Balance
03/12/2026 AMAZON 1,200.00 13,800.00
02/12/2026 SWIGGY 500.00 15,000.00
01/12/2026 SALARY 5,500.00 15,500.00
''';
      final result = BankStatementParserService.parsePdfExtractedText(
        text,
        fileName: 'newest_first_2col.pdf',
      );
      expect(result.transactions.length, 3);
      expect(result.totalIncome, closeTo(5500.0, 0.01));
      expect(result.totalExpense, closeTo(1700.0, 0.01));
      expect(result.totalIncome - result.totalExpense, closeTo(3800.0, 0.01));
    });

    test('parses 2-line bank header PDF matching CSV counts, income, expense, and net cashflow', () async {
      const csv = '''
Date,Description,Debit,Credit,Balance
01/12/2026,NEFT SALARY,,50000.00,150000.00
02/12/2026,UPI ZOMATO,650.00,,149350.00
03/12/2026,REFUND AMAZON,,1500.00,150850.00
''';
      final csvResult = BankStatementParserService.parseCsvString(
        csv,
        fileName: 'twoline.csv',
      );

      final doc = pw.Document();
      doc.addPage(
        pw.Page(
          build: (_) => pw.Stack(
            children: [
              // 2-line bank table header
              pw.Positioned(left: 20, top: 36, child: pw.Text('Txn')),
              pw.Positioned(left: 110, top: 36, child: pw.Text('Description')),
              pw.Positioned(left: 280, top: 36, child: pw.Text('Debit')),
              pw.Positioned(left: 365, top: 36, child: pw.Text('Credit')),
              pw.Positioned(left: 450, top: 36, child: pw.Text('Balance')),
              pw.Positioned(left: 20, top: 50, child: pw.Text('Date')),

              pw.Positioned(left: 20, top: 76, child: pw.Text('01/12/2026')),
              pw.Positioned(left: 110, top: 76, child: pw.Text('NEFT SALARY')),
              pw.Positioned(left: 365, top: 76, child: pw.Text('50,000.00')),
              pw.Positioned(left: 450, top: 76, child: pw.Text('1,50,000.00')),

              pw.Positioned(left: 20, top: 102, child: pw.Text('02/12/2026')),
              pw.Positioned(left: 110, top: 102, child: pw.Text('UPI ZOMATO')),
              pw.Positioned(left: 280, top: 102, child: pw.Text('650.00')),
              pw.Positioned(left: 450, top: 102, child: pw.Text('1,49,350.00')),

              pw.Positioned(left: 20, top: 128, child: pw.Text('03/12/2026')),
              pw.Positioned(left: 110, top: 128, child: pw.Text('REFUND AMAZON')),
              pw.Positioned(left: 365, top: 128, child: pw.Text('1,500.00')),
              pw.Positioned(left: 450, top: 128, child: pw.Text('1,50,850.00')),
            ],
          ),
        ),
      );
      final pdfBytes = await doc.save();

      final pdfResult = await BankStatementParserService.parseBytes(
        bytes: pdfBytes,
        fileName: 'twoline.pdf',
      );
      expect(pdfResult.transactions.length, csvResult.transactions.length);
      expect(pdfResult.totalIncome, closeTo(csvResult.totalIncome, 0.01));
      expect(pdfResult.totalExpense, closeTo(csvResult.totalExpense, 0.01));
      expect(
        pdfResult.totalIncome - pdfResult.totalExpense,
        closeTo(csvResult.totalIncome - csvResult.totalExpense, 0.01),
      );
    });
  });

  group('Smooth post-100% completion transition', () {
    test('StatementAnalysisReport.fromParsedAsync matches sync report for large statements', () async {
      final txs = [
        for (var i = 0; i < 320; i++)
          ParsedStatementTransaction(
            tempId: 't_$i',
            date: DateTime(2026, 12, (i % 28) + 1),
            title: i % 5 == 0 ? 'Salary Deposit' : 'Swiggy Order',
            rawDescription: i % 5 == 0 ? 'NEFT SALARY' : 'UPI SWIGGY',
            category: i % 5 == 0 ? 'Salary' : 'Food',
            amount: i % 5 == 0 ? 10000.0 : 250.0,
            isIncome: i % 5 == 0,
          ),
      ];
      final parsed = ParsedStatementResult(
        fileName: 'large.csv',
        fileType: 'csv',
        transactions: txs,
      );

      final syncReport = StatementAnalysisReport.fromParsed(parsed);
      final asyncReport = await StatementAnalysisReport.fromParsedAsync(parsed);

      expect(asyncReport.transactionCount, syncReport.transactionCount);
      expect(asyncReport.totalIncome, closeTo(syncReport.totalIncome, 0.01));
      expect(asyncReport.totalExpense, closeTo(syncReport.totalExpense, 0.01));
      expect(asyncReport.netCashflow, closeTo(syncReport.netCashflow, 0.01));
      expect(
        asyncReport.categoryBreakdown.length,
        syncReport.categoryBreakdown.length,
      );
      expect(asyncReport.topMerchants.length, syncReport.topMerchants.length);
    });

    testWidgets('drop zone transitions promptly past 100% Uploaded without stalling', (tester) async {
      ({String name, Uint8List bytes})? picked;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  picked = await showAnimatedStatementDropZoneDialog(
                    context: context,
                    accentColor: const Color(0xFF159B70),
                    onPickFile: () async => (
                      name: 'dec_statement.csv',
                      bytes: Uint8List.fromList('Date,Desc,Amount'.codeUnits),
                    ),
                  );
                },
                child: const Text('Start Import'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Start Import'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Drop file or tap to browse (.pdf, .xlsx, .csv)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));
      expect(find.text('Uploaded'), findsOneWidget);

      // Should pop promptly after the brief confirmation without hanging.
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();
      expect(picked, isNotNull);
      expect(picked!.name, 'dec_statement.csv');
      // After showAnimatedStatementDropZoneDialog resolves, Uploaded must be
      // completely gone from the widget tree (no modal stacking/overlap).
      expect(find.text('Uploaded'), findsNothing);
    });

    testWidgets('drop zone fully unmounts before progress dialog is displayed', (tester) async {
      var uploadedVisibleWhenProgressOpened = false;
      final notifier = ValueNotifier<StatementImportProgress>(
        const StatementImportProgress(
          stage: StatementImportStage.readingFile,
          progress: 0.1,
        ),
      );
      addTearDown(notifier.dispose);

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  final file = await showAnimatedStatementDropZoneDialog(
                    context: context,
                    accentColor: const Color(0xFF159B70),
                    onPickFile: () async => (
                      name: 'statement.pdf',
                      bytes: Uint8List.fromList([1, 2, 3]),
                    ),
                  );
                  if (file == null || !context.mounted) return;
                  uploadedVisibleWhenProgressOpened =
                      find.text('Uploaded').evaluate().isNotEmpty;
                  final route = DialogRoute<void>(
                    context: context,
                    barrierDismissible: false,
                    builder: (_) => StatementImportProgressDialog(
                      fileName: file.name,
                      progressNotifier: notifier,
                      accentColor: const Color(0xFF159B70),
                      onCancel: () {},
                    ),
                  );
                  final nav = Navigator.of(context, rootNavigator: true);
                  nav.push(route);
                },
                child: const Text('Import Flow'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Import Flow'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.text('Drop file or tap to browse (.pdf, .xlsx, .csv)'),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));
      await tester.pump(const Duration(milliseconds: 120));
      // Allow drop-zone exit transition to complete and progress dialog to
      // mount (do not use pumpAndSettle because the radar scan loops forever).
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump(const Duration(milliseconds: 100));

      expect(uploadedVisibleWhenProgressOpened, isFalse);
      expect(find.text('Uploaded'), findsNothing);
      expect(
        find.byKey(const ValueKey('statement_progress_dialog')),
        findsOneWidget,
      );
    });
  });

  group('WelcomeSplashScreen Sign in inline button', () {
    testWidgets('only "Sign In" is inside a TextButton, not "Already have an account?"', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: WelcomeSplashScreen(
            authService: AuthService(hashIterations: 300),
            isReady: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final alreadyFinder = find.text('Already have an account?');
      final signInFinder = find.text('Sign In');
      expect(alreadyFinder, findsOneWidget);
      expect(signInFinder, findsOneWidget);

      // Verify "Already have an account?" is NOT wrapped by a TextButton.
      expect(
        find.ancestor(of: alreadyFinder, matching: find.byType(TextButton)),
        findsNothing,
      );
      // Verify ONLY "Sign In" is inside the splash_sign_in_btn TextButton.
      final btnFinder = find.byKey(const ValueKey('splash_sign_in_btn'));
      expect(btnFinder, findsOneWidget);
      expect(
        find.descendant(of: btnFinder, matching: signInFinder),
        findsOneWidget,
      );
      expect(
        find.descendant(of: btnFinder, matching: alreadyFinder),
        findsNothing,
      );

      // Tapping the action opens the login screen.
      await tester.tap(btnFinder);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('login_submit_btn')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders localized inline prompt cleanly in Hindi and Marathi', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      for (final locale in const [Locale('hi'), Locale('mr')]) {
        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: WelcomeSplashScreen(
              authService: AuthService(hashIterations: 300),
              isReady: true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final btnFinder = find.byKey(const ValueKey('splash_sign_in_btn'));
        expect(btnFinder, findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });
  });

  group('Statement Analysis title & Launcher icon categorization', () {
    testWidgets('StatementAnalysisScreen title does not contain "(Standalone)" in en/hi/mr', (tester) async {
      final parsed = ParsedStatementResult(
        fileName: 'stmt.csv',
        fileType: 'csv',
        transactions: [
          ParsedStatementTransaction(
            tempId: 't1',
            date: DateTime(2026, 12, 1),
            title: 'Salary',
            rawDescription: 'NEFT SALARY',
            category: 'Salary',
            amount: 50000,
            isIncome: true,
          ),
        ],
      );
      final report = StatementAnalysisReport.fromParsed(parsed);

      for (final locale in const [Locale('en'), Locale('hi'), Locale('mr')]) {
        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: StatementAnalysisScreen(
              report: report,
              parsedSource: parsed,
              initialSections: const {StatementReportSection.incomeExpenseBar},
              accentColor: const Color(0xFF159B70),
              cardColor: Colors.white,
              chartColor: const Color(0xFF159B70),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('Standalone'), findsNothing);
        expect(find.textContaining('स्टैंडअलोन'), findsNothing);
        expect(find.textContaining('स्वतंत्र'), findsNothing);
        if (locale.languageCode == 'en') {
          expect(find.text('Statement Analysis'), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('LauncherCategoryPage displays sub-options in launcher-style icon grid with search', (tester) async {
      final palette = ThemeController.builtInPresets['Emerald Green']!;
      var tapped = '';
      final items = [
        LauncherItem(
          id: 'budget',
          categoryKey: 'planning',
          title: 'Budget',
          subtitle: 'Monthly limits',
          icon: Icons.account_balance_wallet_outlined,
          onTap: () => tapped = 'budget',
        ),
        LauncherItem(
          id: 'calendar',
          categoryKey: 'planning',
          title: 'Calendar',
          subtitle: 'Daily spend',
          icon: Icons.calendar_month_rounded,
          onTap: () => tapped = 'calendar',
        ),
        LauncherItem(
          id: 'rules',
          categoryKey: 'planning',
          title: 'Smart Rules',
          subtitle: 'Auto tag',
          icon: Icons.auto_fix_high_rounded,
          onTap: () => tapped = 'rules',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: LauncherCategoryPage(
            palette: palette,
            category: const LauncherCategory(
              key: 'planning',
              label: 'Planning',
              icon: Icons.analytics_rounded,
            ),
            items: items,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('launcher_category_items_grid')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('launcher_item_budget')), findsOneWidget);
      expect(find.byKey(const ValueKey('launcher_item_calendar')), findsOneWidget);
      expect(find.byKey(const ValueKey('launcher_item_rules')), findsOneWidget);

      // Typo-tolerant search narrows to matching icon tile.
      await tester.enterText(
        find.byKey(const ValueKey('launcher_category_search_field')),
        'budgt',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('launcher_item_budget')), findsOneWidget);
      expect(find.byKey(const ValueKey('launcher_item_calendar')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('launcher_item_budget')));
      await tester.pumpAndSettle();
      expect(tapped, 'budget');
      expect(tester.takeException(), isNull);
    });

    testWidgets('MoreScreen organizes categorized sub-options in responsive icon tiles', (tester) async {
      final palette = ThemeController.builtInPresets['Emerald Green']!;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: MoreScreen(
              palette: palette,
              onOpenManageAccounts: () {},
              onOpenBudget: () {},
              onOpenCalendar: () {},
              onOpenTrash: () {},
              onOpenThemeSettings: () {},
              onConfirmExit: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('more_user_manual_tile')), findsOneWidget);
      expect(find.text('Budget Planner'), findsOneWidget);
      expect(find.text('Calendar View'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
