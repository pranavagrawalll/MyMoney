import 'dart:convert';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class TransactionDeduplicationHelper {
  static const _mergeableColumns = [
    'account_id',
    'category',
    'payment_method',
    'description',
    'emergency_reason',
  ];

  /// Merges finance transactions that have identical date, amount, direction,
  /// and title while keeping one existing transaction ID.
  static Future<int> deduplicateFinanceTransactions(
    DatabaseExecutor database,
  ) async {
    final rows = await database.query('finance_transactions');
    final groups = <String, List<Map<String, Object?>>>{};

    for (final row in rows) {
      final key = _transactionKey(row);
      if (key == null) continue;
      groups.putIfAbsent(key, () => []).add(row);
    }

    var removedCount = 0;
    for (final duplicates in groups.values.where((group) => group.length > 1)) {
      duplicates.sort(_compareTransactions);
      final survivor = Map<String, Object?>.from(duplicates.first);

      for (final duplicate in duplicates.skip(1)) {
        for (final column in _mergeableColumns) {
          final currentValue = survivor[column];
          final duplicateValue = duplicate[column];
          if ((currentValue == null || currentValue == '') &&
              duplicateValue != null &&
              duplicateValue != '') {
            survivor[column] = duplicateValue;
          }
        }
        if (_isBefore(duplicate['created_at'], survivor['created_at'])) {
          survivor['created_at'] = duplicate['created_at'];
        }
        if (_isBefore(survivor['updated_at'], duplicate['updated_at'])) {
          survivor['updated_at'] = duplicate['updated_at'];
        }
        if (duplicate['sync_status'] == 'pending') {
          survivor['sync_status'] = 'pending';
        }
      }

      final survivorId = survivor['id'];
      final updateValues = Map<String, Object?>.from(survivor)..remove('id');
      await database.update(
        'finance_transactions',
        updateValues,
        where: 'id = ?',
        whereArgs: [survivorId],
      );

      for (final duplicate in duplicates.skip(1)) {
        await database.delete(
          'finance_transactions',
          where: 'id = ?',
          whereArgs: [duplicate['id']],
        );
        removedCount++;
      }
    }

    return removedCount;
  }

  static String? _transactionKey(Map<String, Object?> row) {
    final title = row['title'];
    final amount = row['amount'];
    final direction = row['is_income'];
    final rawDate = row['transaction_date'];
    if (title is! String || amount is! num || direction is! num) return null;
    if (rawDate is! String || !amount.toDouble().isFinite) return null;

    final parsedDate = DateTime.tryParse(rawDate);
    if (parsedDate == null) return null;

    return jsonEncode([
      parsedDate.toUtc().microsecondsSinceEpoch,
      amount.toDouble().toString(),
      direction.toInt(),
      title,
    ]);
  }

  static int _compareTransactions(
    Map<String, Object?> first,
    Map<String, Object?> second,
  ) {
    final firstUpdated = DateTime.tryParse(
      first['updated_at']?.toString() ?? '',
    );
    final secondUpdated = DateTime.tryParse(
      second['updated_at']?.toString() ?? '',
    );
    if (firstUpdated != null && secondUpdated != null) {
      final newestFirst = secondUpdated.compareTo(firstUpdated);
      if (newestFirst != 0) return newestFirst;
    } else if (firstUpdated == null && secondUpdated != null) {
      return 1;
    } else if (firstUpdated != null && secondUpdated == null) {
      return -1;
    }

    final firstSynced = first['sync_status'] == 'synced';
    final secondSynced = second['sync_status'] == 'synced';
    if (firstSynced != secondSynced) return firstSynced ? -1 : 1;

    return first['id'].toString().compareTo(second['id'].toString());
  }

  static bool _isBefore(Object? first, Object? second) {
    final firstDate = DateTime.tryParse(first?.toString() ?? '');
    final secondDate = DateTime.tryParse(second?.toString() ?? '');
    return firstDate != null &&
        secondDate != null &&
        firstDate.isBefore(secondDate);
  }
}
