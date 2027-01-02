import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';
import 'package:mymoney/models/investment_transaction.dart';
import 'package:mymoney/repositories/account_repository.dart';

class InvestmentRepository {
  static int _idCounter = 0;

  final AppDatabase _appDatabase;

  InvestmentRepository({AppDatabase? appDatabase})
    : _appDatabase = appDatabase ?? AppDatabase.instance;

  String _newId() =>
      'inv_${DateTime.now().microsecondsSinceEpoch}_${_idCounter++}';

  String _assetKey(String type, String name, String? symbol, String? purity) =>
      '${type.trim().toLowerCase()}|'
      '${name.trim().toLowerCase()}|'
      '${(symbol ?? '').trim().toLowerCase()}|'
      '${(purity ?? '').trim().toLowerCase()}';

  Future<void> addBuy({
    required String assetType,
    required String assetName,
    String? symbol,
    String? purity,
    required String accountId,
    required String paymentMethod,
    required double quantity,
    required String quantityUnit,
    required double unitPrice,
    required DateTime date,
    String? notes,
    String currency = 'INR',
    bool showOnHome = false,
  }) {
    return _add(
      type: 'BUY',
      assetType: assetType,
      assetName: assetName,
      symbol: symbol,
      purity: purity,
      accountId: accountId,
      paymentMethod: paymentMethod,
      quantity: quantity,
      quantityUnit: quantityUnit,
      unitPrice: unitPrice,
      date: date,
      notes: notes,
      currency: currency,
      showOnHome: showOnHome,
    );
  }

  Future<void> addSell({
    required String assetType,
    required String assetName,
    String? symbol,
    String? purity,
    required String accountId,
    required String paymentMethod,
    required double quantity,
    required String quantityUnit,
    required double unitPrice,
    required DateTime date,
    String? notes,
    String currency = 'INR',
    bool showOnHome = false,
  }) {
    return _add(
      type: 'SELL',
      assetType: assetType,
      assetName: assetName,
      symbol: symbol,
      purity: purity,
      accountId: accountId,
      paymentMethod: paymentMethod,
      quantity: quantity,
      quantityUnit: quantityUnit,
      unitPrice: unitPrice,
      date: date,
      notes: notes,
      currency: currency,
      showOnHome: showOnHome,
    );
  }

  // BUY deducts money from the selected account; SELL credits its proceeds.
  // The investment record and account balance are committed atomically.
  Future<void> _add({
    required String type,
    required String assetType,
    String? symbol,
    String? purity,
    required String assetName,
    required String accountId,
    required String paymentMethod,
    required double quantity,
    required String quantityUnit,
    required double unitPrice,
    required DateTime date,
    String? notes,
    required String currency,
    bool showOnHome = false,
  }) async {
    final cleanType = assetType.trim();
    final cleanName = assetName.trim();
    final cleanUnit = quantityUnit.trim();
    final cleanPurity = purity?.trim();

    if (cleanType.isEmpty || cleanName.isEmpty || cleanUnit.isEmpty) {
      throw ArgumentError('Asset type, name and quantity unit are required.');
    }
    if (!quantity.isFinite ||
        quantity <= 0 ||
        !unitPrice.isFinite ||
        unitPrice < 0) {
      throw ArgumentError(
        'Quantity must be positive and price cannot be negative.',
      );
    }
    if (type != 'BUY' && type != 'SELL') {
      throw ArgumentError('Invalid investment transaction type.');
    }

    final total = quantity * unitPrice;
    if (!total.isFinite) {
      throw ArgumentError('Investment total is outside the supported range.');
    }

    final db = await _appDatabase.database;

    await db.transaction((txn) async {
      final acct = await txn.query(
        'accounts',
        columns: ['id'],
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [accountId],
        limit: 1,
      );
      if (acct.isEmpty) {
        throw StateError('The selected account was not found or is in Trash.');
      }

      if (type == 'SELL') {
        final available = await _getQuantity(
          txn,
          assetType: cleanType,
          assetName: cleanName,
          symbol: symbol,
          purity: cleanPurity,
          quantityUnit: cleanUnit,
        );

        if (available + 0.000001 < quantity) {
          throw StateError('You cannot sell more than your available holding.');
        }
      }

      final entry = InvestmentTransaction(
        id: _newId(),
        assetType: cleanType,
        assetName: cleanName,
        symbol: symbol,
        purity: cleanPurity,
        accountId: accountId,
        paymentMethod: paymentMethod,
        transactionType: type,
        quantity: quantity,
        quantityUnit: cleanUnit,
        unitPrice: unitPrice,
        totalAmount: total,
        currency: currency,
        date: date,
        notes: notes,
        showOnHome: showOnHome,
      );

      await txn.insert('investment_transactions', entry.toMap());
      await AccountRepository.recomputeAllAccountBalancesInDb(txn);
    });
    CloudSyncService.instance.notifyLocalChange();
  }

  Future<double> _getQuantity(
    dynamic txn, {
    required String assetType,
    required String assetName,
    required String? symbol,
    required String? purity,
    required String quantityUnit,
  }) async {
    final rows = await txn.rawQuery(
      '''
      SELECT COALESCE(
        SUM(
          CASE
            WHEN UPPER(transaction_type) = 'BUY' THEN quantity
            WHEN UPPER(transaction_type) = 'SELL' THEN -quantity
            ELSE 0
          END
        ),
        0
      ) AS quantity
      FROM investment_transactions
      WHERE deleted_at IS NULL
        AND LOWER(TRIM(asset_type)) = LOWER(TRIM(?))
        AND LOWER(TRIM(asset_name)) = LOWER(TRIM(?))
        AND COALESCE(LOWER(TRIM(symbol)), '') =
            COALESCE(LOWER(TRIM(?)), '')
        AND COALESCE(LOWER(TRIM(purity)), '') =
            COALESCE(LOWER(TRIM(?)), '')
        AND LOWER(TRIM(quantity_unit)) = LOWER(TRIM(?))
      ''',
      [assetType, assetName, symbol, purity, quantityUnit],
    );

    return (rows.first['quantity'] as num?)?.toDouble() ?? 0.0;
  }

  Future<List<InvestmentTransaction>> getActivity() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'investment_transactions',
      where: 'deleted_at IS NULL',
      orderBy: 'transaction_date DESC, created_at DESC',
    );
    return rows.map(InvestmentTransaction.fromMap).toList();
  }

  Future<List<InvestmentHolding>> getHoldings() async {
    final activity = await getActivity();
    final grouped = <String, List<InvestmentTransaction>>{};

    for (final item in activity) {
      final key = _assetKey(
        item.assetType,
        item.assetName,
        item.symbol,
        item.purity,
      );
      grouped.putIfAbsent(key, () => []).add(item);
    }

    final holdings = <InvestmentHolding>[];

    for (final entries in grouped.values) {
      final ordered = entries.reversed.toList();
      final first = ordered.first;
      var quantity = 0.0;
      var costBasis = 0.0;

      for (final item in ordered) {
        if (item.isBuy) {
          quantity += item.quantity;
          costBasis += item.totalAmount;
        } else {
          if (quantity <= 0) continue;
          final sold = item.quantity.clamp(0.0, quantity).toDouble();
          final averageCost = costBasis / quantity;
          quantity -= sold;
          costBasis -= averageCost * sold;
        }
      }

      if (quantity > 0.0000001) {
        holdings.add(
          InvestmentHolding(
            assetType: first.assetType,
            assetName: first.assetName,
            symbol: first.symbol,
            purity: first.purity,
            quantityUnit: first.quantityUnit,
            quantity: quantity,
            investedAmount: costBasis,
            averageBuyPrice: costBasis / quantity,
          ),
        );
      }
    }

    holdings.sort(
      (a, b) => a.assetName.toLowerCase().compareTo(b.assetName.toLowerCase()),
    );
    return holdings;
  }

  /// Toggles whether a specific investment transaction is pinned to the main
  /// Home Screen recent transactions list. Visibility only — never alters
  /// account balances, investment holdings, or income/expense calculations.
  Future<void> setShowOnHome(String id, bool showOnHome) async {
    final db = await _appDatabase.database;
    final now = DateTime.now().toIso8601String();
    await db.update(
      'investment_transactions',
      {
        'show_on_home': showOnHome ? 1 : 0,
        'updated_at': now,
        'sync_status': 'pending',
      },
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [id],
    );
    CloudSyncService.instance.notifyLocalChange();
  }

  // Soft delete reverses the original account movement:
  // deleting BUY credits the money back; deleting SELL removes its proceeds.
  Future<void> deleteActivity(String id) async {
    final db = await _appDatabase.database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      final rows = await txn.query(
        'investment_transactions',
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) return;

      final item = InvestmentTransaction.fromMap(rows.first);

      if (item.isBuy) {
        final remaining = await _getQuantity(
          txn,
          assetType: item.assetType,
          assetName: item.assetName,
          symbol: item.symbol,
          purity: item.purity,
          quantityUnit: item.quantityUnit,
        );

        if (remaining - item.quantity < -0.000001) {
          throw StateError(
            'Cannot delete this purchase because later sales depend on it.',
          );
        }
      }

      final accountId = item.accountId;
      if (accountId != null) {
        final acct = await txn.query(
          'accounts',
          columns: ['id'],
          where: 'id = ? AND deleted_at IS NULL',
          whereArgs: [accountId],
          limit: 1,
        );
        if (acct.isEmpty) {
          throw StateError(
            'The linked account was not found. Restore the account first.',
          );
        }
      }

      await txn.update(
        'investment_transactions',
        {'deleted_at': now, 'updated_at': now, 'sync_status': 'pending'},
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [id],
      );
      await AccountRepository.recomputeAllAccountBalancesInDb(txn);
    });
    CloudSyncService.instance.notifyLocalChange();
  }

  // Restore reapplies the original account movement exactly once.
  Future<void> restoreActivity(String id) async {
    final db = await _appDatabase.database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      final rows = await txn.query(
        'investment_transactions',
        where: 'id = ? AND deleted_at IS NOT NULL',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) return;

      final item = InvestmentTransaction.fromMap(rows.first);

      if (!item.isBuy) {
        final available = await _getQuantity(
          txn,
          assetType: item.assetType,
          assetName: item.assetName,
          symbol: item.symbol,
          purity: item.purity,
          quantityUnit: item.quantityUnit,
        );

        if (available + 0.000001 < item.quantity) {
          throw StateError(
            'Cannot restore this sale because the holding is no longer sufficient.',
          );
        }
      }

      final accountId = item.accountId;
      if (accountId != null) {
        final acct = await txn.query(
          'accounts',
          columns: ['id'],
          where: 'id = ? AND deleted_at IS NULL',
          whereArgs: [accountId],
          limit: 1,
        );
        if (acct.isEmpty) {
          throw StateError(
            'The linked account was not found. Restore the account first.',
          );
        }
      }

      await txn.update(
        'investment_transactions',
        {'deleted_at': null, 'updated_at': now, 'sync_status': 'pending'},
        where: 'id = ? AND deleted_at IS NOT NULL',
        whereArgs: [id],
      );
      await AccountRepository.recomputeAllAccountBalancesInDb(txn);
    });
    CloudSyncService.instance.notifyLocalChange();
  }

  // Return investment records currently in Trash.
  Future<List<InvestmentTransaction>> getDeletedActivity() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'investment_transactions',
      where: 'deleted_at IS NOT NULL',
      orderBy: 'deleted_at DESC, transaction_date DESC',
    );
    return rows.map(InvestmentTransaction.fromMap).toList();
  }

  // Permanently remove an investment already in Trash.
  // Its account movement was reversed when it was soft-deleted,
  // so permanent deletion must not change the account balance again.
  Future<void> permanentlyDeleteActivity(String id) async {
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      await txn.delete(
        'sync_queue',
        where: 'entity_type = ? AND entity_id = ?',
        whereArgs: ['investment_transaction', id],
      );
      await txn.delete(
        'investment_transactions',
        where: 'id = ? AND deleted_at IS NOT NULL',
        whereArgs: [id],
      );
      await txn.insert('sync_queue', {
        'id': 'del_inv_${id}_${DateTime.now().microsecondsSinceEpoch}',
        'entity_type': 'investment_transaction',
        'entity_id': id,
        'operation': 'delete',
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'retry_count': 0,
      });
    });
    CloudSyncService.instance.notifyLocalChange();
  }
}
