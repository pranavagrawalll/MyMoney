import 'package:mymoney/models/investment_transaction.dart';

enum AllocationRiskProfile { conservative, balanced, growth }

enum AllocationTimeHorizon { short, medium, long }

class SmartAllocationPlan {
  final double totalAmount;
  final double emergencyFund;
  final double indexFunds;
  final double gold;
  final double silver;
  final double largeCapStocks;
  final int emergencyMonths;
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
    required this.goldPricePerGram,
    required this.silverPricePerGram,
  });

  factory SmartAllocationPlan.calculate({
    required double amount,
    required double monthlyExpenses,
    required AllocationRiskProfile riskProfile,
    required AllocationTimeHorizon timeHorizon,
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
    final emergency = (expenses * emergencyMonths).clamp(0.0, total);
    final investable = total - emergency;

    final baseEquityWeight = switch (riskProfile) {
      AllocationRiskProfile.conservative => 0.40,
      AllocationRiskProfile.balanced => 0.65,
      AllocationRiskProfile.growth => 0.80,
    };
    final horizonAdjustment = switch (timeHorizon) {
      AllocationTimeHorizon.short => -0.15,
      AllocationTimeHorizon.medium => 0.0,
      AllocationTimeHorizon.long => 0.10,
    };
    final equityWeight = (baseEquityWeight + horizonAdjustment).clamp(
      0.25,
      0.85,
    );
    final baseGoldWeight = switch (riskProfile) {
      AllocationRiskProfile.conservative => 0.20,
      AllocationRiskProfile.balanced => 0.15,
      AllocationRiskProfile.growth => 0.10,
    };
    final goldWeight =
        (baseGoldWeight +
                switch (timeHorizon) {
                  AllocationTimeHorizon.short => 0.05,
                  AllocationTimeHorizon.medium => 0.0,
                  AllocationTimeHorizon.long => -0.03,
                })
            .clamp(0.05, 0.30);
    const silverWeight = 0.05;
    final totalMixWeight = equityWeight + goldWeight + silverWeight;
    final equity = investable * (equityWeight / totalMixWeight);

    return SmartAllocationPlan(
      totalAmount: total,
      emergencyFund: emergency,
      indexFunds: equity * 0.65,
      gold: investable * (goldWeight / totalMixWeight),
      silver: investable * (silverWeight / totalMixWeight),
      largeCapStocks: equity * 0.35,
      emergencyMonths: emergencyMonths,
      goldPricePerGram: _validPrice(goldPricePerGram),
      silverPricePerGram: _validPrice(silverPricePerGram),
    );
  }

  static double? parseAmount(String input) {
    final normalized = input.replaceAll(RegExp(r'[₹,\s]'), '');
    final amount = double.tryParse(normalized);
    return amount != null && amount.isFinite ? amount : null;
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
