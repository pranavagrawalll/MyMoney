import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class AccountRepository {
  static const String openingBalanceSettingPrefix = 'opening_balance:';
  static const Set<String> starterAccountIds = {
    'default_cash',
    'default_card',
    'default_upi',
  };
  static const String _balanceReconcileV2Key = 'balance_reconcile_v2_done';

  final AppDatabase _appDatabase;

  AccountRepository({AppDatabase? appDatabase})
    : _appDatabase = appDatabase ?? AppDatabase.instance;

  static double roundCurrency(double value) {
    final rounded = (value * 100).roundToDouble() / 100;
    return rounded.abs() < 0.005 ? 0.0 : rounded;
  }

  /// Deterministically recomputes every active account's balance strictly from
  /// its persisted opening balance and non-deleted ledger entries:
  /// `openingBalance + income - expenses - investmentBuys + investmentSells + transfersIn - transfersOut`.
  ///
  /// Returns `true` if any account balance changed.
  Future<bool> recomputeAllAccountBalances({
    bool onlyTouchUpdatedAtIfChanged = true,
  }) async {
    final db = await _appDatabase.database;
    return db.transaction(
      (txn) => recomputeAllAccountBalancesInDb(
        txn,
        onlyTouchUpdatedAtIfChanged: onlyTouchUpdatedAtIfChanged,
      ),
    );
  }

  /// Transaction-safe version of [recomputeAllAccountBalances] so repositories
  /// can reconcile balances inside the same atomic SQLite transaction as the
  /// ledger mutation.
  static Future<bool> recomputeAllAccountBalancesInDb(
    DatabaseExecutor db, {
    bool onlyTouchUpdatedAtIfChanged = true,
  }) async {
    final accounts = await db.query(
      'accounts',
      columns: ['id', 'balance'],
      where: 'deleted_at IS NULL',
    );
    if (accounts.isEmpty) return false;

    // One-time cleanup for any poisoned implicit opening_balance keys saved
    // for starter accounts by an earlier sync build.
    final v2DoneRows = await db.query(
      'app_settings',
      columns: ['setting_value'],
      where: 'setting_key = ?',
      whereArgs: [_balanceReconcileV2Key],
      limit: 1,
    );
    if (v2DoneRows.isEmpty) {
      for (final starterId in starterAccountIds) {
        await db.delete(
          'app_settings',
          where: 'setting_key = ?',
          whereArgs: ['$openingBalanceSettingPrefix$starterId'],
        );
      }
      await db.insert(
        'app_settings',
        {
          'setting_key': _balanceReconcileV2Key,
          'setting_value': '1',
          'updated_at': DateTime.now().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    final openingRows = await db.query(
      'app_settings',
      columns: ['setting_key', 'setting_value'],
      where: 'setting_key LIKE ?',
      whereArgs: ['$openingBalanceSettingPrefix%'],
    );
    final openingBalances = <String, double>{};
    for (final row in openingRows) {
      final key = row['setting_key']?.toString() ?? '';
      if (!key.startsWith(openingBalanceSettingPrefix)) continue;
      final accountId = key.substring(openingBalanceSettingPrefix.length);
      final parsed = double.tryParse(row['setting_value']?.toString() ?? '');
      if (accountId.isNotEmpty && parsed != null && parsed.isFinite) {
        openingBalances[accountId] = parsed;
      }
    }

    final txNetByAccount = <String, double>{};
    final txRows = await db.rawQuery('''
      SELECT account_id,
             COALESCE(SUM(CASE WHEN is_income = 1 THEN amount ELSE -amount END), 0) AS net
      FROM finance_transactions
      WHERE deleted_at IS NULL AND account_id IS NOT NULL
      GROUP BY account_id
    ''');
    for (final row in txRows) {
      final accountId = row['account_id']?.toString();
      if (accountId == null || accountId.isEmpty) continue;
      txNetByAccount[accountId] = (row['net'] as num?)?.toDouble() ?? 0.0;
    }

    final invNetByAccount = <String, double>{};
    final invRows = await db.rawQuery('''
      SELECT account_id,
             COALESCE(
               SUM(
                 CASE
                   WHEN UPPER(transaction_type) = 'SELL' THEN total_amount
                   WHEN UPPER(transaction_type) = 'BUY' THEN -total_amount
                   ELSE 0
                 END
               ),
               0
             ) AS net
      FROM investment_transactions
      WHERE deleted_at IS NULL AND account_id IS NOT NULL
      GROUP BY account_id
    ''');
    for (final row in invRows) {
      final accountId = row['account_id']?.toString();
      if (accountId == null || accountId.isEmpty) continue;
      invNetByAccount[accountId] = (row['net'] as num?)?.toDouble() ?? 0.0;
    }

    final transferInByAccount = <String, double>{};
    final trfInRows = await db.rawQuery('''
      SELECT to_account_id AS account_id, COALESCE(SUM(amount), 0) AS total
      FROM transfers
      WHERE deleted_at IS NULL
      GROUP BY to_account_id
    ''');
    for (final row in trfInRows) {
      final accountId = row['account_id']?.toString();
      if (accountId == null || accountId.isEmpty) continue;
      transferInByAccount[accountId] = (row['total'] as num?)?.toDouble() ?? 0.0;
    }

    final transferOutByAccount = <String, double>{};
    final trfOutRows = await db.rawQuery('''
      SELECT from_account_id AS account_id, COALESCE(SUM(amount), 0) AS total
      FROM transfers
      WHERE deleted_at IS NULL
      GROUP BY from_account_id
    ''');
    for (final row in trfOutRows) {
      final accountId = row['account_id']?.toString();
      if (accountId == null || accountId.isEmpty) continue;
      transferOutByAccount[accountId] =
          (row['total'] as num?)?.toDouble() ?? 0.0;
    }

    // Lending / Borrowing liquid balance impact (only for entries linked to an account).
    final lendingNetByAccount = <String, double>{};
    try {
      final lendRows = await db.rawQuery('''
        SELECT account_id,
               COALESCE(SUM(CASE WHEN UPPER(direction) = 'BORROWED' THEN principal_amount ELSE -principal_amount END), 0) AS net
        FROM lending_entries
        WHERE deleted_at IS NULL AND account_id IS NOT NULL
        GROUP BY account_id
      ''');
      for (final row in lendRows) {
        final accountId = row['account_id']?.toString();
        if (accountId == null || accountId.isEmpty) continue;
        lendingNetByAccount[accountId] =
            (lendingNetByAccount[accountId] ?? 0.0) +
            ((row['net'] as num?)?.toDouble() ?? 0.0);
      }

      final repRows = await db.rawQuery('''
        SELECT r.account_id AS account_id,
               COALESCE(SUM(CASE WHEN UPPER(e.direction) = 'LENT' THEN r.amount ELSE -r.amount END), 0) AS net
        FROM lending_repayments r
        INNER JOIN lending_entries e ON e.id = r.lending_id
        WHERE e.deleted_at IS NULL AND r.account_id IS NOT NULL
        GROUP BY r.account_id
      ''');
      for (final row in repRows) {
        final accountId = row['account_id']?.toString();
        if (accountId == null || accountId.isEmpty) continue;
        lendingNetByAccount[accountId] =
            (lendingNetByAccount[accountId] ?? 0.0) +
            ((row['net'] as num?)?.toDouble() ?? 0.0);
      }
    } catch (_) {
      // Pre-v17 databases without account_id column remain untouched.
    }

    // Safekeeping liquid balance impact (only for open entries linked to an account;
    // returned entries net to 0 on the linked account).
    final safekeepingNetByAccount = <String, double>{};
    try {
      final skRows = await db.rawQuery('''
        SELECT account_id,
               COALESCE(SUM(CASE WHEN LOWER(direction) = 'taken' THEN amount ELSE -amount END), 0) AS net
        FROM safekeeping_entries
        WHERE deleted_at IS NULL AND status = 'open' AND account_id IS NOT NULL
        GROUP BY account_id
      ''');
      for (final row in skRows) {
        final accountId = row['account_id']?.toString();
        if (accountId == null || accountId.isEmpty) continue;
        safekeepingNetByAccount[accountId] =
            (row['net'] as num?)?.toDouble() ?? 0.0;
      }
    } catch (_) {
      // Pre-v17 databases without account_id column remain untouched.
    }

    final now = DateTime.now().toIso8601String();
    var anyChanged = false;
    for (final row in accounts) {
      final id = row['id']?.toString();
      if (id == null || id.isEmpty) continue;

      final opening = openingBalances[id] ?? 0.0;
      final expected = roundCurrency(
        opening +
            (txNetByAccount[id] ?? 0.0) +
            (invNetByAccount[id] ?? 0.0) +
            (transferInByAccount[id] ?? 0.0) -
            (transferOutByAccount[id] ?? 0.0) +
            (lendingNetByAccount[id] ?? 0.0) +
            (safekeepingNetByAccount[id] ?? 0.0),
      );
      final current = (row['balance'] as num?)?.toDouble() ?? 0.0;
      final changed =
          (expected - current).abs() > 0.001 ||
          (expected == 0.0 && current.isNegative);

      if (changed) {
        await db.update(
          'accounts',
          {'balance': expected, 'updated_at': now},
          where: 'id = ?',
          whereArgs: [id],
        );
        anyChanged = true;
      } else if (!onlyTouchUpdatedAtIfChanged) {
        await db.update(
          'accounts',
          {'balance': expected},
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    }

    return anyChanged;
  }

  /// Clears any implicit stale opening balance on starter accounts, recomputes
  /// every active account strictly from its non-deleted ledger, and notifies
  /// cloud sync so corrected balances propagate to Supabase immediately.
  Future<bool> resetImplicitOpeningBalancesAndRecompute() async {
    final db = await _appDatabase.database;
    final changed = await db.transaction((txn) async {
      for (final starterId in starterAccountIds) {
        await txn.delete(
          'app_settings',
          where: 'setting_key = ?',
          whereArgs: ['$openingBalanceSettingPrefix$starterId'],
        );
      }
      await txn.insert(
        'app_settings',
        {
          'setting_key': _balanceReconcileV2Key,
          'setting_value': '1',
          'updated_at': DateTime.now().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return recomputeAllAccountBalancesInDb(
        txn,
        onlyTouchUpdatedAtIfChanged: true,
      );
    });
    CloudSyncService.instance.notifyLocalChange();
    return changed;
  }

  // CREATE ACCOUNT
  Future<void> addAccount(FinanceAccount account) async {
    final db = await _appDatabase.database;
    final now = DateTime.now().toIso8601String();
    final opening = roundCurrency(
      account.balance.isFinite ? account.balance : 0.0,
    );

    await db.transaction((txn) async {
      await txn.insert('accounts', account.toMap());
      await txn.insert(
        'app_settings',
        {
          'setting_key': '$openingBalanceSettingPrefix${account.id}',
          'setting_value': opening.toString(),
          'updated_at': now,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
    CloudSyncService.instance.notifyLocalChange();
  }

  // GET ALL ACTIVE ACCOUNTS
  Future<List<FinanceAccount>> getAccounts() async {
    final db = await _appDatabase.database;

    final result = await db.query(
      'accounts',
      where: 'deleted_at IS NULL',
      orderBy: 'created_at ASC',
    );

    return result.map((row) => FinanceAccount.fromMap(row)).toList();
  }

  // GET ACCOUNT BY ID
  Future<FinanceAccount?> getAccountById(String id) async {
    final db = await _appDatabase.database;

    final result = await db.query(
      'accounts',
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [id],
      limit: 1,
    );

    if (result.isEmpty) return null;

    return FinanceAccount.fromMap(result.first);
  }

  // UPDATE ACCOUNT
  Future<void> updateAccount(FinanceAccount account) async {
    final db = await _appDatabase.database;

    final map = account.toMap();
    map.remove('created_at');

    await db.update(
      'accounts',
      {...map, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [account.id],
    );
    CloudSyncService.instance.notifyLocalChange();
  }

  // SOFT DELETE ACCOUNT
  Future<void> deleteAccount(String id) async {
    final db = await _appDatabase.database;
    final now = DateTime.now().toIso8601String();

    await db.update(
      'accounts',
      {'deleted_at': now, 'updated_at': now},
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [id],
    );
    CloudSyncService.instance.notifyLocalChange();
  }

  // RESTORE ACCOUNT
  Future<void> restoreAccount(String id) async {
    final db = await _appDatabase.database;

    await db.update(
      'accounts',
      {'deleted_at': null, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ? AND deleted_at IS NOT NULL',
      whereArgs: [id],
    );
    CloudSyncService.instance.notifyLocalChange();
  }

  // PERMANENTLY DELETE ACCOUNT
  Future<void> permanentlyDeleteAccount(String id) async {
    final db = await _appDatabase.database;

    await db.transaction((txn) async {
      // Prevent deletion if account has transaction history.
      final transactions = await txn.query(
        'finance_transactions',
        columns: ['id'],
        where: 'account_id = ?',
        whereArgs: [id],
        limit: 1,
      );

      if (transactions.isNotEmpty) {
        throw StateError(
          'Account has transaction history. '
          'Remove or reassign its transactions first.',
        );
      }

      // Prevent deletion if account is linked to transfers.
      final transfers = await txn.query(
        'transfers',
        columns: ['id'],
        where: 'from_account_id = ? OR to_account_id = ?',
        whereArgs: [id, id],
        limit: 1,
      );

      if (transfers.isNotEmpty) {
        throw StateError(
          'Account has transfer history. '
          'Remove or reassign its transfers first.',
        );
      }

      // Prevent deletion if account is linked to investment ledger entries.
      final investments = await txn.query(
        'investment_transactions',
        columns: ['id'],
        where: 'account_id = ?',
        whereArgs: [id],
        limit: 1,
      );

      if (investments.isNotEmpty) {
        throw StateError(
          'Account has investment history. '
          'Remove or reassign its investment records first.',
        );
      }

      await txn.delete(
        'accounts',
        where: 'id = ? AND deleted_at IS NOT NULL',
        whereArgs: [id],
      );
      await txn.delete(
        'app_settings',
        where: 'setting_key = ?',
        whereArgs: ['$openingBalanceSettingPrefix$id'],
      );
      await txn.insert('sync_queue', {
        'id': 'del_account_${id}_${DateTime.now().microsecondsSinceEpoch}',
        'entity_type': 'account',
        'entity_id': id,
        'operation': 'delete',
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'retry_count': 0,
      });
    });
    CloudSyncService.instance.notifyLocalChange();
  }

  // GET DELETED ACCOUNTS
  Future<List<FinanceAccount>> getDeletedAccounts() async {
    final db = await _appDatabase.database;

    final result = await db.query(
      'accounts',
      where: 'deleted_at IS NOT NULL',
      orderBy: 'deleted_at DESC',
    );

    return result.map((row) => FinanceAccount.fromMap(row)).toList();
  }
}
