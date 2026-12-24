import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/gst/gstin_validator.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class CoinLedgerEntry {
  final String id;
  final String? transactionId;
  final String? billFingerprint;
  final int delta;
  final String reason;
  final String? description;
  final DateTime createdAt;

  const CoinLedgerEntry({
    required this.id,
    this.transactionId,
    this.billFingerprint,
    required this.delta,
    required this.reason,
    this.description,
    required this.createdAt,
  });

  factory CoinLedgerEntry.fromMap(Map<String, dynamic> map) => CoinLedgerEntry(
    id: map['id'] as String,
    transactionId: map['transaction_id'] as String?,
    billFingerprint: map['bill_fingerprint'] as String?,
    delta: (map['delta'] as num).toInt(),
    reason: map['reason'] as String,
    description: map['description'] as String?,
    createdAt: DateTime.parse(map['created_at'] as String),
  );
}

class CoinsRepository {
  static const int billScanRewardCoins = 10;
  static const String reasonBillScan = 'bill_scan';
  static const String reasonBillDuplicate = 'duplicate_bill';
  static const String reasonBillDeleted = 'bill_deleted';
  static const String reasonBillRestored = 'bill_restored';

  final AppDatabase _appDatabase;

  CoinsRepository({AppDatabase? appDatabase})
    : _appDatabase = appDatabase ?? AppDatabase.instance;

  /// Deterministic SHA-256 fingerprint combining raw file bytes and normalized
  /// `merchant|amount|date` so re-scanning the same bill never awards duplicate coins.
  static String computeBillFingerprint({
    required Uint8List bytes,
    required String merchant,
    required double amount,
    required DateTime date,
    String? gstin,
    String? invoiceNumber,
  }) {
    final normalizedGstin = gstin?.trim().toUpperCase().replaceAll(
      RegExp(r'\s+'),
      '',
    );
    final normalizedInvoice = invoiceNumber?.trim().toUpperCase().replaceAll(
      RegExp(r'[^A-Z0-9]'),
      '',
    );
    if (normalizedGstin != null &&
        normalizedInvoice != null &&
        normalizedInvoice.isNotEmpty &&
        GstinValidator.validate(normalizedGstin).isValid) {
      return sha256
          .convert(utf8.encode('GST:$normalizedGstin|INV:$normalizedInvoice'))
          .toString();
    }

    final normalizedMerchant = merchant.trim().toLowerCase().replaceAll(
      RegExp(r'\s+'),
      ' ',
    );
    final normalizedAmount = amount.toStringAsFixed(2);
    final normalizedDate =
        '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
    final metaBytes = utf8.encode(
      '|$normalizedMerchant|$normalizedAmount|$normalizedDate',
    );
    final combined = BytesBuilder(copy: false)
      ..add(bytes)
      ..add(metaBytes);
    return sha256.convert(combined.takeBytes()).toString();
  }

  static String computeBillContentHash(Uint8List bytes) =>
      sha256.convert(bytes).toString();

  Future<int> getBalance() async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(delta), 0) AS balance FROM coins_ledger',
    );
    final balance = (rows.first['balance'] as num?)?.toInt() ?? 0;
    return balance < 0 ? 0 : balance;
  }

  Future<List<CoinLedgerEntry>> getHistory({int limit = 100}) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'coins_ledger',
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows.map(CoinLedgerEntry.fromMap).toList();
  }

  Future<bool> isFingerprintUsed(
    String fingerprint, {
    String? contentHash,
  }) async {
    final db = await _appDatabase.database;
    return isFingerprintUsedInTxn(db, fingerprint, contentHash: contentHash);
  }

  static Future<bool> isFingerprintUsedInTxn(
    DatabaseExecutor txn,
    String fingerprint, {
    String? contentHash,
  }) async {
    final rows = await txn.query(
      'coins_ledger',
      columns: ['id'],
      where: contentHash == null
          ? 'bill_fingerprint = ? AND reason = ?'
          : 'reason = ? AND (bill_fingerprint = ? OR bill_content_hash = ?)',
      whereArgs: contentHash == null
          ? [fingerprint, reasonBillScan]
          : [reasonBillScan, fingerprint, contentHash],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  /// Awards +10 MyMoney Coins ONLY if the bill fingerprint has never been rewarded.
  /// Returns `true` if coins were awarded, `false` if blocked as duplicate.
  static Future<bool> awardForBillScanInTxn(
    DatabaseExecutor txn, {
    required String transactionId,
    required String fingerprint,
    required String merchant,
    String? contentHash,
    int amount = billScanRewardCoins,
  }) async {
    final alreadyUsed = await isFingerprintUsedInTxn(
      txn,
      fingerprint,
      contentHash: contentHash,
    );
    final now = DateTime.now().toUtc().toIso8601String();
    if (alreadyUsed) {
      await txn.insert('coins_ledger', {
        'id':
            'coin_dup_${transactionId}_${DateTime.now().microsecondsSinceEpoch}',
        'transaction_id': transactionId,
        'bill_fingerprint': fingerprint,
        'bill_content_hash': contentHash,
        'delta': 0,
        'reason': reasonBillDuplicate,
        'description': merchant,
        'created_at': now,
        'updated_at': now,
      });
      return false;
    }

    await txn.insert('coins_ledger', {
      'id':
          'coin_scan_${transactionId}_${DateTime.now().microsecondsSinceEpoch}',
      'transaction_id': transactionId,
      'bill_fingerprint': fingerprint,
      'bill_content_hash': contentHash,
      'delta': amount,
      'reason': reasonBillScan,
      'description': 'Scanned bill: $merchant',
      'created_at': now,
      'updated_at': now,
    });
    return true;
  }

  /// Fair deduction: when a bill-scanned transaction is soft-deleted, deduct
  /// whatever positive net coins it currently holds.
  static Future<int> deductForDeletedTransactionInTxn(
    DatabaseExecutor txn,
    String transactionId,
  ) async {
    final rows = await txn.rawQuery(
      'SELECT COALESCE(SUM(delta), 0) AS net, MAX(bill_fingerprint) AS fp, MAX(bill_content_hash) AS content_hash '
      'FROM coins_ledger WHERE transaction_id = ?',
      [transactionId],
    );
    final net = (rows.first['net'] as num?)?.toInt() ?? 0;
    if (net <= 0) return 0;

    final fp = rows.first['fp'] as String?;
    final contentHash = rows.first['content_hash'] as String?;
    final now = DateTime.now().toUtc().toIso8601String();
    await txn.insert('coins_ledger', {
      'id':
          'coin_del_${transactionId}_${DateTime.now().microsecondsSinceEpoch}',
      'transaction_id': transactionId,
      'bill_fingerprint': fp,
      'bill_content_hash': contentHash,
      'delta': -net,
      'reason': reasonBillDeleted,
      'description': 'Transaction moved to Trash',
      'created_at': now,
      'updated_at': now,
    });
    return net;
  }

  /// Restores coins **once** when a previously rewarded bill-scanned transaction
  /// is restored from Trash.
  static Future<int> restoreForRestoredTransactionInTxn(
    DatabaseExecutor txn,
    String transactionId,
  ) async {
    final scanRows = await txn.query(
      'coins_ledger',
      columns: ['delta', 'bill_fingerprint', 'bill_content_hash'],
      where: 'transaction_id = ? AND reason = ?',
      whereArgs: [transactionId, reasonBillScan],
      limit: 1,
    );
    if (scanRows.isEmpty) return 0;

    final netRows = await txn.rawQuery(
      'SELECT COALESCE(SUM(delta), 0) AS net FROM coins_ledger WHERE transaction_id = ?',
      [transactionId],
    );
    final net = (netRows.first['net'] as num?)?.toInt() ?? 0;
    if (net > 0) return 0; // Already credited — never double-restore.

    final originalAward = (scanRows.first['delta'] as num).toInt();
    final fp = scanRows.first['bill_fingerprint'] as String?;
    final contentHash = scanRows.first['bill_content_hash'] as String?;
    final now = DateTime.now().toUtc().toIso8601String();
    await txn.insert('coins_ledger', {
      'id':
          'coin_res_${transactionId}_${DateTime.now().microsecondsSinceEpoch}',
      'transaction_id': transactionId,
      'bill_fingerprint': fp,
      'bill_content_hash': contentHash,
      'delta': originalAward,
      'reason': reasonBillRestored,
      'description': 'Restored bill-scanned transaction',
      'created_at': now,
      'updated_at': now,
    });
    return originalAward;
  }
}
