import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/suggestions/models/finance_suggestion_snapshot.dart';
import 'package:mymoney/services/investment_historical_price_service.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/app_animations.dart';

enum _SuggestionSection { save, grow }

class HistoricalMarketTrend {
  final String assetType;
  final DateTime startDate;
  final DateTime endDate;
  final double changePercent;
  final String source;

  const HistoricalMarketTrend({
    required this.assetType,
    required this.startDate,
    required this.endDate,
    required this.changePercent,
    required this.source,
  });
}

class SuggestionsScreen extends StatefulWidget {
  final ThemePalette palette;
  final FinanceSuggestionSnapshot snapshot;
  final String currency;
  final VoidCallback onOpenBudget;
  final VoidCallback onOpenAutopay;
  final ValueChanged<String> onOpenCategory;
  final VoidCallback onOpenTransactions;
  final VoidCallback onOpenTerms;
  final Future<List<HistoricalMarketTrend>> Function()? loadHistoricalTrends;

  const SuggestionsScreen({
    super.key,
    required this.palette,
    required this.snapshot,
    required this.currency,
    required this.onOpenBudget,
    required this.onOpenAutopay,
    required this.onOpenCategory,
    required this.onOpenTransactions,
    required this.onOpenTerms,
    this.loadHistoricalTrends,
  });

  @override
  State<SuggestionsScreen> createState() => _SuggestionsScreenState();
}

class _SuggestionsScreenState extends State<SuggestionsScreen> {
  _SuggestionSection _section = _SuggestionSection.save;
  InvestmentHistoricalPriceService? _historicalPriceService;
  late Future<List<HistoricalMarketTrend>> _historicalTrends;
  bool _historyLoaded = false;

  @override
  void dispose() {
    _historicalPriceService?.close();
    super.dispose();
  }

  void _reloadHistoricalTrends() {
    _historicalTrends =
        widget.loadHistoricalTrends?.call() ?? _readStoredHistoricalTrends();
  }

  void _loadHistoricalTrends() {
    if (widget.loadHistoricalTrends == null &&
        _historicalPriceService == null) {
      _historicalPriceService = InvestmentHistoricalPriceService();
    }
    _historyLoaded = true;
    _reloadHistoricalTrends();
  }

  Future<List<HistoricalMarketTrend>> _readStoredHistoricalTrends() async {
    final service = _historicalPriceService;
    if (service == null) return const [];
    try {
      final now = DateTime.now();
      final since = DateTime(now.year - 1, now.month, now.day);
      final series = await Future.wait([
        service.readStoredSeries(
          assetType: 'Gold',
          purity: '24K',
          from: since,
          to: now,
        ),
        service.readStoredSeries(
          assetType: 'Silver',
          purity: '999',
          from: since,
          to: now,
        ),
      ]);
      final trends = <HistoricalMarketTrend>[];
      for (final (index, assetType) in ['Gold', 'Silver'].indexed) {
        final points = series[index]
            .where((point) => !point.isIntraday && point.price > 0)
            .toList();
        if (points.length < 2) continue;
        final first = points.first;
        final last = points.last;
        trends.add(
          HistoricalMarketTrend(
            assetType: assetType,
            startDate: first.date,
            endDate: last.date,
            changePercent: ((last.price - first.price) / first.price) * 100,
            source: last.source,
          ),
        );
      }
      return trends;
    } catch (_) {
      return const [];
    }
  }

  void _refreshHistoricalTrends() {
    setState(_reloadHistoricalTrends);
  }

  String money(double value) => '${widget.currency}${value.toStringAsFixed(0)}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Suggestions',
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: widget.palette.accent,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Ideas grounded in the records saved in this account.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 18),
              SegmentedButton<_SuggestionSection>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: _SuggestionSection.save,
                    icon: Icon(Icons.savings_outlined),
                    label: Text('Save More'),
                  ),
                  ButtonSegment(
                    value: _SuggestionSection.grow,
                    icon: Icon(Icons.trending_up_rounded),
                    label: Text('Grow Money'),
                  ),
                ],
                selected: {_section},
                onSelectionChanged: (value) {
                  setState(() {
                    _section = value.first;
                    if (_section == _SuggestionSection.grow &&
                        !_historyLoaded) {
                      _loadHistoricalTrends();
                    }
                  });
                },
              ),
              const SizedBox(height: 16),
              AnimatedSwitcher(
                duration: MotionTokens.normal,
                switchInCurve: Curves.easeOutCubic,
                child: _section == _SuggestionSection.save
                    ? _saveSection(key: const ValueKey('save_more_section'))
                    : _growSection(key: const ValueKey('grow_money_section')),
              ),
              TextButton.icon(
                onPressed: widget.onOpenTerms,
                icon: const Icon(Icons.policy_outlined),
                label: const Text('Read Terms & Risk Disclosure'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _saveSection({required Key key}) {
    final snapshot = widget.snapshot;
    final savingsRate = snapshot.savingsRatePercent;
    final topCategories = snapshot.topCategories;
    final upcoming = snapshot.activeMandates.where((mandate) {
      final days = mandate.daysUntilDebit();
      return days >= 0 && days <= 30;
    }).toList();
    final upcomingTotal = upcoming.fold<double>(
      0,
      (total, item) => total + item.amount,
    );
    return Column(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _metricCard(
          icon: Icons.insights_rounded,
          title: 'This month, so far',
          body:
              'Tracked income ${money(snapshot.monthlyIncome)} · tracked spending ${money(snapshot.monthlyExpense)}.',
          footnote: savingsRate == null
              ? 'Add income records to calculate a personal savings rate.'
              : 'Recorded savings rate: ${savingsRate.toStringAsFixed(1)}% (income less recorded spending).',
        ),
        const SizedBox(height: 10),
        if (topCategories.isEmpty)
          _metricCard(
            icon: Icons.category_outlined,
            title: 'Category insights will appear here',
            body: 'Add a few non-emergency expense records this month to get category-specific ideas.',
          )
        else
          ...topCategories.asMap().entries.map((entry) {
            final item = entry.value;
            final illustrativeCut = item.value * 0.10;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _metricCard(
                icon: Icons.tune_rounded,
                title: 'Review ${item.key}',
                body:
                    'You recorded ${money(item.value)} in ${item.key} this month. A self-chosen 10% reduction would free about ${money(illustrativeCut)}; this is arithmetic, not a promised saving.',
                actionLabel: 'Review category',
                onAction: () => widget.onOpenCategory(item.key),
              ),
            );
          }),
        const SizedBox(height: 2),
        _metricCard(
          icon: Icons.account_balance_wallet_outlined,
          title: snapshot.budget == null
              ? 'Set a safe-to-spend limit'
              : 'Budget buffer',
          body: snapshot.budget == null
              ? 'Create a budget to compare this month’s spending with a limit you choose.'
              : '${snapshot.budget!.name} has ${money(snapshot.budget!.remaining)} remaining of ${money(snapshot.budget!.amount)}. Review the planner before discretionary spending.',
          actionLabel: 'Open Budget Planner',
          onAction: widget.onOpenBudget,
        ),
        const SizedBox(height: 10),
        _metricCard(
          icon: Icons.local_fire_department_outlined,
          title: 'Build a mindful-spending habit',
          body: snapshot.loggedSpendingDays == 0
              ? 'No regular expenses are recorded for this month yet. Log purchases as they happen, then choose a low-spend day to work toward.'
              : 'You recorded regular expenses on ${snapshot.loggedSpendingDays} day(s) this month. Try planning one lower-spend day and log purchases as they happen.',
          footnote: 'This counts recorded spending days only; a day without an entry is not proof that no spending occurred.',
          actionLabel: 'Review transactions',
          onAction: widget.onOpenTransactions,
        ),
        const SizedBox(height: 10),
        _metricCard(
          icon: Icons.event_repeat_rounded,
          title: 'Upcoming recurring debits',
          body: upcoming.isEmpty
              ? 'No active autopay debit is recorded for the next 30 days. Confirm that your recurring bills are up to date.'
              : '${upcoming.length} active debit(s) are due in 30 days, totalling ${money(upcomingTotal)} based on your saved mandates.',
          actionLabel: 'Review Autopay',
          onAction: widget.onOpenAutopay,
        ),
        const SizedBox(height: 10),
        _metricCard(
          icon: Icons.shield_outlined,
          title: 'Emergency buffer reference',
          body:
              'Three times this month’s tracked spending is ${money(snapshot.emergencyBufferReference)}. Treat this as a planning reference—not a personalized target—and adjust it for your needs.',
          footnote: snapshot.remainingBalance > 0
              ? 'Current ledger balance: ${money(snapshot.remainingBalance)}. It may already be needed for bills or obligations.'
              : 'Add or review account balances to see the current ledger balance.',
          actionLabel: 'Plan a buffer in Budget Planner',
          onAction: widget.onOpenBudget,
        ),
      ],
    );
  }

  Widget _growSection({required Key key}) {
    final snapshot = widget.snapshot;
    const categories =
        <({String name, String risk, String notes, IconData icon})>[
          (
            name: 'Stocks',
            risk: 'Market risk: higher',
            notes: 'Ownership in listed companies; prices can fluctuate and losses are possible.',
            icon: Icons.show_chart_rounded,
          ),
          (
            name: 'IPOs',
            risk: 'Market risk: high',
            notes: 'New listings can be volatile; an offer price is not a guarantee of later value.',
            icon: Icons.rocket_launch_outlined,
          ),
          (
            name: 'Gold & Silver',
            risk: 'Market risk: variable',
            notes: 'Commodity prices move; spreads, storage, product structure, and taxes can matter.',
            icon: Icons.workspace_premium_outlined,
          ),
          (
            name: 'Mutual / Index Funds',
            risk: 'Market risk: depends on fund',
            notes: 'Diversification does not remove market risk; check costs, mandate, and time horizon.',
            icon: Icons.donut_small_rounded,
          ),
          (
            name: 'FDs / RDs',
            risk: 'Terms and provider risk',
            notes: 'Review rate, lock-in, premature withdrawal terms, provider protection, and tax treatment.',
            icon: Icons.account_balance_outlined,
          ),
        ];
    final invested = snapshot.holdings.fold<double>(
      0,
      (sum, holding) => sum + holding.investedAmount,
    );
    return Column(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _riskBanner(),
        const SizedBox(height: 12),
        _metricCard(
          icon: Icons.account_balance_wallet_rounded,
          title: 'Surplus reference, not an investable amount',
          body:
              'Current ledger balance: ${money(snapshot.remainingBalance)}. A simple monthly surplus reference is ${money(snapshot.potentialSurplusReference)} (the lower of positive monthly net and ledger balance). Keep near-term bills and an emergency buffer aside first.',
          footnote: 'This arithmetic does not consider your goals, debts, dependants, tax position, or risk capacity.',
        ),
        const SizedBox(height: 10),
        _metricCard(
          icon: Icons.pie_chart_outline_rounded,
          title: 'Portfolio recorded in MyMoney',
          body: snapshot.holdings.isEmpty
              ? 'No active holdings are recorded yet.'
              : '${snapshot.holdings.length} holding(s) with recorded purchase cost of ${money(invested)}. This is cost-basis data, not a live valuation.',
          footnote: 'No live market valuation or return estimate is used in these suggestions.',
        ),
        const SizedBox(height: 10),
        _historicalMarketSummary(),
        const SizedBox(height: 12),
        Text(
          'Learn about broad asset categories',
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        ...categories.asMap().entries.map((entry) {
          final item = entry.value;
          return Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: AnimatedEntrance(
              index: entry.key,
              child: _metricCard(
                icon: item.icon,
                title: item.name,
                body: item.notes,
                footnote: item.risk,
              ),
            ),
          );
        }),
        const SizedBox(height: 4),
        _riskBanner(),
      ],
    );
  }

  Widget
  _historicalMarketSummary() => FutureBuilder<List<HistoricalMarketTrend>>(
    future: _historicalTrends,
    builder: (context, result) {
      if (result.connectionState == ConnectionState.waiting) {
        return _metricCard(
          icon: Icons.history_rounded,
          title: 'Stored market history',
          body: 'Reading locally stored Gold and Silver price history…',
        );
      }
      final trends = result.data ?? const <HistoricalMarketTrend>[];
      if (trends.isEmpty) {
        return _metricCard(
          icon: Icons.history_rounded,
          title: 'No stored Gold/Silver history yet',
          body: 'No historical benchmark is shown because this device has no saved daily series available. Open Investment → Market Watch to load supported history, then refresh here.',
          actionLabel: 'Refresh stored history',
          onAction: _refreshHistoricalTrends,
        );
      }
      return Card(
        color: widget.palette.card,
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Stored historical price changes',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              for (final trend in trends) ...[
                Text(
                  '${trend.assetType}: ${trend.changePercent >= 0 ? '+' : ''}${trend.changePercent.toStringAsFixed(1)}% from ${_shortDate(trend.startDate)} to ${_shortDate(trend.endDate)}',
                ),
                Text(
                  'Source: ${trend.source}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 5),
              ],
              Text(
                'Calculated from stored historical observations only. Past price changes are not forecasts, expected returns, or a recommendation.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _refreshHistoricalTrends,
                  icon: const Icon(Icons.refresh_rounded, size: 17),
                  label: const Text('Refresh'),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );

  String _shortDate(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  Widget _riskBanner() {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.error.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, color: theme.colorScheme.error),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Investments are subject to market risk. All suggestions in MyMoney are for informational and educational purposes only—they do not constitute financial advice or guarantee any returns. Please do your own research or consult a SEBI-registered / qualified financial advisor before investing.',
            ),
          ),
        ],
      ),
    );
  }

  Widget _metricCard({
    required IconData icon,
    required String title,
    required String body,
    String? footnote,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final theme = Theme.of(context);
    return Card(
      color: widget.palette.card,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outline.withValues(alpha: 0.22),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: widget.palette.accent),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              body,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
            ),
            if (footnote != null) ...[
              const SizedBox(height: 6),
              Text(
                footnote,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: onAction,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 17),
                  label: Text(actionLabel),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
