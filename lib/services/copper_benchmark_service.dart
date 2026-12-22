import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:mymoney/services/market_proxy_client.dart';

/// Day-delayed LME Grade-A Copper cash-settlement benchmark converted to INR/kg.
/// Global indicative benchmark only; not a local Indian supplier quote.
class CopperBenchmarkQuote {
  final double cashUsdPerTonne;
  final double? threeMonthUsdPerTonne;
  final double usdInr;
  final double inrPerKg;
  final DateTime lmeDate;
  final DateTime fxDate;
  final DateTime fetchedAt;

  const CopperBenchmarkQuote({
    required this.cashUsdPerTonne,
    this.threeMonthUsdPerTonne,
    required this.usdInr,
    required this.inrPerKg,
    required this.lmeDate,
    required this.fxDate,
    required this.fetchedAt,
  });
}

class CopperBenchmarkSeries {
  final CopperBenchmarkQuote latest;
  final List<CopperBenchmarkQuote> dailyQuotes;

  const CopperBenchmarkSeries({
    required this.latest,
    required this.dailyQuotes,
  });
}

class CopperBenchmarkService {
  static final Uri _westmetallUri = Uri.parse(
    'https://www.westmetall.com/en/markdaten.php?action=table&field=LME_Cu_cash',
  );

  final http.Client _client;

  CopperBenchmarkService({http.Client? client})
    : _client = client ?? http.Client();

  Future<CopperBenchmarkQuote> fetch() async {
    final series = await fetchWithHistory();
    return series.latest;
  }

  Future<CopperBenchmarkSeries> fetchWithHistory() async {
    final lmeResponse = await MarketProxyClient.get(
      _client,
      _westmetallUri,
      headers: const {
        'Accept':
            'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
        'User-Agent': 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36',
      },
    ).timeout(const Duration(seconds: 14));

    if (lmeResponse.statusCode != 200) {
      throw Exception(
        'Westmetall LME Copper source returned HTTP ${lmeResponse.statusCode}.',
      );
    }

    final parsedRows = parseWestmetallRows(lmeResponse.body);
    if (parsedRows.isEmpty) {
      throw Exception(
        'Westmetall LME Copper table did not contain verifiable dated prices. No new price was saved.',
      );
    }

    parsedRows.sort((a, b) => a.date.compareTo(b.date));
    final earliest = parsedRows.first.date;
    final latestDate = parsedRows.last.date;
    final fxStart = _dateKey(earliest.subtract(const Duration(days: 7)));
    final fxEnd = _dateKey(DateTime.now());

    final fxRangeUri = Uri.parse(
      'https://api.frankfurter.app/$fxStart..$fxEnd?from=USD&to=INR',
    );
    final fxByDate = await _fetchFxRange(
      fxRangeUri,
      fallbackLatestDate: latestDate,
    );
    if (fxByDate.isEmpty) {
      throw Exception('Could not load USD/INR rates from Frankfurter.');
    }

    final sortedFxDates = fxByDate.keys.toList()..sort();
    final fetchedAt = DateTime.now();
    final dailyQuotes = <CopperBenchmarkQuote>[];

    for (final row in parsedRows) {
      final fxMatch = _nearestFxOnOrBefore(row.date, fxByDate, sortedFxDates);
      if (fxMatch == null) continue;
      final inrPerKg = calculateInrPerKg(row.cashUsdPerTonne, fxMatch.rate);
      if (!inrPerKg.isFinite || inrPerKg <= 0) continue;
      dailyQuotes.add(
        CopperBenchmarkQuote(
          cashUsdPerTonne: row.cashUsdPerTonne,
          threeMonthUsdPerTonne: row.threeMonthUsdPerTonne,
          usdInr: fxMatch.rate,
          inrPerKg: inrPerKg,
          lmeDate: row.date,
          fxDate: fxMatch.date,
          fetchedAt: fetchedAt,
        ),
      );
    }

    if (dailyQuotes.isEmpty) {
      throw Exception('Could not match LME Copper dates with USD/INR rates.');
    }

    return CopperBenchmarkSeries(
      latest: dailyQuotes.last,
      dailyQuotes: dailyQuotes,
    );
  }

  Future<Map<String, double>> _fetchFxRange(
    Uri uri, {
    required DateTime fallbackLatestDate,
  }) async {
    try {
      final response = await MarketProxyClient.get(
        _client,
        uri,
        headers: const {
          'Accept': 'application/json',
          'User-Agent': 'MyMoneyMarketWatch/1.0',
        },
      ).timeout(const Duration(seconds: 14));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic> &&
            decoded['rates'] is Map<String, dynamic>) {
          final rates = decoded['rates'] as Map<String, dynamic>;
          final result = <String, double>{};
          for (final entry in rates.entries) {
            final dayRates = entry.value;
            if (dayRates is Map<String, dynamic>) {
              final inr = dayRates['INR'];
              if (inr is num && inr.isFinite && inr > 0) {
                result[entry.key] = inr.toDouble();
              }
            }
          }
          if (result.isNotEmpty) return result;
        }
      }
    } catch (_) {
      // Fall back to latest FX endpoint below.
    }

    final latestResponse = await MarketProxyClient.get(
      _client,
      Uri.parse('https://api.frankfurter.app/latest?from=USD&to=INR'),
      headers: const {
        'Accept': 'application/json',
        'User-Agent': 'MyMoneyMarketWatch/1.0',
      },
    ).timeout(const Duration(seconds: 14));
    if (latestResponse.statusCode != 200) {
      throw Exception(
        'USD/INR source returned HTTP ${latestResponse.statusCode}.',
      );
    }
    final decoded = jsonDecode(latestResponse.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Unexpected USD/INR response format.');
    }
    final rates = decoded['rates'];
    final rawInr = rates is Map<String, dynamic> ? rates['INR'] : null;
    if (rawInr is! num || !rawInr.isFinite || rawInr <= 0) {
      throw Exception('Invalid USD/INR rate received.');
    }
    final fxDateStr =
        decoded['date']?.toString() ?? _dateKey(fallbackLatestDate);
    return {fxDateStr: rawInr.toDouble()};
  }

  ({DateTime date, double rate})? _nearestFxOnOrBefore(
    DateTime target,
    Map<String, double> fxByDate,
    List<String> sortedKeys,
  ) {
    final targetKey = _dateKey(target);
    String? bestKey;
    for (final key in sortedKeys) {
      if (key.compareTo(targetKey) <= 0) {
        bestKey = key;
      } else {
        break;
      }
    }
    bestKey ??= sortedKeys.isNotEmpty ? sortedKeys.first : null;
    if (bestKey == null) return null;
    final date = DateTime.tryParse(bestKey);
    final rate = fxByDate[bestKey];
    if (date == null || rate == null) return null;
    return (date: date, rate: rate);
  }

  /// Parses Westmetall's LME Copper Cash-Settlement HTML table rows.
  List<({DateTime date, double cashUsdPerTonne, double? threeMonthUsdPerTonne})>
  parseWestmetallRows(String html) {
    final result =
        <
          ({
            DateTime date,
            double cashUsdPerTonne,
            double? threeMonthUsdPerTonne,
          })
        >[];
    final rows = RegExp(
      r'<tr\b[^>]*>(.*?)</tr>',
      caseSensitive: false,
      dotAll: true,
    ).allMatches(html);

    for (final row in rows) {
      final cells = RegExp(
        r'<t[dh]\b[^>]*>(.*?)</t[dh]>',
        caseSensitive: false,
        dotAll: true,
      ).allMatches(row.group(1)!).map((m) => _plainText(m.group(1)!)).toList();
      if (cells.length < 2) continue;

      final date = _parseWestmetallDate(cells[0]);
      final cash = _parseNumber(cells[1]);
      if (date == null || cash == null || !cash.isFinite || cash <= 0) {
        continue;
      }
      final threeMonth = cells.length >= 3 ? _parseNumber(cells[2]) : null;
      result.add((
        date: date,
        cashUsdPerTonne: cash,
        threeMonthUsdPerTonne: threeMonth,
      ));
    }
    return result;
  }

  DateTime? _parseWestmetallDate(String raw) {
    final value = raw.trim();
    final iso = RegExp(r'^(\d{4})[-/.](\d{1,2})[-/.](\d{1,2})$')
        .firstMatch(value);
    if (iso != null) {
      final year = int.tryParse(iso.group(1)!);
      final month = int.tryParse(iso.group(2)!);
      final day = int.tryParse(iso.group(3)!);
      if (year != null && month != null && day != null) {
        return _validDate(year, month, day);
      }
    }
    final european = RegExp(r'^(\d{1,2})[./-](\d{1,2})[./-](\d{4})$')
        .firstMatch(value);
    if (european != null) {
      final day = int.tryParse(european.group(1)!);
      final month = int.tryParse(european.group(2)!);
      final year = int.tryParse(european.group(3)!);
      if (year != null && month != null && day != null) {
        return _validDate(year, month, day);
      }
    }
    final match = RegExp(
      r'^(\d{1,2})\.?\s*[-,]?\s*([A-Za-z]{3,12})\.?\s*[-,]?\s*(\d{4})$',
    ).firstMatch(value);
    if (match == null) return null;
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
    final day = int.tryParse(match.group(1)!);
    final month = months[match.group(2)!.substring(0, 3).toLowerCase()];
    final year = int.tryParse(match.group(3)!);
    if (day == null || month == null || year == null) return null;
    return _validDate(year, month, day);
  }

  double? _parseNumber(String value) {
    var cleaned = value.replaceAll(RegExp(r'[^\d.,-]'), '');
    final comma = cleaned.lastIndexOf(',');
    final dot = cleaned.lastIndexOf('.');
    if (comma >= 0 && dot >= 0) {
      cleaned = comma > dot
          ? cleaned.replaceAll('.', '').replaceFirst(',', '.')
          : cleaned.replaceAll(',', '');
    } else if (comma >= 0) {
      final decimalDigits = cleaned.length - comma - 1;
      cleaned = decimalDigits == 1 || decimalDigits == 2
          ? cleaned.replaceFirst(',', '.')
          : cleaned.replaceAll(',', '');
    }
    if (!RegExp(r'^-?\d+(?:\.\d+)?$').hasMatch(cleaned)) return null;
    return double.tryParse(cleaned);
  }

  static double calculateInrPerKg(double usdPerTonne, double usdInr) =>
      usdPerTonne * usdInr / 1000.0;

  DateTime? _validDate(int year, int month, int day) {
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    final date = DateTime(year, month, day);
    if (date.year != year || date.month != month || date.day != day) {
      return null;
    }
    return date;
  }

  String _dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  String _plainText(String html) => html
      .replaceAll(
        RegExp(r'<script\b[^>]*>[\s\S]*?</script>', caseSensitive: false),
        ' ',
      )
      .replaceAll(
        RegExp(r'<style\b[^>]*>[\s\S]*?</style>', caseSensitive: false),
        ' ',
      )
      .replaceAll(RegExp(r'<[^>]+>'), ' ')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&#160;', ' ')
      .replaceAll('\u00a0', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  void close() => _client.close();
}
