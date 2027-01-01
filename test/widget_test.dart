import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:mymoney/features/auth/services/auth_service.dart';
import 'package:mymoney/features/security/services/app_lock_service.dart';
import 'package:mymoney/features/sync/models/cloud_sync_config.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/main.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/repositories/account_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory testDatabaseDirectory;
  var widgetTestAccountNumber = 0;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    // Never share the live MyMoney database with tests or the running app.
    testDatabaseDirectory = await Directory.systemTemp.createTemp(
      'mymoney_test_db_',
    );
    await databaseFactoryFfi.setDatabasesPath(testDatabaseDirectory.path);
  });

  tearDownAll(() async {
    await AuthService.instance.resetForTesting();
    AccountStorageService.setRootDirectoryForTesting(null);
    await AppDatabase.instance.close();
    if (await testDatabaseDirectory.exists()) {
      await testDatabaseDirectory.delete(recursive: true);
    }
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});

    // Use macOS platform only while AppDatabase initializes SQLite.
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;

    try {
      await AuthService.instance.resetForTesting();
      AccountStorageService.setRootDirectoryForTesting(
        testDatabaseDirectory.path,
      );
      await AuthService.instance.initialize();
      final accountNumber = widgetTestAccountNumber++;
      final account = await AuthService.instance.signUp(
        username: 'widget_tester_$accountNumber',
        password: 'password123',
        email: 'widget$accountNumber@example.com',
        fullName: 'Widget Tester',
        occupation: 'QA',
      );
      await AuthService.instance.markEmailVerified(accountId: account.id);
      await AppLockService.instance.dismissOptionalSetupPrompt(
        accountId: account.id,
      );

      final db = await AppDatabase.instance.database;

      await db.delete('finance_transactions');
      await db.delete('transfers');
      await db.delete('accounts');

      final repository = AccountRepository();

      await repository.addAccount(
        const FinanceAccount(
          id: 'test_cash',
          name: 'Cash',
          type: 'Cash',
          balance: 0,
        ),
      );

      await repository.addAccount(
        const FinanceAccount(
          id: 'test_card',
          name: 'Card',
          type: 'Card',
          balance: 0,
        ),
      );

      await repository.addAccount(
        const FinanceAccount(
          id: 'test_upi',
          name: 'UPI',
          type: 'UPI',
          balance: 0,
        ),
      );
    } finally {
      // Restore immediately, before the widget test begins.
      debugDefaultTargetPlatformOverride = null;
    }
  });

  tearDown(() async {
    await AppDatabase.instance.close();
  });

  testWidgets('MyMoney app launches and shows the home dashboard', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyMoneyApp());

    final greeting = find.text('Good day! 👋');
    final loadingError = find.text('Could not load your financial data.');

    for (var attempt = 0; attempt < 50; attempt++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });

      await tester.pump();

      if (greeting.evaluate().isNotEmpty ||
          loadingError.evaluate().isNotEmpty ||
          find
              .byKey(const ValueKey('topbar_launcher_toggle'))
              .evaluate()
              .isNotEmpty) {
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
      for (var attempt = 0; attempt < 30; attempt++) {
        await tester.pump(const Duration(milliseconds: 40));
        if (greeting.evaluate().isNotEmpty) break;
      }
    }

    if (loadingError.evaluate().isNotEmpty) {
      final visibleTexts = find
          .byType(Text)
          .evaluate()
          .map((element) {
            final widget = element.widget as Text;
            return widget.data ?? widget.textSpan?.toPlainText() ?? '';
          })
          .where((value) => value.isNotEmpty)
          .toList();

      fail('Dashboard loading failed:\n${visibleTexts.join('\n')}');
    }

    expect(find.text('MyMoney'), findsWidgets);
    expect(greeting, findsOneWidget);
    expect(find.text('TOTAL BALANCE'), findsOneWidget);
    expect(find.text('Add Transaction'), findsOneWidget);
  });

  testWidgets('refreshes dashboard after cloud sync without remounting', (
    WidgetTester tester,
  ) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockStreamHandler(
          const EventChannel('home_widget/updates'),
          MockStreamHandler.inline(onListen: (_, _) {}),
        );
    final user = AuthService.instance.currentAccount!;
    final now = DateTime.now();
    final transactionDate = DateTime(now.year, now.month, 10).toIso8601String();
    final mockClient = MockClient((request) async {
      final table = request.url.pathSegments.last;
      if (request.method == 'GET') {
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
        if (table == 'finance_transactions') {
          return http.Response(
            jsonEncode([
              {
                'id': 'cloud_salary',
                'owner_account_id': user.id,
                'account_id': 'default_upi',
                'title': 'Cloud Salary',
                'category': 'Income',
                'payment_method': 'UPI',
                'amount': 10000,
                'is_income': 1,
                'transaction_date': transactionDate,
                'is_emergency': 0,
                'created_at': transactionDate,
                'updated_at': transactionDate,
              },
              {
                'id': 'cloud_grocery',
                'owner_account_id': user.id,
                'account_id': 'default_upi',
                'title': 'Cloud Grocery',
                'category': 'Food',
                'payment_method': 'UPI',
                'amount': 1250,
                'is_income': 0,
                'transaction_date': transactionDate,
                'is_emergency': 0,
                'created_at': transactionDate,
                'updated_at': transactionDate,
              },
            ]),
            200,
          );
        }
        return http.Response('[]', 200);
      }
      if (request.method == 'POST') return http.Response('', 201);
      return http.Response('Not found', 404);
    });
    final syncService = CloudSyncService(client: mockClient);
    final controller = ThemeController();

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MainScreen(
          controller: controller,
          authService: AuthService.instance,
          cloudSyncService: syncService,
        ),
      ),
    );

    for (var attempt = 0; attempt < 50; attempt++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump();
      if (find.text('TOTAL BALANCE').evaluate().isNotEmpty ||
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
      for (var attempt = 0; attempt < 30; attempt++) {
        await tester.pump(const Duration(milliseconds: 40));
        if (find.text('TOTAL BALANCE').evaluate().isNotEmpty) break;
      }
    }

    for (var attempt = 0; attempt < 30 && syncService.isSyncing; attempt++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
    }

    final result = await tester.runAsync(
      () => syncService.syncNow(
        account: user,
        configOverride: const CloudSyncConfig(
          supabaseUrl: 'https://demo.supabase.co',
          supabaseAnonKey: 'anon_key_test',
        ),
      ),
    );
    expect(result?.success, isTrue, reason: result?.message);

    for (var attempt = 0; attempt < 50; attempt++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump();
      if (find.text('Cloud Salary').evaluate().isNotEmpty) break;
    }

    expect(find.text('TOTAL BALANCE'), findsOneWidget);
    // Ledger-derived balance: ₹10,000 income - ₹1,250 expense = ₹8,750
    // (stale remote accounts.balance of 55982.2 is never used as opening balance).
    expect(find.text('₹8,750'), findsAtLeastNWidgets(1));
    expect(find.text('Monthly Income'), findsOneWidget);
    expect(find.text('₹10,000'), findsAtLeastNWidgets(1));
    expect(find.text('Monthly Expenses'), findsOneWidget);
    expect(find.text('₹1,250'), findsAtLeastNWidgets(1));
    expect(find.text('Cloud Salary'), findsOneWidget);
    expect(find.text('Cloud Grocery'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
    syncService.dispose();
    mockClient.close();
  });
}
