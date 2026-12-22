import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/suggestions/models/asset_education_profile.dart';
import 'package:mymoney/features/suggestions/models/finance_personalized_suggestion.dart';
import 'package:mymoney/features/suggestions/models/finance_suggestion_snapshot.dart';
import 'package:mymoney/features/suggestions/widgets/smart_allocation_planner_card.dart';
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
  final int? ageYears;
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
    this.ageYears,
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
  bool _refreshingHistoricalTrends = false;
  int _cutbackPercent = 10;
  final Set<String> _completedTips = {};
  final Set<String> _dismissedTips = {};
  String? _historicalLoadMessage;
  double? _savedGoldPricePerGram;
  double? _savedSilverPricePerGram;

  @override
  void dispose() {
    _historicalPriceService?.close();
    super.dispose();
  }

  Future<List<HistoricalMarketTrend>> _reloadHistoricalTrends() {
    final future =
        widget.loadHistoricalTrends?.call() ?? _readStoredHistoricalTrends();
    _historicalTrends = future;
    return future;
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
      if (points.isNotEmpty) {
        if (assetType == 'Gold') {
          _savedGoldPricePerGram = points.last.price;
        } else if (assetType == 'Silver') {
          _savedSilverPricePerGram = points.last.price;
        }
      }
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
    if (mounted) setState(() {});
    return trends;
  }

  Future<void> _refreshHistoricalTrends() async {
    if (_refreshingHistoricalTrends) return;
    setState(() {
      _refreshingHistoricalTrends = true;
      _historicalLoadMessage = null;
      if (widget.loadHistoricalTrends == null) {
        _historicalPriceService ??= InvestmentHistoricalPriceService();
      }
    });
    try {
      if (widget.loadHistoricalTrends == null) {
        await _historicalPriceService!.ensureDailyHistorySynced(force: true);
      }
      final refreshedTrends = _reloadHistoricalTrends();
      if (mounted) setState(() {});
      final trends = await refreshedTrends;
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(
            trends.isEmpty
                ? 'No historical prices are available yet. Check your connection; saved records remain unchanged.'
                : 'Historical prices checked. Showing ${trends.length} saved series.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _historicalLoadMessage = 'Could not refresh market history. Check your connection; saved records remain unchanged.';
        _historicalTrends = Future.value(const []);
      });
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text(
            'Could not refresh historical prices. Please try again.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _refreshingHistoricalTrends = false);
    }
  }

  String money(double value) {
    if (!value.isFinite) return '${widget.currency}0';
    final rounded = value.round();
    final digits = rounded.abs().toString();
    if (digits.length <= 3) {
      return '${widget.currency}${rounded < 0 ? '-' : ''}$digits';
    }
    final prefix = digits.substring(0, digits.length - 3);
    final groups = <String>[];
    var end = prefix.length;
    while (end > 0) {
      final start = (end - 2).clamp(0, end);
      groups.insert(0, prefix.substring(start, end));
      end = start;
    }
    return '${widget.currency}${rounded < 0 ? '-' : ''}${groups.join(',')},${digits.substring(digits.length - 3)}';
  }

  void _completeTip(String id) {
    setState(() {
      if (!_completedTips.add(id)) _completedTips.remove(id);
    });
  }

  void _dismissTip(String id) => setState(() => _dismissedTips.add(id));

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
              _buildPersonalizedSuggestions(),
              const SizedBox(height: 16),
              AnimatedSwitcher(
                duration: MotionTokens.resolveDuration(
                  context,
                  MotionTokens.normal,
                ),
                switchInCurve: MotionTokens.easeOut,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) {
                  if (MotionTokens.reducedMotion(context)) return child;
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.015),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  );
                },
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

  Widget _buildPersonalizedSuggestions() {
    final theme = Theme.of(context);
    final suggestions = FinancePersonalizedSuggestion.generate(
      widget.snapshot,
      ageYears: widget.ageYears,
    );
    return Card(
      color: widget.palette.accent.withValues(alpha: 0.08),
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: widget.palette.accent.withValues(alpha: 0.25)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.auto_awesome_rounded, color: widget.palette.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'For You (Based on Your Data)',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: widget.palette.accent,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final (index, suggestion) in suggestions.indexed) ...[
              if (index > 0) const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.check_circle_outline_rounded,
                      size: 17,
                      color: widget.palette.accent,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      suggestion,
                      style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Text(
              'Educational insights based on your logged data — not licensed financial advice.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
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
          supportingContent: _savingsRateIndicator(savingsRate),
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
            final tipId = 'category:${item.key}';
            if (_dismissedTips.contains(tipId)) return const SizedBox.shrink();
            final illustrativeCut = item.value * _cutbackPercent / 100;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _metricCard(
                icon: Icons.tune_rounded,
                title: 'Review ${item.key}',
                body:
                    'Recorded ${money(item.value)} this month. If it suits you, a $_cutbackPercent% cut would be about ${money(illustrativeCut)}—a simple estimate, not a promised saving.',
                categoryBadge: true,
                supportingContent: Wrap(
                  spacing: 7,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text('What-if:'),
                    for (final percent in [5, 10, 15, 20])
                      ChoiceChip(
                        label: Text('$percent%'),
                        selected: _cutbackPercent == percent,
                        onSelected: (_) =>
                            setState(() => _cutbackPercent = percent),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
                tipActions: Wrap(
                  alignment: WrapAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: () => _completeTip(tipId),
                      icon: Icon(
                        _completedTips.contains(tipId)
                            ? Icons.check_circle_rounded
                            : Icons.check_circle_outline_rounded,
                      ),
                      label: Text(
                        _completedTips.contains(tipId) ? 'Done' : 'Mark done',
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _dismissTip(tipId),
                      icon: const Icon(Icons.close_rounded),
                      label: const Text('Dismiss'),
                    ),
                  ],
                ),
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
          supportingContent: snapshot.budget == null
              ? null
              : _budgetProgress(
                  spent: snapshot.budget!.spent,
                  amount: snapshot.budget!.amount,
                ),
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
          supportingContent: snapshot.emergencyBufferReference > 0
              ? _bufferProgress(
                  balance: snapshot.remainingBalance,
                  reference: snapshot.emergencyBufferReference,
                )
              : null,
          actionLabel: 'Plan a buffer in Budget Planner',
          onAction: widget.onOpenBudget,
        ),
      ],
    );
  }

  Widget _growSection({required Key key}) {
    final snapshot = widget.snapshot;
    final invested = snapshot.holdings.fold<double>(
      0,
      (sum, holding) => sum + holding.investedAmount,
    );
    IconData iconFor(AssetEducationKind kind) => switch (kind) {
      AssetEducationKind.stocks => Icons.show_chart_rounded,
      AssetEducationKind.ipos => Icons.rocket_launch_outlined,
      AssetEducationKind.goldSilver => Icons.workspace_premium_outlined,
      AssetEducationKind.mutualIndexFunds => Icons.donut_small_rounded,
      AssetEducationKind.fdsRds => Icons.account_balance_outlined,
    };
    return Column(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SmartAllocationPlannerCard(
          snapshot: snapshot,
          currency: widget.currency,
        ),
        const SizedBox(height: 12),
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
        ...AssetEducationProfile.all.asMap().entries.map((entry) {
          final item = entry.value;
          final userSnapshot = item.buildUserSnapshot(
            snapshot: snapshot,
            currency: widget.currency,
            goldPricePerGram: _savedGoldPricePerGram,
            silverPricePerGram: _savedSilverPricePerGram,
          );
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AnimatedEntrance(
              index: entry.key,
              child: Card(
                color: widget.palette.card,
                margin: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: Theme.of(
                      context,
                    ).colorScheme.outline.withValues(alpha: 0.22),
                  ),
                ),
                child: ExpansionTile(
                  leading: CircleAvatar(
                    backgroundColor: widget.palette.accent.withValues(
                      alpha: 0.12,
                    ),
                    child: Icon(
                      iconFor(item.kind),
                      color: widget.palette.accent,
                    ),
                  ),
                  title: Text(
                    item.name,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(item.subtitle),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _userSnapshotCallout(userSnapshot),
                    const SizedBox(height: 12),
                    _educationDetail('How it works', item.howItWorks),
                    _educationDetail(
                      'Typical risk & return profile',
                      item.riskReturnProfile,
                    ),
                    _educationDetail(
                      'Liquidity & lock-in',
                      item.liquidityAndLockIn,
                    ),
                    _educationDetail(
                      'Tax & cost snapshot (India)',
                      item.taxCostSnapshotIndia,
                    ),
                    _educationDetail(
                      'Best suited horizon',
                      item.bestSuitedHorizon,
                    ),
                    _checklistSection(
                      'Key checklist before investing',
                      item.checklist,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Educational overview only. Product terms, taxes, and risks vary; no return is guaranteed.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 4),
        _riskBanner(),
      ],
    );
  }

  Widget _userSnapshotCallout(AssetUserSnapshot userSnapshot) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: widget.palette.accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: widget.palette.accent.withValues(alpha: 0.28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.person_pin_circle_outlined,
                size: 18,
                color: widget.palette.accent,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  userSnapshot.title,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: widget.palette.accent,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (final line in userSnapshot.highlights)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '• $line',
                textAlign: TextAlign.left,
                style: theme.textTheme.bodySmall?.copyWith(height: 1.38),
              ),
            ),
        ],
      ),
    );
  }

  Widget _checklistSection(String title, List<String> items) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            textAlign: TextAlign.left,
            style: theme.textTheme.labelSmall?.copyWith(
              color: widget.palette.accent,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.45,
            ),
          ),
          const SizedBox(height: 5),
          for (final point in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.check_circle_outline_rounded,
                      size: 14,
                      color: widget.palette.accent,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      point,
                      textAlign: TextAlign.left,
                      style: theme.textTheme.bodySmall?.copyWith(height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget
  _historicalMarketSummary() => FutureBuilder<List<HistoricalMarketTrend>>(
    future: _historicalTrends,
    builder: (context, result) {
      if (result.connectionState == ConnectionState.waiting) {
        return _metricCard(
          icon: Icons.history_rounded,
          title: _refreshingHistoricalTrends
              ? 'Refreshing market history'
              : 'Stored market history',
          body: _refreshingHistoricalTrends
              ? 'Checking available historical sources and saved Gold and Silver records…'
              : 'Reading saved Gold and Silver price history…',
          supportingContent: const LinearProgressIndicator(minHeight: 2),
        );
      }
      if (result.hasError) {
        return _metricCard(
          icon: Icons.error_outline_rounded,
          title: 'Market history could not be read',
          body: 'Saved history could not be loaded. Try refreshing; no saved prices were changed.',
          actionLabel: 'Refresh historical prices',
          onAction: _refreshHistoricalTrends,
        );
      }
      final trends = result.data ?? const <HistoricalMarketTrend>[];
      if (trends.isEmpty) {
        return _metricCard(
          icon: Icons.history_rounded,
          title: 'No saved Gold/Silver history yet',
          body: _historicalLoadMessage ?? 'No historical benchmark is shown until a daily series is available. Refresh to check supported sources and saved records.',
          supportingContent: _refreshingHistoricalTrends
              ? const LinearProgressIndicator(minHeight: 2)
              : null,
          actionLabel: _refreshingHistoricalTrends
              ? 'Refreshing…'
              : 'Refresh historical prices',
          onAction: _refreshingHistoricalTrends
              ? null
              : _refreshHistoricalTrends,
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
                  onPressed: _refreshingHistoricalTrends
                      ? null
                      : _refreshHistoricalTrends,
                  icon: _refreshingHistoricalTrends
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh_rounded, size: 17),
                  label: Text(
                    _refreshingHistoricalTrends ? 'Refreshing…' : 'Refresh',
                  ),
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

  Widget _savingsRateIndicator(double? savingsRate) {
    final theme = Theme.of(context);
    if (savingsRate == null) {
      return Text(
        'Savings rate appears after income is recorded.',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LinearProgressIndicator(
          value: (savingsRate / 100).clamp(0, 1).toDouble(),
          minHeight: 6,
          borderRadius: BorderRadius.circular(8),
        ),
        const SizedBox(height: 4),
        Text(
          savingsRate < 0 || savingsRate > 100
              ? 'Scale shown from 0% to 100%; recorded rate is not capped.'
              : 'Recorded savings rate',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _budgetProgress({required double spent, required double amount}) {
    final theme = Theme.of(context);
    if (!amount.isFinite || amount <= 0 || !spent.isFinite) {
      return Text(
        'A progress comparison is unavailable for this budget amount.',
        style: theme.textTheme.bodySmall,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LinearProgressIndicator(
          value: (spent / amount).clamp(0, 1).toDouble(),
          minHeight: 6,
          borderRadius: BorderRadius.circular(8),
        ),
        const SizedBox(height: 4),
        Text(
          '${money(spent)} recorded of ${money(amount)} budgeted',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _bufferProgress({required double balance, required double reference}) {
    final theme = Theme.of(context);
    if (!reference.isFinite || reference <= 0 || !balance.isFinite) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LinearProgressIndicator(
          value: (balance / reference).clamp(0, 1).toDouble(),
          minHeight: 6,
          borderRadius: BorderRadius.circular(8),
        ),
        const SizedBox(height: 4),
        Text(
          'Ledger balance compared with the reference only; bills and obligations are not deducted.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _educationDetail(String label, String detail) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              textAlign: TextAlign.left,
              style: theme.textTheme.labelSmall?.copyWith(
                color: widget.palette.accent,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.45,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              detail,
              textAlign: TextAlign.left,
              style: theme.textTheme.bodySmall?.copyWith(height: 1.38),
            ),
          ],
        ),
      ),
    );
  }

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
    Widget? supportingContent,
    Widget? tipActions,
    bool categoryBadge = false,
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
                if (categoryBadge)
                  CircleAvatar(
                    radius: 17,
                    backgroundColor: widget.palette.accent.withValues(
                      alpha: 0.12,
                    ),
                    child: Icon(icon, color: widget.palette.accent, size: 19),
                  )
                else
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
            if (supportingContent != null) ...[
              const SizedBox(height: 10),
              supportingContent,
            ],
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
            if (tipActions != null) ...[const SizedBox(height: 2), tipActions],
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
