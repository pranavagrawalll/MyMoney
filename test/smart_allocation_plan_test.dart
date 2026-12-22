import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/suggestions/models/finance_suggestion_snapshot.dart';
import 'package:mymoney/features/suggestions/models/smart_allocation_plan.dart';
import 'package:mymoney/features/suggestions/widgets/smart_allocation_planner_card.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/utils/currency_formatter.dart';

void main() {
  test('planner calculates exact positive and comma-formatted amounts', () {
    final inputs = <String, double>{
      '₹100': 100,
      '₹5,000': 5000,
      '99,999': 99999,
      '10,00,000': 1000000,
      ' ₹ 1 0 , 0 0 0 ': 10000,
    };

    for (final entry in inputs.entries) {
      final parsed = SmartAllocationPlan.parseAmount(entry.key);
      expect(parsed, entry.value, reason: 'Failed to parse ${entry.key}');
      final plan = SmartAllocationPlan.calculate(
        amount: parsed!,
        monthlyExpenses: 0,
        riskProfile: AllocationRiskProfile.balanced,
        timeHorizon: AllocationTimeHorizon.medium,
        goldPricePerGram: 7200,
        silverPricePerGram: 90,
      );
      expect(plan.totalAmount, entry.value);
      expect(plan.allocatedTotal, closeTo(entry.value, 0.000001));
      expect(plan.gold, greaterThan(0));
      expect(plan.silver, greaterThan(0));
      expect(plan.approximateGoldGrams, greaterThan(0));
      expect(plan.approximateSilverGrams, greaterThan(0));
    }

    expect(SmartAllocationPlan.parseAmount(''), isNull);
    expect(SmartAllocationPlan.parseAmount('₹'), isNull);
    expect(CurrencyFormatter.format(10000, decimals: 2), '₹10,000.00');
    expect(CurrencyFormatter.format(150000, decimals: 2), '₹1,50,000.00');
    expect(CurrencyFormatter.format(1000000, decimals: 2), '₹10,00,000.00');
  });

  testWidgets('planner refreshes its Indian-formatted summary on edits', (
    tester,
  ) async {
    final palette = ThemeController.builtInPresets['Emerald Green']!;
    final snapshot = FinanceSuggestionSnapshot(
      monthlyIncome: 0,
      monthlyExpense: 0,
      remainingBalance: 100,
      categorySpending: const {},
      budget: null,
      activeMandates: const [],
      holdings: const [],
      investmentActivityCount: 0,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(palette, Brightness.light),
        home: Scaffold(
          body: SingleChildScrollView(
            child: SmartAllocationPlannerCard(
              snapshot: snapshot,
              currency: '₹',
            ),
          ),
        ),
      ),
    );

    final amountField = find.byType(TextField).first;
    expect(tester.widget<TextField>(amountField).controller!.text, '100');
    for (final entry in <String, String>{
      '₹100': '₹100.00',
      '₹5,000': '₹5,000.00',
      '99,999': '₹99,999.00',
      '10,00,000': '₹10,00,000.00',
    }.entries) {
      await tester.enterText(amountField, entry.key);
      await tester.pump();
      expect(
        find.text('Illustrative allocation of ${entry.value}'),
        findsOneWidget,
      );
    }
    expect(tester.takeException(), isNull);
  });
}
