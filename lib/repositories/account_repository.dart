import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';
import 'package:mymoney/models/finance_account.dart';

class AccountRepository {
  final AppDatabase _appDatabase;

  AccountRepository({AppDatabase? appDatabase})
    : _appDatabase = appDatabase ?? AppDatabase.instance;

  // CREATE ACCOUNT
  Future<void> addAccount(FinanceAccount account) async {
    final db = await _appDatabase.database;

    await db.insert('accounts', account.toMap());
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
