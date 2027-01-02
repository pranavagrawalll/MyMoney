import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/investment_transaction.dart';
import 'package:mymoney/models/investment_market_price.dart';
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/repositories/account_repository.dart';
import 'package:mymoney/repositories/investment_repository.dart';
import 'package:mymoney/services/investment_price_refresh_manager.dart';
import 'package:mymoney/services/investment_historical_price_service.dart';
import 'package:mymoney/services/market_price_service.dart';
import 'package:mymoney/utils/currency_formatter.dart';
import 'package:mymoney/widgets/app_animations.dart';
import 'package:mymoney/widgets/charts/chart_theme_helpers.dart';
import 'package:mymoney/widgets/charts/chart_zoom_controller.dart';
import 'package:mymoney/widgets/charts/interactive_chart_viewport.dart';
import 'package:mymoney/widgets/cas_portfolio_section.dart';
import 'package:mymoney/widgets/investment_market_watch.dart';
import 'package:mymoney/widgets/page_tutorial_overlay.dart';
import 'package:mymoney/widgets/undo_delete_toast.dart';

class InvestmentScreen extends StatefulWidget {
  final Future<void> Function()? onChanged;
  final String? initialSectionMode;
  final ValueChanged<String>? onSectionModeChanged;
  final String? initialSearchQuery;
  final int navigationRequestId;
  final bool marketWatchEnabled;

  const InvestmentScreen({
    super.key,
    this.onChanged,
    this.initialSectionMode,
    this.onSectionModeChanged,
    this.initialSearchQuery,
    this.navigationRequestId = 0,
    this.marketWatchEnabled = true,
  });

  @override
  State<InvestmentScreen> createState() => _InvestmentScreenState();
}

class _InvestmentScreenState extends State<InvestmentScreen> {
  final InvestmentRepository _repository = InvestmentRepository();
  final AccountRepository _accountRepository = AccountRepository();
  final InvestmentPriceRefreshManager _priceManager =
      InvestmentPriceRefreshManager();
  final InvestmentHistoricalPriceService _historicalService =
      InvestmentHistoricalPriceService();
  final ChartZoomController _portfolioZoom = ChartZoomController();
  final TextEditingController _searchController = TextEditingController();
  String _portfolioQuery = '';
  bool _refreshingPrices = false;
  late String
  _sectionMode; // 'Portfolio' | 'Market Watch' | 'Analytical Graphs'
  InvestmentTransaction? _pendingDeleteEntry;
  int _undoToken = 0;

  bool _loading = true;
  String? _error;
  List<FinanceAccount> _accounts = [];
  List<InvestmentHolding> _holdings = [];
  List<InvestmentTransaction> _activity = [];
  List<InvestmentMarketPrice> _marketPrices = [];
  Map<String, double> _stockLatestPrices = {};

  static const _assetTypes = [
    'Gold',
    'Silver',
    'Stocks',
    'Mutual Funds',
    'Others',
  ];

  @override
  void initState() {
    super.initState();
    _sectionMode = widget.marketWatchEnabled
        ? widget.initialSectionMode ?? 'Portfolio'
        : 'Portfolio';
    final q = widget.initialSearchQuery?.trim() ?? '';
    if (q.isNotEmpty) {
      _portfolioQuery = q;
      _searchController.text = q;
    }
    _initialize();
  }

  @override
  void didUpdateWidget(covariant InvestmentScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.marketWatchEnabled) {
      _sectionMode = 'Portfolio';
    } else if (widget.navigationRequestId != oldWidget.navigationRequestId &&
        widget.initialSectionMode != null) {
      _sectionMode = widget.initialSectionMode!;
    }
    if (widget.marketWatchEnabled &&
        widget.initialSectionMode != null &&
        widget.initialSectionMode != oldWidget.initialSectionMode) {
      _sectionMode = widget.initialSectionMode!;
    }
    if (widget.initialSearchQuery != null &&
        widget.initialSearchQuery != oldWidget.initialSearchQuery) {
      final q = widget.initialSearchQuery!.trim();
      _portfolioQuery = q;
      _searchController.text = q;
    }
  }

  Future<void> _initialize() async {
    try {
      await _priceManager.start();
    } catch (_) {
      // Cached prices and the rest of the investment screen remain usable.
    }
    unawaited(_historicalService.ensureDailyHistorySynced());
    if (mounted) await _load();
  }

  Future<void> _refreshMarketPrices() async {
    if (_refreshingPrices) return;
    setState(() => _refreshingPrices = true);
    final updated = await _priceManager.refresh(manual: true);
    await _load();
    if (!mounted) return;
    setState(() => _refreshingPrices = false);
    final localizations = AppLocalizations.of(context);
    final message = updated
        ? localizations.investmentRefreshSuccess
        : (_priceManager.errorMessage ??
              localizations.investmentRefreshFallback);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _accountRepository.getAccounts(),
        _repository.getHoldings(),
        _repository.getActivity(),
      ]);
      final holdings = results[1] as List<InvestmentHolding>;
      final marketPrices = await _loadHeldAssetPrices(holdings);
      final stockPrices = await _loadHeldStockPrices(holdings);
      if (!mounted) return;
      setState(() {
        _accounts = results[0] as List<FinanceAccount>;
        _holdings = holdings;
        _activity = results[2] as List<InvestmentTransaction>;
        _marketPrices = marketPrices;
        _stockLatestPrices = stockPrices;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<List<InvestmentMarketPrice>> _loadHeldAssetPrices(
    List<InvestmentHolding> holdings,
  ) async {
    final heldTypes = holdings
        .where((holding) => holding.quantity > 0)
        .map((holding) => holding.assetType.toLowerCase())
        .where((type) => type == 'gold' || type == 'silver')
        .toSet();
    if (heldTypes.isEmpty) return [];

    final db = await AppDatabase.instance.database;
    final rows = await db.query(
      'investment_price_cache',
      where:
          'market = ? AND asset_type IN (${List.filled(heldTypes.length, '?').join(',')})',
      whereArgs: [
        'INDIA',
        ...heldTypes.map((type) => type[0].toUpperCase() + type.substring(1)),
      ],
      orderBy: 'asset_type ASC, symbol ASC',
    );
    return rows.map(InvestmentMarketPrice.fromMap).toList();
  }

  Future<Map<String, double>> _loadHeldStockPrices(
    List<InvestmentHolding> holdings,
  ) async {
    final result = <String, double>{};
    for (final h in holdings) {
      if (h.quantity <= 0 || h.quantityUnit == 'Amt.') continue;
      final type = h.assetType.toLowerCase();
      final raw = (h.symbol ?? h.assetName).trim();
      if (raw.isEmpty) continue;

      if (type == 'stocks' ||
          (type == 'others' &&
              h.symbol != null &&
              h.symbol!.trim().isNotEmpty)) {
        try {
          final ticker = _historicalService.normalizeIndianTicker(raw);
          var series = await _historicalService.readStoredStockSeries(
            symbol: ticker,
          );
          if (series.isEmpty) {
            series = await _historicalService.loadStockSeries(
              symbol: ticker,
              range: '30D',
            );
          }
          if (series.isNotEmpty) {
            result[raw.toUpperCase()] = series.last.price;
            result[ticker.toUpperCase()] = series.last.price;
          }
        } catch (_) {
          // Unsupported or offline symbols stay unvalued cleanly.
        }
      } else if (type == 'mutual funds' &&
          h.symbol != null &&
          RegExp(r'^\d+$').hasMatch(h.symbol!.trim())) {
        try {
          final code = h.symbol!.trim();
          var series = await _historicalService.readStoredStockSeries(
            symbol: code,
            assetTypeLabel: 'Mutual Funds',
            purityLabel: 'MF',
          );
          if (series.isEmpty) {
            series = await _historicalService.loadMutualFundSeries(
              schemeCode: code,
            );
          }
          if (series.isNotEmpty) {
            result['MF:$code'] = series.last.price;
          }
        } catch (_) {
          // Keep unvalued cleanly if offline.
        }
      }
    }
    return result;
  }

  InvestmentMarketPrice? _priceFor(String assetType, String side) {
    for (final price in _marketPrices) {
      if (price.assetType.toLowerCase() == assetType.toLowerCase() &&
          price.side.toUpperCase() == side.toUpperCase()) {
        return price;
      }
    }
    return null;
  }

  double get _totalInvested =>
      _holdings.fold(0, (sum, holding) => sum + holding.investedAmount);

  double? _currentValueFor(InvestmentHolding holding) {
    if (holding.quantityUnit == 'Amt.') return null;
    final type = holding.assetType.toLowerCase();
    if (type == 'gold' || type == 'silver') {
      final quote = _priceFor(holding.assetType, 'SELL');
      if (quote == null || quote.price <= 0) return null;
      final unit = holding.quantityUnit.toLowerCase();
      final quantity = unit == 'kg'
          ? holding.quantity * 1000
          : holding.quantity;
      return quantity * quote.price;
    }
    if (type == 'stocks' || type == 'others') {
      final key = (holding.symbol ?? holding.assetName).trim().toUpperCase();
      final price = _stockLatestPrices[key];
      if (price != null && price > 0) {
        return holding.quantity * price;
      }
    }
    if (type == 'mutual funds' && holding.symbol != null) {
      final price = _stockLatestPrices['MF:${holding.symbol!.trim()}'];
      if (price != null && price > 0) {
        return holding.quantity * price;
      }
    }
    return null;
  }

  double? _profitFor(InvestmentHolding holding) {
    final value = _currentValueFor(holding);
    return value == null ? null : value - holding.investedAmount;
  }

  double get _pricedPortfolioValue => _holdings.fold<double>(
    0,
    (sum, holding) => sum + (_currentValueFor(holding) ?? 0),
  );

  double get _pricedPortfolioCost => _holdings.fold<double>(
    0,
    (sum, holding) =>
        sum + (_currentValueFor(holding) == null ? 0 : holding.investedAmount),
  );

  Future<void> _openEntryForm({required bool isBuy}) async {
    if (_accounts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).investmentNoActiveAccount),
        ),
      );
      return;
    }

    final liquidGlass = LiquidGlassScope.of(context);
    final theme = Theme.of(context);
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: !liquidGlass,
      backgroundColor: liquidGlass ? Colors.transparent : null,
      builder: (context) => LiquidGlassSurface(
        enabledOverride: liquidGlass,
        isModal: true,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        tintColor: theme.colorScheme.surface,
        accentColor: theme.colorScheme.primary,
        child: _InvestmentEntrySheet(
          isBuy: isBuy,
          accounts: _accounts,
          holdings: _holdings,
          assetTypes: _assetTypes,
          repository: _repository,
        ),
      ),
    );

    if (saved == true) {
      await _load();
      await widget.onChanged?.call();
    }
  }

  Future<void> _commitPendingEntryDelete(
    InvestmentTransaction item, {
    bool reload = true,
  }) async {
    try {
      await _repository.deleteActivity(item.id);
      if (reload && mounted) {
        await _load();
        await widget.onChanged?.call();
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _deleteEntry(InvestmentTransaction item) async {
    final prev = _pendingDeleteEntry;
    if (prev != null && prev.id != item.id) {
      await _commitPendingEntryDelete(prev, reload: false);
    }
    if (!mounted) return;
    setState(() {
      _pendingDeleteEntry = item;
      _undoToken++;
    });
  }

  void _undoPendingEntry() {
    if (_pendingDeleteEntry == null) return;
    setState(() => _pendingDeleteEntry = null);
  }

  Future<void> _toggleShowOnHome(
    InvestmentTransaction item,
    bool nextShowOnHome,
  ) async {
    try {
      await _repository.setShowOnHome(item.id, nextShowOnHome);
      if (!mounted) return;
      setState(() {
        _activity = _activity
            .map(
              (entry) => entry.id == item.id
                  ? entry.copyWith(showOnHome: nextShowOnHome)
                  : entry,
            )
            .toList();
      });
      await widget.onChanged?.call();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(
            nextShowOnHome
                ? 'Shown on Home Screen'
                : 'Hidden from Home Screen',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _showActivityDetailSheet(InvestmentTransaction item) async {
    var pinned = item.showOnHome;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final isBuy = item.isBuy;
        return StatefulBuilder(
          builder: (ctx, setModalState) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: (isBuy ? Colors.orange : Colors.green)
                            .withValues(alpha: 0.14),
                        child: Icon(
                          isBuy
                              ? Icons.south_west_rounded
                              : Icons.north_east_rounded,
                          color: isBuy
                              ? Colors.orange.shade800
                              : Colors.green.shade700,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${isBuy ? 'Buy' : 'Sell'} • ${item.assetName}',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${item.assetType} • ${item.paymentMethod}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        CurrencyFormatter.formatSigned(
                          item.totalAmount,
                          isIncome: !isBuy,
                          decimals: 2,
                        ),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: isBuy
                              ? theme.colorScheme.error
                              : Colors.green.shade700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Quantity: ${item.quantity} ${item.quantityUnit} × ₹${item.unitPrice.toStringAsFixed(2)}',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Date: ${item.date.day}/${item.date.month}/${item.date.year}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (item.notes != null && item.notes!.trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Notes: ${item.notes!.trim()}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                  const SizedBox(height: 14),
                  const Divider(height: 1),
                  SwitchListTile.adaptive(
                    key: ValueKey('inv_detail_show_on_home_${item.id}'),
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(
                      pinned ? Icons.home_rounded : Icons.home_outlined,
                      color: pinned
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                    title: Text(
                      pinned ? 'Hide from Home Screen' : 'Show on Home Screen',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Text(
                      'Visibility only — never changes Total Balance, holdings, or expense totals.',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: pinned,
                    onChanged: (value) async {
                      setModalState(() => pinned = value);
                      await _toggleShowOnHome(item, value);
                    },
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            _deleteEntry(item);
                          },
                          icon: const Icon(Icons.delete_outline_rounded),
                          label: const Text('Move to Trash'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          child: const Text('Done'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = AppLocalizations.of(context);
    final accent = theme.colorScheme.primary;

    final header = Padding(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                AppLocalizations.of(context).navInvestment,
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TutorialAnchor(
                id: 'investment.modes',
                child: SegmentedButton<String>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    padding: WidgetStatePropertyAll(
                      EdgeInsets.symmetric(horizontal: 10),
                    ),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  segments: [
                    ButtonSegment(
                      value: 'Portfolio',
                      icon: const Icon(Icons.pie_chart_outline_rounded, size: 17),
                      label: Text(
                        AppLocalizations.of(context).tabPortfolio,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (widget.marketWatchEnabled)
                      ButtonSegment(
                        value: 'Market Watch',
                        icon: const Icon(Icons.price_change_outlined, size: 17),
                        label: Text(
                          AppLocalizations.of(context).tabMarketWatch,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    if (widget.marketWatchEnabled)
                      ButtonSegment(
                        value: 'Analytical Graphs',
                        icon: const Icon(Icons.show_chart_rounded, size: 17),
                        label: Text(
                          AppLocalizations.of(context).tabAnalyticalGraphs,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  selected: {_sectionMode},
                  onSelectionChanged: (sel) {
                    final next = sel.first;
                    if (_sectionMode == next) return;
                    setState(() => _sectionMode = next);
                    widget.onSectionModeChanged?.call(next);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            _sectionMode == 'Portfolio'
                ? localizations.investmentPortfolioSubtitle
                : _sectionMode == 'Market Watch'
                ? localizations.investmentMarketWatchSubtitle
                : localizations.investmentAnalyticalGraphsSubtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );

    final query = _portfolioQuery.trim().toLowerCase();
    final filteredHoldings = query.isEmpty
        ? _holdings
        : _holdings
              .where(
                (h) =>
                    h.assetName.toLowerCase().contains(query) ||
                    h.assetType.toLowerCase().contains(query) ||
                    (h.symbol?.toLowerCase().contains(query) ?? false) ||
                    h.quantityUnit.toLowerCase().contains(query),
              )
              .toList();
    final filteredActivity = query.isEmpty
        ? _activity
        : _activity
              .where(
                (a) =>
                    a.assetName.toLowerCase().contains(query) ||
                    a.assetType.toLowerCase().contains(query) ||
                    (a.notes?.toLowerCase().contains(query) ?? false) ||
                    a.paymentMethod.toLowerCase().contains(query),
              )
              .toList();

    final bodyStage = AnimatedTabStage(
      activeKey: ValueKey<String>(
        '${_sectionMode}_${_loading}_${_error != null}',
      ),
      child: _sectionMode == 'Market Watch'
          ? InvestmentMarketWatch(
              viewMode: 'prices_only',
              scrollable: true,
              holdings: _holdings,
              heldMarketPrices: _marketPrices,
              heldStockPrices: _stockLatestPrices,
              initialSearchQuery: _portfolioQuery.trim().isEmpty
                  ? widget.initialSearchQuery
                  : _portfolioQuery.trim(),
            )
          : _sectionMode == 'Analytical Graphs'
          ? InvestmentMarketWatch(
              viewMode: 'charts_only',
              scrollable: true,
              holdings: _holdings,
              heldMarketPrices: _marketPrices,
              heldStockPrices: _stockLatestPrices,
              initialSearchQuery: _portfolioQuery.trim().isEmpty
                  ? widget.initialSearchQuery
                  : _portfolioQuery.trim(),
            )
          : _loading
          ? const Padding(
              padding: EdgeInsets.all(20),
              child: FintechListLoadingSkeleton(),
            )
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline_rounded, size: 42),
                    const SizedBox(height: 12),
                    Text(localizations.investmentCouldNotLoad),
                    const SizedBox(height: 8),
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh),
                      label: Text(localizations.autopayRetry),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 6, 22, 100),
                children: [
                  LiquidGlassSurface(
                    borderRadius: BorderRadius.circular(14),
                    tintColor: Theme.of(context).colorScheme.surface,
                    accentColor: Theme.of(context).colorScheme.primary,
                    child: TextField(
                      controller: _searchController,
                      textAlignVertical: TextAlignVertical.center,
                      onChanged: (v) => setState(() => _portfolioQuery = v),
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        filled: !LiquidGlassScope.of(context),
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        prefixIconConstraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        hintText: AppLocalizations.of(context)
                            .searchInvestmentsHint,
                        suffixIcon: _portfolioQuery.isNotEmpty
                            ? IconButton(
                                tooltip:
                                    localizations.clearInvestmentSearchTooltip,
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _portfolioQuery = '');
                                },
                                icon: const Icon(Icons.close, size: 18),
                              )
                            : null,
                        suffixIconConstraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        border: LiquidGlassScope.of(context)
                            ? InputBorder.none
                            : OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                        enabledBorder: LiquidGlassScope.of(context)
                            ? InputBorder.none
                            : null,
                        focusedBorder: LiquidGlassScope.of(context)
                            ? InputBorder.none
                            : null,
                      ),
                    ),
                  ),
                  if (query.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ActionChip(
                        avatar: const Icon(Icons.show_chart_rounded, size: 16),
                        label: Text(
                          localizations.investmentSearchRates(
                            _portfolioQuery.trim(),
                          ),
                        ),
                        onPressed: () {
                          setState(() => _sectionMode = 'Market Watch');
                          widget.onSectionModeChanged?.call('Market Watch');
                        },
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  AnimatedEntrance(
                    index: 0,
                    child: TutorialAnchor(
                      id: 'investment.summary',
                      child: _PortfolioSummary(
                        totalInvested: _totalInvested,
                        holdingsCount: _holdings.length,
                        currentValue: _pricedPortfolioValue,
                        pricedCost: _pricedPortfolioCost,
                        hasPricedHoldings: _holdings.any(
                          (holding) => _currentValueFor(holding) != null,
                        ),
                      ),
                    ),
                  ),
                  if (_holdings.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    AnimatedEntrance(
                      index: 1,
                      child: _PortfolioAllocationChart(
                        holdings: _holdings,
                        currentValueFor: _currentValueFor,
                        zoomController: _portfolioZoom,
                      ),
                    ),
                  ],
                  if (_holdings.any(
                    (holding) =>
                        holding.quantity > 0 &&
                        (holding.assetType.toLowerCase() == 'gold' ||
                            holding.assetType.toLowerCase() == 'silver'),
                  )) ...[
                    const SizedBox(height: 16),
                    AnimatedEntrance(
                      index: 2,
                      child: _HeldAssetMarketCard(
                        holdings: _holdings,
                        priceFor: _priceFor,
                        onRefresh: _refreshMarketPrices,
                        refreshing: _refreshingPrices,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  TutorialAnchor(
                    id: 'investment.actions',
                    child: Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => _openEntryForm(isBuy: true),
                            icon: const Icon(Icons.add),
                            label: Text(AppLocalizations.of(context).buyLabel),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _openEntryForm(isBuy: false),
                            icon: const Icon(Icons.sell_outlined),
                            label: Text(AppLocalizations.of(context).sellLabel),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  _sectionTitle(
                    AppLocalizations.of(context).myHoldingsTitle,
                    query.isEmpty
                        ? AppLocalizations.of(context)
                              .assetsCountLabel(_holdings.length)
                        : localizations.investmentMatchingHoldings(
                            filteredHoldings.length,
                            _holdings.length,
                          ),
                  ),
                  const SizedBox(height: 10),
                  const TutorialAnchor(
                    id: 'investment.charts',
                    child: CasPortfolioSection(),
                  ),
                  const SizedBox(height: 8),
                  TutorialAnchor(
                    id: 'investment.holdings',
                    child: filteredHoldings.isEmpty
                        ? _EmptyInvestmentCard(
                            icon: Icons.account_balance_wallet_outlined,
                            title: query.isEmpty
                                ? localizations.investmentPortfolioEmpty
                                : localizations.investmentNoMatchingHoldings,
                            message: query.isEmpty
                                ? localizations.investmentAddFirst
                                : localizations.investmentTryAnotherSearch,
                          )
                        : Column(
                            children: filteredHoldings.asMap().entries.map(
                              (e) => AnimatedEntrance(
                                index: e.key + 1,
                                child: _HoldingTile(
                                  holding: e.value,
                                  currentValue: _currentValueFor(e.value),
                                  profitLoss: _profitFor(e.value),
                                ),
                              ),
                            ).toList(),
                          ),
                  ),
                  const SizedBox(height: 24),
                  _sectionTitle(
                    localizations.investmentActivityTitle,
                    query.isEmpty
                        ? localizations.investmentEntriesCount(_activity.length)
                        : localizations.investmentMatchingCount(
                            filteredActivity.length,
                          ),
                  ),
                  const SizedBox(height: 10),
                  if (filteredActivity.isEmpty)
                    _EmptyInvestmentCard(
                      icon: Icons.receipt_long_outlined,
                      title: query.isEmpty
                          ? localizations.investmentNoActivity
                          : localizations.investmentNoMatchingActivity,
                      message: query.isEmpty
                          ? localizations.investmentPurchasesAndSales
                          : localizations.investmentClearOrAdjustSearch,
                    )
                  else
                    ...filteredActivity.asMap().entries.map(
                      (e) => AnimatedEntrance(
                        index: e.key + 2,
                        child: _ActivityTile(
                          item: e.value,
                          isCollapsed: _pendingDeleteEntry?.id == e.value.id,
                          onTap: () => _showActivityDetailSheet(e.value),
                          onToggleShowOnHome: () =>
                              _toggleShowOnHome(e.value, !e.value.showOnHome),
                          onDelete: () => _deleteEntry(e.value),
                        ),
                      ),
                    ),
                  const SizedBox(height: 18),
                  Card(
                    elevation: 0,
                    color: theme.colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.55,
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.info_outline_rounded),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              localizations.investmentValuationDisclaimer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyZ, meta: true):
            _undoPendingEntry,
        const SingleActivator(LogicalKeyboardKey.keyZ, control: true):
            _undoPendingEntry,
      },
      child: Stack(
        children: [
          NestedScrollView(
            headerSliverBuilder: (context, _) => [
              SliverToBoxAdapter(child: header),
            ],
            body: bodyStage,
          ),
          if (_pendingDeleteEntry != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 92,
              child: Center(
                child: UndoDeleteBanner(
                  key: ValueKey('inv_undo_$_undoToken'),
                  duration: const Duration(seconds: 4),
                  message: localizations.investmentUndoDeleted(
                    _pendingDeleteEntry!.assetName,
                  ),
                  accentColor: accent,
                  onUndo: _undoPendingEntry,
                  onTimeout: () {
                    final entry = _pendingDeleteEntry;
                    if (entry != null) {
                      setState(() => _pendingDeleteEntry = null);
                      unawaited(_commitPendingEntryDelete(entry));
                    }
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    if (_pendingDeleteEntry != null) {
      unawaited(_commitPendingEntryDelete(_pendingDeleteEntry!, reload: false));
    }
    _searchController.dispose();
    _portfolioZoom.dispose();
    _priceManager.dispose();
    _historicalService.close();
    super.dispose();
  }

  Widget _sectionTitle(String title, String trailing) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        Text(
          trailing,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

String _localizedQuoteUnit(AppLocalizations localizations, String? unit) =>
    switch (unit?.toLowerCase()) {
      'gram' || 'g' => localizations.marketUnitGram,
      'kg' || 'kilogram' => localizations.marketUnitKilogram,
      _ => unit ?? localizations.marketUnitGram,
    };

class _HeldAssetMarketCard extends StatelessWidget {
  final List<InvestmentHolding> holdings;
  final InvestmentMarketPrice? Function(String assetType, String side) priceFor;
  final VoidCallback onRefresh;
  final bool refreshing;

  const _HeldAssetMarketCard({
    required this.holdings,
    required this.priceFor,
    required this.onRefresh,
    required this.refreshing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = AppLocalizations.of(context);
    final heldTypes = <String>{
      for (final holding in holdings)
        if (holding.quantity > 0 &&
            (holding.assetType.toLowerCase() == 'gold' ||
                holding.assetType.toLowerCase() == 'silver'))
          holding.assetType,
    }.toList();

    return LiquidGlassSurface(
      borderRadius: BorderRadius.circular(18),
      tintColor: theme.colorScheme.surface,
      accentColor: theme.colorScheme.primary,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.show_chart_rounded,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    localizations.investmentMarketCardTitle,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  tooltip: localizations.investmentRefreshMarketPrices,
                  visualDensity: VisualDensity.compact,
                  onPressed: refreshing ? null : onRefresh,
                  icon: refreshing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              localizations.investmentMarketCardDescription,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            for (var i = 0; i < heldTypes.length; i++) ...[
              if (i > 0) const Divider(height: 20),
              _HeldAssetPriceRow(
                assetType: heldTypes[i],
                buy: priceFor(heldTypes[i], 'BUY'),
                sell: priceFor(heldTypes[i], 'SELL'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HeldAssetPriceRow extends StatelessWidget {
  final String assetType;
  final InvestmentMarketPrice? buy;
  final InvestmentMarketPrice? sell;

  const _HeldAssetPriceRow({
    required this.assetType,
    required this.buy,
    required this.sell,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = AppLocalizations.of(context);
    final reference = buy ?? sell;
    final status = reference?.status ?? 'unavailable';
    final statusLabel = switch (status) {
      'fresh' => localizations.investmentFreshQuote,
      'delayed' => localizations.investmentDelayedQuote,
      'stale' => localizations.investmentSavedStaleQuote,
      _ => localizations.investmentPriceUnavailable,
    };
    final statusColor = status == 'fresh'
        ? Colors.green.shade700
        : status == 'delayed'
        ? Colors.orange.shade800
        : theme.colorScheme.onSurfaceVariant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                assetType.toLowerCase() == 'gold'
                    ? localizations.investmentGoldAssetType
                    : localizations.investmentSilverAssetType,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            Text(
              statusLabel,
              style: TextStyle(
                fontSize: 11,
                color: statusColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        Row(
          children: [
            Expanded(
              child: _priceCell(
                context,
                localizations.investmentBuyUnit(
                  _localizedQuoteUnit(localizations, reference?.unit),
                ),
                buy,
              ),
            ),
            Expanded(
              child: _priceCell(
                context,
                localizations.investmentSellUnit(
                  _localizedQuoteUnit(localizations, reference?.unit),
                ),
                sell,
              ),
            ),
          ],
        ),
        if (reference != null) ...[
          const SizedBox(height: 7),
          Text(
            localizations.investmentSourceUpdated(
              reference.source,
              _formatDateTime(reference.fetchedAt),
            ),
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ] else ...[
          const SizedBox(height: 7),
          Text(
            localizations.investmentNoSavedQuote,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }

  Widget _priceCell(
    BuildContext context,
    String label,
    InvestmentMarketPrice? value,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 2),
        Text(
          value?.formattedPrice ?? '—',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  String _formatDateTime(DateTime value) {
    final local = value.toLocal();
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    final period = local.hour >= 12 ? 'PM' : 'AM';
    return '${local.day}/${local.month}/${local.year} $hour:$minute $period';
  }
}

class _PortfolioAllocationChart extends StatelessWidget {
  final List<InvestmentHolding> holdings;
  final double? Function(InvestmentHolding) currentValueFor;
  final ChartZoomController zoomController;

  const _PortfolioAllocationChart({
    required this.holdings,
    required this.currentValueFor,
    required this.zoomController,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final costColor = theme.colorScheme.primary;
    final valColor = isDark ? const Color(0xFF4CD995) : const Color(0xFF159B70);

    final sorted = [...holdings]
      ..sort((a, b) => b.investedAmount.compareTo(a.investedAmount));

    return LiquidGlassSurface(
      borderRadius: BorderRadius.circular(18),
      tintColor: theme.colorScheme.surface,
      accentColor: theme.colorScheme.primary,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: AnimatedChartReveal(
          revealKey: sorted
              .map((e) => '${e.assetName}_${e.investedAmount.round()}')
              .join('_'),
          builder: (context, progress) => InteractiveChartViewport(
            controller: zoomController,
            itemCount: sorted.length,
            minVisibleItems: math.min(2, sorted.length),
            height: 205,
            leftPlotInset: 48,
            rightPlotInset: 10,
            title: AppLocalizations.of(context).portfolioCostValueTitle,
            subtitle: AppLocalizations.of(context).portfolioCostValueSubtitle,
            headerTrailing: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _legendDot(
                    AppLocalizations.of(context).investmentInvestedLabel,
                    costColor,
                  ),
                  const SizedBox(width: 10),
                  _legendDot(
                    AppLocalizations.of(context).investmentCurrentLabel,
                    valColor,
                  ),
                ],
              ),
            ],
            tooltipBuilder: (context, window, visIdx, anchorX) {
              final slice = sorted.sublist(
                window.startIndex,
                window.endIndex + 1,
              );
              final h = slice[visIdx];
              final current = currentValueFor(h);
              final diff = current == null ? null : current - h.investedAmount;
              final pct = (diff != null && h.investedAmount > 0)
                  ? (diff / h.investedAmount) * 100
                  : null;
              return ChartFloatingTooltip(
                title: '${h.assetName} (${h.assetType})',
                anchorFractionX: anchorX,
                deltaPercent: pct,
                rows: [
                  (
                    label: AppLocalizations.of(context).investmentInvestedLabel,
                    value: '₹${h.investedAmount.toStringAsFixed(0)}',
                    color: costColor,
                  ),
                  (
                    label: AppLocalizations.of(context).investmentCurrentLabel,
                    value: current == null
                        ? AppLocalizations.of(context).investmentUnvaluedLabel
                        : '₹${current.toStringAsFixed(0)}',
                    color: valColor,
                  ),
                ],
              );
            },
            builder: (context, window, hoveredVisIdx) {
              final visible = sorted.sublist(
                window.startIndex,
                window.endIndex + 1,
              );
              return CustomPaint(
                painter: _PortfolioAllocationPainter(
                  holdings: visible,
                  currentValues: visible.map(currentValueFor).toList(),
                  costColor: costColor,
                  valueColor: valColor,
                  gridColor: theme.dividerColor,
                  labelColor: theme.colorScheme.onSurfaceVariant,
                  selectedIndex: hoveredVisIdx,
                  revealProgress: progress,
                ),
                child: const SizedBox.expand(),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _legendDot(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }
}

class _PortfolioAllocationPainter extends CustomPainter {
  final List<InvestmentHolding> holdings;
  final List<double?> currentValues;
  final Color costColor;
  final Color valueColor;
  final Color gridColor;
  final Color labelColor;
  final int? selectedIndex;
  final double revealProgress;

  _PortfolioAllocationPainter({
    required this.holdings,
    required this.currentValues,
    required this.costColor,
    required this.valueColor,
    required this.gridColor,
    required this.labelColor,
    required this.selectedIndex,
    this.revealProgress = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (holdings.isEmpty) return;
    const left = 48.0;
    const top = 12.0;
    const bottom = 26.0;
    const right = 10.0;
    final w = math.max(1.0, size.width - left - right);
    final h = math.max(1.0, size.height - top - bottom);

    final allNums = <double>[
      ...holdings.map((e) => e.investedAmount),
      ...currentValues.whereType<double>(),
    ];
    final bounds = ChartMath.safeBounds(
      allNums,
      fallbackMin: 0,
      fallbackMax: 1000,
      includeZero: true,
    );
    final maxVal = math.max(1.0, bounds.max);
    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.35)
      ..strokeWidth = 1;

    for (var i = 0; i <= 3; i++) {
      final frac = i / 3;
      final y = top + h * (1 - frac);
      canvas.drawLine(Offset(left, y), Offset(left + w, y), gridPaint);
      _paintText(
        canvas,
        ChartMath.compactAmount(maxVal * frac),
        Offset(2, y - 6),
        labelColor,
      );
    }

    final slot = w / holdings.length;
    final barW = math.min(20.0, math.max(5.0, slot * 0.28));
    final ticks = ChartMath.pickTickIndices(
      holdings.length,
      maxTicks: 6,
    ).toSet();

    final prog = revealProgress.clamp(0.0, 1.0);
    var lastLabelRight = -1000.0;
    for (var i = 0; i < holdings.length; i++) {
      final cost = holdings[i].investedAmount;
      final current = currentValues[i];
      final cx = left + slot * i + slot / 2;
      final selected = selectedIndex == i;
      final barProg = ChartMath.staggeredBarProgress(prog, i, holdings.length);

      final costH = (cost / maxVal).clamp(0.0, 1.0) * h * barProg;
      final costX = current == null ? cx - barW / 2 : cx - barW - 2;
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(costX, top + h - costH, barW, math.max(2.0, costH)),
          topLeft: const Radius.circular(5),
          topRight: const Radius.circular(5),
        ),
        Paint()
          ..color = selected ? costColor : costColor.withValues(alpha: 0.8),
      );

      if (current != null) {
        final valH = (current / maxVal).clamp(0.0, 1.0) * h * barProg;
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(cx + 2, top + h - valH, barW, math.max(2.0, valH)),
            topLeft: const Radius.circular(5),
            topRight: const Radius.circular(5),
          ),
          Paint()
            ..color = selected ? valueColor : valueColor.withValues(alpha: 0.8),
        );
      }

      if (ticks.contains(i)) {
        final raw = holdings[i].assetName;
        final label = raw.length > 9 ? '${raw.substring(0, 8)}…' : raw;
        lastLabelRight = ChartMath.paintCenteredXLabel(
          canvas,
          text: label,
          centerX: cx,
          y: top + h + 6,
          minLeft: left,
          maxRight: left + w,
          color: labelColor,
          lastRight: lastLabelRight,
          bold: selected,
        );
      }
    }
  }

  void _paintText(
    Canvas canvas,
    String text,
    Offset offset,
    Color color, {
    bool bold = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: 10,
          color: color,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _PortfolioAllocationPainter old) =>
      old.holdings != holdings ||
      old.currentValues != currentValues ||
      old.selectedIndex != selectedIndex ||
      old.revealProgress != revealProgress;
}

class _PortfolioSummary extends StatelessWidget {
  final double totalInvested;
  final int holdingsCount;
  final double currentValue;
  final double pricedCost;
  final bool hasPricedHoldings;

  const _PortfolioSummary({
    required this.totalInvested,
    required this.holdingsCount,
    required this.currentValue,
    required this.pricedCost,
    required this.hasPricedHoldings,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primary,
            Color.lerp(
              theme.colorScheme.primary,
              const Color(0xFF071426),
              0.3,
            )!,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.of(context).totalInvestedUpper,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          AnimatedMetricValue(
            value: totalInvested,
            builder: (context, v) => Text(
              '₹${v.toStringAsFixed(2)}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(
                Icons.pie_chart_outline,
                color: Colors.white70,
                size: 17,
              ),
              const SizedBox(width: 7),
              Text(
                AppLocalizations.of(context).activeHoldingsLabel(holdingsCount),
                style: const TextStyle(color: Colors.white70),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            hasPricedHoldings
                ? AppLocalizations.of(context).currentMarketValuePriced(
                    CurrencyFormatter.format(currentValue, decimals: 2),
                  )
                : AppLocalizations.of(context).currentMarketValueWaiting,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (hasPricedHoldings) ...[
            const SizedBox(height: 4),
            Text(
              'Unrealized P/L: ${CurrencyFormatter.format(currentValue - pricedCost, decimals: 2, showPositiveSign: true)}'
              ' (${pricedCost > 0 ? (((currentValue - pricedCost) / pricedCost) * 100).toStringAsFixed(2) : '0.00'}%)',
              style: TextStyle(
                color: currentValue - pricedCost >= 0
                    ? Colors.lightGreenAccent
                    : Colors.orangeAccent,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Text(
              'Only holdings with an available market quote are included in this valuation.',
              style: TextStyle(color: Colors.white70, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }
}

class _HoldingTile extends StatelessWidget {
  final InvestmentHolding holding;
  final double? currentValue;
  final double? profitLoss;

  const _HoldingTile({
    required this.holding,
    required this.currentValue,
    required this.profitLoss,
  });

  IconData get _icon => switch (holding.assetType.toLowerCase()) {
    'gold' => Icons.workspace_premium_outlined,
    'silver' => Icons.circle_outlined,
    'stocks' => Icons.show_chart_rounded,
    'mutual funds' => Icons.pie_chart_outline_rounded,
    _ => Icons.account_balance_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final returnText = profitLoss == null
        ? 'Return unavailable'
        : '${profitLoss! >= 0 ? '+' : ''}₹${profitLoss!.toStringAsFixed(2)} '
              '(${holding.investedAmount > 0 ? (profitLoss! / holding.investedAmount * 100).toStringAsFixed(2) : '0.00'}%)';

    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: LiquidGlassSurface(
        borderRadius: BorderRadius.circular(18),
        tintColor: theme.colorScheme.surface,
        accentColor: theme.colorScheme.primary,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CircleAvatar(
                backgroundColor: theme.colorScheme.primary.withValues(
                  alpha: 0.10,
                ),
                child: Icon(_icon, color: theme.colorScheme.primary),
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    holding.assetName,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${holding.assetType}${holding.purity == null ? '' : ' • ${holding.purity}'} • ${holding.quantity.toStringAsFixed(4)} ${holding.quantityUnit}'
                    '${holding.symbol == null || holding.symbol!.isEmpty ? '' : ' • ${holding.symbol}'}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 270),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedQuoteFlash(
                    numericValue: currentValue,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 1,
                      ),
                      child: Text(
                        currentValue == null
                            ? 'Value unavailable'
                            : 'Value ₹${currentValue!.toStringAsFixed(2)}',
                        textAlign: TextAlign.end,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  Text(
                    'Invested ₹${holding.investedAmount.toStringAsFixed(2)}',
                    textAlign: TextAlign.end,
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    returnText,
                    textAlign: TextAlign.end,
                    softWrap: true,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: profitLoss == null
                          ? theme.colorScheme.onSurfaceVariant
                          : (profitLoss! >= 0
                                ? Colors.green.shade700
                                : theme.colorScheme.error),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'Avg ₹${holding.averageBuyPrice.toStringAsFixed(2)}',
                    textAlign: TextAlign.end,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  final InvestmentTransaction item;
  final bool isCollapsed;
  final VoidCallback? onTap;
  final VoidCallback? onToggleShowOnHome;
  final VoidCallback onDelete;

  const _ActivityTile({
    required this.item,
    this.isCollapsed = false,
    this.onTap,
    this.onToggleShowOnHome,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isBuy = item.isBuy;
    final homeTooltip = item.showOnHome
        ? 'Hide from Home Screen'
        : 'Show on Home Screen';
    return AnimatedSize(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      child: isCollapsed
          ? const SizedBox.shrink()
          : Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                onTap: onTap,
                leading: CircleAvatar(
                  backgroundColor: (isBuy ? Colors.orange : Colors.green)
                      .withValues(alpha: 0.12),
                  child: Icon(
                    isBuy ? Icons.south_west_rounded : Icons.north_east_rounded,
                    color: isBuy
                        ? Colors.orange.shade800
                        : Colors.green.shade700,
                  ),
                ),
                title: Row(
                  children: [
                    Flexible(
                      child: Text(
                        '${isBuy ? 'Buy' : 'Sell'} • ${item.assetName}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (item.showOnHome) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.12,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Home',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                subtitle: Text(
                  '${item.quantity} ${item.quantityUnit} × ₹${item.unitPrice.toStringAsFixed(2)}'
                  ' • ${item.date.day}/${item.date.month}/${item.date.year}'
                  '\n${item.paymentMethod}',
                ),
                isThreeLine: true,
                trailing: SizedBox(
                  width: 112,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        CurrencyFormatter.formatSigned(
                          item.totalAmount,
                          isIncome: !isBuy,
                          decimals: 2,
                        ),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isBuy
                              ? theme.colorScheme.error
                              : Colors.green.shade700,
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (onToggleShowOnHome != null)
                            IconButton(
                              key: ValueKey(
                                'inv_toggle_home_btn_${item.id}',
                              ),
                              tooltip: homeTooltip,
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 30,
                                minHeight: 28,
                              ),
                              onPressed: onToggleShowOnHome,
                              icon: Icon(
                                item.showOnHome
                                    ? Icons.home_rounded
                                    : Icons.home_outlined,
                                size: 18,
                                color: item.showOnHome
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          IconButton(
                            tooltip: 'Move to Trash',
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 30,
                              minHeight: 28,
                            ),
                            onPressed: onDelete,
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 19,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

class _EmptyInvestmentCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _EmptyInvestmentCard({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return LiquidGlassSurface(
      borderRadius: BorderRadius.circular(18),
      tintColor: Theme.of(context).colorScheme.surface,
      accentColor: Theme.of(context).colorScheme.primary,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            BreathingAccentIcon(
              icon: icon,
              color: Theme.of(context).colorScheme.primary,
              size: 34,
            ),
            const SizedBox(height: 10),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 5),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _InvestmentEntrySheet extends StatefulWidget {
  final bool isBuy;
  final List<FinanceAccount> accounts;
  final List<InvestmentHolding> holdings;
  final List<String> assetTypes;
  final InvestmentRepository repository;

  const _InvestmentEntrySheet({
    required this.isBuy,
    required this.accounts,
    required this.holdings,
    required this.assetTypes,
    required this.repository,
  });

  @override
  State<_InvestmentEntrySheet> createState() => _InvestmentEntrySheetState();
}

class _InvestmentEntrySheetState extends State<_InvestmentEntrySheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _symbolController = TextEditingController();
  final _quantityController = TextEditingController();
  final _priceController = TextEditingController();
  final _notesController = TextEditingController();

  late String _assetType;
  late String _quantityUnit;
  late FinanceAccount _account;
  DateTime _date = DateTime.now();
  String _purity = '24K';
  String? _historicalRateMessage;
  bool _lookingUpRate = false;
  final InvestmentHistoricalPriceService _historicalPrices =
      InvestmentHistoricalPriceService();
  final MarketPriceService _liveMetals = MarketPriceService();
  Timer? _stockLookupDebounce;
  List<StockSearchResult> _stockSuggestions = [];
  List<MutualFundSearchResult> _mfSuggestions = [];
  bool _saving = false;
  int _lookupGeneration = 0;

  List<InvestmentHolding> get _availableHoldings =>
      widget.holdings.where((item) => item.quantity > 0).toList();

  @override
  void initState() {
    super.initState();
    _assetType = widget.isBuy
        ? 'Gold'
        : (_availableHoldings.isNotEmpty
              ? _availableHoldings.first.assetType
              : 'Gold');
    _quantityUnit = _defaultUnitFor(_assetType);
    _account = widget.accounts.first;
    if (!widget.isBuy && _availableHoldings.isNotEmpty) {
      final first = _availableHoldings.first;
      _nameController.text = first.assetName;
      _symbolController.text = first.symbol ?? '';
      _quantityUnit = first.quantityUnit;
    }
    if (_assetType == 'Gold' ||
        _assetType == 'Silver' ||
        (_assetType == 'Stocks' && !widget.isBuy)) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _lookupHistoricalRate(),
      );
    }
  }

  String _defaultUnitFor(String type) {
    if (type == 'Gold' || type == 'Silver') return 'gram';
    if (type == 'Stocks') return 'share';
    return 'unit';
  }

  String _localizedAssetType(AppLocalizations localizations, String type) =>
      switch (type) {
        'Gold' => localizations.investmentGoldAssetType,
        'Silver' => localizations.investmentSilverAssetType,
        'Stocks' => localizations.investmentStocksAssetType,
        'Mutual Funds' => localizations.investmentMutualFundsAssetType,
        'Others' => localizations.investmentOtherAssetType,
        _ => type,
      };

  String _localizedQuantityUnit(AppLocalizations localizations, String unit) =>
      switch (unit) {
        'gram' => localizations.gramUnit,
        'kg' => localizations.kilogramUnit,
        'share' => localizations.shareUnit,
        'unit' => localizations.genericUnit,
        'Amt.' => localizations.investmentAmountUnit,
        _ => unit,
      };

  Future<void> _lookupHistoricalRate() async {
    final generation = ++_lookupGeneration;
    final localizations = AppLocalizations.of(context);
    if (_quantityUnit == 'Amt.') {
      if (_priceController.text.trim().isEmpty) {
        _priceController.text = '1';
      }
      if (mounted) {
        setState(() {
          _lookingUpRate = false;
          _historicalRateMessage = localizations.investmentAmountBasedEntry;
        });
      }
      return;
    }
    if (_assetType == 'Stocks' ||
        (_assetType == 'Others' && _symbolController.text.trim().isNotEmpty)) {
      await _lookupStockRate(generation);
      return;
    }
    if (_assetType == 'Mutual Funds') {
      await _lookupMutualFundRate(generation);
      return;
    }
    if (_assetType != 'Gold' && _assetType != 'Silver') {
      if (mounted) setState(() => _historicalRateMessage = null);
      return;
    }

    final requested = DateTime(_date.year, _date.month, _date.day);
    final side = widget.isBuy ? 'BUY' : 'SELL';
    final sideLabel = widget.isBuy
        ? localizations.investmentBuyLabel
        : localizations.investmentSellLabel;
    final purity = _assetType == 'Silver' ? '999' : _purity;
    final now = DateTime.now();
    final isToday =
        requested.year == now.year &&
        requested.month == now.month &&
        requested.day == now.day;

    if (mounted) {
      setState(() {
        _lookingUpRate = true;
        _historicalRateMessage = localizations.investmentFetchingHistoricalRate(
          sideLabel,
          _formatRateDate(requested),
        );
      });
    }

    try {
      final db = await AppDatabase.instance.database;

      // Prefer a genuine side-specific quote stored for this exact date.
      final historyRows = await db.query(
        'investment_price_history',
        columns: ['price', 'as_of', 'source', 'quote_side', 'purity'],
        where: 'asset_type = ? AND market = ? AND quote_side = ? AND DATE(as_of) = DATE(?) AND (purity = ? OR (purity IS NULL AND ? IN (?, ?)))',
        whereArgs: [
          _assetType,
          'INDIA',
          side,
          requested.toIso8601String(),
          purity,
          purity,
          '24K',
          '999',
        ],
        orderBy: 'as_of DESC',
        limit: 1,
      );

      if (historyRows.isNotEmpty) {
        final row = historyRows.first;
        final rate = (row['price'] as num).toDouble();
        if (rate > 0 && mounted && generation == _lookupGeneration) {
          _priceController.text = rate.toStringAsFixed(2);
          final quoteDate = DateTime.parse(row['as_of'] as String);
          setState(() {
            _historicalRateMessage = localizations.investmentSavedSideQuote(
              sideLabel,
              _formatRateDate(quoteDate),
              InvestmentHistoricalPriceService.stripOhlcMetadata(
                row['source'] as String? ?? '',
              ),
            );
          });
          return;
        }
      }

      // For today's 24K Gold / Silver, also check/refresh live OroPocket BUY/SELL.
      if (isToday && (_assetType == 'Silver' || purity == '24K')) {
        var cacheRows = await db.query(
          'investment_price_cache',
          columns: ['price', 'as_of', 'source', 'price_status', 'fetched_at'],
          where: 'asset_type = ? AND market = ? AND symbol = ?',
          whereArgs: [_assetType, 'INDIA', side],
          limit: 1,
        );
        final fetchedAt = cacheRows.isEmpty
            ? null
            : DateTime.tryParse(cacheRows.first['fetched_at'] as String? ?? '');
        final needsLiveFetch =
            cacheRows.isEmpty ||
            fetchedAt == null ||
            DateTime.now().difference(fetchedAt) > const Duration(minutes: 15);
        if (needsLiveFetch) {
          try {
            final snapshot = await _liveMetals.fetchIndianGoldSilver();
            final nowIso = DateTime.now().toIso8601String();
            final asOfIso = snapshot.asOf.toIso8601String();
            final age = DateTime.now().difference(snapshot.asOf).inMinutes;
            final status = age <= 45
                ? 'fresh'
                : (age <= 180 ? 'delayed' : 'stale');
            final entries = [
              (asset: 'Gold', side: 'BUY', price: snapshot.goldBuy),
              (asset: 'Gold', side: 'SELL', price: snapshot.goldSell),
              (asset: 'Silver', side: 'BUY', price: snapshot.silverBuy),
              (asset: 'Silver', side: 'SELL', price: snapshot.silverSell),
            ];
            await db.transaction((txn) async {
              for (final item in entries) {
                final id =
                    'india_${item.asset.toLowerCase()}_${item.side.toLowerCase()}';
                await txn.insert('investment_price_cache', {
                  'id': id,
                  'asset_type': item.asset,
                  'asset_name': item.asset,
                  'symbol': item.side,
                  'market': 'INDIA',
                  'price': item.price,
                  'currency': 'INR',
                  'price_unit': 'gram',
                  'source': snapshot.source,
                  'price_status': status,
                  'as_of': asOfIso,
                  'fetched_at': nowIso,
                }, conflictAlgorithm: ConflictAlgorithm.replace);
              }
            });
            cacheRows = await db.query(
              'investment_price_cache',
              columns: ['price', 'as_of', 'source', 'price_status'],
              where: 'asset_type = ? AND market = ? AND symbol = ?',
              whereArgs: [_assetType, 'INDIA', side],
              limit: 1,
            );
          } catch (_) {
            // Fall through to cached/historical lookup below.
          }
        }
        if (cacheRows.isNotEmpty) {
          final row = cacheRows.first;
          final rate = (row['price'] as num).toDouble();
          if (rate > 0 && mounted && generation == _lookupGeneration) {
            _priceController.text = rate.toStringAsFixed(2);
            final quoteDate = DateTime.tryParse(row['as_of'] as String? ?? '');
            final quoteStatus = switch (row['price_status'] as String?) {
              'fresh' => localizations.investmentFreshQuote,
              'delayed' => localizations.investmentDelayedQuote,
              'stale' => localizations.investmentSavedStaleQuote,
              _ => localizations.investmentPriceUnavailable,
            };
            setState(() {
              _historicalRateMessage = quoteDate == null
                  ? localizations.investmentLiveSideQuoteNoDate(
                      sideLabel,
                      row['source'] as String? ?? '',
                    )
                  : localizations.investmentLiveSideQuote(
                      sideLabel,
                      _formatRateDate(quoteDate),
                      row['source'] as String? ?? '',
                      quoteStatus,
                    );
            });
            return;
          }
        }
      }

      // Auto-fetch and persist everyday IBJA history so any date gets its rate.
      final lookup = await _historicalPrices.getRateForDateResult(
        assetType: _assetType,
        date: requested,
        purity: purity,
        fetchIfMissing: true,
      );

      if (!mounted || generation != _lookupGeneration) return;
      if (lookup != null) {
        final benchmark = lookup.point;
        _priceController.text = benchmark.price.toStringAsFixed(2);
        setState(() {
          _historicalRateMessage = lookup.carriedForward
              ? localizations.investmentMarketClosedRate(
                  _formatRateDate(requested),
                  purity,
                  _formatRateDate(benchmark.date),
                  benchmark.source,
                )
              : localizations.investmentAutoFetchedBenchmark(
                  purity,
                  _formatRateDate(benchmark.date),
                  benchmark.source,
                );
        });
      } else {
        setState(() {
          _historicalRateMessage = localizations.investmentNoIbjaNearby(
            _formatRateDate(requested),
          );
        });
      }
    } catch (error) {
      if (!mounted || generation != _lookupGeneration) return;
      setState(() {
        _historicalRateMessage = localizations.investmentRateLookupUnavailable(
          error.toString(),
        );
      });
    } finally {
      if (mounted && generation == _lookupGeneration) {
        setState(() => _lookingUpRate = false);
      }
    }
  }

  Future<void> _lookupStockRate(int generation) async {
    final localizations = AppLocalizations.of(context);
    final symbolInput = _symbolController.text.trim();
    final nameInput = _nameController.text.trim();
    final query = symbolInput.isNotEmpty ? symbolInput : nameInput;
    if (query.isEmpty) {
      if (mounted && generation == _lookupGeneration) {
        setState(() {
          _lookingUpRate = false;
          _historicalRateMessage = localizations.investmentEnterStockOrName;
        });
      }
      return;
    }

    final requested = DateTime(_date.year, _date.month, _date.day);
    if (mounted && generation == _lookupGeneration) {
      setState(() {
        _lookingUpRate = true;
        _historicalRateMessage = localizations.investmentFetchingGrowwRate(
          query,
          _formatRateDate(requested),
        );
      });
    }

    try {
      final lookup = await _historicalPrices.getStockRateForDateResult(
        symbol: query,
        date: requested,
      );
      if (!mounted || generation != _lookupGeneration) return;
      if (lookup != null) {
        final point = lookup.point;
        if (_symbolController.text.trim().isEmpty && point.symbol != null) {
          _symbolController.text = point.symbol!;
        }
        if (_nameController.text.trim().isEmpty && point.symbol != null) {
          _nameController.text = point.symbol!;
        }
        _priceController.text = point.price.toStringAsFixed(2);
        setState(() {
          _historicalRateMessage = lookup.carriedForward
              ? localizations.investmentMarketClosedStockRate(
                  _formatRateDate(requested),
                  _formatRateDate(point.date),
                  point.source,
                )
              : localizations.investmentAutoFetchedStockRate(
                  point.symbol ?? query,
                  _formatRateDate(point.date),
                  point.source,
                );
        });
      } else {
        setState(() {
          _historicalRateMessage = localizations.investmentNoStockCloseNearby(
            _formatRateDate(requested),
            query,
          );
        });
      }
    } catch (error) {
      if (!mounted || generation != _lookupGeneration) return;
      setState(() {
        _historicalRateMessage = localizations.investmentStockFetchError(
          query,
          error.toString(),
        );
      });
    } finally {
      if (mounted && generation == _lookupGeneration) {
        setState(() => _lookingUpRate = false);
      }
    }
  }

  Future<void> _lookupMutualFundRate(int generation) async {
    final localizations = AppLocalizations.of(context);
    final codeInput = _symbolController.text.trim();
    final nameInput = _nameController.text.trim();
    final query = codeInput.isNotEmpty ? codeInput : nameInput;
    if (query.isEmpty) {
      if (mounted && generation == _lookupGeneration) {
        setState(() {
          _lookingUpRate = false;
          _historicalRateMessage =
              localizations.investmentSearchMutualFundOrCode;
        });
      }
      return;
    }

    final requested = DateTime(_date.year, _date.month, _date.day);
    if (mounted && generation == _lookupGeneration) {
      setState(() {
        _lookingUpRate = true;
        _historicalRateMessage = localizations.investmentFetchingAmfiNav(
          query,
          _formatRateDate(requested),
        );
      });
    }

    try {
      final lookup = await _historicalPrices.getMutualFundNavForDateResult(
        schemeOrQuery: query,
        date: requested,
      );
      if (!mounted || generation != _lookupGeneration) return;
      if (lookup != null) {
        final point = lookup.point;
        if (_symbolController.text.trim().isEmpty && point.symbol != null) {
          _symbolController.text = point.symbol!;
        }
        _priceController.text = point.price.toStringAsFixed(4);
        setState(() {
          _historicalRateMessage = lookup.carriedForward
              ? localizations.investmentMarketClosedNav(
                  _formatRateDate(requested),
                  _formatRateDate(point.date),
                  point.source,
                )
              : localizations.investmentAutoFetchedNav(
                  _formatRateDate(point.date),
                  point.source,
                );
        });
      } else {
        setState(() {
          _historicalRateMessage = localizations.investmentNoNavNearby(
            _formatRateDate(requested),
            query,
          );
        });
      }
    } catch (error) {
      if (!mounted || generation != _lookupGeneration) return;
      setState(() {
        _historicalRateMessage = localizations.investmentFundNavError(
          error.toString(),
        );
      });
    } finally {
      if (mounted && generation == _lookupGeneration) {
        setState(() => _lookingUpRate = false);
      }
    }
  }

  void _onStockTextChanged(String value, {bool fromSymbol = false}) {
    if (_assetType != 'Stocks' &&
        _assetType != 'Mutual Funds' &&
        _assetType != 'Others') {
      return;
    }
    _stockLookupDebounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.length < 2) {
      if (mounted) {
        setState(() {
          _stockSuggestions = [];
          _mfSuggestions = [];
        });
      }
      return;
    }
    _stockLookupDebounce = Timer(const Duration(milliseconds: 450), () async {
      try {
        if (_assetType == 'Mutual Funds') {
          final results = await _historicalPrices.searchMutualFunds(trimmed);
          if (!mounted) return;
          setState(() => _mfSuggestions = results);
          if (fromSymbol && RegExp(r'^\d{5,7}$').hasMatch(trimmed)) {
            _lookupHistoricalRate();
          }
        } else {
          final results = await _historicalPrices.searchStocks(trimmed);
          if (!mounted) return;
          setState(() => _stockSuggestions = results);
          if (fromSymbol &&
              RegExp(r'^[A-Za-z0-9._-]{2,20}$').hasMatch(trimmed)) {
            _lookupHistoricalRate();
          }
        }
      } catch (_) {
        // Ignore transient search errors while typing.
      }
    });
  }

  String _formatRateDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year}';

  void _selectAssetType(String? value) {
    if (value == null) return;
    setState(() {
      _assetType = value;
      _quantityUnit = _defaultUnitFor(value);
      _stockSuggestions = [];
      _mfSuggestions = [];
      if (!widget.isBuy) {
        final matching = _availableHoldings.where(
          (item) => item.assetType == value,
        );
        if (matching.isNotEmpty) {
          _nameController.text = matching.first.assetName;
          _symbolController.text = matching.first.symbol ?? '';
          _quantityUnit = matching.first.quantityUnit;
        } else {
          _nameController.clear();
          _symbolController.clear();
        }
      }
    });
    _lookupHistoricalRate();
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (selected != null) {
      setState(() => _date = selected);
      _lookupHistoricalRate();
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    try {
      final quantity = double.parse(_quantityController.text.trim());
      final price = double.parse(_priceController.text.trim());
      final name = _nameController.text.trim();
      final symbol = _symbolController.text.trim();

      final args = {
        'assetType': _assetType,
        'assetName': name,
        'symbol': symbol.isEmpty ? null : symbol,
        'purity': _assetType == 'Gold'
            ? _purity
            : (_assetType == 'Silver' ? '999' : null),
        'accountId': _account.id,
        'paymentMethod': _account.type,
        'quantity': quantity,
        'quantityUnit': _quantityUnit,
        'unitPrice': price,
        'date': _date,
        'notes': _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
      };

      if (widget.isBuy) {
        await widget.repository.addBuy(
          assetType: args['assetType'] as String,
          assetName: args['assetName'] as String,
          symbol: args['symbol'] as String?,
          purity: args['purity'] as String?,
          accountId: args['accountId'] as String,
          paymentMethod: args['paymentMethod'] as String,
          quantity: args['quantity'] as double,
          quantityUnit: args['quantityUnit'] as String,
          unitPrice: args['unitPrice'] as double,
          date: args['date'] as DateTime,
          notes: args['notes'] as String?,
        );
      } else {
        await widget.repository.addSell(
          assetType: args['assetType'] as String,
          assetName: args['assetName'] as String,
          symbol: args['symbol'] as String?,
          purity: args['purity'] as String?,
          accountId: args['accountId'] as String,
          paymentMethod: args['paymentMethod'] as String,
          quantity: args['quantity'] as double,
          quantityUnit: args['quantityUnit'] as String,
          unitPrice: args['unitPrice'] as double,
          date: args['date'] as DateTime,
          notes: args['notes'] as String?,
        );
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  @override
  void dispose() {
    _stockLookupDebounce?.cancel();
    _nameController.dispose();
    _symbolController.dispose();
    _quantityController.dispose();
    _priceController.dispose();
    _notesController.dispose();
    _historicalPrices.close();
    _liveMetals.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final isSell = !widget.isBuy;
    final localizations = AppLocalizations.of(context);
    final matchingHoldings = _availableHoldings
        .where((item) => item.assetType == _assetType)
        .toList();

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isSell
                    ? localizations.investmentSellFormTitle
                    : localizations.investmentBuyFormTitle,
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _assetType,
                decoration: InputDecoration(
                  labelText: localizations.assetTypeLabel,
                  border: OutlineInputBorder(),
                ),
                items: widget.assetTypes
                    .map(
                      (type) => DropdownMenuItem(
                        value: type,
                        child: Text(_localizedAssetType(localizations, type)),
                      ),
                    )
                    .toList(),
                onChanged: _selectAssetType,
              ),
              if (_assetType == 'Gold') ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _purity,
                  decoration: InputDecoration(
                    labelText: localizations.goldPurityLabel,
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: '24K', child: Text('24K (999)')),
                    DropdownMenuItem(value: '22K', child: Text('22K (916)')),
                    DropdownMenuItem(value: '18K', child: Text('18K (750)')),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _purity = value);
                    _lookupHistoricalRate();
                  },
                ),
              ],
              if (_assetType == 'Others' && !isSell) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final preset in const [
                      ('ETF (Groww)', 'unit'),
                      ('Fixed Deposit', 'Amt.'),
                      ('PPF / EPF', 'Amt.'),
                      ('SGB / Bonds', 'unit'),
                      ('NPS', 'Amt.'),
                    ])
                      ActionChip(
                        label: Text(preset.$1),
                        onPressed: () {
                          setState(() {
                            if (preset.$1 != 'ETF (Groww)') {
                              _nameController.text = preset.$1;
                              _symbolController.clear();
                            } else {
                              _nameController.clear();
                            }
                            _quantityUnit = preset.$2;
                            if (_quantityUnit == 'Amt.') {
                              _priceController.text = '1';
                            }
                          });
                          _lookupHistoricalRate();
                        },
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              if (isSell && matchingHoldings.isNotEmpty)
                DropdownButtonFormField<String>(
                  initialValue:
                      matchingHoldings.any(
                        (item) => item.assetName == _nameController.text,
                      )
                      ? _nameController.text
                      : matchingHoldings.first.assetName,
                  decoration: InputDecoration(
                    labelText: localizations.selectHoldingLabel,
                    border: OutlineInputBorder(),
                  ),
                  items: matchingHoldings.map((item) {
                    return DropdownMenuItem(
                      value: item.assetName,
                      child: Text(
                        '${item.assetName} (${item.quantity} ${item.quantityUnit})',
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    final selected = matchingHoldings.firstWhere(
                      (item) => item.assetName == value,
                    );
                    setState(() {
                      _nameController.text = selected.assetName;
                      _symbolController.text = selected.symbol ?? '';
                      _quantityUnit = selected.quantityUnit;
                    });
                    _lookupHistoricalRate();
                  },
                )
              else
                TextFormField(
                  controller: _nameController,
                  onChanged: (v) => _onStockTextChanged(v, fromSymbol: false),
                  decoration: InputDecoration(
                    labelText: _assetType == 'Mutual Funds'
                        ? localizations.schemeOrFundNameLabel
                        : localizations.assetNameLabel,
                    hintText: _assetType == 'Stocks'
                        ? localizations.investmentStockNameHint
                        : _assetType == 'Mutual Funds'
                        ? localizations.investmentFundNameHint
                        : _assetType == 'Others'
                        ? localizations.investmentOtherNameHint
                        : localizations.investmentMetalNameHint,
                    border: const OutlineInputBorder(),
                  ),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? localizations.investmentEnterAssetName
                      : null,
                ),
              if (!isSell || matchingHoldings.isEmpty) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _symbolController,
                        textCapitalization: TextCapitalization.characters,
                        onChanged: (v) =>
                            _onStockTextChanged(v, fromSymbol: true),
                        decoration: InputDecoration(
                          labelText: _assetType == 'Stocks'
                              ? localizations.stockSymbolLabel
                              : _assetType == 'Mutual Funds'
                              ? localizations.mfSchemeCodeLabel
                              : _assetType == 'Others'
                              ? localizations.etfTickerSymbolLabel
                              : localizations.optionalSymbolLabel,
                          hintText: _assetType == 'Mutual Funds'
                              ? localizations.investmentFundCodeHint
                              : localizations.investmentSymbolHint,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                    if (_assetType == 'Stocks' ||
                        _assetType == 'Mutual Funds' ||
                        _assetType == 'Others') ...[
                      const SizedBox(width: 8),
                      FilledButton.tonalIcon(
                        onPressed: _lookingUpRate
                            ? null
                            : _lookupHistoricalRate,
                        icon: const Icon(Icons.sync_rounded, size: 18),
                        label: Text(localizations.investmentFetchRate),
                      ),
                    ],
                  ],
                ),
                if ((_assetType == 'Stocks' || _assetType == 'Others') &&
                    _stockSuggestions.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    constraints: const BoxConstraints(maxHeight: 150),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: _stockSuggestions.length,
                      itemBuilder: (context, index) {
                        final item = _stockSuggestions[index];
                        return ListTile(
                          dense: true,
                          title: Text(item.title),
                          subtitle: Text('${item.exchange}: ${item.symbol}'),
                          onTap: () {
                            setState(() {
                              _nameController.text = item.title;
                              _symbolController.text = item.normalizedTicker;
                              _stockSuggestions = [];
                            });
                            _lookupHistoricalRate();
                          },
                        );
                      },
                    ),
                  ),
                if (_assetType == 'Mutual Funds' && _mfSuggestions.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    constraints: const BoxConstraints(maxHeight: 160),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: _mfSuggestions.length,
                      itemBuilder: (context, index) {
                        final item = _mfSuggestions[index];
                        return ListTile(
                          dense: true,
                          title: Text(item.schemeName),
                          subtitle: Text(
                            localizations.investmentAmfiSchemeCode(
                              item.schemeCode,
                            ),
                          ),
                          onTap: () {
                            setState(() {
                              _nameController.text = item.schemeName;
                              _symbolController.text = item.schemeCode;
                              _mfSuggestions = [];
                            });
                            _lookupHistoricalRate();
                          },
                        );
                      },
                    ),
                  ),
              ],
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: ValueKey('qty_unit_$_quantityUnit'),
                initialValue:
                    const [
                      'gram',
                      'kg',
                      'share',
                      'unit',
                      'Amt.',
                    ].contains(_quantityUnit)
                    ? _quantityUnit
                    : 'unit',
                decoration: InputDecoration(
                  labelText: localizations.quantityUnitLabel,
                  border: OutlineInputBorder(),
                ),
                items: [
                  DropdownMenuItem(
                    value: 'gram',
                    child: Text(_localizedQuantityUnit(localizations, 'gram')),
                  ),
                  DropdownMenuItem(
                    value: 'kg',
                    child: Text(_localizedQuantityUnit(localizations, 'kg')),
                  ),
                  DropdownMenuItem(
                    value: 'share',
                    child: Text(_localizedQuantityUnit(localizations, 'share')),
                  ),
                  DropdownMenuItem(
                    value: 'unit',
                    child: Text(_localizedQuantityUnit(localizations, 'unit')),
                  ),
                  DropdownMenuItem(
                    value: 'Amt.',
                    child: Text(_localizedQuantityUnit(localizations, 'Amt.')),
                  ),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _quantityUnit = value;
                    if (value == 'Amt.') {
                      _priceController.text = '1';
                    }
                  });
                  _lookupHistoricalRate();
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _quantityController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                ],
                decoration: InputDecoration(
                  labelText: _quantityUnit == 'Amt.'
                      ? localizations.amountInvestedLabel
                      : localizations.quantityLabel,
                  helperText: isSell && matchingHoldings.isNotEmpty
                      ? localizations.investmentAvailableQuantity(
                          matchingHoldings
                              .firstWhere(
                                (item) =>
                                    item.assetName == _nameController.text,
                                orElse: () => matchingHoldings.first,
                              )
                              .quantity
                              .toString(),
                          _localizedQuantityUnit(localizations, _quantityUnit),
                        )
                      : (_quantityUnit == 'Amt.'
                            ? localizations.investmentEnterTotalInvested
                            : null),
                  border: const OutlineInputBorder(),
                ),
                validator: (value) {
                  final parsed = double.tryParse(value ?? '');
                  if (parsed == null || parsed <= 0) {
                    return _quantityUnit == 'Amt.'
                        ? localizations.investmentValidInvestedAmount
                        : localizations.investmentValidQuantity;
                  }
                  return null;
                },
              ),
              if (_assetType == 'Silver')
                Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(localizations.investmentSilverBenchmark),
                ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _priceController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                ],
                decoration: InputDecoration(
                  labelText: _quantityUnit == 'Amt.'
                      ? 'Rate per ₹1 unit (default 1)'
                      : (_assetType == 'Mutual Funds'
                            ? 'NAV per unit (₹)'
                            : 'Rate per unit (₹)'),
                  border: const OutlineInputBorder(),
                ),
                validator: (value) {
                  final parsed = double.tryParse(value ?? '');
                  if (parsed == null || parsed < 0) return 'Enter a valid rate';
                  return null;
                },
              ),
              if (_lookingUpRate)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: LinearProgressIndicator(),
                ),
              if (_historicalRateMessage != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    _historicalRateMessage!,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              const SizedBox(height: 12),
              DropdownButtonFormField<FinanceAccount>(
                initialValue: _account,
                decoration: const InputDecoration(
                  labelText: 'Money account',
                  border: OutlineInputBorder(),
                ),
                items: widget.accounts.map((account) {
                  return DropdownMenuItem(
                    value: account,
                    child: Text(
                      '${account.name} • ₹${account.balance.toStringAsFixed(2)}',
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _account = value);
                },
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_month_outlined),
                title: const Text('Transaction date'),
                subtitle: Text('${_date.day}/${_date.month}/${_date.year}'),
                trailing: TextButton(
                  onPressed: _pickDate,
                  child: const Text('Change'),
                ),
              ),
              TextFormField(
                controller: _notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(isSell ? 'Confirm Sale' : 'Confirm Purchase'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
