import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/services/copper_benchmark_service.dart';
import 'package:mymoney/services/market_proxy_client.dart';

class StockSearchResult {
  final String symbol;
  final String exchange;
  final String title;
  final String entityType;

  const StockSearchResult({
    required this.symbol,
    required this.exchange,
    required this.title,
    this.entityType = 'Stocks',
  });

  String get normalizedTicker =>
      exchange.toUpperCase() == 'BSE' ? '$symbol.BO' : '$symbol.NS';
}

class MutualFundSearchResult {
  final String schemeCode;
  final String schemeName;

  const MutualFundSearchResult({
    required this.schemeCode,
    required this.schemeName,
  });
}

class HistoricalPricePoint {
  final DateTime date;
  final double price;
  final double? open;
  final double? high;
  final double? low;
  final double? volume;
  final bool isIntraday;
  final String assetType;
  final String purity;
  final String source;
  final String market;
  final String? symbol;
  final String currency;

  const HistoricalPricePoint({
    required this.date,
    required this.price,
    this.open,
    this.high,
    this.low,
    this.volume,
    this.isIntraday = false,
    required this.assetType,
    required this.purity,
    required this.source,
    required this.market,
    this.symbol,
    this.currency = 'INR',
  });

  double get close => price;

  bool get hasOhlc =>
      open != null &&
      high != null &&
      low != null &&
      open! > 0 &&
      high! > 0 &&
      low! > 0;
}

class HistoricalPriceLookupResult {
  final HistoricalPricePoint point;
  final DateTime requestedDate;
  final bool carriedForward;

  const HistoricalPriceLookupResult({
    required this.point,
    required this.requestedDate,
    required this.carriedForward,
  });
}

class InvestmentHistoricalPriceService {
  InvestmentHistoricalPriceService({http.Client? client, AppDatabase? database})
    : _client = client ?? http.Client(),
      _database = database ?? AppDatabase.instance;

  final http.Client _client;
  final AppDatabase _database;

  static const _base = 'https://trackliveprice.com/api';
  static const _goldPurities = <String, String>{
    '24K': '999',
    '22K': '916',
    '18K': '750',
  };
  static DateTime? _lastAutoSyncAt;

  final Map<String, DateTime> _lastFetchByKey = {};
  final Map<String, List<HistoricalPricePoint>> _memory = {};
  final Map<String, DateTime> _stockLastFetch = {};
  final Map<String, List<HistoricalPricePoint>> _stockMemory = {};
  DateTime? _copperLastFetch;
  List<HistoricalPricePoint>? _copperMemory;

  static String encodeSourceWithOhlc(
    String cleanSource, {
    double? open,
    double? high,
    double? low,
    double? volume,
  }) {
    final stripped = stripOhlcMetadata(cleanSource);
    if (open == null || high == null || low == null) return stripped;
    final volStr = volume == null ? '' : '|${volume.toStringAsFixed(0)}';
    return '$stripped [OHLC:${open.toStringAsFixed(4)}|${high.toStringAsFixed(4)}|${low.toStringAsFixed(4)}$volStr]';
  }

  static String stripOhlcMetadata(String source) =>
      source.replaceAll(RegExp(r'\s*\[OHLC:[^\]]+\]'), '').trim();

  static ({double? open, double? high, double? low, double? volume})
  parseOhlcMetadata(String source) {
    final match = RegExp(
      r'\[OHLC:([0-9.]+)\|([0-9.]+)\|([0-9.]+)(?:\|([0-9.]+))?\]',
    ).firstMatch(source);
    if (match == null) {
      return (open: null, high: null, low: null, volume: null);
    }
    return (
      open: double.tryParse(match.group(1)!),
      high: double.tryParse(match.group(2)!),
      low: double.tryParse(match.group(3)!),
      volume: match.group(4) == null ? null : double.tryParse(match.group(4)!),
    );
  }

  /// Syncs everyday Gold (24K/22K/18K), Silver (999), and LME Copper history
  /// automatically so historical dates have rates stored even on days the app
  /// was not manually opened.
  Future<void> ensureDailyHistorySynced({bool force = false}) async {
    final now = DateTime.now();
    final minInterval =
        (now.weekday >= DateTime.monday && now.weekday <= DateTime.friday)
        ? const Duration(minutes: 45)
        : const Duration(hours: 6);
    if (!force &&
        _lastAutoSyncAt != null &&
        now.difference(_lastAutoSyncAt!) < minInterval) {
      return;
    }
    _lastAutoSyncAt = now;

    await Future.wait([
      loadSeries(
        assetType: 'Gold',
        purity: '24K',
        forceRefresh: force,
      ).catchError((_) => <HistoricalPricePoint>[]),
      loadSeries(
        assetType: 'Gold',
        purity: '22K',
        forceRefresh: force,
      ).catchError((_) => <HistoricalPricePoint>[]),
      loadSeries(
        assetType: 'Gold',
        purity: '18K',
        forceRefresh: force,
      ).catchError((_) => <HistoricalPricePoint>[]),
      loadSeries(
        assetType: 'Silver',
        purity: '999',
        forceRefresh: force,
      ).catchError((_) => <HistoricalPricePoint>[]),
      loadCopperSeries(forceRefresh: force)
          .catchError((_) => <HistoricalPricePoint>[]),
    ]);
  }

  Future<double?> getRateForDate({
    required String assetType,
    required DateTime date,
    String purity = '24K',
  }) async {
    final result = await getRateForDateResult(
      assetType: assetType,
      date: date,
      purity: purity,
    );
    return result?.point.price;
  }

  /// Returns an exact published rate where available. If IBJA did not publish
  /// on the selected date (weekends/holidays or a delayed publication), the
  /// most recent published rate up to 5 calendar days earlier is returned
  /// with [HistoricalPriceLookupResult.carriedForward] set to true.
  Future<HistoricalPriceLookupResult?> getRateForDateResult({
    required String assetType,
    required DateTime date,
    String purity = '24K',
    bool fetchIfMissing = true,
  }) async {
    final requested = DateTime(date.year, date.month, date.day);
    final normalizedType = assetType.toLowerCase() == 'gold'
        ? 'Gold'
        : 'Silver';
    final normalizedPurity = normalizedType == 'Silver' ? '999' : purity;

    List<HistoricalPricePoint> points = await readStoredSeries(
      assetType: normalizedType,
      purity: normalizedPurity,
    );

    final hasExactStored = points.any(
      (point) =>
          point.date.year == requested.year &&
          point.date.month == requested.month &&
          point.date.day == requested.day,
    );

    if (fetchIfMissing && !hasExactStored) {
      try {
        points = await loadSeries(
          assetType: normalizedType,
          purity: normalizedPurity,
          forceRefresh: true,
        );
      } catch (_) {
        // Keep stored series on failure.
      }
    }

    final exact = points.where(
      (point) =>
          point.date.year == requested.year &&
          point.date.month == requested.month &&
          point.date.day == requested.day,
    );
    if (exact.isNotEmpty) {
      return HistoricalPriceLookupResult(
        point: exact.last,
        requestedDate: requested,
        carriedForward: false,
      );
    }

    final eligible =
        points
            .where(
              (point) =>
                  !point.date.isAfter(requested) &&
                  requested.difference(point.date).inDays <= 5,
            )
            .toList()
          ..sort((a, b) => b.date.compareTo(a.date));
    if (eligible.isEmpty) return null;

    return HistoricalPriceLookupResult(
      point: eligible.first,
      requestedDate: requested,
      carriedForward: true,
    );
  }

  /// Auto-fetches and returns a stock's price for a specific transaction date
  /// using Groww's public charting API (with SQLite history persistence).
  Future<HistoricalPriceLookupResult?> getStockRateForDateResult({
    required String symbol,
    required DateTime date,
  }) async {
    final resolved = await resolveStockSymbol(symbol);
    final requested = DateTime(date.year, date.month, date.day);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final ageDays = today.difference(requested).inDays;

    List<HistoricalPricePoint> points = await readStoredStockSeries(
      symbol: resolved,
    );
    final hasExact = points.any(
      (p) =>
          p.date.year == requested.year &&
          p.date.month == requested.month &&
          p.date.day == requested.day,
    );
    final earliestStored = points.isEmpty ? null : points.first.date;
    final needsOlderFetch =
        !hasExact &&
        (earliestStored == null || requested.isBefore(earliestStored));

    if (!hasExact || ageDays <= 1 || needsOlderFetch) {
      final range = ageDays <= 0
          ? '1D'
          : (ageDays <= 25 && !needsOlderFetch)
          ? '30D'
          : (ageDays <= 350 && !needsOlderFetch)
          ? '1Y'
          : 'All';
      try {
        final fetched = await loadStockSeries(
          symbol: resolved,
          range: range,
          forceRefresh: ageDays <= 1 || !hasExact,
        );
        if (range == '1D' && fetched.isNotEmpty && ageDays <= 0) {
          return HistoricalPriceLookupResult(
            point: fetched.last,
            requestedDate: requested,
            carriedForward: false,
          );
        }
        points = fetched.isNotEmpty
            ? fetched
            : await readStoredStockSeries(symbol: resolved);
      } catch (_) {
        // Fall back to stored series.
      }
    }

    final exact = points.where(
      (p) =>
          p.date.year == requested.year &&
          p.date.month == requested.month &&
          p.date.day == requested.day,
    );
    if (exact.isNotEmpty) {
      return HistoricalPriceLookupResult(
        point: exact.last,
        requestedDate: requested,
        carriedForward: false,
      );
    }

    final eligible =
        points
            .where(
              (p) =>
                  !p.date.isAfter(requested) &&
                  requested.difference(p.date).inDays <= 10,
            )
            .toList()
          ..sort((a, b) => b.date.compareTo(a.date));
    if (eligible.isEmpty) return null;

    return HistoricalPriceLookupResult(
      point: eligible.first,
      requestedDate: requested,
      carriedForward: true,
    );
  }

  /// Searches AMFI-sourced Mutual Fund schemes via free `api.mfapi.in`.
  Future<List<MutualFundSearchResult>> searchMutualFunds(String query) async {
    final clean = query.trim();
    if (clean.isEmpty) return [];
    final uri = Uri.https('api.mfapi.in', '/mf/search', {'q': clean});
    final response = await MarketProxyClient.get(
      _client,
      uri,
      headers: const {'Accept': 'application/json'},
    ).timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) {
      throw Exception(
        'Mutual fund search returned HTTP ${response.statusCode}.',
      );
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! List) return [];
    final results = <MutualFundSearchResult>[];
    for (final item in decoded.take(12)) {
      if (item is! Map) continue;
      final code = item['schemeCode']?.toString().trim();
      final name = item['schemeName']?.toString().trim();
      if (code != null && code.isNotEmpty && name != null && name.isNotEmpty) {
        results.add(MutualFundSearchResult(schemeCode: code, schemeName: name));
      }
    }
    return results;
  }

  /// Fetches historical daily NAVs for an Indian Mutual Fund scheme from
  /// `api.mfapi.in` and stores them in `investment_price_history`.
  Future<List<HistoricalPricePoint>> loadMutualFundSeries({
    required String schemeCode,
    bool forceRefresh = false,
  }) async {
    final cleanCode = schemeCode.trim();
    if (!RegExp(r'^\d+$').hasMatch(cleanCode)) {
      throw ArgumentError('Enter a valid AMFI scheme code (digits only).');
    }

    final cacheKey = 'MF:$cleanCode';
    final lastFetch = _stockLastFetch[cacheKey];
    final cached = _stockMemory[cacheKey];
    if (!forceRefresh &&
        cached != null &&
        lastFetch != null &&
        DateTime.now().difference(lastFetch) < const Duration(hours: 6)) {
      return cached;
    }

    try {
      final uri = Uri.https('api.mfapi.in', '/mf/$cleanCode');
      final response = await MarketProxyClient.get(
        _client,
        uri,
        headers: const {'Accept': 'application/json'},
      ).timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) {
        throw Exception('MFAPI returned HTTP ${response.statusCode}.');
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map || decoded['data'] is! List) {
        throw const FormatException('Unexpected mutual fund NAV response.');
      }
      final meta = decoded['meta'] is Map ? decoded['meta'] as Map : const {};
      final schemeName =
          meta['scheme_name']?.toString().trim() ?? 'Scheme $cleanCode';
      final rows = decoded['data'] as List;

      final points = <HistoricalPricePoint>[];
      for (final item in rows) {
        if (item is! Map) continue;
        final dateStr = item['date']?.toString().trim();
        final nav = double.tryParse(item['nav']?.toString().trim() ?? '');
        if (dateStr == null || nav == null || !nav.isFinite || nav <= 0) {
          continue;
        }
        final parts = dateStr.split('-');
        if (parts.length != 3) continue;
        final day = int.tryParse(parts[0]);
        final month = int.tryParse(parts[1]);
        final year = int.tryParse(parts[2]);
        if (day == null || month == null || year == null) continue;
        points.add(
          HistoricalPricePoint(
            date: DateTime(year, month, day),
            price: nav,
            assetType: 'Mutual Funds',
            purity: 'MF',
            source: 'AMFI • MFAPI ($schemeName)',
            market: 'INDIA',
            symbol: cleanCode,
            currency: 'INR',
          ),
        );
      }
      points.sort((a, b) => a.date.compareTo(b.date));
      if (points.isEmpty) {
        throw Exception('No NAV history found for scheme $cleanCode.');
      }

      // Persist recent 730 NAV points + any requested date window cleanly in SQLite.
      final db = await _database.database;
      final fetchedAt = DateTime.now().toIso8601String();
      final toPersist = points.length > 800
          ? points.sublist(points.length - 800)
          : points;
      await db.transaction((txn) async {
        for (final point in toPersist) {
          final day =
              '${point.date.year.toString().padLeft(4, '0')}-${point.date.month.toString().padLeft(2, '0')}-${point.date.day.toString().padLeft(2, '0')}';
          await txn.insert('investment_price_history', {
            'id': 'mf_${cleanCode}_$day',
            'asset_type': 'Mutual Funds',
            'asset_name': schemeName,
            'symbol': cleanCode,
            'market': 'INDIA',
            'purity': 'MF',
            'quote_side': 'NAV',
            'price': point.price,
            'currency': 'INR',
            'price_unit': 'unit',
            'source': point.source,
            'price_status': 'historical',
            'as_of': day,
            'fetched_at': fetchedAt,
            'granularity': 'daily',
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      });
      _stockMemory[cacheKey] = points;
      _stockLastFetch[cacheKey] = DateTime.now();
      return points;
    } catch (error) {
      final stored = await readStoredStockSeries(
        symbol: cleanCode,
        assetTypeLabel: 'Mutual Funds',
        purityLabel: 'MF',
      );
      if (stored.isNotEmpty) return stored;
      rethrow;
    }
  }

  Future<HistoricalPriceLookupResult?> getMutualFundNavForDateResult({
    required String schemeOrQuery,
    required DateTime date,
  }) async {
    String schemeCode = schemeOrQuery.trim();
    if (!RegExp(r'^\d+$').hasMatch(schemeCode)) {
      final matches = await searchMutualFunds(schemeCode);
      if (matches.isEmpty) return null;
      schemeCode = matches.first.schemeCode;
    }
    final requested = DateTime(date.year, date.month, date.day);
    final points = await loadMutualFundSeries(schemeCode: schemeCode);
    final exact = points.where(
      (p) =>
          p.date.year == requested.year &&
          p.date.month == requested.month &&
          p.date.day == requested.day,
    );
    if (exact.isNotEmpty) {
      return HistoricalPriceLookupResult(
        point: exact.last,
        requestedDate: requested,
        carriedForward: false,
      );
    }
    final eligible =
        points
            .where(
              (p) =>
                  !p.date.isAfter(requested) &&
                  requested.difference(p.date).inDays <= 10,
            )
            .toList()
          ..sort((a, b) => b.date.compareTo(a.date));
    if (eligible.isEmpty) return null;
    return HistoricalPriceLookupResult(
      point: eligible.first,
      requestedDate: requested,
      carriedForward: true,
    );
  }

  /// Normalizes bare symbols to Indian NSE tickers (`.NS`) while preserving
  /// explicit `.NS` / `.BO` / index prefixes.
  String normalizeIndianTicker(String input) {
    final value = input.trim().toUpperCase();
    if (!RegExp(r'^[A-Z0-9.^=_-]{1,24}$').hasMatch(value)) {
      throw ArgumentError(
        'Enter a valid ticker symbol (letters, numbers, . - ^ _ = only).',
      );
    }
    if (value.contains('.')) return value;
    if (value.startsWith('^') || value.contains('=')) return value;
    return '$value.NS';
  }

  /// Searches Groww's public stock catalog for stocks/ETFs matching [query].
  Future<List<StockSearchResult>> searchStocks(String query) async {
    final clean = query.trim();
    if (clean.isEmpty) return [];

    final uri = Uri.https(
      'groww.in',
      '/v1/api/search/v3/query/global/st_p_query',
      {'page': '0', 'query': clean, 'size': '8', 'web': 'true'},
    );
    final response = await MarketProxyClient.get(
      _client,
      uri,
      headers: const {
        'Accept': 'application/json',
        'User-Agent': 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 Chrome/131.0.0.0 Safari/537.36',
      },
    ).timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) {
      throw Exception('Stock search returned HTTP ${response.statusCode}.');
    }

    final decoded = jsonDecode(response.body);
    final content = decoded is Map
        ? (decoded['data'] is Map ? decoded['data']['content'] : null)
        : null;
    if (content is! List) return [];

    final results = <StockSearchResult>[];
    final seen = <String>{};
    for (final item in content) {
      if (item is! Map) continue;
      final entityType = item['entity_type']?.toString() ?? '';
      if (entityType != 'Stocks' && entityType != 'ETF') continue;
      final nse = item['nse_scrip_code']?.toString().trim();
      final bse = item['bse_scrip_code']?.toString().trim();
      final title =
          item['title']?.toString().trim() ??
          item['company_short_name']?.toString().trim() ??
          '';
      if (nse != null && nse.isNotEmpty) {
        final key = 'NSE:$nse';
        if (seen.add(key)) {
          results.add(
            StockSearchResult(
              symbol: nse,
              exchange: 'NSE',
              title: title,
              entityType: entityType,
            ),
          );
        }
      } else if (bse != null && bse.isNotEmpty) {
        final key = 'BSE:$bse';
        if (seen.add(key)) {
          results.add(
            StockSearchResult(
              symbol: bse,
              exchange: 'BSE',
              title: title,
              entityType: entityType,
            ),
          );
        }
      }
    }
    return results;
  }

  /// Resolves either an exact ticker (e.g. `RELIANCE`, `TCS.NS`, `500325.BO`)
  /// or a company name (e.g. `Tata Motors`, `HDFC Bank`) via Groww Search.
  Future<String> resolveStockSymbol(String input) async {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Enter a stock symbol or company name.');
    }
    final upper = trimmed.toUpperCase();
    if (RegExp(r'^[A-Z0-9._-]{1,24}$').hasMatch(upper) &&
        !trimmed.contains(' ')) {
      return normalizeIndianTicker(upper);
    }

    final matches = await searchStocks(trimmed);
    if (matches.isEmpty) {
      throw ArgumentError(
        'Could not find an NSE/BSE stock matching "$trimmed".',
      );
    }
    return matches.first.normalizedTicker;
  }

  ({String exchange, String scrip}) _growwTarget(String ticker) {
    final normalized = normalizeIndianTicker(ticker);
    if (normalized.endsWith('.BO')) {
      return (
        exchange: 'BSE',
        scrip: normalized.substring(0, normalized.length - 3),
      );
    }
    if (normalized.endsWith('.NS')) {
      return (
        exchange: 'NSE',
        scrip: normalized.substring(0, normalized.length - 3),
      );
    }
    return (exchange: 'NSE', scrip: normalized);
  }

  /// Fetches live/intraday (1D) or historical daily OHLCV candles from Groww's
  /// public charting endpoint (no API key required).
  List<HistoricalPricePoint>? readMemoryStockSeries({
    required String symbol,
    required String range,
    int intradayIntervalMinutes = 1,
  }) {
    final ticker = normalizeIndianTicker(symbol);
    final suffix = range == '1D' ? ':${intradayIntervalMinutes}m' : '';
    return _stockMemory['$ticker:$range$suffix'];
  }

  Future<List<HistoricalPricePoint>> loadStockSeries({
    required String symbol,
    String range = '6M',
    bool forceRefresh = false,
    String assetTypeLabel = 'Stocks',
    String purityLabel = 'CUSTOM',
    int intradayIntervalMinutes = 1,
  }) async {
    final ticker = normalizeIndianTicker(symbol);
    final is1D = range == '1D';
    final cacheKey = is1D
        ? '$ticker:$range:${intradayIntervalMinutes}m'
        : '$ticker:$range';
    final lastFetch = _stockLastFetch[cacheKey];
    final cached = _stockMemory[cacheKey];
    final ttl = is1D ? const Duration(seconds: 2) : const Duration(hours: 4);
    if (!forceRefresh &&
        cached != null &&
        lastFetch != null &&
        DateTime.now().difference(lastFetch) < ttl) {
      return cached;
    }

    final target = _growwTarget(ticker);
    final growwWindow = switch (range) {
      '1D' => 'daily',
      '30D' => '1m',
      'All' => 'all',
      _ => '1y',
    };
    final queryParams = is1D
        ? {'intervalInMinutes': '$intradayIntervalMinutes'}
        : {'intervalInDays': '1'};

    try {
      final uri = Uri.https(
        'groww.in',
        '/v1/api/charting_service/v2/chart/delayed/exchange/${target.exchange}/segment/CASH/${target.scrip}/$growwWindow',
        queryParams,
      );
      final response = await MarketProxyClient.get(
        _client,
        uri,
        headers: const {
          'Accept': 'application/json',
          'User-Agent': 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 Chrome/131.0.0.0 Safari/537.36',
        },
      ).timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) {
        throw Exception(
          'Groww returned HTTP ${response.statusCode} for $ticker.',
        );
      }

      final decoded = jsonDecode(response.body);
      final rawCandles = decoded is Map ? decoded['candles'] : null;
      if (rawCandles is! List) {
        throw FormatException(
          'Stock chart response for $ticker is incomplete.',
        );
      }

      final cleanSource = 'Groww • ${target.exchange} ${target.scrip}';
      final points = <HistoricalPricePoint>[];

      for (final entry in rawCandles) {
        if (entry is! List || entry.length < 5) continue;
        final ts = entry[0];
        final o = entry[1];
        final h = entry[2];
        final l = entry[3];
        final c = entry[4];
        final v = entry.length >= 6 ? entry[5] : null;
        if (ts is! num || o is! num || h is! num || l is! num || c is! num) {
          continue;
        }
        final close = c.toDouble();
        final open = o.toDouble();
        final high = h.toDouble();
        final low = l.toDouble();
        final volume = v is num ? v.toDouble() : null;
        if (!close.isFinite || close <= 0) continue;

        final dt = DateTime.fromMillisecondsSinceEpoch(
          ts.toInt() * 1000,
          isUtc: true,
        ).toLocal();
        final dateValue = is1D ? dt : DateTime(dt.year, dt.month, dt.day);

        points.add(
          HistoricalPricePoint(
            date: dateValue,
            price: close,
            open: open,
            high: high,
            low: low,
            volume: volume,
            isIntraday: is1D,
            assetType: assetTypeLabel,
            purity: purityLabel,
            source: cleanSource,
            market: target.exchange,
            symbol: ticker,
            currency: 'INR',
          ),
        );
      }

      points.sort((a, b) => a.date.compareTo(b.date));
      if (points.isEmpty) {
        throw Exception('No valid OHLC prices were returned for $ticker.');
      }

      final db = await _database.database;
      final fetchedAt = DateTime.now().toIso8601String();

      if (is1D) {
        // Persist today's aggregated daily OHLC bar so date-wise lookups for
        // today always have an up-to-date saved close without polluting daily
        // history with 5-minute rows.
        final first = points.first;
        final last = points.last;
        final dayOpen = first.open ?? first.price;
        final dayHigh = points.map((p) => p.high ?? p.price).reduce(math.max);
        final dayLow = points.map((p) => p.low ?? p.price).reduce(math.min);
        final dayClose = last.price;
        final hasAnyVol = points.any(
          (p) => p.volume != null && p.volume!.isFinite && p.volume! > 0,
        );
        final dayVol = hasAnyVol
            ? points.fold<double>(
                0.0,
                (sum, p) =>
                    sum +
                    ((p.volume != null && p.volume!.isFinite && p.volume! > 0)
                        ? p.volume!
                        : 0.0),
              )
            : null;
        final day =
            '${last.date.year.toString().padLeft(4, '0')}-${last.date.month.toString().padLeft(2, '0')}-${last.date.day.toString().padLeft(2, '0')}';

        await db.insert('investment_price_history', {
          'id': 'stock_${ticker.replaceAll(RegExp(r'[^A-Z0-9]'), '_')}_$day',
          'asset_type': assetTypeLabel,
          'asset_name': ticker,
          'symbol': ticker,
          'market': target.exchange,
          'purity': purityLabel,
          'quote_side': 'CLOSE',
          'price': dayClose,
          'currency': 'INR',
          'price_unit': 'INR',
          'source': encodeSourceWithOhlc(
            cleanSource,
            open: dayOpen,
            high: dayHigh,
            low: dayLow,
            volume: dayVol,
          ),
          'price_status': 'fresh',
          'as_of': day,
          'fetched_at': fetchedAt,
          'granularity': 'daily',
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      } else {
        // Persist up to the most recent 1500 daily trading bars in SQLite so
        // historical lookups across multiple years work offline too, while
        // returning the complete fetched series in memory.
        final toPersist = points.length > 1500
            ? points.sublist(points.length - 1500)
            : points;
        await db.transaction((txn) async {
          for (final point in toPersist) {
            final day =
                '${point.date.year.toString().padLeft(4, '0')}-${point.date.month.toString().padLeft(2, '0')}-${point.date.day.toString().padLeft(2, '0')}';
            await txn.insert('investment_price_history', {
              'id':
                  'stock_${ticker.replaceAll(RegExp(r'[^A-Z0-9]'), '_')}_$day',
              'asset_type': assetTypeLabel,
              'asset_name': ticker,
              'symbol': ticker,
              'market': target.exchange,
              'purity': purityLabel,
              'quote_side': 'CLOSE',
              'price': point.price,
              'currency': 'INR',
              'price_unit': 'INR',
              'source': encodeSourceWithOhlc(
                point.source,
                open: point.open,
                high: point.high,
                low: point.low,
                volume: point.volume,
              ),
              'price_status': 'historical',
              'as_of': day,
              'fetched_at': fetchedAt,
              'granularity': 'daily',
            }, conflictAlgorithm: ConflictAlgorithm.replace);
          }
        });
      }

      _stockMemory[cacheKey] = points;
      _stockLastFetch[cacheKey] = DateTime.now();
      return points;
    } catch (error) {
      if (!is1D) {
        final stored = await readStoredStockSeries(
          symbol: ticker,
          assetTypeLabel: assetTypeLabel,
          purityLabel: purityLabel,
        );
        if (stored.isNotEmpty) {
          _stockMemory[cacheKey] = stored;
          _stockLastFetch[cacheKey] = DateTime.now().subtract(
            const Duration(hours: 3, minutes: 50),
          );
          return stored;
        }
      }
      throw Exception(
        'Stock history unavailable and no saved local history exists for $ticker. $error',
      );
    }
  }

  Future<List<HistoricalPricePoint>> readStoredStockSeries({
    required String symbol,
    DateTime? from,
    DateTime? to,
    String assetTypeLabel = 'Stocks',
    String purityLabel = 'CUSTOM',
  }) async {
    final ticker = purityLabel == 'MF'
        ? symbol.trim()
        : normalizeIndianTicker(symbol);
    final db = await _database.database;
    final where = <String>['asset_type = ?', 'symbol = ?', 'purity = ?'];
    final args = <Object?>[assetTypeLabel, ticker, purityLabel];
    if (from != null) {
      where.add('DATE(as_of) >= DATE(?)');
      args.add(from.toIso8601String());
    }
    if (to != null) {
      where.add('DATE(as_of) <= DATE(?)');
      args.add(to.toIso8601String());
    }
    final rows = await db.query(
      'investment_price_history',
      where: where.join(' AND '),
      whereArgs: args,
      orderBy: 'as_of ASC',
    );
    return rows.map((row) {
      final rawSource = row['source'] as String? ?? 'Groww • NSE';
      final ohlc = parseOhlcMetadata(rawSource);
      return HistoricalPricePoint(
        date: DateTime.parse(row['as_of'] as String),
        price: (row['price'] as num).toDouble(),
        open: ohlc.open,
        high: ohlc.high,
        low: ohlc.low,
        volume: ohlc.volume,
        assetType: assetTypeLabel,
        purity: purityLabel,
        source: stripOhlcMetadata(rawSource),
        market: row['market'] as String? ?? 'NSE',
        symbol: row['symbol'] as String?,
        currency: row['currency'] as String? ?? 'INR',
      );
    }).toList();
  }

  Future<List<HistoricalPricePoint>> loadCopperSeries({
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh &&
        _copperMemory != null &&
        _copperLastFetch != null &&
        DateTime.now().difference(_copperLastFetch!) <
            const Duration(hours: 6)) {
      return _copperMemory!;
    }
    final copperService = CopperBenchmarkService(client: _client);
    try {
      final series = await copperService.fetchWithHistory();
      final db = await _database.database;
      const baseId = 'copper_lme_cash_inr_kg';

      String sourceText(CopperBenchmarkQuote q) =>
          '${q.sourceName}; '
          'Cash ${q.cashUsdPerTonne.toStringAsFixed(2)} USD/t';

      await db.transaction((txn) async {
        final latest = series.latest;
        await txn.insert('investment_price_cache', {
          'id': baseId,
          'asset_type': 'Copper',
          'asset_name': 'Copper Cathode Benchmark',
          'symbol': 'INDICATIVE',
          'market': 'GLOBAL:LME',
          'price': latest.inrPerKg,
          'currency': 'INR',
          'price_unit': 'kg',
          'source': sourceText(latest),
          'price_status': 'delayed',
          'as_of': latest.lmeDate.toIso8601String(),
          'fetched_at': latest.fetchedAt.toIso8601String(),
        }, conflictAlgorithm: ConflictAlgorithm.replace);

        for (final item in series.dailyQuotes) {
          final dayId =
              '${baseId}_${item.lmeDate.year}${item.lmeDate.month.toString().padLeft(2, '0')}${item.lmeDate.day.toString().padLeft(2, '0')}';
          await txn.insert('investment_price_history', {
            'id': dayId,
            'asset_type': 'Copper',
            'asset_name': 'Copper Cathode Benchmark',
            'symbol': 'INDICATIVE',
            'market': 'GLOBAL:LME',
            'purity': null,
            'quote_side': 'INDICATIVE',
            'price': item.inrPerKg,
            'currency': 'INR',
            'price_unit': 'kg',
            'source': sourceText(item),
            'price_status': 'delayed',
            'as_of': item.lmeDate.toIso8601String(),
            'fetched_at': item.fetchedAt.toIso8601String(),
            'granularity': 'daily',
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      });

      final points = series.dailyQuotes
          .map(
            (q) => HistoricalPricePoint(
              date: q.lmeDate,
              price: q.inrPerKg,
              assetType: 'Copper',
              purity: 'LME',
              source: q.sourceName,
              market: 'GLOBAL:LME',
              currency: 'INR',
            ),
          )
          .toList();
      _copperMemory = points;
      _copperLastFetch = DateTime.now();
      return points;
    } catch (_) {
      final stored = await readStoredCopperSeries();
      if (stored.isNotEmpty) return stored;
      rethrow;
    }
  }

  Future<List<HistoricalPricePoint>> readStoredCopperSeries({
    DateTime? from,
    DateTime? to,
  }) async {
    final db = await _database.database;
    final where = <String>['asset_type = ?', 'asset_name = ?', 'market = ?'];
    final args = <Object?>['Copper', 'Copper Cathode Benchmark', 'GLOBAL:LME'];
    if (from != null) {
      where.add('DATE(as_of) >= DATE(?)');
      args.add(from.toIso8601String());
    }
    if (to != null) {
      where.add('DATE(as_of) <= DATE(?)');
      args.add(to.toIso8601String());
    }
    final rows = await db.query(
      'investment_price_history',
      where: where.join(' AND '),
      whereArgs: args,
      orderBy: 'as_of ASC',
    );
    return rows.map((row) {
      final rawSource = row['source'] as String? ?? 'Westmetall LME';
      return HistoricalPricePoint(
        date: DateTime.parse(row['as_of'] as String),
        price: (row['price'] as num).toDouble(),
        assetType: 'Copper',
        purity: 'LME',
        source: stripOhlcMetadata(rawSource),
        market: 'GLOBAL:LME',
        currency: 'INR',
      );
    }).toList();
  }

  Future<List<HistoricalPricePoint>> loadSeries({
    required String assetType,
    String purity = '24K',
    bool forceRefresh = false,
  }) async {
    final normalized = assetType.toLowerCase();
    if (normalized == 'copper') {
      return loadCopperSeries(forceRefresh: forceRefresh);
    }
    if (normalized != 'gold' && normalized != 'silver') return [];
    final normalizedPurity = normalized == 'silver'
        ? '999'
        : (_goldPurities[purity] ?? '999');
    final displayPurity = normalized == 'silver' ? '999' : purity;
    final key = '$normalized:$normalizedPurity';

    final cached = _memory[key];
    final lastFetch = _lastFetchByKey[key];
    if (!forceRefresh && cached != null && lastFetch != null) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final latestCachedDate = cached.isEmpty
          ? null
          : cached
                .map((point) => point.date)
                .reduce((a, b) => a.isAfter(b) ? a : b);
      final cacheIsCurrent =
          latestCachedDate != null &&
          !DateTime(
            latestCachedDate.year,
            latestCachedDate.month,
            latestCachedDate.day,
          ).isBefore(today);
      final cacheWindow = cacheIsCurrent
          ? const Duration(hours: 6)
          : (now.weekday >= DateTime.monday && now.weekday <= DateTime.friday
                ? const Duration(minutes: 15)
                : const Duration(hours: 6));
      if (now.difference(lastFetch) < cacheWindow) return cached;
    }

    final endpoint = normalized == 'silver'
        ? '$_base/silver'
        : '$_base/gold/$normalizedPurity';
    Object? remoteFailure;
    List<dynamic> rows = [];

    try {
      final response = await MarketProxyClient.get(
        _client,
        Uri.parse('$endpoint.json'),
        headers: const {'Accept': 'application/json'},
      ).timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) {
        throw Exception('JSON endpoint returned HTTP ${response.statusCode}.');
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic> || decoded['rows'] is! List) {
        throw const FormatException('JSON history format was not recognised.');
      }
      rows = decoded['rows'] as List<dynamic>;
    } catch (error) {
      remoteFailure = error;
      try {
        final response = await MarketProxyClient.get(
          _client,
          Uri.parse('$endpoint.csv'),
          headers: const {'Accept': 'text/csv'},
        ).timeout(const Duration(seconds: 15));
        if (response.statusCode != 200) {
          throw Exception('CSV endpoint returned HTTP ${response.statusCode}.');
        }
        rows = _parseCsvRows(response.body);
        if (rows.isEmpty) {
          throw const FormatException(
            'CSV history contained no readable rows.',
          );
        }
      } catch (csvError) {
        remoteFailure = Exception('$remoteFailure; $csvError');
      }
    }

    DateTime? newestPrimaryDate;
    for (final raw in rows) {
      if (raw is! Map) continue;
      final parsed = DateTime.tryParse(raw['date']?.toString() ?? '');
      if (parsed != null &&
          (newestPrimaryDate == null || parsed.isAfter(newestPrimaryDate))) {
        newestPrimaryDate = parsed;
      }
    }
    final today = DateTime.now();
    final primaryIsStale =
        newestPrimaryDate == null ||
        DateTime(
          newestPrimaryDate.year,
          newestPrimaryDate.month,
          newestPrimaryDate.day,
        ).isBefore(DateTime(today.year, today.month, today.day));
    var usedSecondarySource = false;

    if (rows.isEmpty || primaryIsStale) {
      try {
        final metal = normalized == 'gold' ? 'gold' : 'silver';
        final purityCode = normalized == 'silver' ? '999' : normalizedPurity;
        final fallbackUri = Uri.https('api.dharun.dev', '/v1/bullion/history', {
          'metal': metal,
          'purity': purityCode,
          'days': '90',
        });
        final response = await MarketProxyClient.get(
          _client,
          fallbackUri,
          headers: const {'Accept': 'application/json'},
        ).timeout(const Duration(seconds: 15));
        if (response.statusCode != 200) {
          throw Exception(
            'Secondary historical source returned HTTP ${response.statusCode}.',
          );
        }
        final decoded = jsonDecode(response.body);
        final fallbackRows = parseDharunHistoryRows(decoded);
        if (fallbackRows.isEmpty) {
          throw const FormatException(
            'Secondary historical response contained no usable rates.',
          );
        }

        final existingDates = <String>{};
        for (final raw in rows) {
          if (raw is Map) {
            final date = DateTime.tryParse(raw['date']?.toString() ?? '');
            if (date != null) {
              existingDates.add('${date.year}-${date.month}-${date.day}');
            }
          }
        }
        final additions = fallbackRows.where((raw) {
          final date = DateTime.tryParse(raw['date']?.toString() ?? '');
          if (date == null) return false;
          final key = '${date.year}-${date.month}-${date.day}';
          if (existingDates.contains(key)) return false;
          existingDates.add(key);
          return true;
        }).toList();
        if (rows.isEmpty || additions.isNotEmpty) {
          usedSecondarySource = true;
          rows = [...rows, ...additions];
        }
      } catch (fallbackError) {
        remoteFailure = Exception('$remoteFailure; $fallbackError');
      }
    }

    final fetchedAt = DateTime.now().toIso8601String();
    final points = <HistoricalPricePoint>[];
    for (final raw in rows) {
      if (raw is! Map) continue;
      final date = DateTime.tryParse(raw['date']?.toString() ?? '');
      final close = _toDouble(raw['close'] ?? raw['pm'] ?? raw['am']);
      final am = _toDouble(raw['am']);
      final pm = _toDouble(raw['pm']);
      if (date == null || close == null || !close.isFinite || close <= 0) {
        continue;
      }

      double? open;
      double? high;
      double? low;
      if (am != null && pm != null && am > 0 && pm > 0) {
        open = am;
        high = [am, pm, close].reduce(math.max);
        low = [am, pm, close].reduce(math.min);
      }

      points.add(
        HistoricalPricePoint(
          date: DateTime(date.year, date.month, date.day),
          price: close,
          open: open,
          high: high,
          low: low,
          assetType: normalized == 'gold' ? 'Gold' : 'Silver',
          purity: displayPurity,
          source:
              raw['_source']?.toString() ??
              (usedSecondarySource && newestPrimaryDate == null
                  ? 'Dharun API • IBJA'
                  : 'TrackLivePrice • IBJA'),
          market: 'INDIA',
          currency: 'INR',
        ),
      );
    }
    points.sort((a, b) => a.date.compareTo(b.date));

    if (points.isNotEmpty) {
      final db = await _database.database;
      await db.transaction((txn) async {
        for (final point in points) {
          final day = DateTime(
            point.date.year,
            point.date.month,
            point.date.day,
          );
          final id =
              'hist_${point.assetType.toLowerCase()}_${point.purity}_${day.toIso8601String().substring(0, 10)}';
          await txn.insert('investment_price_history', {
            'id': id,
            'asset_type': point.assetType,
            'asset_name': point.assetType,
            'symbol': null,
            'market': point.market,
            'purity': point.purity,
            'quote_side': 'CLOSE',
            'price': point.price,
            'currency': 'INR',
            'price_unit': 'gram',
            'source': encodeSourceWithOhlc(
              point.source,
              open: point.open,
              high: point.high,
              low: point.low,
            ),
            'price_status': 'historical',
            'as_of': day.toIso8601String(),
            'fetched_at': fetchedAt,
            'granularity': 'daily',
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      });
      _memory[key] = points;
      _lastFetchByKey[key] = DateTime.now();
      return points;
    }

    final stored = await readStoredSeries(
      assetType: normalized == 'gold' ? 'Gold' : 'Silver',
      purity: displayPurity,
    );
    if (stored.isNotEmpty) {
      _memory[key] = stored;
      _lastFetchByKey[key] = DateTime.now().subtract(
        const Duration(hours: 5, minutes: 50),
      );
      return stored;
    }
    if (remoteFailure != null) {
      throw Exception(
        'Historical feed unavailable; no saved local history exists. $remoteFailure',
      );
    }
    return [];
  }

  /// Parses Dharun Bullion's `{"data": {"rates": [{"date": ..., "session": "AM"/"PM", "perGram": ...}]}}`
  /// format (and also tolerates flat `data` / `rows` lists).
  List<Map<String, dynamic>> parseDharunHistoryRows(dynamic decoded) {
    List<dynamic>? rawList;
    if (decoded is Map) {
      final data = decoded['data'];
      if (data is Map && data['rates'] is List) {
        rawList = data['rates'] as List;
      } else if (data is List) {
        rawList = data;
      } else if (decoded['rows'] is List) {
        rawList = decoded['rows'] as List;
      }
    }
    if (rawList == null) return [];

    final byDate = <String, Map<String, dynamic>>{};
    for (final raw in rawList) {
      if (raw is! Map) continue;
      final dateStr = (raw['date'] ?? raw['as_of'] ?? raw['timestamp'])
          ?.toString();
      final parsedDate = dateStr == null ? null : DateTime.tryParse(dateStr);
      final price = _toDouble(
        raw['perGram'] ??
            raw['price'] ??
            raw['rate'] ??
            raw['close'] ??
            raw['value'],
      );
      if (parsedDate == null ||
          price == null ||
          !price.isFinite ||
          price <= 0) {
        continue;
      }
      final dayKey =
          '${parsedDate.year.toString().padLeft(4, '0')}-${parsedDate.month.toString().padLeft(2, '0')}-${parsedDate.day.toString().padLeft(2, '0')}';
      final session = raw['session']?.toString().toUpperCase().trim();
      final entry = byDate.putIfAbsent(
        dayKey,
        () => <String, dynamic>{'date': dayKey, '_source': 'Dharun API • IBJA'},
      );
      if (session == 'AM') {
        entry['am'] = price;
        entry['close'] ??= price;
      } else if (session == 'PM') {
        entry['pm'] = price;
        entry['close'] = price;
      } else {
        entry['close'] = price;
      }
    }
    final result = byDate.values.toList()
      ..sort((a, b) => (a['date'] as String).compareTo(b['date'] as String));
    return result;
  }

  double? _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }

  Future<List<HistoricalPricePoint>> readStoredSeries({
    required String assetType,
    String purity = '24K',
    DateTime? from,
    DateTime? to,
  }) async {
    if (assetType.toLowerCase() == 'copper') {
      return readStoredCopperSeries(from: from, to: to);
    }
    final db = await _database.database;
    final where = <String>['asset_type = ?', 'market = ?', 'purity = ?'];
    final args = <Object?>[assetType, 'INDIA', purity];
    if (from != null) {
      where.add('DATE(as_of) >= DATE(?)');
      args.add(from.toIso8601String());
    }
    if (to != null) {
      where.add('DATE(as_of) <= DATE(?)');
      args.add(to.toIso8601String());
    }
    final rows = await db.query(
      'investment_price_history',
      where: where.join(' AND '),
      whereArgs: args,
      orderBy: 'as_of ASC',
    );
    return rows.map((row) {
      final rawSource = row['source'] as String;
      final ohlc = parseOhlcMetadata(rawSource);
      return HistoricalPricePoint(
        date: DateTime.parse(row['as_of'] as String),
        price: (row['price'] as num).toDouble(),
        open: ohlc.open,
        high: ohlc.high,
        low: ohlc.low,
        volume: ohlc.volume,
        assetType: row['asset_type'] as String,
        purity: (row['purity'] as String?) ?? purity,
        source: stripOhlcMetadata(rawSource),
        market: row['market'] as String,
        symbol: row['symbol'] as String?,
        currency: row['currency'] as String? ?? 'INR',
      );
    }).toList();
  }

  List<dynamic> _parseCsvRows(String body) {
    final lines = body
        .split(RegExp(r'\r?\n'))
        .where((line) => line.trim().isNotEmpty)
        .toList();
    if (lines.length < 2) return [];
    final headers = _splitCsvLine(lines.first)
        .map((value) => value.trim().toLowerCase())
        .toList();
    final dateIndex = headers.indexOf('date');
    final closeIndex = headers.indexOf('close');
    final pmIndex = headers.indexOf('pm');
    final amIndex = headers.indexOf('am');
    if (dateIndex < 0 || (closeIndex < 0 && pmIndex < 0 && amIndex < 0)) {
      return [];
    }
    final result = <dynamic>[];
    for (final line in lines.skip(1)) {
      final cells = _splitCsvLine(line);
      if (dateIndex >= cells.length) continue;
      String? valueAt(int index) =>
          index >= 0 && index < cells.length ? cells[index].trim() : null;
      result.add({
        'date': valueAt(dateIndex),
        'close': closeIndex >= 0 ? valueAt(closeIndex) : null,
        'pm': pmIndex >= 0 ? valueAt(pmIndex) : null,
        'am': amIndex >= 0 ? valueAt(amIndex) : null,
      });
    }
    return result;
  }

  List<String> _splitCsvLine(String line) {
    final cells = <String>[];
    final buffer = StringBuffer();
    var quoted = false;
    for (var i = 0; i < line.length; i++) {
      final char = line[i];
      if (char == '"') {
        if (quoted && i + 1 < line.length && line[i + 1] == '"') {
          buffer.write('"');
          i++;
        } else {
          quoted = !quoted;
        }
      } else if (char == ',' && !quoted) {
        cells.add(buffer.toString());
        buffer.clear();
      } else {
        buffer.write(char);
      }
    }
    cells.add(buffer.toString());
    return cells;
  }

  void close() => _client.close();
}
