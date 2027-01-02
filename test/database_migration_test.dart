import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:mymoney/database/app_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory testDir;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    testDir = await Directory.systemTemp.createTemp('mymoney_migration_test_');
  });

  tearDownAll(() async {
    await AppDatabase.instance.close();
    AppDatabase.setDatabasePathForTesting(null);
    if (await testDir.exists()) {
      await testDir.delete(recursive: true);
    }
  });

  tearDown(() async {
    await AppDatabase.instance.close();
    AppDatabase.setDatabasePathForTesting(null);
  });

  test(
    'Upgrading from schema v1 to v16 preserves data and merges duplicates',
    () async {
      final dbPath = p.join(testDir.path, 'legacy_v1.db');
      final legacyDb = await databaseFactory.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, version) async {
            await db.execute('''
            CREATE TABLE accounts (
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              type TEXT NOT NULL,
              balance REAL NOT NULL DEFAULT 0,
              currency TEXT NOT NULL DEFAULT 'INR',
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL,
              deleted_at TEXT
            )
          ''');
            await db.execute('''
            CREATE TABLE finance_transactions (
              id TEXT PRIMARY KEY,
              account_id TEXT,
              title TEXT NOT NULL,
              category TEXT NOT NULL,
              payment_method TEXT NOT NULL,
              amount REAL NOT NULL CHECK (amount >= 0),
              is_income INTEGER NOT NULL DEFAULT 0,
              transaction_date TEXT NOT NULL,
              description TEXT,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL,
              deleted_at TEXT,
              sync_status TEXT NOT NULL DEFAULT 'pending'
            )
          ''');
            await db.execute('''
            CREATE TABLE transfers (
              id TEXT PRIMARY KEY,
              from_account_id TEXT NOT NULL,
              to_account_id TEXT NOT NULL,
              amount REAL NOT NULL CHECK (amount > 0),
              transfer_date TEXT NOT NULL,
              description TEXT,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL,
              deleted_at TEXT,
              sync_status TEXT NOT NULL DEFAULT 'pending'
            )
          ''');
            await db.execute('''
            CREATE TABLE categories (
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              type TEXT NOT NULL,
              icon TEXT,
              color TEXT,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL,
              deleted_at TEXT
            )
          ''');
            await db.execute('''
            CREATE TABLE budgets (
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              amount REAL NOT NULL CHECK (amount >= 0),
              start_date TEXT NOT NULL,
              end_date TEXT NOT NULL,
              category_id TEXT,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL,
              deleted_at TEXT
            )
          ''');
            await db.execute('''
            CREATE TABLE notes (
              id TEXT PRIMARY KEY,
              title TEXT NOT NULL,
              description TEXT,
              reminder_date TEXT,
              is_completed INTEGER NOT NULL DEFAULT 0,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL,
              deleted_at TEXT
            )
          ''');
            await db.execute('''
            CREATE TABLE sync_queue (
              id TEXT PRIMARY KEY,
              entity_type TEXT NOT NULL,
              entity_id TEXT NOT NULL,
              operation TEXT NOT NULL,
              created_at TEXT NOT NULL,
              retry_count INTEGER NOT NULL DEFAULT 0
            )
          ''');
          },
        ),
      );

      const now = '2026-11-27T10:00:00.000';
      await legacyDb.insert('accounts', {
        'id': 'acc_legacy_cash',
        'name': 'Cash',
        'type': 'Cash',
        'balance': 4200.0,
        'currency': 'INR',
        'created_at': now,
        'updated_at': now,
      });
      await legacyDb.insert('finance_transactions', {
        'id': 'tx_legacy_1',
        'account_id': 'acc_legacy_cash',
        'title': 'Legacy Coffee',
        'category': 'Food',
        'payment_method': 'Cash',
        'amount': 120.0,
        'is_income': 0,
        'transaction_date': now,
        'created_at': now,
        'updated_at': now,
      });
      await legacyDb.insert('finance_transactions', {
        'id': 'tx_legacy_duplicate',
        'account_id': 'acc_legacy_cash',
        'title': 'Legacy Coffee',
        'category': 'Food',
        'payment_method': 'Cash',
        'amount': 120.0,
        'is_income': 0,
        'transaction_date': now,
        'description': 'Merged import details',
        'created_at': now,
        'updated_at': '2026-11-27T11:00:00.000',
      });
      await legacyDb.insert('budgets', {
        'id': 'bgt_legacy_1',
        'name': 'November Budget',
        'amount': 10000.0,
        'start_date': '2026-11-01',
        'end_date': '2026-11-30',
        'created_at': now,
        'updated_at': now,
      });
      await legacyDb.close();

      AppDatabase.setDatabasePathForTesting(dbPath);
      final upgraded = await AppDatabase.instance.database;

      expect(await upgraded.getVersion(), 20);

      final transactionColumns = await upgraded.rawQuery(
        'PRAGMA table_info(finance_transactions)',
      );
      final transactionColumnNames = transactionColumns
          .map((row) => row['name']?.toString())
          .toSet();
      expect(
        transactionColumnNames,
        containsAll([
          'bill_content_hash',
          'bill_gstin',
          'bill_invoice_number',
          'transaction_nickname',
          'transaction_time',
          'timezone_offset',
        ]),
      );
      final accountColumns = await upgraded.rawQuery(
        'PRAGMA table_info(accounts)',
      );
      expect(
        accountColumns.map((row) => row['name']?.toString()).toSet(),
        contains('account_nickname'),
      );
      final lendingColumns = await upgraded.rawQuery(
        'PRAGMA table_info(lending_entries)',
      );
      expect(
        lendingColumns.map((row) => row['name']?.toString()).toSet(),
        contains('account_id'),
      );
      final skColumns = await upgraded.rawQuery(
        'PRAGMA table_info(safekeeping_entries)',
      );
      expect(
        skColumns.map((row) => row['name']?.toString()).toSet(),
        contains('account_id'),
      );
      final coinColumns = await upgraded.rawQuery(
        'PRAGMA table_info(coins_ledger)',
      );
      expect(
        coinColumns.map((row) => row['name']?.toString()).toSet(),
        contains('bill_content_hash'),
      );
      expect(await upgraded.query('safekeeping_entries'), isEmpty);

      final accounts = await upgraded.query('accounts');
      expect(accounts.length, 1);
      expect(accounts.first['balance'], 4200.0);

      final txs = await upgraded.query('finance_transactions');
      expect(txs.length, 1);
      expect(txs.single['title'], 'Legacy Coffee');
      expect(txs.single['description'], 'Merged import details');
      expect(txs.single['is_emergency'], 0);
      expect(txs.single['emergency_reason'], isNull);

      final budgets = await upgraded.query('budgets');
      expect(budgets.length, 1);
      expect(budgets.first['budget_scope'], 'overall');
      expect(budgets.first['category_name'], isNull);

      final settings = await upgraded.query('app_settings');
      expect(
        settings.any(
          (row) =>
              row['setting_key'] == AppDatabase.retentionSettingKey &&
              row['setting_value'] == AppDatabase.defaultRetentionDays,
        ),
        true,
      );

      final tables = (await upgraded.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
      )).map((r) => r['name'] as String).toSet();
      expect(
        tables,
        containsAll([
          'app_settings',
          'investment_transactions',
          'investment_price_cache',
          'investment_price_history',
          'refund_trackers',
          'autopay_mandates',
          'detected_notifications',
          'savings_goals',
        ]),
      );

      // Ensure v8 investment_transactions supports purity, account_id, payment_method, quantity_unit.
      await upgraded.insert('investment_transactions', {
        'id': 'inv_post_upgrade',
        'asset_type': 'Gold',
        'asset_name': 'Gold Bar',
        'purity': '24K',
        'account_id': 'acc_legacy_cash',
        'payment_method': 'Cash',
        'transaction_type': 'BUY',
        'quantity': 1.0,
        'quantity_unit': 'gram',
        'unit_price': 7500.0,
        'total_amount': 7500.0,
        'currency': 'INR',
        'transaction_date': now,
        'created_at': now,
        'updated_at': now,
      });
      final invs = await upgraded.query('investment_transactions');
      expect(invs.length, 1);
      expect(invs.first['purity'], '24K');
      expect(invs.first['show_on_home'], 0);
    },
  );
}
