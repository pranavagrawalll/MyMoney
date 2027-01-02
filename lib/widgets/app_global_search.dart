import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/investment_transaction.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/utils/currency_formatter.dart';
import 'package:mymoney/utils/fuzzy_search.dart';

enum GlobalSearchKind { section, transaction, account, investment }

class GlobalSearchHit {
  final GlobalSearchKind kind;
  final String title;
  final String subtitle;
  final IconData icon;
  final int targetTab;
  final String? queryHint;
  final String? subSectionHint;
  final List<String> searchTerms;

  const GlobalSearchHit({
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.targetTab,
    this.queryHint,
    this.subSectionHint,
    this.searchTerms = const [],
  });
}

List<GlobalSearchHit> queryMyMoneyApp({
  required String query,
  required AppLocalizations localizations,
  required List<Transaction> transactions,
  required List<FinanceAccount> accounts,
  List<InvestmentHolding> holdings = const [],
  String currency = '₹',
}) {
  final q = query.trim().toLowerCase();

  final staticDestinations = <GlobalSearchHit>[
    GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: localizations.searchHomeTitle,
      subtitle: localizations.searchHomeSubtitle,
      searchTerms: const [
        'Home Overview',
        'Total balance monthly income expense quick actions',
      ],
      icon: Icons.home_rounded,
      targetTab: 0,
    ),
    GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: localizations.searchTransactionsTitle,
      subtitle: localizations.searchTransactionsSubtitle,
      searchTerms: const [
        'Transactions & Filters',
        'Search all entries filter by amount card category date',
      ],
      icon: Icons.receipt_long_rounded,
      targetTab: 1,
    ),
    GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: localizations.searchAnalysisTitle,
      subtitle: localizations.searchAnalysisSubtitle,
      searchTerms: const [
        'Analysis & Insights',
        'Bar line pie histogram charts card account breakdown',
      ],
      icon: Icons.analytics_rounded,
      targetTab: 2,
      subSectionHint: 'Overview',
    ),
    GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: localizations.searchBudgetsTitle,
      subtitle: localizations.searchBudgetsSubtitle,
      searchTerms: const ['Budgets', 'Spending limits monthly budget tracking'],
      icon: Icons.account_balance_wallet_outlined,
      targetTab: 2,
      subSectionHint: 'Budgets',
    ),
    GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: localizations.searchEmergencyTitle,
      subtitle: localizations.searchEmergencySubtitle,
      searchTerms: const [
        'Emergency Payments',
        'Urgent expenses excluded regular budgets',
      ],
      icon: Icons.emergency_outlined,
      targetTab: 2,
      subSectionHint: 'Emergency',
    ),
    GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: localizations.searchRefundsTitle,
      subtitle: localizations.searchRefundsSubtitle,
      searchTerms: const [
        'Refund Tracker',
        'Blocked refunds days held bank interest shortfall math',
      ],
      icon: Icons.receipt_outlined,
      targetTab: 2,
      subSectionHint: 'Refunds',
    ),
    GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: localizations.searchAutopayTitle,
      subtitle: localizations.searchAutopaySubtitle,
      searchTerms: const [
        'Auto-Debit Alerts Autopay',
        'Recurring mandates minimum balance reminders',
      ],
      icon: Icons.notifications_active_outlined,
      targetTab: 2,
      subSectionHint: 'Autopay',
    ),
    GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: localizations.searchPortfolioTitle,
      subtitle: localizations.searchPortfolioSubtitle,
      searchTerms: const [
        'Investment Portfolio',
        'Holdings Gold Silver Stocks Mutual Funds Buy Sell',
      ],
      icon: Icons.pie_chart_outline_rounded,
      targetTab: 3,
      subSectionHint: 'Portfolio',
    ),
    GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: localizations.searchMarketsTitle,
      subtitle: localizations.searchMarketsSubtitle,
      searchTerms: const [
        'Market Watch Live Charts',
        'Live Gold Silver Copper Scrap ETFs Groww Stock candles',
      ],
      icon: Icons.show_chart_rounded,
      targetTab: 3,
      subSectionHint: 'Market Watch',
    ),
    GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: localizations.searchBullionTitle,
      subtitle: localizations.searchBullionSubtitle,
      searchTerms: const [
        'Gold Silver Live Rates',
        'Market Watch Indian bullion historical graphs',
      ],
      icon: Icons.monetization_on_outlined,
      targetTab: 3,
      subSectionHint: 'Market Watch',
      queryHint: 'Gold',
    ),
    GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: localizations.searchCopperTitle,
      subtitle: localizations.searchCopperSubtitle,
      searchTerms: const [
        'Physical Copper Scrap',
        'Market Watch LME INR copper scrap prices',
      ],
      icon: Icons.factory_outlined,
      targetTab: 3,
      subSectionHint: 'Market Watch',
      queryHint: 'Copper',
    ),
    GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: localizations.searchEtfsTitle,
      subtitle: localizations.searchEtfsSubtitle,
      searchTerms: const [
        'ETFs Custom Stocks Groww',
        'Market Watch NIFTYBEES GOLDBEES TCS RELIANCE live lookup',
      ],
      icon: Icons.candlestick_chart_rounded,
      targetTab: 3,
      subSectionHint: 'Market Watch',
      queryHint: 'Stocks',
    ),
    GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: localizations.searchAccountsTitle,
      subtitle: localizations.searchAccountsSubtitle,
      searchTerms: const [
        'Cards Accounts Manager',
        'Add rename named Cash Card Bank UPI accounts',
      ],
      icon: Icons.credit_card_rounded,
      targetTab: 4,
      subSectionHint: 'manage_accounts',
    ),
    GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: localizations.searchStatementTitle,
      subtitle: localizations.searchStatementSubtitle,
      searchTerms: const [
        'Bank Statement Import PDF Analysis',
        'Smart sort CSV Excel xlsx PDF statements',
      ],
      icon: Icons.upload_file_rounded,
      targetTab: 4,
      subSectionHint: 'import_statement',
    ),
    if (!kIsWeb)
      GlobalSearchHit(
        kind: GlobalSearchKind.section,
        title: localizations.searchSmsTitle,
        subtitle: localizations.searchSmsSubtitle,
        searchTerms: const [
          'SMS Notification Auto-Detect',
          'Configure Android SMS UPI app listeners auto-feed alerts',
        ],
        icon: Icons.sms_outlined,
        targetTab: 4,
        subSectionHint: 'auto_detect',
      ),
    GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: localizations.searchCardOffersTitle,
      subtitle: localizations.searchCardOffersSubtitle,
      searchTerms: const [
        'Card Offers Points Optimizer',
        'Discounts lounge access fee waivers reward redemption',
      ],
      icon: Icons.card_giftcard_rounded,
      targetTab: 4,
      subSectionHint: 'card_offers',
    ),
    GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: localizations.searchStudentOffersTitle,
      subtitle: localizations.searchStudentOffersSubtitle,
      searchTerms: const [
        'Student Offers Discounts',
        'Curated free software AI tools cloud student deals',
      ],
      icon: Icons.school_rounded,
      targetTab: 4,
      subSectionHint: 'student_offers',
    ),
    GlobalSearchHit(
      kind: GlobalSearchKind.section,
      title: localizations.searchThemesTitle,
      subtitle: localizations.searchThemesSubtitle,
      searchTerms: const [
        'Tab Colour Studio Themes',
        'Full per-tab colour palette HSV colour picker',
      ],
      icon: Icons.palette_outlined,
      targetTab: 4,
      subSectionHint: 'theme_settings',
    ),
  ];

  if (q.isEmpty) {
    return staticDestinations.take(8).toList();
  }

  final hits = <GlobalSearchHit>[];

  final matchedSections = FuzzySearch.filterAndRank<GlobalSearchHit>(
    query: q,
    items: staticDestinations,
    fieldsOf: (d) => [
      d.title,
      d.subtitle,
      ...d.searchTerms,
      if (d.queryHint != null) d.queryHint!,
    ],
  );
  hits.addAll(matchedSections);

  final matchedAccounts = FuzzySearch.filterAndRank<FinanceAccount>(
    query: q,
    items: accounts,
    fieldsOf: (acct) => [acct.name, acct.type],
  );
  for (final acct in matchedAccounts) {
    hits.add(
      GlobalSearchHit(
        kind: GlobalSearchKind.account,
        title: '${acct.name} (${acct.type})',
        subtitle: localizations.searchAccountBalance(
          currency,
          acct.balance.toStringAsFixed(0),
        ),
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

  final matchedHoldings = FuzzySearch.filterAndRank<InvestmentHolding>(
    query: q,
    items: holdings,
    fieldsOf: (h) => [h.assetName, h.assetType],
  );
  for (final h in matchedHoldings) {
    hits.add(
      GlobalSearchHit(
        kind: GlobalSearchKind.investment,
        title: h.assetName,
        subtitle: localizations.searchHoldingDetails(
          h.assetType,
          h.quantity.toStringAsFixed(2),
          currency,
          h.investedAmount.toStringAsFixed(0),
        ),
        icon: Icons.trending_up_rounded,
        targetTab: 3,
        subSectionHint: 'Portfolio',
        queryHint: h.assetName,
      ),
    );
  }

  final matchedTxs = FuzzySearch.filterAndRank<Transaction>(
    query: q,
    items: transactions,
    fieldsOf: (tx) => [
      tx.title,
      tx.category,
      tx.method,
      tx.accountName ?? '',
      tx.amount.toStringAsFixed(2),
      tx.emergencyReason ?? '',
    ],
  );
  for (final tx in matchedTxs.take(10)) {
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
  List<GlobalSearchHit>? _cachedHits;
  String? _cachedQuery;
  String? _cachedLocaleName;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery);
  }

  @override
  void didUpdateWidget(covariant _AppGlobalSearchDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.transactions, widget.transactions) ||
        !identical(oldWidget.accounts, widget.accounts) ||
        !identical(oldWidget.holdings, widget.holdings) ||
        oldWidget.currency != widget.currency) {
      _cachedHits = null;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<GlobalSearchHit> _resolveHits(AppLocalizations localizations) {
    final currentQuery = _controller.text;
    final localeName = localizations.localeName;
    if (_cachedHits != null &&
        _cachedQuery == currentQuery &&
        _cachedLocaleName == localeName) {
      return _cachedHits!;
    }
    _cachedQuery = currentQuery;
    _cachedLocaleName = localeName;
    _cachedHits = queryMyMoneyApp(
      query: currentQuery,
      localizations: localizations,
      transactions: widget.transactions,
      accounts: widget.accounts,
      holdings: widget.holdings,
      currency: widget.currency,
    );
    return _cachedHits!;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hits = _resolveHits(AppLocalizations.of(context));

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
                  hintText: AppLocalizations.of(context).globalSearchHint,
                  suffixIcon: _controller.text.isNotEmpty
                      ? IconButton(
                          tooltip: AppLocalizations.of(context)
                              .clearSearchTooltip,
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
                              AppLocalizations.of(context)
                                  .noExactMatchesMyMoney,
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
