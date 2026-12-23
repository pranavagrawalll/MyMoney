import 'package:material_ui/material_ui.dart';
import 'package:mymoney/models/household_group.dart';
import 'package:mymoney/services/household_sync_service.dart';
import 'package:mymoney/utils/currency_formatter.dart';

/// Shared Family / Group Bill Splitting & Household Budgets.
/// Unlimited free group expenses — no daily caps or paywalls.
class HouseholdScreen extends StatefulWidget {
  final Color accentColor;
  const HouseholdScreen({super.key, this.accentColor = const Color(0xFF064635)});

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

  Future<void> _createGroup() async {
    final nameCtrl = TextEditingController();
    final membersCtrl = TextEditingController(text: 'Me, Spouse');
    final budgetCtrl = TextEditingController(text: '30000');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Household / Group'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Group Name',
                hintText: 'e.g. Home Budget, Goa Trip',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: membersCtrl,
              decoration: const InputDecoration(
                labelText: 'Members (comma-separated)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: budgetCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Monthly Budget (₹, optional)',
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
              if (nameCtrl.text.trim().isEmpty) return;
              Navigator.of(ctx).pop(true);
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final members = membersCtrl.text
        .split(',')
        .map((m) => m.trim())
        .where((m) => m.isNotEmpty)
        .toList();
    if (members.isEmpty) members.add('Me');

    final next = [
      ..._groups,
      HouseholdGroup(
        id: 'grp_${DateTime.now().microsecondsSinceEpoch}',
        name: nameCtrl.text.trim(),
        monthlyBudget: double.tryParse(budgetCtrl.text.trim()) ?? 0,
        members: members,
        createdAt: DateTime.now(),
      ),
    ];
    await _service.saveGroups(next);
    await _load();
  }

  Future<void> _addExpense(HouseholdGroup group) async {
    final descCtrl = TextEditingController();
    final amtCtrl = TextEditingController();
    var paidBy = group.members.first;
    final splitSet = Set<String>.from(group.members);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text('Add Expense • ${group.name}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: descCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'e.g. Groceries, Electricity',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amtCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Amount (₹)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: paidBy,
                  decoration: const InputDecoration(
                    labelText: 'Paid By',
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
                const Text('Split Equally Among:'),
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
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: widget.accentColor),
              onPressed: () {
                if (descCtrl.text.trim().isEmpty ||
                    (double.tryParse(amtCtrl.text.trim()) ?? 0) <= 0) {
                  return;
                }
                Navigator.of(ctx).pop(true);
              },
              child: const Text('Add'),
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
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Household & Group Splitting')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: widget.accentColor,
        foregroundColor: Colors.white,
        onPressed: _createGroup,
        icon: const Icon(Icons.group_add_outlined),
        label: const Text('New Group'),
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
                      Icon(Icons.verified_user_outlined,
                          size: 16, color: widget.accentColor),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Unlimited free group expenses • Supabase RLS sync when signed in.',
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
                          Icon(Icons.groups_outlined,
                              size: 42, color: widget.accentColor),
                          const SizedBox(height: 8),
                          const Text(
                            'No groups yet',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Create a shared family budget or trip group to split bills and settle up cleanly.',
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
                        '${group.members.join(', ')} • ${group.expenses.length} expenses',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => _addExpense(group),
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('Expense'),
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
                '${CurrencyFormatter.format(group.totalSpent)} of ${CurrencyFormatter.format(group.monthlyBudget)} spent',
                style: theme.textTheme.labelSmall,
              ),
            ],
            if (settlements.isNotEmpty) ...[
              const Divider(height: 18),
              Text(
                'Settle-Up Balances',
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
                      Icon(Icons.arrow_forward_rounded,
                          size: 14, color: widget.accentColor),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text('${s.fromMember} owes ${s.toMember}'),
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
