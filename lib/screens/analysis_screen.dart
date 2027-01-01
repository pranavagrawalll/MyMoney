import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/finance_transaction.dart';
import 'package:mymoney/models/household_group.dart';
import 'package:mymoney/models/lending_entry.dart';
import 'package:mymoney/models/safekeeping_entry.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/screens/autopay_screen.dart';
import 'package:mymoney/screens/budget_screen.dart';
import 'package:mymoney/screens/emergency_screen.dart';
import 'package:mymoney/screens/export_data_screen.dart';
import 'package:mymoney/screens/lending_screen.dart';
import 'package:mymoney/screens/refund_tracker_screen.dart';
import 'package:mymoney/screens/safekeeping_screen.dart';
import 'package:mymoney/services/data_export_service.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/utils/currency_formatter.dart';
import 'package:mymoney/widgets/app_animations.dart';
import 'package:mymoney/widgets/financial_analysis_charts.dart';
import 'package:mymoney/widgets/page_tutorial_overlay.dart';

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
  final double totalBalance;
  final List<LendingEntry> lendingEntries;
  final List<SafekeepingEntry> safekeepingEntries;
  final List<HouseholdGroup> householdGroups;
  final String? initialSection;
  final ValueChanged<String>? onSectionChanged;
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
    this.totalBalance = 0,
    this.lendingEntries = const [],
    this.safekeepingEntries = const [],
    this.householdGroups = const [],
    this.initialSection,
    this.onSectionChanged,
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
  late String
  _section; // 'Overview' | 'Budgets' | 'Emergency' | 'Refunds' | 'Autopay'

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

  void _selectSection(String section) {
    if (_section == section) return;
    setState(() => _section = section);
    widget.onSectionChanged?.call(section);
  }

  Future<void> _exportAnalysisReport(BuildContext context, ExportFormat format) async {
    final now = DateTime.now();
    final earliest = widget.transactions.isEmpty
        ? now.subtract(const Duration(days: 90))
        : widget.transactions
              .map((t) => t.date)
              .reduce((a, b) => a.isBefore(b) ? a : b);
    final financeTxs = widget.transactions
        .where((t) => !t.isTransfer && !t.isInvestment && !t.isLending && !t.isSafekeeping)
        .map(
          (t) => FinanceTransaction(
            id: t.id,
            accountId: t.accountId,
            title: t.title,
            amount: t.amount,
            category: t.category,
            paymentMethod: t.method,
            isIncome: t.isIncome,
            isEmergency: t.isEmergency,
            emergencyReason: t.emergencyReason,
            date: t.date,
          ),
        )
        .toList();
    final bundle = ExportDataBundle(
      startDate: earliest,
      endDate: now,
      sections: {
        ExportSection.analysis,
        ExportSection.transactions,
        if (_section == 'Lending' || _section == 'Safekeeping')
          ExportSection.lendingLedger,
      },
      currencySymbol: widget.currency,
      transactions: financeTxs,
      accounts: widget.accounts,
      lendingEntries: widget.lendingEntries,
      safekeepingEntries: widget.safekeepingEntries,
    );
    try {
      final Uint8List bytes = switch (format) {
        ExportFormat.pdf => await DataExportService.buildPdf(bundle),
        ExportFormat.xlsx => DataExportService.buildExcel(bundle),
        ExportFormat.csv => Uint8List.fromList(
          utf8.encode(DataExportService.buildCsv(bundle)),
        ),
        ExportFormat.json => Uint8List.fromList(
          utf8.encode(DataExportService.buildJson(bundle)),
        ),
        ExportFormat.txt => Uint8List.fromList(
          utf8.encode(DataExportService.buildText(bundle)),
        ),
      };
      final ext = switch (format) {
        ExportFormat.pdf => 'pdf',
        ExportFormat.xlsx => 'xlsx',
        ExportFormat.csv => 'csv',
        ExportFormat.json => 'json',
        ExportFormat.txt => 'txt',
      };
      final fileName =
          'mymoney_analysis_${_section.toLowerCase()}_${now.toIso8601String().split('T').first}.$ext';
      final savedPath = await FilePicker.saveFile(
        dialogTitle: 'Export Analysis Report',
        fileName: fileName,
        bytes: bytes,
      );
      if (!context.mounted) return;
      if (savedPath != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Exported $fileName')),
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed: $e')),
      );
    }
  }

  Future<void> _openExportOptionsSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.file_download_outlined, color: widget.palette.accent),
                  const SizedBox(width: 8),
                  Text(
                    'Export $_section Report',
                    style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Download a clean report from Analysis in your preferred format.',
                style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                  color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final entry in const [
                    (ExportFormat.pdf, 'PDF', Icons.picture_as_pdf_outlined),
                    (ExportFormat.xlsx, 'Excel', Icons.table_chart_outlined),
                    (ExportFormat.csv, 'CSV', Icons.grid_on_rounded),
                    (ExportFormat.json, 'JSON', Icons.data_object_rounded),
                    (ExportFormat.txt, 'Text', Icons.description_outlined),
                  ])
                    ActionChip(
                      key: ValueKey('analysis_export_${entry.$1.name}_btn'),
                      avatar: Icon(entry.$3, size: 16, color: widget.palette.accent),
                      label: Text(
                        entry.$2,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        _exportAnalysisReport(context, entry.$1);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const ValueKey('analysis_open_full_export_btn'),
                  style: FilledButton.styleFrom(
                    backgroundColor: widget.palette.accent,
                  ),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ExportDataScreen(
                          accentColor: widget.palette.accent,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.tune_rounded, size: 18),
                  label: const Text('Full Export & CA Reports'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metricCard(
    BuildContext context,
    String title,
    double amount,
    String subtitle,
    Color color,
  ) {
    final theme = Theme.of(context);
    return LiquidGlassSurface(
      borderRadius: BorderRadius.circular(18),
      tintColor: widget.palette.card,
      accentColor: widget.palette.accent,
      padding: const EdgeInsets.all(16),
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
                CurrencyFormatter.formatVisible(v, currency: widget.currency),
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
                maxLines: 2,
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

  String _localizedCategoryLabel(AppLocalizations l10n, String category) =>
      switch (category) {
        'Food' => l10n.budgetCategoryFood,
        'Travel' => l10n.budgetCategoryTravel,
        'Personal' => l10n.budgetCategoryPersonal,
        'Work' => l10n.budgetCategoryWork,
        'Bills' => l10n.budgetCategoryBills,
        'Shopping' => l10n.budgetCategoryShopping,
        'Health' => l10n.budgetCategoryHealth,
        'Education' => l10n.budgetCategoryEducation,
        'Other' => l10n.budgetCategoryOther,
        _ => category,
      };

  List<Widget> _buildCategoryRows(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final totals = <String, double>{};
    for (final tx in widget.transactions) {
      if (tx.isTransfer) continue;
      if (!tx.isIncome) {
        final category = _localizedCategoryLabel(l10n, tx.category);
        final label = tx.isInvestment
            ? l10n.analysisInvestmentCategory(category)
            : category;
        totals.update(label, (v) => v + tx.amount, ifAbsent: () => tx.amount);
      }
    }
    if (totals.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(AppLocalizations.of(context).analysisNoExpenseCategories),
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
        child: LiquidGlassSurface(
          borderRadius: BorderRadius.circular(14),
          tintColor: widget.palette.card,
          accentColor: widget.palette.accent,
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
        return Text(
          AppLocalizations.of(context).analysisNoAccountActivity,
          style: const TextStyle(fontSize: 13),
        );
      }
      return Column(
        children: byMethod.entries.map((entry) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: LiquidGlassSurface(
              borderRadius: BorderRadius.circular(16),
              tintColor: widget.palette.card,
              accentColor: widget.palette.accent,
              padding: const EdgeInsets.all(14),
              child: Row(
              children: [
                Expanded(
                  child: Text(
                    entry.key,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Text(
                  CurrencyFormatter.formatVisible(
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

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: LiquidGlassSurface(
            borderRadius: BorderRadius.circular(16),
            tintColor: widget.palette.card,
            accentColor: widget.palette.accent,
            padding: const EdgeInsets.all(14),
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: widget.palette.accent.withValues(
                      alpha: 0.14,
                    ),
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
                    CurrencyFormatter.formatVisible(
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
                    AppLocalizations.of(context).analysisIncomeAmount(
                      CurrencyFormatter.formatVisible(
                        inc,
                        currency: widget.currency,
                        showPositiveSign: true,
                      ),
                    ),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: incomeColor,
                    ),
                  ),
                  Text(
                    AppLocalizations.of(context).analysisSpentAmount(
                      CurrencyFormatter.formatSigned(
                        exp,
                        isIncome: false,
                        currency: widget.currency,
                      ),
                    ),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: expenseColor,
                    ),
                  ),
                  if (xferIn > 0)
                    Text(
                      AppLocalizations.of(context).analysisTransferInAmount(
                        CurrencyFormatter.formatVisible(
                          xferIn,
                          currency: widget.currency,
                          showPositiveSign: true,
                        ),
                      ),
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  if (xferOut > 0)
                    Text(
                      AppLocalizations.of(context).analysisTransferOutAmount(
                        CurrencyFormatter.formatSigned(
                          xferOut,
                          isIncome: false,
                          currency: widget.currency,
                        ),
                      ),
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ],
          ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCommitmentsSummaryCard(
    BuildContext context, {
    required Color incomeColor,
    required Color expenseColor,
  }) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lentOpen = widget.lendingEntries
        .where((e) => !e.isSettled && e.direction == LendingDirection.lent)
        .fold<double>(0, (s, e) => s + e.remainingBalance());
    final borrowedOpen = widget.lendingEntries
        .where((e) => !e.isSettled && e.direction == LendingDirection.borrowed)
        .fold<double>(0, (s, e) => s + e.remainingBalance());
    final skGiven = widget.safekeepingEntries
        .where((e) => !e.isReturned && e.direction == SafekeepingDirection.given)
        .fold<double>(0, (s, e) => s + e.finalAmount);
    final skTaken = widget.safekeepingEntries
        .where((e) => !e.isReturned && e.direction == SafekeepingDirection.taken)
        .fold<double>(0, (s, e) => s + e.finalAmount);
    final netCommitments = (lentOpen + skGiven) - (borrowedOpen + skTaken);
    final projectedNetWorth = widget.totalBalance + netCommitments;

    return LiquidGlassSurface(
      borderRadius: BorderRadius.circular(18),
      tintColor: widget.palette.card,
      accentColor: widget.palette.accent,
      padding: const EdgeInsets.all(18),
      child: SizedBox(
        width: double.infinity,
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
                  fontSize: 15.5,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              _miniStat(
                l10n.lentShort,
                CurrencyFormatter.formatVisible(lentOpen, currency: widget.currency),
                incomeColor,
              ),
              _miniStat(
                l10n.borrowedLoansShort,
                CurrencyFormatter.formatVisible(
                  borrowedOpen,
                  currency: widget.currency,
                ),
                expenseColor,
              ),
              _miniStat(
                l10n.safeKeepingGiven,
                CurrencyFormatter.formatVisible(skGiven, currency: widget.currency),
                widget.palette.accent,
              ),
              _miniStat(
                l10n.safeKeepingTaken,
                CurrencyFormatter.formatVisible(skTaken, currency: widget.currency),
                theme.colorScheme.tertiary,
              ),
              _miniStat(
                l10n.netPositionLabel,
                CurrencyFormatter.formatVisible(
                  projectedNetWorth,
                  currency: widget.currency,
                ),
                projectedNetWorth >= 0 ? incomeColor : expenseColor,
              ),
            ],
          ),
        ],
      ),
      ),
    );
  }

  Widget _miniStat(String label, String value, Color color) => Container(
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
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final incomeColor = isDark
        ? const Color(0xFF4CD995)
        : const Color(0xFF159B70);
    final expenseColor = isDark
        ? const Color(0xFFFF7A6B)
        : const Color(0xFFE16D55);

    final monthlyNet = widget.monthlyIncome - widget.monthlyExpense;
    final overallNet = widget.overallIncome - widget.overallExpense;
    final monthlyMax = widget.monthlyIncome > widget.monthlyExpense
        ? widget.monthlyIncome
        : widget.monthlyExpense;
    final overallMax = widget.overallIncome > widget.overallExpense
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
      (
        key: 'Safekeeping',
        label: AppLocalizations.of(context).safeKeepingTitle,
        icon: Icons.lock_outline_rounded,
      ),
    ];

    final headerPadH = MediaQuery.sizeOf(context).width < 400 ? 14.0 : 22.0;
    final header = Padding(
      padding: EdgeInsets.fromLTRB(headerPadH, 10, headerPadH, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  AppLocalizations.of(context).navAnalysis,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: widget.palette.accent,
                  ),
                ),
              ),
              OutlinedButton.icon(
                key: const ValueKey('analysis_export_btn'),
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: widget.palette.accent,
                  side: BorderSide(
                    color: widget.palette.accent.withValues(alpha: 0.45),
                  ),
                ),
                onPressed: () => _openExportOptionsSheet(context),
                icon: const Icon(Icons.file_download_outlined, size: 17),
                label: const Text(
                  'Export',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TutorialAnchor(
            id: 'analysis.sections',
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: sections.map((sec) {
                final selected = _section == sec.key;
                final liquidGlass = LiquidGlassScope.of(context);
                final isDark = Theme.of(context).brightness == Brightness.dark;
                final chip = ChoiceChip(
                  showCheckmark: false,
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  avatar: Icon(
                    sec.icon,
                    size: 15,
                    color: selected
                        ? (isDark
                              ? Colors.white
                              : Theme.of(context).colorScheme.primary)
                        : (liquidGlass
                              ? (isDark
                                    ? Colors.white.withValues(alpha: 0.85)
                                    : Theme.of(context).colorScheme.onSurfaceVariant)
                              : null),
                  ),
                  label: Text(
                    sec.label,
                    style: liquidGlass
                        ? TextStyle(
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: selected
                                ? (isDark
                                      ? Colors.white
                                      : Theme.of(context).colorScheme.primary)
                                : Theme.of(context).colorScheme.onSurface,
                          )
                        : null,
                  ),
                  labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                  selected: selected,
                  color: liquidGlass
                      ? const WidgetStatePropertyAll(Colors.transparent)
                      : null,
                  backgroundColor: liquidGlass ? Colors.transparent : null,
                  selectedColor: liquidGlass ? Colors.transparent : null,
                  surfaceTintColor: liquidGlass ? Colors.transparent : null,
                  elevation: liquidGlass ? 0 : null,
                  pressElevation: liquidGlass ? 0 : null,
                  side: liquidGlass ? BorderSide.none : null,
                  onSelected: (_) {
                    _selectSection(sec.key);
                  },
                );
                if (!liquidGlass) return chip;
                return LiquidGlassPillSurface(
                  selected: selected,
                  tintColor: widget.palette.card,
                  accentColor: widget.palette.accent,
                  child: chip,
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );

    return NestedScrollView(
      headerSliverBuilder: (context, _) => [SliverToBoxAdapter(child: header)],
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
          'Lending' => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: LendingScreen(
              accentColor: widget.palette.accent,
              embedded: true,
              onChanged: () {
                widget.onDataChanged();
              },
            ),
          ),
          'Safekeeping' => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: SafekeepingScreen(
              accentColor: widget.palette.accent,
              embedded: true,
              onChanged: () {
                widget.onDataChanged();
              },
            ),
          ),
          _ => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 108),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TutorialAnchor(
                  id: 'analysis.savings',
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      if (constraints.maxWidth < 360) {
                        return Column(
                          children: [
                            _metricCard(
                              context,
                              AppLocalizations.of(context).monthlySavingsTitle,
                              monthlyNet,
                              AppLocalizations.of(context).monthlySavingsSubtitle,
                              monthlyNet >= 0 ? incomeColor : expenseColor,
                            ),
                            const SizedBox(height: 10),
                            _metricCard(
                              context,
                              AppLocalizations.of(context).overallSavingsTitle,
                              overallNet,
                              AppLocalizations.of(context).overallSavingsSubtitle,
                              overallNet >= 0 ? incomeColor : expenseColor,
                            ),
                          ],
                        );
                      }
                      return Row(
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
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                TutorialAnchor(
                  id: 'analysis.invested',
                  child: SizedBox(
                    width: double.infinity,
                    child: _metricCard(
                      context,
                      AppLocalizations.of(context).investedAmountSeparateTitle,
                      widget.totalInvestedAmount,
                      AppLocalizations.of(context).investedAmountSeparateSubtitle,
                      widget.palette.accent,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TutorialAnchor(
                  id: 'analysis.commitments',
                  child: _buildCommitmentsSummaryCard(
                    context,
                    incomeColor: incomeColor,
                    expenseColor: expenseColor,
                  ),
                ),
                const SizedBox(height: 18),
                TutorialAnchor(
                  id: 'analysis.cashflow',
                  child: LiquidGlassSurface(
                    borderRadius: BorderRadius.circular(20),
                    tintColor: widget.palette.card,
                    accentColor: widget.palette.accent,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppLocalizations.of(context)
                            .monthlyIncomeVsExpensesTitle,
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
                        color: theme.colorScheme.outline.withValues(alpha: 0.4),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        AppLocalizations.of(context)
                            .analysisOverallIncomeVsExpenses,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: widget.palette.accent,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _ratioBar(
                        context,
                        AppLocalizations.of(context).analysisOverallIncome,
                        widget.overallIncome,
                        overallMax,
                        incomeColor,
                      ),
                      const SizedBox(height: 14),
                      _ratioBar(
                        context,
                        AppLocalizations.of(context)
                            .analysisOverallExpensesInclBuy,
                        widget.overallExpense,
                        overallMax,
                        expenseColor,
                      ),
                    ],
                  ),
                ),
                ),
                const SizedBox(height: 20),
                Text(
                  AppLocalizations.of(context).analysisCardsAccountsBreakdown,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: widget.palette.accent,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AppLocalizations.of(context).analysisCardsAccountsSubtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                _buildAccountBreakdown(context, incomeColor, expenseColor),
                const SizedBox(height: 18),
                TutorialAnchor(
                  id: 'analysis.charts',
                  child: FinancialAnalysisCharts(
                    transactions: chartData,
                    accentColor: widget.palette.accent,
                    cardColor: widget.palette.card,
                    chartColor: widget.palette.chart,
                    currency: widget.currency,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  AppLocalizations.of(context).analysisCategoryBreakdown,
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
