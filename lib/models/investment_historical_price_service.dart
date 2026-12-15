import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:mymoney/database/app_database.dart';

class HistoricalPricePoint {
  final DateTime date;
  final double price;
  final String assetType;
  final String purity;
  final String source;
  final String market;

  const HistoricalPricePoint({
    required this.date,
    required this.price,
    required this.assetType,
    required this.purity,
    required this.source,
    required this.market,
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
  DateTime? _lastFetch;
  final Map<String, List<HistoricalPricePoint>> _memory = {};

  Future<double?> getRateForDate({
    required String assetType,
    required DateTime date,
    String purity = '24K',
  }) async {
    final points = await loadSeries(assetType: assetType, purity: purity);
    final day = DateTime(date.year, date.month, date.day);
    for (final point in points) {
      if (point.date.year == day.year &&
          point.date.month == day.month &&
          point.date.day == day.day) {
        return point.price;
      }
    }
    return null;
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
    final key = '$normalized:$normalizedPurity';
    final cached = _memory[key];
    if (!forceRefresh &&
        cached != null &&
        _lastFetch != null &&
        DateTime.now().difference(_lastFetch!) < const Duration(hours: 6)) {
      return cached;
    }

    final endpoint = normalized == 'silver'
        ? '$_base/silver.json'
        : '$_base/gold/$normalizedPurity.json';
    final response = await _client
        .get(Uri.parse(endpoint))
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw Exception(
        'Historical price source returned HTTP ${response.statusCode}.',
      );
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> || decoded['rows'] is! List) {
      throw const FormatException(
        'Historical price response format was not recognised.',
      );
    }

    final rows = decoded['rows'] as List;
    final fetchedAt = DateTime.now().toIso8601String();
    final points = <HistoricalPricePoint>[];
    for (final raw in rows) {
      if (raw is! Map) continue;
      final dateText = raw['date']?.toString();
      final rawPrice = raw['close'] ?? raw['pm'] ?? raw['am'];
      final date = DateTime.tryParse(dateText ?? '');
      final price = rawPrice is num
          ? rawPrice.toDouble()
          : double.tryParse('$rawPrice');
      if (date == null || price == null || price <= 0) continue;
      points.add(
        HistoricalPricePoint(
          date: DateTime(date.year, date.month, date.day),
          price: price,
          assetType: normalized == 'gold' ? 'Gold' : 'Silver',
          purity: normalized == 'gold' ? purity : '999',
          source: 'TrackLivePrice • IBJA',
          market: 'INDIA',
        ),
      );
    }
    points.sort((a, b) => a.date.compareTo(b.date));

    final db = await _database.database;
    await db.transaction((txn) async {
      for (final point in points) {
        final day = DateTime(point.date.year, point.date.month, point.date.day);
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
    _lastFetch = DateTime.now();
    return points;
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
          ),
        )
        .toList();
  }

  void close() => _client.close();
}
