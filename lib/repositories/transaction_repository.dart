import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';
import 'package:mymoney/models/finance_transaction.dart';
import 'package:mymoney/repositories/account_repository.dart';
import 'package:mymoney/repositories/coins_repository.dart';

class TransactionRepository {
  final AppDatabase _appDatabase;

  TransactionRepository({AppDatabase? appDatabase})
    : _appDatabase = appDatabase ?? AppDatabase.instance;

  // ADD TRANSACTION
  Future<void> addTransaction(FinanceTransaction transaction) async {
    final db = await _appDatabase.database;

    await db.transaction((txn) async {
      await txn.insert('finance_transactions', transaction.toMap());
      if (transaction.isBillScanned &&
          transaction.billFingerprint != null &&
          transaction.billFingerprint!.isNotEmpty) {
        await CoinsRepository.awardForBillScanInTxn(
          txn,
          transactionId: transaction.id,
          fingerprint: transaction.billFingerprint!,
          merchant: transaction.title,
          contentHash: transaction.billContentHash,
        );
      }
      if (transaction.accountId != null) {
        await AccountRepository.recomputeAllAccountBalancesInDb(txn);
      }
    });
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
      final accountRows = await txn.query(
        'accounts',
        columns: ['id'],
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [accountId],
        limit: 1,
      );
      if (accountRows.isEmpty) {
        throw StateError('The linked account was not found.');
      }

      await txn.insert('finance_transactions', transaction.toMap());
      if (transaction.isBillScanned &&
          transaction.billFingerprint != null &&
          transaction.billFingerprint!.isNotEmpty) {
        await CoinsRepository.awardForBillScanInTxn(
          txn,
          transactionId: transaction.id,
          fingerprint: transaction.billFingerprint!,
          merchant: transaction.title,
          contentHash: transaction.billContentHash,
        );
      }
      await AccountRepository.recomputeAllAccountBalancesInDb(txn);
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
      if (old.accountId != null && old.accountId != transaction.accountId) {
        final oldAcct = await txn.query(
          'accounts',
          columns: ['id'],
          where: 'id = ? AND deleted_at IS NULL',
          whereArgs: [old.accountId],
          limit: 1,
        );
        if (oldAcct.isEmpty) {
          throw StateError('The original linked account was not found.');
        }
      }
      if (transaction.accountId != null) {
        final newAcct = await txn.query(
          'accounts',
          columns: ['id'],
          where: 'id = ? AND deleted_at IS NULL',
          whereArgs: [transaction.accountId],
          limit: 1,
        );
        if (newAcct.isEmpty) {
          throw StateError(
            old.accountId == transaction.accountId
                ? 'The linked account was not found.'
                : 'The new linked account was not found.',
          );
        }
      }

      final map = transaction.toMap()..remove('created_at');
      await txn.update(
        'finance_transactions',
        {...map, 'updated_at': now, 'sync_status': 'pending'},
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [transaction.id],
      );
      await AccountRepository.recomputeAllAccountBalancesInDb(txn);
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
      if (item.accountId != null) {
        final acct = await txn.query(
          'accounts',
          columns: ['id'],
          where: 'id = ? AND deleted_at IS NULL',
          whereArgs: [item.accountId],
          limit: 1,
        );
        if (acct.isEmpty) {
          throw StateError('The linked account was not found.');
        }
      }

      await txn.update(
        'finance_transactions',
        {'deleted_at': now, 'updated_at': now, 'sync_status': 'pending'},
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [id],
      );
      await CoinsRepository.deductForDeletedTransactionInTxn(txn, id);
      await AccountRepository.recomputeAllAccountBalancesInDb(txn);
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
      if (item.accountId != null) {
        final acct = await txn.query(
          'accounts',
          columns: ['id'],
          where: 'id = ? AND deleted_at IS NULL',
          whereArgs: [item.accountId],
          limit: 1,
        );
        if (acct.isEmpty) {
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
      await CoinsRepository.restoreForRestoredTransactionInTxn(txn, id);
      await AccountRepository.recomputeAllAccountBalancesInDb(txn);
    });
    CloudSyncService.instance.notifyLocalChange();
  }

  // BULK SOFT DELETE: move selected records to Trash and recompute balances atomically.
  Future<void> deleteTransactions(List<String> ids) async {
    if (ids.isEmpty) return;
    final db = await _appDatabase.database;
    final now = DateTime.now().toIso8601String();
    final uniqueIds = ids.toSet().toList();
    await db.transaction((txn) async {
      final verifiedAccounts = <String>{};
      final existingIds = <String>[];
      for (final id in uniqueIds) {
        final rows = await txn.query(
          'finance_transactions',
          where: 'id = ? AND deleted_at IS NULL',
          whereArgs: [id],
          limit: 1,
        );
        if (rows.isEmpty) continue;
        final item = FinanceTransaction.fromMap(rows.first);
        if (item.accountId != null && verifiedAccounts.add(item.accountId!)) {
          final acct = await txn.query(
            'accounts',
            columns: ['id'],
            where: 'id = ? AND deleted_at IS NULL',
            whereArgs: [item.accountId],
            limit: 1,
          );
          if (acct.isEmpty) {
            throw StateError('Linked account not found for ${item.title}.');
          }
        }
        existingIds.add(id);
      }
      if (existingIds.isEmpty) return;

      for (var i = 0; i < existingIds.length; i += 200) {
        final chunk = existingIds.sublist(
          i,
          (i + 200).clamp(0, existingIds.length),
        );
        final placeholders = List.filled(chunk.length, '?').join(',');
        await txn.update(
          'finance_transactions',
          {'deleted_at': now, 'updated_at': now, 'sync_status': 'pending'},
          where: 'id IN ($placeholders) AND deleted_at IS NULL',
          whereArgs: chunk,
        );
      }
      for (final id in existingIds) {
        await CoinsRepository.deductForDeletedTransactionInTxn(txn, id);
      }
      await AccountRepository.recomputeAllAccountBalancesInDb(txn);
    });
    CloudSyncService.instance.notifyLocalChange();
  }

  // BULK RESTORE: restore selected records and recompute balances atomically.
  Future<void> restoreTransactions(List<String> ids) async {
    if (ids.isEmpty) return;
    final db = await _appDatabase.database;
    final now = DateTime.now().toIso8601String();
    final uniqueIds = ids.toSet().toList();
    await db.transaction((txn) async {
      final verifiedAccounts = <String>{};
      final existingIds = <String>[];
      for (final id in uniqueIds) {
        final rows = await txn.query(
          'finance_transactions',
          where: 'id = ? AND deleted_at IS NOT NULL',
          whereArgs: [id],
          limit: 1,
        );
        if (rows.isEmpty) continue;
        final item = FinanceTransaction.fromMap(rows.first);
        if (item.accountId != null && verifiedAccounts.add(item.accountId!)) {
          final acct = await txn.query(
            'accounts',
            columns: ['id'],
            where: 'id = ? AND deleted_at IS NULL',
            whereArgs: [item.accountId],
            limit: 1,
          );
          if (acct.isEmpty) {
            throw StateError(
              'Restore the linked account first (${item.title}).',
            );
          }
        }
        existingIds.add(id);
      }
      if (existingIds.isEmpty) return;

      for (var i = 0; i < existingIds.length; i += 200) {
        final chunk = existingIds.sublist(
          i,
          (i + 200).clamp(0, existingIds.length),
        );
        final placeholders = List.filled(chunk.length, '?').join(',');
        await txn.update(
          'finance_transactions',
          {'deleted_at': null, 'updated_at': now, 'sync_status': 'pending'},
          where: 'id IN ($placeholders) AND deleted_at IS NOT NULL',
          whereArgs: chunk,
        );
      }
      for (final id in existingIds) {
        await CoinsRepository.restoreForRestoredTransactionInTxn(txn, id);
      }
      await AccountRepository.recomputeAllAccountBalancesInDb(txn);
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

    return db
        .transaction((txn) async {
          final touchedAccounts = <String>{};

          for (final tx in toInsert) {
            await txn.insert('finance_transactions', tx.toMap());
            touchedAccounts.add(tx.accountId!);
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
            if (old.accountId != null) {
              touchedAccounts.add(old.accountId!);
            }
            touchedAccounts.add(tx.accountId!);

            final map = tx.toMap()..remove('created_at');
            await txn.update(
              'finance_transactions',
              {...map, 'updated_at': now, 'sync_status': 'pending'},
              where: 'id = ? AND deleted_at IS NULL',
              whereArgs: [tx.id],
            );
          }

          for (final acctId in touchedAccounts) {
            final acct = await txn.query(
              'accounts',
              columns: ['id'],
              where: 'id = ? AND deleted_at IS NULL',
              whereArgs: [acctId],
              limit: 1,
            );
            if (acct.isEmpty) {
              throw StateError('Linked account ($acctId) was not found.');
            }
          }

          await AccountRepository.recomputeAllAccountBalancesInDb(txn);

          return (inserted: toInsert.length, replaced: toReplace.length);
        })
        .then((result) {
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
