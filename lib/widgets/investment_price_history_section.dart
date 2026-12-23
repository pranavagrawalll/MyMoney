import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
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
  int _intradayIntervalMinutes = 1;
  int _visibleCandleLimit = 0; // 0 = show all bars in selected range
  bool _showVolumeBars = true;
  bool _showGridLines = true;
  bool _hollowBullish = false;
  bool _showCanvasTooltip = false;
  bool _showAverageLine = false;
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
    _initializeChart();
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

  Future<List<HistoricalPricePoint>> _readCachedForActive(DateTime? from) {
    final growwSym = _activeGrowwSymbol;
    if (_isGrowwAsset) {
      if (growwSym == null) return Future.value([]);
      final mem = _service.readMemoryStockSeries(
        symbol: growwSym,
        range: _range,
        intradayIntervalMinutes: _intradayIntervalMinutes,
      );
      if (mem != null && mem.isNotEmpty) {
        return Future.value(mem);
      }
      if (_range == '1D') {
        return Future.value([]);
      }
      return _service.readStoredStockSeries(
        symbol: growwSym,
        from: from,
        assetTypeLabel: _asset == 'ETFs' ? 'ETFs' : 'Stocks',
        purityLabel: _asset == 'ETFs' ? 'ETF' : 'CUSTOM',
      );
    }
    if (_asset == 'Copper') {
      return _service.readStoredCopperSeries(from: from);
    }
    final selectedPurity = _asset == 'Silver' ? '999' : _purity;
    return _service.readStoredSeries(
      assetType: _asset,
      purity: selectedPurity,
      from: from,
    );
  }

  Future<void> _load({bool force = false}) async {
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
        _fetchError = 'Could not read saved chart data: $error';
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
        fetchErrors.add('Copper LME: $error');
      }
    }

    if (!mounted || _disposed || generation != _loadGeneration) return;
    try {
      final refreshed = await Future.wait<dynamic>([
        liveSeries != null &&
                (selectedAsset != 'Copper' && _range == '1D' ||
                    selectedAsset == 'Copper' && _range == 'All')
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
            SnackBar(content: Text('$ticker is already in your list.')),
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
          content: Text('Could not add ${isEtf ? 'ETF' : 'stock'}: $error'),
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
          title: const Text('Customize Market Chart'),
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
                          label: Text(lim == 0 ? 'All in range' : 'Last $lim'),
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
                    title: const Text('Show Volume histogram bars'),
                    value: showVol,
                    onChanged: (v) => setModalState(() => showVol = v),
                  ),
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Show Gridlines & Vertical time guides'),
                    value: showGrid,
                    onChanged: (v) => setModalState(() => showGrid = v),
                  ),
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Hollow bullish candles'),
                    value: hollow,
                    onChanged: (v) => setModalState(() => hollow = v),
                  ),
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Floating OHLCV crosshair HUD'),
                    value: tooltip,
                    onChanged: (v) => setModalState(() => tooltip = v),
                  ),
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Dashed average price baseline (Line)'),
                    value: avgLine,
                    onChanged: (v) => setModalState(() => avgLine = v),
                  ),
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Gradient area shading (Line)'),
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
              child: const Text('Cancel'),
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
              child: const Text('Apply'),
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
              title: const Text('Trading Indicators'),
              content: SizedBox(
                width: 420,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Price Overlays',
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
                            ind.description,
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
                        'Momentum Oscillators',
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
                            ind.description,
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
                  child: const Text('Clear all'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Done'),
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

  String _friendlyFetchError(String error) {
    if (error.contains('HTTP 500')) {
      return 'Data provider returned HTTP 500. Showing saved data; try refresh later.';
    }
    if (error.contains('HTTP 503')) {
      return 'Data provider temporarily unavailable. Showing saved data; try again later.';
    }
    return 'Could not refresh the provider. Showing saved data where available. $error';
  }

  String _date(DateTime date, {bool includeTime = false}) {
    final d =
        '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    if (!includeTime) return d;
    final hh = date.hour.toString().padLeft(2, '0');
    final mm = date.minute.toString().padLeft(2, '0');
    return '$d $hh:$mm';
  }

  String _subtitleForAsset() {
    return switch (_asset) {
      'Stocks' =>
        'Groww Live Stocks (NSE/BSE) • ${_selectedStockSymbol ?? 'Select a stock'}',
      'ETFs' => 'Groww Live ETFs • $_selectedEtfSymbol • ₹/unit',
      'Copper' =>
        '${_copperSourceLabel(_allPoints)} + Frankfurter USD/INR • ₹/kg',
      _ => 'TrackLivePrice + Dharun IBJA daily benchmark • ₹/gram',
    };
  }

  String _copperSourceLabel(List<HistoricalPricePoint> points) {
    if (points.isEmpty) return 'Copper benchmark source unavailable';
    final source = points.last.source.toLowerCase();
    if (source.contains('yahoo')) return 'Yahoo Finance HG=F copper futures';
    if (source.contains('westmetall')) return 'Westmetall LME Copper cash';
    return points.last.source;
  }

  String _selectedPointSummary(HistoricalPricePoint p) {
    final when = _date(p.date, includeTime: p.isIntraday);
    if (p.hasOhlc) {
      final vol = p.volume == null ? '' : '  Vol ${_compactVol(p.volume!)}';
      return '$when  •  O ₹${p.open!.toStringAsFixed(2)}  '
          'H ₹${p.high!.toStringAsFixed(2)}  '
          'L ₹${p.low!.toStringAsFixed(2)}  '
          'C ₹${p.price.toStringAsFixed(2)}$vol';
    }
    return '$when  •  ₹${p.price.toStringAsFixed(2)} / $_unitLabel';
  }

  String _compactVol(double v) {
    if (v >= 10000000) return '${(v / 10000000).toStringAsFixed(2)}Cr';
    if (v >= 100000) return '${(v / 100000).toStringAsFixed(2)}L';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(1)}K';
    return v.toStringAsFixed(0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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

    final fullOverlays = <MarketOverlaySeries>[
      if (_enabledIndicators.contains(TechnicalIndicator.sma20))
        MarketOverlaySeries(
          label: 'SMA20',
          color: _indicatorColor(TechnicalIndicator.sma20),
          values: TechnicalIndicators.sma(fullPrices, 20),
        ),
      if (_enabledIndicators.contains(TechnicalIndicator.ema9))
        MarketOverlaySeries(
          label: 'EMA9',
          color: _indicatorColor(TechnicalIndicator.ema9),
          values: TechnicalIndicators.ema(fullPrices, 9),
        ),
      if (_enabledIndicators.contains(TechnicalIndicator.ema20))
        MarketOverlaySeries(
          label: 'EMA20',
          color: _indicatorColor(TechnicalIndicator.ema20),
          values: TechnicalIndicators.ema(fullPrices, 20),
        ),
      if (_enabledIndicators.contains(TechnicalIndicator.vwap))
        MarketOverlaySeries(
          label: 'VWAP',
          color: _indicatorColor(TechnicalIndicator.vwap),
          values: TechnicalIndicators.vwap(fullPoints),
        ),
    ];
    final fullBollinger =
        _enabledIndicators.contains(TechnicalIndicator.bollinger)
        ? TechnicalIndicators.bollingerBands(fullPrices)
        : null;
    final fullRsi = _enabledIndicators.contains(TechnicalIndicator.rsi14)
        ? TechnicalIndicators.rsi(fullPrices)
        : null;
    final fullMacd = _enabledIndicators.contains(TechnicalIndicator.macd)
        ? TechnicalIndicators.macd(fullPrices)
        : null;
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

    return Card(
      elevation: 0,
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
                  'Market Charts & Live Candles',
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
                      tooltip: 'Choose visible graphs and series',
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
                        constraints: const BoxConstraints(minHeight: 40),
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
                            Text(
                              'Visible Graphs & Series',
                              style: theme.textTheme.labelLarge,
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.arrow_drop_down_rounded),
                          ],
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
                      onPressed: _openChartCustomizationDialog,
                      icon: const Icon(Icons.tune_rounded, size: 17),
                      label: Text(
                        _visibleCandleLimit == 0
                            ? 'Customize'
                            : 'Last $_visibleCandleLimit',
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
                            ? 'Indicators'
                            : 'Indicators (${_enabledIndicators.length})',
                      ),
                    ),
                    IconButton(
                      constraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 40,
                      ),
                      tooltip: 'Refresh chart data',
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
              _subtitleForAsset(),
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
                    items: const [
                      DropdownMenuItem(
                        value: 'Gold',
                        child: Text(
                          'Gold (IBJA)',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'Silver',
                        child: Text(
                          'Silver (IBJA)',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'Copper',
                        child: Text(
                          'Physical Copper (LME)',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'ETFs',
                        child: Text(
                          'ETFs (Groww Live)',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'Stocks',
                        child: Text(
                          'Custom Stocks (Groww Live)',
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
                    label: const Text('Add ETF'),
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
                    hint: const Text('Select stock'),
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
                    label: const Text('Add stock'),
                  ),
                  if (_selectedStockSymbol != null)
                    IconButton(
                      tooltip: 'Remove selected stock',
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
                  items: const [
                    DropdownMenuItem(value: '1D', child: Text('1 day')),
                    DropdownMenuItem(value: '30D', child: Text('30 days')),
                    DropdownMenuItem(value: '90D', child: Text('90 days')),
                    DropdownMenuItem(value: '6M', child: Text('6 months')),
                    DropdownMenuItem(value: '1Y', child: Text('1 year')),
                    DropdownMenuItem(value: 'All', child: Text('All history')),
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
                    segments: const [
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
                  segments: const [
                    ButtonSegment(
                      value: 'Candles',
                      icon: Icon(Icons.candlestick_chart_outlined, size: 17),
                      label: Text('Candles'),
                    ),
                    ButtonSegment(
                      value: 'Line',
                      icon: Icon(Icons.show_chart_rounded, size: 17),
                      label: Text('Line'),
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
                    const Text('Your custom stock watchlist is empty.'),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: () => _addInstrument(isEtf: false),
                      icon: const Icon(Icons.add),
                      label: const Text('Add your first stock'),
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
                      ? 'Loading historical prices from the free data sources…'
                      : (_fetchError == null
                            ? 'No saved ${_asset.toLowerCase()} history is available for this range yet.'
                            : 'Feed unavailable and no saved records were found. $_fetchError'),
                  style: theme.textTheme.bodyMedium,
                ),
              )
            else ...[
              if (_fetchError != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    _friendlyFetchError(_fetchError!),
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              const SizedBox(height: 12),
              // Groww-style Live Price Header
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    '₹${latestPoint!.price.toStringAsFixed(2)}',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 10),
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
                  const Spacer(),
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
                            'LIVE • ${_liveClock.hour.toString().padLeft(2, '0')}:${_liveClock.minute.toString().padLeft(2, '0')}:${_liveClock.second.toString().padLeft(2, '0')}',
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
              if (selected != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6, right: 48),
                  child: Text(
                    _selectedPointSummary(selected),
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
                        'Daily benchmark feed publishes a daily settlement rate (no intraday O/H/L).',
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
                                ? 'Open 1D Live Candles (GOLDBEES.NS)'
                                : 'Open 1D Live Candles (SILVERBEES.NS)',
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
                        final window = _mainZoom.slice(
                          fullPoints.length,
                          minVisibleItems: math.min(5, fullPoints.length),
                        );
                        final canZoomOut = _mainZoom.isZoomed;
                        final canZoomIn =
                            window.visibleCount >
                            math.min(5, fullPoints.length);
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
                                tooltip: 'Zoom out',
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
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                child: Text(
                                  '${_mainZoom.zoomLevel.toStringAsFixed(_mainZoom.zoomLevel >= 10 ? 0 : 1)}x',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: _mainZoom.isZoomed
                                        ? theme.colorScheme.primary
                                        : theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Zoom in',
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
                                  tooltip: 'Reset zoom',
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
                  builder: (context, progress) => Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: AspectRatio(
                        aspectRatio: 1.0,
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final squareSide = constraints.maxWidth;
                            final scrollCanvasWidth = math.max(
                              squareSide * 1.6,
                              fullPoints.length * 14.0,
                            );
                            return SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              physics: const BouncingScrollPhysics(),
                              child: SizedBox(
                                width: scrollCanvasWidth,
                                height: squareSide,
                                child: InteractiveChartViewport(
                                  controller: _mainZoom,
                                  showZoomControls: false,
                                  itemCount: fullPoints.length,
                                  minVisibleItems: math.min(5, fullPoints.length),
                                  height: squareSide,
                                  leftPlotInset: 6,
                                  rightPlotInset: 64,
                    onGlobalIndexChanged: (globalIdx) {
                      if (globalIdx != _selectedIndex) {
                        setState(() => _selectedIndex = globalIdx);
                      }
                    },
                    tooltipBuilder: (context, window, visIdx, anchorX) {
                      final globalIdx = window.startIndex + visIdx;
                      if (globalIdx < 0 || globalIdx >= fullPoints.length) {
                        return const SizedBox.shrink();
                      }
                      final p = fullPoints[globalIdx];
                      final prev = globalIdx > 0
                          ? fullPoints[globalIdx - 1].price
                          : (p.open ?? p.price);
                      final deltaPct = prev > 0
                          ? ((p.price - prev) / prev) * 100
                          : null;
                      return ChartFloatingTooltip(
                        title: _date(p.date, includeTime: p.isIntraday),
                        anchorFractionX: anchorX,
                        deltaPercent: deltaPct,
                        rows: [
                          if (p.hasOhlc) ...[
                            (
                              label: 'O / H',
                              value:
                                  '₹${p.open!.toStringAsFixed(2)} / ₹${p.high!.toStringAsFixed(2)}',
                              color: null,
                            ),
                            (
                              label: 'L / C',
                              value:
                                  '₹${p.low!.toStringAsFixed(2)} / ₹${p.price.toStringAsFixed(2)}',
                              color: p.price >= p.open!
                                  ? Colors.green.shade700
                                  : Colors.red.shade700,
                            ),
                          ] else
                            (
                              label: 'Price',
                              value:
                                  '₹${p.price.toStringAsFixed(2)} / $_unitLabel',
                              color: theme.colorScheme.primary,
                            ),
                        ],
                      );
                    },
                    builder: (context, window, _) {
                      final s = window.startIndex;
                      final e = window.endIndex;
                      final visiblePoints = fullPoints.sublist(s, e + 1);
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
                              upper: fullBollinger.upper.sublist(s, e + 1),
                              middle: fullBollinger.middle.sublist(s, e + 1),
                              lower: fullBollinger.lower.sublist(s, e + 1),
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
                                labelColor: theme.colorScheme.onSurfaceVariant,
                                selectedIndex: visSelected,
                                isIntraday: _range == '1D' && _isGrowwAsset,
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
                                labelColor: theme.colorScheme.onSurfaceVariant,
                                selectedIndex: visSelected,
                                isIntraday: _range == '1D' && _isGrowwAsset,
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
                          },
                        ),
                      ),
                    ),
                  ),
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
                      : 'Need ≥15 bars',
                  accentColor: _indicatorColor(TechnicalIndicator.rsi14),
                ),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final scrollWidth = math.max(
                      constraints.maxWidth * 1.35,
                      fullRsi.length * 10.0,
                    );
                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: SizedBox(
                        width: scrollWidth,
                        child: InteractiveChartViewport(
                          controller: _mainZoom,
                          showZoomControls: false,
                          itemCount: fullRsi.length,
                          minVisibleItems: math.min(5, fullRsi.length),
                          height: 220,
                          leftPlotInset: 6,
                          rightPlotInset: 64,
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
                      : 'Need ≥26 bars',
                  accentColor: _indicatorColor(TechnicalIndicator.macd),
                ),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final scrollWidth = math.max(
                      constraints.maxWidth * 1.35,
                      fullMacd.macdLine.length * 10.0,
                    );
                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: SizedBox(
                        width: scrollWidth,
                        child: InteractiveChartViewport(
                          controller: _mainZoom,
                          showZoomControls: false,
                          itemCount: fullMacd.macdLine.length,
                          minVisibleItems: math.min(5, fullMacd.macdLine.length),
                          height: 230,
                          leftPlotInset: 6,
                          rightPlotInset: 64,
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
                  _metric('Low', low),
                  _metric('High', high),
                  _metric('Average', average),
                  _metric('Change', change, percent: true),
                ],
              ),
              if (_isGraphVisible('monthlyAverage')) ...[
                const Divider(height: 28),
                if (_isGraphVisible('monthlyAverage') && months.isEmpty) ...[
                  Text('Monthly average', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Text(
                    'No monthly averages available for this range.',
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
                            leftPlotInset: 4,
                            rightPlotInset: 4,
                            title: 'Monthly average',
                            subtitle:
                                'Green ≥ avg • Red < avg • Pinch or wheel to zoom',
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
                                    label: 'Monthly Avg',
                                    value: '₹${m.average.toStringAsFixed(2)}',
                                    color: m.average >= avgAll
                                        ? Colors.green.shade700
                                        : Colors.red.shade700,
                                  ),
                                  (
                                    label: 'Records',
                                    value: '${m.count}',
                                    color: null,
                                  ),
                                ],
                              );
                            },
                            builder: (context, window, hoveredVisIdx) {
                              final vis = months
                                  .sublist(window.startIndex, window.endIndex + 1)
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
                        ? 'Intraday / step percentage movement'
                        : 'Daily percentage movement',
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
                            leftPlotInset: 4,
                            rightPlotInset: 4,
                            title: _range == '1D'
                                ? 'Intraday / step percentage movement'
                                : 'Daily percentage movement',
                            subtitle:
                                'Avg ${averageDailyMove! >= 0 ? '+' : ''}${averageDailyMove.toStringAsFixed(2)}% • Best +${bestDailyMove!.toStringAsFixed(2)}% • Worst ${worstDailyMove!.toStringAsFixed(2)}%',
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
                                    label: 'Move',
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
                                  .sublist(window.startIndex, window.endIndex + 1)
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
                  Text('Weekly average', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Text(
                    'No weekly averages available.',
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
                            leftPlotInset: 4,
                            rightPlotInset: 4,
                            title: 'Weekly average',
                            subtitle:
                                'Overall weekly avg ₹${(weeks.map((w) => w.average).reduce((a, b) => a + b) / weeks.length).toStringAsFixed(2)}',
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
                                    label: 'Weekly Avg',
                                    value: '₹${w.average.toStringAsFixed(2)}',
                                    color: w.average >= avgAll
                                        ? Colors.green.shade700
                                        : Colors.red.shade700,
                                  ),
                                  (
                                    label: 'Records',
                                    value: '${w.count}',
                                    color: null,
                                  ),
                                ],
                              );
                            },
                            builder: (context, window, hoveredVisIdx) {
                              final vis = weeks
                                  .sublist(window.startIndex, window.endIndex + 1)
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
                    'Price distribution (histogram)',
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
                        leftPlotInset: 4,
                        rightPlotInset: 4,
                        title: 'Price distribution (histogram)',
                      subtitle:
                          '${_points.length} total records across price bands',
                      tooltipBuilder: (context, window, visIdx, anchorX) {
                        final globalBand = window.startIndex + visIdx;
                        final count = histogram[globalBand].toInt();
                        return ChartFloatingTooltip(
                          title: 'Band ${globalBand + 1}',
                          anchorFractionX: anchorX,
                          rows: [
                            (
                              label: 'Frequency',
                              value: '$count bar${count == 1 ? '' : 's'}',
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
              if (_isGraphVisible('comparison')) ...[
                const Divider(height: 28),
                Text(
                  _asset == 'Stocks'
                      ? 'Stock vs Gold/Silver/Copper performance (indexed to 100)'
                      : 'Gold vs Silver vs Copper performance (indexed to 100)',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                MarketComparisonLegend(
                  series: _comparisonSeries,
                  keys: comparisonKeys,
                ),
                if (_isGraphVisible('copper') && copperComparison.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Chip(
                      avatar: const Icon(Icons.public_rounded, size: 16),
                      label: Text(
                        'Copper source: ${_copperSourceLabel(copperComparison)}',
                      ),
                    ),
                  ),
                if (_isGraphVisible('copper') &&
                    (_comparisonSeries['Copper LME'] ?? const []).isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Chip(
                      avatar: const Icon(Icons.sync_rounded, size: 16),
                      label: const Text('Copper: syncing…'),
                    ),
                  ),
                Builder(
                  builder: (context) {
                    final compCount = goldSilverSeries.values.fold<int>(
                      0,
                      (m, v) => math.max(m, v.length),
                    );
                    if (compCount == 0) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'Not enough aligned history to compare assets yet.',
                          style: theme.textTheme.bodySmall,
                        ),
                      );
                    }
                    return AnimatedChartReveal(
                      revealKey: 'mkt_comp_${_asset}_${_range}_$compCount',
                      builder: (context, progress) => InteractiveChartViewport(
                        controller: _compZoom,
                        itemCount: compCount,
                        minVisibleItems: math.min(2, compCount),
                        height: 240,
                        leftPlotInset: 12,
                        rightPlotInset: 12,
                        tooltipBuilder: (context, window, visIdx, anchorX) {
                          final globalIdx = window.startIndex + visIdx;
                          return ChartFloatingTooltip(
                            title: 'Aligned Point ${globalIdx + 1}',
                            anchorFractionX: anchorX,
                            rows: [
                              for (var k = 0; k < comparisonKeys.length; k++)
                                if ((goldSilverSeries[comparisonKeys[k]]
                                            ?.length ??
                                        0) >
                                    globalIdx)
                                  (
                                    label: comparisonKeys[k],
                                    value:
                                        goldSilverSeries[comparisonKeys[k]]![globalIdx]
                                            .toStringAsFixed(1),
                                    color:
                                        marketComparisonColors[k %
                                            marketComparisonColors.length],
                                  ),
                            ],
                          );
                        },
                        builder: (context, window, hoveredVisIdx) {
                          final sliced = <String, List<double>>{};
                          for (final e in goldSilverSeries.entries) {
                            if (e.value.length > window.endIndex) {
                              sliced[e.key] = e.value.sublist(
                                window.startIndex,
                                window.endIndex + 1,
                              );
                            } else {
                              sliced[e.key] = e.value;
                            }
                          }
                          return CustomPaint(
                            painter: MarketComparisonChartPainter(
                              series: sliced,
                              gridColor: theme.dividerColor,
                              selectedIndex: hoveredVisIdx,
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
              if (_asset == 'Gold') ...[
                const Divider(height: 28),
                Text(
                  'Gold purity comparison (indexed to 100)',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                MarketComparisonLegend(
                  series: _comparisonSeries,
                  keys: const ['Gold 24K', 'Gold 22K', 'Gold 18K'],
                ),
                Builder(
                  builder: (context) {
                    final purCount = puritySeries.values.fold<int>(
                      0,
                      (m, v) => math.max(m, v.length),
                    );
                    if (purCount == 0) {
                      return Text(
                        'Not enough aligned Gold purity data.',
                        style: theme.textTheme.bodySmall,
                      );
                    }
                    const purityKeys = ['Gold 24K', 'Gold 22K', 'Gold 18K'];
                    return AnimatedChartReveal(
                      revealKey: 'mkt_pur_${_range}_$purCount',
                      builder: (context, progress) => InteractiveChartViewport(
                        controller: _purityZoom,
                        itemCount: purCount,
                        minVisibleItems: math.min(2, purCount),
                        height: 240,
                        leftPlotInset: 12,
                        rightPlotInset: 12,
                        tooltipBuilder: (context, window, visIdx, anchorX) {
                          final globalIdx = window.startIndex + visIdx;
                          return ChartFloatingTooltip(
                            title: 'Purity Index (${globalIdx + 1})',
                            anchorFractionX: anchorX,
                            rows: [
                              for (var k = 0; k < purityKeys.length; k++)
                                if ((puritySeries[purityKeys[k]]?.length ?? 0) >
                                    globalIdx)
                                  (
                                    label: purityKeys[k],
                                    value:
                                        puritySeries[purityKeys[k]]![globalIdx]
                                            .toStringAsFixed(1),
                                    color:
                                        marketComparisonColors[k %
                                            marketComparisonColors.length],
                                  ),
                            ],
                          );
                        },
                        builder: (context, window, hoveredVisIdx) {
                          final sliced = <String, List<double>>{};
                          for (final e in puritySeries.entries) {
                            if (e.value.length > window.endIndex) {
                              sliced[e.key] = e.value.sublist(
                                window.startIndex,
                                window.endIndex + 1,
                              );
                            } else {
                              sliced[e.key] = e.value;
                            }
                          }
                          return CustomPaint(
                            painter: MarketComparisonChartPainter(
                              series: sliced,
                              gridColor: theme.dividerColor,
                              selectedIndex: hoveredVisIdx,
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
              const Divider(height: 28),
              Text(
                'Dated price history (${points.length} records)',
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
                  message: 'Removed $_pendingDeletedStock from watchlist',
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
