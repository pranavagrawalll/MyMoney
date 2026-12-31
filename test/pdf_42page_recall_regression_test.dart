import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mymoney/services/bank_statement_parser_service.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('42-page multi-page PDF recall regressions', () {
    test(
      'extracts all 402 transactions (315 debits, 87 credits) across a real 42-page PDF with parsePdfBytes and parsePdfBytesWithOcrFallback',
      () async {
        const totalPages = 42;
        const totalRows = 402;
        const targetCredits = 87;
        const targetDebits = totalRows - targetCredits; // 315

        final isCreditRow = List<bool>.generate(totalRows, (i) {
          return ((i + 1) * targetCredits ~/ totalRows) >
              (i * targetCredits ~/ totalRows);
        });
        expect(isCreditRow.where((c) => c).length, targetCredits);
        expect(isCreditRow.where((c) => !c).length, targetDebits);

        final doc = pw.Document();
        var runningBalance = 150000.0;
        var expectedIncome = 0.0;
        var expectedExpense = 0.0;
        var txIdx = 0;

        for (var p = 0; p < totalPages; p++) {
          // Distribute 402 rows across 42 pages (24 pages of 10, 18 pages of 9).
          final rowsOnPage = p < 24 ? 10 : 9;
          final pageRows = <pw.Widget>[];

          // Header block on every page.
          pageRows.addAll([
            pw.Positioned(left: 16, top: 18, child: pw.Text('HDFC BANK LTD.')),
            pw.Positioned(
              left: 460,
              top: 18,
              child: pw.Text('Page No .: ${p + 1}'),
            ),
            pw.Positioned(
              left: 16,
              top: 32,
              child: pw.Text('Account No : 50100123456789'),
            ),
            pw.Positioned(
              left: 16,
              top: 46,
              child: pw.Text('GSTIN: 27AAACH2702H1Z1'),
            ),
            pw.Positioned(left: 16, top: 70, child: pw.Text('Date')),
            pw.Positioned(left: 68, top: 70, child: pw.Text('Narration')),
            pw.Positioned(left: 225, top: 70, child: pw.Text('Chq./Ref.No.')),
            pw.Positioned(left: 315, top: 70, child: pw.Text('Value Dt')),
            pw.Positioned(
              left: 370,
              top: 70,
              child: pw.Text('Withdrawal Amt.'),
            ),
            pw.Positioned(left: 445, top: 70, child: pw.Text('Deposit Amt.')),
            pw.Positioned(
              left: 505,
              top: 70,
              child: pw.Text('Closing Balance'),
            ),
          ]);

          var y = 94.0;
          for (var r = 0; r < rowsOnPage && txIdx < totalRows; r++, txIdx++) {
            final i = txIdx;
            final month = ((i ~/ 34) % 12) + 1;
            final day = (i % 28) + 1;
            final dStr =
                '${day.toString().padLeft(2, '0')}/${month.toString().padLeft(2, '0')}/25';
            final ref = '000041234567${i.toString().padLeft(4, '0')}';
            final isCredit = isCreditRow[i];
            final amt = double.parse(
              (isCredit ? (1000.0 + (i % 9) * 125.25) : (250.0 + (i % 7) * 85.50))
                  .toStringAsFixed(2),
            );
            if (isCredit) {
              expectedIncome += amt;
              runningBalance = double.parse(
                (runningBalance + amt).toStringAsFixed(2),
              );
            } else {
              expectedExpense += amt;
              runningBalance = double.parse(
                (runningBalance - amt).toStringAsFixed(2),
              );
            }

            final narrationLine1 = isCredit
                ? 'NEFT CR-ACME PAYOUT $i'
                : switch (i % 5) {
                    0 => 'UPI-AIRTEL POSTPAID',
                    1 => 'UPI-GRAND HOTEL',
                    2 => 'UPI-BILL PAID',
                    3 => 'UPI-SWIGGY ORDER $i',
                    _ => 'UPI-ZOMATO PREPAID',
                  };
            final isWrapped = i % 3 == 0;

            pageRows.addAll([
              pw.Positioned(left: 16, top: y, child: pw.Text(dStr)),
              pw.Positioned(left: 68, top: y, child: pw.Text(narrationLine1)),
              if (isWrapped)
                pw.Positioned(
                  left: 68,
                  top: y + 11,
                  child: pw.Text('HDFC BANK REF $ref'),
                ),
              pw.Positioned(left: 225, top: y, child: pw.Text(ref)),
              pw.Positioned(left: 315, top: y, child: pw.Text(dStr)),
              if (!isCredit)
                pw.Positioned(
                  left: 392,
                  top: y,
                  child: pw.Text(amt.toStringAsFixed(2)),
                ),
              if (isCredit)
                pw.Positioned(
                  left: 460,
                  top: y,
                  child: pw.Text(amt.toStringAsFixed(2)),
                ),
              pw.Positioned(
                left: 515,
                top: y,
                child: pw.Text(runningBalance.toStringAsFixed(2)),
              ),
            ]);
            y += isWrapped ? 32.0 : 22.0;
          }

          pageRows.add(
            pw.Positioned(
              left: 16,
              top: 760,
              child: pw.Text(
                'HDFC BANK LIMITED - Registered Office Address: Mumbai 400013',
              ),
            ),
          );

          doc.addPage(
            pw.Page(
              margin: pw.EdgeInsets.zero,
              build: (_) => pw.Stack(children: pageRows),
            ),
          );
        }

        expect(txIdx, totalRows);
        final pdfBytes = Uint8List.fromList(await doc.save());

        final syncResult = BankStatementParserService.parsePdfBytes(
          pdfBytes,
          fileName: 'hdfc_42_pages.pdf',
        );
        expect(syncResult.transactions.length, totalRows);
        expect(
          syncResult.transactions.where((t) => t.isIncome).length,
          targetCredits,
        );
        expect(
          syncResult.transactions.where((t) => !t.isIncome).length,
          targetDebits,
        );
        expect(syncResult.totalIncome, closeTo(expectedIncome, 0.05));
        expect(syncResult.totalExpense, closeTo(expectedExpense, 0.05));

        var ocrCalled = false;
        final asyncResult =
            await BankStatementParserService.parsePdfBytesWithOcrFallback(
              pdfBytes,
              fileName: 'hdfc_42_pages.pdf',
              ocrPageFallback: (_, _) async {
                ocrCalled = true;
                return null;
              },
            );
        expect(ocrCalled, isFalse);
        expect(asyncResult.transactions.length, totalRows);
        expect(
          asyncResult.transactions.where((t) => t.isIncome).length,
          targetCredits,
        );
        expect(
          asyncResult.transactions.where((t) => !t.isIncome).length,
          targetDebits,
        );
        expect(asyncResult.totalIncome, closeTo(expectedIncome, 0.05));
        expect(asyncResult.totalExpense, closeTo(expectedExpense, 0.05));
      },
    );

    test(
      'does not drop amount tokens preceded by words ending in id/tel/mob/ref',
      () {
        const text = '''
Opening Balance 10,000.00
Date Narration Withdrawal Amt. Deposit Amt. Closing Balance
01/04/25 UPI-AIRTEL 499.00 9,501.00
02/04/25 UPI-AIRTEL-POSTPAID 799.00 8,702.00
03/04/25 UPI-GRAND-HOTEL 1,250.50 7,451.50
04/04/25 UPI-BILL-PAID 320.00 7,131.50
05/04/25 UPI-JIO-PREPAID 299.00 6,832.50
''';
        final result = BankStatementParserService.parsePdfExtractedText(
          text,
          fileName: 'word_boundary.pdf',
        );
        expect(result.transactions.length, 5);
        expect(
          result.transactions.map((t) => t.amount).toList(),
          [499.0, 799.0, 1250.5, 320.0, 299.0],
        );
        expect(result.transactions.every((t) => !t.isIncome), isTrue);
      },
    );

    test(
      'pairs more than 12 consecutive grouped narration lines with their grouped date/amount/balance lines',
      () {
        final buf = StringBuffer();
        buf.writeln('Opening Balance 50,000.00');
        buf.writeln(
          'Date Narration Value Dt Withdrawal Amt. Deposit Amt. Closing Balance',
        );
        const count = 20;
        for (var i = 0; i < count; i++) {
          buf.writeln('05/04/25 UPI-MERCHANT-$i');
        }
        var bal = 50000.0;
        for (var i = 0; i < count; i++) {
          final amt = 100.0 + i;
          bal -= amt;
          buf.writeln(
            '05/04/25 ${amt.toStringAsFixed(2)} ${bal.toStringAsFixed(2)}',
          );
        }

        final result = BankStatementParserService.parsePdfExtractedText(
          buf.toString(),
          fileName: 'grouped_20.pdf',
        );
        expect(result.transactions.length, count);
        for (var i = 0; i < count; i++) {
          expect(result.transactions[i].amount, closeTo(100.0 + i, 0.01));
          expect(result.transactions[i].isIncome, isFalse);
        }
      },
    );

    test(
      'parses mixed decimal formats (1,250.50, 1.250,50, 6.799.00, 1,280,40) accurately in PDF text and OCR normalization',
      () {
        const text = '''
Opening Balance 50,000.00
Date Narration Amount Balance
01/04/25 UPI-ALPHA 1,250.50 48,749.50
02/04/25 UPI-BETA 1.250,50 47,499.00
03/04/25 UPI-GAMMA 6.799.00 40,700.00
04/04/25 UPI-DELTA 1,280,40 39,419.60
''';
        final direct = BankStatementParserService.parsePdfExtractedText(
          text,
          fileName: 'mixed_decimals.pdf',
        );
        expect(direct.transactions.length, 4);
        expect(
          direct.transactions.map((t) => t.amount).toList(),
          [1250.5, 1250.5, 6799.0, 1280.4],
        );

        final normalized = BankStatementParserService.normalizeOcrStatementText(
          text,
        );
        final afterNorm = BankStatementParserService.parsePdfExtractedText(
          normalized,
          fileName: 'mixed_decimals_ocr.pdf',
        );
        expect(afterNorm.transactions.length, 4);
        expect(
          afterNorm.transactions.map((t) => t.amount).toList(),
          [1250.5, 1250.5, 6799.0, 1280.4],
        );
      },
    );

    test(
      'parsePdfBytesWithOcrFallback runs OCR when selectable text severely under-extracts rows and keeps the higher-count result',
      () async {
        // Build a PDF where 10 dated lines exist in selectable text, but 8 of
        // them have intentionally broken unparseable amounts so selectable
        // parsing only extracts 2 (< 65% of txEstimate=10).
        final doc = pw.Document();
        doc.addPage(
          pw.Page(
            margin: const pw.EdgeInsets.all(24),
            build: (_) => pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('Date Narration Amount Balance'),
                pw.Text('01/04/25 UPI-GOOD-1 100.00 9,900.00'),
                pw.Text('02/04/25 UPI-GOOD-2 200.00 9,700.00'),
                for (var i = 3; i <= 10; i++)
                  pw.Text('0${i % 9 + 1}/04/25 UPI-CORRUPT-$i ### ###'),
              ],
            ),
          ),
        );
        final pdfBytes = Uint8List.fromList(await doc.save());

        var ocrInvoked = false;
        final rescued =
            await BankStatementParserService.parsePdfBytesWithOcrFallback(
              pdfBytes,
              fileName: 'low_recall.pdf',
              getPdfPageCount: (_) async => 1,
              ocrPageFallback: (_, pageIndex) async {
                ocrInvoked = true;
                return '''
Date Narration Amount Balance
01/04/25 UPI-GOOD-1 100.00 9,900.00
02/04/25 UPI-GOOD-2 200.00 9,700.00
03/04/25 UPI-RESCUED-3 300.00 9,400.00
04/04/25 UPI-RESCUED-4 400.00 9,000.00
05/04/25 UPI-RESCUED-5 500.00 8,500.00
06/04/25 UPI-RESCUED-6 600.00 7,900.00
07/04/25 UPI-RESCUED-7 700.00 7,200.00
08/04/25 UPI-RESCUED-8 800.00 6,400.00
09/04/25 UPI-RESCUED-9 900.00 5,500.00
10/04/25 UPI-RESCUED-10 1,000.00 4,500.00
''';
              },
            );
        expect(ocrInvoked, isTrue);
        expect(rescued.transactions.length, 10);

        // If OCR returns empty/null, partial selectable rows are preserved.
        final preserved =
            await BankStatementParserService.parsePdfBytesWithOcrFallback(
              pdfBytes,
              fileName: 'low_recall_empty_ocr.pdf',
              getPdfPageCount: (_) async => 1,
              ocrPageFallback: (_, _) async => '',
            );
        expect(preserved.transactions.length, 2);
      },
    );

    test(
      'parses real HDFC scanned OCR blocks with border-touching diacritics, multi-dot thousands, and missing continuation headers',
      () {
        const ocrText = '''
Page No .: 1
From : 01/04/2026 To : 28/12/2026 Statement of account
Narration Chq./Ref.No. Value Dt Withdrawal Amt. Deposit Amt. Closing Balance
07/04/26 AMB CHRG INCL GST MAR26-EPR2709615951794 EPR2709615951794 07/04/26 263.30 0.00
13/04/26 CASH DEPOSIT BY • AKIL - PACHORA 13/04/26 5,000.00 5,000.00
15/04/26 IMPS-610515614420-AMAZON SELLER SERVICES 0000610515614420 15/04/26 899.00 5.899.00
PVT
17/04/26 UPI-RAMDEV TRADING 0000976277598610 17/04/26Í 1.200.00 7.099.00
COMPA-MOHAN.AGRAWAL90
YBL-IBKL0000642-976277598610-PAYMENT FROM PHONE
20/04/26 UPLSATYAM MEDICAL AND 0000466907242260 20/0426Í 90.00 7.009.00
HDFC BANK LIMITED
Page No .: 21
From : 01/04/2026 To : 28/12/2026 Statement of account
RUPI-103862121303-PAY VIA RAZORPAY
18/08/26 UPI-RAMDEV TRADING 0000052479430291 18/08/26šŚ 12.000.00 19.724.82
COMPA-MOHAN.AGRAWAL90
18/08/26 UPI-ARKFIT ARENA SINHAGA-VYAPAR.17569370 0000351865960461 18/08/26Ś 12.000.00 7.724.82
19/08/26 UPI-PHONEPE-PHONEPEWALLETTOPUP@AXL-UTIBO 0000770029346433 19/08/26 24.00 7.700.82ł
19/08/26 UPI-SHREE KRISHNA XEROX -Q385821960@YBL- 0000618470312479 19/08/26 110.00 7.590.82
HDFC BANK LIMITED
''';
        final normalized = BankStatementParserService.normalizeOcrStatementText(
          ocrText,
        );
        expect(normalized, isNot(contains('18/08/26šŚ')));
        expect(normalized, isNot(contains('7.700.82ł')));
        expect(normalized, isNot(contains('17/04/26Í')));
        expect(normalized, isNot(contains('20/0426Í')));

        final result = BankStatementParserService.parsePdfExtractedText(
          normalized,
          fileName: 'Acct Statement_9433_ocr.pdf',
        );
        expect(result.transactions.length, 9);
        expect(
          result.transactions.map((t) => t.amount).toList(),
          [263.3, 5000.0, 899.0, 1200.0, 90.0, 12000.0, 12000.0, 24.0, 110.0],
        );
        expect(
          result.transactions.map((t) => t.isIncome).toList(),
          [false, true, true, true, false, true, false, false, false],
        );
      },
    );

    test(
      'does not flip incoming PAYMENT FROM PHONE credits to debits when running balance is stale or jumps upward',
      () {
        // Simulates a missed small row (stale previousBalance off by ₹50) followed
        // by real HDFC incoming credits whose narration ends with PAYMENT FROM PHONE,
        // a back-to-back ₹12,000 debit with the same narration suffix, and mixed
        // decimal formats + border-touching diacritics (24,000.00łśł).
        const text = '''
Opening Balance 6,366.54
Date Narration Chq./Ref.No. Value Dt Withdrawal Amt. Deposit Amt. Closing Balance
20/11/26 UPI-BHUSHAN CHANDRAKANT 0000632438739864 20/11/26 24,000.00łśł 30,316.54
20/11/26 UPI-NEW GURU DATTA TRANS 0000713914286024 20/11/26 8.500.00 38.816.54
COMPA-MOHAN-PAYMENT FROM PHONE
20/11/26 UPI-RAMDEV TRADING 0000052479430291 20/11/26 12,000.00 50,816.54
YBL-IBKL0000642-052479430291-PAYMENT FROM PHONE
21/11/26 UPI-ARKFIT ARENA 0000351865960461 21/11/26 12,000.00 38,816.54
HDFC0000123-351865960461-PAYMENT FROM PHONE
21/11/26 UPI-GROCERY MART 0000351865960999 21/11/26 1.250,50 37,566.04
22/11/26 UPI-REFUND-STORE 0000351865961111 22/11/26 1,280,40 38,846.44
''';
        final normalized = BankStatementParserService.normalizeOcrStatementText(
          text,
        );
        final result = BankStatementParserService.parsePdfExtractedText(
          normalized,
          fileName: 'hdfc_direction_and_balance.pdf',
        );

        expect(result.transactions.length, 6);
        expect(
          result.transactions.map((t) => t.amount).toList(),
          [24000.0, 8500.0, 12000.0, 12000.0, 1250.5, 1280.4],
        );
        expect(
          result.transactions.map((t) => t.isIncome).toList(),
          [true, true, true, false, false, true],
        );
        expect(result.totalIncome, closeTo(45780.4, 0.01));
        expect(result.totalExpense, closeTo(13250.5, 0.01));
      },
    );
  });
}
