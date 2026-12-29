import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/news/widgets/finance_news_screen.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/services/bank_statement_parser_service.dart';
import 'package:mymoney/services/ca_statement_report_service.dart';
import 'package:mymoney/services/statement_analysis_service.dart';
import 'package:mymoney/widgets/statement_analysis_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

Uint8List _createHeaderOnlyPdfBytes() {
  final doc = PdfDocument();
  final page = doc.pages.add();
  page.graphics.drawString(
    'Bank Statement Header Page 1',
    PdfStandardFont(PdfFontFamily.helvetica, 12),
    bounds: const Rect.fromLTWH(20, 20, 300, 30),
  );
  final bytes = Uint8List.fromList(doc.saveSync());
  doc.dispose();
  return bytes;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('1. News screen Back button', () {
    testWidgets('shows explicit Back button and invokes onBack when used as tab', (tester) async {
      var backPressed = false;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: FinanceNewsScreen(
            initialItems: const [],
            onBack: () => backPressed = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final backButton = find.byKey(const ValueKey('news_back_button'));
      expect(backButton, findsOneWidget);

      await tester.tap(backButton);
      await tester.pumpAndSettle();
      expect(backPressed, isTrue);
    });

    testWidgets('pops route cleanly when pushed onto Navigator', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const FinanceNewsScreen(initialItems: []),
                    ),
                  ),
                  child: const Text('Open News'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open News'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('news_back_button')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('news_back_button')));
      await tester.pumpAndSettle();
      expect(find.text('Open News'), findsOneWidget);
    });
  });

  group('2. Hybrid / image-backed PDF OCR fallback', () {
    test('runs OCR fallback even when PDF contains non-transaction header text', () async {
      final headerOnlyPdf = _createHeaderOnlyPdfBytes();
      final result = await BankStatementParserService.parsePdfBytesWithOcrFallback(
        headerOnlyPdf,
        fileName: 'hybrid_statement.pdf',
        ocrFallback: (_) async =>
            '12/01/2026 UPI Swiggy Dining 540.00 Dr 9460.00\n'
            '13/01/2026 NEFT Salary Credit 40000.00 Cr 49460.00\n',
      );
      expect(result.transactions.length, 2);
      expect(result.transactions[0].amount, 540.0);
      expect(result.transactions[0].isIncome, isFalse);
      expect(result.transactions[1].amount, 40000.0);
      expect(result.transactions[1].isIncome, isTrue);
    });
  });

  group('3. CA-style detailed statement report', () {
    ParsedStatementResult sampleParsed() => ParsedStatementResult(
      fileName: 'dec_2026_bank.csv',
      fileType: 'csv',
      transactions: [
        ParsedStatementTransaction(
          tempId: '1',
          date: DateTime(2026, 12, 1),
          title: 'ACME Payroll',
          rawDescription: 'NEFT/SALARY ACME CORP',
          category: 'Salary',
          amount: 50000,
          isIncome: true,
        ),
        ParsedStatementTransaction(
          tempId: '2',
          date: DateTime(2026, 12, 2),
          title: 'Self Transfer',
          rawDescription: 'UPI/SELF TRANSFER SAVINGS',
          category: 'Transfer',
          amount: 5000,
          isIncome: false,
        ),
        ParsedStatementTransaction(
          tempId: '3',
          date: DateTime(2026, 12, 3),
          title: 'Zerodha SIP',
          rawDescription: 'NACH/ZERODHA MUTUAL FUND',
          category: 'Investment',
          amount: 10000,
          isIncome: false,
        ),
        ParsedStatementTransaction(
          tempId: '4',
          date: DateTime(2026, 12, 4),
          title: 'City Hospital Emergency',
          rawDescription: 'CARD/CITY HOSPITAL EMERGENCY',
          category: 'Health',
          amount: 3500,
          isIncome: false,
        ),
      ],
    );

    test('computes reconciliation, flags, running balance, and exports PDF/CSV/TXT/JSON', () async {
      final report = CaStatementReport.fromParsed(
        sampleParsed(),
        openingBalance: 10000,
      );
      expect(report.totalCredits, 50000);
      expect(report.totalDebits, 18500);
      expect(report.netCashflow, 31500);
      expect(report.closingBalance, 41500);
      expect(report.transferVolume, 5000);
      expect(report.investmentOutflow, 10000);
      expect(report.emergencyOutflow, 3500);
      expect(report.ledgerEntries.last.runningBalance, 41500);

      final csv = CaStatementReportExporter.buildCsv(report);
      expect(csv, contains('CHRONOLOGICAL LEDGER'));
      expect(csv, contains('Transfer'));
      expect(csv, contains('Investment'));
      expect(csv, contains('Emergency'));
      expect(csv, contains('Chartered Accountant'));

      final txt = CaStatementReportExporter.buildText(report);
      expect(txt, contains('EXECUTIVE SUMMARY & CASHFLOW RECONCILIATION'));
      expect(txt, contains('50000.00'));

      final jsonMap = jsonDecode(CaStatementReportExporter.buildJson(report))
          as Map<String, dynamic>;
      expect(jsonMap['reportType'], 'ca_style_detailed_statement_report');
      expect((jsonMap['ledgerEntries'] as List).length, 4);

      final pdfBytes = await CaStatementReportExporter.buildPdf(report);
      expect(pdfBytes.length, greaterThan(1000));
      expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');
    });

    testWidgets('CA Report button opens preview & format picker in StatementAnalysisScreen', (tester) async {
      final parsed = sampleParsed();
      final report = StatementAnalysisReport.fromParsed(parsed);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: StatementAnalysisScreen(
            report: report,
            parsedSource: parsed,
            initialSections: const {StatementReportSection.incomeExpenseBar},
            accentColor: const Color(0xFF193B66),
            cardColor: Colors.white,
            chartColor: const Color(0xFF3D78B8),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final caBtn = find.byKey(const ValueKey('statement_ca_report_button'));
      expect(caBtn, findsOneWidget);
      await tester.tap(caBtn);
      await tester.pumpAndSettle();

      expect(find.text('CA-Style Detailed Report'), findsOneWidget);
      expect(find.text('PDF'), findsOneWidget);
      expect(find.text('CSV'), findsOneWidget);
      expect(find.text('TXT'), findsOneWidget);
      expect(find.text('JSON'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
