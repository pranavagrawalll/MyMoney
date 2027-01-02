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
  bool customCategoriesEnabled = true;
  bool hideAmountsEnabled = true;
  bool transactionTemplatesEnabled = true;
  bool groupSplittingEnabled = true;
  bool qrInvitesEnabled = true;
  bool contactsDiscoveryEnabled = true;
  bool lendingBalanceSyncEnabled = true;
  bool overlayPopupsEnabled = true;
  bool mandatoryAppLockEnabled = false;
  int syncIntervalMinutes = 5;

  // Server-driven Live Push & Update Mode controls (admin-managed).
  static const String defaultLatestReleaseUrl =
      'https://github.com/pranavagrawalll/MyMoney/releases/latest';

  int remoteConfigVersion = 1;
  String pushMode = 'live_push'; // 'live_push' | 'optional_update' | 'force_update'
  String lastPushedAt = '';
  String remotePushNote = '';
  bool forceUpdateEnabled = false;
  String minSupportedVersion = '1.0.0';
  String latestAppVersion = '1.0.0';
  String updateMessage = 'New version available, kindly update the app';
  String forceUpdateMessage = 'New version available, kindly update the app';
  String forceUpdateDownloadUrl = defaultLatestReleaseUrl;
  String remoteAnnouncementBanner = '';
  String remoteAnnouncementSubtitle = '';
  Map<String, String> remoteCopyOverrides = const {};
  Map<String, dynamic> remoteThemeOverrides = const {};
  Map<String, dynamic> remoteLayoutDefaults = const {};
  Map<String, String> remoteFeatureBadges = const {};
  List<Map<String, dynamic>> remoteStudentOffers = const [];
  bool isLoaded = false;

  /// Effective news availability combining legacy and new flag keys.
  bool get effectiveNewsEnabled => financeNewsEnabled && newsFeedEnabled;

  /// Effective update message preferring `update_message` with fallback to
  /// `force_update_message`.
  String get effectiveUpdateMessage {
    final msg = updateMessage.trim();
    if (msg.isNotEmpty) return msg;
    final legacy = forceUpdateMessage.trim();
    return legacy.isNotEmpty
        ? legacy
        : 'New version available, kindly update the app';
  }

  /// Effective banner subtitle preferring `remote_announcement_subtitle`
  /// with fallback to `remote_push_note`.
  String get effectiveAnnouncementSubtitle {
    final sub = remoteAnnouncementSubtitle.trim();
    return sub.isNotEmpty ? sub : remotePushNote.trim();
  }

  /// Returns an admin-pushed copy override for [key], or [fallback].
  String copyOr(String key, String fallback) {
    final override = remoteCopyOverrides[key]?.trim();
    return (override != null && override.isNotEmpty) ? override : fallback;
  }

  /// Returns an optional badge text pushed live from the Admin Site.
  String? badgeFor(String featureKey) {
    final b = remoteFeatureBadges[featureKey]?.trim();
    return (b != null && b.isNotEmpty) ? b : null;
  }

  /// Returns `true` when the admin has forced a required binary update OR
  /// when [runningVersion] is older than [minSupportedVersion].
  bool requiresForcedUpdate(String runningVersion) {
    if (forceUpdateEnabled || pushMode == 'force_update') {
      return _isVersionStrictlyOlder(runningVersion, latestAppVersion) ||
          forceUpdateEnabled;
    }
    return _isVersionStrictlyOlder(runningVersion, minSupportedVersion);
  }

  /// Returns `true` when the server requested a dismissible optional update
  /// (`push_mode == 'optional_update'`) and [runningVersion] is older than
  /// [latestAppVersion] (and not already escalated to a forced update).
  bool requiresOptionalUpdate(String runningVersion) {
    if (requiresForcedUpdate(runningVersion)) return false;
    return pushMode == 'optional_update' &&
        _isVersionStrictlyOlder(runningVersion, latestAppVersion);
  }

  static Map<String, dynamic>? _decodeJsonMap(dynamic raw) {
    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }
    if (raw is String && raw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          return Map<String, dynamic>.from(decoded);
        }
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  static List<Map<String, dynamic>>? _decodeJsonMapList(dynamic raw) {
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    if (raw is String && raw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          return decoded
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  static bool _isVersionStrictlyOlder(String current, String target) {
    List<int> parts(String raw) {
      var v = raw.trim();
      if (v.startsWith('v') || v.startsWith('V')) v = v.substring(1).trim();
      final plus = v.indexOf('+');
      if (plus >= 0) v = v.substring(0, plus);
      final segs = v.split('.');
      return List<int>.generate(3, (i) {
        if (i >= segs.length) return 0;
        final digits = RegExp(r'\d+').stringMatch(segs[i]);
        return int.tryParse(digits ?? '0') ?? 0;
      });
    }

    final c = parts(current);
    final t = parts(target);
    for (var i = 0; i < 3; i++) {
      if (t[i] > c[i]) return true;
      if (t[i] < c[i]) return false;
    }
    return false;
  }

  @visibleForTesting
  void applyRemoteMapForTesting(Map<String, dynamic> values) {
    _applyMap(values);
    isLoaded = true;
    notifyListeners();
  }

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
    final customCategories = values['custom_categories_enabled'];
    final hideAmounts = values['hide_amounts_enabled'];
    final txTemplates = values['transaction_templates_enabled'];
    final groupSplitting = values['group_splitting_enabled'];
    final qrInvites = values['qr_invites_enabled'];
    final contactsDiscovery = values['contacts_discovery_enabled'];
    final lendingBalanceSync = values['lending_balance_sync_enabled'];
    final overlayPopups = values['overlay_popups_enabled'];
    final mandatoryAppLock = values['mandatory_app_lock_enabled'];
    final syncInterval = values['sync_interval_minutes'];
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
    if (customCategories is bool) customCategoriesEnabled = customCategories;
    if (hideAmounts is bool) hideAmountsEnabled = hideAmounts;
    if (txTemplates is bool) transactionTemplatesEnabled = txTemplates;
    if (groupSplitting is bool) groupSplittingEnabled = groupSplitting;
    if (qrInvites is bool) qrInvitesEnabled = qrInvites;
    if (contactsDiscovery is bool) contactsDiscoveryEnabled = contactsDiscovery;
    if (lendingBalanceSync is bool) {
      lendingBalanceSyncEnabled = lendingBalanceSync;
    }
    if (overlayPopups is bool) overlayPopupsEnabled = overlayPopups;
    if (mandatoryAppLock is bool) mandatoryAppLockEnabled = mandatoryAppLock;
    if (syncInterval is num && syncInterval >= 1 && syncInterval <= 60) {
      syncIntervalMinutes = syncInterval.round();
    }
    final rcVer = values['remote_config_version'];
    if (rcVer is num && rcVer >= 1) remoteConfigVersion = rcVer.round();
    final mode = values['push_mode'];
    if (mode is String &&
        (mode == 'live_push' ||
            mode == 'optional_update' ||
            mode == 'force_update')) {
      pushMode = mode;
    }
    final pushedAt = values['last_pushed_at'];
    if (pushedAt is String) lastPushedAt = pushedAt.trim();
    final pushNote = values['remote_push_note'];
    if (pushNote is String) remotePushNote = pushNote.trim();
    final forceUpd = values['force_update_enabled'];
    if (forceUpd is bool) forceUpdateEnabled = forceUpd;
    final minVer = values['min_supported_version'];
    if (minVer is String && minVer.trim().isNotEmpty) {
      minSupportedVersion = minVer.trim();
    }
    final latestVer = values['latest_app_version'];
    if (latestVer is String && latestVer.trim().isNotEmpty) {
      latestAppVersion = latestVer.trim();
    }
    final updMsg = values['update_message'];
    final forceMsg = values['force_update_message'];
    if (updMsg is String && updMsg.trim().isNotEmpty) {
      updateMessage = updMsg.trim();
      if (forceMsg is! String || forceMsg.trim().isEmpty) {
        forceUpdateMessage = updMsg.trim();
      }
    }
    if (forceMsg is String && forceMsg.trim().isNotEmpty) {
      forceUpdateMessage = forceMsg.trim();
      if (updMsg is! String || updMsg.trim().isEmpty) {
        updateMessage = forceMsg.trim();
      }
    }
    final forceUrl = values['force_update_download_url'];
    if (forceUrl is String && forceUrl.trim().isNotEmpty) {
      forceUpdateDownloadUrl = forceUrl.trim();
    }
    final banner = values['remote_announcement_banner'];
    if (banner is String) remoteAnnouncementBanner = banner.trim();
    final subtitle = values['remote_announcement_subtitle'];
    if (subtitle is String) remoteAnnouncementSubtitle = subtitle.trim();
    final copyOverrides = _decodeJsonMap(values['remote_copy_overrides']);
    if (copyOverrides != null) {
      remoteCopyOverrides = copyOverrides.map(
        (k, v) => MapEntry(k, v?.toString() ?? ''),
      );
    }
    final themeOverrides = _decodeJsonMap(values['remote_theme_overrides']);
    if (themeOverrides != null) {
      remoteThemeOverrides = themeOverrides;
    }
    final layoutDefaults = _decodeJsonMap(values['remote_layout_defaults']);
    if (layoutDefaults != null) {
      remoteLayoutDefaults = layoutDefaults;
    }
    final badges = _decodeJsonMap(values['remote_feature_badges']);
    if (badges != null) {
      remoteFeatureBadges = badges.map(
        (k, v) => MapEntry(k, v?.toString() ?? ''),
      );
    }
    final offers = _decodeJsonMapList(values['remote_student_offers']);
    if (offers != null) {
      remoteStudentOffers = offers;
    }
  }
}
