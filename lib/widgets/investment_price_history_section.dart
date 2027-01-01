import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/services/investment_historical_price_service.dart';
import 'package:mymoney/services/market_graph_preferences.dart';
import 'package:mymoney/services/market_usage_telemetry.dart';
import 'package:mymoney/services/technical_indicators.dart';
import 'package:mymoney/widgets/app_animations.dart';
import 'package:mymoney/widgets/charts/chart_theme_helpers.dart';
import 'package:mymoney/widgets/charts/chart_zoom_controller.dart';
import 'package:mymoney/widgets/charts/interactive_chart_viewport.dart';
import 'package:mymoney/widgets/market_charts/groww_instrument_dialog.dart';
import 'package:mymoney/widgets/market_charts/market_price_painters.dart';
import 'package:mymoney/widgets/undo_delete_toast.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Historical & live intraday market analysis for Gold, Silver, Physical Copper,
/// separate Groww Live ETFs, and Custom Stocks.
class InvestmentPriceHistorySection extends StatefulWidget {
  final int reloadToken;
  final String? externalAsset;
  final String? externalSymbol;
  final int externalSelectionToken;
  final Set<String> visibleItems;
  final ValueChanged<Set<String>>? onVisibilityChanged;

  const InvestmentPriceHistorySection({
    super.key,
    this.reloadToken = 0,
    this.externalAsset,
    this.externalSymbol,
    this.externalSelectionToken = 0,
    this.visibleItems = const {
      'gold24k',
      'silver',
      'copper',
      'copperScrap',
      'liveCandles',
      'intradayMovement',
      'monthlyAverage',
      'weeklyAverage',
      'histogram',
      'comparison',
      'growwStocks',
      'growwEtfs',
    },
    this.onVisibilityChanged,
  });

  @override
  State<InvestmentPriceHistorySection> createState() =>
      _InvestmentPriceHistorySectionState();
}

class _InvestmentPriceHistorySectionState
    extends State<InvestmentPriceHistorySection> {
  final InvestmentHistoricalPriceService _service =
      InvestmentHistoricalPriceService();

  static const _stockPrefsKey = 'mymoney_market_watch_custom_stocks';
  static const _etfPrefsKey = 'mymoney_market_watch_etfs';
  static const List<String> _defaultEtfs = [
    'GOLDBEES.NS',
    'SILVERBEES.NS',
    'NIFTYBEES.NS',
    'BANKBEES.NS',
    'ITBEES.NS',
    'JUNIORBEES.NS',
    'CPSEETF.NS',
  ];

  // Asset categories:
  // - 'Gold': IBJA INR/gram
  // - 'Silver': IBJA INR/gram
  // - 'Copper': Physical Copper (Westmetall LME + Frankfurter INR/kg)
  // - 'ETFs': Completely separate Groww Live ETFs section
  // - 'Stocks': Custom Groww NSE/BSE stocks
  String _asset = 'Gold';
  String _purity = '24K';
  String? _selectedStockSymbol;
  List<String> _customStocks = [];
  String _selectedEtfSymbol = 'GOLDBEES.NS';
  List<String> _etfList = List<String>.from(_defaultEtfs);
  String? _pendingDeletedStock;
  int _stockUndoToken = 0;
  String _range = '90D';
  String _chartType = 'Candles';
  String _comparisonTab = 'assets'; // 'assets' | 'purity'
  int _intradayIntervalMinutes = 1;
  int _visibleCandleLimit = 0; // 0 = show all bars in selected range
  bool _showVolumeBars = true;
  bool _showGridLines = true;
  bool _hollowBullish = false;
  bool _showCanvasTooltip = false;
  bool _showAverageLine = true;
  bool _showAreaFill = true;
  final Set<TechnicalIndicator> _enabledIndicators = {};
  DateTime _liveClock = DateTime.now();
  DateTime? _lastLiveTickAt;
  bool _livePollInFlight = false;
  Timer? _liveTimer;
  Timer? _clockTimer;

  bool _loading = true;
  bool _refreshing = false;
  bool _disposed = false;
  String? _fetchError;
  List<HistoricalPricePoint> _allPoints = [];
  int? _selectedIndex;
  final ChartZoomController _mainZoom = ChartZoomController();
  final ChartZoomController _monthlyZoom = ChartZoomController();
  final ChartZoomController _moveZoom = ChartZoomController();
  final ChartZoomController _weeklyZoom = ChartZoomController();
  final ChartZoomController _histZoom = ChartZoomController();
  final ChartZoomController _compZoom = ChartZoomController();
  final ChartZoomController _purityZoom = ChartZoomController();
  final ScrollController _mainHScroll = ScrollController();
  final ScrollController _rsiHScroll = ScrollController();
  final ScrollController _macdHScroll = ScrollController();
  bool _syncingHScroll = false;
  Map<String, List<HistoricalPricePoint>> _comparisonSeries = {};
  Set<String> _visibleGraphItems = MarketGraphPreferences.defaults;
  int _loadGeneration = 0;

  void _resetAllChartZooms() {
    _mainZoom.reset();
    _monthlyZoom.reset();
    _moveZoom.reset();
    _weeklyZoom.reset();
    _histZoom.reset();
    _compZoom.reset();
    _purityZoom.reset();
  }

  bool get _isGrowwAsset => _asset == 'Stocks' || _asset == 'ETFs';

  bool get _activeAssetVisible => switch (_asset) {
    'Gold' => _isGraphVisible('gold24k'),
    'Silver' => _isGraphVisible('silver'),
    'Copper' => _isGraphVisible('copper'),
    'Stocks' => _isGraphVisible('growwStocks'),
    'ETFs' => _isGraphVisible('growwEtfs'),
    _ => true,
  };

  String? get _activeGrowwSymbol => switch (_asset) {
    'ETFs' => _selectedEtfSymbol,
    'Stocks' => _selectedStockSymbol,
    _ => null,
  };

  String get _unitLabel => switch (_asset) {
    'Copper' => 'kg',
    'Gold' || 'Silver' => 'gram',
    'ETFs' => 'unit',
    _ => 'share',
  };

  DateTime? get _fromDate {
    final now = DateTime.now();
    switch (_range) {
      case '1D':
        return DateTime(now.year, now.month, now.day);
      case '30D':
        return now.subtract(const Duration(days: 30));
      case '90D':
        return now.subtract(const Duration(days: 90));
      case '6M':
        return DateTime(now.year, now.month - 6, now.day);
      case '1Y':
        return DateTime(now.year - 1, now.month, now.day);
      default:
        return null;
    }
  }

  List<HistoricalPricePoint> get _points {
    if (_range == '1D' && _isGrowwAsset) {
      return _allPoints;
    }
    final from = _fromDate;
    if (from == null) return _allPoints;
    final filtered = _allPoints
        .where((point) => !point.date.isBefore(from))
        .toList();
    if (_range == '1D' && filtered.isEmpty && _allPoints.isNotEmpty) {
      return [_allPoints.last];
    }
    return filtered;
  }

  @override
  void initState() {
    super.initState();
    _mainHScroll.addListener(() => _syncHorizontalScroll(_mainHScroll));
    _rsiHScroll.addListener(() => _syncHorizontalScroll(_rsiHScroll));
    _macdHScroll.addListener(() => _syncHorizontalScroll(_macdHScroll));
    _initializeChart();
  }

  void _syncHorizontalScroll(ScrollController source) {
    if (_syncingHScroll || !source.hasClients) return;
    _syncingHScroll = true;
    try {
      final offset = source.offset;
      for (final target in [_mainHScroll, _rsiHScroll, _macdHScroll]) {
        if (identical(target, source) || !target.hasClients) continue;
        final clamped = offset.clamp(
          0.0,
          target.position.maxScrollExtent,
        );
        if ((target.offset - clamped).abs() > 0.5) {
          target.jumpTo(clamped);
        }
      }
    } finally {
      _syncingHScroll = false;
    }
  }

  @override
  void didUpdateWidget(covariant InvestmentPriceHistorySection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_sameSet(oldWidget.visibleItems, widget.visibleItems)) {
      _visibleGraphItems = Set<String>.from(widget.visibleItems);
    }
    if (oldWidget.externalSelectionToken != widget.externalSelectionToken &&
        widget.externalAsset != null) {
      unawaited(
        _applyExternalSelection(
          asset: widget.externalAsset!,
          symbol: widget.externalSymbol,
        ),
      );
      return;
    }
    if (oldWidget.reloadToken != widget.reloadToken) {
      _load(force: true);
    }
  }

  Future<void> _applyExternalSelection({
    required String asset,
    String? symbol,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    var targetAsset = asset;
    if (symbol != null && symbol.trim().isNotEmpty) {
      final clean = await _service.resolveStockSymbol(symbol.trim());
      if (asset == 'ETFs') {
        if (!_etfList.contains(clean)) {
          _etfList = [..._etfList, clean];
          await prefs.setStringList(_etfPrefsKey, _etfList);
        }
        _selectedEtfSymbol = clean;
        targetAsset = 'ETFs';
      } else {
        if (!_customStocks.contains(clean)) {
          _customStocks = [..._customStocks, clean];
          await prefs.setStringList(_stockPrefsKey, _customStocks);
        }
        _selectedStockSymbol = clean;
        targetAsset = 'Stocks';
      }
    }
    if (!mounted) return;
    setState(() {
      _asset = targetAsset;
      _selectedIndex = null;
    });
    _resetAllChartZooms();
    _configureLiveTimer();
    await _load(force: true);
  }

  Future<void> _initializeChart() async {
    await _loadSavedLists();
    unawaited(_service.ensureDailyHistorySynced());
    if (mounted) {
      unawaited(_load(force: true));
      _configureLiveTimer();
    }
  }

  Future<void> _loadSavedLists() async {
    final prefs = await SharedPreferences.getInstance();
    final savedStocks = prefs.getStringList(_stockPrefsKey) ?? [];
    final savedEtfs = prefs.getStringList(_etfPrefsKey);
    final savedGraphItems = prefs.getStringList(
      MarketGraphPreferences.storageKey,
    );
    if (!mounted) return;
    setState(() {
      _customStocks = savedStocks.toSet().toList();
      if (_selectedStockSymbol == null ||
          !_customStocks.contains(_selectedStockSymbol)) {
        _selectedStockSymbol = _customStocks.isNotEmpty
            ? _customStocks.first
            : null;
      }
      _etfList = (savedEtfs != null && savedEtfs.isNotEmpty)
          ? savedEtfs.toSet().toList()
          : List<String>.from(_defaultEtfs);
      if (savedGraphItems != null) {
        _visibleGraphItems = savedGraphItems
            .where(MarketGraphPreferences.labels.containsKey)
            .toSet();
      } else {
        _visibleGraphItems = MarketGraphPreferences.defaults;
      }
      if (!_etfList.contains(_selectedEtfSymbol)) {
        _selectedEtfSymbol = _etfList.first;
      }
    });
    widget.onVisibilityChanged?.call(Set<String>.from(_visibleGraphItems));
  }

  bool _sameSet(Set<String> left, Set<String> right) =>
      left.length == right.length && left.every(right.contains);

  bool _isGraphVisible(String key) => _visibleGraphItems.contains(key);

  Future<void> _toggleGraphItem(String key) async {
    final isVisible = !_visibleGraphItems.contains(key);
    final next = Set<String>.from(_visibleGraphItems);
    if (isVisible) {
      next.add(key);
    } else {
      next.remove(key);
    }
    setState(() => _visibleGraphItems = next);
    widget.onVisibilityChanged?.call(Set<String>.from(next));
    unawaited(MarketGraphPreferences.save(next));
    final type = switch (key) {
      'gold24k' || 'silver' || 'copper' || 'copperScrap' => 'commodity',
      'growwStocks' || 'growwEtfs' => 'stock',
      _ => 'graph',
    };
    MarketUsageTelemetry.instance.log(
      itemKey: key,
      itemType: type,
      action: isVisible ? 'toggle_on' : 'toggle_off',
    );
  }

  void _configureLiveTimer() {
    _liveTimer?.cancel();
    _clockTimer?.cancel();
    if (!mounted || _disposed) return;

    if (!_isGrowwAsset) {
      // For Gold / Silver / Copper, keep 1D or Candle views fresh when active.
      if (_range == '1D') {
        _liveTimer = Timer.periodic(const Duration(seconds: 15), (_) {
          if (!mounted || _disposed || _isGrowwAsset) return;
          _load(force: true);
        });
      }
      return;
    }

    _liveClock = DateTime.now();
    // Live running clock ticks every second and never pauses on Groww charts.
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _disposed || !_isGrowwAsset) return;
      setState(() => _liveClock = DateTime.now());
    });
    if (_activeGrowwSymbol == null) return;
    _liveTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!mounted || _disposed || !_isGrowwAsset) return;
      _pollLiveTick();
    });
  }

  Future<void> _pollLiveTick() async {
    final sym = _activeGrowwSymbol;
    if (sym == null || _refreshing || _livePollInFlight) return;
    _livePollInFlight = true;
    try {
      final loaded = await _service.loadStockSeries(
        symbol: sym,
        range: _range,
        forceRefresh: true,
        assetTypeLabel: _asset == 'ETFs' ? 'ETFs' : 'Stocks',
        purityLabel: _asset == 'ETFs' ? 'ETF' : 'CUSTOM',
        intradayIntervalMinutes: _intradayIntervalMinutes,
      );
      if (!mounted || _disposed || _activeGrowwSymbol != sym) return;
      setState(() {
        _allPoints = loaded;
        _lastLiveTickAt = DateTime.now();
        _liveClock = _lastLiveTickAt!;
        _fetchError = null;
      });
    } catch (_) {
      // Keep last good live candles/line visible if a poll misses.
    } finally {
      _livePollInFlight = false;
    }
  }

  Future<Map<String, List<HistoricalPricePoint>>> _readComparisonFromCache({
    required DateTime? from,
  }) async {
    const keys = <String, String>{
      'Gold 24K': '24K',
      'Gold 22K': '22K',
      'Gold 18K': '18K',
      'Silver': '999',
    };
    final entries = await Future.wait(
      keys.entries.map((entry) async {
        final type = entry.key == 'Silver' ? 'Silver' : 'Gold';
        try {
          final rows = await _service.readStoredSeries(
            assetType: type,
            purity: entry.value,
            from: from,
          );
          return MapEntry(entry.key, rows);
        } catch (_) {
          return MapEntry(entry.key, <HistoricalPricePoint>[]);
        }
      }),
    );
    final result = Map<String, List<HistoricalPricePoint>>.fromEntries(entries);
    try {
      result['Copper LME'] = await _service.readStoredCopperSeries(from: from);
    } catch (_) {
      result['Copper LME'] = [];
    }
    for (final ticker in _customStocks) {
      try {
        result['Stock $ticker'] = await _service.readStoredStockSeries(
          symbol: ticker,
          from: from,
        );
      } catch (_) {
        result['Stock $ticker'] = [];
      }
    }
    return result;
  }

  Future<List<HistoricalPricePoint>> _readCachedForActive(
    DateTime? from,
  ) async {
    final growwSym = _activeGrowwSymbol;
    if (_isGrowwAsset) {
      if (growwSym == null) return [];
      if (_range == '1D') {
        return _service.readMemoryStockSeries(
              symbol: growwSym,
              range: _range,
              intradayIntervalMinutes: _intradayIntervalMinutes,
            ) ??
            [];
      }
      final stored = await _service.readStoredStockSeries(
        symbol: growwSym,
        assetTypeLabel: _asset == 'ETFs' ? 'ETFs' : 'Stocks',
        purityLabel: _asset == 'ETFs' ? 'ETF' : 'CUSTOM',
      );
      if (stored.isNotEmpty) return stored;
      return _service.readMemoryStockSeries(
            symbol: growwSym,
            range: 'All',
          ) ??
          _service.readMemoryStockSeries(
            symbol: growwSym,
            range: '1Y',
          ) ??
          _service.readMemoryStockSeries(
            symbol: growwSym,
            range: _range,
            intradayIntervalMinutes: _intradayIntervalMinutes,
          ) ??
          [];
    }
    if (_asset == 'Copper') {
      return _service.readStoredCopperSeries();
    }
    final selectedPurity = _asset == 'Silver' ? '999' : _purity;
    return _service.readStoredSeries(
      assetType: _asset,
      purity: selectedPurity,
    );
  }

  Future<void> _load({bool force = false}) async {
    final localizations = AppLocalizations.of(context);
    final generation = ++_loadGeneration;
    final selectedAsset = _asset;
    final selectedPurity = selectedAsset == 'Silver' ? '999' : _purity;
    final from = _fromDate;
    final growwSym = _activeGrowwSymbol;

    setState(() {
      _loading = _allPoints.isEmpty;
      _refreshing = true;
      _fetchError = null;
      _selectedIndex = null;
    });

    try {
      if (_disposed) return;
      final cached = await Future.wait<dynamic>([
        _readCachedForActive(from),
        _readComparisonFromCache(from: from),
      ]);
      if (!mounted || _disposed || generation != _loadGeneration) return;
      setState(() {
        _allPoints = cached[0] as List<HistoricalPricePoint>;
        _comparisonSeries =
            cached[1] as Map<String, List<HistoricalPricePoint>>;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _loading = false;
        _fetchError = AppLocalizations.of(context)
            .chartCacheReadError(error.toString());
      });
    }

    final fetchErrors = <String>[];
    List<HistoricalPricePoint>? liveSeries;
    try {
      if (_isGrowwAsset && growwSym != null) {
        liveSeries = await _service.loadStockSeries(
          symbol: growwSym,
          range: _range,
          forceRefresh: force,
          assetTypeLabel: selectedAsset == 'ETFs' ? 'ETFs' : 'Stocks',
          purityLabel: selectedAsset == 'ETFs' ? 'ETF' : 'CUSTOM',
          intradayIntervalMinutes: _intradayIntervalMinutes,
        );
        if (_range == '30D' && from != null) {
          final existing = await _service.readStoredStockSeries(
            symbol: growwSym,
            assetTypeLabel: selectedAsset == 'ETFs' ? 'ETFs' : 'Stocks',
            purityLabel: selectedAsset == 'ETFs' ? 'ETF' : 'CUSTOM',
          );
          final warmupBars = existing
              .where((p) => p.date.isBefore(from))
              .length;
          if (warmupBars < 45) {
            try {
              await _service.loadStockSeries(
                symbol: growwSym,
                range: '1Y',
                forceRefresh: force,
                assetTypeLabel: selectedAsset == 'ETFs' ? 'ETFs' : 'Stocks',
                purityLabel: selectedAsset == 'ETFs' ? 'ETF' : 'CUSTOM',
              );
            } catch (_) {
              // Warmup backfill is best-effort when offline.
            }
          }
        }
      } else if (selectedAsset == 'Copper') {
        liveSeries = await _service.loadCopperSeries(forceRefresh: force);
      } else if (selectedAsset == 'Gold' || selectedAsset == 'Silver') {
        await _service.loadSeries(
          assetType: selectedAsset,
          purity: selectedPurity,
          forceRefresh: force,
        );
      }
    } catch (error) {
      fetchErrors.add(error.toString());
    }

    if (selectedAsset != 'Copper' &&
        _isGraphVisible('comparison') &&
        _isGraphVisible('copper')) {
      try {
        await _service.loadCopperSeries(forceRefresh: force);
      } catch (error) {
        fetchErrors.add(localizations.marketCopperFetchError(error.toString()));
      }
    }

    if (!mounted || _disposed || generation != _loadGeneration) return;
    try {
      final refreshed = await Future.wait<dynamic>([
        liveSeries != null && _isGrowwAsset && _range == '1D'
            ? Future.value(liveSeries)
            : _readCachedForActive(from),
        _readComparisonFromCache(from: from),
      ]);
      if (!mounted || _disposed || generation != _loadGeneration) return;
      var rows = refreshed[0] as List<HistoricalPricePoint>;
      if (rows.isEmpty && liveSeries != null && liveSeries.isNotEmpty) {
        rows = liveSeries;
      }
      setState(() {
        _allPoints = rows;
        _comparisonSeries =
            refreshed[1] as Map<String, List<HistoricalPricePoint>>;
        _lastLiveTickAt = _isGrowwAsset ? DateTime.now() : _lastLiveTickAt;
        _loading = false;
        _refreshing = false;
        _fetchError = rows.isEmpty && fetchErrors.isNotEmpty
            ? fetchErrors.first
            : null;
      });
    } catch (error) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _loading = false;
        _refreshing = false;
        _fetchError = error.toString();
      });
    }
  }

  Future<void> _addInstrument({required bool isEtf}) async {
    final selectedTicker = await showDialog<String>(
      context: context,
      builder: (_) => AddGrowwInstrumentDialog(service: _service, isEtf: isEtf),
    );
    if (selectedTicker == null || selectedTicker.trim().isEmpty || !mounted) {
      return;
    }

    try {
      final ticker = await _service.resolveStockSymbol(selectedTicker);
      if (!mounted) return;
      final list = isEtf ? _etfList : _customStocks;
      final prefsKey = isEtf ? _etfPrefsKey : _stockPrefsKey;

      if (list.contains(ticker)) {
        setState(() {
          if (isEtf) {
            _selectedEtfSymbol = ticker;
            _asset = 'ETFs';
          } else {
            _selectedStockSymbol = ticker;
            _asset = 'Stocks';
          }
        });
        _configureLiveTimer();
        await _load(force: true);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context).marketTickerAlreadyTracked(ticker),
              ),
            ),
          );
        }
        return;
      }

      await _service.loadStockSeries(
        symbol: ticker,
        range: _range,
        forceRefresh: true,
        assetTypeLabel: isEtf ? 'ETFs' : 'Stocks',
        purityLabel: isEtf ? 'ETF' : 'CUSTOM',
      );

      final updated = [...list, ticker];
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(prefsKey, updated);
      if (!mounted) return;
      setState(() {
        if (isEtf) {
          _etfList = updated;
          _selectedEtfSymbol = ticker;
          _asset = 'ETFs';
        } else {
          _customStocks = updated;
          _selectedStockSymbol = ticker;
          _asset = 'Stocks';
        }
      });
      _configureLiveTimer();
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context).marketAddInstrumentError(
              isEtf ? 'ETF' : 'stock',
              error.toString(),
            ),
          ),
        ),
      );
    }
  }

  Future<void> _commitPendingStockDelete(String symbol) async {
    final updated = _customStocks.where((item) => item != symbol).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_stockPrefsKey, updated);
    if (!mounted) return;
    setState(() {
      _customStocks = updated;
      if (_selectedStockSymbol == symbol) {
        _selectedStockSymbol = updated.isEmpty ? null : updated.first;
        if (updated.isEmpty) _asset = 'Gold';
      }
    });
  }

  Future<void> _removeSelectedStock() async {
    final selected = _selectedStockSymbol;
    if (selected == null) return;
    final prev = _pendingDeletedStock;
    if (prev != null && prev != selected) {
      await _commitPendingStockDelete(prev);
    }
    if (!mounted) return;
    setState(() {
      _pendingDeletedStock = selected;
      _stockUndoToken++;
      final remaining = _customStocks.where((s) => s != selected).toList();
      _selectedStockSymbol = remaining.isEmpty ? null : remaining.first;
    });
    _configureLiveTimer();
    _load();
  }

  void _undoRemoveStock() {
    final pending = _pendingDeletedStock;
    if (pending == null) return;
    setState(() {
      _pendingDeletedStock = null;
      if (_customStocks.contains(pending)) {
        _selectedStockSymbol = pending;
        _asset = 'Stocks';
      }
    });
    _configureLiveTimer();
    _load();
  }

  @override
  void dispose() {
    _disposed = true;
    _loadGeneration++;
    _liveTimer?.cancel();
    _clockTimer?.cancel();
    if (_pendingDeletedStock != null) {
      unawaited(_commitPendingStockDelete(_pendingDeletedStock!));
    }
    _mainZoom.dispose();
    _monthlyZoom.dispose();
    _moveZoom.dispose();
    _weeklyZoom.dispose();
    _histZoom.dispose();
    _compZoom.dispose();
    _purityZoom.dispose();
    _mainHScroll.dispose();
    _rsiHScroll.dispose();
    _macdHScroll.dispose();
    _service.close();
    super.dispose();
  }

  Color _indicatorColor(TechnicalIndicator indicator) => switch (indicator) {
    TechnicalIndicator.sma20 => Colors.amber.shade700,
    TechnicalIndicator.ema9 => Colors.cyan.shade600,
    TechnicalIndicator.ema20 => Colors.deepPurple.shade500,
    TechnicalIndicator.bollinger => Colors.indigo.shade500,
    TechnicalIndicator.vwap => Colors.pink.shade600,
    TechnicalIndicator.rsi14 => Colors.purple.shade600,
    TechnicalIndicator.macd => Colors.blue.shade600,
  };

  Future<void> _openChartCustomizationDialog() async {
    var zoomLimit = _visibleCandleLimit;
    var showVol = _showVolumeBars;
    var showGrid = _showGridLines;
    var hollow = _hollowBullish;
    var tooltip = _showCanvasTooltip;
    var avgLine = _showAverageLine;
    var areaFill = _showAreaFill;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          title: Text(AppLocalizations.of(context).customizeMarketChart),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Visible Zoom Window (Bars)',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final lim in [0, 120, 60, 30])
                        ChoiceChip(
                          label: Text(
                            lim == 0
                                ? AppLocalizations.of(context).marketAllInRange
                                : AppLocalizations.of(context)
                                      .marketLastBars(lim),
                          ),
                          selected: zoomLimit == lim,
                          onSelected: (_) =>
                              setModalState(() => zoomLimit = lim),
                        ),
                    ],
                  ),
                  const Divider(height: 18),
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(AppLocalizations.of(context).showVolumeBars),
                    value: showVol,
                    onChanged: (v) => setModalState(() => showVol = v),
                  ),
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      AppLocalizations.of(context).showGridlinesGuides,
                    ),
                    value: showGrid,
                    onChanged: (v) => setModalState(() => showGrid = v),
                  ),
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      AppLocalizations.of(context).hollowBullishCandles,
                    ),
                    value: hollow,
                    onChanged: (v) => setModalState(() => hollow = v),
                  ),
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(AppLocalizations.of(context).floatingOhlcvHud),
                    value: tooltip,
                    onChanged: (v) => setModalState(() => tooltip = v),
                  ),
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(AppLocalizations.of(context).dashedAvgBaseline),
                    value: avgLine,
                    onChanged: (v) => setModalState(() => avgLine = v),
                  ),
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      AppLocalizations.of(context).gradientAreaShading,
                    ),
                    value: areaFill,
                    onChanged: (v) => setModalState(() => areaFill = v),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(AppLocalizations.of(context).cancel),
            ),
            FilledButton(
              onPressed: () {
                if (zoomLimit == 0) {
                  _mainZoom.reset();
                } else {
                  _mainZoom.showLastItems(zoomLimit, _points.length);
                }
                setState(() {
                  _visibleCandleLimit = zoomLimit;
                  _showVolumeBars = showVol;
                  _showGridLines = showGrid;
                  _hollowBullish = hollow;
                  _showCanvasTooltip = tooltip;
                  _showAverageLine = avgLine;
                  _showAreaFill = areaFill;
                  _selectedIndex = null;
                });
                Navigator.of(ctx).pop();
              },
              child: Text(AppLocalizations.of(context).applyLabel),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openIndicatorPicker() async {
    final initial = Set<TechnicalIndicator>.from(_enabledIndicators);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              title: Text(AppLocalizations.of(context).tradingIndicatorsTitle),
              content: SizedBox(
                width: 420,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppLocalizations.of(context).priceOverlaysLabel,
                        style: Theme.of(context).textTheme.labelLarge
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      for (final ind in TechnicalIndicator.values.where(
                        (e) => e.isOverlay,
                      ))
                        CheckboxListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          value: initial.contains(ind),
                          secondary: Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: _indicatorColor(ind),
                              shape: BoxShape.circle,
                            ),
                          ),
                          title: Text(ind.shortLabel),
                          subtitle: Text(
                            _indicatorDescription(
                              ind,
                              AppLocalizations.of(context),
                            ),
                            style: const TextStyle(fontSize: 11),
                          ),
                          onChanged: (checked) {
                            setModalState(() {
                              if (checked ?? false) {
                                initial.add(ind);
                              } else {
                                initial.remove(ind);
                              }
                            });
                            setState(() {
                              if (checked ?? false) {
                                _enabledIndicators.add(ind);
                              } else {
                                _enabledIndicators.remove(ind);
                              }
                            });
                          },
                        ),
                      const Divider(height: 16),
                      Text(
                        AppLocalizations.of(context).momentumOscillatorsLabel,
                        style: Theme.of(context).textTheme.labelLarge
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      for (final ind in TechnicalIndicator.values.where(
                        (e) => !e.isOverlay,
                      ))
                        CheckboxListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          value: initial.contains(ind),
                          secondary: Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: _indicatorColor(ind),
                              shape: BoxShape.circle,
                            ),
                          ),
                          title: Text(ind.shortLabel),
                          subtitle: Text(
                            _indicatorDescription(
                              ind,
                              AppLocalizations.of(context),
                            ),
                            style: const TextStyle(fontSize: 11),
                          ),
                          onChanged: (checked) {
                            setModalState(() {
                              if (checked ?? false) {
                                initial.add(ind);
                              } else {
                                initial.remove(ind);
                              }
                            });
                            setState(() {
                              if (checked ?? false) {
                                _enabledIndicators.add(ind);
                              } else {
                                _enabledIndicators.remove(ind);
                              }
                            });
                          },
                        ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    setModalState(initial.clear);
                    setState(_enabledIndicators.clear);
                  },
                  child: Text(AppLocalizations.of(context).clearAllLabel),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(AppLocalizations.of(context).done),
                ),
              ],
            );
          },
        );
      },
    );
  }

  List<_MonthAverage> get _monthlyAverages {
    final groups = <String, List<HistoricalPricePoint>>{};
    for (final point in _points) {
      final key =
          '${point.date.year}-${point.date.month.toString().padLeft(2, '0')}';
      (groups[key] ??= []).add(point);
    }
    final result = groups.entries.map((entry) {
      final values = entry.value.map((point) => point.price).toList();
      final average = values.reduce((a, b) => a + b) / values.length;
      return _MonthAverage(entry.key, average, entry.value.length);
    }).toList();
    result.sort((a, b) => a.month.compareTo(b.month));
    return result;
  }

  List<_DailyMove> get _dailyMoves {
    final points = _points;
    final result = <_DailyMove>[];
    for (var i = 1; i < points.length; i++) {
      final previous = points[i - 1].price;
      if (previous == 0) continue;
      result.add(
        _DailyMove(
          points[i].date,
          ((points[i].price - previous) / previous) * 100,
        ),
      );
    }
    return result;
  }

  List<double> get _histogramBins {
    final values = _points.map((point) => point.price).toList();
    if (values.isEmpty) return [];
    final minValue = values.reduce(math.min);
    final maxValue = values.reduce(math.max);
    const count = 8;
    if (maxValue == minValue) {
      return [values.length.toDouble(), ...List<double>.filled(count - 1, 0)];
    }
    final bins = List<double>.filled(count, 0);
    for (final value in values) {
      final index = (((value - minValue) / (maxValue - minValue)) * count)
          .floor()
          .clamp(0, count - 1)
          .toInt();
      bins[index]++;
    }
    return bins;
  }

  List<_MonthAverage> get _weeklyAverages {
    final groups = <String, List<HistoricalPricePoint>>{};
    for (final point in _points) {
      final monday = point.date.subtract(
        Duration(days: point.date.weekday - 1),
      );
      final key =
          '${monday.year}-${monday.month.toString().padLeft(2, '0')}-${monday.day.toString().padLeft(2, '0')}';
      (groups[key] ??= []).add(point);
    }
    return groups.entries.map((entry) {
      final vals = entry.value.map((point) => point.price).toList();
      return _MonthAverage(
        entry.key,
        vals.reduce((a, b) => a + b) / vals.length,
        vals.length,
      );
    }).toList();
  }

  Map<String, List<double>> _alignedIndexedSeries(
    List<String> keys, {
    String? commonBaseKey,
  }) {
    final byKey = <String, Map<String, double>>{};
    final allDates = <String>{};
    for (final key in keys) {
      final rows = _comparisonSeries[key] ?? const <HistoricalPricePoint>[];
      final values = <String, double>{};
      for (final row in rows) {
        final dateKey =
            '${row.date.year}-${row.date.month.toString().padLeft(2, '0')}-${row.date.day.toString().padLeft(2, '0')}';
        values[dateKey] = row.price;
      }
      byKey[key] = values;
      allDates.addAll(values.keys);
    }
    final dates = allDates.toList()..sort();
    final result = <String, List<double>>{};
    for (final key in keys) {
      final map = byKey[key] ?? const <String, double>{};
      final validDates = map.keys.toList()..sort();
      if (dates.isEmpty || validDates.isEmpty) {
        result[key] = [];
        continue;
      }
      final baseDate = commonBaseKey == null
          ? validDates.first
          : validDates.firstWhere(
              (date) => (byKey[commonBaseKey]?[date] ?? 0) > 0,
              orElse: () => validDates.first,
            );
      final base = commonBaseKey == null
          ? map[baseDate]!
          : (byKey[commonBaseKey]?[baseDate] ?? map[baseDate]!);
      if (base <= 0) {
        result[key] = [];
        continue;
      }
      var lastObserved = map[validDates.first]!;
      var nextValidIndex = 0;
      result[key] = dates.map((date) {
        if (date.compareTo(validDates.first) < 0) {
          return double.nan;
        } else {
          while (nextValidIndex < validDates.length &&
              validDates[nextValidIndex].compareTo(date) <= 0) {
            lastObserved = map[validDates[nextValidIndex]]!;
            nextValidIndex++;
          }
        }
        return lastObserved / base * 100;
      }).toList();
    }
    return result;
  }

  String _friendlyFetchError(String error, AppLocalizations l10n) {
    if (error.contains('HTTP 500')) {
      return l10n.marketProviderServerError;
    }
    if (error.contains('HTTP 503')) {
      return l10n.marketProviderUnavailable;
    }
    return l10n.marketProviderRefreshError(error);
  }

  String _date(DateTime date, {bool includeTime = false}) {
    final localizations = MaterialLocalizations.of(context);
    final d = localizations.formatMediumDate(date);
    if (!includeTime) return d;
    return AppLocalizations.of(context).marketDateAtTime(
      d,
      localizations.formatTimeOfDay(TimeOfDay.fromDateTime(date)),
    );
  }

  String _subtitleForAsset(AppLocalizations l10n) {
    return switch (_asset) {
      'Stocks' => l10n.marketStocksSubtitle(
        _selectedStockSymbol ?? l10n.selectStockLabel,
      ),
      'ETFs' => l10n.marketEtfsSubtitle(_selectedEtfSymbol),
      'Copper' => l10n.marketCopperSubtitle(_copperSourceLabel(_allPoints)),
      _ => l10n.marketDefaultSubtitle,
    };
  }

  String _copperSourceLabel(List<HistoricalPricePoint> points) {
    if (points.isEmpty) {
      return AppLocalizations.of(context).marketNoCopperSource;
    }
    final source = points.last.source.toLowerCase();
    if (source.contains('yahoo')) {
      return AppLocalizations.of(context).marketYahooCopperSource;
    }
    if (source.contains('westmetall')) {
      return AppLocalizations.of(context).marketWestmetallCopperSource;
    }
    return points.last.source;
  }

  String _indicatorDescription(
    TechnicalIndicator indicator,
    AppLocalizations l10n,
  ) => switch (indicator) {
    TechnicalIndicator.sma20 => l10n.indicatorSmaDescription,
    TechnicalIndicator.ema9 => l10n.indicatorEmaFastDescription,
    TechnicalIndicator.ema20 => l10n.indicatorEmaMediumDescription,
    TechnicalIndicator.bollinger => l10n.indicatorBollingerDescription,
    TechnicalIndicator.vwap => l10n.indicatorVwapDescription,
    TechnicalIndicator.rsi14 => l10n.indicatorRsiDescription,
    TechnicalIndicator.macd => l10n.indicatorMacdDescription,
  };

  Map<String, String> _localizedComparisonNames(AppLocalizations l10n) => {
    'Gold 24K': l10n.marketGoldPurityLabel('24K'),
    'Gold 22K': l10n.marketGoldPurityLabel('22K'),
    'Gold 18K': l10n.marketGoldPurityLabel('18K'),
    'Silver': l10n.marketAssetSilver,
    'Copper LME': l10n.marketCopperLmeLabel,
    for (final ticker in _customStocks)
      'Stock $ticker': l10n.marketStockSymbolLabel(ticker),
  };

  String _selectedPointSummary(
    HistoricalPricePoint p,
    AppLocalizations localizations,
  ) {
    final when = _date(p.date, includeTime: p.isIntraday);
    if (p.hasOhlc) {
      final volume = p.volume == null
          ? ''
          : localizations.marketVolume(_compactVol(p.volume!));
      return localizations.marketSelectedOhlcSummary(
        when,
        p.open!.toStringAsFixed(2),
        p.high!.toStringAsFixed(2),
        p.low!.toStringAsFixed(2),
        p.price.toStringAsFixed(2),
        volume,
      );
    }
    return localizations.marketSelectedPriceSummary(
      when,
      p.price.toStringAsFixed(2),
      _localizedUnit(localizations),
    );
  }

  String _localizedUnit(AppLocalizations localizations) =>
      switch (_unitLabel.toLowerCase()) {
        'gram' || 'g' => localizations.marketUnitGram,
        'kg' || 'kilogram' => localizations.marketUnitKilogram,
        'share' => localizations.marketUnitShare,
        _ => localizations.marketUnit,
      };

  String _compactVol(double v) {
    if (v >= 10000000) return '${(v / 10000000).toStringAsFixed(2)}Cr';
    if (v >= 100000) return '${(v / 100000).toStringAsFixed(2)}L';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(1)}K';
    return v.toStringAsFixed(0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = AppLocalizations.of(context);
    final fullPoints = _points;
    final fullPrices = fullPoints.map((point) => point.price).toList();
    final low = fullPoints.isEmpty
        ? 0.0
        : fullPoints.map((p) => p.low ?? p.price).reduce(math.min);
    final high = fullPoints.isEmpty
        ? 0.0
        : fullPoints.map((p) => p.high ?? p.price).reduce(math.max);
    final average = fullPrices.isEmpty
        ? 0.0
        : fullPrices.reduce((a, b) => a + b) / fullPrices.length;
    final latestPoint = fullPoints.isEmpty ? null : fullPoints.last;
    final firstPrice = fullPoints.isEmpty
        ? null
        : (fullPoints.first.open ?? fullPoints.first.price);
    final absChange = (latestPoint != null && firstPrice != null)
        ? latestPoint.price - firstPrice
        : null;
    final change = (absChange != null && firstPrice != null && firstPrice != 0)
        ? (absChange / firstPrice) * 100
        : null;
    final selected =
        _selectedIndex != null && _selectedIndex! < fullPoints.length
        ? fullPoints[_selectedIndex!]
        : latestPoint;
    final activeIdx =
        _selectedIndex != null && _selectedIndex! < fullPoints.length
        ? _selectedIndex!
        : (fullPoints.length - 1);
    final hasAnyOhlc = fullPoints.any((p) => p.hasOhlc);
    final points = fullPoints;

    final firstVisibleIdx = fullPoints.isEmpty
        ? -1
        : _allPoints.indexWhere((p) => identical(p, fullPoints.first));
    final useWarmupSource =
        !(_range == '1D' && _isGrowwAsset) &&
        firstVisibleIdx > 0 &&
        _allPoints.length - firstVisibleIdx == fullPoints.length;
    final indicatorPoints = useWarmupSource ? _allPoints : fullPoints;
    final indicatorPrices = indicatorPoints.map((p) => p.price).toList();
    final indicatorOffset = useWarmupSource ? firstVisibleIdx : 0;
    List<T?> sliceToVisible<T>(List<T?> values) =>
        indicatorOffset <= 0 ? values : values.sublist(indicatorOffset);

    final fullOverlays = <MarketOverlaySeries>[
      if (_enabledIndicators.contains(TechnicalIndicator.sma20))
        MarketOverlaySeries(
          label: 'SMA20',
          color: _indicatorColor(TechnicalIndicator.sma20),
          values: sliceToVisible(TechnicalIndicators.sma(indicatorPrices, 20)),
        ),
      if (_enabledIndicators.contains(TechnicalIndicator.ema9))
        MarketOverlaySeries(
          label: 'EMA9',
          color: _indicatorColor(TechnicalIndicator.ema9),
          values: sliceToVisible(TechnicalIndicators.ema(indicatorPrices, 9)),
        ),
      if (_enabledIndicators.contains(TechnicalIndicator.ema20))
        MarketOverlaySeries(
          label: 'EMA20',
          color: _indicatorColor(TechnicalIndicator.ema20),
          values: sliceToVisible(TechnicalIndicators.ema(indicatorPrices, 20)),
        ),
      if (_enabledIndicators.contains(TechnicalIndicator.vwap))
        MarketOverlaySeries(
          label: 'VWAP',
          color: _indicatorColor(TechnicalIndicator.vwap),
          values: TechnicalIndicators.vwap(fullPoints),
        ),
    ];
    final rawBollinger =
        _enabledIndicators.contains(TechnicalIndicator.bollinger)
        ? TechnicalIndicators.bollingerBands(indicatorPrices)
        : null;
    final fullBollinger = rawBollinger == null
        ? null
        : BollingerBandsResult(
            upper: sliceToVisible(rawBollinger.upper),
            middle: sliceToVisible(rawBollinger.middle),
            lower: sliceToVisible(rawBollinger.lower),
          );
    final fullRsi = _enabledIndicators.contains(TechnicalIndicator.rsi14)
        ? sliceToVisible(TechnicalIndicators.rsi(indicatorPrices))
        : null;
    final rawMacd = _enabledIndicators.contains(TechnicalIndicator.macd)
        ? TechnicalIndicators.macd(indicatorPrices)
        : null;
    final fullMacd = rawMacd == null
        ? null
        : MacdResult(
            macdLine: sliceToVisible(rawMacd.macdLine),
            signalLine: sliceToVisible(rawMacd.signalLine),
            histogram: sliceToVisible(rawMacd.histogram),
          );
    final months = _monthlyAverages;
    final moves = _dailyMoves;
    final weeks = _weeklyAverages;
    final histogram = _histogramBins;
    final averageDailyMove = moves.isEmpty
        ? null
        : moves.map((move) => move.change).reduce((a, b) => a + b) /
              moves.length;
    final bestDailyMove = moves.isEmpty
        ? null
        : moves.map((move) => move.change).reduce(math.max);
    final worstDailyMove = moves.isEmpty
        ? null
        : moves.map((move) => move.change).reduce(math.min);
    final selectedStockKey = _selectedStockSymbol == null
        ? null
        : 'Stock $_selectedStockSymbol';
    final comparisonKeys = <String>[
      if (_isGraphVisible('gold24k')) 'Gold 24K',
      if (_isGraphVisible('silver')) 'Silver',
      if (_isGraphVisible('copper')) 'Copper LME',
      if (_isGraphVisible('growwStocks') && selectedStockKey != null)
        selectedStockKey,
    ];
    final copperComparison =
        _comparisonSeries['Copper LME'] ?? const <HistoricalPricePoint>[];
    final goldSilverSeries = _alignedIndexedSeries(comparisonKeys);
    final puritySeries = _alignedIndexedSeries(const [
      'Gold 24K',
      'Gold 22K',
      'Gold 18K',
    ], commonBaseKey: 'Gold 24K');

    return LiquidGlassSurface(
      borderRadius: BorderRadius.circular(18),
      tintColor: theme.colorScheme.surface,
      accentColor: theme.colorScheme.primary,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  localizations.marketChartsLiveCandlesTitle,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    PopupMenuButton<String>(
                      tooltip: AppLocalizations.of(context)
                          .chooseVisibleGraphsTooltip,
                      onSelected: (key) => _toggleGraphItem(key),
                      itemBuilder: (context) => MarketGraphPreferences
                          .labels
                          .entries
                          .map(
                            (entry) => PopupMenuItem<String>(
                              value: entry.key,
                              child: Row(
                                children: [
                                  Icon(
                                    _isGraphVisible(entry.key)
                                        ? Icons.check_box_rounded
                                        : Icons.check_box_outline_blank_rounded,
                                    size: 19,
                                    color: _isGraphVisible(entry.key)
                                        ? theme.colorScheme.primary
                                        : theme.colorScheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(entry.value)),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                      child: Container(
                        constraints: const BoxConstraints(
                          minHeight: 40,
                          maxWidth: 230,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: theme.colorScheme.outline),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.visibility_outlined, size: 17),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                localizations.marketVisibleGraphSeries,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelLarge,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.arrow_drop_down_rounded),
                          ],
                        ),
                      ),
                    ),
                    if (_visibleGraphItems.length <
                        MarketGraphPreferences.labels.length)
                      ActionChip(
                        key: const ValueKey('restore_hidden_graphs_chip'),
                        avatar: const Icon(Icons.visibility_rounded, size: 15),
                        label: Text(
                          '${MarketGraphPreferences.labels.length - _visibleGraphItems.length} hidden · Restore',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          final all = MarketGraphPreferences.defaults;
                          setState(() => _visibleGraphItems = all);
                          widget.onVisibilityChanged?.call(Set.from(all));
                          unawaited(MarketGraphPreferences.save(all));
                        },
                      ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      onPressed: _openChartCustomizationDialog,
                      icon: const Icon(Icons.tune_rounded, size: 17),
                      label: Text(
                        _visibleCandleLimit == 0
                            ? localizations.marketCustomize
                            : localizations.marketLastCandles(
                                _visibleCandleLimit,
                              ),
                      ),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      onPressed: _openIndicatorPicker,
                      icon: const Icon(Icons.insights_rounded, size: 18),
                      label: Text(
                        _enabledIndicators.isEmpty
                            ? localizations.marketIndicators
                            : localizations.marketIndicatorsCount(
                                _enabledIndicators.length,
                              ),
                      ),
                    ),
                    IconButton(
                      constraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 40,
                      ),
                      tooltip: AppLocalizations.of(context)
                          .refreshChartDataTooltip,
                      onPressed: (_loading || _refreshing)
                          ? null
                          : () => _load(force: true),
                      icon: _refreshing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh_rounded),
                    ),
                  ],
                ),
              ],
            ),
            Text(
              _subtitleForAsset(localizations),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 230),
                  child: DropdownButton<String>(
                    value: _asset,
                    isExpanded: true,
                    items: [
                      DropdownMenuItem(
                        value: 'Gold',
                        child: Text(
                          localizations.marketAssetGold,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'Silver',
                        child: Text(
                          localizations.marketAssetSilver,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'Copper',
                        child: Text(
                          localizations.marketAssetCopper,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'ETFs',
                        child: Text(
                          localizations.marketAssetEtfs,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'Stocks',
                        child: Text(
                          localizations.marketAssetStocks,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      _resetAllChartZooms();
                      setState(() {
                        _asset = value;
                        _selectedIndex = null;
                        _visibleCandleLimit = 0;
                      });
                      _configureLiveTimer();
                      _load(force: true);
                    },
                  ),
                ),
                if (_asset == 'ETFs') ...[
                  DropdownButton<String>(
                    value: _etfList.contains(_selectedEtfSymbol)
                        ? _selectedEtfSymbol
                        : _etfList.first,
                    items: _etfList
                        .map(
                          (ticker) => DropdownMenuItem(
                            value: ticker,
                            child: Text(ticker),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => _selectedEtfSymbol = value);
                      _configureLiveTimer();
                      _load(force: true);
                    },
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _addInstrument(isEtf: true),
                    icon: const Icon(Icons.add),
                    label: Text(AppLocalizations.of(context).addEtfLabel),
                  ),
                ],
                if (_asset == 'Stocks') ...[
                  DropdownButton<String>(
                    value:
                        _customStocks
                            .where((s) => s != _pendingDeletedStock)
                            .contains(_selectedStockSymbol)
                        ? _selectedStockSymbol
                        : null,
                    hint: Text(AppLocalizations.of(context).selectStockLabel),
                    items: _customStocks
                        .where((s) => s != _pendingDeletedStock)
                        .map(
                          (ticker) => DropdownMenuItem(
                            value: ticker,
                            child: Text(ticker),
                          ),
                        )
                        .toList(),
                    onChanged:
                        _customStocks
                            .where((s) => s != _pendingDeletedStock)
                            .isEmpty
                        ? null
                        : (value) {
                            if (value == null) return;
                            setState(() => _selectedStockSymbol = value);
                            _configureLiveTimer();
                            _load(force: true);
                          },
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _addInstrument(isEtf: false),
                    icon: const Icon(Icons.add),
                    label: Text(AppLocalizations.of(context).addStockLabel),
                  ),
                  if (_selectedStockSymbol != null)
                    IconButton(
                      tooltip: AppLocalizations.of(context)
                          .removeSelectedStockTooltip,
                      onPressed: _removeSelectedStock,
                      icon: const Icon(Icons.delete_outline),
                    ),
                ],
                if (_asset == 'Gold')
                  DropdownButton<String>(
                    value: _purity,
                    items: const [
                      DropdownMenuItem(value: '24K', child: Text('24K')),
                      DropdownMenuItem(value: '22K', child: Text('22K')),
                      DropdownMenuItem(value: '18K', child: Text('18K')),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => _purity = value);
                      _load(force: true);
                    },
                  ),
                DropdownButton<String>(
                  value: _range,
                  items: [
                    DropdownMenuItem(
                      value: '1D',
                      child: Text(AppLocalizations.of(context).range1Day),
                    ),
                    DropdownMenuItem(
                      value: '30D',
                      child: Text(AppLocalizations.of(context).range30Days),
                    ),
                    DropdownMenuItem(
                      value: '90D',
                      child: Text(AppLocalizations.of(context).range90Days),
                    ),
                    DropdownMenuItem(
                      value: '6M',
                      child: Text(AppLocalizations.of(context).range6Months),
                    ),
                    DropdownMenuItem(
                      value: '1Y',
                      child: Text(AppLocalizations.of(context).range1Year),
                    ),
                    DropdownMenuItem(
                      value: 'All',
                      child: Text(AppLocalizations.of(context).rangeAllHistory),
                    ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    _resetAllChartZooms();
                    setState(() {
                      _range = value;
                      _selectedIndex = null;
                      _visibleCandleLimit = 0;
                    });
                    _configureLiveTimer();
                    _load(force: true);
                  },
                ),
                if (_range == '1D' && _isGrowwAsset)
                  SegmentedButton<int>(
                    segments: [
                      ButtonSegment(value: 1, label: Text('1m')),
                      ButtonSegment(value: 5, label: Text('5m')),
                    ],
                    selected: {_intradayIntervalMinutes},
                    onSelectionChanged: (value) {
                      setState(() => _intradayIntervalMinutes = value.first);
                      _configureLiveTimer();
                      _load(force: true);
                    },
                  ),
                SegmentedButton<String>(
                  segments: [
                    ButtonSegment(
                      value: 'Candles',
                      icon: Icon(Icons.candlestick_chart_outlined, size: 17),
                      label: Text(AppLocalizations.of(context).candlesLabel),
                    ),
                    ButtonSegment(
                      value: 'Line',
                      icon: Icon(Icons.show_chart_rounded, size: 17),
                      label: Text(AppLocalizations.of(context).lineLabel),
                    ),
                  ],
                  selected: {_chartType},
                  onSelectionChanged: (value) =>
                      setState(() => _chartType = value.first),
                ),
              ],
            ),
            if (_asset == 'Stocks' && _customStocks.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppLocalizations.of(context).customWatchlistEmpty),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: () => _addInstrument(isEtf: false),
                      icon: const Icon(Icons.add),
                      label: Text(AppLocalizations.of(context).addFirstStock),
                    ),
                  ],
                ),
              )
            else if (_loading)
              const Padding(
                padding: EdgeInsets.all(28),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (points.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 22),
                child: Text(
                  _refreshing
                      ? localizations.marketLoadingHistorical
                      : (_fetchError == null
                            ? localizations.marketNoSavedHistory(
                                switch (_asset) {
                                  'Gold' => localizations.marketAssetGold,
                                  'Silver' => localizations.marketAssetSilver,
                                  'Copper' => localizations.marketAssetCopper,
                                  'ETFs' => localizations.marketAssetEtfs,
                                  _ => localizations.marketAssetStocks,
                                },
                              )
                            : localizations.marketFeedUnavailable(
                                _fetchError!,
                              )),
                  style: theme.textTheme.bodyMedium,
                ),
              )
            else ...[
              if (_fetchError != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    _friendlyFetchError(
                      _fetchError!,
                      AppLocalizations.of(context),
                    ),
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              const SizedBox(height: 12),
              // Groww-style Live Price Header
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '₹${latestPoint!.price.toStringAsFixed(2)}',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (absChange != null && change != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: (absChange >= 0 ? Colors.green : Colors.red)
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${absChange >= 0 ? '+' : ''}₹${absChange.toStringAsFixed(2)} (${change >= 0 ? '+' : ''}${change.toStringAsFixed(2)}%)',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: absChange >= 0
                                    ? Colors.green.shade700
                                    : Colors.red.shade700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (_isGrowwAsset)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.circle,
                              size: 8,
                              color: theme.brightness == Brightness.dark
                                  ? const Color(0xFF4CD995)
                                  : Colors.green.shade700,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '${localizations.marketLiveBadge} • ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay(hour: _liveClock.hour, minute: _liveClock.minute))}:${_liveClock.second.toString().padLeft(2, '0')}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: theme.brightness == Brightness.dark
                                    ? const Color(0xFF4CD995)
                                    : Colors.green.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              if (selected != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6, right: 48),
                  child: Text(
                    _selectedPointSummary(selected, localizations),
                    softWrap: true,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  itemCount: TechnicalIndicator.values.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (context, index) {
                    final ind = TechnicalIndicator.values[index];
                    return FilterChip(
                      label: Text(
                        ind.shortLabel,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 0,
                      ),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      selected: _enabledIndicators.contains(ind),
                      selectedColor: _indicatorColor(ind)
                          .withValues(alpha: 0.18),
                      checkmarkColor: _indicatorColor(ind),
                      onSelected: (value) {
                        setState(() {
                          if (value) {
                            _enabledIndicators.add(ind);
                          } else {
                            _enabledIndicators.remove(ind);
                          }
                        });
                      },
                    );
                  },
                ),
              ),
              if (fullOverlays.isNotEmpty || fullBollinger != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      for (final series in fullOverlays)
                        if (activeIdx >= 0 &&
                            activeIdx < series.values.length &&
                            series.values[activeIdx] != null)
                          Text(
                            '${series.label}: ₹${series.values[activeIdx]!.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: series.color,
                            ),
                          )
                        else
                          Text(
                            '${series.label}: ${localizations.indicatorWarmingUp(indicatorPoints.length)}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: series.color.withValues(alpha: 0.8),
                            ),
                          ),
                      if (fullBollinger != null &&
                          activeIdx >= 0 &&
                          activeIdx < fullBollinger.upper.length &&
                          fullBollinger.upper[activeIdx] != null)
                        Text(
                          'BB: U ₹${fullBollinger.upper[activeIdx]!.toStringAsFixed(1)} • '
                          'M ₹${fullBollinger.middle[activeIdx]!.toStringAsFixed(1)} • '
                          'L ₹${fullBollinger.lower[activeIdx]!.toStringAsFixed(1)}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _indicatorColor(
                              TechnicalIndicator.bollinger,
                            ),
                          ),
                        )
                      else if (fullBollinger != null)
                        Text(
                          'BB: ${localizations.indicatorWarmingUp(indicatorPoints.length)}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: _indicatorColor(
                              TechnicalIndicator.bollinger,
                            ).withValues(alpha: 0.8),
                          ),
                        ),
                    ],
                  ),
                ),
              if (_chartType == 'Candles' && !hasAnyOhlc)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        localizations.marketDailyBenchmarkHint,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (_asset == 'Gold' || _asset == 'Silver')
                        ActionChip(
                          avatar: const Icon(
                            Icons.candlestick_chart_outlined,
                            size: 16,
                          ),
                          label: Text(
                            _asset == 'Gold'
                                ? localizations.marketOpenGoldLiveCandles
                                : localizations.marketOpenSilverLiveCandles,
                          ),
                          onPressed: () {
                            final targetEtf = _asset == 'Gold'
                                ? 'GOLDBEES.NS'
                                : 'SILVERBEES.NS';
                            _resetAllChartZooms();
                            setState(() {
                              _asset = 'ETFs';
                              _selectedEtfSymbol = targetEtf;
                              _range = '1D';
                              _chartType = 'Candles';
                            });
                            _configureLiveTimer();
                            _load(force: true);
                          },
                        ),
                    ],
                  ),
                ),
              if (_isGraphVisible('liveCandles') && _activeAssetVisible) ...[
                const SizedBox(height: 10),
                if (fullPoints.length > 1)
                  Align(
                    alignment: Alignment.centerRight,
                    child: AnimatedBuilder(
                      animation: _mainZoom,
                      builder: (context, _) {
                        final canZoomOut = _mainZoom.canZoomOut();
                        final canZoomIn = _mainZoom.canZoomIn(
                          totalCount: fullPoints.length,
                          minVisibleItems: math.min(5, fullPoints.length),
                        );
                        final mainZoomLabel =
                            '${_mainZoom.zoomLevel.toStringAsFixed(_mainZoom.zoomLevel < 1.0 ? 2 : (_mainZoom.zoomLevel >= 10 ? 0 : 1))}x';
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest
                                .withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: theme.colorScheme.outline.withValues(
                                alpha: 0.28,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: AppLocalizations.of(context)
                                    .zoomOutTooltip,
                                visualDensity: VisualDensity.compact,
                                constraints: const BoxConstraints(
                                  minWidth: 34,
                                  minHeight: 34,
                                ),
                                icon: const Icon(
                                  Icons.remove_rounded,
                                  size: 16,
                                ),
                                onPressed: canZoomOut
                                    ? () => _mainZoom.zoomOut(
                                        totalCount: fullPoints.length,
                                        minVisibleItems: math.min(
                                          5,
                                          fullPoints.length,
                                        ),
                                      )
                                    : null,
                              ),
                              Tooltip(
                                message: _mainZoom.isZoomed
                                    ? localizations.resetZoomTooltip
                                    : localizations.defaultZoomTooltip,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(6),
                                  onTap: _mainZoom.isZoomed
                                      ? _mainZoom.reset
                                      : null,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 4,
                                    ),
                                    child: Text(
                                      mainZoomLabel,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: _mainZoom.isZoomed
                                                ? theme.colorScheme.primary
                                                : theme
                                                      .colorScheme
                                                      .onSurfaceVariant,
                                          ),
                                    ),
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: AppLocalizations.of(context)
                                    .zoomInTooltip,
                                visualDensity: VisualDensity.compact,
                                constraints: const BoxConstraints(
                                  minWidth: 34,
                                  minHeight: 34,
                                ),
                                icon: const Icon(Icons.add_rounded, size: 16),
                                onPressed: canZoomIn
                                    ? () => _mainZoom.zoomIn(
                                        totalCount: fullPoints.length,
                                        minVisibleItems: math.min(
                                          5,
                                          fullPoints.length,
                                        ),
                                      )
                                    : null,
                              ),
                              if (_mainZoom.isZoomed)
                                IconButton(
                                  tooltip: AppLocalizations.of(context)
                                      .resetZoomTooltip,
                                  visualDensity: VisualDensity.compact,
                                  constraints: const BoxConstraints(
                                    minWidth: 34,
                                    minHeight: 34,
                                  ),
                                  icon: const Icon(
                                    Icons.fit_screen_rounded,
                                    size: 16,
                                  ),
                                  onPressed: _mainZoom.reset,
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                AnimatedChartReveal(
                  revealKey:
                      'main_${_asset}_${_selectedEtfSymbol}_${_selectedStockSymbol}_${_purity}_${_range}_$_chartType',
                  builder: (context, progress) {
                    final isMobilePlatform =
                        !kIsWeb &&
                        (defaultTargetPlatform == TargetPlatform.android ||
                            defaultTargetPlatform == TargetPlatform.iOS);
                    Widget buildViewport({
                      required double width,
                      required double height,
                      required bool isZoomedOut,
                    }) {
                      final scrollCanvasWidth = isZoomedOut
                          ? width
                          : math.max(width, fullPoints.length * 6.5);
                      return SingleChildScrollView(
                        controller: _mainHScroll,
                        scrollDirection: Axis.horizontal,
                        physics: isZoomedOut
                            ? const NeverScrollableScrollPhysics()
                            : const BouncingScrollPhysics(),
                        child: SizedBox(
                          width: scrollCanvasWidth,
                          child: InteractiveChartViewport(
                            controller: _mainZoom,
                            showZoomControls: false,
                            itemCount: fullPoints.length,
                            minVisibleItems: math.min(5, fullPoints.length),
                            height: height,
                            leftPlotInset: 6,
                            rightPlotInset: 72,
                            onGlobalIndexChanged: (globalIdx) {
                              if (globalIdx != _selectedIndex) {
                                setState(() => _selectedIndex = globalIdx);
                              }
                            },
                            tooltipBuilder: (context, window, visIdx, anchorX) {
                              final globalIdx = window.startIndex + visIdx;
                              if (globalIdx < 0 ||
                                  globalIdx >= fullPoints.length) {
                                return const SizedBox.shrink();
                              }
                              final p = fullPoints[globalIdx];
                              final prev = globalIdx > 0
                                  ? fullPoints[globalIdx - 1].price
                                  : (p.open ?? p.price);
                              final deltaPct = prev > 0
                                  ? ((p.price - prev) / prev) * 100
                                  : null;
                              final effectiveVols =
                                  computeEffectiveVolumeSeries(
                                    fullPoints,
                                    isIntraday:
                                        _range == '1D' && _isGrowwAsset,
                                  );
                              final barVol = globalIdx < effectiveVols.length
                                  ? effectiveVols[globalIdx]
                                  : (p.volume ?? 0.0);
                              return ChartFloatingTooltip(
                                title: _date(p.date, includeTime: p.isIntraday),
                                anchorFractionX: anchorX,
                                deltaPercent: deltaPct,
                                rows: [
                                  if (p.hasOhlc) ...[
                                    (
                                      label: localizations.marketOhlLabel,
                                      value:
                                          '₹${p.open!.toStringAsFixed(2)} / ₹${p.high!.toStringAsFixed(2)}',
                                      color: null,
                                    ),
                                    (
                                      label: localizations.marketLcLabel,
                                      value:
                                          '₹${p.low!.toStringAsFixed(2)} / ₹${p.price.toStringAsFixed(2)}',
                                      color: p.price >= p.open!
                                          ? Colors.green.shade700
                                          : Colors.red.shade700,
                                    ),
                                  ] else
                                    (
                                      label: localizations.marketPriceLabel,
                                      value:
                                          '₹${p.price.toStringAsFixed(2)} / ${_localizedUnit(localizations)}',
                                      color: theme.colorScheme.primary,
                                    ),
                                  if (barVol.isFinite && barVol > 0)
                                    (
                                      label: 'Volume',
                                      value: _compactVol(barVol),
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                ],
                              );
                            },
                            builder: (context, window, _) {
                              final s = window.startIndex;
                              final e = window.endIndex;
                              final visiblePoints = fullPoints.sublist(
                                s,
                                e + 1,
                              );
                              final visibleOverlays = fullOverlays
                                  .map(
                                    (o) => MarketOverlaySeries(
                                      label: o.label,
                                      color: o.color,
                                      values: o.values.sublist(s, e + 1),
                                    ),
                                  )
                                  .toList();
                              final visibleBollinger = fullBollinger == null
                                  ? null
                                  : BollingerBandsResult(
                                      upper: fullBollinger.upper.sublist(
                                        s,
                                        e + 1,
                                      ),
                                      middle: fullBollinger.middle.sublist(
                                        s,
                                        e + 1,
                                      ),
                                      lower: fullBollinger.lower.sublist(
                                        s,
                                        e + 1,
                                      ),
                                    );
                              final visSelected =
                                  _selectedIndex != null &&
                                      _selectedIndex! >= s &&
                                      _selectedIndex! <= e
                                  ? _selectedIndex! - s
                                  : null;
                              return CustomPaint(
                                painter: _chartType == 'Candles'
                                    ? MarketCandlestickChartPainter(
                                        points: visiblePoints,
                                        gridColor: theme.dividerColor,
                                        labelColor:
                                            theme.colorScheme.onSurfaceVariant,
                                        selectedIndex: visSelected,
                                        isIntraday:
                                            _range == '1D' && _isGrowwAsset,
                                        overlays: visibleOverlays,
                                        bollinger: visibleBollinger,
                                        showVolume: _showVolumeBars,
                                        showGrid: _showGridLines,
                                        hollowBullish: _hollowBullish,
                                        showTooltip: _showCanvasTooltip,
                                        revealProgress: progress,
                                      )
                                    : MarketLineChartPainter(
                                        points: visiblePoints,
                                        average: average,
                                        gridColor: theme.dividerColor,
                                        labelColor:
                                            theme.colorScheme.onSurfaceVariant,
                                        selectedIndex: visSelected,
                                        isIntraday:
                                            _range == '1D' && _isGrowwAsset,
                                        overlays: visibleOverlays,
                                        bollinger: visibleBollinger,
                                        showGrid: _showGridLines,
                                        showAverageLine: _showAverageLine,
                                        showAreaFill: _showAreaFill,
                                        showTooltip: _showCanvasTooltip,
                                        revealProgress: progress,
                                      ),
                                child: const SizedBox.expand(),
                              );
                            },
                          ),
                        ),
                      );
                    }

                    if (isMobilePlatform) {
                      return LayoutBuilder(
                        builder: (context, constraints) {
                          final media = MediaQuery.of(context);
                          final safeScreenHeight = math.max(
                            220.0,
                            media.size.height -
                                media.viewPadding.vertical -
                                media.viewInsets.vertical,
                          );
                          final maxMobileHeight = (safeScreenHeight * 0.44)
                              .clamp(210.0, 360.0);
                          final mobileHeight = (constraints.maxWidth * 0.78)
                              .clamp(210.0, maxMobileHeight);
                          return buildViewport(
                            width: constraints.maxWidth,
                            height: mobileHeight,
                            isZoomedOut: _mainZoom.isZoomedOut,
                          );
                        },
                      );
                    }

                    return LayoutBuilder(
                      builder: (context, constraints) {
                        final desktopHeight = constraints.maxWidth < 600
                            ? 340.0
                            : 400.0;
                        return buildViewport(
                          width: constraints.maxWidth,
                          height: desktopHeight,
                          isZoomedOut: _mainZoom.isZoomedOut,
                        );
                      },
                    );
                  },
                ),
              ],
              if (fullRsi != null) ...[
                const SizedBox(height: 10),
                _buildSyncedOscillatorHeader(
                  context,
                  title: 'RSI (14)',
                  valueText:
                      activeIdx >= 0 &&
                          activeIdx < fullRsi.length &&
                          fullRsi[activeIdx] != null
                      ? fullRsi[activeIdx]!.toStringAsFixed(2)
                      : localizations.indicatorNeedBars(15),
                  accentColor: _indicatorColor(TechnicalIndicator.rsi14),
                ),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isMobilePlatform =
                        !kIsWeb &&
                        (defaultTargetPlatform == TargetPlatform.android ||
                            defaultTargetPlatform == TargetPlatform.iOS);
                    final oscHeight = isMobilePlatform ? 165.0 : 220.0;
                    final isZoomedOut = _mainZoom.isZoomedOut;
                    final scrollWidth = isZoomedOut
                        ? constraints.maxWidth
                        : math.max(
                            constraints.maxWidth,
                            fullRsi.length * 6.5,
                          );
                    return SingleChildScrollView(
                      controller: _rsiHScroll,
                      scrollDirection: Axis.horizontal,
                      physics: isZoomedOut
                          ? const NeverScrollableScrollPhysics()
                          : const BouncingScrollPhysics(),
                      child: SizedBox(
                        width: scrollWidth,
                        child: InteractiveChartViewport(
                          controller: _mainZoom,
                          showZoomControls: false,
                          itemCount: fullRsi.length,
                          minVisibleItems: math.min(5, fullRsi.length),
                          height: oscHeight,
                          leftPlotInset: 6,
                          rightPlotInset: 72,
                          onGlobalIndexChanged: (g) {
                            if (g != _selectedIndex) {
                              setState(() => _selectedIndex = g);
                            }
                          },
                          builder: (context, window, _) {
                            final s = window.startIndex;
                            final e = window.endIndex;
                            final visSelected =
                                _selectedIndex != null &&
                                    _selectedIndex! >= s &&
                                    _selectedIndex! <= e
                                ? _selectedIndex! - s
                                : null;
                            return CustomPaint(
                              painter: MarketRsiChartPainter(
                                values: fullRsi.sublist(s, e + 1),
                                gridColor: theme.dividerColor,
                                labelColor: theme.colorScheme.onSurfaceVariant,
                                lineColor: _indicatorColor(
                                  TechnicalIndicator.rsi14,
                                ),
                                selectedIndex: visSelected,
                              ),
                              child: const SizedBox.expand(),
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
              ],
              if (fullMacd != null) ...[
                const SizedBox(height: 10),
                _buildSyncedOscillatorHeader(
                  context,
                  title: 'MACD (12, 26, 9)',
                  valueText:
                      activeIdx >= 0 &&
                          activeIdx < fullMacd.macdLine.length &&
                          fullMacd.macdLine[activeIdx] != null
                      ? 'M ${fullMacd.macdLine[activeIdx]!.toStringAsFixed(2)}'
                            '${fullMacd.signalLine[activeIdx] != null ? ' • S ${fullMacd.signalLine[activeIdx]!.toStringAsFixed(2)}' : ''}'
                            '${fullMacd.histogram[activeIdx] != null ? ' • H ${fullMacd.histogram[activeIdx]!.toStringAsFixed(2)}' : ''}'
                      : localizations.indicatorNeedBars(26),
                  accentColor: _indicatorColor(TechnicalIndicator.macd),
                ),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isMobilePlatform =
                        !kIsWeb &&
                        (defaultTargetPlatform == TargetPlatform.android ||
                            defaultTargetPlatform == TargetPlatform.iOS);
                    final oscHeight = isMobilePlatform ? 175.0 : 230.0;
                    final isZoomedOut = _mainZoom.isZoomedOut;
                    final scrollWidth = isZoomedOut
                        ? constraints.maxWidth
                        : math.max(
                            constraints.maxWidth,
                            fullMacd.macdLine.length * 6.5,
                          );
                    return SingleChildScrollView(
                      controller: _macdHScroll,
                      scrollDirection: Axis.horizontal,
                      physics: isZoomedOut
                          ? const NeverScrollableScrollPhysics()
                          : const BouncingScrollPhysics(),
                      child: SizedBox(
                        width: scrollWidth,
                        child: InteractiveChartViewport(
                          controller: _mainZoom,
                          showZoomControls: false,
                          itemCount: fullMacd.macdLine.length,
                          minVisibleItems: math.min(
                            5,
                            fullMacd.macdLine.length,
                          ),
                          height: oscHeight,
                          leftPlotInset: 6,
                          rightPlotInset: 72,
                          onGlobalIndexChanged: (g) {
                            if (g != _selectedIndex) {
                              setState(() => _selectedIndex = g);
                            }
                          },
                          builder: (context, window, _) {
                            final s = window.startIndex;
                            final e = window.endIndex;
                            final visSelected =
                                _selectedIndex != null &&
                                    _selectedIndex! >= s &&
                                    _selectedIndex! <= e
                                ? _selectedIndex! - s
                                : null;
                            return CustomPaint(
                              painter: MarketMacdChartPainter(
                                macd: MacdResult(
                                  macdLine: fullMacd.macdLine.sublist(s, e + 1),
                                  signalLine: fullMacd.signalLine.sublist(
                                    s,
                                    e + 1,
                                  ),
                                  histogram: fullMacd.histogram.sublist(
                                    s,
                                    e + 1,
                                  ),
                                ),
                                gridColor: theme.dividerColor,
                                labelColor: theme.colorScheme.onSurfaceVariant,
                                selectedIndex: visSelected,
                              ),
                              child: const SizedBox.expand(),
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
              ],
              const SizedBox(height: 16),
              Wrap(
                spacing: 22,
                runSpacing: 10,
                children: [
                  _metric(localizations.marketLowLabel, low),
                  _metric(localizations.marketHighLabel, high),
                  _metric(localizations.marketAverageLabel, average),
                  _metric(
                    localizations.marketChangeLabel,
                    change,
                    percent: true,
                  ),
                ],
              ),
              if (_isGraphVisible('monthlyAverage')) ...[
                const Divider(height: 28),
                if (_isGraphVisible('monthlyAverage') && months.isEmpty) ...[
                  Text(
                    localizations.monthlyAverageLabel,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    localizations.noMonthlyAveragesRange,
                    style: theme.textTheme.bodySmall,
                  ),
                ] else if (_isGraphVisible('monthlyAverage'))
                  AnimatedChartReveal(
                    revealKey:
                        'mkt_monthly_${_asset}_${_range}_${months.length}',
                    builder: (context, progress) => LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        child: SizedBox(
                          width: math.max(
                            constraints.maxWidth,
                            months.length * 42.0,
                          ),
                          child: InteractiveChartViewport(
                            controller: _monthlyZoom,
                            itemCount: months.length,
                            minVisibleItems: math.min(2, months.length),
                            height: 240,
                            leftPlotInset: marketAggregationPlotInset,
                            rightPlotInset: marketAggregationPlotInset,
                            title: localizations.monthlyAverageLabel,
                            subtitle: localizations.marketAverageChartHint,
                            tooltipBuilder: (context, window, visIdx, anchorX) {
                              final m = months.sublist(
                                window.startIndex,
                                window.endIndex + 1,
                              )[visIdx];
                              final avgAll =
                                  months
                                      .map((e) => e.average)
                                      .reduce((a, b) => a + b) /
                                  months.length;
                              return ChartFloatingTooltip(
                                title: m.month,
                                anchorFractionX: anchorX,
                                rows: [
                                  (
                                    label: localizations.monthlyAverageLabel,
                                    value: '₹${m.average.toStringAsFixed(2)}',
                                    color: m.average >= avgAll
                                        ? Colors.green.shade700
                                        : Colors.red.shade700,
                                  ),
                                  (
                                    label: localizations.marketRecordsLabel,
                                    value: '${m.count}',
                                    color: null,
                                  ),
                                ],
                              );
                            },
                            builder: (context, window, hoveredVisIdx) {
                              final vis = months
                                  .sublist(
                                    window.startIndex,
                                    window.endIndex + 1,
                                  )
                                  .map((m) => m.average)
                                  .toList();
                              final avgAll =
                                  months
                                      .map((m) => m.average)
                                      .reduce((a, b) => a + b) /
                                  months.length;
                              return CustomPaint(
                                painter: MarketBarChartPainter(
                                  values: vis,
                                  average: avgAll,
                                  gridColor: theme.dividerColor,
                                  selectedIndex: hoveredVisIdx,
                                  revealProgress: progress,
                                ),
                                child: const SizedBox.expand(),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
              if (_isGraphVisible('intradayMovement')) ...[
                const Divider(height: 28),
                if (_isGraphVisible('intradayMovement') && moves.isEmpty) ...[
                  Text(
                    _range == '1D'
                        ? localizations.marketIntradayMovementTitle
                        : localizations.marketDailyMovementTitle,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Not enough price records to calculate movement.',
                    style: theme.textTheme.bodySmall,
                  ),
                ] else if (_isGraphVisible('intradayMovement'))
                  AnimatedChartReveal(
                    revealKey: 'mkt_moves_${_asset}_${_range}_${moves.length}',
                    builder: (context, progress) => LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        child: SizedBox(
                          width: math.max(
                            constraints.maxWidth * 1.25,
                            moves.length * 10.0,
                          ),
                          child: InteractiveChartViewport(
                            controller: _moveZoom,
                            itemCount: moves.length,
                            minVisibleItems: math.min(3, moves.length),
                            height: 240,
                            leftPlotInset: marketAggregationPlotInset,
                            rightPlotInset: marketAggregationPlotInset,
                            title: _range == '1D'
                                ? localizations.marketIntradayMovementTitle
                                : localizations.marketDailyMovementTitle,
                            subtitle: localizations.marketMovementSummary(
                              '${averageDailyMove! >= 0 ? '+' : ''}${averageDailyMove.toStringAsFixed(2)}%',
                              '+${bestDailyMove!.toStringAsFixed(2)}%',
                              '${worstDailyMove!.toStringAsFixed(2)}%',
                            ),
                            tooltipBuilder: (context, window, visIdx, anchorX) {
                              final m = moves.sublist(
                                window.startIndex,
                                window.endIndex + 1,
                              )[visIdx];
                              return ChartFloatingTooltip(
                                title: _date(
                                  m.date,
                                  includeTime: _range == '1D' && _isGrowwAsset,
                                ),
                                anchorFractionX: anchorX,
                                deltaPercent: m.change,
                                rows: [
                                  (
                                    label: localizations.marketMoveLabel,
                                    value:
                                        '${m.change >= 0 ? '+' : ''}${m.change.toStringAsFixed(2)}%',
                                    color: m.change >= 0
                                        ? Colors.green.shade700
                                        : Colors.red.shade700,
                                  ),
                                ],
                              );
                            },
                            builder: (context, window, hoveredVisIdx) {
                              final vis = moves
                                  .sublist(
                                    window.startIndex,
                                    window.endIndex + 1,
                                  )
                                  .map((m) => m.change)
                                  .toList();
                              return CustomPaint(
                                painter: MarketMovementChartPainter(
                                  values: vis,
                                  gridColor: theme.dividerColor,
                                  selectedIndex: hoveredVisIdx,
                                  revealProgress: progress,
                                ),
                                child: const SizedBox.expand(),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
              if (_isGraphVisible('weeklyAverage')) ...[
                const Divider(height: 28),
                if (_isGraphVisible('weeklyAverage') && weeks.isEmpty) ...[
                  Text(
                    localizations.weeklyAverageLabel,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    localizations.noWeeklyAverages,
                    style: theme.textTheme.bodySmall,
                  ),
                ] else if (_isGraphVisible('weeklyAverage'))
                  AnimatedChartReveal(
                    revealKey: 'mkt_weeks_${_asset}_${_range}_${weeks.length}',
                    builder: (context, progress) => LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        child: SizedBox(
                          width: math.max(
                            constraints.maxWidth,
                            weeks.length * 26.0,
                          ),
                          child: InteractiveChartViewport(
                            controller: _weeklyZoom,
                            itemCount: weeks.length,
                            minVisibleItems: math.min(2, weeks.length),
                            height: 240,
                            leftPlotInset: marketAggregationPlotInset,
                            rightPlotInset: marketAggregationPlotInset,
                            title: localizations.weeklyAverageLabel,
                            subtitle: localizations.marketOverallWeeklyAverage(
                              (weeks
                                          .map((w) => w.average)
                                          .reduce((a, b) => a + b) /
                                      weeks.length)
                                  .toStringAsFixed(2),
                            ),
                            tooltipBuilder: (context, window, visIdx, anchorX) {
                              final w = weeks.sublist(
                                window.startIndex,
                                window.endIndex + 1,
                              )[visIdx];
                              final avgAll =
                                  weeks
                                      .map((e) => e.average)
                                      .reduce((a, b) => a + b) /
                                  weeks.length;
                              return ChartFloatingTooltip(
                                title: w.month,
                                anchorFractionX: anchorX,
                                rows: [
                                  (
                                    label: localizations.weeklyAverageLabel,
                                    value: '₹${w.average.toStringAsFixed(2)}',
                                    color: w.average >= avgAll
                                        ? Colors.green.shade700
                                        : Colors.red.shade700,
                                  ),
                                  (
                                    label: localizations.marketRecordsLabel,
                                    value: '${w.count}',
                                    color: null,
                                  ),
                                ],
                              );
                            },
                            builder: (context, window, hoveredVisIdx) {
                              final vis = weeks
                                  .sublist(
                                    window.startIndex,
                                    window.endIndex + 1,
                                  )
                                  .map((w) => w.average)
                                  .toList();
                              final avgAll =
                                  weeks
                                      .map((w) => w.average)
                                      .reduce((a, b) => a + b) /
                                  weeks.length;
                              return CustomPaint(
                                painter: MarketBarChartPainter(
                                  values: vis,
                                  average: avgAll,
                                  gridColor: theme.dividerColor,
                                  selectedIndex: hoveredVisIdx,
                                  revealProgress: progress,
                                ),
                                child: const SizedBox.expand(),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
              if (_isGraphVisible('histogram')) ...[
                const Divider(height: 28),
                if (_isGraphVisible('histogram') && histogram.isEmpty) ...[
                  Text(
                    localizations.priceDistributionHistogram,
                    style: theme.textTheme.titleMedium,
                  ),
                ] else if (_isGraphVisible('histogram'))
                  AnimatedChartReveal(
                    revealKey:
                        'mkt_hist_${_asset}_${_range}_${histogram.length}',
                    builder: (context, progress) => InteractiveChartViewport(
                      controller: _histZoom,
                      itemCount: histogram.length,
                      minVisibleItems: math.min(2, histogram.length),
                      height: 240,
                      leftPlotInset: marketAggregationPlotInset,
                      rightPlotInset: marketAggregationPlotInset,
                      title: localizations.priceDistributionHistogram,
                      subtitle: localizations.marketHistogramRecordCount(
                        _points.length,
                      ),
                      tooltipBuilder: (context, window, visIdx, anchorX) {
                        final globalBand = window.startIndex + visIdx;
                        final count = histogram[globalBand].toInt();
                        return ChartFloatingTooltip(
                          title: localizations.marketBandLabel(globalBand + 1),
                          anchorFractionX: anchorX,
                          rows: [
                            (
                              label: localizations.marketFrequencyLabel,
                              value: localizations
                                  .marketHistogramFrequencyCount(count),
                              color: theme.colorScheme.primary,
                            ),
                          ],
                        );
                      },
                      builder: (context, window, hoveredVisIdx) {
                        final vis = histogram.sublist(
                          window.startIndex,
                          window.endIndex + 1,
                        );
                        final avg =
                            histogram.reduce((a, b) => a + b) /
                            histogram.length;
                        return CustomPaint(
                          painter: MarketBarChartPainter(
                            values: vis,
                            average: avg,
                            gridColor: theme.dividerColor,
                            selectedIndex: hoveredVisIdx,
                            revealProgress: progress,
                          ),
                          child: const SizedBox.expand(),
                        );
                      },
                    ),
                  ),
              ],
              if (_isGraphVisible('comparison') ||
                  (_asset == 'Gold' && _isGraphVisible('goldPurity'))) ...[
                const Divider(height: 28),
                Builder(
                  builder: (context) {
                    final canShowAssets = _isGraphVisible('comparison');
                    final canShowPurity = _asset == 'Gold';
                    final showPurity =
                        canShowPurity &&
                        (!canShowAssets ||
                            _comparisonTab == 'purity');
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              showPurity
                                  ? localizations.goldPurityComparisonTitle
                                  : (_asset == 'Stocks'
                                        ? localizations
                                              .marketStockComparisonTitle
                                        : localizations
                                              .marketAssetComparisonTitle),
                              style: theme.textTheme.titleMedium,
                            ),
                            if (canShowAssets && canShowPurity)
                              SegmentedButton<String>(
                                key: const ValueKey(
                                  'comparison_graph_mode_switch',
                                ),
                                showSelectedIcon: false,
                                style: const ButtonStyle(
                                  visualDensity: VisualDensity.compact,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                segments: const [
                                  ButtonSegment(
                                    value: 'assets',
                                    label: Text('Assets'),
                                  ),
                                  ButtonSegment(
                                    value: 'purity',
                                    label: Text('Purity'),
                                  ),
                                ],
                                selected: {showPurity ? 'purity' : 'assets'},
                                onSelectionChanged: (s) => setState(
                                  () => _comparisonTab = s.first,
                                ),
                              ),
                            TextButton.icon(
                              key: ValueKey(
                                showPurity
                                    ? 'hide_gold_purity_graph_btn'
                                    : 'hide_comparison_graph_btn',
                              ),
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                foregroundColor:
                                    theme.colorScheme.onSurfaceVariant,
                              ),
                              onPressed: () => _toggleGraphItem(
                                showPurity ? 'goldPurity' : 'comparison',
                              ),
                              icon: const Icon(
                                Icons.visibility_off_outlined,
                                size: 16,
                              ),
                              label: const Text('Hide'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        if (!showPurity) ...[
                          MarketComparisonLegend(
                            series: _comparisonSeries,
                            keys: comparisonKeys,
                            localizedNames: _localizedComparisonNames(
                              localizations,
                            ),
                          ),
                          if (_isGraphVisible('copper') &&
                              copperComparison.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Chip(
                                avatar: const Icon(
                                  Icons.public_rounded,
                                  size: 16,
                                ),
                                label: Text(
                                  localizations.marketCopperSource(
                                    _copperSourceLabel(copperComparison),
                                  ),
                                ),
                              ),
                            ),
                          if (_isGraphVisible('copper') &&
                              (_comparisonSeries['Copper LME'] ?? const [])
                                  .isEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Chip(
                                avatar: const Icon(
                                  Icons.sync_rounded,
                                  size: 16,
                                ),
                                label: Text(
                                  AppLocalizations.of(
                                    context,
                                  ).copperSyncingLabel,
                                ),
                              ),
                            ),
                          Builder(
                            builder: (context) {
                              final compCount = goldSilverSeries.values
                                  .fold<int>(
                                    0,
                                    (m, v) => math.max(m, v.length),
                                  );
                              if (compCount == 0) {
                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  child: Text(
                                    localizations.notEnoughAlignedHistory,
                                    style: theme.textTheme.bodySmall,
                                  ),
                                );
                              }
                              return AnimatedChartReveal(
                                revealKey:
                                    'mkt_comp_${_asset}_${_range}_$compCount',
                                builder: (context, progress) =>
                                    InteractiveChartViewport(
                                      controller: _compZoom,
                                      itemCount: compCount,
                                      minVisibleItems: math.min(2, compCount),
                                      height: 240,
                                      leftPlotInset: 12,
                                      rightPlotInset: 12,
                                      tooltipBuilder:
                                          (context, window, visIdx, anchorX) {
                                            final globalIdx =
                                                window.startIndex + visIdx;
                                            return ChartFloatingTooltip(
                                              title: localizations
                                                  .marketAlignedPoint(
                                                    globalIdx + 1,
                                                  ),
                                              anchorFractionX: anchorX,
                                              rows: [
                                                for (
                                                  var k = 0;
                                                  k < comparisonKeys.length;
                                                  k++
                                                )
                                                  if ((goldSilverSeries[comparisonKeys[k]]
                                                              ?.length ??
                                                          0) >
                                                      globalIdx)
                                                    (
                                                      label:
                                                          _localizedComparisonNames(
                                                            localizations,
                                                          )[comparisonKeys[k]] ??
                                                          comparisonKeys[k],
                                                      value:
                                                          goldSilverSeries[comparisonKeys[k]]![globalIdx]
                                                              .toStringAsFixed(
                                                                1,
                                                              ),
                                                      color:
                                                          marketComparisonColors[k %
                                                              marketComparisonColors
                                                                  .length],
                                                    ),
                                              ],
                                            );
                                          },
                                      builder:
                                          (context, window, hoveredVisIdx) {
                                            final sliced =
                                                <String, List<double>>{};
                                            for (final e
                                                in goldSilverSeries.entries) {
                                              if (e.value.length >
                                                  window.endIndex) {
                                                sliced[e.key] = e.value.sublist(
                                                  window.startIndex,
                                                  window.endIndex + 1,
                                                );
                                              } else {
                                                sliced[e.key] = e.value;
                                              }
                                            }
                                            return CustomPaint(
                                              painter:
                                                  MarketComparisonChartPainter(
                                                    series: sliced,
                                                    gridColor:
                                                        theme.dividerColor,
                                                    selectedIndex:
                                                        hoveredVisIdx,
                                                    revealProgress: progress,
                                                  ),
                                              child: const SizedBox.expand(),
                                            );
                                          },
                                    ),
                              );
                            },
                          ),
                        ] else ...[
                          MarketComparisonLegend(
                            series: _comparisonSeries,
                            keys: const ['Gold 24K', 'Gold 22K', 'Gold 18K'],
                            localizedNames: _localizedComparisonNames(
                              localizations,
                            ),
                          ),
                          Builder(
                            builder: (context) {
                              final purCount = puritySeries.values.fold<int>(
                                0,
                                (m, v) => math.max(m, v.length),
                              );
                              if (purCount == 0) {
                                return Text(
                                  localizations.marketNotEnoughGoldPurity,
                                  style: theme.textTheme.bodySmall,
                                );
                              }
                              const purityKeys = [
                                'Gold 24K',
                                'Gold 22K',
                                'Gold 18K',
                              ];
                              return AnimatedChartReveal(
                                revealKey: 'mkt_pur_${_range}_$purCount',
                                builder: (context, progress) =>
                                    InteractiveChartViewport(
                                      controller: _purityZoom,
                                      itemCount: purCount,
                                      minVisibleItems: math.min(2, purCount),
                                      height: 240,
                                      leftPlotInset: 12,
                                      rightPlotInset: 12,
                                      tooltipBuilder:
                                          (context, window, visIdx, anchorX) {
                                            final globalIdx =
                                                window.startIndex + visIdx;
                                            return ChartFloatingTooltip(
                                              title: localizations
                                                  .marketPurityIndex(
                                                    globalIdx + 1,
                                                  ),
                                              anchorFractionX: anchorX,
                                              rows: [
                                                for (
                                                  var k = 0;
                                                  k < purityKeys.length;
                                                  k++
                                                )
                                                  if ((puritySeries[purityKeys[k]]
                                                              ?.length ??
                                                          0) >
                                                      globalIdx)
                                                    (
                                                      label: purityKeys[k],
                                                      value:
                                                          puritySeries[purityKeys[k]]![globalIdx]
                                                              .toStringAsFixed(
                                                                1,
                                                              ),
                                                      color:
                                                          marketComparisonColors[k %
                                                              marketComparisonColors
                                                                  .length],
                                                    ),
                                              ],
                                            );
                                          },
                                      builder:
                                          (context, window, hoveredVisIdx) {
                                            final sliced =
                                                <String, List<double>>{};
                                            for (final e
                                                in puritySeries.entries) {
                                              if (e.value.length >
                                                  window.endIndex) {
                                                sliced[e.key] = e.value.sublist(
                                                  window.startIndex,
                                                  window.endIndex + 1,
                                                );
                                              } else {
                                                sliced[e.key] = e.value;
                                              }
                                            }
                                            return CustomPaint(
                                              painter:
                                                  MarketComparisonChartPainter(
                                                    series: sliced,
                                                    gridColor:
                                                        theme.dividerColor,
                                                    selectedIndex:
                                                        hoveredVisIdx,
                                                    revealProgress: progress,
                                                  ),
                                              child: const SizedBox.expand(),
                                            );
                                          },
                                    ),
                              );
                            },
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ],
              const Divider(height: 28),
              Text(
                localizations.marketDatedPriceHistory(points.length),
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: math.min(points.length, 60),
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final point = points[points.length - 1 - index];
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      _date(point.date, includeTime: point.isIntraday),
                    ),
                    subtitle: Text(
                      point.hasOhlc
                          ? '${point.source} • O:${point.open!.toStringAsFixed(1)} H:${point.high!.toStringAsFixed(1)} L:${point.low!.toStringAsFixed(1)}'
                          : point.source,
                    ),
                    trailing: Text(
                      '₹${point.price.toStringAsFixed(2)}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  );
                },
              ),
            ],
            if (_pendingDeletedStock != null) ...[
              const SizedBox(height: 12),
              Center(
                child: UndoDeleteBanner(
                  key: ValueKey('stock_undo_$_stockUndoToken'),
                  duration: const Duration(seconds: 4),
                  message: localizations.marketRemovedStockWatchlist(
                    _pendingDeletedStock!,
                  ),
                  accentColor: theme.colorScheme.primary,
                  onUndo: _undoRemoveStock,
                  onTimeout: () {
                    final sym = _pendingDeletedStock;
                    if (sym != null) {
                      setState(() => _pendingDeletedStock = null);
                      unawaited(_commitPendingStockDelete(sym));
                    }
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSyncedOscillatorHeader(
    BuildContext context, {
    required String title,
    required String valueText,
    required Color accentColor,
  }) {
    return Container(
      padding: const EdgeInsets.only(top: 6, bottom: 4),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: Theme.of(context).dividerColor.withValues(alpha: 0.6),
          ),
        ),
      ),
      child: Row(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: accentColor,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              valueText,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(fontSize: 11, fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _metric(String label, double? value, {bool percent = false}) {
    final display = value == null
        ? '—'
        : percent
        ? '${value >= 0 ? '+' : ''}${value.toStringAsFixed(2)}%'
        : '₹${value.toStringAsFixed(2)}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12)),
        Text(display, style: const TextStyle(fontWeight: FontWeight.w800)),
      ],
    );
  }
}

class _MonthAverage {
  const _MonthAverage(this.month, this.average, this.count);
  final String month;
  final double average;
  final int count;
}

class _DailyMove {
  const _DailyMove(this.date, this.change);
  final DateTime date;
  final double change;
}
