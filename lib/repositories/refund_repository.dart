import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';
import 'package:mymoney/models/refund_record.dart';

class RefundRepository {
  final AppDatabase _appDatabase;

  RefundRepository({AppDatabase? appDatabase})
    : _appDatabase = appDatabase ?? AppDatabase.instance;

  void _validate(RefundRecord record) {
    if (record.source.trim().isEmpty) {
      throw ArgumentError('Refund source cannot be empty.');
    }
    if (!record.expectedAmount.isFinite || record.expectedAmount <= 0) {
      throw ArgumentError('Expected refund amount must be greater than zero.');
    }
  }

  Future<void> addRefund(RefundRecord record) async {
    _validate(record);
    final db = await _appDatabase.database;
    await db.insert('refund_trackers', record.toMap());
    CloudSyncService.instance.notifyLocalChange();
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
    _validate(record);
    final db = await _appDatabase.database;
    final map = record.toMap()..remove('created_at');
    await db.update(
      'refund_trackers',
      {...map, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [record.id],
    );
    CloudSyncService.instance.notifyLocalChange();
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
    CloudSyncService.instance.notifyLocalChange();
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
    CloudSyncService.instance.notifyLocalChange();
  }
}
