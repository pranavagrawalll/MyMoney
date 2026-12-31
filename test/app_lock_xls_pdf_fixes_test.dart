import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/security/services/app_lock_service.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/services/bank_statement_parser_service.dart';
import 'package:mymoney/widgets/statement_drop_zone_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

Uint8List _createBlankPdfBytes() {
  final doc = PdfDocument();
  doc.pages.add();
  final bytes = Uint8List.fromList(doc.saveSync());
  doc.dispose();
  return bytes;
}

/// Builds a minimal valid OLE2 (CFBF) + BIFF8 `.xls` file containing one
/// worksheet with header + transaction rows.
Uint8List _createSyntheticBiff8XlsBytes() {
  Uint8List biffRec(int id, Uint8List payload) {
    final out = Uint8List(4 + payload.length);
    final bd = ByteData.sublistView(out);
    bd.setUint16(0, id, Endian.little);
    bd.setUint16(2, payload.length, Endian.little);
    out.setRange(4, out.length, payload);
    return out;
  }

  Uint8List buildSst(List<String> strings) {
    final buf = BytesBuilder();
    final hdr = ByteData(8)
      ..setUint32(0, strings.length, Endian.little)
      ..setUint32(4, strings.length, Endian.little);
    buf.add(hdr.buffer.asUint8List());
    for (final s in strings) {
      final len = ByteData(3)
        ..setUint16(0, s.length, Endian.little)
        ..setUint8(2, 0); // 8-bit compressed ASCII
      buf.add(len.buffer.asUint8List());
      buf.add(latin1.encode(s));
    }
    return biffRec(0x00FC, buf.toBytes());
  }

  Uint8List labelSst(int row, int col, int sstIdx) {
    final out = Uint8List(10);
    ByteData.sublistView(out)
      ..setUint16(0, row, Endian.little)
      ..setUint16(2, col, Endian.little)
      ..setUint16(4, 0, Endian.little)
      ..setUint32(6, sstIdx, Endian.little);
    return biffRec(0x00FD, out);
  }

  Uint8List numberCell(int row, int col, double value) {
    final out = Uint8List(14);
    ByteData.sublistView(out)
      ..setUint16(0, row, Endian.little)
      ..setUint16(2, col, Endian.little)
      ..setUint16(4, 0, Endian.little)
      ..setFloat64(6, value, Endian.little);
    return biffRec(0x0203, out);
  }

  Uint8List bof(int type) {
    final out = Uint8List(16);
    ByteData.sublistView(out)
      ..setUint16(0, 0x0600, Endian.little)
      ..setUint16(2, type, Endian.little);
    return biffRec(0x0809, out);
  }

  final strings = [
    'Date',
    'Narration',
    'Debit',
    'Credit',
    '12/01/2026',
    'UPI Swiggy Lunch',
    '13/01/2026',
    'NEFT Salary Credit',
  ];

  final wb = BytesBuilder()
    ..add(bof(0x0005)) // Workbook globals
    ..add(buildSst(strings))
    ..add(biffRec(0x000A, Uint8List(0))) // EOF
    ..add(bof(0x0010)) // Worksheet
    ..add(labelSst(0, 0, 0))
    ..add(labelSst(0, 1, 1))
    ..add(labelSst(0, 2, 2))
    ..add(labelSst(0, 3, 3))
    ..add(labelSst(1, 0, 4))
    ..add(labelSst(1, 1, 5))
    ..add(numberCell(1, 2, 340.50))
    ..add(labelSst(2, 0, 6))
    ..add(labelSst(2, 1, 7))
    ..add(numberCell(2, 3, 18000.0))
    ..add(biffRec(0x000A, Uint8List(0))); // EOF
  final wbBytes = wb.toBytes();

  // Layout (512-byte sectors):
  // Sector 0: FAT
  // Sector 1: Directory (Root Entry + Workbook)
  // Sector 2..N: Workbook stream (pad >= 4096 bytes to avoid MiniFAT)
  const sectorSize = 512;
  const minStreamLen = 4096;
  final wbStreamLen = wbBytes.length < minStreamLen
      ? minStreamLen
      : wbBytes.length;
  final wbSectors = (wbStreamLen + sectorSize - 1) ~/ sectorSize;
  const endOfChain = 0xFFFFFFFE;
  const freeSect = 0xFFFFFFFF;
  const fatSect = 0xFFFFFFFD;

  final totalSize = sectorSize + (2 + wbSectors) * sectorSize;
  final file = Uint8List(totalSize);
  final hbd = ByteData.sublistView(file);

  // OLE2 Header
  file.setRange(0, 8, [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1]);
  hbd.setUint16(24, 0x003E, Endian.little);
  hbd.setUint16(26, 0x0003, Endian.little);
  hbd.setUint16(28, 0xFFFE, Endian.little);
  hbd.setUint16(30, 9, Endian.little); // sectorSize = 512
  hbd.setUint16(32, 6, Endian.little); // miniSectorSize = 64
  hbd.setUint32(44, 1, Endian.little); // numFatSectors
  hbd.setUint32(48, 1, Endian.little); // firstDirSector
  hbd.setUint32(56, 4096, Endian.little); // miniStreamCutoff
  hbd.setUint32(60, endOfChain, Endian.little); // firstMiniFatSector
  hbd.setUint32(68, endOfChain, Endian.little); // firstDifatSector
  // DIFAT[0] = sector 0 (FAT)
  hbd.setUint32(76, 0, Endian.little);
  for (var i = 1; i < 109; i++) {
    hbd.setUint32(76 + i * 4, freeSect, Endian.little);
  }

  // FAT (sector 0 -> file offset 512)
  final fatOff = sectorSize;
  for (var i = 0; i < sectorSize ~/ 4; i++) {
    hbd.setUint32(fatOff + i * 4, freeSect, Endian.little);
  }
  hbd.setUint32(fatOff + 0 * 4, fatSect, Endian.little);
  hbd.setUint32(fatOff + 1 * 4, endOfChain, Endian.little); // dir
  for (var i = 0; i < wbSectors; i++) {
    final next = i == wbSectors - 1 ? endOfChain : 2 + i + 1;
    hbd.setUint32(fatOff + (2 + i) * 4, next, Endian.little);
  }

  // Directory (sector 1 -> file offset 1024)
  void writeDirEntry(int index, String name, int objType, int startSid, int size) {
    final off = sectorSize * 2 + index * 128;
    for (var i = 0; i < name.length; i++) {
      hbd.setUint16(off + i * 2, name.codeUnitAt(i), Endian.little);
    }
    hbd.setUint16(off + 64, (name.length + 1) * 2, Endian.little);
    file[off + 66] = objType;
    hbd.setUint32(off + 116, startSid, Endian.little);
    hbd.setUint32(off + 120, size, Endian.little);
  }

  writeDirEntry(0, 'Root Entry', 5, endOfChain, 0);
  writeDirEntry(1, 'Workbook', 2, 2, wbStreamLen);

  // Workbook payload (sector 2 -> file offset 1536)
  file.setRange(sectorSize * 3, sectorSize * 3 + wbBytes.length, wbBytes);
  return file;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('1. AppLock external picker / export suppression guard', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('suppresses lifecycle locking during active guard and re-arms after', () async {
      final service = AppLockService(
        capabilityChecker: () async => true,
        verifier: (_) async => true,
      );
      await service.load(accountId: 'user-1');
      await service.enable(accountId: 'user-1');
      expect(service.isEnabled, isTrue);
      expect(service.isLocked, isFalse);

      await service.runWithExternalPickerGuard(() async {
        expect(service.isSuppressedForExternalPicker, isTrue);
        service.lockNow();
        expect(service.isLocked, isFalse);

        // Nested guard stays suppressed until outermost exits.
        await service.runWithExternalPickerGuard(() async {
          service.lockNow();
          expect(service.isLocked, isFalse);
        });
        expect(service.isSuppressedForExternalPicker, isTrue);
      });

      expect(service.isSuppressedForExternalPicker, isFalse);
      service.lockNow();
      expect(service.isLocked, isTrue);
    });

    test('re-arms suppression even if picker/export throws', () async {
      final service = AppLockService(
        capabilityChecker: () async => true,
        verifier: (_) async => true,
      );
      await service.load(accountId: 'user-2');
      await service.enable(accountId: 'user-2');

      await expectLater(
        service.runWithExternalPickerGuard<void>(
          () async => throw StateError('picker failed'),
        ),
        throwsStateError,
      );

      expect(service.isSuppressedForExternalPicker, isFalse);
      service.lockNow();
      expect(service.isLocked, isTrue);
    });
  });

  group('2. .xls / .xlsx / .csv statement import handling', () {
    test('parses HTML-table .xls exported by Indian banks', () {
      const html = '''
<html><body>
<table>
  <tr><th>Date</th><th>Narration</th><th>Withdrawal</th><th>Deposit</th><th>Balance</th></tr>
  <tr><td>12/01/2026</td><td>UPI Swiggy Food &amp; Dining</td><td>450.00</td><td></td><td>9,550.00</td></tr>
  <tr><td>13/01/2026</td><td>NEFT Salary Credit</td><td></td><td>25,000.00</td><td>34,550.00</td></tr>
</table>
</body></html>
''';
      final result = BankStatementParserService.parseExcelBytes(
        Uint8List.fromList(utf8.encode(html)),
        fileName: 'hdfc_statement.xls',
      );
      expect(result.fileType, 'xls');
      expect(result.transactions.length, 2);
      expect(result.transactions[0].isIncome, isFalse);
      expect(result.transactions[0].amount, 450.0);
      expect(result.transactions[1].isIncome, isTrue);
      expect(result.transactions[1].amount, 25000.0);
    });

    test('parses SpreadsheetML 2003 XML .xls', () {
      const xml = '''
<?xml version="1.0"?>
<Workbook xmlns:ss="urn:schemas-microsoft-com:office:spreadsheet">
  <Worksheet ss:Name="Sheet1">
    <Table>
      <Row>
        <Cell><Data>Date</Data></Cell>
        <Cell><Data>Description</Data></Cell>
        <Cell><Data>Debit</Data></Cell>
        <Cell><Data>Credit</Data></Cell>
      </Row>
      <Row>
        <Cell><Data>15/01/2026</Data></Cell>
        <Cell><Data>Blinkit Groceries</Data></Cell>
        <Cell><Data>680.50</Data></Cell>
      </Row>
      <Row>
        <Cell><Data>16/01/2026</Data></Cell>
        <Cell><Data>Amazon Refund</Data></Cell>
        <Cell ss:Index="4"><Data>1200.00</Data></Cell>
      </Row>
    </Table>
  </Worksheet>
</Workbook>
''';
      final result = BankStatementParserService.parseExcelBytes(
        Uint8List.fromList(utf8.encode(xml)),
        fileName: 'bank_xml.xls',
      );
      expect(result.fileType, 'xls');
      expect(result.transactions.length, 2);
      expect(result.transactions[0].amount, 680.50);
      expect(result.transactions[0].isIncome, isFalse);
      expect(result.transactions[1].amount, 1200.00);
      expect(result.transactions[1].isIncome, isTrue);
    });

    test('returns clear warning for legacy binary OLE2 .xls without crashing', () {
      final ole2Bytes = Uint8List.fromList([
        0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1,
        0x00, 0x00, 0x00, 0x00,
      ]);
      final result = BankStatementParserService.parseExcelBytes(
        ole2Bytes,
        fileName: 'legacy.xls',
      );
      expect(result.fileType, 'xls');
      expect(result.transactions, isEmpty);
      expect(result.warnings, isNotEmpty);
      expect(result.warnings.first.toLowerCase(), contains('.xlsx'));
      expect(result.warnings.first.toLowerCase(), contains('.csv'));
    });

    test('parses standard OOXML .xlsx workbook', () {
      final excel = Excel.createExcel();
      final sheet = excel[excel.getDefaultSheet()!];
      sheet.appendRow([
        TextCellValue('Date'),
        TextCellValue('Particulars'),
        TextCellValue('Debit'),
        TextCellValue('Credit'),
      ]);
      sheet.appendRow([
        TextCellValue('2026-01-20'),
        TextCellValue('Metro Smart Card'),
        DoubleCellValue(300.0),
        TextCellValue(''),
      ]);
      final encoded = Uint8List.fromList(excel.encode()!);
      final result = BankStatementParserService.parseExcelBytes(
        encoded,
        fileName: 'statement.xlsx',
      );
      expect(result.fileType, 'xlsx');
      expect(result.transactions.length, 1);
      expect(result.transactions.first.amount, 300.0);
      expect(result.transactions.first.isIncome, isFalse);
    });
  });

  group('3. PDF statement parsing & scanned/no-text PDF fallback', () {
    test('parses dot-separated dates and leading serial numbers', () {
      const sample = '''
1 12.01.2026 UPI Paid to Zomato 320.00 Dr 9680.00
02. 13.01.2026 NEFT Salary Credit 15000.00 Cr 24680.00
''';
      final result = BankStatementParserService.parsePdfExtractedText(
        sample,
        fileName: 'bank_table.pdf',
      );
      expect(result.transactions.length, 2);
      expect(result.transactions[0].amount, 320.0);
      expect(result.transactions[0].isIncome, isFalse);
      expect(result.transactions[1].amount, 15000.0);
      expect(result.transactions[1].isIncome, isTrue);
    });

    test('returns helpful guidance for scanned/image-only PDFs', () {
      final blankPdf = _createBlankPdfBytes();
      final result = BankStatementParserService.parsePdfBytes(
        blankPdf,
        fileName: 'scanned.pdf',
      );
      expect(result.transactions, isEmpty);
      expect(result.warnings, isNotEmpty);
      final msg = result.warnings.first.toLowerCase();
      expect(msg, contains('no selectable text'));
      expect(msg, contains('.xlsx'));
      expect(msg, contains('.csv'));
    });

    test('uses OCR fallback when PDF has no selectable text', () async {
      final blankPdf = _createBlankPdfBytes();
      final result = await BankStatementParserService.parsePdfBytesWithOcrFallback(
        blankPdf,
        fileName: 'scanned_ocr.pdf',
        ocrFallback: (_) async =>
            '14/01/2026 UPI Swiggy Order 275.00 Dr 4725.00\n',
      );
      expect(result.transactions.length, 1);
      expect(result.transactions.first.amount, 275.0);
      expect(result.transactions.first.isIncome, isFalse);
    });

    test('shows clear warning when OCR fallback returns empty text', () async {
      final blankPdf = _createBlankPdfBytes();
      final result = await BankStatementParserService.parsePdfBytesWithOcrFallback(
        blankPdf,
        fileName: 'unreadable_scan.pdf',
        ocrFallback: (_) async => null,
      );
      expect(result.transactions, isEmpty);
      expect(result.warnings, isNotEmpty);
      expect(result.warnings.first.toLowerCase(), contains('ocr'));
      expect(result.warnings.first.toLowerCase(), contains('.csv'));
    });

    test('handles OCR fallback exceptions gracefully without crashing', () async {
      final blankPdf = _createBlankPdfBytes();
      final result = await BankStatementParserService.parsePdfBytesWithOcrFallback(
        blankPdf,
        fileName: 'ocr_error.pdf',
        ocrFallback: (_) async => throw StateError('OCR engine unavailable'),
      );
      expect(result.transactions, isEmpty);
      expect(result.warnings, isNotEmpty);
      expect(result.warnings.first.toLowerCase(), contains('ocr'));
    });

    test('runs per-page browser OCR on web with progress updates and parses transactions', () async {
      final doc = PdfDocument();
      doc.pages.add();
      doc.pages.add();
      final scannedPdf = Uint8List.fromList(doc.saveSync());
      doc.dispose();

      final updates = <StatementImportProgress>[];
      final result = await BankStatementParserService.parsePdfBytesWithOcrFallback(
        scannedPdf,
        fileName: 'hdfc_web_scan.pdf',
        isWeb: true,
        getPdfPageCount: (_) async => 2,
        ocrPageFallback: (_, pageIndex) async => pageIndex == 0
            ? '01/04/2026 UPI-SWIGGY-123456 450.00 Dr 9,550.00\n'
            : '02/04/2026 NEFT CR ACME SALARY 50,000.00 Cr 59,550.00\n',
        onProgress: updates.add,
      );

      expect(result.transactions.length, 2);
      expect(result.totalExpense, closeTo(450.0, 0.01));
      expect(result.totalIncome, closeTo(50000.0, 0.01));
      final ocrUpdates = updates
          .where((u) => u.stage == StatementImportStage.runningOcr)
          .toList();
      expect(ocrUpdates.any((u) => u.currentPage == 1 && u.totalPages == 2), isTrue);
      expect(ocrUpdates.any((u) => u.currentPage == 2 && u.totalPages == 2), isTrue);
      expect(updates.last.percent, 100);
    });

    test('skips OCR page loop on web when browser OCR fails to initialize (offline/blocked)', () async {
      final blankPdf = _createBlankPdfBytes();
      final updates = <StatementImportProgress>[];
      var ocrPageCalled = false;
      final result = await BankStatementParserService.parsePdfBytesWithOcrFallback(
        blankPdf,
        fileName: 'web_offline_scan.pdf',
        isWeb: true,
        getPdfPageCount: (_) async => null,
        ocrPageFallback: (_, _) async {
          ocrPageCalled = true;
          return 'should not run when offline';
        },
        onProgress: updates.add,
      );
      expect(ocrPageCalled, isFalse);
      expect(result.transactions, isEmpty);
      expect(
        updates.any((u) => u.stage == StatementImportStage.runningOcr),
        isFalse,
      );
      expect(updates.last.percent, 100);
      expect(result.warnings, isNotEmpty);
      final msg = result.warnings.first.toLowerCase();
      expect(msg, contains('browser ocr'));
      expect(msg, contains('.xlsx'));
      expect(msg, contains('.xls'));
      expect(msg, contains('.csv'));
      expect(msg, contains('desktop'));
    });

    test('returns clear fallback guidance on web when no OCR bridge is supplied', () async {
      final blankPdf = _createBlankPdfBytes();
      final updates = <StatementImportProgress>[];
      final result = await BankStatementParserService.parsePdfBytesWithOcrFallback(
        blankPdf,
        fileName: 'web_no_bridge.pdf',
        isWeb: true,
        onProgress: updates.add,
      );
      expect(result.transactions, isEmpty);
      expect(
        updates.any((u) => u.stage == StatementImportStage.runningOcr),
        isFalse,
      );
      expect(updates.last.percent, 100);
      final msg = result.warnings.first.toLowerCase();
      expect(msg, contains('browser ocr'));
      expect(msg, contains('.xlsx'));
      expect(msg, contains('.csv'));
    });

    test('distinguishes non-transaction selectable text PDF from scanned PDF on web', () async {
      final doc = PdfDocument();
      final page = doc.pages.add();
      page.graphics.drawString(
        'This document is a general bank policy notice and terms of service booklet without any account statement transactions or tabular ledger rows.',
        PdfStandardFont(PdfFontFamily.helvetica, 12),
      );
      final bytes = Uint8List.fromList(doc.saveSync());
      doc.dispose();

      final result = await BankStatementParserService.parsePdfBytesWithOcrFallback(
        bytes,
        fileName: 'notice.pdf',
        isWeb: true,
      );
      expect(result.transactions, isEmpty);
      expect(result.warnings, isNotEmpty);
      final msg = result.warnings.first.toLowerCase();
      expect(msg, contains('text was read from this pdf'));
      expect(msg, isNot(contains('scanned or image-only')));
      expect(msg, contains('.csv'));
    });

    test('normalizes noisy OCR dates, split decimals, and lookalike digits into valid transactions', () async {
      final doc = PdfDocument();
      doc.pages.add();
      final scannedPdf = Uint8List.fromList(doc.saveSync());
      doc.dispose();

      const noisyOcr = '''
| O1/O4/2O26 UPI-SWIGGY-ORDER 45O . OO Dr 9,55O.OO
] l2/04/2026 NEFT CR ACME SALARY
MAR 2026 50 ,000.00 Cr 59,550,00
03/04/2026 ZOMATO DINING 1,25O.5O Dr 58,299.5O
04 Apr 2O26 UBER TRIP 250.OO Dr 58,049.50
''';

      final result = await BankStatementParserService.parsePdfBytesWithOcrFallback(
        scannedPdf,
        fileName: 'noisy_hdfc_scan.pdf',
        isWeb: true,
        getPdfPageCount: (_) async => 1,
        ocrPageFallback: (_, _) async => noisyOcr,
      );

      expect(
        result.transactions.length,
        4,
        reason:
            'Got ${result.transactions.map((t) => '${t.date.toIso8601String().substring(0, 10)} ${t.isIncome ? '+' : '-'}${t.amount} ${t.rawDescription}').toList()} warnings=${result.warnings}',
      );
      expect(result.transactions[0].amount, closeTo(450.0, 0.01));
      expect(result.transactions[0].isIncome, isFalse);
      expect(result.transactions[1].amount, closeTo(50000.0, 0.01));
      expect(result.transactions[1].isIncome, isTrue);
      expect(result.transactions[2].amount, closeTo(1250.50, 0.01));
      expect(result.transactions[2].isIncome, isFalse);
      expect(result.transactions[3].amount, closeTo(250.0, 0.01));
      expect(result.transactions[3].isIncome, isFalse);
    });

    test('OCR normalization does not turn plain prose words into fake transactions', () {
      const prose = '''
Dear Customer, please note that Option O1/O2 is for Office Hours only.
Thank you for banking with us. Total items: 100.
''';
      final normalized = BankStatementParserService.normalizeOcrStatementText(prose);
      final parsed = BankStatementParserService.parsePdfExtractedText(normalized);
      expect(parsed.transactions, isEmpty);
    });

    test('parses multi-page noisy OCR statement across headers, page breaks, and varied artifacts', () async {
      final doc = PdfDocument();
      doc.pages.add();
      doc.pages.add();
      final scannedPdf = Uint8List.fromList(doc.saveSync());
      doc.dispose();

      const page1Ocr = '''
Date | Details | Debit | Credit | Balance
-----------------------------------------
|01/04/2026 O1/04/2026 UPI-SWIGGY-ORDER 450.00 ( Dr ) 9,550.00
2O26-O4-O2 NEFT CR ACME SALARY 5000,00 (Cr) 14,550.00
===
]03/04/2026 ZOMATO DINING
''';
      const page2Ocr = '''
1 / 2
Page-2
Date | Details | Debit | Credit | Balance
| | |
1,250.50 (Dr) 13,299.50
O4 Apr 2O26 UBER TRIP 250.O (Dr) 13,049.50
Apr O5, 2O26 SALARY BONUS 46,500.50 Cr 59,55O,00
''';

      final result = await BankStatementParserService.parsePdfBytesWithOcrFallback(
        scannedPdf,
        fileName: 'multipage_noisy_scan.pdf',
        isWeb: true,
        getPdfPageCount: (_) async => 2,
        ocrPageFallback: (_, pageIndex) async => pageIndex == 0 ? page1Ocr : page2Ocr,
      );

      expect(
        result.transactions.length,
        5,
        reason:
            'Got ${result.transactions.map((t) => '${t.date.toIso8601String().substring(0, 10)} ${t.isIncome ? '+' : '-'}${t.amount} ${t.rawDescription}').toList()} warnings=${result.warnings}',
      );
      expect(result.transactions[0].date, DateTime(2026, 4, 1));
      expect(result.transactions[0].amount, closeTo(450.0, 0.01));
      expect(result.transactions[0].isIncome, isFalse);

      expect(result.transactions[1].date, DateTime(2026, 4, 2));
      expect(result.transactions[1].amount, closeTo(5000.0, 0.01));
      expect(result.transactions[1].isIncome, isTrue);

      expect(result.transactions[2].date, DateTime(2026, 4, 3));
      expect(result.transactions[2].amount, closeTo(1250.50, 0.01));
      expect(result.transactions[2].isIncome, isFalse);

      expect(result.transactions[3].date, DateTime(2026, 4, 4));
      expect(result.transactions[3].amount, closeTo(250.0, 0.01));
      expect(result.transactions[3].isIncome, isFalse);

      expect(result.transactions[4].date, DateTime(2026, 4, 5));
      expect(result.transactions[4].amount, closeTo(46500.50, 0.01));
      expect(result.transactions[4].isIncome, isTrue);
    });

    test('warns distinctly when web OCR reads text but recognizes zero transactions', () async {
      final blankPdf = _createBlankPdfBytes();
      final result = await BankStatementParserService.parsePdfBytesWithOcrFallback(
        blankPdf,
        fileName: 'unrecognized_ocr.pdf',
        isWeb: true,
        getPdfPageCount: (_) async => 1,
        ocrPageFallback: (_, _) async => '''
Date | Details | Debit | Credit | Balance
-----------------------------------------
Page 1 / 1
Thank you for banking with us.
''',
      );
      expect(result.transactions, isEmpty);
      expect(result.warnings, isNotEmpty);
      expect(
        result.warnings.first.toLowerCase(),
        contains('ocr read text from this scanned pdf'),
      );
    });

    test('recovers smashed OCR dates, space/glyph decimals, multi-sep balances, and wrapped Value Dt ref lines', () async {
      final blankPdf = _createBlankPdfBytes();
      const denseNoisyOcr = '''
Date | Details | Ref No | Value Dt | Debit | Credit | Balance
01|04|25 UPI-SWIGGY-ORDER 450 00 1.24,550.00
02l04l25 NEFT CR ACME PAYOUT 5,000 50 1,29.550.50
Q3/04/25 ZOMATO DINING 1,250·50 1,28,300.00
04\\04\\25 UBER TRIP 250:00 1,28,050.00
1Z/04/25 UPI-CROSSLINE-MERCHANT
10/04/25 | 000041234567 1,000.00 1,27,050.00
''';

      final result = await BankStatementParserService.parsePdfBytesWithOcrFallback(
        blankPdf,
        fileName: 'dense_recall_ocr.pdf',
        isWeb: true,
        getPdfPageCount: (_) async => 1,
        ocrPageFallback: (_, _) async => denseNoisyOcr,
      );

      expect(
        result.transactions.length,
        5,
        reason:
            'Got ${result.transactions.map((t) => '${t.date.toIso8601String().substring(0, 10)} ${t.isIncome ? '+' : '-'}${t.amount} ${t.rawDescription}').toList()} warnings=${result.warnings}',
      );
      expect(result.transactions[0].date, DateTime(2025, 4, 1));
      expect(result.transactions[0].amount, closeTo(450.0, 0.01));
      expect(result.transactions[0].isIncome, isFalse);

      expect(result.transactions[1].date, DateTime(2025, 4, 2));
      expect(result.transactions[1].amount, closeTo(5000.50, 0.01));
      expect(result.transactions[1].isIncome, isTrue);

      expect(result.transactions[2].date, DateTime(2025, 4, 3));
      expect(result.transactions[2].amount, closeTo(1250.50, 0.01));
      expect(result.transactions[2].isIncome, isFalse);

      expect(result.transactions[3].date, DateTime(2025, 4, 4));
      expect(result.transactions[3].amount, closeTo(250.0, 0.01));
      expect(result.transactions[3].isIncome, isFalse);

      expect(result.transactions[4].date, DateTime(2025, 4, 12));
      expect(result.transactions[4].amount, closeTo(1000.0, 0.01));
      expect(result.transactions[4].isIncome, isFalse);
    });
  });

  group('4. Binary OLE2/BIFF8 .xls extraction & TSV fallback', () {
    test('extracts rows from a real OLE2/BIFF8 .xls container', () {
      final xlsBytes = _createSyntheticBiff8XlsBytes();
      final result = BankStatementParserService.parseExcelBytes(
        xlsBytes,
        fileName: 'legacy_biff8.xls',
      );
      expect(result.fileType, 'xls');
      expect(result.transactions.length, 2);
      expect(result.transactions[0].amount, 340.50);
      expect(result.transactions[0].isIncome, isFalse);
      expect(result.transactions[1].amount, 18000.0);
      expect(result.transactions[1].isIncome, isTrue);
    });

    test('parses tab-separated text disguised as .xls', () {
      const tsv =
          'Date\tParticulars\tWithdrawal\tDeposit\tBalance\n'
          '12/01/2026\tUPI Zomato\t299.00\t\t5000.00\n'
          '14/01/2026\tSalary NEFT\t\t20000.00\t25000.00\n';
      final result = BankStatementParserService.parseExcelBytes(
        Uint8List.fromList(utf8.encode(tsv)),
        fileName: 'portal_export.xls',
      );
      expect(result.fileType, 'xls');
      expect(result.transactions.length, 2);
      expect(result.transactions[0].amount, 299.0);
      expect(result.transactions[1].amount, 20000.0);
    });
  });

  group('5. Import Bank Statement dialog layout safety', () {
    testWidgets(
      'transitions idle -> uploading -> done without box.dart constraint assertion or overflow on narrow screens',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        ({String name, Uint8List bytes})? pickedResult;
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      pickedResult = await showAnimatedStatementDropZoneDialog(
                        context: context,
                        accentColor: const Color(0xFF193B66),
                        onPickFile: () async => (
                          name: 'statement_very_long_filename_december_2026.xlsx',
                          bytes: Uint8List.fromList([1, 2, 3]),
                        ),
                      );
                    },
                    child: const Text('Open Import'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Import'));
        await tester.pumpAndSettle();
        expect(find.text('Import Bank Statement'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Trigger the idle -> uploading -> done transition (previously crashed
        // in box.dart because AnimatedContainer interpolated infinity -> 190).
        await tester.tap(find.byIcon(Icons.upload_file_rounded));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(tester.takeException(), isNull);

        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 120));
        await tester.pump(const Duration(milliseconds: 220));
        expect(tester.takeException(), isNull);

        await tester.pump(const Duration(milliseconds: 600));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(pickedResult?.name, 'statement_very_long_filename_december_2026.xlsx');
      },
    );

    testWidgets(
      'handles picker exception inside drop zone dialog without crashing',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => showAnimatedStatementDropZoneDialog(
                      context: context,
                      accentColor: const Color(0xFF193B66),
                      onPickFile: () async =>
                          throw ArgumentError('Statement file must be 20 MB or smaller.'),
                    ),
                    child: const Text('Open Import'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Import'));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.upload_file_rounded));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Statement file must be 20 MB or smaller.'), findsOneWidget);
      },
    );
  });
}
