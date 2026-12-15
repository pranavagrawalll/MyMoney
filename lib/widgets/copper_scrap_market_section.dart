import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/services/copper_scrap_market_service.dart';

/// Location-aware Copper and Scrap market panel.
///
/// Rates are read only from verified records already stored in the shared
/// market cache/history tables. This widget intentionally does not invent
/// quotes or convert MCX futures into physical-market prices.
class CopperScrapMarketSection extends StatefulWidget {
  const CopperScrapMarketSection({super.key});

  @override
  State<CopperScrapMarketSection> createState() =>
      _CopperScrapMarketSectionState();
}

class _CopperScrapMarketSectionState extends State<CopperScrapMarketSection> {
  static const _copperEnabledKey = 'market_watch_copper_enabled';
  static const _scrapEnabledKey = 'market_watch_scrap_enabled';
  static const _cityKey = 'market_watch_copper_scrap_city';

  // Only areas explicitly listed by National Recycling's public coverage page.
  // These are localities in its Mumbai/Thane/Navi Mumbai service region.
  static const _cities = <String>[
    'Mumbai',
    'Dahisar',
    'Borivali',
    'Kandivali',
    'Malad',
    'Goregaon',
    'Jogeshwari',
    'Andheri East',
    'Andheri West',
    'Bandra',
    'Mira-Bhayandar',
    'Vile Parle',
    'Santacruz',
    'BKC',
    'Dadar',
    'Wadala',
    'Sion',
    'Kurla',
    'Ghatkopar',
    'Vikhroli',
    'Powai',
    'Bhandup',
    'Mulund',
    'Chembur',
    'Thane',
    'Bhiwandi',
    'Kalyan-Dombivli',
    'Navi Mumbai',
    'Taloja MIDC',
    'Vashi',
    'Airoli',
    'Mahape',
    'Vasai-Virar',
    'Nariman Point & Fort',
    'Lower Parel',
    'Worli',
  ];

  static const _scrapCategories = <String>[
    'Copper Scrap',
    'Aluminium Scrap',
    'Brass Scrap',
    'Iron / Steel Scrap',
    'Stainless Steel Scrap',
  ];

  bool _copperEnabled = true;
  bool _scrapEnabled = true;
  String _city = 'Mumbai';
  bool _loading = true;
  bool _refreshing = false;
  String? _refreshMessage;
  final CopperScrapMarketService _marketService = CopperScrapMarketService();
  List<Map<String, Object?>> _cacheRows = [];
  List<Map<String, Object?>> _historyRows = [];

  String get _marketKey =>
      _city == 'All India' ? 'INDIA:All India' : 'INDIA:$_city';

  @override
  void initState() {
    super.initState();
    _loadSettingsAndRates();
  }

  @override
  void dispose() {
    _marketService.close();
    super.dispose();
  }

  Future<void> _loadSettingsAndRates() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _copperEnabled = prefs.getBool(_copperEnabledKey) ?? true;
      _scrapEnabled = prefs.getBool(_scrapEnabledKey) ?? true;
      _city = prefs.getString(_cityKey) ?? 'Mumbai';
      if (_city != 'All India' && !_cities.contains(_city)) {
        _city = 'Mumbai';
      }
    });
    await _loadStoredRates();
  }

  Future<void> _loadStoredRates() async {
    setState(() => _loading = true);
    try {
      final db = await AppDatabase.instance.database;
      final cache = await db.query(
        'investment_price_cache',
        where: 'market = ? AND asset_type IN (?, ?)',
        whereArgs: [_marketKey, 'Copper', 'Scrap'],
        orderBy: 'asset_type ASC, asset_name ASC, symbol ASC',
      );
      final history = await db.query(
        'investment_price_history',
        where: 'market = ? AND asset_type IN (?, ?)',
        whereArgs: [_marketKey, 'Copper', 'Scrap'],
        orderBy: 'as_of DESC',
        limit: 30,
      );
      if (!mounted) return;
      setState(() {
        _cacheRows = cache;
        _historyRows = history;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cacheRows = [];
        _historyRows = [];
        _loading = false;
      });
    }
  }

  Future<void> _refreshPublicRates() async {
    if (_refreshing) return;
    setState(() {
      _refreshing = true;
      _refreshMessage = null;
    });
    try {
      final quotes = await _marketService.fetchNationalRecyclingRates();
      final db = await AppDatabase.instance.database;
      final now = DateTime.now().toIso8601String();
      await db.transaction((txn) async {
        for (final quote in quotes) {
          // This source publishes its own scrap BUYING quote. From the user's
          // perspective this is a SELL-to-recycler reference, not a BUY quote.
          final cacheId = 'scrap_${quote.material}_${quote.area}'.replaceAll(
            RegExp(r'[^a-zA-Z0-9_]'),
            '_',
          );
          final market = 'INDIA:${quote.area}';
          await txn.insert('investment_price_cache', {
            'id': cacheId,
            'asset_type': 'Scrap',
            'asset_name': quote.material,
            'symbol': 'SELL',
            'market': market,
            'price': quote.pricePerKg,
            'currency': 'INR',
            'price_unit': 'kg',
            'source': quote.sourceWithRange,
            'price_status': quote.isStale ? 'stale' : 'fresh',
            'as_of': quote.publishedAt.toIso8601String(),
            'fetched_at': now,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
          await txn.insert('investment_price_history', {
            'id': '${cacheId}_${now.replaceAll(RegExp(r'[^0-9]'), '')}',
            'asset_type': 'Scrap',
            'asset_name': quote.material,
            'symbol': 'SELL',
            'market': market,
            'purity': null,
            'quote_side': 'SELL',
            'price': quote.pricePerKg,
            'currency': 'INR',
            'price_unit': 'kg',
            'source': quote.sourceWithRange,
            'price_status': quote.isStale ? 'stale' : 'fresh',
            'as_of': quote.publishedAt.toIso8601String(),
            'fetched_at': now,
            'granularity': 'daily',
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
        }
      });
      final materialCount = quotes
          .map((quote) => quote.material)
          .toSet()
          .length;
      final areaCount = quotes.map((quote) => quote.area).toSet().length;
      _refreshMessage = quotes.isEmpty
          ? 'Source returned no supported metal quotes.'
          : 'Updated $materialCount material rates across $areaCount verified service areas. These are recycler buying rates (your SELL reference).';
    } catch (error) {
      _refreshMessage = 'Refresh failed: $error';
    } finally {
      if (mounted) {
        setState(() => _refreshing = false);
        await _loadStoredRates();
      }
    }
  }

  Future<void> _setEnabled({required bool copper, required bool value}) async {
    final prefs = await SharedPreferences.getInstance();
    if (copper) {
      await prefs.setBool(_copperEnabledKey, value);
    } else {
      await prefs.setBool(_scrapEnabledKey, value);
    }
    if (!mounted) return;
    setState(() {
      if (copper) {
        _copperEnabled = value;
      } else {
        _scrapEnabled = value;
      }
    });
  }

  Future<void> _selectCity() async {
    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        final controller = TextEditingController();
        var filtered = _cities;
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Select market city'),
            content: SizedBox(
              width: 420,
              height: 460,
              child: Column(
                children: [
                  TextField(
                    controller: controller,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search Indian city',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) {
                      setDialogState(() {
                        filtered = _cities
                            .where(
                              (city) => city.toLowerCase().contains(
                                value.trim().toLowerCase(),
                              ),
                            )
                            .toList();
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView(
                      children: [
                        ...filtered.map(
                          (city) => ListTile(
                            title: Text(city),
                            onTap: () => Navigator.of(dialogContext).pop(city),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
            ],
          ),
        );
      },
    );
    if (selected == null || !mounted) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cityKey, selected);
    setState(() => _city = selected);
    await _loadStoredRates();
  }

  List<Map<String, Object?>> _rowsFor(String assetType, {String? assetName}) {
    final rows = _cacheRows.where((row) {
      if ((row['asset_type'] as String?) != assetType) return false;
      if (assetName != null &&
          (row['asset_name'] as String?)?.toLowerCase() !=
              assetName.toLowerCase()) {
        return false;
      }
      return true;
    }).toList();

    // Prefer the newest saved quote rather than relying on SQLite's
    // alphabetical ordering of material/symbol columns.
    rows.sort((a, b) {
      final aDate =
          DateTime.tryParse(a['fetched_at'] as String? ?? '') ??
          DateTime.tryParse(a['as_of'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final bDate =
          DateTime.tryParse(b['fetched_at'] as String? ?? '') ??
          DateTime.tryParse(b['as_of'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);
      return bDate.compareTo(aDate);
    });
    return rows;
  }

  Map<String, Object?>? _rowForSide(
    String assetType,
    String side, {
    String? name,
  }) {
    for (final row in _rowsFor(assetType, assetName: name)) {
      if ((row['symbol'] as String?)?.toUpperCase() == side) return row;
    }
    return null;
  }

  String _priceText(Map<String, Object?>? row) {
    if (row == null || row['price'] is! num) return '—';
    final unit = row['price_unit'] as String? ?? 'kg';
    final price = row['price'] as num;
    return '₹${price.toStringAsFixed(2)} / $unit';
  }

  String? _publishedRange(Map<String, Object?>? row) {
    final source = row?['source'] as String? ?? '';
    final match = RegExp(r'\[RANGE:([0-9.]+)-([0-9.]+)\]').firstMatch(source);
    if (match == null) return null;
    return 'Published range: ₹${double.parse(match.group(1)!).toStringAsFixed(2)}–₹${double.parse(match.group(2)!).toStringAsFixed(2)} / kg';
  }

  String _sourceLabel(String? source) =>
      (source ?? '').replaceAll(RegExp(r'\s*\[RANGE:[^\]]+\]'), '').trim();

  /// The market watch uses one common published reference rate.
  /// A publisher's buying quote is not relabelled as two-sided BUY/SELL data.
  Widget _quoteValues({
    required String assetType,
    String? assetName,
    required String unit,
  }) {
    final rows = _rowsFor(assetType, assetName: assetName);
    final latest = rows.isEmpty ? null : rows.first;
    return _quoteValue('Rate / $unit', _priceText(latest));
  }

  String _freshness(Map<String, Object?>? row) {
    if (row == null) return 'No verified quote saved';
    final status = row['price_status'] as String? ?? 'stale';
    final date = DateTime.tryParse(row['as_of'] as String? ?? '');
    final label = switch (status) {
      'fresh' => 'Fresh',
      'delayed' => 'Delayed',
      _ => 'Stale',
    };
    return date == null ? label : '$label • ${_dateTime(date)}';
  }

  String _dateTime(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  Widget _marketQuoteCard({
    required String title,
    required String assetType,
    String? assetName,
    required String unit,
  }) {
    final rows = _rowsFor(assetType, assetName: assetName);
    final latest = rows.isEmpty ? null : rows.first;
    final source = latest?['source'] as String?;
    return SizedBox(
      width: double.infinity,
      child: Card(
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              _quoteValues(
                assetType: assetType,
                assetName: assetName,
                unit: unit,
              ),
              const SizedBox(height: 8),
              Text(
                _freshness(latest),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (source != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Source: ${_sourceLabel(source)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              if (_publishedRange(latest) != null) ...[
                const SizedBox(height: 4),
                Text(
                  _publishedRange(latest)!,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              if (assetName == 'Iron / Steel Scrap') ...[
                const SizedBox(height: 4),
                Text(
                  'Displayed rate is the indicative midpoint. Final rate depends on grade, quantity and inspection.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _quoteValue(String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 3),
      Text(
        value,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    ],
  );

  Widget _compactPriceCard({
    required String title,
    required String assetType,
    String? assetName,
    required String unit,
  }) {
    final rows = _rowsFor(assetType, assetName: assetName);
    final latest = rows.isEmpty ? null : rows.first;
    final source = latest?['source'] as String?;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest
            .withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                latest == null ? 'No quote' : _freshness(latest),
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
          const SizedBox(height: 9),
          _quoteValues(assetType: assetType, assetName: assetName, unit: unit),
          if (source != null) ...[
            const SizedBox(height: 5),
            Text(
              'Source: ${_sourceLabel(source)}',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ],
      ),
    );
  }

  Widget _toggleRow({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        Switch(value: value, onChanged: onChanged),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final noQuotes = _cacheRows.isEmpty;
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Copper & Scrap Market',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Reload saved rates',
                  visualDensity: VisualDensity.compact,
                  onPressed: (_loading || _refreshing)
                      ? null
                      : _refreshPublicRates,
                  icon: _refreshing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh),
                ),
              ],
            ),
            Row(
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: 17,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    _city,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                TextButton(
                  onPressed: _selectCity,
                  child: const Text('Select city'),
                ),
              ],
            ),
            if (_refreshMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(_refreshMessage!, style: theme.textTheme.bodySmall),
              ),
            const SizedBox(height: 8),
            if (_loading)
              const LinearProgressIndicator(minHeight: 2)
            else ...[
              if (_scrapEnabled)
                _compactPriceCard(
                  title: 'Copper Scrap',
                  assetType: 'Scrap',
                  assetName: 'Copper Scrap',
                  unit: 'kg',
                ),
            ],
            const SizedBox(height: 8),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 8),
              visualDensity: VisualDensity.compact,
              title: const Text(
                'More market details',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Physical copper, scrap categories, source details and saved history',
              ),
              children: [
                _toggleRow(
                  title: 'Physical Copper (Cathode)',
                  subtitle:
                      'Refined copper • separate from copper scrap • INR/kg',
                  value: _copperEnabled,
                  onChanged: (value) => _setEnabled(copper: true, value: value),
                ),
                if (_copperEnabled)
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: const Text('Physical Copper / Cathode details'),
                    children: [
                      _marketQuoteCard(
                        title: 'Copper cathode / refined copper',
                        assetType: 'Copper',
                        unit: 'kg',
                      ),
                    ],
                  ),
                const Divider(height: 12),
                _toggleRow(
                  title: 'Scrap',
                  subtitle: 'Category and grade-wise rates • INR/kg',
                  value: _scrapEnabled,
                  onChanged: (value) =>
                      _setEnabled(copper: false, value: value),
                ),
                if (_scrapEnabled)
                  ..._scrapCategories.map(
                    (category) => ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: const EdgeInsets.only(bottom: 8),
                      title: Text(category),
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: SizedBox(
                            width: double.infinity,
                            child: _marketQuoteCard(
                              title: category,
                              assetType: 'Scrap',
                              assetName: category,
                              unit: 'kg',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (_historyRows.isNotEmpty)
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: const Text('Saved history'),
                    children: _historyRows.take(12).map((row) {
                      final date = DateTime.tryParse(
                        row['as_of'] as String? ?? '',
                      );
                      final price = row['price'];
                      final name =
                          row['asset_name'] as String? ??
                          row['asset_type'] as String? ??
                          'Market';
                      final unit = row['price_unit'] as String? ?? 'kg';
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(name),
                        subtitle: Text(
                          '${date == null ? 'Unknown date' : _dateTime(date)} • ${row['source'] ?? 'Unknown source'}',
                        ),
                        trailing: Text(
                          price is num
                              ? '₹${price.toStringAsFixed(2)}/$unit'
                              : '—',
                        ),
                      );
                    }).toList(),
                  ),
                if (noQuotes)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'No verified Copper/Scrap quote is saved for this service area. '
                      'Only published source rates are displayed; unsupported prices are not estimated.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
