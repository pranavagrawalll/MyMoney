import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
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
    final l10n = AppLocalizations.of(context);
    final patternCtrl = TextEditingController();
    final categoryCtrl = TextEditingController(text: 'Food');
    final tagsCtrl = TextEditingController();
    var matchType = RuleMatchType.contains;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(l10n.smartRuleAddDialogTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: patternCtrl,
                decoration: InputDecoration(
                  labelText: l10n.smartRuleMatchPatternLabel,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<RuleMatchType>(
                initialValue: matchType,
                decoration: InputDecoration(
                  labelText: l10n.smartRuleMatchTypeLabel,
                  border: OutlineInputBorder(),
                ),
                items: [
                  DropdownMenuItem(
                    value: RuleMatchType.contains,
                    child: Text(l10n.smartRuleContains),
                  ),
                  DropdownMenuItem(
                    value: RuleMatchType.prefix,
                    child: Text(l10n.smartRuleStartsWith),
                  ),
                  DropdownMenuItem(
                    value: RuleMatchType.regex,
                    child: Text(l10n.smartRuleRegularExpression),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setModalState(() => matchType = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: categoryCtrl,
                decoration: InputDecoration(
                  labelText: l10n.smartRuleTargetCategoryLabel,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: tagsCtrl,
                decoration: InputDecoration(
                  labelText: l10n.smartRuleTagsLabel,
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: widget.accentColor,
              ),
              onPressed: () {
                if (patternCtrl.text.trim().isEmpty ||
                    categoryCtrl.text.trim().isEmpty) {
                  return;
                }
                Navigator.of(ctx).pop(true);
              },
              child: Text(l10n.smartRuleSave),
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
    final l10n = AppLocalizations.of(context);
    final txs = await _txRepo.getTransactions();
    final suggestions = SmartRulesEngine.analyzeTransactions(
      transactions: txs,
      customRules: _rules,
    );
    if (!mounted) return;
    if (suggestions.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.smartRuleNoChanges)));
      return;
    }

    final apply = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.smartRulePreviewUpdates(suggestions.length)),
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
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: widget.accentColor),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.smartRuleApplyAll),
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
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          persist: false,
          duration: const Duration(seconds: 4),
          behavior: SnackBarBehavior.floating,
          showCloseIcon: true,
          content: Text(l10n.smartRuleUpdatedTransactions(suggestions.length)),
          action: SnackBarAction(
            label: l10n.smartRuleUndo,
            onPressed: _undoLastBatch,
          ),
        ),
      );
  }

  Future<void> _undoLastBatch() async {
    final l10n = AppLocalizations.of(context);
    for (final old in _lastUndoSnapshot) {
      await _txRepo.updateTransaction(old);
    }
    _lastUndoSnapshot = const [];
    widget.onTransactionsUpdated?.call();
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.smartRuleRevertedChanges)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    String matchTypeLabel(RuleMatchType type) => switch (type) {
      RuleMatchType.contains => l10n.smartRuleContains,
      RuleMatchType.prefix => l10n.smartRuleStartsWith,
      RuleMatchType.regex => l10n.smartRuleRegularExpression,
    };
    final previewClean = SmartRulesEngine.cleanPayeeName(_previewCtrl.text);
    final previewSuggestion = SmartRulesEngine.suggest(
      text: _previewCtrl.text,
      customRules: _rules,
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.smartRulesTitle)),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: widget.accentColor,
        foregroundColor: Colors.white,
        onPressed: _showAddRuleDialog,
        icon: const Icon(Icons.add_rounded),
        label: Text(l10n.smartRuleAddButton),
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
                          l10n.smartRuleLivePayeeTitle,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: widget.accentColor,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _previewCtrl,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            labelText: l10n.smartRuleTestRawTextLabel,
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          l10n.smartRuleCleanedPayee(previewClean),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          '${l10n.smartRuleSuggestedCategory(previewSuggestion.category)}'
                          '${previewSuggestion.tags.isNotEmpty ? ' • ${l10n.smartRuleTagsSummary(previewSuggestion.tags.join(' #'))}' : ''}'
                          ' • ${l10n.smartRuleReasonSummary(previewSuggestion.reason)}',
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
                  label: Text(l10n.smartRuleAnalyzePastTransactions),
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.smartRuleCustomRulesCount(_rules.length),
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
                        l10n.smartRuleEmptyHint,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  )
                else
                  for (final rule in _rules)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: Icon(
                          Icons.rule_rounded,
                          color: widget.accentColor,
                        ),
                        title: Text(
                          '${rule.pattern}  →  ${rule.category}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${l10n.smartRuleMatchTypeSummary(matchTypeLabel(rule.matchType))}'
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
