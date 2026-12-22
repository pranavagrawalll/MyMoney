import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:mymoney/features/sync/models/cloud_sync_config.dart';

class MarketUsageTelemetry {
  MarketUsageTelemetry._();

  static final MarketUsageTelemetry instance = MarketUsageTelemetry._();

  final http.Client _client = http.Client();
  final Map<String, Map<String, String>> _pending = {};
  Timer? _timer;

  void log({
    required String itemKey,
    required String itemType,
    required String action,
  }) {
    if (!const {'graph', 'commodity', 'stock'}.contains(itemType) ||
        !const {'view', 'toggle_on', 'toggle_off'}.contains(action)) {
      return;
    }
    final key = itemKey.trim().toLowerCase();
    if (!RegExp(r'^[a-z0-9][a-z0-9._-]{0,119}$').hasMatch(key)) return;
    final eventId = '$key|$itemType|$action';
    _pending[eventId] = {
      'item_key': key,
      'item_type': itemType,
      'action': action,
    };
    _timer ??= Timer(const Duration(milliseconds: 1500), () {
      unawaited(_flush());
    });
  }

  Future<void> _flush() async {
    _timer = null;
    if (_pending.isEmpty) return;
    final batch = _pending.values.toList(growable: false);
    _pending.clear();
    try {
      final config = await CloudSyncConfig.load();
      if (!config.hasSupabase) return;
      await _client
          .post(
            Uri.parse(
              '${config.normalizedSupabaseUrl}/rest/v1/market_usage_events',
            ),
            headers: {
              'apikey': config.supabaseAnonKey.trim(),
              'Authorization': 'Bearer ${config.supabaseAnonKey.trim()}',
              'Content-Type': 'application/json',
              'Prefer': 'return=minimal',
            },
            body: jsonEncode(batch),
          )
          .timeout(const Duration(seconds: 8));
    } catch (_) {
      // Analytics are best-effort and must not affect market features.
    } finally {
      if (_pending.isNotEmpty) {
        _timer ??= Timer(const Duration(milliseconds: 1500), () {
          unawaited(_flush());
        });
      }
    }
  }
}
