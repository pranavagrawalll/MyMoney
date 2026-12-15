import 'dart:convert';

import 'package:http/http.dart' as http;

/// Day-delayed LME Grade-A Copper cash benchmark converted to INR/kg.
/// Global indicative benchmark only; not a local Indian supplier quote.
class CopperBenchmarkQuote {
  final double cashBidUsdPerTonne;
  final double cashAskUsdPerTonne;
  final double usdInr;
  final double inrPerKg;
  final DateTime lmeDate;
  final DateTime fxDate;
  final DateTime fetchedAt;

  const CopperBenchmarkQuote({
    required this.cashBidUsdPerTonne,
    required this.cashAskUsdPerTonne,
    required this.usdInr,
    required this.inrPerKg,
    required this.lmeDate,
    required this.fxDate,
    required this.fetchedAt,
  });
}

class CopperBenchmarkService {
  static final Uri _lmeUri = Uri.parse(
    'https://www.lme.com/en/Market-data/Reports-and-data/LME-Official-Prices',
  );
  static final Uri _fxUri = Uri.parse(
    'https://api.frankfurter.app/latest?from=USD&to=INR',
  );

  final http.Client _client;

  CopperBenchmarkService({http.Client? client})
    : _client = client ?? http.Client();

  Future<CopperBenchmarkQuote> fetch() async {
    final lmeResponse = await _client
        .get(
          _lmeUri,
          headers: const {
            'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
            'User-Agent': 'Mozilla/5.0 (Macintosh; Intel Mac OS X) AppleWebKit/537.36 Chrome/120 Safari/537.36',
          },
        )
        .timeout(const Duration(seconds: 25));

    if (lmeResponse.statusCode != 200) {
      throw Exception('LME returned HTTP ${lmeResponse.statusCode}.');
    }

    final lmeHtml = lmeResponse.body;
    final lmeText = _plainText(lmeHtml);
    final cash = _extractCopperCashRow(lmeHtml, lmeText);
    final lmeDate = _extractLmeDate(lmeHtml, lmeText);
    if (cash == null || lmeDate == null) {
      throw Exception(
        'LME page did not expose a verifiable Copper cash bid/ask and publication date. No new price was saved.',
      );
    }

    final fxResponse = await _client
        .get(
          _fxUri,
          headers: const {
            'Accept': 'application/json',
            'User-Agent': 'MyMoneyMarketWatch/1.0',
          },
        )
        .timeout(const Duration(seconds: 20));

    if (fxResponse.statusCode != 200) {
      throw Exception('USD/INR source returned HTTP ${fxResponse.statusCode}.');
    }

    final decoded = jsonDecode(fxResponse.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Unexpected USD/INR response format.');
    }
    final rates = decoded['rates'];
    final rawInr = rates is Map<String, dynamic> ? rates['INR'] : null;
    if (rawInr is! num || !rawInr.isFinite || rawInr <= 0) {
      throw Exception('Invalid USD/INR rate received.');
    }

    final fxDate = DateTime.tryParse(decoded['date']?.toString() ?? '');
    if (fxDate == null) {
      throw Exception('USD/INR source did not provide a valid date.');
    }

    final midpoint = (cash.$1 + cash.$2) / 2;
    final inrPerKg = midpoint * rawInr.toDouble() / 1000;
    if (!inrPerKg.isFinite || inrPerKg <= 0) {
      throw Exception('Calculated Copper benchmark is invalid.');
    }

    return CopperBenchmarkQuote(
      cashBidUsdPerTonne: cash.$1,
      cashAskUsdPerTonne: cash.$2,
      usdInr: rawInr.toDouble(),
      inrPerKg: inrPerKg,
      lmeDate: lmeDate,
      fxDate: fxDate,
      fetchedAt: DateTime.now(),
    );
  }

  (double, double)? _extractCopperCashRow(String html, String plain) {
    // Parse the official HTML table first: Copper, then cash bid and cash ask.
    final rows = RegExp(
      r'<tr\b[^>]*>(.*?)</tr>',
      caseSensitive: false,
      dotAll: true,
    ).allMatches(html);

    for (final row in rows) {
      final rowHtml = row.group(1)!;
      final rowText = _plainText(rowHtml);
      if (!RegExp(r'^\s*Copper\b', caseSensitive: false).hasMatch(rowText)) {
        continue;
      }

      final cells = RegExp(
        r'<t[dh]\b[^>]*>(.*?)</t[dh]>',
        caseSensitive: false,
        dotAll: true,
      ).allMatches(rowHtml).map((m) => _plainText(m.group(1)!)).toList();

      final numbers = cells
          .skip(1)
          .map(_parseNumber)
          .whereType<double>()
          .toList();
      if (numbers.length >= 2 && numbers[0] > 0 && numbers[1] >= numbers[0]) {
        return (numbers[0], numbers[1]);
      }

      final rowNumbers = RegExp(r'\d[\d,]*(?:\.\d+)?')
          .allMatches(rowText)
          .map((m) => _parseNumber(m.group(0)!))
          .whereType<double>()
          .toList();
      if (rowNumbers.length >= 2 &&
          rowNumbers[0] > 0 &&
          rowNumbers[1] >= rowNumbers[0]) {
        return (rowNumbers[0], rowNumbers[1]);
      }
    }

    // Text fallback for LME page variants that render the table outside <tr>.
    final copper = RegExp(
      r'\bCopper\b([\s\S]{0,180})',
      caseSensitive: false,
    ).firstMatch(plain);
    if (copper == null) return null;
    final values = RegExp(r'\d[\d,]*(?:\.\d+)?')
        .allMatches(copper.group(1)!)
        .map((m) => _parseNumber(m.group(0)!))
        .whereType<double>()
        .toList();
    if (values.length < 2 || values[0] <= 0 || values[1] < values[0]) {
      return null;
    }
    return (values[0], values[1]);
  }

  DateTime? _extractLmeDate(String html, String plain) {
    // LME currently labels its table "Data valid for 01 Dec 2026 02 Dec 2026".
    final combined =
        '$plain ${_decodeEntities(html.replaceAll(RegExp(r'<[^>]+>'), ' '))}';
    final marker = RegExp(
      r'Data\s+valid\s+for\s*[:：]?\s*([\s\S]{0,180})',
      caseSensitive: false,
    ).firstMatch(combined);
    final dateText = marker?.group(1) ?? combined;
    final matches = RegExp(r'(\d{1,2})\s+([A-Za-z]{3,9})\s+(\d{4})')
        .allMatches(dateText)
        .toList();
    if (matches.isEmpty) return null;

    const months = <String, int>{
      'jan': 1,
      'feb': 2,
      'mar': 3,
      'apr': 4,
      'may': 5,
      'jun': 6,
      'jul': 7,
      'aug': 8,
      'sep': 9,
      'oct': 10,
      'nov': 11,
      'dec': 12,
    };
    // LME can show two valid dates; use the latest displayed date.
    for (final match in matches.reversed) {
      final month = months[match.group(2)!.substring(0, 3).toLowerCase()];
      final day = int.tryParse(match.group(1)!);
      final year = int.tryParse(match.group(3)!);
      if (month != null && day != null && year != null) {
        return DateTime(year, month, day);
      }
    }
    return null;
  }

  double? _parseNumber(String value) {
    final cleaned = value
        .replaceAll(',', '')
        .replaceAll(RegExp(r'[^0-9.]'), '');
    return double.tryParse(cleaned);
  }

  String _decodeEntities(String value) => value
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&#160;', ' ')
      .replaceAll('\u00a0', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&#8211;', '–')
      .replaceAll('&ndash;', '–')
      .replaceAll('&#8212;', '—')
      .replaceAll('&mdash;', '—');

  String _plainText(String html) => _decodeEntities(
    html
        .replaceAll(
          RegExp(r'<script\b[^>]*>[\s\S]*?</script>', caseSensitive: false),
          ' ',
        )
        .replaceAll(
          RegExp(r'<style\b[^>]*>[\s\S]*?</style>', caseSensitive: false),
          ' ',
        )
        .replaceAll(RegExp(r'<[^>]+>'), ' '),
  ).replaceAll(RegExp(r'\s+'), ' ').trim();

  void close() => _client.close();
}
