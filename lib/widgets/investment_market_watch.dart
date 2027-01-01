import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/investment_transaction.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/models/investment_market_price.dart';
import 'package:mymoney/services/investment_historical_price_service.dart';
import 'package:mymoney/services/market_graph_preferences.dart';
import 'package:mymoney/services/market_usage_telemetry.dart';
import 'package:mymoney/services/investment_price_refresh_manager.dart';
import 'package:mymoney/widgets/app_animations.dart';
import 'package:mymoney/widgets/investment_price_history_section.dart';
import 'package:mymoney/widgets/page_tutorial_overlay.dart';
import 'package:mymoney/widgets/copper_scrap_market_section.dart';
import 'package:mymoney/widgets/physical_copper_benchmark_section.dart';

class InvestmentMarketWatch extends StatefulWidget {
  final String? initialSearchQuery;

  /// `'all'` (default), `'prices_only'` (minimalist quotes & deltas),
  /// or `'charts_only'` (all historical graphs & comparative visuals).
  final String viewMode;
  final bool scrollable;
  final List<InvestmentHolding> holdings;
  final List<InvestmentMarketPrice> heldMarketPrices;
  final Map<String, double> heldStockPrices;

  const InvestmentMarketWatch({
    super.key,
    this.initialSearchQuery,
    this.viewMode = 'all',
    this.scrollable = true,
    this.holdings = const [],
    this.heldMarketPrices = const [],
    this.heldStockPrices = const {},
  });

  @override
  State<InvestmentMarketWatch> createState() => _InvestmentMarketWatchState();
}

class _InvestmentMarketWatchState extends State<InvestmentMarketWatch> {
  late final InvestmentPriceRefreshManager _manager;
  final InvestmentHistoricalPriceService _searchService =
      InvestmentHistoricalPriceService();
  final TextEditingController _searchController = TextEditingController();
  final GlobalKey _historyKey = GlobalKey();
  Timer? _searchDebounce;
  String _searchQuery = '';
  bool _searchingSymbols = false;
  List<StockSearchResult> _symbolMatches = [];
  String? _selectedChartAsset;
  String? _selectedChartSymbol;
  int _selectionToken = 0;
  int _historyReloadKey = 0;
  DateTime? _observedLastUpdate;
  Set<String> _visibleGraphItems = MarketGraphPreferences.defaults;

  @override
  void initState() {
    super.initState();
    _manager = InvestmentPriceRefreshManager();
    unawaited(_loadVisibleGraphItems());
    _manager.addListener(_onChanged);
    _manager.start();
    final initial = widget.initialSearchQuery?.trim() ?? '';
    if (initial.isNotEmpty) {
      _searchQuery = initial;
      _searchController.text = initial;
      _applyQuickMatch(initial);
    }
  }

  Future<void> _loadVisibleGraphItems() async {
    final visible = await MarketGraphPreferences.load();
    if (!mounted) return;
    setState(() => _visibleGraphItems = visible);
  }

  void _onVisibleGraphItemsChanged(Set<String> visibleItems) {
    if (!mounted) return;
    setState(() => _visibleGraphItems = Set<String>.from(visibleItems));
  }

  Future<void> _openVisibilityCustomizer() async {
    final draft = Set<String>.from(_visibleGraphItems);
    const sectionItems = <(String key, String title, String subtitle)>[
      (
        'investedRates',
        'My Invested Assets',
        'Live / latest quotes for holdings in your portfolio',
      ),
      ('gold24k', 'Gold 24K', 'IBJA live & historical gold rate'),
      ('silver', 'Silver', 'IBJA live & historical silver rate'),
      ('copper', 'Copper LME', 'Physical copper benchmark section'),
      ('copperScrap', 'Copper Scrap', 'Copper scrap market cards & rates'),
      ('growwStocks', 'Groww Stocks', 'Live NSE/BSE stocks chart section'),
      ('growwEtfs', 'Groww ETFs', 'Live ETFs chart section'),
      ('comparison', 'Performance Comparison', 'Unified asset comparison chart'),
      ('goldPurity', 'Gold Purity Mode', 'Enable 24K / 22K / 18K purity tab'),
    ];
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Customize Market Watch',
                    style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Show or hide commodities, Copper/Scrap sections, and graphs to keep your screen clean.',
                    style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                      color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final item in sectionItems)
                    SwitchListTile(
                      key: ValueKey('market_toggle_${item.$1}'),
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        item.$2,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        item.$3,
                        style: const TextStyle(fontSize: 12),
                      ),
                      value: draft.contains(item.$1),
                      onChanged: (enabled) async {
                        setModalState(() {
                          if (enabled) {
                            draft.add(item.$1);
                          } else {
                            draft.remove(item.$1);
                          }
                        });
                        setState(() => _visibleGraphItems = Set.from(draft));
                        await MarketGraphPreferences.save(draft);
                      },
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInvestedHoldingsLiveRates(BuildContext context) {
    final theme = Theme.of(context);
    final activeHoldings = widget.holdings
        .where((h) => h.quantity > 0)
        .toList();
    if (activeHoldings.isEmpty) return const SizedBox.shrink();

    double? latestPriceFor(InvestmentHolding h) {
      final sym = h.assetName.trim().toUpperCase();
      final exactStock =
          widget.heldStockPrices[sym] ??
          widget.heldStockPrices[h.assetName.trim()];
      if (exactStock != null && exactStock > 0) return exactStock;
      final nseStock = widget.heldStockPrices['$sym.NS'];
      if (nseStock != null && nseStock > 0) return nseStock;
      for (final mp in widget.heldMarketPrices) {
        if (mp.assetType.toLowerCase() == h.assetType.toLowerCase() &&
            mp.price > 0) {
          return mp.price;
        }
      }
      final managerHit = _find(h.assetType, 'BUY') ?? _find(h.assetType, 'SELL');
      if (managerHit != null && managerHit.price > 0) return managerHit.price;
      return null;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Card(
        key: const ValueKey('market_invested_holdings_card'),
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.pie_chart_outline_rounded,
                    size: 19,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Your Invested Assets — Live Rates',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    '${activeHoldings.length} held',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Latest verified quotes specifically for the assets in your portfolio.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 10),
              for (final h in activeHoldings) ...[
                Builder(
                  builder: (ctx) {
                    final quote = latestPriceFor(h);
                    final canJump =
                        h.assetType == 'Gold' ||
                        h.assetType == 'Silver' ||
                        h.assetType == 'Stocks';
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      onTap: canJump
                          ? () => _jumpToChart(
                              h.assetType,
                              symbol: h.assetType == 'Stocks'
                                  ? h.assetName.trim().toUpperCase()
                                  : null,
                            )
                          : null,
                      title: Text(
                        h.assetName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${h.assetType} • Qty ${h.quantity.toStringAsFixed(h.quantity % 1 == 0 ? 0 : 3)}',
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            quote != null
                                ? '₹${quote.toStringAsFixed(2)}'
                                : 'No live quote',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              color: quote != null
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (quote != null)
                            Text(
                              'Val ₹${(quote * h.quantity).toStringAsFixed(0)}',
                              style: TextStyle(
                                fontSize: 10.5,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
                if (h != activeHoldings.last) const Divider(height: 1),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  void didUpdateWidget(covariant InvestmentMarketWatch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialSearchQuery != null &&
        widget.initialSearchQuery != oldWidget.initialSearchQuery) {
      final initial = widget.initialSearchQuery!.trim();
      _searchQuery = initial;
      _searchController.text = initial;
      if (initial.isNotEmpty) {
        _applyQuickMatch(initial);
      }
    }
  }

  void _applyQuickMatch(String raw) {
    final q = raw.trim().toLowerCase();
    if (q == 'gold') {
      _jumpToChart('Gold');
    } else if (q == 'silver') {
      _jumpToChart('Silver');
    } else if (q == 'copper') {
      _jumpToChart('Copper');
    } else if (q == 'stocks') {
      _jumpToChart('Stocks');
    } else if (q.isNotEmpty) {
      _triggerSymbolLookup(raw);
    }
  }

  void _triggerSymbolLookup(String query) {
    _searchDebounce?.cancel();
    final clean = query.trim();
    if (clean.length < 2) {
      setState(() {
        _symbolMatches = [];
        _searchingSymbols = false;
      });
      return;
    }
    setState(() => _searchingSymbols = true);
    _searchDebounce = Timer(const Duration(milliseconds: 300), () async {
      try {
        final results = await _searchService.searchStocks(clean);
        if (!mounted) return;
        for (final result in results.take(8)) {
          MarketUsageTelemetry.instance.log(
            itemKey: result.symbol,
            itemType: 'stock',
            action: 'view',
          );
        }
        setState(() {
          _symbolMatches = results.take(8).toList();
          _searchingSymbols = false;
        });
      } catch (_) {
        if (!mounted) return;
        setState(() => _searchingSymbols = false);
      }
    });
  }

  void _jumpToChart(String asset, {String? symbol}) {
    setState(() {
      _selectedChartAsset = asset;
      _selectedChartSymbol = symbol;
      _selectionToken++;
    });
    final itemType = symbol != null || asset == 'Stocks' || asset == 'ETFs'
        ? 'stock'
        : 'commodity';
    final itemKey =
        symbol?.trim().toLowerCase() ??
        switch (asset) {
          'Gold' => 'gold24k',
          'Silver' => 'silver',
          'Copper' => 'copper',
          'Stocks' => 'groww_stocks',
          'ETFs' => 'groww_etfs',
          _ => asset.toLowerCase(),
        };
    MarketUsageTelemetry.instance.log(
      itemKey: itemKey,
      itemType: itemType,
      action: 'view',
    );
    final ctx = _historyKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _onChanged() {
    if (!mounted) return;
    final updated = _manager.lastUpdated;
    setState(() {
      if (updated != null && updated != _observedLastUpdate) {
        _observedLastUpdate = updated;
        _historyReloadKey++;
      }
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _searchService.close();
    _manager.removeListener(_onChanged);
    _manager.dispose();
    super.dispose();
  }

  InvestmentMarketPrice? _find(String asset, String side) {
    for (final price in _manager.prices) {
      if (price.assetType.toLowerCase() == asset.toLowerCase() &&
          price.side.toUpperCase() == side.toUpperCase()) {
        return price;
      }
    }
    return null;
  }

  String _statusLabel(BuildContext context, String? status) {
    final l10n = AppLocalizations.of(context);
    return switch (status) {
      'fresh' => l10n.investmentFreshQuote,
      'delayed' => l10n.investmentDelayedQuote,
      'stale' => l10n.marketStaleQuote,
      _ => l10n.marketNoSavedQuoteYet,
    };
  }

  String _refreshIntervalLabel(
    BuildContext context,
    MarketRefreshInterval interval,
  ) {
    final l10n = AppLocalizations.of(context);
    return switch (interval) {
      MarketRefreshInterval.automatic => l10n.marketRefreshAutomatic,
      MarketRefreshInterval.threeHours => l10n.marketRefreshEveryHours(3),
      MarketRefreshInterval.sixHours => l10n.marketRefreshEveryHours(6),
      MarketRefreshInterval.twelveHours => l10n.marketRefreshEveryHours(12),
      MarketRefreshInterval.twentyFourHours => l10n.marketRefreshEveryHours(24),
    };
  }

  String _refreshAvailabilityLabel(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cooldownUntil = _manager.cooldownUntil;
    if (cooldownUntil != null && cooldownUntil.isAfter(DateTime.now())) {
      return l10n.marketNextManualRefresh(
        cooldownUntil.difference(DateTime.now()).inSeconds,
      );
    }
    return _manager.isRefreshing
        ? l10n.marketCheckingLatestPrices
        : l10n.marketManualRefreshAvailable;
  }

  Color _statusColor(BuildContext context, String? status) {
    final scheme = Theme.of(context).colorScheme;
    return switch (status) {
      'fresh' => Colors.green.shade700,
      'delayed' => Colors.orange.shade800,
      'stale' => scheme.error,
      _ => scheme.onSurfaceVariant,
    };
  }

  String _formatDateTime(DateTime value) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
    final minute = value.minute.toString().padLeft(2, '0');
    final period = value.hour >= 12 ? 'PM' : 'AM';
    return '${value.day.toString().padLeft(2, '0')} ${months[value.month - 1]} ${value.year}, ${hour.toString().padLeft(2, '0')}:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final goldBuy = _find('Gold', 'BUY');
    final goldSell = _find('Gold', 'SELL');
    final silverBuy = _find('Silver', 'BUY');
    final silverSell = _find('Silver', 'SELL');
    final latest = _manager.lastUpdated;

    final q = _searchQuery.trim().toLowerCase();
    final builtinHits =
        <({String label, String sub, String asset, String? symbol})>[
          if (q.isEmpty || 'gold 24k 22k bullion'.contains(q))
            (
              label: '${l10n.investmentGoldAssetType} (24K / 22K)',
              sub: l10n.marketSearchGoldSubtitle,
              asset: 'Gold',
              symbol: null,
            ),
          if (q.isEmpty || 'silver bullion'.contains(q))
            (
              label: l10n.investmentSilverAssetType,
              sub: l10n.marketSearchSilverSubtitle,
              asset: 'Silver',
              symbol: null,
            ),
          if (q.isEmpty || 'copper physical lme'.contains(q))
            (
              label: l10n.marketSearchPhysicalCopper,
              sub: l10n.marketSearchPhysicalCopperSubtitle,
              asset: 'Copper',
              symbol: null,
            ),
          if (q.isEmpty || 'niftybees etf goldbees silverbees'.contains(q))
            (
              label: 'NIFTYBEES (ETF)',
              sub: l10n.marketSearchEtfSubtitle,
              asset: 'ETFs',
              symbol: 'NIFTYBEES.NS',
            ),
        ];

    final showQuotes = widget.viewMode != 'charts_only';
    final showCharts = widget.viewMode != 'prices_only';

    final content = Padding(
      padding: EdgeInsets.fromLTRB(16, widget.scrollable ? 14 : 6, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Market Watch Universal Asset & Stock Search Bar
          TutorialAnchor(
            id: 'market.search',
            child: LiquidGlassSurface(
            borderRadius: BorderRadius.circular(18),
            tintColor: Theme.of(context).colorScheme.surface,
            accentColor: Theme.of(context).colorScheme.primary,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _searchController,
                    textAlignVertical: TextAlignVertical.center,
                    onChanged: (value) {
                      setState(() => _searchQuery = value);
                      _triggerSymbolLookup(value);
                    },
                    onSubmitted: (value) {
                      if (_symbolMatches.isNotEmpty) {
                        final first = _symbolMatches.first;
                        final isEtf =
                            first.title.toUpperCase().contains('ETF') ||
                            first.symbol.toUpperCase().contains('BEES');
                        _jumpToChart(
                          isEtf ? 'ETFs' : 'Stocks',
                          symbol: first.symbol,
                        );
                      } else if (builtinHits.isNotEmpty) {
                        final hit = builtinHits.first;
                        _jumpToChart(hit.asset, symbol: hit.symbol);
                      } else if (value.trim().isNotEmpty) {
                        _jumpToChart('Stocks', symbol: value.trim());
                      }
                    },
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      prefixIconConstraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      hintText: widget.viewMode == 'charts_only'
                          ? l10n.marketSearchChartsHint
                          : l10n.marketSearchRatesHint,
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              tooltip: l10n.marketClearSearch,
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _searchQuery = '';
                                  _symbolMatches = [];
                                });
                              },
                              icon: const Icon(Icons.close, size: 18),
                            )
                          : null,
                      suffixIconConstraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  if (_searchingSymbols) ...[
                    const SizedBox(height: 8),
                    const LinearProgressIndicator(minHeight: 2),
                  ],
                  if (_searchQuery.trim().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ...builtinHits.map(
                          (b) => ActionChip(
                            avatar: const Icon(Icons.show_chart, size: 16),
                            label: Text(l10n.marketViewGraph(b.label)),
                            onPressed: () =>
                                _jumpToChart(b.asset, symbol: b.symbol),
                          ),
                        ),
                        ..._symbolMatches.map((m) {
                          final isEtf =
                              m.title.toUpperCase().contains('ETF') ||
                              m.symbol.toUpperCase().contains('BEES');
                          return ActionChip(
                            avatar: const Icon(
                              Icons.candlestick_chart_rounded,
                              size: 16,
                            ),
                            label: Text('${m.symbol} (${m.title})'),
                            onPressed: () => _jumpToChart(
                              isEtf ? 'ETFs' : 'Stocks',
                              symbol: m.symbol,
                            ),
                          );
                        }),
                        if (!_searchingSymbols && _symbolMatches.isEmpty)
                          ActionChip(
                            avatar: const Icon(
                              Icons.add_chart_rounded,
                              size: 16,
                            ),
                            label: Text(
                              l10n.marketLoadChart(
                                _searchQuery.trim().toUpperCase(),
                              ),
                            ),
                            onPressed: () => _jumpToChart(
                              'Stocks',
                              symbol: _searchQuery.trim().toUpperCase(),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          ),
          if (showQuotes) ...[
            const SizedBox(height: 14),
            if (_visibleGraphItems.contains('investedRates'))
              _buildInvestedHoldingsLiveRates(context),
            TutorialAnchor(
              id: 'market.list',
              child: Card(
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.tabMarketWatch,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        ActionChip(
                          key: const ValueKey('market_customize_btn'),
                          avatar: const Icon(Icons.tune_rounded, size: 15),
                          label: const Text(
                            'Customize',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          visualDensity: VisualDensity.compact,
                          onPressed: _openVisibilityCustomizer,
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          tooltip: l10n.marketRefreshPrices,
                          onPressed: _manager.isRefreshing
                              ? null
                              : () => _manager.refresh(manual: true),
                          icon: AnimatedRotation(
                            turns: _manager.isRefreshing ? 1.0 : 0.0,
                            duration: const Duration(milliseconds: 520),
                            curve: Curves.easeInOutCubic,
                            child: _manager.isRefreshing
                                ? const SizedBox(
                                    width: 19,
                                    height: 19,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.refresh_rounded),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      l10n.marketWatchSubtitleLocalized,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_visibleGraphItems.contains('gold24k'))
                      _metalRow(
                        context,
                        l10n.investmentGoldAssetType,
                        goldBuy,
                        goldSell,
                      ),
                    if (_visibleGraphItems.contains('gold24k') &&
                        _visibleGraphItems.contains('silver'))
                      const Divider(height: 18),
                    if (_visibleGraphItems.contains('silver'))
                      _metalRow(
                        context,
                        l10n.investmentSilverAssetType,
                        silverBuy,
                        silverSell,
                      ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          l10n.marketAutoRefresh,
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 210),
                          child: DropdownButton<MarketRefreshInterval>(
                            value: _manager.interval,
                            isExpanded: true,
                            underline: const SizedBox.shrink(),
                            isDense: true,
                            items: MarketRefreshInterval.values
                                .map(
                                  (item) => DropdownMenuItem(
                                    value: item,
                                    child: Text(
                                      _refreshIntervalLabel(context, item),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value != null) _manager.setInterval(value);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    AnimatedSwitcher(
                      duration: MotionTokens.fast,
                      child: Align(
                        key: ValueKey(_manager.refreshAvailability),
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _refreshAvailabilityLabel(context),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                    ),
                    Text(
                      latest == null
                          ? l10n.marketLastUpdatedUnavailable
                          : l10n.marketLastUpdated(_formatDateTime(latest)),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (_manager.nextRefreshAt != null)
                      Text(
                        l10n.marketNextAutomaticCheck(
                          _formatDateTime(_manager.nextRefreshAt!),
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    if (_manager.errorMessage != null) ...[
                      const SizedBox(height: 8),
                      Tooltip(
                        message: _manager.errorMessage!,
                        child: Text(
                          _manager.errorMessage!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ),
                    ],
                    if (_manager.infoMessage != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _manager.infoMessage!,
                        style: TextStyle(color: Colors.green.shade700),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      l10n.marketSourceDisclaimer,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ),
            const SizedBox(height: 16),
            if (_visibleGraphItems.contains('copper'))
              ScrollReveal(
                index: 1,
                child: PhysicalCopperBenchmarkSection(
                  onUpdated: () {
                    if (mounted) setState(() => _historyReloadKey++);
                  },
                ),
              ),
            if (_visibleGraphItems.contains('copper') &&
                _visibleGraphItems.contains('copperScrap'))
              const SizedBox(height: 16),
            if (_visibleGraphItems.contains('copperScrap'))
              const ScrollReveal(index: 2, child: CopperScrapMarketSection()),
          ],
          if (showCharts) ...[
            if (showQuotes)
              const SizedBox(height: 16)
            else
              const SizedBox(height: 12),
            ScrollReveal(
              index: showQuotes ? 3 : 0,
              child: TutorialAnchor(
                id: showQuotes ? 'market.history' : 'market.list',
                child: Card(
                  key: _historyKey,
                  elevation: 0,
                  child: ExpansionTile(
                    initiallyExpanded: true,
                    tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                    childrenPadding: const EdgeInsets.only(bottom: 8),
                    title: Text(
                      l10n.marketHistoricalAnalysis,
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(l10n.marketHistoricalAnalysisSubtitle),
                    children: [
                      InvestmentPriceHistorySection(
                        reloadToken: _historyReloadKey,
                        externalAsset: _selectedChartAsset,
                        externalSymbol: _selectedChartSymbol,
                        externalSelectionToken: _selectionToken,
                        visibleItems: _visibleGraphItems,
                        onVisibilityChanged: _onVisibleGraphItemsChanged,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );

    if (!widget.scrollable) return content;
    return SingleChildScrollView(child: content);
  }

  Widget _metalRow(
    BuildContext context,
    String asset,
    InvestmentMarketPrice? buy,
    InvestmentMarketPrice? sell,
  ) {
    final l10n = AppLocalizations.of(context);
    final status = buy?.status ?? sell?.status;
    final lastSavedAt = buy?.fetchedAt ?? sell?.fetchedAt;
    final hasSavedQuote = buy != null || sell != null;
    final usingSavedQuote =
        !_manager.isRefreshing &&
        _manager.errorMessage != null &&
        hasSavedQuote;
    final statusColor = usingSavedQuote
        ? Theme.of(context).colorScheme.tertiary
        : _statusColor(context, status);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                asset,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.circle, size: 7, color: statusColor),
                const SizedBox(width: 5),
                Text(
                  usingSavedQuote
                      ? l10n.marketSavedQuote
                      : _statusLabel(context, status),
                  style: TextStyle(
                    fontSize: 11,
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _priceCell(
                l10n.investmentBuyUnit(l10n.marketUnitGram),
                buy?.formattedPrice ?? l10n.marketNoSavedQuote,
                numericPrice: buy?.price,
              ),
            ),
            Expanded(
              child: _priceCell(
                l10n.investmentSellUnit(l10n.marketUnitGram),
                sell?.formattedPrice ?? l10n.marketNoSavedQuote,
                numericPrice: sell?.price,
              ),
            ),
          ],
        ),
        if (lastSavedAt != null) ...[
          const SizedBox(height: 5),
          Text(
            l10n.marketLastSavedPrice(_formatDateTime(lastSavedAt)),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }

  Widget _priceCell(String label, String value, {double? numericPrice}) {
    return AnimatedQuoteFlash(
      numericValue: numericPrice,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 2),
            if (numericPrice != null)
              AnimatedMetricValue(
                value: numericPrice,
                builder: (_, v) => Text(
                  '₹${v.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              )
            else
              Text(
                value,
                style: TextStyle(
                  fontSize: numericPrice == null ? 13 : 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
