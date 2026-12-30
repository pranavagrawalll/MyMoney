import 'package:flutter_test/flutter_test.dart';
import 'package:mymoney/services/bank_statement_parser_service.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('HDFC Bank PDF / OCR statement accuracy', () {
    test(
      '7-column multi-page HDFC PDF with wrapped narrations, Value Dt, and GSTIN/footer blocks matches CSV exactly',
      () async {
        const csv = '''
Date,Narration,Chq./Ref.No.,Value Dt,Withdrawal Amt.,Deposit Amt.,Closing Balance
01/04/25,UPI-SWIGGY-SWIGGY@AXISBANK-412345678901 PAYMENT FROM PHONE,0000412345678901,01/04/25,450.00,,124550.00
01/04/25,NEFT CR-HDFC0000240-ACME PVT LTD-SALARY MAR 25,HDFCN52025040112,01/04/25,,50000.00,174550.00
02/04/25,UPI-ZOMATO-USER12.34@OKAXIS-412399887766 ORDER 12345,0000412399887766,02/04/25,620.50,,173929.50
03/04/25,UPI-AMAZON INDIA-AMZN@APL-412300112233 REFUND,0000412300112233,03/04/25,,1200.00,175129.50
03/04/25,POS 416021XXXXXX1234 DMART RETAIL,0000000000998877,03/04/25,2350.00,,172779.50
''';
        final csvResult = BankStatementParserService.parseCsvString(
          csv,
          fileName: 'hdfc.csv',
        );

        final doc = pw.Document();
        pw.Widget headerRow(double top) => pw.Stack(
          children: [
            pw.Positioned(left: 16, top: top, child: pw.Text('Date')),
            pw.Positioned(left: 68, top: top, child: pw.Text('Narration')),
            pw.Positioned(left: 220, top: top, child: pw.Text('Chq./Ref.No.')),
            pw.Positioned(left: 310, top: top, child: pw.Text('Value Dt')),
            pw.Positioned(
              left: 365,
              top: top,
              child: pw.Text('Withdrawal Amt.'),
            ),
            pw.Positioned(left: 440, top: top, child: pw.Text('Deposit Amt.')),
            pw.Positioned(
              left: 505,
              top: top,
              child: pw.Text('Closing Balance'),
            ),
          ],
        );

        // Page 1: HDFC header block + 3 transactions (with wrapped narration lines) + footer
        doc.addPage(
          pw.Page(
            margin: pw.EdgeInsets.zero,
            build: (_) => pw.Stack(
              children: [
                pw.Positioned(
                  left: 16,
                  top: 20,
                  child: pw.Text('HDFC BANK LTD.'),
                ),
                pw.Positioned(
                  left: 16,
                  top: 34,
                  child: pw.Text('Account No : 50100123456789'),
                ),
                pw.Positioned(
                  left: 16,
                  top: 48,
                  child: pw.Text(
                    'Statement of account From : 01/04/2025 To : 30/04/2025',
                  ),
                ),
                pw.Positioned(left: 460, top: 20, child: pw.Text('Page No .: 1')),
                pw.Positioned(
                  left: 16,
                  top: 62,
                  child: pw.Text('GSTIN: 27AAACH2702H1Z1'),
                ),
                pw.Positioned(
                  left: 300,
                  top: 62,
                  child: pw.Text('OD Limit : 0.00'),
                ),
                headerRow(88),
                // Tx 1 (wrapped onto 2 lines)
                pw.Positioned(left: 16, top: 112, child: pw.Text('01/04/25')),
                pw.Positioned(
                  left: 68,
                  top: 112,
                  child: pw.Text('UPI-SWIGGY-SWIGGY@AXISBANK-'),
                ),
                pw.Positioned(
                  left: 68,
                  top: 124,
                  child: pw.Text('412345678901-PAYMENT FROM PHONE'),
                ),
                pw.Positioned(
                  left: 220,
                  top: 112,
                  child: pw.Text('0000412345678901'),
                ),
                pw.Positioned(left: 310, top: 112, child: pw.Text('01/04/25')),
                pw.Positioned(left: 392, top: 112, child: pw.Text('450.00')),
                pw.Positioned(
                  left: 515,
                  top: 112,
                  child: pw.Text('1,24,550.00'),
                ),
                // Tx 2 (same date, credit)
                pw.Positioned(left: 16, top: 146, child: pw.Text('01/04/25')),
                pw.Positioned(
                  left: 68,
                  top: 146,
                  child: pw.Text('NEFT CR-HDFC0000240-ACME PVT'),
                ),
                pw.Positioned(
                  left: 68,
                  top: 158,
                  child: pw.Text('LTD-SALARY MAR 25'),
                ),
                pw.Positioned(
                  left: 220,
                  top: 146,
                  child: pw.Text('HDFCN52025040112'),
                ),
                pw.Positioned(left: 310, top: 146, child: pw.Text('01/04/25')),
                pw.Positioned(left: 452, top: 146, child: pw.Text('50,000.00')),
                pw.Positioned(
                  left: 515,
                  top: 146,
                  child: pw.Text('1,74,550.00'),
                ),
                // Tx 3 (UPI ID contains decimal digits!)
                pw.Positioned(left: 16, top: 180, child: pw.Text('02/04/25')),
                pw.Positioned(
                  left: 68,
                  top: 180,
                  child: pw.Text('UPI-ZOMATO-USER12.34@OKAXIS-'),
                ),
                pw.Positioned(
                  left: 68,
                  top: 192,
                  child: pw.Text('412399887766 ORDER 12345'),
                ),
                pw.Positioned(
                  left: 220,
                  top: 180,
                  child: pw.Text('0000412399887766'),
                ),
                pw.Positioned(left: 310, top: 180, child: pw.Text('02/04/25')),
                pw.Positioned(left: 392, top: 180, child: pw.Text('620.50')),
                pw.Positioned(
                  left: 515,
                  top: 180,
                  child: pw.Text('1,73,929.50'),
                ),
                // Footer
                pw.Positioned(
                  left: 16,
                  top: 760,
                  child: pw.Text(
                    'HDFC BANK LIMITED - Registered Office Address: Mumbai 400013',
                  ),
                ),
              ],
            ),
          ),
        );

        // Page 2: repeated HDFC header + 2 same-day transactions + summary block
        doc.addPage(
          pw.Page(
            margin: pw.EdgeInsets.zero,
            build: (_) => pw.Stack(
              children: [
                pw.Positioned(
                  left: 16,
                  top: 20,
                  child: pw.Text('HDFC BANK LTD.'),
                ),
                pw.Positioned(
                  left: 16,
                  top: 34,
                  child: pw.Text('Account No : 50100123456789'),
                ),
                pw.Positioned(
                  left: 16,
                  top: 48,
                  child: pw.Text('Address : 123 MG Road, Pune 411001'),
                ),
                pw.Positioned(left: 460, top: 20, child: pw.Text('Page No .: 2')),
                pw.Positioned(
                  left: 16,
                  top: 62,
                  child: pw.Text('OD Limit : 0.00'),
                ),
                headerRow(88),
                // Tx 4 (credit refund)
                pw.Positioned(left: 16, top: 112, child: pw.Text('03/04/25')),
                pw.Positioned(
                  left: 68,
                  top: 112,
                  child: pw.Text('UPI-AMAZON INDIA-AMZN@APL-'),
                ),
                pw.Positioned(
                  left: 68,
                  top: 124,
                  child: pw.Text('412300112233 REFUND'),
                ),
                pw.Positioned(
                  left: 220,
                  top: 112,
                  child: pw.Text('0000412300112233'),
                ),
                pw.Positioned(left: 310, top: 112, child: pw.Text('03/04/25')),
                pw.Positioned(left: 454, top: 112, child: pw.Text('1,200.00')),
                pw.Positioned(
                  left: 515,
                  top: 112,
                  child: pw.Text('1,75,129.50'),
                ),
                // Tx 5 (same date, debit)
                pw.Positioned(left: 16, top: 146, child: pw.Text('03/04/25')),
                pw.Positioned(
                  left: 68,
                  top: 146,
                  child: pw.Text('POS 416021XXXXXX1234 DMART RETAIL'),
                ),
                pw.Positioned(
                  left: 220,
                  top: 146,
                  child: pw.Text('0000000000998877'),
                ),
                pw.Positioned(left: 310, top: 146, child: pw.Text('03/04/25')),
                pw.Positioned(left: 386, top: 146, child: pw.Text('2,350.00')),
                pw.Positioned(
                  left: 515,
                  top: 146,
                  child: pw.Text('1,72,779.50'),
                ),
                // Summary footer
                pw.Positioned(
                  left: 16,
                  top: 200,
                  child: pw.Text('STATEMENT SUMMARY :-'),
                ),
                pw.Positioned(
                  left: 16,
                  top: 216,
                  child: pw.Text(
                    'Opening Balance  Dr Count  Cr Count  Debits  Credits  Closing Bal',
                  ),
                ),
                pw.Positioned(
                  left: 16,
                  top: 230,
                  child: pw.Text(
                    '1,25,000.00  3  2  3,420.50  51,200.00  1,72,779.50',
                  ),
                ),
                pw.Positioned(
                  left: 16,
                  top: 250,
                  child: pw.Text(
                    'Contents of this statement will be considered correct if no error is reported within 30 days.',
                  ),
                ),
              ],
            ),
          ),
        );

        final pdfBytes = await doc.save();
        final pdfResult = await BankStatementParserService.parseBytes(
          bytes: pdfBytes,
          fileName: 'hdfc_statement.pdf',
        );

        expect(pdfResult.transactions.length, csvResult.transactions.length);
        expect(pdfResult.totalIncome, closeTo(csvResult.totalIncome, 0.01));
        expect(pdfResult.totalExpense, closeTo(csvResult.totalExpense, 0.01));
        for (var i = 0; i < csvResult.transactions.length; i++) {
          expect(
            pdfResult.transactions[i].isIncome,
            csvResult.transactions[i].isIncome,
            reason: 'Row $i direction mismatch',
          );
          expect(
            pdfResult.transactions[i].amount,
            closeTo(csvResult.transactions[i].amount, 0.01),
            reason: 'Row $i amount mismatch',
          );
        }
      },
    );

    test(
      'wrapped 2-line HDFC column header preserves Closing Balance column instead of flipping it to Deposit',
      () async {
        final doc = pw.Document();
        doc.addPage(
          pw.Page(
            margin: pw.EdgeInsets.zero,
            build: (_) => pw.Stack(
              children: [
                // 2-line header: "Withdrawal / Deposit / Closing" on line 1,
                // "Amt. / Amt. / Balance" on line 2.
                pw.Positioned(left: 16, top: 40, child: pw.Text('Date')),
                pw.Positioned(left: 70, top: 40, child: pw.Text('Narration')),
                pw.Positioned(
                  left: 240,
                  top: 40,
                  child: pw.Text('Chq./Ref.No.'),
                ),
                pw.Positioned(left: 320, top: 40, child: pw.Text('Value')),
                pw.Positioned(left: 320, top: 52, child: pw.Text('Dt')),
                pw.Positioned(left: 375, top: 40, child: pw.Text('Withdrawal')),
                pw.Positioned(left: 375, top: 52, child: pw.Text('Amt.')),
                pw.Positioned(left: 445, top: 40, child: pw.Text('Deposit')),
                pw.Positioned(left: 445, top: 52, child: pw.Text('Amt.')),
                pw.Positioned(left: 510, top: 40, child: pw.Text('Closing')),
                pw.Positioned(left: 510, top: 52, child: pw.Text('Balance')),

                pw.Positioned(left: 16, top: 76, child: pw.Text('01/04/25')),
                pw.Positioned(
                  left: 70,
                  top: 76,
                  child: pw.Text('UPI-SWIGGY ORDER'),
                ),
                pw.Positioned(
                  left: 240,
                  top: 76,
                  child: pw.Text('0000412345678901'),
                ),
                pw.Positioned(left: 320, top: 76, child: pw.Text('01/04/25')),
                pw.Positioned(left: 392, top: 76, child: pw.Text('450.00')),
                pw.Positioned(
                  left: 515,
                  top: 76,
                  child: pw.Text('1,24,550.00'),
                ),

                pw.Positioned(left: 16, top: 102, child: pw.Text('02/04/25')),
                pw.Positioned(
                  left: 70,
                  top: 102,
                  child: pw.Text('NEFT CR-SALARY'),
                ),
                pw.Positioned(
                  left: 240,
                  top: 102,
                  child: pw.Text('HDFCN52025040212'),
                ),
                pw.Positioned(left: 320, top: 102, child: pw.Text('02/04/25')),
                pw.Positioned(left: 452, top: 102, child: pw.Text('50,000.00')),
                pw.Positioned(
                  left: 515,
                  top: 102,
                  child: pw.Text('1,74,550.00'),
                ),
              ],
            ),
          ),
        );

        final pdfBytes = await doc.save();
        final result = await BankStatementParserService.parseBytes(
          bytes: pdfBytes,
          fileName: 'hdfc_twoline_header.pdf',
        );

        expect(result.transactions.length, 2);
        expect(result.transactions[0].isIncome, isFalse);
        expect(result.transactions[0].amount, closeTo(450.0, 0.01));
        expect(result.transactions[1].isIncome, isTrue);
        expect(result.transactions[1].amount, closeTo(50000.0, 0.01));
        expect(result.totalIncome, closeTo(50000.0, 0.01));
        expect(result.totalExpense, closeTo(450.0, 0.01));
      },
    );

    test(
      'OCR extracted text from 42-page HDFC statement ignores headers/GSTIN/footers, UPI decimals, and RRN numbers',
      () {
        final buf = StringBuffer();
        var balance = 200000.0;
        var expectedIncome = 0.0;
        var expectedExpense = 0.0;
        var expectedCount = 0;

        for (var page = 1; page <= 42; page++) {
          buf.writeln('HDFC BANK LTD.');
          buf.writeln('We understand your world');
          buf.writeln('Account No : 50100123456789');
          buf.writeln('Statement of account From : 01/04/2025 To : 31/03/2026');
          buf.writeln('GSTIN: 27AAACH2702H1Z1');
          buf.writeln('Address : 123 MG Road, Mumbai 400001');
          buf.writeln('OD Limit : 0.00');
          buf.writeln('Page No .: $page');
          buf.writeln(
            'Date Narration Chq./Ref.No. Value Dt Withdrawal Amt. Deposit Amt. Closing Balance',
          );

          final day = ((page - 1) % 28) + 1;
          final dStr = '${day.toString().padLeft(2, '0')}/04/25';

          // Tx A: Multi-line UPI debit with decimal inside UPI handle and RRN
          final debitA = 100.0 + page;
          balance -= debitA;
          expectedExpense += debitA;
          expectedCount++;
          buf.writeln(
            '$dStr UPI-MERCHANT-USER12.34@OKAXIS-UTIB0000123- 00004123456789${page.toString().padLeft(2, '0')} $dStr ${debitA.toStringAsFixed(2)} ${balance.toStringAsFixed(2)}',
          );
          buf.writeln('PAYMENT FROM PHONE');

          // Tx B: Same-date credit on every 3rd page, otherwise debit
          final amtB = page % 3 == 0 ? 5000.0 : 250.50;
          if (page % 3 == 0) {
            balance += amtB;
            expectedIncome += amtB;
            expectedCount++;
            buf.writeln(
              '$dStr NEFT CR-HDFC0000240-ACME CORP-PAYOUT HDFCN520250401${page.toString().padLeft(2, '0')} $dStr ${amtB.toStringAsFixed(2)} ${balance.toStringAsFixed(2)}',
            );
          } else {
            balance -= amtB;
            expectedExpense += amtB;
            expectedCount++;
            buf.writeln(
              '$dStr UPI-ZOMATO-ORDER@HDFCBANK-4123998877${page.toString().padLeft(2, '0')} 00004123998877${page.toString().padLeft(2, '0')} $dStr ${amtB.toStringAsFixed(2)} ${balance.toStringAsFixed(2)}',
            );
            buf.writeln('ORDER 987654');
          }

          buf.writeln(
            'HDFC BANK LIMITED - Contents of this statement will be considered correct if no error is reported within 30 days.',
          );
        }
        buf.writeln('STATEMENT SUMMARY :-');
        buf.writeln(
          'Opening Balance Dr Count Cr Count Debits Credits Closing Bal',
        );
        buf.writeln(
          '200000.00 70 14 ${expectedExpense.toStringAsFixed(2)} ${expectedIncome.toStringAsFixed(2)} ${balance.toStringAsFixed(2)}',
        );

        final result = BankStatementParserService.parsePdfExtractedText(
          buf.toString(),
          fileName: 'hdfc_42_pages_ocr.pdf',
        );

        expect(result.transactions.length, expectedCount);
        expect(result.totalIncome, closeTo(expectedIncome, 0.01));
        expect(result.totalExpense, closeTo(expectedExpense, 0.01));
      },
    );

    test(
      'balance-delta disambiguation corrects ambiguous debit/credit signs when narration lacks explicit markers',
      () {
        const ocrText = '''
HDFC BANK LTD.
Opening Balance 10,000.00
Date Narration Chq./Ref.No. Value Dt Withdrawal Amt. Deposit Amt. Closing Balance
01/04/25 UPI-ACME-ACME@OKHDFC-412345678901 0000412345678901 01/04/25 5,000.00 15,000.00
01/04/25 UPI-GROCER-SHOP@YBL-412345678902 0000412345678902 01/04/25 1,200.00 13,800.00
02/04/25 UPI-FRIEND-NAME@OKAXIS-412345678903 0000412345678903 02/04/25 2,200.00 16,000.00
02/04/25 UPI-CAFE-COFFEE@OKICICI-412345678904 0000412345678904 02/04/25 350.00 15,650.00
''';
        final result = BankStatementParserService.parsePdfExtractedText(
          ocrText,
          fileName: 'hdfc_balance_delta.pdf',
        );

        expect(result.transactions.length, 4);
        expect(result.transactions[0].isIncome, isTrue);
        expect(result.transactions[0].amount, closeTo(5000.0, 0.01));
        expect(result.transactions[1].isIncome, isFalse);
        expect(result.transactions[1].amount, closeTo(1200.0, 0.01));
        expect(result.transactions[2].isIncome, isTrue);
        expect(result.transactions[2].amount, closeTo(2200.0, 0.01));
        expect(result.transactions[3].isIncome, isFalse);
        expect(result.transactions[3].amount, closeTo(350.0, 0.01));
        expect(result.totalIncome, closeTo(7200.0, 0.01));
        expect(result.totalExpense, closeTo(1550.0, 0.01));
      },
    );

    test(
      'exact balance-delta tolerance classifies Rs. 0.50 / Rs. 1.00 penny-drop credits accurately and keeps HDFC credit card narration intact',
      () {
        const ocrText = '''
HDFC BANK LTD.
Opening Balance 1,000.00
Date Narration Chq./Ref.No. Value Dt Withdrawal Amt. Deposit Amt. Closing Balance
01/04/25 IMPS-PENNYDROP-VERIFY 0000412345678901 01/04/25 0.50 1,000.50
01/04/25 UPI-AUTOPAY-
HDFC BANK CREDIT CARD BILL
0000412345678902 01/04/25 250.00 750.50
''';
        final result = BankStatementParserService.parsePdfExtractedText(
          ocrText,
          fileName: 'hdfc_pennydrop.pdf',
        );

        expect(result.transactions.length, 2);
        expect(result.transactions[0].isIncome, isTrue);
        expect(result.transactions[0].amount, closeTo(0.50, 0.001));
        expect(result.transactions[1].isIncome, isFalse);
        expect(result.transactions[1].amount, closeTo(250.0, 0.01));
        expect(
          result.transactions[1].rawDescription.toUpperCase(),
          contains('CREDIT CARD BILL'),
        );
      },
    );
  });
}
