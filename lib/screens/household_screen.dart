import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/household_group.dart';
import 'package:mymoney/services/household_sync_service.dart';
import 'package:mymoney/utils/currency_formatter.dart';

/// Shared Family / Group Bill Splitting & Household Budgets.
/// Unlimited free group expenses — no daily caps or paywalls.
class HouseholdScreen extends StatefulWidget {
  final Color accentColor;
  final VoidCallback? onChanged;
  const HouseholdScreen({
    super.key,
    this.accentColor = const Color(0xFF064635),
    this.onChanged,
  });

  @override
  State<HouseholdScreen> createState() => _HouseholdScreenState();
}

class _HouseholdScreenState extends State<HouseholdScreen> {
  final HouseholdSyncService _service = HouseholdSyncService.instance;
  List<HouseholdGroup> _groups = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final groups = await _service.loadGroups();
    if (!mounted) return;
    setState(() {
      _groups = groups;
      _loading = false;
    });
  }

  Future<void> _openGroupDialog({HouseholdGroup? existing}) async {
    final l10n = AppLocalizations.of(context);
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final membersCtrl = TextEditingController(
      text: existing != null ? existing.members.join(', ') : 'Me, Spouse',
    );
    final budgetCtrl = TextEditingController(
      text: existing != null
          ? existing.monthlyBudget.toStringAsFixed(0)
          : '30000',
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          existing == null
              ? l10n.householdCreateGroupDialogTitle
              : l10n.householdEditGroupDialogTitle,
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText: l10n.householdGroupNameLabel,
                  hintText: l10n.householdGroupNameHint,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: membersCtrl,
                decoration: InputDecoration(
                  labelText: l10n.householdMembersLabel,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: budgetCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: l10n.householdMonthlyBudgetLabel,
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: widget.accentColor),
            onPressed: () {
              if (nameCtrl.text.trim().isEmpty) return;
              Navigator.of(ctx).pop(true);
            },
            child: Text(existing == null ? l10n.householdCreate : l10n.save),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final seenMembers = <String>{};
    final members = <String>[];
    for (final raw in membersCtrl.text.split(',')) {
      final trimmed = raw.trim();
      if (trimmed.isNotEmpty && seenMembers.add(trimmed)) {
        members.add(trimmed);
      }
    }
    if (members.isEmpty) members.add('Me');
    final parsedBudget = double.tryParse(budgetCtrl.text.trim());
    final cleanBudget =
        parsedBudget != null && parsedBudget.isFinite && parsedBudget > 0
            ? parsedBudget
            : 0.0;

    final updatedGroup = HouseholdGroup(
      id: existing?.id ?? 'grp_${DateTime.now().microsecondsSinceEpoch}',
      name: nameCtrl.text.trim(),
      monthlyBudget: cleanBudget,
      members: members,
      expenses: existing?.expenses ?? const [],
      createdAt: existing?.createdAt ?? DateTime.now(),
    );
    final next = existing == null
        ? [..._groups, updatedGroup]
        : _groups.map((g) => g.id == existing.id ? updatedGroup : g).toList();
    await _service.saveGroups(next);
    widget.onChanged?.call();
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          content: Text(
            existing == null
                ? l10n.householdGroupCreated
                : l10n.householdGroupUpdated,
          ),
        ),
      );
  }

  Future<void> _deleteGroup(HouseholdGroup group) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.householdDeleteGroupTitle),
        content: Text(l10n.householdDeleteGroupConfirm(group.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.deleteLabel),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final previousGroups = List<HouseholdGroup>.from(_groups);
    final next = _groups.where((g) => g.id != group.id).toList();
    await _service.saveGroups(next);
    widget.onChanged?.call();
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          persist: false,
          duration: const Duration(seconds: 4),
          behavior: SnackBarBehavior.floating,
          showCloseIcon: true,
          dismissDirection: DismissDirection.horizontal,
          content: Text(l10n.householdGroupDeleted(group.name)),
          action: SnackBarAction(
            label: l10n.safeKeepingUndo,
            onPressed: () async {
              await _service.saveGroups(previousGroups);
              widget.onChanged?.call();
              await _load();
            },
          ),
        ),
      );
  }

  Future<void> _addExpense(HouseholdGroup group) async {
    final l10n = AppLocalizations.of(context);
    final descCtrl = TextEditingController();
    final amtCtrl = TextEditingController();
    var paidBy = group.members.first;
    final splitSet = Set<String>.from(group.members);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(l10n.householdAddExpenseTitle(group.name)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: descCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.householdExpenseDescriptionLabel,
                    hintText: l10n.householdExpenseDescriptionHint,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amtCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.amountInrLabel,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: paidBy,
                  decoration: InputDecoration(
                    labelText: l10n.householdPaidByLabel,
                    border: OutlineInputBorder(),
                  ),
                  items: group.members
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => paidBy = v);
                  },
                ),
                const SizedBox(height: 10),
                Text(l10n.householdSplitEquallyLabel),
                Wrap(
                  spacing: 6,
                  children: group.members.map((m) {
                    final selected = splitSet.contains(m);
                    return FilterChip(
                      label: Text(m),
                      selected: selected,
                      onSelected: (v) {
                        setModalState(() {
                          if (v) {
                            splitSet.add(m);
                          } else if (splitSet.length > 1) {
                            splitSet.remove(m);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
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
                final amt = double.tryParse(amtCtrl.text.trim());
                if (descCtrl.text.trim().isEmpty ||
                    amt == null ||
                    !amt.isFinite ||
                    amt <= 0) {
                  return;
                }
                Navigator.of(ctx).pop(true);
              },
              child: Text(l10n.add),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final expense = HouseholdExpense(
      id: 'hexp_${DateTime.now().microsecondsSinceEpoch}',
      groupId: group.id,
      description: descCtrl.text.trim(),
      amount: double.parse(amtCtrl.text.trim()),
      paidBy: paidBy,
      splitAmong: splitSet.toList(),
      expenseDate: DateTime.now(),
    );
    final updated = _groups.map((g) {
      if (g.id != group.id) return g;
      return HouseholdGroup(
        id: g.id,
        name: g.name,
        monthlyBudget: g.monthlyBudget,
        members: g.members,
        expenses: [expense, ...g.expenses],
        createdAt: g.createdAt,
      );
    }).toList();
    await _service.saveGroups(updated);
    widget.onChanged?.call();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.householdTitle)),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: widget.accentColor,
        foregroundColor: Colors.white,
        onPressed: () => _openGroupDialog(),
        icon: const Icon(Icons.group_add_outlined),
        label: Text(l10n.householdNewGroup),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: widget.accentColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        size: 16,
                        color: widget.accentColor,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.householdSyncNotice,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: widget.accentColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (_groups.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Icon(
                            Icons.groups_outlined,
                            size: 42,
                            color: widget.accentColor,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l10n.householdEmptyTitle,
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.householdEmptyMessage,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  for (final g in _groups) _buildGroupCard(theme, g),
              ],
            ),
    );
  }

  Widget _buildGroupCard(ThemeData theme, HouseholdGroup group) {
    final l10n = AppLocalizations.of(context);
    final settlements = group.computeSettlements();
    final progress = group.monthlyBudget > 0
        ? (group.totalSpent / group.monthlyBudget).clamp(0.0, 1.0)
        : 0.0;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        group.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        '${group.members.join(', ')} • ${l10n.householdGroupExpenseCount(group.expenses.length)}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => _addExpense(group),
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: Text(l10n.expenseLabel),
                ),
                const SizedBox(width: 4),
                PopupMenuButton<String>(
                  tooltip: l10n.safeKeepingActions,
                  onSelected: (action) {
                    if (action == 'edit') {
                      _openGroupDialog(existing: group);
                    } else if (action == 'delete') {
                      _deleteGroup(group);
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          const Icon(Icons.edit_outlined, size: 18),
                          const SizedBox(width: 8),
                          Text(l10n.householdEditGroupDialogTitle),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          const Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: Color(0xFFB91C1C),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            l10n.householdDeleteGroupTitle,
                            style: const TextStyle(color: Color(0xFFB91C1C)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (group.monthlyBudget > 0) ...[
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: progress,
                minHeight: 7,
                borderRadius: BorderRadius.circular(6),
                color: progress > 0.9 ? Colors.red : widget.accentColor,
                backgroundColor: widget.accentColor.withValues(alpha: 0.12),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.householdSpentOf(
                  CurrencyFormatter.format(group.totalSpent),
                  CurrencyFormatter.format(group.monthlyBudget),
                ),
                style: theme.textTheme.labelSmall,
              ),
            ],
            if (settlements.isNotEmpty) ...[
              const Divider(height: 18),
              Text(
                l10n.householdSettleUpBalances,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              for (final s in settlements)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 14,
                        color: widget.accentColor,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          l10n.householdSettlementOwes(
                            s.fromMember,
                            s.toMember,
                          ),
                        ),
                      ),
                      Text(
                        CurrencyFormatter.format(s.amount, decimals: 0),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: widget.accentColor,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
