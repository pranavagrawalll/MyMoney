import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/services/currency_exchange_service.dart';
import 'package:mymoney/services/smart_calculator_engine.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/utils/currency_formatter.dart';

class SmartCalculatorScreen extends StatefulWidget {
  final ThemePalette? palette;
  final String currency;
  final void Function({required double amount, String? title})?
  onUseInTransaction;
  final CurrencyExchangeService? exchangeService;
  final int initialTabIndex;

  const SmartCalculatorScreen({
    super.key,
    this.palette,
    this.currency = '₹',
    this.onUseInTransaction,
    this.exchangeService,
    this.initialTabIndex = 0,
  });

  @override
  State<SmartCalculatorScreen> createState() => _SmartCalculatorScreenState();
}

class _SmartCalculatorScreenState extends State<SmartCalculatorScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final CurrencyExchangeService _fxService;
  bool _ownsFxService = false;

  // Calculator state
  String _expression = '';
  double _memory = 0;
  bool _hasMemory = false;
  bool _scientificMode = false;
  bool _degreeMode = true;
  String _livePreview = '';
  String? _calcError;
  List<CalculatorHistoryEntry> _history = [];

  // Currency exchanger state
  String _fxFrom = 'USD';
  String _fxTo = 'INR';
  final TextEditingController _fxAmountCtrl = TextEditingController(text: '100');
  CurrencyRateSnapshot? _fxSnapshot;
  final Map<int, CurrencyDeltaComparison?> _fxDeltas = {};
  int _fxSelectedDays = 7;
  bool _fxLoading = false;
  List<String> _fxFavorites = List.of(CurrencyExchangeService.defaultFavorites);

  // EMI state
  final TextEditingController _emiPrincipalCtrl = TextEditingController(
    text: '500000',
  );
  final TextEditingController _emiRateCtrl = TextEditingController(text: '9.5');
  final TextEditingController _emiTenureCtrl = TextEditingController(text: '36');

  // SIP state
  final TextEditingController _sipMonthlyCtrl = TextEditingController(
    text: '5000',
  );
  final TextEditingController _sipReturnCtrl = TextEditingController(text: '12');
  final TextEditingController _sipYearsCtrl = TextEditingController(text: '10');

  // GST state
  final TextEditingController _gstAmountCtrl = TextEditingController(
    text: '1000',
  );
  final TextEditingController _gstDisc1Ctrl = TextEditingController(text: '0');
  final TextEditingController _gstDisc2Ctrl = TextEditingController(text: '0');
  double _gstRate = 18;
  bool _gstExclusive = true;

  // Split Bill state
  final TextEditingController _splitTotalCtrl = TextEditingController(
    text: '1200',
  );
  int _splitPeople = 3;
  double _splitTipPercent = 0;

  // Unit Converter state
  UnitCategory _unitCategory = UnitCategory.length;
  final TextEditingController _unitValueCtrl = TextEditingController(text: '1');
  String _unitFrom = 'km';
  String _unitTo = 'm';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 8,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 7),
    );
    if (widget.exchangeService != null) {
      _fxService = widget.exchangeService!;
    } else {
      _fxService = CurrencyExchangeService();
      _ownsFxService = true;
    }
    _loadInitialData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _fxAmountCtrl.dispose();
    _emiPrincipalCtrl.dispose();
    _emiRateCtrl.dispose();
    _emiTenureCtrl.dispose();
    _sipMonthlyCtrl.dispose();
    _sipReturnCtrl.dispose();
    _sipYearsCtrl.dispose();
    _gstAmountCtrl.dispose();
    _gstDisc1Ctrl.dispose();
    _gstDisc2Ctrl.dispose();
    _splitTotalCtrl.dispose();
    _unitValueCtrl.dispose();
    if (_ownsFxService) _fxService.close();
    super.dispose();
  }

  ThemePalette _palette(BuildContext context) {
    if (widget.palette != null) return widget.palette!;
    final scheme = Theme.of(context).colorScheme;
    return ThemePalette(
      accent: scheme.primary,
      background: Theme.of(context).scaffoldBackgroundColor,
      card: scheme.surfaceContainerLow,
      chart: scheme.secondary,
    );
  }

  Future<void> _loadInitialData() async {
    try {
      final hist = await SmartCalculatorEngine.loadHistory();
      final favs = await CurrencyExchangeService.loadFavorites();
      if (!mounted) return;
      setState(() {
        _history = hist;
        _fxFavorites = favs;
      });
    } catch (_) {}
    unawaited(_refreshFxRates());
  }

  Future<void> _refreshFxRates() async {
    setState(() => _fxLoading = true);
    final snap = await _fxService.fetchLatestRates(baseCurrency: _fxFrom);
    if (!mounted) return;
    setState(() {
      _fxSnapshot = snap;
      _fxLoading = false;
    });
    if (snap != null) {
      final rate = snap.rateFor(_fxTo);
      if (rate != null) {
        final delta = await _fxService.fetchHistoricalDelta(
          baseCurrency: _fxFrom,
          targetCurrency: _fxTo,
          currentRate: rate,
          daysAgo: _fxSelectedDays,
        );
        if (!mounted) return;
        setState(() {
          _fxDeltas[_fxSelectedDays] = delta;
        });
      }
    }
  }

  void _updateCalcPreview() {
    if (_expression.trim().isEmpty) {
      setState(() {
        _livePreview = '';
        _calcError = null;
      });
      return;
    }
    final res = SmartCalculatorEngine.evaluate(
      _expression,
      degreeMode: _degreeMode,
    );
    setState(() {
      if (res.isValid) {
        _livePreview = SmartCalculatorEngine.formatNumber(res.value!);
        _calcError = null;
      } else {
        _livePreview = '';
        _calcError = res.error;
      }
    });
  }

  void _appendCalcToken(String token) {
    setState(() {
      _expression += token;
    });
    _updateCalcPreview();
  }

  void _backspaceCalc() {
    if (_expression.isEmpty) return;
    setState(() {
      _expression = _expression.substring(0, _expression.length - 1);
    });
    _updateCalcPreview();
  }

  void _clearCalc() {
    setState(() {
      _expression = '';
      _livePreview = '';
      _calcError = null;
    });
  }

  Future<void> _commitCalcEquals() async {
    final res = SmartCalculatorEngine.evaluate(
      _expression,
      degreeMode: _degreeMode,
    );
    if (!res.isValid) {
      setState(() => _calcError = res.error ?? 'Invalid expression');
      return;
    }
    final formatted = SmartCalculatorEngine.formatNumber(res.value!);
    final exprCopy = _expression;
    await _recordHistory(
      expression: exprCopy,
      result: res.value!,
      formattedResult: formatted,
      tabType: 'calc',
    );
    setState(() {
      _expression = formatted;
      _livePreview = '';
      _calcError = null;
    });
  }

  Future<void> _recordHistory({
    required String expression,
    required double result,
    required String formattedResult,
    String tabType = 'calc',
    String? label,
  }) async {
    final entry = CalculatorHistoryEntry(
      id: 'calc_${DateTime.now().microsecondsSinceEpoch}',
      expression: expression,
      result: result,
      formattedResult: formattedResult,
      tabType: tabType,
      label: label,
      createdAt: DateTime.now(),
    );
    final next = [entry, ..._history].take(SmartCalculatorEngine.maxHistoryEntries).toList();
    setState(() => _history = next);
    await SmartCalculatorEngine.saveHistory(next);
  }

  void _sendToTransaction(double amount, {String? title}) {
    if (!amount.isFinite || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Calculate a positive amount first.')),
      );
      return;
    }
    final cb = widget.onUseInTransaction;
    if (cb != null) {
      cb(amount: amount, title: title);
    } else {
      Clipboard.setData(ClipboardData(text: amount.toStringAsFixed(2)));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Copied ${CurrencyFormatter.format(amount, currency: widget.currency)} to clipboard.',
          ),
        ),
      );
    }
  }

  Future<void> _editHistoryLabel(CalculatorHistoryEntry entry) async {
    final ctrl = TextEditingController(text: entry.label ?? '');
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Label Calculation'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Optional label (e.g., Hostel rent)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (updated == null) return;
    final next = _history
        .map((e) => e.id == entry.id ? e.copyWith(label: updated) : e)
        .toList();
    setState(() => _history = next);
    await SmartCalculatorEngine.saveHistory(next);
  }

  @override
  Widget build(BuildContext context) {
    final palette = _palette(context);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        backgroundColor: palette.background,
        elevation: 0,
        title: const Text('Smart Calculator'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: palette.accent,
          indicatorColor: palette.accent,
          unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
          tabs: const [
            Tab(text: 'Calculator'),
            Tab(text: 'Currency'),
            Tab(text: 'EMI'),
            Tab(text: 'SIP'),
            Tab(text: 'GST'),
            Tab(text: 'Split'),
            Tab(text: 'Units'),
            Tab(text: 'History'),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildCalculatorTab(context, palette),
              _buildCurrencyTab(context, palette),
              _buildEmiTab(context, palette),
              _buildSipTab(context, palette),
              _buildGstTab(context, palette),
              _buildSplitTab(context, palette),
              _buildUnitsTab(context, palette),
              _buildHistoryTab(context, palette),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCalculatorTab(BuildContext context, ThemePalette palette) {
    final theme = Theme.of(context);
    final activeResult = SmartCalculatorEngine.evaluate(
      _expression,
      degreeMode: _degreeMode,
    );
    final canUse = activeResult.isValid && activeResult.value! > 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: palette.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: theme.colorScheme.outline.withValues(alpha: 0.35),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ChoiceChip(
                          label: Text(
                            _scientificMode ? 'Scientific' : 'Basic',
                          ),
                          selected: _scientificMode,
                          onSelected: (v) =>
                              setState(() => _scientificMode = v),
                        ),
                        if (_scientificMode) ...[
                          const SizedBox(width: 6),
                          ChoiceChip(
                            label: Text(_degreeMode ? 'DEG' : 'RAD'),
                            selected: !_degreeMode,
                            onSelected: (_) {
                              setState(() => _degreeMode = !_degreeMode);
                              _updateCalcPreview();
                            },
                          ),
                        ],
                      ],
                    ),
                    if (_hasMemory)
                      Chip(
                        label: Text(
                          'M: ${SmartCalculatorEngine.formatNumber(_memory)}',
                          style: const TextStyle(fontSize: 11),
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                SelectableText(
                  _expression.isEmpty ? '0' : _expression,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _livePreview.isNotEmpty
                      ? '= $_livePreview'
                      : (_calcError != null && _expression.length > 2
                            ? _calcError!
                            : ' '),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: _livePreview.isNotEmpty
                        ? palette.accent
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: canUse
                        ? () => _sendToTransaction(activeResult.value!)
                        : null,
                    icon: const Icon(Icons.add_circle_outline, size: 18),
                    label: const Text('Use in Transaction'),
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.accent,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 42),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Memory row
          Row(
            children: [
              _calcMiniButton('MC', () {
                setState(() {
                  _memory = 0;
                  _hasMemory = false;
                });
              }, palette),
              const SizedBox(width: 8),
              _calcMiniButton('MR', () {
                if (_hasMemory) {
                  _appendCalcToken(SmartCalculatorEngine.formatNumber(_memory));
                }
              }, palette),
              const SizedBox(width: 8),
              _calcMiniButton('M+', () {
                final res = SmartCalculatorEngine.evaluate(
                  _expression,
                  degreeMode: _degreeMode,
                );
                if (res.isValid) {
                  setState(() {
                    _memory += res.value!;
                    _hasMemory = true;
                  });
                }
              }, palette),
              const SizedBox(width: 8),
              _calcMiniButton('M-', () {
                final res = SmartCalculatorEngine.evaluate(
                  _expression,
                  degreeMode: _degreeMode,
                );
                if (res.isValid) {
                  setState(() {
                    _memory -= res.value!;
                    _hasMemory = true;
                  });
                }
              }, palette),
            ],
          ),
          if (_scientificMode) ...[
            const SizedBox(height: 8),
            _buildKeyRow(['sin(', 'cos(', 'tan(', 'log(', 'ln('], palette, isSci: true),
            const SizedBox(height: 8),
            _buildKeyRow(['√(', '^', 'π', 'e', '!'], palette, isSci: true),
            const SizedBox(height: 8),
            _buildKeyRow(['(', ')', '%', 'AC', '⌫'], palette, isSci: true),
          ],
          const SizedBox(height: 8),
          if (!_scientificMode) ...[
            _buildKeyRow(['AC', '⌫', '%', '÷'], palette),
            const SizedBox(height: 8),
          ],
          _buildKeyRow(['7', '8', '9', '×'], palette),
          const SizedBox(height: 8),
          _buildKeyRow(['4', '5', '6', '−'], palette),
          const SizedBox(height: 8),
          _buildKeyRow(['1', '2', '3', '+'], palette),
          const SizedBox(height: 8),
          _buildKeyRow(['0', '00', '.', '='], palette),
        ],
      ),
    );
  }

  Widget _calcMiniButton(
    String label,
    VoidCallback onTap,
    ThemePalette palette,
  ) {
    return Expanded(
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: palette.accent,
            fontSize: 12.5,
          ),
        ),
      ),
    );
  }

  Widget _buildKeyRow(
    List<String> keys,
    ThemePalette palette, {
    bool isSci = false,
  }) {
    final theme = Theme.of(context);
    return Row(
      children: [
        for (var i = 0; i < keys.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: SizedBox(
              height: isSci ? 44 : 52,
              child: ElevatedButton(
                onPressed: () {
                  final k = keys[i];
                  if (k == 'AC') {
                    _clearCalc();
                  } else if (k == '⌫') {
                    _backspaceCalc();
                  } else if (k == '=') {
                    _commitCalcEquals();
                  } else {
                    _appendCalcToken(k);
                  }
                },
                style: ElevatedButton.styleFrom(
                  elevation: 0,
                  padding: EdgeInsets.zero,
                  backgroundColor: keys[i] == '='
                      ? palette.accent
                      : (const {'+', '−', '×', '÷', 'AC', '⌫'}.contains(keys[i])
                            ? palette.accent.withValues(alpha: 0.12)
                            : theme.colorScheme.surface),
                  foregroundColor: keys[i] == '='
                      ? Colors.white
                      : (const {'+', '−', '×', '÷', 'AC', '⌫'}.contains(keys[i])
                            ? palette.accent
                            : theme.colorScheme.onSurface),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: theme.colorScheme.outline.withValues(alpha: 0.25),
                    ),
                  ),
                ),
                child: Text(
                  keys[i],
                  style: TextStyle(
                    fontSize: isSci ? 13.5 : 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCurrencyTab(BuildContext context, ThemePalette palette) {
    final theme = Theme.of(context);
    final amount = double.tryParse(_fxAmountCtrl.text.trim()) ?? 0;
    final rate = _fxSnapshot?.rateFor(_fxTo);
    final converted = rate != null ? amount * rate : null;
    final delta = _fxDeltas[_fxSelectedDays];
    final availableCodes = {
      ..._fxFavorites,
      if (_fxSnapshot != null) ..._fxSnapshot!.rates.keys,
    }.toList()..sort();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: palette.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: theme.colorScheme.outline.withValues(alpha: 0.35),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Live Currency Exchanger',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: palette.accent,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Refresh rates',
                      onPressed: _fxLoading ? null : _refreshFxRates,
                      icon: _fxLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _fxAmountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Amount ($_fxFrom)',
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: availableCodes.contains(_fxFrom)
                            ? _fxFrom
                            : availableCodes.first,
                        decoration: const InputDecoration(
                          labelText: 'From',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 10,
                          ),
                        ),
                        items: availableCodes
                            .map(
                              (c) => DropdownMenuItem(value: c, child: Text(c)),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v == null) return;
                          setState(() {
                            _fxFrom = v;
                            _fxDeltas.clear();
                          });
                          _refreshFxRates();
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      tooltip: 'Swap currencies',
                      onPressed: () {
                        setState(() {
                          final tmp = _fxFrom;
                          _fxFrom = _fxTo;
                          _fxTo = tmp;
                          _fxDeltas.clear();
                        });
                        _refreshFxRates();
                      },
                      icon: const Icon(Icons.swap_horiz_rounded),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: availableCodes.contains(_fxTo)
                            ? _fxTo
                            : availableCodes.first,
                        decoration: const InputDecoration(
                          labelText: 'To',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 10,
                          ),
                        ),
                        items: availableCodes
                            .map(
                              (c) => DropdownMenuItem(value: c, child: Text(c)),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v == null) return;
                          setState(() {
                            _fxTo = v;
                            _fxDeltas.clear();
                          });
                          _refreshFxRates();
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  converted == null
                      ? 'Rates unavailable (check internet or cached base).'
                      : '${converted.toStringAsFixed(2)} $_fxTo',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: palette.accent,
                  ),
                ),
                if (rate != null) ...[
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '1 $_fxFrom = ${rate.toStringAsFixed(4)} $_fxTo',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (delta != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: (delta.isUp
                                    ? const Color(0xFF10B981)
                                    : const Color(0xFFDC2626))
                                .withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${delta.isUp ? '+' : ''}${delta.percentChange.toStringAsFixed(2)}% '
                            '(${delta.isUp ? '+' : ''}${delta.absoluteChange.toStringAsFixed(2)} ${_fxTo == 'INR' ? '₹' : _fxTo}) · ${_fxSelectedDays}D',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: delta.isUp
                                  ? const Color(0xFF059669)
                                  : const Color(0xFFDC2626),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final days in const [1, 7, 30])
                      ChoiceChip(
                        label: Text('${days}D'),
                        selected: _fxSelectedDays == days,
                        onSelected: (_) {
                          setState(() => _fxSelectedDays = days);
                          _refreshFxRates();
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                if (_fxSnapshot != null)
                  Text(
                    'Last updated: ${_fxSnapshot!.rateDate} · '
                    '${_fxSnapshot!.isFromCache ? 'Offline cache' : 'Live via Frankfurter'}',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: converted != null && converted > 0
                      ? () => _sendToTransaction(
                          converted,
                          title: 'Converted $amount $_fxFrom',
                        )
                      : null,
                  icon: const Icon(Icons.add_circle_outline, size: 18),
                  label: const Text('Use in Transaction'),
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.accent,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 44),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Favorite Currencies',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _fxFavorites.map((code) {
              return ActionChip(
                label: Text(code),
                onPressed: () {
                  setState(() {
                    _fxTo = code;
                    _fxDeltas.clear();
                  });
                  _refreshFxRates();
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildEmiTab(BuildContext context, ThemePalette palette) {
    final principal = double.tryParse(_emiPrincipalCtrl.text.trim()) ?? 0;
    final rate = double.tryParse(_emiRateCtrl.text.trim()) ?? 0;
    final tenure = int.tryParse(_emiTenureCtrl.text.trim()) ?? 0;
    final res = SmartCalculatorEngine.calculateEmi(
      principal: principal,
      annualRatePercent: rate,
      tenureMonths: tenure,
    );

    return _financeCard(
      palette: palette,
      title: 'EMI / Loan Calculator',
      inputs: [
        _numField(_emiPrincipalCtrl, 'Loan Principal (${widget.currency})'),
        _numField(_emiRateCtrl, 'Annual Interest Rate (%)'),
        _numField(_emiTenureCtrl, 'Tenure (months)', decimal: false),
      ],
      metrics: [
        ('Monthly EMI', CurrencyFormatter.format(res.monthlyEmi, currency: widget.currency)),
        ('Total Interest', CurrencyFormatter.format(res.totalInterest, currency: widget.currency)),
        ('Total Payment', CurrencyFormatter.format(res.totalPayment, currency: widget.currency)),
      ],
      actionLabel: 'Use Monthly EMI in Transaction',
      onAction: res.monthlyEmi > 0
          ? () => _sendToTransaction(res.monthlyEmi, title: 'Loan EMI')
          : null,
    );
  }

  Widget _buildSipTab(BuildContext context, ThemePalette palette) {
    final monthly = double.tryParse(_sipMonthlyCtrl.text.trim()) ?? 0;
    final ret = double.tryParse(_sipReturnCtrl.text.trim()) ?? 0;
    final years = int.tryParse(_sipYearsCtrl.text.trim()) ?? 0;
    final res = SmartCalculatorEngine.calculateSip(
      monthlyAmount: monthly,
      expectedAnnualReturnPercent: ret,
      years: years,
    );

    return _financeCard(
      palette: palette,
      title: 'SIP / Compound Calculator',
      inputs: [
        _numField(_sipMonthlyCtrl, 'Monthly Investment (${widget.currency})'),
        _numField(_sipReturnCtrl, 'Expected Annual Return (%)'),
        _numField(_sipYearsCtrl, 'Time Period (years)', decimal: false),
      ],
      metrics: [
        ('Total Invested', CurrencyFormatter.format(res.totalInvested, currency: widget.currency)),
        ('Est. Returns', CurrencyFormatter.format(res.estimatedReturns, currency: widget.currency)),
        ('Estimated Value', CurrencyFormatter.format(res.estimatedValue, currency: widget.currency)),
      ],
      actionLabel: 'Use Monthly SIP in Transaction',
      onAction: monthly > 0
          ? () => _sendToTransaction(monthly, title: 'Monthly SIP')
          : null,
    );
  }

  Widget _buildGstTab(BuildContext context, ThemePalette palette) {
    final amount = double.tryParse(_gstAmountCtrl.text.trim()) ?? 0;
    final d1 = double.tryParse(_gstDisc1Ctrl.text.trim()) ?? 0;
    final d2 = double.tryParse(_gstDisc2Ctrl.text.trim()) ?? 0;
    final res = SmartCalculatorEngine.calculateGst(
      amount: amount,
      gstPercent: _gstRate,
      isExclusive: _gstExclusive,
      discount1Percent: d1,
      discount2Percent: d2,
    );

    return _financeCard(
      palette: palette,
      title: 'GST & Stacked Discount',
      extraTop: Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          ChoiceChip(
            label: const Text('Add GST'),
            selected: _gstExclusive,
            onSelected: (_) => setState(() => _gstExclusive = true),
          ),
          ChoiceChip(
            label: const Text('Remove GST'),
            selected: !_gstExclusive,
            onSelected: (_) => setState(() => _gstExclusive = false),
          ),
          for (final pct in const [5.0, 12.0, 18.0, 28.0])
            ChoiceChip(
              label: Text('${pct.toInt()}%'),
              selected: _gstRate == pct,
              onSelected: (_) => setState(() => _gstRate = pct),
            ),
        ],
      ),
      inputs: [
        _numField(_gstAmountCtrl, 'Amount (${widget.currency})'),
        _numField(_gstDisc1Ctrl, 'Discount 1 (%)'),
        _numField(_gstDisc2Ctrl, 'Discount 2 (%)'),
      ],
      metrics: [
        ('Taxable Value', CurrencyFormatter.format(res.taxableAmount, currency: widget.currency)),
        ('GST (${_gstRate.toInt()}%)', CurrencyFormatter.format(res.gstAmount, currency: widget.currency)),
        ('Final Total', CurrencyFormatter.format(res.totalAmount, currency: widget.currency)),
      ],
      actionLabel: 'Use Total in Transaction',
      onAction: res.totalAmount > 0
          ? () => _sendToTransaction(res.totalAmount, title: 'Purchase (incl. GST)')
          : null,
    );
  }

  Widget _buildSplitTab(BuildContext context, ThemePalette palette) {
    final total = double.tryParse(_splitTotalCtrl.text.trim()) ?? 0;
    final res = SmartCalculatorEngine.calculateSplitBill(
      totalAmount: total,
      people: _splitPeople,
      tipPercent: _splitTipPercent,
    );

    return _financeCard(
      palette: palette,
      title: 'Split Bill & Tip',
      extraTop: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('People: ', style: TextStyle(fontWeight: FontWeight.w700)),
              IconButton(
                onPressed: _splitPeople > 1
                    ? () => setState(() => _splitPeople--)
                    : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text(
                '$_splitPeople',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              IconButton(
                onPressed: () => setState(() => _splitPeople++),
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final tip in const [0.0, 5.0, 10.0, 15.0])
                ChoiceChip(
                  label: Text(tip == 0 ? 'No tip' : '+${tip.toInt()}% tip'),
                  selected: _splitTipPercent == tip,
                  onSelected: (_) => setState(() => _splitTipPercent = tip),
                ),
            ],
          ),
        ],
      ),
      inputs: [_numField(_splitTotalCtrl, 'Total Bill (${widget.currency})')],
      metrics: [
        ('Tip Amount', CurrencyFormatter.format(res.tipAmount, currency: widget.currency)),
        ('Grand Total', CurrencyFormatter.format(res.grandTotal, currency: widget.currency)),
        ('Per Person', CurrencyFormatter.format(res.perPerson, currency: widget.currency)),
      ],
      actionLabel: 'Add my share',
      onAction: res.perPerson > 0
          ? () => _sendToTransaction(res.perPerson, title: 'Split bill share')
          : null,
    );
  }

  Widget _buildUnitsTab(BuildContext context, ThemePalette palette) {
    final theme = Theme.of(context);
    final units = SmartCalculatorEngine.unitsByCategory[_unitCategory]!;
    final val = double.tryParse(_unitValueCtrl.text.trim()) ?? 0;
    final out = SmartCalculatorEngine.convertUnit(
      category: _unitCategory,
      value: val,
      fromSymbol: _unitFrom,
      toSymbol: _unitTo,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: palette.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: theme.colorScheme.outline.withValues(alpha: 0.35),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Unit Converter',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: palette.accent,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: UnitCategory.values.map((cat) {
                final label = cat.name[0].toUpperCase() + cat.name.substring(1);
                return ChoiceChip(
                  label: Text(label),
                  selected: _unitCategory == cat,
                  onSelected: (_) {
                    final nextUnits =
                        SmartCalculatorEngine.unitsByCategory[cat]!;
                    setState(() {
                      _unitCategory = cat;
                      _unitFrom = nextUnits.first.symbol;
                      _unitTo = nextUnits.length > 1
                          ? nextUnits[1].symbol
                          : nextUnits.first.symbol;
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            _numField(_unitValueCtrl, 'Value'),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _unitFrom,
                    decoration: const InputDecoration(
                      labelText: 'From',
                      border: OutlineInputBorder(),
                    ),
                    items: units
                        .map(
                          (u) => DropdownMenuItem(
                            value: u.symbol,
                            child: Text('${u.symbol} (${u.name})'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _unitFrom = v);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _unitTo,
                    decoration: const InputDecoration(
                      labelText: 'To',
                      border: OutlineInputBorder(),
                    ),
                    items: units
                        .map(
                          (u) => DropdownMenuItem(
                            value: u.symbol,
                            child: Text('${u.symbol} (${u.name})'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _unitTo = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              '${SmartCalculatorEngine.formatNumber(out)} $_unitTo',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: palette.accent,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryTab(BuildContext context, ThemePalette palette) {
    final theme = Theme.of(context);
    if (_history.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Your saved calculations will appear here. Press = in the Calculator tab to save entries with optional labels.',
            textAlign: TextAlign.center,
            style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Row(
            children: [
              Text(
                'Smart History Tape (${_history.length})',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () async {
                  setState(() => _history = []);
                  await SmartCalculatorEngine.saveHistory([]);
                },
                icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                label: const Text('Clear'),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            itemCount: _history.length,
            itemBuilder: (context, index) {
              final item = _history[index];
              return Card(
                color: palette.card,
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: theme.colorScheme.outline.withValues(alpha: 0.25),
                  ),
                ),
                child: ListTile(
                  onTap: () {
                    setState(() => _expression = item.formattedResult);
                    _updateCalcPreview();
                    _tabController.animateTo(0);
                  },
                  title: Text(
                    item.label != null && item.label!.isNotEmpty
                        ? '${item.label} • ${item.expression}'
                        : item.expression,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13.5),
                  ),
                  subtitle: Text(
                    '= ${item.formattedResult}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: palette.accent,
                    ),
                  ),
                  trailing: IconButton(
                    tooltip: 'Add or edit label',
                    icon: const Icon(Icons.label_outline, size: 20),
                    onPressed: () => _editHistoryLabel(item),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _numField(
    TextEditingController ctrl,
    String label, {
    bool decimal = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: ctrl,
        keyboardType: TextInputType.numberWithOptions(decimal: decimal),
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        onChanged: (_) => setState(() {}),
      ),
    );
  }

  Widget _financeCard({
    required ThemePalette palette,
    required String title,
    required List<Widget> inputs,
    required List<(String, String)> metrics,
    Widget? extraTop,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: palette.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: theme.colorScheme.outline.withValues(alpha: 0.35),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: palette.accent,
              ),
            ),
            if (extraTop != null) ...[
              const SizedBox(height: 10),
              extraTop,
            ],
            const SizedBox(height: 12),
            ...inputs,
            const SizedBox(height: 6),
            for (final m in metrics)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      m.$1,
                      style: TextStyle(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      m.$2,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: palette.accent,
                      ),
                    ),
                  ],
                ),
              ),
            if (actionLabel != null) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.add_circle_outline, size: 18),
                label: Text(actionLabel),
                style: FilledButton.styleFrom(
                  backgroundColor: palette.accent,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 44),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
