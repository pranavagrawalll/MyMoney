import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/models/refund_record.dart';

class RefundRepository {
  final AppDatabase _appDatabase;

  RefundRepository({AppDatabase? appDatabase})
    : _appDatabase = appDatabase ?? AppDatabase.instance;

  Future<void> addRefund(RefundRecord record) async {
    final db = await _appDatabase.database;
    await db.insert('refund_trackers', record.toMap());
  }

  Future<List<RefundRecord>> getRefunds() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'refund_trackers',
      where: 'deleted_at IS NULL',
      orderBy: 'status ASC, blocked_date DESC',
    );
    return rows.map(RefundRecord.fromMap).toList();
  }

  Future<void> updateRefund(RefundRecord record) async {
    final db = await _appDatabase.database;
    final map = record.toMap()..remove('created_at');
    await db.update(
      'refund_trackers',
      {...map, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [record.id],
    );
  }

  Future<void> restoreRefund(String id) async {
    final db = await _appDatabase.database;
    final now = DateTime.now().toIso8601String();
    await db.update(
      'refund_trackers',
      {'deleted_at': null, 'updated_at': now},
      where: 'id = ? AND deleted_at IS NOT NULL',
      whereArgs: [id],
    );
  }

  Future<void> deleteRefund(String id) async {
    final db = await _appDatabase.database;
    final now = DateTime.now().toIso8601String();
    await db.update(
      'refund_trackers',
      {'deleted_at': now, 'updated_at': now},
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [id],
    );
  }
}
