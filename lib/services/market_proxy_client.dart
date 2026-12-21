import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:mymoney/features/sync/models/cloud_sync_config.dart';

/// Sends only browser-blocked market sources through the project's Supabase
/// Edge Function. Native platforms continue to call the publisher directly.
class MarketProxyClient {
  const MarketProxyClient._();

  static Future<http.Response> get(
    http.Client client,
    Uri upstream, {
    Map<String, String>? headers,
  }) async {
    if (!kIsWeb) {
      return client.get(upstream, headers: headers);
    }
    final config = await CloudSyncConfig.load();
    if (!config.hasSupabase) {
      throw const MarketProxyException(
        'Market data is unavailable until the secure market proxy is configured.',
      );
    }
    final proxy = Uri.parse(
      '${config.normalizedSupabaseUrl}/functions/v1/market-proxy',
    ).replace(queryParameters: {'url': upstream.toString()});
    try {
      return await client.get(
        proxy,
        headers: {
          'apikey': config.supabaseAnonKey.trim(),
          'Accept': headers?['Accept'] ?? '*/*',
        },
      );
    } catch (_) {
      throw const MarketProxyException(
        'Market data could not be refreshed. Saved prices are still available.',
      );
    }
  }
}

class MarketProxyException implements Exception {
  const MarketProxyException(this.message);
  final String message;

  @override
  String toString() => message;
}
