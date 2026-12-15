import 'package:material_ui/material_ui.dart';

import 'package:mymoney/models/investment_market_price.dart';
import 'package:mymoney/services/investment_price_refresh_manager.dart';
import 'package:mymoney/widgets/investment_price_history_section.dart';
import 'package:mymoney/widgets/copper_scrap_market_section.dart';
import 'package:mymoney/widgets/physical_copper_benchmark_section.dart';

class InvestmentMarketWatch extends StatefulWidget {
  const InvestmentMarketWatch({super.key});

  @override
  State<InvestmentMarketWatch> createState() => _InvestmentMarketWatchState();
}

class _InvestmentMarketWatchState extends State<InvestmentMarketWatch> {
  late final InvestmentPriceRefreshManager _manager;
  int _historyReloadKey = 0;
  DateTime? _observedLastUpdate;

  @override
  void initState() {
    super.initState();
    _manager = InvestmentPriceRefreshManager();
    _manager.addListener(_onChanged);
    _manager.start();
  }

  void _onChanged() {
    if (!mounted) return;
    final updated = _manager.lastUpdated;
    setState(() {
      if (updated != null && updated != _observedLastUpdate) {
        _observedLastUpdate = updated;
        _historyReloadKey++;
      }
    });
  }

  @override
  void dispose() {
    _manager.removeListener(_onChanged);
    _manager.dispose();
    super.dispose();
  }

  InvestmentMarketPrice? _find(String asset, String side) {
    for (final price in _manager.prices) {
      if (price.assetType.toLowerCase() == asset.toLowerCase() &&
          price.side.toUpperCase() == side.toUpperCase()) {
        return price;
      }
    }
    return null;
  }

  String _statusLabel(String? status) => switch (status) {
    'fresh' => 'Fresh quote',
    'delayed' => 'Delayed quote',
    'stale' => 'Stale quote',
    _ => 'Waiting for first update',
  };

  Color _statusColor(BuildContext context, String? status) {
    final scheme = Theme.of(context).colorScheme;
    return switch (status) {
      'fresh' => Colors.green.shade700,
      'delayed' => Colors.orange.shade800,
      'stale' => scheme.error,
      _ => scheme.onSurfaceVariant,
    };
  }

  String _formatDateTime(DateTime value) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
    final minute = value.minute.toString().padLeft(2, '0');
    final period = value.hour >= 12 ? 'PM' : 'AM';
    return '${value.day.toString().padLeft(2, '0')} ${months[value.month - 1]} ${value.year}, ${hour.toString().padLeft(2, '0')}:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final goldBuy = _find('Gold', 'BUY');
    final goldSell = _find('Gold', 'SELL');
    final silverBuy = _find('Silver', 'BUY');
    final silverSell = _find('Silver', 'SELL');
    final latest = _manager.lastUpdated;

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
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
                            'Market Watch',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Refresh prices',
                          onPressed: _manager.isRefreshing
                              ? null
                              : () => _manager.refresh(manual: true),
                          icon: _manager.isRefreshing
                              ? const SizedBox(
                                  width: 19,
                                  height: 19,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.refresh_rounded),
                        ),
                      ],
                    ),
                    Text(
                      'Indian gold & silver • Indicative tradeable rates',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _metalRow(context, 'Gold', goldBuy, goldSell),
                    const Divider(height: 18),
                    _metalRow(context, 'Silver', silverBuy, silverSell),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          'Auto refresh',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        DropdownButton<MarketRefreshInterval>(
                          value: _manager.interval,
                          underline: const SizedBox.shrink(),
                          isDense: true,
                          items: MarketRefreshInterval.values
                              .map(
                                (item) => DropdownMenuItem(
                                  value: item,
                                  child: Text(item.label),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null) _manager.setInterval(value);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _manager.refreshAvailability,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    Text(
                      latest == null
                          ? 'Last updated: Not yet available'
                          : 'Last updated: ${_formatDateTime(latest)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (_manager.nextRefreshAt != null)
                      Text(
                        'Next automatic check: ${_formatDateTime(_manager.nextRefreshAt!)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    if (_manager.errorMessage != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _manager.errorMessage!,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ],
                    if (_manager.infoMessage != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _manager.infoMessage!,
                        style: TextStyle(color: Colors.green.shade700),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      'Source: OroPocket public price feed. Rates are INR per gram, before GST on buy rates. '
                      'These are published tradeable quotes, not city-specific retail rates or a global spot benchmark. '
                      'Existing saved prices remain visible if the source is unavailable.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            PhysicalCopperBenchmarkSection(
              onUpdated: () {
                if (mounted) setState(() => _historyReloadKey++);
              },
            ),
            const SizedBox(height: 16),
            const CopperScrapMarketSection(),
            const SizedBox(height: 16),
            Card(
              elevation: 0,
              child: ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                childrenPadding: const EdgeInsets.only(bottom: 8),
                title: const Text(
                  'Historical Market Analysis',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text('Charts, comparisons and price history'),
                children: [
                  InvestmentPriceHistorySection(
                    key: ValueKey(_historyReloadKey),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metalRow(
    BuildContext context,
    String asset,
    InvestmentMarketPrice? buy,
    InvestmentMarketPrice? sell,
  ) {
    final status = buy?.status ?? sell?.status;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                asset,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            Text(
              _statusLabel(status),
              style: TextStyle(
                fontSize: 11,
                color: _statusColor(context, status),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _priceCell('Buy / gram', buy?.formattedPrice ?? '—'),
            ),
            Expanded(
              child: _priceCell('Sell / gram', sell?.formattedPrice ?? '—'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _priceCell(String label, String value) {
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
          value,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
