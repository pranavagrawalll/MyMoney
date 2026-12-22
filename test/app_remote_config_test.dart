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
}
