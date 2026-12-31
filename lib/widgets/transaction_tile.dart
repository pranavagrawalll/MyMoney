import 'package:material_ui/material_ui.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/services/amount_visibility_service.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/utils/currency_formatter.dart';
import 'package:mymoney/widgets/app_animations.dart';
import 'package:mymoney/widgets/bill_widgets.dart';

class TransactionTile extends StatelessWidget {
  final Transaction transaction;
  final ThemePalette palette;
  final String currency;
  final bool selectable;
  final bool selectionMode;
  final bool isSelected;
  final bool isCollapsed;
  final VoidCallback? onToggleSelect;
  final VoidCallback? onEditEmergency;
  final VoidCallback? onFlagDuplicate;
  final VoidCallback? onDelete;
  final VoidCallback? onOpenLending;
  final VoidCallback? onOpenSafekeeping;

  const TransactionTile({
    super.key,
    required this.transaction,
    required this.palette,
    this.currency = '₹',
    this.selectable = true,
    this.selectionMode = false,
    this.isSelected = false,
    this.isCollapsed = false,
    this.onToggleSelect,
    this.onEditEmergency,
    this.onFlagDuplicate,
    this.onDelete,
    this.onOpenLending,
    this.onOpenSafekeeping,
  });

  static String formatTime(DateTime date) {
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  static String formatDateHeading(DateTime date) {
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
    final color = transaction.isTransfer
        ? palette.chart
        : (transaction.isIncome ? incomeColor : expenseColor);
    final canSelect = selectable && onToggleSelect != null;

    const icons = {
      'Food': Icons.restaurant_rounded,
      'Groceries': Icons.local_grocery_store_outlined,
      'Fuel': Icons.local_gas_station_outlined,
      'Travel': Icons.directions_bus_rounded,
      'Personal': Icons.account_circle_outlined,
      'Work': Icons.work_outline_rounded,
      'Salary': Icons.payments_outlined,
      'Business': Icons.business_center_outlined,
      'Shopping': Icons.shopping_bag_outlined,
      'Bills': Icons.receipt_outlined,
      'Subscriptions': Icons.subscriptions_outlined,
      'Entertainment': Icons.movie_outlined,
      'Health': Icons.medical_services_outlined,
      'Education': Icons.school_outlined,
    };

    final metaLabel = transaction.isTransfer
        ? '${transaction.method} • ${formatTime(transaction.date)}'
        : (transaction.isLending || transaction.isSafekeeping)
        ? '${transaction.category} • ${transaction.accountName ?? transaction.method}${transaction.interestRate != null ? ' • ${transaction.interestRate == 0 ? '0% int.' : '${transaction.interestRate}% int.'}' : ''}'
        : '${transaction.category} • ${transaction.accountName ?? transaction.method} • ${formatTime(transaction.date)}';

    final hidden = AmountVisibilityService.instance.isHidden;
    final formattedAmount = transaction.isTransfer
        ? CurrencyFormatter.formatVisible(transaction.amount, currency: currency)
        : CurrencyFormatter.formatSignedVisible(
            transaction.amount,
            isIncome: transaction.isIncome,
            currency: currency,
          );
    final semanticValue = [
      metaLabel,
      if (hidden) 'Amount hidden',
      if (transaction.isEmergency) 'Emergency',
      if (transaction.isInvestment) 'Investment',
      if (transaction.isTransfer) 'Transfer',
      if (transaction.isLending) 'Lending',
      if (transaction.isSafekeeping) 'Safekeeping',
      formattedAmount,
    ].join(', ');

    return AnimatedDeletableItem(
      isDeleted: isCollapsed,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: LiquidGlassSurface(
          tintColor: palette.card,
          accentColor: palette.accent,
          borderRadius: BorderRadius.circular(16),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          blurSigma: 14,
          shadows: LiquidGlassScope.of(context) ? null : const [],
          child: Row(
          children: [
            if (selectable && selectionMode)
              Checkbox(
                value: isSelected,
                semanticLabel: 'Select ${transaction.title}',
                onChanged: canSelect ? (_) => onToggleSelect!() : null,
              )
            else
              GestureDetector(
                onLongPress: canSelect ? onToggleSelect : null,
                child: CircleAvatar(
                  backgroundColor: color.withValues(alpha: 0.14),
                  child: Icon(
                    transaction.isTransfer
                        ? Icons.sync_alt_rounded
                        : transaction.isEmergency
                        ? Icons.emergency_rounded
                        : transaction.isInvestment
                        ? Icons.trending_up_rounded
                        : transaction.isLending
                        ? Icons.handshake_outlined
                        : transaction.isSafekeeping
                        ? Icons.lock_outline_rounded
                        : (icons[transaction.category] ?? Icons.receipt_long),
                    color: color,
                    size: 20,
                  ),
                ),
              ),
            const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onLongPress: canSelect ? onToggleSelect : null,
                child: Semantics(
                  key: ValueKey('transaction-selection-${transaction.id}'),
                  label: transaction.title,
                  value: semanticValue,
                  button: canSelect,
                  selected: canSelect ? isSelected : null,
                  hint: canSelect
                      ? isSelected
                            ? 'Activate to remove this transaction from the selection'
                            : 'Activate to select this transaction'
                      : null,
                  onTap: canSelect ? onToggleSelect : null,
                  child: ExcludeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (transaction.nickname != null &&
                                  transaction.nickname!.trim().isNotEmpty)
                              ? transaction.nickname!.trim()
                              : transaction.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        if (transaction.nickname != null &&
                            transaction.nickname!.trim().isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 1),
                            child: Text(
                              transaction.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              metaLabel,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            if (transaction.isTransfer)
                              _Badge(label: 'TRANSFER', color: palette.chart),
                            if (transaction.isEmergency)
                              _Badge(label: 'EMERGENCY', color: expenseColor),
                            if (transaction.isInvestment)
                              _Badge(
                                label: 'INVESTMENT',
                                color: palette.accent,
                              ),
                            if (transaction.isLending)
                              _Badge(
                                label: 'LENDING',
                                color: palette.accent,
                              ),
                            if (transaction.isSafekeeping)
                              _Badge(
                                label: 'SAFEKEEPING',
                                color: palette.chart,
                              ),
                            if (transaction.entryStatus != null)
                              _Badge(
                                label: transaction.entryStatus!.toUpperCase(),
                                color: color,
                              ),
                            if (transaction.hasBillAttachment)
                              GestureDetector(
                                onTap: () => showBillAttachmentPreview(
                                  context: context,
                                  path: transaction.billAttachmentPath!,
                                  fileName: transaction.billAttachmentName,
                                  palette: palette,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: palette.accent.withValues(
                                      alpha: 0.12,
                                    ),
                                    borderRadius: BorderRadius.circular(5),
                                    border: Border.all(
                                      color: palette.accent.withValues(
                                        alpha: 0.25,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.receipt_long_rounded,
                                        size: 10,
                                        color: palette.accent,
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        'BILL',
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w800,
                                          color: palette.accent,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            if (transaction.isBillScanned)
                              const _Badge(
                                label: '🪙 +10',
                                color: Color(0xFFB45309),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            ExcludeSemantics(
              child: Text(
                formattedAmount,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14.5,
                  color: color,
                ),
              ),
            ),
            if (!transaction.isInvestment && !(selectionMode && selectable))
              if (transaction.isLending && onOpenLending != null)
                IconButton(
                  tooltip: 'Manage in Lending & Borrowing',
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  onPressed: onOpenLending,
                )
              else if (transaction.isSafekeeping && onOpenSafekeeping != null)
                IconButton(
                  tooltip: 'Manage in Safekeeping',
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  onPressed: onOpenSafekeeping,
                )
              else if (!transaction.isLending && !transaction.isSafekeeping)
                PopupMenuButton<String>(
                tooltip: 'Transaction options',
                onSelected: (value) {
                  if (value == 'edit' && transaction.isEmergency) {
                    onEditEmergency?.call();
                  } else if (value == 'duplicate') {
                    onFlagDuplicate?.call();
                  } else if (value == 'delete') {
                    onDelete?.call();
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
                          Flexible(
                            child: Text(
                              'Edit emergency payment',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (onFlagDuplicate != null &&
                      !transaction.isIncome &&
                      !transaction.isTransfer &&
                      !transaction.isInvestment)
                    const PopupMenuItem<String>(
                      value: 'duplicate',
                      child: Row(
                        children: [
                          Icon(Icons.content_copy_rounded),
                          SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              'Flag as Duplicate / Track Refund',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const PopupMenuItem<String>(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline),
                        SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            'Move to Trash',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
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
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;

  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class TransactionDateHeader extends StatelessWidget {
  final DateTime date;
  final List<Transaction> dayTransactions;
  final ThemePalette palette;
  final String currency;

  const TransactionDateHeader({
    super.key,
    required this.date,
    required this.dayTransactions,
    required this.palette,
    this.currency = '₹',
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final incomeColor = isDark
        ? const Color(0xFF4CD995)
        : const Color(0xFF159B70);
    final expenseColor = isDark
        ? const Color(0xFFFF7A6B)
        : const Color(0xFFE16D55);

    final income = dayTransactions
        .where((t) => t.isIncome && !t.isInvestment && !t.isTransfer)
        .fold<double>(0, (sum, t) => sum + t.amount);
    final expense = dayTransactions
        .where((t) => !t.isIncome && !t.isTransfer)
        .fold<double>(0, (sum, t) => sum + t.amount);

    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  TransactionTile.formatDateHeading(date),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: palette.accent,
                  ),
                ),
                const SizedBox(height: 2),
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
              CurrencyFormatter.format(
                income,
                currency: currency,
                showPositiveSign: true,
              ),
              style: TextStyle(
                color: incomeColor,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          if (income > 0 && expense > 0) const SizedBox(width: 10),
          if (expense > 0)
            Text(
              CurrencyFormatter.formatSigned(
                expense,
                isIncome: false,
                currency: currency,
              ),
              style: TextStyle(
                color: expenseColor,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
        ],
      ),
    );
  }
}
