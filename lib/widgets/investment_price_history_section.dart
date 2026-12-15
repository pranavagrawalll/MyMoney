import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:mymoney/services/investment_historical_price_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Historical analysis for India gold and silver benchmark prices.
/// Uses only the API exposed by InvestmentHistoricalPriceService.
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

  String _asset = 'Gold';
  String _purity = '24K';
  String? _selectedStockSymbol;
  List<String> _customStocks = [];
  static const _stockPrefsKey = 'mymoney_market_watch_custom_stocks';
  String _range = '90D';
  bool _loading = true;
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

  DateTime? get _fromDate {
    final now = DateTime.now();
    switch (_range) {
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
    final from = _fromDate;
    if (from == null) return _allPoints;
    return _allPoints.where((point) => !point.date.isBefore(from)).toList();
  }

  bool _refreshing = false;
  int _loadGeneration = 0;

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

  Future<void> _load({bool force = false}) async {
    final generation = ++_loadGeneration;
    final selectedAsset = _asset;
    final selectedPurity = selectedAsset == 'Silver' ? '999' : _purity;
    final from = _fromDate;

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

    // Paint locally saved history immediately; never wait for network calls.
    try {
      final cached = await Future.wait([
        selectedAsset == 'Stocks' && _selectedStockSymbol != null
            ? _service.readStoredStockSeries(
                symbol: _selectedStockSymbol!,
                from: from,
              )
            : _service.readStoredSeries(
                assetType: selectedAsset,
                purity: selectedPurity,
                from: from,
              ),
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

    // Refresh only the selected series. Comparison charts use their saved
    // SQLite history; fetching every comparison source on every screen load
    // caused long-running spinners and unnecessary API traffic.
    final fetchErrors = <String>[];
    try {
      if (selectedAsset == 'Stocks' && _selectedStockSymbol != null) {
        await _service.loadStockSeries(
          symbol: _selectedStockSymbol!,
          range: _range,
          forceRefresh: force,
        );
      } else {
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
        selectedAsset == 'Stocks' && _selectedStockSymbol != null
            ? _service.readStoredStockSeries(
                symbol: _selectedStockSymbol!,
                from: from,
              )
            : _service.readStoredSeries(
                assetType: selectedAsset,
                purity: selectedPurity,
                from: from,
              ),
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
    if (mounted) _load();
  }

  Future<void> _loadCustomStocks() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_stockPrefsKey) ?? [];
    if (!mounted) return;
    setState(() {
      _customStocks = saved;
      _selectedStockSymbol ??= saved.isNotEmpty ? saved.first : null;
    });
  }

  Future<void> _addCustomStock() async {
    final controller = TextEditingController();
    final symbol = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add custom stock'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(
            labelText: 'Stock ticker',
            hintText: 'e.g. RELIANCE or TCS',
            helperText: 'Indian NSE symbols are automatically given .NS',
          ),
          onSubmitted: (value) => Navigator.pop(dialogContext, value),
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
      ),
    );
    controller.dispose();
    if (symbol == null || symbol.trim().isEmpty || !mounted) return;

    try {
      final ticker = _service.normalizeIndianTicker(symbol);
      if (_customStocks.contains(ticker)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$ticker is already in your watchlist.')),
        );
        return;
      }
      final updated = [..._customStocks, ticker];
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_stockPrefsKey, updated);
      if (!mounted) return;
      setState(() {
        _customStocks = updated;
        _selectedStockSymbol = ticker;
        _asset = 'Stocks';
      });
      _load();
    } catch (error) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Invalid stock symbol: $error')));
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
      return 'Historical data provider is temporarily returning a server error (HTTP 500). Showing saved data; try refresh later.';
    }
    if (error.contains('HTTP 503')) {
      return 'Historical data provider is temporarily unavailable. Showing saved data; try again later.';
    }
    return 'Could not refresh the provider. Showing saved data where available. $error';
  }

  String _date(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final points = _points;
    final prices = points.map((point) => point.price).toList();
    final low = prices.isEmpty ? 0.0 : prices.reduce(math.min);
    final high = prices.isEmpty ? 0.0 : prices.reduce(math.max);
    final average = prices.isEmpty
        ? 0.0
        : prices.reduce((a, b) => a + b) / prices.length;
    final change = prices.length < 2 || prices.first == 0
        ? null
        : ((prices.last - prices.first) / prices.first) * 100;
    final selected = _selectedIndex != null && _selectedIndex! < points.length
        ? points[_selectedIndex!]
        : (points.isEmpty ? null : points.last);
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
    final comparisonKeys = <String>['Gold 24K', 'Silver', ?selectedStockKey];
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
                    'Historical Market Analysis',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh historical data',
                  onPressed: (_loading || _refreshing)
                      ? null
                      : () => _load(force: true),
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            Text(
              _asset == 'Stocks'
                  ? 'Daily historical closing prices • ${_selectedStockSymbol ?? 'Select a stock'} • Provider data may be delayed'
                  : 'TrackLivePrice • IBJA daily benchmark • INR per gram',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 14,
              runSpacing: 8,
              children: [
                DropdownButton<String>(
                  value: _asset,
                  items: const [
                    DropdownMenuItem(value: 'Gold', child: Text('Gold')),
                    DropdownMenuItem(value: 'Silver', child: Text('Silver')),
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
                    value: _selectedStockSymbol,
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
                            : 'Historical feed unavailable and no saved records were found. $_fetchError'),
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
              Text('Price trend', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              SizedBox(
                height: 220,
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
                          painter: _LineChartPainter(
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
                    '${_date(selected.date)}  •  ₹${selected.price.toStringAsFixed(2)} / gram',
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
                'Daily percentage movement',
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
                    '${_date(selectedMove.date)}  •  ${selectedMove.change >= 0 ? '+' : ''}${selectedMove.change.toStringAsFixed(2)}%  •  Average ${averageDailyMove! >= 0 ? '+' : ''}${averageDailyMove.toStringAsFixed(2)}%  •  Best ${bestDailyMove! >= 0 ? '+' : ''}${bestDailyMove.toStringAsFixed(2)}%  •  Worst ${worstDailyMove!.toStringAsFixed(2)}%',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                )
              else
                Text(
                  'Not enough price records to calculate daily movement.',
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
                  'Selected price band: ${_selectedHistogramIndex == null || _selectedHistogramIndex! >= histogram.length ? 'Tap or hover over a bar' : 'Band ${_selectedHistogramIndex! + 1} • ${histogram[_selectedHistogramIndex!].toInt()} trading days'} • ${_points.length} total records',
                  style: theme.textTheme.bodySmall,
                ),
              const Divider(height: 28),
              Text(
                _asset == 'Stocks'
                    ? 'Stock vs Gold/Silver performance (indexed to 100)'
                    : 'Gold vs Silver performance (indexed to 100)',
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
                itemCount: points.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final point = points[points.length - 1 - index];
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(_date(point.date)),
                    subtitle: Text(point.source),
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
      // Each comparison series keeps its own distinct identity colour.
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
