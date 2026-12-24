import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';

class BudgetRecord {
  final String id;
  final String name;
  final double amount;
  final DateTime startDate;
  final DateTime endDate;
  final String? categoryName;
  final double spent;

  const BudgetRecord({
    required this.id,
    required this.name,
    required this.amount,
    required this.startDate,
    required this.endDate,
    required this.categoryName,
    required this.spent,
  });

  double get remaining => amount - spent;

  double get progress => amount <= 0 ? 0 : (spent / amount).clamp(0.0, 1.0);

  bool get isOverspent => spent > amount;
}

class BudgetAnalytics {
  final double totalSpent;
  final Map<String, double> categoryTotals;
  final Map<String, double> monthlyTotals;

  const BudgetAnalytics({
    required this.totalSpent,
    required this.categoryTotals,
    required this.monthlyTotals,
  });
}

class BudgetRepository {
  static int _idCounter = 0;

  final AppDatabase _database;

  BudgetRepository({AppDatabase? database})
    : _database = database ?? AppDatabase.instance;

  Future<List<BudgetRecord>> getBudgets() async {
    final db = await _database.database;
    final rows = await db.query(
      'budgets',
      where: 'deleted_at IS NULL',
      orderBy: 'start_date DESC, created_at DESC',
    );

    final result = <BudgetRecord>[];
    for (final row in rows) {
      final start = DateTime.parse(row['start_date'] as String);
      final end = DateTime.parse(row['end_date'] as String);
      final category = row['category_name'] as String?;
      final spent = await _getSpent(db, start, end, category);

      result.add(
        BudgetRecord(
          id: row['id'] as String,
          name: row['name'] as String,
          amount: (row['amount'] as num).toDouble(),
          startDate: start,
          endDate: end,
          categoryName: category,
          spent: spent,
        ),
      );
    }
    return result;
  }

  Future<double> _getSpent(
    Database db,
    DateTime start,
    DateTime end,
    String? category,
  ) async {
    final startKey = _dateKey(start);
    final endKey = _dateKey(end);
    final categoryFilter = category != null && category.trim().isNotEmpty;

    final rows = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(amount), 0) AS total
      FROM finance_transactions
      WHERE deleted_at IS NULL
        AND COALESCE(is_income, 0) = 0
        AND COALESCE(is_emergency, 0) = 0
        AND date(transaction_date) BETWEEN date(?) AND date(?)
        ${categoryFilter ? "AND LOWER(TRIM(category)) = LOWER(TRIM(?))" : ""}
      ''',
      [startKey, endKey, if (categoryFilter) category.trim()],
    );

    final total = (rows.first['total'] as num?)?.toDouble() ?? 0.0;
    return total < 0 ? 0 : total;
  }

  Future<BudgetAnalytics> getAnalytics({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final db = await _database.database;
    final start = _dateKey(startDate);
    final end = _dateKey(endDate);

    final rows = await db.rawQuery(
      '''
      SELECT
        CASE
          WHEN category IS NULL OR TRIM(category) = ''
            THEN 'Uncategorised'
          ELSE TRIM(category)
        END AS category_name,
        strftime('%Y-%m', date(transaction_date)) AS month_key,
        SUM(amount) AS total
      FROM finance_transactions
      WHERE deleted_at IS NULL
        AND COALESCE(is_income, 0) = 0
        AND COALESCE(is_emergency, 0) = 0
        AND date(transaction_date) BETWEEN date(?) AND date(?)
      GROUP BY category_name, month_key
      ORDER BY month_key ASC, category_name ASC
      ''',
      [start, end],
    );

    final categories = <String, double>{};
    final months = <String, double>{};

    for (final row in rows) {
      final category = row['category_name'] as String? ?? 'Uncategorised';
      final month = row['month_key'] as String?;
      final amount = (row['total'] as num?)?.toDouble() ?? 0.0;

      categories[category] = (categories[category] ?? 0) + amount;
      if (month != null) {
        months[month] = (months[month] ?? 0) + amount;
      }
    }

    categories.removeWhere((_, value) => value <= 0.000001);
    months.removeWhere((_, value) => value <= 0.000001);

    final total = categories.values.fold<double>(
      0,
      (sum, value) => sum + value,
    );

    return BudgetAnalytics(
      totalSpent: total,
      categoryTotals: categories,
      monthlyTotals: months,
    );
  }

  Future<void> saveBudget({
    String? id,
    required String name,
    required double amount,
    required DateTime startDate,
    required DateTime endDate,
    String? categoryName,
  }) async {
    if (name.trim().isEmpty) {
      throw ArgumentError('Budget name cannot be empty.');
    }
    if (!amount.isFinite || amount <= 0) {
      throw ArgumentError('Budget amount must be greater than zero.');
    }
    if (endDate.isBefore(startDate)) {
      throw ArgumentError('End date cannot be before start date.');
    }

    final db = await _database.database;
    final now = DateTime.now().toIso8601String();
    final cleanCategory = categoryName == null || categoryName.trim().isEmpty
        ? null
        : categoryName.trim();

    final values = <String, Object?>{
      'name': name.trim(),
      'amount': amount,
      'start_date': _dateKey(startDate),
      'end_date': _dateKey(endDate),
      'category_name': cleanCategory,
      'budget_scope': cleanCategory == null ? 'overall' : 'category',
      'updated_at': now,
    };

    if (id == null) {
      await db.insert('budgets', {
        'id': 'bgt_${DateTime.now().microsecondsSinceEpoch}_${_idCounter++}',
        ...values,
        'created_at': now,
      });
    } else {
      await db.update(
        'budgets',
        values,
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [id],
      );
    }
    CloudSyncService.instance.notifyLocalChange();
  }

  Future<void> deleteBudget(String id) async {
    final db = await _database.database;
    final now = DateTime.now().toIso8601String();

    await db.update(
      'budgets',
      {'deleted_at': now, 'updated_at': now},
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [id],
    );
    CloudSyncService.instance.notifyLocalChange();
  }

  static String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
