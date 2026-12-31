import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';
import 'package:mymoney/models/lending_entry.dart';
import 'package:mymoney/repositories/account_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class LendingRepository {
  final AppDatabase _appDatabase;

  LendingRepository({AppDatabase? appDatabase})
    : _appDatabase = appDatabase ?? AppDatabase.instance;

  Future<List<LendingEntry>> getEntries({bool includeSettled = true}) async {
    final db = await _appDatabase.database;
    final where = includeSettled
        ? 'deleted_at IS NULL'
        : "deleted_at IS NULL AND status = 'active'";
    final rows = await db.query(
      'lending_entries',
      where: where,
      orderBy:
          "status ASC, COALESCE(due_date, '9999-12-31') ASC, start_date DESC",
    );
    if (rows.isEmpty) return const [];

    final repRows = await db.query(
      'lending_repayments',
      orderBy: 'repayment_date DESC',
    );
    final repByLending = <String, List<LendingRepayment>>{};
    for (final r in repRows) {
      final rep = LendingRepayment.fromMap(r);
      repByLending.putIfAbsent(rep.lendingId, () => []).add(rep);
    }

    return rows
        .map(
          (row) => LendingEntry.fromMap(
            row,
            repayments: repByLending[row['id'] as String] ?? const [],
          ),
        )
        .toList();
  }

  void _validateEntry(LendingEntry entry) {
    if (entry.counterparty.trim().isEmpty) {
      throw ArgumentError("Enter the person's name.");
    }
    if (!entry.principalAmount.isFinite || entry.principalAmount <= 0) {
      throw ArgumentError('Principal amount must be greater than zero.');
    }
    if (!entry.interestRate.isFinite || entry.interestRate < 0) {
      throw ArgumentError('Interest rate cannot be negative.');
    }
  }

  Future<void> addEntry(LendingEntry entry) async {
    _validateEntry(entry);
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      await txn.insert(
        'lending_entries',
        entry.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      if (entry.accountId != null) {
        await AccountRepository.recomputeAllAccountBalancesInDb(txn);
      }
    });
    CloudSyncService.instance.notifyLocalChange();
  }

  Future<void> updateEntry(LendingEntry entry) async {
    _validateEntry(entry);
    final db = await _appDatabase.database;
    final map = entry.toMap()..remove('created_at');
    await db.transaction((txn) async {
      await txn.update(
        'lending_entries',
        map,
        where: 'id = ?',
        whereArgs: [entry.id],
      );
      await AccountRepository.recomputeAllAccountBalancesInDb(txn);
    });
    CloudSyncService.instance.notifyLocalChange();
  }

  Future<void> addRepayment(LendingRepayment repayment) async {
    if (!repayment.amount.isFinite || repayment.amount <= 0) {
      throw ArgumentError('Repayment amount must be greater than zero.');
    }
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      final entryRows = await txn.query(
        'lending_entries',
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [repayment.lendingId],
        limit: 1,
      );
      final effectiveAccountId =
          repayment.accountId ??
          (entryRows.isNotEmpty
              ? entryRows.first['account_id'] as String?
              : null);
      final effectiveRepayment = repayment.accountId == null &&
              effectiveAccountId != null
          ? LendingRepayment(
              id: repayment.id,
              lendingId: repayment.lendingId,
              amount: repayment.amount,
              repaymentDate: repayment.repaymentDate,
              notes: repayment.notes,
              accountId: effectiveAccountId,
            )
          : repayment;

      await txn.insert('lending_repayments', effectiveRepayment.toMap());
      if (entryRows.isEmpty) return;
      final repRows = await txn.query(
        'lending_repayments',
        where: 'lending_id = ?',
        whereArgs: [repayment.lendingId],
      );
      final reps = repRows.map(LendingRepayment.fromMap).toList();
      final entry = LendingEntry.fromMap(entryRows.first, repayments: reps);
      if (entry.remainingBalance() <= 0.01) {
        await txn.update(
          'lending_entries',
          {'status': 'settled', 'updated_at': DateTime.now().toIso8601String()},
          where: 'id = ?',
          whereArgs: [entry.id],
        );
      }
      if (effectiveAccountId != null) {
        await AccountRepository.recomputeAllAccountBalancesInDb(txn);
      }
    });
    CloudSyncService.instance.notifyLocalChange();
  }

  /// Explicitly marks a lent entry as Received/Settled ("mil gaya") or a
  /// borrowed entry as Repaid/Returned ("lautaa diya"), recording the remaining
  /// balance against [accountId] (or the entry's linked account) atomically.
  Future<void> settleEntry(
    String id, {
    String? accountId,
    String? notes,
  }) async {
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      final entryRows = await txn.query(
        'lending_entries',
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [id],
        limit: 1,
      );
      if (entryRows.isEmpty) return;
      final repRows = await txn.query(
        'lending_repayments',
        where: 'lending_id = ?',
        whereArgs: [id],
      );
      final entry = LendingEntry.fromMap(
        entryRows.first,
        repayments: repRows.map(LendingRepayment.fromMap).toList(),
      );
      final remaining = entry.remainingBalance();
      final effectiveAccountId = accountId ?? entry.accountId;
      if (remaining > 0.01 && !entry.isSettled) {
        final label = entry.direction == LendingDirection.lent
            ? 'Received / Settled (Mil gaya)'
            : 'Repaid / Returned (Lautaa diya)';
        await txn.insert('lending_repayments', {
          'id': 'rep_settle_${DateTime.now().microsecondsSinceEpoch}',
          'lending_id': id,
          'amount': remaining,
          'repayment_date': DateTime.now().toIso8601String(),
          'notes': (notes != null && notes.trim().isNotEmpty)
              ? notes.trim()
              : label,
          'account_id': effectiveAccountId,
          'created_at': DateTime.now().toIso8601String(),
        });
      }
      await txn.update(
        'lending_entries',
        {'status': 'settled', 'updated_at': DateTime.now().toIso8601String()},
        where: 'id = ?',
        whereArgs: [id],
      );
      if (effectiveAccountId != null) {
        await AccountRepository.recomputeAllAccountBalancesInDb(txn);
      }
    });
    CloudSyncService.instance.notifyLocalChange();
  }

  Future<void> markSettled(String id, {bool settled = true}) async {
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      await txn.update(
        'lending_entries',
        {
          'status': settled ? 'settled' : 'active',
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      await AccountRepository.recomputeAllAccountBalancesInDb(txn);
    });
    CloudSyncService.instance.notifyLocalChange();
  }

  Future<void> markAlertSent(String id, String cycleKey) async {
    final db = await _appDatabase.database;
    await db.update(
      'lending_entries',
      {
        'last_alert_for_date': cycleKey,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteEntry(String id) async {
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      await txn.update(
        'lending_entries',
        {
          'deleted_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      await AccountRepository.recomputeAllAccountBalancesInDb(txn);
    });
    CloudSyncService.instance.notifyLocalChange();
  }

  Future<void> restoreEntry(String id) async {
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      await txn.update(
        'lending_entries',
        {
          'deleted_at': null,
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ? AND deleted_at IS NOT NULL',
        whereArgs: [id],
      );
      await AccountRepository.recomputeAllAccountBalancesInDb(txn);
    });
    CloudSyncService.instance.notifyLocalChange();
  }
}
