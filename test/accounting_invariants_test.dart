import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/finance_transaction.dart';
import 'package:mymoney/models/finance_transfer.dart';
import 'package:mymoney/repositories/account_repository.dart';
import 'package:mymoney/repositories/budget_repository.dart';
import 'package:mymoney/repositories/investment_repository.dart';
import 'package:mymoney/repositories/transaction_repository.dart';
import 'package:mymoney/repositories/transfer_repository.dart';
import 'package:mymoney/services/trash_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory testDir;
  late AccountRepository accounts;
  late TransactionRepository transactions;
  late TransferRepository transfers;
  late InvestmentRepository investments;
  late BudgetRepository budgets;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    testDir = await Directory.systemTemp.createTemp('mymoney_p0_tests_');
    AppDatabase.setDatabasePathForTesting(p.join(testDir.path, 'mymoney.db'));
  });

  tearDownAll(() async {
    await AppDatabase.instance.close();
    AppDatabase.setDatabasePathForTesting(null);
    if (await testDir.exists()) {
      await testDir.delete(recursive: true);
    }
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppDatabase.instance.close();
    final dbFile = File(p.join(testDir.path, 'mymoney.db'));
    if (await dbFile.exists()) {
      await dbFile.delete();
    }

    accounts = AccountRepository();
    transactions = TransactionRepository();
    transfers = TransferRepository();
    investments = InvestmentRepository();
    budgets = BudgetRepository();

    await accounts.addAccount(
      const FinanceAccount(id: 'acc_cash', name: 'Cash', type: 'Cash', balance: 10000),
    );
    await accounts.addAccount(
      const FinanceAccount(id: 'acc_card', name: 'Card', type: 'Card', balance: 5000),
    );
    await accounts.addAccount(
      const FinanceAccount(id: 'acc_upi', name: 'UPI', type: 'UPI', balance: 3000),
    );
  });

  tearDown(() async {
    await AppDatabase.instance.close();
  });

  Future<double> totalCashCardUpi() async {
    final active = await accounts.getAccounts();
    return active.fold<double>(0, (sum, acc) => sum + acc.balance);
  }

  test('Total Balance = Cash + Card + UPI and edits reconcile both accounts', () async {
    expect(await totalCashCardUpi(), 18000);

    final tx = FinanceTransaction(
      id: 'tx_1',
      accountId: 'acc_cash',
      title: 'Groceries',
      category: 'Food',
      paymentMethod: 'Cash',
      amount: 1200,
      isIncome: false,
      date: DateTime(2026, 12, 10, 10, 30),
    );
    await transactions.addTransactionWithBalance(tx, 10000 - 1200);
    expect((await accounts.getAccountById('acc_cash'))!.balance, 8800);
    expect(await totalCashCardUpi(), 16800);

    // Move expense to Card and change amount + classification to Income.
    final edited = FinanceTransaction(
      id: 'tx_1',
      accountId: 'acc_card',
      title: 'Refund',
      category: 'Other',
      paymentMethod: 'Debit Card',
      amount: 500,
      isIncome: true,
      date: tx.date,
    );
    await transactions.updateTransaction(edited);
    expect((await accounts.getAccountById('acc_cash'))!.balance, 10000);
    expect((await accounts.getAccountById('acc_card'))!.balance, 5500);
    expect(await totalCashCardUpi(), 18500);

    // Soft-delete reverses the +500 income; restore reapplies it.
    await transactions.deleteTransaction('tx_1');
    expect((await accounts.getAccountById('acc_card'))!.balance, 5000);
    await transactions.restoreTransaction('tx_1');
    expect((await accounts.getAccountById('acc_card'))!.balance, 5500);

    // Permanent delete leaves balance untouched after soft delete.
    await transactions.deleteTransaction('tx_1');
    expect((await accounts.getAccountById('acc_card'))!.balance, 5000);
    await transactions.permanentlyDeleteTransaction('tx_1');
    expect((await accounts.getAccountById('acc_card'))!.balance, 5000);
  });

  test('Transfers move money between accounts without changing Total Balance', () async {
    final beforeTotal = await totalCashCardUpi();
    expect(beforeTotal, 18000);

    final transfer = FinanceTransfer(
      id: transfers.newId(),
      fromAccountId: 'acc_cash',
      toAccountId: 'acc_upi',
      amount: 2500,
      date: DateTime(2026, 12, 11),
      description: 'Cash deposit to UPI bank',
    );
    await transfers.addTransfer(transfer);

    expect((await accounts.getAccountById('acc_cash'))!.balance, 7500);
    expect((await accounts.getAccountById('acc_upi'))!.balance, 5500);
    expect(await totalCashCardUpi(), beforeTotal);

    // Update transfer to move from UPI to Card with new amount.
    await transfers.updateTransfer(
      FinanceTransfer(
        id: transfer.id,
        fromAccountId: 'acc_upi',
        toAccountId: 'acc_card',
        amount: 1000,
        date: transfer.date,
        description: 'Corrected transfer',
      ),
    );
    expect((await accounts.getAccountById('acc_cash'))!.balance, 10000);
    expect((await accounts.getAccountById('acc_upi'))!.balance, 2000);
    expect((await accounts.getAccountById('acc_card'))!.balance, 6000);
    expect(await totalCashCardUpi(), beforeTotal);

    // Soft-delete and restore preserve Total Balance.
    await transfers.deleteTransfer(transfer.id);
    expect((await accounts.getAccountById('acc_upi'))!.balance, 3000);
    expect((await accounts.getAccountById('acc_card'))!.balance, 5000);
    expect(await totalCashCardUpi(), beforeTotal);

    await transfers.restoreTransfer(transfer.id);
    expect((await accounts.getAccountById('acc_upi'))!.balance, 2000);
    expect((await accounts.getAccountById('acc_card'))!.balance, 6000);
    expect(await totalCashCardUpi(), beforeTotal);

    // Validation blocks same-account or non-positive transfers.
    expect(
      () => transfers.addTransfer(
        FinanceTransfer(
          id: transfers.newId(),
          fromAccountId: 'acc_cash',
          toAccountId: 'acc_cash',
          amount: 100,
          date: DateTime(2026, 12, 11),
        ),
      ),
      throwsArgumentError,
    );
    expect(
      () => transfers.addTransfer(
        FinanceTransfer(
          id: transfers.newId(),
          fromAccountId: 'acc_cash',
          toAccountId: 'acc_card',
          amount: 0,
          date: DateTime(2026, 12, 11),
        ),
      ),
      throwsArgumentError,
    );
  });

  test('Investment BUY/SELL invariants, over-sell block, partial cost basis & Trash', () async {
    await investments.addBuy(
      assetType: 'Gold',
      assetName: '24K Gold',
      purity: '24K',
      accountId: 'acc_upi',
      paymentMethod: 'Google Pay',
      quantity: 2,
      quantityUnit: 'gram',
      unitPrice: 700,
      date: DateTime(2026, 12, 1),
    );
    await investments.addBuy(
      assetType: 'Gold',
      assetName: '24K Gold',
      purity: '24K',
      accountId: 'acc_upi',
      paymentMethod: 'Google Pay',
      quantity: 2,
      quantityUnit: 'gram',
      unitPrice: 800,
      date: DateTime(2026, 12, 2),
    );

    // 2*700 + 2*800 = 3000 deducted from UPI (3000 -> 0).
    expect((await accounts.getAccountById('acc_upi'))!.balance, 0);
    // Total Balance excludes holding valuation (10000 + 5000 + 0).
    expect(await totalCashCardUpi(), 15000);

    var holdings = await investments.getHoldings();
    expect(holdings.length, 1);
    expect(holdings.first.quantity, 4);
    expect(holdings.first.investedAmount, 3000);
    expect(holdings.first.averageBuyPrice, 750);

    // Over-selling > 4g must throw and leave balances/holdings untouched.
    await expectLater(
      investments.addSell(
        assetType: 'Gold',
        assetName: '24K Gold',
        purity: '24K',
        accountId: 'acc_cash',
        paymentMethod: 'Cash',
        quantity: 4.5,
        quantityUnit: 'gram',
        unitPrice: 900,
        date: DateTime(2026, 12, 3),
      ),
      throwsStateError,
    );
    expect((await accounts.getAccountById('acc_cash'))!.balance, 10000);

    // Valid partial SELL of 1g @ 900 credits Cash (+900) and lowers holding to 3g.
    await investments.addSell(
      assetType: 'Gold',
      assetName: '24K Gold',
      purity: '24K',
      accountId: 'acc_cash',
      paymentMethod: 'Cash',
      quantity: 1,
      quantityUnit: 'gram',
      unitPrice: 900,
      date: DateTime(2026, 12, 3),
    );
    expect((await accounts.getAccountById('acc_cash'))!.balance, 10900);
    holdings = await investments.getHoldings();
    expect(holdings.first.quantity, 3);
    expect(holdings.first.investedAmount, closeTo(2250, 0.001));

    // Market price updates never alter money account balances.
    final db = await AppDatabase.instance.database;
    await db.insert('investment_price_cache', {
      'id': 'india_gold_sell',
      'asset_type': 'Gold',
      'asset_name': 'Gold',
      'symbol': 'SELL',
      'market': 'INDIA',
      'price': 9999,
      'currency': 'INR',
      'price_unit': 'gram',
      'source': 'Test',
      'price_status': 'fresh',
      'as_of': DateTime.now().toIso8601String(),
      'fetched_at': DateTime.now().toIso8601String(),
    });
    expect(await totalCashCardUpi(), 15900);

    // Deleting a BUY that would drop remaining quantity below 0 is blocked while SELL is active.
    final activity = await investments.getActivity();
    final sellEntry = activity.firstWhere((e) => !e.isBuy);
    final buyEntry = activity.firstWhere((e) => e.isBuy);
    // Remaining quantity is 3g, buyEntry is 2g so deleting one 2g BUY leaves 1g (>=0).
    // Delete the SELL first, then restore it, checking balance reversal & reapplication.
    await investments.deleteActivity(sellEntry.id);
    expect((await accounts.getAccountById('acc_cash'))!.balance, 10000);
    expect((await investments.getHoldings()).first.quantity, 4);

    await investments.restoreActivity(sellEntry.id);
    expect((await accounts.getAccountById('acc_cash'))!.balance, 10900);
    expect((await investments.getHoldings()).first.quantity, 3);

    // Delete BUY -> credits UPI back (+1600 or +1400 depending on order).
    await investments.deleteActivity(buyEntry.id);
    expect((await accounts.getAccountById('acc_upi'))!.balance, buyEntry.totalAmount);
    await investments.restoreActivity(buyEntry.id);
    expect((await accounts.getAccountById('acc_upi'))!.balance, 0);
  });

  test('Budgets exclude Emergency transactions and Income', () async {
    await budgets.saveBudget(
      name: 'Monthly Limit',
      amount: 5000,
      startDate: DateTime(2026, 12, 1),
      endDate: DateTime(2026, 12, 31),
    );

    await transactions.addTransactionWithBalance(
      FinanceTransaction(
        id: 'tx_norm',
        accountId: 'acc_cash',
        title: 'Dinner',
        category: 'Food',
        paymentMethod: 'Cash',
        amount: 1200,
        isIncome: false,
        date: DateTime(2026, 12, 5),
      ),
      8800,
    );
    await transactions.addTransactionWithBalance(
      FinanceTransaction(
        id: 'tx_emerg',
        accountId: 'acc_cash',
        title: 'Hospital ER',
        category: 'Health',
        paymentMethod: 'Cash',
        amount: 4500,
        isIncome: false,
        isEmergency: true,
        emergencyReason: 'Urgent medical care',
        date: DateTime(2026, 12, 6),
      ),
      4300,
    );
    await transactions.addTransactionWithBalance(
      FinanceTransaction(
        id: 'tx_inc',
        accountId: 'acc_cash',
        title: 'Bonus',
        category: 'Salary',
        paymentMethod: 'Cash',
        amount: 2000,
        isIncome: true,
        date: DateTime(2026, 12, 7),
      ),
      6300,
    );

    final list = await budgets.getBudgets();
    expect(list.length, 1);
    expect(list.first.spent, 1200);
    expect(list.first.remaining, 3800);
    expect((await accounts.getAccountById('acc_cash'))!.balance, 6300);
  });

  test('Account permanent delete protection & Trash expiry cleanup', () async {
    await investments.addBuy(
      assetType: 'Silver',
      assetName: 'Fine Silver',
      accountId: 'acc_card',
      paymentMethod: 'Debit Card',
      quantity: 10,
      quantityUnit: 'gram',
      unitPrice: 100,
      date: DateTime(2026, 12, 1),
    );
    await accounts.deleteAccount('acc_card');
    // Cannot permanently delete account that still has investment history.
    await expectLater(
      accounts.permanentlyDeleteAccount('acc_card'),
      throwsStateError,
    );
    await accounts.restoreAccount('acc_card');

    // Create expired trashed transaction & transfer and verify cleanup.
    await transactions.addTransactionWithBalance(
      FinanceTransaction(
        id: 'tx_old',
        accountId: 'acc_cash',
        title: 'Old item',
        category: 'Other',
        paymentMethod: 'Cash',
        amount: 500,
        isIncome: false,
        date: DateTime(2026, 11, 1),
      ),
      9500,
    );
    await transactions.deleteTransaction('tx_old');
    expect((await accounts.getAccountById('acc_cash'))!.balance, 10000);

    final transferId = transfers.newId();
    await transfers.addTransfer(
      FinanceTransfer(
        id: transferId,
        fromAccountId: 'acc_cash',
        toAccountId: 'acc_upi',
        amount: 1000,
        date: DateTime(2026, 11, 2),
      ),
    );
    await transfers.deleteTransfer(transferId);
    expect((await accounts.getAccountById('acc_cash'))!.balance, 10000);
    expect((await accounts.getAccountById('acc_upi'))!.balance, 3000);

    // Backdate deleted_at beyond 7 days retention.
    final expiredDate = DateTime.now()
        .subtract(const Duration(days: 10))
        .toIso8601String();
    final db = await AppDatabase.instance.database;
    await db.update(
      'finance_transactions',
      {'deleted_at': expiredDate},
      where: 'id = ?',
      whereArgs: ['tx_old'],
    );
    await db.update(
      'transfers',
      {'deleted_at': expiredDate},
      where: 'id = ?',
      whereArgs: [transferId],
    );

    final result = await TrashService.instance.cleanupExpiredItems();
    expect(result.deletedTransactions, 1);
    expect(result.deletedTransfers, 1);
    expect(await transactions.getDeletedTransactions(), isEmpty);
    expect(await transfers.getDeletedTransfers(), isEmpty);
    // Balances remain untouched after permanent Trash expiry cleanup.
    expect((await accounts.getAccountById('acc_cash'))!.balance, 10000);
    expect((await accounts.getAccountById('acc_upi'))!.balance, 3000);
  });

  test(
    'Deleting all income, expense, and investment transactions leaves ₹0.00 (no phantom drift)',
    () async {
      // Fresh zero-opening-balance starter accounts matching the Web app setup.
      final db = await AppDatabase.instance.database;
      await db.delete('accounts');
      await db.delete('app_settings');

      await accounts.addAccount(
        const FinanceAccount(
          id: 'default_cash',
          name: 'Cash',
          type: 'Cash',
          balance: 0,
        ),
      );
      await accounts.addAccount(
        const FinanceAccount(
          id: 'default_card',
          name: 'Card',
          type: 'Card',
          balance: 0,
        ),
      );
      await accounts.addAccount(
        const FinanceAccount(
          id: 'default_upi',
          name: 'UPI',
          type: 'UPI',
          balance: 0,
        ),
      );

      final now = DateTime(2026, 12, 22, 10, 0);
      await transactions.addTransactionWithBalance(
        FinanceTransaction(
          id: 'tx_inc_all',
          accountId: 'default_upi',
          title: 'Salary',
          category: 'Salary',
          paymentMethod: 'UPI',
          amount: 112200,
          isIncome: true,
          date: now,
        ),
        112200,
      );
      await transactions.addTransactionWithBalance(
        FinanceTransaction(
          id: 'tx_exp_all',
          accountId: 'default_card',
          title: 'Expenses',
          category: 'Bills',
          paymentMethod: 'Card',
          amount: 177515,
          isIncome: false,
          date: now,
        ),
        -177515,
      );
      await investments.addBuy(
        assetType: 'Gold',
        assetName: '24K Gold',
        accountId: 'default_cash',
        paymentMethod: 'Cash',
        quantity: 10,
        quantityUnit: 'gram',
        unitPrice: 12841.6,
        date: now,
      );

      // Simulate the exact phantom balance drift that occurred before deleting.
      await db.update(
        'accounts',
        {'balance': 72433.40},
        where: 'id = ?',
        whereArgs: ['default_upi'],
      );

      // Delete all transactions and investments.
      await transactions.deleteTransactions(['tx_inc_all', 'tx_exp_all']);
      final invActivity = await investments.getActivity();
      for (final item in invActivity) {
        await investments.deleteActivity(item.id);
      }

      // TOTAL BALANCE must be strictly ₹0.00 (no phantom ₹72,433.40).
      expect(await totalCashCardUpi(), 0.0);
      for (final acc in await accounts.getAccounts()) {
        expect(acc.balance, 0.0);
      }
    },
  );
}
