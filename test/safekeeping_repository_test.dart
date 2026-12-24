import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/models/safekeeping_entry.dart';
import 'package:mymoney/repositories/safekeeping_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory testDatabaseDirectory;
  final database = AppDatabase.instance;
  final repository = SafekeepingRepository();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    testDatabaseDirectory = await Directory.systemTemp.createTemp(
      'mymoney_safekeeping_test_',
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
    'tracks given and taken separately with return and undo status',
    () async {
      final date = DateTime(2026, 12, 24);
      await repository.addEntry(
        SafekeepingEntry(
          id: 'given-entry',
          counterparty: 'Asha',
          direction: SafekeepingDirection.given,
          amount: 200,
          date: date,
        ),
      );
      await repository.addEntry(
        SafekeepingEntry(
          id: 'taken-entry',
          counterparty: 'Ravi',
          direction: SafekeepingDirection.taken,
          amount: 50,
          date: date,
        ),
      );

      var totals = await repository.getOpenTotals();
      expect(totals.given, 200);
      expect(totals.taken, 50);

      await repository.markReturned('given-entry');
      totals = await repository.getOpenTotals();
      expect(totals.given, 0);
      expect(totals.taken, 50);
      expect(
        (await repository.getEntries())
            .firstWhere((entry) => entry.id == 'given-entry')
            .isReturned,
        isTrue,
      );

      await repository.deleteEntry('given-entry');
      expect(await repository.getEntries(), hasLength(1));
      await repository.restoreEntry('given-entry');
      expect(await repository.getEntries(), hasLength(2));
      expect(
        (await repository.getEntries())
            .firstWhere((entry) => entry.id == 'given-entry')
            .isReturned,
        isTrue,
      );
    },
  );

  test(
    'rejects empty names and zero, negative, or non-finite amounts',
    () async {
      final invalidEntries = [
        ('', 10.0),
        ('Person', 0.0),
        ('Person', -1.0),
        ('Person', double.infinity),
        ('Person', double.nan),
      ];
      for (var index = 0; index < invalidEntries.length; index++) {
        final (person, amount) = invalidEntries[index];
        await expectLater(
          repository.addEntry(
            SafekeepingEntry(
              id: 'invalid-$index',
              counterparty: person,
              direction: SafekeepingDirection.given,
              amount: amount,
              date: DateTime(2026, 12, 24),
            ),
          ),
          throwsArgumentError,
        );
      }
      expect(await repository.getEntries(), hasLength(2));
    },
  );
}
