import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/services/widget_sync_service.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/mymoney_logo.dart';

class WidgetSettingsScreen extends StatefulWidget {
  final ThemePalette palette;
  final Future<WidgetSnapshot?> Function() onRefreshNow;
  final void Function(WidgetDeepLink link)? onTriggerDeepLink;

  const WidgetSettingsScreen({
    super.key,
    required this.palette,
    required this.onRefreshNow,
    this.onTriggerDeepLink,
  });

  @override
  State<WidgetSettingsScreen> createState() => _WidgetSettingsScreenState();
}

class _WidgetSettingsScreenState extends State<WidgetSettingsScreen> {
  static const Color _emerald = Color(0xFF064635);
  static const MethodChannel _widgetsChannel = MethodChannel('mymoney/widgets');

  bool _autoSync = true;
  List<String> _selectedSymbols = List<String>.from(
    WidgetSyncService.defaultMarketSymbols,
  );
  DateTime? _lastSyncedAt;
  bool _loading = true;
  bool _refreshing = false;
  bool _pinning = false;
  String _selectedWidgetKey = 'quick_balance';

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final service = WidgetSyncService.instance;
    final results = await Future.wait([
      service.isAutoSyncEnabled(),
      service.getSelectedMarketSymbols(),
      service.getLastSyncedAt(),
    ]);
    if (!mounted) return;
    setState(() {
      _autoSync = results[0] as bool;
      _selectedSymbols = List<String>.from(results[1] as List<String>);
      _lastSyncedAt = results[2] as DateTime?;
      _loading = false;
    });
  }

  Future<void> _toggleAutoSync(bool value) async {
    setState(() => _autoSync = value);
    await WidgetSyncService.instance.setAutoSyncEnabled(value);
  }

  Future<void> _toggleSymbol(String symbol) async {
    final next = List<String>.from(_selectedSymbols);
    if (next.contains(symbol)) {
      if (next.length <= 1) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Keep at least 1 market symbol selected.'),
          ),
        );
        return;
      }
      next.remove(symbol);
    } else {
      if (next.length >= 4) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Widgets display up to 4 market symbols.'),
          ),
        );
        return;
      }
      next.add(symbol);
    }
    setState(() => _selectedSymbols = next);
    await WidgetSyncService.instance.setSelectedMarketSymbols(next);
    await _refreshNow(silent: true);
  }

  Future<void> _refreshNow({bool silent = false}) async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      final snapshot = await widget.onRefreshNow();
      final lastSynced = await WidgetSyncService.instance.getLastSyncedAt();
      if (!mounted) return;
      setState(() {
        _lastSyncedAt = lastSynced ?? snapshot?.updatedAt ?? DateTime.now();
      });
      if (!silent) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Widgets refreshed with latest data.')),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not refresh widgets: $error')),
      );
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _handleAddToHomeScreen() async {
    if (_pinning) return;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      setState(() => _pinning = true);
      try {
        final supported =
            await _widgetsChannel.invokeMethod<bool>('isRequestPinSupported') ??
            false;
        if (!supported) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Your launcher does not support direct pinning. Long-press the Home Screen and pick MyMoney under Widgets.',
              ),
            ),
          );
          return;
        }
        final ok =
            await _widgetsChannel.invokeMethod<bool>(
              'requestPinWidget',
              {'widget': _selectedWidgetKey},
            ) ??
            false;
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ok
                  ? 'Confirm the widget prompt on your Android Home Screen.'
                  : 'Could not open the widget pin prompt. Try adding MyMoney from the launcher widget picker.',
            ),
          ),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Widget pin failed: $e')),
        );
      } finally {
        if (mounted) setState(() => _pinning = false);
      }
      return;
    }

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      await _showIosWidgetGuide();
      return;
    }

    await _showDesktopWidgetGuide();
  }

  Future<void> _showIosWidgetGuide() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Add to iOS Home Screen',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: _emerald,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Apple restricts apps from pinning widgets automatically. Follow these 3 quick steps:',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                _guideStep(
                  '1',
                  'Long-press an empty area on your iOS Home Screen until icons jiggle.',
                ),
                const SizedBox(height: 10),
                _guideStep(
                  '2',
                  'Tap Edit (or the + button in the top-left corner), then choose Add Widget.',
                ),
                const SizedBox(height: 10),
                _guideStep(
                  '3',
                  'Search for MyMoney, pick your preferred widget size, and tap Add Widget.',
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: _emerald,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _refreshNow();
                    },
                    icon: const Icon(Icons.sync_rounded),
                    label: const Text('Sync Widget Data Now'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showDesktopWidgetGuide() async {
    final isMac = !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isMac ? 'macOS Menu-Bar & Widgets' : 'Windows Tray Quick Access',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: _emerald,
                  ),
                ),
                const SizedBox(height: 12),
                _guideStep(
                  '1',
                  isMac
                      ? 'Look for the MyMoney M icon in the macOS menu bar for instant balance & quick-add.'
                      : 'Look for the MyMoney M icon in the Windows System Tray (near the clock).',
                ),
                const SizedBox(height: 10),
                _guideStep(
                  '2',
                  isMac
                      ? 'To pin desktop widgets, right-click the desktop → Edit Widgets → search MyMoney.'
                      : 'Right-click the tray icon to jump straight to Add Expense, Add Income, Markets, or Calculator.',
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: _emerald,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _refreshNow();
                    },
                    icon: const Icon(Icons.sync_rounded),
                    label: const Text('Sync Snapshot Now'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _guideStep(String number, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 12,
          backgroundColor: _emerald,
          foregroundColor: Colors.white,
          child: Text(
            number,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text, style: const TextStyle(fontSize: 13.5, height: 1.4)),
        ),
      ],
    );
  }

  Widget _buildAddToHomeScreenCard(ThemeData theme) {
    final isAndroid = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    final isIos = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    return Card(
      color: widget.palette.card,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.widgets_rounded, color: _emerald),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isAndroid
                        ? 'Pin Widget to Home Screen'
                        : isIos
                        ? 'Add to iOS Home Screen'
                        : 'Quick Access & Desktop Widgets',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              isAndroid
                  ? 'Pick a MyMoney widget and pin it directly to your Android Home Screen.'
                  : isIos
                  ? 'Follow a 3-step guide to place MyMoney widgets on your iOS Home Screen and sync data instantly.'
                  : 'Keep MyMoney balance and quick-add shortcuts handy from your Menu Bar or System Tray.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (isAndroid) ...[
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _selectedWidgetKey,
                decoration: const InputDecoration(
                  labelText: 'Widget Type',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'quick_balance',
                    child: Text('Quick Balance (Cash + Card + UPI)'),
                  ),
                  DropdownMenuItem(
                    value: 'monthly_summary',
                    child: Text('Monthly Summary'),
                  ),
                  DropdownMenuItem(
                    value: 'market_rates',
                    child: Text('Live Market Rates'),
                  ),
                  DropdownMenuItem(
                    value: 'recent_transactions',
                    child: Text('Recent Transactions'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _selectedWidgetKey = v);
                },
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: _emerald,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _pinning ? null : _handleAddToHomeScreen,
                  icon: _pinning
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(
                          isAndroid
                              ? Icons.add_to_home_screen_rounded
                              : isIos
                              ? Icons.help_outline_rounded
                              : Icons.desktop_mac_outlined,
                          size: 18,
                        ),
                  label: Text(
                    isAndroid
                        ? 'Add to Home Screen'
                        : isIos
                        ? 'Add to iOS Home Screen'
                        : 'Show Setup Guide',
                  ),
                ),
                if (isIos)
                  OutlinedButton.icon(
                    onPressed: _refreshing ? null : () => _refreshNow(),
                    icon: const Icon(Icons.sync_rounded, size: 18),
                    label: const Text('Sync Widget Data Now'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatTimestamp(DateTime? dt) {
    if (dt == null) return 'Not synced yet';
    final local = dt.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '${local.day}/${local.month}/${local.year} at $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Widgets & Quick Access')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ValueListenableBuilder<WidgetSnapshot?>(
              valueListenable: WidgetSyncService.instance.latestSnapshot,
              builder: (context, snapshot, _) {
                return ListView(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
                  children: [
                    _buildBrandHeroCard(snapshot),
                    const SizedBox(height: 14),
                    _buildAddToHomeScreenCard(theme),
                    const SizedBox(height: 14),
                    Card(
                      color: widget.palette.card,
                      child: Column(
                        children: [
                          SwitchListTile(
                            title: const Text(
                              'Auto-Sync Widgets',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: const Text(
                              'Push snapshots automatically whenever transactions, budgets, or cached rates update.',
                            ),
                            value: _autoSync,
                            onChanged: _toggleAutoSync,
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(
                              Icons.sync_rounded,
                              color: _emerald,
                            ),
                            title: const Text(
                              'Last Synced',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(_formatTimestamp(_lastSyncedAt)),
                            trailing: FilledButton.icon(
                              onPressed: _refreshing
                                  ? null
                                  : () => _refreshNow(),
                              style: FilledButton.styleFrom(
                                backgroundColor: _emerald,
                                foregroundColor: Colors.white,
                              ),
                              icon: _refreshing
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.refresh_rounded, size: 18),
                              label: Text(_refreshing ? 'Syncing…' : 'Refresh'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Market Watch Widget Symbols',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Choose up to 4 cached market rates shown on your Live Market Rates widget.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: WidgetSyncService.availableMarketSymbols.map((
                        option,
                      ) {
                        final selected = _selectedSymbols.contains(
                          option.symbol,
                        );
                        return FilterChip(
                          label: Text(option.label),
                          selected: selected,
                          selectedColor: _emerald.withValues(alpha: 0.16),
                          checkmarkColor: _emerald,
                          onSelected: (_) => _toggleSymbol(option.symbol),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Quick-Action Deep Links',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tap any shortcut to preview how home-screen widgets and the Windows tray launch screens.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _deepLinkChip(
                          '+ Expense',
                          Icons.remove_circle_outline,
                          WidgetDeepLinkTarget.addExpense,
                        ),
                        _deepLinkChip(
                          '+ Income',
                          Icons.add_circle_outline,
                          WidgetDeepLinkTarget.addIncome,
                        ),
                        _deepLinkChip(
                          'Transfer',
                          Icons.swap_horiz_rounded,
                          WidgetDeepLinkTarget.addTransfer,
                        ),
                        _deepLinkChip(
                          'Markets',
                          Icons.show_chart_rounded,
                          WidgetDeepLinkTarget.markets,
                        ),
                        _deepLinkChip(
                          'Analytics',
                          Icons.insights_rounded,
                          WidgetDeepLinkTarget.analytics,
                        ),
                        _deepLinkChip(
                          'Calculator',
                          Icons.calculate_outlined,
                          WidgetDeepLinkTarget.calculator,
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _buildPlatformInfoCard(theme),
                  ],
                );
              },
            ),
    );
  }

  Widget _buildBrandHeroCard(WidgetSnapshot? snapshot) {
    final balanceText = snapshot == null
        ? '₹0.00'
        : '${snapshot.currencySymbol}${snapshot.totalBalance.toStringAsFixed(2)}';
    final incomeText = snapshot == null
        ? '₹0'
        : '${snapshot.currencySymbol}${snapshot.monthlyIncome.toStringAsFixed(0)}';
    final expenseText = snapshot == null
        ? '₹0'
        : '${snapshot.currencySymbol}${snapshot.monthlyExpense.toStringAsFixed(0)}';
    final savingsText = snapshot == null
        ? '₹0'
        : '${snapshot.currencySymbol}${snapshot.netSavings.toStringAsFixed(0)}';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _emerald,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const MyMoneyLogo(size: 32),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'MyMoney Live Widget Snapshot',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  '4 Widgets',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Total Balance (Cash + Card + UPI)',
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 2),
          Text(
            balanceText,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _miniMetric('Income', incomeText),
              _miniMetric('Expense', expenseText),
              _miniMetric('Savings', savingsText),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniMetric(String label, String value) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
          ),
        ),
      ],
    ),
  );

  Widget _deepLinkChip(
    String label,
    IconData icon,
    WidgetDeepLinkTarget target,
  ) {
    return ActionChip(
      avatar: Icon(icon, size: 17, color: _emerald),
      label: Text(label),
      onPressed: () {
        final uri = WidgetDeepLink.uriFor(target);
        Navigator.of(context).pop();
        widget.onTriggerDeepLink?.call(
          WidgetDeepLink(target: target, uri: uri),
        );
      },
    );
  }

  Widget _buildPlatformInfoCard(ThemeData theme) {
    return Card(
      color: widget.palette.card,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Included Across Platforms',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              '• Android: 4 home-screen AppWidgets (Quick Balance, Monthly Summary, Market Rates, Recent Transactions).\n'
              '• iOS & macOS: WidgetKit SwiftUI extensions using App Group group.com.mymoney.widgets.\n'
              '• Windows: System Tray quick-access menu for balance, add income/expense, markets, and calculator.',
              style: TextStyle(fontSize: 12.5, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}
