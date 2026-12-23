import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/models/cas_holding.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class CasRepository {
  final AppDatabase _appDatabase;

  CasRepository({AppDatabase? appDatabase})
    : _appDatabase = appDatabase ?? AppDatabase.instance;

  Future<List<CasHolding>> getHoldings() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'cas_holdings',
      where: 'deleted_at IS NULL',
      orderBy: 'current_value DESC, scheme_name ASC',
    );
    return rows.map(CasHolding.fromMap).toList();
  }

  Future<void> upsertHoldings(List<CasHolding> holdings) async {
    if (holdings.isEmpty) return;
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      for (final h in holdings) {
        await txn.insert(
          'cas_holdings',
          h.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<void> deleteHolding(String id) async {
    final db = await _appDatabase.database;
    await db.update(
      'cas_holdings',
      {
        'deleted_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
