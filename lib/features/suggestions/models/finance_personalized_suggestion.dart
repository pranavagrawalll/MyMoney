import 'package:mymoney/features/suggestions/models/finance_suggestion_snapshot.dart';
import 'package:mymoney/l10n/app_localizations.dart';

class FinancePersonalizedSuggestion {
  const FinancePersonalizedSuggestion._();

  static List<String> generate(
    FinanceSuggestionSnapshot snapshot, {
    int? ageYears,
    AppLocalizations? l10n,
  }) {
    final suggestions = <String>[];
    final income = snapshot.monthlyIncome;
    final expense = snapshot.monthlyExpense;
    final surplus = income - expense;

    if (income > 0 && surplus > 0) {
      final savingsRate = (surplus / income * 100).clamp(0, 100);
      suggestions.add(
        l10n?.personalizedMonthlySurplus(
              surplus.round().toString(),
              savingsRate.toStringAsFixed(0),
            ) ??
            'Your recorded monthly surplus is ₹${surplus.round()} (${savingsRate.toStringAsFixed(0)}% of logged income). Consider first directing a manageable part of it toward an emergency fund; only consider a small, affordable SIP or RD after near-term bills and buffer needs are covered.',
      );
    } else if (income > 0) {
      suggestions.add(
        l10n?.personalizedIncomeAtLimit ?? 'Your logged expenses currently meet or exceed monthly income. Review the largest flexible expense first before committing to a recurring investment.',
      );
    } else {
      suggestions.add(
        l10n?.personalizedAddIncome ?? 'Add income records to estimate a monthly savings rate and surplus from your logged data.',
      );
    }

    final trackedSpending = snapshot.categorySpending.values.fold<double>(
      0,
      (sum, value) => sum + (value.isFinite && value > 0 ? value : 0),
    );
    if (snapshot.topCategories.isNotEmpty && trackedSpending > 0) {
      final top = snapshot.topCategories.first;
      final share = (top.value / trackedSpending * 100).clamp(0, 100);
      final cap = top.value * 0.9;
      suggestions.add(
        l10n?.personalizedTopCategory(
              top.key,
              share.toStringAsFixed(0),
              cap.round().toString(),
            ) ??
            '${top.key} is your largest logged category at ${share.toStringAsFixed(0)}% of categorized spending. A trial monthly cap near ₹${cap.round()} (about 10% below its current logged amount) may be a practical review point.',
      );
    }

    if (expense > 0) {
      final startingReference = expense * 3;
      final sixMonthReference = expense * 6;
      final monthsCovered = (snapshot.remainingBalance / expense)
          .clamp(0, 3)
          .toStringAsFixed(1);
      suggestions.add(
        l10n?.personalizedEmergencyBuffer(
              monthsCovered,
              startingReference.round().toString(),
              sixMonthReference.round().toString(),
            ) ??
            'Your ledger balance is about $monthsCovered month(s) of this month’s tracked expenses; a 3–6 month emergency fund reference is ₹${startingReference.round()}–₹${sixMonthReference.round()}. Check bills and obligations before treating any balance as available.',
      );
    } else {
      suggestions.add(
        l10n?.personalizedNoExpenseHistory ?? 'Once you have a month of expense records, MyMoney can compare your ledger balance with a 3–6 month emergency fund reference.',
      );
    }

    final invested = snapshot.holdings.fold<double>(
      0,
      (sum, holding) => sum + holding.investedAmount,
    );
    if (invested <= 0) {
      suggestions.add(
        l10n?.personalizedNoInvestedCapital ?? 'No invested capital is recorded yet. A beginner checklist: learn account and product fees, define when you may need the money, review risk and liquidity, and start only when your budget allows.',
      );
    } else {
      final byAsset = <String, double>{};
      for (final holding in snapshot.holdings) {
        byAsset.update(
          holding.assetType,
          (value) => value + holding.investedAmount,
          ifAbsent: () => holding.investedAmount,
        );
      }
      final largest = byAsset.entries.reduce(
        (left, right) => left.value >= right.value ? left : right,
      );
      if (largest.value / invested >= 0.7) {
        suggestions.add(
          l10n?.personalizedConcentratedPortfolio(largest.key) ??
              'Recorded purchase cost is concentrated in ${largest.key}. Learn how diversification across asset types can change risk; MyMoney does not infer a target allocation or predict returns.',
        );
      } else {
        suggestions.add(
          l10n?.personalizedPortfolioMix(byAsset.length) ??
              'Your recorded purchase costs span ${byAsset.length} asset type(s). Review whether that mix matches your time horizon, liquidity needs, and comfort with loss.',
        );
      }
    }

    if (ageYears != null && ageYears >= 0) {
      suggestions.add(
        l10n?.personalizedAgeContext(ageYears) ??
            'Your profile age is recorded as $ageYears. Revisit time horizon, near-term needs, and risk comfort as your circumstances change; age alone does not determine a suitable investment.',
      );
    }
    return List.unmodifiable(suggestions);
  }
}
