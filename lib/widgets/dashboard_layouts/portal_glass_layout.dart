import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/utils/currency_formatter.dart';
import 'package:mymoney/widgets/app_animations.dart';
import 'package:mymoney/widgets/dashboard_layouts/dashboard_shared_widgets.dart';

/// Preset 2: Portal Glass (Tender Portal / Physio Clinic)
/// Hero KPI trio, glowing circular progress donut, and rounded rising 7-day bar chart.
class PortalGlassDashboardLayout extends StatelessWidget {
  final DashboardViewData data;
  final bool wide;

  const PortalGlassDashboardLayout({
    super.key,
    required this.data,
    required this.wide,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final palette = data.palette;
    final incomeColor = isDark
        ? const Color(0xFF4CD995)
        : const Color(0xFF159B70);
    final expenseColor = isDark
        ? const Color(0xFFFF7A6B)
        : const Color(0xFFE16D55);

    final bars = data.last7DayExpenses(
      weekdayLabels: [
        l10n.dashboardWeekdayMondayShort,
        l10n.dashboardWeekdayTuesdayShort,
        l10n.dashboardWeekdayWednesdayShort,
        l10n.dashboardWeekdayThursdayShort,
        l10n.dashboardWeekdayFridayShort,
        l10n.dashboardWeekdaySaturdayShort,
        l10n.dashboardWeekdaySundayShort,
      ],
    );
    final budgetPct = data.budgetUsedPercent;
    final progressColor = budgetPct > 90
        ? expenseColor
        : (budgetPct > 75 ? Colors.orange.shade600 : palette.accent);

    final risingBarCard = Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.accent.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(
            color: palette.accent.withValues(alpha: isDark ? 0.14 : 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '7-Day Spending Pulse',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15.5,
                    color: palette.accent,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: palette.accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Live',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: palette.accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 140,
            width: double.infinity,
            child: AnimatedChartReveal(
              revealKey: bars.map((b) => b.value.round()).join('_'),
              builder: (context, progress) => CustomPaint(
                painter: RisingBarsPainter(
                  bars: bars,
                  barColor: palette.chart,
                  highlightColor: palette.accent,
                  revealProgress: progress,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: bars
                .map(
                  (b) => Text(
                    b.label,
                    style: TextStyle(
                      fontSize: 11,
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );

    final progressRingCard = InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: data.onOpenBudget,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: palette.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: palette.accent.withValues(alpha: 0.35)),
        ),
        child: Column(
          children: [
            Text(
              data.homeBudget != null
                  ? 'Budget Utilization'
                  : 'Expense / Income',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: palette.accent,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: 114,
              height: 114,
              child: AnimatedChartReveal(
                revealKey: budgetPct.toStringAsFixed(1),
                builder: (context, progress) => CustomPaint(
                  painter: DonutRingPainter(
                    fraction: budgetPct / 100.0,
                    color: progressColor,
                    trackColor: palette.chart.withValues(alpha: 0.16),
                    strokeWidth: 12,
                    revealProgress: progress,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${(budgetPct * progress).toStringAsFixed(0)}%',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: progressColor,
                          ),
                        ),
                        Text(
                          'used',
                          style: TextStyle(
                            fontSize: 11,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              data.homeBudget != null
                  ? data.homeBudget!.name
                  : 'Tap to configure budget',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );

    final heroTrio = wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 5,
                child: DashboardHeroBalanceCard(data: data, glassBorder: true),
              ),
              const SizedBox(width: 14),
              Expanded(
                flex: 3,
                child: DashboardSummaryKpiCard(
                  title: l10n.monthlyIncome,
                  amount: data.monthlyIncome,
                  currency: data.currency,
                  icon: Icons.south_west_rounded,
                  color: incomeColor,
                  cardColor: palette.card,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                flex: 3,
                child: DashboardSummaryKpiCard(
                  title: 'Monthly Expense',
                  amount: data.monthlyExpense,
                  currency: data.currency,
                  icon: Icons.north_east_rounded,
                  color: expenseColor,
                  cardColor: palette.card,
                ),
              ),
            ],
          )
        : Column(
            children: [
              DashboardHeroBalanceCard(data: data, glassBorder: true),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DashboardSummaryKpiCard(
                      title: 'Income',
                      amount: data.monthlyIncome,
                      currency: data.currency,
                      icon: Icons.south_west_rounded,
                      color: incomeColor,
                      cardColor: palette.card,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DashboardSummaryKpiCard(
                      title: 'Expense',
                      amount: data.monthlyExpense,
                      currency: data.currency,
                      icon: Icons.north_east_rounded,
                      color: expenseColor,
                      cardColor: palette.card,
                    ),
                  ),
                ],
              ),
            ],
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        heroTrio,
        const SizedBox(height: 16),
        DashboardQuickActionsBar(data: data),
        const SizedBox(height: 18),
        if (wide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 7, child: risingBarCard),
              const SizedBox(width: 16),
              Expanded(flex: 4, child: progressRingCard),
            ],
          )
        else ...[
          risingBarCard,
          const SizedBox(height: 14),
          SizedBox(width: double.infinity, child: progressRingCard),
        ],
        const SizedBox(height: 16),
        InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: data.onOpenInvestment,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              color: palette.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: palette.accent.withValues(alpha: 0.35)),
            ),
            child: Row(
              children: [
                Icon(Icons.trending_up_rounded, color: palette.accent),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Invested Portfolio (Separate from Total Balance)',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                    ),
                  ),
                ),
                AnimatedMetricValue(
                  value: data.totalInvestedAmount,
                  builder: (context, v) => Text(
                    CurrencyFormatter.format(v, currency: data.currency),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: palette.accent,
                      fontSize: 15,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        ScrollReveal(index: 2, child: DashboardAccountsSection(data: data)),
        const SizedBox(height: 24),
        ScrollReveal(index: 3, child: DashboardRecentSection(data: data)),
      ],
    );
  }
}
