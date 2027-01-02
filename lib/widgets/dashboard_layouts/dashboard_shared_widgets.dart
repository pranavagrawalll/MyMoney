import 'dart:math' as math;
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/savings_goal.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/repositories/budget_repository.dart';
import 'package:mymoney/services/amount_visibility_service.dart';
import 'package:mymoney/services/custom_category_service.dart';
import 'package:mymoney/services/transaction_template_service.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/utils/currency_formatter.dart';
import 'package:mymoney/widgets/app_animations.dart';
import 'package:mymoney/widgets/charts/chart_theme_helpers.dart';
import 'package:mymoney/widgets/hide_amount_toggle_button.dart';
import 'package:mymoney/widgets/page_tutorial_overlay.dart';
import 'package:mymoney/widgets/saved_templates_bar.dart';
import 'package:mymoney/widgets/transaction_tile.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum DashboardScope { monthly, overall }

class DashboardViewData {
  final ThemePalette palette;
  final String currency;
  final double totalBalance;
  final double monthlyIncome;
  final double monthlyExpense;
  final double? overallIncome;
  final double? overallExpense;
  final DashboardScope scope;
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
  final List<Transaction> recentTransactions;
  final SavingsGoal? savingsGoal;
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
  final Future<void> Function(Transaction) onEditEmergency;
  final Future<void> Function(Transaction) onDeleteTransaction;
  final Future<void> Function(TransactionTemplate)? onTriggerTemplate;
  final bool showSavedTemplates;

  const DashboardViewData({
    required this.palette,
    required this.currency,
    required this.totalBalance,
    required this.monthlyIncome,
    required this.monthlyExpense,
    this.overallIncome,
    this.overallExpense,
    this.scope = DashboardScope.monthly,
    required this.totalInvestedAmount,
    required this.cashBalance,
    required this.cardBalance,
    required this.upiBalance,
    this.totalLentReceivable = 0,
    this.totalBorrowedPayable = 0,
    this.totalSafekeepingGiven = 0,
    this.totalSafekeepingTaken = 0,
    required this.accounts,
    required this.homeBudget,
    required this.budgetOverviewLoading,
    required this.recentTransactions,
    this.savingsGoal,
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
    required this.onEditEmergency,
    required this.onDeleteTransaction,
    this.onTriggerTemplate,
    this.showSavedTemplates = true,
  });

  double get totalReceivable => totalLentReceivable + totalSafekeepingGiven;
  double get totalPayable => totalBorrowedPayable + totalSafekeepingTaken;
  double get netPositionWithObligations =>
      totalBalance + totalReceivable - totalPayable;
  bool get hasCommitments =>
      totalLentReceivable > 0 ||
      totalBorrowedPayable > 0 ||
      totalSafekeepingGiven > 0 ||
      totalSafekeepingTaken > 0;

  bool get isOverallScope => scope == DashboardScope.overall;

  double get activeIncome =>
      isOverallScope ? (overallIncome ?? monthlyIncome) : monthlyIncome;

  double get activeExpense =>
      isOverallScope ? (overallExpense ?? monthlyExpense) : monthlyExpense;

  String get activeScopeBadge => isOverallScope ? 'Overall' : 'This Month';

  double get budgetUsedPercent {
    final b = homeBudget;
    if (b == null || b.amount <= 0) {
      if (activeIncome <= 0) return 0;
      return ((activeExpense / activeIncome) * 100).clamp(0.0, 100.0);
    }
    return ((b.spent / b.amount) * 100).clamp(0.0, 100.0);
  }

  double get savingsRatePercent {
    if (activeIncome <= 0) return 0;
    return (((activeIncome - activeExpense) / activeIncome) * 100).clamp(
      -100.0,
      100.0,
    );
  }

  List<({String label, double value})> last7DayExpenses({
    required List<String> weekdayLabels,
  }) {
    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    final totals = List<double>.filled(7, 0);
    for (final tx in recentTransactions) {
      if (tx.isIncome || tx.isTransfer) continue;
      final transactionDay = DateTime.utc(
        tx.date.year,
        tx.date.month,
        tx.date.day,
      );
      final daysAgo = today.difference(transactionDay).inDays;
      if (daysAgo >= 0 && daysAgo < totals.length) {
        totals[6 - daysAgo] += tx.amount;
      }
    }
    return List.generate(7, (index) {
      final day = today.add(Duration(days: index - 6));
      return (label: weekdayLabels[day.weekday - 1], value: totals[index]);
    });
  }

  List<({String category, double amount, Color color})> topExpenseCategories() {
    final totals = <String, double>{};
    for (final tx in recentTransactions) {
      if (tx.isIncome || tx.isTransfer) continue;
      totals.update(
        tx.category,
        (v) => v + tx.amount,
        ifAbsent: () => tx.amount,
      );
    }
    final sorted = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    const paletteColors = [
      Color(0xFF10B981),
      Color(0xFF3B82F6),
      Color(0xFFF59E0B),
      Color(0xFFEC4899),
      Color(0xFF8B5CF6),
    ];
    return [
      for (var i = 0; i < sorted.length && i < 5; i++)
        (
          category: sorted[i].key,
          amount: sorted[i].value,
          color: paletteColors[i % paletteColors.length],
        ),
    ];
  }

  ({String category, double amount})? get weeklyTopCategory {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final firstDay = today.subtract(const Duration(days: 6));
    final totals = <String, double>{};
    for (final tx in recentTransactions) {
      final day = DateTime(tx.date.year, tx.date.month, tx.date.day);
      if (tx.isIncome ||
          tx.isTransfer ||
          tx.isInvestment ||
          day.isBefore(firstDay) ||
          day.isAfter(today)) {
        continue;
      }
      totals.update(
        tx.category,
        (value) => value + tx.amount,
        ifAbsent: () => tx.amount,
      );
    }
    if (totals.isEmpty) return null;
    final top = totals.entries.reduce((a, b) => a.value >= b.value ? a : b);
    return (category: top.key, amount: top.value);
  }

  int get loggingStreak {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final loggedDays = _loggedDaySet();

    var cursor = loggedDays.contains(today)
        ? today
        : DateTime(today.year, today.month, today.day - 1);
    var days = 0;
    while (loggedDays.contains(cursor)) {
      days++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    return days;
  }

  bool get loggedToday {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return _loggedDaySet().contains(today);
  }

  int get bestLoggingStreak {
    final sorted = _loggedDaySet().toList()..sort();
    if (sorted.isEmpty) return 0;
    var best = 1;
    var current = 1;
    for (var i = 1; i < sorted.length; i++) {
      final prevUtc = DateTime.utc(
        sorted[i - 1].year,
        sorted[i - 1].month,
        sorted[i - 1].day,
      );
      final currUtc = DateTime.utc(
        sorted[i].year,
        sorted[i].month,
        sorted[i].day,
      );
      final diff = currUtc.difference(prevUtc).inDays;
      if (diff == 1) {
        current++;
        if (current > best) best = current;
      } else if (diff > 1) {
        current = 1;
      }
    }
    return best;
  }

  Set<DateTime> _loggedDaySet() {
    final loggedDays = <DateTime>{};
    for (final tx in recentTransactions) {
      if (tx.isTransfer) continue;
      final local = tx.date.toLocal();
      loggedDays.add(DateTime(local.year, local.month, local.day));
    }
    return loggedDays;
  }
}

class DashboardHeroBalanceCard extends StatelessWidget {
  final DashboardViewData data;
  final bool glassBorder;

  const DashboardHeroBalanceCard({
    super.key,
    required this.data,
    this.glassBorder = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final liquidGlass = LiquidGlassScope.of(context);
    final palette = data.palette;
    final heroStart = isDark
        ? Color.lerp(palette.card, palette.accent, 0.35)!
        : palette.accent;
    final heroEnd = isDark
        ? Color.lerp(palette.background, palette.chart, 0.25)!
        : Color.lerp(palette.accent, const Color(0xFF0A1628), 0.32)!;
    final showGlassEdge = glassBorder || liquidGlass;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final useBlur = liquidGlass && !disableAnimations;
    final heroAlphaStart = liquidGlass
        ? (useBlur ? (isDark ? 0.30 : 0.62) : (isDark ? 0.80 : 0.88))
        : 1.0;
    final heroAlphaEnd = liquidGlass
        ? (useBlur ? (isDark ? 0.22 : 0.50) : (isDark ? 0.74 : 0.82))
        : 1.0;

    final heroInner = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            heroStart.withValues(alpha: heroAlphaStart),
            heroEnd.withValues(alpha: heroAlphaEnd),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: showGlassEdge && !liquidGlass
            ? Border.all(
                color: palette.accent.withValues(alpha: 0.45),
                width: 1.2,
              )
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  AppLocalizations.of(context).totalBalanceUpper,
                  style: const TextStyle(
                    color: Colors.white70,
                    letterSpacing: 1.4,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Tooltip(
                message: data.accounts.isEmpty
                    ? l10n.dashboardBalanceIncludedEmpty
                    : l10n.dashboardBalanceIncludedAccounts(
                        data.accounts.map((a) => a.name).join(', '),
                      ),
                child: InkWell(
                  onTap: data.onManageAccounts,
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      l10n.dashboardActiveAccounts(data.accounts.length),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: const HideAmountToggleButton(
                  key: ValueKey('hero_balance_eye_toggle_wrapper'),
                  color: Colors.white,
                  iconSize: 17,
                  constraints: BoxConstraints.tightFor(width: 30, height: 30),
                  padding: EdgeInsets.all(6),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ListenableBuilder(
            listenable: AmountVisibilityService.instance,
            builder: (context, _) => FittedBox(
              fit: BoxFit.scaleDown,
              child: AnimatedMetricValue(
                value: data.totalBalance,
                builder: (context, animated) => AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOutCubic,
                  child: Text(
                    CurrencyFormatter.formatVisible(
                      animated,
                      currency: data.currency,
                      decimals: 2,
                    ),
                    key: ValueKey(AmountVisibilityService.instance.isHidden),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Icon(Icons.shield_outlined, color: Colors.white70, size: 15),
              SizedBox(width: 7),
              Expanded(
                child: Text(
                  l10n.dashboardBalanceSubtitle,
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ),
            ],
          ),
          if (data.hasCommitments) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Wrap(
                spacing: 14,
                runSpacing: 4,
                children: [
                  Text(
                    '${l10n.netPositionLabel}: ${CurrencyFormatter.formatVisible(data.netPositionWithObligations, currency: data.currency)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (data.totalReceivable > 0)
                    Text(
                      '${l10n.toReceiveLabel}: ${CurrencyFormatter.formatVisible(data.totalReceivable, currency: data.currency)}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  if (data.totalPayable > 0)
                    Text(
                      '${l10n.toPayLabel}: ${CurrencyFormatter.formatVisible(data.totalPayable, currency: data.currency)}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );

    final decoratedHero = liquidGlass
        ? CustomPaint(
            foregroundPainter: SpecularGlassRimPainter(
              borderRadius: BorderRadius.circular(22),
              strokeWidth: 1.0,
              outerColor: const Color.fromRGBO(255, 255, 255, 0.28),
              topInnerColor: Color.fromRGBO(
                255,
                255,
                255,
                isDark ? 0.48 : 0.65,
              ),
              bottomInnerColor: const Color.fromRGBO(255, 255, 255, 0.15),
            ),
            child: heroInner,
          )
        : heroInner;

    return TutorialAnchor(
      id: 'overview.balance',
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: heroStart.withValues(alpha: isDark ? 0.34 : 0.22),
              blurRadius: liquidGlass ? 26 : 18,
              spreadRadius: liquidGlass ? -3 : 0,
              offset: const Offset(0, 12),
            ),
            if (liquidGlass)
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.24 : 0.08),
                blurRadius: 8,
                spreadRadius: -2,
                offset: const Offset(0, 3),
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: useBlur
              ? BackdropFilter(
                  filter: buildLiquidGlassFilter(sigma: 18, saturation: 1.5),
                  child: decoratedHero,
                )
              : decoratedHero,
        ),
      ),
    );
  }
}

class DashboardCommitmentsCard extends StatelessWidget {
  final DashboardViewData data;

  const DashboardCommitmentsCard({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final green = isDark ? const Color(0xFF4CD995) : const Color(0xFF159B70);
    final red = isDark ? const Color(0xFFFF7A6B) : const Color(0xFFE16D55);

    if (!data.hasCommitments &&
        data.onOpenLending == null &&
        data.onOpenSafekeeping == null) {
      return const SizedBox.shrink();
    }

    final liquidGlass = LiquidGlassScope.of(context);
    Widget buildGlassActionPill({
      required IconData icon,
      required String label,
      required VoidCallback onPressed,
    }) {
      if (!liquidGlass) {
        return ActionChip(
          avatar: Icon(icon, size: 15),
          label: Text(label),
          onPressed: onPressed,
        );
      }
      return _GlassActionPill(
        icon: icon,
        label: label,
        color: isDark ? Colors.white : data.palette.accent,
        cardColor: data.palette.card,
        accentColor: data.palette.accent,
        onTap: onPressed,
      );
    }

    return LiquidGlassSurface(
      tintColor: data.palette.card,
      accentColor: data.palette.accent,
      borderRadius: BorderRadius.circular(20),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                l10n.obligationsCommitmentsTitle,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: theme.colorScheme.primary,
                ),
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (data.onOpenLending != null)
                    buildGlassActionPill(
                      icon: Icons.handshake_outlined,
                      label: l10n.lendingTitle,
                      onPressed: data.onOpenLending!,
                    ),
                  if (data.onOpenSafekeeping != null)
                    buildGlassActionPill(
                      icon: Icons.lock_outline_rounded,
                      label: l10n.safeKeepingTitle,
                      onPressed: data.onOpenSafekeeping!,
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              _CommitmentMetricPill(
                label: l10n.lentShort,
                value: CurrencyFormatter.formatVisible(
                  data.totalLentReceivable,
                  currency: data.currency,
                ),
                color: green,
              ),
              _CommitmentMetricPill(
                label: l10n.borrowedLoansShort,
                value: CurrencyFormatter.formatVisible(
                  data.totalBorrowedPayable,
                  currency: data.currency,
                ),
                color: red,
              ),
              _CommitmentMetricPill(
                label: l10n.safeKeepingGiven,
                value: CurrencyFormatter.formatVisible(
                  data.totalSafekeepingGiven,
                  currency: data.currency,
                ),
                color: data.palette.accent,
              ),
              _CommitmentMetricPill(
                label: l10n.safeKeepingTaken,
                value: CurrencyFormatter.formatVisible(
                  data.totalSafekeepingTaken,
                  currency: data.currency,
                ),
                color: theme.colorScheme.tertiary,
              ),
              _CommitmentMetricPill(
                label: l10n.netPositionLabel,
                value: CurrencyFormatter.formatVisible(
                  data.netPositionWithObligations,
                  currency: data.currency,
                ),
                color: data.netPositionWithObligations >= 0 ? green : red,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GlassActionPill extends StatefulWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color cardColor;
  final Color accentColor;
  final VoidCallback onTap;

  const _GlassActionPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.cardColor,
    required this.accentColor,
    required this.onTap,
  });

  @override
  State<_GlassActionPill> createState() => _GlassActionPillState();
}

class _GlassActionPillState extends State<_GlassActionPill> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    const radius = BorderRadius.all(Radius.circular(14));
    return AnimatedScale(
      scale: _pressed
          ? 0.96
          : _hovered
          ? 1.025
          : 1,
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOutCubic,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          border: _hovered
              ? Border.all(color: widget.accentColor.withValues(alpha: 0.78))
              : null,
        ),
        child: LiquidGlassPillSurface(
          tintColor: widget.cardColor,
          accentColor: widget.accentColor,
          borderRadius: radius,
          child: InkWell(
            onTap: widget.onTap,
            onHover: (hovered) => setState(() => _hovered = hovered),
            onTapDown: (_) => setState(() => _pressed = true),
            onTapUp: (_) => setState(() => _pressed = false),
            onTapCancel: () => setState(() => _pressed = false),
            borderRadius: radius,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(widget.icon, size: 16, color: widget.color),
                  const SizedBox(width: 7),
                  Text(
                    widget.label,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? Colors.white
                          : theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CommitmentMetricPill extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _CommitmentMetricPill({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickShortcut {
  final String id;
  final String label;
  final String iconKey;
  final String action;
  final String? category;
  final String? method;
  final bool isIncome;
  final bool visible;

  const _QuickShortcut({
    required this.id,
    required this.label,
    required this.iconKey,
    required this.action,
    this.category,
    this.method,
    this.isIncome = false,
    this.visible = true,
  });

  _QuickShortcut copyWith({
    String? label,
    String? iconKey,
    String? category,
    bool? visible,
  }) => _QuickShortcut(
    id: id,
    label: label ?? this.label,
    iconKey: iconKey ?? this.iconKey,
    action: action,
    category: category ?? this.category,
    method: method,
    isIncome: isIncome,
    visible: visible ?? this.visible,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'label': label,
    'iconKey': iconKey,
    'action': action,
    'category': category,
    'method': method,
    'isIncome': isIncome,
    'visible': visible,
  };

  factory _QuickShortcut.fromJson(Map<String, dynamic> json) => _QuickShortcut(
    id: json['id'] as String,
    label: json['label'] as String,
    iconKey: json['iconKey'] as String,
    action: json['action'] as String,
    category: json['category'] as String?,
    method: json['method'] as String?,
    isIncome: json['isIncome'] as bool? ?? false,
    visible: json['visible'] as bool? ?? true,
  );

  static const defaults = [
    _QuickShortcut(
      id: 'food_mess',
      label: 'Food / Mess',
      iconKey: 'food',
      action: 'transaction',
      category: 'Food',
    ),
    _QuickShortcut(
      id: 'travel',
      label: 'Travel',
      iconKey: 'travel',
      action: 'transaction',
      category: 'Travel',
    ),
    _QuickShortcut(
      id: 'cash',
      label: 'Cash',
      iconKey: 'cash',
      action: 'transaction',
      category: 'Food',
      method: 'Cash',
    ),
    _QuickShortcut(
      id: 'upi',
      label: 'UPI',
      iconKey: 'upi',
      action: 'transaction',
      category: 'Food',
      method: 'Google Pay',
    ),
    _QuickShortcut(
      id: 'card',
      label: 'Card',
      iconKey: 'card',
      action: 'transaction',
      category: 'Food',
      method: 'Debit Card',
    ),
    _QuickShortcut(
      id: 'pocket_money',
      label: 'Pocket money',
      iconKey: 'savings',
      action: 'transaction',
      category: 'Salary',
      isIncome: true,
    ),
  ];
}

class DashboardQuickActionsBar extends StatefulWidget {
  final DashboardViewData data;

  const DashboardQuickActionsBar({super.key, required this.data});

  @override
  State<DashboardQuickActionsBar> createState() =>
      _DashboardQuickActionsBarState();
}

class _DashboardQuickActionsBarState extends State<DashboardQuickActionsBar> {
  static const _preferenceName = 'home_quick_shortcuts_v1';
  static const _icons = {
    'food': Icons.restaurant_rounded,
    'travel': Icons.directions_bus_rounded,
    'cash': Icons.payments_outlined,
    'upi': Icons.qr_code_rounded,
    'card': Icons.credit_card_rounded,
    'savings': Icons.savings_outlined,
    'investments': Icons.trending_up_rounded,
    'budget': Icons.account_balance_wallet_outlined,
    'refunds': Icons.assignment_return_outlined,
    'autopay': Icons.notifications_active_outlined,
    'import': Icons.upload_file_rounded,
    'transactions': Icons.receipt_long_rounded,
    'transfer': Icons.sync_alt_rounded,
    'markets': Icons.show_chart_rounded,
    'emergency': Icons.emergency_rounded,
    'custom': Icons.bolt_rounded,
  };

  List<_QuickShortcut> _shortcuts = _QuickShortcut.defaults;

  @override
  void initState() {
    super.initState();
    _loadShortcuts();
    TransactionTemplateService.instance.ensureLoaded();
  }

  Future<void> _loadShortcuts() async {
    final preferences = await SharedPreferences.getInstance();
    final key = AccountStorageService.instance.scopedPrefKey(_preferenceName);
    final encoded = preferences.getString(key);
    if (encoded == null) return;
    try {
      final decoded = jsonDecode(encoded) as List<dynamic>;
      final shortcuts = decoded
          .map((item) => _QuickShortcut.fromJson(item as Map<String, dynamic>))
          .where((item) => _icons.containsKey(item.iconKey))
          .toList();
      if (mounted) {
        setState(() => _shortcuts = shortcuts);
      }
    } catch (_) {
      // Keep the built-in defaults if a saved preference is malformed.
    }
  }

  Future<void> _saveShortcuts(List<_QuickShortcut> shortcuts) async {
    setState(() => _shortcuts = shortcuts);
    final preferences = await SharedPreferences.getInstance();
    final key = AccountStorageService.instance.scopedPrefKey(_preferenceName);
    await preferences.setString(
      key,
      jsonEncode(shortcuts.map((shortcut) => shortcut.toJson()).toList()),
    );
  }

  Future<void> _openShortcutManager() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => _QuickShortcutManagerSheet(
      shortcuts: _shortcuts,
      icons: _icons,
      accounts: widget.data.accounts,
      currency: widget.data.currency,
      accentColor: widget.data.palette.accent,
      onChanged: _saveShortcuts,
    ),
  );

  void _activate(_QuickShortcut shortcut) {
    final data = widget.data;
    switch (shortcut.action) {
      case 'investments':
        data.onOpenInvestment();
        break;
      case 'budget':
        data.onOpenBudget();
        break;
      case 'refunds':
        data.onOpenRefunds();
        break;
      case 'autopay':
        data.onOpenAutopay();
        break;
      case 'import':
        data.onImportStatement();
        break;
      case 'transactions':
        data.onViewAllTransactions();
        break;
      case 'transfer':
        data.onTransfer();
        break;
      case 'emergency':
        data.onAddEmergency();
        break;
      case 'live_markets':
        data.onOpenLiveMarkets();
        break;
      default:
        final callback = data.onQuickAddTransaction;
        if (callback == null) {
          data.onAddTransaction();
        } else {
          callback(
            category: shortcut.category,
            method: shortcut.method,
            title: shortcut.label,
            isIncome: shortcut.isIncome,
          );
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final incomeColor = isDark
        ? const Color(0xFF4CD995)
        : const Color(0xFF159B70);
    final data = widget.data;
    final palette = data.palette;
    final l10n = AppLocalizations.of(context);
    final templateService = TransactionTemplateService.instance;

    return TutorialAnchor(
      id: 'overview.actions',
      child: ListenableBuilder(
        listenable: Listenable.merge([
          templateService,
          AmountVisibilityService.instance,
          CustomCategoryService.instance,
        ]),
        builder: (context, _) {
          final templates =
              data.showSavedTemplates &&
                  templateService.showOnHome &&
                  data.onTriggerTemplate != null
              ? templateService.visibleTemplates
              : const <TransactionTemplate>[];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DashboardSectionHeading(
                title: AppLocalizations.of(context).quickAddTitle,
                accent: theme.colorScheme.primary,
                actionLabel: AppLocalizations.of(context).edit,
                onAction: _openShortcutManager,
              ),
              const SizedBox(height: 10),
              AnimatedSize(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topLeft,
                child: Wrap(
                  key: templates.isNotEmpty
                      ? const ValueKey('quick_add_templates_wrap')
                      : null,
                  spacing: 9,
                  runSpacing: 9,
                  children: [
                    for (final tpl in templates)
                      _QuickTemplatePill(
                        key: ValueKey('template_pill_${tpl.id}'),
                        template: tpl,
                        currency: data.currency,
                        cardColor: palette.card,
                        onTap: () => data.onTriggerTemplate!(tpl),
                        onEdit: () => showTemplateEditorDialog(
                          context,
                          existing: tpl,
                          accounts: data.accounts,
                          currency: data.currency,
                        ),
                        onDelete: () async {
                          final messenger = ScaffoldMessenger.maybeOf(context);
                          final idx = templateService.templates.indexWhere(
                            (t) => t.id == tpl.id,
                          );
                          await templateService.deleteTemplate(tpl.id);
                          if (!context.mounted) return;
                          showTemplateRemovedSnackBar(
                            context,
                            template: tpl,
                            index: idx >= 0 ? idx : null,
                            accentColor: palette.accent,
                            messenger: messenger,
                          );
                        },
                      ),
                    for (final shortcut in _shortcuts.where(
                      (item) => item.visible,
                    ))
                      _ActionPill(
                        key: ValueKey(shortcut.id),
                        icon: _icons[shortcut.iconKey]!,
                        label: _dashboardShortcutLabel(l10n, shortcut),
                        color: shortcut.isIncome ? incomeColor : palette.accent,
                        cardColor: palette.card,
                        onTap: () => _activate(shortcut),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _QuickShortcutManagerSheet extends StatefulWidget {
  final List<_QuickShortcut> shortcuts;
  final Map<String, IconData> icons;
  final List<FinanceAccount> accounts;
  final String currency;
  final Color accentColor;
  final ValueChanged<List<_QuickShortcut>> onChanged;

  const _QuickShortcutManagerSheet({
    required this.shortcuts,
    required this.icons,
    this.accounts = const [],
    this.currency = '₹',
    required this.accentColor,
    required this.onChanged,
  });

  @override
  State<_QuickShortcutManagerSheet> createState() =>
      _QuickShortcutManagerSheetState();
}

class _QuickShortcutManagerSheetState
    extends State<_QuickShortcutManagerSheet> {
  late List<_QuickShortcut> _items = List.of(widget.shortcuts);

  static const _toolShortcuts = [
    _QuickShortcut(
      id: 'tool_transactions',
      label: 'Transactions',
      iconKey: 'transactions',
      action: 'transactions',
    ),
    _QuickShortcut(
      id: 'tool_investments',
      label: 'Investments',
      iconKey: 'investments',
      action: 'investments',
    ),
    _QuickShortcut(
      id: 'tool_budget',
      label: 'Budget Planner',
      iconKey: 'budget',
      action: 'budget',
    ),
    _QuickShortcut(
      id: 'tool_refunds',
      label: 'Refund Tracker',
      iconKey: 'refunds',
      action: 'refunds',
    ),
    _QuickShortcut(
      id: 'tool_autopay',
      label: 'Autopay Reminders',
      iconKey: 'autopay',
      action: 'autopay',
    ),
    _QuickShortcut(
      id: 'tool_import',
      label: 'Import a file',
      iconKey: 'import',
      action: 'import',
    ),
    _QuickShortcut(
      id: 'tool_transfer',
      label: 'Transfer',
      iconKey: 'transfer',
      action: 'transfer',
    ),
    _QuickShortcut(
      id: 'tool_emergency',
      label: 'Emergency',
      iconKey: 'emergency',
      action: 'emergency',
    ),
    _QuickShortcut(
      id: 'tool_live_markets',
      label: 'Live Markets',
      iconKey: 'markets',
      action: 'live_markets',
    ),
  ];

  void _commit(List<_QuickShortcut> next) {
    setState(() => _items = next);
    widget.onChanged(List.unmodifiable(next));
  }

  Future<void> _addShortcut() async {
    final l10n = AppLocalizations.of(context);
    final selected = await showDialog<_QuickShortcut>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(l10n.dashboardAddShortcutTitle),
        children: [
          for (final shortcut in _toolShortcuts.where(
            (item) => !_items.any((current) => current.id == item.id),
          ))
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, shortcut),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(widget.icons[shortcut.iconKey]),
                title: Text(_dashboardShortcutLabel(l10n, shortcut)),
              ),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(
              dialogContext,
              const _QuickShortcut(
                id: 'custom_category',
                label: '',
                iconKey: 'custom',
                action: 'transaction',
              ),
            ),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.add_circle_outline_rounded),
              title: Text(l10n.dashboardCustomCategory),
            ),
          ),
        ],
      ),
    );
    if (selected == null || !mounted) return;
    if (selected.id == 'custom_category') {
      final custom = await _editShortcut(selected);
      if (custom != null) _commit([..._items, custom]);
    } else {
      _commit([..._items, selected]);
    }
  }

  Future<_QuickShortcut?> _editShortcut(_QuickShortcut shortcut) async {
    final l10n = AppLocalizations.of(context);
    final labelController = TextEditingController(text: shortcut.label);
    final categoryController = TextEditingController(
      text: shortcut.category ?? '',
    );
    var iconKey = shortcut.iconKey;
    final result = await showDialog<_QuickShortcut>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            shortcut.label.isEmpty
                ? l10n.dashboardNewShortcutTitle
                : l10n.dashboardEditShortcutTitle,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: labelController,
                autofocus: true,
                maxLength: 24,
                decoration: InputDecoration(
                  labelText: l10n.dashboardShortcutName,
                ),
              ),
              if (shortcut.action == 'transaction')
                TextField(
                  controller: categoryController,
                  maxLength: 32,
                  decoration: InputDecoration(
                    labelText: l10n.dashboardTransactionCategory,
                  ),
                ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: iconKey,
                decoration: InputDecoration(
                  labelText: l10n.dashboardShortcutIcon,
                ),
                items: [
                  for (final entry in widget.icons.entries)
                    DropdownMenuItem(
                      value: entry.key,
                      child: Row(
                        children: [
                          Icon(entry.value, size: 20),
                          const SizedBox(width: 10),
                          Text(_dashboardIconLabel(l10n, entry.key)),
                        ],
                      ),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setDialogState(() => iconKey = value);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () {
                final label = labelController.text.trim();
                if (label.isEmpty) return;
                Navigator.pop(
                  dialogContext,
                  _QuickShortcut(
                    id: shortcut.id == 'custom_category'
                        ? 'custom_${DateTime.now().microsecondsSinceEpoch}'
                        : shortcut.id,
                    label: label,
                    iconKey: iconKey,
                    action: shortcut.action,
                    category: shortcut.action == 'transaction'
                        ? categoryController.text.trim().isEmpty
                              ? label
                              : categoryController.text.trim()
                        : shortcut.category,
                    method: shortcut.method,
                    isIncome: shortcut.isIncome,
                    visible: shortcut.visible,
                  ),
                );
              },
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );
    labelController.dispose();
    categoryController.dispose();
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FractionallySizedBox(
      heightFactor: 0.82,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 2, 20, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    AppLocalizations.of(context).manageQuickAdd,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton.icon(
                  key: const ValueKey('manage_quick_add_templates_btn'),
                  onPressed: () => showTemplateManagerSheet(
                    context,
                    accounts: widget.accounts,
                    currency: widget.currency,
                    accentColor: widget.accentColor,
                    forLauncher: false,
                  ),
                  icon: const Icon(Icons.bolt_rounded, size: 18),
                  label: const Text('Templates'),
                ),
                const SizedBox(width: 4),
                FilledButton.icon(
                  onPressed: _addShortcut,
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l10n.add),
                ),
              ],
            ),
          ),
          Expanded(
            child: ReorderableListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              itemCount: _items.length,
              onReorderItem: (oldIndex, newIndex) {
                final next = List<_QuickShortcut>.of(_items);
                final item = next.removeAt(oldIndex);
                next.insert(newIndex, item);
                _commit(next);
              },
              itemBuilder: (context, index) {
                final shortcut = _items[index];
                return Card(
                  key: ValueKey(shortcut.id),
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: ReorderableDragStartListener(
                      index: index,
                      child: Icon(widget.icons[shortcut.iconKey]),
                    ),
                    title: Text(_dashboardShortcutLabel(l10n, shortcut)),
                    subtitle: Text(
                      shortcut.action == 'transaction'
                          ? _dashboardCategoryLabel(
                              l10n,
                              shortcut.category ?? l10n.dashboardCustomCategory,
                            )
                          : switch (shortcut.action) {
                              'investments' => l10n.tabPortfolio,
                              'refunds' => l10n.dashboardShortcutRefundInterest,
                              'live_markets' => l10n.tabMarketWatch,
                              'import' => l10n.dashboardShortcutStatements,
                              _ => l10n.dashboardShortcutAppAction,
                            },
                    ),
                    trailing: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Switch.adaptive(
                          value: shortcut.visible,
                          onChanged: (value) {
                            final next = List<_QuickShortcut>.of(_items);
                            next[index] = shortcut.copyWith(visible: value);
                            _commit(next);
                          },
                        ),
                        IconButton(
                          tooltip: l10n.dashboardRenameShortcutTooltip,
                          onPressed: () async {
                            final edited = await _editShortcut(shortcut);
                            if (edited == null || !mounted) return;
                            final next = List<_QuickShortcut>.of(_items);
                            next[index] = edited;
                            _commit(next);
                          },
                          icon: const Icon(Icons.edit_outlined),
                        ),
                        IconButton(
                          tooltip: l10n.dashboardDeleteShortcutTooltip,
                          onPressed: () => _commit(
                            _items
                                .where((item) => item.id != shortcut.id)
                                .toList(),
                          ),
                          icon: const Icon(Icons.delete_outline_rounded),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

String _dashboardShortcutLabel(AppLocalizations l10n, _QuickShortcut shortcut) {
  final label = switch (shortcut.id) {
    'food_mess' when shortcut.label == 'Food / Mess' =>
      l10n.dashboardShortcutFoodMess,
    'travel' when shortcut.label == 'Travel' => l10n.budgetCategoryTravel,
    'cash' when shortcut.label == 'Cash' => l10n.cashLabel,
    'upi' when shortcut.label == 'UPI' => l10n.upiLabel,
    'card' when shortcut.label == 'Card' => l10n.cardLabel,
    'pocket_money' when shortcut.label == 'Pocket money' =>
      l10n.dashboardShortcutPocketMoney,
    'tool_transactions' when shortcut.label == 'Transactions' =>
      l10n.navTransactions,
    'tool_investments' when shortcut.label == 'Investments' =>
      l10n.dashboardShortcutInvestments,
    'tool_budget' when shortcut.label == 'Budget Planner' =>
      l10n.budgetPlannerTitle,
    'tool_refunds' when shortcut.label == 'Refund Tracker' =>
      l10n.refundTrackerTitle,
    'tool_autopay' when shortcut.label == 'Autopay Reminders' =>
      l10n.autopayTitle,
    'tool_import' when shortcut.label == 'Import a file' =>
      l10n.dashboardShortcutImportFile,
    'tool_transfer' when shortcut.label == 'Transfer' => l10n.transfer,
    'tool_emergency' when shortcut.label == 'Emergency' =>
      l10n.dashboardShortcutEmergency,
    'tool_live_markets' when shortcut.label == 'Live Markets' =>
      l10n.liveMarketsTitle,
    _ => null,
  };
  return label ?? shortcut.label;
}

String _dashboardCategoryLabel(AppLocalizations l10n, String category) =>
    switch (category) {
      'Food' => l10n.budgetCategoryFood,
      'Travel' => l10n.budgetCategoryTravel,
      'Salary' => l10n.statementCategorySalary,
      _ => category,
    };

String _dashboardAccountTypeLabel(AppLocalizations l10n, String type) =>
    switch (type) {
      'Cash' => l10n.cashLabel,
      'Card' => l10n.cardLabel,
      'Bank' => l10n.transactionBankType,
      'UPI' => l10n.upiLabel,
      _ => type,
    };

String _dashboardIconLabel(AppLocalizations l10n, String iconKey) =>
    switch (iconKey) {
      'food' => l10n.budgetCategoryFood,
      'travel' => l10n.budgetCategoryTravel,
      'cash' => l10n.cashLabel,
      'upi' => l10n.upiLabel,
      'card' => l10n.cardLabel,
      'savings' => l10n.dashboardSavingsLabel,
      'investments' => l10n.dashboardShortcutInvestments,
      'budget' => l10n.budgetPlannerTitle,
      'refunds' => l10n.refundTrackerTitle,
      'autopay' => l10n.autopayTitle,
      'import' => l10n.dashboardShortcutImportFile,
      'transactions' => l10n.navTransactions,
      'transfer' => l10n.transfer,
      'markets' => l10n.liveMarketsTitle,
      'emergency' => l10n.dashboardShortcutEmergency,
      'custom' => l10n.dashboardCustomCategory,
      _ => iconKey,
    };

class _QuickTemplatePill extends StatefulWidget {
  final TransactionTemplate template;
  final String currency;
  final Color cardColor;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _QuickTemplatePill({
    super.key,
    required this.template,
    required this.currency,
    required this.cardColor,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  State<_QuickTemplatePill> createState() => _QuickTemplatePillState();
}

class _QuickTemplatePillState extends State<_QuickTemplatePill> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final liquidGlass = LiquidGlassScope.of(context);
    final cat = CustomCategoryService.instance.resolve(widget.template.category);
    final formatted = CurrencyFormatter.formatVisible(
      widget.template.amount,
      currency: widget.currency,
      decimals: 0,
    );
    final accent = cat.color;
    return AnimatedScale(
      scale: _pressed
          ? 0.96
          : _hovered
          ? 1.025
          : 1,
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOutCubic,
      child: Tooltip(
        message:
            '1-tap log ${widget.template.title} ($formatted · ${widget.template.method}). Hold to edit.',
        child: LiquidGlassSurface(
          tintColor: widget.cardColor,
          accentColor: accent,
          borderRadius: BorderRadius.circular(14),
          borderColorOverride: _hovered
              ? accent.withValues(alpha: 0.78)
              : (liquidGlass
                    ? null
                    : theme.colorScheme.outline.withValues(alpha: 0.4)),
          blurSigma: 16,
          shadows: liquidGlass
              ? [
                  BoxShadow(
                    color: accent.withValues(alpha: _hovered ? 0.16 : 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
          child: InkWell(
            onTap: widget.onTap,
            onLongPress: widget.onEdit,
            onHover: (hovered) => setState(() => _hovered = hovered),
            onTapDown: (_) => setState(() => _pressed = true),
            onTapUp: (_) => setState(() => _pressed = false),
            onTapCancel: () => setState(() => _pressed = false),
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(13, 10, 8, 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(cat.icon, size: 17, color: accent),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: widget.template.title,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          TextSpan(
                            text: ' · $formatted',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Container(
                    width: 1,
                    height: 14,
                    color: theme.colorScheme.outline.withValues(alpha: 0.28),
                  ),
                  const SizedBox(width: 3),
                  Tooltip(
                    message: 'Remove template',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: widget.onDelete,
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: Icon(
                          Icons.close_rounded,
                          size: 14,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionPill extends StatefulWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color cardColor;
  final VoidCallback onTap;

  const _ActionPill({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.cardColor,
    required this.onTap,
  });

  @override
  State<_ActionPill> createState() => _ActionPillState();
}

class _ActionPillState extends State<_ActionPill> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final liquidGlass = LiquidGlassScope.of(context);
    return AnimatedScale(
      scale: _pressed
          ? 0.96
          : _hovered
          ? 1.025
          : 1,
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOutCubic,
      child: LiquidGlassSurface(
        tintColor: widget.cardColor,
        accentColor: widget.color,
        borderRadius: BorderRadius.circular(14),
        borderColorOverride: _hovered
            ? widget.color.withValues(alpha: 0.78)
            : (liquidGlass ? null : theme.colorScheme.outline.withValues(alpha: 0.4)),
        blurSigma: 16,
        shadows: liquidGlass
            ? [
                BoxShadow(
                  color: widget.color.withValues(alpha: _hovered ? 0.16 : 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
        child: InkWell(
          onTap: widget.onTap,
          onHover: (hovered) => setState(() => _hovered = hovered),
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(widget.icon, size: 17, color: widget.color),
                const SizedBox(width: 7),
                Text(
                  widget.label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DashboardSummaryKpiCard extends StatelessWidget {
  final String title;
  final double amount;
  final String currency;
  final IconData icon;
  final Color color;
  final Color cardColor;
  final String? trailingHint;

  const DashboardSummaryKpiCard({
    super.key,
    required this.title,
    required this.amount,
    required this.currency,
    required this.icon,
    required this.color,
    required this.cardColor,
    this.trailingHint,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: double.infinity,
      child: LiquidGlassSurface(
        tintColor: cardColor,
        accentColor: color,
        borderRadius: BorderRadius.circular(18),
        padding: const EdgeInsets.all(17),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: color.withValues(alpha: 0.14),
                child: Icon(icon, color: color, size: 19),
              ),
              const Spacer(),
              if (trailingHint != null)
                Text(
                  trailingHint!,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: AnimatedMetricValue(
              value: amount,
              builder: (context, animated) => Text(
                CurrencyFormatter.formatVisible(animated, currency: currency),
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class DashboardBudgetCard extends StatelessWidget {
  final DashboardViewData data;

  const DashboardBudgetCard({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = data.palette;
    final l10n = AppLocalizations.of(context);
    final budget = data.homeBudget;

    if (data.budgetOverviewLoading) {
      return TutorialAnchor(
        id: 'overview.budget',
        child: SizedBox(
          width: double.infinity,
          child: LiquidGlassSurface(
            tintColor: palette.card,
            accentColor: palette.accent,
            borderRadius: BorderRadius.circular(20),
            padding: const EdgeInsets.all(18),
            child: const LinearProgressIndicator(minHeight: 6),
          ),
        ),
      );
    }

    if (budget == null) {
      return TutorialAnchor(
        id: 'overview.budget',
        child: SizedBox(
          width: double.infinity,
          child: LiquidGlassSurface(
            tintColor: palette.card,
            accentColor: palette.accent,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: data.onOpenBudget,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: palette.accent.withValues(alpha: 0.14),
                      child: Icon(
                        Icons.account_balance_wallet_outlined,
                        color: palette.accent,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppLocalizations.of(context).budgetPlannerTitle,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            AppLocalizations.of(context).budgetCreateMonthlyLimit,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final ratio = budget.amount <= 0 ? 0.0 : (budget.spent / budget.amount);
    final isNearLimit = !budget.isOverspent && ratio >= 0.8;
    final statusColor = budget.isOverspent
        ? theme.colorScheme.error
        : isNearLimit
        ? Colors.orange.shade700
        : palette.accent;
    final today = DateTime.now();
    final todayStart = DateTime(today.year, today.month, today.day);
    final budgetStart = DateTime(
      budget.startDate.year,
      budget.startDate.month,
      budget.startDate.day,
    );
    final budgetEnd = DateTime(
      budget.endDate.year,
      budget.endDate.month,
      budget.endDate.day,
    );
    final budgetIsActive =
        !todayStart.isBefore(budgetStart) && !todayStart.isAfter(budgetEnd);
    final daysLeft = math.max(1, budgetEnd.difference(todayStart).inDays + 1);
    final remaining = budget.amount - budget.spent;
    final dailySafeToSpend = budgetIsActive && remaining > 0
        ? remaining / daysLeft
        : 0.0;
    final safeToSpendLabel = budgetIsActive
        ? l10n.dashboardSafeToSpendToday
        : todayStart.isBefore(budgetStart)
        ? l10n.dashboardBudgetStartsLater
        : l10n.dashboardBudgetEnded;

    return TutorialAnchor(
      id: 'overview.budget',
      child: LimitWarningPulse(
        active: budget.isOverspent || isNearLimit,
        warningColor: statusColor,
        child: SizedBox(
          width: double.infinity,
          child: LiquidGlassSurface(
            tintColor: palette.card,
            accentColor: statusColor,
            borderRadius: BorderRadius.circular(20),
            borderColorOverride: (budget.isOverspent || isNearLimit)
                ? statusColor.withValues(alpha: 0.55)
                : null,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: data.onOpenBudget,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 18,
                    color: statusColor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      budget.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  Text(
                    '${(ratio * 100).clamp(0, 999).toStringAsFixed(0)}%',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              AnimatedFractionBar(
                fraction: ratio.clamp(0.0, 1.0),
                color: statusColor,
                trackColor: palette.chart.withValues(alpha: 0.14),
                height: 8,
              ),
              const SizedBox(height: 8),
              Text(
                l10n.dashboardSpentOf(
                  CurrencyFormatter.formatVisible(
                    budget.spent,
                    currency: data.currency,
                  ),
                  CurrencyFormatter.formatVisible(
                    budget.amount,
                    currency: data.currency,
                  ),
                ),
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _BudgetPaceValue(
                      label: budget.isOverspent
                          ? l10n.dashboardOverBudgetLimit
                          : l10n.dashboardBudgetRemaining,
                      value: budget.isOverspent ? -remaining : remaining,
                      currency: data.currency,
                      color: statusColor,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _BudgetPaceValue(
                      label: safeToSpendLabel,
                      value: dailySafeToSpend,
                      currency: data.currency,
                      color: palette.accent,
                    ),
                  ),
                ],
              ),
            ],
          ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BudgetPaceValue extends StatelessWidget {
  const _BudgetPaceValue({
    required this.label,
    required this.value,
    required this.currency,
    required this.color,
  });

  final String label;
  final double value;
  final String currency;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontSize: 11,
        ),
      ),
      const SizedBox(height: 2),
      AnimatedMetricValue(
        value: value,
        builder: (context, amount) => Text(
          CurrencyFormatter.formatVisible(amount, currency: currency),
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    ],
  );
}

class DashboardStudentToolsSection extends StatelessWidget {
  const DashboardStudentToolsSection({super.key, required this.data});

  final DashboardViewData data;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final goal = DashboardSavingsGoalCard(data: data);
      final insight = DashboardWeeklyInsightCard(data: data);
      if (constraints.maxWidth >= 700) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: goal),
            const SizedBox(width: 14),
            Expanded(child: insight),
          ],
        );
      }
      return Column(children: [goal, const SizedBox(height: 14), insight]);
    },
  );
}

class DashboardSavingsGoalCard extends StatelessWidget {
  const DashboardSavingsGoalCard({super.key, required this.data});

  final DashboardViewData data;

  Future<void> _editGoal(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final currentGoal = data.savingsGoal;
    final nameController = TextEditingController(text: currentGoal?.name ?? '');
    final targetController = TextEditingController(
      text: currentGoal?.targetAmount.toStringAsFixed(0) ?? '',
    );
    final savedController = TextEditingController(
      text: currentGoal?.savedAmount.toStringAsFixed(0) ?? '0',
    );

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          currentGoal == null
              ? l10n.dashboardSetSavingsGoal
              : l10n.dashboardEditSavingsGoal,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.dashboardSavingsGoalPurpose,
                hintText: l10n.dashboardSavingsGoalExample,
              ),
            ),
            TextField(
              controller: targetController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(labelText: l10n.dashboardGoalAmount),
            ),
            TextField(
              controller: savedController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(labelText: l10n.dashboardSavedSoFar),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: data.onSaveSavingsGoal == null
                ? null
                : () async {
                    final target = double.tryParse(targetController.text);
                    final saved = double.tryParse(savedController.text);
                    if (nameController.text.trim().isEmpty ||
                        target == null ||
                        saved == null ||
                        target <= 0 ||
                        saved < 0) {
                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        SnackBar(content: Text(l10n.dashboardGoalValidation)),
                      );
                      return;
                    }
                    await data.onSaveSavingsGoal!(
                      id: currentGoal?.id,
                      name: nameController.text,
                      targetAmount: target,
                      savedAmount: saved,
                      targetDate: currentGoal?.targetDate,
                    );
                    if (dialogContext.mounted) Navigator.pop(dialogContext);
                  },
            child: Text(l10n.dashboardSaveGoal),
          ),
        ],
      ),
    );
    nameController.dispose();
    targetController.dispose();
    savedController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = data.palette;
    final goal = data.savingsGoal;
    return SizedBox(
      width: double.infinity,
      child: LiquidGlassSurface(
        tintColor: palette.card,
        accentColor: palette.accent,
        borderRadius: BorderRadius.circular(20),
        padding: const EdgeInsets.all(18),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.savings_outlined, color: palette.accent, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppLocalizations.of(context).savingsGoalTitle,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => _editGoal(context),
                child: Text(
                  goal == null
                      ? AppLocalizations.of(context).setOneLabel
                      : AppLocalizations.of(context).edit,
                ),
              ),
            ],
          ),
          if (goal == null)
            Text(
              AppLocalizations.of(context).savingsGoalEmptyHint,
              style: TextStyle(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 12.5,
                height: 1.4,
              ),
            )
          else ...[
            Text(
              goal.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 9),
            Row(
              children: [
                SizedBox(
                  width: 48,
                  height: 48,
                  child: CircularProgressIndicator(
                    value: goal.progress,
                    strokeWidth: 5,
                    backgroundColor: palette.accent.withValues(alpha: 0.13),
                    color: palette.accent,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${CurrencyFormatter.formatVisible(goal.savedAmount, currency: data.currency)} of ${CurrencyFormatter.formatVisible(goal.targetAmount, currency: data.currency)}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 5),
                      AnimatedFractionBar(
                        fraction: goal.progress,
                        color: palette.accent,
                        trackColor: palette.accent.withValues(alpha: 0.12),
                        height: 6,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
      ),
    );
  }
}

class DashboardStreakPill extends StatelessWidget {
  const DashboardStreakPill({super.key, required this.data});

  final DashboardViewData data;

  void _showStreakSheet(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final streak = data.loggingStreak;
    final best = data.bestLoggingStreak;
    final loggedToday = data.loggedToday;
    final flameColor = streak > 0
        ? Colors.orange.shade700
        : data.palette.accent;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: LiquidGlassScope.of(context) ? null : data.palette.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 6, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: flameColor.withValues(alpha: 0.14),
                    child: Icon(
                      Icons.local_fire_department_rounded,
                      color: flameColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.dashboardStreakTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          loggedToday
                              ? l10n.dashboardStreakAlreadyLogged
                              : l10n.dashboardStreakLogToday,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _streakStatBox(
                      theme,
                      label: l10n.dashboardStreakCurrent,
                      value: l10n.dashboardStreakDays(streak),
                      accent: flameColor,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _streakStatBox(
                      theme,
                      label: l10n.dashboardStreakBest,
                      value: l10n.dashboardStreakDays(best),
                      accent: data.palette.accent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _streakStatBox(
                      theme,
                      label: l10n.dashboardStreakToday,
                      value: loggedToday
                          ? l10n.dashboardStreakLogged
                          : l10n.dashboardStreakPending,
                      accent: loggedToday
                          ? const Color(0xFF059669)
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _streakStatBox(
    ThemeData theme, {
    required String label,
    required String value,
    required Color accent,
  }) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
    decoration: BoxDecoration(
      color: accent.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: accent.withValues(alpha: 0.24)),
    ),
    child: Column(
      children: [
        Text(
          value,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: accent,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final streak = data.loggingStreak;
    final active = streak > 0;
    final color = active ? Colors.orange.shade700 : data.palette.accent;
    final label = active
        ? l10n.dashboardStreakPill(streak)
        : l10n.dashboardStartStreak;

    return Tooltip(
      message: l10n.dashboardStreakTooltip,
      child: Material(
        color: color.withValues(alpha: active ? 0.13 : 0.09),
        shape: StadiumBorder(
          side: BorderSide(color: color.withValues(alpha: 0.34)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const ValueKey('home_streak_pill'),
          onTap: () => _showStreakSheet(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.local_fire_department_rounded,
                  size: 16,
                  color: color,
                ),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DashboardWeeklyInsightCard extends StatelessWidget {
  const DashboardWeeklyInsightCard({super.key, required this.data});

  final DashboardViewData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final category = data.weeklyTopCategory;
    return SizedBox(
      width: double.infinity,
      child: LiquidGlassSurface(
        tintColor: data.palette.card,
        accentColor: data.palette.accent,
        borderRadius: BorderRadius.circular(20),
        padding: const EdgeInsets.all(18),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_outlined, color: data.palette.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppLocalizations.of(context).weeklySummaryTitle,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (category == null)
            Text(
              AppLocalizations.of(context).weeklySummaryEmptyHint,
              style: TextStyle(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 12.5,
                height: 1.4,
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: Text(
                    AppLocalizations.of(context).dashboardTopCategory(
                      _dashboardCategoryLabel(
                        AppLocalizations.of(context),
                        category.category,
                      ),
                    ),
                    style: TextStyle(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                AnimatedMetricValue(
                  value: category.amount,
                  builder: (context, amount) => Text(
                    CurrencyFormatter.formatVisible(amount, currency: data.currency),
                    style: TextStyle(
                      color: data.palette.accent,
                      fontWeight: FontWeight.w800,
                    ),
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

class DashboardAccountsSection extends StatelessWidget {
  final DashboardViewData data;

  const DashboardAccountsSection({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = data.palette;
    return TutorialAnchor(
      id: 'overview.accounts',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DashboardSectionHeading(
            title: AppLocalizations.of(context).myAccountsAndCards,
            actionLabel: AppLocalizations.of(context).manageLabel,
            accent: palette.accent,
            onAction: data.onManageAccounts,
          ),
        const SizedBox(height: 12),
        if (data.accounts.isEmpty)
          Row(
            children: [
              Expanded(
                child: _AcctTile(
                  title: AppLocalizations.of(context).cashLabel,
                  amount: data.cashBalance,
                  currency: data.currency,
                  icon: Icons.payments_outlined,
                  color: const Color(0xFFE89B1E),
                  cardColor: palette.card,
                  outline: theme.colorScheme.outline,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _AcctTile(
                  title: AppLocalizations.of(context).cardLabel,
                  amount: data.cardBalance,
                  currency: data.currency,
                  icon: Icons.credit_card_rounded,
                  color: const Color(0xFF5476D4),
                  cardColor: palette.card,
                  outline: theme.colorScheme.outline,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _AcctTile(
                  title: AppLocalizations.of(context).upiLabel,
                  amount: data.upiBalance,
                  currency: data.currency,
                  icon: Icons.qr_code_rounded,
                  color: const Color(0xFF9365CA),
                  cardColor: palette.card,
                  outline: theme.colorScheme.outline,
                ),
              ),
            ],
          )
        else
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: data.accounts.map((acct) {
              final t = acct.type.toLowerCase();
              final icon = t.contains('cash')
                  ? Icons.payments_outlined
                  : t.contains('card')
                  ? Icons.credit_card_rounded
                  : t.contains('bank')
                  ? Icons.account_balance_outlined
                  : Icons.qr_code_rounded;
              final color = t.contains('cash')
                  ? const Color(0xFFE89B1E)
                  : t.contains('card')
                  ? const Color(0xFF5476D4)
                  : t.contains('bank')
                  ? const Color(0xFF159B70)
                  : const Color(0xFF9365CA);
              return SizedBox(
                width: 155,
                child: _AcctTile(
                  title:
                      '${acct.name} (${_dashboardAccountTypeLabel(AppLocalizations.of(context), acct.type)})',
                  amount: acct.balance,
                  currency: data.currency,
                  icon: icon,
                  color: color,
                  cardColor: palette.card,
                  outline: theme.colorScheme.outline,
                ),
              );
            }).toList(),
          ),
      ],
    ),
    );
  }
}

class _AcctTile extends StatelessWidget {
  final String title;
  final double amount;
  final String currency;
  final IconData icon;
  final Color color;
  final Color cardColor;
  final Color outline;

  const _AcctTile({
    required this.title,
    required this.amount,
    required this.currency,
    required this.icon,
    required this.color,
    required this.cardColor,
    required this.outline,
  });

  @override
  Widget build(BuildContext context) {
    final liquidGlass = LiquidGlassScope.of(context);
    return LiquidGlassSurface(
      tintColor: cardColor,
      accentColor: color,
      borderRadius: BorderRadius.circular(16),
      borderColorOverride:
          liquidGlass ? null : outline.withValues(alpha: 0.35),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 10),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              CurrencyFormatter.formatVisible(amount, currency: currency),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

class DashboardRecentSection extends StatelessWidget {
  final DashboardViewData data;
  final int maxItems;

  const DashboardRecentSection({
    super.key,
    required this.data,
    this.maxItems = 5,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = data.palette;
    final l10n = AppLocalizations.of(context);
    final homeVisibleTransactions = data.recentTransactions
        .where((tx) => tx.isVisibleOnHome)
        .toList();
    return TutorialAnchor(
      id: 'overview.recent',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DashboardSectionHeading(
            title: l10n.recentTransactions,
            actionLabel: l10n.viewAll,
            accent: palette.accent,
            onAction: data.onViewAllTransactions,
          ),
        const SizedBox(height: 10),
        if (homeVisibleTransactions.isEmpty)
          SizedBox(
            width: double.infinity,
            child: LiquidGlassSurface(
              tintColor: palette.card,
              accentColor: palette.accent,
              borderRadius: BorderRadius.circular(18),
              padding: const EdgeInsets.all(22),
              child: Text(
                l10n.noTransactionsRecordedHint,
                style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
          )
        else
          ...homeVisibleTransactions
              .take(maxItems)
              .map(
                (tx) => TransactionTile(
                  transaction: tx,
                  palette: palette,
                  currency: data.currency,
                  selectable: false,
                  onEditEmergency: () => data.onEditEmergency(tx),
                  onDelete: () => data.onDeleteTransaction(tx),
                ),
              ),
      ],
    ),
    );
  }
}

class DashboardSectionHeading extends StatelessWidget {
  final String title;
  final String actionLabel;
  final Color accent;
  final VoidCallback onAction;

  const DashboardSectionHeading({
    super.key,
    required this.title,
    required this.actionLabel,
    required this.accent,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: accent,
            ),
          ),
        ),
        TextButton(onPressed: onAction, child: Text(actionLabel)),
      ],
    );
  }
}

class DonutRingPainter extends CustomPainter {
  final double fraction;
  final Color color;
  final Color trackColor;
  final double strokeWidth;
  final double revealProgress;

  const DonutRingPainter({
    required this.fraction,
    required this.color,
    required this.trackColor,
    this.strokeWidth = 11,
    this.revealProgress = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = math.min(size.width, size.height) / 2 - strokeWidth / 2;
    if (radius <= 0) return;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);

    final sweep =
        (fraction.clamp(0.0, 1.0) * revealProgress.clamp(0.0, 1.0)) *
        2 *
        math.pi;
    if (sweep > 0) {
      final arcPaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweep,
        false,
        arcPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant DonutRingPainter oldDelegate) =>
      oldDelegate.fraction != fraction ||
      oldDelegate.color != color ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.revealProgress != revealProgress;
}

class MultiSliceDonutPainter extends CustomPainter {
  final List<({double value, Color color})> slices;
  final Color emptyTrackColor;
  final double revealProgress;

  const MultiSliceDonutPainter({
    required this.slices,
    required this.emptyTrackColor,
    this.revealProgress = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 14.0;
    final center = size.center(Offset.zero);
    final radius = math.min(size.width, size.height) / 2 - stroke / 2;
    if (radius <= 0) return;

    final total = slices.fold<double>(
      0.0,
      (s, x) => s + math.max(0.0, x.value),
    );
    if (total <= 0) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = emptyTrackColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke,
      );
      return;
    }

    final prog = revealProgress.clamp(0.0, 1.0);
    var start = -math.pi / 2;
    for (final s in slices) {
      if (s.value <= 0) continue;
      final sweep = (s.value / total) * 2 * math.pi * prog;
      if (sweep <= 0) continue;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        math.max(0.04, sweep - 0.03),
        false,
        Paint()
          ..color = s.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round,
      );
      start += (s.value / total) * 2 * math.pi * prog;
    }
  }

  @override
  bool shouldRepaint(covariant MultiSliceDonutPainter oldDelegate) =>
      oldDelegate.slices != slices ||
      oldDelegate.revealProgress != revealProgress;
}

class RisingBarsPainter extends CustomPainter {
  final List<({String label, double value})> bars;
  final Color barColor;
  final Color highlightColor;
  final double revealProgress;

  const RisingBarsPainter({
    required this.bars,
    required this.barColor,
    required this.highlightColor,
    this.revealProgress = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (bars.isEmpty) return;
    final maxVal = bars.fold<double>(1.0, (m, b) => math.max(m, b.value));
    final slotW = size.width / bars.length;
    final barW = math.min(28.0, slotW * 0.56);
    final prog = revealProgress.clamp(0.0, 1.0);

    for (var i = 0; i < bars.length; i++) {
      final frac = (bars[i].value / maxVal).clamp(0.08, 1.0);
      final barProg = ChartMath.staggeredBarProgress(prog, i, bars.length);
      final barH = math.max(3.0, frac * (size.height - 8) * barProg);
      final left = i * slotW + (slotW - barW) / 2;
      final top = size.height - barH;
      final rect = RRect.fromRectAndCorners(
        Rect.fromLTWH(left, top, barW, barH),
        topLeft: const Radius.circular(8),
        topRight: const Radius.circular(8),
      );
      final isLatest = i == bars.length - 1;
      canvas.drawRRect(
        rect,
        Paint()
          ..color = isLatest
              ? highlightColor
              : barColor.withValues(alpha: 0.68),
      );
    }
  }

  @override
  bool shouldRepaint(covariant RisingBarsPainter oldDelegate) =>
      oldDelegate.bars != bars ||
      oldDelegate.barColor != barColor ||
      oldDelegate.revealProgress != revealProgress;
}
