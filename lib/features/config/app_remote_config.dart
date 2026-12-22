import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:mymoney/features/sync/models/cloud_sync_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppRemoteConfig extends ChangeNotifier {
  AppRemoteConfig._();

  static final AppRemoteConfig instance = AppRemoteConfig._();
  static const _cacheKey = 'mymoney_public_app_config_v1';
  static const _defaultMaintenanceMessage =
      "MyMoney is temporarily under scheduled maintenance. We'll be back shortly.";

  bool publicSiteLive = true;
  String maintenanceMessage = _defaultMaintenanceMessage;
  bool financeNewsEnabled = true;
  bool marketWatchEnabled = true;
  bool suggestionsEnabled = true;
  bool aiChatbotEnabled = true;
  bool budgetPlannerEnabled = true;
  bool refundTrackerEnabled = true;
  bool autopayRemindersEnabled = true;
  bool bankImportEnabled = true;
  bool smsAutodetectEnabled = true;
  bool emergencyPaymentsEnabled = true;
  bool calendarViewEnabled = true;
  bool investmentsEnabled = true;
  bool cloudSyncEnabled = true;
  bool smartCalculatorEnabled = true;
  bool duplicateChargeTrackerEnabled = true;
  bool billScanAndAttachEnabled = true;
  bool mymoneyCoinsEnabled = true;
  bool newsFeedEnabled = true;
  bool passkeyLoginEnabled = true;
  bool helpSupportEnabled = true;
  bool isLoaded = false;

  /// Effective news availability combining legacy and new flag keys.
  bool get effectiveNewsEnabled => financeNewsEnabled && newsFeedEnabled;

  Future<void> load({http.Client? client}) async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(_cacheKey);
    if (cached != null) {
      try {
        _applyMap(Map<String, dynamic>.from(jsonDecode(cached) as Map));
      } catch (_) {
        await prefs.remove(_cacheKey);
      }
    }
    isLoaded = true;
    notifyListeners();

    final config = await CloudSyncConfig.load();
    if (!config.hasSupabase) return;
    final httpClient = client ?? http.Client();
    final ownsClient = client == null;
    try {
      final response = await httpClient
          .get(
            Uri.parse('${config.normalizedSupabaseUrl}/rest/v1/app_config')
                .replace(queryParameters: {'select': 'key,value'}),
            headers: {
              'apikey': config.supabaseAnonKey.trim(),
              'Authorization': 'Bearer ${config.supabaseAnonKey.trim()}',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 4));
      if (response.statusCode < 200 || response.statusCode >= 300) return;
      final decoded = jsonDecode(response.body);
      if (decoded is! List) return;
      final values = <String, dynamic>{};
      for (final item in decoded.whereType<Map>()) {
        final key = item['key'];
        if (key is String) values[key] = item['value'];
      }
      _applyMap(values);
      await prefs.setString(_cacheKey, jsonEncode(values));
      notifyListeners();
    } catch (_) {
      // Offline startup uses the last valid cached config or safe defaults.
    } finally {
      if (ownsClient) httpClient.close();
    }
  }

  void _applyMap(Map<String, dynamic> values) {
    final live = values['public_site_live'];
    final maintenance = values['maintenance_message'];
    final news = values['finance_news_enabled'];
    final market = values['market_watch_enabled'];
    final suggestions = values['suggestions_enabled'];
    final chatbot = values['ai_chatbot_enabled'];
    final budget = values['budget_planner_enabled'];
    final refunds = values['refund_tracker_enabled'];
    final autopay = values['autopay_reminders_enabled'];
    final bankImport = values['bank_import_enabled'];
    final smsAutodetect = values['sms_autodetect_enabled'];
    final emergency = values['emergency_payments_enabled'];
    final calendar = values['calendar_view_enabled'];
    final investments = values['investments_enabled'];
    final cloudSync = values['cloud_sync_enabled'];
    final smartCalculator = values['smart_calculator_enabled'];
    final duplicateTracker = values['duplicate_charge_tracker_enabled'];
    final billScanAndAttach = values['bill_scan_and_attach_enabled'];
    final coins = values['mymoney_coins_enabled'];
    final newsFeed = values['news_feed_enabled'];
    final passkeyLogin = values['passkey_login_enabled'];
    final helpSupport = values['help_support_enabled'];
    if (live is bool) publicSiteLive = live;
    if (maintenance is String && maintenance.trim().isNotEmpty) {
      maintenanceMessage = maintenance.trim();
    }
    if (news is bool) financeNewsEnabled = news;
    if (market is bool) marketWatchEnabled = market;
    if (suggestions is bool) suggestionsEnabled = suggestions;
    if (chatbot is bool) aiChatbotEnabled = chatbot;
    if (budget is bool) budgetPlannerEnabled = budget;
    if (refunds is bool) refundTrackerEnabled = refunds;
    if (autopay is bool) autopayRemindersEnabled = autopay;
    if (bankImport is bool) bankImportEnabled = bankImport;
    if (smsAutodetect is bool) smsAutodetectEnabled = smsAutodetect;
    if (emergency is bool) emergencyPaymentsEnabled = emergency;
    if (calendar is bool) calendarViewEnabled = calendar;
    if (investments is bool) investmentsEnabled = investments;
    if (cloudSync is bool) cloudSyncEnabled = cloudSync;
    if (smartCalculator is bool) smartCalculatorEnabled = smartCalculator;
    if (duplicateTracker is bool) {
      duplicateChargeTrackerEnabled = duplicateTracker;
    }
    if (billScanAndAttach is bool) billScanAndAttachEnabled = billScanAndAttach;
    if (coins is bool) mymoneyCoinsEnabled = coins;
    if (newsFeed is bool) newsFeedEnabled = newsFeed;
    if (passkeyLogin is bool) passkeyLoginEnabled = passkeyLogin;
    if (helpSupport is bool) helpSupportEnabled = helpSupport;
  }
}
