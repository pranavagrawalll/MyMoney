import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/repositories/savings_goal_repository.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory testDirectory;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    testDirectory = await Directory.systemTemp.createTemp('mymoney_goals_');
  });

  tearDownAll(() async {
    await AppDatabase.instance.close();
    AppDatabase.setDatabasePathForTesting(null);
    if (await testDirectory.exists()) {
      await testDirectory.delete(recursive: true);
    }
  });

  setUp(() async {
    await AppDatabase.instance.close();
    final path = p.join(testDirectory.path, 'goals.db');
    final file = File(path);
    if (await file.exists()) await file.delete();
    AppDatabase.setDatabasePathForTesting(path);
  });

  tearDown(() async {
    await AppDatabase.instance.close();
  });

  test(
    'persists and updates a savings goal without inventing a default',
    () async {
      final repository = SavingsGoalRepository();

      expect(await repository.getPrimaryGoal(), isNull);

      final goal = await repository.saveGoal(
        name: 'Hostel deposit',
        targetAmount: 12000,
        savedAmount: 2500,
        targetDate: DateTime(2027, 6, 1),
      );
      expect(goal.progress, closeTo(2500 / 12000, 0.001));
      expect(goal.remaining, 9500);

      final updated = await repository.saveGoal(
        name: 'Hostel deposit',
        targetAmount: 12000,
        savedAmount: 4000,
        targetDate: DateTime(2027, 6, 1),
      );
      expect(updated.id, goal.id);
      expect(updated.savedAmount, 4000);

      await repository.deleteGoal(goal.id);
      expect(await repository.getPrimaryGoal(), isNull);
    },
  );
}
