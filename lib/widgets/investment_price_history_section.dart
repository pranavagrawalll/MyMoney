import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:mymoney/services/investment_historical_price_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Historical & intraday market analysis for Gold, Silver, Copper, ETFs and
/// custom stocks using Groww, TrackLivePrice/Dharun IBJA, and Westmetall LME.
class InvestmentPriceHistorySection extends StatefulWidget {
  const InvestmentPriceHistorySection({super.key});

  @override
  State<InvestmentPriceHistorySection> createState() =>
      _InvestmentPriceHistorySectionState();
}

class _InvestmentPriceHistorySectionState
    extends State<InvestmentPriceHistorySection> {
  final InvestmentHistoricalPriceService _service =
      InvestmentHistoricalPriceService();

  // Asset choices:
  // - 'Gold': IBJA INR/gram
  // - 'GoldETF': Groww NSE GOLDBEES live OHLCV
  // - 'Silver': IBJA INR/gram
  // - 'SilverETF': Groww NSE SILVERBEES live OHLCV
  // - 'Copper': Westmetall LME + Frankfurter INR/kg
  // - 'CopperStock': Groww NSE HINDCOPPER live OHLCV
  // - 'Stocks': Custom Groww NSE/BSE stocks
  String _asset = 'Gold';
  String _purity = '24K';
  String? _selectedStockSymbol;
  List<String> _customStocks = [];
  static const _stockPrefsKey = 'mymoney_market_watch_custom_stocks';
  String _range = '90D';
  String _chartType = 'Candles'; // 'Candles' or 'Line'
  bool _loading = true;
  bool _refreshing = false;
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

  bool get _isGrowwAsset =>
      _asset == 'Stocks' ||
      _asset == 'GoldETF' ||
      _asset == 'SilverETF' ||
      _asset == 'CopperStock';

  String? get _activeGrowwSymbol => switch (_asset) {
    'GoldETF' => 'GOLDBEES.NS',
    'SilverETF' => 'SILVERBEES.NS',
    'CopperStock' => 'HINDCOPPER.NS',
    'Stocks' => _selectedStockSymbol,
    _ => null,
  };

  String get _unitLabel => switch (_asset) {
    'Copper' => 'kg',
    'Gold' || 'Silver' => 'gram',
    _ => 'unit',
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
      // If market hasn't published today (weekend/holiday), show latest day.
      return [_allPoints.last];
    }
    return filtered;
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
      return _service.readStoredStockSeries(
        symbol: growwSym,
        from: _range == '1D' ? null : from,
        assetTypeLabel: _asset == 'Stocks' ? 'Stocks' : _asset,
        purityLabel: _asset == 'Stocks' ? 'CUSTOM' : 'GROWW',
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
      final cached = await Future.wait([
        _readCachedForActive(from),
        _readComparisonFromCache(from: from),
      ]);
      if (!mounted || generation != _loadGeneration) return;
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
    List<HistoricalPricePoint>? liveIntraday;
    try {
      if (_isGrowwAsset && growwSym != null) {
        final loaded = await _service.loadStockSeries(
          symbol: growwSym,
          range: _range,
          forceRefresh: force,
          assetTypeLabel: selectedAsset == 'Stocks' ? 'Stocks' : selectedAsset,
          purityLabel: selectedAsset == 'Stocks' ? 'CUSTOM' : 'GROWW',
        );
        if (_range == '1D') {
          liveIntraday = loaded;
        }
      } else if (selectedAsset == 'Copper') {
        await _service.loadCopperSeries(forceRefresh: force);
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

    if (!mounted || generation != _loadGeneration) return;
    try {
      final refreshed = await Future.wait([
        liveIntraday != null
            ? Future.value(liveIntraday)
            : _readCachedForActive(from),
        _readComparisonFromCache(from: from),
      ]);
      if (!mounted || generation != _loadGeneration) return;
      final rows = refreshed[0] as List<HistoricalPricePoint>;
      setState(() {
        _allPoints = rows;
        _comparisonSeries =
            refreshed[1] as Map<String, List<HistoricalPricePoint>>;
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

  @override
  void initState() {
    super.initState();
    _initializeChart();
  }

  Future<void> _initializeChart() async {
    await _loadCustomStocks();
    // Sync everyday Gold/Silver/Copper history in background so all dates stay populated.
    unawaited(_service.ensureDailyHistorySynced());
    if (mounted) await _load();
  }

  Future<void> _loadCustomStocks() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_stockPrefsKey) ?? [];
    if (!mounted) return;
    setState(() {
      _customStocks = saved;
      if (_selectedStockSymbol == null ||
          !saved.contains(_selectedStockSymbol)) {
        _selectedStockSymbol = saved.isNotEmpty ? saved.first : null;
      }
    });
  }

  Future<void> _addCustomStock() async {
    final controller = TextEditingController();
    var searchResults = <StockSearchResult>[];
    var searching = false;
    String? searchError;
    Timer? debounce;

    final selectedTicker = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          Future<void> runSearch(String query) async {
            final trimmed = query.trim();
            if (trimmed.length < 2) {
              setDialogState(() {
                searchResults = [];
                searching = false;
                searchError = null;
              });
              return;
            }
            setDialogState(() {
              searching = true;
              searchError = null;
            });
            try {
              final results = await _service.searchStocks(trimmed);
              if (!dialogContext.mounted) return;
              setDialogState(() {
                searchResults = results;
                searching = false;
              });
            } catch (error) {
              if (!dialogContext.mounted) return;
              setDialogState(() {
                searching = false;
                searchError = error.toString();
              });
            }
          }

          return AlertDialog(
            title: const Text('Add custom stock'),
            content: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: controller,
                    autofocus: true,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Stock name or symbol',
                      hintText: 'e.g. RELIANCE, TCS, Tata Motors',
                      helperText: 'Powered by Groww (NSE/BSE)',
                    ),
                    onChanged: (value) {
                      debounce?.cancel();
                      debounce = Timer(
                        const Duration(milliseconds: 350),
                        () => runSearch(value),
                      );
                    },
                    onSubmitted: (value) => Navigator.pop(dialogContext, value),
                  ),
                  if (searching)
                    const Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: LinearProgressIndicator(minHeight: 2),
                    ),
                  if (searchError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        searchError!,
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  if (searchResults.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(top: 8),
                      constraints: const BoxConstraints(maxHeight: 210),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: searchResults.length,
                        itemBuilder: (context, index) {
                          final item = searchResults[index];
                          return ListTile(
                            dense: true,
                            title: Text(item.title),
                            subtitle: Text('${item.exchange}: ${item.symbol}'),
                            trailing: const Icon(Icons.add_circle_outline),
                            onTap: () => Navigator.pop(
                              dialogContext,
                              item.normalizedTicker,
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, controller.text),
                child: const Text('Add stock'),
              ),
            ],
          );
        },
      ),
    );
    debounce?.cancel();
    controller.dispose();
    if (selectedTicker == null || selectedTicker.trim().isEmpty || !mounted) {
      return;
    }

    try {
      final ticker = await _service.resolveStockSymbol(selectedTicker);
      if (!mounted) return;
      if (_customStocks.contains(ticker)) {
        setState(() {
          _selectedStockSymbol = ticker;
          _asset = 'Stocks';
        });
        await _load(force: true);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$ticker is already in your watchlist.')),
          );
        }
        return;
      }

      // Verify Groww data works before adding to watchlist.
      await _service.loadStockSeries(
        symbol: ticker,
        range: _range,
        forceRefresh: true,
      );

      final updated = [..._customStocks, ticker];
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_stockPrefsKey, updated);
      if (!mounted) return;
      setState(() {
        _customStocks = updated;
        _selectedStockSymbol = ticker;
        _asset = 'Stocks';
      });
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not add stock: $error')),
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
    _load();
  }

  @override
  void dispose() {
    _loadGeneration++;
    _service.close();
    super.dispose();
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
      return 'Data provider is temporarily returning a server error (HTTP 500). Showing saved data; try refresh later.';
    }
    if (error.contains('HTTP 503')) {
      return 'Data provider is temporarily unavailable. Showing saved data; try again later.';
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
        'Groww live/historical OHLCV • ${_selectedStockSymbol ?? 'Select a stock'}',
      'GoldETF' => 'Groww NSE GOLDBEES ETF • Live 5m / Daily OHLCV • ₹/unit',
      'SilverETF' =>
        'Groww NSE SILVERBEES ETF • Live 5m / Daily OHLCV • ₹/unit',
      'Copper' => 'Westmetall LME Cash + Frankfurter USD/INR • ₹/kg',
      'CopperStock' =>
        'Groww NSE HINDCOPPER • Live 5m / Daily OHLCV • ₹/share',
      _ => 'TrackLivePrice + Dharun IBJA daily benchmark • ₹/gram',
    };
  }

  String _selectedPointSummary(HistoricalPricePoint p) {
    final when = _date(p.date, includeTime: p.isIntraday);
    if (p.hasOhlc) {
      return '$when  •  O ₹${p.open!.toStringAsFixed(2)}  '
          'H ₹${p.high!.toStringAsFixed(2)}  '
          'L ₹${p.low!.toStringAsFixed(2)}  '
          'C ₹${p.price.toStringAsFixed(2)}';
    }
    return '$when  •  ₹${p.price.toStringAsFixed(2)} / $_unitLabel';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final points = _points;
    final prices = points.map((point) => point.price).toList();
    final low = points.isEmpty
        ? 0.0
        : points.map((p) => p.low ?? p.price).reduce(math.min);
    final high = points.isEmpty
        ? 0.0
        : points.map((p) => p.high ?? p.price).reduce(math.max);
    final average = prices.isEmpty
        ? 0.0
        : prices.reduce((a, b) => a + b) / prices.length;
    final change = prices.length < 2 || prices.first == 0
        ? null
        : ((prices.last - prices.first) / prices.first) * 100;
    final selected = _selectedIndex != null && _selectedIndex! < points.length
        ? points[_selectedIndex!]
        : (points.isEmpty ? null : points.last);
    final hasAnyOhlc = points.any((p) => p.hasOhlc);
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
                    'Market Charts & Candles',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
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
                      value: 'GoldETF',
                      child: Text('Gold ETF • GOLDBEES (Live)'),
                    ),
                    DropdownMenuItem(
                      value: 'Silver',
                      child: Text('Silver (IBJA)'),
                    ),
                    DropdownMenuItem(
                      value: 'SilverETF',
                      child: Text('Silver ETF • SILVERBEES (Live)'),
                    ),
                    DropdownMenuItem(
                      value: 'Copper',
                      child: Text('Physical Copper (LME)'),
                    ),
                    DropdownMenuItem(
                      value: 'CopperStock',
                      child: Text('Copper • HINDCOPPER (Live)'),
                    ),
                    DropdownMenuItem(
                      value: 'Stocks',
                      child: Text('Custom stocks'),
                    ),
                  ],
                  onChanged: _loading
                      ? null
                      : (value) {
                          if (value == null) return;
                          setState(() => _asset = value);
                          _load(force: true);
                        },
                ),
                if (_asset == 'Stocks') ...[
                  DropdownButton<String>(
                    value:
                        _customStocks.contains(_selectedStockSymbol)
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
                    onChanged: _loading || _customStocks.isEmpty
                        ? null
                        : (value) {
                            if (value == null) return;
                            setState(() => _selectedStockSymbol = value);
                            _load();
                          },
                  ),
                  OutlinedButton.icon(
                    onPressed: _addCustomStock,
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
                    onChanged: _loading
                        ? null
                        : (value) {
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
                  onChanged: _loading
                      ? null
                      : (value) {
                          if (value == null) return;
                          setState(() => _range = value);
                          _load();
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
            if (_range == '1D' && !_isGrowwAsset) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '1D intraday 5-minute candles are available via Groww live feeds:',
                    style: theme.textTheme.bodySmall,
                  ),
                  ActionChip(
                    label: Text(
                      _asset == 'Gold'
                          ? 'Open GOLDBEES 1D Candles'
                          : _asset == 'Silver'
                          ? 'Open SILVERBEES 1D Candles'
                          : 'Open HINDCOPPER 1D Candles',
                    ),
                    onPressed: () {
                      setState(() {
                        _asset = _asset == 'Gold'
                            ? 'GoldETF'
                            : _asset == 'Silver'
                            ? 'SilverETF'
                            : 'CopperStock';
                        _chartType = 'Candles';
                      });
                      _load(force: true);
                    },
                  ),
                ],
              ),
            ],
            if (_asset == 'Stocks' && _customStocks.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Your custom stock watchlist is empty.'),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: _addCustomStock,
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
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    _chartType == 'Candles' ? 'Candlestick chart' : 'Price trend',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(width: 8),
                  if (_chartType == 'Candles' && !hasAnyOhlc)
                    Text(
                      '(Single daily close source — no intraday range)',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 230,
                width: double.infinity,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    int indexAt(Offset position) =>
                        points.length <= 1 || constraints.maxWidth <= 0
                        ? 0
                        : ((position.dx / constraints.maxWidth).clamp(
                                    0.0,
                                    1.0,
                                  ) *
                                  (points.length - 1))
                              .round();
                    return MouseRegion(
                      cursor: SystemMouseCursors.click,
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
                                  selectedIndex: _selectedIndex,
                                )
                              : _LineChartPainter(
                                  values: prices,
                                  average: average,
                                  gridColor: theme.dividerColor,
                                  selectedIndex: _selectedIndex,
                                ),
                          child: const SizedBox.expand(),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (selected != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    _selectedPointSummary(selected),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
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

class _CandlestickChartPainter extends CustomPainter {
  const _CandlestickChartPainter({
    required this.points,
    required this.gridColor,
    required this.selectedIndex,
  });

  final List<HistoricalPricePoint> points;
  final Color gridColor;
  final int? selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    const pad = 12.0;
    final rect = Rect.fromLTRB(pad, pad, size.width - pad, size.height - pad);

    double minVal = double.infinity;
    double maxVal = double.negativeInfinity;
    for (final p in points) {
      final lo = p.low ?? p.price;
      final hi = p.high ?? p.price;
      if (lo < minVal) minVal = lo;
      if (hi > maxVal) maxVal = hi;
      if (p.price < minVal) minVal = p.price;
      if (p.price > maxVal) maxVal = p.price;
    }
    final span = maxVal == minVal ? 1.0 : maxVal - minVal;

    for (var i = 0; i <= 3; i++) {
      final y = rect.top + rect.height * i / 3;
      canvas.drawLine(
        Offset(rect.left, y),
        Offset(rect.right, y),
        Paint()
          ..color = gridColor
          ..strokeWidth = 1,
      );
    }

    double yFor(double v) => rect.bottom - ((v - minVal) / span) * rect.height;

    final slot = rect.width / points.length;
    final bodyWidth = math.max(2.0, math.min(14.0, slot * 0.62));

    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final cx = rect.left + slot * i + slot / 2;
      final closeY = yFor(p.price);

      if (p.hasOhlc) {
        final open = p.open!;
        final high = p.high!;
        final low = p.low!;
        final bullish = p.price >= open;
        final color = bullish ? Colors.green.shade700 : Colors.red.shade700;

        // Wick
        canvas.drawLine(
          Offset(cx, yFor(high)),
          Offset(cx, yFor(low)),
          Paint()
            ..color = color
            ..strokeWidth = 1.4,
        );

        // Candle body
        final openY = yFor(open);
        final topY = math.min(openY, closeY);
        final botY = math.max(openY, closeY);
        final bodyHeight = math.max(2.0, botY - topY);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(cx - bodyWidth / 2, topY, bodyWidth, bodyHeight),
            const Radius.circular(1.5),
          ),
          Paint()..color = color,
        );
      } else {
        final prevPrice = i > 0 ? points[i - 1].price : p.price;
        final color =
            p.price >= prevPrice ? Colors.green.shade700 : Colors.red.shade700;
        canvas.drawCircle(Offset(cx, closeY), 3.0, Paint()..color = color);
      }

      if (selectedIndex == i) {
        canvas.drawLine(
          Offset(cx, rect.top),
          Offset(cx, rect.bottom),
          Paint()
            ..color = Colors.blueGrey.withValues(alpha: 0.75)
            ..strokeWidth = 1.2,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CandlestickChartPainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.gridColor != gridColor ||
      oldDelegate.selectedIndex != selectedIndex;
}

class _LineChartPainter extends CustomPainter {
  const _LineChartPainter({
    required this.values,
    required this.average,
    required this.gridColor,
    required this.selectedIndex,
  });
  final List<double> values;
  final double average;
  final Color gridColor;
  final int? selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    const pad = 12.0;
    final rect = Rect.fromLTRB(pad, pad, size.width - pad, size.height - pad);
    final minValue = values.reduce(math.min);
    final maxValue = values.reduce(math.max);
    final span = maxValue == minValue ? 1.0 : maxValue - minValue;
    for (var i = 0; i <= 3; i++) {
      final y = rect.top + rect.height * i / 3;
      canvas.drawLine(
        Offset(rect.left, y),
        Offset(rect.right, y),
        Paint()
          ..color = gridColor
          ..strokeWidth = 1,
      );
    }
    Offset pointAt(int index) => Offset(
      rect.left +
          (values.length == 1 ? 0 : rect.width * index / (values.length - 1)),
      rect.bottom - ((values[index] - minValue) / span) * rect.height,
    );
    final avgY = rect.bottom - ((average - minValue) / span) * rect.height;
    canvas.drawLine(
      Offset(rect.left, avgY),
      Offset(rect.right, avgY),
      Paint()
        ..color = Colors.blueGrey.withValues(alpha: .75)
        ..strokeWidth = 1.4
        ..style = PaintingStyle.stroke,
    );
    for (var i = 1; i < values.length; i++) {
      final a = pointAt(i - 1);
      final b = pointAt(i);
      final above = ((values[i - 1] + values[i]) / 2) >= average;
      canvas.drawLine(
        a,
        b,
        Paint()
          ..color = above ? Colors.green.shade700 : Colors.red.shade700
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.7
          ..strokeCap = StrokeCap.round,
      );
    }
    if (selectedIndex != null && selectedIndex! < values.length) {
      final point = pointAt(selectedIndex!);
      canvas.drawLine(
        Offset(point.dx, rect.top),
        Offset(point.dx, rect.bottom),
        Paint()
          ..color = Colors.blueGrey
          ..strokeWidth = 1,
      );
      canvas.drawCircle(point, 5, Paint()..color = Colors.green.shade700);
    }
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.average != average ||
      oldDelegate.gridColor != gridColor ||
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
