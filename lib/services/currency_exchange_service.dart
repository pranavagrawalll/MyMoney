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

class CurrencyMetadata {
  final String code;
  final String symbol;
  final String name;
  final String country;

  const CurrencyMetadata({
    required this.code,
    required this.symbol,
    required this.name,
    required this.country,
  });

  /// Full dropdown label, e.g. `₹ INR — Indian Rupee (India)`.
  String get displayLabel {
    final prefix = symbol == code ? code : '$symbol $code';
    return '$prefix — $name ($country)';
  }

  /// Compact label for favorite chips, e.g. `₹ INR · India`.
  String get chipLabel {
    final prefix = symbol == code ? code : '$symbol $code';
    return '$prefix · $country';
  }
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
    'AED',
    'SGD',
    'AUD',
    'CAD',
    'CHF',
  ];

  static const Map<String, CurrencyMetadata> currencyMetadata = {
    'INR': CurrencyMetadata(
      code: 'INR',
      symbol: '₹',
      name: 'Indian Rupee',
      country: 'India',
    ),
    'USD': CurrencyMetadata(
      code: 'USD',
      symbol: '\$',
      name: 'US Dollar',
      country: 'United States',
    ),
    'GBP': CurrencyMetadata(
      code: 'GBP',
      symbol: '£',
      name: 'British Pound',
      country: 'United Kingdom',
    ),
    'EUR': CurrencyMetadata(
      code: 'EUR',
      symbol: '€',
      name: 'Euro',
      country: 'Eurozone',
    ),
    'JPY': CurrencyMetadata(
      code: 'JPY',
      symbol: '¥',
      name: 'Japanese Yen',
      country: 'Japan',
    ),
    'AED': CurrencyMetadata(
      code: 'AED',
      symbol: 'د.إ',
      name: 'UAE Dirham',
      country: 'UAE',
    ),
    'CAD': CurrencyMetadata(
      code: 'CAD',
      symbol: 'C\$',
      name: 'Canadian Dollar',
      country: 'Canada',
    ),
    'AUD': CurrencyMetadata(
      code: 'AUD',
      symbol: 'A\$',
      name: 'Australian Dollar',
      country: 'Australia',
    ),
    'CHF': CurrencyMetadata(
      code: 'CHF',
      symbol: 'CHF',
      name: 'Swiss Franc',
      country: 'Switzerland',
    ),
    'SGD': CurrencyMetadata(
      code: 'SGD',
      symbol: 'S\$',
      name: 'Singapore Dollar',
      country: 'Singapore',
    ),
    'CNY': CurrencyMetadata(
      code: 'CNY',
      symbol: '¥',
      name: 'Chinese Yuan',
      country: 'China',
    ),
    'HKD': CurrencyMetadata(
      code: 'HKD',
      symbol: 'HK\$',
      name: 'Hong Kong Dollar',
      country: 'Hong Kong',
    ),
    'NZD': CurrencyMetadata(
      code: 'NZD',
      symbol: 'NZ\$',
      name: 'New Zealand Dollar',
      country: 'New Zealand',
    ),
    'SEK': CurrencyMetadata(
      code: 'SEK',
      symbol: 'kr',
      name: 'Swedish Krona',
      country: 'Sweden',
    ),
    'NOK': CurrencyMetadata(
      code: 'NOK',
      symbol: 'kr',
      name: 'Norwegian Krone',
      country: 'Norway',
    ),
    'DKK': CurrencyMetadata(
      code: 'DKK',
      symbol: 'kr',
      name: 'Danish Krone',
      country: 'Denmark',
    ),
    'KRW': CurrencyMetadata(
      code: 'KRW',
      symbol: '₩',
      name: 'South Korean Won',
      country: 'South Korea',
    ),
    'THB': CurrencyMetadata(
      code: 'THB',
      symbol: '฿',
      name: 'Thai Baht',
      country: 'Thailand',
    ),
    'MYR': CurrencyMetadata(
      code: 'MYR',
      symbol: 'RM',
      name: 'Malaysian Ringgit',
      country: 'Malaysia',
    ),
    'IDR': CurrencyMetadata(
      code: 'IDR',
      symbol: 'Rp',
      name: 'Indonesian Rupiah',
      country: 'Indonesia',
    ),
    'PHP': CurrencyMetadata(
      code: 'PHP',
      symbol: '₱',
      name: 'Philippine Peso',
      country: 'Philippines',
    ),
    'ZAR': CurrencyMetadata(
      code: 'ZAR',
      symbol: 'R',
      name: 'South African Rand',
      country: 'South Africa',
    ),
    'BRL': CurrencyMetadata(
      code: 'BRL',
      symbol: 'R\$',
      name: 'Brazilian Real',
      country: 'Brazil',
    ),
    'MXN': CurrencyMetadata(
      code: 'MXN',
      symbol: 'Mex\$',
      name: 'Mexican Peso',
      country: 'Mexico',
    ),
    'PLN': CurrencyMetadata(
      code: 'PLN',
      symbol: 'zł',
      name: 'Polish Zloty',
      country: 'Poland',
    ),
    'TRY': CurrencyMetadata(
      code: 'TRY',
      symbol: '₺',
      name: 'Turkish Lira',
      country: 'Turkey',
    ),
    'CZK': CurrencyMetadata(
      code: 'CZK',
      symbol: 'Kč',
      name: 'Czech Koruna',
      country: 'Czechia',
    ),
    'HUF': CurrencyMetadata(
      code: 'HUF',
      symbol: 'Ft',
      name: 'Hungarian Forint',
      country: 'Hungary',
    ),
    'ILS': CurrencyMetadata(
      code: 'ILS',
      symbol: '₪',
      name: 'Israeli Shekel',
      country: 'Israel',
    ),
    'RON': CurrencyMetadata(
      code: 'RON',
      symbol: 'lei',
      name: 'Romanian Leu',
      country: 'Romania',
    ),
    'ISK': CurrencyMetadata(
      code: 'ISK',
      symbol: 'kr',
      name: 'Icelandic Krona',
      country: 'Iceland',
    ),
    'BGN': CurrencyMetadata(
      code: 'BGN',
      symbol: 'лв',
      name: 'Bulgarian Lev',
      country: 'Bulgaria',
    ),
    'SAR': CurrencyMetadata(
      code: 'SAR',
      symbol: '﷼',
      name: 'Saudi Riyal',
      country: 'Saudi Arabia',
    ),
    'QAR': CurrencyMetadata(
      code: 'QAR',
      symbol: 'QR',
      name: 'Qatari Riyal',
      country: 'Qatar',
    ),
    'KWD': CurrencyMetadata(
      code: 'KWD',
      symbol: 'KD',
      name: 'Kuwaiti Dinar',
      country: 'Kuwait',
    ),
    'OMR': CurrencyMetadata(
      code: 'OMR',
      symbol: 'OMR',
      name: 'Omani Rial',
      country: 'Oman',
    ),
    'BHD': CurrencyMetadata(
      code: 'BHD',
      symbol: 'BD',
      name: 'Bahraini Dinar',
      country: 'Bahrain',
    ),
    'VND': CurrencyMetadata(
      code: 'VND',
      symbol: '₫',
      name: 'Vietnamese Dong',
      country: 'Vietnam',
    ),
    'TWD': CurrencyMetadata(
      code: 'TWD',
      symbol: 'NT\$',
      name: 'New Taiwan Dollar',
      country: 'Taiwan',
    ),
  };

  static const Map<String, String> currencyNames = {
    'INR': 'Indian Rupee',
    'USD': 'US Dollar',
    'EUR': 'Euro',
    'GBP': 'British Pound',
    'JPY': 'Japanese Yen',
    'AED': 'UAE Dirham',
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

  static CurrencyMetadata metadataFor(String code) {
    final upper = code.trim().toUpperCase();
    return currencyMetadata[upper] ??
        CurrencyMetadata(
          code: upper,
          symbol: upper,
          name: currencyNames[upper] ?? upper,
          country: 'Global',
        );
  }

  static String formatCurrencyLabel(String code) =>
      metadataFor(code).displayLabel;

  static String formatCurrencyChipLabel(String code) =>
      metadataFor(code).chipLabel;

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
