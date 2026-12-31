import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';
import 'package:mymoney/models/safekeeping_entry.dart';
import 'package:mymoney/repositories/account_repository.dart';

class SafekeepingTotals {
  final double given;
  final double taken;

  const SafekeepingTotals({required this.given, required this.taken});
}

class SafekeepingRepository {
  final AppDatabase _appDatabase;

  SafekeepingRepository({AppDatabase? appDatabase})
    : _appDatabase = appDatabase ?? AppDatabase.instance;

  Future<List<SafekeepingEntry>> getEntries() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'safekeeping_entries',
      where: 'deleted_at IS NULL',
      orderBy: 'entry_date DESC, created_at DESC',
    );
    return rows.map(SafekeepingEntry.fromMap).toList();
  }

  Future<SafekeepingTotals> getOpenTotals() async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery('''
      SELECT direction, COALESCE(SUM(amount), 0) AS total
      FROM safekeeping_entries
      WHERE deleted_at IS NULL AND status = 'open'
      GROUP BY direction
    ''');
    var given = 0.0;
    var taken = 0.0;
    for (final row in rows) {
      final total = (row['total'] as num?)?.toDouble() ?? 0;
      if (row['direction'] == SafekeepingDirection.given.name) {
        given = total;
      } else if (row['direction'] == SafekeepingDirection.taken.name) {
        taken = total;
      }
    }
    return SafekeepingTotals(given: given, taken: taken);
  }

  Future<void> addEntry(SafekeepingEntry entry) async {
    if (entry.counterparty.trim().isEmpty) {
      throw ArgumentError("Enter the person's name.");
    }
    if (!entry.amount.isFinite || entry.amount <= 0) {
      throw ArgumentError('Enter an amount greater than zero.');
    }
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      await txn.insert('safekeeping_entries', entry.toMap());
      if (entry.accountId != null) {
        await AccountRepository.recomputeAllAccountBalancesInDb(txn);
      }
    });
    CloudSyncService.instance.notifyLocalChange();
  }

  Future<void> updateEntry(SafekeepingEntry entry) async {
    if (entry.counterparty.trim().isEmpty) {
      throw ArgumentError("Enter the person's name.");
    }
    if (!entry.amount.isFinite || entry.amount <= 0) {
      throw ArgumentError('Enter an amount greater than zero.');
    }
    final db = await _appDatabase.database;
    final map = entry.toMap()
      ..remove('created_at')
      ..remove('deleted_at');
    await db.transaction((txn) async {
      await txn.update(
        'safekeeping_entries',
        map,
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [entry.id],
      );
      await AccountRepository.recomputeAllAccountBalancesInDb(txn);
    });
    CloudSyncService.instance.notifyLocalChange();
  }

  Future<void> markReturned(String id, {bool returned = true}) async {
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      await txn.update(
        'safekeeping_entries',
        {
          'status': returned ? 'returned' : 'open',
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [id],
      );
      await AccountRepository.recomputeAllAccountBalancesInDb(txn);
    });
    CloudSyncService.instance.notifyLocalChange();
  }

  Future<void> deleteEntry(String id) async {
    final db = await _appDatabase.database;
    final now = DateTime.now().toUtc().toIso8601String();
    await db.transaction((txn) async {
      await txn.update(
        'safekeeping_entries',
        {'deleted_at': now, 'updated_at': now},
        where: 'id = ? AND deleted_at IS NULL',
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
        'safekeeping_entries',
        {
          'deleted_at': null,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        where: 'id = ? AND deleted_at IS NOT NULL',
        whereArgs: [id],
      );
      await AccountRepository.recomputeAllAccountBalancesInDb(txn);
    });
    CloudSyncService.instance.notifyLocalChange();
  }
}
