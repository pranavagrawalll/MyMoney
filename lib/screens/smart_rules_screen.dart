import 'package:material_ui/material_ui.dart';
import 'package:mymoney/models/category_rule.dart';
import 'package:mymoney/models/finance_transaction.dart';
import 'package:mymoney/repositories/category_rule_repository.dart';
import 'package:mymoney/repositories/transaction_repository.dart';
import 'package:mymoney/services/smart_rules_engine.dart';

/// Unified Smart Rules & AI Engine screen:
/// - Custom regex / prefix / contains rules with tags
/// - Live UPI merchant string cleanup preview
/// - 1-tap "Analyze & Re-categorize Past Transactions" with preview & undo
class SmartRulesScreen extends StatefulWidget {
  final Color accentColor;
  final VoidCallback? onTransactionsUpdated;
  const SmartRulesScreen({
    super.key,
    this.accentColor = const Color(0xFF064635),
    this.onTransactionsUpdated,
  });

  @override
  State<SmartRulesScreen> createState() => _SmartRulesScreenState();
}

class _SmartRulesScreenState extends State<SmartRulesScreen> {
  final CategoryRuleRepository _ruleRepo = CategoryRuleRepository();
  final TransactionRepository _txRepo = TransactionRepository();
  final TextEditingController _previewCtrl = TextEditingController(
    text: 'UPI/DR/429812345/SWIGGY@ICICI/Food Order',
  );

  List<CategoryRule> _rules = const [];
  List<FinanceTransaction> _lastUndoSnapshot = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _previewCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final rules = await _ruleRepo.getRules();
    if (!mounted) return;
    setState(() {
      _rules = rules;
      _loading = false;
    });
  }

  Future<void> _showAddRuleDialog() async {
    final patternCtrl = TextEditingController();
    final categoryCtrl = TextEditingController(text: 'Food');
    final tagsCtrl = TextEditingController();
    var matchType = RuleMatchType.contains;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Add Custom Rule'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: patternCtrl,
                decoration: const InputDecoration(
                  labelText: 'Match Pattern (e.g. SWIGGY* or ^UBER)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<RuleMatchType>(
                initialValue: matchType,
                decoration: const InputDecoration(
                  labelText: 'Match Type',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: RuleMatchType.contains,
                    child: Text('Contains'),
                  ),
                  DropdownMenuItem(
                    value: RuleMatchType.prefix,
                    child: Text('Starts with (Prefix)'),
                  ),
                  DropdownMenuItem(
                    value: RuleMatchType.regex,
                    child: Text('Regular Expression (Regex)'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setModalState(() => matchType = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: categoryCtrl,
                decoration: const InputDecoration(
                  labelText: 'Target Category',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: tagsCtrl,
                decoration: const InputDecoration(
                  labelText: 'Tags (comma-separated, optional)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: widget.accentColor),
              onPressed: () {
                if (patternCtrl.text.trim().isEmpty ||
                    categoryCtrl.text.trim().isEmpty) {
                  return;
                }
                Navigator.of(ctx).pop(true);
              },
              child: const Text('Save Rule'),
            ),
          ],
        ),
      ),
    );
    if (saved != true) return;
    final tags = tagsCtrl.text
        .split(',')
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList();
    await _ruleRepo.saveRule(
      CategoryRule(
        id: 'rule_${DateTime.now().microsecondsSinceEpoch}',
        pattern: patternCtrl.text.trim(),
        matchType: matchType,
        category: categoryCtrl.text.trim(),
        tags: tags,
        priority: _rules.length + 1,
      ),
    );
    await _load();
  }

  Future<void> _analyzeAndRecategorize() async {
    final txs = await _txRepo.getTransactions();
    final suggestions = SmartRulesEngine.analyzeTransactions(
      transactions: txs,
      customRules: _rules,
    );
    if (!mounted) return;
    if (suggestions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All transactions already look clean and categorized!'),
        ),
      );
      return;
    }

    final apply = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Preview ${suggestions.length} Smart Updates'),
        content: SizedBox(
          width: 440,
          height: 320,
          child: ListView.separated(
            itemCount: suggestions.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final s = suggestions[i];
              return ListTile(
                dense: true,
                title: Text(
                  '${s.transaction.title} → ${s.cleanedPayee}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  '${s.transaction.category} → ${s.suggestedCategory} (${s.reason})',
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: widget.accentColor),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Apply All'),
          ),
        ],
      ),
    );
    if (apply != true) return;

    _lastUndoSnapshot = suggestions.map((s) => s.transaction).toList();
    for (final s in suggestions) {
      final old = s.transaction;
      await _txRepo.updateTransaction(
        FinanceTransaction(
          id: old.id,
          accountId: old.accountId,
          title: s.cleanedPayee,
          category: s.suggestedCategory,
          paymentMethod: old.paymentMethod,
          amount: old.amount,
          isIncome: old.isIncome,
          date: old.date,
          description: old.description,
          isEmergency: old.isEmergency,
          emergencyReason: old.emergencyReason,
          billAttachmentPath: old.billAttachmentPath,
          billAttachmentName: old.billAttachmentName,
          billFingerprint: old.billFingerprint,
          isBillScanned: old.isBillScanned,
          tags: s.suggestedTags.isNotEmpty
              ? s.suggestedTags.join(',')
              : old.tags,
        ),
      );
    }
    widget.onTransactionsUpdated?.call();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Updated ${suggestions.length} transactions.'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: _undoLastBatch,
        ),
      ),
    );
  }

  Future<void> _undoLastBatch() async {
    for (final old in _lastUndoSnapshot) {
      await _txRepo.updateTransaction(old);
    }
    _lastUndoSnapshot = const [];
    widget.onTransactionsUpdated?.call();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reverted batch changes.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final previewClean = SmartRulesEngine.cleanPayeeName(_previewCtrl.text);
    final previewSuggestion = SmartRulesEngine.suggest(
      text: _previewCtrl.text,
      customRules: _rules,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Smart Rules & AI Engine')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: widget.accentColor,
        foregroundColor: Colors.white,
        onPressed: _showAddRuleDialog,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Rule'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              children: [
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Live Payee Cleanup & AI Tester',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: widget.accentColor,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _previewCtrl,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'Test raw UPI / Bank text',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Cleaned Payee: $previewClean',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          'Suggested: ${previewSuggestion.category}'
                          '${previewSuggestion.tags.isNotEmpty ? ' • #${previewSuggestion.tags.join(' #')}' : ''}'
                          ' (${previewSuggestion.reason})',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: widget.accentColor,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: _analyzeAndRecategorize,
                  icon: const Icon(Icons.auto_fix_high_rounded),
                  label: const Text(
                    'Analyze & Re-categorize Past Transactions',
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Custom Rules (${_rules.length})',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                if (_rules.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'No custom rules yet. Example: Pattern "SWIGGY*" → Category "Food".',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  )
                else
                  for (final rule in _rules)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: Icon(Icons.rule_rounded, color: widget.accentColor),
                        title: Text(
                          '${rule.pattern}  →  ${rule.category}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${rule.matchType.name.toUpperCase()}'
                          '${rule.tags.isNotEmpty ? ' • #${rule.tags.join(' #')}' : ''}',
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            await _ruleRepo.deleteRule(rule.id);
                            await _load();
                          },
                        ),
                      ),
                    ),
              ],
            ),
    );
  }
}
