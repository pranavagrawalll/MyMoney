import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/savings_goal.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/repositories/budget_repository.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/dashboard_layouts/analytics_suite_layout.dart';
import 'package:mymoney/widgets/dashboard_layouts/clean_bento_layout.dart';
import 'package:mymoney/widgets/dashboard_layouts/dashboard_shared_widgets.dart';
import 'package:mymoney/widgets/dashboard_layouts/portal_glass_layout.dart';
import 'package:mymoney/widgets/dashboard_layouts/split_summary_layout.dart';
import 'package:mymoney/widgets/app_animations.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:mymoney/services/transaction_template_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OverviewScreen extends StatefulWidget {
  final ThemePalette palette;
  final DashboardLayoutPreset layoutPreset;
  final String currency;
  final bool isLoading;
  final String? loadError;
  final double totalBalance;
  final double monthlyIncome;
  final double monthlyExpense;
  final double? overallIncome;
  final double? overallExpense;
  final double totalInvestedAmount;
  final double cashBalance;
  final double cardBalance;
  final double upiBalance;
  final double totalLentReceivable;
  final double totalBorrowedPayable;
  final double totalSafekeepingGiven;
  final double totalSafekeepingTaken;
  final List<FinanceAccount> accounts;
  final BudgetRecord? homeBudget;
  final bool budgetOverviewLoading;
  final SavingsGoal? savingsGoal;
  final List<Transaction> recentTransactions;
  final VoidCallback onRetry;
  final VoidCallback onAddTransaction;
  final VoidCallback onAddEmergency;
  final VoidCallback onTransfer;
  final VoidCallback onManageAccounts;
  final VoidCallback onImportStatement;
  final VoidCallback onOpenBudget;
  final VoidCallback onOpenRefunds;
  final VoidCallback onOpenAutopay;
  final VoidCallback onViewAllTransactions;
  final VoidCallback onOpenInvestment;
  final VoidCallback onOpenLiveMarkets;
  final VoidCallback? onOpenLending;
  final VoidCallback? onOpenSafekeeping;
  final void Function({
    String? category,
    String? method,
    String? title,
    bool isIncome,
  })?
  onQuickAddTransaction;
  final Future<void> Function({
    String? id,
    required String name,
    required double targetAmount,
    required double savedAmount,
    DateTime? targetDate,
  })?
  onSaveSavingsGoal;
  final VoidCallback? onOpenCustomizeLayout;
  final Future<void> Function(Transaction) onEditEmergency;
  final Future<void> Function(Transaction) onDeleteTransaction;
  final Future<void> Function(TransactionTemplate)? onTriggerTemplate;
  final bool showSavedTemplates;

  const OverviewScreen({
    super.key,
    required this.palette,
    this.layoutPreset = DashboardLayoutPreset.cleanBento,
    required this.currency,
    required this.isLoading,
    required this.loadError,
    required this.totalBalance,
    required this.monthlyIncome,
    required this.monthlyExpense,
    this.overallIncome,
    this.overallExpense,
    required this.totalInvestedAmount,
    required this.cashBalance,
    required this.cardBalance,
    required this.upiBalance,
    this.totalLentReceivable = 0,
    this.totalBorrowedPayable = 0,
    this.totalSafekeepingGiven = 0,
    this.totalSafekeepingTaken = 0,
    this.accounts = const [],
    required this.homeBudget,
    required this.budgetOverviewLoading,
    this.savingsGoal,
    required this.recentTransactions,
    required this.onRetry,
    required this.onAddTransaction,
    required this.onAddEmergency,
    required this.onTransfer,
    required this.onManageAccounts,
    required this.onImportStatement,
    required this.onOpenBudget,
    required this.onOpenRefunds,
    required this.onOpenAutopay,
    required this.onViewAllTransactions,
    required this.onOpenInvestment,
    required this.onOpenLiveMarkets,
    this.onOpenLending,
    this.onOpenSafekeeping,
    this.onQuickAddTransaction,
    this.onSaveSavingsGoal,
    this.onOpenCustomizeLayout,
    required this.onEditEmergency,
    required this.onDeleteTransaction,
    this.onTriggerTemplate,
    this.showSavedTemplates = true,
  });

  @override
  State<OverviewScreen> createState() => _OverviewScreenState();
}

class _OverviewScreenState extends State<OverviewScreen> {
  static const _scopePrefKey = 'mymoney_home_scope_v1';
  DashboardScope _scope = DashboardScope.monthly;

  @override
  void initState() {
    super.initState();
    _loadScope();
  }

  Future<void> _loadScope() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = AccountStorageService.instance.scopedPrefKey(_scopePrefKey);
      final saved = prefs.getString(key);
      if (saved == 'overall' && mounted) {
        setState(() => _scope = DashboardScope.overall);
      }
    } catch (_) {}
  }

  Future<void> _setScope(DashboardScope next) async {
    if (_scope == next) return;
    setState(() => _scope = next);
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = AccountStorageService.instance.scopedPrefKey(_scopePrefKey);
      await prefs.setString(key, next.name);
    } catch (_) {}
  }

  double get _computedOverallIncome {
    if (widget.overallIncome != null) return widget.overallIncome!;
    final sum = widget.recentTransactions
        .where((t) => t.isIncome && !t.isTransfer)
        .fold<double>(0, (s, t) => s + t.amount);
    return sum > 0 ? sum : widget.monthlyIncome;
  }

  double get _computedOverallExpense {
    if (widget.overallExpense != null) return widget.overallExpense!;
    final sum = widget.recentTransactions
        .where((t) => !t.isIncome && !t.isTransfer)
        .fold<double>(0, (s, t) => s + t.amount);
    return sum > 0 ? sum : widget.monthlyExpense;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = widget.palette;
    final layoutPreset = widget.layoutPreset;
    final currency = widget.currency;
    final isLoading = widget.isLoading;
    final loadError = widget.loadError;
    final totalBalance = widget.totalBalance;
    final monthlyIncome = widget.monthlyIncome;
    final monthlyExpense = widget.monthlyExpense;
    final totalInvestedAmount = widget.totalInvestedAmount;
    final cashBalance = widget.cashBalance;
    final cardBalance = widget.cardBalance;
    final upiBalance = widget.upiBalance;
    final totalLentReceivable = widget.totalLentReceivable;
    final totalBorrowedPayable = widget.totalBorrowedPayable;
    final totalSafekeepingGiven = widget.totalSafekeepingGiven;
    final totalSafekeepingTaken = widget.totalSafekeepingTaken;
    final accounts = widget.accounts;
    final homeBudget = widget.homeBudget;
    final budgetOverviewLoading = widget.budgetOverviewLoading;
    final savingsGoal = widget.savingsGoal;
    final recentTransactions = widget.recentTransactions;
    final onRetry = widget.onRetry;
    final onAddTransaction = widget.onAddTransaction;
    final onAddEmergency = widget.onAddEmergency;
    final onTransfer = widget.onTransfer;
    final onManageAccounts = widget.onManageAccounts;
    final onImportStatement = widget.onImportStatement;
    final onOpenBudget = widget.onOpenBudget;
    final onOpenRefunds = widget.onOpenRefunds;
    final onOpenAutopay = widget.onOpenAutopay;
    final onViewAllTransactions = widget.onViewAllTransactions;
    final onOpenInvestment = widget.onOpenInvestment;
    final onOpenLiveMarkets = widget.onOpenLiveMarkets;
    final onOpenLending = widget.onOpenLending;
    final onOpenSafekeeping = widget.onOpenSafekeeping;
    final onQuickAddTransaction = widget.onQuickAddTransaction;
    final onSaveSavingsGoal = widget.onSaveSavingsGoal;
    final onOpenCustomizeLayout = widget.onOpenCustomizeLayout;
    final onEditEmergency = widget.onEditEmergency;
    final onDeleteTransaction = widget.onDeleteTransaction;
    final onTriggerTemplate = widget.onTriggerTemplate;
    final showSavedTemplates = widget.showSavedTemplates;

    if (isLoading) {
      return const SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(22, 12, 22, 108),
        child: DashboardLoadingSkeleton(),
      );
    }
    if (loadError != null) {
      final l10n = AppLocalizations.of(context);
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 42),
              const SizedBox(height: 12),
              Text(l10n.overviewLoadError),
              const SizedBox(height: 8),
              Text(loadError, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(onPressed: onRetry, child: Text(l10n.autopayRetry)),
            ],
          ),
        ),
      );
    }

    final viewData = DashboardViewData(
      palette: palette,
      currency: currency,
      totalBalance: totalBalance,
      monthlyIncome: monthlyIncome,
      monthlyExpense: monthlyExpense,
      overallIncome: _computedOverallIncome,
      overallExpense: _computedOverallExpense,
      scope: _scope,
      totalInvestedAmount: totalInvestedAmount,
      cashBalance: cashBalance,
      cardBalance: cardBalance,
      upiBalance: upiBalance,
      totalLentReceivable: totalLentReceivable,
      totalBorrowedPayable: totalBorrowedPayable,
      totalSafekeepingGiven: totalSafekeepingGiven,
      totalSafekeepingTaken: totalSafekeepingTaken,
      accounts: accounts,
      homeBudget: homeBudget,
      budgetOverviewLoading: budgetOverviewLoading,
      recentTransactions: recentTransactions,
      savingsGoal: savingsGoal,
      onAddTransaction: onAddTransaction,
      onAddEmergency: onAddEmergency,
      onTransfer: onTransfer,
      onManageAccounts: onManageAccounts,
      onImportStatement: onImportStatement,
      onOpenBudget: onOpenBudget,
      onOpenRefunds: onOpenRefunds,
      onOpenAutopay: onOpenAutopay,
      onViewAllTransactions: onViewAllTransactions,
      onOpenInvestment: onOpenInvestment,
      onOpenLiveMarkets: onOpenLiveMarkets,
      onOpenLending: onOpenLending,
      onOpenSafekeeping: onOpenSafekeeping,
      onQuickAddTransaction: onQuickAddTransaction,
      onSaveSavingsGoal: onSaveSavingsGoal,
      onEditEmergency: onEditEmergency,
      onDeleteTransaction: onDeleteTransaction,
      onTriggerTemplate: onTriggerTemplate,
      showSavedTemplates: showSavedTemplates,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 780;
        final splitWide = constraints.maxWidth >= 860;

        final layoutWidget = switch (layoutPreset) {
          DashboardLayoutPreset.cleanBento => CleanBentoDashboardLayout(
            data: viewData,
            wide: wide,
          ),
          DashboardLayoutPreset.portalGlass => PortalGlassDashboardLayout(
            data: viewData,
            wide: wide,
          ),
          DashboardLayoutPreset.analyticsSuite => AnalyticsSuiteDashboardLayout(
            data: viewData,
            wide: wide,
          ),
          DashboardLayoutPreset.splitSummary => SplitSummaryDashboardLayout(
            data: viewData,
            wide: splitWide,
          ),
        };

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 108),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 10,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              AppLocalizations.of(context).goodDayGreeting,
                              style: TextStyle(
                                fontSize: 27,
                                fontWeight: FontWeight.bold,
                                color: palette.accent,
                              ),
                            ),
                            DashboardStreakPill(data: viewData),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppLocalizations.of(context)
                              .financialOverviewSubtitle,
                          style: TextStyle(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (onOpenCustomizeLayout != null && wide)
                    Tooltip(
                      message: AppLocalizations.of(context)
                          .themeSwitchDashboardLayoutTooltip,
                      child: LiquidGlassPillSurface(
                        tintColor: palette.card,
                        accentColor: palette.accent,
                        child: ActionChip(
                          avatar: Icon(
                            layoutPreset.icon,
                            size: 16,
                            color: LiquidGlassScope.of(context) &&
                                    theme.brightness == Brightness.dark
                                ? Colors.white
                                : palette.accent,
                          ),
                          label: Text(
                            layoutPreset.localizedLabel(
                              AppLocalizations.of(context),
                            ),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: LiquidGlassScope.of(context)
                                  ? FontWeight.w600
                                  : null,
                              color: LiquidGlassScope.of(context)
                                  ? (theme.brightness == Brightness.dark
                                        ? Colors.white
                                        : theme.colorScheme.onSurface)
                                  : null,
                            ),
                          ),
                          color: LiquidGlassScope.of(context)
                              ? const WidgetStatePropertyAll(Colors.transparent)
                              : null,
                          backgroundColor: LiquidGlassScope.of(context)
                              ? Colors.transparent
                              : null,
                          surfaceTintColor: LiquidGlassScope.of(context)
                              ? Colors.transparent
                              : null,
                          elevation: LiquidGlassScope.of(context) ? 0 : null,
                          pressElevation:
                              LiquidGlassScope.of(context) ? 0 : null,
                          side: LiquidGlassScope.of(context)
                              ? BorderSide.none
                              : null,
                          onPressed: onOpenCustomizeLayout,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SegmentedButton<DashboardScope>(
                    key: const ValueKey('home_scope_switcher'),
                    showSelectedIcon: false,
                    style: SegmentedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      selectedBackgroundColor: palette.accent.withValues(
                        alpha: 0.16,
                      ),
                      selectedForegroundColor: palette.accent,
                    ),
                    segments: const [
                      ButtonSegment(
                        value: DashboardScope.monthly,
                        icon: Icon(Icons.calendar_view_month_rounded, size: 15),
                        label: Text('Monthly'),
                      ),
                      ButtonSegment(
                        value: DashboardScope.overall,
                        icon: Icon(Icons.all_inclusive_rounded, size: 15),
                        label: Text('Overall'),
                      ),
                    ],
                    selected: {_scope},
                    onSelectionChanged: (sel) => _setScope(sel.first),
                  ),
                  Text(
                    _scope == DashboardScope.overall
                        ? 'Showing all-time Income & Expenses with Total Balance'
                        : 'Total Balance is overall • Income & Expenses are this month',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              layoutWidget,
              const SizedBox(height: 16),
              DashboardCommitmentsCard(data: viewData),
              const SizedBox(height: 20),
              ScrollReveal(
                index: 6,
                child: DashboardStudentToolsSection(data: viewData),
              ),
            ],
          ),
        );
      },
    );
  }
}
