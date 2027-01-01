import 'package:mymoney/features/suggestions/models/finance_suggestion_snapshot.dart';
import 'package:mymoney/features/suggestions/models/smart_allocation_plan.dart';
import 'package:mymoney/utils/currency_formatter.dart';

enum AssetEducationKind { stocks, ipos, goldSilver, mutualIndexFunds, fdsRds }

class AssetEducationProfile {
  final AssetEducationKind kind;
  final String name;
  final String subtitle;
  final String howItWorks;
  final String riskReturnProfile;
  final String liquidityAndLockIn;
  final String taxCostSnapshotIndia;
  final String bestSuitedHorizon;
  final List<String> checklist;
  final String? explainerVideoUrl;

  static const String explainerVideoDisclaimer =
      'Informational purpose only · Not SEBI-registered financial advice · Market risks apply';

  const AssetEducationProfile({
    required this.kind,
    required this.name,
    required this.subtitle,
    required this.howItWorks,
    required this.riskReturnProfile,
    required this.liquidityAndLockIn,
    required this.taxCostSnapshotIndia,
    required this.bestSuitedHorizon,
    required this.checklist,
    this.explainerVideoUrl,
  });

  static const List<AssetEducationProfile> all = [
    AssetEducationProfile(
      kind: AssetEducationKind.stocks,
      name: 'Stocks',
      subtitle: 'Market risk: higher · Direct ownership in listed companies',
      howItWorks:
          'Buying a share gives you fractional ownership in a publicly listed company. Returns come from price appreciation (which can also be negative) and any declared dividends.',
      riskReturnProfile:
          'High volatility in the short term with company-specific, sector, and broader market risk. Historically, diversified equities have outpaced inflation over multi-year cycles, though outcomes vary widely and capital loss is possible.',
      liquidityAndLockIn:
          'No mandatory lock-in. Shares trade on NSE/BSE during market hours (typically T+1 settlement). Thinly traded small-cap stocks can have wider bid-ask spreads.',
      taxCostSnapshotIndia:
          'Under current Indian rules, equity STT, brokerage, DP, and GST apply. STCG (held <= 12 months) and LTCG (held > 12 months) have distinct rates and annual exemption thresholds—verify latest Union Budget slabs before filing.',
      bestSuitedHorizon: '5+ years (to ride out market drawdowns and business cycles).',
      checklist: [
        'Check revenue growth, debt-to-equity, cash flows, and return on equity.',
        'Compare valuation (P/E, P/B) against peers and historical ranges.',
        'Avoid concentrating too much of your portfolio in a single stock or sector.',
        'Review corporate governance, promoter pledging, and quarterly filings.',
      ],
      explainerVideoUrl:
          'https://sqfmybmrgkjygxnvwwyo.supabase.co/storage/v1/object/public/explainer-videos/stocks_explainer_v5_genz.mp4',
    ),
    AssetEducationProfile(
      kind: AssetEducationKind.ipos,
      name: 'IPOs',
      subtitle: 'Market risk: high · Primary-market share offerings',
      howItWorks:
          'A private company issues shares to the public for the first time (fresh issue for growth, Offer for Sale for existing holders, or both). Retail allotment is via lottery if oversubscribed.',
      riskReturnProfile:
          'Very high uncertainty. Listing-day price swings can be sharp in either direction, and newly listed companies often have limited public track records compared with established peers.',
      liquidityAndLockIn:
          'Application money stays blocked (ASBA/UPI mandate) until allotment. Unallotted funds unlock automatically. Once listed, shares trade normally, though promoter/anchor tranches carry statutory lock-ins.',
      taxCostSnapshotIndia:
          'Application itself has zero brokerage in standard ASBA/UPI flow. Post-listing gains follow equity capital gains rules (STCG/LTCG based on holding period from allotment) plus brokerage/STT on sale.',
      bestSuitedHorizon:
          '3–5+ years if evaluating as a business owner; short-term listing outcomes are unpredictable.',
      checklist: [
        'Read the RHP (Red Herring Prospectus): Fresh Issue vs. OFS split and use of proceeds.',
        'Compare the IPO valuation against listed industry peers.',
        'Check business profitability, customer concentration, and key litigations.',
        'Only apply with money that does not disrupt your monthly bills or emergency fund.',
      ],
      explainerVideoUrl:
          'https://sqfmybmrgkjygxnvwwyo.supabase.co/storage/v1/object/public/explainer-videos/ipos_explainer.mp4',
    ),
    AssetEducationProfile(
      kind: AssetEducationKind.goldSilver,
      name: 'Gold & Silver',
      subtitle: 'Market risk: variable · Store of value & portfolio diversifier',
      howItWorks:
          'You can hold precious metals as physical jewellery/coins/bars, exchange-traded funds (Gold/Silver ETFs), or digital gold products. Each format carries different purity, storage, and spread mechanics.',
      riskReturnProfile:
          'Moderate-to-variable volatility driven by global USD rates, central bank demand, inflation expectations, and INR exchange rates. Silver tends to be more volatile than gold because of industrial demand.',
      liquidityAndLockIn:
          'Gold/Silver ETFs trade during exchange hours (T+1 settlement) with tight spreads. Physical metal can be sold anytime to dealers, but making charges (jewellery) and buy/sell spreads reduce net proceeds.',
      taxCostSnapshotIndia:
          'Physical purchases generally attract 3% GST (plus making charges on jewellery). ETFs carry low annual expense ratios and demat/brokerage charges. Capital gains depend on holding period and current Finance Act rules.',
      bestSuitedHorizon:
          '3–7+ years as a modest diversifier (typically paired with equity and debt).',
      checklist: [
        'Prefer BIS-hallmarked purity for physical metal and check buyback spreads.',
        'Compare physical storage/insurance costs vs. ETF expense ratio and demat fees.',
        'Track USD/INR and global spot trends rather than reacting to single-day spikes.',
        'Keep precious metals as a slice of your allocation rather than the entire portfolio.',
      ],
      explainerVideoUrl:
          'https://sqfmybmrgkjygxnvwwyo.supabase.co/storage/v1/object/public/explainer-videos/gold_silver_explainer.mp4',
    ),
    AssetEducationProfile(
      kind: AssetEducationKind.mutualIndexFunds,
      name: 'Mutual / Index Funds',
      subtitle: 'Market risk: depends on fund · Diversified pooled investing',
      howItWorks:
          'A fund pools money from many investors to buy a diversified basket of stocks, bonds, or both. Index funds passively track a benchmark (e.g., Nifty 50), while active funds aim to select holdings per a mandate.',
      riskReturnProfile:
          'Varies sharply by category: equity funds carry market volatility with higher long-term growth potential; debt and liquid funds aim for steadier accrual with interest-rate/credit risk; hybrid funds blend both.',
      liquidityAndLockIn:
          'Open-ended funds can generally be redeemed any business day at closing NAV (T+1 to T+3 payout). ELSS tax-saver funds have a 3-year lock-in. Some funds charge an exit load for early redemptions.',
      taxCostSnapshotIndia:
          'Direct plans have lower Total Expense Ratios (TER) than Regular plans. Stamp duty (0.005%) applies on purchase. Equity vs. debt taxation differs significantly—check current holding-period slabs before switching.',
      bestSuitedHorizon:
          'Liquid/Short-term debt: days–3 years · Hybrid: 3–5 years · Equity/Index: 5+ years.',
      checklist: [
        'Compare Direct vs. Regular plan TER and tracking difference (for index funds).',
        'Check exit load periods, fund manager/mandate consistency, and top-10 concentration.',
        'Match the fund category to your goal timeline—avoid equity funds for near-term bills.',
        'Review SIPs periodically instead of chasing last year’s top performer.',
      ],
      explainerVideoUrl:
          'https://sqfmybmrgkjygxnvwwyo.supabase.co/storage/v1/object/public/explainer-videos/mutual_funds_explainer.mp4',
    ),
    AssetEducationProfile(
      kind: AssetEducationKind.fdsRds,
      name: 'FDs / RDs',
      subtitle: 'Terms & provider risk · Predictable fixed-tenure deposits',
      howItWorks:
          'A Fixed Deposit (FD) locks a lump sum for a chosen tenure at a stated interest rate. A Recurring Deposit (RD) builds the deposit via fixed monthly contributions over the tenure.',
      riskReturnProfile:
          'Low price volatility with contractually defined interest rates, subject to issuer credit risk. In India, DICGC insures eligible deposits up to ₹5 lakh per depositor per insured bank (principal + interest combined).',
      liquidityAndLockIn:
          'Standard FDs/RDs can usually be broken early, often with a 0.5%–1% interest penalty. Tax-saver 5-year FDs cannot be withdrawn prematurely before lock-in completes.',
      taxCostSnapshotIndia:
          'Interest is generally taxed at your income-tax slab rate (accrued yearly). Banks deduct TDS above statutory annual thresholds unless valid exemption forms apply. Always compare post-tax real return vs. inflation.',
      bestSuitedHorizon:
          'Days to 5 years — ideal for near-term goals and core emergency reserves.',
      checklist: [
        'Verify whether the institution is DICGC-insured and keep total exposure within comfort limits.',
        'Compare compounding frequency, senior-citizen boosts, and premature-withdrawal penalties.',
        'Check post-tax yield against inflation before locking long tenures.',
        'Consider laddering multiple smaller FDs so breaking one preserves rates on the rest.',
      ],
      explainerVideoUrl:
          'https://sqfmybmrgkjygxnvwwyo.supabase.co/storage/v1/object/public/explainer-videos/fds_rds_explainer.mp4',
    ),
  ];

  /// Builds a dynamic, user-specific snapshot callout for this asset category
  /// grounded strictly in the user's saved MyMoney data.
  AssetUserSnapshot buildUserSnapshot({
    required FinanceSuggestionSnapshot snapshot,
    required String currency,
    double? goldPricePerGram,
    double? silverPricePerGram,
    double plannedAmount = 0,
  }) {
    String fmt(double v) =>
        CurrencyFormatter.format(v, currency: currency, decimals: 0);
    String fmt2(double v) =>
        CurrencyFormatter.format(v, currency: currency, decimals: 2);

    final totalInvested = snapshot.holdings.fold<double>(
      0,
      (sum, h) => sum + h.investedAmount,
    );
    final effectivePlanned = plannedAmount > 0
        ? plannedAmount
        : (snapshot.potentialSurplusReference > 0
              ? snapshot.potentialSurplusReference
              : 10000.0);
    final plan = SmartAllocationPlan.calculate(
      amount: effectivePlanned,
      monthlyExpenses: snapshot.monthlyExpense,
      riskProfile: AllocationRiskProfile.balanced,
      goldPricePerGram: goldPricePerGram,
      silverPricePerGram: silverPricePerGram,
    );

    switch (kind) {
      case AssetEducationKind.goldSilver:
        final metalCost = snapshot.holdings
            .where((h) {
              final t = h.assetType.toLowerCase();
              return t.contains('gold') || t.contains('silver');
            })
            .fold<double>(0, (sum, h) => sum + h.investedAmount);
        final metalShare = totalInvested > 0
            ? (metalCost / totalInvested) * 100
            : 0.0;
        final lines = <String>[
          'Recorded Gold/Silver cost basis: ${fmt(metalCost)}'
              '${totalInvested > 0 ? ' (${metalShare.toStringAsFixed(1)}% of recorded portfolio)' : ''}.',
        ];
        final priceParts = <String>[
          if (goldPricePerGram != null && goldPricePerGram > 0)
            'Gold 24K ${fmt2(goldPricePerGram)}/g',
          if (silverPricePerGram != null && silverPricePerGram > 0)
            'Silver 999 ${fmt2(silverPricePerGram)}/g',
        ];
        if (priceParts.isNotEmpty) {
          lines.add('Latest saved rate: ${priceParts.join(' · ')}.');
        } else {
          lines.add(
            'No saved bullion rate cached yet — open Market Watch to sync live rates.',
          );
        }
        final targetMetal = plan.gold + plan.silver;
        lines.add(
          'Illustrative Balanced split on ${fmt(effectivePlanned)}: '
          '${fmt(plan.gold)} Gold + ${fmt(plan.silver)} Silver '
          '(${plan.percentageOf(targetMetal).toStringAsFixed(1)}% combined).',
        );
        return AssetUserSnapshot(
          title: 'Your Snapshot for Gold & Silver',
          highlights: lines,
        );

      case AssetEducationKind.stocks:
      case AssetEducationKind.ipos:
      case AssetEducationKind.mutualIndexFunds:
        final equityCost = snapshot.holdings
            .where((h) {
              final t = h.assetType.toLowerCase();
              return t.contains('stock') ||
                  t.contains('equity') ||
                  t.contains('mutual') ||
                  t.contains('index') ||
                  t.contains('etf') ||
                  t.contains('ipo');
            })
            .fold<double>(0, (sum, h) => sum + h.investedAmount);
        final equityShare = totalInvested > 0
            ? (equityCost / totalInvested) * 100
            : 0.0;
        final targetEquity = plan.indexFunds + plan.largeCapStocks;
        final targetEquityPct = plan.percentageOf(targetEquity);
        final surplusText = snapshot.potentialSurplusReference > 0
            ? 'Monthly surplus reference: ${fmt(snapshot.potentialSurplusReference)}.'
            : 'No positive monthly surplus recorded yet — focus on stabilizing bills first.';
        final specificTarget = switch (kind) {
          AssetEducationKind.mutualIndexFunds =>
            'Index/Fund slice on ${fmt(effectivePlanned)}: ${fmt(plan.indexFunds)} (${plan.percentageOf(plan.indexFunds).toStringAsFixed(1)}%).',
          AssetEducationKind.stocks =>
            'Diversified large-cap slice on ${fmt(effectivePlanned)}: ${fmt(plan.largeCapStocks)} (${plan.percentageOf(plan.largeCapStocks).toStringAsFixed(1)}%).',
          _ =>
            'Keep IPO applications modest relative to your core diversified equity slice (${fmt(targetEquity)} illustrative target).',
        };
        return AssetUserSnapshot(
          title: 'Your Snapshot for $name',
          highlights: [
            'Current equity/fund cost basis: ${fmt(equityCost)}'
                '${totalInvested > 0 ? ' (${equityShare.toStringAsFixed(1)}% of portfolio)' : ' (no equity holdings logged yet)'}.',
            'Balanced target equity exposure: ${targetEquityPct.toStringAsFixed(1)}% (${fmt(targetEquity)} on ${fmt(effectivePlanned)}).',
            '$specificTarget $surplusText',
          ],
        );

      case AssetEducationKind.fdsRds:
        final expense = snapshot.monthlyExpense;
        final balance = snapshot.remainingBalance;
        final threeMonth = expense * 3;
        final sixMonth = expense * 6;
        final coverageMonths = expense > 0
            ? (balance / expense).clamp(0.0, 999.0)
            : 0.0;
        final emergencySlice = plan.emergencyFund;
        final lines = <String>[
          if (expense > 0)
            'Current ledger buffer: ${fmt(balance)} covers ~${coverageMonths.toStringAsFixed(1)} months of logged expenses (3–6 mo range: ${fmt(threeMonth)}–${fmt(sixMonth)}).'
          else
            'Current ledger balance: ${fmt(balance)}. Log monthly expenses to calculate your 3–6 month reserve coverage.',
          if (expense > 0 && balance < threeMonth)
            'Gap to 3-month reserve: ${fmt(threeMonth - balance)}. An illustrative liquid/FD slice of ${fmt(emergencySlice)} from ${fmt(effectivePlanned)} can reinforce it.'
          else if (expense > 0)
            'Your ledger balance meets the 3-month reference; pending bills or goals may still need a separate FD/liquid reserve.',
        ];
        return AssetUserSnapshot(
          title: 'Your Snapshot for FDs / RDs',
          highlights: lines,
        );
    }
  }
}

class AssetUserSnapshot {
  final String title;
  final List<String> highlights;

  const AssetUserSnapshot({required this.title, required this.highlights});
}
