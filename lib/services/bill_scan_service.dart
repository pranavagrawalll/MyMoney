import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:mymoney/repositories/coins_repository.dart';
import 'package:path/path.dart' as p;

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

class BillScanResult {
  final PickedBillAttachment attachment;
  final String merchant;
  final double amount;
  final DateTime date;
  final String category;
  final String fingerprint;
  final bool alreadyScanned;

  const BillScanResult({
    required this.attachment,
    required this.merchant,
    required this.amount,
    required this.date,
    required this.category,
    required this.fingerprint,
    required this.alreadyScanned,
  });
}

class BillScanService {
  BillScanService({CoinsRepository? coinsRepository})
    : _coinsRepository = coinsRepository ?? CoinsRepository();

  final CoinsRepository _coinsRepository;

  static const int maxFileSizeBytes = 5 * 1024 * 1024; // 5 MB
  static const List<String> allowedExtensions = [
    'png',
    'jpg',
    'jpeg',
    'webp',
    'pdf',
  ];

  /// Picks a bill/receipt image or PDF across Android, macOS, and Web.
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

  /// Extracts merchant, amount, date, and suggested category from a picked bill,
  /// computes its anti-duplicate SHA-256 fingerprint, and checks if it was already
  /// scanned for coins.
  Future<BillScanResult> scanBill({
    required PickedBillAttachment attachment,
  }) async {
    final extracted = parseBillHeuristics(
      fileName: attachment.name,
      bytes: attachment.bytes,
    );
    final fingerprint = CoinsRepository.computeBillFingerprint(
      bytes: attachment.bytes,
      merchant: extracted.merchant,
      amount: extracted.amount,
      date: extracted.date,
    );
    final alreadyScanned = await _coinsRepository.isFingerprintUsed(
      fingerprint,
    );
    return BillScanResult(
      attachment: attachment,
      merchant: extracted.merchant,
      amount: extracted.amount,
      date: extracted.date,
      category: extracted.category,
      fingerprint: fingerprint,
      alreadyScanned: alreadyScanned,
    );
  }

  /// Local deterministic parser that extracts receipt hints from filename and
  /// readable ASCII/UTF-8 text inside receipts/PDFs without failing offline.
  static ({String merchant, double amount, DateTime date, String category})
  parseBillHeuristics({required String fileName, required Uint8List bytes}) {
    final textChunks = <String>[];
    final printable = String.fromCharCodes(
      bytes.take(24000).where((b) => (b >= 32 && b <= 126) || b == 10),
    );
    if (printable.trim().isNotEmpty) textChunks.add(printable);
    textChunks.add(fileName);
    final haystack = textChunks.join('\n');

    final amount = _extractTotalAmount(haystack) ?? 0.0;
    final date = _extractDate(haystack) ?? DateTime.now();
    final merchant = _extractMerchant(fileName, haystack);
    final category = suggestCategory('$merchant $fileName $haystack');

    return (
      merchant: merchant,
      amount: amount,
      date: date,
      category: category,
    );
  }

  static double? _extractTotalAmount(String text) {
    final labelled = RegExp(
      r'(?:grand\s*total|total\s*amount|amount\s*paid|net\s*total|total|bill\s*amount|payable)\s*[:=\-]?\s*(?:rs\.?|inr|₹)?\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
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

  static String _extractMerchant(String fileName, String haystack) {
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
    final lower = haystack.toLowerCase();
    for (final merchant in knownMerchants) {
      if (lower.contains(merchant.toLowerCase())) return merchant;
    }

    final base = p.basenameWithoutExtension(fileName);
    final cleaned = base
        .replaceAll(RegExp(r'[_\-]+'), ' ')
        .replaceAll(RegExp(r'\b\d{6,}\b'), '')
        .replaceAll(
          RegExp(r'\b(?:img|scan|bill|receipt|invoice|doc|pdf|photo)\b', caseSensitive: false),
          '',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.length >= 2) {
      return cleaned
          .split(' ')
          .map(
            (w) => w.isEmpty
                ? ''
                : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}',
          )
          .join(' ');
    }
    return 'Scanned Bill';
  }

  static String suggestCategory(String raw) {
    final s = raw.toLowerCase();
    if (s.contains('swiggy') ||
        s.contains('zomato') ||
        s.contains('starbucks') ||
        s.contains('cafe') ||
        s.contains('restaurant') ||
        s.contains('food') ||
        s.contains('dominos') ||
        s.contains('mcdonald')) {
      return 'Food';
    }
    if (s.contains('dmart') ||
        s.contains('bigbasket') ||
        s.contains('blinkit') ||
        s.contains('zepto') ||
        s.contains('grocery') ||
        s.contains('mart') ||
        s.contains('supermarket')) {
      return 'Groceries';
    }
    if (s.contains('petrol') ||
        s.contains('diesel') ||
        s.contains('fuel') ||
        s.contains('hpcl') ||
        s.contains('bpcl') ||
        s.contains('indianoil')) {
      return 'Fuel';
    }
    if (s.contains('uber') ||
        s.contains('ola') ||
        s.contains('flight') ||
        s.contains('train') ||
        s.contains('irctc') ||
        s.contains('metro')) {
      return 'Travel';
    }
    if (s.contains('amazon') ||
        s.contains('flipkart') ||
        s.contains('myntra') ||
        s.contains('ajio') ||
        s.contains('shopping')) {
      return 'Shopping';
    }
    if (s.contains('apollo') ||
        s.contains('medplus') ||
        s.contains('pharmacy') ||
        s.contains('hospital') ||
        s.contains('clinic') ||
        s.contains('health')) {
      return 'Health';
    }
    if (s.contains('airtel') ||
        s.contains('jio') ||
        s.contains('electricity') ||
        s.contains('bescom') ||
        s.contains('water') ||
        s.contains('broadband')) {
      return 'Bills';
    }
    return 'Bills';
  }
}
