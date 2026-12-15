import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:mymoney/database/app_database.dart';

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
    await AppDatabase.instance.close();
    if (await testDatabaseDirectory.exists()) {
      await testDatabaseDirectory.delete(recursive: true);
    }
  });

  test('MyMoney database creates tables and saves accounts', () async {
    final db = await AppDatabase.instance.database;

    try {
      // Check that all expected tables exist.
      final result = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
      );

      final tableNames = result.map((row) => row['name'] as String).toSet();

      expect(
        tableNames,
        containsAll([
          'accounts',
          'finance_transactions',
          'transfers',
          'categories',
          'budgets',
          'notes',
          'sync_queue',
        ]),
      );

      // Insert a test account.
      final testId = 'test_${DateTime.now().microsecondsSinceEpoch}';
      final now = DateTime.now().toIso8601String();

      await db.insert('accounts', {
        'id': testId,
        'name': 'Test Cash Account',
        'type': 'cash',
        'balance': 500,
        'currency': 'INR',
        'created_at': now,
        'updated_at': now,
      });

      // Read the inserted account.
      final accounts = await db.query(
        'accounts',
        where: 'id = ?',
        whereArgs: [testId],
      );

      expect(accounts.length, 1);
      expect(accounts.first['name'], 'Test Cash Account');
      expect(accounts.first['balance'], 500);

      // Remove the test record.
      await db.delete('accounts', where: 'id = ?', whereArgs: [testId]);
    } finally {
      await AppDatabase.instance.close();
    }
  });
}
