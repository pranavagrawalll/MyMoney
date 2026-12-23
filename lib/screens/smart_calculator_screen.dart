import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/services/currency_exchange_service.dart';
import 'package:mymoney/services/smart_calculator_engine.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/utils/currency_formatter.dart';
import 'package:mymoney/utils/time_unit.dart';

/// Action produced by mapping a physical keyboard key event on the Calculator tab.
enum CalculatorKeyActionType { token, evaluate, backspace, clear }

class CalculatorKeyAction {
  final CalculatorKeyActionType type;
  final String? token;

  const CalculatorKeyAction.token(this.token)
    : type = CalculatorKeyActionType.token;
  const CalculatorKeyAction.evaluate()
    : type = CalculatorKeyActionType.evaluate,
      token = null;
  const CalculatorKeyAction.backspace()
    : type = CalculatorKeyActionType.backspace,
      token = null;
  const CalculatorKeyAction.clear()
    : type = CalculatorKeyActionType.clear,
      token = null;
}

class SmartCalculatorScreen extends StatefulWidget {
  final ThemePalette? palette;
  final String currency;
  final void Function({required double amount, String? title})?
  onUseInTransaction;
  final CurrencyExchangeService? exchangeService;
  final int initialTabIndex;

  /// Optional override for tests; defaults to true on Web, macOS, Windows, Linux
  /// and strictly false on Android and iOS.
  final bool? enablePhysicalKeyboard;

  const SmartCalculatorScreen({
    super.key,
    this.palette,
    this.currency = '₹',
    this.onUseInTransaction,
    this.exchangeService,
    this.initialTabIndex = 0,
    this.enablePhysicalKeyboard,
  });

  /// True only on Web, macOS, Windows, and Linux. Strictly false on Android/iOS
  /// so soft keyboards never pop up.
  static bool get defaultPhysicalKeyboardEnabled {
    if (kIsWeb) return true;
    return switch (defaultTargetPlatform) {
      TargetPlatform.macOS ||
      TargetPlatform.windows ||
      TargetPlatform.linux => true,
      TargetPlatform.android ||
      TargetPlatform.iOS ||
      TargetPlatform.fuchsia => false,
    };
  }

  /// Maps a physical keyboard key press to a calculator action.
  /// Returns null for unsupported keys.
  static CalculatorKeyAction? mapPhysicalKey(
    LogicalKeyboardKey key, {
    String? character,
    bool isShiftPressed = false,
  }) {
    // Evaluate
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      return const CalculatorKeyAction.evaluate();
    }
    if (key == LogicalKeyboardKey.equal && !isShiftPressed) {
      return const CalculatorKeyAction.evaluate();
    }
    if (key == LogicalKeyboardKey.numpadEqual) {
      return const CalculatorKeyAction.evaluate();
    }

    // Backspace
    if (key == LogicalKeyboardKey.backspace) {
      return const CalculatorKeyAction.backspace();
    }

    // Clear (AC)
    if (key == LogicalKeyboardKey.escape ||
        key == LogicalKeyboardKey.delete ||
        key == LogicalKeyboardKey.keyC) {
      return const CalculatorKeyAction.clear();
    }

    // Numpad & explicit operator keys
    if (key == LogicalKeyboardKey.numpadAdd ||
        key == LogicalKeyboardKey.add ||
        (key == LogicalKeyboardKey.equal && isShiftPressed)) {
      return const CalculatorKeyAction.token('+');
    }
    if (key == LogicalKeyboardKey.numpadSubtract ||
        key == LogicalKeyboardKey.minus) {
      return const CalculatorKeyAction.token('−');
    }
    if (key == LogicalKeyboardKey.numpadMultiply ||
        key == LogicalKeyboardKey.asterisk ||
        (key == LogicalKeyboardKey.digit8 && isShiftPressed)) {
      return const CalculatorKeyAction.token('×');
    }
    if (key == LogicalKeyboardKey.numpadDivide ||
        key == LogicalKeyboardKey.slash) {
      return const CalculatorKeyAction.token('÷');
    }
    if (key == LogicalKeyboardKey.percent ||
        (key == LogicalKeyboardKey.digit5 && isShiftPressed)) {
      return const CalculatorKeyAction.token('%');
    }
    if (key == LogicalKeyboardKey.parenthesisLeft ||
        (key == LogicalKeyboardKey.digit9 && isShiftPressed)) {
      return const CalculatorKeyAction.token('(');
    }
    if (key == LogicalKeyboardKey.parenthesisRight ||
        (key == LogicalKeyboardKey.digit0 && isShiftPressed)) {
      return const CalculatorKeyAction.token(')');
    }
    if (key == LogicalKeyboardKey.caret ||
        (key == LogicalKeyboardKey.digit6 && isShiftPressed)) {
      return const CalculatorKeyAction.token('^');
    }
    if (key == LogicalKeyboardKey.period ||
        key == LogicalKeyboardKey.numpadDecimal) {
      return const CalculatorKeyAction.token('.');
    }

    // Digits 0-9 (top row & numpad)
    if (key == LogicalKeyboardKey.digit0 || key == LogicalKeyboardKey.numpad0) {
      return const CalculatorKeyAction.token('0');
    }
    if (key == LogicalKeyboardKey.digit1 || key == LogicalKeyboardKey.numpad1) {
      return const CalculatorKeyAction.token('1');
    }
    if (key == LogicalKeyboardKey.digit2 || key == LogicalKeyboardKey.numpad2) {
      return const CalculatorKeyAction.token('2');
    }
    if (key == LogicalKeyboardKey.digit3 || key == LogicalKeyboardKey.numpad3) {
      return const CalculatorKeyAction.token('3');
    }
    if (key == LogicalKeyboardKey.digit4 || key == LogicalKeyboardKey.numpad4) {
      return const CalculatorKeyAction.token('4');
    }
    if (key == LogicalKeyboardKey.digit5 || key == LogicalKeyboardKey.numpad5) {
      return const CalculatorKeyAction.token('5');
    }
    if (key == LogicalKeyboardKey.digit6 || key == LogicalKeyboardKey.numpad6) {
      return const CalculatorKeyAction.token('6');
    }
    if (key == LogicalKeyboardKey.digit7 || key == LogicalKeyboardKey.numpad7) {
      return const CalculatorKeyAction.token('7');
    }
    if (key == LogicalKeyboardKey.digit8 || key == LogicalKeyboardKey.numpad8) {
      return const CalculatorKeyAction.token('8');
    }
    if (key == LogicalKeyboardKey.digit9 || key == LogicalKeyboardKey.numpad9) {
      return const CalculatorKeyAction.token('9');
    }

    // Character fallback for international keyboard layouts
    switch (character) {
      case '+':
        return const CalculatorKeyAction.token('+');
      case '-':
        return const CalculatorKeyAction.token('−');
      case '*':
        return const CalculatorKeyAction.token('×');
      case '/':
        return const CalculatorKeyAction.token('÷');
      case '%':
        return const CalculatorKeyAction.token('%');
      case '(':
        return const CalculatorKeyAction.token('(');
      case ')':
        return const CalculatorKeyAction.token(')');
      case '^':
        return const CalculatorKeyAction.token('^');
      case '.':
        return const CalculatorKeyAction.token('.');
      case '=':
        return const CalculatorKeyAction.evaluate();
      case 'c':
      case 'C':
        return const CalculatorKeyAction.clear();
      default:
        if (character != null &&
            character.length == 1 &&
            character.codeUnitAt(0) >= 48 &&
            character.codeUnitAt(0) <= 57) {
          return CalculatorKeyAction.token(character);
        }
        return null;
    }
  }

  @override
  State<SmartCalculatorScreen> createState() => _SmartCalculatorScreenState();
}

class _SmartCalculatorScreenState extends State<SmartCalculatorScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final CurrencyExchangeService _fxService;
  final FocusNode _calcFocusNode = FocusNode(debugLabel: 'smart_calculator_kb');
  bool _ownsFxService = false;

  bool get _physicalKeyboardEnabled =>
      widget.enablePhysicalKeyboard ??
      SmartCalculatorScreen.defaultPhysicalKeyboardEnabled;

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
  TimeUnit _emiTenureUnit = TimeUnit.months;

  // SIP state
  final TextEditingController _sipMonthlyCtrl = TextEditingController(
    text: '5000',
  );
  final TextEditingController _sipReturnCtrl = TextEditingController(text: '12');
  final TextEditingController _sipYearsCtrl = TextEditingController(text: '10');
  TimeUnit _sipDurationUnit = TimeUnit.years;

  // GST state
  static const List<double> _gstPresets = [0.0, 5.0, 12.0, 18.0, 28.0];
  final TextEditingController _gstAmountCtrl = TextEditingController(
    text: '1000',
  );
  final TextEditingController _gstCustomRateCtrl = TextEditingController();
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

  static const List<({String label, IconData icon})> _modeOptions = [
    (label: 'Calculator', icon: Icons.calculate_outlined),
    (label: 'Currency', icon: Icons.currency_exchange_rounded),
    (label: 'EMI', icon: Icons.payments_outlined),
    (label: 'SIP', icon: Icons.trending_up_rounded),
    (label: 'GST', icon: Icons.receipt_long_outlined),
    (label: 'Split', icon: Icons.groups_outlined),
    (label: 'Units', icon: Icons.straighten_rounded),
    (label: 'History', icon: Icons.history_rounded),
    (label: 'Loan Calculator', icon: Icons.account_balance_outlined),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: _modeOptions.length,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, _modeOptions.length - 1),
    );
    _tabController.addListener(_onModeTabChanged);
    if (widget.exchangeService != null) {
      _fxService = widget.exchangeService!;
    } else {
      _fxService = CurrencyExchangeService();
      _ownsFxService = true;
    }
    _loadInitialData();
  }

  void _onModeTabChanged() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    _tabController.removeListener(_onModeTabChanged);
    _tabController.dispose();
    _calcFocusNode.dispose();
    _fxAmountCtrl.dispose();
    _emiPrincipalCtrl.dispose();
    _emiRateCtrl.dispose();
    _emiTenureCtrl.dispose();
    _sipMonthlyCtrl.dispose();
    _sipReturnCtrl.dispose();
    _sipYearsCtrl.dispose();
    _gstAmountCtrl.dispose();
    _gstCustomRateCtrl.dispose();
    _gstDisc1Ctrl.dispose();
    _gstDisc2Ctrl.dispose();
    _splitTotalCtrl.dispose();
    _unitValueCtrl.dispose();
    if (_ownsFxService) _fxService.close();
    super.dispose();
  }

  bool _isTextFieldFocused() {
    final primary = FocusManager.instance.primaryFocus;
    final ctx = primary?.context;
    if (ctx == null) return false;
    if (ctx.widget is EditableText) return true;
    var hasEditable = false;
    ctx.visitAncestorElements((element) {
      if (element.widget is EditableText || element.widget is TextField) {
        hasEditable = true;
        return false;
      }
      return true;
    });
    return hasEditable;
  }

  void _handlePhysicalKeyEvent(KeyEvent event) {
    if (!_physicalKeyboardEnabled) return;
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return;
    if (_tabController.index != 0) return;
    if (_isTextFieldFocused()) return;

    final action = SmartCalculatorScreen.mapPhysicalKey(
      event.logicalKey,
      character: event.character,
      isShiftPressed: HardwareKeyboard.instance.isShiftPressed,
    );
    if (action == null) return;

    switch (action.type) {
      case CalculatorKeyActionType.token:
        if (action.token != null) _appendCalcToken(action.token!);
      case CalculatorKeyActionType.evaluate:
        unawaited(_commitCalcEquals());
      case CalculatorKeyActionType.backspace:
        _backspaceCalc();
      case CalculatorKeyActionType.clear:
        _clearCalc();
    }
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
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(62),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: DropdownButtonFormField<int>(
                key: const Key('smart_calc_mode_dropdown'),
                initialValue: _tabController.index,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Calculator mode',
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  filled: true,
                  fillColor: palette.card,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: theme.colorScheme.outline.withValues(alpha: 0.35),
                    ),
                  ),
                ),
                items: [
                  for (var i = 0; i < _modeOptions.length; i++)
                    DropdownMenuItem<int>(
                      value: i,
                      child: Row(
                        children: [
                          Icon(
                            _modeOptions[i].icon,
                            size: 18,
                            color: palette.accent,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _modeOptions[i].label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
                onChanged: (idx) {
                  if (idx == null) return;
                  _tabController.animateTo(idx);
                },
              ),
            ),
          ),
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
              _buildEmiTab(context, palette, titleOverride: 'Loan Calculator'),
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

    final content = SingleChildScrollView(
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

    if (!_physicalKeyboardEnabled) return content;

    return KeyboardListener(
      key: const ValueKey('calculator_keyboard_listener'),
      focusNode: _calcFocusNode,
      autofocus: true,
      onKeyEvent: _handlePhysicalKeyEvent,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () {
          if (!_isTextFieldFocused() && !_calcFocusNode.hasFocus) {
            _calcFocusNode.requestFocus();
          }
        },
        child: content,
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
                LayoutBuilder(
                  builder: (context, fxConstraints) {
                    final fromDropdown = DropdownButtonFormField<String>(
                      key: const ValueKey('fx_from_dropdown'),
                      isExpanded: true,
                      initialValue: availableCodes.contains(_fxFrom)
                          ? _fxFrom
                          : availableCodes.first,
                      decoration: const InputDecoration(
                        labelText: 'From',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                      selectedItemBuilder: (context) => availableCodes
                          .map(
                            (c) => Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                CurrencyExchangeService.formatCurrencyLabel(c),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      items: availableCodes
                          .map(
                            (c) => DropdownMenuItem(
                              value: c,
                              child: Text(
                                CurrencyExchangeService.formatCurrencyLabel(c),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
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
                    );
                    final swapBtn = IconButton.filledTonal(
                      tooltip: 'Swap currencies',
                      constraints: const BoxConstraints(
                        minWidth: 42,
                        minHeight: 42,
                      ),
                      onPressed: () {
                        setState(() {
                          final tmp = _fxFrom;
                          _fxFrom = _fxTo;
                          _fxTo = tmp;
                          _fxDeltas.clear();
                        });
                        _refreshFxRates();
                      },
                      icon: Icon(
                        fxConstraints.maxWidth < 520
                            ? Icons.swap_vert_rounded
                            : Icons.swap_horiz_rounded,
                      ),
                    );
                    final toDropdown = DropdownButtonFormField<String>(
                      key: const ValueKey('fx_to_dropdown'),
                      isExpanded: true,
                      initialValue: availableCodes.contains(_fxTo)
                          ? _fxTo
                          : availableCodes.first,
                      decoration: const InputDecoration(
                        labelText: 'To',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                      selectedItemBuilder: (context) => availableCodes
                          .map(
                            (c) => Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                CurrencyExchangeService.formatCurrencyLabel(c),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      items: availableCodes
                          .map(
                            (c) => DropdownMenuItem(
                              value: c,
                              child: Text(
                                CurrencyExchangeService.formatCurrencyLabel(c),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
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
                    );
                    if (fxConstraints.maxWidth < 520) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          fromDropdown,
                          const SizedBox(height: 6),
                          Center(child: swapBtn),
                          const SizedBox(height: 6),
                          toDropdown,
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: fromDropdown),
                        const SizedBox(width: 8),
                        swapBtn,
                        const SizedBox(width: 8),
                        Expanded(child: toDropdown),
                      ],
                    );
                  },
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
              final meta = CurrencyExchangeService.metadataFor(code);
              return ActionChip(
                tooltip: meta.displayLabel,
                label: Text(meta.chipLabel),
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

  Widget _buildEmiTab(
    BuildContext context,
    ThemePalette palette, {
    String titleOverride = 'EMI / Loan Calculator',
  }) {
    final principal = double.tryParse(_emiPrincipalCtrl.text.trim()) ?? 0;
    final rate = double.tryParse(_emiRateCtrl.text.trim()) ?? 0;
    final tenure = int.tryParse(_emiTenureCtrl.text.trim()) ?? 0;
    final res = SmartCalculatorEngine.calculateEmiForUnit(
      principal: principal,
      annualRatePercent: rate,
      tenure: tenure,
      unit: _emiTenureUnit,
    );
    final installmentLabel = switch (_emiTenureUnit) {
      TimeUnit.days => 'Daily Payment',
      TimeUnit.weeks => 'Weekly Payment',
      TimeUnit.months => 'Monthly EMI',
      TimeUnit.years => 'Yearly Payment',
    };

    return _financeCard(
      palette: palette,
      title: titleOverride,
      inputs: [
        _numField(_emiPrincipalCtrl, 'Loan Principal (${widget.currency})'),
        _numField(_emiRateCtrl, 'Annual Interest Rate (%)'),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: _numField(
                _emiTenureCtrl,
                'Tenure (${_emiTenureUnit.label})',
                decimal: false,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: TimeUnitDropdown(
                value: _emiTenureUnit,
                labelText: 'Unit',
                onChanged: (next) {
                  if (next == _emiTenureUnit) return;
                  final current =
                      double.tryParse(_emiTenureCtrl.text.trim()) ?? 0;
                  setState(() {
                    if (current > 0) {
                      _emiTenureCtrl.text = _emiTenureUnit
                          .convert(current, target: next)
                          .round()
                          .clamp(1, 3650)
                          .toString();
                    }
                    _emiTenureUnit = next;
                  });
                },
              ),
            ),
          ],
        ),
      ],
      metrics: [
        (installmentLabel, CurrencyFormatter.format(res.monthlyEmi, currency: widget.currency)),
        ('Total Interest', CurrencyFormatter.format(res.totalInterest, currency: widget.currency)),
        ('Total Payment', CurrencyFormatter.format(res.totalPayment, currency: widget.currency)),
      ],
      actionLabel: 'Use $installmentLabel in Transaction',
      onAction: res.monthlyEmi > 0
          ? () => _sendToTransaction(res.monthlyEmi, title: 'Loan $installmentLabel')
          : null,
    );
  }

  Widget _buildSipTab(BuildContext context, ThemePalette palette) {
    final monthly = double.tryParse(_sipMonthlyCtrl.text.trim()) ?? 0;
    final ret = double.tryParse(_sipReturnCtrl.text.trim()) ?? 0;
    final duration = int.tryParse(_sipYearsCtrl.text.trim()) ?? 0;
    final res = SmartCalculatorEngine.calculateSipForUnit(
      periodicAmount: monthly,
      expectedAnnualReturnPercent: ret,
      duration: duration,
      unit: _sipDurationUnit,
    );

    return _financeCard(
      palette: palette,
      title: 'SIP / Compound Calculator',
      inputs: [
        _numField(_sipMonthlyCtrl, 'Monthly Investment (${widget.currency})'),
        _numField(_sipReturnCtrl, 'Expected Annual Return (%)'),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: _numField(
                _sipYearsCtrl,
                'Time Period (${_sipDurationUnit.label})',
                decimal: false,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: TimeUnitDropdown(
                value: _sipDurationUnit,
                labelText: 'Unit',
                onChanged: (next) {
                  if (next == _sipDurationUnit) return;
                  final current =
                      double.tryParse(_sipYearsCtrl.text.trim()) ?? 0;
                  setState(() {
                    if (current > 0) {
                      _sipYearsCtrl.text = _sipDurationUnit
                          .convert(current, target: next)
                          .round()
                          .clamp(1, 3650)
                          .toString();
                    }
                    _sipDurationUnit = next;
                  });
                },
              ),
            ),
          ],
        ),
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
    final gstRateLabel = SmartCalculatorEngine.formatPercentLabel(_gstRate);

    return _financeCard(
      palette: palette,
      title: 'GST & Stacked Discount',
      extraTop: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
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
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final pct in _gstPresets)
                ChoiceChip(
                  label: Text('${pct.toInt()}%'),
                  selected: (_gstRate - pct).abs() < 1e-9,
                  onSelected: (_) {
                    setState(() {
                      _gstRate = pct;
                      _gstCustomRateCtrl.clear();
                    });
                  },
                ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            key: const ValueKey('gst_custom_rate_field'),
            controller: _gstCustomRateCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Custom GST %',
              hintText: 'e.g., 0.25, 2.5, 3, 7.5',
              suffixText: '%',
              border: OutlineInputBorder(),
            ),
            onChanged: (raw) {
              final trimmed = raw.trim();
              if (trimmed.isEmpty) return;
              final parsed = double.tryParse(trimmed);
              if (parsed != null && parsed >= 0 && parsed.isFinite) {
                setState(() => _gstRate = parsed);
              }
            },
          ),
        ],
      ),
      inputs: [
        _numField(_gstAmountCtrl, 'Amount (${widget.currency})'),
        _numField(_gstDisc1Ctrl, 'Discount 1 (%)'),
        _numField(_gstDisc2Ctrl, 'Discount 2 (%)'),
      ],
      metrics: [
        ('Taxable Value', CurrencyFormatter.format(res.taxableAmount, currency: widget.currency, decimals: 2)),
        ('GST ($gstRateLabel%)', CurrencyFormatter.format(res.gstAmount, currency: widget.currency, decimals: 2)),
        ('Final Total', CurrencyFormatter.format(res.totalAmount, currency: widget.currency, decimals: 2)),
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
                    isExpanded: true,
                    initialValue: _unitFrom,
                    decoration: const InputDecoration(
                      labelText: 'From',
                      border: OutlineInputBorder(),
                    ),
                    items: units
                        .map(
                          (u) => DropdownMenuItem(
                            value: u.symbol,
                            child: Text(
                              '${u.symbol} (${u.name})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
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
                    isExpanded: true,
                    initialValue: _unitTo,
                    decoration: const InputDecoration(
                      labelText: 'To',
                      border: OutlineInputBorder(),
                    ),
                    items: units
                        .map(
                          (u) => DropdownMenuItem(
                            value: u.symbol,
                            child: Text(
                              '${u.symbol} (${u.name})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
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
                    Expanded(
                      child: Text(
                        m.$1,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        m.$2,
                        textAlign: TextAlign.right,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: palette.accent,
                        ),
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
