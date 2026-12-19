import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/repositories/budget_repository.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/utils/currency_formatter.dart';
import 'package:mymoney/widgets/app_animations.dart';
import 'package:mymoney/widgets/charts/chart_theme_helpers.dart';
import 'package:mymoney/widgets/transaction_tile.dart';

class DashboardViewData {
  final ThemePalette palette;
  final String currency;
  final double totalBalance;
  final double monthlyIncome;
  final double monthlyExpense;
  final double totalInvestedAmount;
  final double cashBalance;
  final double cardBalance;
  final double upiBalance;
  final List<FinanceAccount> accounts;
  final BudgetRecord? homeBudget;
  final bool budgetOverviewLoading;
  final List<Transaction> recentTransactions;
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
  final Future<void> Function(Transaction) onEditEmergency;
  final Future<void> Function(Transaction) onDeleteTransaction;

  const DashboardViewData({
    required this.palette,
    required this.currency,
    required this.totalBalance,
    required this.monthlyIncome,
    required this.monthlyExpense,
    required this.totalInvestedAmount,
    required this.cashBalance,
    required this.cardBalance,
    required this.upiBalance,
    required this.accounts,
    required this.homeBudget,
    required this.budgetOverviewLoading,
    required this.recentTransactions,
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
    required this.onEditEmergency,
    required this.onDeleteTransaction,
  });

  double get budgetUsedPercent {
    final b = homeBudget;
    if (b == null || b.amount <= 0) {
      if (monthlyIncome <= 0) return 0;
      return ((monthlyExpense / monthlyIncome) * 100).clamp(0.0, 100.0);
    }
    return ((b.spent / b.amount) * 100).clamp(0.0, 100.0);
  }

  double get savingsRatePercent {
    if (monthlyIncome <= 0) return 0;
    return (((monthlyIncome - monthlyExpense) / monthlyIncome) * 100)
        .clamp(-100.0, 100.0);
  }

  List<({String label, double value})> last7DayExpenses() {
    final now = DateTime.now();
    final days = List.generate(7, (i) {
      final d = DateTime(now.year, now.month, now.day)
          .subtract(Duration(days: 6 - i));
      return d;
    });
    const shortDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days.map((day) {
      var sum = 0.0;
      for (final tx in recentTransactions) {
        if (!tx.isIncome &&
            !tx.isTransfer &&
            tx.date.year == day.year &&
            tx.date.month == day.month &&
            tx.date.day == day.day) {
          sum += tx.amount;
        }
      }
      return (label: shortDays[day.weekday - 1], value: sum);
    }).toList();
  }

  List<({String category, double amount, Color color})> topExpenseCategories() {
    final totals = <String, double>{};
    for (final tx in recentTransactions) {
      if (tx.isIncome || tx.isTransfer) continue;
      totals.update(tx.category, (v) => v + tx.amount, ifAbsent: () => tx.amount);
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = data.palette;
    final heroStart = isDark
        ? Color.lerp(palette.card, palette.accent, 0.35)!
        : palette.accent;
    final heroEnd = isDark
        ? Color.lerp(palette.background, palette.chart, 0.25)!
        : Color.lerp(palette.accent, const Color(0xFF0A1628), 0.32)!;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [heroStart, heroEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: glassBorder
            ? Border.all(
                color: palette.accent.withValues(alpha: 0.45),
                width: 1.2,
              )
            : null,
        boxShadow: [
          BoxShadow(
            color: heroStart.withValues(alpha: isDark ? 0.3 : 0.18),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'TOTAL BALANCE',
                  style: TextStyle(
                    color: Colors.white70,
                    letterSpacing: 1.4,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Tooltip(
                message: data.accounts.isEmpty
                    ? 'Money accounts included in Total Balance (Cash, Card, UPI)'
                    : 'Included in Total Balance: ${data.accounts.map((a) => a.name).join(', ')}',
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
                      '${data.accounts.length} active account${data.accounts.length == 1 ? '' : 's'}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: AnimatedMetricValue(
              value: data.totalBalance,
              builder: (context, animated) => Text(
                CurrencyFormatter.format(
                  animated,
                  currency: data.currency,
                  decimals: 2,
                ),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Row(
            children: [
              Icon(Icons.shield_outlined, color: Colors.white70, size: 15),
              SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Cash + Card + UPI only • Investments tracked separately',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class DashboardQuickActionsBar extends StatelessWidget {
  final DashboardViewData data;

  const DashboardQuickActionsBar({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final incomeColor =
        isDark ? const Color(0xFF4CD995) : const Color(0xFF159B70);
    final expenseColor =
        isDark ? const Color(0xFFFF7A6B) : const Color(0xFFE16D55);
    final palette = data.palette;

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _ActionPill(
          icon: Icons.add_rounded,
          label: 'Income / Expense',
          color: palette.accent,
          cardColor: palette.card,
          onTap: data.onAddTransaction,
        ),
        _ActionPill(
          icon: Icons.sync_alt_rounded,
          label: 'Transfer',
          color: palette.chart,
          cardColor: palette.card,
          onTap: data.onTransfer,
        ),
        _ActionPill(
          icon: Icons.emergency_rounded,
          label: 'Emergency',
          color: expenseColor,
          cardColor: palette.card,
          onTap: data.onAddEmergency,
        ),
        _ActionPill(
          icon: Icons.upload_file_rounded,
          label: 'Import Statement',
          color: incomeColor,
          cardColor: palette.card,
          onTap: data.onImportStatement,
        ),
        _ActionPill(
          icon: Icons.assignment_return_outlined,
          label: 'Refund Tracker',
          color: palette.accent,
          cardColor: palette.card,
          onTap: data.onOpenRefunds,
        ),
        _ActionPill(
          icon: Icons.notifications_active_outlined,
          label: 'Auto-Debits',
          color: palette.chart,
          cardColor: palette.card,
          onTap: data.onOpenAutopay,
        ),
      ],
    );
  }
}

class _ActionPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color cardColor;
  final VoidCallback onTap;

  const _ActionPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.cardColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: cardColor,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: theme.colorScheme.outline.withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 17, color: color),
              const SizedBox(width: 7),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: cardColor,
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
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: AnimatedMetricValue(
              value: amount,
              builder: (context, animated) => Text(
                CurrencyFormatter.format(animated, currency: currency),
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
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
    final budget = data.homeBudget;

    if (data.budgetOverviewLoading) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: palette.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: theme.colorScheme.outline.withValues(alpha: 0.35),
          ),
        ),
        child: const LinearProgressIndicator(minHeight: 6),
      );
    }

    if (budget == null) {
      return InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: data.onOpenBudget,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: palette.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: theme.colorScheme.outline.withValues(alpha: 0.35),
            ),
          ),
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
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Budget Planner',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Create a monthly limit (excludes emergencies).',
                      style: TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios_rounded, size: 16),
            ],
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

    return LimitWarningPulse(
      active: budget.isOverspent || isNearLimit,
      warningColor: statusColor,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: data.onOpenBudget,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: palette.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: (budget.isOverspent || isNearLimit)
                  ? statusColor.withValues(alpha: 0.55)
                  : theme.colorScheme.outline.withValues(alpha: 0.35),
            ),
          ),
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
                'Spent ${CurrencyFormatter.format(budget.spent, currency: data.currency)} of ${CurrencyFormatter.format(budget.amount, currency: data.currency)}',
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DashboardSectionHeading(
          title: 'My Accounts & Cards',
          actionLabel: 'Manage',
          accent: palette.accent,
          onAction: data.onManageAccounts,
        ),
        const SizedBox(height: 12),
        if (data.accounts.isEmpty)
          Row(
            children: [
              Expanded(
                child: _AcctTile(
                  title: 'Cash',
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
                  title: 'Card',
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
                  title: 'UPI',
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
                  title: '${acct.name} (${acct.type})',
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
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: outline.withValues(alpha: 0.35)),
      ),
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
              CurrencyFormatter.format(amount, currency: currency),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DashboardSectionHeading(
          title: 'Recent Transactions',
          actionLabel: 'View all',
          accent: palette.accent,
          onAction: data.onViewAllTransactions,
        ),
        const SizedBox(height: 10),
        if (data.recentTransactions.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: palette.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: theme.colorScheme.outline.withValues(alpha: 0.35),
              ),
            ),
            child: Text(
              'No transactions recorded yet. Add one using Quick Actions above.',
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
          )
        else
          ...data.recentTransactions.take(maxItems).map(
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

    final sweep = (fraction.clamp(0.0, 1.0) * revealProgress.clamp(0.0, 1.0)) *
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

    final total = slices.fold<double>(0.0, (s, x) => s + math.max(0.0, x.value));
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
          ..color = isLatest ? highlightColor : barColor.withValues(alpha: 0.68),
      );
    }
  }

  @override
  bool shouldRepaint(covariant RisingBarsPainter oldDelegate) =>
      oldDelegate.bars != bars ||
      oldDelegate.barColor != barColor ||
      oldDelegate.revealProgress != revealProgress;
}
