import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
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
  final TextEditingController _fxAmountCtrl = TextEditingController(
    text: '100',
  );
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
  final TextEditingController _emiTenureCtrl = TextEditingController(
    text: '36',
  );
  TimeUnit _emiTenureUnit = TimeUnit.months;

  // SIP state
  final TextEditingController _sipMonthlyCtrl = TextEditingController(
    text: '5000',
  );
  final TextEditingController _sipReturnCtrl = TextEditingController(
    text: '12',
  );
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

  static const int _modeCount = 9;

  List<({String label, IconData icon})> _localizedModeOptions(
    AppLocalizations l10n,
  ) => [
    (label: l10n.calculatorModeCalculator, icon: Icons.calculate_outlined),
    (label: l10n.calculatorModeCurrency, icon: Icons.currency_exchange_rounded),
    (label: l10n.calculatorModeEmi, icon: Icons.payments_outlined),
    (label: l10n.calculatorModeSip, icon: Icons.trending_up_rounded),
    (label: l10n.calculatorModeGst, icon: Icons.receipt_long_outlined),
    (label: l10n.calculatorModeSplit, icon: Icons.groups_outlined),
    (label: l10n.calculatorModeUnits, icon: Icons.straighten_rounded),
    (label: l10n.calculatorModeHistory, icon: Icons.history_rounded),
    (label: l10n.loanCalculatorLabel, icon: Icons.account_balance_outlined),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: _modeCount,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, _modeCount - 1),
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
        _calcError = res.error == null
            ? null
            : _localizedCalcError(AppLocalizations.of(context), res.error!);
      }
    });
  }

  String _localizedCalcError(AppLocalizations l10n, String error) {
    if (error.startsWith('Unknown token: ')) {
      return l10n.calcErrorUnknownToken(
        error.substring('Unknown token: '.length),
      );
    }
    if (error.startsWith('Unsupported symbol: ')) {
      return l10n.calcErrorUnsupportedSymbol(
        error.substring('Unsupported symbol: '.length),
      );
    }
    if (error.startsWith('Unexpected token: ')) {
      return l10n.calcErrorUnexpectedToken(
        error.substring('Unexpected token: '.length),
      );
    }
    if (error.startsWith('Unknown function: ')) {
      return l10n.calcErrorUnknownFunction(
        error.substring('Unknown function: '.length),
      );
    }
    return switch (error) {
      'Empty expression' => l10n.calcErrorEmptyExpression,
      'Unexpected syntax' => l10n.calcErrorUnexpectedSyntax,
      'Math error' => l10n.calcErrorMathError,
      'Invalid expression' => l10n.calcInvalidExpression,
      'Invalid number' => l10n.calcErrorInvalidNumber,
      'Cannot divide by zero' => l10n.calcErrorDivisionByZero,
      'Incomplete expression' => l10n.calcErrorIncompleteExpression,
      'Missing closing bracket' => l10n.calcErrorMissingBracket,
      'Undefined' => l10n.calcErrorUndefined,
      'Invalid domain' => l10n.calcErrorInvalidDomain,
      'Factorial needs a whole number' => l10n.calcErrorFactorialWholeNumber,
      'Overflow' => l10n.calcErrorOverflow,
      _ => error,
    };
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
      setState(
        () => _calcError = _localizedCalcError(
          AppLocalizations.of(context),
          res.error ?? 'Invalid expression',
        ),
      );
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
    final next = [
      entry,
      ..._history,
    ].take(SmartCalculatorEngine.maxHistoryEntries).toList();
    setState(() => _history = next);
    await SmartCalculatorEngine.saveHistory(next);
  }

  void _sendToTransaction(double amount, {String? title}) {
    if (!amount.isFinite || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).calcPositiveAmountFirst),
        ),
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
            AppLocalizations.of(context).calcCopiedToClipboard(
              CurrencyFormatter.format(amount, currency: widget.currency),
            ),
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
        title: Text(AppLocalizations.of(context).labelCalculationTitle),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: InputDecoration(
            labelText: AppLocalizations.of(context).optionalLabelHint,
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(AppLocalizations.of(context).cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: Text(AppLocalizations.of(context).save),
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
    final l10n = AppLocalizations.of(context);
    final modeOptions = _localizedModeOptions(l10n);

    final liquidGlass = LiquidGlassScope.of(context);
    return Scaffold(
      backgroundColor: liquidGlass ? Colors.transparent : palette.background,
      appBar: AppBar(
        backgroundColor: liquidGlass ? null : palette.background,
        elevation: 0,
        title: Text(AppLocalizations.of(context).smartCalculatorLabel),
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
                  labelText: AppLocalizations.of(context).calculatorModeTooltip,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  filled: true,
                  fillColor: liquidGlass
                      ? palette.card.withValues(
                          alpha: theme.brightness == Brightness.dark
                              ? 0.22
                              : 0.26,
                        )
                      : palette.card,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: theme.colorScheme.outline.withValues(alpha: 0.35),
                    ),
                  ),
                ),
                items: [
                  for (var i = 0; i < modeOptions.length; i++)
                    DropdownMenuItem<int>(
                      value: i,
                      child: Row(
                        children: [
                          Icon(
                            modeOptions[i].icon,
                            size: 18,
                            color: palette.accent,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              modeOptions[i].label,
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
              _buildEmiTab(
                context,
                palette,
                titleOverride: l10n.loanCalculatorLabel,
              ),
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
              color: LiquidGlassScope.of(context)
                  ? palette.card.withValues(
                      alpha: theme.brightness == Brightness.dark ? 0.24 : 0.28,
                    )
                  : palette.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: LiquidGlassScope.of(context)
                    ? (theme.brightness == Brightness.dark
                          ? Colors.white.withValues(alpha: 0.28)
                          : palette.accent.withValues(alpha: 0.22))
                    : theme.colorScheme.outline.withValues(alpha: 0.35),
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
                            _scientificMode
                                ? AppLocalizations.of(context)
                                      .calcScientificMode
                                : AppLocalizations.of(context).calcBasicMode,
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
                    label: Text(
                      AppLocalizations.of(context).useInTransactionLabel,
                    ),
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
            _buildKeyRow(
              ['sin(', 'cos(', 'tan(', 'log(', 'ln('],
              palette,
              isSci: true,
            ),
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
                            ? palette.accent.withValues(
                                alpha: LiquidGlassScope.of(context) ? 0.22 : 0.12,
                              )
                            : (LiquidGlassScope.of(context)
                                  ? theme.colorScheme.surface.withValues(
                                      alpha: theme.brightness == Brightness.dark
                                          ? 0.26
                                          : 0.34,
                                    )
                                  : theme.colorScheme.surface)),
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
              color: LiquidGlassScope.of(context)
                  ? palette.card.withValues(
                      alpha: theme.brightness == Brightness.dark ? 0.24 : 0.28,
                    )
                  : palette.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: LiquidGlassScope.of(context)
                    ? (theme.brightness == Brightness.dark
                          ? Colors.white.withValues(alpha: 0.28)
                          : palette.accent.withValues(alpha: 0.22))
                    : theme.colorScheme.outline.withValues(alpha: 0.35),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        AppLocalizations.of(context).liveCurrencyExchanger,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: palette.accent,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: AppLocalizations.of(context).refreshRatesTooltip,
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
                    labelText: AppLocalizations.of(context)
                        .calcAmountCurrency(_fxFrom),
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
                      decoration: InputDecoration(
                        labelText: AppLocalizations.of(context).fromLabel,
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
                      tooltip: AppLocalizations.of(context)
                          .swapCurrenciesTooltip,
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
                      decoration: InputDecoration(
                        labelText: AppLocalizations.of(context).toLabel,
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
                      ? AppLocalizations.of(context).calcRatesUnavailable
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
                        AppLocalizations.of(context).calcExchangeRate(
                          _fxFrom,
                          rate.toStringAsFixed(4),
                          _fxTo,
                        ),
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
                            color:
                                (delta.isUp
                                        ? const Color(0xFF10B981)
                                        : const Color(0xFFDC2626))
                                    .withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            AppLocalizations.of(context).calcCurrencyRateDelta(
                              '${delta.isUp ? '+' : ''}${delta.percentChange.toStringAsFixed(2)}',
                              '${delta.isUp ? '+' : ''}${delta.absoluteChange.toStringAsFixed(2)}',
                              _fxTo == 'INR' ? '₹' : _fxTo,
                              _fxSelectedDays,
                            ),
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
                    AppLocalizations.of(context).calcLastUpdated(
                      _fxSnapshot!.rateDate,
                      _fxSnapshot!.isFromCache
                          ? AppLocalizations.of(context).calcOfflineCache
                          : AppLocalizations.of(context).calcLiveViaFrankfurter,
                    ),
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
                          title: AppLocalizations.of(context)
                              .calcConvertedTitle('$amount', _fxFrom),
                        )
                      : null,
                  icon: const Icon(Icons.add_circle_outline, size: 18),
                  label: Text(
                    AppLocalizations.of(context).useInTransactionLabel,
                  ),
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
            AppLocalizations.of(context).favoriteCurrenciesLabel,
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
    String? titleOverride,
  }) {
    final l10n = AppLocalizations.of(context);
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
      TimeUnit.days => l10n.calcDailyPayment,
      TimeUnit.weeks => l10n.calcWeeklyPayment,
      TimeUnit.months => l10n.calcMonthlyEmi,
      TimeUnit.years => l10n.calcYearlyPayment,
    };

    return _financeCard(
      palette: palette,
      title: titleOverride ?? l10n.calcEmiLoanCalculator,
      inputs: [
        _numField(_emiPrincipalCtrl, l10n.calcLoanPrincipal(widget.currency)),
        _numField(_emiRateCtrl, l10n.calcAnnualInterestRate),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: _numField(
                _emiTenureCtrl,
                l10n.calcTenure(_localizedTimeUnitLabel(l10n, _emiTenureUnit)),
                decimal: false,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: TimeUnitDropdown(
                value: _emiTenureUnit,
                labelText: l10n.unitLabel,
                unitLabelBuilder: (unit) => _localizedTimeUnitLabel(l10n, unit),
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
        (
          installmentLabel,
          CurrencyFormatter.format(res.monthlyEmi, currency: widget.currency),
        ),
        (
          l10n.calcTotalInterest,
          CurrencyFormatter.format(
            res.totalInterest,
            currency: widget.currency,
          ),
        ),
        (
          l10n.calcTotalPayment,
          CurrencyFormatter.format(res.totalPayment, currency: widget.currency),
        ),
      ],
      actionLabel: l10n.calcUseInTransaction(installmentLabel),
      onAction: res.monthlyEmi > 0
          ? () => _sendToTransaction(
              res.monthlyEmi,
              title: l10n.calcLoanTitle(installmentLabel),
            )
          : null,
    );
  }

  Widget _buildSipTab(BuildContext context, ThemePalette palette) {
    final l10n = AppLocalizations.of(context);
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
      title: l10n.calcSipCompoundCalculator,
      inputs: [
        _numField(_sipMonthlyCtrl, l10n.calcMonthlyInvestment(widget.currency)),
        _numField(_sipReturnCtrl, l10n.calcExpectedAnnualReturn),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: _numField(
                _sipYearsCtrl,
                l10n.calcTimePeriod(
                  _localizedTimeUnitLabel(l10n, _sipDurationUnit),
                ),
                decimal: false,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: TimeUnitDropdown(
                value: _sipDurationUnit,
                labelText: l10n.unitLabel,
                unitLabelBuilder: (unit) => _localizedTimeUnitLabel(l10n, unit),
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
        (
          l10n.calcTotalInvested,
          CurrencyFormatter.format(
            res.totalInvested,
            currency: widget.currency,
          ),
        ),
        (
          l10n.calcEstimatedReturns,
          CurrencyFormatter.format(
            res.estimatedReturns,
            currency: widget.currency,
          ),
        ),
        (
          l10n.calcEstimatedValue,
          CurrencyFormatter.format(
            res.estimatedValue,
            currency: widget.currency,
          ),
        ),
      ],
      actionLabel: l10n.calcUseMonthlySipInTransaction,
      onAction: monthly > 0
          ? () => _sendToTransaction(monthly, title: l10n.calcMonthlySipTitle)
          : null,
    );
  }

  Widget _buildGstTab(BuildContext context, ThemePalette palette) {
    final l10n = AppLocalizations.of(context);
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
      title: l10n.calcGstStackedDiscount,
      extraTop: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ChoiceChip(
                label: Text(AppLocalizations.of(context).addGstLabel),
                selected: _gstExclusive,
                onSelected: (_) => setState(() => _gstExclusive = true),
              ),
              ChoiceChip(
                label: Text(AppLocalizations.of(context).removeGstLabel),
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
            decoration: InputDecoration(
              labelText: AppLocalizations.of(context).customGstPercent,
              hintText: l10n.calcGstRateExamples,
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
        _numField(_gstAmountCtrl, l10n.calcAmountCurrency(widget.currency)),
        _numField(_gstDisc1Ctrl, l10n.calcDiscountNumber(1)),
        _numField(_gstDisc2Ctrl, l10n.calcDiscountNumber(2)),
      ],
      metrics: [
        (
          l10n.calcTaxableValue,
          CurrencyFormatter.format(
            res.taxableAmount,
            currency: widget.currency,
            decimals: 2,
          ),
        ),
        (
          l10n.calcGstAtRate(gstRateLabel),
          CurrencyFormatter.format(
            res.gstAmount,
            currency: widget.currency,
            decimals: 2,
          ),
        ),
        (
          l10n.calcFinalTotal,
          CurrencyFormatter.format(
            res.totalAmount,
            currency: widget.currency,
            decimals: 2,
          ),
        ),
      ],
      actionLabel: l10n.calcUseTotalInTransaction,
      onAction: res.totalAmount > 0
          ? () => _sendToTransaction(
              res.totalAmount,
              title: l10n.calcPurchaseIncludingGst,
            )
          : null,
    );
  }

  Widget _buildSplitTab(BuildContext context, ThemePalette palette) {
    final l10n = AppLocalizations.of(context);
    final total = double.tryParse(_splitTotalCtrl.text.trim()) ?? 0;
    final res = SmartCalculatorEngine.calculateSplitBill(
      totalAmount: total,
      people: _splitPeople,
      tipPercent: _splitTipPercent,
    );

    return _financeCard(
      palette: palette,
      title: l10n.calcSplitBillTip,
      extraTop: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                l10n.calcPeopleLabel,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              IconButton(
                onPressed: _splitPeople > 1
                    ? () => setState(() => _splitPeople--)
                    : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text(
                '$_splitPeople',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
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
                  label: Text(
                    tip == 0
                        ? l10n.calcNoTip
                        : l10n.calcTipPercent(tip.toInt()),
                  ),
                  selected: _splitTipPercent == tip,
                  onSelected: (_) => setState(() => _splitTipPercent = tip),
                ),
            ],
          ),
        ],
      ),
      inputs: [_numField(_splitTotalCtrl, l10n.calcTotalBill(widget.currency))],
      metrics: [
        (
          l10n.calcTipAmount,
          CurrencyFormatter.format(res.tipAmount, currency: widget.currency),
        ),
        (
          l10n.calcGrandTotal,
          CurrencyFormatter.format(res.grandTotal, currency: widget.currency),
        ),
        (
          l10n.calcPerPerson,
          CurrencyFormatter.format(res.perPerson, currency: widget.currency),
        ),
      ],
      actionLabel: l10n.calcAddMyShare,
      onAction: res.perPerson > 0
          ? () => _sendToTransaction(
              res.perPerson,
              title: l10n.calcSplitBillShareTitle,
            )
          : null,
    );
  }

  Widget _buildUnitsTab(BuildContext context, ThemePalette palette) {
    final l10n = AppLocalizations.of(context);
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
          color: LiquidGlassScope.of(context)
              ? palette.card.withValues(
                  alpha: theme.brightness == Brightness.dark ? 0.24 : 0.28,
                )
              : palette.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: LiquidGlassScope.of(context)
                ? (theme.brightness == Brightness.dark
                      ? Colors.white.withValues(alpha: 0.28)
                      : palette.accent.withValues(alpha: 0.22))
                : theme.colorScheme.outline.withValues(alpha: 0.35),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.unitConverterLabel,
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
                final label = _localizedUnitCategoryLabel(l10n, cat);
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
            _numField(_unitValueCtrl, l10n.calcValueLabel),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _unitFrom,
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context).fromLabel,
                      border: OutlineInputBorder(),
                    ),
                    items: units
                        .map(
                          (u) => DropdownMenuItem(
                            value: u.symbol,
                            child: Text(
                              '${u.symbol} (${_localizedUnitName(l10n, u.symbol)})',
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
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context).toLabel,
                      border: OutlineInputBorder(),
                    ),
                    items: units
                        .map(
                          (u) => DropdownMenuItem(
                            value: u.symbol,
                            child: Text(
                              '${u.symbol} (${_localizedUnitName(l10n, u.symbol)})',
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

  String _localizedTimeUnitLabel(AppLocalizations l10n, TimeUnit unit) =>
      switch (unit) {
        TimeUnit.days => l10n.durationDays,
        TimeUnit.weeks => l10n.durationWeeks,
        TimeUnit.months => l10n.durationMonths,
        TimeUnit.years => l10n.durationYears,
      };

  String _localizedUnitCategoryLabel(
    AppLocalizations l10n,
    UnitCategory category,
  ) => switch (category) {
    UnitCategory.length => l10n.calcUnitCategoryLength,
    UnitCategory.weight => l10n.calcUnitCategoryWeight,
    UnitCategory.area => l10n.calcUnitCategoryArea,
    UnitCategory.data => l10n.calcUnitCategoryData,
    UnitCategory.time => l10n.calcUnitCategoryTime,
    UnitCategory.temperature => l10n.calcUnitCategoryTemperature,
  };

  String _localizedUnitName(AppLocalizations l10n, String symbol) =>
      switch (symbol) {
        'mm' => l10n.calcUnitMillimeter,
        'cm' => l10n.calcUnitCentimeter,
        'm' => l10n.calcUnitMeter,
        'km' => l10n.calcUnitKilometer,
        'in' => l10n.calcUnitInch,
        'ft' => l10n.calcUnitFoot,
        'yd' => l10n.calcUnitYard,
        'mi' => l10n.calcUnitMile,
        'mg' => l10n.calcUnitMilligram,
        'g' => l10n.calcUnitGram,
        'kg' => l10n.calcUnitKilogram,
        't' => l10n.calcUnitMetricTon,
        'oz' => l10n.calcUnitOunce,
        'lb' => l10n.calcUnitPound,
        'sq m' => l10n.calcUnitSquareMeter,
        'sq ft' => l10n.calcUnitSquareFoot,
        'sq km' => l10n.calcUnitSquareKm,
        'acre' => l10n.calcUnitAcre,
        'ha' => l10n.calcUnitHectare,
        'B' => l10n.calcUnitByte,
        'KB' => l10n.calcUnitKilobyte,
        'MB' => l10n.calcUnitMegabyte,
        'GB' => l10n.calcUnitGigabyte,
        'TB' => l10n.calcUnitTerabyte,
        's' => l10n.calcUnitSecond,
        'min' => l10n.calcUnitMinute,
        'hr' => l10n.calcUnitHour,
        'day' => l10n.durationDays,
        'wk' => l10n.durationWeeks,
        '°C' => l10n.calcUnitCelsius,
        '°F' => l10n.calcUnitFahrenheit,
        'K' => l10n.calcUnitKelvin,
        _ => symbol,
      };

  Widget _buildHistoryTab(BuildContext context, ThemePalette palette) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    if (_history.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            l10n.calcHistoryEmptyState,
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
                l10n.calcHistoryTapeCount(_history.length),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () async {
                  setState(() => _history = []);
                  await SmartCalculatorEngine.saveHistory([]);
                },
                icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                label: Text(AppLocalizations.of(context).clearLabel),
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
                color: LiquidGlassScope.of(context) ? null : palette.card,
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
                    tooltip: AppLocalizations.of(context).addOrEditLabelTooltip,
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
          color: LiquidGlassScope.of(context)
              ? palette.card.withValues(
                  alpha: theme.brightness == Brightness.dark ? 0.24 : 0.28,
                )
              : palette.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: LiquidGlassScope.of(context)
                ? (theme.brightness == Brightness.dark
                      ? Colors.white.withValues(alpha: 0.28)
                      : palette.accent.withValues(alpha: 0.22))
                : theme.colorScheme.outline.withValues(alpha: 0.35),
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
            if (extraTop != null) ...[const SizedBox(height: 10), extraTop],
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
