import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/transaction_split.dart';
import 'package:mymoney/repositories/split_repository.dart';
import 'package:mymoney/services/smart_rules_engine.dart';
import 'package:mymoney/utils/currency_formatter.dart';

/// Modal sheet to split a single top-level transaction (e.g. supermarket bill)
/// into multiple line items with individual amounts, tags, and editable
/// auto-suggested categories.
class SplitTransactionSheet extends StatefulWidget {
  final String transactionId;
  final String transactionTitle;
  final double transactionTotal;
  final List<TransactionSplit> initialSplits;
  final Color accentColor;

  const SplitTransactionSheet({
    super.key,
    required this.transactionId,
    required this.transactionTitle,
    required this.transactionTotal,
    this.initialSplits = const [],
    this.accentColor = const Color(0xFF064635),
  });

  static Future<bool?> show(
    BuildContext context, {
    required String transactionId,
    required String transactionTitle,
    required double transactionTotal,
    List<TransactionSplit> initialSplits = const [],
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => SplitTransactionSheet(
        transactionId: transactionId,
        transactionTitle: transactionTitle,
        transactionTotal: transactionTotal,
        initialSplits: initialSplits,
      ),
    );
  }

  @override
  State<SplitTransactionSheet> createState() => _SplitTransactionSheetState();
}

class _DraftSplitRow {
  final TextEditingController labelCtrl;
  final TextEditingController amountCtrl;
  final TextEditingController categoryCtrl;
  final TextEditingController tagsCtrl;

  _DraftSplitRow({
    String label = '',
    String amount = '',
    String category = 'Food',
    String tags = '',
  }) : labelCtrl = TextEditingController(text: label),
       amountCtrl = TextEditingController(text: amount),
       categoryCtrl = TextEditingController(text: category),
       tagsCtrl = TextEditingController(text: tags);

  void dispose() {
    labelCtrl.dispose();
    amountCtrl.dispose();
    categoryCtrl.dispose();
    tagsCtrl.dispose();
  }
}

class _SplitTransactionSheetState extends State<SplitTransactionSheet> {
  final SplitRepository _repo = SplitRepository();
  final List<_DraftSplitRow> _rows = [];
  String? _validationError;

  @override
  void initState() {
    super.initState();
    if (widget.initialSplits.isNotEmpty) {
      for (final s in widget.initialSplits) {
        _rows.add(
          _DraftSplitRow(
            label: s.label,
            amount: s.amount.toStringAsFixed(2),
            category: s.category,
            tags: s.tags.join(', '),
          ),
        );
      }
    } else {
      final half = (widget.transactionTotal / 2);
      _rows.add(
        _DraftSplitRow(
          label: 'Groceries',
          amount: half.toStringAsFixed(2),
          category: 'Groceries',
        ),
      );
      _rows.add(
        _DraftSplitRow(
          label: 'Home / Meds',
          amount: (widget.transactionTotal - half).toStringAsFixed(2),
          category: 'Home',
        ),
      );
    }
  }

  @override
  void dispose() {
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  List<TransactionSplit> _buildSplits() => _rows.asMap().entries.map((entry) {
    final i = entry.key;
    final r = entry.value;
    final amt = double.tryParse(r.amountCtrl.text.trim()) ?? 0;
    final tags = r.tagsCtrl.text
        .split(',')
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList();
    return TransactionSplit(
      id: 'split_${widget.transactionId}_$i',
      transactionId: widget.transactionId,
      label: r.labelCtrl.text.trim(),
      category: r.categoryCtrl.text.trim(),
      tags: tags,
      amount: amt,
    );
  }).toList();

  double get _currentSum =>
      _rows.fold<double>(0, (s, r) => s + (double.tryParse(r.amountCtrl.text) ?? 0));

  Future<void> _save() async {
    final splits = _buildSplits();
    final err = TransactionSplit.validateSplits(
      transactionTotal: widget.transactionTotal,
      splits: splits,
    );
    if (err != null) {
      setState(() => _validationError = err);
      return;
    }
    await _repo.replaceSplits(
      transactionId: widget.transactionId,
      transactionTotal: widget.transactionTotal,
      splits: splits,
    );
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final diff = widget.transactionTotal - _currentSum;
    final balanced = diff.abs() <= 0.01;

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Split Transaction',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: widget.accentColor,
                      ),
                    ),
                    Text(
                      '${widget.transactionTitle} • Total ${CurrencyFormatter.format(widget.transactionTotal, decimals: 2)}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Chip(
                backgroundColor: (balanced ? Colors.green : Colors.orange)
                    .withValues(alpha: 0.14),
                label: Text(
                  balanced
                      ? 'Balanced'
                      : 'Left: ${CurrencyFormatter.format(diff, decimals: 2)}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: balanced
                        ? Colors.green.shade800
                        : Colors.orange.shade900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _rows.length,
              itemBuilder: (_, i) {
                final r = _rows[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: TextField(
                                  controller: r.labelCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Item',
                                    isDense: true,
                                  ),
                                  onChanged: (v) {
                                    final sug = SmartRulesEngine.suggest(text: v);
                                    if (sug.category != 'Other') {
                                      r.categoryCtrl.text = sug.category;
                                    }
                                    setState(() {});
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: r.amountCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  decoration: const InputDecoration(
                                    labelText: '₹ Amount',
                                    isDense: true,
                                  ),
                                  onChanged: (_) => setState(() {}),
                                ),
                              ),
                              if (_rows.length > 1)
                                IconButton(
                                  icon: const Icon(Icons.close_rounded, size: 18),
                                  onPressed: () {
                                    setState(() {
                                      r.dispose();
                                      _rows.removeAt(i);
                                    });
                                  },
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: r.categoryCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Category',
                                    isDense: true,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: r.tagsCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Tags (comma)',
                                    isDense: true,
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
              },
            ),
          ),
          if (_validationError != null) ...[
            const SizedBox(height: 6),
            Text(
              _validationError!,
              style: const TextStyle(color: Colors.red, fontSize: 12.5),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: () => setState(() {
                  _rows.add(_DraftSplitRow());
                }),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(AppLocalizations.of(context).splitAddLine),
              ),
              const Spacer(),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: widget.accentColor),
                onPressed: _save,
                child: Text(AppLocalizations.of(context).splitSaveSplits),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
