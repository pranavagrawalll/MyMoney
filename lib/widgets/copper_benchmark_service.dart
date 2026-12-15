import 'dart:convert';

import 'package:http/http.dart' as http;

/// Day-delayed LME Grade-A Copper cash benchmark converted to INR/kg.
/// This is NOT an Indian cathode supplier quote.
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

  double get midpointUsdPerTonne =>
      (cashBidUsdPerTonne + cashAskUsdPerTonne) / 2;
}

class CopperBenchmarkService {
  static final Uri _lmeUri = Uri.parse(
    'https://www.lme.com/en/Market-data/Reports-and-data/LME-Official-Prices',
  );
  static final Uri _fxUri = Uri.parse(
    'https://api.exchangerate.fun/latest?base=USD',
  );

  final http.Client _client;

  CopperBenchmarkService({http.Client? client})
      : _client = client ?? http.Client();

  Future<CopperBenchmarkQuote> fetch() async {
    final responses = await Future.wait([
      _client.get(_lmeUri, headers: const {
        'Accept': 'text/html,application/xhtml+xml',
        'User-Agent': 'Mozilla/5.0 MyMoneyMarketWatch/1.0',
      }).timeout(const Duration(seconds: 20)),
      _client.get(_fxUri, headers: const {
        'Accept': 'application/json',
      }).timeout(const Duration(seconds: 15)),
    ]);

    final lmeResponse = responses[0];
    final fxResponse = responses[1];

    if (lmeResponse.statusCode != 200) {
      throw Exception('LME returned HTTP ${lmeResponse.statusCode}.');
    }
    if (fxResponse.statusCode != 200) {
      throw Exception('USD/INR source returned HTTP ${fxResponse.statusCode}.');
    }

    final html = lmeResponse.body;
    final plain = _plainText(html);
    final copperRow = _extractCopperCashRow(plain);
    final lmeDate = _extractLmeDate(plain);
    if (copperRow == null || lmeDate == null) {
      throw Exception(
        'Could not verify the LME Copper cash bid/ask and publication date. '
        'No new price was saved.',
      );
    }

    final decoded = jsonDecode(fxResponse.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Unexpected USD/INR response.');
    }
    final rates = decoded['rates'];
    if (rates is! Map<String, dynamic>) {
      throw Exception('USD/INR rate is missing.');
    }
    final rawInr = rates['INR'];
    if (rawInr is! num || !rawInr.isFinite || rawInr <= 0) {
      throw Exception('Invalid USD/INR rate received.');
    }

    final bid = copperRow.$1;
    final ask = copperRow.$2;
    final usdInr = rawInr.toDouble();
    final midpoint = (bid + ask) / 2;
    final inrPerKg = midpoint * usdInr / 1000;
    if (!inrPerKg.isFinite || inrPerKg <= 0) {
      throw Exception('Calculated copper benchmark is invalid.');
    }

    final fxDate = DateTime.tryParse(decoded['date']?.toString() ?? '');
    if (fxDate == null) {
      throw Exception('USD/INR source did not provide a valid date.');
    }

    return CopperBenchmarkQuote(
      cashBidUsdPerTonne: bid,
      cashAskUsdPerTonne: ask,
      usdInr: usdInr,
      inrPerKg: inrPerKg,
      lmeDate: lmeDate,
      fxDate: fxDate,
      fetchedAt: DateTime.now(),
    );
  }

  String _plainText(String html) {
    return html
        .replaceAll(RegExp(r'<script\b[^>]*>[\s\S]*?</script>',
            caseSensitive: false), ' ')
        .replaceAll(RegExp(r'<style\b[^>]*>[\s\S]*?</style>',
            caseSensitive: false), ' ')
        .replaceAll(RegExp(r'<[^>]+>'), ' ')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&#163;', '£')
        .replaceAll('&#8211;', '–')
        .replaceAll('&#8212;', '—')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  (double, double)? _extractCopperCashRow(String text) {
    // LME official prices are displayed as USD/tonne. The first two
    // numbers after Copper are the Cash Bid and Cash Ask.
    final match = RegExp(
      r'\bCopper\b\s+([\d,]+(?:\.\d+)?)\s+([\d,]+(?:\.\d+)?)',
      caseSensitive: false,
    ).firstMatch(text);
    if (match == null) return null;
    final bid = double.tryParse(match.group(1)!.replaceAll(',', ''));
    final ask = double.tryParse(match.group(2)!.replaceAll(',', ''));
    if (bid == null || ask == null || bid <= 0 || ask <= 0 || ask < bid) {
      return null;
    }
    return (bid, ask);
  }

  DateTime? _extractLmeDate(String text) {
    // Restrict parsing to the LME "Data valid for" label so dates elsewhere
    // on the website (news/events) cannot be mistaken for the quote date.
    final label = RegExp(
      r'Data\s+valid\s+for\s+(.{0,100})',
      caseSensitive: false,
    ).firstMatch(text);
    if (label == null) return null;

    final dateMatch = RegExp(
      r'(\d{1,2})\s+([A-Za-z]{3,9})\s+(\d{4})',
    ).allMatches(label.group(1)!);
    if (dateMatch.isEmpty) return null;

    const months = <String, int>{
      'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4,
      'may': 5, 'jun': 6, 'jul': 7, 'aug': 8,
      'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12,
    };
    final match = dateMatch.last;
    final month = months[match.group(2)!.substring(0, 3).toLowerCase()];
    if (month == null) return null;
    return DateTime(
      int.parse(match.group(3)!),
      month,
      int.parse(match.group(1)!),
    );
  }

  void close() => _client.close();
}
