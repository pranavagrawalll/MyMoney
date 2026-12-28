import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:mymoney/features/auth/services/auth_service.dart';
import 'package:mymoney/features/auth/widgets/welcome_auth_screen.dart';
import 'package:mymoney/features/security/services/app_lock_service.dart';
import 'package:mymoney/features/security/services/web_passkey_bridge.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/page_tutorial.dart';
import 'package:mymoney/services/app_update_service.dart';
import 'package:mymoney/services/tutorial_preferences.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/app_update_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakeWebPasskeyBridge implements WebPasskeyBridge {
  bool supported;
  String? createdCredId;
  bool verifyResult;
  int createCalls = 0;
  int verifyCalls = 0;

  _FakeWebPasskeyBridge({
    this.supported = true,
    this.createdCredId = 'cred_abc123',
    this.verifyResult = true,
  });

  @override
  Future<bool> isSupported() async => supported;

  @override
  Future<String?> createCredential({
    required String accountId,
    required String displayName,
  }) async {
    createCalls++;
    return createdCredId;
  }

  @override
  Future<bool> verifyCredential({required String credentialId}) async {
    verifyCalls++;
    return verifyResult;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Web spotlight tutorial defaults', () {
    test('defaults OFF on Web and persists explicit toggle ON', () async {
      final prefs = TutorialPreferences.instance;

      await prefs.load(
        accountId: 'web_user_1',
        force: true,
        isWebOverride: true,
      );
      expect(prefs.isGlobalEnabled, isFalse);
      expect(prefs.shouldShowForPage(PageTutorials.overviewKey), isFalse);

      // User toggles Tutorials ON explicitly -> persisted even on Web.
      await prefs.setGlobalEnabled(true, accountId: 'web_user_1');
      expect(prefs.isGlobalEnabled, isTrue);
      expect(prefs.shouldShowForPage(PageTutorials.overviewKey), isTrue);

      await prefs.load(
        accountId: 'web_user_1',
        force: true,
        isWebOverride: true,
      );
      expect(prefs.isGlobalEnabled, isTrue);
      expect(prefs.shouldShowForPage(PageTutorials.overviewKey), isTrue);
    });

    test('keeps default ON on non-web platforms', () async {
      final prefs = TutorialPreferences.instance;
      await prefs.load(
        accountId: 'native_user_1',
        force: true,
        isWebOverride: false,
      );
      expect(prefs.isGlobalEnabled, isTrue);
      expect(prefs.shouldShowForPage(PageTutorials.overviewKey), isTrue);
    });
  });

  group('WebAuthn passkey support in AppLockService', () {
    test('enrolls, verifies, handles cancel, and clears web passkey credential',
        () async {
      final bridge = _FakeWebPasskeyBridge(
        supported: true,
        createdCredId: 'web_cred_01',
        verifyResult: false,
      );
      final lock = AppLockService(
        webPasskeyBridge: bridge,
        isWebOverride: true,
      );

      final enableRes = await lock.enable(
        accountId: 'acc_web_1',
        displayName: 'Web Tester',
      );
      expect(enableRes.success, isTrue);
      expect(bridge.createCalls, 1);
      expect(await lock.isEnrolledForAccount('acc_web_1'), isTrue);

      // Cancelled assertion returns false safely.
      expect(
        await lock.authenticateForSignIn(accountId: 'acc_web_1'),
        isFalse,
      );
      expect(bridge.verifyCalls, 1);

      // Successful assertion unlocks and returns true.
      bridge.verifyResult = true;
      expect(
        await lock.authenticateForSignIn(accountId: 'acc_web_1'),
        isTrue,
      );
      expect(bridge.verifyCalls, 2);
      expect(lock.isLocked, isFalse);

      // Disable clears enrollment.
      final disableRes = await lock.disable(accountId: 'acc_web_1');
      expect(disableRes.success, isTrue);
      expect(await lock.isEnrolledForAccount('acc_web_1'), isFalse);
    });

    test('returns graceful message when browser does not support WebAuthn',
        () async {
      final bridge = _FakeWebPasskeyBridge(supported: false);
      final lock = AppLockService(
        webPasskeyBridge: bridge,
        isWebOverride: true,
      );

      final res = await lock.enable(accountId: 'acc_web_unsupported');
      expect(res.success, isFalse);
      expect(res.message, isNotNull);
      expect(await lock.isEnrolledForAccount('acc_web_unsupported'), isFalse);
    });
  });

  group('Remembered account passkey sign-in widget test', () {
    late Directory testDir;

    setUpAll(() async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      testDir =
          await Directory.systemTemp.createTemp('mymoney_remembered_pk_test_');
      AccountStorageService.setRootDirectoryForTesting(testDir.path);
    });

    tearDownAll(() async {
      await AuthService.instance.resetForTesting();
      AccountStorageService.setRootDirectoryForTesting(null);
      await AppDatabase.instance.close();
      AppDatabase.setDatabasePathForTesting(null);
      if (await testDir.exists()) await testDir.delete(recursive: true);
    });

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      await AuthService.instance.resetForTesting();
      final regFile = File('${testDir.path}/accounts_registry.json');
      if (await regFile.exists()) await regFile.delete();
      await AuthService.instance.initialize();
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets(
        'shows Sign in with Passkey directly for remembered account with passkey enrolled',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final user = await tester.runAsync(() async {
        debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
        try {
          final acct = await AuthService.instance.signUp(
            username: 'remembered_pk',
            password: 'secret-password',
            email: 'remembered@example.com',
            fullName: 'Remembered User',
            occupation: 'Student',
          );
          await AuthService.instance.markEmailVerified(accountId: acct.id);
          await AuthService.instance.logOutCurrentAccount();
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool('mymoney_app_lock_enabled_v1_${acct.id}', true);
          return acct;
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      });

      final bridge = _FakeWebPasskeyBridge(
        supported: true,
        createdCredId: 'cred_rem_1',
        verifyResult: true,
      );
      final lock = AppLockService(
        webPasskeyBridge: bridge,
        isWebOverride: true,
      );
      final prefs = await tester.runAsync(SharedPreferences.getInstance);
      await tester.runAsync(
        () => prefs!.setString(
          'mymoney_web_passkey_cred_v1_${user!.id}',
          'cred_rem_1',
        ),
      );

      var authCompleted = false;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: WelcomeAuthScreen(
            authService: AuthService.instance,
            initialMode: AuthInitialMode.login,
            appLockService: lock,
            onAuthCompleted: () => authCompleted = true,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      final btn = find.byKey(const ValueKey('remembered_passkey_signin_btn'));
      expect(btn, findsOneWidget);
      expect(find.text('Sign in with Passkey'), findsOneWidget);

      await tester.tap(btn);
      for (var i = 0; i < 60 && !authCompleted; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
        if (find.text('Start Fresh').evaluate().isNotEmpty) {
          await tester.tap(find.text('Start Fresh'));
          await tester.pump();
        }
      }
      expect(authCompleted, isTrue);
      expect(bridge.verifyCalls, 1);
      expect(AuthService.instance.currentAccount?.id, user!.id);
    });
  });

  group('GitHub Release Update Checker & 3-option popup', () {
    test('compares semantic versions accurately', () {
      expect(AppUpdateService.isNewerVersion('v1.2.0', '1.0.0'), isTrue);
      expect(AppUpdateService.isNewerVersion('1.0.1+2', '1.0.0'), isTrue);
      expect(AppUpdateService.isNewerVersion('v1.0.0', '1.0.0'), isFalse);
      expect(AppUpdateService.isNewerVersion('0.9.5', '1.0.0'), isFalse);
      expect(AppUpdateService.isNewerVersion('2.0.0-beta.1', '1.9.9'), isTrue);
    });

    test('handles newer release, offline failure, and Don\'t Show Again persistence',
        () async {
      final service = AppUpdateService(currentVersion: '1.0.0');

      final newerClient = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'tag_name': 'v1.4.0',
            'name': 'MyMoney 1.4.0',
            'body': 'Bug fixes and performance improvements.',
            'html_url':
                'https://github.com/pranavagrawalll/MyMoney/releases/tag/v1.4.0',
          }),
          200,
        );
      });

      final info = await service.checkForUpdate(client: newerClient);
      expect(info, isNotNull);
      expect(info!.latestVersion, '1.4.0');
      expect(service.shouldShowPrompt, isTrue);

      // Offline/error fails safely returning null.
      final offlineClient = MockClient((_) async => throw Exception('offline'));
      expect(await service.checkForUpdate(client: offlineClient), isNull);

      // Persisting Don't Show Again suppresses subsequent checks for v1.4.0.
      await service.dontShowAgain('v1.4.0');
      expect(await service.isSuppressed('v1.4.0'), isTrue);
      expect(await service.checkForUpdate(client: newerClient), isNull);
    });

    testWidgets('Update dialog exposes Update Now, Later, and Don\'t Show Again in en/hi/mr',
        (tester) async {
      final service = AppUpdateService(currentVersion: '1.0.0');
      const update = AppUpdateInfo(
        currentVersion: '1.0.0',
        latestVersion: '1.5.0',
        tagName: 'v1.5.0',
        releaseName: 'MyMoney 1.5.0',
        releaseNotes: 'New Liquid Glass polish.',
        releaseUrl: 'https://github.com/pranavagrawalll/MyMoney/releases/tag/v1.5.0',
      );
      service.resetForTest(availableUpdate: update);

      Uri? launchedUri;
      final palette = ThemeController.builtInPresets['Emerald Green']!;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          theme: buildAppTheme(palette, Brightness.light),
          home: Scaffold(
            body: AppUpdateBanner(
              palette: palette,
              service: service,
              urlLauncher: (uri) async {
                launchedUri = uri;
                return true;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Banner is shown.
      expect(find.byKey(const ValueKey('app_update_banner')), findsOneWidget);

      // Open 3-option popup from banner.
      await tester.tap(find.byKey(const ValueKey('update_banner_view_btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('app_update_dialog')), findsOneWidget);
      expect(find.byKey(const ValueKey('update_dialog_now_btn')), findsOneWidget);
      expect(find.byKey(const ValueKey('update_dialog_later_btn')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('update_dialog_dont_show_btn')),
        findsOneWidget,
      );

      // Tap Update Now -> opens GitHub release URL.
      await tester.tap(find.byKey(const ValueKey('update_dialog_now_btn')));
      await tester.pumpAndSettle();
      expect(launchedUri.toString(), update.releaseUrl);
      expect(service.shouldShowPrompt, isFalse);

      // Reset and verify Later dismisses temporarily without suppressing.
      service.resetForTest(availableUpdate: update);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('update_banner_view_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('update_dialog_later_btn')));
      await tester.pumpAndSettle();
      expect(service.isDismissedForSession, isTrue);
      expect(await service.isSuppressed('v1.5.0'), isFalse);

      // Reset and verify Don't Show Again persists suppression.
      service.resetForTest(availableUpdate: update);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('update_banner_view_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('update_dialog_dont_show_btn')));
      await tester.pumpAndSettle();
      expect(await service.isSuppressed('v1.5.0'), isTrue);

      // Verify Hindi and Marathi localizations load properly.
      for (final locale in [const Locale('hi'), const Locale('mr')]) {
        service.resetForTest(availableUpdate: update);
        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            theme: buildAppTheme(palette, Brightness.light),
            home: Scaffold(
              body: AppUpdateBanner(palette: palette, service: service),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('app_update_banner')), findsOneWidget);
      }
    });
  });
}
