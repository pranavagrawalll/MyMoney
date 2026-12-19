import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:mymoney/features/auth/services/auth_service.dart';
import 'package:mymoney/main.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/repositories/account_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory testDatabaseDirectory;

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
      AccountStorageService.setRootDirectoryForTesting(testDatabaseDirectory.path);
      await AuthService.instance.initialize();
      await AuthService.instance.signUp(
        username: 'widget_tester',
        password: 'password123',
        email: 'widget@example.com',
        fullName: 'Widget Tester',
        occupation: 'QA',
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
          loadingError.evaluate().isNotEmpty) {
        break;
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

    expect(find.text('My Money'), findsWidgets);
    expect(greeting, findsOneWidget);
    expect(find.text('TOTAL BALANCE'), findsOneWidget);
    expect(find.text('Add Transaction'), findsOneWidget);
  });
}
