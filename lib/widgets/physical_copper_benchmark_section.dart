import 'dart:developer' as developer;

import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/services/copper_benchmark_service.dart';

class PhysicalCopperBenchmarkSection extends StatefulWidget {
  final VoidCallback? onUpdated;

  const PhysicalCopperBenchmarkSection({super.key, this.onUpdated});

  @override
  State<PhysicalCopperBenchmarkSection> createState() =>
      _PhysicalCopperBenchmarkSectionState();
}

class _PhysicalCopperBenchmarkSectionState
    extends State<PhysicalCopperBenchmarkSection> {
  static const String _assetName = 'Copper Cathode Benchmark';
  static const String _market = 'GLOBAL:LME';
  final CopperBenchmarkService _service = CopperBenchmarkService();

  Map<String, Object?>? _cached;
  List<Map<String, Object?>> _history = [];
  bool _loading = true;
  bool _refreshing = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    await _loadSaved();
    if (!mounted) return;
    final fetchedAt = DateTime.tryParse(
      _cached?['fetched_at'] as String? ?? '',
    );
    final shouldAutoFetch =
        _cached == null ||
        fetchedAt == null ||
        DateTime.now().difference(fetchedAt) >= const Duration(hours: 6);
    if (shouldAutoFetch) {
      await _refresh();
    }
  }

  @override
  void dispose() {
    _service.close();
    super.dispose();
  }

  Future<void> _loadSaved() async {
    try {
      final db = await AppDatabase.instance.database;
      final rows = await db.query(
        'investment_price_cache',
        where: 'asset_type = ? AND asset_name = ? AND market = ?',
        whereArgs: ['Copper', _assetName, _market],
        limit: 1,
      );
      final history = await db.query(
        'investment_price_history',
        where: 'asset_type = ? AND asset_name = ? AND market = ?',
        whereArgs: ['Copper', _assetName, _market],
        orderBy: 'as_of DESC',
        limit: 60,
      );
      if (!mounted) return;
      setState(() {
        _cached = rows.isEmpty ? null : rows.first;
        _history = history;
        _loading = false;
      });
    } catch (error, stackTrace) {
      developer.log(
        'Could not load saved copper benchmark.',
        name: 'MyMoney.MarketWatch',
        error: error,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      setState(() {
        _message = AppLocalizations.of(context).marketCopperBenchmarkLoadError;
        _loading = false;
      });
    }
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _refreshing = true;
      _message = null;
    });
    try {
      final series = await _service.fetchWithHistory();
      final quote = series.latest;
      final db = await AppDatabase.instance.database;
      const id = 'copper_lme_cash_inr_kg';

      String sourceText(CopperBenchmarkQuote q) =>
          '${q.sourceName}; '
          'Cash ${q.cashUsdPerTonne.toStringAsFixed(2)} USD/t'
          '${q.threeMonthUsdPerTonne == null ? '' : '; 3M ${q.threeMonthUsdPerTonne!.toStringAsFixed(2)} USD/t'}; '
          'USD/INR ${q.usdInr.toStringAsFixed(4)}; '
          'FX date ${q.fxDate.toIso8601String().substring(0, 10)}. '
          'Indicative benchmark only; India premium, GST and freight excluded.';

      String quoteStatus(CopperBenchmarkQuote value) =>
          DateTime.now().difference(value.lmeDate).inDays <= 7
          ? 'delayed'
          : 'stale';

      await db.transaction((txn) async {
        await txn.insert('investment_price_cache', {
          'id': id,
          'asset_type': 'Copper',
          'asset_name': _assetName,
          'symbol': 'INDICATIVE',
          'market': _market,
          'price': quote.inrPerKg,
          'currency': 'INR',
          'price_unit': 'kg',
          'source': sourceText(quote),
          'price_status': quoteStatus(quote),
          'as_of': quote.lmeDate.toIso8601String(),
          'fetched_at': quote.fetchedAt.toIso8601String(),
        }, conflictAlgorithm: ConflictAlgorithm.replace);

        for (final item in series.dailyQuotes) {
          final dayId =
              '${id}_${item.lmeDate.year}${item.lmeDate.month.toString().padLeft(2, '0')}${item.lmeDate.day.toString().padLeft(2, '0')}';
          await txn.insert('investment_price_history', {
            'id': dayId,
            'asset_type': 'Copper',
            'asset_name': _assetName,
            'symbol': 'INDICATIVE',
            'market': _market,
            'purity': null,
            'quote_side': 'INDICATIVE',
            'price': item.inrPerKg,
            'currency': 'INR',
            'price_unit': 'kg',
            'source': sourceText(item),
            'price_status': quoteStatus(item),
            'as_of': item.lmeDate.toIso8601String(),
            'fetched_at': item.fetchedAt.toIso8601String(),
            'granularity': 'daily',
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      });

      if (mounted) {
        setState(() {
          _message = l10n.marketCopperBenchmarkUpdated(
            series.dailyQuotes.length,
            _date(quote.lmeDate),
          );
        });
      }
      widget.onUpdated?.call();
    } catch (error, stackTrace) {
      developer.log(
        'Could not refresh the copper benchmark.',
        name: 'MyMoney.MarketWatch',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        setState(() => _message = l10n.marketCopperBenchmarkUnavailable);
      }
    } finally {
      if (mounted) {
        setState(() => _refreshing = false);
        await _loadSaved();
      }
    }
  }

  String _date(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';

  String _price(BuildContext context, Map<String, Object?>? row) {
    final l10n = AppLocalizations.of(context);
    final value = row?['price'];
    if (value is! num) return l10n.marketCopperNoSavedBenchmark;
    return '₹${value.toStringAsFixed(2)} / ${l10n.marketUnitKilogram}';
  }

  String _localizedSource(BuildContext context, String source) {
    final match = RegExp(
      r'Cash ([0-9.]+) USD/t(?:; 3M ([0-9.]+) USD/t)?; USD/INR ([0-9.]+); FX date (\d{4}-\d{2}-\d{2})',
    ).firstMatch(source);
    if (match == null) {
      return AppLocalizations.of(context).marketCopperBenchmarkDisclaimer;
    }
    final sourceName = source.split(';').first.trim();
    return AppLocalizations.of(context).marketCopperSourceDetails(
      sourceName,
      match.group(1)!,
      match.group(2) == null ? '' : '; 3M ${match.group(2)} USD/t',
      match.group(3)!,
      match.group(4)!,
    );
  }

  String _dateTime(DateTime value) =>
      '${_date(value)} ${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final source = _cached?['source'] as String?;
    final asOf = DateTime.tryParse(_cached?['as_of'] as String? ?? '');
    final fetchedAt = DateTime.tryParse(
      _cached?['fetched_at'] as String? ?? '',
    );

    return Card(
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
                    l10n.marketPhysicalCopperTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: l10n.marketRefreshCopperBenchmark,
                  onPressed: _loading || _refreshing ? null : _refresh,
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
              l10n.marketCopperGradeSourceLine,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            if (_loading)
              const LinearProgressIndicator(minHeight: 2)
            else
              Text(
                _price(context, _cached),
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            if (fetchedAt != null)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  children: [
                    Icon(
                      Icons.circle,
                      size: 7,
                      color: theme.colorScheme.tertiary,
                    ),
                    Text(
                      l10n.marketLastSavedPrice(_dateTime(fetchedAt)),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            if (asOf != null)
              Text(
                l10n.marketLmePublicationDate(_date(asOf)),
                style: theme.textTheme.bodySmall,
              ),
            if (source != null) ...[
              const SizedBox(height: 8),
              Text(
                _localizedSource(context, source),
                style: theme.textTheme.bodySmall,
              ),
            ],
            if (_message != null) ...[
              const SizedBox(height: 8),
              Text(
                _message!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: _message == l10n.marketCopperBenchmarkUnavailable
                      ? theme.colorScheme.error
                      : theme.colorScheme.primary,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              l10n.marketCopperBenchmarkDisclaimer,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(l10n.marketDailyBenchmarkHistory),
              subtitle: Text(l10n.marketSavedRecords(_history.length)),
              children: [
                if (_history.isEmpty)
                  ListTile(title: Text(l10n.marketCopperHistoryEmpty))
                else
                  ..._history.take(15).map((row) {
                    final date = DateTime.tryParse(
                      row['as_of'] as String? ?? '',
                    );
                    final price = row['price'] as num?;
                    return ListTile(
                      dense: true,
                      title: Text(
                        date == null ? l10n.marketUnknownDate : _date(date),
                      ),
                      trailing: Text(
                        price == null
                            ? '—'
                            : '₹${price.toStringAsFixed(2)}/${l10n.marketUnitKilogram}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    );
                  }),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
