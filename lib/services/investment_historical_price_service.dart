import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:mymoney/database/app_database.dart';

class HistoricalPricePoint {
  final DateTime date;
  final double price;
  final String assetType;
  final String purity;
  final String source;
  final String market;
  final String? symbol;
  final String currency;

  const HistoricalPricePoint({
    required this.date,
    required this.price,
    required this.assetType,
    required this.purity,
    required this.source,
    required this.market,
    this.symbol,
    this.currency = 'INR',
  });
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
  final Map<String, DateTime> _lastFetchByKey = {};
  final Map<String, List<HistoricalPricePoint>> _memory = {};
  final Map<String, DateTime> _stockLastFetch = {};
  final Map<String, List<HistoricalPricePoint>> _stockMemory = {};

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
  /// most recent published rate up to three calendar days earlier is returned
  /// with [HistoricalPriceLookupResult.carriedForward] set to true.
  /// No interpolated or estimated prices are created.
  Future<HistoricalPriceLookupResult?> getRateForDateResult({
    required String assetType,
    required DateTime date,
    String purity = '24K',
  }) async {
    final requested = DateTime(date.year, date.month, date.day);
    List<HistoricalPricePoint> points = [];
    try {
      points = await loadSeries(assetType: assetType, purity: purity);
    } catch (_) {
      points = await readStoredSeries(
        assetType: assetType.toLowerCase() == 'gold' ? 'Gold' : 'Silver',
        purity: assetType.toLowerCase() == 'silver' ? '999' : purity,
      );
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
                  requested.difference(point.date).inDays <= 3,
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

  /// Fetches daily historical stock closes from Yahoo Finance's unofficial
  /// chart endpoint. No API key is required, but the endpoint is not a
  /// documented/licensed public API and may be rate-limited or discontinued.
  /// Bare symbols are treated as NSE tickers and receive the .NS suffix.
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

  Future<List<HistoricalPricePoint>> loadStockSeries({
    required String symbol,
    String range = '6M',
    bool forceRefresh = false,
  }) async {
    final ticker = normalizeIndianTicker(symbol);
    final cacheKey = '$ticker:$range';
    final lastFetch = _stockLastFetch[cacheKey];
    final cached = _stockMemory[cacheKey];
    if (!forceRefresh &&
        cached != null &&
        lastFetch != null &&
        DateTime.now().difference(lastFetch) < const Duration(hours: 6)) {
      return cached;
    }

    try {
      final yahooRange = switch (range) {
        '30D' => '1mo',
        '90D' => '3mo',
        '1Y' => '1y',
        'All' => '5y',
        _ => '6mo',
      };
      final uri = Uri.https(
        'query1.finance.yahoo.com',
        '/v8/finance/chart/$ticker',
        {'range': yahooRange, 'interval': '1d', 'events': 'div,splits'},
      );
      final response = await _client
          .get(
            uri,
            headers: const {
              'Accept': 'application/json',
              'User-Agent': 'MyMoney educational finance tracker',
            },
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) {
        throw Exception(
          'Stock provider returned HTTP ${response.statusCode} for $ticker.',
        );
      }
      final decoded = jsonDecode(response.body);
      final chart = decoded is Map ? decoded['chart'] : null;
      final results = chart is Map ? chart['result'] : null;
      if (results is! List || results.isEmpty || results.first is! Map) {
        final error = chart is Map ? chart['error'] : null;
        throw Exception(
          'No stock history found for $ticker${error == null ? '.' : ': $error'}',
        );
      }
      final result = results.first as Map;
      final timestamps = result['timestamp'];
      final indicators = result['indicators'];
      final quotes = indicators is Map ? indicators['quote'] : null;
      final quote = quotes is List && quotes.isNotEmpty ? quotes.first : null;
      final closes = quote is Map ? quote['close'] : null;
      final meta = result['meta'] is Map ? result['meta'] as Map : const {};
      final currency = meta['currency']?.toString() ?? 'INR';
      final exchange = meta['exchangeName']?.toString() ?? 'Yahoo Finance';
      if (timestamps is! List || closes is! List) {
        throw FormatException(
          'Stock history response for $ticker is incomplete.',
        );
      }

      final points = <HistoricalPricePoint>[];
      for (var i = 0; i < timestamps.length && i < closes.length; i++) {
        final seconds = timestamps[i];
        final rawClose = closes[i];
        if (seconds is! num || rawClose is! num) continue;
        final utc = DateTime.fromMillisecondsSinceEpoch(
          seconds.toInt() * 1000,
          isUtc: true,
        );
        final price = rawClose.toDouble();
        if (!price.isFinite || price <= 0) continue;
        points.add(
          HistoricalPricePoint(
            date: DateTime.utc(utc.year, utc.month, utc.day),
            price: price,
            assetType: 'Stocks',
            purity: 'CUSTOM',
            source: 'Yahoo Finance chart (unofficial) • $exchange',
            market: exchange,
            symbol: ticker,
            currency: currency,
          ),
        );
      }
      points.sort((a, b) => a.date.compareTo(b.date));
      if (points.isEmpty) {
        throw Exception(
          'No valid daily closing prices were returned for $ticker.',
        );
      }

      final db = await _database.database;
      await db.transaction((txn) async {
        for (final point in points) {
          final day =
              '${point.date.year.toString().padLeft(4, '0')}-${point.date.month.toString().padLeft(2, '0')}-${point.date.day.toString().padLeft(2, '0')}';
          await txn.insert('investment_price_history', {
            'id': 'stock_${ticker.replaceAll(RegExp(r'[^A-Z0-9]'), '_')}_$day',
            'asset_type': 'Stocks',
            'asset_name': ticker,
            'symbol': ticker,
            'market': exchange,
            'purity': 'CUSTOM',
            'quote_side': 'CLOSE',
            'price': point.price,
            'currency': currency,
            'price_unit': currency,
            'source': point.source,
            'price_status': 'historical',
            'as_of': day,
            'fetched_at': DateTime.now().toIso8601String(),
            'granularity': 'daily',
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      });
      _stockMemory[cacheKey] = points;
      _stockLastFetch[cacheKey] = DateTime.now();
      return points;
    } catch (error) {
      // Keep previously saved stock history available when the provider is
      // offline, rate-limited, unavailable, or returns an invalid response.
      final stored = await readStoredStockSeries(symbol: ticker);
      if (stored.isNotEmpty) {
        _stockMemory[cacheKey] = stored;
        // Briefly cache the fallback to avoid repeatedly calling a failing API.
        _stockLastFetch[cacheKey] = DateTime.now().subtract(
          const Duration(hours: 5, minutes: 50),
        );
        return stored;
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
  }) async {
    final ticker = normalizeIndianTicker(symbol);
    final db = await _database.database;
    final where = <String>['asset_type = ?', 'symbol = ?', 'purity = ?'];
    final args = <Object?>['Stocks', ticker, 'CUSTOM'];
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
    return rows
        .map(
          (row) => HistoricalPricePoint(
            date: DateTime.parse(row['as_of'] as String),
            price: (row['price'] as num).toDouble(),
            assetType: 'Stocks',
            purity: 'CUSTOM',
            source:
                row['source'] as String? ?? 'Yahoo Finance chart (unofficial)',
            market: row['market'] as String? ?? 'NSE',
            symbol: row['symbol'] as String?,
            currency: row['currency'] as String? ?? 'INR',
          ),
        )
        .toList();
  }

  Future<List<HistoricalPricePoint>> loadSeries({
    required String assetType,
    String purity = '24K',
    bool forceRefresh = false,
  }) async {
    final normalized = assetType.toLowerCase();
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
      final response = await _client
          .get(
            Uri.parse('$endpoint.json'),
            headers: const {'Accept': 'application/json'},
          )
          .timeout(const Duration(seconds: 15));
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
        final response = await _client
            .get(
              Uri.parse('$endpoint.csv'),
              headers: const {'Accept': 'text/csv'},
            )
            .timeout(const Duration(seconds: 15));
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

    // Independent free fallback for the same IBJA-published daily series.
    // Also query it when the primary feed is stale, so the newest few days
    // are not silently omitted just because older rows were returned.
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
          'days': '365',
        });
        final response = await _client
            .get(fallbackUri, headers: const {'Accept': 'application/json'})
            .timeout(const Duration(seconds: 15));
        if (response.statusCode != 200) {
          throw Exception(
            'Secondary historical source returned HTTP ${response.statusCode}.',
          );
        }
        final decoded = jsonDecode(response.body);
        final rawData = decoded is Map<String, dynamic>
            ? (decoded['data'] ?? decoded['rows'])
            : null;
        if (rawData is! List) {
          throw const FormatException(
            'Secondary historical response has no data list.',
          );
        }
        final fallbackRows = rawData
            .map((raw) {
              if (raw is! Map) return raw;
              return {
                'date': raw['date'] ?? raw['as_of'] ?? raw['timestamp'],
                'close':
                    raw['price'] ?? raw['rate'] ?? raw['close'] ?? raw['value'],
                'source': raw['source'],
                '_source': 'Dharun API • IBJA',
              };
            })
            .whereType<Map>()
            .toList();

        // Keep the primary provider's value for duplicate dates; add only
        // dates it does not contain. This preserves provenance per series.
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
      final rawPrice = raw['close'] ?? raw['pm'] ?? raw['am'];
      final price = rawPrice is num
          ? rawPrice.toDouble()
          : double.tryParse(rawPrice?.toString() ?? '');
      if (date == null || price == null || !price.isFinite || price <= 0) {
        continue;
      }
      points.add(
        HistoricalPricePoint(
          date: DateTime(date.year, date.month, date.day),
          price: price,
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
          final existing = await txn.query(
            'investment_price_history',
            columns: ['id'],
            where: 'asset_type = ? AND market = ? AND purity = ? AND DATE(as_of) = DATE(?) AND granularity = ?',
            whereArgs: [
              point.assetType,
              'INDIA',
              point.purity,
              day.toIso8601String(),
              'daily',
            ],
            limit: 1,
          );
          if (existing.isNotEmpty) continue;
          await txn.insert('investment_price_history', {
            'id':
                'hist_${point.assetType.toLowerCase()}_${point.purity}_${day.toIso8601String().substring(0, 10)}',
            'asset_type': point.assetType,
            'asset_name': point.assetType,
            'symbol': null,
            'market': point.market,
            'purity': point.purity,
            'quote_side': 'CLOSE',
            'price': point.price,
            'currency': 'INR',
            'price_unit': 'gram',
            'source': point.source,
            'price_status': 'historical',
            'as_of': day.toIso8601String(),
            'fetched_at': fetchedAt,
            'granularity': 'daily',
          });
        }
      });
      _memory[key] = points;
      _lastFetchByKey[key] = DateTime.now();
      return points;
    }

    // Provider failed or returned no usable records: use the local history.
    final stored = await readStoredSeries(
      assetType: normalized == 'gold' ? 'Gold' : 'Silver',
      purity: displayPurity,
    );
    if (stored.isNotEmpty) {
      _memory[key] = stored;
      // Cache the fallback briefly to avoid hammering a failing endpoint.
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

  Future<List<HistoricalPricePoint>> readStoredSeries({
    required String assetType,
    String purity = '24K',
    DateTime? from,
    DateTime? to,
  }) async {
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
    return rows
        .map(
          (row) => HistoricalPricePoint(
            date: DateTime.parse(row['as_of'] as String),
            price: (row['price'] as num).toDouble(),
            assetType: row['asset_type'] as String,
            purity: (row['purity'] as String?) ?? purity,
            source: row['source'] as String,
            market: row['market'] as String,
            symbol: row['symbol'] as String?,
            currency: row['currency'] as String? ?? 'INR',
          ),
        )
        .toList();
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
