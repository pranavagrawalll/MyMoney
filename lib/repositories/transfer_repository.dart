import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';
import 'package:mymoney/models/finance_transfer.dart';

class TransferRepository {
  static int _idCounter = 0;

  final AppDatabase _appDatabase;

  TransferRepository({AppDatabase? appDatabase})
    : _appDatabase = appDatabase ?? AppDatabase.instance;

  String newId() =>
      'trf_${DateTime.now().microsecondsSinceEpoch}_${_idCounter++}';

  void _validate(FinanceTransfer transfer) {
    if (transfer.fromAccountId.trim().isEmpty ||
        transfer.toAccountId.trim().isEmpty) {
      throw ArgumentError('Both source and destination accounts are required.');
    }
    if (transfer.fromAccountId == transfer.toAccountId) {
      throw ArgumentError(
        'Source and destination accounts must be different.',
      );
    }
    if (!transfer.amount.isFinite || transfer.amount <= 0) {
      throw ArgumentError('Transfer amount must be greater than zero.');
    }
  }

  Future<void> _applyTransferBalances(
    dynamic txn, {
    required String fromAccountId,
    required String toAccountId,
    required double amount,
    required String now,
  }) async {
    final debited = await txn.rawUpdate(
      '''
      UPDATE accounts
      SET balance = balance - ?, updated_at = ?
      WHERE id = ? AND deleted_at IS NULL
      ''',
      [amount, now, fromAccountId],
    );
    if (debited != 1) {
      throw StateError('The source account was not found or is in Trash.');
    }

    final credited = await txn.rawUpdate(
      '''
      UPDATE accounts
      SET balance = balance + ?, updated_at = ?
      WHERE id = ? AND deleted_at IS NULL
      ''',
      [amount, now, toAccountId],
    );
    if (credited != 1) {
      throw StateError(
        'The destination account was not found or is in Trash.',
      );
    }
  }

  /// Creates a transfer and updates both accounts atomically.
  /// Combined Total Balance across accounts remains unchanged.
  Future<void> addTransfer(FinanceTransfer transfer) async {
    _validate(transfer);
    final db = await _appDatabase.database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      await _applyTransferBalances(
        txn,
        fromAccountId: transfer.fromAccountId,
        toAccountId: transfer.toAccountId,
        amount: transfer.amount,
        now: now,
      );
      await txn.insert('transfers', transfer.toMap());
    });
    CloudSyncService.instance.notifyLocalChange();
  }

  Future<List<FinanceTransfer>> getTransfers() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'transfers',
      where: 'deleted_at IS NULL',
      orderBy: 'transfer_date DESC, created_at DESC',
    );
    return rows.map(FinanceTransfer.fromMap).toList();
  }

  Future<List<FinanceTransfer>> getDeletedTransfers() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'transfers',
      where: 'deleted_at IS NOT NULL',
      orderBy: 'deleted_at DESC, transfer_date DESC',
    );
    return rows.map(FinanceTransfer.fromMap).toList();
  }

  Future<FinanceTransfer?> getTransferById(String id) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'transfers',
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return FinanceTransfer.fromMap(rows.first);
  }

  /// Updates an existing transfer and reconciles both old and new accounts atomically.
  Future<void> updateTransfer(FinanceTransfer transfer) async {
    _validate(transfer);
    final db = await _appDatabase.database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      final rows = await txn.query(
        'transfers',
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [transfer.id],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw StateError('The transfer was not found or is in Trash.');
      }
      final old = FinanceTransfer.fromMap(rows.first);

      // Reverse old movement (credit old source, debit old destination).
      await _applyTransferBalances(
        txn,
        fromAccountId: old.toAccountId,
        toAccountId: old.fromAccountId,
        amount: old.amount,
        now: now,
      );

      // Apply new movement.
      await _applyTransferBalances(
        txn,
        fromAccountId: transfer.fromAccountId,
        toAccountId: transfer.toAccountId,
        amount: transfer.amount,
        now: now,
      );

      final map = transfer.toMap()..remove('created_at');
      await txn.update(
        'transfers',
        {...map, 'updated_at': now, 'sync_status': 'pending'},
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [transfer.id],
      );
    });
    CloudSyncService.instance.notifyLocalChange();
  }

  /// Soft deletes a transfer and reverses both account balances atomically.
  Future<void> deleteTransfer(String id) async {
    final db = await _appDatabase.database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      final rows = await txn.query(
        'transfers',
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) return;

      final item = FinanceTransfer.fromMap(rows.first);
      await _applyTransferBalances(
        txn,
        fromAccountId: item.toAccountId,
        toAccountId: item.fromAccountId,
        amount: item.amount,
        now: now,
      );

      await txn.update(
        'transfers',
        {'deleted_at': now, 'updated_at': now, 'sync_status': 'pending'},
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [id],
      );
    });
    CloudSyncService.instance.notifyLocalChange();
  }

  /// Restores a soft-deleted transfer and reapplies both account balances atomically.
  Future<void> restoreTransfer(String id) async {
    final db = await _appDatabase.database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      final rows = await txn.query(
        'transfers',
        where: 'id = ? AND deleted_at IS NOT NULL',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) return;

      final item = FinanceTransfer.fromMap(rows.first);
      await _applyTransferBalances(
        txn,
        fromAccountId: item.fromAccountId,
        toAccountId: item.toAccountId,
        amount: item.amount,
        now: now,
      );

      await txn.update(
        'transfers',
        {'deleted_at': null, 'updated_at': now, 'sync_status': 'pending'},
        where: 'id = ? AND deleted_at IS NOT NULL',
        whereArgs: [id],
      );
    });
    CloudSyncService.instance.notifyLocalChange();
  }

  /// Permanently removes a trashed transfer without modifying account balances.
  Future<void> permanentlyDeleteTransfer(String id) async {
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      await txn.delete(
        'sync_queue',
        where: 'entity_type = ? AND entity_id = ?',
        whereArgs: ['transfer', id],
      );
      await txn.delete(
        'transfers',
        where: 'id = ? AND deleted_at IS NOT NULL',
        whereArgs: [id],
      );
      await txn.insert('sync_queue', {
        'id': 'del_transfer_${id}_${DateTime.now().microsecondsSinceEpoch}',
        'entity_type': 'transfer',
        'entity_id': id,
        'operation': 'delete',
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'retry_count': 0,
      });
    });
    CloudSyncService.instance.notifyLocalChange();
  }
}
