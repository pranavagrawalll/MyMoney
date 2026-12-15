import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/models/finance_transaction.dart';
import 'package:mymoney/repositories/transaction_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late TransactionRepository repository;

  late Directory testDatabaseDirectory;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    // Never share the live MyMoney database with tests or the running app.
    testDatabaseDirectory = await Directory.systemTemp.createTemp(
      'mymoney_test_db_',
    );
    await databaseFactoryFfi.setDatabasesPath(testDatabaseDirectory.path);
  });

  tearDownAll(() async {
    await AppDatabase.instance.close();
    if (await testDatabaseDirectory.exists()) {
      await testDatabaseDirectory.delete(recursive: true);
    }
  });

  setUp(() {
    repository = TransactionRepository();
  });

  tearDown(() async {
    await AppDatabase.instance.close();
  });

  test('Add and read transaction', () async {
    final id = 'test_${DateTime.now().microsecondsSinceEpoch}';

    final transaction = FinanceTransaction(
      id: id,
      title: 'Test Lunch',
      category: 'Food',
      paymentMethod: 'Cash',
      amount: 150,
      isIncome: false,
      date: DateTime.now(),
    );

    await repository.addTransaction(transaction);

    final result = await repository.getTransactionById(id);

    expect(result, isNotNull);
    expect(result!.title, 'Test Lunch');
    expect(result.amount, 150);

    await repository.deleteTransaction(id);
    await repository.permanentlyDeleteTransaction(id);
  });

  test('Soft delete, restore and permanent delete', () async {
    final id = 'test_${DateTime.now().microsecondsSinceEpoch}';

    final transaction = FinanceTransaction(
      id: id,
      title: 'Test Shopping',
      category: 'Shopping',
      paymentMethod: 'UPI',
      amount: 500,
      isIncome: false,
      date: DateTime.now(),
    );

    await repository.addTransaction(transaction);

    // Soft delete.
    await repository.deleteTransaction(id);

    expect(await repository.getTransactionById(id), isNull);

    var deleted = await repository.getDeletedTransactions();
    expect(deleted.any((item) => item.id == id), true);

    // Restore.
    await repository.restoreTransaction(id);

    expect(await repository.getTransactionById(id), isNotNull);

    // Soft delete again.
    await repository.deleteTransaction(id);

    // Permanent delete.
    await repository.permanentlyDeleteTransaction(id);

    deleted = await repository.getDeletedTransactions();
    expect(deleted.any((item) => item.id == id), false);
  });
}
