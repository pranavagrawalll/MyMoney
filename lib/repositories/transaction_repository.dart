import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';
import 'package:mymoney/models/finance_transaction.dart';

class TransactionRepository {
  final AppDatabase _appDatabase;

  TransactionRepository({AppDatabase? appDatabase})
    : _appDatabase = appDatabase ?? AppDatabase.instance;

  // ADD TRANSACTION
  Future<void> addTransaction(FinanceTransaction transaction) async {
    final db = await _appDatabase.database;

    await db.insert('finance_transactions', transaction.toMap());
    CloudSyncService.instance.notifyLocalChange();
  }

  // ADD A TRANSACTION AND UPDATE ITS ACCOUNT BALANCE ATOMICALLY.
  // Both database changes succeed together or are rolled back together.
  Future<void> addTransactionWithBalance(
    FinanceTransaction transaction,
    double updatedBalance,
  ) async {
    final db = await _appDatabase.database;
    final accountId = transaction.accountId;
    if (accountId == null) {
      throw ArgumentError('A transaction must be linked to an account.');
    }

    await db.transaction((txn) async {
      await txn.insert('finance_transactions', transaction.toMap());

      final updatedRows = await txn.update(
        'accounts',
        {
          'balance': updatedBalance,
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [accountId],
      );

      if (updatedRows != 1) {
        throw StateError('The linked account was not found.');
      }
    });
    CloudSyncService.instance.notifyLocalChange();
  }

  // GET ALL ACTIVE TRANSACTIONS
  Future<List<FinanceTransaction>> getTransactions() async {
    final db = await _appDatabase.database;

    final result = await db.query(
      'finance_transactions',
      where: 'deleted_at IS NULL',
      orderBy: 'transaction_date DESC',
    );

    return result.map((row) => FinanceTransaction.fromMap(row)).toList();
  }

  // GET ACTIVE EMERGENCY TRANSACTIONS ONLY.
  Future<List<FinanceTransaction>> getEmergencyTransactions() async {
    final db = await _appDatabase.database;

    final result = await db.query(
      'finance_transactions',
      where: 'deleted_at IS NULL AND is_emergency = ?',
      whereArgs: [1],
      orderBy: 'transaction_date DESC',
    );

    return result.map((row) => FinanceTransaction.fromMap(row)).toList();
  }

  // GET TRANSACTION BY ID
  Future<FinanceTransaction?> getTransactionById(String id) async {
    final db = await _appDatabase.database;

    final result = await db.query(
      'finance_transactions',
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [id],
      limit: 1,
    );

    if (result.isEmpty) return null;

    return FinanceTransaction.fromMap(result.first);
  }

  // UPDATE TRANSACTION AND RECONCILE ACCOUNT BALANCES ATOMICALLY.
  // This also supports changing the payment account during an edit.
  Future<void> updateTransaction(FinanceTransaction transaction) async {
    final db = await _appDatabase.database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      final rows = await txn.query(
        'finance_transactions',
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [transaction.id],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw StateError('The transaction was not found or is in Trash.');
      }

      final old = FinanceTransaction.fromMap(rows.first);
      final oldEffect = old.isIncome ? old.amount : -old.amount;
      final newEffect = transaction.isIncome
          ? transaction.amount
          : -transaction.amount;

      if (old.accountId == transaction.accountId) {
        if (transaction.accountId != null) {
          final changed = await txn.rawUpdate(
            '''
            UPDATE accounts
            SET balance = balance + ?, updated_at = ?
            WHERE id = ? AND deleted_at IS NULL
            ''',
            [newEffect - oldEffect, now, transaction.accountId],
          );
          if (changed != 1) {
            throw StateError('The linked account was not found.');
          }
        }
      } else {
        if (old.accountId != null) {
          final reversed = await txn.rawUpdate(
            '''
            UPDATE accounts
            SET balance = balance - ?, updated_at = ?
            WHERE id = ? AND deleted_at IS NULL
            ''',
            [oldEffect, now, old.accountId],
          );
          if (reversed != 1) {
            throw StateError('The original linked account was not found.');
          }
        }
        if (transaction.accountId != null) {
          final applied = await txn.rawUpdate(
            '''
            UPDATE accounts
            SET balance = balance + ?, updated_at = ?
            WHERE id = ? AND deleted_at IS NULL
            ''',
            [newEffect, now, transaction.accountId],
          );
          if (applied != 1) {
            throw StateError('The new linked account was not found.');
          }
        }
      }

      final map = transaction.toMap()..remove('created_at');
      await txn.update(
        'finance_transactions',
        {...map, 'updated_at': now, 'sync_status': 'pending'},
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [transaction.id],
      );
    });
    CloudSyncService.instance.notifyLocalChange();
  }

  // SOFT DELETE: MOVE TO TRASH AND REVERSE ITS ACCOUNT EFFECT ATOMICALLY.
  Future<void> deleteTransaction(String id) async {
    final db = await _appDatabase.database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      final rows = await txn.query(
        'finance_transactions',
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) return;

      final item = FinanceTransaction.fromMap(rows.first);
      final effect = item.isIncome ? item.amount : -item.amount;

      if (item.accountId != null) {
        final changed = await txn.rawUpdate(
          '''
          UPDATE accounts
          SET balance = balance - ?, updated_at = ?
          WHERE id = ? AND deleted_at IS NULL
          ''',
          [effect, now, item.accountId],
        );
        if (changed != 1) {
          throw StateError('The linked account was not found.');
        }
      }

      await txn.update(
        'finance_transactions',
        {'deleted_at': now, 'updated_at': now, 'sync_status': 'pending'},
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [id],
      );
    });
    CloudSyncService.instance.notifyLocalChange();
  }

  // GET DELETED TRANSACTIONS (TRASH)
  Future<List<FinanceTransaction>> getDeletedTransactions() async {
    final db = await _appDatabase.database;

    final result = await db.query(
      'finance_transactions',
      where: 'deleted_at IS NOT NULL',
      orderBy: 'deleted_at DESC',
    );

    return result.map((row) => FinanceTransaction.fromMap(row)).toList();
  }

  // RESTORE TRANSACTION AND REAPPLY ITS ACCOUNT EFFECT ATOMICALLY.
  Future<void> restoreTransaction(String id) async {
    final db = await _appDatabase.database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      final rows = await txn.query(
        'finance_transactions',
        where: 'id = ? AND deleted_at IS NOT NULL',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) return;

      final item = FinanceTransaction.fromMap(rows.first);
      final effect = item.isIncome ? item.amount : -item.amount;

      if (item.accountId != null) {
        final changed = await txn.rawUpdate(
          '''
          UPDATE accounts
          SET balance = balance + ?, updated_at = ?
          WHERE id = ? AND deleted_at IS NULL
          ''',
          [effect, now, item.accountId],
        );
        if (changed != 1) {
          throw StateError(
            'The linked account was not found; restore the account first.',
          );
        }
      }

      await txn.update(
        'finance_transactions',
        {'deleted_at': null, 'updated_at': now, 'sync_status': 'pending'},
        where: 'id = ? AND deleted_at IS NOT NULL',
        whereArgs: [id],
      );
    });
    CloudSyncService.instance.notifyLocalChange();
  }

  // BULK SOFT DELETE: reverse account effects and move selected records to Trash atomically.
  Future<void> deleteTransactions(List<String> ids) async {
    if (ids.isEmpty) return;
    final db = await _appDatabase.database;
    final now = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      for (final id in ids.toSet()) {
        final rows = await txn.query(
          'finance_transactions',
          where: 'id = ? AND deleted_at IS NULL',
          whereArgs: [id],
          limit: 1,
        );
        if (rows.isEmpty) continue;
        final item = FinanceTransaction.fromMap(rows.first);
        final effect = item.isIncome ? item.amount : -item.amount;
        if (item.accountId != null) {
          final changed = await txn.rawUpdate(
            'UPDATE accounts SET balance = balance - ?, updated_at = ? WHERE id = ? AND deleted_at IS NULL',
            [effect, now, item.accountId],
          );
          if (changed != 1) {
            throw StateError('Linked account not found for ${item.title}.');
          }
        }
        await txn.update(
          'finance_transactions',
          {'deleted_at': now, 'updated_at': now, 'sync_status': 'pending'},
          where: 'id = ? AND deleted_at IS NULL',
          whereArgs: [id],
        );
      }
    });
    CloudSyncService.instance.notifyLocalChange();
  }

  // BULK RESTORE: reapply each selected transaction's account effect atomically.
  Future<void> restoreTransactions(List<String> ids) async {
    if (ids.isEmpty) return;
    final db = await _appDatabase.database;
    final now = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      for (final id in ids.toSet()) {
        final rows = await txn.query(
          'finance_transactions',
          where: 'id = ? AND deleted_at IS NOT NULL',
          whereArgs: [id],
          limit: 1,
        );
        if (rows.isEmpty) continue;
        final item = FinanceTransaction.fromMap(rows.first);
        final effect = item.isIncome ? item.amount : -item.amount;
        if (item.accountId != null) {
          final changed = await txn.rawUpdate(
            'UPDATE accounts SET balance = balance + ?, updated_at = ? WHERE id = ? AND deleted_at IS NULL',
            [effect, now, item.accountId],
          );
          if (changed != 1) {
            throw StateError(
              'Restore the linked account first (${item.title}).',
            );
          }
        }
        await txn.update(
          'finance_transactions',
          {'deleted_at': null, 'updated_at': now, 'sync_status': 'pending'},
          where: 'id = ? AND deleted_at IS NOT NULL',
          whereArgs: [id],
        );
      }
    });
    CloudSyncService.instance.notifyLocalChange();
  }

  // BULK PERMANENT DELETE: only removes records already in Trash.
  Future<void> permanentlyDeleteTransactions(List<String> ids) async {
    if (ids.isEmpty) return;
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      for (final id in ids.toSet()) {
        await txn.delete(
          'sync_queue',
          where: 'entity_type = ? AND entity_id = ?',
          whereArgs: ['transaction', id],
        );
        await txn.delete(
          'finance_transactions',
          where: 'id = ? AND deleted_at IS NOT NULL',
          whereArgs: [id],
        );
        await txn.insert('sync_queue', {
          'id': 'del_tx_${id}_${DateTime.now().microsecondsSinceEpoch}',
          'entity_type': 'transaction',
          'entity_id': id,
          'operation': 'delete',
          'created_at': DateTime.now().toUtc().toIso8601String(),
          'retry_count': 0,
        });
      }
    });
    CloudSyncService.instance.notifyLocalChange();
  }

  // ATOMIC BANK STATEMENT BATCH IMPORT: inserts new rows, replaces resolved
  // duplicates, and reconciles every linked account balance in one SQLite txn.
  Future<({int inserted, int replaced})> importStatementBatch({
    required List<FinanceTransaction> toInsert,
    List<FinanceTransaction> toReplace = const [],
  }) async {
    if (toInsert.isEmpty && toReplace.isEmpty) {
      return (inserted: 0, replaced: 0);
    }

    for (final tx in [...toInsert, ...toReplace]) {
      if (tx.accountId == null || tx.accountId!.isEmpty) {
        throw ArgumentError(
          'Every imported transaction must be linked to an account.',
        );
      }
      if (tx.amount <= 0) {
        throw ArgumentError(
          'Transaction amount must be positive for "${tx.title}".',
        );
      }
    }

    final db = await _appDatabase.database;
    final now = DateTime.now().toIso8601String();

    return db.transaction((txn) async {
      final accountDeltas = <String, double>{};
      final touchedAccounts = <String>{};

      for (final tx in toInsert) {
        await txn.insert('finance_transactions', tx.toMap());
        final effect = tx.isIncome ? tx.amount : -tx.amount;
        final acctId = tx.accountId!;
        touchedAccounts.add(acctId);
        accountDeltas.update(acctId, (v) => v + effect, ifAbsent: () => effect);
      }

      for (final tx in toReplace) {
        final rows = await txn.query(
          'finance_transactions',
          where: 'id = ? AND deleted_at IS NULL',
          whereArgs: [tx.id],
          limit: 1,
        );
        if (rows.isEmpty) {
          throw StateError(
            'Duplicate target "${tx.title}" was not found in active records.',
          );
        }
        final old = FinanceTransaction.fromMap(rows.first);
        final oldEffect = old.isIncome ? old.amount : -old.amount;
        final newEffect = tx.isIncome ? tx.amount : -tx.amount;

        if (old.accountId != null) {
          touchedAccounts.add(old.accountId!);
          accountDeltas.update(
            old.accountId!,
            (v) => v - oldEffect,
            ifAbsent: () => -oldEffect,
          );
        }

        final newAcctId = tx.accountId!;
        touchedAccounts.add(newAcctId);
        accountDeltas.update(
          newAcctId,
          (v) => v + newEffect,
          ifAbsent: () => newEffect,
        );

        final map = tx.toMap()..remove('created_at');
        await txn.update(
          'finance_transactions',
          {...map, 'updated_at': now, 'sync_status': 'pending'},
          where: 'id = ? AND deleted_at IS NULL',
          whereArgs: [tx.id],
        );
      }

      for (final acctId in touchedAccounts) {
        final delta = accountDeltas[acctId] ?? 0.0;
        final changed = await txn.rawUpdate(
          '''
          UPDATE accounts
          SET balance = balance + ?, updated_at = ?
          WHERE id = ? AND deleted_at IS NULL
          ''',
          [delta, now, acctId],
        );
        if (changed != 1) {
          throw StateError('Linked account ($acctId) was not found.');
        }
      }

      return (inserted: toInsert.length, replaced: toReplace.length);
    }).then((result) {
      CloudSyncService.instance.notifyLocalChange();
      return result;
    });
  }

  // PERMANENTLY DELETE TRANSACTION
  // This operation cannot be undone.
  Future<void> permanentlyDeleteTransaction(String id) async {
    final db = await _appDatabase.database;

    await db.transaction((txn) async {
      // Remove any pending sync operations for this record.
      await txn.delete(
        'sync_queue',
        where: 'entity_type = ? AND entity_id = ?',
        whereArgs: ['transaction', id],
      );

      // Permanently remove the transaction.
      await txn.delete(
        'finance_transactions',
        where: 'id = ? AND deleted_at IS NOT NULL',
        whereArgs: [id],
      );
      await txn.insert('sync_queue', {
        'id': 'del_tx_${id}_${DateTime.now().microsecondsSinceEpoch}',
        'entity_type': 'transaction',
        'entity_id': id,
        'operation': 'delete',
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'retry_count': 0,
      });
    });
    CloudSyncService.instance.notifyLocalChange();
  }
}
