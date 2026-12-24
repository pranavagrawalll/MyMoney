import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/repositories/lending_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory testDatabaseDirectory;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    testDatabaseDirectory = await Directory.systemTemp.createTemp(
      'mymoney_lending_test_',
    );
    AppDatabase.setDatabasePathForTesting(
      '${testDatabaseDirectory.path}/mymoney.db',
    );
  });

  tearDownAll(() async {
    await AppDatabase.instance.close();
    AppDatabase.setDatabasePathForTesting(null);
    if (await testDatabaseDirectory.exists()) {
      await testDatabaseDirectory.delete(recursive: true);
    }
  });

  test(
    'loads an empty lending ledger without a SQL expression error',
    () async {
      final entries = await LendingRepository().getEntries();

      expect(entries, isEmpty);
    },
  );
}
