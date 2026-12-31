import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/screens/launcher_view_screen.dart';
import 'package:mymoney/services/bank_statement_parser_service.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/statement_import_flow.dart';
import 'package:mymoney/widgets/statement_import_progress_dialog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('402-row HDFC multi-page PDF recall & sign accuracy', () {
    test(
      'matches CSV ground truth across 402 rows (87 credits, 315 debits, ~3.47L income, ~3.43L expense) with wrapped HDFC/credit-card/Value-Dt lines',
      () {
        const totalRows = 402;
        const targetCredits = 87;
        const targetDebits = totalRows - targetCredits; // 315
        const targetIncome = 347260.0;
        const targetExpense = 343187.0;

        // Evenly distribute 87 credits and 315 debits summing to exact targets.
        final isCreditRow = List<bool>.generate(totalRows, (i) {
          // Spread 87 credits evenly across 402 rows.
          return ((i + 1) * targetCredits ~/ totalRows) >
              (i * targetCredits ~/ totalRows);
        });
        expect(isCreditRow.where((c) => c).length, targetCredits);
        expect(isCreditRow.where((c) => !c).length, targetDebits);

        final creditBase = (targetIncome / targetCredits * 100).floor() / 100;
        final debitBase = (targetExpense / targetDebits * 100).floor() / 100;

        final csvBuf = StringBuffer(
          'Date,Narration,Chq./Ref.No.,Value Dt,Withdrawal Amt.,Deposit Amt.,Closing Balance\n',
        );
        final pdfBuf = StringBuffer();
        var runningBalance = 50000.0;
        var creditSeen = 0;
        var debitSeen = 0;
        var runningIncome = 0.0;
        var runningExpense = 0.0;

        pdfBuf.writeln('HDFC BANK LTD.');
        pdfBuf.writeln('We understand your world');
        pdfBuf.writeln('Account No : 50100123456789');
        pdfBuf.writeln('GSTIN: 27AAACH2702H1Z1');
        pdfBuf.writeln('Opening Balance 50,000.00');
        pdfBuf.writeln(
          'Date Narration Chq./Ref.No. Value Dt Withdrawal Amt. Deposit Amt. Closing Balance',
        );

        for (var i = 0; i < totalRows; i++) {
          if (i > 0 && i % 10 == 0) {
            final page = (i ~/ 10) + 1;
            pdfBuf.writeln(
              'HDFC BANK LIMITED - Registered Office Address: Mumbai 400013',
            );
            pdfBuf.writeln('Page No .: $page');
            pdfBuf.writeln('HDFC BANK LTD.');
            pdfBuf.writeln('Account No : 50100123456789');
            pdfBuf.writeln('Address : 123 MG Road, Pune 411001');
            pdfBuf.writeln('GSTIN: 27AAACH2702H1Z1');
            pdfBuf.writeln('OD Limit : 0.00');
            pdfBuf.writeln(
              'Date Narration Chq./Ref.No. Value Dt Withdrawal Amt. Deposit Amt. Closing Balance',
            );
          }

          final month = ((i ~/ 34) % 12) + 1;
          final day = (i % 28) + 1;
          final dStr =
              '${day.toString().padLeft(2, '0')}/${month.toString().padLeft(2, '0')}/25';
          final ref = '000041234567${i.toString().padLeft(4, '0')}';

          final isCredit = isCreditRow[i];
          double amt;
          if (isCredit) {
            creditSeen++;
            amt = creditSeen == targetCredits
                ? double.parse((targetIncome - runningIncome).toStringAsFixed(2))
                : creditBase;
            runningIncome += amt;
            runningBalance = double.parse(
              (runningBalance + amt).toStringAsFixed(2),
            );
          } else {
            debitSeen++;
            amt = debitSeen == targetDebits
                ? double.parse(
                    (targetExpense - runningExpense).toStringAsFixed(2),
                  )
                : debitBase;
            runningExpense += amt;
            runningBalance = double.parse(
              (runningBalance - amt).toStringAsFixed(2),
            );
          }

          final narration = isCredit
              ? (creditSeen % 3 == 0
                    ? 'NEFT CR-HDFC0000240-ACME PVT LTD-PAYOUT $creditSeen'
                    : 'UPI-CLIENT-PAY$creditSeen@OKHDFC-UTIB0001')
              : (debitSeen % 5 == 0
                    ? 'UPI-AUTOPAY-HDFC BANK CREDIT CARD BILL $debitSeen'
                    : 'UPI-SWIGGY-ORDER$debitSeen@AXISBANK-PAYMENT');

          csvBuf.writeln(
            '$dStr,$narration,$ref,$dStr,${isCredit ? '' : amt.toStringAsFixed(2)},${isCredit ? amt.toStringAsFixed(2) : ''},${runningBalance.toStringAsFixed(2)}',
          );

          // Stress test real HDFC multi-line wrapping edge cases:
          // - wrapped narration containing HDFC BANK LTD / A/C NO
          // - wrapped Value Dt + amount line on same date
          if (i % 7 == 0) {
            pdfBuf.writeln('$dStr $narration');
            pdfBuf.writeln('HDFC BANK LTD A/C NO 50100999887766');
            pdfBuf.writeln(
              '$dStr ${amt.toStringAsFixed(2)} ${runningBalance.toStringAsFixed(2)}',
            );
          } else {
            pdfBuf.writeln(
              '$dStr $narration $ref $dStr ${amt.toStringAsFixed(2)} ${runningBalance.toStringAsFixed(2)}',
            );
          }
        }

        pdfBuf.writeln('STATEMENT SUMMARY :-');
        pdfBuf.writeln(
          'Opening Balance Dr Count Cr Count Debits Credits Closing Bal',
        );
        pdfBuf.writeln(
          '50,000.00 $targetDebits $targetCredits ${targetExpense.toStringAsFixed(2)} ${targetIncome.toStringAsFixed(2)} ${runningBalance.toStringAsFixed(2)}',
        );

        final csvResult = BankStatementParserService.parseCsvString(
          csvBuf.toString(),
          fileName: 'hdfc_402.csv',
        );
        final pdfResult = BankStatementParserService.parsePdfExtractedText(
          pdfBuf.toString(),
          fileName: 'hdfc_402.pdf',
        );

        expect(csvResult.transactions.length, totalRows);
        expect(pdfResult.transactions.length, totalRows);
        expect(
          pdfResult.transactions.where((t) => t.isIncome).length,
          targetCredits,
        );
        expect(
          pdfResult.transactions.where((t) => !t.isIncome).length,
          targetDebits,
        );
        expect(pdfResult.totalIncome, closeTo(targetIncome, 0.05));
        expect(pdfResult.totalExpense, closeTo(targetExpense, 0.05));
      },
    );

    test(
      'credit card bill narration is classified as debit even without balance delta',
      () {
        const text = '''
Date Narration Chq./Ref.No. Value Dt Withdrawal Amt. Deposit Amt. Closing Balance
01/04/25 UPI-AUTOPAY-HDFC BANK CREDIT CARD BILL 0000412345678901 01/04/25 12,450.00
02/04/25 CREDIT CARD PAYMENT 0000412345678902 02/04/25 5,000.00
03/04/25 NEFT CR-HDFC0000240-ACME SALARY 0000412345678903 03/04/25 50,000.00
''';
        final res = BankStatementParserService.parsePdfExtractedText(
          text,
          fileName: 'cc_bill.pdf',
        );
        expect(res.transactions.length, 3);
        expect(res.transactions[0].isIncome, isFalse);
        expect(res.transactions[1].isIncome, isFalse);
        expect(res.transactions[2].isIncome, isTrue);
      },
    );

    test(
      'wrapped PhonePe/State Bank/City/Pinnacle narrations and cross-page split transactions recover all rows without dropping or merging',
      () {
        const text = '''
HDFC BANK LTD.
Opening Balance 50,000.00
Date Narration Chq./Ref.No. Value Dt Withdrawal Amt. Deposit Amt. Closing Balance
01/04/25 UPI-ACME-PAYMENT-
PHONEPE
450.00 49,550.00
01/04/25 UPI-TRANSFER-TO-
STATE BANK OF INDIA
1,000.00 48,550.00
01/04/25 UPI-CHECKUP-
CITY HOSPITAL
750.00 47,800.00
01/04/25 UPI-SERVICES-
PINNACLE LABS
250.00 47,550.00
02/04/25 UPI-CROSSPAGE-ORDER
HDFC BANK LTD.
Page No .: 2
Date Narration Chq./Ref.No. Value Dt Withdrawal Amt. Deposit Amt. Closing Balance
02/04/25 550.00 47,000.00
02/04/25 NEFT CR-HDFC0000240-ACME SALARY
HDFCN52025040201 02/04/25 5,000.00 52,000.00
STATEMENT SUMMARY :-
Opening Balance Dr Count Cr Count Debits Credits Closing Bal
50,000.00 5 1 3,000.00 5,000.00 52,000.00
''';
        final res = BankStatementParserService.parsePdfExtractedText(
          text,
          fileName: 'hdfc_wrapped_edge_cases.pdf',
        );
        expect(res.transactions.length, 6);
        expect(res.transactions.where((t) => t.isIncome).length, 1);
        expect(res.transactions.where((t) => !t.isIncome).length, 5);
        expect(res.totalIncome, closeTo(5000.0, 0.01));
        expect(res.totalExpense, closeTo(3000.0, 0.01));
      },
    );

    testWidgets(
      'buildStatementProgressRoute renders at full opacity (1.0) immediately at 4% even on translucent theme',
      (tester) async {
        final notifier = ValueNotifier<StatementImportProgress>(
          const StatementImportProgress(
            stage: StatementImportStage.readingFile,
            progress: 0.04,
          ),
        );
        addTearDown(notifier.dispose);

        RawDialogRoute<void>? progressRoute;
        final translucentScheme = ColorScheme.fromSeed(
          seedColor: const Color(0xFF10B981),
        ).copyWith(surface: Colors.white.withValues(alpha: 0.25));

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(colorScheme: translucentScheme),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () {
                    final rootNav = Navigator.of(context, rootNavigator: true);
                    final themes = InheritedTheme.capture(
                      from: context,
                      to: rootNav.context,
                    );
                    progressRoute = buildStatementProgressRoute(
                      context: context,
                      themes: themes,
                      fileName: 'hdfc_402.pdf',
                      progressNotifier: notifier,
                      accentColor: const Color(0xFF10B981),
                      onCancel: () {},
                    );
                    rootNav.push(progressRoute!);
                  },
                  child: const Text('Start'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Start'));
        await tester.pump();

        // Immediately at frame 0 (4% progress), no FadeTransition wraps the dialog
        // and the dialog Material surface has full alpha 1.0 (never faint/ghosted).
        expect(
          find.byKey(const ValueKey('statement_progress_dialog')),
          findsOneWidget,
        );
        expect(find.text('4%'), findsOneWidget);
        expect(
          find.ancestor(
            of: find.byKey(const ValueKey('statement_progress_dialog')),
            matching: find.byType(FadeTransition),
          ),
          findsNothing,
        );
        final surface = tester.widget<Material>(
          find.byKey(const ValueKey('statement_progress_surface')),
        );
        expect(surface.color?.a, equals(1.0));

        // Clean instant removal leaves zero lingering dialog.
        final ctx = tester.element(find.text('Start'));
        Navigator.of(ctx, rootNavigator: true).removeRoute(progressRoute!);
        await tester.pump();
        expect(
          find.byKey(const ValueKey('statement_progress_dialog')),
          findsNothing,
        );
      },
    );

    test(
      'wrapped Value Dt 1-3 days after Txn Date stitches amount cleanly onto active record',
      () {
        const text = '''
HDFC BANK LTD.
Opening Balance 10,000.00
Date Narration Chq./Ref.No. Value Dt Withdrawal Amt. Deposit Amt. Closing Balance
01/04/25 NEFT CR-HDFC0000240-CLEARING-PAYOUT
03/04/25 2,500.00 12,500.00
04/04/25 UPI-SWIGGY-ORDER123@AXISBANK
04/04/25 350.00 12,150.00
04/04/25 UPI-SWIGGY-ORDER124@AXISBANK
04/04/25 350.00 11,800.00
''';
        final res = BankStatementParserService.parsePdfExtractedText(
          text,
          fileName: 'hdfc_value_dt_wrap.pdf',
        );
        expect(res.transactions.length, 3);
        expect(res.transactions[0].date, DateTime(2025, 4, 1));
        expect(res.transactions[0].isIncome, isTrue);
        expect(res.transactions[0].amount, closeTo(2500.0, 0.01));
        expect(res.transactions[1].isIncome, isFalse);
        expect(res.transactions[1].amount, closeTo(350.0, 0.01));
        expect(res.transactions[2].isIncome, isFalse);
        expect(res.transactions[2].amount, closeTo(350.0, 0.01));
      },
    );

    test(
      'glued CR/DR prefix before decimal amount is parsed accurately',
      () {
        const text = '''
Date Narration Amount
01/04/25 IMPS SALARY CR25,000.00
02/04/25 UPI GROCERY DR1,250.50
''';
        final res = BankStatementParserService.parsePdfExtractedText(
          text,
          fileName: 'glued_cr_dr.pdf',
        );
        expect(res.transactions.length, 2);
        expect(res.transactions[0].isIncome, isTrue);
        expect(res.transactions[0].amount, closeTo(25000.0, 0.01));
        expect(res.transactions[1].isIncome, isFalse);
        expect(res.transactions[1].amount, closeTo(1250.50, 0.01));
      },
    );
  });

  group('Clean modal dismissal & launcher search caching', () {
    testWidgets(
      'StatementImportProgressDialog route removal leaves zero lingering faded overlay before mode dialog opens',
      (tester) async {
        final notifier = ValueNotifier<StatementImportProgress>(
          const StatementImportProgress(
            stage: StatementImportStage.parsingTransactions,
            progress: 0.71,
          ),
        );
        addTearDown(notifier.dispose);

        final parsed = ParsedStatementResult(
          fileName: 'hdfc.pdf',
          fileType: 'pdf',
          transactions: [
            ParsedStatementTransaction(
              tempId: 't1',
              date: DateTime(2025, 4, 1),
              title: 'Swiggy',
              rawDescription: 'UPI SWIGGY',
              category: 'Food',
              amount: 450,
              isIncome: false,
            ),
          ],
        );

        DialogRoute<void>? progressRoute;
        StatementImportMode? selectedMode;

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () async {
                    final rootNav = Navigator.of(context, rootNavigator: true);
                    progressRoute = DialogRoute<void>(
                      context: context,
                      barrierDismissible: false,
                      barrierColor: Colors.black.withValues(alpha: 0.56),
                      builder: (_) => StatementImportProgressDialog(
                        fileName: 'hdfc.pdf',
                        progressNotifier: notifier,
                        accentColor: const Color(0xFF10B981),
                        onCancel: () {},
                      ),
                    );
                    rootNav.push(progressRoute!);
                  },
                  child: const Text('Open Progress'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Progress'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 160));
        expect(
          find.byKey(const ValueKey('statement_progress_dialog')),
          findsOneWidget,
        );

        // Complete to 100% and remove route atomically (matching import flow).
        notifier.value = const StatementImportProgress(
          stage: StatementImportStage.buildingPreview,
          progress: 1.0,
          transactionsFound: 402,
        );
        await tester.pump();
        final ctx = tester.element(find.text('Open Progress'));
        final rootNav = Navigator.of(ctx, rootNavigator: true);
        rootNav.removeRoute(progressRoute!);
        await tester.pump();

        // Zero lingering progress card even 1 frame after removal!
        expect(
          find.byKey(const ValueKey('statement_progress_dialog')),
          findsNothing,
        );

        // Now open Choose Statement Mode cleanly.
        showStatementImportModeDialog(ctx, parsed).then((m) {
          selectedMode = m;
        });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 180));
        expect(
          find.byKey(const ValueKey('statement_progress_dialog')),
          findsNothing,
        );
        expect(find.text('Choose Statement Mode'), findsOneWidget);
        expect(selectedMode, isNull);
        // Pop cleanly.
        rootNav.pop(StatementImportMode.doNothing);
        await tester.pumpAndSettle();
        expect(selectedMode, StatementImportMode.doNothing);
      },
    );

    testWidgets('LauncherViewScreen caches search and renders smoothly', (
      tester,
    ) async {
      final items = [
        LauncherItem(
          id: 'tx',
          categoryKey: 'core',
          title: 'Transactions',
          subtitle: 'All ledger entries',
          icon: Icons.receipt_long_rounded,
          onTap: () {},
        ),
        LauncherItem(
          id: 'stmt',
          categoryKey: 'io',
          title: 'Import Statement',
          subtitle: 'PDF / Excel / CSV',
          icon: Icons.upload_file_rounded,
          onTap: () {},
        ),
      ];
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: LauncherViewScreen(
              palette: ThemeController.builtInPresets['Emerald Green']!,
              items: items,
              onExitLauncherView: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('launcher_search_field')),
        'statment',
      );
      await tester.pump();
      expect(find.text('Import Statement'), findsOneWidget);
      expect(find.text('Transactions'), findsNothing);

      await tester.tap(find.byTooltip('Clear search'));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('launcher_category_grid')),
        findsOneWidget,
      );
    });
  });

  group('Credit/debit classification & multi-row balance reconciliation', () {
    test(
      'small credits (0.50 / 1.00) in 3-token rows reconcile as credits instead of flipping to debits',
      () {
        const text = '''
HDFC BANK LTD.
Opening Balance 10,000.00
Date Narration Chq./Ref.No. Value Dt Withdrawal Amt. Deposit Amt. Closing Balance
01/04/25 PENNY DROP 0.50 0.00 10,000.50
02/04/25 INTEREST CREDIT 0.00 0.50 10,001.00
03/04/25 REFUND 12.50 1.00 10,002.00
''';
        final res = BankStatementParserService.parsePdfExtractedText(
          text,
          fileName: 'small_credits_3tok.pdf',
        );
        expect(res.transactions.length, 3);
        expect(res.transactions[0].isIncome, isTrue);
        expect(res.transactions[0].amount, closeTo(0.50, 0.001));
        expect(res.transactions[1].isIncome, isTrue);
        expect(res.transactions[1].amount, closeTo(0.50, 0.001));
        expect(res.transactions[2].isIncome, isTrue);
        expect(res.transactions[2].amount, closeTo(1.00, 0.001));
        expect(res.totalIncome, closeTo(2.00, 0.001));
        expect(res.totalExpense, closeTo(0.00, 0.001));
      },
    );

    test(
      'wrapped narration containing a decimal pairs with following pure Value-Dt + amount + balance line',
      () {
        const text = '''
HDFC BANK LTD.
Opening Balance 1,00,000.00
Date Narration Chq./Ref.No. Value Dt Withdrawal Amt. Deposit Amt. Closing Balance
01/04/25 NEFT CR-ACME PVT LTD-ORDER 12.50
01/04/25 24,000.00 1,24,000.00
02/04/25 UPI-SWIGGY-ORDER 2.50 KG
02/04/25 450.00 1,23,550.00
''';
        final res = BankStatementParserService.parsePdfExtractedText(
          text,
          fileName: 'wrapped_decimal_narration.pdf',
        );
        expect(res.transactions.length, 2);
        expect(res.transactions[0].isIncome, isTrue);
        expect(res.transactions[0].amount, closeTo(24000.00, 0.01));
        expect(res.transactions[1].isIncome, isFalse);
        expect(res.transactions[1].amount, closeTo(450.00, 0.01));
        expect(res.totalIncome, closeTo(24000.00, 0.01));
        expect(res.totalExpense, closeTo(450.00, 0.01));
      },
    );

    test(
      'first row without prior balance does not let narration Cr token override debit transaction amount',
      () {
        const text = '''
Date Narration Withdrawal Deposit Closing Balance
01/04/25 UPI-PAYMENT-TO-VENDOR 12.50 CR 500.00 9,500.00
02/04/25 NEFT CR-SALARY 25,000.00 34,500.00
''';
        final res = BankStatementParserService.parsePdfExtractedText(
          text,
          fileName: 'no_prior_balance.pdf',
        );
        expect(res.transactions.length, 2);
        expect(res.transactions[0].isIncome, isFalse);
        expect(res.transactions[0].amount, closeTo(500.00, 0.01));
        expect(res.transactions[1].isIncome, isTrue);
        expect(res.transactions[1].amount, closeTo(25000.00, 0.01));
      },
    );

    test(
      'earlier 1-token row does not steal pure amount pair from later 0-token narration-only credit row',
      () {
        const text = '''
HDFC BANK LTD.
Opening Balance 10,000.00
Date Narration Chq./Ref.No. Value Dt Withdrawal Amt. Deposit Amt. Closing Balance
01/04/25 UPI-VENDOR-ORDER 450.00
01/04/25 UPI-CLIENT-PAYOUT
01/04/25 5,000.00 14,550.00
02/04/25 UPI-SWIGGY-ORDER 200.00 14,350.00
''';
        final res = BankStatementParserService.parsePdfExtractedText(
          text,
          fileName: 'pending_priority_zero_token.pdf',
        );
        expect(res.transactions.length, 3);
        expect(res.transactions[0].amount, closeTo(450.00, 0.01));
        expect(res.transactions[1].amount, closeTo(5000.00, 0.01));
        expect(res.transactions[1].isIncome, isTrue);
        expect(res.transactions[2].amount, closeTo(200.00, 0.01));
        expect(res.transactions[2].isIncome, isFalse);
      },
    );

    test(
      'older 1-token row separated by complete 2-token rows does not steal pair from current wrapped decimal narration',
      () {
        const text = '''
HDFC BANK LTD.
Opening Balance 10,000.00
Date Narration Chq./Ref.No. Value Dt Withdrawal Amt. Deposit Amt. Closing Balance
01/04/25 UPI-FIRST-SINGLE 450.00
01/04/25 UPI-COMPLETE-ROW 100.00 9,450.00
01/04/25 NEFT CR-ACME PVT LTD-ORDER 12.50
01/04/25 2,000.00 11,450.00
''';
        final res = BankStatementParserService.parsePdfExtractedText(
          text,
          fileName: 'contiguous_tail_guard.pdf',
        );
        expect(res.transactions.length, 3);
        expect(res.transactions[0].amount, closeTo(450.00, 0.01));
        expect(res.transactions[1].amount, closeTo(100.00, 0.01));
        expect(res.transactions[1].isIncome, isFalse);
        expect(res.transactions[2].amount, closeTo(2000.00, 0.01));
        expect(res.transactions[2].isIncome, isTrue);
      },
    );

    test(
      'DEBIT CARD ANNUAL FEE row is not split at its Value Date by false "26 DEBIT" match and trailing date pipe is preserved',
      () {
        const raw = '''
HDFC BANK LTD.
Opening Balance 3,878.00
Date Narration Chq./Ref.No. Value Dt Withdrawal Amt. Deposit Amt. Closing Balance
29/04/26 DEBIT CARD ANNUAL FEE-APR-2026-EPR271197 EPR2711977478923 29/04/26 236.00 3,642.00
05/06/26| UPI-8055018305PTYES-8055018305@PTYES-IBK 0000412650135256 05/06/26 800.00 2,842.00
''';
        final normalized =
            BankStatementParserService.normalizeOcrStatementText(raw);
        final res = BankStatementParserService.parsePdfExtractedText(
          normalized,
          fileName: 'debit_card_annual_fee.pdf',
        );
        expect(res.transactions.length, 2);
        expect(res.transactions[0].date, DateTime(2026, 4, 29));
        expect(res.transactions[0].isIncome, isFalse);
        expect(res.transactions[0].amount, closeTo(236.00, 0.01));
        expect(res.transactions[1].date, DateTime(2026, 6, 5));
        expect(res.transactions[1].isIncome, isFalse);
        expect(res.transactions[1].amount, closeTo(800.00, 0.01));
      },
    );

    test(
      'browser OCR one-slash smashed date (3006126) separates cleanly from previous row',
      () {
        const raw = '''
HDFC BANK LTD.
Opening Balance 11,061.96
Date Narration Chq./Ref.No. Value Dt Withdrawal Amt. Deposit Amt. Closing Balance
29/06/26 | UPI-MERCHANT-A 0000069461729478 | 29/06/26 40.00 11,021.96
PAYMEN
T FROM PHONE
3006126 | UPI-FOOD-ORDER 0000831132794732 | 30/0626 252.94 10,769.02
''';
        final normalized =
            BankStatementParserService.normalizeOcrStatementText(raw);
        final res = BankStatementParserService.parsePdfExtractedText(
          normalized,
          fileName: 'browser_ocr_smashed_date.pdf',
        );
        expect(res.transactions.length, 2);
        expect(res.transactions[0].date, DateTime(2026, 6, 29));
        expect(res.transactions[0].isIncome, isFalse);
        expect(res.transactions[0].amount, closeTo(40.00, 0.01));
        expect(res.transactions[1].date, DateTime(2026, 6, 30));
        expect(res.transactions[1].isIncome, isFalse);
        expect(res.transactions[1].amount, closeTo(252.94, 0.01));
      },
    );

    test(
      'browser OCR dropped decimal point in amount (5351, 024) or balance (3031654) reconciles via running balance',
      () {
        const raw = '''
HDFC BANK LTD.
Opening Balance 5,484.80
Date Narration Chq./Ref.No. Value Dt Withdrawal Amt. Deposit Amt. Closing Balance
06/05/26 | AMB CHRG INCL GST EPR2712595665650 | 06/05/26 5351 5431.29
31/05/26 | INSTAALERTCHG SMS EPR2715086610358 | 31/05/26 024 5431.05
20/1126 | UPI-SAMPLE PAYER 0000632438739864 | 20/1126 24,000.00 2943105
20/1126 | UPI-SECOND CREDIT 0000713914286024 | 20/11/26 8,500.00 37,931.05
''';
        final normalized =
            BankStatementParserService.normalizeOcrStatementText(raw);
        final res = BankStatementParserService.parsePdfExtractedText(
          normalized,
          fileName: 'browser_ocr_dropped_decimal.pdf',
        );
        expect(res.transactions.length, 4);
        expect(res.transactions[0].isIncome, isFalse);
        expect(res.transactions[0].amount, closeTo(53.51, 0.01));
        expect(res.transactions[1].isIncome, isFalse);
        expect(res.transactions[1].amount, closeTo(0.24, 0.01));
        expect(res.transactions[2].isIncome, isTrue);
        expect(res.transactions[2].amount, closeTo(24000.00, 0.01));
        expect(res.transactions[3].isIncome, isTrue);
        expect(res.transactions[3].amount, closeTo(8500.00, 0.01));
        expect(res.totalIncome, closeTo(32500.00, 0.01));
        expect(res.totalExpense, closeTo(53.75, 0.01));
      },
    );

    test(
      'browser OCR wrapped trailing decimal (0.0) and timestamp (622:02:41) do not corrupt amount or running balance',
      () {
        const raw = '''
HDFC BANK LTD.
Opening Balance 4,802.13
Date Narration Chq./Ref.No. Value Dt Withdrawal Amt. Deposit Amt. Closing Balance
22/1026 | UPI-VERIFY-CREDIT 0000104295452704 | 22/10/26 0.01 4,802.14
PAID YOU
0.0
22/10/26 | UPI-VERIFY-DEBIT 0000463788744843 | 22/10/26 1.00 4,801.14
06/12/26 | POS 652166XXXXXX7916 06DEC2 0000634026097325 | 06/12/26 4,712.00 89.14
622:02:41 GURGAON SAMPLE STORE
''';
        final normalized =
            BankStatementParserService.normalizeOcrStatementText(raw);
        final res = BankStatementParserService.parsePdfExtractedText(
          normalized,
          fileName: 'browser_ocr_wrapped_noise.pdf',
        );
        expect(res.transactions.length, 3);
        expect(res.transactions[0].isIncome, isTrue);
        expect(res.transactions[0].amount, closeTo(0.01, 0.001));
        expect(res.transactions[1].isIncome, isFalse);
        expect(res.transactions[1].amount, closeTo(1.00, 0.01));
        expect(res.transactions[2].isIncome, isFalse);
        expect(res.transactions[2].amount, closeTo(4712.00, 0.01));
        expect(res.totalIncome, closeTo(0.01, 0.001));
        expect(res.totalExpense, closeTo(4713.00, 0.01));
      },
    );
  });
}
