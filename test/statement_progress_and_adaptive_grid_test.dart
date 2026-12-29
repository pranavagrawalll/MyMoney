import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/finance_transaction.dart';
import 'package:mymoney/screens/launcher_view_screen.dart';
import 'package:mymoney/services/bank_statement_parser_service.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/statement_import_progress_dialog.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

Uint8List _createBlankPdfBytes({int pages = 4}) {
  final doc = PdfDocument();
  for (var i = 0; i < pages; i++) {
    doc.pages.add();
  }
  final bytes = Uint8List.fromList(doc.saveSync());
  doc.dispose();
  return bytes;
}

List<LauncherItem> _sampleLauncherItems() => [
  LauncherItem(
    id: 'overview',
    categoryKey: 'core',
    title: 'Home',
    subtitle: 'Dashboard',
    icon: Icons.home_rounded,
    onTap: () {},
  ),
  LauncherItem(
    id: 'analysis',
    categoryKey: 'planning',
    title: 'Analysis',
    subtitle: 'Charts',
    icon: Icons.analytics_rounded,
    onTap: () {},
  ),
  LauncherItem(
    id: 'investments',
    categoryKey: 'investments',
    title: 'Investments',
    subtitle: 'Holdings',
    icon: Icons.trending_up_rounded,
    onTap: () {},
  ),
  LauncherItem(
    id: 'export',
    categoryKey: 'io',
    title: 'Export',
    subtitle: 'CSV',
    icon: Icons.upload_rounded,
    onTap: () {},
  ),
  LauncherItem(
    id: 'student_offers',
    categoryKey: 'utilities',
    title: 'Student Offers',
    subtitle: 'Perks',
    icon: Icons.school_rounded,
    onTap: () {},
  ),
  LauncherItem(
    id: 'theme',
    categoryKey: 'settings',
    title: 'Theme',
    subtitle: 'Appearance',
    icon: Icons.palette_rounded,
    onTap: () {},
  ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PDF OCR progress reporting & cancellation', () {
    test('reports stage, page progress, remaining count, and live tx estimates', () async {
      final pdfBytes = _createBlankPdfBytes(pages: 3);
      final updates = <StatementImportProgress>[];

      final result = await BankStatementParserService.parsePdfBytesWithOcrFallback(
        pdfBytes,
        fileName: 'scanned_3page.pdf',
        getPdfPageCount: (_) async => 3,
        ocrPageFallback: (_, pageIndex) async {
          if (pageIndex == 0) {
            return '01/12/2026 UPI Swiggy 450.00 Dr 9550.00';
          }
          if (pageIndex == 1) {
            return '02/12/2026 NEFT Salary 50000.00 Cr 59550.00';
          }
          return '03/12/2026 Uber Trip 250.00 Dr 59300.00';
        },
        onProgress: updates.add,
      );

      expect(result.transactions.length, 3);
      expect(
        updates.map((u) => u.stage),
        containsAll([
          StatementImportStage.readingFile,
          StatementImportStage.checkingText,
          StatementImportStage.runningOcr,
          StatementImportStage.parsingTransactions,
          StatementImportStage.buildingPreview,
        ]),
      );

      final ocrUpdates = updates
          .where((u) => u.stage == StatementImportStage.runningOcr)
          .toList();
      expect(ocrUpdates.any((u) => u.currentPage == 1 && u.remainingPages == 2), isTrue);
      expect(ocrUpdates.any((u) => u.currentPage == 2 && u.remainingPages == 1), isTrue);
      expect(ocrUpdates.any((u) => u.currentPage == 3 && u.remainingPages == 0), isTrue);
      expect(updates.last.percent, 100);
      expect(updates.last.transactionsFound, 3);
    });

    test('aborts cleanly when cancelToken is cancelled mid-OCR', () async {
      final pdfBytes = _createBlankPdfBytes(pages: 5);
      final cancelToken = StatementImportCancellationToken();
      var processedPages = 0;

      await expectLater(
        BankStatementParserService.parsePdfBytesWithOcrFallback(
          pdfBytes,
          fileName: 'long_scan.pdf',
          getPdfPageCount: (_) async => 5,
          ocrPageFallback: (_, pageIndex) async {
            processedPages++;
            if (pageIndex == 1) {
              cancelToken.cancel();
            }
            return '0${pageIndex + 1}/12/2026 Coffee Shop 100.00 Dr 900.00';
          },
          cancelToken: cancelToken,
        ),
        throwsA(isA<StatementImportCancelledException>()),
      );

      // Should stop right after page index 1 without scanning remaining 3 pages.
      expect(processedPages, 2);
    });

    testWidgets('StatementImportProgressDialog shows live %, stage, remaining, and Cancel', (tester) async {
      var cancelled = false;
      final notifier = ValueNotifier<StatementImportProgress>(
        const StatementImportProgress(
          stage: StatementImportStage.runningOcr,
          progress: 0.35,
          currentPage: 2,
          totalPages: 6,
          linesFound: 42,
          transactionsFound: 9,
        ),
      );
      addTearDown(notifier.dispose);

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: StatementImportProgressDialog(
              fileName: 'hdfc_scan.pdf',
              progressNotifier: notifier,
              accentColor: const Color(0xFF193B66),
              onCancel: () => cancelled = true,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byKey(const ValueKey('statement_progress_dialog')), findsOneWidget);
      expect(find.text('35%'), findsOneWidget);
      expect(find.text('Running OCR on page 2 of 6...'), findsOneWidget);
      expect(find.text('Page 2 of 6 processed • 4 remaining'), findsOneWidget);
      expect(find.text('42 lines read'), findsOneWidget);
      expect(find.text('9 transactions detected'), findsOneWidget);

      // Update live progress dynamically.
      notifier.value = const StatementImportProgress(
        stage: StatementImportStage.buildingPreview,
        progress: 0.92,
        currentPage: 6,
        totalPages: 6,
        linesFound: 120,
        transactionsFound: 24,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));

      expect(find.text('92%'), findsOneWidget);
      expect(find.text('Building preview & CA report...'), findsOneWidget);
      expect(find.text('Page 6 of 6 processed • 0 remaining'), findsOneWidget);
      expect(
        find.text('Double-checking totals and sorting categories...'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('statement_progress_cancel_button')));
      await tester.pump();
      expect(cancelled, isTrue);
      expect(find.text('Cancelling safely...'), findsWidgets);
    });
  });

  group('PDF/OCR high-recall parsing & duplicate precision', () {
    test('stitches multi-line narrations across page breaks and handles varied date/amount layouts', () {
      const text = '''
Date Narration Withdrawal Deposit Balance
01Apr2026 UPI/432100000001/SWIGGY
ORDER 12.50 KG GROCERIES 450.00 9550.00
Page 1 of 2
Date Narration Withdrawal Deposit Balance
02 / 04 / 2026 NEFT/SALARY
ACME TECHNOLOGIES PVT LTD
0.00 50000.00 59550.00
| 03-04-2026 03-04-2026 UBER TRIP 250.00 Dr 59300.00
04-04-2026 ZOMATO 300.00 Dr 59000.00 04-04-2026 BLINKIT 400.00 Dr 58600.00
05/04/2026 Opening description with narration word 100.00 Dr 58500.00
''';
      final result = BankStatementParserService.parsePdfExtractedText(
        text,
        fileName: 'multi_page_stmt.pdf',
      );

      expect(
        result.transactions.length,
        6,
        reason:
            'Got: ${result.transactions.map((t) => '${t.date.toIso8601String().substring(0, 10)} ${t.amount} ${t.rawDescription}').join(' | ')}; warnings: ${result.warnings}',
      );
      // Row 0: compact date + decimal inside narration reconciled against balance
      expect(result.transactions[0].amount, 450.0);
      expect(result.transactions[0].isIncome, isFalse);
      // Row 1: spaced date + multi-line narration stitched
      expect(result.transactions[1].amount, 50000.0);
      expect(result.transactions[1].isIncome, isTrue);
      expect(result.transactions[1].rawDescription, contains('ACME'));
      // Row 2: leading pipe + value date skipped
      expect(result.transactions[2].amount, 250.0);
      expect(result.transactions[2].isIncome, isFalse);
      // Rows 3 & 4: two transactions accidentally on one line split cleanly
      expect(result.transactions[3].amount, 300.0);
      expect(result.transactions[4].amount, 400.0);
      // Row 5: dated row containing the word "narration" is NOT dropped
      expect(result.transactions[5].amount, 100.0);
    });

    test('scans beyond 40 pages in per-page OCR fallback', () async {
      final pdfBytes = _createBlankPdfBytes(pages: 45);
      final result = await BankStatementParserService.parsePdfBytesWithOcrFallback(
        pdfBytes,
        fileName: 'large_45page.pdf',
        getPdfPageCount: (_) async => 45,
        ocrPageFallback: (_, pageIndex) async {
          final day = (pageIndex % 28) + 1;
          final dd = day.toString().padLeft(2, '0');
          return '$dd/12/2026 UPI/${100000000000 + pageIndex}/SHOP ${(100 + pageIndex).toStringAsFixed(2)} Dr 9000.00';
        },
      );

      expect(result.transactions.length, 45);
    });

    test('does not flag same-day same-amount transactions with different UTR/ref IDs as duplicates', () {
      final existing = [
        FinanceTransaction(
          id: 'ex_1',
          accountId: 'acc_upi',
          title: 'UPI Coffee',
          description: 'UPI/432198765432/CAFE A',
          category: 'Food',
          paymentMethod: 'UPI',
          amount: 150.0,
          isIncome: false,
          date: DateTime(2026, 12, 10),
        ),
      ];

      final distinctCandidate = ParsedStatementTransaction(
        tempId: 'c_distinct',
        date: DateTime(2026, 12, 10),
        title: 'UPI Coffee',
        rawDescription: 'UPI/987654321098/CAFE B',
        category: 'Food',
        amount: 150.0,
        isIncome: false,
      );
      final matchingRefCandidate = ParsedStatementTransaction(
        tempId: 'c_same_ref',
        date: DateTime(2026, 12, 10),
        title: 'UPI Coffee',
        rawDescription: 'UPI/432198765432/CAFE A',
        category: 'Food',
        amount: 150.0,
        isIncome: false,
      );

      expect(
        BankStatementParserService.findPotentialDuplicates(
          candidate: distinctCandidate,
          existingTransactions: existing,
        ),
        isEmpty,
      );
      expect(
        BankStatementParserService.findPotentialDuplicates(
          candidate: matchingRefCandidate,
          existingTransactions: existing,
        ).length,
        1,
      );
    });
  });

  group('Responsive auto-arranged Launcher View grid', () {
    test('computeBalancedGridColumns avoids orphan gaps across viewport sizes', () {
      // Ultra-narrow or huge text scale -> 1 column
      expect(computeBalancedGridColumns(width: 280, itemCount: 6), 1);
      expect(
        computeBalancedGridColumns(width: 420, itemCount: 6, textScale: 1.5),
        1,
      );

      // Compact / phone -> 2 columns (2x3 for 6 items)
      expect(computeBalancedGridColumns(width: 390, itemCount: 6), 2);

      // Medium / tablet -> 3 columns (3x2 for 6 items)
      expect(computeBalancedGridColumns(width: 760, itemCount: 6), 3);

      // Wide desktop -> 3 columns for 6 items (balanced 3x2 instead of orphan 4+2)
      expect(computeBalancedGridColumns(width: 1100, itemCount: 6), 3);

      // Wide desktop with 8 items -> 4 columns (balanced 4x2)
      expect(computeBalancedGridColumns(width: 1100, itemCount: 8), 4);

      // Ultra-wide landscape with 6 items -> 6 columns (single sleek row)
      expect(
        computeBalancedGridColumns(
          width: 1440,
          itemCount: 6,
          aspectRatio: 1.7,
        ),
        6,
      );
    });

    testWidgets('adapts LauncherViewScreen category grid cleanly at narrow, medium, and wide widths', (tester) async {
      final palette = ThemeController.builtInPresets['Emerald Green']!;
      final items = _sampleLauncherItems();

      Future<int> pumpAtSize(Size size) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: LauncherViewScreen(
                palette: palette,
                items: items,
                onExitLauncherView: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final grid = tester.widget<SliverGrid>(
          find.byKey(const ValueKey('launcher_category_grid')),
        );
        final delegate =
            grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
        return delegate.crossAxisCount;
      }

      addTearDown(tester.view.reset);

      expect(await pumpAtSize(const Size(300, 720)), 1);
      expect(await pumpAtSize(const Size(390, 844)), 2);
      expect(await pumpAtSize(const Size(768, 1024)), 3);
      expect(await pumpAtSize(const Size(1200, 800)), 3);
      expect(await pumpAtSize(const Size(1440, 820)), 6);
    });
  });
}
