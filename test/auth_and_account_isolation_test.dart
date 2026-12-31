import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/account/widgets/account_screen.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:mymoney/features/auth/services/auth_service.dart';
import 'package:mymoney/features/auth/services/otp_delivery_service.dart';
import 'package:mymoney/features/auth/services/password_hasher.dart';
import 'package:mymoney/features/auth/services/reverse_whatsapp_otp_service.dart';
import 'package:mymoney/features/auth/services/secure_session_storage.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/auth/widgets/key_lock_otp_screen.dart';
import 'package:mymoney/features/auth/widgets/welcome_auth_screen.dart';
import 'package:mymoney/features/auth/widgets/welcome_splash_screen.dart';
import 'package:mymoney/features/sync/models/cloud_sync_config.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/main.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/finance_transaction.dart';
import 'package:mymoney/repositories/account_repository.dart';
import 'package:mymoney/repositories/investment_repository.dart';
import 'package:mymoney/repositories/transaction_repository.dart';
import 'package:mymoney/widgets/app_animations.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _RateLimitedOtpGateway extends InMemoryTestOtpGateway {
  _RateLimitedOtpGateway()
    : super(resendCooldown: Duration.zero, codeGenerator: () => '482916');

  @override
  Future<OtpChallenge> resendCode(OtpChallenge previous) async {
    throw const OtpDeliveryException(
      'For security purposes, you can only request this after 3 seconds. Retry Send',
    );
  }
}

class _BareRateLimitedOtpGateway extends InMemoryTestOtpGateway {
  _BareRateLimitedOtpGateway()
    : super(resendCooldown: Duration.zero, codeGenerator: () => '482916');

  @override
  Future<OtpChallenge> resendCode(OtpChallenge previous) async {
    throw const OtpDeliveryException('Email rate limit exceeded');
  }
}

class _InitialDeliveryFailureGateway extends InMemoryTestOtpGateway {
  int sendAttempts = 0;

  @override
  Future<OtpChallenge> sendCode({
    required OtpChannelMode mode,
    required String destination,
  }) async {
    sendAttempts++;
    throw const OtpDeliveryException('Unsupported phone provider');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PasswordHasher (PBKDF2-HMAC-SHA256)', () {
    test('hashes with unique random salt and verifies accurately', () {
      const secret = 'SuperSecret#2026!';
      final first = PasswordHasher.hashPassword(secret, iterations: 1000);
      final second = PasswordHasher.hashPassword(secret, iterations: 1000);

      expect(first.salt, isNot(equals(second.salt)));
      expect(first.hash, isNot(equals(second.hash)));
      expect(first.hash.contains(secret), isFalse);

      expect(
        PasswordHasher.verifyPassword(
          password: secret,
          storedHash: first.hash,
          storedSalt: first.salt,
        ),
        isTrue,
      );
      expect(
        PasswordHasher.verifyPassword(
          password: 'WrongPassword',
          storedHash: first.hash,
          storedSalt: first.salt,
        ),
        isFalse,
      );
      expect(
        PasswordHasher.verifyPassword(
          password: '',
          storedHash: first.hash,
          storedSalt: first.salt,
        ),
        isFalse,
      );
    });
  });

  group('Per-Account Data Isolation & Persistence', () {
    late Directory tempRoot;
    late AuthService auth;

    setUpAll(() {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    });

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      tempRoot = await Directory.systemTemp.createTemp('mymoney_isolation_');
      AccountStorageService.setRootDirectoryForTesting(tempRoot.path);
      AppDatabase.setDatabasePathForTesting(null);
      await AppDatabase.instance.close();
      await databaseFactoryFfi.setDatabasesPath(
        p.join(tempRoot.path, 'legacy_db'),
      );

      auth = AuthService(hashIterations: 500);
      await auth.initialize();
    });

    tearDown(() async {
      CloudSyncService.instance.detachActiveAccount();
      await auth.resetForTesting();
      AccountStorageService.setRootDirectoryForTesting(null);
      await AppDatabase.instance.close();
      if (await tempRoot.exists()) {
        await tempRoot.delete(recursive: true);
      }
    });

    test('isolates SQLite databases, balances, themes & persists across logout/login', () async {
      // 1. User Alice signs up and receives dedicated vault directory.
      final alice = await auth.signUp(
        username: 'alice_wealth',
        password: 'AlicePassword1',
        email: 'alice@example.com',
        fullName: 'Alice Sharma',
        dateOfBirth: DateTime(1998, 4, 14),
        occupation: 'Architect',
      );
      await auth.markEmailVerified(accountId: alice.id);

      final accountRepo = AccountRepository();
      final txRepo = TransactionRepository();
      final invRepo = InvestmentRepository();

      await accountRepo.addAccount(
        const FinanceAccount(
          id: 'cash_a',
          name: 'Cash',
          type: 'Cash',
          balance: 10000,
        ),
      );
      await accountRepo.addAccount(
        const FinanceAccount(
          id: 'card_a',
          name: 'Card',
          type: 'Card',
          balance: 5000,
        ),
      );
      await accountRepo.addAccount(
        const FinanceAccount(
          id: 'upi_a',
          name: 'UPI',
          type: 'UPI',
          balance: 2000,
        ),
      );

      // Spend ₹1,500 on Cash & buy ₹3,000 Equity from Cash -> Total Balance = ₹12,500.
      await txRepo.addTransactionWithBalance(
        FinanceTransaction(
          id: 'tx_alice_1',
          accountId: 'cash_a',
          title: 'Metro Groceries',
          category: 'Food',
          paymentMethod: 'Cash',
          amount: 1500,
          isIncome: false,
          date: DateTime(2026, 12, 18),
        ),
        8500,
      );
      await invRepo.addBuy(
        assetType: 'Stock',
        assetName: 'INFY',
        symbol: 'INFY',
        accountId: 'cash_a',
        paymentMethod: 'Cash',
        quantity: 2,
        quantityUnit: 'shares',
        unitPrice: 1500,
        date: DateTime(2026, 12, 18),
      );

      final aliceTheme = ThemeController();
      await aliceTheme.load(accountId: alice.id);
      aliceTheme.applyPreset('Emerald Noir');
      aliceTheme.dispose();

      final aliceDir = await AccountStorageService.instance.accountDirectory(
        alice.id,
      );
      expect(
        await File(p.join(aliceDir.path, 'mymoney_${alice.id}.db')).exists(),
        isTrue,
      );

      // 2. User Bob signs up -> completely clean vault, zero access to Alice's rows.
      final bob = await auth.signUp(
        username: 'bob_dev',
        password: 'BobPassword1',
        email: 'bob@example.com',
        fullName: 'Bob Patel',
        occupation: 'Engineer',
      );
      await auth.markEmailVerified(accountId: bob.id);

      final bobAccounts = await accountRepo.getAccounts();
      final bobTxs = await txRepo.getTransactions();
      final bobHoldings = await invRepo.getHoldings();
      expect(bobAccounts, isEmpty);
      expect(bobTxs, isEmpty);
      expect(bobHoldings, isEmpty);

      final bobTheme = ThemeController();
      await bobTheme.load(accountId: bob.id);
      expect(bobTheme.activePreset, 'Emerald Green');
      bobTheme.dispose();

      // 3. Log out Bob -> log back in as Alice -> everything intact!
      await auth.logOutCurrentAccount();
      expect(auth.currentAccount, isNull);
      expect(await aliceDir.exists(), isTrue);

      await auth.signIn(username: 'alice_wealth', password: 'AlicePassword1');
      final reloadedAccounts = await accountRepo.getAccounts();
      final reloadedTxs = await txRepo.getTransactions();
      final reloadedHoldings = await invRepo.getHoldings();

      final aliceTotalBalance = reloadedAccounts.fold<double>(
        0,
        (sum, a) => sum + a.balance,
      );
      expect(aliceTotalBalance, closeTo(12500.0, 1e-6));
      expect(reloadedTxs.length, 1);
      expect(reloadedTxs.first.title, 'Metro Groceries');
      expect(reloadedHoldings.length, 1);
      expect(reloadedHoldings.first.investedAmount, closeTo(3000.0, 1e-6));

      final restoredTheme = ThemeController();
      await restoredTheme.load(accountId: alice.id);
      expect(restoredTheme.activePreset, 'Emerald Noir');
      restoredTheme.dispose();

      // Registry JSON never contains plaintext passwords.
      final registryText =
          await (await AccountStorageService.instance.registryFile())
              .readAsString();
      expect(registryText.contains('AlicePassword1'), isFalse);
      expect(registryText.contains('BobPassword1'), isFalse);
    });

    test(
      'migrates pre-existing un-scoped mymoney.db into first account safely',
      () async {
        // Seed legacy un-scoped mymoney.db before auth existed.
        final legacyPath = await AccountStorageService.instance
            .legacyDatabasePath();
        await Directory(p.dirname(legacyPath)).create(recursive: true);
        AppDatabase.setDatabasePathForTesting(legacyPath);
        await AccountRepository().addAccount(
          const FinanceAccount(
            id: 'legacy_cash',
            name: 'Cash',
            type: 'Cash',
            balance: 4200,
          ),
        );
        await TransactionRepository().addTransactionWithBalance(
          FinanceTransaction(
            id: 'legacy_tx_1',
            accountId: 'legacy_cash',
            title: 'Legacy Record',
            category: 'Salary',
            paymentMethod: 'Cash',
            amount: 800,
            isIncome: true,
            date: DateTime(2026, 12, 10),
          ),
          5000,
        );
        await AppDatabase.instance.close();
        AppDatabase.setDatabasePathForTesting(null);

        expect(await auth.hasPendingLegacyDatabase(), isTrue);
        final legacyOwner = await auth.signUp(
          username: 'legacy_owner',
          password: 'LegacyPassword1',
          email: 'legacy@example.com',
          fullName: 'Legacy Owner',
          occupation: 'Founder',
        );
        await auth.markEmailVerified(accountId: legacyOwner.id);
        final ok = await auth.attachLegacyDataToCurrentAccount();
        expect(ok, isTrue);
        expect(await auth.hasPendingLegacyDatabase(), isFalse);

        final migratedAccounts = await AccountRepository().getAccounts();
        final migratedTxs = await TransactionRepository().getTransactions();
        expect(migratedAccounts.first.balance, closeTo(5000.0, 1e-6));
        expect(migratedTxs.single.title, 'Legacy Record');
      },
    );

    test(
      'new accounts stay pending until email OTP verification completes',
      () async {
        final pending = await auth.signUp(
          username: 'pending_user',
          password: 'PendingPassword1',
          email: 'pending@example.com',
          fullName: 'Pending User',
          occupation: 'Tester',
        );

        expect(auth.currentAccount, isNull);
        await expectLater(
          () => auth.signIn(
            username: 'pending_user',
            password: 'PendingPassword1',
          ),
          throwsA(isA<EmailVerificationRequiredException>()),
        );

        final restartedAuth = AuthService(hashIterations: 400);
        await restartedAuth.initialize();
        expect(restartedAuth.currentAccount, isNull);
        expect(restartedAuth.rememberedAccount?.emailVerified, isFalse);
        await expectLater(
          () => restartedAuth.signIn(
            username: 'pending_user',
            password: 'PendingPassword1',
          ),
          throwsA(isA<EmailVerificationRequiredException>()),
        );
        await restartedAuth.resetForTesting();

        await auth.cancelEmailVerification(pending.id, notify: false);
        expect(auth.currentAccount, isNull);
        expect(auth.signedInAccounts, isEmpty);
      },
    );
  });

  group('OTP Delivery & Animated Key-Lock Widget', () {
    test('phone OTP destinations use strict E.164, not the display format', () {
      final account = UserAccount(
        id: 'phone-test',
        username: 'phone_test',
        fullName: 'Phone Test',
        email: 'phone@example.com',
        phoneCountryCode: '+91',
        phoneNumber: '00000 00000',
        occupation: 'Tester',
        passwordHash: 'hash',
        passwordSalt: 'salt',
        createdAt: DateTime(2026, 12, 20),
        updatedAt: DateTime(2026, 12, 20),
      );

      expect(account.formattedPhone, '+91 00000 00000');
      expect(account.e164Phone, '+910000000000');
    });

    test(
      'UnconfiguredOtpGateway fails cleanly without exposing any OTP secret',
      () async {
        const gateway = UnconfiguredOtpGateway();
        await expectLater(
          () => gateway.sendCode(
            mode: OtpChannelMode.verifyEmail,
            destination: 'user@example.com',
          ),
          throwsA(isA<OtpConfigurationException>()),
        );
      },
    );

    test(
      'SupabaseOtpGateway calls real /auth/v1/otp & /auth/v1/verify REST APIs',
      () async {
        String? lastPath;
        Map<String, dynamic>? lastPayload;
        final client = MockClient((req) async {
          lastPath = req.url.path;
          lastPayload = jsonDecode(req.body) as Map<String, dynamic>;
          if (req.url.path.endsWith('/otp')) {
            return http.Response('{}', 200);
          }
          if (req.url.path.endsWith('/verify')) {
            if (lastPayload?['token'] == '482916') {
              return http.Response('{"access_token":"tok"}', 200);
            }
            return http.Response(
              '{"msg":"Token has expired or is invalid"}',
              401,
            );
          }
          return http.Response('Not found', 404);
        });

        final gateway = SupabaseOtpGateway(
          supabaseUrl: 'https://demo.supabase.co',
          anonKey: 'anon_key_test',
          resendCooldown: Duration.zero,
          client: client,
        );

        final challenge = await gateway.sendCode(
          mode: OtpChannelMode.verifyPhone,
          destination: '+910000000000',
        );
        expect(lastPath, '/auth/v1/otp');
        expect(lastPayload?['phone'], '+910000000000');
        await gateway.sendCode(
          mode: OtpChannelMode.verifyEmail,
          destination: 'otp@example.com',
        );
        expect(lastPath, '/auth/v1/otp');
        expect(lastPayload?['email'], 'otp@example.com');
        expect(lastPayload?['create_user'], isTrue);
        expect(lastPayload, isNot(contains('redirect_to')));

        final bad = await gateway.verifyCode(
          challenge: challenge,
          enteredCode: '111111',
        );
        expect(bad.success, isFalse);
        expect(bad.attemptsRemaining, 2);

        final ok = await gateway.verifyCode(
          challenge: challenge.copyWith(attemptsRemaining: 2),
          enteredCode: '482916',
        );
        expect(ok.success, isTrue);
        expect(lastPayload?['type'], 'sms');
      },
    );

    test(
      'OTP webhook overrides Supabase when both providers are configured',
      () {
        final gateway = OtpGatewayFactory.resolve(
          const CloudSyncConfig(
            supabaseUrl: 'https://demo.supabase.co',
            supabaseAnonKey: 'anon_key_test',
            otpWebhookUrl: 'https://otp.example.com',
          ),
        );

        expect(gateway, isA<WebhookOtpGateway>());
      },
    );

    test(
      'OtpDeliveryGateway enforces attempts countdown and resend reset',
      () async {
        var callCount = 0;
        final gateway = InMemoryTestOtpGateway(
          maxAttempts: 3,
          resendCooldown: Duration.zero,
          codeGenerator: () {
            callCount++;
            return callCount == 1 ? '482916' : '918273';
          },
        );

        var challenge = await gateway.sendCode(
          mode: OtpChannelMode.verifyPhone,
          destination: '+91 0000000000',
        );
        expect(gateway.secretForChallenge(challenge.challengeId), '482916');
        expect(challenge.attemptsRemaining, 3);

        final wrong1 = await gateway.verifyCode(
          challenge: challenge,
          enteredCode: '471906',
        );
        expect(wrong1.success, isFalse);
        expect(wrong1.attemptsRemaining, 2);
        expect(wrong1.message, contains('2 attempts left'));
        challenge = challenge.copyWith(
          attemptsRemaining: wrong1.attemptsRemaining,
        );

        final wrong2 = await gateway.verifyCode(
          challenge: challenge,
          enteredCode: '111111',
        );
        expect(wrong2.attemptsRemaining, 1);

        final wrong3 = await gateway.verifyCode(
          challenge: challenge.copyWith(attemptsRemaining: 1),
          enteredCode: '222222',
        );
        expect(wrong3.attemptsRemaining, 0);
        expect(wrong3.lockedOut, isTrue);

        challenge = await gateway.resendCode(challenge);
        expect(gateway.secretForChallenge(challenge.challengeId), '918273');
        expect(challenge.attemptsRemaining, 3);

        final success = await gateway.verifyCode(
          challenge: challenge,
          enteredCode: '918273',
        );
        expect(success.success, isTrue);
      },
    );

    testWidgets(
      'KeyLockOtpScreen removes on-screen OTP banner, shows error & verifies cleanly',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 860));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final gateway = InMemoryTestOtpGateway(
          maxAttempts: 3,
          codeGenerator: () => '482916',
        );

        bool? poppedResult;
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: MaterialApp(
              home: Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () async {
                        poppedResult = await Navigator.of(context).push<bool>(
                          MaterialPageRoute(
                            builder: (_) => KeyLockOtpScreen(
                              mode: OtpChannelMode.verifyPhone,
                              destination: '+91 0000000000',
                              maskedDestination: '+91 00••• ••000',
                              gateway: gateway,
                              autoSubmitOnSixthDigit: false,
                            ),
                          ),
                        );
                      },
                      child: const Text('Open OTP'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open OTP'));
        await tester.pumpAndSettle();

        expect(find.text('Two-step sign-in'), findsOneWidget);
        expect(find.text('Enter your code'), findsOneWidget);
        expect(find.text('Every digit cuts your key'), findsOneWidget);
        // Security requirement 3: fake banner and Fill button must NEVER appear.
        expect(find.text('Fill'), findsNothing);
        expect(
          find.textContaining('is your MyMoney sign-in code'),
          findsNothing,
        );

        // Enter wrong code -> shows "That key didn't fit" & attempts left.
        await tester.enterText(
          find.byKey(const ValueKey('otp_hidden_input')),
          '471906',
        );
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('otp_verify_btn')));
        await tester.pumpAndSettle();

        expect(find.text("That key didn't fit"), findsOneWidget);
        expect(find.textContaining('2 attempts left'), findsOneWidget);
        expect(find.text("✕ Didn't fit"), findsOneWidget);

        // Enter real OTP code -> verifies via padlock -> You're in!
        await tester.enterText(
          find.byKey(const ValueKey('otp_hidden_input')),
          '482916',
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('otp_verify_btn')));
        await tester.pumpAndSettle();

        expect(find.text("You're in"), findsOneWidget);
        expect(find.text('This device is now trusted.'), findsOneWidget);
        expect(find.textContaining('Perfect fit'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('otp_continue_btn')));
        await tester.pumpAndSettle();
        expect(poppedResult, isTrue);
      },
    );

    testWidgets('OTP resend cooldown stays inline beside the footer link', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(430, 860));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: KeyLockOtpScreen(
              mode: OtpChannelMode.verifyEmail,
              destination: 'user@example.com',
              maskedDestination: 'u••r@example.com',
              gateway: _RateLimitedOtpGateway(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('otp_resend_button')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('otp_provider_error_box')),
        findsNothing,
      );
      expect(find.text('Retry Send'), findsNothing);
      final footerLabel = tester.getCenter(
        find.byKey(const ValueKey('otp_resend_footer')),
      );
      final cooldownLabel = tester.getCenter(find.text('Wait 3s to resend'));
      expect((footerLabel.dy - cooldownLabel.dy).abs(), lessThan(24));

      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Wait 3s to resend'), findsNothing);
      expect(find.byKey(const ValueKey('otp_resend_button')), findsOneWidget);
    });

    testWidgets('bare email rate limits stay compact in the footer', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(430, 860));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: KeyLockOtpScreen(
              mode: OtpChannelMode.verifyEmail,
              destination: 'user@example.com',
              maskedDestination: 'u••r@example.com',
              gateway: _BareRateLimitedOtpGateway(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('otp_resend_button')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('otp_provider_error_box')),
        findsNothing,
      );
      expect(find.text('Wait 60s to resend'), findsOneWidget);
      expect(find.byKey(const ValueKey('otp_resend_footer')), findsOneWidget);
    });

    testWidgets(
      'KeyLockOtpScreen unconfigured state hides developer setup UI',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 860));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          const MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: MaterialApp(
              home: KeyLockOtpScreen(
                mode: OtpChannelMode.verifyEmail,
                destination: 'user@example.com',
                maskedDestination: 'u••r@example.com',
                gateway: UnconfiguredOtpGateway(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('otp_provider_error_box')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('otp_delivery_notice')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('otp_resend_button')), findsOneWidget);
        expect(find.text('Configure OTP Provider'), findsNothing);
        expect(find.textContaining('Supabase'), findsNothing);
      },
    );

    testWidgets('failed initial delivery keeps retry visible in the footer', (
      tester,
    ) async {
      final gateway = _InitialDeliveryFailureGateway();
      await tester.binding.setSurfaceSize(const Size(430, 860));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: KeyLockOtpScreen(
              mode: OtpChannelMode.verifyPhone,
              destination: '+910000000000',
              maskedDestination: '+91 00••• ••000',
              gateway: gateway,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(gateway.sendAttempts, 1);
      expect(
        find.byKey(const ValueKey('otp_provider_error_box')),
        findsNothing,
      );
      expect(
        find.text('SMS OTP service is unavailable right now.'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('otp_resend_button')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('otp_resend_button')));
      await tester.pumpAndSettle();
      expect(gateway.sendAttempts, 2);
    });
  });

  group('WelcomeAuthScreen, AccountScreen & Logout Flow', () {
    late Directory tempRoot;
    late AuthService auth;

    setUpAll(() {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    });

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      tempRoot = await Directory.systemTemp.createTemp('mymoney_auth_ui_');
      AccountStorageService.setRootDirectoryForTesting(tempRoot.path);
      AppDatabase.setDatabasePathForTesting(null);
      await AppDatabase.instance.close();
      await databaseFactoryFfi.setDatabasesPath(
        p.join(tempRoot.path, 'legacy'),
      );

      auth = AuthService(hashIterations: 400);
      await auth.initialize();
    });

    tearDown(() async {
      CloudSyncService.instance.detachActiveAccount();
      await auth.resetForTesting();
      AccountStorageService.setRootDirectoryForTesting(null);
      await AppDatabase.instance.close();
      if (await tempRoot.exists()) {
        await tempRoot.delete(recursive: true);
      }
    });

    testWidgets(
      'MyMoneyApp shows Welcome screen before sign-in and enters MainScreen after login',
      (tester) async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockStreamHandler(
              const EventChannel('home_widget/updates'),
              MockStreamHandler.inline(onListen: (_, _) {}),
            );
        await tester.binding.setSurfaceSize(const Size(1100, 820));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.runAsync(() async {
          final account = await auth.signUp(
            username: 'demo_owner',
            password: 'MyPassword1',
            email: 'owner@example.com',
            fullName: 'Demo Owner',
            occupation: 'Tester',
          );
          await auth.markEmailVerified(accountId: account.id);
          await auth.linkAndVerifyPhone(
            countryCode: '+91',
            phoneNumber: '0000000000',
            verified: true,
          );
          await auth.logOutCurrentAccount();
        });

        await tester.pumpWidget(MyMoneyApp(authService: auth));
        await tester.pumpAndSettle();

        // The separate splash leads into the familiar welcome/auth panel.
        expect(find.byType(WelcomeSplashScreen), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('splash_get_started_btn')));
        await tester.pumpAndSettle();
        expect(find.byType(WelcomeAuthScreen), findsOneWidget);
        expect(find.text('Unlock @demo_owner with Password'), findsOneWidget);
        expect(
          find.text('Switch account / Sign in as another user'),
          findsOneWidget,
        );
        expect(find.text('Create a new account'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('welcome_login_btn')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('login_username_field')),
          'demo_owner',
        );
        await tester.enterText(
          find.byKey(const ValueKey('login_password_field')),
          'MyPassword1',
        );
        await tester.tap(find.byKey(const ValueKey('login_submit_btn')));

        for (var i = 0; i < 80; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
          if (find.text('Good day! 👋').evaluate().isNotEmpty ||
              find.text('Core & Ledger').evaluate().isNotEmpty) {
            break;
          }
        }

        if (find.text('Core & Ledger').evaluate().isNotEmpty &&
            find
                .byKey(const ValueKey('topbar_launcher_toggle'))
                .evaluate()
                .isNotEmpty) {
          final toggle = find.byKey(const ValueKey('topbar_launcher_toggle'));
          final w = tester.widget(toggle);
          if (w is OutlinedButton) {
            w.onPressed?.call();
          } else if (w is IconButton) {
            w.onPressed?.call();
          }
          for (var i = 0; i < 60; i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 50)),
            );
            await tester.pump();
            if (find.text('Good day! 👋').evaluate().isNotEmpty) break;
          }
        }

        if (find.text('Good day! 👋').evaluate().isEmpty) {
          final texts = find
              .byType(Text)
              .evaluate()
              .map((e) => (e.widget as Text).data ?? '')
              .where((s) => s.isNotEmpty)
              .toList();
          fail('Expected Good day! 👋, but found texts: $texts');
        }
        expect(find.text('Good day! 👋'), findsOneWidget);
        // Persistent global account avatar exists in top-right toolbar.
        expect(
          find.byKey(const ValueKey('global_account_avatar_btn')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'AccountScreen displays profile details, Add another account choices, and Log out',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 860));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.runAsync(() async {
          final account = await auth.signUp(
            username: 'sample_member',
            password: 'MyPassword1',
            email: 'member@example.com',
            fullName: 'Sample Member',
            dateOfBirth: DateTime(1996, 5, 10),
            occupation: 'Test Analyst',
          );
          await auth.markEmailVerified(accountId: account.id);
        });

        final palette = ThemeController.builtInPresets['Navy']!;
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: AccountScreen(authService: auth, palette: palette),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Sample Member'), findsWidgets);
        expect(find.text('@sample_member'), findsOneWidget);
        final accountStrings = AppLocalizations.of(
          tester.element(find.text('Sample Member').first),
        );
        expect(find.text(accountStrings.accountAgeYears(30)), findsOneWidget);
        expect(find.text('Test Analyst'), findsOneWidget);
        expect(find.text('member@example.com'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('account_add_another_tile')),
          220,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text('Add another account'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('account_sync_now_btn')),
          -220,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(
          find.byKey(const ValueKey('account_sync_now_btn')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('account_sync_now_btn')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('account_auto_sync_switch')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('account_configure_sync_btn')),
          findsNothing,
        );
        expect(find.text('Configure Sync & OTP'), findsNothing);
        expect(find.textContaining('Supabase'), findsNothing);
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('account_logout_tile')),
          220,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text('Log out'), findsOneWidget);

        // Verify 2 required sub-options under Add another account.
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('account_add_another_tile')),
          -220,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(
          find.byKey(const ValueKey('account_add_another_tile')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Add existing account'), findsOneWidget);
        expect(find.text('Create a new account'), findsOneWidget);
        Navigator.of(tester.element(find.text('Add existing account'))).pop();
        await tester.pumpAndSettle();

        // Verify Log out clears active session while preserving disk folder.
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('account_logout_tile')),
          220,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(
          find.byKey(const ValueKey('account_logout_tile')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('account_logout_tile')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('confirm_logout_btn')));
        for (var i = 0; i < 60; i++) {
          await tester.pump();
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 40)),
          );
          if (auth.currentAccount == null) break;
        }
        await tester.pumpAndSettle();

        expect(auth.currentAccount, isNull);
      },
    );

    testWidgets(
      'AccountScreen saves profile changes without stale dialog contexts',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 860));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.runAsync(() async {
          final account = await auth.signUp(
            username: 'profile_edit',
            password: 'MyPassword1',
            email: 'profile@example.com',
            fullName: 'Profile Before',
            occupation: 'Tester',
          );
          await auth.markEmailVerified(accountId: account.id);
        });

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: FilledButton(
                    onPressed: () {
                      Navigator.of(context).push<void>(
                        AnimatedScreenRoute<void>(
                          builder: (_) => AccountScreen(
                            authService: auth,
                            palette: ThemeController.builtInPresets['Navy']!,
                          ),
                        ),
                      );
                    },
                    child: const Text('Open Account'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open Account'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Edit Profile'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('profile_full_name_field')),
          'Profile After',
        );
        await tester.tap(find.byKey(const ValueKey('profile_dob_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('15').last);
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('profile_save_button')));

        for (var i = 0; i < 80; i++) {
          await tester.pump(const Duration(milliseconds: 20));
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
        }
        await tester.pumpAndSettle();

        expect(auth.currentAccount?.fullName, 'Profile After');
        expect(auth.currentAccount?.dateOfBirth, DateTime(2000, 1, 15));
        expect(tester.takeException(), isNull);
      },
    );

    test('local registration and sign-in do not send link-based cloud signup emails', () async {
      final authRequests = <String>[];
      final localAuth = AuthService(
        hashIterations: 500,
        cloudHttpClient: MockClient((request) async {
          authRequests.add(request.url.path);
          return http.Response('{}', 200);
        }),
      );
      await localAuth.initialize();

      final account = await localAuth.signUp(
        username: 'otp_only_user',
        password: 'MyPassword1',
        email: 'otp-only@example.com',
        fullName: 'OTP Only',
        occupation: 'Tester',
      );
      await localAuth.markEmailVerified(accountId: account.id);

      expect(authRequests, isEmpty);

      await localAuth.signIn(
        username: 'otp_only_user',
        password: 'MyPassword1',
      );

      expect(authRequests, isEmpty);
      expect(authRequests, isNot(contains('/auth/v1/signup')));
      await localAuth.resetForTesting();
    });

    test('local-only sign-in skips the Supabase password request', () async {
      final authRequests = <String>[];
      final localAuth = AuthService(
        hashIterations: 500,
        cloudHttpClient: MockClient((request) async {
          authRequests.add(request.url.path);
          return http.Response('{}', 200);
        }),
      );
      await localAuth.initialize();

      final account = await localAuth.signUp(
        username: 'offline_local_user',
        password: 'MyPassword1',
        email: 'offline-local@example.com',
        fullName: 'Offline Local',
        occupation: 'Tester',
      );
      await localAuth.markEmailVerified(accountId: account.id);
      authRequests.clear();

      final signedIn = await localAuth.signIn(
        username: account.username,
        password: 'MyPassword1',
      );

      expect(signedIn.id, account.id);
      expect(authRequests, isEmpty);
      await localAuth.resetForTesting();
    });

    testWidgets(
      'WelcomeAuthScreen Create Account renders cleanly without diagonal clipping on desktop',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1200, 860));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: WelcomeAuthScreen(
              authService: auth,
              initialMode: AuthInitialMode.register,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('NEW MEMBERSHIP'), findsOneWidget);
        expect(find.text('Create Account'), findsAtLeastNWidgets(2));
        expect(find.byKey(const ValueKey('reg_submit_btn')), findsOneWidget);
        expect(
          find.byKey(const ValueKey('reg_terms_checkbox')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('reg_terms_link')), findsOneWidget);
        await tester.ensureVisible(
          find.byKey(const ValueKey('reg_submit_btn')),
        );
        await tester.tap(find.byKey(const ValueKey('reg_submit_btn')));
        await tester.pumpAndSettle();
        expect(
          find.text('Please read and accept the Terms & Conditions.'),
          findsWidgets,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('Welcome, Login, and Create Account modes transition cleanly', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1200, 860));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: false),
            child: WelcomeAuthScreen(authService: auth),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Choose how to enter'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('welcome_login_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 240));
      expect(
        find.byKey(const ValueKey('login_username_field')),
        findsOneWidget,
      );
      final loginOpacity = tester
          .widget<Opacity>(
            find.byKey(const ValueKey('auth_mode_transition_opacity')),
          )
          .opacity;
      expect(
        loginOpacity,
        allOf(greaterThan(0), lessThan(1)),
        reason: 'Expected the Login screen to be mid-entrance',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('switch_to_register_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('NEW MEMBERSHIP'), findsOneWidget);
      expect(find.byKey(const ValueKey('reg_submit_btn')), findsOneWidget);
      final registerOpacity = tester
          .widget<Opacity>(
            find.byKey(const ValueKey('auth_mode_transition_opacity')),
          )
          .opacity;
      expect(registerOpacity, allOf(greaterThan(0), lessThan(1)));
      await tester.pumpAndSettle();

      final switchToLogin = find.byKey(const ValueKey('switch_to_login_btn'));
      await tester.ensureVisible(switchToLogin);
      await tester.tap(switchToLogin);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('login_submit_btn')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'AccountScreen Delete Account requires confirmation + password and removes only that user',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 860));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        late String bobId;
        await tester.runAsync(() async {
          final bob = await auth.signUp(
            username: 'bob_keep',
            password: 'BobPassword1',
            email: 'bob@example.com',
            fullName: 'Bob Keep',
            occupation: 'Designer',
          );
          await auth.markEmailVerified(accountId: bob.id);
          bobId = bob.id;
          await AccountRepository().addAccount(
            const FinanceAccount(
              id: 'bob_cash',
              name: 'Cash',
              type: 'Cash',
              balance: 7500,
            ),
          );

          final victim = await auth.signUp(
            username: 'victim_user',
            password: 'DeletePass1',
            email: 'victim@example.com',
            fullName: 'Victim User',
            occupation: 'Analyst',
          );
          await auth.markEmailVerified(accountId: victim.id);
        });

        final deletedId = auth.currentAccount!.id;
        late final VaultDirectoryRef deletedVault;
        late final VaultDirectoryRef bobVault;
        await tester.runAsync(() async {
          deletedVault = await AccountStorageService.instance.accountDirectory(
            deletedId,
          );
          bobVault = await AccountStorageService.instance.accountDirectory(
            bobId,
          );
        });

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: AccountScreen(
              authService: auth,
              palette: ThemeController.builtInPresets['Navy']!,
            ),
          ),
        );
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 20));
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)),
          );
        }
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('account_delete_tile')),
          240,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(
          find.byKey(const ValueKey('account_delete_tile')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('account_delete_tile')));
        await tester.pumpAndSettle();

        // Wrong password must fail safely without deleting.
        await tester.enterText(
          find.byKey(const ValueKey('delete_account_confirm_field')),
          'DELETE',
        );
        await tester.enterText(
          find.byKey(const ValueKey('delete_account_password_field')),
          'WrongPass9',
        );
        await tester.tap(
          find.byKey(const ValueKey('confirm_delete_account_btn')),
        );
        for (var i = 0; i < 15; i++) {
          await tester.pump(const Duration(milliseconds: 20));
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
        }
        expect(find.textContaining('Incorrect password'), findsOneWidget);
        expect(auth.currentAccount?.id, deletedId);

        // Correct password removes ONLY victim_user and keeps bob_keep intact!
        await tester.enterText(
          find.byKey(const ValueKey('delete_account_password_field')),
          'DeletePass1',
        );
        await tester.tap(
          find.byKey(const ValueKey('confirm_delete_account_btn')),
        );
        for (var i = 0; i < 80; i++) {
          await tester.pump(const Duration(milliseconds: 20));
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump(const Duration(milliseconds: 20));
          if (auth.currentAccount == null &&
              find
                  .byKey(const ValueKey('login_username_field'))
                  .evaluate()
                  .isNotEmpty) {
            break;
          }
        }
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('login_username_field')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        if (auth.currentAccount != null) {
          final texts = find
              .byType(Text)
              .evaluate()
              .map((e) => (e.widget as Text).data ?? '')
              .where((s) => s.isNotEmpty)
              .toList();
          fail(
            'Delete did not complete; currentAccount=${auth.currentAccount?.id}, texts=$texts',
          );
        }

        expect(auth.currentAccount, isNull);
        late bool deletedExists;
        late bool bobExists;
        await tester.runAsync(() async {
          deletedExists = await deletedVault.exists();
          bobExists = await bobVault.exists();
        });
        expect(
          deletedExists,
          isFalse,
          reason:
              'deletedId=$deletedId, accounts=${auth.allRegisteredAccounts.map((a) => a.id).toList()}, '
              'remaining=${deletedExists ? Directory(deletedVault.path).listSync().map((e) => e.path).toList() : []}',
        );
        expect(bobExists, isTrue);
        expect(
          auth.allRegisteredAccounts.any((a) => a.username == 'bob_keep'),
          isTrue,
        );
      },
    );
  });

  group('Security No-Bypass, Launch Lock & Cross-Platform Cloud Sync', () {
    late Directory tempRoot;

    setUpAll(() {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    });

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      tempRoot = await Directory.systemTemp.createTemp('mymoney_sec_sync_');
      AccountStorageService.setRootDirectoryForTesting(tempRoot.path);
      AppDatabase.setDatabasePathForTesting(null);
      AppDatabase.setEnforceAccountScope(false);
      await AppDatabase.instance.close();
      await databaseFactoryFfi.setDatabasesPath(
        p.join(tempRoot.path, 'db_root'),
      );
    });

    tearDown(() async {
      AppDatabase.setEnforceAccountScope(false);
      await AppDatabase.instance.close();
      AccountStorageService.setRootDirectoryForTesting(null);
      if (await tempRoot.exists()) {
        await tempRoot.delete(recursive: true);
      }
    });

    test('remembers last signed-in user on restart, never auto-logs in, & blocks DB bypass', () async {
      final auth1 = AuthService(hashIterations: 300);
      await auth1.initialize();
      final account = await auth1.signUp(
        username: 'last_user',
        password: 'StrongPassword1',
        email: 'last@example.com',
        fullName: 'Last User',
        occupation: 'Founder',
      );
      expect(auth1.currentAccount, isNull);
      await auth1.markEmailVerified(accountId: account.id);
      expect(auth1.currentAccount?.username, 'last_user');

      // Simulate app restart with strict DB scope guard enabled.
      AppDatabase.setEnforceAccountScope(true);
      final auth2 = AuthService(hashIterations: 300);
      await auth2.initialize();

      expect(auth2.currentAccount, isNull);
      expect(auth2.rememberedAccount?.username, 'last_user');
      await expectLater(
        () => AppDatabase.instance.database,
        throwsA(isA<StateError>()),
      );

      // Account switch / unlock without valid password must fail.
      await expectLater(
        () => auth2.switchToAccount(auth2.rememberedAccount!.id),
        throwsA(isA<AuthException>()),
      );
      await expectLater(
        () => auth2.switchToAccountWithPassword(
          accountId: auth2.rememberedAccount!.id,
          password: 'WrongPassword',
        ),
        throwsA(isA<AuthException>()),
      );

      // Valid password unlocks and permits DB access.
      await auth2.signIn(username: 'last_user', password: 'StrongPassword1');
      expect(auth2.currentAccount?.username, 'last_user');
      final db = await AppDatabase.instance.database;
      expect(db.isOpen, isTrue);
    });

    test('CloudSyncService pushes owner-scoped records & pulls remote delta updates', () async {
      final auth = AuthService(hashIterations: 300);
      await auth.initialize();
      final user = await auth.signUp(
        username: 'sync_user',
        password: 'SyncPassword1',
        email: 'sync@example.com',
        fullName: 'Sync User',
        occupation: 'Engineer',
      );
      await auth.markEmailVerified(accountId: user.id);

      await AccountRepository().addAccount(
        const FinanceAccount(
          id: 'sync_cash',
          name: 'Cash',
          type: 'Cash',
          balance: 5000,
        ),
      );
      await TransactionRepository().addTransactionWithBalance(
        FinanceTransaction(
          id: 'sync_tx_1',
          accountId: 'sync_cash',
          title: 'Local Lunch',
          category: 'Food',
          paymentMethod: 'Cash',
          amount: 250,
          isIncome: false,
          date: DateTime(2026, 12, 19),
        ),
        4750,
      );

      final pushedTables = <String>[];
      final mockClient = MockClient((req) async {
        final table = req.url.pathSegments.last;
        if (req.method == 'POST') {
          pushedTables.add(table);
          final bodyList = jsonDecode(req.body) as List<dynamic>;
          for (final item in bodyList.cast<Map<String, dynamic>>()) {
            expect(item['owner_account_id'], user.id);
          }
          return http.Response('', 201);
        }
        if (req.method == 'GET') {
          expect(req.url.queryParameters['owner_account_id'], 'eq.${user.id}');
          if (table == 'finance_transactions') {
            return http.Response(
              jsonEncode([
                {
                  'id': 'remote_tx_phone',
                  'owner_account_id': user.id,
                  'account_id': 'sync_cash',
                  'title': 'Synced From Android',
                  'category': 'Shopping',
                  'payment_method': 'Cash',
                  'amount': 500.0,
                  'is_income': 0,
                  'transaction_date': DateTime(2026, 12, 19).toIso8601String(),
                  'is_emergency': 0,
                  'created_at': DateTime.now().toUtc().toIso8601String(),
                  'updated_at': DateTime.now().toUtc().toIso8601String(),
                },
              ]),
              200,
            );
          }
          return http.Response('[]', 200);
        }
        return http.Response('Not found', 404);
      });

      final syncService = CloudSyncService(client: mockClient);
      final result = await syncService.syncNow(
        account: user,
        configOverride: const CloudSyncConfig(
          supabaseUrl: 'https://demo.supabase.co',
          supabaseAnonKey: 'anon_key_test',
        ),
      );

      expect(result.success, isTrue);
      expect(pushedTables, containsAll(['accounts', 'finance_transactions']));
      expect(result.pulledCount, 1);

      final txs = await TransactionRepository().getTransactions();
      expect(txs.any((t) => t.title == 'Local Lunch'), isTrue);
      expect(txs.any((t) => t.title == 'Synced From Android'), isTrue);
    });

    test('repeated sync merges identical remote transactions and preserves their ID', () async {
      final auth = AuthService(hashIterations: 300);
      await auth.initialize();
      final user = await auth.signUp(
        username: 'dedup_sync_user',
        password: 'SyncPassword1',
        email: 'dedup-sync@example.com',
        fullName: 'Dedup Sync User',
        occupation: 'Engineer',
      );
      await auth.markEmailVerified(accountId: user.id);

      final remoteUpdatedAt = DateTime.now()
          .toUtc()
          .add(const Duration(minutes: 5))
          .toIso8601String();
      final transactionDate = DateTime(2026, 12, 15, 16, 12).toIso8601String();
      final remoteDuplicates = [
        {
          'id': 'remote_tx_duplicate_b',
          'owner_account_id': user.id,
          'account_id': 'default_upi',
          'title': 'Imported Transaction',
          'category': 'Income',
          'payment_method': 'UPI',
          'amount': 50200.0,
          'is_income': 1,
          'transaction_date': transactionDate,
          'description': 'Kept transaction details',
          'is_emergency': 0,
          'created_at': remoteUpdatedAt,
          'updated_at': remoteUpdatedAt,
        },
        {
          'id': 'remote_tx_duplicate_a',
          'owner_account_id': user.id,
          'account_id': 'default_upi',
          'title': 'Imported Transaction',
          'category': 'Income',
          'payment_method': 'UPI',
          'amount': 50200.0,
          'is_income': 1,
          'transaction_date': transactionDate,
          'description': null,
          'is_emergency': 0,
          'created_at': remoteUpdatedAt,
          'updated_at': remoteUpdatedAt,
        },
      ];
      final pushedTransactionBatches = <List<Map<String, dynamic>>>[];
      final mockClient = MockClient((req) async {
        final table = req.url.pathSegments.last;
        if (req.method == 'GET') {
          if (table == 'finance_transactions') {
            return http.Response(jsonEncode(remoteDuplicates), 200);
          }
          return http.Response('[]', 200);
        }
        if (req.method == 'POST') {
          if (table == 'finance_transactions') {
            pushedTransactionBatches.add(
              (jsonDecode(req.body) as List<dynamic>)
                  .cast<Map<String, dynamic>>(),
            );
          }
          return http.Response('', 201);
        }
        return http.Response('Not found', 404);
      });

      final syncService = CloudSyncService(client: mockClient);
      const config = CloudSyncConfig(
        supabaseUrl: 'https://demo.supabase.co',
        supabaseAnonKey: 'anon_key_test',
      );
      final database = await AppDatabase.instance.database;
      final olderUpdatedAt = DateTime.now()
          .toUtc()
          .subtract(const Duration(days: 1))
          .toIso8601String();
      await database.insert('finance_transactions', {
        'id': 'remote_tx_duplicate_a',
        'title': 'Stale local transaction',
        'category': 'Other',
        'payment_method': 'Cash',
        'amount': 1.0,
        'is_income': 0,
        'transaction_date': transactionDate,
        'created_at': olderUpdatedAt,
        'updated_at': olderUpdatedAt,
      });
      final firstSync = await syncService.syncNow(
        account: user,
        configOverride: config,
      );
      var localTransactions = await database.query('finance_transactions');

      expect(firstSync.success, isTrue);
      expect(localTransactions, hasLength(1));
      expect(localTransactions.single['id'], 'remote_tx_duplicate_a');
      expect(localTransactions.single['title'], 'Imported Transaction');
      expect(
        localTransactions.single['description'],
        'Kept transaction details',
      );
      expect(pushedTransactionBatches.single, hasLength(1));
      expect(
        pushedTransactionBatches.single.single['id'],
        'remote_tx_duplicate_a',
      );

      final secondSync = await syncService.syncNow(
        account: user,
        configOverride: config,
      );
      localTransactions = await database.query('finance_transactions');

      expect(secondSync.success, isTrue);
      expect(localTransactions, hasLength(1));
      expect(localTransactions.single['id'], 'remote_tx_duplicate_a');
      // Dirty-row hashing skips re-uploading the unchanged row on the second sync.
      expect(pushedTransactionBatches, hasLength(1));
      expect(syncService.lastSkippedWriteCount, greaterThanOrEqualTo(1));
    });

    test(
      'first sync pulls cloud default accounts before pushing local defaults',
      () async {
        final auth = AuthService(hashIterations: 300);
        await auth.initialize();
        final user = await auth.signUp(
          username: 'first_sync_user',
          password: 'SyncPassword1',
          email: 'first-sync@example.com',
          fullName: 'First Sync User',
          occupation: 'Engineer',
        );
        await auth.markEmailVerified(accountId: user.id);
        await AccountRepository().addAccount(
          const FinanceAccount(
            id: 'default_upi',
            name: 'UPI',
            type: 'UPI',
            balance: 0,
          ),
        );

        final requestOrder = <String>[];
        final mockClient = MockClient((req) async {
          final table = req.url.pathSegments.last;
          if (req.method == 'GET') {
            requestOrder.add('GET $table');
            if (table == 'accounts') {
              return http.Response(
                jsonEncode([
                  {
                    'id': 'default_upi',
                    'owner_account_id': user.id,
                    'name': 'UPI',
                    'type': 'UPI',
                    'balance': 55982.2,
                    'currency': 'INR',
                    'created_at': '2020-01-01T00:00:00.000Z',
                    'updated_at': '2020-01-01T00:00:00.000Z',
                  },
                ]),
                200,
              );
            }
            return http.Response('[]', 200);
          }
          if (req.method == 'POST') {
            requestOrder.add('POST $table');
            return http.Response('', 201);
          }
          return http.Response('Not found', 404);
        });

        final result = await CloudSyncService(client: mockClient).syncNow(
          account: user,
          configOverride: const CloudSyncConfig(
            supabaseUrl: 'https://demo.supabase.co',
            supabaseAnonKey: 'anon_key_test',
          ),
        );

        expect(result.success, isTrue);
        final getIndex = requestOrder.indexOf('GET accounts');
        final postIndex = requestOrder.indexOf('POST accounts');
        expect(getIndex, greaterThanOrEqualTo(0));
        if (postIndex != -1) {
          expect(getIndex, lessThan(postIndex));
        }
        // Zero ledger rows and no explicit opening_balance strictly recompute to 0.0
        // (never preserving a stale remote accounts.balance as implicit opening balance).
        expect(
          (await AccountRepository().getAccountById('default_upi'))?.balance,
          closeTo(0.0, 1e-6),
        );
      },
    );

    test('CloudSyncConfig.load provides pre-configured Supabase project without UI setup', () async {
      final config = await CloudSyncConfig.load();
      expect(config.hasSupabase, isTrue);
      expect(
        config.normalizedSupabaseUrl,
        'https://sqfmybmrgkjygxnvwwyo.supabase.co',
      );
      expect(config.supabaseAnonKey, startsWith('sb_publishable_'));
    });

    test('reverse WhatsApp OTP stores a five-minute challenge and builds the correct link', () async {
      Map<String, dynamic>? storedChallenge;
      final mockClient = MockClient((req) async {
        expect(req.method, 'POST');
        expect(req.url.path, '/rest/v1/phone_verifications');
        expect(req.headers['Authorization'], 'Bearer phone_session');
        storedChallenge = jsonDecode(req.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode([
            {'id': 'phone-challenge-1'},
          ]),
          201,
        );
      });
      final service = ReverseWhatsAppOtpService(client: mockClient);
      final config = const CloudSyncConfig(
        supabaseUrl: 'https://demo.supabase.co',
        supabaseAnonKey: 'anon_key',
        whatsAppBusinessNumber: '15555550199',
      );
      final before = DateTime.now();
      final challenge = await service.create(
        phoneE164: '+910000000000',
        session: const CloudAuthSession(
          userId: '11111111-2222-4333-8444-555555555555',
          accessToken: 'phone_session',
          refreshToken: '',
        ),
        config: config,
      );
      final expiry = DateTime.parse(storedChallenge!['expires_at'] as String);

      expect(challenge.id, 'phone-challenge-1');
      expect(challenge.code, matches(RegExp(r'^MM-[0-9]{6}$')));
      expect(
        storedChallenge?['user_id'],
        '11111111-2222-4333-8444-555555555555',
      );
      expect(storedChallenge?['phone_number'], '+910000000000');
      expect(storedChallenge?['verified'], isFalse);
      expect(
        expiry.difference(before.toUtc()).inMinutes,
        inInclusiveRange(4, 5),
      );
      final messageUri = service.messageUri(
        businessNumber: config.whatsAppBusinessNumber,
        code: challenge.code,
      );
      expect(messageUri.host, 'wa.me');
      expect(messageUri.path, '/15555550199');
      expect(
        messageUri.queryParameters['text'],
        'Verify MyMoney Code: ${challenge.code}',
      );
      service.dispose();
    });

    test(
      'reverse WhatsApp OTP retries once after a JWT expiry response',
      () async {
        var insertAttempts = 0;
        var refreshAttempts = 0;
        final accessTokens = <String>[];
        final service = ReverseWhatsAppOtpService(
          client: MockClient((request) async {
            insertAttempts++;
            accessTokens.add(request.headers['Authorization']!);
            if (insertAttempts == 1) {
              return http.Response(
                jsonEncode({'code': 'PGRST303', 'message': 'JWT expired'}),
                401,
              );
            }
            return http.Response(
              jsonEncode([
                {'id': 'refreshed-challenge'},
              ]),
              201,
            );
          }),
        );

        final challenge = await service.create(
          phoneE164: '+910000000000',
          session: const CloudAuthSession(
            userId: '11111111-2222-4333-8444-555555555555',
            accessToken: 'expired_phone_session',
            refreshToken: 'phone_refresh_token',
          ),
          config: const CloudSyncConfig(
            supabaseUrl: 'https://demo.supabase.co',
            supabaseAnonKey: 'anon_key',
            whatsAppBusinessNumber: '15555550199',
          ),
          refreshSession: () async {
            refreshAttempts++;
            return const CloudAuthSession(
              userId: '11111111-2222-4333-8444-555555555555',
              accessToken: 'refreshed_phone_session',
              refreshToken: 'rotated_phone_refresh_token',
            );
          },
        );

        expect(challenge.id, 'refreshed-challenge');
        expect(insertAttempts, 2);
        expect(refreshAttempts, 1);
        expect(accessTokens, [
          'Bearer expired_phone_session',
          'Bearer refreshed_phone_session',
        ]);
        service.dispose();
      },
    );

    test(
      'reverse WhatsApp OTP reports PostgREST status and response body',
      () async {
        final service = ReverseWhatsAppOtpService(
          client: MockClient((_) async {
            return http.Response(
              '{"message":"phone_number column missing"}',
              400,
            );
          }),
        );

        await expectLater(
          service.create(
            phoneE164: '+910000000000',
            session: const CloudAuthSession(
              userId: '11111111-2222-4333-8444-555555555555',
              accessToken: 'phone_session',
              refreshToken: '',
            ),
            config: const CloudSyncConfig(
              supabaseUrl: 'https://demo.supabase.co',
              supabaseAnonKey: 'anon_key',
              whatsAppBusinessNumber: '15555550199',
            ),
          ),
          throwsA(
            isA<FormatException>().having(
              (error) => error.message,
              'message',
              allOf(
                contains('HTTP 400'),
                contains('phone_number column missing'),
              ),
            ),
          ),
        );
        service.dispose();
      },
    );

    test('reverse WhatsApp OTP status reads the verified boolean', () async {
      final service = ReverseWhatsAppOtpService(
        client: MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.queryParameters['id'], 'eq.phone-challenge-1');
          expect(request.url.queryParameters['select'], 'verified');
          return http.Response(
            jsonEncode([
              {'verified': true},
            ]),
            200,
          );
        }),
      );
      final verified = await service.isVerified(
        challengeId: 'phone-challenge-1',
        session: const CloudAuthSession(
          userId: '11111111-2222-4333-8444-555555555555',
          accessToken: 'phone_session',
          refreshToken: '',
        ),
        config: const CloudSyncConfig(
          supabaseUrl: 'https://demo.supabase.co',
          supabaseAnonKey: 'anon_key',
        ),
      );

      expect(verified, isTrue);
      service.dispose();
    });

    test(
      'New device signIn restores cloud profile, JWT session, and transactions',
      () async {
        const cloudUid = '11111111-2222-4333-8444-555555555555';
        final expiredPayload = base64Url
            .encode(utf8.encode(jsonEncode({'exp': 0})))
            .replaceAll('=', '');
        final expiredAccessToken = 'header.$expiredPayload.signature';
        var refreshRequests = 0;
        String? refreshedWithToken;
        final mockClient = MockClient((req) async {
          if (req.url.path == '/auth/v1/token') {
            if (req.url.queryParameters['grant_type'] == 'refresh_token') {
              refreshRequests++;
              refreshedWithToken =
                  (jsonDecode(req.body)
                          as Map<String, dynamic>)['refresh_token']
                      as String?;
              return http.Response(
                jsonEncode({
                  'access_token': 'jwt_device_2_refreshed',
                  'refresh_token': 'ref_device_2_rotated',
                  'user': {
                    'id': cloudUid,
                    'email_confirmed_at': DateTime.now()
                        .toUtc()
                        .toIso8601String(),
                  },
                }),
                200,
              );
            }
            return http.Response(
              jsonEncode({
                'access_token': expiredAccessToken,
                'refresh_token': 'ref_device_2',
                'user': {
                  'id': cloudUid,
                  'email_confirmed_at': DateTime.now()
                      .toUtc()
                      .toIso8601String(),
                },
              }),
              200,
            );
          }
          if (req.url.path == '/rest/v1/user_profiles' && req.method == 'GET') {
            return http.Response(
              jsonEncode([
                {
                  'user_id': cloudUid,
                  'username': 'cloud_sample',
                  'email': 'sample@cloud.test',
                  'full_name': 'Sample Cloud User',
                  'age': 30,
                  'occupation': 'Tester',
                  'email_verified': true,
                  'phone_verified': false,
                },
              ]),
              200,
            );
          }
          if (req.url.path == '/rest/v1/user_profiles' &&
              req.method == 'POST') {
            return http.Response('', 201);
          }
          if (req.method == 'GET' && req.url.path == '/rest/v1/accounts') {
            return http.Response(
              jsonEncode([
                {
                  'id': 'default_cash',
                  'owner_account_id': cloudUid,
                  'name': 'Cash',
                  'type': 'Cash',
                  'balance': 3200.0,
                  'currency': 'INR',
                  'created_at': DateTime.now().toUtc().toIso8601String(),
                  'updated_at': DateTime.now().toUtc().toIso8601String(),
                },
              ]),
              200,
            );
          }
          return http.Response('[]', 200);
        });

        final cloudAuth = AuthService(
          hashIterations: 400,
          cloudHttpClient: mockClient,
          cloudSyncService: CloudSyncService(client: mockClient),
        );
        await cloudAuth.initialize();

        final restored = await cloudAuth.signIn(
          username: 'sample@cloud.test',
          password: 'CloudPassword1',
        );
        expect(restored.username, 'cloud_sample');
        expect(restored.cloudUserId, cloudUid);
        expect(restored.emailVerified, isTrue);
        final activeSession = await cloudAuth.activeCloudSession();
        expect(activeSession?.accessToken, 'jwt_device_2_refreshed');
        expect(activeSession?.refreshToken, 'ref_device_2_rotated');
        expect(refreshRequests, 1);
        expect(refreshedWithToken, 'ref_device_2');

        // Zero ledger rows and no explicit opening_balance strictly recompute to 0.0
        // (never preserving a stale remote accounts.balance as implicit opening balance).
        final accounts = await AccountRepository().getAccounts();
        expect(accounts.single.balance, closeTo(0.0, 1e-6));
      },
    );

    test('cloud-linked signIn refreshes its stored session when password auth has no session', () async {
      const cloudUid = '11111111-2222-4333-8444-555555555555';
      await const CloudSyncConfig(
        supabaseUrl: 'https://demo.supabase.co',
        supabaseAnonKey: 'anon_key',
        autoSyncEnabled: false,
      ).save();
      final sourceAuth = AuthService(hashIterations: 400);
      await sourceAuth.initialize();
      final account = await sourceAuth.signUp(
        username: 'session_restore',
        password: 'CloudPassword1',
        email: 'session_restore@cloud.test',
        fullName: 'Session Restore',
        occupation: 'Tester',
      );
      await sourceAuth.markEmailVerified(
        accountId: account.id,
        cloudUserId: cloudUid,
        accessToken: 'previous_access_token',
        refreshToken: 'saved_refresh_token',
        emailConfirmedAt: DateTime.now().toUtc(),
      );
      await sourceAuth.logOutCurrentAccount();
      sourceAuth.dispose();

      final sessionStorage = SecureSessionStorage(
        fallbackDirectoryResolver: () => tempRoot.path,
      );
      await sessionStorage.writeCloudSession(
        account.id,
        const CloudAuthSession(
          userId: cloudUid,
          accessToken: 'previous_access_token',
          refreshToken: 'saved_refresh_token',
        ),
      );
      var refreshRequests = 0;
      final mockClient = MockClient((request) async {
        if (request.url.path == '/auth/v1/token') {
          if (request.url.queryParameters['grant_type'] == 'refresh_token') {
            refreshRequests++;
            expect(
              (jsonDecode(request.body)
                  as Map<String, dynamic>)['refresh_token'],
              'saved_refresh_token',
            );
            return http.Response(
              jsonEncode({
                'access_token': 'restored_access_token',
                'refresh_token': 'rotated_refresh_token',
                'user': {
                  'id': cloudUid,
                  'email_confirmed_at': DateTime.now()
                      .toUtc()
                      .toIso8601String(),
                },
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({'message': 'temporarily offline'}),
            503,
          );
        }
        if (request.url.path == '/rest/v1/user_profiles' &&
            request.method == 'POST') {
          return http.Response('', 201);
        }
        return http.Response('[]', 200);
      });
      final cloudAuth = AuthService(
        hashIterations: 400,
        sessionStorage: sessionStorage,
        cloudHttpClient: mockClient,
        cloudSyncService: CloudSyncService(client: mockClient),
      );
      await cloudAuth.initialize();

      final signedIn = await cloudAuth.signIn(
        username: account.username,
        password: 'CloudPassword1',
      );
      final activeSession = await cloudAuth.activeCloudSession();

      expect(signedIn.id, account.id);
      expect(activeSession?.userId, cloudUid);
      expect(activeSession?.accessToken, 'restored_access_token');
      expect(activeSession?.refreshToken, 'rotated_refresh_token');
      expect(refreshRequests, 1);
      cloudAuth.dispose();
    });

    test(
      'unconfirmed new-device sign-in remains pending and requires OTP',
      () async {
        final mockClient = MockClient((req) async {
          if (req.url.path == '/auth/v1/token') {
            return http.Response(
              jsonEncode({'msg': 'Email not confirmed'}),
              400,
            );
          }
          return http.Response('[]', 200);
        });
        final cloudAuth = AuthService(
          hashIterations: 400,
          cloudHttpClient: mockClient,
        );
        await cloudAuth.initialize();

        await expectLater(
          () => cloudAuth.signIn(
            username: 'unconfirmed@cloud.test',
            password: 'CloudPassword1',
          ),
          throwsA(isA<EmailVerificationRequiredException>()),
        );
        expect(cloudAuth.currentAccount, isNull);
        expect(cloudAuth.rememberedAccount?.emailVerified, isFalse);
        expect(cloudAuth.signedInAccounts, isEmpty);
        await cloudAuth.resetForTesting();
      },
    );
  });
}
