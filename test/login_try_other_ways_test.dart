import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:mymoney/features/auth/services/auth_service.dart';
import 'package:mymoney/features/auth/widgets/welcome_auth_screen.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/features/security/services/app_lock_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory testDir;
  var accountSeq = 0;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    testDir = await Directory.systemTemp.createTemp('mymoney_login_flow_test_');
    AccountStorageService.setRootDirectoryForTesting(testDir.path);
  });

  tearDownAll(() async {
    await AuthService.instance.resetForTesting();
    AccountStorageService.setRootDirectoryForTesting(null);
    await AppDatabase.instance.close();
    AppDatabase.setDatabasePathForTesting(null);
    if (await testDir.exists()) await testDir.delete(recursive: true);
  });

  Future<({String id, String username})> createVerifiedUser() async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    try {
      final n = accountSeq++;
      final username = 'passkey_user_$n';
      final account = await AuthService.instance.signUp(
        username: username,
        password: 'correct-password',
        email: 'passkey$n@example.com',
        fullName: 'Passkey Tester',
        occupation: 'Engineer',
      );
      await AuthService.instance.markEmailVerified(accountId: account.id);
      await AuthService.instance.logOutCurrentAccount();
      return (id: account.id, username: username);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  }

  Future<void> waitFor(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 60; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
      if (finder.evaluate().isNotEmpty) return;
    }
  }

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
    'hides Forgot password and Try other ways initially; 1 wrong password reveals Try other ways with Forgot password only when no Passkey is set',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final user = (await tester.runAsync(createVerifiedUser))!;
      final lockService = AppLockService(
        capabilityChecker: () async => true,
        verifier: (_) async => true,
      );

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: WelcomeAuthScreen(
            authService: AuthService.instance,
            initialMode: AuthInitialMode.login,
            appLockService: lockService,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Initially clean: neither Forgot password nor Try other ways is visible.
      expect(find.text('Forgot password?'), findsNothing);
      expect(find.text('Forgot password'), findsNothing);
      expect(find.text('Try other ways'), findsNothing);
      expect(find.text('Login using Passkey'), findsNothing);

      // Submit 1 wrong password.
      await tester.enterText(
        find.byKey(const ValueKey('login_username_field')),
        user.username,
      );
      await tester.enterText(
        find.byKey(const ValueKey('login_password_field')),
        'wrong-password',
      );
      await tester.tap(find.byKey(const ValueKey('login_submit_btn')));
      await waitFor(tester, find.text('Try other ways'));

      expect(find.text('Try other ways'), findsOneWidget);
      expect(find.text('Incorrect password. Please try again.'), findsWidgets);

      // Expand Try other ways -> only Forgot password (no Passkey enrolled).
      await tester.tap(find.byKey(const ValueKey('try_other_ways_btn')));
      await waitFor(tester, find.byKey(const ValueKey('forgot_password_btn')));

      expect(find.byKey(const ValueKey('forgot_password_btn')), findsOneWidget);
      expect(find.text('Forgot password'), findsOneWidget);
      expect(find.byKey(const ValueKey('passkey_login_btn')), findsNothing);
      expect(find.text('Login using Passkey'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Try other ways shows Forgot password + Login using Passkey when enrolled, handles cancel gracefully, and signs in on success',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final user = (await tester.runAsync(createVerifiedUser))!;
      var shouldSucceed = false;
      final lockService = AppLockService(
        capabilityChecker: () async => true,
        verifier: (_) async => shouldSucceed,
      );
      // Enroll Passkey for this account.
      final prefs = await tester.runAsync(SharedPreferences.getInstance);
      await tester.runAsync(
        () => prefs!.setBool('mymoney_app_lock_enabled_v1_${user.id}', true),
      );

      var authCompleted = false;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: WelcomeAuthScreen(
            authService: AuthService.instance,
            initialMode: AuthInitialMode.login,
            appLockService: lockService,
            onAuthCompleted: () => authCompleted = true,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Still clean initially.
      expect(find.text('Try other ways'), findsNothing);
      expect(find.text('Forgot password?'), findsNothing);

      // Wrong password reveals Try other ways.
      await tester.enterText(
        find.byKey(const ValueKey('login_username_field')),
        user.username,
      );
      await tester.enterText(
        find.byKey(const ValueKey('login_password_field')),
        'wrong-pass',
      );
      await tester.tap(find.byKey(const ValueKey('login_submit_btn')));
      await waitFor(tester, find.text('Try other ways'));

      await tester.tap(find.byKey(const ValueKey('try_other_ways_btn')));
      await waitFor(tester, find.byKey(const ValueKey('passkey_login_btn')));

      // Both options visible.
      expect(find.text('Forgot password'), findsOneWidget);
      expect(find.text('Login using Passkey'), findsOneWidget);

      // Cancel passkey prompt -> stays in flow with clear message.
      await tester.tap(find.byKey(const ValueKey('passkey_login_btn')));
      await waitFor(
        tester,
        find.text('Passkey sign-in was cancelled or failed. Please try again.'),
      );
      expect(authCompleted, isFalse);
      expect(
        find.text('Passkey sign-in was cancelled or failed. Please try again.'),
        findsWidgets,
      );

      // Succeed passkey prompt -> completes login.
      shouldSucceed = true;
      await tester.tap(find.byKey(const ValueKey('passkey_login_btn')));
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
      expect(AuthService.instance.currentAccount?.id, user.id);
      expect(tester.takeException(), isNull);
    },
  );
}
