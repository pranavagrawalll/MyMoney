import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/finance_transaction.dart';
import 'package:mymoney/models/investment_transaction.dart';
import 'package:mymoney/repositories/account_repository.dart';
import 'package:mymoney/repositories/transaction_repository.dart';
import 'package:mymoney/repositories/investment_repository.dart';
import 'package:mymoney/services/trash_service.dart';
import 'package:mymoney/theme/app_theme.dart';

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
                child: Text(AppLocalizations.of(dialogContext).cancel),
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
    final l10n = AppLocalizations.of(context);
    try {
      await _transactions.restoreTransaction(item.id);
      if (!mounted) return;
      await _loadTrash();
      if (!mounted) return;
      _message(l10n.trashTransactionRestored);
    } catch (error) {
      _message(l10n.trashRestoreTransactionFailed('$error'));
    }
  }

  Future<void> _deleteTransaction(FinanceTransaction item) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await _confirm(
      title: l10n.trashDeleteTransactionConfirmTitle,
      message: l10n.trashDeleteTransactionConfirmMessage(item.title),
      action: l10n.deletePermanentlyLabel,
    );
    if (!confirmed) return;
    try {
      await _transactions.permanentlyDeleteTransaction(item.id);
      await _loadTrash();
      _message(l10n.trashTransactionDeleted);
    } catch (error) {
      _message(l10n.trashDeleteTransactionFailed('$error'));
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
    final l10n = AppLocalizations.of(context);
    final confirmed = await _confirm(
      title: l10n.trashRestoreTransactionsConfirmTitle(ids.length),
      message: l10n.trashRestoreTransactionsConfirmMessage,
      action: l10n.trashRestoreAllLabel,
    );
    if (!confirmed) return;
    try {
      await _transactions.restoreTransactions(ids);
      _clearSelection();
      await _loadTrash();
      _message(l10n.trashTransactionsRestored(ids.length));
    } catch (error) {
      _message(l10n.trashRestoreSelectedFailed('$error'));
    }
  }

  Future<void> _bulkPermanentDelete() async {
    final ids = _selectedTransactionIds.toList();
    if (ids.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    final confirmed = await _confirm(
      title: l10n.trashDeleteTransactionsConfirmTitle(ids.length),
      message: l10n.trashDeleteTransactionsConfirmMessage,
      action: l10n.deletePermanentlyLabel,
    );
    if (!confirmed) return;
    try {
      await _transactions.permanentlyDeleteTransactions(ids);
      _clearSelection();
      await _loadTrash();
      _message(l10n.trashTransactionsDeleted(ids.length));
    } catch (error) {
      _message(l10n.trashDeleteSelectedFailed('$error'));
    }
  }

  Future<void> _restoreAccount(FinanceAccount item) async {
    final l10n = AppLocalizations.of(context);
    try {
      await _accounts.restoreAccount(item.id);
      await _loadTrash();
      _message(l10n.trashAccountRestored);
    } catch (error) {
      _message(l10n.trashRestoreAccountFailed('$error'));
    }
  }

  Future<void> _deleteAccount(FinanceAccount item) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await _confirm(
      title: l10n.trashDeleteAccountConfirmTitle,
      message: l10n.trashDeleteAccountConfirmMessage(item.name),
      action: l10n.deletePermanentlyLabel,
    );
    if (!confirmed) return;
    try {
      await _accounts.permanentlyDeleteAccount(item.id);
      await _loadTrash();
      _message(l10n.trashAccountDeleted);
    } catch (error) {
      _message(l10n.trashAccountProtected('$error'));
    }
  }

  Future<void> _restoreInvestment(InvestmentTransaction item) async {
    final l10n = AppLocalizations.of(context);
    try {
      await _investments.restoreActivity(item.id);
      await _loadTrash();
      _message(l10n.trashInvestmentRestored);
    } catch (error) {
      _message(l10n.trashRestoreInvestmentFailed('$error'));
    }
  }

  Future<void> _deleteInvestment(InvestmentTransaction item) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await _confirm(
      title: l10n.trashDeleteInvestmentConfirmTitle,
      message: l10n.trashDeleteInvestmentConfirmMessage(
        _investmentTypeLabel(item.transactionType),
        item.assetName,
      ),
      action: l10n.deletePermanentlyLabel,
    );
    if (!confirmed) return;
    try {
      await _investments.permanentlyDeleteActivity(item.id);
      await _loadTrash();
      _message(l10n.trashInvestmentDeleted);
    } catch (error) {
      _message(l10n.trashDeleteInvestmentFailed('$error'));
    }
  }

  String _investmentTypeLabel(String transactionType) {
    final l10n = AppLocalizations.of(context);
    return switch (transactionType.toUpperCase()) {
      'BUY' => l10n.trashInvestmentTypeBuy,
      'SELL' => l10n.trashInvestmentTypeSell,
      _ => transactionType,
    };
  }

  String _accountTypeLabel(String type) {
    final l10n = AppLocalizations.of(context);
    return switch (type.toLowerCase()) {
      'cash' => l10n.cashLabel,
      'card' => l10n.cardLabel,
      'upi' => l10n.upiLabel,
      _ => type,
    };
  }

  String _categoryLabel(String category) {
    final l10n = AppLocalizations.of(context);
    return switch (category) {
      'Food' => l10n.budgetCategoryFood,
      'Travel' => l10n.budgetCategoryTravel,
      'Personal' => l10n.budgetCategoryPersonal,
      'Work' => l10n.budgetCategoryWork,
      'Bills' => l10n.budgetCategoryBills,
      'Shopping' => l10n.budgetCategoryShopping,
      'Health' => l10n.budgetCategoryHealth,
      'Education' => l10n.budgetCategoryEducation,
      'Other' => l10n.budgetCategoryOther,
      _ => category,
    };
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
    final l10n = AppLocalizations.of(context);
    final confirmed = await _confirm(
      title: l10n.trashRestoreInvestmentsConfirmTitle(ids.length),
      message: l10n.trashRestoreInvestmentsConfirmMessage,
      action: l10n.trashRestoreAllLabel,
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
        ? l10n.trashInvestmentsRestored(restored)
        : l10n.trashInvestmentsRestorePartial(
            restored,
            failures.length,
            failures.first,
          );
    _message(message);
  }

  Future<void> _bulkDeleteInvestments() async {
    final ids = _selectedInvestmentIds.toList();
    if (ids.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    final confirmed = await _confirm(
      title: l10n.trashDeleteInvestmentsConfirmTitle(ids.length),
      message: l10n.trashDeleteInvestmentsConfirmMessage,
      action: l10n.deletePermanentlyLabel,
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
        ? l10n.trashInvestmentsDeleted(deleted)
        : l10n.trashInvestmentsDeletePartial(
            deleted,
            failures.length,
            failures.first,
          );
    _message(message);
  }

  String _remainingLabel(Duration remaining) {
    final l10n = AppLocalizations.of(context);
    if (remaining == Duration.zero) return l10n.trashExpiresSoon;
    final days = remaining.inDays;
    final hours = remaining.inHours.remainder(24);
    if (days > 0) return l10n.trashTimeRemainingDaysHours(days, hours);
    final minutes = remaining.inMinutes.remainder(60);
    return l10n.trashTimeRemainingHoursMinutes(remaining.inHours, minutes);
  }

  Widget _investmentList() {
    if (_deletedInvestments.isEmpty) {
      return _EmptyTrash(
        icon: Icons.trending_up,
        message: AppLocalizations.of(context).trashNoInvestments,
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
                    AppLocalizations.of(context)
                        .trashSelectedCount(_selectedInvestmentIds.length),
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
                    allInvestmentsSelected
                        ? AppLocalizations.of(context).deselectAllLabel
                        : AppLocalizations.of(context).statementSelectAll,
                  ),
                ),
                IconButton(
                  tooltip: AppLocalizations.of(context).restoreSelectedLabel,
                  onPressed: _selectedInvestmentIds.isEmpty
                      ? null
                      : _bulkRestoreInvestments,
                  icon: const Icon(Icons.restore),
                ),
                IconButton(
                  tooltip: AppLocalizations.of(context).deletePermanentlyLabel,
                  onPressed: _selectedInvestmentIds.isEmpty
                      ? null
                      : _bulkDeleteInvestments,
                  icon: const Icon(Icons.delete_forever_outlined),
                ),
                IconButton(
                  tooltip: AppLocalizations.of(context).cancelSelectionLabel,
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
              child: Text(AppLocalizations.of(context).selectLabel),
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
              return LiquidGlassSurface(
                borderRadius: BorderRadius.circular(18),
                child: Card(
                  margin: EdgeInsets.zero,
                  color: LiquidGlassScope.of(context)
                      ? Colors.transparent
                      : null,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide.none,
                  ),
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
                  title: Text(
                    '${_investmentTypeLabel(item.transactionType)} • ${item.assetName}',
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${item.quantity} ${item.quantityUnit} • ${item.currency} ${item.totalAmount.toStringAsFixed(2)}',
                      ),
                      if (deletedAt != null)
                        Text(
                          AppLocalizations.of(context)
                              .trashDeletedAt(_date(deletedAt)),
                        ),
                      if (deletedAt != null)
                        FutureBuilder<Duration>(
                          future: _trash.getRemainingTime(
                            deletedAt.toIso8601String(),
                          ),
                          builder: (context, snapshot) => snapshot.hasData
                              ? Text(_remainingLabel(snapshot.data!))
                              : Text(
                                  AppLocalizations.of(context)
                                      .trashCalculatingExpiry,
                                ),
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
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: 'restore',
                              child: Text(
                                AppLocalizations.of(context).restoreLabel,
                              ),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text(
                                AppLocalizations.of(context)
                                    .deletePermanentlyLabel,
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

  Future<void> _changeRetention(int? days) async {
    if (days == null) return;
    final l10n = AppLocalizations.of(context);
    try {
      await _trash.setRetentionDays(days);
      if (!mounted) return;
      setState(() => _retentionDays = days);
      _message(l10n.trashRetentionUpdated(days));
      await _loadTrash();
    } catch (error) {
      _message(l10n.trashRetentionUpdateFailed('$error'));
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
      return _EmptyTrash(
        icon: Icons.receipt_long_outlined,
        message: AppLocalizations.of(context).trashNoTransactions,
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
                    AppLocalizations.of(context)
                        .trashSelectedCount(_selectedTransactionIds.length),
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
                    allTransactionsSelected
                        ? AppLocalizations.of(context).deselectAllLabel
                        : AppLocalizations.of(context).statementSelectAll,
                  ),
                ),
                IconButton(
                  tooltip: AppLocalizations.of(context).restoreSelectedLabel,
                  onPressed: _bulkRestore,
                  icon: const Icon(Icons.restore),
                ),
                IconButton(
                  tooltip: AppLocalizations.of(context).deletePermanentlyLabel,
                  onPressed: _bulkPermanentDelete,
                  icon: const Icon(Icons.delete_forever_outlined),
                ),
                IconButton(
                  tooltip: AppLocalizations.of(context).cancelSelectionLabel,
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
              child: Text(AppLocalizations.of(context).selectLabel),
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
              return LiquidGlassSurface(
                borderRadius: BorderRadius.circular(18),
                child: Card(
                  margin: EdgeInsets.zero,
                  color: LiquidGlassScope.of(context)
                      ? Colors.transparent
                      : null,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide.none,
                  ),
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
                    '${_categoryLabel(item.category)} • ${_date(item.date)}\n${_accountTypeLabel(item.paymentMethod)}',
                  ),
                  isThreeLine: true,
                  trailing: _selectionMode
                      ? null
                      : PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'restore') _restoreTransaction(item);
                            if (value == 'delete') _deleteTransaction(item);
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: 'restore',
                              child: Text(
                                AppLocalizations.of(context).restoreLabel,
                              ),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text(
                                AppLocalizations.of(context)
                                    .deletePermanentlyLabel,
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

  Widget _accountList() {
    if (_deletedAccounts.isEmpty) {
      return _EmptyTrash(
        icon: Icons.account_balance_wallet_outlined,
        message: AppLocalizations.of(context).trashNoAccounts,
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _deletedAccounts.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final item = _deletedAccounts[index];
        return LiquidGlassSurface(
          borderRadius: BorderRadius.circular(18),
          child: Card(
            margin: EdgeInsets.zero,
            color: LiquidGlassScope.of(context) ? Colors.transparent : null,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide.none,
            ),
            child: ListTile(
              leading: const CircleAvatar(
                child: Icon(Icons.account_balance_wallet_outlined),
              ),
            title: Text(item.name),
            subtitle: Text(
              '${_accountTypeLabel(item.type)} • ${item.currency}',
            ),
            trailing: PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'restore') _restoreAccount(item);
                if (value == 'delete') _deleteAccount(item);
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'restore',
                  child: Text(AppLocalizations.of(context).restoreLabel),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Text(
                    AppLocalizations.of(context).deletePermanentlyLabel,
                  ),
                ),
              ],
            ),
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
        title: Text(AppLocalizations.of(context).trashTitle),
        actions: [
          IconButton(
            tooltip: AppLocalizations.of(context).trashRefreshTooltip,
            onPressed: _loadTrash,
            icon: const Icon(Icons.refresh),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            Tab(text: AppLocalizations.of(context).trashTransactionsTab),
            Tab(text: AppLocalizations.of(context).trashAccountsTab),
            Tab(text: AppLocalizations.of(context).trashInvestmentsTab),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: LiquidGlassSurface(
              borderRadius: BorderRadius.circular(18),
              child: Card(
                margin: EdgeInsets.zero,
                color: LiquidGlassScope.of(context) ? Colors.transparent : null,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide.none,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.schedule, color: colors.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            AppLocalizations.of(context).automaticDeletionTitle,
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        DropdownButton<int>(
                          value: _retentionDays,
                          items: TrashService.availableRetentionDays
                              .map(
                                (days) => DropdownMenuItem(
                                  value: days,
                                  child: Text(
                                    AppLocalizations.of(context)
                                        .trashDaysLabel(days),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: _loading ? null : _changeRetention,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppLocalizations.of(context).trashDeletedItemsHint,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    ],
                  ),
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
                            child: Text(AppLocalizations.of(context).retry),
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
