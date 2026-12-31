import 'package:material_ui/material_ui.dart';
import 'package:mymoney/models/finance_transaction.dart';
import 'package:mymoney/repositories/transaction_repository.dart';
import 'package:mymoney/utils/currency_formatter.dart';
import 'package:mymoney/utils/fuzzy_search.dart';

/// Shows a searchable modal picker letting users link a Refund or Autopay entry
/// directly to an existing transaction ("From Transactions").
Future<FinanceTransaction?> showFromTransactionsPicker(
  BuildContext context, {
  List<FinanceTransaction>? transactions,
  String title = 'Pick From Transactions',
  String currency = '₹',
  Color accentColor = const Color(0xFF064635),
}) async {
  List<FinanceTransaction> source = transactions ?? const [];
  if (source.isEmpty) {
    try {
      source = await TransactionRepository().getTransactions();
    } catch (_) {
      source = const [];
    }
  }
  if (!context.mounted) return null;

  return showModalBottomSheet<FinanceTransaction>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => _FromTransactionsSheet(
      transactions: source,
      title: title,
      currency: currency,
      accentColor: accentColor,
    ),
  );
}

class _FromTransactionsSheet extends StatefulWidget {
  final List<FinanceTransaction> transactions;
  final String title;
  final String currency;
  final Color accentColor;

  const _FromTransactionsSheet({
    required this.transactions,
    required this.title,
    required this.currency,
    required this.accentColor,
  });

  @override
  State<_FromTransactionsSheet> createState() => _FromTransactionsSheetState();
}

class _FromTransactionsSheetState extends State<_FromTransactionsSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<FinanceTransaction> get _filtered {
    final sorted = [...widget.transactions]
      ..sort((a, b) => b.date.compareTo(a.date));
    if (_query.trim().isEmpty) return sorted;
    return FuzzySearch.filterAndRank<FinanceTransaction>(
      query: _query,
      items: sorted,
      fieldsOf: (t) => [
        t.title,
        t.category,
        t.paymentMethod,
        t.amount.toStringAsFixed(2),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = _filtered;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.78,
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            4,
            16,
            MediaQuery.viewInsetsOf(context).bottom + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.title,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Search merchant, category, amount…',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              if (items.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(28),
                  child: Center(
                    child: Text('No matching transactions found.'),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (ctx, index) {
                      final tx = items[index];
                      final d = tx.date;
                      final dateLabel =
                          '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        leading: CircleAvatar(
                          backgroundColor: (tx.isIncome
                                  ? const Color(0xFF10B981)
                                  : widget.accentColor)
                              .withValues(alpha: 0.14),
                          child: Icon(
                            tx.isIncome
                                ? Icons.arrow_downward_rounded
                                : Icons.arrow_upward_rounded,
                            size: 18,
                            color: tx.isIncome
                                ? const Color(0xFF10B981)
                                : widget.accentColor,
                          ),
                        ),
                        title: Text(
                          tx.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${tx.category} • ${tx.paymentMethod} • $dateLabel',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Text(
                          CurrencyFormatter.formatSignedVisible(
                            tx.amount,
                            isIncome: tx.isIncome,
                            currency: widget.currency,
                            decimals: 2,
                          ),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: tx.isIncome
                                ? const Color(0xFF10B981)
                                : theme.colorScheme.error,
                          ),
                        ),
                        onTap: () => Navigator.of(ctx).pop(tx),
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
