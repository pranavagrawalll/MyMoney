import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:mymoney/services/market_proxy_client.dart';

class MetalPriceSnapshot {
  final double goldBuy;
  final double goldSell;
  final double silverBuy;
  final double silverSell;
  final DateTime asOf;
  final String source;

  const MetalPriceSnapshot({
    required this.goldBuy,
    required this.goldSell,
    required this.silverBuy,
    required this.silverSell,
    required this.asOf,
    this.source = 'OroPocket public prices',
  });
}

class MarketPriceService {
  static final Uri _indiaMetalsUri = Uri.parse(
    'https://api.oropocket.com/public/prices',
  );

  final http.Client _client;

  MarketPriceService({http.Client? client}) : _client = client ?? http.Client();

  Future<MetalPriceSnapshot> fetchIndianGoldSilver() async {
    final response = await MarketProxyClient.get(
      _client,
      _indiaMetalsUri,
      headers: const {'Accept': 'application/json'},
    ).timeout(const Duration(seconds: 12));

    if (response.statusCode == 429) {
      throw const MarketPriceException(
        'The free price source is rate-limiting requests. Please wait before refreshing again.',
        statusCode: 429,
      );
    }
    if (response.statusCode == 503) {
      throw const MarketPriceException(
        'The price source is temporarily unavailable. Your saved prices are unchanged.',
        statusCode: 503,
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw MarketPriceException(
        'Price source returned HTTP ${response.statusCode}.',
        statusCode: response.statusCode,
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const MarketPriceException(
        'Unexpected response from the price source.',
      );
    }
    final data = decoded['data'] ?? decoded['prices'] ?? decoded;
    if (data is! Map<String, dynamic>) {
      throw const MarketPriceException(
        'Price data was missing from the response.',
      );
    }

    final gold = data['gold'];
    final silver = data['silver'];
    final timestamp =
        data['timestamp'] ?? decoded['timestamp'] ?? decoded['updatedAt'];
    if (gold is! Map<String, dynamic> || silver is! Map<String, dynamic>) {
      throw const MarketPriceException(
        'Gold or silver price data was incomplete.',
      );
    }

    double readPrice(Map<String, dynamic> map, String key) {
      final raw = map[key];
      final value = raw is num ? raw : num.tryParse(raw?.toString() ?? '');
      if (value is num && value.isFinite && value >= 0) return value.toDouble();
      throw MarketPriceException(
        'Invalid $key value received from the price source.',
      );
    }

    final asOf = DateTime.tryParse(timestamp?.toString() ?? '');
    if (asOf == null) {
      throw const MarketPriceException(
        'The price source did not provide a valid timestamp.',
      );
    }

    return MetalPriceSnapshot(
      goldBuy: readPrice(gold, 'buy'),
      goldSell: readPrice(gold, 'sell'),
      silverBuy: readPrice(silver, 'buy'),
      silverSell: readPrice(silver, 'sell'),
      asOf: asOf.toLocal(),
    );
  }

  void close() => _client.close();
}

class MarketPriceException implements Exception {
  final String message;
  final int? statusCode;

  const MarketPriceException(this.message, {this.statusCode});

  @override
  String toString() => message;
}
