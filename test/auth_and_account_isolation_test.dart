import 'dart:convert';
import 'dart:io';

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
import 'package:mymoney/features/auth/widgets/key_lock_otp_screen.dart';
import 'package:mymoney/features/auth/widgets/welcome_auth_screen.dart';
import 'package:mymoney/features/sync/models/cloud_sync_config.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';
import 'package:mymoney/main.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/finance_transaction.dart';
import 'package:mymoney/repositories/account_repository.dart';
import 'package:mymoney/repositories/investment_repository.dart';
import 'package:mymoney/repositories/transaction_repository.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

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
      await databaseFactoryFfi.setDatabasesPath(p.join(tempRoot.path, 'legacy_db'));

      auth = AuthService(hashIterations: 500);
      await auth.initialize();
    });

    tearDown(() async {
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
        age: 28,
        dateOfBirth: DateTime(1998, 4, 14),
        occupation: 'Architect',
      );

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

      final aliceDir = await AccountStorageService.instance.accountDirectory(alice.id);
      expect(await File(p.join(aliceDir.path, 'mymoney_${alice.id}.db')).exists(), isTrue);

      // 2. User Bob signs up -> completely clean vault, zero access to Alice's rows.
      final bob = await auth.signUp(
        username: 'bob_dev',
        password: 'BobPassword1',
        email: 'bob@example.com',
        fullName: 'Bob Patel',
        occupation: 'Engineer',
      );

      final bobAccounts = await accountRepo.getAccounts();
      final bobTxs = await txRepo.getTransactions();
      final bobHoldings = await invRepo.getHoldings();
      expect(bobAccounts, isEmpty);
      expect(bobTxs, isEmpty);
      expect(bobHoldings, isEmpty);

      final bobTheme = ThemeController();
      await bobTheme.load(accountId: bob.id);
      expect(bobTheme.activePreset, 'Navy');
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
          await (await AccountStorageService.instance.registryFile()).readAsString();
      expect(registryText.contains('AlicePassword1'), isFalse);
      expect(registryText.contains('BobPassword1'), isFalse);
    });

    test('migrates pre-existing un-scoped mymoney.db into first account safely', () async {
      // Seed legacy un-scoped mymoney.db before auth existed.
      final legacyPath = await AccountStorageService.instance.legacyDatabasePath();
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
      await auth.signUp(
        username: 'legacy_owner',
        password: 'LegacyPassword1',
        email: 'legacy@example.com',
        fullName: 'Legacy Owner',
        occupation: 'Founder',
      );
      final ok = await auth.attachLegacyDataToCurrentAccount();
      expect(ok, isTrue);
      expect(await auth.hasPendingLegacyDatabase(), isFalse);

      final migratedAccounts = await AccountRepository().getAccounts();
      final migratedTxs = await TransactionRepository().getTransactions();
      expect(migratedAccounts.first.balance, closeTo(5000.0, 1e-6));
      expect(migratedTxs.single.title, 'Legacy Record');
    });
  });

  group('OTP Delivery & Animated Key-Lock Widget', () {
    test('UnconfiguredOtpGateway fails cleanly without exposing any OTP secret', () async {
      const gateway = UnconfiguredOtpGateway();
      await expectLater(
        () => gateway.sendCode(
          mode: OtpChannelMode.verifyEmail,
          destination: 'user@example.com',
        ),
        throwsA(isA<OtpConfigurationException>()),
      );
    });

    test('SupabaseOtpGateway calls real /auth/v1/otp & /auth/v1/verify REST APIs', () async {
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
          return http.Response('{"msg":"Token has expired or is invalid"}', 401);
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
    });

    test('OtpDeliveryGateway enforces attempts countdown and resend reset', () async {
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
      challenge = challenge.copyWith(attemptsRemaining: wrong1.attemptsRemaining);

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
    });

    testWidgets('KeyLockOtpScreen removes on-screen OTP banner, shows error & verifies cleanly', (
      tester,
    ) async {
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
                            maskedDestination: '+91 98••• ••210',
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
      expect(find.textContaining('is your My Money sign-in code'), findsNothing);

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
    });

    testWidgets('KeyLockOtpScreen unconfigured state hides developer setup UI', (
      tester,
    ) async {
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

      expect(find.byKey(const ValueKey('otp_provider_error_box')), findsOneWidget);
      expect(find.text('Retry Send'), findsOneWidget);
      expect(find.text('Configure OTP Provider'), findsNothing);
      expect(find.textContaining('Supabase'), findsNothing);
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
      await databaseFactoryFfi.setDatabasesPath(p.join(tempRoot.path, 'legacy'));

      auth = AuthService(hashIterations: 400);
      await auth.initialize();
    });

    tearDown(() async {
      await auth.resetForTesting();
      AccountStorageService.setRootDirectoryForTesting(null);
      await AppDatabase.instance.close();
      if (await tempRoot.exists()) {
        await tempRoot.delete(recursive: true);
      }
    });

    testWidgets('MyMoneyApp shows Welcome screen before sign-in and enters MainScreen after login', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1100, 820));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.runAsync(() async {
        await auth.signUp(
          username: 'pranav',
          password: 'MyPassword1',
          email: 'owner@example.com',
          fullName: 'Demo Owner',
          age: 23,
          occupation: 'Developer',
        );
        await auth.linkAndVerifyPhone(
          countryCode: '+91',
          phoneNumber: '0000000000',
          verified: true,
        );
        await auth.logOutCurrentAccount();
      });

      await tester.pumpWidget(MyMoneyApp(authService: auth));
      await tester.pumpAndSettle();

      // Welcome landing screen is shown when signed out, remembering the last user.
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
        'pranav',
      );
      await tester.enterText(
        find.byKey(const ValueKey('login_password_field')),
        'MyPassword1',
      );
      await tester.tap(find.byKey(const ValueKey('login_submit_btn')));

      for (var i = 0; i < 80; i++) {
        await tester.pump(const Duration(milliseconds: 20));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 80)),
        );
        await tester.pump(const Duration(milliseconds: 20));
        if (find.text('Good day! 👋').evaluate().isNotEmpty) break;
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
    });

    testWidgets('AccountScreen displays profile details, Add another account choices, and Log out', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(430, 860));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.runAsync(() async {
        await auth.signUp(
          username: 'sample_member',
          password: 'MyPassword1',
          email: 'member@example.com',
          fullName: 'Sample Member',
          age: 24,
          dateOfBirth: DateTime(2002, 5, 10),
          occupation: 'Builder',
        );
      });

      final palette = ThemeController.builtInPresets['Navy']!;
      await tester.pumpWidget(
        MaterialApp(
          home: AccountScreen(authService: auth, palette: palette),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sample Member'), findsWidgets);
      expect(find.text('@sample_member'), findsOneWidget);
      expect(find.text('24 yrs'), findsOneWidget);
      expect(find.text('Builder'), findsOneWidget);
      expect(find.text('member@example.com'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('account_add_another_tile')),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Add another account'), findsOneWidget);
      expect(find.byKey(const ValueKey('account_sync_now_btn')), findsOneWidget);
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
      await tester.tap(find.byKey(const ValueKey('account_add_another_tile')));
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
    });

    testWidgets('WelcomeAuthScreen Create Account renders cleanly without diagonal clipping on desktop', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1200, 860));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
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
      expect(tester.takeException(), isNull);
    });

    testWidgets('AccountScreen Delete Account requires confirmation + password and removes only that user', (
      tester,
    ) async {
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
        bobId = bob.id;
        await AccountRepository().addAccount(
          const FinanceAccount(id: 'bob_cash', name: 'Cash', type: 'Cash', balance: 7500),
        );

        await auth.signUp(
          username: 'victim_user',
          password: 'DeletePass1',
          email: 'victim@example.com',
          fullName: 'Victim User',
          occupation: 'Analyst',
        );
      });

      final deletedId = auth.currentAccount!.id;
      late final VaultDirectoryRef deletedVault;
      late final VaultDirectoryRef bobVault;
      await tester.runAsync(() async {
        deletedVault =
            await AccountStorageService.instance.accountDirectory(deletedId);
        bobVault =
            await AccountStorageService.instance.accountDirectory(bobId);
      });

      await tester.pumpWidget(
        MaterialApp(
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
      await tester.tap(find.byKey(const ValueKey('confirm_delete_account_btn')));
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
      await tester.tap(find.byKey(const ValueKey('confirm_delete_account_btn')));
      for (var i = 0; i < 80; i++) {
        await tester.pump(const Duration(milliseconds: 20));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 20));
        if (auth.currentAccount == null) break;
      }
      await tester.pumpAndSettle();

      if (auth.currentAccount != null) {
        final texts = find
            .byType(Text)
            .evaluate()
            .map((e) => (e.widget as Text).data ?? '')
            .where((s) => s.isNotEmpty)
            .toList();
        fail('Delete did not complete; currentAccount=${auth.currentAccount?.id}, texts=$texts');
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
    });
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
      await databaseFactoryFfi.setDatabasesPath(p.join(tempRoot.path, 'db_root'));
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
      await auth1.signUp(
        username: 'last_user',
        password: 'StrongPassword1',
        email: 'last@example.com',
        fullName: 'Last User',
        occupation: 'Founder',
      );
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

      await AccountRepository().addAccount(
        const FinanceAccount(id: 'sync_cash', name: 'Cash', type: 'Cash', balance: 5000),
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

    test('CloudSyncConfig.load provides pre-configured Supabase project without UI setup', () async {
      final config = await CloudSyncConfig.load();
      expect(config.hasSupabase, isTrue);
      expect(config.normalizedSupabaseUrl, 'https://sqfmybmrgkjygxnvwwyo.supabase.co');
      expect(config.supabaseAnonKey, startsWith('sb_publishable_'));
    });

    test('New device signIn restores cloud profile, JWT session, and transactions', () async {
      const cloudUid = '11111111-2222-4333-8444-555555555555';
      final mockClient = MockClient((req) async {
        if (req.url.path == '/auth/v1/token') {
          return http.Response(
            jsonEncode({
              'access_token': 'jwt_device_2',
              'refresh_token': 'ref_device_2',
              'user': {'id': cloudUid},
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
                'age': 24,
                'occupation': 'Founder',
                'email_verified': true,
                'phone_verified': false,
              },
            ]),
            200,
          );
        }
        if (req.url.path == '/rest/v1/user_profiles' && req.method == 'POST') {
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

      final accounts = await AccountRepository().getAccounts();
      expect(accounts.single.balance, closeTo(3200.0, 1e-6));
    });
  });
}
