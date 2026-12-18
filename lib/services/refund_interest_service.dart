import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ReferenceInterestRateQuote {
  final double annualRatePercent;
  final String sourceLabel;
  final DateTime fetchedAt;
  final bool isLivePublicSource;

  const ReferenceInterestRateQuote({
    required this.annualRatePercent,
    required this.sourceLabel,
    required this.fetchedAt,
    required this.isLivePublicSource,
  });
}

/// Provides a transparent annual reference interest rate for Refund Tracker
/// opportunity-cost estimates.
///
/// Queries the free public World Bank India Deposit Interest Rate API
/// (`FR.INR.DPST`) if reachable; otherwise returns a clearly labeled
/// indicative/editable default (`6.00% p.a.`) with source and timestamp.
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
        isLivePublicSource: savedSource.contains('World Bank'),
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

  /// Fetches the latest non-null World Bank public India deposit rate
  /// (`FR.INR.DPST`). Falls back cleanly without throwing on offline/timeout.
  Future<ReferenceInterestRateQuote> fetchPublicReferenceRate() async {
    try {
      final uri = Uri.parse(
        'https://api.worldbank.org/v2/country/IND/indicator/FR.INR.DPST?format=json&per_page=5',
      );
      final response = await _client
          .get(uri)
          .timeout(const Duration(seconds: 4));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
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
                      'World Bank Public India Deposit Rate ($year, editable)',
                  fetchedAt: now,
                  isLivePublicSource: true,
                );
                final prefs = await SharedPreferences.getInstance();
                await prefs.setDouble(_prefRateKey, rate);
                await prefs.setString(_prefSourceKey, quote.sourceLabel);
                await prefs.setString(_prefDateKey, now.toIso8601String());
                return quote;
              }
            }
          }
        }
      }
    } catch (_) {
      // Offline or blocked network: fall through to saved or indicative default.
    }
    return getSavedOrIndicativeRate();
  }
}
