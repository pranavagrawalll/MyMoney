import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:mymoney/features/news/models/finance_news_item.dart';
import 'package:mymoney/features/sync/models/cloud_sync_config.dart';
import 'package:mymoney/services/circuit_breaker.dart';

class FinanceNewsService {
  final http.Client _client;
  final CircuitBreaker _circuitBreaker = CircuitBreaker();

  FinanceNewsService({http.Client? client}) : _client = client ?? http.Client();

  Future<List<FinanceNewsItem>> fetchLatest() async {
    final config = await CloudSyncConfig.load();
    if (!config.hasSupabase) {
      throw const FinanceNewsException(
        'Finance news is unavailable until Supabase is configured.',
      );
    }
    final uri = Uri.parse(
      '${config.normalizedSupabaseUrl}/functions/v1/news-proxy',
    );
    final response = await _circuitBreaker.run(
      () => _client
          .get(
            uri,
            headers: {
              'apikey': config.supabaseAnonKey.trim(),
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 25)),
      isFailure: (response) => response.statusCode >= 500,
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw FinanceNewsException(
        'News feed returned HTTP ${response.statusCode}.',
      );
    }

    final decoded = jsonDecode(response.body);
    final rows = decoded is Map<String, dynamic> ? decoded['items'] : null;
    if (rows is! List) {
      throw const FinanceNewsException('News feed response was incomplete.');
    }
    final items = <FinanceNewsItem>[];
    for (final row in rows.whereType<Map<String, dynamic>>()) {
      try {
        final item = FinanceNewsItem.fromMap(row);
        if (item.headline.isNotEmpty) items.add(item);
      } on FormatException {
        continue;
      }
    }
    return FinanceNewsItem.deduplicateAndRank(items);
  }

  void close() => _client.close();
}

class FinanceNewsException implements Exception {
  final String message;

  const FinanceNewsException(this.message);

  @override
  String toString() => message;
}
