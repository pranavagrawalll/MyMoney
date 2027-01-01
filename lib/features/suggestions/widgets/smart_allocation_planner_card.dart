import 'package:material_ui/material_ui.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/core/motion/motion_tokens.dart';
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
  late final TextEditingController _durationController;
  AllocationRiskProfile _riskProfile = AllocationRiskProfile.balanced;
  AllocationDurationUnit _durationUnit = AllocationDurationUnit.years;
  bool _prioritizeEmergencyBuffer = false;
  double? _goldPricePerGram;
  double? _silverPricePerGram;
  String _priceSource = 'Saved MyMoney prices when available';
  DateTime? _pricesAsOf;
  bool _loadingPrices = true;
  bool _showComparison = false;

  static const _quickDurations =
      <({String label, double value, AllocationDurationUnit unit})>[
        (label: '1 week', value: 1, unit: AllocationDurationUnit.weeks),
        (label: '1 month', value: 1, unit: AllocationDurationUnit.months),
        (label: '6 months', value: 6, unit: AllocationDurationUnit.months),
        (label: '1 year', value: 1, unit: AllocationDurationUnit.years),
        (label: '5 years', value: 5, unit: AllocationDurationUnit.years),
        (label: '10 years', value: 10, unit: AllocationDurationUnit.years),
      ];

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
    _durationController = TextEditingController(text: '3');
    _loadMetalPrices();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _durationController.dispose();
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

  double get _durationValue {
    final parsed = SmartAllocationPlan.parseDurationValue(
      _durationController.text,
    );
    return parsed ?? 1;
  }

  double get _durationDays => _durationValue * _durationUnit.daysPerUnit;

  SmartAllocationPlan get _plan => SmartAllocationPlan.calculate(
    amount: _amount,
    monthlyExpenses: widget.snapshot.monthlyExpense,
    riskProfile: _riskProfile,
    durationDays: _durationDays,
    prioritizeEmergencyBuffer: _prioritizeEmergencyBuffer,
    goldPricePerGram: _goldPricePerGram,
    silverPricePerGram: _silverPricePerGram,
  );

  String _formatInputAmount(double amount) {
    if (!amount.isFinite || amount <= 0) return '0';
    return amount.round().toString();
  }

  String _formatDurationLabel() {
    final value = _durationValue;
    final formattedValue = value == value.roundToDouble()
        ? value.round().toString()
        : value.toStringAsFixed(1);
    return '$formattedValue ${_durationUnit.singularOrPlural(value)}';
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

  void _applyQuickDuration(double value, AllocationDurationUnit unit) {
    final formatted = value == value.roundToDouble()
        ? value.round().toString()
        : value.toString();
    setState(() {
      _durationController.text = formatted;
      _durationUnit = unit;
      _showComparison = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final plan = _plan;
    final durationLabel = _formatDurationLabel();
    final isDurationZeroedByBuffer =
        _prioritizeEmergencyBuffer &&
        widget.snapshot.monthlyExpense > 0 &&
        plan.emergencyFund >= plan.totalAmount &&
        plan.totalAmount > 0;

    final liquidGlass = LiquidGlassScope.of(context);
    final inner = Padding(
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
              'Planning illustration only. Every positive amount (even ₹1) receives a proportional split across your chosen risk profile and custom time period. Review upcoming bills and obligations before investing.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            TextField(
              key: const ValueKey('allocation_amount_field'),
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
                final isCompact =
                    constraints.maxWidth.isFinite && constraints.maxWidth < 520;
                final riskField = DropdownButtonFormField<AllocationRiskProfile>(
                  key: const ValueKey('allocation_risk_dropdown'),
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
                );

                final durationRow = Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: TextField(
                        key: const ValueKey('allocation_duration_field'),
                        controller: _durationController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) =>
                            setState(() => _showComparison = false),
                        decoration: const InputDecoration(
                          labelText: 'Time period',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 6,
                      child: DropdownButtonFormField<AllocationDurationUnit>(
                        key: const ValueKey('allocation_duration_unit'),
                        isExpanded: true,
                        initialValue: _durationUnit,
                        decoration: const InputDecoration(
                          labelText: 'Unit',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: AllocationDurationUnit.values
                            .map(
                              (unit) => DropdownMenuItem(
                                value: unit,
                                child: Text(unit.label),
                              ),
                            )
                            .toList(),
                        onChanged: (value) => setState(() {
                          _durationUnit = value ?? _durationUnit;
                          _showComparison = false;
                        }),
                      ),
                    ),
                  ],
                );

                if (isCompact) {
                  return Column(
                    children: [
                      riskField,
                      const SizedBox(height: 10),
                      durationRow,
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(flex: 5, child: riskField),
                    const SizedBox(width: 10),
                    Expanded(flex: 7, child: durationRow),
                  ],
                );
              },
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final preset in _quickDurations)
                  ChoiceChip(
                    key: ValueKey('duration_preset_${preset.label}'),
                    label: Text(preset.label),
                    visualDensity: VisualDensity.compact,
                    selected:
                        _durationUnit == preset.unit &&
                        (_durationValue - preset.value).abs() < 0.001,
                    onSelected: (_) =>
                        _applyQuickDuration(preset.value, preset.unit),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            SwitchListTile.adaptive(
              key: const ValueKey('prioritize_emergency_switch'),
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text(
                'Prioritize 3–6 month emergency buffer first',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                _prioritizeEmergencyBuffer
                    ? widget.snapshot.monthlyExpense > 0
                          ? 'Reserves up to ${plan.emergencyMonths} months of recorded expenses before splitting the rest.'
                          : 'No monthly expense recorded yet, so all amounts stay proportionally split.'
                    : 'Off (default): keeps a proportional split across all buckets even for small amounts.',
                style: theme.textTheme.bodySmall,
              ),
              value: _prioritizeEmergencyBuffer,
              onChanged: (value) => setState(() {
                _prioritizeEmergencyBuffer = value;
                _showComparison = false;
              }),
            ),
            if (isDurationZeroedByBuffer)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer.withValues(
                    alpha: 0.45,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Emergency buffer priority absorbed the full ${_money(plan.totalAmount)}. Turn off the switch above to see a proportional split across all buckets.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            const SizedBox(height: 8),
            Text(
              'Illustrative allocation of ${_money(plan.totalAmount)}',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              '${_riskLabel(_riskProfile)} profile • $durationLabel (${plan.durationDays.round()} days)',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            _allocationBar(theme, plan),
            const SizedBox(height: 8),
            _allocationRow(
              'Emergency fund / liquid FD',
              plan.emergencyFund,
              '${_percent(plan.emergencyFund)} • ${_prioritizeEmergencyBuffer && widget.snapshot.monthlyExpense > 0 ? '${plan.emergencyMonths}-month buffer priority' : 'proportional liquidity reserve for $durationLabel'}',
              const Color(0xFF064635),
            ),
            _allocationRow(
              'Nifty 50 / index funds',
              plan.indexFunds,
              '${_percent(plan.indexFunds)} • broad-market exposure; review index and fund costs',
              const Color(0xFF157A5C),
            ),
            _allocationRow(
              'Diversified large-cap stocks',
              plan.largeCapStocks,
              '${_percent(plan.largeCapStocks)} • informational purpose: diversified large-cap watchlists such as NIFTY 50 constituents; not a buy list',
              const Color(0xFF2E9C7B),
            ),
            _allocationRow(
              'Gold (24K / Gold ETF)',
              plan.gold,
              '${_percent(plan.gold)} • ${_quantity(plan.approximateGoldGrams, 'g')} at ${_priceLabel(_goldPricePerGram)}',
              const Color(0xFFC59B27),
            ),
            _allocationRow(
              'Silver',
              plan.silver,
              '${_percent(plan.silver)} • ${_quantity(plan.approximateSilverGrams, 'g')} at ${_priceLabel(_silverPricePerGram)}',
              const Color(0xFF7B8794),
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
            AnimatedSize(
              duration: MotionTokens.resolveDuration(
                context,
                MotionTokens.normal,
              ),
              curve: Curves.easeOutCubic,
              child: _showComparison
                  ? _portfolioComparison(plan)
                  : const SizedBox.shrink(),
            ),
            const SizedBox(height: 8),
            Text(
              'Allocation weights are for informational purposes only, not recommendations. Ideas such as NIFTYBEES and broad large-cap categories are examples only. MyMoney does not guarantee returns or provide SEBI-registered personalized advice. Market prices, taxes, fees, liquidity, and product risks may differ.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
    );
    if (liquidGlass) {
      return LiquidGlassSurface(
        borderRadius: BorderRadius.circular(18),
        tintColor: theme.colorScheme.surface,
        accentColor: theme.colorScheme.primary,
        borderColorOverride: theme.colorScheme.primary.withValues(alpha: 0.30),
        child: inner,
      );
    }
    return Card(
      margin: EdgeInsets.zero,
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: theme.colorScheme.primary.withValues(alpha: .3),
        ),
      ),
      child: inner,
    );
  }

  Widget _allocationBar(ThemeData theme, SmartAllocationPlan plan) {
    final segments = <(double, Color)>[
      (plan.emergencyFund, const Color(0xFF064635)),
      (plan.indexFunds, const Color(0xFF157A5C)),
      (plan.largeCapStocks, const Color(0xFF2E9C7B)),
      (plan.gold, const Color(0xFFC59B27)),
      (plan.silver, const Color(0xFF7B8794)),
    ];
    final total = plan.allocatedTotal;
    if (total <= 0) {
      return Container(
        height: 8,
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(999),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: 8,
        child: Row(
          children: [
            for (final (amount, color) in segments)
              if (amount > 0)
                Expanded(
                  flex: (amount / total * 1000).round().clamp(1, 1000),
                  child: AnimatedContainer(
                    duration: MotionTokens.resolveDuration(
                      context,
                      MotionTokens.fast,
                    ),
                    color: color,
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

  String _quantity(double? quantity, String unit) {
    if (quantity == null) return 'approximate quantity unavailable';
    final decimals = quantity > 0 && quantity < 0.01 ? 4 : 2;
    return '${quantity.toStringAsFixed(decimals)} $unit approx.';
  }

  Widget _allocationRow(
    String title,
    double amount,
    String detail,
    Color dotColor,
  ) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 5, right: 8),
            child: Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
          ),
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
