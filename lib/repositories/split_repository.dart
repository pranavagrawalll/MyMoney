import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/models/transaction_split.dart';

class SplitRepository {
  final AppDatabase _appDatabase;

  SplitRepository({AppDatabase? appDatabase})
    : _appDatabase = appDatabase ?? AppDatabase.instance;

  Future<List<TransactionSplit>> getSplitsForTransaction(
    String transactionId,
  ) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'transaction_splits',
      where: 'transaction_id = ?',
      whereArgs: [transactionId],
      orderBy: 'created_at ASC',
    );
    return rows.map(TransactionSplit.fromMap).toList();
  }

  Future<Map<String, List<TransactionSplit>>> getAllSplitsGrouped() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'transaction_splits',
      orderBy: 'transaction_id ASC, created_at ASC',
    );
    final grouped = <String, List<TransactionSplit>>{};
    for (final row in rows) {
      final split = TransactionSplit.fromMap(row);
      grouped.putIfAbsent(split.transactionId, () => []).add(split);
    }
    return grouped;
  }

  /// Atomically replaces all split items for [transactionId] after verifying
  /// they sum cleanly to [transactionTotal].
  Future<void> replaceSplits({
    required String transactionId,
    required double transactionTotal,
    required List<TransactionSplit> splits,
  }) async {
    final validationError = TransactionSplit.validateSplits(
      transactionTotal: transactionTotal,
      splits: splits,
    );
    if (validationError != null) {
      throw ArgumentError(validationError);
    }
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      await txn.delete(
        'transaction_splits',
        where: 'transaction_id = ?',
        whereArgs: [transactionId],
      );
      for (final split in splits) {
        await txn.insert('transaction_splits', split.toMap());
      }
    });
  }

  Future<void> clearSplitsForTransaction(String transactionId) async {
    final db = await _appDatabase.database;
    await db.delete(
      'transaction_splits',
      where: 'transaction_id = ?',
      whereArgs: [transactionId],
    );
  }
}
