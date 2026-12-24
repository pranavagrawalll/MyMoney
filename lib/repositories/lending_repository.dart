import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/models/lending_entry.dart';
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
    await db.insert(
      'lending_entries',
      entry.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateEntry(LendingEntry entry) async {
    _validateEntry(entry);
    final db = await _appDatabase.database;
    final map = entry.toMap()..remove('created_at');
    await db.update(
      'lending_entries',
      map,
      where: 'id = ?',
      whereArgs: [entry.id],
    );
  }

  Future<void> addRepayment(LendingRepayment repayment) async {
    if (!repayment.amount.isFinite || repayment.amount <= 0) {
      throw ArgumentError('Repayment amount must be greater than zero.');
    }
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      await txn.insert('lending_repayments', repayment.toMap());
      final entryRows = await txn.query(
        'lending_entries',
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [repayment.lendingId],
        limit: 1,
      );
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
    });
  }

  Future<void> markSettled(String id, {bool settled = true}) async {
    final db = await _appDatabase.database;
    await db.update(
      'lending_entries',
      {
        'status': settled ? 'settled' : 'active',
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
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
    await db.update(
      'lending_entries',
      {
        'deleted_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> restoreEntry(String id) async {
    final db = await _appDatabase.database;
    await db.update(
      'lending_entries',
      {
        'deleted_at': null,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ? AND deleted_at IS NOT NULL',
      whereArgs: [id],
    );
  }
}
