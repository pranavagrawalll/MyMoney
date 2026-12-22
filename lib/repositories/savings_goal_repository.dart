import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';
import 'package:mymoney/models/savings_goal.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class SavingsGoalRepository {
  SavingsGoalRepository({AppDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  Future<SavingsGoal?> getPrimaryGoal() async {
    final db = await _database.database;
    final rows = await db.query(
      'savings_goals',
      where: 'deleted_at IS NULL',
      orderBy: 'created_at ASC',
      limit: 1,
    );
    return rows.isEmpty ? null : SavingsGoal.fromMap(rows.first);
  }

  Future<SavingsGoal> saveGoal({
    String? id,
    required String name,
    required double targetAmount,
    required double savedAmount,
    DateTime? targetDate,
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty ||
        !targetAmount.isFinite ||
        targetAmount <= 0 ||
        !savedAmount.isFinite ||
        savedAmount < 0) {
      throw ArgumentError('Enter a goal name and valid amounts.');
    }

    final db = await _database.database;
    final now = DateTime.now();
    final existing = id == null
        ? await db.query(
            'savings_goals',
            where: 'deleted_at IS NULL',
            orderBy: 'created_at ASC',
            limit: 1,
          )
        : await db.query(
            'savings_goals',
            where: 'id = ? AND deleted_at IS NULL',
            whereArgs: [id],
            limit: 1,
          );
    if (id != null && existing.isEmpty) {
      throw StateError('The savings goal no longer exists.');
    }
    final goalId =
        id ??
        (existing.isNotEmpty
            ? existing.first['id'] as String
            : now.microsecondsSinceEpoch.toString());
    final createdAt = existing.isNotEmpty
        ? existing.first['created_at'] as String
        : now.toIso8601String();

    await db.insert('savings_goals', {
      'id': goalId,
      'name': cleanName,
      'target_amount': targetAmount,
      'saved_amount': savedAmount,
      'target_date': targetDate?.toIso8601String(),
      'created_at': createdAt,
      'updated_at': now.toIso8601String(),
      'deleted_at': null,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    CloudSyncService.instance.notifyLocalChange();

    return SavingsGoal(
      id: goalId,
      name: cleanName,
      targetAmount: targetAmount,
      savedAmount: savedAmount,
      targetDate: targetDate,
      createdAt: DateTime.parse(createdAt),
      updatedAt: now,
    );
  }

  Future<void> deleteGoal(String id) async {
    final db = await _database.database;
    final now = DateTime.now().toIso8601String();
    await db.update(
      'savings_goals',
      {'deleted_at': now, 'updated_at': now},
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [id],
    );
    CloudSyncService.instance.notifyLocalChange();
  }
}
