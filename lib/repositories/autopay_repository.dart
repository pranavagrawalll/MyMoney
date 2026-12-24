import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';
import 'package:mymoney/models/autopay_mandate.dart';

class AutopayRepository {
  final AppDatabase _appDatabase;

  AutopayRepository({AppDatabase? appDatabase})
    : _appDatabase = appDatabase ?? AppDatabase.instance;

  void _validate(AutopayMandate mandate) {
    if (mandate.name.trim().isEmpty) {
      throw ArgumentError('Mandate name cannot be empty.');
    }
    if (!mandate.amount.isFinite || mandate.amount <= 0) {
      throw ArgumentError('Mandate amount must be greater than zero.');
    }
  }

  Future<void> addMandate(AutopayMandate mandate) async {
    _validate(mandate);
    final db = await _appDatabase.database;
    await db.insert('autopay_mandates', mandate.toMap());
    CloudSyncService.instance.notifyLocalChange();
  }

  Future<List<AutopayMandate>> getMandates() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'autopay_mandates',
      where: 'deleted_at IS NULL',
      orderBy: 'is_active DESC, next_debit_date ASC',
    );
    return rows.map(AutopayMandate.fromMap).toList();
  }

  Future<void> updateMandate(AutopayMandate mandate) async {
    _validate(mandate);
    final db = await _appDatabase.database;
    final map = mandate.toMap()..remove('created_at');
    await db.update(
      'autopay_mandates',
      {...map, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [mandate.id],
    );
    CloudSyncService.instance.notifyLocalChange();
  }

  Future<void> markAlertSent(String mandateId, String cycleKey) async {
    final db = await _appDatabase.database;
    await db.update(
      'autopay_mandates',
      {
        'last_alert_for_date': cycleKey,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [mandateId],
    );
    CloudSyncService.instance.notifyLocalChange();
  }

  Future<void> deleteMandate(String id) async {
    final db = await _appDatabase.database;
    final now = DateTime.now().toIso8601String();
    await db.update(
      'autopay_mandates',
      {'deleted_at': now, 'updated_at': now},
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [id],
    );
    CloudSyncService.instance.notifyLocalChange();
  }
}
