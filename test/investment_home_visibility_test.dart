import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;

import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/repositories/account_repository.dart';
import 'package:mymoney/repositories/investment_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory testDir;
  late AccountRepository accountRepo;
  late InvestmentRepository investmentRepo;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    testDir = await Directory.systemTemp.createTemp(
      'mymoney_inv_home_visibility_',
    );
  });

  setUp(() async {
    final dbPath = p.join(
      testDir.path,
      'inv_vis_${DateTime.now().microsecondsSinceEpoch}.db',
    );
    AppDatabase.setDatabasePathForTesting(dbPath);
    accountRepo = AccountRepository();
    investmentRepo = InvestmentRepository();
  });

  tearDown(() async {
    await AppDatabase.instance.close();
    AppDatabase.setDatabasePathForTesting(null);
  });

  tearDownAll(() async {
    if (await testDir.exists()) {
      await testDir.delete(recursive: true);
    }
  });

  test(
    'investment transactions default to showOnHome=false and toggle without changing balances or holdings',
    () async {
      await accountRepo.addAccount(
        const FinanceAccount(
          id: 'acc_cash',
          name: 'Cash',
          type: 'Cash',
          balance: 50000,
        ),
      );
      final accounts = await accountRepo.getAccounts();
      final cash = accounts.firstWhere((a) => a.id == 'acc_cash');
      final initialCashBalance = cash.balance;

      await investmentRepo.addBuy(
        assetType: 'Gold',
        assetName: '24K Coin',
        accountId: cash.id,
        paymentMethod: 'Cash',
        quantity: 2,
        quantityUnit: 'gram',
        unitPrice: 7000,
        date: DateTime(2027, 1, 2),
      );

      final activityAfterBuy = await investmentRepo.getActivity();
      expect(activityAfterBuy, hasLength(1));
      final tx = activityAfterBuy.single;
      expect(tx.showOnHome, isFalse);

      final balancesAfterBuy = await accountRepo.getAccounts();
      final cashAfterBuy =
          balancesAfterBuy.firstWhere((a) => a.id == cash.id).balance;
      expect(cashAfterBuy, initialCashBalance - 14000);

      final holdingsBefore = await investmentRepo.getHoldings();
      expect(holdingsBefore.single.quantity, 2);
      expect(holdingsBefore.single.investedAmount, 14000);

      // Pin transaction to Home Screen
      await investmentRepo.setShowOnHome(tx.id, true);
      final activityPinned = await investmentRepo.getActivity();
      expect(activityPinned.single.showOnHome, isTrue);

      // Accounting invariants MUST remain untouched
      final balancesAfterPin = await accountRepo.getAccounts();
      expect(
        balancesAfterPin.firstWhere((a) => a.id == cash.id).balance,
        cashAfterBuy,
      );
      final holdingsAfterPin = await investmentRepo.getHoldings();
      expect(holdingsAfterPin.single.quantity, 2);
      expect(holdingsAfterPin.single.investedAmount, 14000);

      // Hide again
      await investmentRepo.setShowOnHome(tx.id, false);
      final activityHidden = await investmentRepo.getActivity();
      expect(activityHidden.single.showOnHome, isFalse);
    },
  );

  test('Transaction.isVisibleOnHome hides unpinned investments only', () {
    final normalTx = Transaction(
      id: 'tx_1',
      accountId: 'acc_cash',
      title: 'Coffee',
      category: 'Food',
      method: 'Cash',
      amount: 120,
      isIncome: false,
      date: DateTime(2027, 1, 2),
    );
    final unpinnedInvestment = Transaction(
      id: 'inv_1',
      accountId: 'acc_upi',
      title: 'Buy • Gold',
      category: 'Gold',
      method: 'UPI',
      amount: 7000,
      isIncome: false,
      isInvestment: true,
      showOnHome: false,
      date: DateTime(2027, 1, 2),
    );
    final pinnedInvestment = Transaction(
      id: 'inv_2',
      accountId: 'acc_upi',
      title: 'Buy • Silver',
      category: 'Silver',
      method: 'UPI',
      amount: 1500,
      isIncome: false,
      isInvestment: true,
      showOnHome: true,
      date: DateTime(2027, 1, 2),
    );

    expect(normalTx.isVisibleOnHome, isTrue);
    expect(unpinnedInvestment.isVisibleOnHome, isFalse);
    expect(pinnedInvestment.isVisibleOnHome, isTrue);

    final homeList = [
      normalTx,
      unpinnedInvestment,
      pinnedInvestment,
    ].where((t) => t.isVisibleOnHome).map((t) => t.id).toList();
    expect(homeList, ['tx_1', 'inv_2']);
  });
}
