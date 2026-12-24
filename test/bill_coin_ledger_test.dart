import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/repositories/coins_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory testDatabaseDirectory;
  final database = AppDatabase.instance;
  final repository = CoinsRepository();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    testDatabaseDirectory = await Directory.systemTemp.createTemp(
      'mymoney_coins_test_',
    );
    AppDatabase.setDatabasePathForTesting(
      '${testDatabaseDirectory.path}/mymoney.db',
    );
  });

  tearDownAll(() async {
    await database.close();
    AppDatabase.setDatabasePathForTesting(null);
    if (await testDatabaseDirectory.exists()) {
      await testDatabaseDirectory.delete(recursive: true);
    }
  });

  test(
    'duplicate bill attempts are recorded as zero-coin history entries',
    () async {
      final db = await database.database;
      await db.transaction((txn) async {
        expect(
          await CoinsRepository.awardForBillScanInTxn(
            txn,
            transactionId: 'original-transaction',
            fingerprint: 'same-bill',
            contentHash: 'same-file-content',
            merchant: 'Market',
          ),
          isTrue,
        );
      });

      await db.transaction((txn) async {
        expect(
          await CoinsRepository.awardForBillScanInTxn(
            txn,
            transactionId: 'duplicate-transaction',
            fingerprint: 'edited-metadata-fingerprint',
            contentHash: 'same-file-content',
            merchant: 'Market',
          ),
          isFalse,
        );
      });

      final history = await repository.getHistory();
      expect(history, hasLength(2));
      expect(history.first.delta, 0);
      expect(history.first.reason, 'duplicate_bill');
    },
  );

  test('recaptured bills use a validated GSTIN and invoice identity', () {
    final original = CoinsRepository.computeBillFingerprint(
      bytes: Uint8List.fromList([1, 2, 3]),
      merchant: 'Market',
      amount: 125.50,
      date: DateTime(2026, 12, 24),
      gstin: '27AAPFU0939F1ZV',
      invoiceNumber: 'INV-42 / 2026',
    );
    final recaptured = CoinsRepository.computeBillFingerprint(
      bytes: Uint8List.fromList([9, 8, 7]),
      merchant: 'Different OCR spelling',
      amount: 126,
      date: DateTime(2026, 12, 25),
      gstin: ' 27aapfu0939f1zv ',
      invoiceNumber: 'inv-42-2026',
    );

    expect(recaptured, original);
  });
}
