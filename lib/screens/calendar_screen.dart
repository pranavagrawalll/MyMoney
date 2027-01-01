import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/utils/currency_formatter.dart';
import 'package:mymoney/widgets/transaction_tile.dart';

/// Daily financial calendar view. Works standalone (e.g. pushed from More) or
/// embedded directly inside the consolidated Transactions screen.
class CalendarViewSection extends StatefulWidget {
  final List<Transaction> transactions;
  final ThemePalette palette;
  final String currency;
  final bool embedded;

  const CalendarViewSection({
    super.key,
    required this.transactions,
    required this.palette,
    this.currency = '₹',
    this.embedded = false,
  });

  @override
  State<CalendarViewSection> createState() => _CalendarViewSectionState();
}

class _CalendarViewSectionState extends State<CalendarViewSection> {
  DateTime _calendarMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _calendarSelectedDate = DateUtils.dateOnly(DateTime.now());

  String _monthLabel(DateTime date) {
    return MaterialLocalizations.of(context).formatMonthYear(date);
  }

  String _compactAmount(double amount) {
    final abs = amount.abs();
    if (abs >= 10000000) return '₹${(abs / 10000000).toStringAsFixed(1)}Cr';
    if (abs >= 100000) return '₹${(abs / 100000).toStringAsFixed(1)}L';
    if (abs >= 1000) return '₹${(abs / 1000).toStringAsFixed(1)}k';
    return abs.toStringAsFixed(0);
  }

  List<Transaction> _transactionsForDay(DateTime day) {
    final normalized = DateUtils.dateOnly(day);
    final result = widget.transactions
        .where((t) => DateUtils.dateOnly(t.date) == normalized)
        .toList();
    result.sort((a, b) => b.date.compareTo(a.date));
    return result;
  }

  Map<String, double> _totals(Iterable<Transaction> items) {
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final upColor = isDark ? const Color(0xFF4CD995) : Colors.green.shade700;
    final downColor = isDark
        ? const Color(0xFFFF7A6B)
        : Colors.deepOrange.shade700;

    final monthStart = DateTime(_calendarMonth.year, _calendarMonth.month, 1);
    final daysInMonth = DateTime(
      _calendarMonth.year,
      _calendarMonth.month + 1,
      0,
    ).day;
    final leadingDays = monthStart.weekday % 7;
    final cellCount = ((leadingDays + daysInMonth + 6) ~/ 7) * 7;
    final monthTransactions = widget.transactions
        .where(
          (item) =>
              item.date.year == _calendarMonth.year &&
              item.date.month == _calendarMonth.month,
        )
        .toList();
    final monthTotals = _totals(monthTransactions);
    final selectedTransactions = _transactionsForDay(_calendarSelectedDate);
    final selectedTotals = _totals(selectedTransactions);
    final today = DateUtils.dateOnly(DateTime.now());
    final localizations = AppLocalizations.of(context);
    final weekdayLabels = MaterialLocalizations.of(context).narrowWeekdays;

    final body = SingleChildScrollView(
      padding: widget.embedded
          ? const EdgeInsets.only(bottom: 100)
          : const EdgeInsets.fromLTRB(22, 16, 22, 36),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!widget.embedded)
                      Text(
                        localizations.calendarTitle,
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: widget.palette.accent,
                        ),
                      ),
                    Text(
                      localizations.calendarDescription,
                      style: TextStyle(
                        color: theme.colorScheme.onSurfaceVariant,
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
                label: Text(localizations.calendarToday),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: LiquidGlassScope.of(context)
                  ? widget.palette.card.withValues(
                      alpha: theme.brightness == Brightness.dark ? 0.24 : 0.28,
                    )
                  : widget.palette.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: theme.colorScheme.outline.withValues(alpha: 0.4),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: localizations.calendarPreviousMonth,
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
                          _monthLabel(_calendarMonth),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: localizations.calendarNextMonth,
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
                              color: theme.colorScheme.onSurfaceVariant,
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
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        for (var weekday = 0; weekday < 7; weekday++)
                          Expanded(
                            child: Builder(
                              builder: (context) {
                                final cellIndex = week * 7 + weekday;
                                final dayNumber = cellIndex - leadingDays + 1;
                                if (dayNumber < 1 || dayNumber > daysInMonth) {
                                  return const SizedBox(height: 60);
                                }
                                final date = DateTime(
                                  _calendarMonth.year,
                                  _calendarMonth.month,
                                  dayNumber,
                                );
                                final dayTx = _transactionsForDay(date);
                                final totals = _totals(dayTx);
                                final net = totals['net']!;
                                final isSelected =
                                    DateUtils.dateOnly(_calendarSelectedDate) ==
                                    date;
                                final isToday = today == date;
                                final isPastEmpty =
                                    date.isBefore(today) && dayTx.isEmpty;
                                final hasActivity = dayTx.isNotEmpty;
                                final amountColor = net > 0
                                    ? upColor
                                    : net < 0
                                    ? downColor
                                    : theme.colorScheme.onSurfaceVariant;
                                final Color tileFill;
                                if (hasActivity && net > 0) {
                                  tileFill = upColor.withValues(
                                    alpha: isDark
                                        ? (isSelected ? 0.34 : 0.22)
                                        : (isSelected ? 0.24 : 0.14),
                                  );
                                } else if (hasActivity && net < 0) {
                                  tileFill = downColor.withValues(
                                    alpha: isDark
                                        ? (isSelected ? 0.34 : 0.22)
                                        : (isSelected ? 0.24 : 0.14),
                                  );
                                } else if (hasActivity) {
                                  tileFill = widget.palette.accent.withValues(
                                    alpha: isDark
                                        ? (isSelected ? 0.28 : 0.16)
                                        : (isSelected ? 0.20 : 0.12),
                                  );
                                } else if (isPastEmpty) {
                                  tileFill = isDark
                                      ? Colors.white.withValues(
                                          alpha: isSelected ? 0.14 : 0.08,
                                        )
                                      : Colors.grey.shade300.withValues(
                                          alpha: isSelected ? 0.85 : 0.62,
                                        );
                                } else if (isSelected) {
                                  tileFill = widget.palette.accent.withValues(
                                    alpha: isDark ? 0.24 : 0.16,
                                  );
                                } else if (isToday) {
                                  tileFill = widget.palette.accent.withValues(
                                    alpha: isDark ? 0.14 : 0.09,
                                  );
                                } else {
                                  tileFill = Colors.transparent;
                                }
                                final dayNumberColor = isSelected
                                    ? (hasActivity
                                          ? amountColor
                                          : widget.palette.accent)
                                    : hasActivity
                                    ? amountColor
                                    : isPastEmpty
                                    ? (isDark
                                          ? Colors.grey.shade400
                                          : Colors.grey.shade700)
                                    : null;
                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 2,
                                  ),
                                  child: Material(
                                    color: tileFill,
                                    borderRadius: BorderRadius.circular(10),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(10),
                                      onTap: () => setState(
                                        () => _calendarSelectedDate = date,
                                      ),
                                      child: Container(
                                        height: 60,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 5,
                                          horizontal: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          border: Border.all(
                                            color: isSelected
                                                ? (hasActivity
                                                      ? amountColor
                                                      : widget.palette.accent)
                                                : isToday
                                                ? widget.palette.accent
                                                      .withValues(alpha: 0.75)
                                                : hasActivity
                                                ? amountColor.withValues(
                                                    alpha: 0.35,
                                                  )
                                                : isPastEmpty
                                                ? (isDark
                                                      ? Colors.white.withValues(
                                                          alpha: 0.08,
                                                        )
                                                      : Colors.grey.shade400
                                                            .withValues(
                                                              alpha: 0.45,
                                                            ))
                                                : Colors.transparent,
                                            width: isSelected
                                                ? 1.8
                                                : isToday
                                                ? 1.3
                                                : 0.8,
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
                                                    isSelected ||
                                                        isToday ||
                                                        hasActivity
                                                    ? FontWeight.bold
                                                    : FontWeight.w500,
                                                color: dayNumberColor,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            if (dayTx.isNotEmpty)
                                              FittedBox(
                                                fit: BoxFit.scaleDown,
                                                child: Text(
                                                  '${net > 0
                                                      ? '+'
                                                      : net < 0
                                                      ? '−'
                                                      : ''}${widget.currency}${_compactAmount(net)}',
                                                  maxLines: 1,
                                                  style: TextStyle(
                                                    fontSize: 9,
                                                    fontWeight: FontWeight.w700,
                                                    color: amountColor,
                                                  ),
                                                ),
                                              ),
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
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    _legendDot(
                      label: localizations.calendarIncome,
                      color: upColor.withValues(alpha: isDark ? 0.35 : 0.25),
                      border: upColor.withValues(alpha: 0.6),
                    ),
                    _legendDot(
                      label: localizations.calendarExpenses,
                      color: downColor.withValues(alpha: isDark ? 0.35 : 0.25),
                      border: downColor.withValues(alpha: 0.6),
                    ),
                    _legendDot(
                      label: 'Past empty',
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.12)
                          : Colors.grey.shade300,
                      border: isDark
                          ? Colors.white.withValues(alpha: 0.2)
                          : Colors.grey.shade400,
                    ),
                    _legendDot(
                      label: localizations.calendarToday,
                      color: widget.palette.accent.withValues(alpha: 0.14),
                      border: widget.palette.accent,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            localizations.calendarMonthSummary,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.1,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 9),
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 600 ? 4 : 2;
              return GridView.count(
                crossAxisCount: cols,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 9,
                mainAxisSpacing: 9,
                childAspectRatio: cols == 4 ? 1.8 : 2.3,
                children: [
                  _summaryCard(
                    localizations.calendarIncome,
                    monthTotals['income']!,
                    upColor,
                  ),
                  _summaryCard(
                    localizations.calendarExpenses,
                    monthTotals['expense']!,
                    downColor,
                  ),
                  _summaryCard(
                    localizations.calendarInvestmentBuy,
                    monthTotals['investmentBuy']!,
                    downColor,
                  ),
                  _summaryCard(
                    localizations.calendarInvestmentSell,
                    monthTotals['investmentSell']!,
                    upColor,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  MaterialLocalizations.of(context)
                      .formatMediumDate(_calendarSelectedDate),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                selectedTransactions.length == 1
                    ? localizations.calendarOneTransaction
                    : localizations.calendarTransactionCount(
                        selectedTransactions.length,
                      ),
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _dayBadge(
                localizations.calendarIncome,
                selectedTotals['income']!,
                upColor,
              ),
              _dayBadge(
                localizations.calendarExpenses,
                selectedTotals['expense']!,
                downColor,
              ),
              _dayBadge(
                localizations.calendarNetMovement,
                selectedTotals['net']!,
                selectedTotals['net']! >= 0 ? upColor : downColor,
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (selectedTransactions.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              decoration: BoxDecoration(
                color: LiquidGlassScope.of(context)
                    ? widget.palette.card.withValues(
                        alpha: theme.brightness == Brightness.dark
                            ? 0.24
                            : 0.28,
                      )
                    : widget.palette.card,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: theme.colorScheme.outline.withValues(alpha: 0.35),
                ),
              ),
              child: Center(child: Text(localizations.calendarNoTransactions)),
            )
          else
            ...selectedTransactions.map(
              (tx) => TransactionTile(
                transaction: tx,
                palette: widget.palette,
                currency: widget.currency,
                selectable: false,
              ),
            ),
        ],
      ),
    );

    if (widget.embedded) return body;
    return Scaffold(
      appBar: AppBar(title: Text(localizations.calendarTitle)),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1050),
            child: body,
          ),
        ),
      ),
    );
  }

  Widget _summaryCard(String label, double amount, Color color) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: LiquidGlassScope.of(context)
            ? widget.palette.card.withValues(
                alpha: theme.brightness == Brightness.dark ? 0.24 : 0.28,
              )
            : widget.palette.card,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.38),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '${widget.currency}${amount.toStringAsFixed(0)}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendDot({
    required String label,
    required Color color,
    required Color border,
  }) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: border, width: 1),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _dayBadge(String label, double amount, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$label: ${CurrencyFormatter.format(amount, currency: widget.currency)}',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
