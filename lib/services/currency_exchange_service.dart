import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class CurrencyRateSnapshot {
  final String base;
  final String rateDate;
  final Map<String, double> rates;
  final DateTime fetchedAt;
  final bool isFromCache;

  const CurrencyRateSnapshot({
    required this.base,
    required this.rateDate,
    required this.rates,
    required this.fetchedAt,
    this.isFromCache = false,
  });

  double? rateFor(String target) {
    final code = target.toUpperCase();
    if (code == base.toUpperCase()) return 1.0;
    return rates[code];
  }

  Map<String, dynamic> toJson() => {
    'base': base,
    'rateDate': rateDate,
    'rates': rates,
    'fetchedAt': fetchedAt.toIso8601String(),
  };

  factory CurrencyRateSnapshot.fromJson(
    Map<String, dynamic> json, {
    bool isFromCache = true,
  }) {
    final rawRates = json['rates'] as Map<String, dynamic>? ?? const {};
    return CurrencyRateSnapshot(
      base: (json['base']?.toString() ?? 'USD').toUpperCase(),
      rateDate: json['rateDate']?.toString() ?? '',
      rates: {
        for (final entry in rawRates.entries)
          if (entry.value is num)
            entry.key.toUpperCase(): (entry.value as num).toDouble(),
      },
      fetchedAt:
          DateTime.tryParse(json['fetchedAt']?.toString() ?? '') ??
          DateTime.now(),
      isFromCache: isFromCache,
    );
  }
}

class CurrencyDeltaComparison {
  final int daysAgo;
  final double historicalRate;
  final double absoluteChange;
  final double percentChange;

  const CurrencyDeltaComparison({
    required this.daysAgo,
    required this.historicalRate,
    required this.absoluteChange,
    required this.percentChange,
  });

  bool get isUp => absoluteChange >= 0;
}

/// Free no-key live currency exchanger backed by Frankfurter API
/// (`https://api.frankfurter.dev/v1/...`), with local offline cache and
/// historical 1D / 7D / 30D comparison deltas.
class CurrencyExchangeService {
  CurrencyExchangeService({http.Client? client})
    : _client = client ?? http.Client(),
      _ownsClient = client == null;

  final http.Client _client;
  final bool _ownsClient;

  static const String baseUrl = 'https://api.frankfurter.dev/v1';
  static const String _cacheKeyPrefix = 'mymoney_fx_cache_v1_';
  static const String _favoritesKey = 'mymoney_fx_favorites_v1';

  static const List<String> defaultFavorites = [
    'INR',
    'USD',
    'EUR',
    'GBP',
    'JPY',
    'SGD',
    'AUD',
    'CAD',
    'CHF',
  ];

  static const Map<String, String> currencyNames = {
    'INR': 'Indian Rupee',
    'USD': 'US Dollar',
    'EUR': 'Euro',
    'GBP': 'British Pound',
    'JPY': 'Japanese Yen',
    'SGD': 'Singapore Dollar',
    'AUD': 'Australian Dollar',
    'CAD': 'Canadian Dollar',
    'CHF': 'Swiss Franc',
    'CNY': 'Chinese Yuan',
    'HKD': 'Hong Kong Dollar',
    'NZD': 'New Zealand Dollar',
    'SEK': 'Swedish Krona',
    'KRW': 'South Korean Won',
    'THB': 'Thai Baht',
    'MYR': 'Malaysian Ringgit',
    'IDR': 'Indonesian Rupiah',
    'ZAR': 'South African Rand',
    'BRL': 'Brazilian Real',
    'MXN': 'Mexican Peso',
  };

  void close() {
    if (_ownsClient) _client.close();
  }

  /// Fetches live rates for [baseCurrency] and falls back to the cached
  /// snapshot when offline.
  Future<CurrencyRateSnapshot?> fetchLatestRates({
    String baseCurrency = 'USD',
  }) async {
    final base = baseCurrency.toUpperCase();
    try {
      final uri = Uri.parse('$baseUrl/latest?base=$base');
      final res = await _client.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final rawRates = decoded['rates'] as Map<String, dynamic>? ?? const {};
        final rates = <String, double>{
          base: 1.0,
          for (final entry in rawRates.entries)
            if (entry.value is num)
              entry.key.toUpperCase(): (entry.value as num).toDouble(),
        };
        final snapshot = CurrencyRateSnapshot(
          base: base,
          rateDate: decoded['date']?.toString() ?? '',
          rates: rates,
          fetchedAt: DateTime.now(),
          isFromCache: false,
        );
        await _saveCache(snapshot);
        return snapshot;
      }
    } catch (_) {
      // Fall back to local offline cache below.
    }
    return loadCachedRates(baseCurrency: base);
  }

  /// Fetches a historical comparison delta for 1D, 7D, or 30D ago.
  Future<CurrencyDeltaComparison?> fetchHistoricalDelta({
    required String baseCurrency,
    required String targetCurrency,
    required double currentRate,
    required int daysAgo,
    DateTime? asOf,
  }) async {
    final base = baseCurrency.toUpperCase();
    final target = targetCurrency.toUpperCase();
    if (base == target || currentRate <= 0 || daysAgo <= 0) return null;

    final referenceDate = (asOf ?? DateTime.now()).subtract(
      Duration(days: daysAgo),
    );
    final dateStr =
        '${referenceDate.year}-${referenceDate.month.toString().padLeft(2, '0')}-${referenceDate.day.toString().padLeft(2, '0')}';

    try {
      final uri = Uri.parse('$baseUrl/$dateStr?base=$base&symbols=$target');
      final res = await _client.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      final rates = decoded['rates'] as Map<String, dynamic>?;
      final hist = (rates?[target] as num?)?.toDouble();
      if (hist == null || hist <= 0) return null;
      final diff = currentRate - hist;
      final pct = (diff / hist) * 100.0;
      return CurrencyDeltaComparison(
        daysAgo: daysAgo,
        historicalRate: hist,
        absoluteChange: diff,
        percentChange: pct,
      );
    } catch (_) {
      return null;
    }
  }

  Future<CurrencyRateSnapshot?> loadCachedRates({
    String baseCurrency = 'USD',
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_cacheKeyPrefix${baseCurrency.toUpperCase()}');
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return CurrencyRateSnapshot.fromJson(decoded, isFromCache: true);
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveCache(CurrencyRateSnapshot snapshot) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_cacheKeyPrefix${snapshot.base}',
      jsonEncode(snapshot.toJson()),
    );
  }

  static Future<List<String>> loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_favoritesKey);
    if (list == null || list.isEmpty) return List.of(defaultFavorites);
    return list;
  }

  static Future<void> toggleFavorite(String currencyCode) async {
    final code = currencyCode.toUpperCase();
    final prefs = await SharedPreferences.getInstance();
    final list = (await loadFavorites()).toList();
    if (list.contains(code)) {
      if (list.length > 2) list.remove(code);
    } else {
      list.add(code);
    }
    await prefs.setStringList(_favoritesKey, list);
  }
}
