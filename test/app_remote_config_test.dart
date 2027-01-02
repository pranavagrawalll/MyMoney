import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mymoney/features/config/app_remote_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'applies remote flags and falls back to the last cached values',
    () async {
      SharedPreferences.setMockInitialValues({});
      final remoteConfig = AppRemoteConfig.instance
        ..publicSiteLive = true
        ..maintenanceMessage = ''
        ..financeNewsEnabled = true
        ..marketWatchEnabled = true
        ..suggestionsEnabled = true
        ..aiChatbotEnabled = true
        ..budgetPlannerEnabled = true
        ..refundTrackerEnabled = true
        ..autopayRemindersEnabled = true
        ..bankImportEnabled = true
        ..smsAutodetectEnabled = true
        ..emergencyPaymentsEnabled = true
        ..calendarViewEnabled = true
        ..investmentsEnabled = true
        ..cloudSyncEnabled = true
        ..smartCalculatorEnabled = true
        ..duplicateChargeTrackerEnabled = true
        ..billScanAndAttachEnabled = true
        ..mymoneyCoinsEnabled = true
        ..newsFeedEnabled = true
        ..passkeyLoginEnabled = true
        ..helpSupportEnabled = true
        ..isLoaded = false;
      final remoteClient = MockClient((request) async {
        expect(request.url.path, '/rest/v1/app_config');
        return http.Response(
          jsonEncode([
            {'key': 'public_site_live', 'value': false},
            {'key': 'maintenance_message', 'value': 'Planned maintenance.'},
            {'key': 'finance_news_enabled', 'value': false},
            {'key': 'market_watch_enabled', 'value': true},
            {'key': 'suggestions_enabled', 'value': false},
            {'key': 'ai_chatbot_enabled', 'value': false},
            {'key': 'budget_planner_enabled', 'value': false},
            {'key': 'refund_tracker_enabled', 'value': false},
            {'key': 'autopay_reminders_enabled', 'value': false},
            {'key': 'bank_import_enabled', 'value': false},
            {'key': 'sms_autodetect_enabled', 'value': false},
            {'key': 'emergency_payments_enabled', 'value': false},
            {'key': 'calendar_view_enabled', 'value': false},
            {'key': 'investments_enabled', 'value': false},
            {'key': 'cloud_sync_enabled', 'value': true},
            {'key': 'smart_calculator_enabled', 'value': false},
            {'key': 'duplicate_charge_tracker_enabled', 'value': false},
            {'key': 'bill_scan_and_attach_enabled', 'value': false},
            {'key': 'mymoney_coins_enabled', 'value': false},
            {'key': 'news_feed_enabled', 'value': false},
            {'key': 'passkey_login_enabled', 'value': false},
            {'key': 'help_support_enabled', 'value': false},
          ]),
          200,
        );
      });

      await remoteConfig.load(client: remoteClient);
      expect(remoteConfig.publicSiteLive, isFalse);
      expect(remoteConfig.maintenanceMessage, 'Planned maintenance.');
      expect(remoteConfig.financeNewsEnabled, isFalse);
      expect(remoteConfig.marketWatchEnabled, isTrue);
      expect(remoteConfig.suggestionsEnabled, isFalse);
      expect(remoteConfig.aiChatbotEnabled, isFalse);
      expect(remoteConfig.budgetPlannerEnabled, isFalse);
      expect(remoteConfig.refundTrackerEnabled, isFalse);
      expect(remoteConfig.autopayRemindersEnabled, isFalse);
      expect(remoteConfig.bankImportEnabled, isFalse);
      expect(remoteConfig.smsAutodetectEnabled, isFalse);
      expect(remoteConfig.emergencyPaymentsEnabled, isFalse);
      expect(remoteConfig.calendarViewEnabled, isFalse);
      expect(remoteConfig.investmentsEnabled, isFalse);
      expect(remoteConfig.cloudSyncEnabled, isTrue);
      expect(remoteConfig.smartCalculatorEnabled, isFalse);
      expect(remoteConfig.duplicateChargeTrackerEnabled, isFalse);
      expect(remoteConfig.billScanAndAttachEnabled, isFalse);
      expect(remoteConfig.mymoneyCoinsEnabled, isFalse);
      expect(remoteConfig.newsFeedEnabled, isFalse);
      expect(remoteConfig.passkeyLoginEnabled, isFalse);
      expect(remoteConfig.helpSupportEnabled, isFalse);
      expect(remoteConfig.effectiveNewsEnabled, isFalse);

      remoteConfig
        ..publicSiteLive = true
        ..maintenanceMessage = 'Default'
        ..financeNewsEnabled = true
        ..marketWatchEnabled = false;
      final offlineClient = MockClient((_) async => http.Response('', 503));
      await remoteConfig.load(client: offlineClient);

      expect(remoteConfig.publicSiteLive, isFalse);
      expect(remoteConfig.maintenanceMessage, 'Planned maintenance.');
      expect(remoteConfig.financeNewsEnabled, isFalse);
      expect(remoteConfig.marketWatchEnabled, isTrue);
    },
  );

  group('Live Push overrides & 3 update modes', () {
    setUp(() {
      final rc = AppRemoteConfig.instance;
      rc
        ..pushMode = 'live_push'
        ..forceUpdateEnabled = false
        ..minSupportedVersion = '1.0.0'
        ..latestAppVersion = '1.0.0'
        ..updateMessage = 'New version available, kindly update the app'
        ..forceUpdateMessage = 'New version available, kindly update the app'
        ..forceUpdateDownloadUrl = AppRemoteConfig.defaultLatestReleaseUrl
        ..remoteAnnouncementBanner = ''
        ..remoteAnnouncementSubtitle = ''
        ..remotePushNote = ''
        ..remoteCopyOverrides = const {}
        ..remoteThemeOverrides = const {}
        ..remoteLayoutDefaults = const {}
        ..remoteFeatureBadges = const {}
        ..remoteStudentOffers = const [];
    });

    test('parses live push banner, subtitle, and JSON-encoded overrides safely', () {
      final rc = AppRemoteConfig.instance;
      rc.applyRemoteMapForTesting({
        'remote_config_version': 12,
        'push_mode': 'live_push',
        'remote_announcement_banner': 'Festive update live!',
        'remote_announcement_subtitle': 'New responsive widgets available.',
        'remote_copy_overrides': jsonEncode({'home_title': 'MyMoney Pro'}),
        'remote_theme_overrides': jsonEncode({'accent': '#064635'}),
        'remote_layout_defaults': jsonEncode({'preset': 'cleanBento'}),
        'remote_feature_badges': jsonEncode({'widgets': 'NEW'}),
        'remote_student_offers': jsonEncode([
          {'id': 'offer_1', 'name': 'Cloud Credits'},
        ]),
      });

      expect(rc.remoteConfigVersion, 12);
      expect(rc.pushMode, 'live_push');
      expect(rc.remoteAnnouncementBanner, 'Festive update live!');
      expect(
        rc.effectiveAnnouncementSubtitle,
        'New responsive widgets available.',
      );
      expect(rc.copyOr('home_title', 'Fallback'), 'MyMoney Pro');
      expect(rc.remoteThemeOverrides['accent'], '#064635');
      expect(rc.remoteLayoutDefaults['preset'], 'cleanBento');
      expect(rc.badgeFor('widgets'), 'NEW');
      expect(rc.remoteStudentOffers, hasLength(1));
      expect(rc.requiresForcedUpdate('1.0.0'), isFalse);
      expect(rc.requiresOptionalUpdate('1.0.0'), isFalse);
      expect(
        rc.forceUpdateDownloadUrl,
        'https://github.com/pranavagrawalll/MyMoney/releases/latest',
      );
    });

    test('handles malformed JSON override strings without crashing', () {
      final rc = AppRemoteConfig.instance;
      rc.applyRemoteMapForTesting({
        'remote_copy_overrides': '{bad json',
        'remote_theme_overrides': 12345,
        'remote_layout_defaults': 'not a map',
        'remote_feature_badges': null,
        'remote_student_offers': '[broken',
      });

      expect(rc.remoteCopyOverrides, isEmpty);
      expect(rc.remoteThemeOverrides, isEmpty);
      expect(rc.remoteLayoutDefaults, isEmpty);
      expect(rc.remoteFeatureBadges, isEmpty);
      expect(rc.remoteStudentOffers, isEmpty);
    });

    test('supports optional_update dismissible mode and force_update gate', () {
      final rc = AppRemoteConfig.instance;

      // Optional update when latest_app_version > runningVersion
      rc.applyRemoteMapForTesting({
        'push_mode': 'optional_update',
        'force_update_enabled': false,
        'min_supported_version': '1.0.0',
        'latest_app_version': '1.3.0',
        'update_message': 'Try the new responsive home widgets!',
      });
      expect(rc.pushMode, 'optional_update');
      expect(rc.effectiveUpdateMessage, 'Try the new responsive home widgets!');
      expect(rc.requiresForcedUpdate('1.0.0'), isFalse);
      expect(rc.requiresOptionalUpdate('1.0.0'), isTrue);
      expect(rc.requiresOptionalUpdate('1.3.0'), isFalse);

      // Escalates to force_update when runningVersion < min_supported_version
      rc.applyRemoteMapForTesting({
        'push_mode': 'optional_update',
        'min_supported_version': '1.2.0',
        'latest_app_version': '1.3.0',
      });
      expect(rc.requiresForcedUpdate('1.0.0'), isTrue);
      expect(rc.requiresOptionalUpdate('1.0.0'), isFalse);

      // Explicit force_update mode
      rc.applyRemoteMapForTesting({
        'push_mode': 'force_update',
        'force_update_enabled': true,
        'min_supported_version': '1.0.0',
        'latest_app_version': '2.0.0',
        'update_message': 'Critical update required.',
      });
      expect(rc.requiresForcedUpdate('1.0.0'), isTrue);
      expect(rc.requiresOptionalUpdate('1.0.0'), isFalse);
      expect(rc.effectiveUpdateMessage, 'Critical update required.');
    });
  });
}
