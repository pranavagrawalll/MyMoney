import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mymoney/features/config/app_remote_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('applies remote flags and falls back to the last cached values', () async {
    SharedPreferences.setMockInitialValues({});
    final remoteConfig = AppRemoteConfig.instance
      ..publicSiteLive = true
      ..maintenanceMessage = ''
      ..financeNewsEnabled = true
      ..marketWatchEnabled = true
      ..isLoaded = false;
    final remoteClient = MockClient((request) async {
      expect(request.url.path, '/rest/v1/app_config');
      return http.Response(
        jsonEncode([
          {'key': 'public_site_live', 'value': false},
          {'key': 'maintenance_message', 'value': 'Planned maintenance.'},
          {'key': 'finance_news_enabled', 'value': false},
          {'key': 'market_watch_enabled', 'value': true},
        ]),
        200,
      );
    });

    await remoteConfig.load(client: remoteClient);
    expect(remoteConfig.publicSiteLive, isFalse);
    expect(remoteConfig.maintenanceMessage, 'Planned maintenance.');
    expect(remoteConfig.financeNewsEnabled, isFalse);
    expect(remoteConfig.marketWatchEnabled, isTrue);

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
  });
}