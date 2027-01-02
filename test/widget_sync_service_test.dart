import 'package:flutter_test/flutter_test.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/services/widget_sync_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('WidgetDeepLink.parse', () {
    test('parses all supported mymoney:// deep links', () {
      expect(
        WidgetDeepLink.parse(Uri.parse('mymoney://add?type=expense'))?.target,
        WidgetDeepLinkTarget.addExpense,
      );
      expect(
        WidgetDeepLink.parse(Uri.parse('mymoney://add?type=income'))?.target,
        WidgetDeepLinkTarget.addIncome,
      );
      expect(
        WidgetDeepLink.parse(Uri.parse('mymoney://add?type=transfer'))?.target,
        WidgetDeepLinkTarget.addTransfer,
      );
      expect(
        WidgetDeepLink.parse(Uri.parse('mymoney://markets'))?.target,
        WidgetDeepLinkTarget.markets,
      );
      expect(
        WidgetDeepLink.parse(Uri.parse('mymoney://analytics'))?.target,
        WidgetDeepLinkTarget.analytics,
      );
      expect(
        WidgetDeepLink.parse(Uri.parse('mymoney://calculator'))?.target,
        WidgetDeepLinkTarget.calculator,
      );
    });

    test('defaults add without type to expense and handles case insensitivity', () {
      expect(
        WidgetDeepLink.parse(Uri.parse('MYMONEY://ADD'))?.target,
        WidgetDeepLinkTarget.addExpense,
      );
      expect(
        WidgetDeepLink.parse(Uri.parse('MYMONEY://ADD?type=INCOME'))?.target,
        WidgetDeepLinkTarget.addIncome,
      );
    });

    test('returns null for unsupported schemes or unknown hosts', () {
      expect(WidgetDeepLink.parse(null), isNull);
      expect(WidgetDeepLink.parse(Uri.parse('https://example.com/add')), isNull);
      expect(WidgetDeepLink.parse(Uri.parse('mymoney://unknown')), isNull);
    });

    test('uriFor round-trips cleanly through parse', () {
      for (final target in WidgetDeepLinkTarget.values) {
        final uri = WidgetDeepLink.uriFor(target);
        expect(WidgetDeepLink.parse(uri)?.target, target);
      }
    });
  });

  group('WidgetSnapshot serialization', () {
    test('round-trips full snapshot to JSON and back', () {
      final now = DateTime(2026, 12, 23, 10, 30);
      final snapshot = WidgetSnapshot(
        totalBalance: 45250.75,
        cashBalance: 5250.75,
        cardBalance: 15000.0,
        upiBalance: 25000.0,
        todayIncome: 2000.0,
        todayExpense: 240.0,
        monthlyIncome: 80000,
        monthlyExpense: 34749.25,
        netSavings: 45250.75,
        dailyExpenses7d: const [
          WidgetDailyExpense(
            dayLabel: 'Mon',
            amount: 500,
            dateIso: '2026-12-17T00:00:00.000',
          ),
          WidgetDailyExpense(
            dayLabel: 'Tue',
            amount: 1200.5,
            dateIso: '2026-12-18T00:00:00.000',
          ),
        ],
        marketRates: const [
          WidgetMarketRate(
            symbol: 'GOLD',
            label: 'Gold',
            price: 7450.25,
            changePercent: 0.65,
            currency: 'INR',
            unit: 'g',
          ),
          WidgetMarketRate(
            symbol: 'USDINR',
            label: 'USD/INR',
            price: 84.12,
            changePercent: -0.18,
          ),
        ],
        recentTransactions: const [
          WidgetTransactionItem(
            id: 'tx1',
            title: 'Coffee',
            category: 'Food',
            amount: 240,
            isIncome: false,
            dateIso: '2026-12-23T09:00:00.000',
          ),
          WidgetTransactionItem(
            id: 'tx2',
            title: 'Salary',
            category: 'Income',
            amount: 80000,
            isIncome: true,
            dateIso: '2026-12-22T09:00:00.000',
          ),
        ],
        updatedAt: now,
      );

      final encoded = snapshot.toJsonString();
      final decoded = WidgetSnapshot.fromJsonString(encoded);

      expect(decoded.totalBalance, 45250.75);
      expect(decoded.cashBalance, 5250.75);
      expect(decoded.cardBalance, 15000.0);
      expect(decoded.upiBalance, 25000.0);
      expect(decoded.todayIncome, 2000.0);
      expect(decoded.todayExpense, 240.0);
      expect(decoded.monthlyIncome, 80000);
      expect(decoded.monthlyExpense, 34749.25);
      expect(decoded.netSavings, 45250.75);
      expect(decoded.currencySymbol, '₹');
      expect(decoded.dailyExpenses7d.length, 2);
      expect(decoded.dailyExpenses7d.last.amount, 1200.5);
      expect(decoded.marketRates.length, 2);
      expect(decoded.marketRates.first.symbol, 'GOLD');
      expect(decoded.marketRates.first.changePercent, 0.65);
      expect(decoded.marketRates.last.changePercent, -0.18);
      expect(decoded.recentTransactions.length, 2);
      expect(decoded.recentTransactions.first.title, 'Coffee');
      expect(decoded.updatedAt, now);
    });
  });

  group('WidgetSyncService.buildSnapshot', () {
    test('builds 7-day expenses excluding income & transfers, and caps lists at 4', () {
      final now = DateTime(2026, 12, 23, 14, 0);
      final txs = [
        Transaction(
          id: '1',
          accountId: 'acc_upi',
          title: 'Rent',
          category: 'Housing',
          method: 'UPI',
          amount: 15000,
          isIncome: false,
          date: DateTime(2026, 12, 23, 8, 0),
        ),
        Transaction(
          id: '2',
          accountId: 'acc_cash',
          title: 'Lunch',
          category: 'Food',
          method: 'Cash',
          amount: 300,
          isIncome: false,
          date: DateTime(2026, 12, 23, 13, 0),
        ),
        Transaction(
          id: '3',
          accountId: 'acc_upi',
          title: 'Freelance',
          category: 'Income',
          method: 'UPI',
          amount: 10000,
          isIncome: true,
          date: DateTime(2026, 12, 22, 10, 0),
        ),
        Transaction(
          id: '4',
          accountId: 'acc_upi',
          title: 'Self Transfer',
          category: 'Transfer',
          method: 'Transfer',
          amount: 5000,
          isIncome: false,
          isTransfer: true,
          date: DateTime(2026, 12, 22, 12, 0),
        ),
        Transaction(
          id: '5',
          accountId: 'acc_card',
          title: 'Groceries',
          category: 'Food',
          method: 'Card',
          amount: 1200,
          isIncome: false,
          date: DateTime(2026, 12, 20, 18, 0),
        ),
        Transaction(
          id: '6',
          accountId: 'acc_cash',
          title: 'Old Entry',
          category: 'Other',
          method: 'Cash',
          amount: 999,
          isIncome: false,
          date: DateTime(2026, 12, 1, 9, 0),
        ),
      ];

      final rates = List.generate(
        6,
        (i) => WidgetMarketRate(
          symbol: 'SYM$i',
          label: 'Symbol $i',
          price: 100.0 + i,
        ),
      );

      final snapshot = WidgetSyncService.buildSnapshot(
        totalBalance: 25000,
        cashBalance: 3000,
        cardBalance: 7000,
        upiBalance: 15000,
        monthlyIncome: 50000,
        monthlyExpense: 17499,
        transactions: [
          ...txs,
          Transaction(
            id: 'inv_hidden',
            accountId: 'acc_upi',
            title: 'Buy • Gold',
            category: 'Gold',
            method: 'UPI',
            amount: 5000,
            isIncome: false,
            isInvestment: true,
            showOnHome: false,
            date: DateTime(2026, 12, 23, 15, 0),
          ),
        ],
        marketRates: rates,
        now: now,
      );

      expect(snapshot.cashBalance, 3000);
      expect(snapshot.cardBalance, 7000);
      expect(snapshot.upiBalance, 15000);
      expect(snapshot.todayIncome, 0);
      // Today (Dec 23) = 15000 + 300 + 5000 (investment BUY counts as expense)
      expect(snapshot.todayExpense, 20300);
      expect(snapshot.netSavings, 32501);
      expect(snapshot.dailyExpenses7d.length, 7);
      expect(snapshot.dailyExpenses7d.last.amount, 20300);
      // Dec 22 only had income & transfer -> 0 expense
      expect(snapshot.dailyExpenses7d[5].amount, 0);
      // Dec 20 = 1200
      expect(snapshot.dailyExpenses7d[3].amount, 1200);
      // Capped at 4 items sorted newest first, unpinned investment hidden
      expect(snapshot.recentTransactions.length, 4);
      expect(snapshot.recentTransactions.first.id, '2');
      expect(
        snapshot.recentTransactions.any((t) => t.id == 'inv_hidden'),
        isFalse,
      );
      expect(snapshot.marketRates.length, 4);
    });
  });

  group('WidgetSyncService preferences', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('persists auto-sync and caps market symbols to 4', () async {
      final service = WidgetSyncService.instance;
      expect(await service.isAutoSyncEnabled(), isTrue);

      await service.setAutoSyncEnabled(false);
      expect(await service.isAutoSyncEnabled(), isFalse);

      await service.setSelectedMarketSymbols([
        'gold',
        'SILVER',
        'usdinr',
        'eurinr',
        'gbpinr',
      ]);
      expect(await service.getSelectedMarketSymbols(), [
        'GOLD',
        'SILVER',
        'USDINR',
        'EURINR',
      ]);
    });
  });
}
