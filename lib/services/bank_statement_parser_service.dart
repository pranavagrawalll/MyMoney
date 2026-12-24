import 'dart:convert';
import 'dart:math' as math;

import 'package:excel/excel.dart';
import 'package:flutter/foundation.dart';
import 'package:mymoney/models/finance_transaction.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

enum DuplicateResolution { importNew, skip, importAnyway, replaceExisting }

class ParsedStatementTransaction {
  final String tempId;
  final DateTime date;
  final String title;
  final String rawDescription;
  final String category;
  final double amount;
  final bool isIncome;
  final String? suggestedMethod;

  const ParsedStatementTransaction({
    required this.tempId,
    required this.date,
    required this.title,
    required this.rawDescription,
    required this.category,
    required this.amount,
    required this.isIncome,
    this.suggestedMethod,
  });

  ParsedStatementTransaction copyWith({
    DateTime? date,
    String? title,
    String? category,
    double? amount,
    bool? isIncome,
    String? suggestedMethod,
  }) {
    return ParsedStatementTransaction(
      tempId: tempId,
      date: date ?? this.date,
      title: title ?? this.title,
      rawDescription: rawDescription,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      isIncome: isIncome ?? this.isIncome,
      suggestedMethod: suggestedMethod ?? this.suggestedMethod,
    );
  }
}

class ParsedStatementResult {
  final String fileName;
  final String fileType;
  final List<ParsedStatementTransaction> transactions;
  final List<String> warnings;

  const ParsedStatementResult({
    required this.fileName,
    required this.fileType,
    required this.transactions,
    this.warnings = const [],
  });

  double get totalIncome => transactions
      .where((t) => t.isIncome)
      .fold<double>(0, (sum, t) => sum + t.amount);

  double get totalExpense => transactions
      .where((t) => !t.isIncome)
      .fold<double>(0, (sum, t) => sum + t.amount);
}

class DuplicateMatch {
  final FinanceTransaction existing;
  final int dayDifference;

  const DuplicateMatch({required this.existing, required this.dayDifference});

  bool get isExactDate => dayDifference == 0;
}

/// Parses `.csv`, `.xlsx`, and `.pdf` bank statements into normalized
/// [ParsedStatementTransaction] rows and detects duplicates against saved
/// `finance_transactions` rows.
class BankStatementParserService {
  const BankStatementParserService._();

  static const int maxImportFileBytes = 20 * 1024 * 1024;
  static const int maxImportRows = 100000;
  static const int maxPdfPages = 500;

  static void _validateFileSize(int byteLength) {
    if (byteLength > maxImportFileBytes) {
      throw ArgumentError('Statement file must be 20 MB or smaller.');
    }
  }

  static const List<String> supportedCategories = [
    'Food',
    'Groceries',
    'Travel',
    'Fuel',
    'Shopping',
    'Bills',
    'Subscriptions',
    'Entertainment',
    'Health',
    'Education',
    'Investment',
    'Salary',
    'Refund',
    'Work',
    'Transfer',
    'Personal',
    'Other',
  ];

  static Future<ParsedStatementResult> parseBytes({
    required Uint8List bytes,
    required String fileName,
  }) async {
    _validateFileSize(bytes.length);
    final ext = fileName.trim().toLowerCase().split('.').last;
    switch (ext) {
      case 'csv':
      case 'txt':
      case 'xlsx':
      case 'xls':
        return compute(_parseTabularStatementInBackground, {
          'bytes': bytes,
          'fileName': fileName,
          'extension': ext,
        });
      case 'pdf':
        return parsePdfBytes(bytes, fileName: fileName);
      default:
        throw UnsupportedError(
          'Unsupported file format ".$ext". Please select a .pdf, .xlsx, or .csv statement.',
        );
    }
  }

  static ParsedStatementResult parseCsvString(
    String content, {
    String fileName = 'statement.csv',
  }) {
    if (content.length > maxImportFileBytes) {
      throw ArgumentError('Statement content must be 20 MB or smaller.');
    }
    final normalized = content
        .replaceFirst('\uFEFF', '')
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n');
    final nonEmptyLines = normalized
        .split('\n')
        .where((line) => line.trim().isNotEmpty)
        .take(15)
        .toList();
    final delimiter = _detectDelimiter(nonEmptyLines);
    final rows = _parseDelimitedRows(normalized, delimiter: delimiter);
    return _parseTabularRows(rows, fileName: fileName, fileType: 'csv');
  }

  static ParsedStatementResult parseExcelBytes(
    Uint8List bytes, {
    String fileName = 'statement.xlsx',
  }) {
    _validateFileSize(bytes.length);
    final excel = Excel.decodeBytes(bytes);
    if (excel.tables.isEmpty) {
      return ParsedStatementResult(
        fileName: fileName,
        fileType: 'xlsx',
        transactions: const [],
        warnings: const ['The workbook contains no worksheets.'],
      );
    }

    ParsedStatementResult? bestResult;
    for (final entry in excel.tables.entries) {
      final sheetRows = entry.value.rows;
      if (sheetRows.length > maxImportRows) {
        throw ArgumentError('Statement contains more than 100,000 rows.');
      }
      final rawRows = sheetRows
          .map((row) => row.map((cell) => _excelCellToString(cell)).toList())
          .toList();
      final candidate = _parseTabularRows(
        rawRows,
        fileName: fileName,
        fileType: 'xlsx',
      );
      if (bestResult == null ||
          candidate.transactions.length > bestResult.transactions.length) {
        bestResult = candidate;
      }
    }
    return bestResult!;
  }

  static ParsedStatementResult parsePdfBytes(
    Uint8List bytes, {
    String fileName = 'statement.pdf',
  }) {
    _validateFileSize(bytes.length);
    late final PdfDocument document;
    try {
      document = PdfDocument(inputBytes: bytes);
    } catch (error) {
      final msg = error.toString().toLowerCase();
      if (msg.contains('password') || msg.contains('encrypt')) {
        return ParsedStatementResult(
          fileName: fileName,
          fileType: 'pdf',
          transactions: const [],
          warnings: const [
            'This PDF is password-protected. Please unlock/print-to-PDF without a password and try again.',
          ],
        );
      }
      rethrow;
    }
    try {
      if (document.pages.count > maxPdfPages) {
        throw ArgumentError('PDF statements must contain 500 pages or fewer.');
      }
      final extractor = PdfTextExtractor(document);
      final visualText = _extractVisualRows(extractor, document.pages.count);
      final layoutBuffer = StringBuffer();
      final flowBuffer = StringBuffer();
      for (var i = 0; i < document.pages.count; i++) {
        layoutBuffer.writeln(
          extractor.extractText(
            startPageIndex: i,
            endPageIndex: i,
            layoutText: true,
          ),
        );
        flowBuffer.writeln(
          extractor.extractText(
            startPageIndex: i,
            endPageIndex: i,
            layoutText: false,
          ),
        );
      }
      final layoutText = layoutBuffer.toString();
      final flowText = flowBuffer.toString();
      if (visualText.trim().isEmpty &&
          layoutText.trim().isEmpty &&
          flowText.trim().isEmpty) {
        return ParsedStatementResult(
          fileName: fileName,
          fileType: 'pdf',
          transactions: const [],
          warnings: const [
            'No selectable text found in this PDF. Scanned image-only PDFs cannot be parsed without OCR.',
          ],
        );
      }
      final candidates = [
        if (visualText.trim().isNotEmpty)
          parsePdfExtractedText(visualText, fileName: fileName),
        if (layoutText.trim().isNotEmpty)
          parsePdfExtractedText(layoutText, fileName: fileName),
        if (flowText.trim().isNotEmpty)
          parsePdfExtractedText(flowText, fileName: fileName),
      ];
      candidates.sort(
        (a, b) => b.transactions.length.compareTo(a.transactions.length),
      );
      return candidates.first;
    } finally {
      document.dispose();
    }
  }

  static String _extractVisualRows(PdfTextExtractor extractor, int pageCount) {
    final out = StringBuffer();
    for (var p = 0; p < pageCount; p++) {
      final textLines = extractor.extractTextLines(
        startPageIndex: p,
        endPageIndex: p,
      );
      if (textLines.isEmpty) continue;
      final sorted = [...textLines]
        ..sort((a, b) {
          final dy = a.bounds.top.compareTo(b.bounds.top);
          return dy != 0 ? dy : a.bounds.left.compareTo(b.bounds.left);
        });
      final bands = <List<TextLine>>[];
      for (final line in sorted) {
        if (line.text.trim().isEmpty) continue;
        if (bands.isEmpty ||
            (line.bounds.top - bands.last.first.bounds.top).abs() > 6.0) {
          bands.add([line]);
        } else {
          bands.last.add(line);
        }
      }
      for (final band in bands) {
        band.sort((a, b) => a.bounds.left.compareTo(b.bounds.left));
        out.writeln(band.map((e) => e.text.trim()).join(' '));
      }
    }
    return out.toString();
  }

  static ParsedStatementResult parsePdfExtractedText(
    String rawText, {
    String fileName = 'statement.pdf',
  }) {
    if (rawText.length > maxImportFileBytes) {
      throw ArgumentError('Extracted statement text must be 20 MB or smaller.');
    }
    var lineCount = 1;
    for (final codeUnit in rawText.codeUnits) {
      if (codeUnit == 10 && ++lineCount > maxImportRows) {
        throw ArgumentError('Statement contains more than 100,000 rows.');
      }
    }
    final lines = rawText
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final records = <String>[];
    final current = StringBuffer();
    for (final line in lines) {
      if (_isPdfNoiseLine(line) || _isDateRangeHeaderLine(line)) continue;
      if (_startsWithDateToken(line) != null) {
        if (current.isNotEmpty) {
          records.add(current.toString().trim());
          current.clear();
        }
        current.write(line);
      } else if (current.isNotEmpty) {
        current.write(' $line');
      }
    }
    if (current.isNotEmpty) {
      records.add(current.toString().trim());
    }

    final transactions = <ParsedStatementTransaction>[];
    final warnings = <String>[];
    double? previousBalance;

    for (var idx = 0; idx < records.length; idx++) {
      final record = records[idx];
      final dateMatch = _startsWithDateToken(record);
      if (dateMatch == null) continue;
      final parsedDate = _parseDate(dateMatch.dateText);
      if (parsedDate == null) continue;

      var remainder = record.substring(dateMatch.endIndex).trim();
      // Strip optional secondary value date right after primary date.
      final valueDateMatch = _startsWithDateToken(remainder);
      if (valueDateMatch != null &&
          _parseDate(valueDateMatch.dateText) != null) {
        remainder = remainder.substring(valueDateMatch.endIndex).trim();
      }

      final amountTokens = _extractTrailingAmountTokens(remainder);
      if (amountTokens.isEmpty) {
        warnings.add('Skipped PDF line without amount: $record');
        continue;
      }

      // Extract narration around/before the first numeric/amount token.
      final firstAmtIndex = amountTokens.first.startIndex;
      var rawDesc = remainder
          .substring(0, math.max(0, firstAmtIndex))
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      if (rawDesc.isEmpty && amountTokens.isNotEmpty) {
        rawDesc = remainder
            .replaceAll(
              RegExp(
                r'(?:CREDIT|DEBIT|Cr|Dr)?\s*[+-]?\s*(?:₹|INR|Rs\.?)?\s*\d[\d,]*(?:\.\d{1,2})?\s*(?:CREDIT|DEBIT|Cr|Dr)?',
                caseSensitive: false,
              ),
              ' ',
            )
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();
      }

      double? debit;
      double? credit;
      double? rowBalance;
      bool? isIncome;

      if (amountTokens.length >= 3) {
        // Common bank PDF pattern: Withdrawal | Deposit | Balance
        final first = amountTokens[amountTokens.length - 3].value;
        final second = amountTokens[amountTokens.length - 2].value;
        rowBalance = amountTokens.last.value;
        if (first > 0 && second == 0) {
          debit = first;
          isIncome = false;
        } else if (second > 0 && first == 0) {
          credit = second;
          isIncome = true;
        } else if (previousBalance != null) {
          if (rowBalance < previousBalance - 0.005) {
            isIncome = false;
            debit = first > 0 ? first : second;
          } else if (rowBalance > previousBalance + 0.005) {
            isIncome = true;
            credit = second > 0 ? second : first;
          }
        }
      } else if (amountTokens.length == 2) {
        // Pattern: Amount (Dr/Cr or +/-) | Running Balance
        final amtTok = amountTokens[0];
        rowBalance = amountTokens[1].value;
        final amountAbs = amtTok.value.abs();
        if (amtTok.explicitCredit != null) {
          isIncome = amtTok.explicitCredit!;
        } else if (previousBalance != null) {
          if ((previousBalance - amountAbs - rowBalance).abs() <= 1.0) {
            isIncome = false;
          } else if ((previousBalance + amountAbs - rowBalance).abs() <= 1.0) {
            isIncome = true;
          } else {
            isIncome = rowBalance > previousBalance;
          }
        } else {
          isIncome = _inferDirectionFromText(rawDesc);
        }
        if (isIncome) {
          credit = amountAbs;
        } else {
          debit = amountAbs;
        }
      } else {
        // Single amount token: Amount with optional Cr/Dr or +/- marker
        final amtTok = amountTokens[0];
        final amountAbs = amtTok.value.abs();
        isIncome = amtTok.explicitCredit ?? _inferDirectionFromText(remainder);
        if (isIncome) {
          credit = amountAbs;
        } else {
          debit = amountAbs;
        }
      }

      if (rowBalance != null) {
        previousBalance = rowBalance;
      }

      final amount = (isIncome ?? false) ? (credit ?? 0) : (debit ?? 0);
      if (amount <= 0) {
        warnings.add('Skipped zero-amount row: $record');
        continue;
      }

      final cleanDesc = rawDesc.isEmpty ? 'Bank Transaction' : rawDesc;
      transactions.add(
        ParsedStatementTransaction(
          tempId: 'stmt_pdf_${idx}_${transactions.length}',
          date: parsedDate,
          title: _cleanMerchantTitle(cleanDesc),
          rawDescription: cleanDesc,
          category: inferCategory(cleanDesc, isIncome: isIncome ?? false),
          amount: double.parse(amount.toStringAsFixed(2)),
          isIncome: isIncome ?? false,
          suggestedMethod: inferPaymentMethod(cleanDesc),
        ),
      );
    }

    return ParsedStatementResult(
      fileName: fileName,
      fileType: 'pdf',
      transactions: transactions,
      warnings: warnings,
    );
  }

  /// Finds existing transactions matching both transaction type (income/expense),
  /// amount (within ₹0.01), and date (`0` = exact day match, `±1` = near match).
  static List<DuplicateMatch> findPotentialDuplicates({
    required ParsedStatementTransaction candidate,
    required List<FinanceTransaction> existingTransactions,
  }) {
    final cDay = DateTime(
      candidate.date.year,
      candidate.date.month,
      candidate.date.day,
    );
    final matches = <DuplicateMatch>[];
    for (final existing in existingTransactions) {
      if (existing.isIncome != candidate.isIncome) continue;
      if ((existing.amount - candidate.amount).abs() > 0.01) continue;
      final eDay = DateTime(
        existing.date.year,
        existing.date.month,
        existing.date.day,
      );
      final dayDiff = (cDay.difference(eDay).inDays).abs();
      if (dayDiff <= 1) {
        matches.add(DuplicateMatch(existing: existing, dayDifference: dayDiff));
      }
    }
    matches.sort((a, b) => a.dayDifference.compareTo(b.dayDifference));
    return matches;
  }

  static ParsedStatementResult _parseTabularRows(
    List<List<String>> rows, {
    required String fileName,
    required String fileType,
  }) {
    if (rows.length > maxImportRows) {
      throw ArgumentError('Statement contains more than 100,000 rows.');
    }
    final headerIndex = _findHeaderRowIndex(rows);
    if (headerIndex < 0) {
      return ParsedStatementResult(
        fileName: fileName,
        fileType: fileType,
        transactions: const [],
        warnings: const [
          'Could not find a header row with Date and Amount/Debit/Credit columns.',
        ],
      );
    }

    final header = rows[headerIndex]
        .map((c) => c.trim().toLowerCase())
        .toList();
    final cols = _detectColumnMapping(header);
    if (cols.dateCol == null) {
      return ParsedStatementResult(
        fileName: fileName,
        fileType: fileType,
        transactions: const [],
        warnings: const ['Could not identify a Date column in the statement.'],
      );
    }
    if (cols.debitCol == null &&
        cols.creditCol == null &&
        cols.amountCol == null) {
      return ParsedStatementResult(
        fileName: fileName,
        fileType: fileType,
        transactions: const [],
        warnings: const [
          'Could not identify Amount, Debit, or Credit columns in the statement.',
        ],
      );
    }

    final transactions = <ParsedStatementTransaction>[];
    final warnings = <String>[];

    for (var r = headerIndex + 1; r < rows.length; r++) {
      final row = rows[r];
      if (row.every((c) => c.trim().isEmpty)) continue;

      String cellAt(int? col) =>
          (col != null && col >= 0 && col < row.length) ? row[col].trim() : '';

      final dateStr = cellAt(cols.dateCol);
      final date = _parseDate(dateStr);
      if (date == null) {
        // Ignore footer totals / page break notes cleanly.
        if (dateStr.isNotEmpty &&
            !RegExp(
              r'^(opening|closing|total|balance|statement)',
              caseSensitive: false,
            ).hasMatch(dateStr)) {
          warnings.add('Row ${r + 1}: unrecognised date "$dateStr"');
        }
        continue;
      }

      final desc = [
        cellAt(cols.descCol),
        if (cols.secondaryDescCol != null) cellAt(cols.secondaryDescCol),
      ].where((s) => s.isNotEmpty).join(' • ');

      double? amount;
      bool? isIncome;

      if (cols.debitCol != null || cols.creditCol != null) {
        final debitVal = _parseAmount(cellAt(cols.debitCol));
        final creditVal = _parseAmount(cellAt(cols.creditCol));
        if ((creditVal ?? 0) > 0 && (debitVal ?? 0) <= 0) {
          amount = creditVal!.abs();
          isIncome = true;
        } else if ((debitVal ?? 0) > 0 && (creditVal ?? 0) <= 0) {
          amount = debitVal!.abs();
          isIncome = false;
        }
      }

      if (amount == null && cols.amountCol != null) {
        final rawAmt = cellAt(cols.amountCol);
        final parsedAmt = _parseSignedOrMarkedAmount(
          rawAmt,
          typeHint: cellAt(cols.typeCol),
        );
        if (parsedAmt != null && parsedAmt.amount > 0) {
          amount = parsedAmt.amount;
          isIncome = parsedAmt.isIncome ?? _inferDirectionFromText(desc);
        }
      }

      if (amount == null || amount <= 0) {
        continue;
      }

      final incomeFlag = isIncome ?? false;
      final cleanDesc = desc.isEmpty ? 'Bank Transaction' : desc;
      final methodHint = cellAt(cols.methodCol);
      transactions.add(
        ParsedStatementTransaction(
          tempId: 'stmt_${fileType}_${r}_${transactions.length}',
          date: date,
          title: _cleanMerchantTitle(cleanDesc),
          rawDescription: cleanDesc,
          category: _normalizeCategory(
            cellAt(cols.categoryCol),
            fallbackDesc: cleanDesc,
            isIncome: incomeFlag,
          ),
          amount: double.parse(amount.toStringAsFixed(2)),
          isIncome: incomeFlag,
          suggestedMethod: inferPaymentMethod(
            methodHint.isNotEmpty ? methodHint : cleanDesc,
          ),
        ),
      );
    }

    return ParsedStatementResult(
      fileName: fileName,
      fileType: fileType,
      transactions: transactions,
      warnings: warnings,
    );
  }

  static String _excelCellToString(Data? cell) {
    final val = cell?.value;
    if (val == null) return '';
    return switch (val) {
      DateCellValue() =>
        '${val.year.toString().padLeft(4, '0')}-${val.month.toString().padLeft(2, '0')}-${val.day.toString().padLeft(2, '0')}',
      DateTimeCellValue() =>
        '${val.year.toString().padLeft(4, '0')}-${val.month.toString().padLeft(2, '0')}-${val.day.toString().padLeft(2, '0')} ${val.hour.toString().padLeft(2, '0')}:${val.minute.toString().padLeft(2, '0')}',
      IntCellValue() => val.value.toString(),
      DoubleCellValue() => val.value.toString(),
      TextCellValue() => val.value.text ?? val.value.toString(),
      BoolCellValue() => val.value.toString(),
      FormulaCellValue() => val.formula,
      TimeCellValue() => '',
    };
  }

  static int _findHeaderRowIndex(List<List<String>> rows) {
    final limit = math.min(rows.length, 30);
    for (var i = 0; i < limit; i++) {
      final lower = rows[i].map((c) => c.trim().toLowerCase()).toList();
      final hasDate = lower.any(
        (c) => c.contains('date') || c == 'dt' || c.contains('txn dt'),
      );
      final hasMoney = lower.any(
        (c) =>
            c.contains('amount') ||
            c.contains('debit') ||
            c.contains('credit') ||
            c.contains('withdrawal') ||
            c.contains('deposit') ||
            c == 'dr' ||
            c == 'cr',
      );
      if (hasDate && hasMoney) return i;
    }
    return -1;
  }

  static ({
    int? dateCol,
    int? descCol,
    int? secondaryDescCol,
    int? debitCol,
    int? creditCol,
    int? amountCol,
    int? typeCol,
    int? categoryCol,
    int? methodCol,
  })
  _detectColumnMapping(List<String> headers) {
    int? findCol(bool Function(String h) predicate) {
      for (var i = 0; i < headers.length; i++) {
        if (predicate(headers[i])) return i;
      }
      return null;
    }

    final dateCol =
        findCol(
          (h) =>
              h == 'date' ||
              h.contains('txn date') ||
              h.contains('transaction date') ||
              h.contains('posting date') ||
              (h.contains('date') && !h.contains('value')),
        ) ??
        findCol((h) => h.contains('date'));

    final descCol = findCol(
      (h) =>
          h.contains('narration') ||
          h.contains('particular') ||
          h.contains('description') ||
          h.contains('remark') ||
          h.contains('merchant') ||
          h == 'details' ||
          h == 'title',
    );
    final secondaryDescCol = findCol(
      (h) =>
          (h.contains('reference') || h.contains('ref no')) &&
          headers.indexOf(h) != descCol,
    );
    final debitCol = findCol(
      (h) =>
          h.contains('debit') ||
          h.contains('withdrawal') ||
          h == 'dr' ||
          h.contains('dr amt') ||
          h.contains('paid out'),
    );
    final creditCol = findCol(
      (h) =>
          h.contains('credit') ||
          h.contains('deposit') ||
          h == 'cr' ||
          h.contains('cr amt') ||
          h.contains('paid in'),
    );
    final amountCol =
        findCol(
          (h) =>
              h == 'amount' ||
              h.contains('txn amount') ||
              h.contains('amount ('),
        ) ??
        findCol((h) => h.contains('amount'));
    final typeCol = findCol(
      (h) =>
          h == 'type' ||
          h.contains('dr/cr') ||
          h.contains('cr/dr') ||
          h.contains('txn type'),
    );
    final categoryCol = findCol((h) => h.contains('category'));
    final methodCol = findCol(
      (h) =>
          h.contains('mode') || h.contains('method') || h.contains('channel'),
    );

    return (
      dateCol: dateCol,
      descCol: descCol,
      secondaryDescCol: secondaryDescCol,
      debitCol: debitCol,
      creditCol: creditCol,
      amountCol: amountCol,
      typeCol: typeCol,
      categoryCol: categoryCol,
      methodCol: methodCol,
    );
  }

  static String _detectDelimiter(List<String> sampleLines) {
    const candidates = [',', ';', '\t'];
    var best = ',';
    var bestScore = -1;
    for (final delim in candidates) {
      var score = 0;
      for (final line in sampleLines) {
        score += delim.allMatches(line).length;
      }
      if (score > bestScore) {
        bestScore = score;
        best = delim;
      }
    }
    return best;
  }

  static List<List<String>> _parseDelimitedRows(
    String input, {
    required String delimiter,
  }) {
    final rows = <List<String>>[];
    var row = <String>[];
    final cell = StringBuffer();
    var inQuotes = false;

    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      if (ch == '"') {
        if (inQuotes && i + 1 < input.length && input[i + 1] == '"') {
          cell.write('"');
          i++;
        } else {
          inQuotes = !inQuotes;
        }
      } else if (!inQuotes && ch == delimiter) {
        row.add(cell.toString().trim());
        cell.clear();
      } else if (!inQuotes && ch == '\n') {
        row.add(cell.toString().trim());
        cell.clear();
        rows.add(row);
        if (rows.length > maxImportRows) {
          throw ArgumentError('Statement contains more than 100,000 rows.');
        }
        row = <String>[];
      } else {
        cell.write(ch);
      }
    }
    if (cell.isNotEmpty || row.isNotEmpty) {
      row.add(cell.toString().trim());
      rows.add(row);
    }
    return rows;
  }

  static double? _parseAmount(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed == '-' || trimmed == '--') return null;
    final negativeParens = trimmed.startsWith('(') && trimmed.endsWith(')');
    var cleaned = trimmed
        .replaceAll(RegExp(r'(?:₹|INR|Rs\.?)\s*', caseSensitive: false), '')
        .replaceAll(RegExp(r'(Dr|Cr|DEBIT|CREDIT)$', caseSensitive: false), '')
        .replaceAll(RegExp(r'[$,\s()]'), '');
    // Keep only digits, sign, and decimal dot.
    cleaned = cleaned.replaceAll(RegExp(r'[^0-9.+-]'), '');
    if (cleaned.isEmpty) return null;
    final parsed = double.tryParse(cleaned);
    if (parsed == null) return null;
    return negativeParens ? -parsed.abs() : parsed;
  }

  static ({double amount, bool? isIncome})? _parseSignedOrMarkedAmount(
    String raw, {
    String typeHint = '',
  }) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed == '-' || trimmed == '--') return null;
    final val = _parseAmount(trimmed);
    if (val == null || val == 0) return null;

    bool? isIncome;
    final combinedHint = '${trimmed.toLowerCase()} ${typeHint.toLowerCase()}';
    if (RegExp(r'\b(cr|credit|deposit)\b').hasMatch(combinedHint) ||
        trimmed.trimLeft().startsWith('+')) {
      isIncome = true;
    } else if (RegExp(r'\b(dr|debit|withdrawal)\b').hasMatch(combinedHint) ||
        val < 0 ||
        (trimmed.startsWith('(') && trimmed.endsWith(')'))) {
      isIncome = false;
    }
    return (amount: val.abs(), isIncome: isIncome);
  }

  static DateTime? _parseDate(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return null;

    final iso = DateTime.tryParse(text);
    if (iso != null && iso.year >= 1990 && iso.year <= 2100) {
      return DateTime(iso.year, iso.month, iso.day);
    }

    // DD/MM/YYYY or DD-MM-YYYY or DD/MM/YY
    final slashMatch = RegExp(
      r'^(\d{1,2})[/-](\d{1,2})[/-](\d{2,4})(?:\s+\d{1,2}:\d{2}(?::\d{2})?)?$',
    ).firstMatch(text);
    if (slashMatch != null) {
      final a = int.parse(slashMatch.group(1)!);
      final b = int.parse(slashMatch.group(2)!);
      var year = int.parse(slashMatch.group(3)!);
      if (year < 100) year += 2000;
      int day = a;
      int month = b;
      if (month > 12 && a <= 12) {
        month = a;
        day = b;
      }
      if (month >= 1 && month <= 12 && day >= 1 && day <= 31) {
        return DateTime(year, month, day);
      }
    }

    final namedDayFirst = RegExp(
      r'^(\d{1,2})[\s,/-]+([A-Za-z]{3,9})[\s,/-]+(\d{2,4})(?:\s+\d{1,2}:\d{2}(?::\d{2})?(?:\s*[APap][Mm])?)?$',
    ).firstMatch(text);
    if (namedDayFirst != null) {
      final day = int.parse(namedDayFirst.group(1)!);
      final month = _monthNumber(namedDayFirst.group(2)!);
      var year = int.parse(namedDayFirst.group(3)!);
      if (year < 100) year += 2000;
      if (month != null && day >= 1 && day <= 31) {
        return DateTime(year, month, day);
      }
    }

    // MMM DD, YYYY or MMM D YYYY (PhonePe / GPay / Paytm statements)
    final namedMonthFirst = RegExp(
      r'^([A-Za-z]{3,9})[\s/-]+(\d{1,2})[\s,/-]+(\d{2,4})(?:\s+\d{1,2}:\d{2}(?::\d{2})?(?:\s*[APap][Mm])?)?$',
    ).firstMatch(text);
    if (namedMonthFirst != null) {
      final month = _monthNumber(namedMonthFirst.group(1)!);
      final day = int.parse(namedMonthFirst.group(2)!);
      var year = int.parse(namedMonthFirst.group(3)!);
      if (year < 100) year += 2000;
      if (month != null && day >= 1 && day <= 31) {
        return DateTime(year, month, day);
      }
    }

    // Excel serial date fallback (e.g., "45642")
    final serial = num.tryParse(text);
    if (serial != null && serial > 30000 && serial < 70000) {
      final base = DateTime(1899, 12, 30);
      return base.add(Duration(days: serial.floor()));
    }
    return null;
  }

  static int? _monthNumber(String raw) {
    const months = {
      'jan': 1,
      'january': 1,
      'feb': 2,
      'february': 2,
      'mar': 3,
      'march': 3,
      'apr': 4,
      'april': 4,
      'may': 5,
      'jun': 6,
      'june': 6,
      'jul': 7,
      'july': 7,
      'aug': 8,
      'august': 8,
      'sep': 9,
      'sept': 9,
      'september': 9,
      'oct': 10,
      'october': 10,
      'nov': 11,
      'november': 11,
      'dec': 12,
      'december': 12,
    };
    return months[raw.trim().toLowerCase()];
  }

  static bool _isPdfNoiseLine(String line) {
    final l = line.toLowerCase();
    return l.startsWith('page ') ||
        l.contains('statement of account') ||
        l.contains('transaction statement for') ||
        l.contains('system generated statement') ||
        l.contains('disclaimer') ||
        l.contains('opening balance') ||
        l.contains('closing balance') ||
        (l.contains('date') &&
            (l.contains('narration') ||
                l.contains('particulars') ||
                l.contains('transaction details') ||
                l.contains('description')));
  }

  static bool _isDateRangeHeaderLine(String line) {
    final first = _startsWithDateToken(line);
    if (first == null) return false;
    final rest = line.substring(first.endIndex).trimLeft();
    if (!rest.startsWith('-') &&
        !rest.startsWith('–') &&
        !rest.startsWith('to ')) {
      return false;
    }
    final afterSep = rest.replaceFirst(RegExp(r'^[-–]|^to\s+'), '').trimLeft();
    return _startsWithDateToken(afterSep) != null;
  }

  static ({String dateText, int endIndex})? _startsWithDateToken(String line) {
    final trimmed = line.trimLeft();
    final leadingSpaces = line.length - trimmed.length;
    final patterns = [
      RegExp(r'^(\d{4}-\d{2}-\d{2})\b'),
      RegExp(r'^(\d{1,2}[/-]\d{1,2}[/-]\d{2,4})\b'),
      RegExp(r'^(\d{1,2}[\s,/-]+[A-Za-z]{3,9}[\s,/-]+\d{2,4})\b'),
      RegExp(
        r'^((?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Sept|Oct|Nov|Dec)[a-z]*[\s/-]+\d{1,2}[\s,/-]+\d{2,4})\b',
        caseSensitive: false,
      ),
    ];
    for (final p in patterns) {
      final m = p.firstMatch(trimmed);
      if (m != null) {
        return (dateText: m.group(1)!, endIndex: leadingSpaces + m.end);
      }
    }
    return null;
  }

  static List<({double value, int startIndex, bool? explicitCredit})>
  _extractTrailingAmountTokens(String line) {
    // 1. Match currency-prefixed amounts (with or without decimals: ₹450, ₹1,250.50, INR 450, Rs. 500)
    //    OR explicit decimal amounts (450.00 Cr, 1,250.50, -320.50).
    final matches = RegExp(
      r'(?:(CREDIT|DEBIT|Cr|Dr)\s+)?([+-]?\s*(?:₹|INR|Rs\.?)\s*\d[\d,]*(?:\.\d{1,2})?|[+-]?\s*\d{1,3}(?:,\d{2,3})*\.\d{1,2}|[+-]?\s*\d+\.\d{1,2})(?:\s*(CREDIT|DEBIT|Cr|Dr))?',
      caseSensitive: false,
    ).allMatches(line).toList();

    final results = <({double value, int startIndex, bool? explicitCredit})>[];
    for (final m in matches) {
      final leadingMarker = m.group(1)?.toLowerCase();
      final numStr = m.group(2)!;
      final trailingMarker = m.group(3)?.toLowerCase();
      final parsed = _parseAmount(numStr);
      if (parsed == null) continue;
      final marker = trailingMarker ?? leadingMarker;
      bool? explicitCredit;
      if (marker == 'cr' ||
          marker == 'credit' ||
          numStr.trim().startsWith('+')) {
        explicitCredit = true;
      } else if (marker == 'dr' ||
          marker == 'debit' ||
          numStr.trim().startsWith('-')) {
        explicitCredit = false;
      }
      results.add((
        value: parsed.abs(),
        startIndex: m.start,
        explicitCredit: explicitCredit,
      ));
    }
    if (results.isNotEmpty) return results;

    // 2. Fallback for PDFs whose custom font strips the ₹ glyph before whole-rupee amounts:
    //    e.g. "DEBIT 450" or "CREDIT ?1,200" or "450 DEBIT".
    final typeNumMatches = RegExp(
      r'(CREDIT|DEBIT|CR|DR)\s*[^\dA-Za-z\s]{0,3}\s*(\d{1,3}(?:,\d{2,3})*(?:\.\d{1,2})?|\d{1,7}(?:\.\d{1,2})?)\b|\b(\d{1,3}(?:,\d{2,3})*(?:\.\d{1,2})?|\d{1,7}(?:\.\d{1,2})?)\s*(CREDIT|DEBIT)\b',
      caseSensitive: false,
    ).allMatches(line);
    for (final m in typeNumMatches) {
      final isFirstAlt = m.group(1) != null;
      final marker = (isFirstAlt ? m.group(1)! : m.group(4)!).toLowerCase();
      final numStr = isFirstAlt ? m.group(2)! : m.group(3)!;
      final parsed = _parseAmount(numStr);
      if (parsed == null || parsed <= 0) continue;
      results.add((
        value: parsed.abs(),
        startIndex: m.start,
        explicitCredit: marker == 'cr' || marker == 'credit',
      ));
    }
    return results;
  }

  static bool _inferDirectionFromText(String text) {
    final lower = text.toLowerCase();
    if (RegExp(
      r'\b(credit|credited|cr|received from|refund from|cashback|salary|payroll|dividend|interest|added to)\b',
    ).hasMatch(lower)) {
      return true;
    }
    if (RegExp(r'\b(debit|debited|dr|paid to|payment to|sent to|withdrawal)\b')
        .hasMatch(lower)) {
      return false;
    }
    return false;
  }

  static String _cleanMerchantTitle(String desc) {
    var title = desc
        .replaceAll(
          RegExp(
            r'\b\d{1,2}:\d{2}(?::\d{2})?\s*(?:AM|PM)?\b',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(
          RegExp(
            r'\b(?:Transaction\s*ID|Txn\s*ID|Order\s*ID)\s*:?\s*[A-Z0-9-]+\b',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(
          RegExp(
            r'\bUTR\s*(?:No\.?)?\s*:?\s*[A-Z0-9]+\b',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(
          RegExp(
            r'\b(?:Paid\s*by|Credited\s*to)\s+[A-Z0-9*Xx-]+\b',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(
          RegExp(
            r'\b(UPI|IMPS|NEFT|RTGS|POS|ATM|ACH|NACH|DEBIT|CREDIT)[/-]?',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(RegExp(r'\b\d{8,}\b'), '')
        .replaceAll(RegExp(r'[/|]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (title.isEmpty) title = desc.trim();
    if (title.length > 48) {
      title = '${title.substring(0, 45).trim()}...';
    }
    return title;
  }

  static String _normalizeCategory(
    String provided, {
    required String fallbackDesc,
    required bool isIncome,
  }) {
    final clean = provided.trim();
    if (clean.isNotEmpty) {
      for (final c in supportedCategories) {
        if (c.toLowerCase() == clean.toLowerCase()) return c;
      }
      if (clean.length <= 24) return clean;
    }
    return inferCategory(fallbackDesc, isIncome: isIncome);
  }

  static String inferCategory(String desc, {required bool isIncome}) {
    final d = desc.toLowerCase().replaceAll(RegExp(r'[/_\-|.,]+'), ' ');
    if (isIncome) {
      if (RegExp(r'\b(salary|payroll|stipend|wage|bonus|ctc)\b').hasMatch(d)) {
        return 'Salary';
      }
      if (RegExp(r'\b(refund|reversal|cashback|chargeback)\b').hasMatch(d)) {
        return 'Refund';
      }
      if (RegExp(r'\b(dividend|interest|yield|redemption|payout|mf)\b')
          .hasMatch(d)) {
        return 'Investment';
      }
      if (RegExp(r'\b(transfer|neft|rtgs|imps|self)\b').hasMatch(d)) {
        return 'Transfer';
      }
      return 'Work';
    }

    if (RegExp(
      r'\b(blinkit|zepto|instamart|bigbasket|dmart|jiomart|grocer|grocery|supermarket|kirana|fresh|vegetables|dairy|milk)\b',
    ).hasMatch(d)) {
      return 'Groceries';
    }
    if (RegExp(
      r'\b(petrol|diesel|fuel|hpcl|bpcl|iocl|indianoil|indian oil|shell|cng|bunk|pump)\b',
    ).hasMatch(d)) {
      return 'Fuel';
    }
    if (RegExp(
      r'\b(swiggy|zomato|cafe|coffee|starbucks|mcdonald|domino|pizza|kfc|burger|restaurant|dining|bakery|chai|tea|canteen|mess|food)\b',
    ).hasMatch(d)) {
      return 'Food';
    }
    if (RegExp(
      r'\b(netflix|spotify|prime video|hotstar|jiohotstar|youtube|icloud|google one|adobe|chatgpt|openai|subscription|membership)\b',
    ).hasMatch(d)) {
      return 'Subscriptions';
    }
    if (RegExp(
      r'\b(bookmyshow|pvr|inox|cinema|movie|concert|steam|playstation|xbox|gaming)\b',
    ).hasMatch(d)) {
      return 'Entertainment';
    }
    if (RegExp(
      r'\b(uber|ola|rapido|metro|irctc|railway|flight|indigo|vistara|air india|makemytrip|goibibo|redbus|fastag|toll|parking|cab|hotel|oyo|airbnb)\b',
    ).hasMatch(d)) {
      return 'Travel';
    }
    if (RegExp(
      r'\b(zerodha|groww|upstox|angel|kuvera|coin|sip|mutual fund|nse|bse|stock|sgb|ppf|nps)\b',
    ).hasMatch(d)) {
      return 'Investment';
    }
    if (RegExp(
      r'\b(udemy|coursera|school|college|tuition|university|fees|exam|book|books|unacademy|stationery)\b',
    ).hasMatch(d)) {
      return 'Education';
    }
    if (RegExp(
      r'\b(amazon|flipkart|myntra|ajio|nykaa|meesho|retail|store|mall|mart|decathlon|apple store|croma|reliance digital|tata cliq|ikea|zudio|westside)\b',
    ).hasMatch(d)) {
      return 'Shopping';
    }
    if (RegExp(
      r'\b(electricity|water|gas|bescom|msedcl|tata power|adani|jio|airtel|vodafone|vi|broadband|fiber|recharge|bill|rent|maintenance|emi|loan|insurance|lic)\b',
    ).hasMatch(d)) {
      return 'Bills';
    }
    if (RegExp(
      r'\b(pharma|pharmacy|apollo|medplus|pharmeasy|1mg|netmeds|hospital|clinic|doctor|diagnostic|lab|health|dental|medical)\b',
    ).hasMatch(d)) {
      return 'Health';
    }
    if (RegExp(r'\b(transfer|neft|rtgs|imps|self)\b').hasMatch(d)) {
      return 'Transfer';
    }
    return 'Other';
  }

  static String? inferPaymentMethod(String text) {
    final t = text.toLowerCase();
    if (RegExp(
      r'\b(upi|gpay|phonepe|paytm|bhim|vpa|utr|paid to|received from)\b',
    ).hasMatch(t)) {
      return 'UPI';
    }
    if (RegExp(r'\b(card|pos|visa|mastercard|rupay|debit card|credit card)\b')
        .hasMatch(t)) {
      return 'Card';
    }
    if (RegExp(r'\b(atm|cash|cwdr)\b').hasMatch(t)) {
      return 'Cash';
    }
    return null;
  }
}

ParsedStatementResult _parseTabularStatementInBackground(
  Map<String, Object?> message,
) {
  final bytes = message['bytes']! as Uint8List;
  final fileName = message['fileName']! as String;
  final extension = message['extension']! as String;
  if (extension == 'csv' || extension == 'txt') {
    return BankStatementParserService.parseCsvString(
      utf8.decode(bytes, allowMalformed: true),
      fileName: fileName,
    );
  }
  return BankStatementParserService.parseExcelBytes(bytes, fileName: fileName);
}
