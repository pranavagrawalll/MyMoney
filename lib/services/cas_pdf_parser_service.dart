import 'dart:math' as math;
import 'dart:typed_data';

import 'package:mymoney/models/cas_holding.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

class CasParseResult {
  final List<CasHolding> holdings;
  final double? portfolioXirrPercent;
  final String? sourceProvider; // 'CAMS' | 'KFintech' | 'CAS'
  final List<String> warnings;

  const CasParseResult({
    required this.holdings,
    this.portfolioXirrPercent,
    this.sourceProvider,
    this.warnings = const [],
  });

  double get totalInvested =>
      holdings.fold<double>(0, (sum, h) => sum + h.investedValue);
  double get totalCurrentValue =>
      holdings.fold<double>(0, (sum, h) => sum + h.currentValue);
}

/// Local-only CAMS / KFintech Consolidated Account Statement (CAS) PDF parser
/// with Newton-Raphson XIRR calculation. Zero network uploads; zero mixing with
/// Cash/Card/UPI Total Balance.
class CasPdfParserService {
  const CasPdfParserService._();

  static CasParseResult parsePdfBytes({
    required Uint8List bytes,
    required String fileName,
    String? password,
  }) {
    PdfDocument? document;
    try {
      document = PdfDocument(inputBytes: bytes, password: password);
      final extractor = PdfTextExtractor(document);
      final buffer = StringBuffer();
      for (var i = 0; i < document.pages.count; i++) {
        buffer.writeln(extractor.extractText(startPageIndex: i, endPageIndex: i));
      }
      return parseExtractedText(text: buffer.toString(), fileName: fileName);
    } catch (e) {
      return CasParseResult(
        holdings: const [],
        warnings: [
          'Could not read CAS PDF ($e). If the PDF is password-protected, enter your PAN / CAS password and retry.',
        ],
      );
    } finally {
      document?.dispose();
    }
  }

  /// Parses extracted CAMS/KFintech CAS text into structured [CasHolding] rows.
  static CasParseResult parseExtractedText({
    required String text,
    required String fileName,
    DateTime? asOfDate,
  }) {
    final normalized = text.replaceAll('\r', '');
    final lower = normalized.toLowerCase();
    final provider = lower.contains('cams')
        ? 'CAMS'
        : lower.contains('kfintech') || lower.contains('karvy')
        ? 'KFintech'
        : 'CAS';
    final effectiveDate = asOfDate ?? DateTime.now();

    final lines = normalized
        .split('\n')
        .map((l) => l.replaceAll(RegExp(r'\s+'), ' ').trim())
        .where((l) => l.isNotEmpty)
        .toList();

    String currentFolio = 'Unknown';
    String currentAmc = provider;
    final holdings = <CasHolding>[];
    final warnings = <String>[];

    final folioRegex = RegExp(r'Folio\s*(?:No\.?|Number)?\s*[:\-]?\s*([A-Z0-9\/\-]{4,})', caseSensitive: false);
    final isinRegex = RegExp(r'\b(INF[A-Z0-9]{9})\b');
    final holdingRegex = RegExp(
      r'([0-9][0-9,]*\.[0-9]{2,4})\s+([0-9][0-9,]*\.[0-9]{2,4})\s+([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
    );
    final summaryLineRegex = RegExp(
      r'Cost\s*Value\s*[:\-]?\s*(?:INR|Rs\.?|₹)?\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?).*?(?:Market\s*Value|Valuation)\s*[:\-]?\s*(?:INR|Rs\.?|₹)?\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
      caseSensitive: false,
    );

    String? pendingScheme;
    String? pendingIsin;
    double pendingInvested = 0;

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];

      final folioMatch = folioRegex.firstMatch(line);
      if (folioMatch != null) {
        currentFolio = folioMatch.group(1)!.trim();
      }

      if (line.toLowerCase().contains('mutual fund') &&
          !line.toLowerCase().contains('consolidated') &&
          !line.toLowerCase().contains('direct') &&
          !line.toLowerCase().contains('regular') &&
          line.length < 70) {
        currentAmc = line;
      }

      final isinMatch = isinRegex.firstMatch(line);
      if (isinMatch != null) {
        pendingIsin = isinMatch.group(1);
        final schemePart = line.split('ISIN').first.replaceAll(RegExp(r'[\-\s]+$'), '').trim();
        if (schemePart.length >= 6) {
          pendingScheme = schemePart;
        }
      }

      final sumMatch = summaryLineRegex.firstMatch(line);
      if (sumMatch != null) {
        final cost = double.tryParse(sumMatch.group(1)!.replaceAll(',', '')) ?? 0;
        final val = double.tryParse(sumMatch.group(2)!.replaceAll(',', '')) ?? 0;
        pendingInvested = cost;
        if (pendingScheme != null && val > 0) {
          holdings.add(
            CasHolding(
              id: 'cas_${currentFolio}_${pendingIsin ?? pendingScheme.hashCode}',
              folio: currentFolio,
              amc: currentAmc,
              schemeName: pendingScheme,
              isin: pendingIsin,
              units: 0,
              nav: 0,
              investedValue: cost,
              currentValue: val,
              asOfDate: effectiveDate,
              sourceFile: fileName,
            ),
          );
          pendingScheme = null;
          pendingIsin = null;
          pendingInvested = 0;
        }
        continue;
      }

      // Structured row: "<scheme> <units> <nav> <current_value>"
      if (pendingScheme != null || line.toLowerCase().contains('fund')) {
        final hm = holdingRegex.firstMatch(line);
        if (hm != null) {
          final units = double.tryParse(hm.group(1)!.replaceAll(',', '')) ?? 0;
          final nav = double.tryParse(hm.group(2)!.replaceAll(',', '')) ?? 0;
          final val = double.tryParse(hm.group(3)!.replaceAll(',', '')) ?? 0;
          if (units > 0 && nav > 0 && val > 0) {
            final schemeName =
                pendingScheme ?? line.substring(0, hm.start).trim();
            final invested = pendingInvested > 0 ? pendingInvested : val;
            holdings.add(
              CasHolding(
                id: 'cas_${currentFolio}_${pendingIsin ?? schemeName.hashCode}',
                folio: currentFolio,
                amc: currentAmc,
                schemeName: schemeName.isEmpty ? 'Mutual Fund Scheme' : schemeName,
                isin: pendingIsin,
                units: units,
                nav: nav,
                investedValue: invested,
                currentValue: val,
                cashflows: [
                  CasCashflow(
                    date: effectiveDate.subtract(const Duration(days: 365)),
                    amount: -invested,
                  ),
                  CasCashflow(date: effectiveDate, amount: val),
                ],
                asOfDate: effectiveDate,
                sourceFile: fileName,
              ),
            );
            pendingScheme = null;
            pendingIsin = null;
            pendingInvested = 0;
          }
        }
      }
    }

    if (holdings.isEmpty) {
      warnings.add(
        'No mutual fund folios or holdings were detected in $fileName. Ensure it is a CAMS/KFintech CAS summary PDF.',
      );
    }

    // Calculate portfolio-level XIRR when cashflows exist
    final allCashflows = <CasCashflow>[];
    for (final h in holdings) {
      allCashflows.addAll(h.cashflows);
    }
    final xirr = allCashflows.length >= 2 ? calculateXirr(allCashflows) : null;

    return CasParseResult(
      holdings: holdings,
      portfolioXirrPercent: xirr,
      sourceProvider: provider,
      warnings: warnings,
    );
  }

  /// Calculates annualized XIRR (as percentage, e.g. `12.45` for 12.45%)
  /// using Newton-Raphson iteration. Returns `null` if cashflows do not
  /// contain both positive and negative amounts or fail to converge.
  static double? calculateXirr(List<CasCashflow> cashflows) {
    if (cashflows.length < 2) return null;
    final hasPos = cashflows.any((c) => c.amount > 0);
    final hasNeg = cashflows.any((c) => c.amount < 0);
    if (!hasPos || !hasNeg) return null;

    final sorted = List<CasCashflow>.from(cashflows)
      ..sort((a, b) => a.date.compareTo(b.date));
    final d0 = sorted.first.date;

    double npv(double rate) {
      var total = 0.0;
      for (final cf in sorted) {
        final years = cf.date.difference(d0).inDays / 365.0;
        total += cf.amount / math.pow(1.0 + rate, years);
      }
      return total;
    }

    double dNpv(double rate) {
      var total = 0.0;
      for (final cf in sorted) {
        final years = cf.date.difference(d0).inDays / 365.0;
        if (years == 0) continue;
        total -= years * cf.amount / math.pow(1.0 + rate, years + 1.0);
      }
      return total;
    }

    var rate = 0.10; // initial 10% guess
    for (var iter = 0; iter < 100; iter++) {
      final f = npv(rate);
      final df = dNpv(rate);
      if (df.abs() < 1e-12) break;
      final next = rate - (f / df);
      if (!next.isFinite || next <= -0.9999 || next > 100.0) break;
      if ((next - rate).abs() < 1e-7) {
        return (next * 10000).roundToDouble() / 100;
      }
      rate = next;
    }
    return null;
  }
}
