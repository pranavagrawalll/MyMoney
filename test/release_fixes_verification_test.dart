import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:mymoney/features/auth/services/auth_service.dart';
import 'package:mymoney/features/auth/services/secure_session_storage.dart';
import 'package:mymoney/features/security/services/app_lock_service.dart';
import 'package:mymoney/features/security/widgets/app_lock_screen.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/screens/more_screen.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final emeraldPalette = ThemeController.builtInPresets['Emerald Green']!;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Complete Localization (EN / HI / MR)', () {
    testWidgets('MoreScreen renders Hindi translations across headers and tiles',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('hi'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(
            body: MoreScreen(
              palette: emeraldPalette,
              onOpenLanguage: () {},
              onOpenAccount: () {},
              onOpenLending: () {},
              onOpenHousehold: () {},
              onOpenSmartRules: () {},
              onOpenExportData: () {},
              onOpenPermissions: () {},
              onOpenManageAccounts: () {},
              onOpenTrash: () {},
              onOpenThemeSettings: () {},
              onConfirmExit: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('अधिक'), findsOneWidget);
      expect(find.text('खाता और त्वरित सेटिंग्स'), findsOneWidget);
      expect(find.text('भाषा'), findsOneWidget);
      expect(find.text('उधार देना / लेना'), findsOneWidget);
      expect(find.text('परिवार और ग्रुप विभाजन'), findsOneWidget);
    });

    testWidgets('MoreScreen renders Marathi translations across headers and tiles',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('mr'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(
            body: MoreScreen(
              palette: emeraldPalette,
              onOpenLanguage: () {},
              onOpenAccount: () {},
              onOpenLending: () {},
              onOpenHousehold: () {},
              onOpenSmartRules: () {},
              onOpenExportData: () {},
              onOpenPermissions: () {},
              onOpenManageAccounts: () {},
              onOpenTrash: () {},
              onOpenThemeSettings: () {},
              onConfirmExit: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('अधिक'), findsOneWidget);
      expect(find.text('खाते व जलद सेटिंग्ज'), findsOneWidget);
      expect(find.text('भाषा'), findsOneWidget);
      expect(find.text('उधार देणे / घेणे'), findsOneWidget);
      expect(find.text('कुटुंब व गट खर्च विभागणी'), findsOneWidget);
    });
  });

  group('Persistent Auth Session & Themed App Lock', () {
    test('AppLockService supports hashed fallback PIN verification', () async {
      final service = AppLockService(
        capabilityChecker: () async => true,
        verifier: (_) async => false,
      );
      await service.setFallbackPin('1234', accountId: 'acct_pin_test');
      service.resetForTest(enabled: true, supported: true);

      expect(service.isLocked, isTrue);
      expect(
        await service.verifyFallbackPin('0000', accountId: 'acct_pin_test'),
        isFalse,
      );
      expect(service.isLocked, isTrue);
      expect(
        await service.verifyFallbackPin('1234', accountId: 'acct_pin_test'),
        isTrue,
      );
      expect(service.isLocked, isFalse);
    });

    testWidgets('AppLockScreen displays emerald lock UI and fallback PIN toggle',
        (tester) async {
      final service = AppLockService(
        capabilityChecker: () async => true,
        verifier: (_) async => true,
      );
      await service.setFallbackPin('2468', accountId: 'acct_ui');
      service.resetForTest(enabled: true, supported: true);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: AppLockScreen(
            service: service,
            onUsePasswordFallback: () {},
          ),
        ),
      );
      await tester.pump();

      expect(find.text('MyMoney is locked'), findsOneWidget);
      expect(find.byKey(const ValueKey('app_lock_unlock_btn')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('app_lock_toggle_pin_btn')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('app_lock_toggle_pin_btn')));
      await tester.pump();
      expect(find.byKey(const ValueKey('app_lock_pin_field')), findsOneWidget);
    });

    test('AuthService preserves last signed-in account metadata across restart',
        () async {
      final tempDir =
          await Directory.systemTemp.createTemp('mymoney_auth_persist_');
      addTearDown(() async {
        AccountStorageService.setRootDirectoryForTesting(null);
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final storage = AccountStorageService.instance;
      AccountStorageService.setRootDirectoryForTesting(tempDir.path);
      final sessionStorage = SecureSessionStorage(
        fallbackDirectoryResolver: () => tempDir.path,
        isTestEnvironmentOverride: true,
      );

      final firstAuth = AuthService(
        storage: storage,
        sessionStorage: sessionStorage,
        hashIterations: 1000,
      );
      await firstAuth.initialize();
      final account = await firstAuth.signUp(
        username: 'persistuser',
        password: 'Password123!',
        email: 'persist@example.com',
        fullName: 'Persist Tester',
        occupation: 'Engineer',
      );
      // Mark the registered account emailVerified = true and issue a persisted
      // session token to simulate a signed-in user across cold restart.
      final regFile = await storage.registryFile();
      final decoded = jsonDecode(await regFile.readAsString()) as List<dynamic>;
      for (final item in decoded) {
        if (item is Map<String, dynamic> && item['id'] == account.id) {
          item['emailVerified'] = true;
        }
      }
      await regFile.writeAsString(jsonEncode(decoded));
      await sessionStorage.issueSessionToken(account.id);
      await sessionStorage.writeActiveAccountId(account.id);
      await sessionStorage.writeSignedInAccountIds([account.id]);
      await sessionStorage.writeLastSignedInAccountId(account.id);

      final secondAuth = AuthService(
        storage: storage,
        sessionStorage: sessionStorage,
        hashIterations: 1000,
      );
      await secondAuth.initialize();
      expect(secondAuth.lastSignedInAccountId, account.id);
      expect(secondAuth.rememberedAccount?.id, account.id);
      // Cold restart intentionally keeps the session locked until credentials pass.
      expect(secondAuth.currentAccount, isNull);
      expect(await sessionStorage.hasSessionToken(account.id), isTrue);
    });
  });

  group('Supabase Realtime Error Fallback', () {
    test('CloudSyncService falls back silently to polling on channelError', () {
      final sync = CloudSyncService.instance;
      addTearDown(sync.stopRealtimeSubscription);

      sync.handleRealtimeStatus(
        RealtimeSubscribeStatus.channelError,
        'Unable to subscribe to autopay_mandates',
      );
      expect(sync.isRealtimeConnected, isFalse);
      expect(sync.isRealtimeUsingPollingFallback, isTrue);

      sync.handleRealtimeStatus(RealtimeSubscribeStatus.subscribed);
      expect(sync.isRealtimeConnected, isTrue);
      expect(sync.isRealtimeUsingPollingFallback, isFalse);
    });
  });
}
