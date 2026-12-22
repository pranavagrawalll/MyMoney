import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/suggestions/models/finance_suggestion_snapshot.dart';
import 'package:mymoney/features/suggestions/models/smart_allocation_plan.dart';
import 'package:mymoney/features/suggestions/widgets/smart_allocation_planner_card.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/utils/currency_formatter.dart';

void main() {
  test('every amount from ₹1 gives non-zero proportional split by default', () {
    final inputs = <String, double>{
      '₹1': 1,
      '₹10': 10,
      '₹100': 100,
      '₹500': 500,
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
        monthlyExpenses: 50000, // Large expense should NOT zero out buckets by default.
        riskProfile: AllocationRiskProfile.growth,
        durationDays: 365.25 * 2,
        goldPricePerGram: 7200,
        silverPricePerGram: 90,
      );
      expect(plan.totalAmount, entry.value);
      expect(plan.allocatedTotal, closeTo(entry.value, 0.000001));
      expect(plan.emergencyFund, greaterThan(0));
      expect(plan.indexFunds, greaterThan(0));
      expect(plan.largeCapStocks, greaterThan(0));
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

  test('prioritizeEmergencyBuffer toggle reserves buffer first when enabled', () {
    final plan = SmartAllocationPlan.calculate(
      amount: 100,
      monthlyExpenses: 25000,
      riskProfile: AllocationRiskProfile.growth,
      durationDays: 365,
      prioritizeEmergencyBuffer: true,
    );
    expect(plan.emergencyFund, 100);
    expect(plan.indexFunds, 0);
    expect(plan.gold, 0);
  });

  test('custom durations smoothly shift allocation weights', () {
    final oneWeek = SmartAllocationPlan.calculate(
      amount: 10000,
      monthlyExpenses: 0,
      riskProfile: AllocationRiskProfile.balanced,
      durationDays: 7,
    );
    final oneMonth = SmartAllocationPlan.calculate(
      amount: 10000,
      monthlyExpenses: 0,
      riskProfile: AllocationRiskProfile.balanced,
      durationDays: 30.4375,
    );
    final fiveYears = SmartAllocationPlan.calculate(
      amount: 10000,
      monthlyExpenses: 0,
      riskProfile: AllocationRiskProfile.balanced,
      durationDays: 365.25 * 5,
    );
    final tenYears = SmartAllocationPlan.calculate(
      amount: 10000,
      monthlyExpenses: 0,
      riskProfile: AllocationRiskProfile.balanced,
      durationDays: 365.25 * 10,
    );

    expect(oneWeek.emergencyFund, greaterThan(oneMonth.emergencyFund));
    expect(oneMonth.emergencyFund, greaterThan(fiveYears.emergencyFund));
    expect(fiveYears.emergencyFund, greaterThan(tenYears.emergencyFund));
    expect(tenYears.indexFunds, greaterThan(fiveYears.indexFunds));
    expect(fiveYears.indexFunds, greaterThan(oneWeek.indexFunds));
  });

  testWidgets('planner supports ₹1, Indian formatting, custom durations, and buffer toggle', (
    tester,
  ) async {
    final palette = ThemeController.builtInPresets['Emerald Green']!;
    final snapshot = FinanceSuggestionSnapshot(
      monthlyIncome: 112200,
      monthlyExpense: 50000,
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

    final amountField = find.byKey(const ValueKey('allocation_amount_field'));
    expect(tester.widget<TextField>(amountField).controller!.text, '100');
    for (final entry in <String, String>{
      '₹1': '₹1.00',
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

    // Tap custom duration quick presets.
    for (final preset in ['1 week', '1 month', '5 years']) {
      await tester.tap(find.byKey(ValueKey('duration_preset_$preset')));
      await tester.pump();
      expect(find.textContaining(preset), findsWidgets);
    }

    // Enable emergency buffer priority switch on ₹100 with ₹50,000 expense.
    await tester.enterText(amountField, '100');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('prioritize_emergency_switch')));
    await tester.pump();
    expect(
      find.textContaining('Emergency buffer priority absorbed the full'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
