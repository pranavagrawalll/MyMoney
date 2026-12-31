import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:flutter/foundation.dart';
import 'package:mymoney/models/finance_transaction.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

enum DuplicateResolution { importNew, skip, importAnyway, replaceExisting }

enum StatementImportStage {
  readingFile,
  checkingText,
  runningOcr,
  parsingTransactions,
  buildingPreview,
}

class StatementImportProgress {
  final StatementImportStage stage;
  final double progress;
  final int? currentPage;
  final int? totalPages;
  final int linesFound;
  final int transactionsFound;
  final String? detail;

  const StatementImportProgress({
    required this.stage,
    required this.progress,
    this.currentPage,
    this.totalPages,
    this.linesFound = 0,
    this.transactionsFound = 0,
    this.detail,
  });

  int get percent => (progress.clamp(0.0, 1.0) * 100).round();

  int? get remainingPages {
    if (currentPage == null || totalPages == null) return null;
    final rem = totalPages! - currentPage!;
    return rem < 0 ? 0 : rem;
  }
}

typedef StatementImportProgressCallback =
    void Function(StatementImportProgress progress);

class StatementImportCancellationToken {
  bool _isCancelled = false;

  bool get isCancelled => _isCancelled;

  void cancel() {
    _isCancelled = true;
  }
}

class StatementImportCancelledException implements Exception {
  const StatementImportCancelledException();

  @override
  String toString() => 'Statement import cancelled by user.';
}

class ParsedStatementTransaction {
  final String tempId;
  final DateTime date;
  final String title;
  final String rawDescription;
  final String category;
  final double amount;
  final bool isIncome;
  final String? suggestedMethod;
  final String? nickname;

  const ParsedStatementTransaction({
    required this.tempId,
    required this.date,
    required this.title,
    required this.rawDescription,
    required this.category,
    required this.amount,
    required this.isIncome,
    this.suggestedMethod,
    this.nickname,
  });

  ParsedStatementTransaction copyWith({
    DateTime? date,
    String? title,
    String? category,
    double? amount,
    bool? isIncome,
    String? suggestedMethod,
    String? nickname,
    bool clearNickname = false,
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
      nickname: clearNickname ? null : (nickname ?? this.nickname),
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

/// Parses `.csv`, `.xlsx`, `.xls`, and `.pdf` bank statements into normalized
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
          'Unsupported file format ".$ext". Please select a .pdf, .xlsx, .xls, or .csv statement.',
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
    if (bytes.isEmpty) {
      return ParsedStatementResult(
        fileName: fileName,
        fileType: _spreadsheetExtension(fileName),
        transactions: const [],
        warnings: const ['The selected spreadsheet file is empty.'],
      );
    }

    final fileType = _spreadsheetExtension(fileName);

    // 1. Legacy binary OLE2 / BIFF8 .xls magic header (D0 CF 11 E0 A1 B1 1A E1).
    if (_isOle2BinaryXls(bytes)) {
      final biffSheets = _tryExtractBiff8Sheets(bytes);
      if (biffSheets != null) {
        if (biffSheets.encrypted) {
          return ParsedStatementResult(
            fileName: fileName,
            fileType: 'xls',
            transactions: const [],
            warnings: const [
              'This legacy .xls (Excel 97–2003) file is password-protected. Please unlock it and export/save as .xlsx or .csv, then import again.',
            ],
          );
        }
        ParsedStatementResult? bestBiff;
        for (final sheetRows in biffSheets.sheets) {
          if (sheetRows.isEmpty) continue;
          final candidate = _parseTabularRows(
            sheetRows,
            fileName: fileName,
            fileType: 'xls',
          );
          if (bestBiff == null ||
              candidate.transactions.length > bestBiff.transactions.length) {
            bestBiff = candidate;
          }
        }
        if (bestBiff != null && bestBiff.transactions.isNotEmpty) {
          return bestBiff;
        }
      }
      return ParsedStatementResult(
        fileName: fileName,
        fileType: 'xls',
        transactions: const [],
        warnings: const [
          'This is a legacy binary .xls (Excel 97–2003 OLE2) file that could not be decoded into transactions on-device. Please open it in Excel, Google Sheets, or LibreOffice, save/export it as .xlsx or .csv, and import again.',
        ],
      );
    }

    // 2. HTML-table or SpreadsheetML XML .xls files (very common from Indian banks).
    if (!_isZipArchive(bytes)) {
      final decodedText = utf8.decode(bytes, allowMalformed: true);
      final trimmedLower = decodedText.trimLeft().toLowerCase();
      if (trimmedLower.contains('<table') && trimmedLower.contains('<tr')) {
        final htmlRows = _parseHtmlTableRows(decodedText);
        if (htmlRows.isNotEmpty) {
          return _parseTabularRows(
            htmlRows,
            fileName: fileName,
            fileType: fileType,
          );
        }
      }
      if (trimmedLower.contains('<workbook') && trimmedLower.contains('<row')) {
        final xmlRows = _parseSpreadsheetMlRows(decodedText);
        if (xmlRows.isNotEmpty) {
          return _parseTabularRows(
            xmlRows,
            fileName: fileName,
            fileType: fileType,
          );
        }
      }
      // 3. Plain CSV/TSV text saved with a .xls extension.
      if (trimmedLower.contains(',') ||
          trimmedLower.contains('\t') ||
          trimmedLower.contains(';')) {
        final csvCandidate = parseCsvString(decodedText, fileName: fileName);
        if (csvCandidate.transactions.isNotEmpty) {
          return ParsedStatementResult(
            fileName: fileName,
            fileType: fileType,
            transactions: csvCandidate.transactions,
            warnings: csvCandidate.warnings,
          );
        }
      }
      return ParsedStatementResult(
        fileName: fileName,
        fileType: fileType,
        transactions: const [],
        warnings: const [
          'Could not read this spreadsheet format. Please re-save the file as .xlsx or .csv and try importing again.',
        ],
      );
    }

    // 4. Standard OOXML (.xlsx) zip workbook.
    late final Excel excel;
    try {
      excel = Excel.decodeBytes(bytes);
    } catch (_) {
      return ParsedStatementResult(
        fileName: fileName,
        fileType: fileType,
        transactions: const [],
        warnings: const [
          'Could not decode this Excel workbook. It may be corrupted, password-protected, or in an older .xls format. Try re-saving it as .xlsx or .csv and importing again.',
        ],
      );
    }
    if (excel.tables.isEmpty) {
      return ParsedStatementResult(
        fileName: fileName,
        fileType: fileType,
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
        fileType: fileType,
      );
      if (bestResult == null ||
          candidate.transactions.length > bestResult.transactions.length) {
        bestResult = candidate;
      }
    }
    return bestResult!;
  }

  static String _spreadsheetExtension(String fileName) {
    final ext = fileName.trim().toLowerCase().split('.').last;
    return ext == 'xls' ? 'xls' : 'xlsx';
  }

  static bool _isOle2BinaryXls(Uint8List bytes) {
    const header = [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1];
    if (bytes.length < header.length) return false;
    for (var i = 0; i < header.length; i++) {
      if (bytes[i] != header[i]) return false;
    }
    return true;
  }

  /// Best-effort pure-Dart extractor for legacy Excel 97–2003 (OLE2 / BIFF8)
  /// `.xls` workbooks. Returns null if the container cannot be read cleanly.
  static ({List<List<List<String>>> sheets, bool encrypted})?
  _tryExtractBiff8Sheets(Uint8List bytes) {
    final stream = _extractOle2WorkbookStream(bytes);
    if (stream == null || stream.isEmpty) return null;
    return _parseBiff8Stream(stream);
  }

  static Uint8List? _extractOle2WorkbookStream(Uint8List bytes) {
    if (bytes.length < 512) return null;
    final bd = ByteData.sublistView(bytes);
    final sectorShift = bd.getUint16(30, Endian.little);
    final miniSectorShift = bd.getUint16(32, Endian.little);
    if (sectorShift < 7 || sectorShift > 16) return null;
    if (miniSectorShift < 4 || miniSectorShift >= sectorShift) return null;
    final sectorSize = 1 << sectorShift;
    final miniSectorSize = 1 << miniSectorShift;

    final numFatSectors = bd.getUint32(44, Endian.little);
    final firstDirSector = bd.getUint32(48, Endian.little);
    final miniStreamCutoff = bd.getUint32(56, Endian.little);
    final firstMiniFatSector = bd.getUint32(60, Endian.little);
    final numMiniFatSectors = bd.getUint32(64, Endian.little);
    final firstDifatSector = bd.getUint32(68, Endian.little);
    final numDifatSectors = bd.getUint32(72, Endian.little);

    const endOfChain = 0xFFFFFFFE;
    const freeSect = 0xFFFFFFFF;
    final maxSector = (bytes.length - 512) ~/ sectorSize;
    if (maxSector <= 0) return null;

    int sectorOffset(int sid) => 512 + sid * sectorSize;

    // 1. Collect FAT sector IDs from header DIFAT (109 entries) + chained DIFAT sectors.
    final fatSectorIds = <int>[];
    for (var i = 0; i < 109 && fatSectorIds.length < numFatSectors; i++) {
      final sid = bd.getUint32(76 + i * 4, Endian.little);
      if (sid != freeSect && sid < maxSector) {
        fatSectorIds.add(sid);
      }
    }
    var difatSid = firstDifatSector;
    final visitedDifat = <int>{};
    var difatRead = 0;
    while (difatSid != endOfChain &&
        difatSid != freeSect &&
        difatSid < maxSector &&
        difatRead < numDifatSectors &&
        visitedDifat.add(difatSid)) {
      final off = sectorOffset(difatSid);
      if (off + sectorSize > bytes.length) break;
      final entries = (sectorSize ~/ 4) - 1;
      for (var i = 0; i < entries && fatSectorIds.length < numFatSectors; i++) {
        final sid = bd.getUint32(off + i * 4, Endian.little);
        if (sid != freeSect && sid < maxSector) {
          fatSectorIds.add(sid);
        }
      }
      difatSid = bd.getUint32(off + entries * 4, Endian.little);
      difatRead++;
    }

    // 2. Build FAT table.
    final intsPerSector = sectorSize ~/ 4;
    final fat = <int>[];
    for (final sid in fatSectorIds) {
      final off = sectorOffset(sid);
      if (off + sectorSize > bytes.length) return null;
      for (var i = 0; i < intsPerSector; i++) {
        fat.add(bd.getUint32(off + i * 4, Endian.little));
      }
    }

    Uint8List readChain(int startSid, int maxLength) {
      final out = BytesBuilder(copy: false);
      final visited = <int>{};
      var sid = startSid;
      while (sid != endOfChain &&
          sid != freeSect &&
          sid < maxSector &&
          visited.add(sid)) {
        final off = sectorOffset(sid);
        if (off + sectorSize > bytes.length) break;
        final remaining = maxLength - out.length;
        if (remaining <= 0) break;
        final take = math.min(sectorSize, remaining);
        out.add(Uint8List.sublistView(bytes, off, off + take));
        if (out.length >= maxLength) break;
        if (sid >= fat.length) break;
        sid = fat[sid];
      }
      return out.takeBytes();
    }

    // 3. Read directory stream and find Workbook/Book + Root Entry.
    final dirBytes = readChain(firstDirSector, maxImportFileBytes);
    if (dirBytes.length < 128) return null;
    final dirBd = ByteData.sublistView(dirBytes);

    int? rootStartSid;
    var rootSize = 0;
    int? workbookStartSid;
    var workbookSize = 0;

    for (var off = 0; off + 128 <= dirBytes.length; off += 128) {
      final nameLenBytes = dirBd.getUint16(off + 64, Endian.little);
      if (nameLenBytes < 2 || nameLenBytes > 64) continue;
      final chars = <int>[];
      for (var i = 0; i < nameLenBytes - 2; i += 2) {
        chars.add(dirBd.getUint16(off + i, Endian.little));
      }
      final name = String.fromCharCodes(chars).trim().toLowerCase();
      final objType = dirBytes[off + 66];
      final startSid = dirBd.getUint32(off + 116, Endian.little);
      final sizeLow = dirBd.getUint32(off + 120, Endian.little);

      if (objType == 5) {
        rootStartSid = startSid;
        rootSize = sizeLow;
      } else if (objType == 2 && (name == 'workbook' || name == 'book')) {
        workbookStartSid = startSid;
        workbookSize = sizeLow;
      }
    }

    if (workbookStartSid == null ||
        workbookSize <= 0 ||
        workbookSize > maxImportFileBytes) {
      return null;
    }

    // 4. Read Workbook stream (mini-stream if smaller than cutoff).
    if (workbookSize < miniStreamCutoff &&
        rootStartSid != null &&
        rootSize > 0 &&
        numMiniFatSectors > 0 &&
        firstMiniFatSector != endOfChain &&
        firstMiniFatSector != freeSect) {
      final miniStream = readChain(rootStartSid, rootSize);
      final miniFatBytes = readChain(
        firstMiniFatSector,
        numMiniFatSectors * sectorSize,
      );
      final miniFatBd = ByteData.sublistView(miniFatBytes);
      final miniFat = <int>[
        for (var i = 0; i + 4 <= miniFatBytes.length; i += 4)
          miniFatBd.getUint32(i, Endian.little),
      ];
      final out = BytesBuilder(copy: false);
      final visited = <int>{};
      var msid = workbookStartSid;
      while (msid != endOfChain && msid != freeSect && visited.add(msid)) {
        final off = msid * miniSectorSize;
        if (off + miniSectorSize > miniStream.length) break;
        final remaining = workbookSize - out.length;
        if (remaining <= 0) break;
        final take = math.min(miniSectorSize, remaining);
        out.add(Uint8List.sublistView(miniStream, off, off + take));
        if (msid >= miniFat.length) break;
        msid = miniFat[msid];
      }
      return out.takeBytes();
    }

    return readChain(workbookStartSid, workbookSize);
  }

  static ({List<List<List<String>>> sheets, bool encrypted}) _parseBiff8Stream(
    Uint8List stream,
  ) {
    final bd = ByteData.sublistView(stream);
    final sst = <String>[];
    final sheets = <List<List<String>>>[];
    var encrypted = false;

    // Group raw records while merging SST + following CONTINUE records.
    final rawRecords = <({int id, List<Uint8List> chunks})>[];
    var offset = 0;
    while (offset + 4 <= stream.length) {
      final id = bd.getUint16(offset, Endian.little);
      final len = bd.getUint16(offset + 2, Endian.little);
      offset += 4;
      if (offset + len > stream.length) break;
      final payload = Uint8List.sublistView(stream, offset, offset + len);
      offset += len;

      if (id == 0x002F) {
        // FILEPASS: workbook is encrypted.
        encrypted = true;
        return (sheets: const [], encrypted: true);
      }
      if (id == 0x003C && rawRecords.isNotEmpty && rawRecords.last.id == 0x00FC) {
        rawRecords.last.chunks.add(payload);
      } else {
        rawRecords.add((id: id, chunks: [payload]));
      }
    }

    // Parse SST first if present (some files place SST before worksheets).
    for (final rec in rawRecords) {
      if (rec.id == 0x00FC) {
        sst.addAll(_parseBiff8Sst(rec.chunks));
      }
    }

    Map<int, Map<int, String>>? currentGrid;
    var maxRowIdx = -1;

    void flushSheet() {
      if (currentGrid == null || currentGrid!.isEmpty) return;
      final rowCount = maxRowIdx + 1;
      if (rowCount > maxImportRows) {
        throw ArgumentError('Statement contains more than 100,000 rows.');
      }
      final rows = <List<String>>[];
      for (var r = 0; r <= maxRowIdx; r++) {
        final colMap = currentGrid![r];
        if (colMap == null || colMap.isEmpty) continue;
        final maxCol = colMap.keys.reduce(math.max);
        rows.add([for (var c = 0; c <= maxCol; c++) colMap[c] ?? '']);
      }
      if (rows.isNotEmpty) sheets.add(rows);
      currentGrid = null;
      maxRowIdx = -1;
    }

    void putCell(int row, int col, String value) {
      final clean = value.trim();
      if (clean.isEmpty) return;
      currentGrid ??= <int, Map<int, String>>{};
      (currentGrid![row] ??= <int, String>{})[col] = clean;
      if (row > maxRowIdx) maxRowIdx = row;
    }

    String formatBiffNumber(double v) {
      if (v.isNaN || v.isInfinite) return '';
      if (v == v.roundToDouble() && v.abs() < 1e15) {
        return v.round().toString();
      }
      return v.toString();
    }

    double decodeRk(int rk) {
      final isInt = (rk & 0x02) != 0;
      final div100 = (rk & 0x01) != 0;
      double val;
      if (isInt) {
        // Signed 30-bit integer (arithmetic right shift by 2).
        final signed = rk.toSigned(32) >> 2;
        val = signed.toDouble();
      } else {
        final tmp = ByteData(8);
        tmp.setUint32(0, 0, Endian.little);
        tmp.setUint32(4, rk & 0xFFFFFFFC, Endian.little);
        val = tmp.getFloat64(0, Endian.little);
      }
      return div100 ? val / 100.0 : val;
    }

    for (final rec in rawRecords) {
      final data = rec.chunks.first;
      if (data.isEmpty) continue;
      final rbd = ByteData.sublistView(data);
      switch (rec.id) {
        case 0x0809: // BOF
          flushSheet();
          currentGrid = <int, Map<int, String>>{};
          maxRowIdx = -1;
        case 0x000A: // EOF
          flushSheet();
        case 0x00FD: // LABELSST
          if (data.length >= 10) {
            final row = rbd.getUint16(0, Endian.little);
            final col = rbd.getUint16(2, Endian.little);
            final sstIdx = rbd.getUint32(6, Endian.little);
            if (sstIdx < sst.length) {
              putCell(row, col, sst[sstIdx]);
            }
          }
        case 0x0204: // LABEL (BIFF8 Unicode or BIFF5 byte string)
          if (data.length >= 9) {
            final row = rbd.getUint16(0, Endian.little);
            final col = rbd.getUint16(2, Endian.little);
            final charCount = rbd.getUint16(6, Endian.little);
            final flags = data[8];
            final isUtf16 = (flags & 0x01) != 0;
            final bytesNeeded = isUtf16 ? charCount * 2 : charCount;
            if (9 + bytesNeeded <= data.length) {
              final str = isUtf16
                  ? String.fromCharCodes([
                      for (var i = 0; i < charCount; i++)
                        rbd.getUint16(9 + i * 2, Endian.little),
                    ])
                  : latin1.decode(
                      Uint8List.sublistView(data, 9, 9 + charCount),
                    );
              putCell(row, col, str);
            } else if (8 + charCount <= data.length) {
              // BIFF5 8-bit string fallback (no flags byte).
              putCell(
                row,
                col,
                latin1.decode(Uint8List.sublistView(data, 8, 8 + charCount)),
              );
            }
          }
        case 0x0203: // NUMBER
          if (data.length >= 14) {
            final row = rbd.getUint16(0, Endian.little);
            final col = rbd.getUint16(2, Endian.little);
            final val = rbd.getFloat64(6, Endian.little);
            putCell(row, col, formatBiffNumber(val));
          }
        case 0x027E: // RK
          if (data.length >= 10) {
            final row = rbd.getUint16(0, Endian.little);
            final col = rbd.getUint16(2, Endian.little);
            final rk = rbd.getUint32(6, Endian.little);
            putCell(row, col, formatBiffNumber(decodeRk(rk)));
          }
        case 0x00BD: // MULRK
          if (data.length >= 12) {
            final row = rbd.getUint16(0, Endian.little);
            final firstCol = rbd.getUint16(2, Endian.little);
            final lastCol = rbd.getUint16(data.length - 2, Endian.little);
            var pos = 4;
            for (var c = firstCol; c <= lastCol && pos + 6 <= data.length - 2; c++) {
              final rk = rbd.getUint32(pos + 2, Endian.little);
              putCell(row, c, formatBiffNumber(decodeRk(rk)));
              pos += 6;
            }
          }
        case 0x0006: // FORMULA (cached numeric result only)
          if (data.length >= 14) {
            final row = rbd.getUint16(0, Endian.little);
            final col = rbd.getUint16(2, Endian.little);
            final marker = rbd.getUint16(12, Endian.little);
            if (marker != 0xFFFF) {
              final val = rbd.getFloat64(6, Endian.little);
              putCell(row, col, formatBiffNumber(val));
            }
          }
      }
    }
    flushSheet();
    return (sheets: sheets, encrypted: encrypted);
  }

  static List<String> _parseBiff8Sst(List<Uint8List> chunks) {
    final result = <String>[];
    if (chunks.isEmpty || chunks.first.length < 8) return result;
    var chunkIdx = 0;
    var pos = 8; // Skip cstTotal (4) and cstUnique (4).
    final uniqueCount = ByteData.sublistView(chunks.first)
        .getUint32(4, Endian.little);

    int? readByte() {
      while (chunkIdx < chunks.length && pos >= chunks[chunkIdx].length) {
        chunkIdx++;
        pos = 0;
      }
      if (chunkIdx >= chunks.length) return null;
      return chunks[chunkIdx][pos++];
    }

    int? readUint16() {
      final b0 = readByte();
      final b1 = readByte();
      if (b0 == null || b1 == null) return null;
      return b0 | (b1 << 8);
    }

    int? readUint32() {
      final b0 = readByte();
      final b1 = readByte();
      final b2 = readByte();
      final b3 = readByte();
      if (b0 == null || b1 == null || b2 == null || b3 == null) return null;
      return b0 | (b1 << 8) | (b2 << 16) | (b3 << 24);
    }

    void skipBytes(int count) {
      var remaining = count;
      while (remaining > 0 && chunkIdx < chunks.length) {
        final avail = chunks[chunkIdx].length - pos;
        if (avail <= 0) {
          chunkIdx++;
          pos = 0;
          continue;
        }
        final step = math.min(avail, remaining);
        pos += step;
        remaining -= step;
      }
    }

    for (var s = 0; s < uniqueCount && s < maxImportRows; s++) {
      final charCount = readUint16();
      final flags = readByte();
      if (charCount == null || flags == null) break;
      var isUtf16 = (flags & 0x01) != 0;
      final hasExt = (flags & 0x04) != 0;
      final hasRich = (flags & 0x08) != 0;

      var richRuns = 0;
      var extSize = 0;
      if (hasRich) {
        richRuns = readUint16() ?? 0;
      }
      if (hasExt) {
        extSize = readUint32() ?? 0;
      }

      final codes = <int>[];
      for (var i = 0; i < charCount; i++) {
        // Handle CONTINUE boundary inside string data: first byte specifies new encoding flag.
        if (chunkIdx < chunks.length && pos >= chunks[chunkIdx].length) {
          chunkIdx++;
          pos = 0;
          if (chunkIdx >= chunks.length) break;
          final contFlag = readByte();
          if (contFlag == null) break;
          isUtf16 = (contFlag & 0x01) != 0;
        }
        if (isUtf16) {
          final code = readUint16();
          if (code == null) break;
          codes.add(code);
        } else {
          final b = readByte();
          if (b == null) break;
          codes.add(b);
        }
      }

      if (richRuns > 0) skipBytes(richRuns * 4);
      if (extSize > 0) skipBytes(extSize);
      result.add(String.fromCharCodes(codes));
    }
    return result;
  }

  static bool _isZipArchive(Uint8List bytes) {
    return bytes.length >= 4 &&
        bytes[0] == 0x50 &&
        bytes[1] == 0x4B &&
        (bytes[2] == 0x03 || bytes[2] == 0x05 || bytes[2] == 0x07);
  }

  static String _decodeHtmlEntities(String raw) {
    var out = raw
        .replaceAll(RegExp(r'&nbsp;', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'&amp;', caseSensitive: false), '&')
        .replaceAll(RegExp(r'&lt;', caseSensitive: false), '<')
        .replaceAll(RegExp(r'&gt;', caseSensitive: false), '>')
        .replaceAll(RegExp(r'&quot;', caseSensitive: false), '"')
        .replaceAll(RegExp(r'&#0*39;|&apos;', caseSensitive: false), "'");
    out = out.replaceAllMapped(RegExp(r'&#(\d+);'), (m) {
      final code = int.tryParse(m.group(1)!);
      return (code != null && code > 0 && code < 0x10FFFF)
          ? String.fromCharCode(code)
          : '';
    });
    out = out.replaceAllMapped(RegExp(r'&#x([0-9a-fA-F]+);'), (m) {
      final code = int.tryParse(m.group(1)!, radix: 16);
      return (code != null && code > 0 && code < 0x10FFFF)
          ? String.fromCharCode(code)
          : '';
    });
    return out;
  }

  static List<List<String>> _parseHtmlTableRows(String html) {
    final rows = <List<String>>[];
    final rowRe = RegExp(
      r'<tr\b[^>]*>(.*?)</tr>',
      caseSensitive: false,
      dotAll: true,
    );
    final cellRe = RegExp(
      r'<(?:td|th)\b[^>]*>(.*?)</(?:td|th)>',
      caseSensitive: false,
      dotAll: true,
    );
    final tagRe = RegExp(r'<[^>]+>');
    for (final rm in rowRe.allMatches(html)) {
      final cells = <String>[];
      for (final cm in cellRe.allMatches(rm.group(1)!)) {
        final cleaned = _decodeHtmlEntities(
          cm.group(1)!.replaceAll(tagRe, ' '),
        ).replaceAll(RegExp(r'\s+'), ' ').trim();
        cells.add(cleaned);
      }
      if (cells.any((c) => c.isNotEmpty)) {
        rows.add(cells);
        if (rows.length > maxImportRows) {
          throw ArgumentError('Statement contains more than 100,000 rows.');
        }
      }
    }
    return rows;
  }

  static List<List<String>> _parseSpreadsheetMlRows(String xml) {
    final rows = <List<String>>[];
    final rowRe = RegExp(
      r'<(?:\w+:)?Row\b[^>]*>(.*?)</(?:\w+:)?Row>',
      caseSensitive: false,
      dotAll: true,
    );
    final cellRe = RegExp(
      r'<(?:\w+:)?Cell\b([^>]*)>(.*?)</(?:\w+:)?Cell>',
      caseSensitive: false,
      dotAll: true,
    );
    final dataRe = RegExp(
      r'<(?:\w+:)?Data\b[^>]*>(.*?)</(?:\w+:)?Data>',
      caseSensitive: false,
      dotAll: true,
    );
    final indexRe = RegExp(
      r'(?:\w+:)?Index="(\d+)"',
      caseSensitive: false,
    );
    final tagRe = RegExp(r'<[^>]+>');
    for (final rm in rowRe.allMatches(xml)) {
      final cells = <String>[];
      for (final cm in cellRe.allMatches(rm.group(1)!)) {
        final attrs = cm.group(1) ?? '';
        final idxMatch = indexRe.firstMatch(attrs);
        if (idxMatch != null) {
          final targetIdx = int.tryParse(idxMatch.group(1)!);
          if (targetIdx != null && targetIdx > cells.length + 1) {
            while (cells.length < targetIdx - 1) {
              cells.add('');
            }
          }
        }
        final dataMatch = dataRe.firstMatch(cm.group(2)!);
        final rawText = dataMatch != null ? dataMatch.group(1)! : cm.group(2)!;
        final cleaned = _decodeHtmlEntities(
          rawText.replaceAll(tagRe, ' '),
        ).replaceAll(RegExp(r'\s+'), ' ').trim();
        cells.add(cleaned);
      }
      if (cells.any((c) => c.isNotEmpty)) {
        rows.add(cells);
        if (rows.length > maxImportRows) {
          throw ArgumentError('Statement contains more than 100,000 rows.');
        }
      }
    }
    return rows;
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
      final pageCount = document.pages.count;

      // Fast-path 1: structured column-aware extraction for tabular bank PDFs.
      // Preserves X-coordinates so empty Debit/Credit cells never shift columns.
      ParsedStatementResult? structuredParsed;
      final structured = _extractStructuredPdfTable(extractor, pageCount);
      if (structured != null && structured.rows.isNotEmpty) {
        final candidate = _parseTabularRows(
          structured.rows,
          fileName: fileName,
          fileType: 'pdf',
        );
        if (candidate.transactions.isNotEmpty) {
          structuredParsed = candidate;
        }
      }

      // Fast-path 2: run visual row extraction and compare coverage so a
      // partial structured header match never silently drops rows.
      final visualText = _extractVisualRows(extractor, pageCount);
      ParsedStatementResult? visualParsed;
      if (visualText.trim().isNotEmpty) {
        final candidate = parsePdfExtractedText(
          visualText,
          fileName: fileName,
        );
        if (candidate.transactions.isNotEmpty) {
          visualParsed = candidate;
        }
      }

      ParsedStatementResult? bestSelectable;

      if (structuredParsed != null && visualParsed != null) {
        bestSelectable = visualParsed.transactions.length >
                structuredParsed.transactions.length
            ? visualParsed
            : structuredParsed;
      } else {
        bestSelectable = structuredParsed ?? visualParsed;
      }

      final visualTxEstimate = visualText.trim().isNotEmpty
          ? _estimateTransactionsInPageText(visualText)
          : 0;
      if (bestSelectable != null &&
          !_hasLowPdfRecall(
            bestSelectable,
            pageCount: pageCount,
            txEstimate: visualTxEstimate,
          )) {
        return bestSelectable;
      }

      ParsedStatementResult? bestFallback = bestSelectable;
      if (visualText.trim().isNotEmpty) {
        final normVisual = _parsePdfTextWithNormalizationFallback(
          visualText,
          fileName: fileName,
        );
        if (normVisual.transactions.length >
            (bestFallback?.transactions.length ?? 0)) {
          bestFallback = normVisual;
        }
      }

      final layoutBuffer = StringBuffer();
      for (var i = 0; i < pageCount; i++) {
        layoutBuffer.writeln(
          extractor.extractText(
            startPageIndex: i,
            endPageIndex: i,
            layoutText: true,
          ),
        );
      }
      final layoutText = layoutBuffer.toString();
      var effectiveTxEstimate = visualTxEstimate;
      if (layoutText.trim().isNotEmpty) {
        effectiveTxEstimate = math.max(
          effectiveTxEstimate,
          _estimateTransactionsInPageText(layoutText),
        );
        final layoutParsed = _parsePdfTextWithNormalizationFallback(
          layoutText,
          fileName: fileName,
        );
        if (layoutParsed.transactions.length >
            (bestFallback?.transactions.length ?? 0)) {
          bestFallback = layoutParsed;
        }
        if (bestFallback != null &&
            !_hasLowPdfRecall(
              bestFallback,
              pageCount: pageCount,
              txEstimate: effectiveTxEstimate,
            )) {
          return bestFallback;
        }
      }

      final flowBuffer = StringBuffer();
      for (var i = 0; i < pageCount; i++) {
        flowBuffer.writeln(
          extractor.extractText(
            startPageIndex: i,
            endPageIndex: i,
            layoutText: false,
          ),
        );
      }
      final flowText = flowBuffer.toString();
      if (flowText.trim().isNotEmpty) {
        final flowParsed = _parsePdfTextWithNormalizationFallback(
          flowText,
          fileName: fileName,
        );
        if (flowParsed.transactions.length >
            (bestFallback?.transactions.length ?? 0)) {
          bestFallback = flowParsed;
        }
      }
      if (bestFallback != null && bestFallback.transactions.isNotEmpty) {
        return bestFallback;
      }
      if (visualText.trim().isEmpty &&
          layoutText.trim().isEmpty &&
          flowText.trim().isEmpty) {
        return ParsedStatementResult(
          fileName: fileName,
          fileType: 'pdf',
          transactions: const [],
          warnings: const [
            'No selectable text found in this PDF — it appears to be a scanned or image-only statement. Download a text-selectable PDF, .xlsx, or .csv statement from your bank/UPI app and try again.',
          ],
        );
      }
      if (flowText.trim().isNotEmpty) {
        return parsePdfExtractedText(flowText, fileName: fileName);
      }
      return parsePdfExtractedText(
        visualText.trim().isNotEmpty ? visualText : layoutText,
        fileName: fileName,
      );
    } finally {
      document.dispose();
    }
  }

  static void _throwIfCancelled(StatementImportCancellationToken? token) {
    if (token?.isCancelled ?? false) {
      throw const StatementImportCancelledException();
    }
  }

  static int _countNonEmptyLines(String text) {
    var count = 0;
    for (final line in text.split('\n')) {
      if (line.trim().isNotEmpty) count++;
    }
    return count;
  }

  static bool _hasLowPdfRecall(
    ParsedStatementResult? parsed, {
    required int pageCount,
    required int txEstimate,
  }) {
    if (parsed == null || parsed.transactions.isEmpty) return true;
    final count = parsed.transactions.length;
    if (txEstimate >= 3 && count < (txEstimate * 0.65).floor()) {
      return true;
    }
    // On multi-page statements (4+ pages), fewer than 1 transaction per page
    // strongly indicates a partial extraction or dropped continuation pages.
    if (pageCount >= 4 && count < pageCount) {
      return true;
    }
    return false;
  }

  static ParsedStatementResult _parsePdfTextWithNormalizationFallback(
    String text, {
    required String fileName,
  }) {
    final rawParsed = parsePdfExtractedText(text, fileName: fileName);
    final normalized = normalizeOcrStatementText(text);
    if (normalized == text) return rawParsed;
    final normParsed = parsePdfExtractedText(normalized, fileName: fileName);
    return normParsed.transactions.length > rawParsed.transactions.length
        ? normParsed
        : rawParsed;
  }

  static int _estimateTransactionsInPageText(String text) {
    var count = 0;
    for (final raw in text.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty || _isPdfNoiseLine(line)) continue;
      if (_startsWithDateToken(line) != null) count++;
    }
    return count;
  }

  /// Async PDF parser that yields smoothly between pages, reports live
  /// progress via [onProgress], supports safe cancellation via [cancelToken],
  /// and runs per-page [ocrPageFallback] (or legacy [ocrFallback]) when a PDF
  /// contains no selectable transactions.
  static Future<ParsedStatementResult> parsePdfBytesWithOcrFallback(
    Uint8List bytes, {
    String fileName = 'statement.pdf',
    Future<String?> Function(Uint8List pdfBytes)? ocrFallback,
    Future<int?> Function(Uint8List pdfBytes)? getPdfPageCount,
    Future<String?> Function(Uint8List pdfBytes, int pageIndex)?
    ocrPageFallback,
    StatementImportProgressCallback? onProgress,
    StatementImportCancellationToken? cancelToken,
    bool isWeb = kIsWeb,
  }) async {
    _validateFileSize(bytes.length);
    _throwIfCancelled(cancelToken);

    onProgress?.call(
      const StatementImportProgress(
        stage: StatementImportStage.readingFile,
        progress: 0.05,
      ),
    );
    await Future<void>.delayed(Duration.zero);
    _throwIfCancelled(cancelToken);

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

    int pageCount = 0;
    int linesFound = 0;
    int txEstimate = 0;
    int effectiveTxEstimate = 0;
    String visualText = '';
    String layoutText = '';
    String flowText = '';
    ParsedStatementResult? lowRecallSelectableFallback;

    try {
      pageCount = document.pages.count;
      if (pageCount > maxPdfPages) {
        throw ArgumentError('PDF statements must contain 500 pages or fewer.');
      }
      final extractor = PdfTextExtractor(document);
      final visualBuffer = StringBuffer();
      _PdfTableColumns? activeColumns;
      final structuredRows = <List<String>>[];
      var hasStructuredHeader = false;

      for (var p = 0; p < pageCount; p++) {
        _throwIfCancelled(cancelToken);
        final pageResult = _extractStructuredPdfPage(
          extractor,
          p,
          inheritedColumns: activeColumns,
          previousDataRow:
              hasStructuredHeader && structuredRows.length > 1
                  ? structuredRows.last
                  : null,
        );
        activeColumns = pageResult.columns ?? activeColumns;
        if (pageResult.rows.isNotEmpty) {
          if (!hasStructuredHeader) {
            structuredRows.addAll(pageResult.rows);
            hasStructuredHeader = true;
          } else {
            final startIdx =
                activeColumns != null &&
                    pageResult.rows.first.join('|') ==
                        activeColumns.headerRow.join('|')
                ? 1
                : 0;
            structuredRows.addAll(pageResult.rows.skip(startIdx));
          }
        }
        final pageText = pageResult.flatText;
        if (pageText.isNotEmpty) {
          visualBuffer.write(pageText);
          linesFound += _countNonEmptyLines(pageText);
          txEstimate += _estimateTransactionsInPageText(pageText);
        }
        final frac = pageCount > 0 ? (p + 1) / pageCount : 1.0;
        onProgress?.call(
          StatementImportProgress(
            stage: StatementImportStage.checkingText,
            progress: 0.08 + 0.22 * frac,
            currentPage: p + 1,
            totalPages: pageCount,
            linesFound: linesFound,
            transactionsFound: txEstimate,
          ),
        );
        await Future<void>.delayed(Duration.zero);
      }
      visualText = visualBuffer.toString();

      ParsedStatementResult? structuredParsed;
      if (hasStructuredHeader && structuredRows.length > 1) {
        _throwIfCancelled(cancelToken);
        onProgress?.call(
          StatementImportProgress(
            stage: StatementImportStage.parsingTransactions,
            progress: 0.55,
            currentPage: pageCount,
            totalPages: pageCount,
            linesFound: linesFound,
            transactionsFound: txEstimate,
          ),
        );
        await Future<void>.delayed(Duration.zero);
        final candidate = _parseTabularRows(
          structuredRows,
          fileName: fileName,
          fileType: 'pdf',
        );
        if (candidate.transactions.isNotEmpty) {
          structuredParsed = candidate;
        }
      }

      ParsedStatementResult? visualParsed;
      if (visualText.trim().isNotEmpty) {
        _throwIfCancelled(cancelToken);
        onProgress?.call(
          StatementImportProgress(
            stage: StatementImportStage.parsingTransactions,
            progress: 0.68,
            currentPage: pageCount,
            totalPages: pageCount,
            linesFound: linesFound,
            transactionsFound:
                structuredParsed?.transactions.length ?? txEstimate,
          ),
        );
        await Future<void>.delayed(Duration.zero);
        final candidate = parsePdfExtractedText(
          visualText,
          fileName: fileName,
        );
        if (candidate.transactions.isNotEmpty) {
          visualParsed = candidate;
        }
      }

      final bestSelectable =
          (structuredParsed != null && visualParsed != null)
          ? (visualParsed.transactions.length >
                    structuredParsed.transactions.length
                ? visualParsed
                : structuredParsed)
          : (structuredParsed ?? visualParsed);

      effectiveTxEstimate = txEstimate;
      final hasLowSelectableRecall = _hasLowPdfRecall(
        bestSelectable,
        pageCount: pageCount,
        txEstimate: effectiveTxEstimate,
      );

      if (bestSelectable != null && !hasLowSelectableRecall) {
        onProgress?.call(
          StatementImportProgress(
            stage: StatementImportStage.buildingPreview,
            progress: 0.94,
            currentPage: pageCount,
            totalPages: pageCount,
            linesFound: linesFound,
            transactionsFound: bestSelectable.transactions.length,
          ),
        );
        await Future<void>.delayed(Duration.zero);
        onProgress?.call(
          StatementImportProgress(
            stage: StatementImportStage.buildingPreview,
            progress: 1.0,
            currentPage: pageCount,
            totalPages: pageCount,
            linesFound: linesFound,
            transactionsFound: bestSelectable.transactions.length,
          ),
        );
        return bestSelectable;
      }

      ParsedStatementResult? bestFallback = bestSelectable;

      // Try OCR-style text normalization on extracted visual text before
      // running heavier extraction passes (recovers broken decimals/spaces).
      if (visualText.trim().isNotEmpty) {
        final normVisual = _parsePdfTextWithNormalizationFallback(
          visualText,
          fileName: fileName,
        );
        if (normVisual.transactions.isNotEmpty &&
            (bestFallback == null ||
                normVisual.transactions.length >
                    bestFallback.transactions.length)) {
          bestFallback = normVisual;
        }
        if (bestFallback != null &&
            !_hasLowPdfRecall(
              bestFallback,
              pageCount: pageCount,
              txEstimate: effectiveTxEstimate,
            )) {
          onProgress?.call(
            StatementImportProgress(
              stage: StatementImportStage.buildingPreview,
              progress: 1.0,
              currentPage: pageCount,
              totalPages: pageCount,
              linesFound: linesFound,
              transactionsFound: bestFallback.transactions.length,
            ),
          );
          return bestFallback;
        }
      }

      // Fallback pass 2: layout text extraction
      final layoutBuffer = StringBuffer();
      for (var p = 0; p < pageCount; p++) {
        _throwIfCancelled(cancelToken);
        final pageLayout = extractor.extractText(
          startPageIndex: p,
          endPageIndex: p,
          layoutText: true,
        );
        if (pageLayout.trim().isNotEmpty) {
          layoutBuffer.writeln(pageLayout);
        }
        if (p % 2 == 1 || p == pageCount - 1) {
          await Future<void>.delayed(Duration.zero);
        }
      }
      layoutText = layoutBuffer.toString();
      if (layoutText.trim().isNotEmpty) {
        _throwIfCancelled(cancelToken);
        effectiveTxEstimate = math.max(
          effectiveTxEstimate,
          _estimateTransactionsInPageText(layoutText),
        );
        final layoutParsed = _parsePdfTextWithNormalizationFallback(
          layoutText,
          fileName: fileName,
        );
        if (layoutParsed.transactions.isNotEmpty &&
            (bestFallback == null ||
                layoutParsed.transactions.length >
                    bestFallback.transactions.length)) {
          bestFallback = layoutParsed;
        }
        if (bestFallback != null &&
            !_hasLowPdfRecall(
              bestFallback,
              pageCount: pageCount,
              txEstimate: effectiveTxEstimate,
            )) {
          onProgress?.call(
            StatementImportProgress(
              stage: StatementImportStage.buildingPreview,
              progress: 1.0,
              currentPage: pageCount,
              totalPages: pageCount,
              linesFound: math.max(
                linesFound,
                _countNonEmptyLines(layoutText),
              ),
              transactionsFound: bestFallback.transactions.length,
            ),
          );
          return bestFallback;
        }
      }

      // Fallback pass 3: flow text extraction
      final flowBuffer = StringBuffer();
      for (var p = 0; p < pageCount; p++) {
        _throwIfCancelled(cancelToken);
        final pageFlow = extractor.extractText(
          startPageIndex: p,
          endPageIndex: p,
          layoutText: false,
        );
        if (pageFlow.trim().isNotEmpty) {
          flowBuffer.writeln(pageFlow);
        }
        if (p % 2 == 1 || p == pageCount - 1) {
          await Future<void>.delayed(Duration.zero);
        }
      }
      flowText = flowBuffer.toString();
      if (flowText.trim().isNotEmpty) {
        _throwIfCancelled(cancelToken);
        effectiveTxEstimate = math.max(
          effectiveTxEstimate,
          _estimateTransactionsInPageText(flowText),
        );
        final flowParsed = _parsePdfTextWithNormalizationFallback(
          flowText,
          fileName: fileName,
        );
        if (flowParsed.transactions.isNotEmpty &&
            (bestFallback == null ||
                flowParsed.transactions.length >
                    bestFallback.transactions.length)) {
          bestFallback = flowParsed;
        }
      }
      if (bestFallback != null) {
        final stillSeverelyUnderExtracted =
            effectiveTxEstimate >= 3 &&
            bestFallback.transactions.length <
                (effectiveTxEstimate * 0.65).floor();
        final hasOcrFallback =
            ocrPageFallback != null || ocrFallback != null;
        if (!stillSeverelyUnderExtracted || !hasOcrFallback) {
          onProgress?.call(
            StatementImportProgress(
              stage: StatementImportStage.buildingPreview,
              progress: 1.0,
              currentPage: pageCount,
              totalPages: pageCount,
              linesFound: math.max(
                linesFound,
                math.max(
                  _countNonEmptyLines(layoutText),
                  _countNonEmptyLines(flowText),
                ),
              ),
              transactionsFound: bestFallback.transactions.length,
            ),
          );
          return bestFallback;
        }
        // Keep the partial selectable result so if OCR fails or extracts
        // fewer rows, we never lose already-parsed transactions.
        lowRecallSelectableFallback = bestFallback;
      }
    } finally {
      document.dispose();
    }

    _throwIfCancelled(cancelToken);

    // No selectable transactions found — try OCR fallback if available
    // (native OCR on desktop/mobile, pdf.js + tesseract.js OCR on web).
    final maxExtractedLen = math.max(
      visualText.trim().length,
      math.max(layoutText.trim().length, flowText.trim().length),
    );
    final looksScannedOrEmpty = maxExtractedLen < 80;

    if (ocrPageFallback == null && ocrFallback == null) {
      onProgress?.call(
        StatementImportProgress(
          stage: StatementImportStage.buildingPreview,
          progress: 1.0,
          currentPage: pageCount > 0 ? pageCount : null,
          totalPages: pageCount > 0 ? pageCount : null,
          linesFound: linesFound,
          transactionsFound: 0,
        ),
      );
      return ParsedStatementResult(
        fileName: fileName,
        fileType: 'pdf',
        transactions: const [],
        warnings: [
          if (isWeb && looksScannedOrEmpty)
            'This PDF appears to be scanned or image-only (no selectable text). Browser OCR could not extract transactions right now. Download a text-selectable PDF, .xlsx, .xls, or .csv statement from your bank/UPI app, or import this scanned PDF using the MyMoney desktop/mobile app.'
          else if (looksScannedOrEmpty)
            'No selectable text found in this PDF — it appears to be a scanned or image-only statement. Download a text-selectable PDF, .xlsx, .xls, or .csv statement from your bank/UPI app and try again.'
          else
            'Text was read from this PDF, but no valid date and amount transaction rows matched. Please export a .xlsx, .xls, or .csv statement from your bank/UPI app and try again.',
        ],
      );
    }

    String? ocrText;
    var ocrLinesFound = 0;
    var ocrTxEstimate = 0;

    if (ocrPageFallback != null) {
      int ocrTotalPages = pageCount > 0 ? math.min(pageCount, 120) : 0;
      if (getPdfPageCount != null) {
        int? reported;
        try {
          reported = await getPdfPageCount(bytes);
        } catch (_) {
          reported = null;
        }
        if (reported != null && reported > 0) {
          ocrTotalPages = math.min(reported, 120);
        } else if (isWeb) {
          // On web, getPdfPageCount also initializes pdf.js + tesseract.js.
          // If it returns null/0 (offline, blocked CDN/CSP, or invalid PDF),
          // abort immediately instead of running a doomed per-page OCR loop.
          ocrTotalPages = 0;
        }
      }
      if (ocrTotalPages > 0) {
        final combined = StringBuffer();
        for (var p = 0; p < ocrTotalPages; p++) {
          _throwIfCancelled(cancelToken);
          onProgress?.call(
            StatementImportProgress(
              stage: StatementImportStage.runningOcr,
              progress: 0.36 + 0.50 * (p / ocrTotalPages),
              currentPage: p + 1,
              totalPages: ocrTotalPages,
              linesFound: ocrLinesFound,
              transactionsFound: ocrTxEstimate,
            ),
          );
          await Future<void>.delayed(Duration.zero);
          _throwIfCancelled(cancelToken);

          String? pageOcr;
          try {
            pageOcr = (await ocrPageFallback(bytes, p))?.trim();
          } catch (_) {
            pageOcr = null;
          }
          _throwIfCancelled(cancelToken);
          if (pageOcr != null && pageOcr.isNotEmpty) {
            combined.writeln(pageOcr);
            ocrLinesFound += _countNonEmptyLines(pageOcr);
            ocrTxEstimate += _estimateTransactionsInPageText(pageOcr);
          }
          onProgress?.call(
            StatementImportProgress(
              stage: StatementImportStage.runningOcr,
              progress: 0.36 + 0.50 * ((p + 1) / ocrTotalPages),
              currentPage: p + 1,
              totalPages: ocrTotalPages,
              linesFound: ocrLinesFound,
              transactionsFound: ocrTxEstimate,
            ),
          );
          await Future<void>.delayed(Duration.zero);
        }
        final joined = combined.toString().trim();
        ocrText = joined.isEmpty ? null : joined;
      }
    }

    // Legacy single-shot OCR fallback if per-page OCR wasn't supplied or returned nothing.
    if (ocrText == null && ocrFallback != null) {
      _throwIfCancelled(cancelToken);
      onProgress?.call(
        StatementImportProgress(
          stage: StatementImportStage.runningOcr,
          progress: 0.50,
          totalPages: pageCount > 0 ? math.min(pageCount, 120) : null,
          linesFound: ocrLinesFound,
          transactionsFound: ocrTxEstimate,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      try {
        ocrText = (await ocrFallback(bytes))?.trim();
      } catch (_) {
        ocrText = null;
      }
      _throwIfCancelled(cancelToken);
      if (ocrText != null && ocrText.isNotEmpty) {
        ocrLinesFound = _countNonEmptyLines(ocrText);
        ocrTxEstimate = _estimateTransactionsInPageText(ocrText);
      }
    }

    if (ocrText == null || ocrText.isEmpty) {
      if (lowRecallSelectableFallback != null) {
        onProgress?.call(
          StatementImportProgress(
            stage: StatementImportStage.buildingPreview,
            progress: 1.0,
            currentPage: pageCount > 0 ? pageCount : null,
            totalPages: pageCount > 0 ? pageCount : null,
            linesFound: math.max(linesFound, ocrLinesFound),
            transactionsFound: lowRecallSelectableFallback.transactions.length,
          ),
        );
        return lowRecallSelectableFallback;
      }
      onProgress?.call(
        StatementImportProgress(
          stage: StatementImportStage.buildingPreview,
          progress: 1.0,
          currentPage: pageCount > 0 ? pageCount : null,
          totalPages: pageCount > 0 ? pageCount : null,
          linesFound: ocrLinesFound,
          transactionsFound: 0,
        ),
      );
      return ParsedStatementResult(
        fileName: fileName,
        fileType: 'pdf',
        transactions: const [],
        warnings: [
          if (isWeb && looksScannedOrEmpty)
            'This PDF appears to be scanned or image-only (no selectable text), and browser OCR could not extract readable rows (it may be offline, blocked, or low contrast). Download a text-selectable PDF, .xlsx, .xls, or .csv statement from your bank/UPI app, or import it using the MyMoney desktop/mobile app.'
          else if (isWeb)
            'Text was read from this PDF, but no valid date and amount transaction rows matched (and browser OCR could not recover rows). Please export a .xlsx, .xls, or .csv statement from your bank/UPI app and try again.'
          else
            'No selectable text found in this PDF, and OCR could not extract readable rows. Download a text-selectable PDF, .xlsx, or .csv statement from your bank/UPI app and try again.',
        ],
      );
    }

    onProgress?.call(
      StatementImportProgress(
        stage: StatementImportStage.parsingTransactions,
        progress: 0.90,
        linesFound: ocrLinesFound,
        transactionsFound: ocrTxEstimate,
      ),
    );
    await Future<void>.delayed(Duration.zero);
    _throwIfCancelled(cancelToken);

    final rawParsed = parsePdfExtractedText(ocrText, fileName: fileName);
    final normalizedOcrText = normalizeOcrStatementText(ocrText);
    final normalizedParsed = normalizedOcrText != ocrText
        ? parsePdfExtractedText(normalizedOcrText, fileName: fileName)
        : rawParsed;
    final ocrParsed =
        normalizedParsed.transactions.length > rawParsed.transactions.length
        ? normalizedParsed
        : rawParsed;
    final bestResult =
        lowRecallSelectableFallback != null &&
            lowRecallSelectableFallback.transactions.length >=
                ocrParsed.transactions.length
        ? lowRecallSelectableFallback
        : ocrParsed;
    onProgress?.call(
      StatementImportProgress(
        stage: StatementImportStage.buildingPreview,
        progress: 0.94,
        linesFound: ocrLinesFound,
        transactionsFound: bestResult.transactions.length,
      ),
    );
    await Future<void>.delayed(Duration.zero);
    onProgress?.call(
      StatementImportProgress(
        stage: StatementImportStage.buildingPreview,
        progress: 1.0,
        linesFound: ocrLinesFound,
        transactionsFound: bestResult.transactions.length,
      ),
    );
    if (bestResult.transactions.isNotEmpty) return bestResult;

    return ParsedStatementResult(
      fileName: fileName,
      fileType: 'pdf',
      transactions: const [],
      warnings: const [
        'OCR read text from this scanned PDF, but no valid transaction rows were recognized. For best accuracy, export a text-selectable PDF, .xlsx, or .csv statement from your bank/UPI app.',
      ],
    );
  }

  static List<({double left, double right, String text})> _splitHeaderTokens(
    List<TextLine> bandLines,
  ) {
    final keywordPattern = RegExp(
      r'(?:txn\s*date|transaction\s*date|posting\s*date|value\s*(?:date|dt\.?)|date|narration|particulars?|description|remarks?|details?|chq\.?(?:/ref\.?\s*no\.?)?|cheque(?:\s*no\.?)?|ref(?:\s*no\.?)?|utr|dr/cr|cr/dr|txn\s*type|type|withdrawal(?:\s*amt\.?)?(?:\s*\(dr\))?|debit(?:\s*amt\.?)?(?:\s*\(dr\))?|paid\s*out|money\s*out|outflow|deposit(?:\s*amt\.?)?(?:\s*\(cr\))?|credit(?:\s*amt\.?)?(?:\s*\(cr\))?|paid\s*in|money\s*in|inflow|closing\s*bal(?:ance)?|running\s*bal(?:ance)?|balance|bal\.?|amount|amt\.?|\bdr\b|\bcr\b)',
      caseSensitive: false,
    );
    final tokens = <({double left, double right, String text})>[];
    for (final line in bandLines) {
      final raw = line.text.trim();
      if (raw.isEmpty) continue;
      final totalLen = raw.length;
      final width = line.bounds.right - line.bounds.left;
      final wideParts = raw
          .split(RegExp(r'\s{2,}'))
          .where((p) => p.isNotEmpty)
          .toList();
      final partsToProcess = wideParts.length > 1 ? wideParts : [raw];
      var cursor = 0;
      for (final part in partsToProcess) {
        final partIdx = raw.indexOf(part, cursor);
        if (partIdx < 0) continue;
        cursor = partIdx + part.length;
        final matches = keywordPattern.allMatches(part).toList();
        // If a single header chunk contains 2+ distinct column keywords
        // separated by only 1 space (e.g. "Debit Credit Balance"), split them
        // proportionally by character offset.
        if (matches.length >= 2) {
          for (final m in matches) {
            final absStart = partIdx + m.start;
            final absEnd = partIdx + m.end;
            final left = line.bounds.left + (absStart / totalLen) * width;
            final right = line.bounds.left + (absEnd / totalLen) * width;
            tokens.add((
              left: left,
              right: right,
              text: m.group(0)!.trim().toLowerCase(),
            ));
          }
        } else {
          final left = line.bounds.left + (partIdx / totalLen) * width;
          final right =
              line.bounds.left + ((partIdx + part.length) / totalLen) * width;
          tokens.add((
            left: left,
            right: right,
            text: part.toLowerCase(),
          ));
        }
      }
    }
    return tokens;
  }

  static _PdfTableColumns? _detectPdfColumnsFromBand(
    List<TextLine> bandLines, {
    List<TextLine>? precedingBandLines,
  }) {
    final combinedLines = [
      ...?precedingBandLines,
      ...bandLines,
    ];
    final lowerWords = combinedLines
        .map((l) => l.text.trim().toLowerCase())
        .join(' ');
    final hasDate = RegExp(r'\b(date|dt|txn dt)\b').hasMatch(lowerWords);
    final hasMoney = RegExp(
      r'\b(withdrawal|withdrawals|debit|debits|dr|paid out|money out|outflow|deposit|deposits|credit|credits|cr|paid in|money in|inflow|amount)\b',
    ).hasMatch(lowerWords);
    if (!hasDate || !hasMoney) return null;

    final headerTokens = _splitHeaderTokens(combinedLines);
    if (headerTokens.length < 3) return null;

    ({double left, double right, double centerX})? boundsFor(
      bool Function(String t) predicate,
    ) {
      for (final tok in headerTokens) {
        if (predicate(tok.text)) {
          return (
            left: tok.left,
            right: tok.right,
            centerX: (tok.left + tok.right) / 2.0,
          );
        }
      }
      return null;
    }

    final dateB = boundsFor(
      (t) =>
          t == 'date' ||
          t.contains('txn date') ||
          t.contains('transaction date') ||
          t.contains('posting date') ||
          (t.contains('date') && !t.contains('value')),
    );
    final valueDateB = boundsFor(
      (t) =>
          t.contains('value date') ||
          t.contains('value dt') ||
          t == 'val dt' ||
          t == 'val date',
    );
    final debitB = boundsFor(
      (t) =>
          !t.contains('dr/cr') &&
          !t.contains('cr/dr') &&
          (t.contains('withdrawal') ||
              t.contains('debit') ||
              t == 'dr' ||
              t.contains('dr amt') ||
              t.contains('paid out') ||
              t.contains('money out') ||
              t.contains('outflow')),
    );
    final creditB = boundsFor(
      (t) =>
          !t.contains('dr/cr') &&
          !t.contains('cr/dr') &&
          (t.contains('deposit') ||
              t.contains('credit') ||
              t == 'cr' ||
              t.contains('cr amt') ||
              t.contains('paid in') ||
              t.contains('money in') ||
              t.contains('inflow')),
    );
    final typeB = boundsFor(
      (t) =>
          t == 'type' ||
          t.contains('dr/cr') ||
          t.contains('cr/dr') ||
          t.contains('txn type'),
    );
    final balanceB = boundsFor(
      (t) => t.contains('closing bal') || t.contains('balance') || t == 'bal',
    );
    final descB = boundsFor(
      (t) =>
          t.contains('narration') ||
          t.contains('particular') ||
          t.contains('description') ||
          t.contains('remark') ||
          t.contains('detail'),
    );
    final refB = boundsFor(
      (t) =>
          t.contains('chq') ||
          t.contains('cheque') ||
          t.contains('ref') ||
          t.contains('utr'),
    );
    final amountB = (debitB == null && creditB == null)
        ? boundsFor((t) => t.contains('amount') || t == 'amt')
        : null;

    if (dateB == null) return null;
    if (debitB == null && creditB == null && amountB == null) return null;

    final cols = <({String key, double left, double right, double centerX})>[
      (key: 'date', left: dateB.left, right: dateB.right, centerX: dateB.centerX),
      if (descB != null)
        (key: 'desc', left: descB.left, right: descB.right, centerX: descB.centerX),
      if (refB != null)
        (key: 'ref', left: refB.left, right: refB.right, centerX: refB.centerX),
      if (valueDateB != null)
        (
          key: 'value_date',
          left: valueDateB.left,
          right: valueDateB.right,
          centerX: valueDateB.centerX,
        ),
      if (typeB != null)
        (key: 'type', left: typeB.left, right: typeB.right, centerX: typeB.centerX),
      if (debitB != null)
        (key: 'debit', left: debitB.left, right: debitB.right, centerX: debitB.centerX),
      if (creditB != null)
        (key: 'credit', left: creditB.left, right: creditB.right, centerX: creditB.centerX),
      if (amountB != null)
        (key: 'amount', left: amountB.left, right: amountB.right, centerX: amountB.centerX),
      if (balanceB != null)
        (key: 'balance', left: balanceB.left, right: balanceB.right, centerX: balanceB.centerX),
    ]..sort((a, b) => a.centerX.compareTo(b.centerX));

    // Require distinct horizontal anchors for amount/debit/credit vs balance.
    if (cols.length < 3) return null;
    return _PdfTableColumns(anchors: cols);
  }

  static ({
    List<List<String>> rows,
    _PdfTableColumns? columns,
    String flatText,
  })
  _extractStructuredPdfPage(
    PdfTextExtractor extractor,
    int pageIndex, {
    _PdfTableColumns? inheritedColumns,
    List<String>? previousDataRow,
  }) {
    final textLines = extractor.extractTextLines(
      startPageIndex: pageIndex,
      endPageIndex: pageIndex,
    );
    final nonEmpty = textLines.where((l) => l.text.trim().isNotEmpty).toList();
    if (nonEmpty.isEmpty) {
      return (rows: const [], columns: inheritedColumns, flatText: '');
    }

    final heights = nonEmpty
        .map((l) => l.bounds.height)
        .where((h) => h > 0.5 && h < 48.0)
        .toList()
      ..sort();
    final medianHeight = heights.isEmpty ? 10.0 : heights[heights.length ~/ 2];
    final bandTolerance = (medianHeight * 0.48).clamp(3.2, 8.5);

    double centerY(TextLine line) => line.bounds.top + line.bounds.height / 2.0;

    final sorted = [...nonEmpty]
      ..sort((a, b) {
        final dy = centerY(a).compareTo(centerY(b));
        return dy != 0 ? dy : a.bounds.left.compareTo(b.bounds.left);
      });

    final bands = <({double sumY, List<TextLine> lines})>[];
    for (final line in sorted) {
      final cy = centerY(line);
      if (bands.isEmpty) {
        bands.add((sumY: cy, lines: [line]));
        continue;
      }
      final last = bands.last;
      final avgY = last.sumY / last.lines.length;
      if ((cy - avgY).abs() <= bandTolerance) {
        last.lines.add(line);
        bands[bands.length - 1] = (
          sumY: last.sumY + cy,
          lines: last.lines,
        );
      } else {
        bands.add((sumY: cy, lines: [line]));
      }
    }

    final flatOut = StringBuffer();
    final structuredRows = <List<String>>[];
    var activeColumns = inheritedColumns;
    var emittedHeader = inheritedColumns != null;
    var hasDataRow = false;
    var allowContinuation = previousDataRow != null;
    List<String>? lastDataRow = previousDataRow;
    List<TextLine>? pendingHeaderLines;
    List<TextLine>? justEmittedHeaderLines;

    for (final band in bands) {
      band.lines.sort((a, b) => a.bounds.left.compareTo(b.bounds.left));
      final joinedLine = band.lines.map((e) => e.text.trim()).join(' ');
      flatOut.writeln(joinedLine);

      // Handle wrapped 2-line bank headers where line 1 already matched
      // Date/Narration/Withdrawal/Deposit and line 2 finishes "Amt." / "Balance" / "Dt".
      if (justEmittedHeaderLines != null &&
          _startsWithDateToken(joinedLine) == null &&
          RegExp(
            r'^\s*(?:amt\.?|amount|balance|bal\.?|dt\.?|date|no\.?|ref\.?|cr|dr|\(dr\)|\(cr\))(?:\s+(?:amt\.?|amount|balance|bal\.?|dt\.?|date|no\.?|ref\.?|cr|dr|\(dr\)|\(cr\)))*\s*$',
            caseSensitive: false,
          ).hasMatch(joinedLine)) {
        final mergedCols = _detectPdfColumnsFromBand(
          band.lines,
          precedingBandLines: justEmittedHeaderLines,
        );
        if (mergedCols != null &&
            mergedCols.anchors.length >= (activeColumns?.anchors.length ?? 0)) {
          activeColumns = mergedCols;
          if (structuredRows.isNotEmpty && !hasDataRow) {
            structuredRows[0] = mergedCols.headerRow;
          }
        }
        justEmittedHeaderLines = null;
        allowContinuation = false;
        continue;
      }
      justEmittedHeaderLines = null;

      final detectedCols =
          _detectPdfColumnsFromBand(band.lines) ??
          (pendingHeaderLines != null
              ? _detectPdfColumnsFromBand(
                  band.lines,
                  precedingBandLines: pendingHeaderLines,
                )
              : null);
      if (detectedCols != null) {
        final combinedHeaderLines = [...?pendingHeaderLines, ...band.lines];
        pendingHeaderLines = null;
        // Only adopt a new column header if we haven't emitted one yet or
        // its column keys match the inherited schema (avoids column index drift
        // across pages).
        if (!emittedHeader) {
          activeColumns = detectedCols;
          structuredRows.add(detectedCols.headerRow);
          emittedHeader = true;
          justEmittedHeaderLines = combinedHeaderLines;
        } else if (activeColumns != null &&
            detectedCols.headerRow.join('|') ==
                activeColumns.headerRow.join('|')) {
          activeColumns = detectedCols;
        }
        allowContinuation =
            lastDataRow != null &&
            activeColumns != null &&
            !_rowHasAnyAmount(lastDataRow, activeColumns);
        continue;
      }

      // Track potential first line of a 2-line bank table header
      // (e.g., "Txn Value Description Ref Debit Credit Balance").
      final lowerJoined = joinedLine.toLowerCase();
      if (!emittedHeader &&
          RegExp(
            r'\b(withdrawal|debit|deposit|credit|description|narration|particular)\b',
          ).hasMatch(lowerJoined) &&
          _startsWithDateToken(joinedLine) == null) {
        pendingHeaderLines = band.lines;
      } else {
        pendingHeaderLines = null;
      }

      if (activeColumns == null) continue;
      if (_isPdfSummaryOrFooterLine(joinedLine)) {
        // Still rescue any wrapped amount belonging to the active transaction
        // if a narration line mentions "A/c No." or "IFSC" without summary totals.
        final isTrueSummary = _isTrueStatementSummaryLine(joinedLine);
        final isHardSummary = isTrueSummary || _isHardPageBoundaryLine(joinedLine);
        if (allowContinuation && lastDataRow != null && !isTrueSummary) {
          final rescued = activeColumns.mapBand(band.lines);
          final descIdx = activeColumns.indexOf('desc');
          final contDesc = rescued['desc'] ?? '';
          if (!isHardSummary &&
              descIdx != null &&
              contDesc.isNotEmpty &&
              !_isPdfNoiseLine(contDesc)) {
            lastDataRow[descIdx] = '${lastDataRow[descIdx]} $contDesc'.trim();
          }
          for (final key in const ['debit', 'credit', 'amount', 'balance']) {
            final colIdx = activeColumns.indexOf(key);
            final contVal = rescued[key] ?? '';
            if (!isHardSummary &&
                colIdx != null &&
                contVal.isNotEmpty &&
                lastDataRow[colIdx].trim().isEmpty &&
                _extractTrailingAmountTokens(contVal).isNotEmpty) {
              lastDataRow[colIdx] = contVal;
            }
          }
        }
        if (isTrueSummary ||
            (isHardSummary && _rowHasAnyAmount(lastDataRow, activeColumns))) {
          allowContinuation = false;
        }
        continue;
      }
      if (_isPdfNoiseLine(joinedLine) || _isDateRangeHeaderLine(joinedLine)) {
        if (_isTrueStatementSummaryLine(joinedLine) ||
            (_isHardPageBoundaryLine(joinedLine) &&
                _rowHasAnyAmount(lastDataRow, activeColumns))) {
          allowContinuation = false;
        }
        continue;
      }

      final effectiveBandLines = band.lines
          .where((l) => !_isInlineSideMetadataCell(l.text))
          .toList();
      final mapped = activeColumns.mapBand(
        effectiveBandLines.isNotEmpty ? effectiveBandLines : band.lines,
      );
      var dateCell = mapped['date'] ?? '';
      var dateMatch = _startsWithDateToken(dateCell);
      // Rescue a valid row when slight column drift placed the row's primary
      // date inside description/value_date alongside a numeric amount cell.
      // Do NOT trigger this when the active previous row is still missing its
      // amount (let the continuation branch attach the amount + keep narration).
      final prevRowNeedsAmount =
          allowContinuation &&
          lastDataRow != null &&
          !_rowHasAnyAmount(lastDataRow, activeColumns);
      if (!prevRowNeedsAmount &&
          (dateMatch == null || _parseDate(dateMatch.dateText) == null) &&
          ((mapped['debit'] ?? '').trim().isNotEmpty ||
              (mapped['credit'] ?? '').trim().isNotEmpty ||
              (mapped['amount'] ?? '').trim().isNotEmpty)) {
        final lineDate = _startsWithDateToken(joinedLine);
        if (lineDate != null && _parseDate(lineDate.dateText) != null) {
          dateMatch = lineDate;
          mapped['date'] = lineDate.dateText;
          final descVal = (mapped['desc'] ?? '').trim();
          final descDate = _startsWithDateToken(descVal);
          if (descDate != null && descDate.dateText == lineDate.dateText) {
            mapped['desc'] = descVal.substring(descDate.endIndex).trim();
          }
        }
      }
      if (dateMatch != null && _parseDate(dateMatch.dateText) != null) {
        final row = activeColumns.toRow(mapped);
        structuredRows.add(row);
        lastDataRow = row;
        hasDataRow = true;
        allowContinuation = true;
      } else if (allowContinuation && lastDataRow != null) {
        // Stitch multi-line narration AND any wrapped empty column cells.
        final descIdx = activeColumns.indexOf('desc');
        final contDesc = mapped['desc'] ?? '';
        if (descIdx != null &&
            contDesc.isNotEmpty &&
            !_isPdfNoiseLine(contDesc)) {
          lastDataRow[descIdx] = '${lastDataRow[descIdx]} $contDesc'.trim();
        }
        for (final key in const ['ref', 'type', 'debit', 'credit', 'amount', 'balance']) {
          final colIdx = activeColumns.indexOf(key);
          final contVal = mapped[key] ?? '';
          if (colIdx != null &&
              contVal.isNotEmpty &&
              lastDataRow[colIdx].trim().isEmpty) {
            lastDataRow[colIdx] = contVal;
          }
        }
      }
    }

    // Preserve continuation pages even when they contain only 1 data row!
    final validRows = hasDataRow ? structuredRows : const <List<String>>[];
    return (
      rows: validRows,
      columns: activeColumns,
      flatText: flatOut.toString(),
    );
  }

  static ({List<List<String>> rows, _PdfTableColumns columns})?
  _extractStructuredPdfTable(PdfTextExtractor extractor, int pageCount) {
    _PdfTableColumns? activeColumns;
    final allRows = <List<String>>[];
    var hasHeader = false;
    for (var p = 0; p < pageCount; p++) {
      final page = _extractStructuredPdfPage(
        extractor,
        p,
        inheritedColumns: activeColumns,
        previousDataRow: hasHeader && allRows.length > 1 ? allRows.last : null,
      );
      activeColumns = page.columns ?? activeColumns;
      if (page.rows.isNotEmpty) {
        if (!hasHeader) {
          allRows.addAll(page.rows);
          hasHeader = true;
        } else {
          final startIdx =
              activeColumns != null &&
                  page.rows.first.join('|') == activeColumns.headerRow.join('|')
              ? 1
              : 0;
          allRows.addAll(page.rows.skip(startIdx));
        }
      }
    }
    if (activeColumns == null || !hasHeader || allRows.length <= 1) return null;
    return (rows: allRows, columns: activeColumns);
  }

  static String _extractVisualRowsForPage(
    PdfTextExtractor extractor,
    int pageIndex,
  ) {
    final textLines = extractor.extractTextLines(
      startPageIndex: pageIndex,
      endPageIndex: pageIndex,
    );
    final nonEmpty = textLines.where((l) => l.text.trim().isNotEmpty).toList();
    if (nonEmpty.isEmpty) return '';

    // Estimate median line height on this page so tight tables don't merge
    // adjacent rows and slightly offset bold/currency text stays on its row.
    final heights = nonEmpty
        .map((l) => l.bounds.height)
        .where((h) => h > 0.5 && h < 48.0)
        .toList()
      ..sort();
    final medianHeight = heights.isEmpty ? 10.0 : heights[heights.length ~/ 2];
    final bandTolerance = (medianHeight * 0.48).clamp(3.2, 8.5);

    double centerY(TextLine line) => line.bounds.top + line.bounds.height / 2.0;

    final sorted = [...nonEmpty]
      ..sort((a, b) {
        final dy = centerY(a).compareTo(centerY(b));
        return dy != 0 ? dy : a.bounds.left.compareTo(b.bounds.left);
      });

    final bands = <({double sumY, List<TextLine> lines})>[];
    for (final line in sorted) {
      final cy = centerY(line);
      if (bands.isEmpty) {
        bands.add((sumY: cy, lines: [line]));
        continue;
      }
      final last = bands.last;
      final avgY = last.sumY / last.lines.length;
      if ((cy - avgY).abs() <= bandTolerance) {
        last.lines.add(line);
        bands[bands.length - 1] = (
          sumY: last.sumY + cy,
          lines: last.lines,
        );
      } else {
        bands.add((sumY: cy, lines: [line]));
      }
    }
    final out = StringBuffer();
    for (final band in bands) {
      band.lines.sort((a, b) => a.bounds.left.compareTo(b.bounds.left));
      out.writeln(band.lines.map((e) => e.text.trim()).join(' '));
    }
    return out.toString();
  }

  static String _extractVisualRows(PdfTextExtractor extractor, int pageCount) {
    final out = StringBuffer();
    for (var p = 0; p < pageCount; p++) {
      final pageText = _extractVisualRowsForPage(extractor, p);
      if (pageText.isNotEmpty) out.write(pageText);
    }
    return out.toString();
  }

  /// Normalizes common Tesseract/OCR artifacts on scanned bank statement lines
  /// without fabricating values or altering normal merchant narrations:
  /// - Replaces Unicode bar/dash OCR glyphs with ASCII equivalents.
  /// - Repairs OCR digit lookalikes (`O`/`o`->`0`, `I`/`l`/`|`->`1`, `S`/`s`->`5`,
  ///   `B`->`8`) strictly inside leading date tokens and numeric amount tokens.
  /// - Rejoins broken spaces inside decimals/thousands (`450 . 00`, `1 ,250.00`).
  /// - Normalizes comma decimals (`450,00`, `1,250,50`) to dot decimals.
  static String normalizeOcrStatementText(String rawText) {
    if (rawText.trim().isEmpty) return rawText;

    String fixDigits(String token) => token
        .replaceAll('O', '0')
        .replaceAll('o', '0')
        .replaceAll('I', '1')
        .replaceAll('l', '1')
        .replaceAll('|', '1')
        .replaceAll('S', '5')
        .replaceAll('s', '5')
        .replaceAll('B', '8')
        .replaceAll('Z', '2')
        .replaceAll('z', '2');

    String fixDateDigits(String token) => fixDigits(token)
        .replaceAll('D', '0')
        .replaceAll('Q', '0')
        .replaceAll('i', '1')
        .replaceAll('!', '1')
        .replaceAll(']', '1')
        .replaceAll('G', '6');

    final leadingBorder = RegExp(
      r'^[|\[\]{}•·~_!\x27"`<>«»°¬©®:;]+(?=\s|$|[0-9])',
    );
    final dividerOnlyLine = RegExp(r'^[\s|\-_=*~•·.,:;\\/+\[\]()]+$');
    final leadingSerial = RegExp(r'^(?:\[\d{1,4}\]|\d{1,4}[.)]?)\s+');
    final noisyNumericDate = RegExp(
      r'^([0-9OoIl|SsBDQZi!\]zG]{1,2}\s*[/.\-|\\]\s*[0-9OoIl|SsBDQZi!\]zG]{1,2}\s*[/.\-|\\]\s*[0-9OoIl|SsBDQZi!\]zG]{2,4})(?=$|\s|[^\w])',
    );
    final missingSecondSlashDate = RegExp(
      r'^([0-3OoDQ][0-9OoIl|SsBDQZi!\]zG]?)\s*[/.\-|\\]\s*([0-1OoDQ][0-9OoIl|SsBDQZi!\]zG])((?:19|20)[0-9OoIl|SsBDQZi!\]zG]{2}|[0-9OoIl|SsBDQZi!\]zG]{2})(?=$|\s)',
    );
    final missingFirstSlashDate = RegExp(
      r'^([0-3OoDQ][0-9OoIl|SsBDQZi!\]zG])([0-1OoDQ][0-9OoIl|SsBDQZi!\]zG])\s*[/.\-|\\]\s*((?:19|20)[0-9OoIl|SsBDQZi!\]zG]{2}|[0-9OoIl|SsBDQZi!\]zG]{2})(?=$|\s)',
    );
    final spaceSeparatedDate = RegExp(
      r'^([0-3OoDQ][0-9OoIl|SsBDQZi!\]zG]?)\s+([0-1OoDQ][0-9OoIl|SsBDQZi!\]zG])\s+((?:19|20)[0-9OoIl|SsBDQZi!\]zG]{2}|[0-9OoIl|SsBDQZi!\]zG]{2})(?=\s+[A-Za-z0-9|(])',
    );
    final smashedNumericDate = RegExp(
      r'^([0-3OoDQ][0-9OoIl|SsBDQZi!\]zG])[1lI|\\/]([0-1OoDQ][0-9OoIl|SsBDQZi!\]zG])[1lI|\\/]((?:19|20)?[0-9OoIl|SsBDQZi!\]zG]{2})(?=$|\s|\|)',
    );
    // Single missing slash combined with the other slash OCR'd as `1`/`l`/`I`/`|`
    // (e.g. `3006126` -> `30/06/26` or `3010626` -> `30/06/26`).
    final missingFirstSlashSecondLookalikeDate = RegExp(
      r'^([0-3][0-9])([0-1][0-9])[1lI|]((?:19|20)?[0-9]{2})(?=$|\s|\|)',
    );
    final firstLookalikeMissingSecondSlashDate = RegExp(
      r'^([0-3][0-9])[1lI|]([0-1][0-9])((?:19|20)?[0-9]{2})(?=$|\s|\|)',
    );
    final noisyIsoDate = RegExp(
      r'^([0-9OoIl|SsBDQZi!\]zG]{4}\s*[/.\-|\\]\s*[0-9OoIl|SsBDQZi!\]zG]{1,2}\s*[/.\-|\\]\s*[0-9OoIl|SsBDQZi!\]zG]{1,2})(?=$|\s|[^\w])',
    );
    final noisyNamedDayFirst = RegExp(
      r'^([0-9OoIl|SsBDQZi!\]zG]{1,2})(\s*[-/.,]?\s*(?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Sept|Oct|Nov|Dec)[a-z]*\s*[-/.,]?\s*)([0-9OoIl|SsBDQZi!\]zG]{2,4})(?=$|\s|[^\w])',
      caseSensitive: false,
    );
    final noisyNamedMonthFirst = RegExp(
      r'^((?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Sept|Oct|Nov|Dec)[a-z]*\s*[\s./-]+\s*)([0-9OoIl|SsBDQZi!\]zG]{1,2})([\s,./-]+\s*)([0-9OoIl|SsBDQZi!\]zG]{2,4})(?=$|\s|[^\w])',
      caseSensitive: false,
    );
    final brokenDecimalSpace = RegExp(
      r'([0-9OoIl|SsBZz]+)\s*\.\s*([0-9OoIl|SsBZz]{1,2})(?=$|[\s|\]\);,}/]|Cr|Dr|CR|DR|\(Cr\)|\(Dr\))',
    );
    final brokenCommaSpace = RegExp(
      r'([0-9OoIl|SsBZz]+)\s*,\s*([0-9OoIl|SsBZz]{2,3})(?=[.,\s]|$|\d)',
    );
    final multiSepAmount = RegExp(
      r'(?:(?<=^)|(?<=[\s|/(\[:₹]))([+-]?\d{1,3}(?:[.,]\d{2,3})+[.,]\d{2})(?=$|[\s|\]\);,}/]|Cr|Dr|CR|DR|\(Cr\)|\(Dr\))',
    );
    final ocrDecimalGlyphAmount = RegExp(
      r'(?:(?<=^)|(?<=[\s|/(\[:₹]))([+-]?(?:[0-9OoIl|SsBZz]{1,3}(?:,[0-9OoIl|SsBZz]{2,3})*|[0-9OoIl|SsBZz]+))[:;·•]([0-9OoIl|SsBZz]{2})(?!:\d{2})(?=$|[\s|\]\);,}/]|Cr|Dr|CR|DR|\(Cr\)|\(Dr\))',
    );
    final spacedCommaDecimal = RegExp(
      r'(?:(?<=^)|(?<=[\s|/(\[:₹]))([+-]?\d{1,3}(?:,\d{2,3})+)\s+(\d{2})(?=$|[\s|\]\);,}/]|Cr|Dr|CR|DR|\(Cr\)|\(Dr\))',
    );
    final spacedPlainDecimal = RegExp(
      r'(?:(?<=^)|(?<=[\s|/(\[:₹]))([+-]?\d+)\s+(\d{2})(?=\s+(?:Cr|Dr|CR|DR|\(Cr\)|\(Dr\)|\d[\d,]*\.\d{1,2})\b|\s*$)',
    );
    final noisyAmountToken = RegExp(
      r'(?:(?<=^)|(?<=[\s|/(\[:₹]))([+-]?(?:[0-9OoIl|SsBZz]{1,3}(?:,[0-9OoIl|SsBZz]{2,3})*|[0-9OoIl|SsBZz]+)[.,]([0-9OoIl|SsBZz]{1,2}))(?=$|[\s|\]\);}/]|Cr|Dr|CR|DR|\(Cr\)|\(Dr\))',
    );
    final commaDecimalAmount = RegExp(
      r'(?:(?<=^)|(?<=[\s|/(\[:₹]))([+-]?(?:\d{1,3}(?:,\d{2,3})*|\d+)),(\d{2})(?=$|[\s|\]\);}/]|Cr|Dr|CR|DR|\(Cr\)|\(Dr\))',
    );
    final spacedParenMarker = RegExp(
      r'\(\s*(Cr|Dr|CR|DR|Credit|Debit|CREDIT|DEBIT)\s*\)',
    );
    final trailingPipe = RegExp(r'[\s|\[\]{}]+$');
    // Vertical table borders touching the right edge of digits in scanned PDFs
    // often produce stray trailing non-ASCII diacritics (e.g. `18/08/26šŚ`,
    // `17/04/26Í`, `7.700.82ł`). Strip them only when attached to dates/amounts.
    final trailingDateBorderGlyph = RegExp(
      r'(\b\d{1,2}/\d{1,2}/?\d{2,4})[^\x00-\x7F]+(?=\s|$)',
    );
    final trailingAmountBorderGlyph = RegExp(
      r'(\b\d[\d,.]*\.\d{2})[^\x00-\x7F]+(?=\s|$)',
    );

    String? normalizeLeadingDate(String input) {
      final isoMatch = noisyIsoDate.firstMatch(input);
      if (isoMatch != null) {
        final fixedDate = fixDateDigits(isoMatch.group(1)!)
            .replaceAll(RegExp(r'\s*([/.\-|\\])\s*'), '-');
        if (_parseDate(fixedDate) != null) {
          return '$fixedDate${input.substring(isoMatch.end)}';
        }
      }
      final numMatch = noisyNumericDate.firstMatch(input);
      if (numMatch != null) {
        final rawDate = numMatch.group(1)!.replaceFirst(RegExp(r'\|+$'), '');
        final trailingPipes = numMatch.group(1)!.substring(rawDate.length);
        final fixedDate = fixDateDigits(rawDate)
            .replaceAll(RegExp(r'\s*([/.\-|\\])\s*'), '/');
        if (_parseDate(fixedDate) != null) {
          return '$fixedDate$trailingPipes${input.substring(numMatch.end)}';
        }
      }
      final missing2Match = missingSecondSlashDate.firstMatch(input);
      if (missing2Match != null) {
        final d = fixDateDigits(missing2Match.group(1)!);
        final m = fixDateDigits(missing2Match.group(2)!);
        final y = fixDateDigits(missing2Match.group(3)!);
        final fixedDate = '$d/$m/$y';
        final parsed = _parseDate(fixedDate);
        if (parsed != null && parsed.year >= 1995 && parsed.year <= 2035) {
          return '$fixedDate${input.substring(missing2Match.end)}';
        }
      }
      final missing1Match = missingFirstSlashDate.firstMatch(input);
      if (missing1Match != null) {
        final d = fixDateDigits(missing1Match.group(1)!);
        final m = fixDateDigits(missing1Match.group(2)!);
        final y = fixDateDigits(missing1Match.group(3)!);
        final fixedDate = '$d/$m/$y';
        final parsed = _parseDate(fixedDate);
        if (parsed != null && parsed.year >= 1995 && parsed.year <= 2035) {
          return '$fixedDate${input.substring(missing1Match.end)}';
        }
      }
      final spacedMatch = spaceSeparatedDate.firstMatch(input);
      if (spacedMatch != null) {
        final d = fixDateDigits(spacedMatch.group(1)!);
        final m = fixDateDigits(spacedMatch.group(2)!);
        final y = fixDateDigits(spacedMatch.group(3)!);
        final fixedDate = '$d/$m/$y';
        final parsed = _parseDate(fixedDate);
        if (parsed != null && parsed.year >= 1995 && parsed.year <= 2035) {
          return '$fixedDate${input.substring(spacedMatch.end)}';
        }
      }
      final smashedMatch = smashedNumericDate.firstMatch(input);
      if (smashedMatch != null) {
        final d = fixDateDigits(smashedMatch.group(1)!);
        final m = fixDateDigits(smashedMatch.group(2)!);
        final y = fixDateDigits(smashedMatch.group(3)!);
        final fixedDate = '$d/$m/$y';
        final parsed = _parseDate(fixedDate);
        if (parsed != null && parsed.year >= 1995 && parsed.year <= 2035) {
          return '$fixedDate${input.substring(smashedMatch.end)}';
        }
      }
      final oneSlashMatch =
          missingFirstSlashSecondLookalikeDate.firstMatch(input) ??
          firstLookalikeMissingSecondSlashDate.firstMatch(input);
      if (oneSlashMatch != null) {
        final d = oneSlashMatch.group(1)!;
        final m = oneSlashMatch.group(2)!;
        final y = oneSlashMatch.group(3)!;
        final dInt = int.tryParse(d) ?? 0;
        final mInt = int.tryParse(m) ?? 0;
        if (dInt >= 1 && dInt <= 31 && mInt >= 1 && mInt <= 12) {
          final fixedDate = '$d/$m/$y';
          final parsed = _parseDate(fixedDate);
          if (parsed != null && parsed.year >= 1995 && parsed.year <= 2035) {
            return '$fixedDate${input.substring(oneSlashMatch.end)}';
          }
        }
      }
      final namedDayMatch = noisyNamedDayFirst.firstMatch(input);
      if (namedDayMatch != null) {
        final fixedDay = fixDateDigits(namedDayMatch.group(1)!);
        final fixedYear = fixDateDigits(namedDayMatch.group(3)!);
        final candidate = '$fixedDay${namedDayMatch.group(2)!}$fixedYear';
        if (_parseDate(candidate) != null) {
          return '$candidate${input.substring(namedDayMatch.end)}';
        }
      }
      final namedMonthMatch = noisyNamedMonthFirst.firstMatch(input);
      if (namedMonthMatch != null) {
        final fixedDay = fixDateDigits(namedMonthMatch.group(2)!);
        final fixedYear = fixDateDigits(namedMonthMatch.group(4)!);
        final candidate =
            '${namedMonthMatch.group(1)!}$fixedDay${namedMonthMatch.group(3)!}$fixedYear';
        if (_parseDate(candidate) != null) {
          return '$candidate${input.substring(namedMonthMatch.end)}';
        }
      }
      return null;
    }

    final out = <String>[];
    for (final rawLine in rawText
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .split('\n')) {
      var line = rawLine
          .replaceAll('¦', '|')
          .replaceAll('│', '|')
          .replaceAll('—', '-')
          .replaceAll('–', '-')
          .replaceAll('’', "'")
          .replaceAll('‘', "'")
          .replaceAll('\u00A0', ' ')
          .trim();
      if (line.isEmpty) continue;

      line = line.replaceFirst(leadingBorder, '').trimLeft();
      line = line.replaceFirst(trailingPipe, '').trimRight();
      line = line.replaceAllMapped(
        trailingDateBorderGlyph,
        (m) => m.group(1)!,
      );
      line = line.replaceAllMapped(
        trailingAmountBorderGlyph,
        (m) => m.group(1)!,
      );
      if (line.isEmpty || dividerOnlyLine.hasMatch(line)) continue;

      // Repair OCR lookalike digits strictly inside leading date token
      // (including optional leading table serial number and secondary value date).
      final directDateFixed = normalizeLeadingDate(line);
      if (directDateFixed != null) {
        line = directDateFixed;
      } else {
        final serialMatch = leadingSerial.firstMatch(line);
        if (serialMatch != null) {
          final restFixed = normalizeLeadingDate(line.substring(serialMatch.end));
          if (restFixed != null) {
            line = '${line.substring(0, serialMatch.end)}$restFixed';
          }
        }
      }

      // Also normalize a secondary value date immediately following primary date.
      final primaryDate = _startsWithDateToken(line);
      if (primaryDate != null && primaryDate.endIndex < line.length) {
        final afterPrimary = line.substring(primaryDate.endIndex);
        final leadingWs = afterPrimary.length - afterPrimary.trimLeft().length;
        final trimmedAfter = afterPrimary.trimLeft();
        final valueDateFixed = normalizeLeadingDate(trimmedAfter);
        if (valueDateFixed != null) {
          line =
              '${line.substring(0, primaryDate.endIndex)}${' ' * leadingWs}$valueDateFixed';
        }
      }

      // Normalize spaced parenthesized Dr/Cr markers: `( Dr )` -> `(Dr)`.
      line = line.replaceAllMapped(
        spacedParenMarker,
        (m) => '(${m.group(1)!})',
      );

      // Rejoin broken spaces inside decimal and thousands-grouped numbers
      // only when at least one side contains a real digit.
      line = line.replaceAllMapped(brokenDecimalSpace, (m) {
        final a = m.group(1)!;
        final b = m.group(2)!;
        if (!RegExp(r'\d').hasMatch(a) && !RegExp(r'\d').hasMatch(b)) {
          return m.group(0)!;
        }
        return '$a.$b';
      });
      line = line.replaceAllMapped(brokenCommaSpace, (m) {
        final a = m.group(1)!;
        final b = m.group(2)!;
        if (!RegExp(r'\d').hasMatch(a) && !RegExp(r'\d').hasMatch(b)) {
          return m.group(0)!;
        }
        return '$a,$b';
      });

      // Normalize multi-separator numbers where a thousands comma was misread
      // as a dot (e.g. `1.24,550.00` or `1,24.550.00` -> `1,24,550.00`) BEFORE
      // noisyAmountToken / spacedPlainDecimal so `1.24` is never split out.
      line = line.replaceAllMapped(multiSepAmount, (m) {
        final rawAmt = m.group(1)!;
        final sepIdx = rawAmt.length - 3;
        final intPart = rawAmt.substring(0, sepIdx).replaceAll('.', ',');
        final fracPart = rawAmt.substring(sepIdx + 1);
        return '$intPart.$fracPart';
      });

      // Fix OCR decimal-point lookalikes (`:`, `;`, `·`, `•`) in amount tokens.
      line = line.replaceAllMapped(ocrDecimalGlyphAmount, (m) {
        final intPart = m.group(1)!;
        final fracPart = m.group(2)!;
        if (!RegExp(r'\d').hasMatch(intPart) &&
            !RegExp(r'\d').hasMatch(fracPart)) {
          return m.group(0)!;
        }
        return '${fixDigits(intPart)}.${fixDigits(fracPart)}';
      });

      // Fix OCR lookalike letters strictly inside tokens shaped like amounts
      // (must contain at least one digit and a `.d/.dd` or `,dd` suffix).
      line = line.replaceAllMapped(noisyAmountToken, (m) {
        final full = m.group(1)!;
        final hasRealDigit = RegExp(r'\d').hasMatch(full);
        if (!hasRealDigit) return m.group(0)!;
        final cleaned = fixDigits(full);
        if (RegExp(r'^[+-]?\d[\d,]*\.\d{1,2}$').hasMatch(cleaned)) {
          return cleaned;
        }
        final lastComma = cleaned.lastIndexOf(',');
        if (lastComma > 0 && cleaned.length - lastComma - 1 == 2) {
          final asDotDecimal =
              '${cleaned.substring(0, lastComma)}.${cleaned.substring(lastComma + 1)}';
          if (RegExp(r'^[+-]?\d[\d,]*\.\d{2}$').hasMatch(asDotDecimal)) {
            return asDotDecimal;
          }
        }
        return m.group(0)!;
      });

      // Rejoin decimal points dropped to a space in clear amount context
      // (e.g. `1,250 50` -> `1,250.50`, `450 00 9,550.00` -> `450.00 9,550.00`).
      line = line.replaceAllMapped(
        spacedCommaDecimal,
        (m) => '${m.group(1)!}.${m.group(2)!}',
      );
      line = line.replaceAllMapped(
        spacedPlainDecimal,
        (m) => '${m.group(1)!}.${m.group(2)!}',
      );

      // Convert European/OCR comma decimals (`450,00`, `5000,00`, `1,250,50`) to dots.
      line = line.replaceAllMapped(
        commaDecimalAmount,
        (m) => '${m.group(1)!}.${m.group(2)!}',
      );

      out.add(line);
    }
    return out.join('\n');
  }

  /// Reconciles whether [amount] moved [previousBalance] to [rowBalance] as a
  /// credit (`true`) or debit (`false`). Always checks exact tolerance (`0.05`)
  /// before fuzzy tolerance (`1.0`) and requires the winning sign to have a
  /// strictly smaller error so small credits (e.g. ₹0.50 / ₹1.00) never flip
  /// into debits.
  static bool? _reconcileBalanceDirection({
    required double? previousBalance,
    required double amount,
    required double? rowBalance,
    double maxTolerance = 1.0,
  }) {
    if (previousBalance == null || rowBalance == null) return null;
    if (!previousBalance.isFinite || !amount.isFinite || !rowBalance.isFinite) {
      return null;
    }
    final amt = amount.abs();
    final debitErr = (previousBalance - amt - rowBalance).abs();
    final creditErr = (previousBalance + amt - rowBalance).abs();
    if (debitErr <= 0.05 && debitErr < creditErr) return false;
    if (creditErr <= 0.05 && creditErr < debitErr) return true;
    if (maxTolerance > 0.05) {
      if (debitErr <= maxTolerance && debitErr < creditErr) return false;
      if (creditErr <= maxTolerance && creditErr < debitErr) return true;
    }
    return null;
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

    final expandedLines = <String>[];
    for (final line in lines) {
      expandedLines.addAll(_splitInlineDateRecords(line));
    }

    final records = <String>[];
    final current = StringBuffer();
    double? seededOpeningBalance;
    for (final line in expandedLines) {
      // Seed previousBalance from an explicit opening balance line before
      // skipping noise/footer lines.
      if (seededOpeningBalance == null &&
          records.isEmpty &&
          RegExp(
            r'\b(opening\s+bal(?:ance)?|balance\s+b/f|bal\s+b/f|brought\s+forward)\b',
            caseSensitive: false,
          ).hasMatch(line)) {
        final obTokens = _extractTrailingAmountTokens(line);
        if (obTokens.isNotEmpty) {
          final obVal = obTokens.last.value;
          if (obVal.isFinite && obVal >= 0 && obVal < 1e9) {
            seededOpeningBalance = obVal;
          }
        }
        continue;
      }
      if (_isPdfNoiseLine(line) ||
          _isPdfSummaryOrFooterLine(line) ||
          _isDateRangeHeaderLine(line)) {
        // Always flush on true summary/footer terminators so summary totals can
        // never attach to the last transaction. On repeated page headers (e.g.,
        // "HDFC BANK LTD.", "Page No .: 2"), only flush when the active record
        // already has an amount token so transactions split across a page break
        // or mentioning a bank name on line 2 keep waiting for their amount line.
        final isTrueSummary = _isTrueStatementSummaryLine(line);
        final isPageHeader = _isHardPageBoundaryLine(line) ||
            _isDateRangeHeaderLine(line);
        if (current.isNotEmpty &&
            (isTrueSummary ||
                (isPageHeader &&
                    _extractTrailingAmountTokens(current.toString())
                        .isNotEmpty))) {
          records.add(current.toString().trim());
          current.clear();
        }
        continue;
      }
      final lineDate = _startsWithDateToken(line);
      if (lineDate != null) {
        final parsedLineDate = _parseDate(lineDate.dateText);
        final restAfterLineDate = line.substring(lineDate.endIndex).trim();
        final restCleanedForAmt = restAfterLineDate
            .replaceFirst(RegExp(r'^[|\s]+'), '')
            .replaceFirst(RegExp(r'^[A-Z0-9]{8,20}\s+', caseSensitive: false), '');
        final restStartsWithAmount =
            _extractTrailingAmountTokens(restAfterLineDate).isNotEmpty &&
            RegExp(
              r'^[+-]?\s*(?:₹|INR|Rs\.?)\s*\d|^[+-]?\s*\d{1,3}(?:[.,]\d{2,3})*[.,]\d{1,2}(?:\s|$|\(?Cr\)?|\(?Dr\)?)|^[+-]?\s*\d+[.,]\d{1,2}(?:\s|$|\(?Cr\)?|\(?Dr\)?)',
              caseSensitive: false,
            ).hasMatch(restCleanedForAmt);
        final restAmtTokens = restStartsWithAmount
            ? _extractTrailingAmountTokens(restAfterLineDate)
            : const <({double value, int startIndex, bool? explicitCredit})>[];
        final restIsPureAmountPair =
            restAmtTokens.length >= 2 &&
            !RegExp(r'[A-Za-z]{3,}').hasMatch(
              restCleanedForAmt.replaceAll(
                RegExp(r'\b(?:INR|Rs\.?|CREDIT|DEBIT|Cr|Dr)\b',
                    caseSensitive: false),
                '',
              ),
            );

        // Guard against consecutive rows sharing grouped date/amount/balance
        // lines (e.g. narration lines emitted first, then Value Dt + amount
        // lines emitted right after):
        //   01/04/25 UPI-SWIGGY-ORDER1
        //   02/04/25 UPI-ZOMATO-ORDER2
        //   01/04/25 450.00 9,550.00
        //   02/04/25 320.00 9,230.00
        // Match the oldest unmatched pending record in `records` with the exact
        // same date before falling back to the active `current` record.
        if (restStartsWithAmount && parsedLineDate != null) {
          final currentText = current.toString();
          final currentAmtTokens = current.isNotEmpty
              ? _extractTrailingAmountTokens(currentText)
              : const <({double value, int startIndex, bool? explicitCredit})>[];
          final currentDate =
              current.isNotEmpty ? _startsWithDateToken(currentText) : null;
          final parsedCurrDate =
              currentDate != null ? _parseDate(currentDate.dateText) : null;
          final dayDiff = parsedCurrDate != null
              ? parsedLineDate.difference(parsedCurrDate).inDays
              : -999;

          bool sameDay(DateTime a, DateTime b) =>
              a.year == b.year && a.month == b.month && a.day == b.day;

          // Priority 1: match the oldest unmatched 0-token pending record in
          // `records` with the exact same date so a complete/1-token earlier
          // row can NEVER steal a pure amount+balance pair from a truly
          // pending narration-only row.
          var matchedEarlier = false;
          final scanStart = math.max(0, records.length - 100);
          for (var rIdx = scanStart; rIdx < records.length; rIdx++) {
            final pending = records[rIdx];
            final pendingTokens = _extractTrailingAmountTokens(pending);
            if (pendingTokens.isNotEmpty) continue;
            final pendingDateTok = _startsWithDateToken(pending);
            final pendingDt = pendingDateTok != null
                ? _parseDate(pendingDateTok.dateText)
                : null;
            if (pendingDt != null && sameDay(pendingDt, parsedLineDate)) {
              records[rIdx] = '$pending $restAfterLineDate'.trim();
              matchedEarlier = true;
              break;
            }
          }
          if (matchedEarlier) {
            continue;
          }

          // Priority 2: if the active `current` record has no amount tokens
          // yet and this line is its wrapped Value Dt + amount line (within
          // -3..+5 days), attach it to `current`.
          if (current.isNotEmpty &&
              currentAmtTokens.isEmpty &&
              dayDiff >= -3 &&
              dayDiff <= 5) {
            current.write(' $restAfterLineDate');
            continue;
          }

          // Priority 3: only for a pure amount+balance pair with NO 0-token
          // match, handle wrapped narrations containing a single embedded
          // decimal (e.g. "ORDER 12.50" or "2.50 KG") without explicit Cr/Dr.
          // Scan only the contiguous same-date tail in `records` before
          // falling back to `current` so an older 1-token row separated by
          // complete rows never steals the pair.
          if (restIsPureAmountPair) {
            var tailStart = records.length;
            for (var rIdx = records.length - 1; rIdx >= scanStart; rIdx--) {
              final pending = records[rIdx];
              final pendingDateTok = _startsWithDateToken(pending);
              final pendingDt = pendingDateTok != null
                  ? _parseDate(pendingDateTok.dateText)
                  : null;
              if (pendingDt == null || !sameDay(pendingDt, parsedLineDate)) {
                break;
              }
              final pendingTokens = _extractTrailingAmountTokens(pending);
              if (pendingTokens.length >= 2) break;
              tailStart = rIdx;
            }
            for (var rIdx = tailStart; rIdx < records.length; rIdx++) {
              final pending = records[rIdx];
              final pendingTokens = _extractTrailingAmountTokens(pending);
              if (pendingTokens.length == 1 &&
                  pendingTokens.first.explicitCredit == null) {
                records[rIdx] = '$pending $restAfterLineDate'.trim();
                matchedEarlier = true;
                break;
              }
            }
            if (matchedEarlier) {
              continue;
            }
            if (current.isNotEmpty &&
                currentAmtTokens.length == 1 &&
                currentAmtTokens.first.explicitCredit == null &&
                dayDiff >= -3 &&
                dayDiff <= 5) {
              current.write(' $restAfterLineDate');
              continue;
            }
          }
        }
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

    // Detect newest-first (reverse chronological) statements so running-balance
    // delta reconciliation always walks forward in time and never flips debits
    // into credits on PhonePe/GPay/Paytm/credit-card/Kotak PDFs.
    final recordDates = <DateTime>[];
    for (final rec in records) {
      final dm = _startsWithDateToken(rec);
      final dt = dm != null ? _parseDate(dm.dateText) : null;
      if (dt != null) recordDates.add(dt);
    }
    var ascCount = 0;
    var descCount = 0;
    for (var i = 1; i < recordDates.length; i++) {
      if (recordDates[i].isAfter(recordDates[i - 1])) {
        ascCount++;
      } else if (recordDates[i].isBefore(recordDates[i - 1])) {
        descCount++;
      }
    }
    final isReverseChronological = descCount > ascCount;
    final orderedRecords = isReverseChronological
        ? records.reversed.toList()
        : records;

    final transactions = <ParsedStatementTransaction>[];
    final warnings = <String>[];
    double? previousBalance = isReverseChronological ? null : seededOpeningBalance;

    for (var idx = 0; idx < orderedRecords.length; idx++) {
      final record = orderedRecords[idx];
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

      // Skip dated Opening/Closing balance / brought-forward rows so they are
      // never counted as income or expense (seed previousBalance if opening).
      if (RegExp(
        r'^\s*(opening\s+bal(?:ance)?|closing\s+bal(?:ance)?|balance\s+[bc]/f|bal\s+[bc]/f|brought\s+forward|carried\s+forward)\b',
        caseSensitive: false,
      ).hasMatch(remainder)) {
        final obTokens = _extractTrailingAmountTokens(remainder);
        if (obTokens.isNotEmpty &&
            RegExp(
              r'opening|b/f|brought\s+forward',
              caseSensitive: false,
            ).hasMatch(remainder)) {
          final obVal = obTokens.last.value;
          if (obVal.isFinite && obVal >= 0 && obVal < 1e9) {
            previousBalance = obVal;
          }
        }
        continue;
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
      var balanceReconciled = false;
      var hasExplicitMarker = false;

      if (amountTokens.length >= 3) {
        // Common bank PDF pattern: Withdrawal | Deposit | Balance
        // Also handles narrations that contain decimal numbers before
        // Amount | Balance (e.g., "Order 12.50 kg 450.00 9550.00").
        final tokFirst = amountTokens[amountTokens.length - 3];
        final tokSecond = amountTokens[amountTokens.length - 2];
        final tokBal = amountTokens.last;
        final first = tokFirst.value;
        final second = tokSecond.value;
        rowBalance = tokBal.value;
        if (first > 0 && second == 0) {
          // Cross-check running balance when available so reversed
          // Deposit | Withdrawal | Balance layouts are still classified accurately.
          final reconciled = _reconcileBalanceDirection(
            previousBalance: previousBalance,
            amount: first,
            rowBalance: rowBalance,
          );
          if (reconciled == true) {
            credit = first;
            isIncome = true;
            balanceReconciled = true;
          } else {
            debit = first;
            isIncome = false;
            balanceReconciled = reconciled == false;
          }
        } else if (second > 0 && first == 0) {
          final reconciled = _reconcileBalanceDirection(
            previousBalance: previousBalance,
            amount: second,
            rowBalance: rowBalance,
          );
          if (reconciled == false) {
            debit = second;
            isIncome = false;
            balanceReconciled = true;
          } else {
            credit = second;
            isIncome = true;
            balanceReconciled = reconciled == true;
          }
        } else if (previousBalance != null) {
          // Prefer whichever candidate mathematically reconciles with the
          // running balance delta: check exact match (<= 0.05) on `second`
          // then `first` before fuzzy tolerance (<= 1.0).
          // Also guard against a wrapped trailing narration fragment (e.g.
          // "... 0.01 4,802.14 GROWW PAID YOU 0.0") where `prevBal - curBal`
          // accidentally equals `0.0` within 0.05; if an earlier adjacent pair
          // reconciles strictly better against `previousBalance`, prefer it.
          double? pairMinErr(double amt, double bal) {
            final d = (previousBalance! - amt.abs() - bal).abs();
            final c = (previousBalance + amt.abs() - bal).abs();
            return math.min(d, c);
          }

          final trailingErr = pairMinErr(second, rowBalance) ?? double.infinity;
          if (amountTokens.length >= 3 && trailingErr > 0.001) {
            double bestErr = trailingErr;
            bool? bestPairDir;
            double? bestPairAmt;
            double? bestPairBal;
            for (var p = 0; p < amountTokens.length - 2; p++) {
              final candAmt = amountTokens[p].value;
              final candBal = amountTokens[p + 1].value;
              final candDir = _reconcileBalanceDirection(
                previousBalance: previousBalance,
                amount: candAmt,
                rowBalance: candBal,
                maxTolerance: 0.01,
              );
              if (candDir != null) {
                final candErr = pairMinErr(candAmt, candBal) ?? double.infinity;
                if (candErr < bestErr - 0.001) {
                  bestErr = candErr;
                  bestPairDir = candDir;
                  bestPairAmt = candAmt;
                  bestPairBal = candBal;
                }
              }
            }
            if (bestPairDir != null && bestPairAmt != null && bestPairBal != null) {
              isIncome = bestPairDir;
              rowBalance = bestPairBal;
              if (isIncome) {
                credit = bestPairAmt;
              } else {
                debit = bestPairAmt;
              }
              balanceReconciled = true;
            }
          }

          if (!balanceReconciled) {
          final secondExact = _reconcileBalanceDirection(
            previousBalance: previousBalance,
            amount: second,
            rowBalance: rowBalance,
            maxTolerance: 0.05,
          );
          final firstExact = secondExact == null
              ? _reconcileBalanceDirection(
                  previousBalance: previousBalance,
                  amount: first,
                  rowBalance: rowBalance,
                  maxTolerance: 0.05,
                )
              : null;
          final secondFuzzy = (secondExact == null && firstExact == null)
              ? _reconcileBalanceDirection(
                  previousBalance: previousBalance,
                  amount: second,
                  rowBalance: rowBalance,
                )
              : null;
          final firstFuzzy =
              (secondExact == null && firstExact == null && secondFuzzy == null)
                  ? _reconcileBalanceDirection(
                      previousBalance: previousBalance,
                      amount: first,
                      rowBalance: rowBalance,
                    )
                  : null;
          if (secondExact != null) {
            isIncome = secondExact;
            if (isIncome) {
              credit = second;
            } else {
              debit = second;
            }
            balanceReconciled = true;
          } else if (firstExact != null) {
            isIncome = firstExact;
            if (isIncome) {
              credit = first;
            } else {
              debit = first;
            }
            balanceReconciled = true;
          } else if (secondFuzzy != null) {
            isIncome = secondFuzzy;
            if (isIncome) {
              credit = second;
            } else {
              debit = second;
            }
            balanceReconciled = true;
          } else if (firstFuzzy != null) {
            isIncome = firstFuzzy;
            if (isIncome) {
              credit = first;
            } else {
              debit = first;
            }
            balanceReconciled = true;
          } else {
            // If trailing tokens include a wrapped narration fragment (e.g.,
            // "... 0.01 4,802.14 GROWW PAID YOU 0.0" or "... 9,712.00 85.34 622.02"),
            // search earlier adjacent pairs for an exact running-balance match
            // before falling back to the unverified trailing tokens.
            final trailingBal = rowBalance;
            var foundEarlierPair = false;
            for (var p = 0; p < amountTokens.length - 2; p++) {
              final candAmt = amountTokens[p].value;
              final candBal = amountTokens[p + 1].value;
              final pairDir = _reconcileBalanceDirection(
                previousBalance: previousBalance,
                amount: candAmt,
                rowBalance: candBal,
                maxTolerance: 0.05,
              );
              if (pairDir != null) {
                isIncome = pairDir;
                rowBalance = candBal;
                if (isIncome) {
                  credit = candAmt;
                } else {
                  debit = candAmt;
                }
                balanceReconciled = true;
                foundEarlierPair = true;
                break;
              }
            }
            if (!foundEarlierPair) {
              if (trailingBal < previousBalance - 0.005) {
                isIncome = false;
                debit = second > 0 ? second : first;
              } else if (trailingBal > previousBalance + 0.005) {
                isIncome = true;
                credit = second > 0 ? second : first;
              } else {
                hasExplicitMarker = tokSecond.explicitCredit != null;
                isIncome =
                    tokSecond.explicitCredit ?? _inferDirectionFromText(rawDesc);
                if (isIncome) {
                  credit = second > 0 ? second : first;
                } else {
                  debit = second > 0 ? second : first;
                }
              }
            }
          }
          }
        } else {
          // First row or no prior balance: prefer the token right before balance
          // (ignoring any Cr/Dr marker belonging to narration text when `second`
          // is populated or belonging to the balance column itself).
          final amtTokForMarker = second > 0 ? tokSecond : tokFirst;
          hasExplicitMarker = amtTokForMarker.explicitCredit != null;
          isIncome =
              amtTokForMarker.explicitCredit ?? _inferDirectionFromText(rawDesc);
          if (isIncome) {
            credit = second > 0 ? second : first;
          } else {
            debit = second > 0 ? second : first;
          }
        }
      } else if (amountTokens.length == 2) {
        // Pattern: Amount (Dr/Cr or +/-) | Running Balance
        final amtTok = amountTokens[0];
        rowBalance = amountTokens[1].value;
        final amountAbs = amtTok.value.abs();
        hasExplicitMarker = amtTok.explicitCredit != null;
        if (previousBalance != null) {
          final reconciled = _reconcileBalanceDirection(
            previousBalance: previousBalance,
            amount: amountAbs,
            rowBalance: rowBalance,
          );
          if (reconciled != null) {
            isIncome = reconciled;
            balanceReconciled = true;
          } else if (amtTok.explicitCredit != null) {
            isIncome = amtTok.explicitCredit!;
          } else if (_hasExplicitDirectionSignal(rawDesc)) {
            // Avoid flipping signs due to a stale previousBalance after a
            // missing/unparseable row when the narration explicitly says Cr/Dr.
            isIncome = _inferDirectionFromText(rawDesc);
          } else if ((rowBalance - previousBalance).abs() > 0.005) {
            isIncome = rowBalance > previousBalance;
          } else {
            isIncome = _inferDirectionFromText(rawDesc);
          }
        } else if (amtTok.explicitCredit != null) {
          isIncome = amtTok.explicitCredit!;
        } else {
          isIncome = _inferDirectionFromText(rawDesc);
        }
        if (isIncome) {
          credit = amountAbs;
        } else {
          debit = amountAbs;
        }
      } else {
        // Single amount token: Amount with optional Cr/Dr or +/- marker.
        final amtTok = amountTokens[0];
        final amountAbs = amtTok.value.abs();
        hasExplicitMarker = amtTok.explicitCredit != null;

        // Recover OCR-dropped decimal point (paise integer) when exactly one
        // decimal token is present and an immediately adjacent bare integer
        // reconciles against previousBalance to within ₹0.01:
        // - Amount dropped decimal:  "... 5351  5431.29" -> DR 53.51, bal 5431.29
        // - Balance dropped decimal: "... 24,000.00  3031654" -> CR 24000.00, bal 30316.54
        var recoveredDroppedDecimal = false;
        if (!hasExplicitMarker && previousBalance != null) {
          // `_extractTrailingAmountTokens` regex allows leading `\s*` inside
          // `startIndex`, so trim/include the full gap when finding adjacent
          // bare integer tokens (while still requiring whitespace separation).
          final rawAfterAmtStart = remainder.substring(
            math.max(0, amtTok.startIndex),
          );
          final leadingGapLen =
              rawAfterAmtStart.length - rawAfterAmtStart.trimLeft().length;
          final effectiveAmtStart = amtTok.startIndex + leadingGapLen;
          final beforeDec = remainder.substring(0, math.max(0, effectiveAmtStart));
          final prevIntMatch = RegExp(r'(?:^|\s)(\d{2,9})\s+$').firstMatch(beforeDec);
          if (prevIntMatch != null) {
            final candPaise = int.tryParse(prevIntMatch.group(1)!);
            if (candPaise != null && candPaise > 0) {
              final candAmt = candPaise / 100.0;
              final dir = _reconcileBalanceDirection(
                previousBalance: previousBalance,
                amount: candAmt,
                rowBalance: amountAbs,
                maxTolerance: 0.01,
              );
              if (dir != null) {
                isIncome = dir;
                rowBalance = amountAbs;
                if (isIncome) {
                  credit = candAmt;
                } else {
                  debit = candAmt;
                }
                balanceReconciled = true;
                recoveredDroppedDecimal = true;
                rawDesc = remainder
                    .substring(0, prevIntMatch.start)
                    .replaceAll(RegExp(r'\s+'), ' ')
                    .trim();
              }
            }
          }
          if (!recoveredDroppedDecimal) {
            final decMatch = RegExp(
              r'^[^\s]*\d[\d.,]*',
            ).firstMatch(remainder.substring(effectiveAmtStart));
            final afterDecStart =
                effectiveAmtStart + (decMatch?.end ?? 0);
            if (afterDecStart < remainder.length) {
              final afterDec = remainder.substring(afterDecStart);
              final nextIntMatch = RegExp(r'^\s+(\d{2,9})(?=$|\s|\|)').firstMatch(afterDec);
              if (nextIntMatch != null) {
                final candBalPaise = int.tryParse(nextIntMatch.group(1)!);
                if (candBalPaise != null && candBalPaise >= 0) {
                  final candBal = candBalPaise / 100.0;
                  final dir = _reconcileBalanceDirection(
                    previousBalance: previousBalance,
                    amount: amountAbs,
                    rowBalance: candBal,
                    maxTolerance: 0.01,
                  );
                  if (dir != null) {
                    isIncome = dir;
                    rowBalance = candBal;
                    if (isIncome) {
                      credit = amountAbs;
                    } else {
                      debit = amountAbs;
                    }
                    balanceReconciled = true;
                    recoveredDroppedDecimal = true;
                  }
                }
              }
            }
          }
        }

        if (!recoveredDroppedDecimal) {
          // Guard against a balance-only continuation line with no Dr/Cr marker
          // whose value merely repeats the previous running balance. Only skip
          // when description is empty or looks like a balance/account label so
          // real same-amount transactions whose balance column was clipped are
          // never dropped.
          final looksLikeBalanceOnlyDesc =
              rawDesc.isEmpty ||
              RegExp(
                r'^(?:opening|closing|running|available|balance|bal\.?|b/f|c/f|brought\s+forward|carried\s+forward|a/c\b|account\b)',
                caseSensitive: false,
              ).hasMatch(rawDesc.trim());
          if (!hasExplicitMarker &&
              looksLikeBalanceOnlyDesc &&
              previousBalance != null &&
              (amountAbs - previousBalance).abs() <= 0.01) {
            warnings.add('Skipped balance-only PDF line: $record');
            continue;
          }
          isIncome = amtTok.explicitCredit ?? _inferDirectionFromText(remainder);
          if (isIncome) {
            credit = amountAbs;
          } else {
            debit = amountAbs;
          }
        }
      }

      // Guard against obviously corrupt/implausible amounts (e.g., an account
      // number, reference ID, or concatenated running balance misread as a
      // debit/expense) when not mathematically verified against running balance.
      final resolvedIncome = isIncome ?? false;
      final candidateAmount = resolvedIncome ? (credit ?? 0) : (debit ?? 0);
      if (candidateAmount <= 0) {
        warnings.add('Skipped zero-amount row: $record');
        continue;
      }
      if (!balanceReconciled &&
          !hasExplicitMarker &&
          candidateAmount >= 100000000.0) {
        warnings.add('Skipped implausible balance/reference amount: $record');
        continue;
      }

      // Only advance previousBalance when the balance value is plausible so
      // one noisy/corrupted row cannot cascade and flip future Dr/Cr rows.
      if (rowBalance != null && rowBalance.isFinite && rowBalance < 1e10) {
        if (previousBalance == null ||
            balanceReconciled ||
            (rowBalance - previousBalance).abs() < 1e8) {
          previousBalance = rowBalance;
        }
      }

      final amount = candidateAmount;

      final cleanDesc = rawDesc.isEmpty ? 'Bank Transaction' : rawDesc;
      transactions.add(
        ParsedStatementTransaction(
          tempId: 'stmt_pdf_${idx}_${transactions.length}',
          date: parsedDate,
          title: _cleanMerchantTitle(cleanDesc),
          rawDescription: cleanDesc,
          category: inferCategory(cleanDesc, isIncome: resolvedIncome),
          amount: double.parse(amount.toStringAsFixed(2)),
          isIncome: resolvedIncome,
          suggestedMethod: inferPaymentMethod(cleanDesc),
        ),
      );
    }

    if (isReverseChronological && transactions.length > 1) {
      transactions.setAll(0, transactions.reversed.toList());
    }

    return ParsedStatementResult(
      fileName: fileName,
      fileType: 'pdf',
      transactions: transactions,
      warnings: warnings,
    );
  }

  /// Extracts explicit bank/UPI reference tokens (UTR, RRN, Ref, Txn/Order ID)
  /// so two distinct same-day/same-amount transactions with different IDs are
  /// not falsely flagged as duplicates.
  static Set<String> _extractReferenceIds(String text) {
    final ids = <String>{};
    if (text.isEmpty) return ids;
    final explicitRef = RegExp(
      r'\b(?:UTR|RRN|REF(?:\s*NO\.?)?|TXN\s*ID|TRANSACTION\s*ID|ORDER\s*ID)\s*[:#/-]?\s*([A-Z0-9]{8,24})\b',
      caseSensitive: false,
    );
    for (final m in explicitRef.allMatches(text)) {
      ids.add(m.group(1)!.toUpperCase());
    }
    // Also capture standalone 11–18 digit UTR/RRN numbers common in UPI/NEFT narrations.
    final numericRef = RegExp(r'\b\d{11,18}\b');
    for (final m in numericRef.allMatches(text)) {
      ids.add(m.group(0)!);
    }
    return ids;
  }

  /// Finds existing transactions matching both transaction type (income/expense),
  /// amount (within ₹0.01), and date (`0` = exact day match, `±1` = near match).
  /// When both records carry explicit reference/UTR IDs that do not overlap,
  /// they are treated as distinct transactions to avoid dropping valid rows.
  static List<DuplicateMatch> findPotentialDuplicates({
    required ParsedStatementTransaction candidate,
    required List<FinanceTransaction> existingTransactions,
  }) {
    final cDay = DateTime(
      candidate.date.year,
      candidate.date.month,
      candidate.date.day,
    );
    final candidateRefs = _extractReferenceIds(
      '${candidate.title} ${candidate.rawDescription}',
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
      if (dayDiff > 1) continue;

      if (candidateRefs.isNotEmpty) {
        final existingRefs = _extractReferenceIds(
          '${existing.title} ${existing.description ?? ''}',
        );
        if (existingRefs.isNotEmpty &&
            candidateRefs.intersection(existingRefs).isEmpty) {
          // Both have explicit reference/UTR numbers and none match — distinct tx.
          continue;
        }
      }
      matches.add(DuplicateMatch(existing: existing, dayDifference: dayDiff));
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

    // Detect newest-first (reverse chronological) tabular statements so
    // running-balance delta reconciliation walks forward in time.
    final dataRows = rows.sublist(headerIndex + 1);
    final tabDates = <DateTime>[];
    for (final r in dataRows) {
      if (cols.dateCol! < r.length) {
        final dt = _parseDate(r[cols.dateCol!].trim());
        if (dt != null) tabDates.add(dt);
      }
    }
    var tabAsc = 0;
    var tabDesc = 0;
    for (var i = 1; i < tabDates.length; i++) {
      if (tabDates[i].isAfter(tabDates[i - 1])) {
        tabAsc++;
      } else if (tabDates[i].isBefore(tabDates[i - 1])) {
        tabDesc++;
      }
    }
    final isTabReverseChronological = tabDesc > tabAsc;
    final orderedDataRows = isTabReverseChronological
        ? dataRows.reversed.toList()
        : dataRows;

    final transactions = <ParsedStatementTransaction>[];
    final warnings = <String>[];
    double? previousBalance;

    for (var offset = 0; offset < orderedDataRows.length; offset++) {
      final r = headerIndex + 1 + offset;
      final row = orderedDataRows[offset];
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

      final rowBalance = cols.balanceCol != null
          ? _parseAmount(cellAt(cols.balanceCol))
          : null;

      // Skip explicit non-transaction Opening/Closing Balance summary rows
      // even when they carry a valid date column value.
      if (RegExp(
        r'^\s*(opening\s+bal(?:ance)?|closing\s+bal(?:ance)?|balance\s+[bc]/f|bal\s+[bc]/f|brought\s+forward|carried\s+forward)\s*$',
        caseSensitive: false,
      ).hasMatch(desc)) {
        if (rowBalance != null &&
            rowBalance.isFinite &&
            RegExp(
              r'opening|b/f|brought\s+forward',
              caseSensitive: false,
            ).hasMatch(desc)) {
          previousBalance = rowBalance;
        }
        continue;
      }

      double? amount;
      bool? isIncome;
      var balanceReconciled = false;

      if (cols.debitCol != null || cols.creditCol != null) {
        final debitVal = _parseAmount(cellAt(cols.debitCol));
        final creditVal = _parseAmount(cellAt(cols.creditCol));
        if ((creditVal ?? 0) > 0 && (debitVal ?? 0) <= 0) {
          amount = creditVal!.abs();
          final reconciled = _reconcileBalanceDirection(
            previousBalance: previousBalance,
            amount: amount,
            rowBalance: rowBalance,
          );
          if (reconciled == false) {
            isIncome = false;
            balanceReconciled = true;
          } else {
            isIncome = true;
            balanceReconciled = reconciled == true;
          }
        } else if ((debitVal ?? 0) > 0 && (creditVal ?? 0) <= 0) {
          amount = debitVal!.abs();
          final reconciled = _reconcileBalanceDirection(
            previousBalance: previousBalance,
            amount: amount,
            rowBalance: rowBalance,
          );
          if (reconciled == true) {
            isIncome = true;
            balanceReconciled = true;
          } else {
            isIncome = false;
            balanceReconciled = reconciled == false;
          }
        } else if ((debitVal ?? 0) > 0 &&
            (creditVal ?? 0) > 0 &&
            previousBalance != null &&
            rowBalance != null) {
          // Tie-break rare dual-populated OCR/PDF rows using running balance.
          final dAmt = debitVal!.abs();
          final cAmt = creditVal!.abs();
          final debitErr = (previousBalance - dAmt - rowBalance).abs();
          final creditErr = (previousBalance + cAmt - rowBalance).abs();
          if (debitErr <= 0.05 && debitErr < creditErr) {
            amount = dAmt;
            isIncome = false;
            balanceReconciled = true;
          } else if (creditErr <= 0.05 && creditErr < debitErr) {
            amount = cAmt;
            isIncome = true;
            balanceReconciled = true;
          } else if (debitErr <= 1.0 && debitErr < creditErr) {
            amount = dAmt;
            isIncome = false;
            balanceReconciled = true;
          } else if (creditErr <= 1.0 && creditErr < debitErr) {
            amount = cAmt;
            isIncome = true;
            balanceReconciled = true;
          }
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
          isIncome = parsedAmt.isIncome;
          if (isIncome == null && previousBalance != null && rowBalance != null) {
            final reconciled = _reconcileBalanceDirection(
              previousBalance: previousBalance,
              amount: amount,
              rowBalance: rowBalance,
            );
            if (reconciled != null) {
              isIncome = reconciled;
              balanceReconciled = true;
            }
          }
          isIncome ??= _inferDirectionFromText(desc);
        }
      }

      if (rowBalance != null && rowBalance.isFinite && rowBalance < 1e10) {
        if (previousBalance == null ||
            balanceReconciled ||
            (rowBalance - previousBalance).abs() < 1e8) {
          previousBalance = rowBalance;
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

    if (isTabReverseChronological && transactions.length > 1) {
      transactions.setAll(0, transactions.reversed.toList());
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
    int? balanceCol,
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
          !h.contains('dr/cr') &&
          !h.contains('cr/dr') &&
          (h.contains('debit') ||
              h.contains('withdrawal') ||
              h == 'dr' ||
              h.contains('dr amt') ||
              h.contains('paid out')),
    );
    final creditCol = findCol(
      (h) =>
          !h.contains('dr/cr') &&
          !h.contains('cr/dr') &&
          (h.contains('credit') ||
              h.contains('deposit') ||
              h == 'cr' ||
              h.contains('cr amt') ||
              h.contains('paid in')),
    );
    final amountCol =
        findCol(
          (h) =>
              h == 'amount' ||
              h.contains('txn amount') ||
              h.contains('amount ('),
        ) ??
        findCol((h) => h.contains('amount'));
    final balanceCol = findCol(
      (h) =>
          h.contains('closing bal') ||
          h.contains('running bal') ||
          h.contains('balance') ||
          h == 'bal',
    );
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
      balanceCol: balanceCol,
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

  static String _normalizeNumericSeparators(String cleaned) {
    final lastDot = cleaned.lastIndexOf('.');
    final lastComma = cleaned.lastIndexOf(',');
    if (lastDot < 0 && lastComma < 0) return cleaned;

    // Preserve optional leading sign.
    var sign = '';
    var body = cleaned;
    if (body.startsWith('+') || body.startsWith('-')) {
      sign = body[0];
      body = body.substring(1);
    }

    final dIdx = body.lastIndexOf('.');
    final cIdx = body.lastIndexOf(',');
    if (dIdx >= 0 && cIdx >= 0) {
      // Mixed separators: whichever occurs last is the decimal point when
      // followed by 1-2 digits (handles both "1.250,50" and "1,24.550.00").
      final lastSep = math.max(dIdx, cIdx);
      final fracLen = body.length - lastSep - 1;
      if (fracLen == 1 || fracLen == 2) {
        final intPart = body.substring(0, lastSep).replaceAll(RegExp(r'[.,]'), '');
        final fracPart = body.substring(lastSep + 1);
        return '$sign$intPart.$fracPart';
      }
      return '$sign${body.replaceAll(',', '')}';
    }
    if (cIdx >= 0) {
      // Only commas present: treat trailing `,dd` as decimal point unless
      // there are multiple commas with 3 digits at the end (e.g. `1,250,000`).
      final fracLen = body.length - cIdx - 1;
      if (fracLen == 1 || fracLen == 2) {
        final intPart = body.substring(0, cIdx).replaceAll(',', '');
        final fracPart = body.substring(cIdx + 1);
        return '$sign$intPart.$fracPart';
      }
      return '$sign${body.replaceAll(',', '')}';
    }
    // Only dots present: if multiple dots exist, keep the last dot as decimal
    // when followed by 1-2 digits (e.g. `1.24.550.00` -> `124550.00`).
    final firstDot = body.indexOf('.');
    if (firstDot != dIdx) {
      final fracLen = body.length - dIdx - 1;
      if (fracLen == 1 || fracLen == 2) {
        final intPart = body.substring(0, dIdx).replaceAll('.', '');
        final fracPart = body.substring(dIdx + 1);
        return '$sign$intPart.$fracPart';
      }
      return '$sign${body.replaceAll('.', '')}';
    }
    return '$sign$body';
  }

  static double? _parseAmount(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed == '-' || trimmed == '--') return null;
    // Reject date strings (e.g., HDFC "Value Dt" "01/04/25" or "2025-04-01")
    // so stripping separators never turns a date into a bogus amount (10425).
    if (RegExp(
      r'^\d{1,2}\s*[/.\-]\s*\d{1,2}\s*[/.\-]\s*\d{2,4}$|^\d{4}\s*[/.\-]\s*\d{1,2}\s*[/.\-]\s*\d{1,2}$',
    ).hasMatch(trimmed)) {
      return null;
    }
    final negativeParens = trimmed.startsWith('(') && trimmed.endsWith(')');
    var cleaned = trimmed
        .replaceAll(RegExp(r'(?:₹|INR|Rs\.?)\s*', caseSensitive: false), '')
        .replaceAll(RegExp(r'(Dr|Cr|DEBIT|CREDIT)$', caseSensitive: false), '')
        .replaceAll(RegExp(r'[$\s()]'), '');
    // Keep only digits, sign, comma, and dot, then normalize mixed separators.
    cleaned = cleaned.replaceAll(RegExp(r'[^0-9.,+-]'), '');
    if (cleaned.isEmpty) return null;
    cleaned = _normalizeNumericSeparators(cleaned);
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
    // Normalize internal spaces around separators, ordinal suffixes, and apostrophes.
    var text = raw.trim().replaceAllMapped(
      RegExp(r'\s*([/.\-])\s*'),
      (m) => m.group(1)!,
    );
    text = text.replaceAllMapped(
      RegExp(r'\b(\d{1,2})(?:st|nd|rd|th)\b', caseSensitive: false),
      (m) => m.group(1)!,
    );
    text = text.replaceAll("'", '');
    if (text.isEmpty) return null;

    // YYYY/MM/DD or YYYY.MM.DD or YYYY-MM-DD
    final isoSlash = RegExp(
      r'^(\d{4})[/.\-](\d{1,2})[/.\-](\d{1,2})(?:\s+\d{1,2}:\d{2}(?::\d{2})?)?$',
    ).firstMatch(text);
    if (isoSlash != null) {
      final year = int.parse(isoSlash.group(1)!);
      final month = int.parse(isoSlash.group(2)!);
      final day = int.parse(isoSlash.group(3)!);
      if (year >= 1990 && year <= 2100 && month >= 1 && month <= 12 && day >= 1 && day <= 31) {
        return DateTime(year, month, day);
      }
    }

    final iso = DateTime.tryParse(text);
    if (iso != null && iso.year >= 1990 && iso.year <= 2100) {
      return DateTime(iso.year, iso.month, iso.day);
    }

    // DD/MM/YYYY, DD-MM-YYYY, DD.MM.YYYY, or DD/MM/YY
    final slashMatch = RegExp(
      r'^(\d{1,2})[/.\-](\d{1,2})[/.\-](\d{2,4})(?:\s+\d{1,2}:\d{2}(?::\d{2})?)?$',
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
      r'^(\d{1,2})[\s,/-]*([A-Za-z]{3,9})[\s,./-]*(\d{2,4})(?:\s+\d{1,2}:\d{2}(?::\d{2})?(?:\s*[APap][Mm])?)?$',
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
      r'^([A-Za-z]{3,9})[\s./-]+(\d{1,2})[\s,./-]+(\d{2,4})(?:\s+\d{1,2}:\d{2}(?::\d{2})?(?:\s*[APap][Mm])?)?$',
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

  static bool _rowHasAnyAmount(List<String>? row, _PdfTableColumns columns) {
    if (row == null) return false;
    for (final key in const ['debit', 'credit', 'amount']) {
      final idx = columns.indexOf(key);
      if (idx != null && idx < row.length && row[idx].trim().isNotEmpty) {
        return true;
      }
    }
    return false;
  }

  static bool _isTrueStatementSummaryLine(String line) {
    if (_startsWithDateToken(line) != null) return false;
    return RegExp(
      r'\b(statement\s+summary|summary\s+of\s+account|total\s+debits?|total\s+credits?|total\s+withdrawals?|total\s+deposits?|grand\s+total|sub\s*total|page\s+total|dr\s+count|cr\s+count|end\s+of\s+statement|generated\s+on|generated\s+by|printed\s+on|requesting\s+branch|contents\s+of\s+this\s+statement|computer\s+generated\s+statement|registered\s+office)\b',
      caseSensitive: false,
    ).hasMatch(line);
  }

  /// Returns true when an individual horizontal cell inside a mixed PDF band
  /// is clearly a repeating side/metadata label (GSTN/IFSC/Branch/Address/Note)
  /// rather than transaction narration or amounts.
  static bool _isInlineSideMetadataCell(String rawCell) {
    final cell = rawCell.trim();
    if (cell.isEmpty || _startsWithDateToken(cell) != null) return false;
    return RegExp(
      r'^(?:gstin|gstn|bank\s+gstin|branch\s*(?:name|address|email|phone|tel|hours|code|gstn|gstin)|address|city|state|pin\s*code|pincode|email|phone(?:\s*no\.?)?|tel(?:\s*no\.?)?|fax|ifsc|micr|swift|ckyc|customer\s+id|cust\.?\s*id|od\s+limit|currency|nomination|joint\s+holders?|account\s*(?:no|number|branch|type|status|open(?:ing)?\s*date)|page\s*(?:no\.?|[-:])?\s*\d+|note|notes|legend|toll\s*free)\s*[:.\-]',
      caseSensitive: false,
    ).hasMatch(cell);
  }

  static bool _isHardPageBoundaryLine(String line) {
    if (_startsWithDateToken(line) != null) return false;
    final l = line.toLowerCase().trim();
    if (l.isEmpty) return false;
    return RegExp(
      r'^(?:\|?\s*)?(?:hdfc\s+bank\s+(?:ltd|limited|gstin)\b|page\s*(?:no\.?\s*[:.]?\s*|[-:])?\d+\b|\d{1,3}\s*/\s*\d{1,3}\s*$|statement\s+of\s+account\b|statement\s+period\b|statement\s+summary\b|from\s*:\s*\d|to\s*:\s*\d|contents\s+of\s+this\s+statement\b|this\s+is\s+(?:a\s+computer|an\s+authenticated)\b|registered\s+office\b|generated\s+(?:on|by)\b|requesting\s+branch\b|closing\s+balance\s+includes\b|\*\*\s*(?:continue|end\s+of\s+statement)|address\s*:|branch\s*(?:name|address|email|phone|tel|hours|code|gstn|gstin)?\s*[:.\-]|gstin\s*(?:no\.?|number)?\s*[:.\-]|gstn\s*(?:no\.?|number)?\s*[:.\-]|bank\s+gstin\s*[:.\-]|account\s+(?:no|number|branch|type|status|holder|open(?:ing)?\s*date)\s*[:.]|cust(?:omer)?\s+id\s*[:.]|ckyc\s*[:.]|od\s+limit\s*[:.]|currency\s*:\s*(?:inr|usd|eur|gbp)|joint\s+holders?\s*[:.]|nomination\s*[:.]|rtgs/neft\s+ifsc\b|ifsc\s*[:.]|micr\s*[:.]|swift\s*[:.]|city\s*:|state\s*:|pin\s*(?:code)?\s*:|email\s*:|phone\s*(?:no\.?)?\s*:|tel\s*(?:no\.?)?\s*:|fax\s*:|customer\s+care\s*[:.]|toll\s+free\s*[:.]|note\s*[:.\-]|notes\s*[:.\-]|please\s+note\s*[:.\-]|legend\s*[:.\-]|abbreviations?\s*[:.\-])',
      caseSensitive: false,
    ).hasMatch(l) ||
        l.contains('we understand your world') ||
        l.contains('state account branch gstn') ||
        l.contains('gstin number details') ||
        RegExp(r'\bpage\s+\d+\s*(?:of|/)\s*\d+\b').hasMatch(l) ||
        (l.contains('date') &&
            (l.contains('narration') ||
                l.contains('particulars') ||
                l.contains('transaction details') ||
                l.contains('description') ||
                ((l.contains('debit') || l.contains('withdrawal')) &&
                    (l.contains('credit') || l.contains('deposit'))) ||
                (l.contains('balance') &&
                    (l.contains('amount') ||
                        l.contains('amt') ||
                        l.contains('debit') ||
                        l.contains('credit') ||
                        l.contains('withdrawal') ||
                        l.contains('deposit')))));
  }

  static bool _isPdfSummaryOrFooterLine(String line) {
    // Never drop an actual dated transaction row just because its narration
    // mentions a footer word.
    if (_startsWithDateToken(line) != null) return false;
    final l = line.toLowerCase().trim();
    if (l.isEmpty) return true;
    return RegExp(
      r'\b(statement\s+summary|summary\s+of\s+account|total\s+debits?|total\s+credits?|total\s+withdrawals?|total\s+deposits?|grand\s+total|sub\s*total|page\s+total|carried\s+forward|brought\s+forward|balance\s+[bc]/f|bal\s+[bc]/f|closing\s+bal(?:ance)?|opening\s+bal(?:ance)?|dr\s+count|cr\s+count|end\s+of\s+statement|generated\s+on|generated\s+by|printed\s+on|requesting\s+branch|contents\s+of\s+this\s+statement|computer\s+generated\s+statement|registered\s+office|hdfc\s+bank\s+(?:ltd|limited|gstin)|account\s+number|account\s+no\.?|a/c\s+no\.?|account\s+open(?:ing)?\s+date|statement\s+period|ifsc\s*code?|micr\s*code?|swift\s*code?|branch\s+code|branch\s+address|branch\s+email|branch\s+phone|branch\s+gstn|branch\s+gstin|customer\s+id|cust\s+id|ckyc\s*[:\-]|od\s+limit|nominee\s+registered|nomination\s*:|joint\s+holders?\s*:|gstin\s*(?:no\.?|number)?\s*[:\-]|gstn\s*(?:no\.?|number)?\s*[:\-]|bank\s+gstin|customer\s+care|toll\s+free|we\s+understand\s+your\s+world)\b',
      caseSensitive: false,
    ).hasMatch(l) ||
        RegExp(r'^totals?\s*[:\-]?\s*[\d,.\s]+$', caseSensitive: false)
            .hasMatch(l) ||
        RegExp(r'^\*\s*closing\s+balance\s+includes', caseSensitive: false)
            .hasMatch(l) ||
        RegExp(r'\bpage\s+\d+\s*(?:of|/)\s*\d+\b', caseSensitive: false)
            .hasMatch(l) ||
        RegExp(
          r'^(?:address|branch|city|state|pin\s*code|pincode|email|phone\s*no\.?|tel\s*no\.?|fax|note|notes|legend|abbreviations?|please\s+note|currency)\s*[:.\-]',
          caseSensitive: false,
        ).hasMatch(l);
  }

  static bool _isPdfNoiseLine(String line) {
    final l = line.toLowerCase().trim();
    // Never drop an actual dated transaction row just because its narration
    // mentions header/footer keywords.
    if (_startsWithDateToken(line) != null) return false;
    if (RegExp(r'^[\s|\-_=*~•·.,:;\\/+\[\]()]+$').hasMatch(l)) {
      return true;
    }
    if (l.contains('statement of account') ||
        l.contains('transaction statement for') ||
        l.contains('system generated statement') ||
        l.contains('computer generated statement') ||
        l.contains('we understand your world') ||
        l.contains('contents of this statement') ||
        l.contains('registered office address') ||
        (l.contains('hdfc bank') &&
            !l.contains('upi') &&
            !l.contains('neft') &&
            !l.contains('imps') &&
            !l.contains('rtgs') &&
            !l.contains('credit card') &&
            !l.contains('loan') &&
            !l.contains('emi')) ||
        (l.contains('date') &&
            (l.contains('narration') ||
                l.contains('particulars') ||
                l.contains('transaction details') ||
                l.contains('description') ||
                ((l.contains('debit') || l.contains('withdrawal')) &&
                    (l.contains('credit') || l.contains('deposit'))) ||
                (l.contains('balance') &&
                    (l.contains('amount') ||
                        l.contains('amt') ||
                        l.contains('debit') ||
                        l.contains('credit') ||
                        l.contains('withdrawal') ||
                        l.contains('deposit')))))) {
      return true;
    }
    return l.startsWith('page ') ||
        l.startsWith('page\t') ||
        RegExp(
          r'^\|?\s*page\s*(?:no\.?\s*[:.]?\s*|[-:])?\d+|^\d{1,3}\s*/\s*\d{1,3}\s*$',
          caseSensitive: false,
        ).hasMatch(l) ||
        l.startsWith('from :') ||
        l.startsWith('from:') ||
        l.startsWith('**continued') ||
        l.startsWith('**continue') ||
        l.startsWith('**end of statement') ||
        l.startsWith('continued on') ||
        l.contains('disclaimer') ||
        l.contains('opening balance') ||
        l.contains('closing balance');
  }

  /// Splits lines where two distinct dated transaction rows were accidentally
  /// merged onto a single line (e.g. from tight table spacing or OCR).
  /// A secondary *value date* immediately after the primary date is preserved.
  static List<String> _splitInlineDateRecords(String line) {
    final first = _startsWithDateToken(line);
    if (first == null) return [line];

    final inlineDateRe = RegExp(
      r'\s+(?=(?:\d{4}[/.\-]\d{1,2}[/.\-]\d{1,2}|\d{1,2}\s*[/.\-]\s*\d{1,2}\s*[/.\-]\s*\d{2,4}|\d{1,2}(?:st|nd|rd|th)?[\s,./-]*(?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Sept|Oct|Nov|Dec)[a-z]*[\s,./-]*\x27?\d{2,4})\b)',
      caseSensitive: false,
    );

    final parts = <String>[];
    var start = 0;
    for (final m in inlineDateRe.allMatches(line)) {
      if (m.start <= first.endIndex) continue;
      final prefix = line.substring(start, m.start).trim();
      final rest = line.substring(m.end).trimLeft();
      // Only split if the prefix (excluding its leading date so e.g.
      // "29/04/26 DEBIT CARD..." never matches "26 DEBIT" as an amount)
      // already contains at least one amount token AND the upcoming segment
      // actually starts with a valid date.
      final prefixAfterFirstDate =
          (start == 0 && first.endIndex < prefix.length)
              ? prefix.substring(first.endIndex)
              : prefix;
      if (prefixAfterFirstDate.trim().isNotEmpty &&
          _extractTrailingAmountTokens(prefixAfterFirstDate).isNotEmpty &&
          _startsWithDateToken(rest) != null) {
        final nextDate = _startsWithDateToken(rest);
        if (nextDate != null && _parseDate(nextDate.dateText) != null) {
          parts.add(prefix);
          start = m.end;
        }
      }
    }
    final tail = line.substring(start).trim();
    if (tail.isNotEmpty) parts.add(tail);
    return parts.isEmpty ? [line] : parts;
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
    // Allow optional leading bullet, pipe, dash, or table serial number
    // (e.g., "| 12/01/2026", "1 12/01/2026", "04. 12-01-2026", "[12] 12-01-2026").
    var prefixOffset = 0;
    final bulletMatch = RegExp(r'^[|•·\-–—*]+\s*').firstMatch(trimmed);
    if (bulletMatch != null) {
      prefixOffset += bulletMatch.end;
    }
    final afterBullet = trimmed.substring(prefixOffset);
    final patterns = [
      RegExp(r'^(\d{4}[/.\-]\d{1,2}[/.\-]\d{1,2})(?=$|\s|[^\d])'),
      RegExp(r'^(\d{1,2}\s*[/.\-]\s*\d{1,2}\s*[/.\-]\s*\d{2,4})(?=$|\s|[^\d])'),
      RegExp(
        r'^(\d{1,2}(?:st|nd|rd|th)?[\s,./-]*(?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Sept|Oct|Nov|Dec)[a-z]*[\s,./-]*\x27?\d{2,4})(?=$|\s|[^\d])',
        caseSensitive: false,
      ),
      RegExp(
        r'^((?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Sept|Oct|Nov|Dec)[a-z]*[\s./-]+\d{1,2}(?:st|nd|rd|th)?[\s,./-]+\x27?\d{2,4})(?=$|\s|[^\d])',
        caseSensitive: false,
      ),
    ];

    // Check directly first so a spaced date like "02 / 04 / 2026" does not have
    // its leading day stripped as a table serial number.
    for (final p in patterns) {
      final m = p.firstMatch(afterBullet);
      if (m != null) {
        return (
          dateText: m.group(1)!,
          endIndex: leadingSpaces + prefixOffset + m.end,
        );
      }
    }

    final serialMatch = RegExp(
      r'^(?:\[\d{1,4}\]|\d{1,4}[.)]?)\s+',
    ).firstMatch(afterBullet);
    if (serialMatch != null) {
      final candidate = afterBullet.substring(serialMatch.end);
      final totalOffset = leadingSpaces + prefixOffset + serialMatch.end;
      for (final p in patterns) {
        final m = p.firstMatch(candidate);
        if (m != null) {
          return (
            dateText: m.group(1)!,
            endIndex: totalOffset + m.end,
          );
        }
      }
    }
    return null;
  }

  static bool _isNonAmountContext(String line, int matchStart, String numStr) {
    final leadingWs = numStr.length - numStr.trimLeft().length;
    final trimmed = numStr.trim();
    final effectiveStart = matchStart + leadingWs;
    final effectiveEnd = math.min(line.length, effectiveStart + trimmed.length);
    // Skip fragments that are part of a date like "12.04.2026" or time "10.30 AM".
    final before = line.substring(0, effectiveStart);
    final after = line.substring(effectiveEnd);
    if (RegExp(r'^[./]\d{2,4}\b').hasMatch(after)) {
      return true;
    }
    if (RegExp(r'\b\d{1,2}[./]$').hasMatch(before)) {
      return true;
    }
    // Check whether the number carries an explicit currency symbol.
    final hasCurrency = RegExp(
      r'(?:₹|INR|Rs\.?)',
      caseSensitive: false,
    ).hasMatch(trimmed);
    if (!hasCurrency) {
      // Skip numbers embedded inside UPI IDs, emails, versions, or longer
      // alphanumeric tokens (e.g., "user12.34@okaxis", "123.4567", "v2.10").
      // Allow explicit CR/DR prefixes glued to a valid decimal amount (e.g., "CR500.00").
      if (RegExp(r'^[@A-Za-z0-9_]').hasMatch(after)) {
        return true;
      }
      if (RegExp(r'[@A-Za-z0-9_]$').hasMatch(before)) {
        final gluedDirPrefix = RegExp(
          r'(?:^|[\s|/])(?:cr|dr)$',
          caseSensitive: false,
        ).hasMatch(before);
        if (!gluedDirPrefix) {
          return true;
        }
      }
      // Skip numbers immediately preceded by account/reference/phone/ID labels.
      final windowStart = math.max(0, effectiveStart - 22);
      final prefixWindow =
          line.substring(windowStart, effectiveStart).toLowerCase();
      if (RegExp(
        r'\b(?:a/c|ac\s*no|account|utr|rrn|ref(?:\s*no)?|chq|cheque|txn\s*id|transaction\s*id|order\s*id|ifsc|micr|mob|phone|tel|card\s*no|id)\s*[:#/\-.]*\s*$',
      ).hasMatch(prefixWindow)) {
        return true;
      }
      // Reject long unformatted digit strings (e.g., account/UTR/phone numbers)
      // that have no thousands commas and 9+ integer digits.
      final digitsOnly = trimmed.replaceAll(RegExp(r'[^0-9.]'), '');
      final intPart = digitsOnly.split('.').first;
      if (!trimmed.contains(',') && intPart.length >= 9) {
        return true;
      }
    }
    return false;
  }

  static List<({double value, int startIndex, bool? explicitCredit})>
  _extractTrailingAmountTokens(String line) {
    // 1. Match currency-prefixed amounts (with or without decimals: ₹450, ₹1,250.50, INR 450, Rs. 500)
    //    OR explicit decimal amounts with dot, comma, or mixed separators
    //    (e.g. 450.00 Cr, 1,250.50, 450,00, 1.250,50, 1.24,550.00, -320.50).
    final matches = RegExp(
      r'(?:\(?(CREDIT|DEBIT|Cr|Dr)\)?\s+)?([+-]?\s*(?:₹|INR|Rs\.?)\s*\d[\d.,]*(?:[.,]\d{1,2})?|[+-]?\s*\d{1,3}(?:[.,]\d{2,3})*[.,]\d{1,2}|[+-]?\s*\d+[.,]\d{1,2})(?:\s*\(?(CREDIT|DEBIT|Cr|Dr)\)?)?',
      caseSensitive: false,
    ).allMatches(line).toList();

    final results = <({double value, int startIndex, bool? explicitCredit})>[];
    for (final m in matches) {
      final leadingMarker = m.group(1)?.toLowerCase();
      final numStr = m.group(2)!;
      final trailingMarker = m.group(3)?.toLowerCase();
      if (_isNonAmountContext(line, m.start, m.group(0)!)) continue;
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

  static bool _hasExplicitDirectionSignal(String text) {
    final lower = text.toLowerCase();
    // Do NOT treat "payment from phone" as an explicit debit signal: PhonePe
    // appends it to both incoming P2P credits and outgoing UPI debits on HDFC
    // statements, which would otherwise flip incoming credits into debits
    // whenever running balance is stale after a missed/noisy OCR row.
    return RegExp(
      r'\b(neft\s+cr|imps\s+cr|rtgs\s+cr|upi\s+cr|ft\s+cr|tpt\s+cr|ach\s+c|ecs\s+cr|by\s+transfer|by\s+clearing|by\s+clg|by\s+cash|credit\s+interest|int\.?\s*pd|rev[- ]|reversal|refund|cashback|salary|payroll|dividend|neft\s+dr|imps\s+dr|rtgs\s+dr|upi\s+dr|ach\s+d|ecs\s+dr|to\s+transfer|atw|cwdr|pos\s+debit|credit\s+card|cc\s+bill|card\s+bill|credited|debited)\b',
    ).hasMatch(lower);
  }

  static bool _inferDirectionFromText(String text) {
    final lower = text.toLowerCase();
    // Explicit bank rail direction markers first (common in HDFC narrations).
    // Guard "credit card" / "credit limit" before matching generic "credit".
    if (RegExp(
      r'\b(credit\s+card(?:\s+bill|\s+payment)?|cc\s+bill|card\s+bill|credit\s+limit|credit\s+score)\b',
    ).hasMatch(lower) &&
        !RegExp(
          r'\b(refund|reversal|cashback|credited|neft\s+cr|imps\s+cr|rtgs\s+cr)\b',
        ).hasMatch(lower)) {
      return false;
    }
    if (RegExp(
      r'\b(neft\s+cr|imps\s+cr|rtgs\s+cr|upi\s+cr|ft\s+cr|tpt\s+cr|ach\s+c|ecs\s+cr|by\s+transfer|by\s+clearing|by\s+clg|by\s+cash|credit\s+interest|int\.?\s*pd)\b',
    ).hasMatch(lower)) {
      return true;
    }
    if (RegExp(
      r'\b(neft\s+dr|imps\s+dr|rtgs\s+dr|upi\s+dr|ach\s+d|ecs\s+dr|to\s+transfer|atw|cwdr|pos\s+debit)\b',
    ).hasMatch(lower)) {
      return false;
    }
    if (RegExp(
      r'\b(credit|credited|cr|received from|refund from|refund|reversal|cashback|salary|payroll|dividend|interest|added to)\b',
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
      r'\b(blinkit|zepto|instamart|bigbasket|dmart|jiomart|grocer|grocery|supermarket|kirana|fresh|vegetables|dairy|milk|nature basket|more retail|reliance smart|ratnadeep|spencer)\b',
    ).hasMatch(d)) {
      return 'Groceries';
    }
    if (RegExp(
      r'\b(petrol|diesel|fuel|hpcl|bpcl|iocl|indianoil|indian oil|shell|cng|bunk|pump|nayara|essar|ev charg|ather|ola electric)\b',
    ).hasMatch(d)) {
      return 'Fuel';
    }
    if (RegExp(
      r'\b(swiggy|zomato|eatsure|magicpin|dunzo|cafe|coffee|starbucks|mcdonald|domino|pizza|kfc|burger|restaurant|dining|bakery|chai|tea|canteen|mess|food|barbeque|bistro|haldiram|third wave|blue tokai|ccd)\b',
    ).hasMatch(d)) {
      return 'Food';
    }
    if (RegExp(
      r'\b(netflix|spotify|prime video|hotstar|jiohotstar|sonyliv|zee5|youtube|apple music|icloud|google one|adobe|chatgpt|openai|claude|notion|figma|canva|github|subscription|membership)\b',
    ).hasMatch(d)) {
      return 'Subscriptions';
    }
    if (RegExp(
      r'\b(bookmyshow|pvr|inox|cinepolis|cinema|movie|concert|steam|playstation|xbox|epic games|gaming|district|insider)\b',
    ).hasMatch(d)) {
      return 'Entertainment';
    }
    if (RegExp(
      r'\b(uber|ola|rapido|blusmart|namma yatri|metro|dmrc|bmtc|irctc|railway|flight|indigo|vistara|air india|akasa|spicejet|makemytrip|goibibo|cleartrip|easemytrip|redbus|fastag|toll|parking|cab|hotel|oyo|airbnb|agoda)\b',
    ).hasMatch(d)) {
      return 'Travel';
    }
    if (RegExp(
      r'\b(zerodha|groww|upstox|angel|indmoney|smallcase|etmoney|kuvera|coin|sip|mutual fund|nse|bse|stock|sgb|ppf|nps|epf|fd |fixed deposit)\b',
    ).hasMatch(d)) {
      return 'Investment';
    }
    if (RegExp(
      r'\b(udemy|coursera|edx|skillshare|school|college|tuition|university|fees|exam|book|books|crossword|unacademy|byjus|physicswallah|stationery)\b',
    ).hasMatch(d)) {
      return 'Education';
    }
    if (RegExp(
      r'\b(amazon|flipkart|myntra|ajio|nykaa|meesho|mamaearth|lenskart|pepperfry|urban ladder|retail|store|mall|mart|decathlon|apple store|croma|reliance digital|vijay sales|tata cliq|ikea|zudio|westside|uniqlo|h m|zara|pantaloons|shoppers stop)\b',
    ).hasMatch(d)) {
      return 'Shopping';
    }
    if (RegExp(
      r'\b(electricity|water|gas|indane|bharatgas|hp gas|bescom|msedcl|mahavitaran|tata power|adani|bses|jio|airtel|vodafone|vi|bsnl|act fibernet|hathway|broadband|fiber|recharge|bill|rent|nobroker|cred rent|maintenance|mygate|emi|loan|insurance|lic|hdfc life|icici lombard|star health|acko)\b',
    ).hasMatch(d)) {
      return 'Bills';
    }
    if (RegExp(
      r'\b(pharma|pharmacy|apollo|medplus|pharmeasy|1mg|tata 1mg|netmeds|hospital|clinic|doctor|practo|diagnostic|thyrocare|lal path|lab|health|dental|medical|cult fit|gym)\b',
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

class _PdfTableColumns {
  final List<({String key, double left, double right, double centerX})> anchors;

  const _PdfTableColumns({required this.anchors});

  static const _numericKeys = {'debit', 'credit', 'amount', 'balance'};

  List<String> get headerRow => [
    for (final a in anchors)
      switch (a.key) {
        'date' => 'Date',
        'desc' => 'Description',
        'ref' => 'Reference',
        'value_date' => 'Value Date',
        'type' => 'Type',
        'debit' => 'Debit',
        'credit' => 'Credit',
        'amount' => 'Amount',
        'balance' => 'Balance',
        _ => a.key,
      },
  ];

  int? indexOf(String key) {
    for (var i = 0; i < anchors.length; i++) {
      if (anchors[i].key == key) return i;
    }
    return null;
  }

  String _nearestColumnKey(double left, double right, String text) {
    final trimmed = text.trim();
    final cx = (left + right) / 2.0;
    final looksDate = RegExp(
      r'^\d{1,2}\s*[/.\-]\s*\d{1,2}\s*[/.\-]\s*\d{2,4}$|^\d{4}\s*[/.\-]\s*\d{1,2}\s*[/.\-]\s*\d{1,2}$',
    ).hasMatch(trimmed);
    final looksRefNumber = RegExp(r'^\d{9,20}$').hasMatch(trimmed);
    final looksNumeric =
        !looksDate &&
        !looksRefNumber &&
        RegExp(
          r'^[+-]?\s*(?:₹|INR|Rs\.?)?\s*\d[\d.,]*(?:[.,]\d{1,2})?\s*(?:Cr|Dr)?$',
          caseSensitive: false,
        ).hasMatch(trimmed);

    var bestKey = anchors.first.key;
    var bestScore = double.infinity;

    for (final a in anchors) {
      final isNumericCol = _numericKeys.contains(a.key);
      double score;
      if (looksDate && (a.key == 'date' || a.key == 'value_date')) {
        score = math.min((left - a.left).abs(), (cx - a.centerX).abs());
      } else if (looksDate && isNumericCol) {
        score = (cx - a.centerX).abs() + 200.0;
      } else if (looksRefNumber && a.key == 'ref') {
        score = math.min((left - a.left).abs(), (cx - a.centerX).abs());
      } else if (looksRefNumber && isNumericCol) {
        score = (cx - a.centerX).abs() + 200.0;
      } else if (looksNumeric && isNumericCol) {
        // Prefer right-edge alignment or center proximity for numeric cells,
        // matching how bank PDF statements lay out Debit/Credit/Balance.
        final rightDist = (right - a.right).abs();
        final centerDist = (cx - a.centerX).abs();
        score = math.min(rightDist, centerDist);
      } else if (!looksNumeric && a.key == 'desc') {
        final leftDist = (left - a.left).abs();
        final centerDist = (cx - a.centerX).abs();
        score = math.min(leftDist, centerDist);
        // Narration spans horizontally from its left edge to the next column.
        final nextLeft = _nextAnchorLeft(a.key);
        if (nextLeft != null && left >= a.left - 8.0 && right <= nextLeft + 8.0) {
          score = math.min(score, (left - a.left).abs());
        }
      } else {
        score = (cx - a.centerX).abs();
        if (looksNumeric && a.key == 'desc') {
          // Slightly bias pure amount strings away from description column.
          score += 24.0;
        } else if (!looksNumeric && !looksDate && !looksRefNumber && isNumericCol) {
          // Keep text/narration continuations out of numeric amount columns.
          score += 80.0;
        }
      }
      if (score < bestScore) {
        bestScore = score;
        bestKey = a.key;
      }
    }
    return bestKey;
  }

  double? _nextAnchorLeft(String key) {
    for (var i = 0; i < anchors.length - 1; i++) {
      if (anchors[i].key == key) {
        return anchors[i + 1].left;
      }
    }
    return null;
  }

  static List<String> _splitMergedTableCellText(String raw) {
    final wideParts = raw
        .split(RegExp(r'\s{2,}'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (wideParts.length > 1) return wideParts;

    // Only split off a leading date token when Syncfusion merges a date cell
    // with the narration cell on a single space (e.g. "01/04/25 UPI-SWIGGY").
    // Never linearly interpolate single-space numeric pairs because proportional
    // X-offsets shift right-aligned Withdrawal cells into the Deposit column.
    final trimmed = raw.trim();
    final dateMatch = BankStatementParserService._startsWithDateToken(trimmed);
    if (dateMatch != null && dateMatch.endIndex < trimmed.length) {
      final afterDate = trimmed.substring(dateMatch.endIndex).trimLeft();
      if (afterDate.isNotEmpty) {
        return [
          trimmed.substring(0, dateMatch.endIndex).trim(),
          afterDate,
        ];
      }
    }
    return [raw];
  }

  Map<String, String> mapBand(List<TextLine> lines) {
    final map = <String, StringBuffer>{};
    for (final line in lines) {
      final raw = line.text.trim();
      if (raw.isEmpty) continue;
      // Split merged multi-column TextLines on 2+ spaces OR leading date /
      // trailing amount+balance pairs using proportional X spans.
      final parts = _splitMergedTableCellText(raw);
      if (parts.length <= 1) {
        final key = _nearestColumnKey(line.bounds.left, line.bounds.right, raw);
        final buf = map.putIfAbsent(key, StringBuffer.new);
        if (buf.isNotEmpty) buf.write(' ');
        buf.write(raw);
      } else {
        final totalLen = raw.length;
        final width = line.bounds.right - line.bounds.left;
        var cursor = 0;
        for (final part in parts) {
          final idx = raw.indexOf(part, cursor);
          if (idx < 0) continue;
          final left = line.bounds.left + (idx / totalLen) * width;
          final right =
              line.bounds.left + ((idx + part.length) / totalLen) * width;
          final key = _nearestColumnKey(left, right, part);
          final buf = map.putIfAbsent(key, StringBuffer.new);
          if (buf.isNotEmpty) buf.write(' ');
          buf.write(part);
          cursor = idx + part.length;
        }
      }
    }
    return {for (final e in map.entries) e.key: e.value.toString().trim()};
  }

  List<String> toRow(Map<String, String> mapped) => [
    for (final a in anchors) mapped[a.key] ?? '',
  ];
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
