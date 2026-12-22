import 'package:material_ui/material_ui.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/investment_transaction.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/utils/currency_formatter.dart';

enum GlobalSearchKind { section, transaction, account, investment }

class GlobalSearchHit {
  final GlobalSearchKind kind;
  final String title;
  final String subtitle;
  final IconData icon;
  final int targetTab;
  final String? queryHint;
  final String? subSectionHint;

  const GlobalSearchHit({
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.targetTab,
    this.queryHint,
    this.subSectionHint,
  });
}

List<GlobalSearchHit> queryMyMoneyApp({
  required String query,
  required List<Transaction> transactions,
  required List<FinanceAccount> accounts,
  List<InvestmentHolding> holdings = const [],
  String currency = '₹',
}) {
  final q = query.trim().toLowerCase();

  final staticDestinations = <GlobalSearchHit>[
    const GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: 'Home Overview',
      subtitle: 'Total balance, monthly income/expense, and quick actions',
      icon: Icons.home_rounded,
      targetTab: 0,
    ),
    const GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: 'Transactions & Filters',
      subtitle: 'Search all entries, filter by amount, card, category or date',
      icon: Icons.receipt_long_rounded,
      targetTab: 1,
    ),
    const GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: 'Analysis & Insights',
      subtitle: 'Bar, line, pie, histogram charts & card/account breakdown',
      icon: Icons.analytics_rounded,
      targetTab: 2,
      subSectionHint: 'Overview',
    ),
    const GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: 'Budgets',
      subtitle: 'Spending limits and monthly budget tracking',
      icon: Icons.account_balance_wallet_outlined,
      targetTab: 2,
      subSectionHint: 'Budgets',
    ),
    const GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: 'Emergency Payments',
      subtitle: 'Urgent expenses excluded from regular budgets',
      icon: Icons.emergency_outlined,
      targetTab: 2,
      subSectionHint: 'Emergency',
    ),
    const GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: 'Refund Tracker',
      subtitle: 'Blocked refunds, days held, bank interest & shortfall math',
      icon: Icons.receipt_outlined,
      targetTab: 2,
      subSectionHint: 'Refunds',
    ),
    const GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: 'Auto-Debit Alerts (Autopay)',
      subtitle: 'Recurring mandates & minimum balance reminders',
      icon: Icons.notifications_active_outlined,
      targetTab: 2,
      subSectionHint: 'Autopay',
    ),
    const GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: 'Investment Portfolio',
      subtitle: 'Holdings, Gold, Silver, Stocks, Mutual Funds & Buy/Sell',
      icon: Icons.pie_chart_outline_rounded,
      targetTab: 3,
      subSectionHint: 'Portfolio',
    ),
    const GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: 'Market Watch & Live Charts',
      subtitle: 'Live Gold, Silver, Copper, Scrap, ETFs & Groww Stock candles',
      icon: Icons.show_chart_rounded,
      targetTab: 3,
      subSectionHint: 'Market Watch',
    ),
    const GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: 'Gold & Silver Live Rates',
      subtitle: 'Market Watch • Indian bullion & historical graphs',
      icon: Icons.monetization_on_outlined,
      targetTab: 3,
      subSectionHint: 'Market Watch',
      queryHint: 'Gold',
    ),
    const GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: 'Physical Copper & Scrap',
      subtitle: 'Market Watch • LME/INR copper & scrap prices',
      icon: Icons.factory_outlined,
      targetTab: 3,
      subSectionHint: 'Market Watch',
      queryHint: 'Copper',
    ),
    const GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: 'ETFs & Custom Stocks (Groww)',
      subtitle:
          'Market Watch • NIFTYBEES, GOLDBEES, TCS, RELIANCE & live lookup',
      icon: Icons.candlestick_chart_rounded,
      targetTab: 3,
      subSectionHint: 'Market Watch',
      queryHint: 'Stocks',
    ),
    const GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: 'Cards & Accounts Manager',
      subtitle: 'Add & rename named Cash, Card & Bank/UPI accounts',
      icon: Icons.credit_card_rounded,
      targetTab: 4,
      subSectionHint: 'manage_accounts',
    ),
    const GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: 'Bank Statement Import & PDF Analysis',
      subtitle: 'Smart-sort CSV, Excel (.xlsx) & PDF statements',
      icon: Icons.upload_file_rounded,
      targetTab: 4,
      subSectionHint: 'import_statement',
    ),
    const GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: 'SMS & Notification Auto-Detect',
      subtitle: 'Configure Android SMS/UPI app listeners & auto-feed alerts',
      icon: Icons.sms_outlined,
      targetTab: 4,
      subSectionHint: 'auto_detect',
    ),
    const GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: 'Card Offers & Points Optimizer',
      subtitle: 'Discounts, lounge access, fee waivers & reward redemption',
      icon: Icons.card_giftcard_rounded,
      targetTab: 4,
      subSectionHint: 'card_offers',
    ),
    const GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: 'Student Offers & Discounts',
      subtitle: 'Curated free software, AI tools, cloud & student deals',
      icon: Icons.school_rounded,
      targetTab: 4,
      subSectionHint: 'student_offers',
    ),
    const GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: 'Tab Colour Studio & Themes',
      subtitle: 'Full per-tab colour palette & HSV colour picker',
      icon: Icons.palette_outlined,
      targetTab: 4,
      subSectionHint: 'theme_settings',
    ),
  ];

  if (q.isEmpty) {
    return staticDestinations.take(8).toList();
  }

  final hits = <GlobalSearchHit>[];

  for (final d in staticDestinations) {
    if (d.title.toLowerCase().contains(q) ||
        d.subtitle.toLowerCase().contains(q) ||
        (d.queryHint?.toLowerCase().contains(q) ?? false)) {
      hits.add(d);
    }
  }

  for (final acct in accounts) {
    if (acct.name.toLowerCase().contains(q) ||
        acct.type.toLowerCase().contains(q)) {
      hits.add(
        GlobalSearchHit(
          kind: GlobalSearchKind.account,
          title: '${acct.name} (${acct.type})',
          subtitle:
              'Account balance: $currency${acct.balance.toStringAsFixed(0)}',
          icon: acct.type == 'Card'
              ? Icons.credit_card
              : acct.type == 'UPI'
              ? Icons.qr_code_2
              : Icons.account_balance_wallet_outlined,
          targetTab: 1,
          queryHint: acct.name,
        ),
      );
    }
  }

  for (final h in holdings) {
    if (h.assetName.toLowerCase().contains(q) ||
        h.assetType.toLowerCase().contains(q)) {
      hits.add(
        GlobalSearchHit(
          kind: GlobalSearchKind.investment,
          title: h.assetName,
          subtitle:
              'Holding (${h.assetType}) • Qty ${h.quantity.toStringAsFixed(2)} • Invested $currency${h.investedAmount.toStringAsFixed(0)}',
          icon: Icons.trending_up_rounded,
          targetTab: 3,
          subSectionHint: 'Portfolio',
          queryHint: h.assetName,
        ),
      );
    }
  }

  var txMatches = 0;
  for (final tx in transactions) {
    if (txMatches >= 10) break;
    final hay =
        '${tx.title} ${tx.category} ${tx.method} ${tx.accountName ?? ''} ${tx.amount.toStringAsFixed(2)} ${tx.emergencyReason ?? ''}'
            .toLowerCase();
    if (hay.contains(q)) {
      txMatches++;
      hits.add(
        GlobalSearchHit(
          kind: GlobalSearchKind.transaction,
          title: tx.title,
          subtitle:
              '${tx.isTransfer ? CurrencyFormatter.format(tx.amount, currency: currency) : CurrencyFormatter.formatSigned(tx.amount, isIncome: tx.isIncome, currency: currency)} • ${tx.category} • ${tx.accountName ?? tx.method}',
          icon: tx.isTransfer
              ? Icons.sync_alt_rounded
              : tx.isIncome
              ? Icons.south_west_rounded
              : Icons.north_east_rounded,
          targetTab: 1,
          queryHint: tx.title,
        ),
      );
    }
  }

  return hits;
}

Future<GlobalSearchHit?> showAppGlobalSearchDialog({
  required BuildContext context,
  required List<Transaction> transactions,
  required List<FinanceAccount> accounts,
  List<InvestmentHolding> holdings = const [],
  String initialQuery = '',
  String currency = '₹',
}) {
  return showDialog<GlobalSearchHit>(
    context: context,
    builder: (dialogContext) => _AppGlobalSearchDialog(
      transactions: transactions,
      accounts: accounts,
      holdings: holdings,
      initialQuery: initialQuery,
      currency: currency,
    ),
  );
}

class _AppGlobalSearchDialog extends StatefulWidget {
  final List<Transaction> transactions;
  final List<FinanceAccount> accounts;
  final List<InvestmentHolding> holdings;
  final String initialQuery;
  final String currency;

  const _AppGlobalSearchDialog({
    required this.transactions,
    required this.accounts,
    required this.holdings,
    required this.initialQuery,
    required this.currency,
  });

  @override
  State<_AppGlobalSearchDialog> createState() => _AppGlobalSearchDialogState();
}

class _AppGlobalSearchDialogState extends State<_AppGlobalSearchDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hits = queryMyMoneyApp(
      query: _controller.text,
      transactions: widget.transactions,
      accounts: widget.accounts,
      holdings: widget.holdings,
      currency: widget.currency,
    );

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 540),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _controller,
                autofocus: true,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_rounded),
                  hintText: 'Search transactions, stocks, budgets, refunds, themes...',
                  suffixIcon: _controller.text.isNotEmpty
                      ? IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _controller.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.close),
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: hits.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.search_off_rounded,
                              size: 38,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'No exact matches in MyMoney.',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: hits.length,
                        separatorBuilder: (_, _) => Divider(
                          height: 1,
                          color: theme.colorScheme.outline.withValues(
                            alpha: 0.2,
                          ),
                        ),
                        itemBuilder: (ctx, idx) {
                          final hit = hits[idx];
                          return ListTile(
                            leading: CircleAvatar(
                              radius: 17,
                              backgroundColor: theme.colorScheme.primary
                                  .withValues(alpha: 0.12),
                              child: Icon(
                                hit.icon,
                                size: 18,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            title: Text(
                              hit.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: Text(
                              hit.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: const Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 13,
                            ),
                            onTap: () => Navigator.of(context).pop(hit),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
