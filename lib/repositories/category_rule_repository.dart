import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/models/category_rule.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class CategoryRuleRepository {
  final AppDatabase _appDatabase;

  CategoryRuleRepository({AppDatabase? appDatabase})
    : _appDatabase = appDatabase ?? AppDatabase.instance;

  Future<List<CategoryRule>> getRules() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'category_rules',
      orderBy: 'priority DESC, updated_at DESC',
    );
    return rows.map(CategoryRule.fromMap).toList();
  }

  Future<void> saveRule(CategoryRule rule) async {
    final db = await _appDatabase.database;
    await db.insert(
      'category_rules',
      rule.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteRule(String id) async {
    final db = await _appDatabase.database;
    await db.delete('category_rules', where: 'id = ?', whereArgs: [id]);
  }
}
