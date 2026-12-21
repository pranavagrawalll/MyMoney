import 'package:mymoney/models/autopay_mandate.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/repositories/budget_repository.dart';
import 'package:mymoney/models/investment_transaction.dart';

class FinanceSuggestionSnapshot {
  final double monthlyIncome;
  final double monthlyExpense;
  final double remainingBalance;
  final Map<String, double> categorySpending;
  final BudgetRecord? budget;
  final List<AutopayMandate> activeMandates;
  final List<InvestmentHolding> holdings;
  final int investmentActivityCount;
  final int loggedSpendingDays;

  const FinanceSuggestionSnapshot({
    required this.monthlyIncome,
    required this.monthlyExpense,
    required this.remainingBalance,
    required this.categorySpending,
    required this.budget,
    required this.activeMandates,
    required this.holdings,
    required this.investmentActivityCount,
    this.loggedSpendingDays = 0,
  });

  factory FinanceSuggestionSnapshot.fromTransactions({
    required List<Transaction> transactions,
    required double monthlyIncome,
    required double monthlyExpense,
    required double remainingBalance,
    required BudgetRecord? budget,
    required List<AutopayMandate> autopayMandates,
    required List<InvestmentHolding> holdings,
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final categories = <String, double>{};
    final spendingDays = <DateTime>{};
    for (final transaction in transactions) {
      if (transaction.isIncome ||
          transaction.isEmergency ||
          transaction.isInvestment ||
          transaction.isTransfer ||
          transaction.date.year != current.year ||
          transaction.date.month != current.month) {
        continue;
      }
      final category = transaction.category.trim().isEmpty
          ? 'Other'
          : transaction.category.trim();
      spendingDays.add(
        DateTime(
          transaction.date.year,
          transaction.date.month,
          transaction.date.day,
        ),
      );
      categories.update(
        category,
        (total) => total + transaction.amount,
        ifAbsent: () => transaction.amount,
      );
    }
    final mandates =
        autopayMandates.where((mandate) => mandate.isActive).toList()
          ..sort((a, b) => a.nextDebitDate.compareTo(b.nextDebitDate));
    return FinanceSuggestionSnapshot(
      monthlyIncome: monthlyIncome,
      monthlyExpense: monthlyExpense,
      remainingBalance: remainingBalance,
      categorySpending: Map.unmodifiable(categories),
      budget: budget,
      activeMandates: List.unmodifiable(mandates),
      holdings: List.unmodifiable(holdings),
      investmentActivityCount: transactions
          .where((item) => item.isInvestment)
          .length,
      loggedSpendingDays: spendingDays.length,
    );
  }

  double get netSavings => monthlyIncome - monthlyExpense;

  double? get savingsRatePercent =>
      monthlyIncome <= 0 ? null : (netSavings / monthlyIncome) * 100;

  double get potentialSurplusReference =>
      netSavings <= 0 || remainingBalance <= 0
      ? 0
      : (netSavings < remainingBalance ? netSavings : remainingBalance);

  double get emergencyBufferReference => monthlyExpense * 3;

  List<MapEntry<String, double>> get topCategories {
    final entries = categorySpending.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries.take(3).toList();
  }
}
