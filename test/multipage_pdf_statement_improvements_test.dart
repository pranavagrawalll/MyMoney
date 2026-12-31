import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mymoney/services/bank_statement_parser_service.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Multi-page PDF statement parsing improvements', () {
    test(
      'skips repeating branch/address/GSTN/IFSC/MICR/notes blocks and inline side metadata without dropping rows or polluting narrations',
      () async {
        final doc = pw.Document();

        doc.addPage(
          pw.Page(
            margin: pw.EdgeInsets.zero,
            build: (_) => pw.Stack(
              children: [
                pw.Positioned(left: 16, top: 18, child: pw.Text('HDFC BANK LTD.')),
                pw.Positioned(left: 16, top: 32, child: pw.Text('Branch Name: Pune Main')),
                pw.Positioned(left: 16, top: 44, child: pw.Text('Branch Address: MG Road, Pune')),
                pw.Positioned(left: 16, top: 56, child: pw.Text('GSTN: 27AAACH2702H1Z1')),
                pw.Positioned(left: 300, top: 56, child: pw.Text('IFSC: HDFC0000123')),
                pw.Positioned(left: 440, top: 18, child: pw.Text('Page 1 of 2')),

                // Header
                pw.Positioned(left: 16, top: 80, child: pw.Text('Date')),
                pw.Positioned(left: 80, top: 80, child: pw.Text('Description')),
                pw.Positioned(left: 260, top: 80, child: pw.Text('Debit')),
                pw.Positioned(left: 340, top: 80, child: pw.Text('Credit')),
                pw.Positioned(left: 420, top: 80, child: pw.Text('Balance')),

                // Row 1 with wrapped narration interrupted by side metadata label
                pw.Positioned(left: 16, top: 106, child: pw.Text('01/04/2025')),
                pw.Positioned(left: 80, top: 106, child: pw.Text('UPI-SWIGGY ORDER')),
                pw.Positioned(left: 260, top: 106, child: pw.Text('450.00')),
                pw.Positioned(left: 420, top: 106, child: pw.Text('9,550.00')),
                pw.Positioned(left: 510, top: 106, child: pw.Text('GSTN: 27AAACH2702H1Z1')),

                // Metadata between rows
                pw.Positioned(left: 16, top: 124, child: pw.Text('Note: Interest rate 3.50% p.a.')),
                pw.Positioned(left: 16, top: 136, child: pw.Text('Toll Free: 1800 202 6161')),

                // Row 2
                pw.Positioned(left: 16, top: 158, child: pw.Text('02/04/2025')),
                pw.Positioned(left: 80, top: 158, child: pw.Text('NEFT CR-ACME SALARY')),
                pw.Positioned(left: 340, top: 158, child: pw.Text('50,000.00')),
                pw.Positioned(left: 420, top: 158, child: pw.Text('59,550.00')),
              ],
            ),
          ),
        );

        doc.addPage(
          pw.Page(
            margin: pw.EdgeInsets.zero,
            build: (_) => pw.Stack(
              children: [
                pw.Positioned(left: 16, top: 18, child: pw.Text('Branch Address: MG Road, Pune')),
                pw.Positioned(left: 16, top: 32, child: pw.Text('MICR: 411240002')),
                pw.Positioned(left: 16, top: 44, child: pw.Text('CKYC: 10020030040050')),
                pw.Positioned(left: 440, top: 18, child: pw.Text('Page 2 of 2')),

                // Repeated header
                pw.Positioned(left: 16, top: 70, child: pw.Text('Date')),
                pw.Positioned(left: 80, top: 70, child: pw.Text('Description')),
                pw.Positioned(left: 260, top: 70, child: pw.Text('Debit')),
                pw.Positioned(left: 340, top: 70, child: pw.Text('Credit')),
                pw.Positioned(left: 420, top: 70, child: pw.Text('Balance')),

                // Row 3 on continuation page
                pw.Positioned(left: 16, top: 96, child: pw.Text('03/04/2025')),
                pw.Positioned(left: 80, top: 96, child: pw.Text('UPI-DMART GROCERIES')),
                pw.Positioned(left: 260, top: 96, child: pw.Text('1,250.50')),
                pw.Positioned(left: 420, top: 96, child: pw.Text('58,299.50')),

                pw.Positioned(
                  left: 16,
                  top: 140,
                  child: pw.Text('Legend: DR=Debit, CR=Credit'),
                ),
                pw.Positioned(
                  left: 16,
                  top: 154,
                  child: pw.Text('This is an authenticated computer generated statement.'),
                ),
              ],
            ),
          ),
        );

        final pdfBytes = Uint8List.fromList(await doc.save());
        var ocrCalls = 0;

        final result =
            await BankStatementParserService.parsePdfBytesWithOcrFallback(
              pdfBytes,
              fileName: 'metadata_multipage.pdf',
              isWeb: true,
              ocrPageFallback: (_, _) async {
                ocrCalls++;
                return 'SHOULD NOT RUN OCR';
              },
              ocrFallback: (_) async {
                ocrCalls++;
                return 'SHOULD NOT RUN OCR';
              },
            );

        expect(ocrCalls, 0, reason: 'Direct text extraction must avoid slow OCR');
        expect(result.transactions.length, 3);
        expect(result.totalIncome, closeTo(50000.0, 0.01));
        expect(result.totalExpense, closeTo(1700.50, 0.01));
        expect(
          result.transactions[0].rawDescription.toUpperCase(),
          isNot(contains('GSTN')),
        );
        expect(
          result.transactions[0].rawDescription.toUpperCase(),
          isNot(contains('TOLL FREE')),
        );
      },
    );

    test(
      'matches consecutive grouped narration lines to their grouped date/amount/balance lines accurately',
      () {
        const groupedText = '''
HDFC BANK LTD.
Opening Balance 10,000.00
Date Narration Value Dt Withdrawal Deposit Balance
01/04/25 UPI-SWIGGY-ORDER1
02/04/25 UPI-ZOMATO-ORDER2
01/04/25 450.00 9,550.00
02/04/25 320.00 9,230.00
03/04/25 NEFT CR-ACME SALARY 50,000.00 59,230.00
''';

        final result = BankStatementParserService.parsePdfExtractedText(
          groupedText,
          fileName: 'grouped_rows.pdf',
        );

        expect(result.transactions.length, 3);
        expect(result.transactions[0].date, DateTime(2025, 4, 1));
        expect(result.transactions[0].rawDescription, contains('SWIGGY'));
        expect(result.transactions[0].amount, closeTo(450.0, 0.01));
        expect(result.transactions[0].isIncome, isFalse);

        expect(result.transactions[1].date, DateTime(2025, 4, 2));
        expect(result.transactions[1].rawDescription, contains('ZOMATO'));
        expect(result.transactions[1].amount, closeTo(320.0, 0.01));
        expect(result.transactions[1].isIncome, isFalse);

        expect(result.transactions[2].date, DateTime(2025, 4, 3));
        expect(result.transactions[2].amount, closeTo(50000.0, 0.01));
        expect(result.transactions[2].isIncome, isTrue);
      },
    );

    test(
      'parses mixed comma and dot decimal separators accurately in direct PDF text and CSV',
      () {
        const mixedPdfText = '''
Opening Balance 1.00.000,00
Date Narration Amount Balance
01/04/2025 UPI-SWIGGY-FOOD 450,00 99.550,00
02/04/2025 UPI-AMAZON-ORDER 1.250,50 98.299,50
03/04/2025 NEFT CR-SALARY 1.24,550.00 2,22.849.50
04/04/2025 UPI-CAFE-COFFEE 250,50 Dr 2,22,599.00
''';

        final pdfResult = BankStatementParserService.parsePdfExtractedText(
          mixedPdfText,
          fileName: 'mixed_decimals.pdf',
        );

        expect(pdfResult.transactions.length, 4);
        expect(pdfResult.transactions[0].amount, closeTo(450.0, 0.01));
        expect(pdfResult.transactions[0].isIncome, isFalse);
        expect(pdfResult.transactions[1].amount, closeTo(1250.50, 0.01));
        expect(pdfResult.transactions[1].isIncome, isFalse);
        expect(pdfResult.transactions[2].amount, closeTo(124550.0, 0.01));
        expect(pdfResult.transactions[2].isIncome, isTrue);
        expect(pdfResult.transactions[3].amount, closeTo(250.50, 0.01));
        expect(pdfResult.transactions[3].isIncome, isFalse);

        const mixedCsv = '''
Date,Description,Debit,Credit,Balance
01/04/2025,SWIGGY,"450,00",,"99.550,00"
02/04/2025,AMAZON,"1.250,50",,"98.299,50"
03/04/2025,SALARY,,"1.24,550.00","2,22.849.50"
''';
        final csvResult = BankStatementParserService.parseCsvString(
          mixedCsv,
          fileName: 'mixed_decimals.csv',
        );

        expect(csvResult.transactions.length, 3);
        expect(csvResult.totalExpense, closeTo(1700.50, 0.01));
        expect(csvResult.totalIncome, closeTo(124550.0, 0.01));
      },
    );
  });
}
