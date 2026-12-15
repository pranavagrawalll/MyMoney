import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/services/copper_benchmark_service.dart';

class PhysicalCopperBenchmarkSection extends StatefulWidget {
  const PhysicalCopperBenchmarkSection({super.key});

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
    _loadSaved();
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
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _message = 'Could not load saved copper benchmark: $error';
        _loading = false;
      });
    }
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() {
      _refreshing = true;
      _message = null;
    });
    try {
      final quote = await _service.fetch();
      final db = await AppDatabase.instance.database;
      final id = 'copper_lme_cash_inr_kg';
      final source =
          'LME Official Prices (day-delayed) + ExchangeRate.fun USD/INR; '
          'Bid ${quote.cashBidUsdPerTonne.toStringAsFixed(2)} USD/t; '
          'Ask ${quote.cashAskUsdPerTonne.toStringAsFixed(2)} USD/t; '
          'USD/INR ${quote.usdInr.toStringAsFixed(4)}; '
          'FX date ${quote.fxDate.toIso8601String().substring(0, 10)}. '
          'Indicative benchmark only; India premium, GST and freight excluded.';
      final asOf = quote.lmeDate.toIso8601String();
      final fetchedAt = quote.fetchedAt.toIso8601String();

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
          'source': source,
          'price_status': 'delayed',
          'as_of': asOf,
          'fetched_at': fetchedAt,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
        await txn.insert('investment_price_history', {
          'id':
              '${id}_${quote.lmeDate.year}${quote.lmeDate.month.toString().padLeft(2, '0')}${quote.lmeDate.day.toString().padLeft(2, '0')}',
          'asset_type': 'Copper',
          'asset_name': _assetName,
          'symbol': 'INDICATIVE',
          'market': _market,
          'purity': null,
          'quote_side': 'INDICATIVE',
          'price': quote.inrPerKg,
          'currency': 'INR',
          'price_unit': 'kg',
          'source': source,
          'price_status': 'delayed',
          'as_of': asOf,
          'fetched_at': fetchedAt,
          'granularity': 'daily',
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      });

      if (mounted) {
        setState(() {
          _message = 'Benchmark updated. LME date: ${_date(quote.lmeDate)}';
        });
      }
    } catch (error) {
      if (mounted) setState(() => _message = 'Refresh failed: $error');
    } finally {
      if (mounted) {
        setState(() => _refreshing = false);
        await _loadSaved();
      }
    }
  }

  String _date(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';

  String _price(Map<String, Object?>? row) {
    final value = row?['price'];
    if (value is! num) return '—';
    return '₹${value.toStringAsFixed(2)} / kg';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final source = _cached?['source'] as String?;
    final asOf = DateTime.tryParse(_cached?['as_of'] as String? ?? '');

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
                    'Physical Copper — LME Cathode Benchmark',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh copper benchmark',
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
              'Grade-A Copper cash • Indicative INR/kg • day-delayed',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            if (_loading)
              const LinearProgressIndicator(minHeight: 2)
            else
              Text(
                _price(_cached),
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            if (asOf != null)
              Text(
                'LME publication date: ${_date(asOf)}',
                style: theme.textTheme.bodySmall,
              ),
            if (source != null) ...[
              const SizedBox(height: 8),
              Text(source, style: theme.textTheme.bodySmall),
            ],
            if (_message != null) ...[
              const SizedBox(height: 8),
              Text(
                _message!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: _message!.startsWith('Refresh failed')
                      ? theme.colorScheme.error
                      : theme.colorScheme.primary,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              'This is a global LME cash benchmark converted using a separately dated USD/INR reference rate. It is not an Indian supplier quote. India premium, GST, freight, brand and physical delivery costs are excluded.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('Daily benchmark history'),
              subtitle: Text('${_history.length} saved records'),
              children: [
                if (_history.isEmpty)
                  const ListTile(
                    title: Text(
                      'No history yet. Refresh to save the first record.',
                    ),
                  )
                else
                  ..._history.map((row) {
                    final date = DateTime.tryParse(
                      row['as_of'] as String? ?? '',
                    );
                    final price = row['price'] as num?;
                    return ListTile(
                      dense: true,
                      title: Text(date == null ? 'Unknown date' : _date(date)),
                      trailing: Text(
                        price == null ? '—' : '₹${price.toStringAsFixed(2)}/kg',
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
