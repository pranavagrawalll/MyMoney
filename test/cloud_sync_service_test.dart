import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/sync/models/cloud_sync_config.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/finance_transaction.dart';
import 'package:mymoney/repositories/account_repository.dart';
import 'package:mymoney/repositories/transaction_repository.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const testConfig = CloudSyncConfig(
    supabaseUrl: 'https://demo.supabase.co',
    supabaseAnonKey: 'anon_key_test',
    autoSyncEnabled: true,
  );

  late Directory tempDir;
  late UserAccount testAccount;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tempDir = await Directory.systemTemp.createTemp('mymoney_cloud_sync_test_');
    await AppDatabase.instance.close();
    AppDatabase.setEnforceAccountScope(false);
    AppDatabase.setDatabasePathForTesting(p.join(tempDir.path, 'device_a.db'));
    CloudSyncService.instance.resetForTesting();
    final now = DateTime.now().toUtc();
    testAccount = UserAccount(
      id: 'user_sync_test',
      username: 'sync_tester',
      email: 'sync_tester@example.com',
      fullName: 'Sync Tester',
      occupation: 'Engineer',
      emailVerified: true,
      passwordHash: 'hash',
      passwordSalt: 'salt',
      createdAt: now,
      updatedAt: now,
    );
  });

  tearDown(() async {
    CloudSyncService.instance.resetForTesting();
    await AppDatabase.instance.close();
    AppDatabase.setDatabasePathForTesting(null);
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('local repository mutation triggers debounced auto-sync', () async {
    CloudSyncService.instance.attachActiveAccount(
      testAccount,
      configOverride: testConfig,
    );
    expect(CloudSyncService.instance.hasPendingAutoSync, isFalse);

    await AccountRepository().addAccount(
      const FinanceAccount(
        id: 'acc_auto',
        name: 'Cash',
        type: 'Cash',
        balance: 1000,
      ),
    );

    expect(CloudSyncService.instance.hasPendingAutoSync, isTrue);
  });

  test(
    'bidirectional merge preserves records added on both Device A and Device B',
    () async {
      // Simulated shared Supabase backend table store keyed by (table -> id -> row)
      final remoteStore = <String, Map<String, Map<String, dynamic>>>{};

      MockClient makeBackendClient() => MockClient((req) async {
        final table = req.url.pathSegments.last;
        final tableMap = remoteStore.putIfAbsent(table, () => {});
        if (req.method == 'GET') {
          return http.Response(jsonEncode(tableMap.values.toList()), 200);
        }
        if (req.method == 'POST') {
          final rows = (jsonDecode(req.body) as List<dynamic>)
              .cast<Map<String, dynamic>>();
          for (final row in rows) {
            tableMap[row['id'].toString()] = Map<String, dynamic>.from(row);
          }
          return http.Response('', 201);
        }
        if (req.method == 'DELETE') {
          final idParam = req.url.queryParameters['id'] ?? '';
          if (idParam.startsWith('eq.')) {
            tableMap.remove(idParam.substring(3));
          }
          return http.Response('', 204);
        }
        return http.Response('Not found', 404);
      });

      final syncService = CloudSyncService(client: makeBackendClient());
      final now = DateTime.utc(2026, 12, 22, 12, 0, 0);

      // Device A adds Account + Record X
      await AccountRepository().addAccount(
        const FinanceAccount(
          id: 'acc_shared',
          name: 'Cash',
          type: 'Cash',
          balance: 5000,
        ),
      );
      await TransactionRepository().addTransaction(
        FinanceTransaction(
          id: 'tx_x',
          accountId: 'acc_shared',
          title: 'Record X (Web)',
          category: 'Food',
          paymentMethod: 'Cash',
          amount: 120,
          isIncome: false,
          date: now,
        ),
      );

      // Remote already has Record Y (added by Device B / Phone)
      remoteStore['finance_transactions'] = {
        'tx_y': {
          'id': 'tx_y',
          'owner_account_id': testAccount.id,
          'account_id': 'acc_shared',
          'title': 'Record Y (Phone)',
          'category': 'Travel',
          'payment_method': 'Cash',
          'amount': 340.0,
          'is_income': 0,
          'transaction_date': now.toIso8601String(),
          'is_emergency': 0,
          'created_at': now.toIso8601String(),
          'updated_at': now.toIso8601String(),
        },
      };

      // Device A syncs -> should pull Y and push X
      final firstResult = await syncService.syncNow(
        account: testAccount,
        configOverride: testConfig,
      );
      expect(firstResult.success, isTrue);

      final localIds = (await TransactionRepository().getTransactions())
          .map((t) => t.id)
          .toSet();
      expect(localIds, containsAll(['tx_x', 'tx_y']));
      expect(
        remoteStore['finance_transactions']!.keys,
        containsAll(['tx_x', 'tx_y']),
      );
    },
  );

  test('cloud sync paginates large remote table pulls', () async {
    const remoteAccountCount = 505;
    final remoteRows = List.generate(remoteAccountCount, (index) {
      final now = DateTime.utc(2026, 12, 22).toIso8601String();
      return {
        'id': 'remote_account_$index',
        'owner_account_id': testAccount.id,
        'name': 'Remote Account $index',
        'type': 'Cash',
        'balance': index.toDouble(),
        'currency': 'INR',
        'created_at': now,
        'updated_at': now,
      };
    });
    final requestedOffsets = <int>[];
    final client = MockClient((request) async {
      if (request.method == 'GET' && request.url.path.endsWith('/accounts')) {
        final offset =
            int.tryParse(request.url.queryParameters['offset'] ?? '') ?? 0;
        final limit =
            int.tryParse(request.url.queryParameters['limit'] ?? '') ?? 500;
        requestedOffsets.add(offset);
        final end = (offset + limit).clamp(0, remoteRows.length);
        return http.Response(jsonEncode(remoteRows.sublist(offset, end)), 200);
      }
      if (request.method == 'POST') return http.Response('', 201);
      return http.Response('', 204);
    });

    final result = await CloudSyncService(client: client).syncNow(
      account: testAccount,
      configOverride: testConfig,
      tablesFilter: const {'accounts'},
    );

    expect(result.success, isTrue);
    expect(requestedOffsets, [0, 500]);
    final accounts = await AccountRepository().getAccounts();
    expect(
      accounts.where((account) => account.id.startsWith('remote_account_')),
      hasLength(remoteAccountCount),
    );
  });

  test('soft-delete tombstone propagates and is never overwritten by stale local row', () async {
    final tOld = DateTime.utc(2026, 12, 22, 10, 0, 0);
    final tDeleted = DateTime.utc(2026, 12, 22, 10, 5, 0);

    // Local Device B still has an older active copy of tx_del
    final db = await AppDatabase.instance.database;
    await AccountRepository().addAccount(
      const FinanceAccount(
        id: 'acc_1',
        name: 'Cash',
        type: 'Cash',
        balance: 1000,
      ),
    );
    await db.insert('finance_transactions', {
      'id': 'tx_del',
      'account_id': 'acc_1',
      'title': 'Deleted on Phone',
      'category': 'Food',
      'payment_method': 'Cash',
      'amount': 250.0,
      'is_income': 0,
      'transaction_date': tOld.toIso8601String(),
      'is_emergency': 0,
      'created_at': tOld.toIso8601String(),
      'updated_at': tOld.toIso8601String(),
    });

    final pushedTxIds = <String>[];
    final mockClient = MockClient((req) async {
      final table = req.url.pathSegments.last;
      if (req.method == 'GET') {
        if (table == 'finance_transactions') {
          return http.Response(
            jsonEncode([
              {
                'id': 'tx_del',
                'owner_account_id': testAccount.id,
                'account_id': 'acc_1',
                'title': 'Deleted on Phone',
                'category': 'Food',
                'payment_method': 'Cash',
                'amount': 250.0,
                'is_income': 0,
                'transaction_date': tOld.toIso8601String(),
                'is_emergency': 0,
                'created_at': tOld.toIso8601String(),
                'updated_at': tDeleted.toIso8601String(),
                'deleted_at': tDeleted.toIso8601String(),
              },
            ]),
            200,
          );
        }
        return http.Response('[]', 200);
      }
      if (req.method == 'POST') {
        if (table == 'finance_transactions') {
          final rows = (jsonDecode(req.body) as List<dynamic>)
              .cast<Map<String, dynamic>>();
          pushedTxIds.addAll(rows.map((r) => r['id'].toString()));
        }
        return http.Response('', 201);
      }
      return http.Response('Not found', 404);
    });

    final syncService = CloudSyncService(client: mockClient);
    final result = await syncService.syncNow(
      account: testAccount,
      configOverride: testConfig,
    );
    expect(result.success, isTrue);

    // Active list should no longer contain tx_del
    final active = await TransactionRepository().getTransactions();
    expect(active.where((t) => t.id == 'tx_del'), isEmpty);

    // Trash should contain tx_del
    final deleted = await TransactionRepository().getDeletedTransactions();
    expect(deleted.where((t) => t.id == 'tx_del'), hasLength(1));

    // Stale local active copy must NOT have been pushed over the tombstone
    expect(pushedTxIds, isNot(contains('tx_del')));
  });

  test(
    'newer updated_at wins conflicts and offline errors mark offlineQueued',
    () async {
      final tOld = DateTime.utc(2026, 12, 22, 9, 0, 0);
      final tNew = DateTime.utc(2026, 12, 22, 9, 30, 0);

      final db = await AppDatabase.instance.database;
      await AccountRepository().addAccount(
        const FinanceAccount(
          id: 'acc_c',
          name: 'Cash',
          type: 'Cash',
          balance: 2000,
        ),
      );
      await db.insert('finance_transactions', {
        'id': 'tx_conflict',
        'account_id': 'acc_c',
        'title': 'Older Local Title',
        'category': 'Food',
        'payment_method': 'Cash',
        'amount': 100.0,
        'is_income': 0,
        'transaction_date': tOld.toIso8601String(),
        'is_emergency': 0,
        'created_at': tOld.toIso8601String(),
        'updated_at': tOld.toIso8601String(),
      });

      final pushedTitles = <String>[];
      final mockClient = MockClient((req) async {
        final table = req.url.pathSegments.last;
        if (req.method == 'GET') {
          if (table == 'finance_transactions') {
            return http.Response(
              jsonEncode([
                {
                  'id': 'tx_conflict',
                  'owner_account_id': testAccount.id,
                  'account_id': 'acc_c',
                  'title': 'Newer Remote Title',
                  'category': 'Food',
                  'payment_method': 'Cash',
                  'amount': 180.0,
                  'is_income': 0,
                  'transaction_date': tOld.toIso8601String(),
                  'is_emergency': 0,
                  'created_at': tOld.toIso8601String(),
                  'updated_at': tNew.toIso8601String(),
                },
              ]),
              200,
            );
          }
          return http.Response('[]', 200);
        }
        if (req.method == 'POST') {
          if (table == 'finance_transactions') {
            final rows = (jsonDecode(req.body) as List<dynamic>)
                .cast<Map<String, dynamic>>();
            pushedTitles.addAll(rows.map((r) => r['title'].toString()));
          }
          return http.Response('', 201);
        }
        return http.Response('Not found', 404);
      });

      final syncService = CloudSyncService(client: mockClient);
      final result = await syncService.syncNow(
        account: testAccount,
        configOverride: testConfig,
      );
      expect(result.success, isTrue);
      expect(syncService.syncState, CloudSyncState.synced);

      final tx = await TransactionRepository().getTransactionById(
        'tx_conflict',
      );
      expect(tx?.title, 'Newer Remote Title');
      expect(tx?.amount, 180.0);
      expect(pushedTitles, isNot(contains('Older Local Title')));

      // Offline error transitions state to offlineQueued instead of crashing.
      final offlineClient = MockClient(
        (_) async => throw const SocketException('No internet connection'),
      );
      final offlineService = CloudSyncService(client: offlineClient);
      final offlineResult = await offlineService.syncNow(
        account: testAccount,
        configOverride: testConfig,
      );
      expect(offlineResult.success, isFalse);
      expect(offlineService.syncState, CloudSyncState.offlineQueued);
    },
  );

  test('bulk permanent delete batches HTTP DELETE with id=in.(...) and sync recomputes drifted balances', () async {
    final db = await AppDatabase.instance.database;
    await AccountRepository().addAccount(
      const FinanceAccount(
        id: 'default_cash',
        name: 'Cash',
        type: 'Cash',
        balance: 0,
      ),
    );

    final now = DateTime.utc(2026, 12, 22, 12, 0, 0);
    final deletedIds = ['tx_b1', 'tx_b2', 'tx_b3', 'tx_b4', 'tx_b5'];
    for (final id in deletedIds) {
      await db.insert('finance_transactions', {
        'id': id,
        'account_id': 'default_cash',
        'title': 'Bulk $id',
        'category': 'Food',
        'payment_method': 'Cash',
        'amount': 100.0,
        'is_income': 0,
        'transaction_date': now.toIso8601String(),
        'is_emergency': 0,
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
        'deleted_at': now.toIso8601String(),
      });
    }
    await TransactionRepository().permanentlyDeleteTransactions(deletedIds);

    final deleteRequests = <Uri>[];
    final pushedAccounts = <Map<String, dynamic>>[];

    final mockClient = MockClient((req) async {
      final table = req.url.pathSegments.last;
      if (req.method == 'GET') {
        if (table == 'accounts') {
          // Simulate a newer drifted remote balance of ₹72,433.40 with 0 active txs.
          return http.Response(
            jsonEncode([
              {
                'id': 'default_cash',
                'owner_account_id': testAccount.id,
                'name': 'Cash',
                'type': 'Cash',
                'balance': 72433.40,
                'currency': 'INR',
                'created_at': now.toIso8601String(),
                'updated_at': now
                    .add(const Duration(minutes: 5))
                    .toIso8601String(),
              },
            ]),
            200,
          );
        }
        return http.Response('[]', 200);
      }
      if (req.method == 'DELETE') {
        deleteRequests.add(req.url);
        return http.Response('', 204);
      }
      if (req.method == 'POST') {
        if (table == 'accounts') {
          final rows = (jsonDecode(req.body) as List<dynamic>)
              .cast<Map<String, dynamic>>();
          pushedAccounts.addAll(rows);
        }
        return http.Response('', 201);
      }
      return http.Response('Not found', 404);
    });

    final syncService = CloudSyncService(client: mockClient);
    final result = await syncService.syncNow(
      account: testAccount,
      configOverride: testConfig,
    );
    expect(result.success, isTrue);

    // All 5 deletions must be sent in ONE batched DELETE request using id=in.(...).
    expect(deleteRequests, hasLength(1));
    final idFilter = deleteRequests.first.queryParameters['id'] ?? '';
    expect(idFilter, startsWith('in.('));
    for (final id in deletedIds) {
      expect(idFilter, contains(id));
    }

    // Drifted remote balance (₹72,433.40) must be corrected to ₹0.00 locally
    // and pushed back to Supabase in the same sync cycle.
    final localCash = await AccountRepository().getAccountById('default_cash');
    expect(localCash!.balance, 0.0);
    expect(pushedAccounts, isNotEmpty);
    expect(
      pushedAccounts.any(
        (a) => a['id'] == 'default_cash' && (a['balance'] as num) == 0.0,
      ),
      isTrue,
    );
    expect(await db.query('sync_queue'), isEmpty);
  });

  test('stale remote accounts.balance (72433.40) with zero transactions and no opening_balance recomputes to 0.0 and pushes 0.0', () async {
    final now = DateTime.utc(2026, 12, 22, 13, 0, 0);
    final remoteUpdatedAt = now.add(const Duration(hours: 1));
    final pushedAccounts = <Map<String, dynamic>>[];

    // Simulate a clean device or post-delete state with NO opening_balance key
    // and NO transactions/transfers/investments/sync_queue entries.
    final mockClient = MockClient((req) async {
      final table = req.url.pathSegments.last;
      if (req.method == 'GET') {
        if (table == 'accounts') {
          return http.Response(
            jsonEncode([
              {
                'id': 'default_upi',
                'owner_account_id': testAccount.id,
                'name': 'UPI',
                'type': 'UPI',
                'balance': 72433.40,
                'currency': 'INR',
                'created_at': now.toIso8601String(),
                'updated_at': remoteUpdatedAt.toIso8601String(),
              },
            ]),
            200,
          );
        }
        return http.Response('[]', 200);
      }
      if (req.method == 'POST') {
        if (table == 'accounts') {
          final rows = (jsonDecode(req.body) as List<dynamic>)
              .cast<Map<String, dynamic>>();
          pushedAccounts.addAll(rows);
        }
        return http.Response('', 201);
      }
      return http.Response('Not found', 404);
    });

    // Also seed a poisoned opening_balance key for default_upi to prove v2 cleanup wipes it.
    final db = await AppDatabase.instance.database;
    await db.insert('app_settings', {
      'setting_key': 'opening_balance:default_upi',
      'setting_value': '72433.4',
      'updated_at': now.toIso8601String(),
    });

    final result = await CloudSyncService(client: mockClient)
        .syncNow(account: testAccount, configOverride: testConfig);
    expect(result.success, isTrue);

    // Local account balance must strictly be ₹0.00.
    final localUpi = await AccountRepository().getAccountById('default_upi');
    expect(localUpi, isNotNull);
    expect(localUpi!.balance, 0.0);

    // Corrected ₹0.00 balance must be pushed to Supabase with updated_at newer than remote.
    expect(pushedAccounts, hasLength(1));
    expect(pushedAccounts.first['id'], 'default_upi');
    expect((pushedAccounts.first['balance'] as num).toDouble(), 0.0);
    final pushedUpdatedAt = DateTime.parse(
      pushedAccounts.first['updated_at'].toString(),
    ).toUtc();
    expect(pushedUpdatedAt.isAfter(remoteUpdatedAt), isTrue);
  });
}
