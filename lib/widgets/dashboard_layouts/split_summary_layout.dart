import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/utils/currency_formatter.dart';
import 'package:mymoney/widgets/app_animations.dart';
import 'package:mymoney/widgets/dashboard_layouts/dashboard_shared_widgets.dart';

/// Preset 4: Split Summary Panel
/// Desktop: Wide left analytics & activity canvas paired with a pinned right summary panel.
/// Mobile (< 860 px): Stacks smoothly into clean vertical cards.
class SplitSummaryDashboardLayout extends StatelessWidget {
  final DashboardViewData data;
  final bool wide;

  const SplitSummaryDashboardLayout({
    super.key,
    required this.data,
    required this.wide,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final palette = data.palette;
    final incomeColor =
        isDark ? const Color(0xFF4CD995) : const Color(0xFF159B70);
    final expenseColor =
        isDark ? const Color(0xFFFF7A6B) : const Color(0xFFE16D55);

    final rightPanel = LiquidGlassSurface(
      tintColor: palette.card,
      accentColor: palette.accent,
      borderRadius: BorderRadius.circular(22),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DashboardHeroBalanceCard(data: data),
          const SizedBox(height: 16),
          DashboardBudgetCard(data: data),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: data.onOpenBudget,
              icon: const Icon(Icons.tune_rounded, size: 17),
              label: const Text('Adjust Budget'),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Account Signatures',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14.5,
              color: palette.accent,
            ),
          ),
          const SizedBox(height: 10),
          if (data.accounts.isEmpty)
            Text(
              'Cash: ${CurrencyFormatter.formatVisible(data.cashBalance, currency: data.currency)}\n'
              'Card: ${CurrencyFormatter.formatVisible(data.cardBalance, currency: data.currency)}\n'
              'UPI: ${CurrencyFormatter.formatVisible(data.upiBalance, currency: data.currency)}',
              style: const TextStyle(fontSize: 13, height: 1.6),
            )
          else
            ...data.accounts.map(
              (a) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${a.name} (${a.type})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    Text(
                      CurrencyFormatter.formatVisible(
                        a.balance,
                        currency: data.currency,
                      ),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: data.onManageAccounts,
            icon: const Icon(Icons.credit_card_rounded, size: 16),
            label: const Text('Manage Cards & Accounts'),
          ),
        ],
      ),
    );

    final leftCanvas = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: DashboardSummaryKpiCard(
                title: data.isOverallScope
                    ? 'Overall Income'
                    : AppLocalizations.of(context).monthlyIncome,
                amount: data.activeIncome,
                currency: data.currency,
                icon: Icons.trending_up_rounded,
                color: incomeColor,
                cardColor: palette.card,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DashboardSummaryKpiCard(
                title: data.isOverallScope
                    ? 'Overall Expenses'
                    : AppLocalizations.of(context).monthlyExpensesTitle,
                amount: data.activeExpense,
                currency: data.currency,
                icon: Icons.trending_down_rounded,
                color: expenseColor,
                cardColor: palette.card,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: data.onOpenInvestment,
          child: DashboardSummaryKpiCard(
            title: 'Invested Portfolio (Separate)',
            amount: data.totalInvestedAmount,
            currency: data.currency,
            icon: Icons.account_balance_wallet_outlined,
            color: palette.accent,
            cardColor: palette.card,
            trailingHint: 'Open Portfolio →',
          ),
        ),
        const SizedBox(height: 16),
        ScrollReveal(index: 1, child: DashboardQuickActionsBar(data: data)),
        const SizedBox(height: 22),
        ScrollReveal(index: 2, child: DashboardRecentSection(data: data, maxItems: 7)),
      ],
    );

    if (!wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          rightPanel,
          const SizedBox(height: 20),
          leftCanvas,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 7, child: leftCanvas),
        const SizedBox(width: 18),
        Expanded(flex: 5, child: rightPanel),
      ],
    );
  }
}
