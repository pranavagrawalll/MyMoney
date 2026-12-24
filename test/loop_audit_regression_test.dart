import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:mymoney/models/autopay_mandate.dart';
import 'package:mymoney/models/household_group.dart';
import 'package:mymoney/models/lending_entry.dart';
import 'package:mymoney/models/refund_record.dart';
import 'package:mymoney/repositories/autopay_repository.dart';
import 'package:mymoney/repositories/budget_repository.dart';
import 'package:mymoney/repositories/investment_repository.dart';
import 'package:mymoney/repositories/lending_repository.dart';
import 'package:mymoney/repositories/refund_repository.dart';
import 'package:mymoney/services/household_sync_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory testDatabaseDirectory;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    testDatabaseDirectory = await Directory.systemTemp.createTemp(
      'mymoney_loop_audit_test_',
    );
    AppDatabase.setDatabasePathForTesting(
      '${testDatabaseDirectory.path}/mymoney.db',
    );
  });

  tearDownAll(() async {
    AccountStorageService.instance.setActiveAccountId(null);
    await AppDatabase.instance.close();
    AppDatabase.setDatabasePathForTesting(null);
    if (await testDatabaseDirectory.exists()) {
      await testDatabaseDirectory.delete(recursive: true);
    }
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });

  test('HouseholdSyncService isolates groups per account', () async {
    AccountStorageService.instance.setActiveAccountId('user_a');
    await HouseholdSyncService.instance.saveGroups([
      HouseholdGroup(
        id: 'grp_a',
        name: 'Family A',
        monthlyBudget: 15000,
        members: const ['Me', 'Partner'],
        createdAt: DateTime(2026, 12, 1),
      ),
    ]);
    expect((await HouseholdSyncService.instance.loadGroups()).length, 1);

    AccountStorageService.instance.setActiveAccountId('user_b');
    expect(await HouseholdSyncService.instance.loadGroups(), isEmpty);
  });

  test('Repositories reject empty names, negative, zero, and NaN amounts', () async {
    final lendingRepo = LendingRepository();
    await expectLater(
      lendingRepo.addEntry(
        LendingEntry(
          id: 'l1',
          counterparty: '   ',
          direction: LendingDirection.lent,
          principalAmount: 1000,
          startDate: DateTime(2026, 12, 1),
        ),
      ),
      throwsArgumentError,
    );
    await expectLater(
      lendingRepo.addEntry(
        LendingEntry(
          id: 'l2',
          counterparty: 'Rohan',
          direction: LendingDirection.lent,
          principalAmount: double.nan,
          startDate: DateTime(2026, 12, 1),
        ),
      ),
      throwsArgumentError,
    );
    await expectLater(
      lendingRepo.addRepayment(
        LendingRepayment(
          id: 'r1',
          lendingId: 'l1',
          amount: -50,
          repaymentDate: DateTime(2026, 12, 2),
        ),
      ),
      throwsArgumentError,
    );

    final autopayRepo = AutopayRepository();
    await expectLater(
      autopayRepo.addMandate(
        AutopayMandate(
          id: 'a1',
          name: ' ',
          amount: 500,
          nextDebitDate: DateTime(2026, 12, 10),
        ),
      ),
      throwsArgumentError,
    );
    await expectLater(
      autopayRepo.addMandate(
        AutopayMandate(
          id: 'a2',
          name: 'Netflix',
          amount: double.nan,
          nextDebitDate: DateTime(2026, 12, 10),
        ),
      ),
      throwsArgumentError,
    );

    final refundRepo = RefundRepository();
    await expectLater(
      refundRepo.addRefund(
        RefundRecord(
          id: 'rf1',
          source: ' ',
          reason: 'Double charge',
          expectedAmount: 200,
          blockedDate: DateTime(2026, 12, 1),
        ),
      ),
      throwsArgumentError,
    );
    await expectLater(
      refundRepo.addRefund(
        RefundRecord(
          id: 'rf2',
          source: 'Amazon',
          reason: 'Double charge',
          expectedAmount: double.nan,
          blockedDate: DateTime(2026, 12, 1),
        ),
      ),
      throwsArgumentError,
    );

    final budgetRepo = BudgetRepository();
    await expectLater(
      budgetRepo.saveBudget(
        name: 'Food',
        amount: double.nan,
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 31),
      ),
      throwsArgumentError,
    );

    final invRepo = InvestmentRepository();
    await expectLater(
      invRepo.addBuy(
        assetType: 'Gold',
        assetName: 'Gold 24K',
        accountId: 'default_upi',
        paymentMethod: 'UPI',
        quantity: double.nan,
        quantityUnit: 'gram',
        unitPrice: 7000,
        date: DateTime(2026, 12, 1),
      ),
      throwsArgumentError,
    );
  });
}
