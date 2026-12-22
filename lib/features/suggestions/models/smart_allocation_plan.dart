import 'package:mymoney/models/investment_transaction.dart';

enum AllocationRiskProfile { conservative, balanced, growth }

enum AllocationTimeHorizon { short, medium, long }

enum AllocationDurationUnit { days, weeks, months, years }

extension AllocationDurationUnitX on AllocationDurationUnit {
  String get label => switch (this) {
    AllocationDurationUnit.days => 'Days',
    AllocationDurationUnit.weeks => 'Weeks',
    AllocationDurationUnit.months => 'Months',
    AllocationDurationUnit.years => 'Years',
  };

  String singularOrPlural(double value) {
    final isOne = (value - 1).abs() < 0.0001;
    return switch (this) {
      AllocationDurationUnit.days => isOne ? 'day' : 'days',
      AllocationDurationUnit.weeks => isOne ? 'week' : 'weeks',
      AllocationDurationUnit.months => isOne ? 'month' : 'months',
      AllocationDurationUnit.years => isOne ? 'year' : 'years',
    };
  }

  double get daysPerUnit => switch (this) {
    AllocationDurationUnit.days => 1.0,
    AllocationDurationUnit.weeks => 7.0,
    AllocationDurationUnit.months => 30.4375,
    AllocationDurationUnit.years => 365.25,
  };
}

class SmartAllocationPlan {
  final double totalAmount;
  final double emergencyFund;
  final double indexFunds;
  final double gold;
  final double silver;
  final double largeCapStocks;
  final int emergencyMonths;
  final double durationDays;
  final bool prioritizedEmergencyBuffer;
  final double? goldPricePerGram;
  final double? silverPricePerGram;

  const SmartAllocationPlan({
    required this.totalAmount,
    required this.emergencyFund,
    required this.indexFunds,
    required this.gold,
    required this.silver,
    required this.largeCapStocks,
    required this.emergencyMonths,
    required this.durationDays,
    required this.prioritizedEmergencyBuffer,
    required this.goldPricePerGram,
    required this.silverPricePerGram,
  });

  factory SmartAllocationPlan.calculate({
    required double amount,
    required double monthlyExpenses,
    required AllocationRiskProfile riskProfile,
    AllocationTimeHorizon timeHorizon = AllocationTimeHorizon.medium,
    double? durationDays,
    bool prioritizeEmergencyBuffer = false,
    double? goldPricePerGram,
    double? silverPricePerGram,
  }) {
    final total = amount.isFinite && amount > 0 ? amount : 0.0;
    final expenses = monthlyExpenses.isFinite && monthlyExpenses > 0
        ? monthlyExpenses
        : 0.0;
    final emergencyMonths = switch (riskProfile) {
      AllocationRiskProfile.conservative => 6,
      AllocationRiskProfile.balanced => 4,
      AllocationRiskProfile.growth => 3,
    };

    final effectiveDays = durationDays != null && durationDays.isFinite && durationDays > 0
        ? durationDays.clamp(1.0, 36525.0)
        : switch (timeHorizon) {
            AllocationTimeHorizon.short => 365.0,
            AllocationTimeHorizon.medium => 365.25 * 3,
            AllocationTimeHorizon.long => 365.25 * 7,
          };

    // Smooth continuous horizon factor: 0.0 (1 day) -> 1.0 (10+ years).
    // Uses logarithmic scaling across days so 1 week vs 1 month vs 1 year vs 5 years
    // all produce meaningful, distinct weight adjustments.
    final durationYears = effectiveDays / 365.25;
    final shortTermFactor = (1.0 - (durationYears / 5.0)).clamp(0.0, 1.0);
    final longTermFactor = ((durationYears - 1.0) / 9.0).clamp(0.0, 1.0);

    // Proportional baseline weights (always non-zero for every bucket).
    final baseEmergencyWeight = switch (riskProfile) {
      AllocationRiskProfile.conservative => 0.34,
      AllocationRiskProfile.balanced => 0.20,
      AllocationRiskProfile.growth => 0.12,
    };
    final baseIndexWeight = switch (riskProfile) {
      AllocationRiskProfile.conservative => 0.26,
      AllocationRiskProfile.balanced => 0.36,
      AllocationRiskProfile.growth => 0.40,
    };
    final baseLargeCapWeight = switch (riskProfile) {
      AllocationRiskProfile.conservative => 0.14,
      AllocationRiskProfile.balanced => 0.22,
      AllocationRiskProfile.growth => 0.28,
    };
    final baseGoldWeight = switch (riskProfile) {
      AllocationRiskProfile.conservative => 0.18,
      AllocationRiskProfile.balanced => 0.15,
      AllocationRiskProfile.growth => 0.13,
    };
    final baseSilverWeight = switch (riskProfile) {
      AllocationRiskProfile.conservative => 0.08,
      AllocationRiskProfile.balanced => 0.07,
      AllocationRiskProfile.growth => 0.07,
    };

    // Adjust smoothly by exact custom duration in days.
    final emergencyWeight =
        (baseEmergencyWeight + shortTermFactor * 0.22 - longTermFactor * 0.07)
            .clamp(0.05, 0.62);
    final indexWeight =
        (baseIndexWeight - shortTermFactor * 0.10 + longTermFactor * 0.08)
            .clamp(0.08, 0.50);
    final largeCapWeight =
        (baseLargeCapWeight - shortTermFactor * 0.09 + longTermFactor * 0.06)
            .clamp(0.05, 0.38);
    final goldWeight =
        (baseGoldWeight + shortTermFactor * 0.04 - longTermFactor * 0.02)
            .clamp(0.06, 0.28);
    final silverWeight =
        (baseSilverWeight - shortTermFactor * 0.02 + longTermFactor * 0.01)
            .clamp(0.03, 0.12);

    if (prioritizeEmergencyBuffer && expenses > 0) {
      final emergency = (expenses * emergencyMonths).clamp(0.0, total);
      final investable = total - emergency;
      final investWeightSum =
          indexWeight + largeCapWeight + goldWeight + silverWeight;
      return SmartAllocationPlan(
        totalAmount: total,
        emergencyFund: emergency,
        indexFunds: investable * (indexWeight / investWeightSum),
        largeCapStocks: investable * (largeCapWeight / investWeightSum),
        gold: investable * (goldWeight / investWeightSum),
        silver: investable * (silverWeight / investWeightSum),
        emergencyMonths: emergencyMonths,
        durationDays: effectiveDays,
        prioritizedEmergencyBuffer: true,
        goldPricePerGram: _validPrice(goldPricePerGram),
        silverPricePerGram: _validPrice(silverPricePerGram),
      );
    }

    final totalWeight =
        emergencyWeight +
        indexWeight +
        largeCapWeight +
        goldWeight +
        silverWeight;

    return SmartAllocationPlan(
      totalAmount: total,
      emergencyFund: total * (emergencyWeight / totalWeight),
      indexFunds: total * (indexWeight / totalWeight),
      largeCapStocks: total * (largeCapWeight / totalWeight),
      gold: total * (goldWeight / totalWeight),
      silver: total * (silverWeight / totalWeight),
      emergencyMonths: emergencyMonths,
      durationDays: effectiveDays,
      prioritizedEmergencyBuffer: false,
      goldPricePerGram: _validPrice(goldPricePerGram),
      silverPricePerGram: _validPrice(silverPricePerGram),
    );
  }

  static double? parseAmount(String input) {
    final normalized = input.replaceAll(RegExp(r'[₹,\s]'), '');
    final amount = double.tryParse(normalized);
    return amount != null && amount.isFinite ? amount : null;
  }

  static double? parseDurationValue(String input) {
    final normalized = input.replaceAll(RegExp(r'[,\s]'), '');
    final value = double.tryParse(normalized);
    return value != null && value.isFinite && value > 0 ? value : null;
  }

  double get allocatedTotal =>
      emergencyFund + indexFunds + gold + silver + largeCapStocks;

  double percentageOf(double amount) =>
      totalAmount <= 0 ? 0 : amount / totalAmount * 100;

  double? get approximateGoldGrams =>
      goldPricePerGram == null ? null : gold / goldPricePerGram!;

  double? get approximateSilverGrams =>
      silverPricePerGram == null ? null : silver / silverPricePerGram!;

  static double? _validPrice(double? price) =>
      price != null && price.isFinite && price > 0 ? price : null;

  static Map<String, double> recordedPortfolioByCategory(
    Iterable<InvestmentHolding> holdings,
  ) {
    final totals = <String, double>{
      'Emergency / Liquid': 0,
      'Nifty 50 / Index': 0,
      'Gold': 0,
      'Silver': 0,
      'Large-cap stocks': 0,
      'Other recorded holdings': 0,
    };
    for (final holding in holdings) {
      final type = '${holding.assetType} ${holding.assetName}'.toLowerCase();
      final bucket = type.contains('gold')
          ? 'Gold'
          : type.contains('silver')
          ? 'Silver'
          : type.contains('index') ||
                type.contains('nifty') ||
                type.contains('fund')
          ? 'Nifty 50 / Index'
          : type.contains('stock') || type.contains('equity')
          ? 'Large-cap stocks'
          : 'Other recorded holdings';
      totals[bucket] = totals[bucket]! + holding.investedAmount;
    }
    return totals;
  }
}
