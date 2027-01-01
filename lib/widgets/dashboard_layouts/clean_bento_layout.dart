import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/utils/currency_formatter.dart';
import 'package:mymoney/widgets/app_animations.dart';
import 'package:mymoney/widgets/dashboard_layouts/dashboard_shared_widgets.dart';

/// Preset 1: Clean Bento Light/Dark (V22 / V63)
/// Airy bento card grid, stat tiles, horizontal cashflow comparison bars & account share donut.
class CleanBentoDashboardLayout extends StatelessWidget {
  final DashboardViewData data;
  final bool wide;

  const CleanBentoDashboardLayout({
    super.key,
    required this.data,
    required this.wide,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final incomeColor =
        isDark ? const Color(0xFF4CD995) : const Color(0xFF159B70);
    final expenseColor =
        isDark ? const Color(0xFFFF7A6B) : const Color(0xFFE16D55);
    final palette = data.palette;

    final hero = DashboardHeroBalanceCard(data: data);
    final kpis = Column(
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
            const SizedBox(width: 14),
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
            title: AppLocalizations.of(context).investedCapitalTitle,
            amount: data.totalInvestedAmount,
            currency: data.currency,
            icon: Icons.account_balance_wallet_outlined,
            color: theme.colorScheme.primary,
            cardColor: palette.card,
            trailingHint: AppLocalizations.of(context).openPortfolioHint,
          ),
        ),
      ],
    );

    final shareDonutCard = _AccountShareDonutCard(
      data: data,
      incomeColor: incomeColor,
      expenseColor: expenseColor,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (wide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 6, child: hero),
              const SizedBox(width: 16),
              Expanded(flex: 6, child: kpis),
            ],
          )
        else ...[
          hero,
          const SizedBox(height: 16),
          DashboardQuickActionsBar(data: data),
          const SizedBox(height: 18),
          kpis,
        ],
        if (wide) ...[
          const SizedBox(height: 18),
          DashboardQuickActionsBar(data: data),
        ],
        const SizedBox(height: 18),
        if (wide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 7, child: shareDonutCard),
              const SizedBox(width: 16),
              Expanded(flex: 5, child: DashboardBudgetCard(data: data)),
            ],
          )
        else ...[
          shareDonutCard,
          const SizedBox(height: 16),
          DashboardBudgetCard(data: data),
        ],
        const SizedBox(height: 24),
        ScrollReveal(
          index: 2,
          child: DashboardAccountsSection(data: data),
        ),
        const SizedBox(height: 24),
        ScrollReveal(
          index: 3,
          child: DashboardRecentSection(data: data),
        ),
      ],
    );
  }
}

class _AccountShareDonutCard extends StatelessWidget {
  final DashboardViewData data;
  final Color incomeColor;
  final Color expenseColor;

  const _AccountShareDonutCard({
    required this.data,
    required this.incomeColor,
    required this.expenseColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accentColor = theme.colorScheme.primary;
    final palette = data.palette;
    final maxBar = [
      data.activeIncome,
      data.activeExpense,
      data.totalInvestedAmount,
      1.0,
    ].reduce((a, b) => a > b ? a : b);

    final slices = [
      (value: data.cashBalance.clamp(0.0, double.infinity), color: const Color(0xFFE89B1E)),
      (value: data.cardBalance.clamp(0.0, double.infinity), color: palette.accent),
      (value: data.upiBalance.clamp(0.0, double.infinity), color: palette.chart),
    ];

    return LiquidGlassSurface(
      tintColor: palette.card,
      accentColor: palette.accent,
      borderRadius: BorderRadius.circular(20),
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          SizedBox(
            width: 104,
            height: 104,
            child: AnimatedChartReveal(
              revealKey: slices.map((s) => s.value.round()).join('_'),
              builder: (context, progress) => CustomPaint(
                painter: MultiSliceDonutPainter(
                  slices: slices,
                  emptyTrackColor: palette.chart.withValues(alpha: 0.14),
                  revealProgress: progress,
                ),
                child: Center(
                  child: Text(
                    AppLocalizations.of(context).mixLabel,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: accentColor,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocalizations.of(context).cashflowPortfolioMix,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5,
                    color: accentColor,
                  ),
                ),
                const SizedBox(height: 10),
                _HorizBar(
                  label: AppLocalizations.of(context).incomeLabel,
                  value: data.activeIncome,
                  max: maxBar,
                  color: incomeColor,
                  currency: data.currency,
                ),
                const SizedBox(height: 7),
                _HorizBar(
                  label: AppLocalizations.of(context).expenseLabel,
                  value: data.activeExpense,
                  max: maxBar,
                  color: expenseColor,
                  currency: data.currency,
                ),
                const SizedBox(height: 7),
                _HorizBar(
                  label: AppLocalizations.of(context).investedLabel,
                  value: data.totalInvestedAmount,
                  max: maxBar,
                  color: palette.chart,
                  currency: data.currency,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HorizBar extends StatelessWidget {
  final String label;
  final double value;
  final double max;
  final Color color;
  final String currency;

  const _HorizBar({
    required this.label,
    required this.value,
    required this.max,
    required this.color,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(label, style: const TextStyle(fontSize: 11.5)),
            ),
            Text(
              CurrencyFormatter.formatVisible(value, currency: currency),
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 3),
        AnimatedFractionBar(
          fraction: max <= 0 ? 0 : (value / max).clamp(0.0, 1.0),
          color: color,
          trackColor: color.withValues(alpha: 0.14),
          height: 6,
        ),
      ],
    );
  }
}
