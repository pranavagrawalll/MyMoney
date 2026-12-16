import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:mymoney/services/investment_historical_price_service.dart';
import 'package:mymoney/services/technical_indicators.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Historical & live intraday market analysis for Gold, Silver, Physical Copper,
/// separate Groww Live ETFs, and Custom Stocks.
class InvestmentPriceHistorySection extends StatefulWidget {
  final int reloadToken;

  const InvestmentPriceHistorySection({super.key, this.reloadToken = 0});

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
  String _range = '90D';
  String _chartType = 'Candles';
  int _intradayIntervalMinutes = 1;
  int _visibleCandleLimit = 0; // 0 = show all bars in selected range
  bool _showVolumeBars = true;
  bool _showGridLines = true;
  bool _hollowBullish = false;
  bool _showCanvasTooltip = true;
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
  int? _selectedMonthIndex;
  int? _selectedWeekIndex;
  int? _selectedMoveIndex;
  int? _selectedHistogramIndex;
  int? _selectedGoldSilverIndex;
  int? _selectedPurityIndex;
  Map<String, List<HistoricalPricePoint>> _comparisonSeries = {};
  int _loadGeneration = 0;

  bool get _isGrowwAsset => _asset == 'Stocks' || _asset == 'ETFs';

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
    if (oldWidget.reloadToken != widget.reloadToken) {
      _load(force: true);
    }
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
      if (!_etfList.contains(_selectedEtfSymbol)) {
        _selectedEtfSymbol = _etfList.first;
      }
    });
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
      _selectedMonthIndex = null;
      _selectedWeekIndex = null;
      _selectedMoveIndex = null;
      _selectedHistogramIndex = null;
      _selectedGoldSilverIndex = null;
      _selectedPurityIndex = null;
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

    if (!mounted || _disposed || generation != _loadGeneration) return;
    try {
      final refreshed = await Future.wait<dynamic>([
        liveSeries != null && (selectedAsset != 'Copper' && _range == '1D' || selectedAsset == 'Copper' && _range == 'All')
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
      builder: (_) => _AddGrowwInstrumentDialog(
        service: _service,
        isEtf: isEtf,
      ),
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
          content: Text(
            'Could not add ${isEtf ? 'ETF' : 'stock'}: $error',
          ),
        ),
      );
    }
  }

  Future<void> _removeSelectedStock() async {
    final selected = _selectedStockSymbol;
    if (selected == null) return;
    final updated = _customStocks.where((item) => item != selected).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_stockPrefsKey, updated);
    if (!mounted) return;
    setState(() {
      _customStocks = updated;
      _selectedStockSymbol = updated.isEmpty ? null : updated.first;
      if (updated.isEmpty) _asset = 'Gold';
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
                          onSelected: (_) => setModalState(() => zoomLimit = lim),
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
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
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
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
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
    Set<String>? commonDates;
    for (final key in keys) {
      final rows = _comparisonSeries[key] ?? const <HistoricalPricePoint>[];
      final values = <String, double>{};
      for (final row in rows) {
        final dateKey =
            '${row.date.year}-${row.date.month.toString().padLeft(2, '0')}-${row.date.day.toString().padLeft(2, '0')}';
        values[dateKey] = row.price;
      }
      byKey[key] = values;
      commonDates = commonDates == null
          ? values.keys.toSet()
          : commonDates.intersection(values.keys.toSet());
    }
    final dates = (commonDates ?? <String>{}).toList()..sort();
    final result = <String, List<double>>{};
    for (final key in keys) {
      final map = byKey[key] ?? const <String, double>{};
      if (dates.isEmpty || (map[dates.first] ?? 0) <= 0) {
        result[key] = [];
      } else {
        final baseMap = commonBaseKey == null
            ? map
            : (byKey[commonBaseKey] ?? map);
        final base = baseMap[dates.first] ?? map[dates.first]!;
        result[key] = dates.map((date) => map[date]! / base * 100).toList();
      }
    }
    return result;
  }

  String _comparisonDetail(
    List<String> keys,
    int? index, {
    String? commonBaseKey,
  }) {
    if (index == null) return 'Hover over a line to see its date and prices';
    final byKey = <String, Map<String, HistoricalPricePoint>>{};
    Set<String>? commonDates;
    for (final key in keys) {
      final rows = _comparisonSeries[key] ?? const <HistoricalPricePoint>[];
      final values = <String, HistoricalPricePoint>{};
      for (final row in rows) {
        final dateKey =
            '${row.date.year}-${row.date.month.toString().padLeft(2, '0')}-${row.date.day.toString().padLeft(2, '0')}';
        values[dateKey] = row;
      }
      byKey[key] = values;
      commonDates = commonDates == null
          ? values.keys.toSet()
          : commonDates.intersection(values.keys.toSet());
    }
    final dates = (commonDates ?? <String>{}).toList()..sort();
    if (index < 0 || index >= dates.length) return 'No data at this point';
    final dateKey = dates[index];
    final commonBasePrice = commonBaseKey == null
        ? null
        : (byKey[commonBaseKey]?[dates.first]?.price ?? 0.0);
    final date = byKey[keys.first]?[dateKey]?.date;
    final dateLabel = date == null ? dateKey : _date(date);
    final values = <String>[];
    for (final key in keys) {
      final row = byKey[key]?[dateKey];
      if (row == null) continue;
      final basePrice =
          commonBasePrice ?? (byKey[key]?[dates.first]?.price ?? 0.0);
      final indexed = basePrice > 0 ? row.price / basePrice * 100 : 100.0;
      values.add(
        '$key: ₹${row.price.toStringAsFixed(2)} • Index ${indexed.toStringAsFixed(2)}',
      );
    }
    return '$dateLabel  •  ${values.join('   |   ')}';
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
      'Copper' => 'Westmetall LME Cash + Frankfurter USD/INR • ₹/kg',
      _ => 'TrackLivePrice + Dharun IBJA daily benchmark • ₹/gram',
    };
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
    final sliceStart = (_visibleCandleLimit > 0 && fullPoints.length > _visibleCandleLimit)
        ? fullPoints.length - _visibleCandleLimit
        : 0;
    final points = sliceStart == 0 ? fullPoints : fullPoints.sublist(sliceStart);
    final prices = sliceStart == 0 ? fullPrices : fullPrices.sublist(sliceStart);
    final low = points.isEmpty
        ? 0.0
        : points.map((p) => p.low ?? p.price).reduce(math.min);
    final high = points.isEmpty
        ? 0.0
        : points.map((p) => p.high ?? p.price).reduce(math.max);
    final average = prices.isEmpty
        ? 0.0
        : prices.reduce((a, b) => a + b) / prices.length;
    final latestPoint = points.isEmpty ? null : points.last;
    final firstPrice = points.isEmpty ? null : (points.first.open ?? points.first.price);
    final absChange = (latestPoint != null && firstPrice != null)
        ? latestPoint.price - firstPrice
        : null;
    final change = (absChange != null && firstPrice != null && firstPrice != 0)
        ? (absChange / firstPrice) * 100
        : null;
    final selected = _selectedIndex != null && _selectedIndex! < points.length
        ? points[_selectedIndex!]
        : latestPoint;
    final activeIdx =
        _selectedIndex != null && _selectedIndex! < points.length
        ? _selectedIndex!
        : (points.length - 1);
    final hasAnyOhlc = points.any((p) => p.hasOhlc);
    List<double?> sliceSeries(List<double?> s) =>
        sliceStart == 0 ? s : s.sublist(sliceStart);

    final overlaySeries = <_OverlaySeries>[
      if (_enabledIndicators.contains(TechnicalIndicator.sma20))
        _OverlaySeries(
          label: 'SMA20',
          color: _indicatorColor(TechnicalIndicator.sma20),
          values: sliceSeries(TechnicalIndicators.sma(fullPrices, 20)),
        ),
      if (_enabledIndicators.contains(TechnicalIndicator.ema9))
        _OverlaySeries(
          label: 'EMA9',
          color: _indicatorColor(TechnicalIndicator.ema9),
          values: sliceSeries(TechnicalIndicators.ema(fullPrices, 9)),
        ),
      if (_enabledIndicators.contains(TechnicalIndicator.ema20))
        _OverlaySeries(
          label: 'EMA20',
          color: _indicatorColor(TechnicalIndicator.ema20),
          values: sliceSeries(TechnicalIndicators.ema(fullPrices, 20)),
        ),
      if (_enabledIndicators.contains(TechnicalIndicator.vwap))
        _OverlaySeries(
          label: 'VWAP',
          color: _indicatorColor(TechnicalIndicator.vwap),
          values: sliceSeries(TechnicalIndicators.vwap(fullPoints)),
        ),
    ];
    final rawBollinger = _enabledIndicators.contains(TechnicalIndicator.bollinger)
        ? TechnicalIndicators.bollingerBands(fullPrices)
        : null;
    final bollinger = rawBollinger == null
        ? null
        : BollingerBandsResult(
            upper: sliceSeries(rawBollinger.upper),
            middle: sliceSeries(rawBollinger.middle),
            lower: sliceSeries(rawBollinger.lower),
          );
    final rsiValues = _enabledIndicators.contains(TechnicalIndicator.rsi14)
        ? sliceSeries(TechnicalIndicators.rsi(fullPrices))
        : null;
    final rawMacd = _enabledIndicators.contains(TechnicalIndicator.macd)
        ? TechnicalIndicators.macd(fullPrices)
        : null;
    final macdResult = rawMacd == null
        ? null
        : MacdResult(
            macdLine: sliceSeries(rawMacd.macdLine),
            signalLine: sliceSeries(rawMacd.signalLine),
            histogram: sliceSeries(rawMacd.histogram),
          );
    final months = _monthlyAverages;
    final moves = _dailyMoves;
    final weeks = _weeklyAverages;
    final histogram = _histogramBins;
    final selectedMonth = months.isEmpty
        ? null
        : months[_selectedMonthIndex != null &&
                  _selectedMonthIndex! < months.length
              ? _selectedMonthIndex!
              : months.length - 1];
    final selectedMove = moves.isEmpty
        ? null
        : moves[_selectedMoveIndex != null && _selectedMoveIndex! < moves.length
              ? _selectedMoveIndex!
              : moves.length - 1];
    final selectedWeek = weeks.isEmpty
        ? null
        : weeks[_selectedWeekIndex != null && _selectedWeekIndex! < weeks.length
              ? _selectedWeekIndex!
              : weeks.length - 1];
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
      'Gold 24K',
      'Silver',
      if ((_comparisonSeries['Copper LME'] ?? const []).isNotEmpty)
        'Copper LME',
      ?selectedStockKey,
    ];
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
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Market Charts & Live Candles',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _openChartCustomizationDialog,
                  icon: const Icon(Icons.tune_rounded, size: 17),
                  label: Text(
                    _visibleCandleLimit == 0
                        ? 'Customize'
                        : 'Last $_visibleCandleLimit',
                  ),
                ),
                const SizedBox(width: 6),
                OutlinedButton.icon(
                  onPressed: _openIndicatorPicker,
                  icon: const Icon(Icons.insights_rounded, size: 18),
                  label: Text(
                    _enabledIndicators.isEmpty
                        ? 'Indicators'
                        : 'Indicators (${_enabledIndicators.length})',
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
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
                DropdownButton<String>(
                  value: _asset,
                  items: const [
                    DropdownMenuItem(value: 'Gold', child: Text('Gold (IBJA)')),
                    DropdownMenuItem(
                      value: 'Silver',
                      child: Text('Silver (IBJA)'),
                    ),
                    DropdownMenuItem(
                      value: 'Copper',
                      child: Text('Physical Copper (LME)'),
                    ),
                    DropdownMenuItem(
                      value: 'ETFs',
                      child: Text('ETFs (Groww Live)'),
                    ),
                    DropdownMenuItem(
                      value: 'Stocks',
                      child: Text('Custom Stocks (Groww Live)'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _asset = value);
                    _configureLiveTimer();
                    _load(force: true);
                  },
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
                    value: _customStocks.contains(_selectedStockSymbol)
                        ? _selectedStockSymbol
                        : null,
                    hint: const Text('Select stock'),
                    items: _customStocks
                        .map(
                          (ticker) => DropdownMenuItem(
                            value: ticker,
                            child: Text(ticker),
                          ),
                        )
                        .toList(),
                    onChanged: _customStocks.isEmpty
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
                    setState(() => _range = value);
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
                            color: Colors.green.shade700,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'LIVE • ${_liveClock.hour.toString().padLeft(2, '0')}:${_liveClock.minute.toString().padLeft(2, '0')}:${_liveClock.second.toString().padLeft(2, '0')}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.green.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              if (selected != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    _selectedPointSummary(selected),
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final ind in TechnicalIndicator.values)
                    FilterChip(
                      label: Text(
                        ind.shortLabel,
                        style: const TextStyle(fontSize: 11),
                      ),
                      selected: _enabledIndicators.contains(ind),
                      selectedColor: _indicatorColor(ind).withValues(alpha: 0.18),
                      checkmarkColor: _indicatorColor(ind),
                      visualDensity: VisualDensity.compact,
                      onSelected: (value) {
                        setState(() {
                          if (value) {
                            _enabledIndicators.add(ind);
                          } else {
                            _enabledIndicators.remove(ind);
                          }
                        });
                      },
                    ),
                ],
              ),
              if (overlaySeries.isNotEmpty || bollinger != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      for (final series in overlaySeries)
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
                      if (bollinger != null &&
                          activeIdx >= 0 &&
                          activeIdx < bollinger.upper.length &&
                          bollinger.upper[activeIdx] != null)
                        Text(
                          'BB: U ₹${bollinger.upper[activeIdx]!.toStringAsFixed(1)} • '
                          'M ₹${bollinger.middle[activeIdx]!.toStringAsFixed(1)} • '
                          'L ₹${bollinger.lower[activeIdx]!.toStringAsFixed(1)}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _indicatorColor(TechnicalIndicator.bollinger),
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
                          avatar: const Icon(Icons.candlestick_chart_outlined, size: 16),
                          label: Text(
                            _asset == 'Gold'
                                ? 'Open 1D Live Candles (GOLDBEES.NS)'
                                : 'Open 1D Live Candles (SILVERBEES.NS)',
                          ),
                          onPressed: () {
                            final targetEtf = _asset == 'Gold'
                                ? 'GOLDBEES.NS'
                                : 'SILVERBEES.NS';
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
              const SizedBox(height: 10),
              SizedBox(
                height: 270,
                width: double.infinity,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    const padLeft = 6.0;
                    const rightAxisWidth = 64.0;
                    final plotWidth = math.max(
                      1.0,
                      constraints.maxWidth - padLeft - rightAxisWidth,
                    );
                    int indexAt(Offset position) => points.length <= 1
                        ? 0
                        : (((position.dx - padLeft) / plotWidth)
                                      .clamp(0.0, 0.9999) *
                                  points.length)
                              .floor();
                    return MouseRegion(
                      cursor: SystemMouseCursors.precise,
                      onExit: (_) => setState(() => _selectedIndex = null),
                      onHover: (event) => setState(
                        () => _selectedIndex = indexAt(event.localPosition),
                      ),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapDown: (details) => setState(
                          () => _selectedIndex = indexAt(details.localPosition),
                        ),
                        onPanDown: (details) => setState(
                          () => _selectedIndex = indexAt(details.localPosition),
                        ),
                        onPanUpdate: (details) => setState(
                          () => _selectedIndex = indexAt(details.localPosition),
                        ),
                        child: CustomPaint(
                          painter: _chartType == 'Candles'
                              ? _CandlestickChartPainter(
                                  points: points,
                                  gridColor: theme.dividerColor,
                                  labelColor:
                                      theme.colorScheme.onSurfaceVariant,
                                  selectedIndex: _selectedIndex,
                                  isIntraday: _range == '1D' && _isGrowwAsset,
                                  overlays: overlaySeries,
                                  bollinger: bollinger,
                                  showVolume: _showVolumeBars,
                                  showGrid: _showGridLines,
                                  hollowBullish: _hollowBullish,
                                  showTooltip: _showCanvasTooltip,
                                )
                              : _LineChartPainter(
                                  points: points,
                                  average: average,
                                  gridColor: theme.dividerColor,
                                  labelColor:
                                      theme.colorScheme.onSurfaceVariant,
                                  selectedIndex: _selectedIndex,
                                  isIntraday: _range == '1D' && _isGrowwAsset,
                                  overlays: overlaySeries,
                                  bollinger: bollinger,
                                  showGrid: _showGridLines,
                                  showAverageLine: _showAverageLine,
                                  showAreaFill: _showAreaFill,
                                  showTooltip: _showCanvasTooltip,
                                ),
                          child: const SizedBox.expand(),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (rsiValues != null) ...[
                const SizedBox(height: 10),
                _OscillatorPane(
                  title: 'RSI (14)',
                  valueText:
                      activeIdx >= 0 &&
                          activeIdx < rsiValues.length &&
                          rsiValues[activeIdx] != null
                      ? rsiValues[activeIdx]!.toStringAsFixed(2)
                      : 'Need ≥15 bars',
                  accentColor: _indicatorColor(TechnicalIndicator.rsi14),
                  height: 108,
                  pointCount: points.length,
                  onSelectIndex: (idx) => setState(() => _selectedIndex = idx),
                  onExit: () => setState(() => _selectedIndex = null),
                  painter: _RsiChartPainter(
                    values: rsiValues,
                    gridColor: theme.dividerColor,
                    labelColor: theme.colorScheme.onSurfaceVariant,
                    lineColor: _indicatorColor(TechnicalIndicator.rsi14),
                    selectedIndex: _selectedIndex,
                  ),
                ),
              ],
              if (macdResult != null) ...[
                const SizedBox(height: 10),
                _OscillatorPane(
                  title: 'MACD (12, 26, 9)',
                  valueText:
                      activeIdx >= 0 &&
                          activeIdx < macdResult.macdLine.length &&
                          macdResult.macdLine[activeIdx] != null
                      ? 'M ${macdResult.macdLine[activeIdx]!.toStringAsFixed(2)}'
                            '${macdResult.signalLine[activeIdx] != null ? ' • S ${macdResult.signalLine[activeIdx]!.toStringAsFixed(2)}' : ''}'
                            '${macdResult.histogram[activeIdx] != null ? ' • H ${macdResult.histogram[activeIdx]!.toStringAsFixed(2)}' : ''}'
                      : 'Need ≥26 bars',
                  accentColor: _indicatorColor(TechnicalIndicator.macd),
                  height: 118,
                  pointCount: points.length,
                  onSelectIndex: (idx) => setState(() => _selectedIndex = idx),
                  onExit: () => setState(() => _selectedIndex = null),
                  painter: _MacdChartPainter(
                    macd: macdResult,
                    gridColor: theme.dividerColor,
                    labelColor: theme.colorScheme.onSurfaceVariant,
                    selectedIndex: _selectedIndex,
                  ),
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
              const Divider(height: 28),
              Text('Monthly average', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              SizedBox(
                height: 150,
                width: double.infinity,
                child: LayoutBuilder(
                  builder: (context, constraints) => MouseRegion(
                    cursor: SystemMouseCursors.click,
                    onHover: (event) {
                      if (months.isEmpty || constraints.maxWidth <= 0) return;
                      final i =
                          ((event.localPosition.dx / constraints.maxWidth)
                                      .clamp(0.0, 0.9999) *
                                  months.length)
                              .floor();
                      setState(() => _selectedMonthIndex = i);
                    },
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (event) {
                        if (months.isEmpty || constraints.maxWidth <= 0) return;
                        final i =
                            ((event.localPosition.dx / constraints.maxWidth)
                                        .clamp(0.0, 0.9999) *
                                    months.length)
                                .floor();
                        setState(() => _selectedMonthIndex = i);
                      },
                      onPanDown: (event) {
                        if (months.isEmpty || constraints.maxWidth <= 0) return;
                        final i =
                            ((event.localPosition.dx / constraints.maxWidth)
                                        .clamp(0.0, 0.9999) *
                                    months.length)
                                .floor();
                        setState(() => _selectedMonthIndex = i);
                      },
                      onPanUpdate: (event) {
                        if (months.isEmpty || constraints.maxWidth <= 0) return;
                        final i =
                            ((event.localPosition.dx / constraints.maxWidth)
                                        .clamp(0.0, 0.9999) *
                                    months.length)
                                .floor();
                        setState(() => _selectedMonthIndex = i);
                      },
                      child: CustomPaint(
                        painter: _BarChartPainter(
                          values: months.map((month) => month.average).toList(),
                          average: months.isEmpty
                              ? 0
                              : months
                                        .map((m) => m.average)
                                        .reduce((a, b) => a + b) /
                                    months.length,
                          gridColor: theme.dividerColor,
                          selectedIndex: _selectedMonthIndex,
                        ),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                ),
              ),
              if (months.isNotEmpty)
                Text(
                  selectedMonth == null
                      ? 'No monthly averages available for this range.'
                      : '${selectedMonth.month}  •  Average ₹${selectedMonth.average.toStringAsFixed(2)}  •  ${selectedMonth.count} records  •  Overall monthly average ₹${(months.map((m) => m.average).reduce((a, b) => a + b) / months.length).toStringAsFixed(2)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              const Divider(height: 28),
              Text(
                _range == '1D'
                    ? 'Intraday / step percentage movement'
                    : 'Daily percentage movement',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 120,
                width: double.infinity,
                child: LayoutBuilder(
                  builder: (context, constraints) => MouseRegion(
                    cursor: SystemMouseCursors.click,
                    onHover: (event) {
                      if (moves.isEmpty || constraints.maxWidth <= 0) return;
                      final i =
                          ((event.localPosition.dx / constraints.maxWidth)
                                      .clamp(0.0, 0.9999) *
                                  moves.length)
                              .floor();
                      setState(() => _selectedMoveIndex = i);
                    },
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (event) {
                        if (moves.isEmpty || constraints.maxWidth <= 0) return;
                        final i =
                            ((event.localPosition.dx / constraints.maxWidth)
                                        .clamp(0.0, 0.9999) *
                                    moves.length)
                                .floor();
                        setState(() => _selectedMoveIndex = i);
                      },
                      onPanDown: (event) {
                        if (moves.isEmpty || constraints.maxWidth <= 0) return;
                        final i =
                            ((event.localPosition.dx / constraints.maxWidth)
                                        .clamp(0.0, 0.9999) *
                                    moves.length)
                                .floor();
                        setState(() => _selectedMoveIndex = i);
                      },
                      onPanUpdate: (event) {
                        if (moves.isEmpty || constraints.maxWidth <= 0) return;
                        final i =
                            ((event.localPosition.dx / constraints.maxWidth)
                                        .clamp(0.0, 0.9999) *
                                    moves.length)
                                .floor();
                        setState(() => _selectedMoveIndex = i);
                      },
                      child: CustomPaint(
                        painter: _MovementChartPainter(
                          values: moves.map((move) => move.change).toList(),
                          gridColor: theme.dividerColor,
                          selectedIndex: _selectedMoveIndex,
                        ),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                ),
              ),
              if (selectedMove != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '${_date(selectedMove.date, includeTime: _range == '1D' && _isGrowwAsset)}  •  ${selectedMove.change >= 0 ? '+' : ''}${selectedMove.change.toStringAsFixed(2)}%  •  Average ${averageDailyMove! >= 0 ? '+' : ''}${averageDailyMove.toStringAsFixed(2)}%  •  Best ${bestDailyMove! >= 0 ? '+' : ''}${bestDailyMove.toStringAsFixed(2)}%  •  Worst ${worstDailyMove!.toStringAsFixed(2)}%',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                )
              else
                Text(
                  'Not enough price records to calculate movement.',
                  style: theme.textTheme.bodySmall,
                ),
              const Divider(height: 28),
              Text('Weekly average', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              SizedBox(
                height: 130,
                width: double.infinity,
                child: LayoutBuilder(
                  builder: (context, constraints) => MouseRegion(
                    cursor: SystemMouseCursors.click,
                    onHover: (event) {
                      if (weeks.isEmpty || constraints.maxWidth <= 0) return;
                      final i =
                          ((event.localPosition.dx / constraints.maxWidth)
                                      .clamp(0.0, 0.9999) *
                                  weeks.length)
                              .floor();
                      setState(() => _selectedWeekIndex = i);
                    },
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (event) {
                        if (weeks.isEmpty || constraints.maxWidth <= 0) return;
                        final i =
                            ((event.localPosition.dx / constraints.maxWidth)
                                        .clamp(0.0, 0.9999) *
                                    weeks.length)
                                .floor();
                        setState(() => _selectedWeekIndex = i);
                      },
                      onPanDown: (event) {
                        if (weeks.isEmpty || constraints.maxWidth <= 0) return;
                        final i =
                            ((event.localPosition.dx / constraints.maxWidth)
                                        .clamp(0.0, 0.9999) *
                                    weeks.length)
                                .floor();
                        setState(() => _selectedWeekIndex = i);
                      },
                      onPanUpdate: (event) {
                        if (weeks.isEmpty || constraints.maxWidth <= 0) return;
                        final i =
                            ((event.localPosition.dx / constraints.maxWidth)
                                        .clamp(0.0, 0.9999) *
                                    weeks.length)
                                .floor();
                        setState(() => _selectedWeekIndex = i);
                      },
                      child: CustomPaint(
                        painter: _BarChartPainter(
                          values: weeks.map((week) => week.average).toList(),
                          average: weeks.isEmpty
                              ? 0
                              : weeks
                                        .map((w) => w.average)
                                        .reduce((a, b) => a + b) /
                                    weeks.length,
                          gridColor: theme.dividerColor,
                          selectedIndex:
                              _selectedWeekIndex != null &&
                                  _selectedWeekIndex! < weeks.length
                              ? _selectedWeekIndex
                              : null,
                        ),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                ),
              ),
              if (weeks.isNotEmpty)
                Text(
                  '${selectedWeek!.month} • Average ₹${selectedWeek.average.toStringAsFixed(2)} • ${selectedWeek.count} records • Overall weekly average ₹${(weeks.map((w) => w.average).reduce((a, b) => a + b) / weeks.length).toStringAsFixed(2)}',
                  style: theme.textTheme.bodySmall,
                ),
              const Divider(height: 28),
              Text(
                'Price distribution (histogram)',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 130,
                width: double.infinity,
                child: LayoutBuilder(
                  builder: (context, constraints) => MouseRegion(
                    cursor: SystemMouseCursors.click,
                    onHover: (event) {
                      if (histogram.isEmpty || constraints.maxWidth <= 0) {
                        return;
                      }
                      final i =
                          ((event.localPosition.dx / constraints.maxWidth)
                                      .clamp(0.0, 0.9999) *
                                  histogram.length)
                              .floor();
                      setState(() => _selectedHistogramIndex = i);
                    },
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (event) {
                        if (histogram.isEmpty || constraints.maxWidth <= 0) {
                          return;
                        }
                        final i =
                            ((event.localPosition.dx / constraints.maxWidth)
                                        .clamp(0.0, 0.9999) *
                                    histogram.length)
                                .floor();
                        setState(() => _selectedHistogramIndex = i);
                      },
                      onPanDown: (event) {
                        if (histogram.isEmpty || constraints.maxWidth <= 0) {
                          return;
                        }
                        final i =
                            ((event.localPosition.dx / constraints.maxWidth)
                                        .clamp(0.0, 0.9999) *
                                    histogram.length)
                                .floor();
                        setState(() => _selectedHistogramIndex = i);
                      },
                      onPanUpdate: (event) {
                        if (histogram.isEmpty || constraints.maxWidth <= 0) {
                          return;
                        }
                        final i =
                            ((event.localPosition.dx / constraints.maxWidth)
                                        .clamp(0.0, 0.9999) *
                                    histogram.length)
                                .floor();
                        setState(() => _selectedHistogramIndex = i);
                      },
                      child: CustomPaint(
                        painter: _BarChartPainter(
                          values: histogram,
                          average: histogram.isEmpty
                              ? 0
                              : histogram.reduce((a, b) => a + b) /
                                    histogram.length,
                          gridColor: theme.dividerColor,
                          selectedIndex: _selectedHistogramIndex,
                        ),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                ),
              ),
              if (histogram.isNotEmpty)
                Text(
                  'Selected price band: ${_selectedHistogramIndex == null || _selectedHistogramIndex! >= histogram.length ? 'Tap or hover over a bar' : 'Band ${_selectedHistogramIndex! + 1} • ${histogram[_selectedHistogramIndex!].toInt()} bars'} • ${_points.length} total records',
                  style: theme.textTheme.bodySmall,
                ),
              const Divider(height: 28),
              Text(
                _asset == 'Stocks'
                    ? 'Stock vs Gold/Silver/Copper performance (indexed to 100)'
                    : 'Gold vs Silver vs Copper performance (indexed to 100)',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              _ComparisonLegend(
                series: _comparisonSeries,
                keys: comparisonKeys,
              ),
              SizedBox(
                height: 170,
                width: double.infinity,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    int indexAt(Offset p) {
                      final count = goldSilverSeries.values.fold<int>(
                        0,
                        (m, v) => math.max(m, v.length),
                      );
                      if (count <= 1 || constraints.maxWidth <= 0) {
                        return 0;
                      }
                      return ((p.dx / constraints.maxWidth).clamp(0.0, 1.0) *
                              (count - 1))
                          .round();
                    }

                    return MouseRegion(
                      cursor: SystemMouseCursors.click,
                      onHover: (e) => setState(
                        () =>
                            _selectedGoldSilverIndex = indexAt(e.localPosition),
                      ),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapDown: (e) => setState(
                          () => _selectedGoldSilverIndex = indexAt(
                            e.localPosition,
                          ),
                        ),
                        child: CustomPaint(
                          painter: _ComparisonChartPainter(
                            series: goldSilverSeries,
                            gridColor: theme.dividerColor,
                            selectedIndex: _selectedGoldSilverIndex,
                          ),
                          child: const SizedBox.expand(),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (_selectedGoldSilverIndex != null)
                Text(
                  _comparisonDetail(comparisonKeys, _selectedGoldSilverIndex),
                  style: theme.textTheme.bodySmall,
                ),
              if (_asset == 'Gold') ...[
                const Divider(height: 28),
                Text(
                  'Gold purity comparison (indexed to 100)',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                _ComparisonLegend(
                  series: _comparisonSeries,
                  keys: const ['Gold 24K', 'Gold 22K', 'Gold 18K'],
                ),
                SizedBox(
                  height: 170,
                  width: double.infinity,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final count = puritySeries.values.fold<int>(
                        0,
                        (maximum, values) => math.max(maximum, values.length),
                      );
                      int indexAt(Offset position) {
                        if (count <= 1 || constraints.maxWidth <= 0) return 0;
                        return ((position.dx / constraints.maxWidth).clamp(
                                  0.0,
                                  1.0,
                                ) *
                                (count - 1))
                            .round();
                      }

                      return MouseRegion(
                        cursor: SystemMouseCursors.click,
                        onHover: (event) {
                          if (count == 0) return;
                          setState(
                            () => _selectedPurityIndex = indexAt(
                              event.localPosition,
                            ),
                          );
                        },
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapDown: (event) {
                            if (count == 0) return;
                            setState(
                              () => _selectedPurityIndex = indexAt(
                                event.localPosition,
                              ),
                            );
                          },
                          onPanDown: (event) {
                            if (count == 0) return;
                            setState(
                              () => _selectedPurityIndex = indexAt(
                                event.localPosition,
                              ),
                            );
                          },
                          onPanUpdate: (event) {
                            if (count == 0) return;
                            setState(
                              () => _selectedPurityIndex = indexAt(
                                event.localPosition,
                              ),
                            );
                          },
                          child: CustomPaint(
                            painter: _ComparisonChartPainter(
                              series: puritySeries,
                              gridColor: theme.dividerColor,
                              selectedIndex: _selectedPurityIndex,
                            ),
                            child: const SizedBox.expand(),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (_selectedPurityIndex != null)
                  Text(
                    _comparisonDetail(
                      const ['Gold 24K', 'Gold 22K', 'Gold 18K'],
                      _selectedPurityIndex,
                      commonBaseKey: 'Gold 24K',
                    ),
                    style: theme.textTheme.bodySmall,
                  )
                else
                  Text(
                    'Gold 24K, 22K and 18K indexed comparison',
                    style: theme.textTheme.bodySmall,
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
          ],
        ),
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

class _AddGrowwInstrumentDialog extends StatefulWidget {
  final InvestmentHistoricalPriceService service;
  final bool isEtf;

  const _AddGrowwInstrumentDialog({
    required this.service,
    required this.isEtf,
  });

  @override
  State<_AddGrowwInstrumentDialog> createState() =>
      _AddGrowwInstrumentDialogState();
}

class _AddGrowwInstrumentDialogState extends State<_AddGrowwInstrumentDialog> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  List<StockSearchResult> _results = [];
  bool _searching = false;
  String? _error;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _runSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) {
      if (!mounted) return;
      setState(() {
        _results = [];
        _searching = false;
        _error = null;
      });
      return;
    }
    if (!mounted) return;
    setState(() {
      _searching = true;
      _error = null;
    });
    try {
      final matches = await widget.service.searchStocks(trimmed);
      if (!mounted) return;
      setState(() {
        _results = matches;
        _searching = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _searching = false;
        _error = error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.isEtf ? 'Add ETF (Groww)' : 'Add custom stock'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: widget.isEtf
                    ? 'ETF symbol or name'
                    : 'Stock name or symbol',
                hintText: widget.isEtf
                    ? 'e.g. NIFTYBEES, GOLDBEES, BANKBEES'
                    : 'e.g. RELIANCE, TCS, Tata Motors',
                helperText: 'Powered by Groww (NSE/BSE)',
              ),
              onChanged: (value) {
                _debounce?.cancel();
                _debounce = Timer(
                  const Duration(milliseconds: 350),
                  () => _runSearch(value),
                );
              },
              onSubmitted: (value) => Navigator.of(context).pop(value),
            ),
            if (_searching)
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: LinearProgressIndicator(minHeight: 2),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _error!,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ),
            if (_results.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 8),
                constraints: const BoxConstraints(maxHeight: 210),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _results.length,
                  itemBuilder: (context, index) {
                    final item = _results[index];
                    return ListTile(
                      dense: true,
                      title: Text(item.title),
                      subtitle: Text('${item.exchange}: ${item.symbol}'),
                      trailing: const Icon(Icons.add_circle_outline),
                      onTap: () => Navigator.of(context).pop(item.normalizedTicker),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(widget.isEtf ? 'Add ETF' : 'Add stock'),
        ),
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

class _OverlaySeries {
  final String label;
  final Color color;
  final List<double?> values;

  const _OverlaySeries({
    required this.label,
    required this.color,
    required this.values,
  });
}

(double, double) _expandPriceBounds(
  double minVal,
  double maxVal,
  List<_OverlaySeries> overlays,
  BollingerBandsResult? bollinger,
) {
  var lo = minVal;
  var hi = maxVal;
  for (final s in overlays) {
    for (final v in s.values) {
      if (v != null) {
        if (v < lo) lo = v;
        if (v > hi) hi = v;
      }
    }
  }
  if (bollinger != null) {
    for (final v in bollinger.upper) {
      if (v != null && v > hi) hi = v;
    }
    for (final v in bollinger.lower) {
      if (v != null && v < lo) lo = v;
    }
  }
  final rawSpan = hi - lo;
  final padSpan = rawSpan == 0 ? 1.0 : rawSpan * 0.06;
  return (lo - padSpan, hi + padSpan);
}

void _drawChartText(
  Canvas canvas,
  String text,
  Offset offset,
  Color color, {
  bool bold = false,
}) {
  final painter = TextPainter(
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
  painter.paint(canvas, offset);
}

void _drawBollingerOverlay(
  Canvas canvas,
  Rect priceRect,
  double slot,
  double Function(double) yFor,
  BollingerBandsResult bollinger,
) {
  final n = bollinger.upper.length;
  final bandColor = Colors.indigo.shade500;
  final upperPts = <Offset>[];
  final lowerPts = <Offset>[];
  for (var i = 0; i < n; i++) {
    final u = bollinger.upper[i];
    final l = bollinger.lower[i];
    if (u != null && l != null) {
      final cx = priceRect.left + slot * i + slot / 2;
      upperPts.add(Offset(cx, yFor(u)));
      lowerPts.add(Offset(cx, yFor(l)));
    }
  }
  if (upperPts.length >= 2) {
    final fillPath = Path()..addPolygon(upperPts, false);
    for (var i = lowerPts.length - 1; i >= 0; i--) {
      fillPath.lineTo(lowerPts[i].dx, lowerPts[i].dy);
    }
    fillPath.close();
    canvas.drawPath(
      fillPath,
      Paint()
        ..color = bandColor.withValues(alpha: 0.08)
        ..style = PaintingStyle.fill,
    );
  }
  _drawNullableSeries(canvas, priceRect, slot, yFor, bollinger.upper, bandColor, 1.3);
  _drawNullableSeries(
    canvas,
    priceRect,
    slot,
    yFor,
    bollinger.middle,
    bandColor.withValues(alpha: 0.65),
    1.1,
  );
  _drawNullableSeries(canvas, priceRect, slot, yFor, bollinger.lower, bandColor, 1.3);
}

void _drawNullableSeries(
  Canvas canvas,
  Rect priceRect,
  double slot,
  double Function(double) yFor,
  List<double?> values,
  Color color,
  double strokeWidth,
) {
  final path = Path();
  var started = false;
  for (var i = 0; i < values.length; i++) {
    final v = values[i];
    if (v == null) {
      started = false;
      continue;
    }
    final pt = Offset(priceRect.left + slot * i + slot / 2, yFor(v));
    if (!started) {
      path.moveTo(pt.dx, pt.dy);
      started = true;
    } else {
      path.lineTo(pt.dx, pt.dy);
    }
  }
  if (started || values.any((v) => v != null)) {
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }
}

void _drawOverlays(
  Canvas canvas,
  Rect priceRect,
  double slot,
  double Function(double) yFor,
  List<_OverlaySeries> overlays,
  BollingerBandsResult? bollinger,
) {
  if (bollinger != null) {
    _drawBollingerOverlay(canvas, priceRect, slot, yFor, bollinger);
  }
  for (final s in overlays) {
    _drawNullableSeries(canvas, priceRect, slot, yFor, s.values, s.color, 1.6);
  }
}

void _drawPriceMarkerAndAxes(
  Canvas canvas,
  Size size,
  Rect priceRect,
  double rightAxisWidth,
  double bottomAxisHeight,
  double slot,
  List<HistoricalPricePoint> points,
  double Function(double) yFor,
  Color labelColor,
  int? selectedIndex,
  bool isIntraday, {
  bool showGrid = true,
  bool showTooltip = true,
}) {
  final latest = points.last;
  final latestY = yFor(latest.price).clamp(priceRect.top, priceRect.bottom);
  final latestUp = points.length < 2 || latest.price >= points.first.price;
  final markerColor = latestUp ? Colors.green.shade700 : Colors.red.shade700;
  for (double x = priceRect.left; x < priceRect.right; x += 7) {
    canvas.drawLine(
      Offset(x, latestY),
      Offset(math.min(x + 4, priceRect.right), latestY),
      Paint()
        ..color = markerColor.withValues(alpha: 0.65)
        ..strokeWidth = 1.1,
    );
  }
  final pillRect = RRect.fromRectAndRadius(
    Rect.fromLTWH(priceRect.right + 3, latestY - 9, rightAxisWidth - 5, 18),
    const Radius.circular(4),
  );
  canvas.drawRRect(pillRect, Paint()..color = markerColor);
  _drawChartText(
    canvas,
    latest.price.toStringAsFixed(latest.price >= 1000 ? 0 : 2),
    Offset(priceRect.right + 7, latestY - 6),
    Colors.white,
    bold: true,
  );

  final xIndices = isIntraday && points.length >= 8
      ? <int>{
          0,
          points.length ~/ 4,
          points.length ~/ 2,
          (points.length * 3) ~/ 4,
          points.length - 1,
        }
      : <int>{0, points.length ~/ 2, points.length - 1};
  for (final idx in xIndices) {
    final d = points[idx].date;
    final label = isIntraday
        ? '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}'
        : '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
    final tickX = priceRect.left + slot * idx + slot / 2;
    if (isIntraday && showGrid) {
      canvas.drawLine(
        Offset(tickX, priceRect.top),
        Offset(tickX, priceRect.bottom),
        Paint()
          ..color = labelColor.withValues(alpha: 0.14)
          ..strokeWidth = 0.7,
      );
    }
    final cx = (tickX - 14).clamp(
      priceRect.left,
      priceRect.right - 34,
    );
    _drawChartText(canvas, label, Offset(cx, size.height - 15), labelColor);
  }

  if (selectedIndex != null &&
      selectedIndex >= 0 &&
      selectedIndex < points.length) {
    final p = points[selectedIndex];
    final cx = priceRect.left + slot * selectedIndex + slot / 2;
    final cy = yFor(p.price).clamp(priceRect.top, priceRect.bottom);
    final crossPaint = Paint()
      ..color = Colors.blueGrey.withValues(alpha: 0.75)
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(cx, priceRect.top),
      Offset(cx, size.height - bottomAxisHeight),
      crossPaint,
    );
    canvas.drawLine(
      Offset(priceRect.left, cy),
      Offset(priceRect.right, cy),
      crossPaint,
    );
    canvas.drawCircle(Offset(cx, cy), 4, Paint()..color = markerColor);

    if (showTooltip) {
      final d = p.date;
      final when = isIntraday
          ? '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}'
          : '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
      final hud = p.hasOhlc
          ? '$when  O:${p.open!.toStringAsFixed(1)}  H:${p.high!.toStringAsFixed(1)}  L:${p.low!.toStringAsFixed(1)}  C:${p.price.toStringAsFixed(1)}'
          : '$when  ₹${p.price.toStringAsFixed(2)}';
      final tp = TextPainter(
        text: TextSpan(
          text: hud,
          style: const TextStyle(
            fontSize: 10,
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final boxRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          priceRect.left + 6,
          priceRect.top + 4,
          math.min(priceRect.width - 12, tp.width + 14),
          20,
        ),
        const Radius.circular(6),
      );
      canvas.drawRRect(
        boxRect,
        Paint()..color = const Color(0xFF193B66).withValues(alpha: 0.88),
      );
      tp.paint(canvas, Offset(priceRect.left + 13, priceRect.top + 8));
    }
  }
}

class _CandlestickChartPainter extends CustomPainter {
  const _CandlestickChartPainter({
    required this.points,
    required this.gridColor,
    required this.labelColor,
    required this.selectedIndex,
    required this.isIntraday,
    this.overlays = const [],
    this.bollinger,
    this.showVolume = true,
    this.showGrid = true,
    this.hollowBullish = false,
    this.showTooltip = true,
  });

  final List<HistoricalPricePoint> points;
  final Color gridColor;
  final Color labelColor;
  final int? selectedIndex;
  final bool isIntraday;
  final List<_OverlaySeries> overlays;
  final BollingerBandsResult? bollinger;
  final bool showVolume;
  final bool showGrid;
  final bool hollowBullish;
  final bool showTooltip;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    const padTop = 10.0;
    const padLeft = 6.0;
    const rightAxisWidth = 64.0;
    const bottomAxisHeight = 20.0;
    final hasVolume = showVolume && points.any((p) => (p.volume ?? 0) > 0);
    final totalChartHeight = size.height - padTop - bottomAxisHeight;
    final priceHeight = hasVolume ? totalChartHeight * 0.78 : totalChartHeight;
    final priceRect = Rect.fromLTWH(
      padLeft,
      padTop,
      math.max(1.0, size.width - padLeft - rightAxisWidth),
      math.max(1.0, priceHeight),
    );
    final volumeTop = priceRect.bottom + 4;
    final volumeHeight = math.max(0.0, size.height - bottomAxisHeight - volumeTop);

    double rawMin = double.infinity;
    double rawMax = double.negativeInfinity;
    double maxVol = 0;
    for (final p in points) {
      final lo = p.low ?? p.price;
      final hi = p.high ?? p.price;
      if (lo < rawMin) rawMin = lo;
      if (hi > rawMax) rawMax = hi;
      if (p.price < rawMin) rawMin = p.price;
      if (p.price > rawMax) rawMax = p.price;
      if ((p.volume ?? 0) > maxVol) maxVol = p.volume!;
    }
    final (minVal, maxVal) = _expandPriceBounds(
      rawMin,
      rawMax,
      overlays,
      bollinger,
    );
    final span = maxVal - minVal;

    double yFor(double v) =>
        priceRect.bottom - ((v - minVal) / span) * priceRect.height;

    // Gridlines + Right-axis Y labels
    for (var i = 0; i <= 3; i++) {
      final y = priceRect.top + priceRect.height * i / 3;
      if (showGrid) {
        canvas.drawLine(
          Offset(priceRect.left, y),
          Offset(priceRect.right, y),
          Paint()
            ..color = gridColor.withValues(alpha: 0.55)
            ..strokeWidth = 0.8,
        );
      }
      final labelVal = maxVal - (span * i / 3);
      _drawText(
        canvas,
        '₹${labelVal.toStringAsFixed(labelVal >= 1000 ? 0 : 2)}',
        Offset(priceRect.right + 6, y - 6),
        labelColor,
      );
    }

    final slot = priceRect.width / points.length;
    final bodyWidth = slot < 2.4
        ? math.max(0.85, slot * 0.72)
        : math.max(2.0, math.min(13.0, slot * 0.62));
    final wickWidth = slot < 2.4 ? 0.85 : 1.3;
    final hasAnyOhlc = points.any((p) => p.hasOhlc);

    // Connect settlement-only points cleanly so single-rate series (LME Copper) render clearly.
    if (!hasAnyOhlc && points.length > 1) {
      for (var i = 1; i < points.length; i++) {
        final cx1 = priceRect.left + slot * (i - 1) + slot / 2;
        final cx2 = priceRect.left + slot * i + slot / 2;
        final up = points[i].price >= points[i - 1].price;
        canvas.drawLine(
          Offset(cx1, yFor(points[i - 1].price)),
          Offset(cx2, yFor(points[i].price)),
          Paint()
            ..color = (up ? Colors.green.shade700 : Colors.red.shade700)
                .withValues(alpha: 0.85)
            ..strokeWidth = 2.0,
        );
      }
    }

    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final cx = priceRect.left + slot * i + slot / 2;
      final closeY = yFor(p.price);

      if (p.hasOhlc) {
        final open = p.open!;
        final high = p.high!;
        final low = p.low!;
        final bullish = p.price >= open;
        final color = bullish ? Colors.green.shade700 : Colors.red.shade700;

        canvas.drawLine(
          Offset(cx, yFor(high)),
          Offset(cx, yFor(low)),
          Paint()
            ..color = color
            ..strokeWidth = wickWidth,
        );

        final openY = yFor(open);
        final topY = math.min(openY, closeY);
        final botY = math.max(openY, closeY);
        final bodyHeight = math.max(2.0, botY - topY);
        final bodyRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - bodyWidth / 2, topY, bodyWidth, bodyHeight),
          const Radius.circular(1.2),
        );
        if (bullish && hollowBullish && bodyWidth >= 2.5) {
          canvas.drawRRect(
            bodyRect,
            Paint()
              ..color = color
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2,
          );
        } else {
          canvas.drawRRect(bodyRect, Paint()..color = color);
        }

        if (hasVolume && (p.volume ?? 0) > 0 && maxVol > 0 && volumeHeight > 4) {
          final vHeight = (p.volume! / maxVol) * volumeHeight;
          canvas.drawRect(
            Rect.fromLTWH(
              cx - bodyWidth / 2,
              volumeTop + volumeHeight - vHeight,
              bodyWidth,
              vHeight,
            ),
            Paint()..color = color.withValues(alpha: 0.25),
          );
        }
      } else {
        final prevPrice = i > 0 ? points[i - 1].price : p.price;
        final color =
            p.price >= prevPrice ? Colors.green.shade700 : Colors.red.shade700;
        canvas.drawCircle(Offset(cx, closeY), 2.8, Paint()..color = color);
      }
    }

    _drawOverlays(canvas, priceRect, slot, yFor, overlays, bollinger);
    _drawPriceMarkerAndAxes(
      canvas,
      size,
      priceRect,
      rightAxisWidth,
      bottomAxisHeight,
      slot,
      points,
      yFor,
      labelColor,
      selectedIndex,
      isIntraday,
      showGrid: showGrid,
      showTooltip: showTooltip,
    );
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset offset,
    Color color, {
    bool bold = false,
  }) => _drawChartText(canvas, text, offset, color, bold: bold);

  @override
  bool shouldRepaint(covariant _CandlestickChartPainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.gridColor != gridColor ||
      oldDelegate.labelColor != labelColor ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.isIntraday != isIntraday ||
      oldDelegate.overlays != overlays ||
      oldDelegate.bollinger != bollinger ||
      oldDelegate.showVolume != showVolume ||
      oldDelegate.showGrid != showGrid ||
      oldDelegate.hollowBullish != hollowBullish ||
      oldDelegate.showTooltip != showTooltip;
}

class _LineChartPainter extends CustomPainter {
  const _LineChartPainter({
    required this.points,
    required this.average,
    required this.gridColor,
    required this.labelColor,
    required this.selectedIndex,
    required this.isIntraday,
    this.overlays = const [],
    this.bollinger,
    this.showGrid = true,
    this.showAverageLine = false,
    this.showAreaFill = true,
    this.showTooltip = true,
  });

  final List<HistoricalPricePoint> points;
  final double average;
  final Color gridColor;
  final Color labelColor;
  final int? selectedIndex;
  final bool isIntraday;
  final List<_OverlaySeries> overlays;
  final BollingerBandsResult? bollinger;
  final bool showGrid;
  final bool showAverageLine;
  final bool showAreaFill;
  final bool showTooltip;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    const padTop = 10.0;
    const padLeft = 6.0;
    const rightAxisWidth = 64.0;
    const bottomAxisHeight = 20.0;
    final priceRect = Rect.fromLTWH(
      padLeft,
      padTop,
      math.max(1.0, size.width - padLeft - rightAxisWidth),
      math.max(1.0, size.height - padTop - bottomAxisHeight),
    );

    double rawMin = double.infinity;
    double rawMax = double.negativeInfinity;
    for (final p in points) {
      if (p.price < rawMin) rawMin = p.price;
      if (p.price > rawMax) rawMax = p.price;
    }
    final (minVal, maxVal) = _expandPriceBounds(
      rawMin,
      rawMax,
      overlays,
      bollinger,
    );
    final span = maxVal - minVal;
    double yFor(double v) =>
        priceRect.bottom - ((v - minVal) / span) * priceRect.height;

    for (var i = 0; i <= 3; i++) {
      final y = priceRect.top + priceRect.height * i / 3;
      if (showGrid) {
        canvas.drawLine(
          Offset(priceRect.left, y),
          Offset(priceRect.right, y),
          Paint()
            ..color = gridColor.withValues(alpha: 0.55)
            ..strokeWidth = 0.8,
        );
      }
      final labelVal = maxVal - (span * i / 3);
      _drawChartText(
        canvas,
        '₹${labelVal.toStringAsFixed(labelVal >= 1000 ? 0 : 2)}',
        Offset(priceRect.right + 6, y - 6),
        labelColor,
      );
    }

    if (showAverageLine) {
      final avgY = yFor(average).clamp(priceRect.top, priceRect.bottom);
      for (double x = priceRect.left; x < priceRect.right; x += 6) {
        canvas.drawLine(
          Offset(x, avgY),
          Offset(math.min(x + 3.5, priceRect.right), avgY),
          Paint()
            ..color = Colors.blueGrey.withValues(alpha: 0.65)
            ..strokeWidth = 1.1,
        );
      }
    }

    final slot = priceRect.width / points.length;
    Offset pointAt(int index) => Offset(
      priceRect.left + slot * index + slot / 2,
      yFor(points[index].price),
    );

    final isUp = points.length < 2 || points.last.price >= points.first.price;
    final lineColor = isUp ? Colors.green.shade700 : Colors.red.shade700;

    if (showAreaFill && points.length >= 2) {
      final fillPath = Path();
      final firstPt = pointAt(0);
      fillPath.moveTo(firstPt.dx, priceRect.bottom);
      for (var i = 0; i < points.length; i++) {
        final pt = pointAt(i);
        fillPath.lineTo(pt.dx, pt.dy);
      }
      final lastPt = pointAt(points.length - 1);
      fillPath.lineTo(lastPt.dx, priceRect.bottom);
      fillPath.close();
      canvas.drawPath(
        fillPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              lineColor.withValues(alpha: 0.22),
              lineColor.withValues(alpha: 0.01),
            ],
          ).createShader(priceRect),
      );
    }

    final linePath = Path();
    for (var i = 0; i < points.length; i++) {
      final pt = pointAt(i);
      if (i == 0) {
        linePath.moveTo(pt.dx, pt.dy);
      } else {
        linePath.lineTo(pt.dx, pt.dy);
      }
    }
    canvas.drawPath(
      linePath,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    if (points.length == 1) {
      canvas.drawCircle(pointAt(0), 4, Paint()..color = lineColor);
    }

    _drawOverlays(canvas, priceRect, slot, yFor, overlays, bollinger);
    _drawPriceMarkerAndAxes(
      canvas,
      size,
      priceRect,
      rightAxisWidth,
      bottomAxisHeight,
      slot,
      points,
      yFor,
      labelColor,
      selectedIndex,
      isIntraday,
      showGrid: showGrid,
      showTooltip: showTooltip,
    );
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.average != average ||
      oldDelegate.gridColor != gridColor ||
      oldDelegate.labelColor != labelColor ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.isIntraday != isIntraday ||
      oldDelegate.overlays != overlays ||
      oldDelegate.bollinger != bollinger ||
      oldDelegate.showGrid != showGrid ||
      oldDelegate.showAverageLine != showAverageLine ||
      oldDelegate.showAreaFill != showAreaFill ||
      oldDelegate.showTooltip != showTooltip;
}

class _OscillatorPane extends StatelessWidget {
  final String title;
  final String valueText;
  final Color accentColor;
  final double height;
  final int pointCount;
  final ValueChanged<int> onSelectIndex;
  final VoidCallback onExit;
  final CustomPainter painter;

  const _OscillatorPane({
    required this.title,
    required this.valueText,
    required this.accentColor,
    required this.height,
    required this.pointCount,
    required this.onSelectIndex,
    required this.onExit,
    required this.painter,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 6),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: Theme.of(context).dividerColor.withValues(alpha: 0.6)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: height,
            width: double.infinity,
            child: LayoutBuilder(
              builder: (context, constraints) {
                const padLeft = 6.0;
                const rightAxisWidth = 64.0;
                final plotWidth = math.max(
                  1.0,
                  constraints.maxWidth - padLeft - rightAxisWidth,
                );
                int indexAt(Offset position) => pointCount <= 1
                    ? 0
                    : (((position.dx - padLeft) / plotWidth)
                                  .clamp(0.0, 0.9999) *
                              pointCount)
                          .floor();
                return MouseRegion(
                  cursor: SystemMouseCursors.precise,
                  onExit: (_) => onExit(),
                  onHover: (e) => onSelectIndex(indexAt(e.localPosition)),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (d) => onSelectIndex(indexAt(d.localPosition)),
                    onPanDown: (d) => onSelectIndex(indexAt(d.localPosition)),
                    onPanUpdate: (d) => onSelectIndex(indexAt(d.localPosition)),
                    child: CustomPaint(
                      painter: painter,
                      child: const SizedBox.expand(),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _RsiChartPainter extends CustomPainter {
  const _RsiChartPainter({
    required this.values,
    required this.gridColor,
    required this.labelColor,
    required this.lineColor,
    required this.selectedIndex,
  });

  final List<double?> values;
  final Color gridColor;
  final Color labelColor;
  final Color lineColor;
  final int? selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    const padLeft = 6.0;
    const padTop = 6.0;
    const padBottom = 6.0;
    const rightAxisWidth = 64.0;
    final rect = Rect.fromLTWH(
      padLeft,
      padTop,
      math.max(1.0, size.width - padLeft - rightAxisWidth),
      math.max(1.0, size.height - padTop - padBottom),
    );
    double yFor(double v) => rect.bottom - (v.clamp(0.0, 100.0) / 100.0) * rect.height;

    final y70 = yFor(70);
    final y30 = yFor(30);
    canvas.drawRect(
      Rect.fromLTRB(rect.left, y70, rect.right, y30),
      Paint()..color = lineColor.withValues(alpha: 0.06),
    );
    for (final level in [70.0, 50.0, 30.0]) {
      final y = yFor(level);
      canvas.drawLine(
        Offset(rect.left, y),
        Offset(rect.right, y),
        Paint()
          ..color = (level == 70
                  ? Colors.red
                  : level == 30
                  ? Colors.green
                  : gridColor)
              .withValues(alpha: 0.5)
          ..strokeWidth = 0.8,
      );
      _drawChartText(
        canvas,
        level.toStringAsFixed(0),
        Offset(rect.right + 6, y - 6),
        labelColor,
      );
    }

    final slot = rect.width / values.length;
    _drawNullableSeries(canvas, rect, slot, yFor, values, lineColor, 1.8);

    if (selectedIndex != null &&
        selectedIndex! >= 0 &&
        selectedIndex! < values.length) {
      final cx = rect.left + slot * selectedIndex! + slot / 2;
      canvas.drawLine(
        Offset(cx, rect.top),
        Offset(cx, rect.bottom),
        Paint()
          ..color = Colors.blueGrey.withValues(alpha: 0.75)
          ..strokeWidth = 1.0,
      );
      final v = values[selectedIndex!];
      if (v != null) {
        canvas.drawCircle(Offset(cx, yFor(v)), 3.5, Paint()..color = lineColor);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RsiChartPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.gridColor != gridColor ||
      oldDelegate.labelColor != labelColor ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.selectedIndex != selectedIndex;
}

class _MacdChartPainter extends CustomPainter {
  const _MacdChartPainter({
    required this.macd,
    required this.gridColor,
    required this.labelColor,
    required this.selectedIndex,
  });

  final MacdResult macd;
  final Color gridColor;
  final Color labelColor;
  final int? selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final n = macd.macdLine.length;
    if (n == 0) return;
    const padLeft = 6.0;
    const padTop = 6.0;
    const padBottom = 6.0;
    const rightAxisWidth = 64.0;
    final rect = Rect.fromLTWH(
      padLeft,
      padTop,
      math.max(1.0, size.width - padLeft - rightAxisWidth),
      math.max(1.0, size.height - padTop - padBottom),
    );

    double minV = 0.0;
    double maxV = 0.0;
    for (var i = 0; i < n; i++) {
      for (final v in [
        macd.macdLine[i],
        macd.signalLine[i],
        macd.histogram[i],
      ]) {
        if (v != null) {
          if (v < minV) minV = v;
          if (v > maxV) maxV = v;
        }
      }
    }
    final pad = (maxV - minV) == 0 ? 1.0 : (maxV - minV) * 0.1;
    minV -= pad;
    maxV += pad;
    final span = maxV - minV;
    double yFor(double v) => rect.bottom - ((v - minV) / span) * rect.height;

    final zeroY = yFor(0).clamp(rect.top, rect.bottom);
    canvas.drawLine(
      Offset(rect.left, zeroY),
      Offset(rect.right, zeroY),
      Paint()
        ..color = gridColor.withValues(alpha: 0.75)
        ..strokeWidth = 0.9,
    );
    _drawChartText(
      canvas,
      maxV.toStringAsFixed(1),
      Offset(rect.right + 6, rect.top - 2),
      labelColor,
    );
    _drawChartText(
      canvas,
      '0',
      Offset(rect.right + 6, zeroY - 6),
      labelColor,
    );
    _drawChartText(
      canvas,
      minV.toStringAsFixed(1),
      Offset(rect.right + 6, rect.bottom - 10),
      labelColor,
    );

    final slot = rect.width / n;
    final barWidth = math.max(1.5, math.min(9.0, slot * 0.55));
    for (var i = 0; i < n; i++) {
      final h = macd.histogram[i];
      if (h == null) continue;
      final cx = rect.left + slot * i + slot / 2;
      final hy = yFor(h);
      final top = math.min(zeroY, hy);
      final bottom = math.max(zeroY, hy);
      canvas.drawRect(
        Rect.fromLTRB(cx - barWidth / 2, top, cx + barWidth / 2, bottom),
        Paint()
          ..color = (h >= 0 ? Colors.green.shade700 : Colors.red.shade700)
              .withValues(alpha: 0.45),
      );
    }

    _drawNullableSeries(
      canvas,
      rect,
      slot,
      yFor,
      macd.macdLine,
      Colors.blue.shade600,
      1.6,
    );
    _drawNullableSeries(
      canvas,
      rect,
      slot,
      yFor,
      macd.signalLine,
      Colors.orange.shade700,
      1.5,
    );

    if (selectedIndex != null && selectedIndex! >= 0 && selectedIndex! < n) {
      final cx = rect.left + slot * selectedIndex! + slot / 2;
      canvas.drawLine(
        Offset(cx, rect.top),
        Offset(cx, rect.bottom),
        Paint()
          ..color = Colors.blueGrey.withValues(alpha: 0.75)
          ..strokeWidth = 1.0,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MacdChartPainter oldDelegate) =>
      oldDelegate.macd != macd ||
      oldDelegate.gridColor != gridColor ||
      oldDelegate.labelColor != labelColor ||
      oldDelegate.selectedIndex != selectedIndex;
}

class _BarChartPainter extends CustomPainter {
  const _BarChartPainter({
    required this.values,
    required this.average,
    required this.gridColor,
    this.selectedIndex,
  });
  final List<double> values;
  final double average;
  final Color gridColor;
  final int? selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    for (var i = 1; i <= 3; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        Paint()..color = gridColor,
      );
    }
    final maxValue = values.reduce(math.max);
    final slot = size.width / values.length;
    for (var i = 0; i < values.length; i++) {
      final height = maxValue <= 0
          ? 0.0
          : values[i] / maxValue * (size.height - 8);
      final rect = Rect.fromLTWH(
        i * slot + slot * .15,
        size.height - height,
        math.max(2.0, slot * .7).toDouble(),
        height,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(3)),
        Paint()
          ..color =
              (values[i] >= average
                      ? Colors.green.shade700
                      : Colors.red.shade700)
                  .withValues(alpha: selectedIndex == i ? 1 : .78),
      );
      if (selectedIndex == i) {
        canvas.drawLine(
          Offset(rect.center.dx, 0),
          Offset(rect.center.dx, size.height),
          Paint()
            ..color = values[i] >= average
                ? Colors.green.shade700
                : Colors.red.shade700
            ..strokeWidth = 1.2,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.average != average ||
      oldDelegate.gridColor != gridColor ||
      oldDelegate.selectedIndex != selectedIndex;
}

class _MovementChartPainter extends CustomPainter {
  const _MovementChartPainter({
    required this.values,
    required this.gridColor,
    this.selectedIndex,
  });
  final List<double> values;
  final Color gridColor;
  final int? selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final middle = size.height / 2;
    canvas.drawLine(
      Offset(0, middle),
      Offset(size.width, middle),
      Paint()
        ..color = gridColor
        ..strokeWidth = 1,
    );
    final maxAbs = values.map((value) => value.abs()).reduce(math.max);
    final safeMax = maxAbs == 0 ? 1.0 : maxAbs;
    final slot = size.width / values.length;
    for (var i = 0; i < values.length; i++) {
      final value = values[i];
      final height = value.abs() / safeMax * (size.height * .42);
      final rect = Rect.fromLTWH(
        i * slot + slot * .12,
        value >= 0 ? middle - height : middle,
        math.max(1.0, slot * .76).toDouble(),
        height,
      );
      canvas.drawRect(
        rect,
        Paint()
          ..color = value >= 0 ? Colors.green.shade700 : Colors.red.shade700,
      );
      if (selectedIndex == i) {
        canvas.drawRect(
          rect.inflate(2),
          Paint()
            ..color = Colors.green.withValues(alpha: .28)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MovementChartPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.gridColor != gridColor ||
      oldDelegate.selectedIndex != selectedIndex;
}

const List<Color> _comparisonSeriesColors = [
  Color(0xFF2878B5), // Blue
  Color(0xFFF39C35), // Orange
  Color(0xFF9254C8), // Purple
  Color(0xFF16A6A1), // Teal
  Color(0xFF8A6D3B), // Brown
];

class _ComparisonLegend extends StatelessWidget {
  const _ComparisonLegend({required this.series, this.keys});
  final Map<String, List<HistoricalPricePoint>> series;
  final List<String>? keys;
  @override
  Widget build(BuildContext context) {
    final names = keys ?? const ['Gold 24K', 'Silver'];
    return Wrap(
      spacing: 14,
      children: [
        for (var i = 0; i < names.length; i++)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color:
                      _comparisonSeriesColors[i %
                          _comparisonSeriesColors.length],
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                '${names[i]} (${series[names[i]]?.length ?? 0})',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
      ],
    );
  }
}

class _ComparisonChartPainter extends CustomPainter {
  const _ComparisonChartPainter({
    required this.series,
    required this.gridColor,
    this.selectedIndex,
  });
  final Map<String, List<double>> series;
  final Color gridColor;
  final int? selectedIndex;
  @override
  void paint(Canvas canvas, Size size) {
    const pad = 12.0;
    final rect = Rect.fromLTRB(pad, pad, size.width - pad, size.height - pad);
    for (var i = 0; i <= 3; i++) {
      final y = rect.top + rect.height * i / 3;
      canvas.drawLine(
        Offset(rect.left, y),
        Offset(rect.right, y),
        Paint()..color = gridColor,
      );
    }
    final allValues = series.values.expand((values) => values).toList();
    if (allValues.isEmpty) return;
    final minValue = math.min(100.0, allValues.reduce(math.min)).toDouble();
    final maxValue = math.max(100.0, allValues.reduce(math.max)).toDouble();
    final span = maxValue == minValue ? 1.0 : (maxValue - minValue).toDouble();
    var seriesIndex = 0;
    for (final entry in series.entries) {
      final values = entry.value;
      final lineColor =
          _comparisonSeriesColors[seriesIndex % _comparisonSeriesColors.length];
      seriesIndex++;
      if (values.length < 2) continue;
      Offset at(int i) => Offset(
        rect.left + rect.width * i / (values.length - 1),
        rect.bottom - (values[i] - minValue) / span * rect.height,
      );
      for (var i = 1; i < values.length; i++) {
        final a = at(i - 1);
        final b = at(i);
        canvas.drawLine(
          a,
          b,
          Paint()
            ..color = lineColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..strokeCap = StrokeCap.round,
        );
      }
      if (selectedIndex != null && selectedIndex! < values.length) {
        final selected = at(selectedIndex!);
        canvas.drawLine(
          Offset(selected.dx, rect.top),
          Offset(selected.dx, rect.bottom),
          Paint()
            ..color = gridColor
            ..strokeWidth = 1.2,
        );
        canvas.drawCircle(selected, 4.5, Paint()..color = lineColor);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ComparisonChartPainter oldDelegate) =>
      oldDelegate.series != series ||
      oldDelegate.gridColor != gridColor ||
      oldDelegate.selectedIndex != selectedIndex;
}
