import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:mymoney/services/market_proxy_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ReferenceInterestRateQuote {
  final double annualRatePercent;
  final String sourceLabel;
  final DateTime fetchedAt;
  final bool isLivePublicSource;
  final bool wasFetchedNow;

  const ReferenceInterestRateQuote({
    required this.annualRatePercent,
    required this.sourceLabel,
    required this.fetchedAt,
    required this.isLivePublicSource,
    this.wasFetchedNow = false,
  });
}

/// Provides a transparent annual reference interest rate for Refund Tracker
/// opportunity-cost estimates.
///
/// Queries public India deposit-rate references through the CORS-safe market
/// proxy, then returns a clearly labeled editable fallback if both fail.
class RefundInterestService {
  static const double defaultIndicativeRate = 6.0;
  static const String _prefRateKey = 'mymoney_refund_reference_rate';
  static const String _prefSourceKey = 'mymoney_refund_reference_source';
  static const String _prefDateKey = 'mymoney_refund_reference_date';

  final http.Client _client;

  RefundInterestService({http.Client? client})
    : _client = client ?? http.Client();

  void close() => _client.close();

  Future<ReferenceInterestRateQuote> getSavedOrIndicativeRate() async {
    final prefs = await SharedPreferences.getInstance();
    final savedRate = prefs.getDouble(_prefRateKey);
    final savedSource = prefs.getString(_prefSourceKey);
    final savedDate = prefs.getString(_prefDateKey);
    if (savedRate != null && savedSource != null && savedDate != null) {
      return ReferenceInterestRateQuote(
        annualRatePercent: savedRate,
        sourceLabel: savedSource,
        fetchedAt: DateTime.tryParse(savedDate) ?? DateTime.now(),
        isLivePublicSource:
            savedSource.startsWith('Reserve Bank of India') ||
            savedSource.startsWith('World Bank') ||
            savedSource.startsWith('State Bank of India'),
      );
    }
    return ReferenceInterestRateQuote(
      annualRatePercent: defaultIndicativeRate,
      sourceLabel: 'Indicative default benchmark (6.00% p.a., editable)',
      fetchedAt: DateTime.now(),
      isLivePublicSource: false,
    );
  }

  Future<void> saveUserOverrideRate(double annualRatePercent) async {
    final prefs = await SharedPreferences.getInstance();
    final safe = annualRatePercent.clamp(0.0, 50.0).toDouble();
    await prefs.setDouble(_prefRateKey, safe);
    await prefs.setString(
      _prefSourceKey,
      'Custom user reference rate (indicative, ${safe.toStringAsFixed(2)}% p.a.)',
    );
    await prefs.setString(_prefDateKey, DateTime.now().toIso8601String());
  }

  /// Tries RBI policy rates before the World Bank and SBI deposit benchmarks.
  /// Browser requests go through `market-proxy`; offline and timeout cases
  /// return the saved or indicative benchmark without throwing.
  Future<ReferenceInterestRateQuote> fetchPublicReferenceRate() async {
    final quote =
        await _fetchRbiBenchmark() ??
        await _fetchWorldBankRate() ??
        await _fetchSbiSavingsRate();
    if (quote != null) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setDouble(_prefRateKey, quote.annualRatePercent);
        await prefs.setString(_prefSourceKey, quote.sourceLabel);
        await prefs.setString(_prefDateKey, quote.fetchedAt.toIso8601String());
      } catch (_) {
        // A public quote remains useful even if local preferences are read-only.
      }
      return quote;
    }
    return getSavedOrIndicativeRate();
  }

  Future<ReferenceInterestRateQuote?> _fetchRbiBenchmark() async {
    try {
      final response = await MarketProxyClient.getReferenceInterestRate(_client)
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return null;
      final decoded = _decodeJson(response.body);
      if (decoded is Map<String, dynamic> && decoded['ok'] == true) {
        final rate = decoded['rate'];
        final sourceName = decoded['sourceName']?.toString();
        if (rate is num &&
            rate.isFinite &&
            rate > 0 &&
            rate < 40 &&
            sourceName != null &&
            sourceName.isNotEmpty) {
          return ReferenceInterestRateQuote(
            annualRatePercent: rate.toDouble(),
            sourceLabel: '$sourceName (editable)',
            fetchedAt:
                DateTime.tryParse(decoded['fetchedAt']?.toString() ?? '') ??
                DateTime.now(),
            isLivePublicSource: true,
            wasFetchedNow: true,
          );
        }
      }

      final text = response.body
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
          .replaceAll(RegExp(r'\s+'), ' ');
      for (final (label, source) in [
        (
          'Policy Repo Rate',
          'Reserve Bank of India Policy Repo Rate (editable)',
        ),
        ('Bank Rate', 'Reserve Bank of India Bank Rate (editable)'),
      ]) {
        final match = RegExp(
          '${RegExp.escape(label)}[^\\d]{0,100}(\\d{1,2}(?:\\.\\d{1,2})?)\\s*%',
          caseSensitive: false,
        ).firstMatch(text);
        final rate = double.tryParse(match?.group(1) ?? '');
        if (rate != null && rate.isFinite && rate > 0 && rate < 40) {
          return ReferenceInterestRateQuote(
            annualRatePercent: rate,
            sourceLabel: source,
            fetchedAt: DateTime.now(),
            isLivePublicSource: true,
            wasFetchedNow: true,
          );
        }
      }
    } catch (_) {
      // Try the World Bank and bank-deposit sources next.
    }
    return null;
  }

  Future<ReferenceInterestRateQuote?> _fetchWorldBankRate() async {
    try {
      final uri = Uri.parse(
        'https://api.worldbank.org/v2/country/IND/indicator/FR.INR.DPST?format=json&per_page=60',
      );
      final response = await MarketProxyClient.get(
        _client,
        uri,
        headers: const {
          'Accept': 'application/json',
          'User-Agent': 'MyMoneyRefundTracker/1.0',
        },
      ).timeout(const Duration(seconds: 14));
      if (response.statusCode == 200) {
        final decoded = _decodeJson(response.body);
        if (decoded is List && decoded.length >= 2 && decoded[1] is List) {
          for (final entry in (decoded[1] as List)) {
            if (entry is Map && entry['value'] is num) {
              final rate = (entry['value'] as num).toDouble();
              final year = entry['date']?.toString() ?? 'latest';
              if (rate.isFinite && rate > 0 && rate < 40) {
                final now = DateTime.now();
                final quote = ReferenceInterestRateQuote(
                  annualRatePercent: rate,
                  sourceLabel:
                      'World Bank India Deposit Interest Rate ($year, editable)',
                  fetchedAt: now,
                  isLivePublicSource: true,
                  wasFetchedNow: true,
                );
                return quote;
              }
            }
          }
        }
      }
    } catch (_) {
      // Offline or blocked source: try the next public reference.
    }
    return null;
  }

  Future<ReferenceInterestRateQuote?> _fetchSbiSavingsRate() async {
    try {
      final response = await MarketProxyClient.get(
        _client,
        Uri.parse('https://sbi.co.in/web/interest-rates/savings-bank-deposits'),
        headers: const {
          'Accept': 'text/html,application/xhtml+xml,*/*;q=0.8',
          'User-Agent': 'MyMoneyRefundTracker/1.0',
        },
      ).timeout(const Duration(seconds: 14));
      if (response.statusCode != 200) return null;
      final text = response.body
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
          .replaceAll('&amp;', '&')
          .replaceAll(RegExp(r'\s+'), ' ')
          .toLowerCase();
      final rateMatch = RegExp(
        r'(?:savings\s+(?:bank\s+)?(?:deposits?|accounts?))[^%]{0,180}?(\d+(?:\.\d+)?)\s*%',
      ).firstMatch(text);
      final rate = double.tryParse(rateMatch?.group(1) ?? '');
      if (rate == null || !rate.isFinite || rate <= 0 || rate >= 40) {
        return null;
      }
      return ReferenceInterestRateQuote(
        annualRatePercent: rate,
        sourceLabel: 'State Bank of India Savings Bank Deposit Rate (editable)',
        fetchedAt: DateTime.now(),
        isLivePublicSource: true,
        wasFetchedNow: true,
      );
    } catch (_) {
      return null;
    }
  }

  dynamic _decodeJson(String body) {
    try {
      return jsonDecode(body);
    } catch (_) {
      return null;
    }
  }
}
