import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/screens/autopay_screen.dart';
import 'package:mymoney/screens/budget_screen.dart';
import 'package:mymoney/screens/emergency_screen.dart';
import 'package:mymoney/screens/lending_screen.dart';
import 'package:mymoney/screens/refund_tracker_screen.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/utils/currency_formatter.dart';
import 'package:mymoney/widgets/app_animations.dart';
import 'package:mymoney/widgets/financial_analysis_charts.dart';

class AnalysisScreen extends StatefulWidget {
  final List<Transaction> transactions;
  final List<FinanceAccount> accounts;
  final ThemePalette palette;
  final String currency;
  final double monthlyIncome;
  final double monthlyExpense;
  final double overallIncome;
  final double overallExpense;
  final double totalInvestedAmount;
  final String? initialSection;
  final VoidCallback onAddEmergency;
  final Future<void> Function(Transaction) onEditEmergency;
  final Future<void> Function(Transaction) onDeleteTransaction;
  final Future<void> Function() onDataChanged;
  final Future<void> Function({
    required String source,
    required double amount,
    required String accountId,
    required DateTime date,
  })?
  onRecordRefundInLedger;

  const AnalysisScreen({
    super.key,
    required this.transactions,
    this.accounts = const [],
    required this.palette,
    this.currency = '₹',
    required this.monthlyIncome,
    required this.monthlyExpense,
    required this.overallIncome,
    required this.overallExpense,
    required this.totalInvestedAmount,
    this.initialSection,
    required this.onAddEmergency,
    required this.onEditEmergency,
    required this.onDeleteTransaction,
    required this.onDataChanged,
    this.onRecordRefundInLedger,
  });

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  late String _section; // 'Overview' | 'Budgets' | 'Emergency' | 'Refunds' | 'Autopay'

  @override
  void initState() {
    super.initState();
    _section = widget.initialSection ?? 'Overview';
  }

  @override
  void didUpdateWidget(covariant AnalysisScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialSection != null &&
        widget.initialSection != oldWidget.initialSection) {
      _section = widget.initialSection!;
    }
  }

  Widget _metricCard(
    BuildContext context,
    String title,
    double amount,
    String subtitle,
    Color color,
  ) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: widget.palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12.5,
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: AnimatedMetricValue(
              value: amount,
              builder: (context, v) => Text(
                CurrencyFormatter.format(v, currency: widget.currency),
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 11,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _ratioBar(
    BuildContext context,
    String title,
    double amount,
    double max,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${widget.currency}${amount.toStringAsFixed(0)}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 7),
        AnimatedFractionBar(
          fraction: max <= 0 ? 0 : (amount / max).clamp(0.0, 1.0),
          color: color,
          trackColor: widget.palette.chart.withValues(alpha: 0.14),
          height: 10,
        ),
      ],
    );
  }

  List<Widget> _buildCategoryRows(BuildContext context) {
    final totals = <String, double>{};
    for (final tx in widget.transactions) {
      if (tx.isTransfer) continue;
      if (!tx.isIncome) {
        final label = tx.isInvestment ? 'Investment • ${tx.category}' : tx.category;
        totals.update(label, (v) => v + tx.amount, ifAbsent: () => tx.amount);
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
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: widget.palette.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: Theme.of(context).colorScheme.outline.withValues(
                alpha: 0.35,
              ),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.14),
              child: Icon(Icons.category_outlined, color: color, size: 19),
            ),
            title: Text(entry.key),
            trailing: Text(
              '${widget.currency}${entry.value.toStringAsFixed(0)}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
      );
    }).toList();
  }

  Widget _buildAccountBreakdown(
    BuildContext context,
    Color incomeColor,
    Color expenseColor,
  ) {
    final theme = Theme.of(context);
    if (widget.accounts.isEmpty) {
      // Fallback grouping by payment method if no explicit FinanceAccount list was supplied
      final byMethod = <String, ({double income, double expense})>{};
      for (final tx in widget.transactions) {
        if (tx.isTransfer) continue;
        final key = tx.accountName ?? tx.method;
        final prev = byMethod[key] ?? (income: 0.0, expense: 0.0);
        byMethod[key] = (
          income: prev.income + (tx.isIncome ? tx.amount : 0.0),
          expense: prev.expense + (tx.isIncome ? 0.0 : tx.amount),
        );
      }
      if (byMethod.isEmpty) {
        return const Text(
          'No card or account activity recorded yet.',
          style: TextStyle(fontSize: 13),
        );
      }
      return Column(
        children: byMethod.entries.map((entry) {
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: widget.palette.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: theme.colorScheme.outline.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    entry.key,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Text(
                  CurrencyFormatter.format(
                    entry.value.income,
                    currency: widget.currency,
                    showPositiveSign: true,
                  ),
                  style: TextStyle(
                    color: incomeColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  CurrencyFormatter.formatSigned(
                    entry.value.expense,
                    isIncome: false,
                    currency: widget.currency,
                  ),
                  style: TextStyle(
                    color: expenseColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      );
    }

    return Column(
      children: widget.accounts.map((acct) {
        var inc = 0.0;
        var exp = 0.0;
        var xferIn = 0.0;
        var xferOut = 0.0;
        for (final tx in widget.transactions) {
          if (tx.isTransfer) {
            if (tx.toAccountId == acct.id) xferIn += tx.amount;
            if (tx.fromAccountId == acct.id) xferOut += tx.amount;
          } else {
            final matchesId = tx.accountId == acct.id;
            final matchesFallback =
                tx.accountId == null &&
                tx.method.toLowerCase() == acct.type.toLowerCase();
            if (matchesId || matchesFallback) {
              if (tx.isIncome) {
                inc += tx.amount;
              } else {
                exp += tx.amount;
              }
            }
          }
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: widget.palette.card,
            borderRadius: BorderRadius.circular(16),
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
                    radius: 16,
                    backgroundColor:
                        widget.palette.accent.withValues(alpha: 0.14),
                    child: Icon(
                      acct.type == 'Card'
                          ? Icons.credit_card
                          : acct.type == 'UPI'
                          ? Icons.qr_code_2
                          : Icons.account_balance_wallet,
                      size: 16,
                      color: widget.palette.accent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          acct.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14.5,
                          ),
                        ),
                        Text(
                          acct.type,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    CurrencyFormatter.format(
                      acct.balance,
                      currency: widget.currency,
                    ),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: widget.palette.accent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  Text(
                    'Income: ${CurrencyFormatter.format(inc, currency: widget.currency, showPositiveSign: true)}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: incomeColor,
                    ),
                  ),
                  Text(
                    'Spent: ${CurrencyFormatter.formatSigned(exp, isIncome: false, currency: widget.currency)}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: expenseColor,
                    ),
                  ),
                  if (xferIn > 0)
                    Text(
                      'Transfer In: ${CurrencyFormatter.format(xferIn, currency: widget.currency, showPositiveSign: true)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  if (xferOut > 0)
                    Text(
                      'Transfer Out: ${CurrencyFormatter.formatSigned(xferOut, isIncome: false, currency: widget.currency)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final incomeColor =
        isDark ? const Color(0xFF4CD995) : const Color(0xFF159B70);
    final expenseColor =
        isDark ? const Color(0xFFFF7A6B) : const Color(0xFFE16D55);

    final monthlyNet = widget.monthlyIncome - widget.monthlyExpense;
    final overallNet = widget.overallIncome - widget.overallExpense;
    final monthlyMax =
        widget.monthlyIncome > widget.monthlyExpense
            ? widget.monthlyIncome
            : widget.monthlyExpense;
    final overallMax =
        widget.overallIncome > widget.overallExpense
            ? widget.overallIncome
            : widget.overallExpense;

    final chartData = widget.transactions
        .where((t) => !t.isTransfer)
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

    final sections = [
      (key: 'Overview', label: 'Analytics', icon: Icons.analytics_outlined),
      (
        key: 'Budgets',
        label: 'Budgets',
        icon: Icons.account_balance_wallet_outlined,
      ),
      (key: 'Emergency', label: 'Emergency', icon: Icons.emergency_outlined),
      (key: 'Refunds', label: 'Refunds', icon: Icons.receipt_long_outlined),
      (
        key: 'Autopay',
        label: 'Autopay',
        icon: Icons.notifications_active_outlined,
      ),
      (
        key: 'Lending',
        label: 'Lending & Borrowing',
        icon: Icons.handshake_outlined,
      ),
    ];

    final header = Padding(
      padding: const EdgeInsets.fromLTRB(22, 10, 22, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.of(context).navAnalysis,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: widget.palette.accent,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: sections.map((sec) {
              final selected = _section == sec.key;
              return ChoiceChip(
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                avatar: Icon(sec.icon, size: 15),
                label: Text(sec.label),
                labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                selected: selected,
                onSelected: (_) {
                  if (sec.key == 'Lending') {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            LendingScreen(accentColor: widget.palette.accent),
                      ),
                    );
                    return;
                  }
                  setState(() => _section = sec.key);
                },
              );
            }).toList(),
          ),
        ],
      ),
    );

    return NestedScrollView(
      headerSliverBuilder: (context, _) => [
        SliverToBoxAdapter(child: header),
      ],
      body: AnimatedTabStage(
        activeKey: ValueKey<String>(_section),
        child: switch (_section) {
          'Budgets' => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: BudgetScreen(
                embedded: true,
                onChanged: () {
                  widget.onDataChanged();
                },
              ),
            ),
          'Emergency' => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: EmergencyScreen(
                allTransactions: widget.transactions,
                palette: widget.palette,
                currency: widget.currency,
                embedded: true,
                onAddEmergency: widget.onAddEmergency,
                onEditEmergency: widget.onEditEmergency,
                onDeleteTransaction: widget.onDeleteTransaction,
              ),
            ),
          'Refunds' => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: RefundTrackerScreen(
                palette: widget.palette,
                currency: widget.currency,
                embedded: true,
                accounts: widget.accounts,
                onRecordReceivedInLedger: widget.onRecordRefundInLedger,
              ),
            ),
          'Autopay' => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: AutopayScreen(
                palette: widget.palette,
                currency: widget.currency,
                embedded: true,
                accounts: widget.accounts,
              ),
            ),
          _ => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 108),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _metricCard(
                          context,
                          AppLocalizations.of(context).monthlySavingsTitle,
                          monthlyNet,
                          AppLocalizations.of(context).monthlySavingsSubtitle,
                          monthlyNet >= 0 ? incomeColor : expenseColor,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _metricCard(
                          context,
                          AppLocalizations.of(context).overallSavingsTitle,
                          overallNet,
                          AppLocalizations.of(context).overallSavingsSubtitle,
                          overallNet >= 0 ? incomeColor : expenseColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: _metricCard(
                      context,
                      AppLocalizations.of(context).investedAmountSeparateTitle,
                      widget.totalInvestedAmount,
                      AppLocalizations.of(context).investedAmountSeparateSubtitle,
                      widget.palette.accent,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: widget.palette.card,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: theme.colorScheme.outline.withValues(
                          alpha: 0.35,
                        ),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppLocalizations.of(context).monthlyIncomeVsExpensesTitle,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: widget.palette.accent,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _ratioBar(
                          context,
                          AppLocalizations.of(context).monthlyIncome,
                          widget.monthlyIncome,
                          monthlyMax,
                          incomeColor,
                        ),
                        const SizedBox(height: 14),
                        _ratioBar(
                          context,
                          AppLocalizations.of(context).monthlyExpensesInclBuy,
                          widget.monthlyExpense,
                          monthlyMax,
                          expenseColor,
                        ),
                        const SizedBox(height: 20),
                        Divider(
                          color: theme.colorScheme.outline.withValues(
                            alpha: 0.4,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Overall Income vs Expenses',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: widget.palette.accent,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _ratioBar(
                          context,
                          'Overall Income',
                          widget.overallIncome,
                          overallMax,
                          incomeColor,
                        ),
                        const SizedBox(height: 14),
                        _ratioBar(
                          context,
                          'Overall Expenses (incl. Buy)',
                          widget.overallExpense,
                          overallMax,
                          expenseColor,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Cards & Accounts Breakdown',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: widget.palette.accent,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Balances, income, spending, and transfers per card/account (transfers do not alter Total Balance).',
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildAccountBreakdown(context, incomeColor, expenseColor),
                  const SizedBox(height: 18),
                  FinancialAnalysisCharts(
                    transactions: chartData,
                    accentColor: widget.palette.accent,
                    cardColor: widget.palette.card,
                    chartColor: widget.palette.chart,
                    currency: widget.currency,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Category Breakdown',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: widget.palette.accent,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ..._buildCategoryRows(context),
                ],
              ),
            ),
        },
      ),
    );
  }
}
