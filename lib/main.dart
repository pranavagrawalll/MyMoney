import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/finance_transaction.dart';
import 'package:mymoney/models/investment_transaction.dart';
import 'package:mymoney/repositories/account_repository.dart';
import 'package:mymoney/repositories/transaction_repository.dart';
import 'package:mymoney/repositories/investment_repository.dart';
import 'package:mymoney/repositories/budget_repository.dart';
import 'package:mymoney/services/budget_alert_service.dart';
import 'package:mymoney/screens/trash_screen.dart';
import 'package:mymoney/screens/budget_screen.dart';
import 'package:mymoney/screens/investment_screen.dart';
import 'package:mymoney/screens/market_watch_screen.dart';
import 'package:mymoney/widgets/financial_analysis_charts.dart';
import 'package:mymoney/widgets/statement_import_flow.dart';

// WCAG contrast helpers. All foreground colours are checked against the
// surface on which they are displayed before being used by the UI.
double _contrastRatio(Color foreground, Color background) {
  final a = foreground.computeLuminance();
  final b = background.computeLuminance();
  final lighter = a > b ? a : b;
  final darker = a > b ? b : a;
  return (lighter + 0.05) / (darker + 0.05);
}

Color _bestOnColor(Color background) {
  const white = Colors.white;
  const black = Color(0xFF000000);
  return _contrastRatio(white, background) >= _contrastRatio(black, background)
      ? white
      : black;
}

Color _bestOnSurfaces(List<Color> surfaces) {
  const white = Colors.white;
  const black = Color(0xFF000000);
  final whiteScore = surfaces
      .map((s) => _contrastRatio(white, s))
      .reduce((a, b) => a < b ? a : b);
  final blackScore = surfaces
      .map((s) => _contrastRatio(black, s))
      .reduce((a, b) => a < b ? a : b);
  return whiteScore >= blackScore ? white : black;
}

Color _ensureContrastOnSurfaces(
  Color foreground,
  List<Color> surfaces, {
  double minimum = 4.5,
  required Color toward,
}) {
  bool passes(Color candidate) => surfaces.every(
    (surface) => _contrastRatio(candidate, surface) >= minimum,
  );
  if (passes(foreground)) return foreground;
  for (var step = 1; step <= 20; step++) {
    final candidate = Color.lerp(foreground, toward, step / 20)!;
    if (passes(candidate)) return candidate;
  }
  return _bestOnSurfaces(surfaces);
}

Color _ensureContrast(
  Color foreground,
  Color background, {
  double minimum = 4.5,
  required Color toward,
}) {
  if (_contrastRatio(foreground, background) >= minimum) return foreground;
  for (var step = 1; step <= 20; step++) {
    final candidate = Color.lerp(foreground, toward, step / 20)!;
    if (_contrastRatio(candidate, background) >= minimum) return candidate;
  }
  return _bestOnColor(background);
}

ThemePalette _effectivePalette(ThemePalette palette, Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final background = isDark
      ? (palette.background.computeLuminance() > 0.5
            ? const Color(0xFF101A2A)
            : palette.background)
      : (palette.background.computeLuminance() < 0.08
            ? const Color(0xFFF3F6FA)
            : palette.background);
  final card = isDark
      ? (palette.card.computeLuminance() > 0.5
            ? const Color(0xFF1B2A40)
            : palette.card)
      : (palette.card.computeLuminance() < 0.08 ? Colors.white : palette.card);
  final target = isDark ? Colors.white : const Color(0xFF000000);
  final accent = _ensureContrastOnSurfaces(
    palette.accent,
    [background, card],
    minimum: 4.5,
    toward: target,
  );
  final chart = _ensureContrast(
    palette.chart,
    card,
    minimum: 3.0,
    toward: target,
  );
  return palette.copyWith(
    accent: accent,
    background: background,
    card: card,
    chart: chart,
  );
}

void main() {
  runApp(MyMoneyApp());
}

class ThemePalette {
  final Color accent;
  final Color background;
  final Color card;
  final Color chart;

  const ThemePalette({
    required this.accent,
    required this.background,
    required this.card,
    required this.chart,
  });

  ThemePalette copyWith({
    Color? accent,
    Color? background,
    Color? card,
    Color? chart,
  }) {
    return ThemePalette(
      accent: accent ?? this.accent,
      background: background ?? this.background,
      card: card ?? this.card,
      chart: chart ?? this.chart,
    );
  }

  Map<String, int> toMap() => {
    'accent': accent.toARGB32(),
    'background': background.toARGB32(),
    'card': card.toARGB32(),
    'chart': chart.toARGB32(),
  };

  factory ThemePalette.fromMap(Map<String, dynamic> map) => ThemePalette(
    accent: Color((map['accent'] as num).toInt()),
    background: Color((map['background'] as num).toInt()),
    card: Color((map['card'] as num).toInt()),
    chart: Color((map['chart'] as num).toInt()),
  );
}

class ThemeController extends ChangeNotifier {
  ThemeMode mode = ThemeMode.system;
  ThemePalette globalPalette = ThemeController.builtInPresets['Navy']!;
  final Map<int, ThemePalette> tabOverrides = {};
  final Map<String, ThemePalette> customPresets = {};
  String activePreset = 'Navy';

  static const Map<String, ThemePalette> builtInPresets = {
    'Navy': ThemePalette(
      accent: Color(0xFF193B66),
      background: Color(0xFFF3F6FA),
      card: Colors.white,
      chart: Color(0xFF3D78B8),
    ),
    'Emerald': ThemePalette(
      accent: Color(0xFF176B55),
      background: Color(0xFFF2F7F4),
      card: Colors.white,
      chart: Color(0xFF20A477),
    ),
    'Midnight': ThemePalette(
      accent: Color(0xFF8DB7F0),
      background: Color(0xFF101A2A),
      card: Color(0xFF1B2A40),
      chart: Color(0xFF63A5F5),
    ),
    'Violet': ThemePalette(
      accent: Color(0xFF6846A5),
      background: Color(0xFFF6F3FA),
      card: Colors.white,
      chart: Color(0xFF9875D1),
    ),
  };

  ThemePalette paletteFor(int tabIndex) =>
      tabOverrides[tabIndex] ?? globalPalette;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final savedMode = prefs.getString('mymoney_theme_mode');
    if (savedMode != null) {
      mode = ThemeMode.values.firstWhere(
        (e) => e.name == savedMode,
        orElse: () => ThemeMode.system,
      );
    }
    final global = prefs.getString('mymoney_global_palette');
    if (global != null) {
      globalPalette = ThemePalette.fromMap(
        jsonDecode(global) as Map<String, dynamic>,
      );
    }
    final overrides = prefs.getString('mymoney_tab_overrides');
    if (overrides != null) {
      final decoded = jsonDecode(overrides) as Map<String, dynamic>;
      for (final entry in decoded.entries) {
        final savedIndex = int.parse(entry.key);
        final restoredIndex = (savedIndex == 4 || savedIndex == 6)
            ? 7
            : savedIndex;
        tabOverrides[restoredIndex] = ThemePalette.fromMap(
          entry.value as Map<String, dynamic>,
        );
      }
    }
    final customs = prefs.getString('mymoney_custom_presets');
    if (customs != null) {
      final decoded = jsonDecode(customs) as Map<String, dynamic>;
      for (final entry in decoded.entries) {
        customPresets[entry.key] = ThemePalette.fromMap(
          entry.value as Map<String, dynamic>,
        );
      }
    }
    activePreset = prefs.getString('mymoney_active_preset') ?? 'Navy';
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('mymoney_theme_mode', mode.name);
    await prefs.setString(
      'mymoney_global_palette',
      jsonEncode(globalPalette.toMap()),
    );
    await prefs.setString(
      'mymoney_tab_overrides',
      jsonEncode({
        for (final entry in tabOverrides.entries)
          entry.key.toString(): entry.value.toMap(),
      }),
    );
    await prefs.setString(
      'mymoney_custom_presets',
      jsonEncode({
        for (final entry in customPresets.entries)
          entry.key: entry.value.toMap(),
      }),
    );
    await prefs.setString('mymoney_active_preset', activePreset);
  }

  void setMode(ThemeMode value) {
    mode = value;
    notifyListeners();
    _persist();
  }

  void applyPreset(String name, {int? tabIndex}) {
    final selected = builtInPresets[name] ?? customPresets[name];
    if (selected == null) return;
    activePreset = name;
    if (tabIndex == null) {
      globalPalette = selected;
      tabOverrides.clear();
    } else {
      tabOverrides[tabIndex] = selected;
    }
    notifyListeners();
    _persist();
  }

  void setColor({
    required String component,
    required Color color,
    int? tabIndex,
  }) {
    final current = tabIndex == null ? globalPalette : paletteFor(tabIndex);
    final updated = switch (component) {
      'Accent' => current.copyWith(accent: color),
      'Background' => current.copyWith(background: color),
      'Card' => current.copyWith(card: color),
      'Chart' => current.copyWith(chart: color),
      _ => current,
    };
    if (tabIndex == null) {
      globalPalette = updated;
    } else {
      tabOverrides[tabIndex] = updated;
    }
    activePreset = 'Custom';
    notifyListeners();
    _persist();
  }

  void resetTab(int tabIndex) {
    tabOverrides.remove(tabIndex);
    notifyListeners();
    _persist();
  }

  void saveCustomPreset(String name, ThemePalette palette) {
    customPresets[name] = palette;
    activePreset = name;
    notifyListeners();
    _persist();
  }
}

class MyMoneyApp extends StatefulWidget {
  const MyMoneyApp({super.key});

  @override
  State<MyMoneyApp> createState() => _MyMoneyAppState();
}

class _MyMoneyAppState extends State<MyMoneyApp> {
  final ThemeController controller = ThemeController();

  @override
  void initState() {
    super.initState();
    controller.load();
  }

  ThemeData _theme(ThemePalette palette, Brightness brightness) {
    final effective = _effectivePalette(palette, brightness);
    final textSurfaces = [effective.background, effective.card];
    final onCard = _bestOnSurfaces(textSurfaces);
    final onCardMuted = _ensureContrastOnSurfaces(
      brightness == Brightness.dark
          ? const Color(0xFFB8C4D6)
          : const Color(0xFF596579),
      textSurfaces,
      minimum: 4.5,
      toward: onCard,
    );
    final onAccent = _bestOnColor(effective.accent);
    final scheme =
        ColorScheme.fromSeed(
          seedColor: effective.accent,
          brightness: brightness,
        ).copyWith(
          primary: effective.accent,
          onPrimary: onAccent,
          secondary: effective.chart,
          onSecondary: _bestOnColor(effective.chart),
          surface: effective.card,
          onSurface: onCard,
          onSurfaceVariant: onCardMuted,
          outline: brightness == Brightness.dark
              ? const Color(0xFF52627A)
              : const Color(0xFFD0D9E5),
        );

    final baseTextTheme = ThemeData(
      brightness: brightness,
      useMaterial3: true,
    ).textTheme;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: effective.background,
      cardColor: effective.card,
      fontFamily: 'Arial',
      textTheme: baseTextTheme.apply(bodyColor: onCard, displayColor: onCard),
      iconTheme: IconThemeData(color: onCardMuted),
      appBarTheme: AppBarTheme(
        backgroundColor: effective.background,
        foregroundColor: onCard,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: effective.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outline.withValues(alpha: 0.65),
      ),
      inputDecorationTheme: InputDecorationTheme(
        labelStyle: TextStyle(color: onCardMuted),
        hintStyle: TextStyle(color: onCardMuted),
        prefixStyle: TextStyle(color: onCard),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: scheme.outline),
          borderRadius: BorderRadius.circular(12),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: scheme.primary, width: 1.8),
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: effective.card,
        indicatorColor: effective.accent.withValues(alpha: 0.18),
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(color: onCard, fontWeight: FontWeight.w600),
        ),
        iconTheme: WidgetStatePropertyAll(IconThemeData(color: onCardMuted)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: effective.accent,
        foregroundColor: onAccent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: effective.card,
        titleTextStyle: TextStyle(
          color: onCard,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        contentTextStyle: TextStyle(color: onCardMuted),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: effective.card,
        surfaceTintColor: Colors.transparent,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final palette = controller.paletteFor(0);
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'MyMoney',
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('en', 'US')],
          theme: _theme(palette, Brightness.light),
          darkTheme: _theme(palette, Brightness.dark),
          themeMode: controller.mode,
          home: MainScreen(controller: controller),
        );
      },
    );
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }
}

class Transaction {
  final String id;
  final String? accountId;
  final String title;
  final String category;
  final String method;
  final double amount;
  final bool isIncome;
  final DateTime date;
  final bool isEmergency;
  final String? emergencyReason;
  final bool isInvestment;

  Transaction({
    required this.id,
    required this.accountId,
    required this.title,
    required this.category,
    required this.method,
    required this.amount,
    required this.isIncome,
    required this.date,
    this.isEmergency = false,
    this.emergencyReason,
    this.isInvestment = false,
  });
}

class MainScreen extends StatefulWidget {
  final ThemeController controller;
  const MainScreen({super.key, required this.controller});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int selectedIndex = 0;
  double _sidebarWidth = 205;
  static const double _minSidebarWidth = 170;
  static const double _maxSidebarWidth = 340;
  ThemePalette get palette => _effectivePalette(
    widget.controller.paletteFor(selectedIndex),
    Theme.of(context).brightness,
  );

  final AccountRepository _accountRepository = AccountRepository();
  final TransactionRepository _transactionRepository = TransactionRepository();
  final InvestmentRepository _investmentRepository = InvestmentRepository();
  final BudgetRepository _budgetRepository = BudgetRepository();
  final BudgetAlertService _budgetAlertService = BudgetAlertService.instance;
  bool _showingBudgetAlert = false;
  BudgetRecord? _homeBudget;
  bool _budgetOverviewLoading = true;

  bool _isLoadingFinanceData = true;
  String? _loadError;

  double cashBalance = 0;
  double cardBalance = 0;
  double upiBalance = 0;
  double monthlyIncome = 0;
  double monthlyExpense = 0;
  double overallIncome = 0;
  double overallExpense = 0;
  double totalInvestedAmount = 0;

  final List<Transaction> transactions = [];
  final Set<String> _selectedTransactionIds = {};
  bool _transactionSelectionMode = false;
  String _transactionFilter = 'All';
  DateTimeRange? _transactionDateRangeFilter;
  DateTime _calendarMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _calendarSelectedDate = DateUtils.dateOnly(DateTime.now());
  final Map<String, FinanceAccount> _accountsByType = {};

  double get totalBalance => cashBalance + cardBalance + upiBalance;
  String get currency => '₹';

  @override
  void initState() {
    super.initState();
    _budgetAlertService.onNotificationTap = () {
      if (mounted) _openBudget();
    };
    _budgetAlertService.initialize();
    _loadFinanceData();
    _loadSidebarWidth();
  }

  Future<void> _loadSidebarWidth() async {
    final prefs = await SharedPreferences.getInstance();
    final savedWidth = prefs.getDouble('mymoney_sidebar_width');
    if (!mounted || savedWidth == null) return;
    setState(() {
      _sidebarWidth = savedWidth
          .clamp(_minSidebarWidth, _maxSidebarWidth)
          .toDouble();
    });
  }

  Future<void> _saveSidebarWidth() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('mymoney_sidebar_width', _sidebarWidth);
  }

  Future<void> _loadFinanceData() async {
    try {
      var accounts = await _accountRepository.getAccounts();

      // Create the three starter accounts only once, on a fresh database.
      if (accounts.isEmpty) {
        final starterAccounts = [
          const FinanceAccount(
            id: 'default_cash',
            name: 'Cash',
            type: 'Cash',
            balance: 0,
          ),
          const FinanceAccount(
            id: 'default_card',
            name: 'Card',
            type: 'Card',
            balance: 0,
          ),
          const FinanceAccount(
            id: 'default_upi',
            name: 'UPI',
            type: 'UPI',
            balance: 0,
          ),
        ];

        for (final account in starterAccounts) {
          await _accountRepository.addAccount(account);
        }
        accounts = await _accountRepository.getAccounts();
      }

      // Keep core finance loading independent from investment repositories.
      // A failure in investment activity/holdings must not block the Calendar
      // or the normal transaction list from rendering.
      final loadedTransactions = await _transactionRepository.getTransactions();

      var loadedInvestmentActivity = <InvestmentTransaction>[];
      var investedTotal = 0.0;
      try {
        loadedInvestmentActivity = await _investmentRepository.getActivity();
      } catch (error, stackTrace) {
        debugPrint('MYMONEY INVESTMENT ACTIVITY LOAD ERROR: $error');
        debugPrintStack(stackTrace: stackTrace);
      }

      try {
        final loadedInvestmentHoldings = await _investmentRepository
            .getHoldings();
        investedTotal = loadedInvestmentHoldings.fold<double>(
          0.0,
          (total, holding) => total + holding.investedAmount,
        );
      } catch (error, stackTrace) {
        debugPrint('MYMONEY INVESTMENT HOLDINGS LOAD ERROR: $error');
        debugPrintStack(stackTrace: stackTrace);
      }

      final accountMap = <String, FinanceAccount>{};
      for (final account in accounts) {
        final normalizedType = account.type.toLowerCase();
        if (normalizedType.contains('cash')) {
          accountMap['Cash'] = account;
        } else if (normalizedType.contains('card') ||
            normalizedType.contains('bank')) {
          accountMap['Card'] = account;
        } else if (normalizedType.contains('upi') ||
            normalizedType.contains('online')) {
          accountMap['UPI'] = account;
        }
      }

      // If older/local data has accounts with different names, keep the app
      // usable by adding any missing default account without deleting data.
      for (final entry in [
        ('Cash', 'default_cash'),
        ('Card', 'default_card'),
        ('UPI', 'default_upi'),
      ]) {
        if (!accountMap.containsKey(entry.$1)) {
          final account = FinanceAccount(
            id: entry.$2,
            name: entry.$1,
            type: entry.$1,
            balance: 0,
          );
          await _accountRepository.addAccount(account);
          accountMap[entry.$1] = account;
        }
      }

      final current = DateTime.now();
      final monthTransactions = loadedTransactions.where(
        (item) =>
            item.date.year == current.year && item.date.month == current.month,
      );

      var income = 0.0;
      var expense = 0.0;
      var allTimeIncome = 0.0;
      var allTimeExpense = 0.0;
      for (final item in loadedTransactions) {
        if (item.isIncome) {
          allTimeIncome += item.amount;
        } else {
          allTimeExpense += item.amount;
        }
      }
      for (final item in monthTransactions) {
        if (item.isIncome) {
          income += item.amount;
        } else {
          expense += item.amount;
        }
      }
      // Investment BUY counts as an investment expense once in expense views,
      // keeping invested principal out of Monthly & Overall Savings. SELL
      // proceeds are tracked in account balances and Calendar without inflating income.
      for (final item in loadedInvestmentActivity) {
        if (item.isBuy) {
          allTimeExpense += item.totalAmount;
          if (item.date.year == current.year &&
              item.date.month == current.month) {
            expense += item.totalAmount;
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _accountsByType
          ..clear()
          ..addAll(accountMap);
        cashBalance = accountMap['Cash']!.balance;
        cardBalance = accountMap['Card']!.balance;
        upiBalance = accountMap['UPI']!.balance;
        monthlyIncome = income;
        monthlyExpense = expense;
        overallIncome = allTimeIncome;
        overallExpense = allTimeExpense;
        totalInvestedAmount = investedTotal;
        transactions
          ..clear()
          ..addAll(
            [
              ...loadedTransactions.map(
                (item) => Transaction(
                  id: item.id,
                  accountId: item.accountId,
                  title: item.title,
                  category: item.category,
                  method: item.paymentMethod,
                  amount: item.amount,
                  isIncome: item.isIncome,
                  date: item.date,
                  isEmergency: item.isEmergency,
                  emergencyReason: item.emergencyReason,
                ),
              ),
              ...loadedInvestmentActivity.map(
                (item) => Transaction(
                  id: item.id,
                  accountId: item.accountId,
                  title: '${item.isBuy ? 'Buy' : 'Sell'} • ${item.assetName}',
                  category: item.assetType,
                  method: item.paymentMethod,
                  amount: item.totalAmount,
                  isIncome: !item.isBuy,
                  date: item.date,
                  isInvestment: true,
                ),
              ),
            ]..sort((a, b) => b.date.compareTo(a.date)),
          );
        _isLoadingFinanceData = false;
        _loadError = null;
      });
      await _loadBudgetOverview();
    } catch (error, stackTrace) {
      debugPrint('MYMONEY DATABASE ERROR: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;
      setState(() {
        _isLoadingFinanceData = false;
        _loadError = error.toString();
      });
    }
  }

  Future<void> _loadBudgetOverview() async {
    try {
      final budgets = await _budgetRepository.getBudgets();
      final today = DateTime.now();
      final active = budgets.where((budget) {
        final start = DateTime(
          budget.startDate.year,
          budget.startDate.month,
          budget.startDate.day,
        );
        final end = DateTime(
          budget.endDate.year,
          budget.endDate.month,
          budget.endDate.day,
        );
        final current = DateTime(today.year, today.month, today.day);
        return !current.isBefore(start) && !current.isAfter(end);
      }).toList();
      active.sort((a, b) {
        if (a.categoryName == null && b.categoryName != null) return -1;
        if (a.categoryName != null && b.categoryName == null) return 1;
        return a.startDate.compareTo(b.startDate);
      });
      final fallback = budgets.isEmpty ? null : budgets.first;
      if (!mounted) return;
      setState(() {
        _homeBudget = active.isNotEmpty ? active.first : fallback;
        _budgetOverviewLoading = false;
      });
      await _checkBudgetAlerts();
    } catch (error) {
      debugPrint('MYMONEY BUDGET OVERVIEW ERROR: $error');
      if (!mounted) return;
      setState(() {
        _homeBudget = null;
        _budgetOverviewLoading = false;
      });
    }
  }

  Future<void> _checkBudgetAlerts() async {
    if (!mounted || _showingBudgetAlert) return;
    try {
      final alerts = await _budgetAlertService.checkAndNotify();
      if (!mounted || alerts.isEmpty) return;
      _showingBudgetAlert = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        try {
          for (final alert in alerts) {
            if (!mounted) break;
            await showDialog<void>(
              context: context,
              barrierDismissible: true,
              builder: (dialogContext) => AlertDialog(
                icon: Icon(
                  alert.isExceeded
                      ? Icons.error_outline_rounded
                      : Icons.warning_amber_rounded,
                  color: alert.isExceeded
                      ? Theme.of(dialogContext).colorScheme.error
                      : Colors.orange.shade700,
                  size: 34,
                ),
                title: Text(
                  alert.isExceeded
                      ? 'Budget limit exceeded'
                      : 'Budget warning — 80% used',
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      alert.budgetName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 10),
                    Text('Spent: ₹${alert.spent.toStringAsFixed(2)}'),
                    Text('Budget limit: ₹${alert.limit.toStringAsFixed(2)}'),
                    Text(
                      'Remaining: ${alert.remaining >= 0 ? '₹${alert.remaining.toStringAsFixed(2)}' : '-₹${alert.remaining.abs().toStringAsFixed(2)}'}',
                    ),
                    const SizedBox(height: 8),
                    Text(
                      alert.isExceeded
                          ? 'You have crossed this budget. Review your remaining spending.'
                          : 'You have used at least 80% of this budget. Keep an eye on your remaining spending.',
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('Got it'),
                  ),
                  FilledButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      _openBudget();
                    },
                    child: const Text('View Budget'),
                  ),
                ],
              ),
            );
          }
        } finally {
          _showingBudgetAlert = false;
        }
      });
    } catch (error) {
      debugPrint('MYMONEY BUDGET ALERT ERROR: $error');
    }
  }

  String _accountTypeForMethod(String method) {
    if (method == 'Cash') return 'Cash';
    if (method == 'Debit Card' || method == 'Credit Card') return 'Card';
    return 'UPI';
  }

  Future<void> addTransaction({
    required String title,
    required String category,
    required String method,
    required double amount,
    required bool isIncome,
    bool isEmergency = false,
    String? emergencyReason,
  }) async {
    if (isEmergency &&
        (emergencyReason == null || emergencyReason.trim().isEmpty)) {
      throw ArgumentError('Please enter the emergency reason.');
    }
    final accountType = _accountTypeForMethod(method);
    final account = _accountsByType[accountType];
    if (account == null) {
      throw StateError('Could not find the $accountType account.');
    }

    final signedAmount = isIncome ? amount : -amount;
    final updatedAccount = FinanceAccount(
      id: account.id,
      name: account.name,
      type: account.type,
      balance: account.balance + signedAmount,
      currency: account.currency,
    );

    final financeTransaction = FinanceTransaction(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      accountId: account.id,
      title: title,
      category: category,
      paymentMethod: method,
      amount: amount,
      isIncome: isIncome,
      date: DateTime.now(),
      isEmergency: isEmergency,
      emergencyReason: isEmergency ? emergencyReason!.trim() : null,
    );

    // Save the record and update its account balance together.
    await _transactionRepository.addTransactionWithBalance(
      financeTransaction,
      updatedAccount.balance,
    );

    await _loadFinanceData();
  }

  void showAddTransaction() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.card,
      builder: (context) => AddTransactionSheet(onSave: addTransaction),
    );
  }

  void showAddEmergencyTransaction() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.card,
      builder: (context) => AddEmergencyTransactionSheet(
        onSave:
            ({
              required String title,
              required String category,
              required String method,
              required double amount,
              required String reason,
            }) => addTransaction(
              title: title,
              category: category,
              method: method,
              amount: amount,
              isIncome: false,
              isEmergency: true,
              emergencyReason: reason,
            ),
      ),
    );
  }

  final List<Map<String, dynamic>> navigationItems = [
    {'icon': Icons.home_rounded, 'label': 'Home'},
    {'icon': Icons.receipt_long_rounded, 'label': 'Transactions'},
    {'icon': Icons.analytics_rounded, 'label': 'Analysis'},
    {'icon': Icons.calendar_month_rounded, 'label': 'Calendar'},
    {'icon': Icons.emergency_rounded, 'label': 'Emergency'},
    {'icon': Icons.trending_up_rounded, 'label': 'Investment'},
    {'icon': Icons.show_chart_rounded, 'label': 'Market Watch'},
    {'icon': Icons.grid_view_rounded, 'label': 'More'},
  ];

  @override
  Widget build(BuildContext context) {
    final pages = [
      buildOverview(),
      buildTransactions(),
      buildAnalysis(),
      buildCalendar(),
      buildEmergency(),
      buildInvestment(),
      buildMarketWatch(),
      buildMore(),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 750;

        return Scaffold(
          backgroundColor: palette.background,
          body: SafeArea(
            child: Row(
              children: [
                if (isDesktop) ...[
                  buildSideNavigation(),
                  _buildSidebarResizeHandle(),
                ],

                Expanded(
                  child: Column(
                    children: [
                      buildTopBar(),
                      Expanded(
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1100),
                            child: SizedBox(
                              width: double.infinity,
                              child: pages[selectedIndex],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: isDesktop
              ? null
              : NavigationBar(
                  selectedIndex: selectedIndex,
                  onDestinationSelected: (index) {
                    setState(() => selectedIndex = index);
                  },
                  backgroundColor: palette.card,
                  indicatorColor: palette.accent.withValues(alpha: 0.12),
                  destinations: navigationItems.map((item) {
                    return NavigationDestination(
                      icon: Icon(item['icon']),
                      label: item['label'],
                    );
                  }).toList(),
                ),
          floatingActionButton:
              selectedIndex == 0 || selectedIndex == 1 || selectedIndex == 4
              ? FloatingActionButton.extended(
                  onPressed: selectedIndex == 4
                      ? showAddEmergencyTransaction
                      : showAddTransaction,
                  backgroundColor: palette.accent,
                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  icon: const Icon(Icons.add),
                  label: Text(
                    selectedIndex == 4 ? 'Add Emergency' : 'Add Transaction',
                  ),
                )
              : null,
        );
      },
    );
  }

  Widget buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
      child: Row(
        children: [
          Icon(
            Icons.account_balance_wallet_rounded,
            color: palette.accent,
            size: 30,
          ),
          const SizedBox(width: 10),
          Text(
            'MyMoney',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: palette.accent,
            ),
          ),
          const Spacer(),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.notifications_none_rounded),
          ),
          CircleAvatar(
            backgroundColor: palette.accent.withValues(alpha: 0.12),
            child: Icon(Icons.person_outline_rounded, color: palette.accent),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarResizeHandle() {
    return MouseRegion(
      cursor: SystemMouseCursors.resizeColumn,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragUpdate: (details) {
          setState(() {
            _sidebarWidth = (_sidebarWidth + details.delta.dx)
                .clamp(_minSidebarWidth, _maxSidebarWidth)
                .toDouble();
          });
        },
        onHorizontalDragEnd: (_) => _saveSidebarWidth(),
        child: SizedBox(
          width: 8,
          child: Center(
            child: Container(
              width: 2,
              color: Theme.of(context).colorScheme.outline
                  .withValues(alpha: 0.35),
            ),
          ),
        ),
      ),
    );
  }

  Widget buildSideNavigation() {
    final brandForeground = Colors.white;

    return Container(
      width: _sidebarWidth,
      color: palette.card,
      child: Material(
        color: palette.card,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 22, 14, 18),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      palette.accent,
                      Color.lerp(
                        palette.accent,
                        const Color(0xFF101A2A),
                        0.28,
                      )!,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: palette.accent.withValues(alpha: 0.20),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 43,
                      height: 43,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.22),
                        ),
                      ),
                      child: Icon(
                        Icons.account_balance_wallet_rounded,
                        color: brandForeground,
                        size: 25,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'MyMoney',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: brandForeground,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.2,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'YOUR MONEY, YOUR CONTROL',
                            maxLines: 2,
                            style: TextStyle(
                              color: brandForeground.withValues(alpha: 0.82),
                              fontSize: 8,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Keep navigation scrollable so shorter windows cannot overflow.
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 4),
                children: List.generate(navigationItems.length, (index) {
                  final item = navigationItems[index];
                  final selected = selectedIndex == index;

                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    child: ListTile(
                      selected: selected,
                      selectedTileColor: palette.accent.withValues(alpha: 0.12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      leading: Icon(
                        item['icon'],
                        color: selected
                            ? palette.accent
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      title: Text(
                        item['label'],
                        style: TextStyle(
                          color: selected
                              ? palette.accent
                              : Theme.of(context).colorScheme.onSurface,
                          fontWeight: selected
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                      onTap: () {
                        setState(() => selectedIndex = index);
                      },
                    ),
                  );
                }),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
              child: Text(
                'Educational Purpose Only\nDeveloper: MyMoney Contributor',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10,
                  height: 1.5,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildOverview() {
    if (_isLoadingFinanceData) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 42),
              const SizedBox(height: 12),
              const Text('Could not load your financial data.'),
              const SizedBox(height: 8),
              Text(_loadError!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _loadFinanceData,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Good day! 👋',
            style: TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.bold,
              color: palette.accent,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Here is your financial overview.',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),

          // Balance card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(25),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  _ensureContrast(
                    palette.accent,
                    Colors.white,
                    minimum: 4.5,
                    toward: const Color(0xFF000000),
                  ),
                  Color.lerp(
                    _ensureContrast(
                      palette.accent,
                      Colors.white,
                      minimum: 4.5,
                      toward: const Color(0xFF000000),
                    ),
                    const Color(0xFF071426),
                    0.22,
                  )!,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'TOTAL BALANCE',
                  style: TextStyle(
                    color: Colors.white70,
                    letterSpacing: 1.5,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '$currency${totalBalance.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                const Row(
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      color: Colors.white70,
                      size: 16,
                    ),
                    SizedBox(width: 7),
                    Text(
                      'Your money, under control.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          // Income and expense
          Row(
            children: [
              Expanded(
                child: summaryCard(
                  'Income',
                  monthlyIncome,
                  Icons.trending_up_rounded,
                  const Color(0xFF159B70),
                  const Color(0xFFE4F4EC),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: summaryCard(
                  'Expenses',
                  monthlyExpense,
                  Icons.trending_down_rounded,
                  const Color(0xFFE16D55),
                  const Color(0xFFFFECE7),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          SizedBox(
            width: double.infinity,
            child: summaryCard(
              'Invested Amount',
              totalInvestedAmount,
              Icons.account_balance_wallet_outlined,
              palette.accent,
              palette.accent.withValues(alpha: 0.10),
            ),
          ),

          const SizedBox(height: 20),

          _buildHomeBudgetWidget(),

          const SizedBox(height: 27),

          sectionHeading('My Accounts', 'All accounts'),
          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: accountCard(
                  'Cash',
                  cashBalance,
                  Icons.payments_outlined,
                  const Color(0xFFF5A623),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: accountCard(
                  'Card',
                  cardBalance,
                  Icons.credit_card_rounded,
                  const Color(0xFF6686D9),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: accountCard(
                  'UPI',
                  upiBalance,
                  Icons.qr_code_rounded,
                  const Color(0xFF9A70CE),
                ),
              ),
            ],
          ),

          const SizedBox(height: 28),

          sectionHeading('Recent Transactions', 'View all'),
          const SizedBox(height: 10),

          ...transactions.take(5).map(transactionTile),

          const SizedBox(height: 24),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: palette.accent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                const Icon(Icons.lightbulb_outline, color: Colors.orange),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Small savings today can make a big difference tomorrow!',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHomeBudgetWidget() {
    final theme = Theme.of(context);
    final budget = _homeBudget;
    final ratio = budget == null || budget.amount <= 0
        ? 0.0
        : (budget.spent / budget.amount).clamp(0.0, 1.0);
    final percent = budget == null || budget.amount <= 0
        ? 0
        : (budget.spent / budget.amount * 100).round();
    final progressColor = percent >= 100
        ? theme.colorScheme.error
        : percent >= 80
        ? Colors.orange.shade700
        : palette.accent;

    return Material(
      color: palette.card,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: _openBudget,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: palette.accent.withValues(alpha: 0.16)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.account_balance_wallet_outlined,
                    color: palette.accent,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'Budget Overview',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: palette.accent,
                      ),
                    ),
                  ),
                  const Icon(Icons.open_in_new_rounded, size: 18),
                ],
              ),
              const SizedBox(height: 12),
              if (_budgetOverviewLoading)
                const LinearProgressIndicator()
              else if (budget == null)
                const Text(
                  'No budget yet. Tap here to create your first budget.',
                )
              else ...[
                Text(
                  budget.name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Spent  ₹${budget.spent.toStringAsFixed(0)}'),
                    Text('Limit  ₹${budget.amount.toStringAsFixed(0)}'),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 10,
                    color: progressColor,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      budget.remaining >= 0
                          ? '₹${budget.remaining.toStringAsFixed(0)} remaining'
                          : '₹${budget.remaining.abs().toStringAsFixed(0)} over limit',
                      style: TextStyle(
                        color: budget.remaining < 0
                            ? theme.colorScheme.error
                            : theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text('$percent%'),
                  ],
                ),
              ],
              const SizedBox(height: 5),
              Text(
                'Tap to open Budget',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget summaryCard(
    String title,
    double amount,
    IconData icon,
    Color color,
    Color background,
  ) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: background,
            child: Icon(icon, color: color, size: 21),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '$currency${amount.toStringAsFixed(0)}',
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget accountCard(String title, double amount, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 17),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 25),
          const SizedBox(height: 9),
          Text(
            title,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 5),
          FittedBox(
            child: Text(
              '$currency${amount.toStringAsFixed(0)}',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget sectionHeading(String title, String action) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: palette.accent,
          ),
        ),
        TextButton(
          onPressed: action == 'View all'
              ? () => setState(() => selectedIndex = 1)
              : null,
          child: Text(action, style: TextStyle(color: palette.accent)),
        ),
      ],
    );
  }

  Future<void> _deleteTransaction(Transaction transaction) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Move transaction to Trash?'),
        content: Text(
          '"${transaction.title}" will be moved to Trash. '
          'You can restore it within your selected retention period.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Move to Trash'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      if (transaction.isInvestment) {
        await _investmentRepository.deleteActivity(transaction.id);
      } else {
        await _transactionRepository.deleteTransaction(transaction.id);
      }
      await _loadFinanceData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transaction moved to Trash.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete transaction: $error')),
      );
    }
  }

  void _toggleTransactionSelection(Transaction transaction) {
    setState(() {
      _transactionSelectionMode = true;
      if (_selectedTransactionIds.contains(transaction.id)) {
        _selectedTransactionIds.remove(transaction.id);
      } else {
        _selectedTransactionIds.add(transaction.id);
      }
      if (_selectedTransactionIds.isEmpty) _transactionSelectionMode = false;
    });
  }

  void _clearTransactionSelection() {
    setState(() {
      _selectedTransactionIds.clear();
      _transactionSelectionMode = false;
    });
  }

  void _selectAllVisibleTransactions(List<Transaction> items) {
    setState(() {
      _transactionSelectionMode = true;
      _selectedTransactionIds
        ..clear()
        ..addAll(
          items.where((item) => !item.isInvestment).map((item) => item.id),
        );
      if (_selectedTransactionIds.isEmpty) {
        _transactionSelectionMode = false;
      }
    });
  }

  Future<void> _deleteSelectedTransactions() async {
    final count = _selectedTransactionIds.length;
    if (count == 0) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Move $count transactions to Trash?'),
        content: Text(
          'All $count selected transactions will be moved to Trash. You can restore them during the retention period.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Move to Trash'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _transactionRepository.deleteTransactions(
        _selectedTransactionIds.toList(),
      );
      _clearTransactionSelection();
      await _loadFinanceData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$count transactions moved to Trash.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not move selected transactions: $error')),
      );
    }
  }

  Future<void> _editEmergencyTransaction(Transaction transaction) async {
    try {
      final existing = await _transactionRepository.getTransactionById(
        transaction.id,
      );
      if (existing == null || !mounted) return;

      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: palette.card,
        builder: (sheetContext) => AddEmergencyTransactionSheet(
          initialTransaction: existing,
          onSave:
              ({
                required String title,
                required String category,
                required String method,
                required double amount,
                required String reason,
              }) async {
                final accountType = _accountTypeForMethod(method);
                final account = _accountsByType[accountType];
                if (account == null) {
                  throw StateError('Could not find the $accountType account.');
                }

                final updated = FinanceTransaction(
                  id: existing.id,
                  accountId: account.id,
                  title: title,
                  category: category,
                  paymentMethod: method,
                  amount: amount,
                  isIncome: false,
                  date: existing.date,
                  description: existing.description,
                  isEmergency: true,
                  emergencyReason: reason,
                );

                await _transactionRepository.updateTransaction(updated);
                await _loadFinanceData();
              },
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not edit emergency payment: $error')),
      );
    }
  }

  String _formatTransactionTime(DateTime date) {
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  String _formatTransactionDate(DateTime date) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    if (day == today) return 'TODAY';
    if (day == today.subtract(const Duration(days: 1))) return 'YESTERDAY';
    return '${date.day} ${months[date.month - 1].toUpperCase()} ${date.year}';
  }

  Future<void> _pickTransactionDateRangeFilter() async {
    final now = DateTime.now();
    final initialStart = _transactionDateRangeFilter?.start ?? now;
    final initialEnd = _transactionDateRangeFilter?.end ?? now;
    DateTimeRange? selectedRange = DateTimeRange(
      start: initialStart,
      end: initialEnd.isBefore(initialStart) ? initialStart : initialEnd,
    );

    final picked = await showDialog<DateTimeRange>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 24,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 430,
                  maxHeight: 590,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Select date range',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Close',
                            onPressed: () => Navigator.pop(dialogContext),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      if (selectedRange != null)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '${_formatFilterDate(selectedRange!.start)}'
                            '  –  ${_formatFilterDate(selectedRange!.end)}',
                            style: TextStyle(
                              color: palette.accent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.calendar_today_outlined),
                              label: Text(
                                selectedRange == null
                                    ? 'From date'
                                    : 'From: ${_formatFilterDate(selectedRange!.start)}',
                                overflow: TextOverflow.ellipsis,
                              ),
                              onPressed: () async {
                                final date = await showDatePicker(
                                  context: dialogContext,
                                  initialDate: selectedRange?.start ?? now,
                                  firstDate: DateTime(2000),
                                  lastDate: DateTime(now.year + 10),
                                  helpText: 'Select start date',
                                );
                                if (date == null) return;
                                setDialogState(() {
                                  final start = DateTime(
                                    date.year,
                                    date.month,
                                    date.day,
                                  );
                                  final end = selectedRange?.end ?? start;
                                  selectedRange = DateTimeRange(
                                    start: start,
                                    end: end.isBefore(start) ? start : end,
                                  );
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.event_outlined),
                              label: Text(
                                selectedRange == null
                                    ? 'To date'
                                    : 'To: ${_formatFilterDate(selectedRange!.end)}',
                                overflow: TextOverflow.ellipsis,
                              ),
                              onPressed: () async {
                                final date = await showDatePicker(
                                  context: dialogContext,
                                  initialDate:
                                      selectedRange?.end ??
                                      selectedRange?.start ??
                                      now,
                                  firstDate: DateTime(2000),
                                  lastDate: DateTime(now.year + 10),
                                  helpText: 'Select end date',
                                );
                                if (date == null) return;
                                setDialogState(() {
                                  final end = DateTime(
                                    date.year,
                                    date.month,
                                    date.day,
                                  );
                                  final start = selectedRange?.start ?? end;
                                  selectedRange = DateTimeRange(
                                    start: start.isAfter(end) ? end : start,
                                    end: end,
                                  );
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.pop(dialogContext),
                            child: const Text('CANCEL'),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: selectedRange == null
                                ? null
                                : () => Navigator.pop(
                                    dialogContext,
                                    selectedRange,
                                  ),
                            child: const Text('APPLY'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (picked == null || !mounted) return;
    setState(() {
      _transactionDateRangeFilter = DateTimeRange(
        start: DateTime(
          picked.start.year,
          picked.start.month,
          picked.start.day,
        ),
        end: DateTime(picked.end.year, picked.end.month, picked.end.day),
      );
    });
    _clearTransactionSelection();
  }

  String _formatFilterDate(DateTime date) {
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
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  List<Transaction> _filteredTransactions() {
    final items = transactions.where((transaction) {
      if (_transactionDateRangeFilter != null) {
        final transactionDay = DateTime(
          transaction.date.year,
          transaction.date.month,
          transaction.date.day,
        );
        final rangeStart = _transactionDateRangeFilter!.start;
        final rangeEnd = _transactionDateRangeFilter!.end;
        if (transactionDay.isBefore(rangeStart) ||
            transactionDay.isAfter(rangeEnd)) {
          return false;
        }
      }
      switch (_transactionFilter) {
        case 'Income':
          return transaction.isIncome && !transaction.isEmergency;
        case 'Expense':
          return !transaction.isIncome && !transaction.isEmergency;
        case 'Emergency':
          return transaction.isEmergency;
        case 'Investment':
          return transaction.isInvestment;
        default:
          return true;
      }
    }).toList();
    items.sort((a, b) => b.date.compareTo(a.date));
    return items;
  }

  Widget _transactionDateHeader(
    DateTime date,
    List<Transaction> dayTransactions,
  ) {
    final income = dayTransactions
        .where((t) => t.isIncome && !t.isInvestment)
        .fold<double>(0, (sum, t) => sum + t.amount);
    final expense = dayTransactions
        .where((t) => !t.isIncome)
        .fold<double>(0, (sum, t) => sum + t.amount);
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _formatTransactionDate(date),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: palette.accent,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${dayTransactions.length} transaction${dayTransactions.length == 1 ? '' : 's'}',
                  style: TextStyle(
                    fontSize: 11,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (income > 0)
            Text(
              '+$currency${income.toStringAsFixed(0)}',
              style: const TextStyle(
                color: Color(0xFF159B70),
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          if (income > 0 && expense > 0) const SizedBox(width: 9),
          if (expense > 0)
            Text(
              '-$currency${expense.toStringAsFixed(0)}',
              style: const TextStyle(
                color: Color(0xFFE16D55),
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
        ],
      ),
    );
  }

  Widget transactionTile(Transaction transaction, {bool selectable = true}) {
    final color = transaction.isInvestment
        ? (transaction.isIncome
              ? const Color(0xFF159B70)
              : const Color(0xFFE16D55))
        : (transaction.isIncome
              ? const Color(0xFF159B70)
              : const Color(0xFFE16D55));

    final icons = {
      'Food': Icons.restaurant_rounded,
      'Travel': Icons.directions_bus_rounded,
      'Personal': Icons.account_circle_outlined,
      'Work': Icons.work_outline_rounded,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          if (selectable && _transactionSelectionMode)
            Checkbox(
              value: _selectedTransactionIds.contains(transaction.id),
              onChanged: (_) => _toggleTransactionSelection(transaction),
            )
          else
            GestureDetector(
              onLongPress: selectable
                  ? () => _toggleTransactionSelection(transaction)
                  : null,
              child: CircleAvatar(
                backgroundColor: color.withValues(alpha: 0.12),
                child: Icon(
                  transaction.isInvestment
                      ? Icons.trending_up_rounded
                      : (icons[transaction.category] ?? Icons.receipt_long),
                  color: color,
                ),
              ),
            ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onLongPress: selectable
                  ? () => _toggleTransactionSelection(transaction)
                  : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    transaction.title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${transaction.category} • ${transaction.method}'
                    '${transaction.isEmergency ? ' • EMERGENCY' : ''}'
                    '${transaction.isInvestment ? ' • INVESTMENT' : ''}',
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatTransactionTime(transaction.date),
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Text(
            '${transaction.isIncome ? '+' : '-'}$currency${transaction.amount.toStringAsFixed(0)}',
            style: TextStyle(fontWeight: FontWeight.bold, color: color),
          ),
          const SizedBox(width: 4),
          if (!transaction.isInvestment &&
              !(_transactionSelectionMode && selectable))
            PopupMenuButton<String>(
              tooltip: 'Transaction options',
              onSelected: (value) {
                if (value == 'edit' && transaction.isEmergency) {
                  _editEmergencyTransaction(transaction);
                } else if (value == 'delete') {
                  _deleteTransaction(transaction);
                }
              },
              itemBuilder: (context) => [
                if (transaction.isEmergency)
                  const PopupMenuItem<String>(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined),
                        SizedBox(width: 10),
                        Text('Edit emergency payment'),
                      ],
                    ),
                  ),
                const PopupMenuItem<String>(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline),
                      SizedBox(width: 10),
                      Text('Move to Trash'),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget buildTransactions() {
    final visibleTransactions = _filteredTransactions();
    final grouped = <DateTime, List<Transaction>>{};
    for (final transaction in visibleTransactions) {
      final date = DateTime(
        transaction.date.year,
        transaction.date.month,
        transaction.date.day,
      );
      grouped.putIfAbsent(date, () => []).add(transaction);
    }
    final dates = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    return SizedBox.expand(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _transactionSelectionMode
                        ? '${_selectedTransactionIds.length} selected'
                        : 'Transactions',
                    style: TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.bold,
                      color: palette.accent,
                    ),
                  ),
                ),
                if (_transactionSelectionMode) ...[
                  TextButton(
                    onPressed: () =>
                        _selectAllVisibleTransactions(visibleTransactions),
                    child: const Text('Select all'),
                  ),
                  IconButton(
                    tooltip: 'Cancel selection',
                    onPressed: _clearTransactionSelection,
                    icon: const Icon(Icons.close),
                  ),
                  IconButton(
                    tooltip: 'Move selected to Trash',
                    onPressed: _deleteSelectedTransactions,
                    icon: const Icon(Icons.delete_outline),
                  ),
                ] else ...[
                  IconButton(
                    tooltip: 'Import bank statement (PDF, Excel, CSV)',
                    onPressed: _openStatementImport,
                    icon: Icon(
                      Icons.upload_file_rounded,
                      color: palette.accent,
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Filter transactions',
                    initialValue: _transactionFilter,
                    onSelected: (value) {
                      if (value == 'Date range') {
                        _pickTransactionDateRangeFilter();
                      } else {
                        setState(() => _transactionFilter = value);
                        _clearTransactionSelection();
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'All',
                        child: Text('All transactions'),
                      ),
                      PopupMenuItem(value: 'Income', child: Text('Income')),
                      PopupMenuItem(value: 'Expense', child: Text('Expense')),
                      PopupMenuItem(
                        value: 'Emergency',
                        child: Text('Emergency'),
                      ),
                      PopupMenuItem(
                        value: 'Investment',
                        child: Text('Investment'),
                      ),
                      PopupMenuDivider(),
                      PopupMenuItem(
                        value: 'Date range',
                        child: Row(
                          children: [
                            Icon(Icons.calendar_today_outlined, size: 18),
                            SizedBox(width: 10),
                            Text('Date range'),
                          ],
                        ),
                      ),
                    ],
                    icon: Icon(
                      Icons.filter_list_rounded,
                      color:
                          _transactionFilter == 'All' &&
                              _transactionDateRangeFilter == null
                          ? null
                          : palette.accent,
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        _selectAllVisibleTransactions(visibleTransactions),
                    child: const Text('Select'),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Keep track of your money.',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            if (_transactionFilter != 'All' ||
                _transactionDateRangeFilter != null)
              Wrap(
                spacing: 8,
                children: [
                  if (_transactionFilter != 'All')
                    InputChip(
                      label: Text(_transactionFilter),
                      onDeleted: () =>
                          setState(() => _transactionFilter = 'All'),
                      deleteIcon: const Icon(Icons.close, size: 16),
                    ),
                  if (_transactionDateRangeFilter != null)
                    InputChip(
                      avatar: const Icon(Icons.date_range, size: 15),
                      label: Text(
                        '${_formatFilterDate(_transactionDateRangeFilter!.start)}'
                        ' – ${_formatFilterDate(_transactionDateRangeFilter!.end)}',
                      ),
                      onDeleted: () =>
                          setState(() => _transactionDateRangeFilter = null),
                      deleteIcon: const Icon(Icons.close, size: 16),
                    ),
                ],
              ),
            if (_isLoadingFinanceData)
              const Center(child: CircularProgressIndicator())
            else if (_loadError != null)
              Center(
                child: Column(
                  children: [
                    const Text('Could not load transactions.'),
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: _loadFinanceData,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              )
            else if (visibleTransactions.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: Center(
                  child: Text(
                    transactions.isEmpty
                        ? 'No transactions yet. Tap Add Transaction to get started.'
                        : 'No transactions match this filter.',
                  ),
                ),
              )
            else
              for (final date in dates) ...[
                _transactionDateHeader(date, grouped[date]!),
                ...grouped[date]!.map(
                  (transaction) => transactionTile(
                    transaction,
                    selectable: !transaction.isInvestment,
                  ),
                ),
              ],
          ],
        ),
      ),
    );
  }

  Widget buildAnalysis() {
    final maxAmount = monthlyIncome > monthlyExpense
        ? monthlyIncome
        : monthlyExpense;
    final maxOverall = overallIncome > overallExpense
        ? overallIncome
        : overallExpense;
    final analysisItems = transactions
        .map<AnalysisTransactionData>(
          (t) => (
            date: t.date,
            amount: t.amount,
            isIncome: t.isIncome,
            category: t.category,
            isEmergency: t.isEmergency,
            isInvestment: t.isInvestment,
          ),
        )
        .toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Financial Analysis',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: palette.accent,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: summaryCard(
                  'Monthly Savings',
                  monthlyIncome - monthlyExpense,
                  Icons.calendar_today_outlined,
                  palette.accent,
                  const Color(0xFFE4F4EC),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: summaryCard(
                  'Overall Savings',
                  overallIncome - overallExpense,
                  Icons.savings_outlined,
                  const Color(0xFF159B70),
                  const Color(0xFFE4F4EC),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: summaryCard(
                  'Invested Amount',
                  totalInvestedAmount,
                  Icons.account_balance_wallet_outlined,
                  palette.accent,
                  palette.accent.withValues(alpha: 0.10),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const Text(
            'This Month • Income vs Expenses',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
          ),
          const SizedBox(height: 14),
          analysisBar('Monthly Income', monthlyIncome, maxAmount, const Color(0xFF159B70)),
          const SizedBox(height: 14),
          analysisBar('Monthly Expenses', monthlyExpense, maxAmount, const Color(0xFFE16D55)),
          const SizedBox(height: 20),
          const Text(
            'Overall (All Time) • Income vs Expenses',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
          ),
          const SizedBox(height: 14),
          analysisBar('Overall Income', overallIncome, maxOverall, const Color(0xFF159B70)),
          const SizedBox(height: 14),
          analysisBar('Overall Expenses', overallExpense, maxOverall, const Color(0xFFE16D55)),
          const SizedBox(height: 24),
          FinancialAnalysisCharts(
            transactions: analysisItems,
            accentColor: palette.accent,
            cardColor: palette.card,
            chartColor: palette.chart,
            currency: currency,
          ),
          const SizedBox(height: 24),
          const Text(
            'Expense Categories',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          const SizedBox(height: 14),
          ..._buildCategoryRows(),
        ],
      ),
    );
  }

  List<Widget> _buildCategoryRows() {
    final totals = <String, double>{};
    for (final transaction in transactions) {
      if (!transaction.isIncome) {
        final categoryLabel = transaction.isInvestment
            ? 'Investment • ${transaction.category}'
            : transaction.category;
        totals.update(
          categoryLabel,
          (value) => value + transaction.amount,
          ifAbsent: () => transaction.amount,
        );
      }
    }
    if (totals.isEmpty) {
      return [
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text(
            'No expense categories yet. Add a transaction to see your breakdown.',
          ),
        ),
      ];
    }
    final sorted = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.map((entry) {
      final color =
          Colors.primaries[entry.key.hashCode.abs() % Colors.primaries.length];
      return categoryRow(
        entry.key,
        Icons.category_outlined,
        '$currency${entry.value.toStringAsFixed(0)}',
        color,
      );
    }).toList();
  }

  Widget analysisBar(String title, double amount, double max, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title),
            Text('$currency${amount.toStringAsFixed(0)}'),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: LinearProgressIndicator(
            value: max <= 0 ? 0 : amount / max,
            minHeight: 12,
            backgroundColor: palette.chart.withValues(alpha: 0.14),
            color: color,
          ),
        ),
      ],
    );
  }

  Widget categoryRow(String title, IconData icon, String amount, Color color) {
    return Material(
      color: palette.card,
      borderRadius: BorderRadius.circular(12),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.12),
          child: Icon(icon, color: color),
        ),
        title: Text(title),
        trailing: Text(
          amount,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  String _calendarMonthLabel(DateTime date) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${months[date.month - 1]} ${date.year}';
  }

  String _calendarCompactAmount(double amount) {
    final absolute = amount.abs();

    if (absolute >= 10000000) {
      return '₹${(absolute / 10000000).toStringAsFixed(1)}Cr';
    }

    if (absolute >= 100000) {
      return '₹${(absolute / 100000).toStringAsFixed(1)}L';
    }

    if (absolute >= 1000) {
      return '₹${(absolute / 1000).toStringAsFixed(1)}k';
    }

    return absolute.toStringAsFixed(0);
  }

  List<Transaction> _calendarTransactionsForDay(DateTime day) {
    final normalized = DateUtils.dateOnly(day);
    final result = transactions
        .where(
          (transaction) => DateUtils.dateOnly(transaction.date) == normalized,
        )
        .toList();
    result.sort((a, b) => b.date.compareTo(a.date));
    return result;
  }

  Map<String, double> _calendarTotals(Iterable<Transaction> items) {
    var income = 0.0;
    var expense = 0.0;
    var investmentBuy = 0.0;
    var investmentSell = 0.0;

    for (final item in items) {
      if (item.isInvestment) {
        if (item.isIncome) {
          investmentSell += item.amount;
        } else {
          investmentBuy += item.amount;
        }
      } else if (item.isIncome) {
        income += item.amount;
      } else {
        expense += item.amount;
      }
    }

    return {
      'income': income,
      'expense': expense,
      'investmentBuy': investmentBuy,
      'investmentSell': investmentSell,
      'net': income + investmentSell - expense - investmentBuy,
    };
  }

  Widget _calendarSummaryCard(String label, double amount, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            '$currency${amount.toStringAsFixed(0)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildCalendar() {
    final monthStart = DateTime(_calendarMonth.year, _calendarMonth.month, 1);
    final daysInMonth = DateTime(
      _calendarMonth.year,
      _calendarMonth.month + 1,
      0,
    ).day;
    // Dart weekday: Monday=1 ... Sunday=7. Calendar starts on Sunday.
    final leadingDays = monthStart.weekday % 7;
    final cellCount = ((leadingDays + daysInMonth + 6) ~/ 7) * 7;
    final monthTransactions = transactions
        .where(
          (item) =>
              item.date.year == _calendarMonth.year &&
              item.date.month == _calendarMonth.month,
        )
        .toList();
    final monthTotals = _calendarTotals(monthTransactions);
    final selectedTransactions = _calendarTransactionsForDay(
      _calendarSelectedDate,
    );
    final selectedTotals = _calendarTotals(selectedTransactions);
    final today = DateUtils.dateOnly(DateTime.now());
    final weekdayLabels = const ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Calendar',
                      style: TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.bold,
                        color: palette.accent,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Track your daily money activity.',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () => setState(() {
                  _calendarMonth = DateTime(today.year, today.month);
                  _calendarSelectedDate = today;
                }),
                icon: const Icon(Icons.today_outlined, size: 17),
                label: const Text('Today'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: palette.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Theme.of(context).dividerColor.withValues(alpha: 0.35),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Previous month',
                      onPressed: () => setState(() {
                        _calendarMonth = DateTime(
                          _calendarMonth.year,
                          _calendarMonth.month - 1,
                        );
                        final lastDay = DateTime(
                          _calendarMonth.year,
                          _calendarMonth.month + 1,
                          0,
                        ).day;
                        _calendarSelectedDate = DateTime(
                          _calendarMonth.year,
                          _calendarMonth.month,
                          _calendarSelectedDate.day.clamp(1, lastDay).toInt(),
                        );
                      }),
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          _calendarMonthLabel(_calendarMonth),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Next month',
                      onPressed: () => setState(() {
                        _calendarMonth = DateTime(
                          _calendarMonth.year,
                          _calendarMonth.month + 1,
                        );
                        final lastDay = DateTime(
                          _calendarMonth.year,
                          _calendarMonth.month + 1,
                          0,
                        ).day;
                        _calendarSelectedDate = DateTime(
                          _calendarMonth.year,
                          _calendarMonth.month,
                          _calendarSelectedDate.day.clamp(1, lastDay).toInt(),
                        );
                      }),
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (final label in weekdayLabels)
                      Expanded(
                        child: Center(
                          child: Text(
                            label,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                for (var week = 0; week < cellCount ~/ 7; week++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Row(
                      // A calendar week sits inside a vertical scroll view,
                      // so its children must not stretch to an unbounded height.
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        for (var weekday = 0; weekday < 7; weekday++)
                          Expanded(
                            child: Builder(
                              builder: (context) {
                                final cellIndex = week * 7 + weekday;
                                final dayNumber = cellIndex - leadingDays + 1;
                                if (dayNumber < 1 || dayNumber > daysInMonth) {
                                  return const SizedBox(height: 62);
                                }
                                final date = DateTime(
                                  _calendarMonth.year,
                                  _calendarMonth.month,
                                  dayNumber,
                                );
                                final dayTransactions =
                                    _calendarTransactionsForDay(date);
                                final totals = _calendarTotals(dayTransactions);
                                final net = totals['net']!;
                                final isSelected =
                                    DateUtils.dateOnly(_calendarSelectedDate) ==
                                    date;
                                final isToday = today == date;
                                final hasActivity = dayTransactions.isNotEmpty;
                                final amountColor = net > 0
                                    ? Colors.green.shade700
                                    : net < 0
                                    ? Colors.deepOrange.shade700
                                    : Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant;
                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 2,
                                  ),
                                  child: Material(
                                    color: isSelected
                                        ? palette.accent.withValues(alpha: 0.15)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(10),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(10),
                                      onTap: () => setState(
                                        () => _calendarSelectedDate = date,
                                      ),
                                      child: Container(
                                        height: 62,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 5,
                                          horizontal: 1,
                                        ),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          border: Border.all(
                                            color: isSelected
                                                ? palette.accent
                                                : isToday
                                                ? palette.accent.withValues(
                                                    alpha: 0.55,
                                                  )
                                                : Colors.transparent,
                                            width: isSelected ? 1.5 : 1,
                                          ),
                                        ),
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.start,
                                          children: [
                                            Text(
                                              '$dayNumber',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight:
                                                    isSelected || isToday
                                                    ? FontWeight.bold
                                                    : FontWeight.w500,
                                                color: isSelected
                                                    ? palette.accent
                                                    : null,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            hasActivity
                                                ? FittedBox(
                                                    fit: BoxFit.scaleDown,
                                                    child: Text(
                                                      '${net > 0
                                                          ? '+'
                                                          : net < 0
                                                          ? '−'
                                                          : ''}$currency${_calendarCompactAmount(net)}',
                                                      maxLines: 1,
                                                      style: TextStyle(
                                                        fontSize: 9,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: amountColor,
                                                      ),
                                                    ),
                                                  )
                                                : const SizedBox.shrink(),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'MONTH SUMMARY',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.1,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 9),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 9,
            mainAxisSpacing: 9,
            childAspectRatio: 1.75,
            children: [
              _calendarSummaryCard(
                'Income',
                monthTotals['income']!,
                Colors.green.shade700,
              ),
              _calendarSummaryCard(
                'Expenses',
                monthTotals['expense']!,
                Colors.deepOrange.shade700,
              ),
              _calendarSummaryCard(
                'Investment BUY',
                monthTotals['investmentBuy']!,
                Colors.deepOrange.shade700,
              ),
              _calendarSummaryCard(
                'Investment SELL',
                monthTotals['investmentSell']!,
                Colors.green.shade700,
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_calendarSelectedDate.day} ${_calendarMonthLabel(_calendarSelectedDate)}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                '${selectedTransactions.length} transaction${selectedTransactions.length == 1 ? '' : 's'}',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 9,
            mainAxisSpacing: 9,
            childAspectRatio: 1.9,
            children: [
              _calendarSummaryCard(
                'Income',
                selectedTotals['income']!,
                Colors.green.shade700,
              ),
              _calendarSummaryCard(
                'Expenses',
                selectedTotals['expense']!,
                Colors.deepOrange.shade700,
              ),
              _calendarSummaryCard(
                'Investment BUY',
                selectedTotals['investmentBuy']!,
                Colors.deepOrange.shade700,
              ),
              _calendarSummaryCard(
                'Investment SELL',
                selectedTotals['investmentSell']!,
                Colors.green.shade700,
              ),
              _calendarSummaryCard(
                'Net cash movement',
                selectedTotals['net']!,
                selectedTotals['net']! >= 0
                    ? Colors.green.shade700
                    : Colors.deepOrange.shade700,
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (selectedTransactions.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
              decoration: BoxDecoration(
                color: palette.card,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.event_available_outlined,
                    size: 30,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 8),
                  const Text('No transactions on this date'),
                  const SizedBox(height: 3),
                  Text(
                    'Choose another date to view activity.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            )
          else
            Column(
              children: [
                for (final transaction in selectedTransactions)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: transactionTile(transaction, selectable: false),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  void showThemeSettings() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (context) => ThemeSettingsSheet(
        controller: widget.controller,
        selectedTab: selectedIndex,
        tabNames: const [
          'Home',
          'Transactions',
          'Analysis',
          'Calendar',
          'Emergency',
          'Investment',
          'Market Watch',
          'More',
        ],
      ),
    );
  }

  Future<void> _openBudget() async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const BudgetScreen()));
    if (mounted) {
      await _loadFinanceData();
      await _loadBudgetOverview();
    }
  }

  Future<void> _openTrash() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog.fullscreen(child: const TrashScreen()),
    );
    await _loadFinanceData();
  }

  Future<void> _openStatementImport() async {
    try {
      final accounts = await _accountRepository.getAccounts();
      final existing = await _transactionRepository.getTransactions();
      if (!mounted) return;
      await startBankStatementImportFlow(
        context: context,
        transactionRepository: _transactionRepository,
        accounts: accounts,
        existingTransactions: existing,
        accentColor: palette.accent,
        cardColor: palette.card,
        chartColor: palette.chart,
        onDatabaseUpdated: _loadFinanceData,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open statement importer: $error')),
      );
    }
  }

  Future<void> _confirmExit() async {
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Exit MyMoney?'),
        content: const Text(
          'Your saved transactions and account data will remain safe. '
          'Are you sure you want to close the app?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Exit'),
          ),
        ],
      ),
    );

    if (shouldExit == true && mounted) {
      await SystemNavigator.pop();
    }
  }

  Widget buildEmergency() {
    final emergencyTransactions =
        transactions.where((item) => item.isEmergency).toList()
          ..sort((a, b) => b.date.compareTo(a.date));
    final total = emergencyTransactions.fold<double>(
      0,
      (sum, item) => sum + item.amount,
    );
    final now = DateTime.now();
    final monthlyTotal = emergencyTransactions
        .where(
          (item) => item.date.year == now.year && item.date.month == now.month,
        )
        .fold<double>(0, (sum, item) => sum + item.amount);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _transactionSelectionMode
                      ? '${_selectedTransactionIds.length} selected'
                      : 'Emergency',
                  style: TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.bold,
                    color: palette.accent,
                  ),
                ),
              ),
              if (_transactionSelectionMode) ...[
                TextButton(
                  onPressed: () =>
                      _selectAllVisibleTransactions(emergencyTransactions),
                  child: const Text('Select all'),
                ),
                IconButton(
                  onPressed: _clearTransactionSelection,
                  icon: const Icon(Icons.close),
                ),
                IconButton(
                  onPressed: _deleteSelectedTransactions,
                  icon: const Icon(Icons.delete_outline),
                ),
              ] else
                TextButton(
                  onPressed: () =>
                      _selectAllVisibleTransactions(emergencyTransactions),
                  child: const Text('Select'),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Urgent payments, kept separate from normal budget spending.',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: palette.accent.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Text(
              'Emergency payments affect your account balance and remain in transaction history and general expense totals, but are excluded from normal budget calculations.',
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: summaryCard(
                  'All-time Emergency',
                  total,
                  Icons.emergency_rounded,
                  palette.accent,
                  palette.accent.withValues(alpha: 0.10),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: summaryCard(
                  'This Month',
                  monthlyTotal,
                  Icons.calendar_month_rounded,
                  const Color(0xFFE16D55),
                  const Color(0xFFFFECE7),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          sectionHeading(
            'Emergency History',
            '${emergencyTransactions.length} records',
          ),
          const SizedBox(height: 10),
          if (_isLoadingFinanceData)
            const Center(child: CircularProgressIndicator())
          else if (_loadError != null)
            Text('Could not load emergency records: $_loadError')
          else if (emergencyTransactions.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: palette.card,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                children: [
                  Icon(Icons.health_and_safety_outlined, size: 42),
                  SizedBox(height: 10),
                  Text(
                    'No emergency payments yet.',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Use Add Emergency to record an urgent payment with its reason.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else
            ...emergencyTransactions.map(
              (item) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  transactionTile(item),
                  if ((item.emergencyReason ?? '').isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                      child: Text(
                        'Reason: ${item.emergencyReason}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget buildInvestment() {
    return InvestmentScreen(
      onChanged: () async {
        await _loadFinanceData();
        await _loadBudgetOverview();
      },
    );
  }

  Widget buildMarketWatch() {
    return const MarketWatchScreen();
  }

  Widget buildMore() {
    final items = [
      ['Bank Statement Import & Analysis', Icons.upload_file_rounded],
      ['Savings Goals', Icons.savings],
      ['Budget', Icons.account_balance_wallet_outlined],
      ['Notes & Reminders', Icons.sticky_note_2],
      ['Reports & Export', Icons.file_download],
      ['Backup & Security', Icons.security],
      ['Settings', Icons.settings],
      ['Feedback', Icons.feedback_outlined],
      ['Trash', Icons.delete_outline],
      ['Exit App', Icons.logout],
    ];

    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        Text(
          'More Features',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: palette.accent,
          ),
        ),
        const SizedBox(height: 18),
        ...items.map(
          (item) => Card(
            color: palette.card,
            elevation: 0,
            child: ListTile(
              leading: Icon(item[1] as IconData, color: palette.accent),
              title: Text(item[0] as String),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                switch (item[0] as String) {
                  case 'Bank Statement Import & Analysis':
                  case 'Reports & Export':
                    _openStatementImport();
                    break;
                  case 'Budget':
                    _openBudget();
                    break;
                  case 'Settings':
                    showThemeSettings();
                    break;
                  case 'Trash':
                    _openTrash();
                    break;
                  case 'Exit App':
                    _confirmExit();
                    break;
                  default:
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('${item[0]} is coming in a later phase.'),
                      ),
                    );
                }
              },
            ),
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: Text(
            'MyMoney • Educational Purpose Only\n'
            'Developer: MyMoney Contributor',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }
}

class ThemeSettingsSheet extends StatefulWidget {
  final ThemeController controller;
  final int selectedTab;
  final List<String> tabNames;

  const ThemeSettingsSheet({
    super.key,
    required this.controller,
    required this.selectedTab,
    required this.tabNames,
  });

  @override
  State<ThemeSettingsSheet> createState() => _ThemeSettingsSheetState();
}

class _ThemeSettingsSheetState extends State<ThemeSettingsSheet> {
  bool applyGlobally = true;

  static const List<Color> swatches = [
    Color(0xFF193B66),
    Color(0xFF176B55),
    Color(0xFF6846A5),
    Color(0xFFB34B63),
    Color(0xFFB36A24),
    Color(0xFF287F91),
    Color(0xFF252B36),
    Color(0xFF8DB7F0),
    Color(0xFF20A477),
    Color(0xFF9875D1),
    Color(0xFFF3F6FA),
    Color(0xFF101A2A),
    Colors.white,
    Color(0xFF1B2A40),
    Color(0xFFE9EEF5),
    Color(0xFF2B3545),
    Color(0xFF3D78B8),
    Color(0xFF63A5F5),
  ];

  ThemePalette get editingPalette => applyGlobally
      ? widget.controller.globalPalette
      : widget.controller.paletteFor(widget.selectedTab);

  int? get targetTab => applyGlobally ? null : widget.selectedTab;

  List<String> get presetNames => [
    ...ThemeController.builtInPresets.keys,
    ...widget.controller.customPresets.keys,
  ];

  Future<void> _chooseColor(String component) async {
    final selected = await showDialog<Color>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Choose $component colour'),
        content: SizedBox(
          width: 320,
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: swatches.map((color) {
              return InkWell(
                onTap: () => Navigator.pop(dialogContext, color),
                borderRadius: BorderRadius.circular(30),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Theme.of(dialogContext).colorScheme.outline,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );

    if (selected != null) {
      widget.controller.setColor(
        component: component,
        color: selected,
        tabIndex: targetTab,
      );
    }
  }

  Future<void> _savePreset() async {
    final nameController = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Save custom preset'),
        content: TextField(
          controller: nameController,
          autofocus: true,
          maxLength: 24,
          decoration: const InputDecoration(
            labelText: 'Preset name',
            hintText: 'e.g. My Navy',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = nameController.text.trim();
              if (value.isNotEmpty) Navigator.pop(dialogContext, value);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    nameController.dispose();

    if (name != null && name.trim().isNotEmpty) {
      widget.controller.saveCustomPreset(name.trim(), editingPalette);
    }
  }

  Widget _colorOption(String label, Color color) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text('$label colours'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 25,
            height: 25,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Theme.of(context).colorScheme.outline),
            ),
          ),
          const SizedBox(width: 10),
          const Icon(Icons.chevron_right),
        ],
      ),
      onTap: () => _chooseColor(label),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final palette = editingPalette;
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              18,
              20,
              MediaQuery.of(context).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Appearance & Themes',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Appearance',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('System'),
                        icon: Icon(Icons.settings_suggest),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('Light'),
                        icon: Icon(Icons.light_mode),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text('Dark'),
                        icon: Icon(Icons.dark_mode),
                      ),
                    ],
                    selected: {widget.controller.mode},
                    onSelectionChanged: (value) =>
                        widget.controller.setMode(value.first),
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'Customization scope',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Apply to all tabs'),
                    subtitle: const Text(
                      'Turn off to customize only the current tab',
                    ),
                    value: applyGlobally,
                    onChanged: (value) => setState(() => applyGlobally = value),
                  ),
                  if (!applyGlobally)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        'Editing: ${widget.tabNames[widget.selectedTab]}',
                      ),
                    ),
                  const SizedBox(height: 8),
                  const Text(
                    'Theme presets',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue:
                        presetNames.contains(widget.controller.activePreset)
                        ? widget.controller.activePreset
                        : null,
                    decoration: const InputDecoration(
                      labelText: 'Choose a preset',
                      hintText: 'Custom colours',
                      border: OutlineInputBorder(),
                    ),
                    items: presetNames
                        .map(
                          (name) =>
                              DropdownMenuItem(value: name, child: Text(name)),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        widget.controller.applyPreset(
                          value,
                          tabIndex: targetTab,
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _savePreset,
                    icon: const Icon(Icons.bookmark_add_outlined),
                    label: const Text('Save current colours as preset'),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Customize colours',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Text and icon colours automatically adapt to keep readable contrast in both Light and Dark modes.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  _colorOption('Accent', palette.accent),
                  _colorOption('Background', palette.background),
                  _colorOption('Card', palette.card),
                  _colorOption('Chart', palette.chart),
                  if (!applyGlobally)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () =>
                            widget.controller.resetTab(widget.selectedTab),
                        icon: const Icon(Icons.restart_alt),
                        label: const Text('Reset this tab to global theme'),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    'Your choices are saved on this device and remain after restarting MyMoney.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class AddEmergencyTransactionSheet extends StatefulWidget {
  final Future<void> Function({
    required String title,
    required String category,
    required String method,
    required double amount,
    required String reason,
  })
  onSave;
  final FinanceTransaction? initialTransaction;

  const AddEmergencyTransactionSheet({
    super.key,
    required this.onSave,
    this.initialTransaction,
  });

  @override
  State<AddEmergencyTransactionSheet> createState() =>
      _AddEmergencyTransactionSheetState();
}

class _AddEmergencyTransactionSheetState
    extends State<AddEmergencyTransactionSheet> {
  final titleController = TextEditingController();
  final amountController = TextEditingController();
  final reasonController = TextEditingController();

  String category = 'Health';
  String method = 'Cash';
  bool isSaving = false;

  final categories = const [
    'Health',
    'Travel',
    'Family',
    'Home',
    'Education',
    'Safety',
    'Other',
  ];
  final methods = const [
    'Cash',
    'Google Pay',
    'PhonePe',
    'FamPay',
    'Other UPI',
    'Debit Card',
    'Credit Card',
  ];

  @override
  void initState() {
    super.initState();
    final item = widget.initialTransaction;
    if (item != null) {
      titleController.text = item.title;
      amountController.text = item.amount.toStringAsFixed(2);
      reasonController.text = item.emergencyReason ?? '';
      category = categories.contains(item.category) ? item.category : 'Other';
      method = methods.contains(item.paymentMethod)
          ? item.paymentMethod
          : 'Other UPI';
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    amountController.dispose();
    reasonController.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final title = titleController.text.trim();
    final amount = double.tryParse(amountController.text.trim());
    final reason = reasonController.text.trim();

    if (title.isEmpty || amount == null || amount <= 0 || reason.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Enter a description, valid amount and emergency reason.',
          ),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          widget.initialTransaction == null
              ? 'Confirm emergency payment'
              : 'Confirm emergency update',
        ),
        content: Text(
          '${widget.initialTransaction == null ? 'Save' : 'Update'} ₹${amount.toStringAsFixed(2)} as an emergency payment?\n\nReason: $reason',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Review'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              widget.initialTransaction == null
                  ? 'Confirm & Save'
                  : 'Confirm & Update',
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => isSaving = true);
    try {
      await widget.onSave(
        title: title,
        category: category,
        method: method,
        amount: amount,
        reason: reason,
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      setState(() => isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save emergency payment: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 22,
        right: 22,
        top: 22,
        bottom: MediaQuery.of(context).viewInsets.bottom + 22,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.initialTransaction == null
                  ? 'Add Emergency Payment'
                  : 'Edit Emergency Payment',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'This payment affects your account balance but is excluded from normal budget spending.',
            ),
            const SizedBox(height: 18),
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: 'Payment description',
                hintText: 'e.g. Hospital bill',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Amount (₹)',
                prefixText: '₹ ',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: category,
              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
              ),
              items: categories
                  .map(
                    (value) =>
                        DropdownMenuItem(value: value, child: Text(value)),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => category = value);
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: method,
              decoration: const InputDecoration(
                labelText: 'Payment method',
                border: OutlineInputBorder(),
              ),
              items: methods
                  .map(
                    (value) =>
                        DropdownMenuItem(value: value, child: Text(value)),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => method = value);
              },
            ),
            const SizedBox(height: 14),
            TextField(
              controller: reasonController,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Why is this an emergency? (Required)',
                hintText: 'Enter a brief reason',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton.icon(
                onPressed: isSaving ? null : save,
                icon: isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  isSaving
                      ? (widget.initialTransaction == null
                            ? 'Saving...'
                            : 'Updating...')
                      : (widget.initialTransaction == null
                            ? 'Save Emergency Payment'
                            : 'Update Emergency Payment'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AddTransactionSheet extends StatefulWidget {
  final Future<void> Function({
    required String title,
    required String category,
    required String method,
    required double amount,
    required bool isIncome,
  })
  onSave;

  const AddTransactionSheet({super.key, required this.onSave});

  @override
  State<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<AddTransactionSheet> {
  final titleController = TextEditingController();
  final amountController = TextEditingController();

  bool isIncome = false;
  String category = 'Food';
  String method = 'Cash';

  final categories = [
    'Food',
    'Travel',
    'Shopping',
    'Clothing',
    'Friends',
    'Education',
    'Health',
    'Personal',
    'Salary',
    'Business',
    'Other',
  ];

  final methods = [
    'Cash',
    'Google Pay',
    'PhonePe',
    'FamPay',
    'Other UPI',
    'Debit Card',
    'Credit Card',
  ];

  @override
  void dispose() {
    titleController.dispose();
    amountController.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final title = titleController.text.trim();
    final amount = double.tryParse(amountController.text.trim());

    if (title.isEmpty || amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid description and amount.'),
        ),
      );
      return;
    }

    try {
      await widget.onSave(
        title: title,
        category: category,
        method: method,
        amount: amount,
        isIncome: isIncome,
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save transaction: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 22,
        right: 22,
        top: 22,
        bottom: MediaQuery.of(context).viewInsets.bottom + 22,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Add Transaction',
              style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),

            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: false,
                  label: Text('Expense'),
                  icon: Icon(Icons.arrow_upward),
                ),
                ButtonSegment(
                  value: true,
                  label: Text('Income'),
                  icon: Icon(Icons.arrow_downward),
                ),
              ],
              selected: {isIncome},
              onSelectionChanged: (value) {
                setState(() => isIncome = value.first);
              },
            ),

            const SizedBox(height: 18),

            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: 'Description',
                hintText: 'e.g. Lunch, Salary, Travel',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 14),

            TextField(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Amount (₹)',
                prefixText: '₹ ',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 14),

            DropdownButtonFormField<String>(
              initialValue: category,
              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
              ),
              items: categories.map((value) {
                return DropdownMenuItem(value: value, child: Text(value));
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => category = value);
                }
              },
            ),

            const SizedBox(height: 14),

            DropdownButtonFormField<String>(
              initialValue: method,
              decoration: const InputDecoration(
                labelText: 'Payment Method',
                border: OutlineInputBorder(),
              ),
              items: methods.map((value) {
                return DropdownMenuItem(value: value, child: Text(value));
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => method = value);
                }
              },
            ),

            const SizedBox(height: 22),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                ),
                onPressed: save,
                child: const Text(
                  'Save Transaction',
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
