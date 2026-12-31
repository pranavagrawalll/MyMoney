import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/services/bank_statement_parser_service.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

Uint8List _createBlankScannedPdfBytes({int pages = 3}) {
  final doc = PdfDocument();
  for (var i = 0; i < pages; i++) {
    doc.pages.add();
  }
  final bytes = Uint8List.fromList(doc.saveSync());
  doc.dispose();
  return bytes;
}

Uint8List _createHeaderOnlyPdfBytes() {
  final doc = PdfDocument();
  final page = doc.pages.add();
  page.graphics.drawString(
    'Statement of Account',
    PdfStandardFont(PdfFontFamily.helvetica, 12),
    bounds: const Rect.fromLTWH(20, 20, 300, 30),
  );
  final bytes = Uint8List.fromList(doc.saveSync());
  doc.dispose();
  return bytes;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Noisy OCR date, amount, and multi-line recall', () {
    test('recovers missing-slash, space-separated, leading-glyph, and lookalike OCR dates and amounts', () {
      const noisyOcr = '''
Statement of Account
Opening Balance 10,000.00 Cr
01/0425 UPI-SWIGGY-ORDER 450:00 Dr 9,550.00
0204/2025 UPI-ZOMATO-FOOD (Z50.00) 9,300.00
03 04 2025 NEFT SALARY ACME 0.00 50,000.00 59,300.00
' 04/04/2025 AMAZON INDIA :1,250 50 Dr 58,049.50
« O5/O4/2O25 UBER TRIP l20.OO Dr 57,929.50
06/04/2025 FLIPKART REFUND ₹2,000.00 Cr 59,929.50
''';

      final normalized =
          BankStatementParserService.normalizeOcrStatementText(noisyOcr);
      final result = BankStatementParserService.parsePdfExtractedText(
        normalized,
        fileName: 'noisy_scan.pdf',
      );

      expect(
        result.transactions.length,
        6,
        reason:
            'normalized=\n$normalized\ntxs=${result.transactions.map((t) => '${t.date.day}/${t.date.month}: ${t.isIncome ? '+' : '-'}${t.amount} (${t.title})').toList()}\nwarnings=${result.warnings}',
      );
      expect(result.transactions[0].amount, closeTo(450.0, 0.01));
      expect(result.transactions[0].isIncome, isFalse);
      expect(result.transactions[1].amount, closeTo(250.0, 0.01));
      expect(result.transactions[1].isIncome, isFalse);
      expect(result.transactions[2].amount, closeTo(50000.0, 0.01));
      expect(result.transactions[2].isIncome, isTrue);
      expect(result.transactions[3].amount, closeTo(1250.50, 0.01));
      expect(result.transactions[3].isIncome, isFalse);
      expect(result.transactions[4].amount, closeTo(120.0, 0.01));
      expect(result.transactions[4].isIncome, isFalse);
      expect(result.transactions[5].amount, closeTo(2000.0, 0.01));
      expect(result.transactions[5].isIncome, isTrue);
    });

    test('preserves multi-line wrapped rows split across page headers and rejects summary totals', () {
      const multiPageOcr = '''
HDFC BANK LTD.
Page No .: 1
Date Narration Ref Withdrawal Deposit Closing Balance
01/04/2025 UPI-BIGBASKET-GROCERIES-
Page No .: 2
HDFC BANK LTD.
Date Narration Ref Withdrawal Deposit Closing Balance
ORDER 987654 1,100.00 0.00 8,900.00
02/04/2025 UPI-SWIGGY-LUNCH
02/04/2025 350.00 8,550.00
Statement Summary Total Debit 1,450.00 Total Credit 0.00 Closing Balance 8,550.00
''';

      final result = BankStatementParserService.parsePdfExtractedText(
        BankStatementParserService.normalizeOcrStatementText(multiPageOcr),
        fileName: 'wrapped_scan.pdf',
      );

      expect(result.transactions.length, 2);
      expect(result.transactions[0].amount, closeTo(1100.0, 0.01));
      expect(result.transactions[0].isIncome, isFalse);
      expect(result.transactions[1].amount, closeTo(350.0, 0.01));
      expect(result.transactions[1].isIncome, isFalse);
    });

    test('keeps single-amount merchant row matching previous balance while skipping bare balance-only line', () {
      const ocrText = '''
Opening Balance 500.00 Cr
01/04/2025 UPI-TEA-STALL 500.00 Dr
02/04/2025 500.00
03/04/2025 Balance c/f 500.00
04/04/2025 UPI-CAFE-COFFEE 500.00
''';

      final result = BankStatementParserService.parsePdfExtractedText(
        ocrText,
        fileName: 'single_amount_scan.pdf',
      );

      // Keep 01/04 (explicit Dr) and 04/04 (real merchant narration even though
      // it equals previousBalance); skip 02/04 (empty desc) and 03/04 (Balance c/f).
      expect(
        result.transactions.length,
        2,
        reason:
            'txs=${result.transactions.map((t) => '${t.date.day}:${t.title}:${t.amount}').toList()} warnings=${result.warnings}',
      );
      expect(result.transactions[0].date.day, 1);
      expect(result.transactions[1].date.day, 4);
    });
  });

  group('Web scanned PDF OCR progress & cancellation flow', () {
    test('reports live page progress, skips blank pages cleanly, and normalizes rows', () async {
      final pdfBytes = _createBlankScannedPdfBytes(pages: 3);
      final pages = <String?>[
        '01/0425 UPI-SWIGGY 450:00 Dr 9,550.00\n',
        '', // blank separator page skipped by helper
        '02 04 2025 NEFT SALARY 0.00 50,000.00 59,550.00\n',
      ];
      final events = <StatementImportProgress>[];

      final result =
          await BankStatementParserService.parsePdfBytesWithOcrFallback(
            pdfBytes,
            fileName: 'web_scan_3p.pdf',
            isWeb: true,
            getPdfPageCount: (_) async => pages.length,
            ocrPageFallback: (_, pageIndex) async => pages[pageIndex],
            onProgress: events.add,
          );

      expect(result.transactions.length, 2);
      expect(result.transactions[0].amount, closeTo(450.0, 0.01));
      expect(result.transactions[1].amount, closeTo(50000.0, 0.01));
      expect(
        events.where((e) => e.stage == StatementImportStage.runningOcr).map((e) => e.currentPage).toSet(),
        {1, 2, 3},
      );
      expect(events.last.progress, 1.0);
      expect(events.last.transactionsFound, 2);
    });

    test('stops processing remaining pages immediately when cancelled', () async {
      final pdfBytes = _createBlankScannedPdfBytes(pages: 5);
      final token = StatementImportCancellationToken();
      var calledPages = 0;

      expect(
        () => BankStatementParserService.parsePdfBytesWithOcrFallback(
          pdfBytes,
          fileName: 'cancel_scan.pdf',
          isWeb: true,
          cancelToken: token,
          getPdfPageCount: (_) async => 5,
          ocrPageFallback: (_, pageIndex) async {
            calledPages++;
            if (pageIndex == 1) {
              token.cancel();
            }
            return '0${pageIndex + 1}/04/2025 UPI-SHOP 100.00 Dr 900.00\n';
          },
        ),
        throwsA(isA<StatementImportCancelledException>()),
      );

      // Give microtasks a chance to settle and confirm pages 3..5 never ran.
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(calledPages, 2);
    });

    test('aborts immediately on web when getPdfPageCount returns null (offline/blocked)', () async {
      final pdfBytes = _createHeaderOnlyPdfBytes();
      var ocrCalls = 0;

      final result =
          await BankStatementParserService.parsePdfBytesWithOcrFallback(
            pdfBytes,
            fileName: 'offline_scan.pdf',
            isWeb: true,
            getPdfPageCount: (_) async => null,
            ocrPageFallback: (_, _) async {
              ocrCalls++;
              return '01/04/2025 UPI-TEST 100.00 Dr';
            },
          );

      expect(ocrCalls, 0);
      expect(result.transactions, isEmpty);
      expect(result.warnings, isNotEmpty);
    });

    test('multi-page noisy OCR with split narration/amount lines never collapses to 0 rows', () async {
      final pdfBytes = _createBlankScannedPdfBytes(pages: 2);
      final pages = <String?>[
        '''
Statement of Account
Date Narration Ref Withdrawal Deposit Closing Balance
01/04/25 UPI-SWIGGY-ORDER
450.00 9,550.00
02/04/25 NEFT-SALARY-ACME
0.00 50,000.00 59,550.00
''',
        '''
Statement of Account
03/0425 UPI-AMAZON-INDIA
1,250 50 58,299.50
04 04 2025 UBER TRIP
04/04/2025 320:00 57,979.50
''',
      ];

      final result =
          await BankStatementParserService.parsePdfBytesWithOcrFallback(
            pdfBytes,
            fileName: 'noisy_split_2p.pdf',
            isWeb: true,
            getPdfPageCount: (_) async => pages.length,
            ocrPageFallback: (_, pageIndex) async => pages[pageIndex],
          );

      expect(result.transactions.length, 4);
      expect(result.transactions[0].amount, closeTo(450.0, 0.01));
      expect(result.transactions[1].amount, closeTo(50000.0, 0.01));
      expect(result.transactions[2].amount, closeTo(1250.50, 0.01));
      expect(result.transactions[3].amount, closeTo(320.0, 0.01));
    });
  });
}
