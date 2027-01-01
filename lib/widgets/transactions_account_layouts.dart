import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/utils/currency_formatter.dart';

/// All selectable layouts for the Transactions tab account & ledger view.
enum TransactionViewLayout {
  list(
    id: 'List',
    label: 'List',
    description: 'Classic chronological transaction list',
    icon: Icons.view_list_rounded,
  ),
  carousel(
    id: 'Carousel',
    label: 'Carousel',
    description: 'Swipe account banners with graph & filtered ledger',
    icon: Icons.view_carousel_rounded,
  ),
  grid(
    id: 'Grid',
    label: 'Grid',
    description: 'All active account cards in a responsive grid',
    icon: Icons.grid_view_rounded,
  ),
  compact(
    id: 'Compact',
    label: 'Compact',
    description: 'Dense single-row overview of every account',
    icon: Icons.density_small_rounded,
  ),
  grouped(
    id: 'Grouped',
    label: 'Grouped',
    description: 'Accounts grouped by parent bank / payment type',
    icon: Icons.account_tree_rounded,
  ),
  stacked(
    id: 'Stacked',
    label: 'Stacked',
    description: 'Layered card deck — tap to cycle active account',
    icon: Icons.layers_rounded,
  );

  final String id;
  final String label;
  final String description;
  final IconData icon;

  const TransactionViewLayout({
    required this.id,
    required this.label,
    required this.description,
    required this.icon,
  });

  static TransactionViewLayout fromId(String? raw) {
    for (final v in TransactionViewLayout.values) {
      if (v.id.toLowerCase() == (raw ?? '').trim().toLowerCase()) return v;
    }
    return TransactionViewLayout.list;
  }
}

/// Summary metrics for an account computed from the current transactions slice.
class AccountFlowSummary {
  final FinanceAccount account;
  final List<Transaction> transactions;
  final double inflows;
  final double outflows;
  final List<double> cumulativeSeries;

  const AccountFlowSummary({
    required this.account,
    required this.transactions,
    required this.inflows,
    required this.outflows,
    required this.cumulativeSeries,
  });

  double get netFlow => inflows - outflows;
  double get displayBalance => account.balance;
}

/// Builds per-account summaries and cumulative balance trajectories.
List<AccountFlowSummary> buildAccountFlowSummaries({
  required List<FinanceAccount> accounts,
  required List<Transaction> transactions,
}) {
  final result = <AccountFlowSummary>[];
  for (final acc in accounts) {
    final matching = transactions.where((tx) {
      if (tx.accountId != null && tx.accountId!.isNotEmpty) {
        return tx.accountId == acc.id;
      }
      return tx.method.trim().toLowerCase() ==
          acc.type.trim().toLowerCase();
    }).toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    var inflows = 0.0;
    var outflows = 0.0;
    for (final tx in matching) {
      if (tx.isTransfer) continue;
      if (tx.isIncome) {
        inflows += tx.amount;
      } else {
        outflows += tx.amount;
      }
    }

    // Reconstruct running balance curve ending at current account balance.
    final startBal = acc.balance - (inflows - outflows);
    final points = <double>[startBal];
    var running = startBal;
    for (final tx in matching) {
      if (tx.isTransfer) continue;
      running += tx.isIncome ? tx.amount : -tx.amount;
      points.add(running);
    }
    if (points.length < 2) {
      points.add(acc.balance);
    }

    result.add(
      AccountFlowSummary(
        account: acc,
        transactions: matching.reversed.toList(),
        inflows: inflows,
        outflows: outflows,
        cumulativeSeries: points,
      ),
    );
  }
  return result;
}

/// Infers a parent group name for an account (e.g. `Bank 1` and `Bank 2` both
/// map to `Bank`; otherwise falls back to account type like `UPI`/`Card`/`Cash`).
String inferAccountGroupName(FinanceAccount account) {
  final raw = account.name.trim();
  // Match leading word(s) before a trailing number or separator like "Bank 1",
  // "Bank - Savings", "HDFC 2", etc.
  final numberedMatch = RegExp(
    r'^([A-Za-z][A-Za-z\s]{1,20}?)(?:\s+\d+|\s*[-#]\s*\S+)$',
  ).firstMatch(raw);
  if (numberedMatch != null) {
    final prefix = numberedMatch.group(1)!.trim();
    if (prefix.isNotEmpty) return prefix;
  }
  final lower = account.type.trim().toLowerCase();
  if (lower == 'bank') return 'Bank';
  if (lower == 'upi') return 'UPI';
  if (lower == 'card') return 'Card';
  if (lower == 'cash') return 'Cash';
  if (account.type.trim().isNotEmpty) return account.type.trim();
  return 'Other Accounts';
}

Color _accountAccentColor(FinanceAccount acc, ThemePalette palette) {
  final lower = '${acc.type} ${acc.name}'.toLowerCase();
  if (lower.contains('cash')) return const Color(0xFF059669);
  if (lower.contains('card') || lower.contains('credit')) {
    return const Color(0xFF4F46E5);
  }
  if (lower.contains('upi')) return const Color(0xFF0D9488);
  if (lower.contains('bank') || lower.contains('saving')) {
    return const Color(0xFF2563EB);
  }
  return palette.accent;
}

IconData _accountIcon(FinanceAccount acc) {
  final lower = '${acc.type} ${acc.name}'.toLowerCase();
  if (lower.contains('cash')) return Icons.payments_rounded;
  if (lower.contains('card') || lower.contains('credit')) {
    return Icons.credit_card_rounded;
  }
  if (lower.contains('upi')) return Icons.qr_code_2_rounded;
  if (lower.contains('bank') || lower.contains('saving')) {
    return Icons.account_balance_rounded;
  }
  return Icons.account_balance_wallet_rounded;
}

/// Smooth sparkline painter displaying balance/cashflow trajectory.
class AccountSparklinePainter extends CustomPainter {
  final List<double> values;
  final Color lineColor;
  final double strokeWidth;

  const AccountSparklinePainter({
    required this.values,
    required this.lineColor,
    this.strokeWidth = 2.2,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2 || size.width <= 0 || size.height <= 0) return;
    final minVal = values.reduce(math.min);
    final maxVal = values.reduce(math.max);
    final span = (maxVal - minVal).abs();
    final padY = 4.0;
    final usableH = math.max(1.0, size.height - padY * 2);

    final pts = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final x = size.width * (i / (values.length - 1));
      final norm = span < 1e-6 ? 0.5 : (values[i] - minVal) / span;
      final y = padY + usableH * (1 - norm);
      pts.add(Offset(x, y));
    }

    final linePath = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 0; i < pts.length - 1; i++) {
      final midX = (pts[i].dx + pts[i + 1].dx) / 2;
      linePath.cubicTo(
        midX,
        pts[i].dy,
        midX,
        pts[i + 1].dy,
        pts[i + 1].dx,
        pts[i + 1].dy,
      );
    }

    final fillPath = Path.from(linePath)
      ..lineTo(pts.last.dx, size.height)
      ..lineTo(pts.first.dx, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withValues(alpha: 0.28),
          lineColor.withValues(alpha: 0.02),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);

    final strokePaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(linePath, strokePaint);

    canvas.drawCircle(pts.last, 3.2, Paint()..color = lineColor);
  }

  @override
  bool shouldRepaint(covariant AccountSparklinePainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.lineColor != lineColor;
}

/// Modal bottom sheet allowing the user to pick from all 6 transaction layouts.
Future<TransactionViewLayout?> showTransactionsLayoutPickerSheet({
  required BuildContext context,
  required TransactionViewLayout current,
  required ThemePalette palette,
}) {
  return showModalBottomSheet<TransactionViewLayout>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      final theme = Theme.of(ctx);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.dashboard_customize_rounded, color: palette.accent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Transactions Layout',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Switch how accounts and transactions are arranged. Your choice is saved.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              for (final option in TransactionViewLayout.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: option == current
                        ? palette.accent.withValues(alpha: 0.12)
                        : theme.colorScheme.surfaceContainerHighest.withValues(
                            alpha: 0.35,
                          ),
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      key: ValueKey('tx_layout_option_${option.id}'),
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => Navigator.of(ctx).pop(option),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: option == current
                                    ? palette.accent
                                    : palette.accent.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Icon(
                                option.icon,
                                size: 20,
                                color: option == current
                                    ? Colors.white
                                    : palette.accent,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    option.label,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                  Text(
                                    option.description,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (option == current)
                              Icon(
                                Icons.check_circle_rounded,
                                color: palette.accent,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

/// Renders the chosen non-List account layout above the filtered transaction list.
class TransactionsAccountLayoutSection extends StatefulWidget {
  final TransactionViewLayout layout;
  final List<AccountFlowSummary> summaries;
  final String? selectedAccountId;
  final ValueChanged<String> onSelectAccount;
  final ThemePalette palette;
  final String currency;

  const TransactionsAccountLayoutSection({
    super.key,
    required this.layout,
    required this.summaries,
    required this.selectedAccountId,
    required this.onSelectAccount,
    required this.palette,
    required this.currency,
  });

  @override
  State<TransactionsAccountLayoutSection> createState() =>
      _TransactionsAccountLayoutSectionState();
}

class _TransactionsAccountLayoutSectionState
    extends State<TransactionsAccountLayoutSection> {
  PageController? _pageController;
  final Set<String> _collapsedGroups = {};

  int get _activeIndex {
    if (widget.summaries.isEmpty) return 0;
    final idx = widget.summaries.indexWhere(
      (s) => s.account.id == widget.selectedAccountId,
    );
    return idx >= 0 ? idx : 0;
  }

  @override
  void initState() {
    super.initState();
    _pageController = PageController(
      viewportFraction: 0.90,
      initialPage: _activeIndex,
    );
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.summaries.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: widget.palette.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.35),
          ),
        ),
        child: const Text(
          'No active accounts yet. Add Cash, Card, UPI, or Bank accounts to view account layouts.',
        ),
      );
    }

    return switch (widget.layout) {
      TransactionViewLayout.carousel => _buildCarousel(context),
      TransactionViewLayout.grid => _buildGrid(context),
      TransactionViewLayout.compact => _buildCompact(context),
      TransactionViewLayout.grouped => _buildGrouped(context),
      TransactionViewLayout.stacked => _buildStacked(context),
      TransactionViewLayout.list => const SizedBox.shrink(),
    };
  }

  Widget _buildRichAccountCard(
    BuildContext context,
    AccountFlowSummary summary, {
    required bool selected,
    VoidCallback? onTap,
    double chartHeight = 56,
  }) {
    final accent = _accountAccentColor(summary.account, widget.palette);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? [
                      accent.withValues(alpha: selected ? 0.36 : 0.22),
                      widget.palette.card,
                    ]
                  : [
                      accent.withValues(alpha: selected ? 0.16 : 0.08),
                      Colors.white,
                    ],
            ),
            border: Border.all(
              color: selected
                  ? accent
                  : Theme.of(context).colorScheme.outline.withValues(alpha: 0.35),
              width: selected ? 1.8 : 1,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.18),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      _accountIcon(summary.account),
                      size: 18,
                      color: accent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          summary.account.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14.5,
                          ),
                        ),
                        Text(
                          '${summary.account.type} • ${summary.transactions.length} txns',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (selected)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: accent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Active',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                CurrencyFormatter.formatVisible(
                  summary.displayBalance,
                  currency: widget.currency,
                ),
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: accent,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: chartHeight,
                width: double.infinity,
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: AccountSparklinePainter(
                      values: summary.cumulativeSeries,
                      lineColor: accent,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF059669).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'In ${CurrencyFormatter.formatCompactVisible(summary.inflows, currency: widget.currency)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF059669),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDC2626).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Out ${CurrencyFormatter.formatCompactVisible(summary.outflows, currency: widget.currency)}',
                        textAlign: TextAlign.end,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFDC2626),
                        ),
                      ),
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

  Widget _buildCarousel(BuildContext context) {
    final activeIdx = _activeIndex;
    return Column(
      children: [
        SizedBox(
          height: 238,
          child: PageView.builder(
            controller: _pageController,
            itemCount: widget.summaries.length,
            onPageChanged: (index) {
              widget.onSelectAccount(widget.summaries[index].account.id);
            },
            itemBuilder: (ctx, i) {
              final s = widget.summaries[i];
              return Padding(
                padding: const EdgeInsets.only(right: 10),
                child: _buildRichAccountCard(
                  ctx,
                  s,
                  selected: i == activeIdx,
                  onTap: () {
                    widget.onSelectAccount(s.account.id);
                    _pageController?.animateToPage(
                      i,
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                    );
                  },
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < widget.summaries.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == activeIdx ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: i == activeIdx
                      ? widget.palette.accent
                      : widget.palette.accent.withValues(alpha: 0.28),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildGrid(BuildContext context) {
    return LayoutBuilder(
      builder: (ctx, constraints) {
        final cols = constraints.maxWidth >= 780
            ? 3
            : constraints.maxWidth >= 430
            ? 2
            : 1;
        final itemWidth = (constraints.maxWidth - (cols - 1) * 10) / cols;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final s in widget.summaries)
              SizedBox(
                width: itemWidth,
                child: _buildRichAccountCard(
                  ctx,
                  s,
                  selected: s.account.id == widget.selectedAccountId,
                  chartHeight: 40,
                  onTap: () => widget.onSelectAccount(s.account.id),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildCompact(BuildContext context) {
    return Column(
      children: [
        for (final s in widget.summaries)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Builder(
              builder: (ctx) {
                final accent = _accountAccentColor(s.account, widget.palette);
                final selected = s.account.id == widget.selectedAccountId;
                return Material(
                  color: selected
                      ? accent.withValues(alpha: 0.14)
                      : widget.palette.card,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => widget.onSelectAccount(s.account.id),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected
                              ? accent
                              : Theme.of(ctx).colorScheme.outline.withValues(
                                  alpha: 0.3,
                                ),
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _accountIcon(s.account),
                            size: 19,
                            color: accent,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.account.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                ),
                                Text(
                                  '${s.account.type} • ${s.transactions.length} txns',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Theme.of(
                                      ctx,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(
                            width: 58,
                            height: 26,
                            child: CustomPaint(
                              painter: AccountSparklinePainter(
                                values: s.cumulativeSeries,
                                lineColor: accent,
                                strokeWidth: 1.8,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            CurrencyFormatter.formatVisible(
                              s.displayBalance,
                              currency: widget.currency,
                            ),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              color: accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildGrouped(BuildContext context) {
    final grouped = <String, List<AccountFlowSummary>>{};
    for (final s in widget.summaries) {
      final group = inferAccountGroupName(s.account);
      grouped.putIfAbsent(group, () => []).add(s);
    }
    final groupKeys = grouped.keys.toList()..sort();

    return Column(
      children: [
        for (final group in groupKeys)
          Builder(
            builder: (ctx) {
              final members = grouped[group]!;
              final subtotal = members.fold<double>(
                0,
                (sum, m) => sum + m.displayBalance,
              );
              final isCollapsed = _collapsedGroups.contains(group);
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: widget.palette.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Theme.of(ctx).colorScheme.outline.withValues(
                      alpha: 0.35,
                    ),
                  ),
                ),
                child: Column(
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => setState(() {
                        if (isCollapsed) {
                          _collapsedGroups.remove(group);
                        } else {
                          _collapsedGroups.add(group);
                        }
                      }),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.folder_outlined,
                              size: 19,
                              color: widget.palette.accent,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Text(
                                '$group (${members.length})',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            Text(
                              CurrencyFormatter.formatVisible(
                                subtotal,
                                currency: widget.currency,
                              ),
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: widget.palette.accent,
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              isCollapsed
                                  ? Icons.expand_more_rounded
                                  : Icons.expand_less_rounded,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (!isCollapsed)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                        child: Column(
                          children: [
                            for (final m in members)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Material(
                                  type: MaterialType.transparency,
                                  child: ListTile(
                                    dense: true,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      side: BorderSide(
                                        color: m.account.id ==
                                                widget.selectedAccountId
                                            ? widget.palette.accent
                                            : Colors.transparent,
                                        width: 1.4,
                                      ),
                                    ),
                                    tileColor: m.account.id ==
                                            widget.selectedAccountId
                                        ? widget.palette.accent.withValues(
                                            alpha: 0.1,
                                          )
                                        : Theme.of(ctx)
                                              .colorScheme
                                              .surfaceContainerHighest
                                              .withValues(alpha: 0.25),
                                    leading: Icon(
                                      _accountIcon(m.account),
                                      size: 18,
                                      color: _accountAccentColor(
                                        m.account,
                                        widget.palette,
                                      ),
                                    ),
                                    title: Text(
                                      m.account.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    subtitle: Text(
                                      '${m.transactions.length} transactions',
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                    trailing: Text(
                                      CurrencyFormatter.formatVisible(
                                        m.displayBalance,
                                        currency: widget.currency,
                                      ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    onTap: () =>
                                        widget.onSelectAccount(m.account.id),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildStacked(BuildContext context) {
    final total = widget.summaries.length;
    final activeIdx = _activeIndex;
    final activeSummary = widget.summaries[activeIdx];
    final backCount = math.min(total - 1, 2);

    void cycleNext() {
      if (total <= 1) return;
      final next = (activeIdx + 1) % total;
      widget.onSelectAccount(widget.summaries[next].account.id);
    }

    void cyclePrev() {
      if (total <= 1) return;
      final prev = (activeIdx - 1 + total) % total;
      widget.onSelectAccount(widget.summaries[prev].account.id);
    }

    return Column(
      children: [
        // Clean stacked peek headers above the active card — zero overlapping
        // text, balances, or sparklines bleeding behind the active card.
        if (backCount > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 0),
            child: Column(
              children: [
                for (var d = backCount; d >= 1; d--)
                  Builder(
                    builder: (ctx) {
                      final peek = widget.summaries[(activeIdx + d) % total];
                      final accent = _accountAccentColor(
                        peek.account,
                        widget.palette,
                      );
                      final horizInset = d * 12.0;
                      return Padding(
                        padding: EdgeInsets.fromLTRB(
                          horizInset,
                          d == backCount ? 0 : 0,
                          horizInset,
                          0,
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(14),
                            ),
                            onTap: () => widget.onSelectAccount(peek.account.id),
                            child: Container(
                              height: 28,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                color: accent.withValues(
                                  alpha: d == 1 ? 0.16 : 0.09,
                                ),
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(14),
                                ),
                                border: Border.all(
                                  color: accent.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    _accountIcon(peek.account),
                                    size: 13,
                                    color: accent,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      peek.account.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: accent,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    'Tap to view',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: accent.withValues(alpha: 0.8),
                                      fontWeight: FontWeight.w600,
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
              ],
            ),
          ),
        // Intrinsic-height active card with clean spacing and zero clipping.
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.04, 0),
                end: Offset.zero,
              ).animate(
                CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
              ),
              child: child,
            ),
          ),
          child: KeyedSubtree(
            key: ValueKey('stacked_active_${activeSummary.account.id}'),
            child: _buildRichAccountCard(
              context,
              activeSummary,
              selected: true,
              chartHeight: 56,
              onTap: cycleNext,
            ),
          ),
        ),
        if (total > 1)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton.icon(
                  key: const ValueKey('stacked_prev_btn'),
                  onPressed: cyclePrev,
                  icon: const Icon(Icons.chevron_left_rounded, size: 18),
                  label: const Text('Prev'),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    '${activeIdx + 1} / $total',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                TextButton.icon(
                  key: const ValueKey('stacked_next_btn'),
                  onPressed: cycleNext,
                  icon: const Icon(Icons.chevron_right_rounded, size: 18),
                  label: const Text('Next'),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
