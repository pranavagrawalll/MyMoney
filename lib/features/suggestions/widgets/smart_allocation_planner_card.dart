import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/suggestions/models/finance_suggestion_snapshot.dart';
import 'package:mymoney/features/suggestions/models/smart_allocation_plan.dart';
import 'package:mymoney/services/investment_historical_price_service.dart';
import 'package:mymoney/services/market_price_service.dart';
import 'package:mymoney/utils/currency_formatter.dart';

class SmartAllocationPlannerCard extends StatefulWidget {
  final FinanceSuggestionSnapshot snapshot;
  final String currency;

  const SmartAllocationPlannerCard({
    super.key,
    required this.snapshot,
    required this.currency,
  });

  @override
  State<SmartAllocationPlannerCard> createState() =>
      _SmartAllocationPlannerCardState();
}

class _SmartAllocationPlannerCardState
    extends State<SmartAllocationPlannerCard> {
  late final TextEditingController _amountController;
  AllocationRiskProfile _riskProfile = AllocationRiskProfile.balanced;
  AllocationTimeHorizon _timeHorizon = AllocationTimeHorizon.medium;
  double? _goldPricePerGram;
  double? _silverPricePerGram;
  String _priceSource = 'Saved MyMoney prices when available';
  DateTime? _pricesAsOf;
  bool _loadingPrices = true;
  bool _showComparison = false;

  @override
  void initState() {
    super.initState();
    final snapshot = widget.snapshot;
    final initialAmount = snapshot.potentialSurplusReference > 0
        ? snapshot.potentialSurplusReference
        : snapshot.remainingBalance;
    _amountController = TextEditingController(
      text: _formatInputAmount(initialAmount > 0 ? initialAmount : 0),
    );
    _loadMetalPrices();
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _loadMetalPrices() async {
    final market = MarketPriceService();
    final history = InvestmentHistoricalPriceService();
    try {
      final live = await market.fetchIndianGoldSilver();
      if (!mounted) return;
      setState(() {
        _goldPricePerGram = live.goldBuy;
        _silverPricePerGram = live.silverBuy;
        _priceSource = live.source;
        _pricesAsOf = live.asOf;
        _loadingPrices = false;
      });
      return;
    } catch (_) {
      try {
        final saved = await Future.wait([
          history.readStoredSeries(assetType: 'Gold', purity: '24K'),
          history.readStoredSeries(assetType: 'Silver', purity: '999'),
        ]);
        final gold = saved[0].where((point) => point.price > 0).toList();
        final silver = saved[1].where((point) => point.price > 0).toList();
        if (!mounted) return;
        setState(() {
          _goldPricePerGram = gold.isEmpty ? null : gold.last.price;
          _silverPricePerGram = silver.isEmpty ? null : silver.last.price;
          _pricesAsOf =
              [
                if (gold.isNotEmpty) gold.last.date,
                if (silver.isNotEmpty) silver.last.date,
              ].fold<DateTime?>(null, (latest, date) {
                if (latest == null || date.isAfter(latest)) return date;
                return latest;
              });
          _priceSource = 'Last-saved MyMoney price';
          _loadingPrices = false;
        });
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _priceSource = 'No live or saved price available';
          _loadingPrices = false;
        });
      }
    } finally {
      market.close();
      history.close();
    }
  }

  double get _amount {
    final parsed = SmartAllocationPlan.parseAmount(_amountController.text);
    return parsed != null && parsed.isFinite && parsed > 0 ? parsed : 0;
  }

  SmartAllocationPlan get _plan => SmartAllocationPlan.calculate(
    amount: _amount,
    monthlyExpenses: widget.snapshot.monthlyExpense,
    riskProfile: _riskProfile,
    timeHorizon: _timeHorizon,
    goldPricePerGram: _goldPricePerGram,
    silverPricePerGram: _silverPricePerGram,
  );

  String _formatInputAmount(double amount) {
    if (!amount.isFinite || amount <= 0) return '0';
    return amount.round().toString();
  }

  String _money(double amount) =>
      CurrencyFormatter.format(amount, currency: widget.currency, decimals: 2);

  String _percent(double amount) =>
      '${_plan.percentageOf(amount).toStringAsFixed(1)}%';

  String _riskLabel(AllocationRiskProfile profile) => switch (profile) {
    AllocationRiskProfile.conservative => 'Conservative',
    AllocationRiskProfile.balanced => 'Balanced',
    AllocationRiskProfile.growth => 'Growth',
  };

  String _horizonLabel(AllocationTimeHorizon horizon) => switch (horizon) {
    AllocationTimeHorizon.short => 'Short < 2y',
    AllocationTimeHorizon.medium => 'Medium 2–5y',
    AllocationTimeHorizon.long => 'Long 5y+',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final plan = _plan;
    return Card(
      margin: EdgeInsets.zero,
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: theme.colorScheme.primary.withValues(alpha: .3),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.auto_graph_rounded,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Smart Allocation Planner (Based on Your Live Balance)',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Planning illustration only. The starting amount uses your recorded monthly surplus when positive, otherwise your current ledger balance. Review upcoming bills and obligations before investing.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => setState(() => _showComparison = false),
              decoration: InputDecoration(
                labelText: 'Amount to plan (${widget.currency})',
                prefixText: widget.currency,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) {
                final fieldWidth = constraints.maxWidth.isFinite
                    ? constraints.maxWidth < 460
                          ? constraints.maxWidth
                          : (constraints.maxWidth - 10) / 2
                    : 220.0;
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    SizedBox(
                      width: fieldWidth,
                      child: DropdownButtonFormField<AllocationRiskProfile>(
                        isExpanded: true,
                        initialValue: _riskProfile,
                        decoration: const InputDecoration(
                          labelText: 'Risk profile',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: AllocationRiskProfile.values
                            .map(
                              (profile) => DropdownMenuItem(
                                value: profile,
                                child: Text(_riskLabel(profile)),
                              ),
                            )
                            .toList(),
                        onChanged: (value) => setState(() {
                          _riskProfile = value ?? _riskProfile;
                          _showComparison = false;
                        }),
                      ),
                    ),
                    SizedBox(
                      width: fieldWidth,
                      child: DropdownButtonFormField<AllocationTimeHorizon>(
                        isExpanded: true,
                        initialValue: _timeHorizon,
                        decoration: const InputDecoration(
                          labelText: 'Time horizon',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: AllocationTimeHorizon.values
                            .map(
                              (horizon) => DropdownMenuItem(
                                value: horizon,
                                child: Text(_horizonLabel(horizon)),
                              ),
                            )
                            .toList(),
                        onChanged: (value) => setState(() {
                          _timeHorizon = value ?? _timeHorizon;
                          _showComparison = false;
                        }),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 14),
            Text(
              'Illustrative allocation of ${_money(plan.totalAmount)}',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            _allocationRow(
              'Emergency fund / liquid FD',
              plan.emergencyFund,
              '${_percent(plan.emergencyFund)} • ${plan.emergencyMonths}-month buffer using your recorded monthly expenses',
            ),
            _allocationRow(
              'Nifty 50 / index funds',
              plan.indexFunds,
              '${_percent(plan.indexFunds)} • broad-market exposure; review index and fund costs',
            ),
            _allocationRow(
              'Diversified large-cap stocks',
              plan.largeCapStocks,
              '${_percent(plan.largeCapStocks)} • educational ideas: diversified large-cap watchlists such as NIFTY 50 constituents; not a buy list',
            ),
            _allocationRow(
              'Gold (24K / Gold ETF)',
              plan.gold,
              '${_percent(plan.gold)} • ${_quantity(plan.approximateGoldGrams, 'g')} at ${_priceLabel(_goldPricePerGram)}',
            ),
            _allocationRow(
              'Silver',
              plan.silver,
              '${_percent(plan.silver)} • ${_quantity(plan.approximateSilverGrams, 'g')} at ${_priceLabel(_silverPricePerGram)}',
            ),
            const SizedBox(height: 6),
            Text(
              _loadingPrices
                  ? 'Checking live metal prices; last-saved MyMoney prices are used if the live source is unavailable…'
                  : 'Price source: $_priceSource${_pricesAsOf == null ? '' : ' • ${_pricesAsOf!.toLocal().toString().substring(0, 10)}'}',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () =>
                  setState(() => _showComparison = !_showComparison),
              icon: const Icon(Icons.compare_arrows_rounded),
              label: Text(
                _showComparison
                    ? 'Hide recorded portfolio comparison'
                    : 'Compare with recorded portfolio',
              ),
            ),
            if (_showComparison) _portfolioComparison(plan),
            const SizedBox(height: 8),
            Text(
              'Allocation weights are educational examples, not recommendations. Ideas such as NIFTYBEES and broad large-cap categories are examples only. MyMoney does not guarantee returns or provide SEBI-registered personalized advice. Market prices, taxes, fees, liquidity, and product risks may differ.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _priceLabel(double? price) => price == null
      ? 'price unavailable'
      : '${widget.currency}${price.toStringAsFixed(2)}/g';

  String _quantity(double? quantity, String unit) => quantity == null
      ? 'approximate quantity unavailable'
      : '${quantity.toStringAsFixed(2)} $unit approx.';

  Widget _allocationRow(String title, double amount, String detail) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(detail, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            _money(amount),
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }

  Widget _portfolioComparison(SmartAllocationPlan plan) {
    final theme = Theme.of(context);
    final recorded = SmartAllocationPlan.recordedPortfolioByCategory(
      widget.snapshot.holdings,
    );
    final targets = <String, double>{
      'Emergency / Liquid': plan.emergencyFund,
      'Nifty 50 / Index': plan.indexFunds,
      'Gold': plan.gold,
      'Silver': plan.silver,
      'Large-cap stocks': plan.largeCapStocks,
      'Other recorded holdings': 0,
    };
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recorded purchase cost vs this target',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          for (final entry in targets.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Text(
                '${entry.key}: recorded ${_money(recorded[entry.key] ?? 0)} • target ${_money(entry.value)}',
              ),
            ),
          Text(
            'Recorded values use holdings cost basis, not current market valuation. Emergency cash cannot be identified from investment holdings alone.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
