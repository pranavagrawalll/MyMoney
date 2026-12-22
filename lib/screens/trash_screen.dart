import 'package:material_ui/material_ui.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/finance_transaction.dart';
import 'package:mymoney/models/investment_transaction.dart';
import 'package:mymoney/repositories/account_repository.dart';
import 'package:mymoney/repositories/transaction_repository.dart';
import 'package:mymoney/repositories/investment_repository.dart';
import 'package:mymoney/services/trash_service.dart';

class TrashScreen extends StatefulWidget {
  const TrashScreen({super.key});

  @override
  State<TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends State<TrashScreen>
    with SingleTickerProviderStateMixin {
  final TransactionRepository _transactions = TransactionRepository();
  final AccountRepository _accounts = AccountRepository();
  final InvestmentRepository _investments = InvestmentRepository();
  final TrashService _trash = TrashService.instance;

  late final TabController _tabs;
  List<FinanceTransaction> _deletedTransactions = [];
  List<FinanceAccount> _deletedAccounts = [];
  List<InvestmentTransaction> _deletedInvestments = [];
  int _retentionDays = TrashService.defaultRetentionDays;
  bool _loading = true;
  String? _error;
  final Set<String> _selectedTransactionIds = {};
  bool _selectionMode = false;
  final Set<String> _selectedInvestmentIds = {};
  bool _investmentSelectionMode = false;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _loadTrash();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _loadTrash() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _trash.cleanupExpiredItems();
      final results = await Future.wait<dynamic>([
        _transactions.getDeletedTransactions(),
        _accounts.getDeletedAccounts(),
        _investments.getDeletedActivity(),
        _trash.getRetentionDays(),
      ]);
      if (!mounted) return;
      setState(() {
        _deletedTransactions = results[0] as List<FinanceTransaction>;
        _selectedTransactionIds.removeWhere(
          (id) => !_deletedTransactions.any((item) => item.id == id),
        );
        _deletedAccounts = results[1] as List<FinanceAccount>;
        _deletedInvestments = results[2] as List<InvestmentTransaction>;
        _selectedInvestmentIds.removeWhere(
          (id) => !_deletedInvestments.any((item) => item.id == id),
        );
        _retentionDays = results[3] as int;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<bool> _confirm({
    required String title,
    required String message,
    required String action,
  }) async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(action),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _restoreTransaction(FinanceTransaction item) async {
    try {
      await _transactions.restoreTransaction(item.id);
      if (!mounted) return;
      await _loadTrash();
      if (!mounted) return;
      _message('Transaction restored. Return to Transactions to see it.');
    } catch (error) {
      _message('Could not restore transaction: $error');
    }
  }

  Future<void> _deleteTransaction(FinanceTransaction item) async {
    final confirmed = await _confirm(
      title: 'Permanently delete transaction?',
      message:
          '"${item.title}" will be permanently deleted. This cannot be undone.',
      action: 'Delete permanently',
    );
    if (!confirmed) return;
    try {
      await _transactions.permanentlyDeleteTransaction(item.id);
      await _loadTrash();
      _message('Transaction permanently deleted.');
    } catch (error) {
      _message('Could not delete transaction: $error');
    }
  }

  void _toggleSelected(FinanceTransaction item) {
    setState(() {
      _selectionMode = true;
      if (!_selectedTransactionIds.add(item.id)) {
        _selectedTransactionIds.remove(item.id);
      }
    });
  }

  void _clearSelection() {
    setState(() {
      _selectedTransactionIds.clear();
      _selectionMode = false;
    });
  }

  Future<void> _bulkRestore() async {
    final ids = _selectedTransactionIds.toList();
    if (ids.isEmpty) return;
    final confirmed = await _confirm(
      title: 'Restore ${ids.length} transactions?',
      message: 'All selected transactions will be restored to your transaction history and account balances.',
      action: 'Restore all',
    );
    if (!confirmed) return;
    try {
      await _transactions.restoreTransactions(ids);
      _clearSelection();
      await _loadTrash();
      _message('${ids.length} transactions restored.');
    } catch (error) {
      _message('Could not restore selected transactions: $error');
    }
  }

  Future<void> _bulkPermanentDelete() async {
    final ids = _selectedTransactionIds.toList();
    if (ids.isEmpty) return;
    final confirmed = await _confirm(
      title: 'Permanently delete ${ids.length} transactions?',
      message: 'This action cannot be undone. Selected transactions will be erased permanently.',
      action: 'Delete permanently',
    );
    if (!confirmed) return;
    try {
      await _transactions.permanentlyDeleteTransactions(ids);
      _clearSelection();
      await _loadTrash();
      _message('${ids.length} transactions permanently deleted.');
    } catch (error) {
      _message('Could not permanently delete selected transactions: $error');
    }
  }

  Future<void> _restoreAccount(FinanceAccount item) async {
    try {
      await _accounts.restoreAccount(item.id);
      await _loadTrash();
      _message('Account restored.');
    } catch (error) {
      _message('Could not restore account: $error');
    }
  }

  Future<void> _deleteAccount(FinanceAccount item) async {
    final confirmed = await _confirm(
      title: 'Permanently delete account?',
      message:
          '"${item.name}" can only be deleted if it has no transaction or transfer history.',
      action: 'Delete permanently',
    );
    if (!confirmed) return;
    try {
      await _accounts.permanentlyDeleteAccount(item.id);
      await _loadTrash();
      _message('Account permanently deleted.');
    } catch (error) {
      _message('Account protected: $error');
    }
  }

  Future<void> _restoreInvestment(InvestmentTransaction item) async {
    try {
      await _investments.restoreActivity(item.id);
      await _loadTrash();
      _message('Investment record restored.');
    } catch (error) {
      _message('Could not restore investment record: $error');
    }
  }

  Future<void> _deleteInvestment(InvestmentTransaction item) async {
    final confirmed = await _confirm(
      title: 'Permanently delete investment record?',
      message:
          '${item.transactionType} • ${item.assetName} will be permanently deleted. This cannot be undone.',
      action: 'Delete permanently',
    );
    if (!confirmed) return;
    try {
      await _investments.permanentlyDeleteActivity(item.id);
      await _loadTrash();
      _message('Investment record permanently deleted.');
    } catch (error) {
      _message('Could not permanently delete investment record: $error');
    }
  }

  void _toggleInvestmentSelected(InvestmentTransaction item) {
    setState(() {
      _investmentSelectionMode = true;
      if (!_selectedInvestmentIds.add(item.id)) {
        _selectedInvestmentIds.remove(item.id);
      }
    });
  }

  void _clearInvestmentSelection() {
    setState(() {
      _selectedInvestmentIds.clear();
      _investmentSelectionMode = false;
    });
  }

  Future<void> _bulkRestoreInvestments() async {
    final ids = _selectedInvestmentIds.toList();
    if (ids.isEmpty) return;
    final confirmed = await _confirm(
      title: 'Restore ${ids.length} investments?',
      message: 'Selected investment records will be restored.',
      action: 'Restore all',
    );
    if (!confirmed) return;

    var restored = 0;
    final failures = <String>[];
    for (final id in ids) {
      try {
        await _investments.restoreActivity(id);
        restored++;
      } catch (error) {
        failures.add(error.toString());
      }
    }
    _clearInvestmentSelection();
    await _loadTrash();
    final message = failures.isEmpty
        ? '$restored investment records restored.'
        : '$restored restored; ${failures.length} could not be restored. ${failures.first}';
    _message(message);
  }

  Future<void> _bulkDeleteInvestments() async {
    final ids = _selectedInvestmentIds.toList();
    if (ids.isEmpty) return;
    final confirmed = await _confirm(
      title: 'Permanently delete ${ids.length} investments?',
      message: 'This action cannot be undone.',
      action: 'Delete permanently',
    );
    if (!confirmed) return;

    var deleted = 0;
    final failures = <String>[];
    for (final id in ids) {
      try {
        await _investments.permanentlyDeleteActivity(id);
        deleted++;
      } catch (error) {
        failures.add(error.toString());
      }
    }
    _clearInvestmentSelection();
    await _loadTrash();
    final message = failures.isEmpty
        ? '$deleted investment records permanently deleted.'
        : '$deleted deleted; ${failures.length} could not be deleted. ${failures.first}';
    _message(message);
  }

  String _remainingLabel(Duration remaining) {
    if (remaining == Duration.zero) return 'Expires soon';
    final days = remaining.inDays;
    final hours = remaining.inHours.remainder(24);
    if (days > 0) return '$days days $hours hours remaining';
    final minutes = remaining.inMinutes.remainder(60);
    return '${remaining.inHours}h ${minutes}m remaining';
  }

  Widget _investmentList() {
    if (_deletedInvestments.isEmpty) {
      return const _EmptyTrash(
        icon: Icons.trending_up,
        message: 'No deleted investment records',
      );
    }
    final allInvestmentsSelected =
        _deletedInvestments.isNotEmpty &&
        _deletedInvestments.every(
          (item) => _selectedInvestmentIds.contains(item.id),
        );
    return Column(
      children: [
        if (_investmentSelectionMode)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${_selectedInvestmentIds.length} selected',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    if (allInvestmentsSelected) {
                      _selectedInvestmentIds.clear();
                    } else {
                      _selectedInvestmentIds
                        ..clear()
                        ..addAll(_deletedInvestments.map((item) => item.id));
                    }
                    _investmentSelectionMode = true;
                  }),
                  child: Text(
                    allInvestmentsSelected ? 'Deselect all' : 'Select all',
                  ),
                ),
                IconButton(
                  tooltip: 'Restore selected',
                  onPressed: _selectedInvestmentIds.isEmpty
                      ? null
                      : _bulkRestoreInvestments,
                  icon: const Icon(Icons.restore),
                ),
                IconButton(
                  tooltip: 'Delete selected permanently',
                  onPressed: _selectedInvestmentIds.isEmpty
                      ? null
                      : _bulkDeleteInvestments,
                  icon: const Icon(Icons.delete_forever_outlined),
                ),
                IconButton(
                  tooltip: 'Cancel selection',
                  onPressed: _clearInvestmentSelection,
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          )
        else
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => setState(() => _investmentSelectionMode = true),
              child: const Text('Select'),
            ),
          ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: _deletedInvestments.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final item = _deletedInvestments[index];
              final deletedAt = item.deletedAt;
              final selected = _selectedInvestmentIds.contains(item.id);
              return Card(
                child: ListTile(
                  onLongPress: () => _toggleInvestmentSelected(item),
                  onTap: _investmentSelectionMode
                      ? () => _toggleInvestmentSelected(item)
                      : null,
                  leading: _investmentSelectionMode
                      ? Checkbox(
                          value: selected,
                          onChanged: (_) => _toggleInvestmentSelected(item),
                        )
                      : CircleAvatar(
                          child: Icon(
                            item.isBuy ? Icons.add_chart : Icons.show_chart,
                          ),
                        ),
                  title: Text('${item.transactionType} • ${item.assetName}'),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${item.quantity} ${item.quantityUnit} • ${item.currency} ${item.totalAmount.toStringAsFixed(2)}',
                      ),
                      if (deletedAt != null)
                        Text('Deleted: ${_date(deletedAt)}'),
                      if (deletedAt != null)
                        FutureBuilder<Duration>(
                          future: _trash.getRemainingTime(
                            deletedAt.toIso8601String(),
                          ),
                          builder: (context, snapshot) => snapshot.hasData
                              ? Text(_remainingLabel(snapshot.data!))
                              : const Text('Calculating expiry…'),
                        ),
                    ],
                  ),
                  isThreeLine: true,
                  trailing: _investmentSelectionMode
                      ? null
                      : PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'restore') _restoreInvestment(item);
                            if (value == 'delete') _deleteInvestment(item);
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'restore',
                              child: Text('Restore'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete permanently'),
                            ),
                          ],
                        ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _changeRetention(int? days) async {
    if (days == null) return;
    try {
      await _trash.setRetentionDays(days);
      if (!mounted) return;
      setState(() => _retentionDays = days);
      _message('Trash retention updated to $days days.');
      await _loadTrash();
    } catch (error) {
      _message('Could not update retention: $error');
    }
  }

  String _date(DateTime date) {
    final local = date.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    return '$day/$month/${local.year}';
  }

  Widget _transactionList() {
    if (_deletedTransactions.isEmpty) {
      return const _EmptyTrash(
        icon: Icons.receipt_long_outlined,
        message: 'No deleted transactions',
      );
    }
    final allTransactionsSelected =
        _deletedTransactions.isNotEmpty &&
        _deletedTransactions.every(
          (item) => _selectedTransactionIds.contains(item.id),
        );
    return Column(
      children: [
        if (_selectionMode)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${_selectedTransactionIds.length} selected',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    if (allTransactionsSelected) {
                      _selectedTransactionIds.clear();
                    } else {
                      _selectedTransactionIds
                        ..clear()
                        ..addAll(_deletedTransactions.map((e) => e.id));
                    }
                    _selectionMode = true;
                  }),
                  child: Text(
                    allTransactionsSelected ? 'Deselect all' : 'Select all',
                  ),
                ),
                IconButton(
                  tooltip: 'Restore selected',
                  onPressed: _bulkRestore,
                  icon: const Icon(Icons.restore),
                ),
                IconButton(
                  tooltip: 'Delete selected permanently',
                  onPressed: _bulkPermanentDelete,
                  icon: const Icon(Icons.delete_forever_outlined),
                ),
                IconButton(
                  tooltip: 'Cancel selection',
                  onPressed: _clearSelection,
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          )
        else
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => setState(() => _selectionMode = true),
              child: const Text('Select'),
            ),
          ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: _deletedTransactions.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final item = _deletedTransactions[index];
              final selected = _selectedTransactionIds.contains(item.id);
              return Card(
                child: ListTile(
                  onLongPress: () => _toggleSelected(item),
                  leading: _selectionMode
                      ? Checkbox(
                          value: selected,
                          onChanged: (_) => _toggleSelected(item),
                        )
                      : CircleAvatar(
                          child: Icon(
                            item.isIncome ? Icons.south_west : Icons.north_east,
                          ),
                        ),
                  title: Text(item.title),
                  subtitle: Text(
                    '${item.category} • ${_date(item.date)}\n${item.paymentMethod}',
                  ),
                  isThreeLine: true,
                  trailing: _selectionMode
                      ? null
                      : PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'restore') _restoreTransaction(item);
                            if (value == 'delete') _deleteTransaction(item);
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'restore',
                              child: Text('Restore'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete permanently'),
                            ),
                          ],
                        ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _accountList() {
    if (_deletedAccounts.isEmpty) {
      return const _EmptyTrash(
        icon: Icons.account_balance_wallet_outlined,
        message: 'No deleted accounts',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _deletedAccounts.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final item = _deletedAccounts[index];
        return Card(
          child: ListTile(
            leading: const CircleAvatar(
              child: Icon(Icons.account_balance_wallet_outlined),
            ),
            title: Text(item.name),
            subtitle: Text('${item.type} • ${item.currency}'),
            trailing: PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'restore') _restoreAccount(item);
                if (value == 'delete') _deleteAccount(item);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'restore', child: Text('Restore')),
                PopupMenuItem(
                  value: 'delete',
                  child: Text('Delete permanently'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Trash'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadTrash,
            icon: const Icon(Icons.refresh),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'Transactions'),
            Tab(text: 'Accounts'),
            Tab(text: 'Investments'),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.schedule, color: colors.primary),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Automatic deletion',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        DropdownButton<int>(
                          value: _retentionDays,
                          items: TrashService.availableRetentionDays
                              .map(
                                (days) => DropdownMenuItem(
                                  value: days,
                                  child: Text('$days days'),
                                ),
                              )
                              .toList(),
                          onChanged: _loading ? null : _changeRetention,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Deleted items are permanently removed after the selected period.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.error_outline, size: 36),
                          const SizedBox(height: 12),
                          Text(_error!, textAlign: TextAlign.center),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: _loadTrash,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  )
                : TabBarView(
                    controller: _tabs,
                    children: [
                      _transactionList(),
                      _accountList(),
                      _investmentList(),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _EmptyTrash extends StatelessWidget {
  final IconData icon;
  final String message;

  const _EmptyTrash({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: Theme.of(context).colorScheme.outline),
          const SizedBox(height: 12),
          Text(message),
        ],
      ),
    );
  }
}
