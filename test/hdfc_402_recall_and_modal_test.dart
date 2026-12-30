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
}
