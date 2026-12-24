import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/l10n/app_localizations.dart';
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
    'Iron Scrap',
    'Steel Scrap',
    'Iron / Steel Scrap',
    'Aluminium Scrap',
    'Brass Scrap',
    'Zinc Scrap',
    'Lead Scrap',
    'Nickel Scrap',
    'Stainless Steel Scrap',
  ];

  bool _scrapEnabled = true;
  String _city = 'Mumbai';
  bool _loading = true;
  bool _refreshing = false;
  String? _refreshMessage;
  final CopperScrapMarketService _marketService = CopperScrapMarketService();
  List<Map<String, Object?>> _cacheRows = [];
  List<Map<String, Object?>> _historyRows = [];

  String get _marketKey => 'INDIA:$_city';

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
      _scrapEnabled = prefs.getBool(_scrapEnabledKey) ?? true;
      _city = prefs.getString(_cityKey) ?? 'Mumbai';
      if (!_cities.contains(_city)) {
        _city = 'Mumbai';
      }
    });
    await _loadStoredRates();
    if (!mounted) return;
    final hasIronSteel = _cacheRows.any(
      (row) =>
          row['asset_name'] == 'Iron Scrap' ||
          row['asset_name'] == 'Steel Scrap',
    );
    final latestFetch = _cacheRows.isEmpty
        ? null
        : DateTime.tryParse(_cacheRows.first['fetched_at'] as String? ?? '');
    final needsRefresh =
        _cacheRows.isEmpty ||
        !hasIronSteel ||
        latestFetch == null ||
        DateTime.now().difference(latestFetch) >= const Duration(hours: 12);
    if (needsRefresh) {
      await _refreshPublicRates();
    }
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
    final l10n = AppLocalizations.of(context);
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
      _refreshMessage = quotes.isEmpty
          ? l10n.marketNoSupportedMetalQuotes
          : l10n.marketUpdatedMaterialRates(materialCount);
    } catch (_) {
      _refreshMessage = l10n.marketSourceUnavailableSavedQuotes;
    } finally {
      if (mounted) {
        setState(() => _refreshing = false);
        await _loadStoredRates();
      }
    }
  }

  Future<void> _setScrapEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_scrapEnabledKey, value);
    if (!mounted) return;
    setState(() => _scrapEnabled = value);
  }

  Future<void> _selectCity() async {
    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        final l10n = AppLocalizations.of(dialogContext);
        final controller = TextEditingController();
        var filtered = _cities;
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: Text(l10n.marketSelectMarketCity),
            content: SizedBox(
              width: 420,
              height: 460,
              child: Column(
                children: [
                  TextField(
                    controller: controller,
                    decoration: InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: l10n.marketSearchIndianCity,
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
                child: Text(l10n.cancel),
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

  String _priceText(BuildContext context, Map<String, Object?>? row) {
    final l10n = AppLocalizations.of(context);
    if (row == null || row['price'] is! num) return '—';
    final unit = switch ((row['price_unit'] as String? ?? 'kg').toLowerCase()) {
      'kg' || 'kilogram' => l10n.marketUnitKilogram,
      'gram' || 'g' => l10n.marketUnitGram,
      _ => row['price_unit'] as String? ?? 'kg',
    };
    final price = row['price'] as num;
    return '₹${price.toStringAsFixed(2)} / $unit';
  }

  String? _publishedRange(BuildContext context, Map<String, Object?>? row) {
    final l10n = AppLocalizations.of(context);
    final source = row?['source'] as String? ?? '';
    final match = RegExp(r'\[RANGE:([0-9.]+)-([0-9.]+)\]').firstMatch(source);
    if (match == null) return null;
    return l10n.marketPublishedRange(
      double.parse(match.group(1)!).toStringAsFixed(2),
      double.parse(match.group(2)!).toStringAsFixed(2),
    );
  }

  String _sourceLabel(BuildContext context, String? source) {
    final label = (source ?? '')
        .replaceAll(RegExp(r'\s*\[RANGE:[^\]]+\]'), '')
        .trim();
    if (label == 'National Recycling (published recycler buying rate)') {
      return AppLocalizations.of(context).marketNationalRecyclingSource;
    }
    return label;
  }

  String _localizedUnit(BuildContext context, String unit) {
    final l10n = AppLocalizations.of(context);
    return switch (unit.toLowerCase()) {
      'kg' || 'kilogram' => l10n.marketUnitKilogram,
      'gram' || 'g' => l10n.marketUnitGram,
      _ => unit,
    };
  }

  String _localizedMaterialName(BuildContext context, String name) {
    final l10n = AppLocalizations.of(context);
    return switch (name) {
      'Copper Scrap' => l10n.marketCopperScrap,
      'Iron Scrap' => l10n.marketIronScrap,
      'Steel Scrap' => l10n.marketSteelScrap,
      'Iron / Steel Scrap' => l10n.marketIronSteelScrap,
      'Aluminium Scrap' => l10n.marketAluminiumScrap,
      'Brass Scrap' => l10n.marketBrassScrap,
      'Zinc Scrap' => l10n.marketZincScrap,
      'Lead Scrap' => l10n.marketLeadScrap,
      'Nickel Scrap' => l10n.marketNickelScrap,
      'Stainless Steel Scrap' => l10n.marketStainlessSteelScrap,
      _ => name,
    };
  }

  /// The market watch uses one common published reference rate.
  /// A publisher's buying quote is not relabelled as two-sided BUY/SELL data.
  Widget _quoteValues({
    required BuildContext context,
    required String assetType,
    String? assetName,
    required String unit,
  }) {
    final rows = _rowsFor(assetType, assetName: assetName);
    final latest = rows.isEmpty ? null : rows.first;
    return _quoteValue(
      AppLocalizations.of(context)
          .marketRatePerUnit(_localizedUnit(context, unit)),
      _priceText(context, latest),
    );
  }

  String _freshness(BuildContext context, Map<String, Object?>? row) {
    final l10n = AppLocalizations.of(context);
    if (row == null) return l10n.marketNoVerifiedQuoteSaved;
    final status = row['price_status'] as String? ?? 'stale';
    final date = DateTime.tryParse(row['as_of'] as String? ?? '');
    final label = switch (status) {
      'fresh' => l10n.marketFresh,
      'delayed' => l10n.marketDelayed,
      _ => l10n.marketStale,
    };
    return date == null
        ? label
        : l10n.marketFreshnessWithDate(label, _dateTime(date));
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
              Text(
                _localizedMaterialName(context, title),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              _quoteValues(
                context: context,
                assetType: assetType,
                assetName: assetName,
                unit: unit,
              ),
              const SizedBox(height: 8),
              Text(
                _freshness(context, latest),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (source != null) ...[
                const SizedBox(height: 4),
                Text(
                  AppLocalizations.of(context)
                      .marketSourcePrefix(_sourceLabel(context, source)),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              if (_publishedRange(context, latest) != null) ...[
                const SizedBox(height: 4),
                Text(
                  _publishedRange(context, latest)!,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              if (assetName == 'Iron / Steel Scrap') ...[
                const SizedBox(height: 4),
                Text(
                  AppLocalizations.of(context).marketIronSteelRateDisclaimer,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              if (assetName == 'Stainless Steel Scrap' &&
                  source?.contains('India-wide stainless benchmark') ==
                      true) ...[
                const SizedBox(height: 4),
                Text(
                  AppLocalizations.of(context)
                      .marketStainlessBenchmarkDisclaimer,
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
    final theme = Theme.of(context);
    final freshnessText = latest == null
        ? AppLocalizations.of(context).marketNoQuote
        : _freshness(context, latest);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(
          alpha: 0.28,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _localizedMaterialName(context, title),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      freshnessText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          _quoteValues(
            context: context,
            assetType: assetType,
            assetName: assetName,
            unit: unit,
          ),
          if (source != null) ...[
            const SizedBox(height: 5),
            Text(
              AppLocalizations.of(context)
                  .marketSourcePrefix(_sourceLabel(context, source)),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall,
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
    final l10n = AppLocalizations.of(context);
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
                    l10n.marketScrapTitle,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: l10n.marketReloadSavedRates,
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
                  child: Text(l10n.marketSelectCity),
                ),
              ],
            ),
            if (_refreshMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Tooltip(
                  message: _refreshMessage!,
                  child: Text(
                    _refreshMessage!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ),
            const SizedBox(height: 8),
            if (_loading)
              const LinearProgressIndicator(minHeight: 2)
            else if (_scrapEnabled) ...[
              _compactPriceCard(
                title: l10n.marketCopperScrap,
                assetType: 'Scrap',
                assetName: 'Copper Scrap',
                unit: 'kg',
              ),
              const SizedBox(height: 8),
              LayoutBuilder(
                builder: (context, constraints) {
                  final stackVertically = constraints.maxWidth < 430;
                  final ironCard = _compactPriceCard(
                    title: l10n.marketIronScrap,
                    assetType: 'Scrap',
                    assetName: 'Iron Scrap',
                    unit: 'kg',
                  );
                  final steelCard = _compactPriceCard(
                    title: l10n.marketSteelScrap,
                    assetType: 'Scrap',
                    assetName: 'Steel Scrap',
                    unit: 'kg',
                  );
                  if (stackVertically) {
                    return Column(
                      children: [
                        ironCard,
                        const SizedBox(height: 8),
                        steelCard,
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: ironCard),
                      const SizedBox(width: 8),
                      Expanded(child: steelCard),
                    ],
                  );
                },
              ),
            ],
            const SizedBox(height: 8),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 8),
              visualDensity: VisualDensity.compact,
              title: Text(
                l10n.marketMoreScrapCategoriesHistory,
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(l10n.marketScrapCategoriesSubtitle),
              children: [
                _toggleRow(
                  title: l10n.marketScrapRates,
                  subtitle: l10n.marketScrapRatesSubtitle,
                  value: _scrapEnabled,
                  onChanged: _setScrapEnabled,
                ),
                if (_scrapEnabled)
                  ..._scrapCategories.map(
                    (category) => ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: const EdgeInsets.only(bottom: 8),
                      title: Text(_localizedMaterialName(context, category)),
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
                    title: Text(l10n.marketSavedHistory),
                    children: _historyRows.take(12).map((row) {
                      final date = DateTime.tryParse(
                        row['as_of'] as String? ?? '',
                      );
                      final price = row['price'];
                      final name =
                          row['asset_name'] as String? ??
                          row['asset_type'] as String? ??
                          l10n.tabMarketWatch;
                      final unit = _localizedUnit(
                        context,
                        row['price_unit'] as String? ?? 'kg',
                      );
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(_localizedMaterialName(context, name)),
                        subtitle: Text(
                          '${date == null ? l10n.marketUnknownDate : _dateTime(date)} • ${_sourceLabel(context, row['source'] as String? ?? l10n.marketUnknownSource)}',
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
                      l10n.marketNoScrapQuoteDisclaimer,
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
