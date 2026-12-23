import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:mymoney/repositories/coins_repository.dart';
import 'package:mymoney/services/smart_rules_engine.dart';
import 'package:path/path.dart' as p;
import 'package:syncfusion_flutter_pdf/pdf.dart';

class PickedBillAttachment {
  final String name;
  final String path;
  final Uint8List bytes;
  final bool isPdf;

  const PickedBillAttachment({
    required this.name,
    required this.path,
    required this.bytes,
    required this.isPdf,
  });
}

class BillLineItem {
  final String description;
  final double amount;
  final String suggestedCategory;

  const BillLineItem({
    required this.description,
    required this.amount,
    required this.suggestedCategory,
  });
}

class BillScanResult {
  final PickedBillAttachment attachment;
  final String merchant;
  final double amount;
  final DateTime date;
  final String category;
  final String fingerprint;
  final bool alreadyScanned;
  final String ocrEngine; // 'ML Kit' | 'PDF Text' | 'Gemini Vision'
  final List<BillLineItem> lineItems;
  final String rawText;

  const BillScanResult({
    required this.attachment,
    required this.merchant,
    required this.amount,
    required this.date,
    required this.category,
    required this.fingerprint,
    required this.alreadyScanned,
    this.ocrEngine = 'On-Device OCR',
    this.lineItems = const [],
    this.rawText = '',
  });
}

class BillScanException implements Exception {
  final String message;
  const BillScanException(this.message);

  @override
  String toString() => message;
}

/// Real Bill Scan OCR service:
/// - Extracts real text from PDFs via Syncfusion PDF Text Extractor.
/// - Invokes on-device Google ML Kit / Apple Vision OCR via `mymoney/ocr`.
/// - Supports optional Gemini Vision fallback when an API key is configured.
/// - Never invents fake merchant names or amounts from filenames when OCR fails.
class BillScanService {
  BillScanService({
    CoinsRepository? coinsRepository,
    this.geminiApiKey,
    http.Client? httpClient,
  }) : _coinsRepository = coinsRepository ?? CoinsRepository(),
       // ignore: prefer_initializing_formals
       _httpClient = httpClient;

  final CoinsRepository _coinsRepository;
  final String? geminiApiKey;
  final http.Client? _httpClient;

  static const MethodChannel _ocrChannel = MethodChannel('mymoney/ocr');
  static const int maxFileSizeBytes = 5 * 1024 * 1024; // 5 MB
  static const List<String> allowedExtensions = [
    'png',
    'jpg',
    'jpeg',
    'webp',
    'pdf',
  ];

  /// Picks a bill/receipt image or PDF across Android, iOS, macOS, and Web.
  Future<PickedBillAttachment?> pickBillAttachment({
    bool allowPdf = true,
  }) async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: allowPdf
          ? allowedExtensions
          : const ['png', 'jpg', 'jpeg', 'webp'],
    );
    if (files.isEmpty) return null;
    final file = files.first;
    final length = file.lengthSync() ?? await file.length();
    if (length == null || length <= 0 || length > maxFileSizeBytes) {
      throw ArgumentError('Choose a bill image or PDF up to 5 MB.');
    }
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      throw ArgumentError('The selected bill file could not be read.');
    }
    final ext = p.extension(file.name).toLowerCase().replaceFirst('.', '');
    final isPdf = ext == 'pdf';
    final storedPath = await _persistAttachment(
      name: file.name,
      bytes: bytes,
      isPdf: isPdf,
      extension: ext.isEmpty ? 'jpg' : ext,
    );
    return PickedBillAttachment(
      name: file.name,
      path: storedPath,
      bytes: bytes,
      isPdf: isPdf,
    );
  }

  Future<String> _persistAttachment({
    required String name,
    required Uint8List bytes,
    required bool isPdf,
    required String extension,
  }) async {
    final mime = isPdf
        ? 'application/pdf'
        : switch (extension) {
            'png' => 'image/png',
            'webp' => 'image/webp',
            _ => 'image/jpeg',
          };
    return 'data:$mime;base64,${base64Encode(bytes)}';
  }

  /// Runs real OCR (PDF text / ML Kit / optional Gemini Vision) and parses
  /// merchant, date, total amount, and line items.
  /// Throws [BillScanException] with a clear retry message if unreadable.
  Future<BillScanResult> scanBill({
    required PickedBillAttachment attachment,
  }) async {
    String? extractedText;
    String engine = 'On-Device OCR';

    if (attachment.isPdf) {
      extractedText = _extractPdfText(attachment.bytes);
      engine = 'PDF Text';
    } else {
      extractedText = await _runNativeMlKitOcr(attachment.bytes);
      if (extractedText != null && extractedText.trim().isNotEmpty) {
        engine = 'ML Kit OCR';
      } else if (geminiApiKey != null && geminiApiKey!.trim().isNotEmpty) {
        final visionResult = await _runGeminiVisionFallback(attachment);
        if (visionResult != null) {
          final fp = CoinsRepository.computeBillFingerprint(
            bytes: attachment.bytes,
            merchant: visionResult.merchant,
            amount: visionResult.amount,
            date: visionResult.date,
          );
          final used = await _coinsRepository.isFingerprintUsed(fp);
          return BillScanResult(
            attachment: attachment,
            merchant: visionResult.merchant,
            amount: visionResult.amount,
            date: visionResult.date,
            category: visionResult.category,
            fingerprint: fp,
            alreadyScanned: used,
            ocrEngine: 'Gemini Vision',
            lineItems: visionResult.lineItems,
            rawText: visionResult.rawText,
          );
        }
      }
    }

    if (extractedText == null || extractedText.trim().length < 4) {
      throw const BillScanException(
        'Could not read text from this bill. Please ensure the image is well-lit, sharp, and try again — or use a text-based PDF receipt.',
      );
    }

    final parsed = parseOcrText(extractedText);
    if (parsed.amount <= 0) {
      throw const BillScanException(
        'Text was detected, but no valid total amount could be found. Please retry with a clearer photo of the total line.',
      );
    }

    final fingerprint = CoinsRepository.computeBillFingerprint(
      bytes: attachment.bytes,
      merchant: parsed.merchant,
      amount: parsed.amount,
      date: parsed.date,
    );
    final alreadyScanned = await _coinsRepository.isFingerprintUsed(
      fingerprint,
    );

    return BillScanResult(
      attachment: attachment,
      merchant: parsed.merchant,
      amount: parsed.amount,
      date: parsed.date,
      category: parsed.category,
      fingerprint: fingerprint,
      alreadyScanned: alreadyScanned,
      ocrEngine: engine,
      lineItems: parsed.lineItems,
      rawText: extractedText,
    );
  }

  String? _extractPdfText(Uint8List bytes) {
    PdfDocument? document;
    try {
      document = PdfDocument(inputBytes: bytes);
      final extractor = PdfTextExtractor(document);
      final buffer = StringBuffer();
      for (var i = 0; i < document.pages.count; i++) {
        buffer.writeln(extractor.extractText(startPageIndex: i, endPageIndex: i));
      }
      final text = buffer.toString().trim();
      return text.isEmpty ? null : text;
    } catch (_) {
      return null;
    } finally {
      document?.dispose();
    }
  }

  Future<String?> _runNativeMlKitOcr(Uint8List bytes) async {
    if (kIsWeb) return null;
    try {
      final result = await _ocrChannel.invokeMethod<String>(
        'recognizeText',
        {'bytes': bytes},
      );
      return result?.trim();
    } catch (_) {
      return null;
    }
  }

  Future<
    ({
      String merchant,
      double amount,
      DateTime date,
      String category,
      List<BillLineItem> lineItems,
      String rawText,
    })?
  >
  _runGeminiVisionFallback(PickedBillAttachment attachment) async {
    final key = geminiApiKey?.trim();
    if (key == null || key.isEmpty) return null;
    final client = _httpClient ?? http.Client();
    final owns = _httpClient == null;
    try {
      final ext = p.extension(attachment.name).toLowerCase();
      final mime = ext == '.png'
          ? 'image/png'
          : ext == '.webp'
          ? 'image/webp'
          : 'image/jpeg';
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=$key',
      );
      final res = await client
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contents': [
                {
                  'parts': [
                    {
                      'text':
                          'Extract receipt JSON ONLY: {"merchant":"...","date":"YYYY-MM-DD","total":0.0,"category":"Food|Groceries|Fuel|Travel|Shopping|Health|Bills|Other","items":[{"description":"...","amount":0.0}]}',
                    },
                    {
                      'inline_data': {
                        'mime_type': mime,
                        'data': base64Encode(attachment.bytes),
                      },
                    },
                  ],
                },
              ],
            }),
          )
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return null;
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final candidates = body['candidates'] as List<dynamic>?;
      final text =
          candidates?.firstOrNull?['content']?['parts']?.firstOrNull?['text']
              ?.toString() ??
          '';
      final jsonStart = text.indexOf('{');
      final jsonEnd = text.lastIndexOf('}');
      if (jsonStart < 0 || jsonEnd <= jsonStart) return null;
      final parsed =
          jsonDecode(text.substring(jsonStart, jsonEnd + 1))
              as Map<String, dynamic>;
      final merchant = parsed['merchant']?.toString().trim() ?? 'Receipt';
      final total = (parsed['total'] as num?)?.toDouble() ?? 0;
      if (total <= 0) return null;
      final date =
          DateTime.tryParse(parsed['date']?.toString() ?? '') ?? DateTime.now();
      final category =
          parsed['category']?.toString() ?? suggestCategory(merchant);
      final items = <BillLineItem>[];
      final rawItems = parsed['items'] as List<dynamic>? ?? const [];
      for (final entry in rawItems) {
        if (entry is Map) {
          final desc = entry['description']?.toString().trim() ?? '';
          final amt = (entry['amount'] as num?)?.toDouble() ?? 0;
          if (desc.isNotEmpty && amt > 0) {
            items.add(
              BillLineItem(
                description: desc,
                amount: amt,
                suggestedCategory: suggestCategory(desc),
              ),
            );
          }
        }
      }
      return (
        merchant: merchant,
        amount: total,
        date: date,
        category: category,
        lineItems: items,
        rawText: text,
      );
    } catch (_) {
      return null;
    } finally {
      if (owns) client.close();
    }
  }

  /// Parses structured receipt fields & line items from real OCR text.
  static ({
    String merchant,
    double amount,
    DateTime date,
    String category,
    List<BillLineItem> lineItems,
  })
  parseOcrText(String rawText) {
    final lines = rawText
        .split('\n')
        .map((l) => l.replaceAll(RegExp(r'\s+'), ' ').trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final amount = _extractTotalAmount(rawText) ?? 0.0;
    final date = _extractDate(rawText) ?? DateTime.now();
    final merchant = _extractMerchantFromText(lines);
    final category = suggestCategory('$merchant $rawText');
    final lineItems = _extractLineItems(lines, totalAmount: amount);

    return (
      merchant: merchant,
      amount: amount,
      date: date,
      category: category,
      lineItems: lineItems,
    );
  }

  /// Kept strictly as a backwards-compatible helper that parses real UTF-8 text
  /// only (never invents fake values from filenames).
  static ({String merchant, double amount, DateTime date, String category})
  parseBillHeuristics({required String fileName, required Uint8List bytes}) {
    final text = utf8.decode(bytes, allowMalformed: true);
    final parsed = parseOcrText(text);
    return (
      merchant: parsed.merchant,
      amount: parsed.amount,
      date: parsed.date,
      category: parsed.category,
    );
  }

  static List<BillLineItem> _extractLineItems(
    List<String> lines, {
    required double totalAmount,
  }) {
    final items = <BillLineItem>[];
    final skipKeywords = RegExp(
      r'\b(total|subtotal|sub total|gst|cgst|sgst|tax|discount|round off|balance|cash|change|card|upi)\b',
      caseSensitive: false,
    );
    final lineRegex = RegExp(
      r'^([A-Za-z][A-Za-z0-9 &\-\(\)]{2,40})\s+(?:rs\.?|inr|₹)?\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)$',
    );
    for (final line in lines) {
      if (skipKeywords.hasMatch(line)) continue;
      final m = lineRegex.firstMatch(line);
      if (m == null) continue;
      final desc = m.group(1)!.trim();
      final amt = double.tryParse(m.group(2)!.replaceAll(',', '')) ?? 0;
      if (amt > 0 && amt < totalAmount && desc.length >= 2) {
        items.add(
          BillLineItem(
            description: desc,
            amount: amt,
            suggestedCategory: suggestCategory(desc),
          ),
        );
      }
    }
    return items.take(25).toList();
  }

  static double? _extractTotalAmount(String text) {
    final labelled = RegExp(
      r'(?:grand\s*total|total\s*amount|amount\s*paid|net\s*total|net\s*payable|total|bill\s*amount|payable)\s*[:=\-]?\s*(?:rs\.?|inr|₹)?\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
      caseSensitive: false,
    );
    double? best;
    for (final m in labelled.allMatches(text)) {
      final raw = m.group(1)?.replaceAll(',', '');
      final parsed = raw != null ? double.tryParse(raw) : null;
      if (parsed != null && parsed > 0 && parsed < 10000000) {
        if (best == null || parsed > best) best = parsed;
      }
    }
    if (best != null) return best;

    final currency = RegExp(
      r'(?:₹|rs\.?|inr)\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
      caseSensitive: false,
    );
    for (final m in currency.allMatches(text)) {
      final raw = m.group(1)?.replaceAll(',', '');
      final parsed = raw != null ? double.tryParse(raw) : null;
      if (parsed != null && parsed > 0 && parsed < 10000000) {
        if (best == null || parsed > best) best = parsed;
      }
    }
    return best;
  }

  static DateTime? _extractDate(String text) {
    final dmy = RegExp(r'\b(\d{1,2})[/\-](\d{1,2})[/\-](20\d{2})\b');
    final match = dmy.firstMatch(text);
    if (match != null) {
      final d = int.tryParse(match.group(1)!);
      final m = int.tryParse(match.group(2)!);
      final y = int.tryParse(match.group(3)!);
      if (d != null &&
          m != null &&
          y != null &&
          m >= 1 &&
          m <= 12 &&
          d >= 1 &&
          d <= 31) {
        return DateTime(y, m, d, 12);
      }
    }
    final ymd = RegExp(r'\b(20\d{2})[/\-](\d{1,2})[/\-](\d{1,2})\b');
    final match2 = ymd.firstMatch(text);
    if (match2 != null) {
      final y = int.tryParse(match2.group(1)!);
      final m = int.tryParse(match2.group(2)!);
      final d = int.tryParse(match2.group(3)!);
      if (d != null &&
          m != null &&
          y != null &&
          m >= 1 &&
          m <= 12 &&
          d >= 1 &&
          d <= 31) {
        return DateTime(y, m, d, 12);
      }
    }
    return null;
  }

  static String _extractMerchantFromText(List<String> lines) {
    const knownMerchants = [
      'Swiggy',
      'Zomato',
      'Amazon',
      'Flipkart',
      'DMart',
      'BigBasket',
      'Blinkit',
      'Zepto',
      'Uber',
      'Ola',
      'Starbucks',
      'McDonald',
      'Dominos',
      'Apollo',
      'MedPlus',
      'Reliance',
      'Airtel',
      'Jio',
      'HPCL',
      'BPCL',
      'IndianOil',
    ];
    final joined = lines.join('\n').toLowerCase();
    for (final merchant in knownMerchants) {
      if (joined.contains(merchant.toLowerCase())) return merchant;
    }

    for (final line in lines.take(5)) {
      final lower = line.toLowerCase();
      if (line.length >= 3 &&
          line.length <= 45 &&
          !RegExp(r'^[\d\W]+$').hasMatch(line) &&
          !lower.startsWith('date') &&
          !lower.startsWith('time') &&
          !lower.startsWith('bill') &&
          !lower.contains('tax invoice') &&
          !lower.contains('receipt') &&
          !lower.contains('gstin')) {
        return SmartRulesEngine.cleanPayeeName(line);
      }
    }
    return 'Unknown Merchant';
  }

  static String suggestCategory(String raw) =>
      SmartRulesEngine.suggest(text: raw).category;
}
