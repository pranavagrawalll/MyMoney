import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mymoney/features/auth/services/secure_session_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Secure cloud session storage', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('does not persist cloud credentials in plaintext fallback', () async {
      final storage = SecureSessionStorage(isTestEnvironmentOverride: false);

      await expectLater(
        storage.writeCloudSession(
          'account-1',
          const CloudAuthSession(
            userId: 'cloud-user-1',
            accessToken: 'access-secret',
            refreshToken: 'refresh-secret',
          ),
        ),
        throwsA(isA<StateError>()),
      );

      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getKeys().where(
          (key) => key.contains('cloud_session_account-1'),
        ),
        isEmpty,
      );
    });

    test('ignores previously stored plaintext cloud credentials', () async {
      SharedPreferences.setMockInitialValues({
        'mymoney_secure_fallback_mymoney_secure_cloud_session_account-1':
            jsonEncode(
              const CloudAuthSession(
                userId: 'cloud-user-1',
                accessToken: 'old-access-secret',
                refreshToken: 'old-refresh-secret',
              ).toMap(),
            ),
      });
      final storage = SecureSessionStorage(isTestEnvironmentOverride: false);

      expect(await storage.readCloudSession('account-1'), isNull);
    });

    test('keeps test-environment fallback available for isolated tests', () async {
      final storage = SecureSessionStorage(isTestEnvironmentOverride: true);
      const session = CloudAuthSession(
        userId: 'cloud-user-1',
        accessToken: 'access-secret',
        refreshToken: 'refresh-secret',
      );

      await storage.writeCloudSession('account-1', session);

      expect(await storage.readCloudSession('account-1'), isNotNull);
    });
  });
}