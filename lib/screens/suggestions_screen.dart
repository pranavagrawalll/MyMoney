import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/suggestions/models/asset_education_profile.dart';
import 'package:mymoney/features/suggestions/models/finance_personalized_suggestion.dart';
import 'package:mymoney/features/suggestions/models/finance_suggestion_snapshot.dart';
import 'package:mymoney/features/suggestions/widgets/explainer_video_block.dart';
import 'package:mymoney/features/suggestions/widgets/smart_allocation_planner_card.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/services/investment_historical_price_service.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/app_animations.dart';
import 'package:mymoney/widgets/page_tutorial_overlay.dart';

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
  AppLocalizations get _l10n => AppLocalizations.of(context);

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
      final l10n = _l10n;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(
            trends.isEmpty
                ? l10n.suggestionsHistoricalPricesUnavailable
                : l10n.suggestionsHistoricalPricesChecked(trends.length),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _historicalLoadMessage = _l10n.suggestionsHistoryReadErrorBody;
        _historicalTrends = Future.value(const []);
      });
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(SnackBar(content: Text(_l10n.suggestionsRefreshError)));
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
                _l10n.suggestionsScreenTitle,
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: widget.palette.accent,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _l10n.suggestionsIntro,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 18),
              TutorialAnchor(
                id: 'suggestions.tabs',
                child: SegmentedButton<_SuggestionSection>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: _SuggestionSection.save,
                      icon: Icon(Icons.savings_outlined),
                      label: Text(_l10n.suggestionsSaveMore),
                    ),
                    ButtonSegment(
                      value: _SuggestionSection.grow,
                      icon: Icon(Icons.trending_up_rounded),
                      label: Text(_l10n.suggestionsGrowMoney),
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
                label: Text(_l10n.suggestionsReadTermsAndRiskDisclosure),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPersonalizedSuggestions() {
    final theme = Theme.of(context);
    final l10n = _l10n;
    final suggestions = FinancePersonalizedSuggestion.generate(
      widget.snapshot,
      ageYears: widget.ageYears,
      l10n: l10n,
    );
    return LiquidGlassSurface(
      borderRadius: BorderRadius.circular(18),
      tintColor: widget.palette.accent.withValues(alpha: 0.16),
      accentColor: widget.palette.accent,
      borderColorOverride: widget.palette.accent.withValues(alpha: 0.30),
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
                    l10n.suggestionsForYou,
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
              l10n.suggestionsEducationOnly,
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
    final l10n = _l10n;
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
          title: l10n.suggestionsMonthSoFar,
          body: l10n.suggestionsMonthSummary(
            money(snapshot.monthlyIncome),
            money(snapshot.monthlyExpense),
          ),
          supportingContent: _savingsRateIndicator(savingsRate),
          footnote: savingsRate == null
              ? l10n.suggestionsAddIncomeForRate
              : l10n.suggestionsRecordedSavingsRate(
                  savingsRate.toStringAsFixed(1),
                ),
        ),
        const SizedBox(height: 10),
        if (topCategories.isEmpty)
          _metricCard(
            icon: Icons.category_outlined,
            title: l10n.suggestionsNoCategoryTitle,
            body: l10n.suggestionsNoCategoryBody,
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
                title: l10n.suggestionsReviewCategoryTitle(item.key),
                body: l10n.suggestionsCategoryCut(
                  money(item.value),
                  _cutbackPercent,
                  money(illustrativeCut),
                ),
                categoryBadge: true,
                supportingContent: Wrap(
                  spacing: 7,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(l10n.suggestionsWhatIf),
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
                        _completedTips.contains(tipId)
                            ? l10n.done
                            : l10n.suggestionsMarkDone,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _dismissTip(tipId),
                      icon: const Icon(Icons.close_rounded),
                      label: Text(l10n.suggestionsDismiss),
                    ),
                  ],
                ),
                actionLabel: l10n.suggestionsReviewCategoryAction,
                onAction: () => widget.onOpenCategory(item.key),
              ),
            );
          }),
        const SizedBox(height: 2),
        _metricCard(
          icon: Icons.account_balance_wallet_outlined,
          title: snapshot.budget == null
              ? l10n.suggestionsSetSafeLimitTitle
              : l10n.suggestionsBudgetBufferTitle,
          body: snapshot.budget == null
              ? l10n.suggestionsCreateBudgetBody
              : l10n.suggestionsBudgetRemainingBody(
                  snapshot.budget!.name,
                  money(snapshot.budget!.remaining),
                  money(snapshot.budget!.amount),
                ),
          supportingContent: snapshot.budget == null
              ? null
              : _budgetProgress(
                  spent: snapshot.budget!.spent,
                  amount: snapshot.budget!.amount,
                ),
          actionLabel: l10n.suggestionsOpenBudget,
          onAction: widget.onOpenBudget,
        ),
        const SizedBox(height: 10),
        _metricCard(
          icon: Icons.local_fire_department_outlined,
          title: l10n.suggestionsMindfulHabitTitle,
          body: snapshot.loggedSpendingDays == 0
              ? l10n.suggestionsNoRegularExpenses
              : l10n.suggestionsSpendingDays(snapshot.loggedSpendingDays),
          footnote: l10n.suggestionsSpendingDaysFootnote,
          actionLabel: l10n.suggestionsReviewTransactions,
          onAction: widget.onOpenTransactions,
        ),
        const SizedBox(height: 10),
        _metricCard(
          icon: Icons.event_repeat_rounded,
          title: l10n.suggestionsUpcomingDebitsTitle,
          body: upcoming.isEmpty
              ? l10n.suggestionsNoUpcomingDebits
              : l10n.suggestionsUpcomingDebitCount(
                  upcoming.length,
                  money(upcomingTotal),
                ),
          actionLabel: l10n.suggestionsReviewAutopay,
          onAction: widget.onOpenAutopay,
        ),
        const SizedBox(height: 10),
        _metricCard(
          icon: Icons.shield_outlined,
          title: l10n.suggestionsEmergencyBufferTitle,
          body: l10n.suggestionsEmergencyBufferBody(
            money(snapshot.emergencyBufferReference),
          ),
          footnote: snapshot.remainingBalance > 0
              ? l10n.suggestionsCurrentLedgerBalance(
                  money(snapshot.remainingBalance),
                )
              : l10n.suggestionsAddBalances,
          supportingContent: snapshot.emergencyBufferReference > 0
              ? _bufferProgress(
                  balance: snapshot.remainingBalance,
                  reference: snapshot.emergencyBufferReference,
                )
              : null,
          actionLabel: l10n.suggestionsPlanBufferAction,
          onAction: widget.onOpenBudget,
        ),
      ],
    );
  }

  Widget _growSection({required Key key}) {
    final l10n = _l10n;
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
        _riskBanner(),
        const SizedBox(height: 12),
        SmartAllocationPlannerCard(
          snapshot: snapshot,
          currency: widget.currency,
        ),
        const SizedBox(height: 12),
        _metricCard(
          icon: Icons.account_balance_wallet_rounded,
          title: l10n.suggestionsSurplusReferenceTitle,
          body: l10n.suggestionsSurplusReferenceBody(
            money(snapshot.remainingBalance),
            money(snapshot.potentialSurplusReference),
          ),
          footnote: l10n.suggestionsSurplusFootnote,
        ),
        const SizedBox(height: 10),
        _metricCard(
          icon: Icons.pie_chart_outline_rounded,
          title: l10n.suggestionsPortfolioTitle,
          body: snapshot.holdings.isEmpty
              ? l10n.suggestionsNoActiveHoldings
              : l10n.suggestionsHoldingsRecorded(
                  snapshot.holdings.length,
                  money(invested),
                ),
          footnote: l10n.suggestionsPortfolioFootnote,
        ),
        const SizedBox(height: 10),
        _historicalMarketSummary(),
        const SizedBox(height: 12),
        Text(
          l10n.suggestionsLearnAssetCategories,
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
              child: LiquidGlassSurface(
                borderRadius: BorderRadius.circular(16),
                tintColor: widget.palette.card,
                accentColor: widget.palette.accent,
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
                    if (item.explainerVideoUrl != null) ...[
                      AssetExplainerVideoBlock(
                        title: item.name,
                        videoUrl: item.explainerVideoUrl!,
                        disclaimer:
                            AssetEducationProfile.explainerVideoDisclaimer,
                        accentColor: widget.palette.accent,
                      ),
                      const SizedBox(height: 12),
                    ],
                    _educationDetail(
                      l10n.suggestionsHowItWorks,
                      item.howItWorks,
                    ),
                    _educationDetail(
                      l10n.suggestionsTypicalRiskReturn,
                      item.riskReturnProfile,
                    ),
                    _educationDetail(
                      l10n.suggestionsLiquidityLockIn,
                      item.liquidityAndLockIn,
                    ),
                    _educationDetail(
                      l10n.suggestionsTaxCostIndia,
                      item.taxCostSnapshotIndia,
                    ),
                    _educationDetail(
                      l10n.suggestionsBestSuitedHorizon,
                      item.bestSuitedHorizon,
                    ),
                    _checklistSection(
                      l10n.suggestionsInvestmentChecklist,
                      item.checklist,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.suggestionsProductDisclaimer,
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
      final l10n = _l10n;
      if (result.connectionState == ConnectionState.waiting) {
        return _metricCard(
          icon: Icons.history_rounded,
          title: _refreshingHistoricalTrends
              ? l10n.suggestionsRefreshingHistory
              : l10n.suggestionsStoredHistory,
          body: _refreshingHistoricalTrends
              ? l10n.suggestionsCheckingSavedPrices
              : l10n.suggestionsReadingSavedPrices,
          supportingContent: const LinearProgressIndicator(minHeight: 2),
        );
      }
      if (result.hasError) {
        return _metricCard(
          icon: Icons.error_outline_rounded,
          title: l10n.suggestionsHistoryReadErrorTitle,
          body: l10n.suggestionsHistoryReadErrorBody,
          actionLabel: l10n.suggestionsRefreshHistoricalPrices,
          onAction: _refreshHistoricalTrends,
        );
      }
      final trends = result.data ?? const <HistoricalMarketTrend>[];
      if (trends.isEmpty) {
        return _metricCard(
          icon: Icons.history_rounded,
          title: l10n.suggestionsNoSavedHistoryTitle,
          body: _historicalLoadMessage ?? l10n.suggestionsNoSavedHistoryBody,
          supportingContent: _refreshingHistoricalTrends
              ? const LinearProgressIndicator(minHeight: 2)
              : null,
          actionLabel: _refreshingHistoricalTrends
              ? l10n.suggestionsRefreshing
              : l10n.suggestionsRefreshHistoricalPrices,
          onAction: _refreshingHistoricalTrends
              ? null
              : _refreshHistoricalTrends,
        );
      }
      return LiquidGlassSurface(
        borderRadius: BorderRadius.circular(16),
        tintColor: widget.palette.card,
        accentColor: widget.palette.accent,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.suggestionsStoredPriceChanges,
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              for (final trend in trends) ...[
                Text(
                  l10n.suggestionsHistoricalTrend(
                    trend.assetType,
                    '${trend.changePercent >= 0 ? '+' : ''}${trend.changePercent.toStringAsFixed(1)}',
                    _shortDate(trend.startDate),
                    _shortDate(trend.endDate),
                  ),
                ),
                Text(
                  l10n.suggestionsSource(trend.source),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 5),
              ],
              Text(
                l10n.suggestionsStoredOnlyDisclaimer,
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
                    _refreshingHistoricalTrends
                        ? l10n.suggestionsRefreshing
                        : l10n.refresh,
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
    final l10n = _l10n;
    if (savingsRate == null) {
      return Text(
        l10n.suggestionsSavingsRatePending,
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
              ? l10n.suggestionsSavingsRateUncapped
              : l10n.suggestionsSavingsRateLabel,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _budgetProgress({required double spent, required double amount}) {
    final theme = Theme.of(context);
    final l10n = _l10n;
    if (!amount.isFinite || amount <= 0 || !spent.isFinite) {
      return Text(
        l10n.suggestionsBudgetProgressUnavailable,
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
          l10n.suggestionsBudgetProgress(money(spent), money(amount)),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _bufferProgress({required double balance, required double reference}) {
    final theme = Theme.of(context);
    final l10n = _l10n;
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
          l10n.suggestionsLedgerBufferDisclaimer,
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
          Expanded(child: Text(_l10n.suggestionsRiskDisclaimer)),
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
    return LiquidGlassSurface(
      borderRadius: BorderRadius.circular(16),
      tintColor: widget.palette.card,
      accentColor: widget.palette.accent,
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
