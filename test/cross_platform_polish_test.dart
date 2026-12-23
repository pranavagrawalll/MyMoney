import 'package:flutter_test/flutter_test.dart';
import 'package:mymoney/models/lending_entry.dart';
import 'package:mymoney/services/smart_calculator_engine.dart';
import 'package:mymoney/utils/time_unit.dart';

void main() {
  group('TimeUnit universal conversions', () {
    test('converts between days, weeks, months, and years accurately', () {
      expect(TimeUnit.years.convert(1, target: TimeUnit.months), closeTo(12, 0.001));
      expect(TimeUnit.years.convert(1, target: TimeUnit.weeks), closeTo(52, 0.001));
      expect(TimeUnit.years.convert(1, target: TimeUnit.days), closeTo(365, 0.001));
      expect(TimeUnit.months.convert(24, target: TimeUnit.years), closeTo(2, 0.001));
      expect(TimeUnit.weeks.toWholeMonths(52), 12);
      expect(TimeUnit.days.toWholeMonths(365), 12);
      expect(TimeUnit.years.format(1), '1 Year');
      expect(TimeUnit.years.format(3), '3 Years');
      expect(TimeUnit.months.format(12), '12 Months');
    });
  });

  group('LoanAmortizationResult.calculateForUnit', () {
    test('computes accurate reducing-balance schedule for Days, Weeks, Months, Years', () {
      final monthly = LoanAmortizationResult.calculateForUnit(
        principal: 120000,
        annualRatePercent: 12,
        tenure: 12,
        unit: TimeUnit.months,
      );
      final weekly = LoanAmortizationResult.calculateForUnit(
        principal: 120000,
        annualRatePercent: 12,
        tenure: 52,
        unit: TimeUnit.weeks,
      );
      final daily = LoanAmortizationResult.calculateForUnit(
        principal: 120000,
        annualRatePercent: 12,
        tenure: 365,
        unit: TimeUnit.days,
      );
      final yearly = LoanAmortizationResult.calculateForUnit(
        principal: 120000,
        annualRatePercent: 12,
        tenure: 1,
        unit: TimeUnit.years,
      );

      expect(monthly.schedule.length, 12);
      expect(weekly.schedule.length, 52);
      expect(daily.schedule.length, 365);
      expect(yearly.schedule.length, 1);

      expect(monthly.schedule.last.remainingBalance, 0);
      expect(weekly.schedule.last.remainingBalance, 0);
      expect(daily.schedule.last.remainingBalance, 0);
      expect(yearly.schedule.last.remainingBalance, 0);

      // Higher payment frequency reduces balance faster, so total interest strictly decreases.
      expect(yearly.totalInterest, closeTo(14400.00, 1.0));
      expect(monthly.totalInterest, closeTo(7942.26, 2.0));
      expect(weekly.totalInterest, closeTo(7482.21, 2.0));
      expect(daily.totalInterest, lessThan(weekly.totalInterest));
      expect(yearly.totalInterest, greaterThan(monthly.totalInterest));
      expect(monthly.totalInterest, greaterThan(weekly.totalInterest));
    });

    test('handles zero interest and zero tenure safely', () {
      final zeroRate = LoanAmortizationResult.calculateForUnit(
        principal: 10000,
        annualRatePercent: 0,
        tenure: 10,
        unit: TimeUnit.weeks,
      );
      expect(zeroRate.emi, 1000);
      expect(zeroRate.totalInterest, 0);
      expect(zeroRate.schedule.last.remainingBalance, 0);

      final zeroTenure = LoanAmortizationResult.calculateForUnit(
        principal: 10000,
        annualRatePercent: 9,
        tenure: 0,
        unit: TimeUnit.days,
      );
      expect(zeroTenure.emi, 0);
      expect(zeroTenure.schedule, isEmpty);
    });
  });

  group('SmartCalculatorEngine unit calculators', () {
    test('EMI & SIP work across all TimeUnit options', () {
      final emiWeekly = SmartCalculatorEngine.calculateEmiForUnit(
        principal: 100000,
        annualRatePercent: 10,
        tenure: 52,
        unit: TimeUnit.weeks,
      );
      expect(emiWeekly.monthlyEmi, greaterThan(0));
      expect(emiWeekly.totalInterest, greaterThan(0));
      expect(emiWeekly.totalPayment, closeTo(emiWeekly.principal + emiWeekly.totalInterest, 0.01));

      final sipMonths = SmartCalculatorEngine.calculateSipForUnit(
        periodicAmount: 5000,
        expectedAnnualReturnPercent: 12,
        duration: 120,
        unit: TimeUnit.months,
      );
      final sipYears = SmartCalculatorEngine.calculateSipForUnit(
        periodicAmount: 5000,
        expectedAnnualReturnPercent: 12,
        duration: 10,
        unit: TimeUnit.years,
      );
      expect(sipMonths.estimatedValue, closeTo(sipYears.estimatedValue, 0.01));
    });
  });
}
