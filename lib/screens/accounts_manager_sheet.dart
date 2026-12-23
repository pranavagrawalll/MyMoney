import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/repositories/account_repository.dart';
import 'package:mymoney/services/multi_currency_ledger.dart';
import 'package:mymoney/widgets/app_animations.dart';
import 'package:mymoney/widgets/undo_delete_toast.dart';

/// Multi-card and multi-account manager using simple, non-sensitive identifiers
/// and custom names (e.g. "Card 1", "HDFC Savings") — never storing card numbers or CVVs.
class AccountsManagerSheet extends StatefulWidget {
  final VoidCallback? onChanged;

  const AccountsManagerSheet({super.key, this.onChanged});

  @override
  State<AccountsManagerSheet> createState() => _AccountsManagerSheetState();
}

class _AccountsManagerSheetState extends State<AccountsManagerSheet> {
  final AccountRepository _repository = AccountRepository();
  final MultiCurrencyLedger _fxLedger = MultiCurrencyLedger();
  List<FinanceAccount> _accounts = [];
  bool _loading = true;
  bool _recalculating = false;
  FinanceAccount? _pendingDelete;
  int _undoToken = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    if (_pendingDelete != null) {
      unawaited(_commitPendingDelete(_pendingDelete!, reload: false));
    }
    super.dispose();
  }

  Future<void> _recalculateBalances() async {
    if (_recalculating) return;
    setState(() => _recalculating = true);
    try {
      await _repository.resetImplicitOpeningBalancesAndRecompute();
      await _load();
      widget.onChanged?.call();
      unawaited(CloudSyncService.instance.flushPendingSync());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context).accountsManagerRecalculated,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)
                  .accountsManagerRecalculateFailed(e.toString()),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _recalculating = false);
    }
  }

  Future<void> _load() async {
    final items = await _repository.getAccounts();
    await _fxLedger.refreshRates();
    if (!mounted) return;
    setState(() {
      _accounts = items;
      _loading = false;
    });
  }

  IconData _iconFor(String type) {
    final t = type.toLowerCase();
    if (t.contains('cash')) return Icons.payments_outlined;
    if (t.contains('card')) return Icons.credit_card_rounded;
    if (t.contains('bank')) return Icons.account_balance_outlined;
    return Icons.qr_code_rounded;
  }

  String _displayAccountType(AppLocalizations l10n, String type) =>
      switch (type) {
        'Cash' => l10n.cashLabel,
        'Card' => l10n.cardLabel,
        'Bank' => l10n.transactionBankType,
        'UPI' => l10n.upiLabel,
        _ => type,
      };

  Future<void> _openForm({FinanceAccount? existing}) async {
    final l10n = AppLocalizations.of(context);
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final balCtrl = TextEditingController(
      text: existing == null ? '0' : existing.balance.toStringAsFixed(2),
    );
    String type = existing?.type ?? 'Card';
    const allowedTypes = ['Card', 'Bank', 'UPI', 'Cash'];
    if (!allowedTypes.contains(type)) type = 'Bank';

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(
            existing == null
                ? l10n.accountsManagerAddTitle
                : l10n.accountsManagerRenameTitle,
          ),
          content: SizedBox(
            width: 380,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.accountsManagerSensitiveInfoNotice,
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: nameCtrl,
                    decoration: InputDecoration(
                      labelText: l10n.accountsManagerFriendlyName,
                      hintText: l10n.accountsManagerNameHint,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: type,
                    decoration: InputDecoration(
                      labelText: l10n.accountsManagerAccountType,
                      border: OutlineInputBorder(),
                    ),
                    items: allowedTypes
                        .map(
                          (t) => DropdownMenuItem(
                            value: t,
                            child: Text(_displayAccountType(l10n, t)),
                          ),
                        )
                        .toList(),
                    onChanged: existing != null
                        ? null
                        : (v) {
                            if (v != null) setModalState(() => type = v);
                          },
                  ),
                  if (existing == null) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: balCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: l10n.accountsManagerOpeningBalance,
                        prefixText: '₹ ',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () async {
                final cleanName = nameCtrl.text.trim();
                final opening = double.tryParse(balCtrl.text.trim()) ?? 0.0;
                if (cleanName.isEmpty) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(content: Text(l10n.accountsManagerInvalidName)),
                  );
                  return;
                }
                if (existing == null) {
                  final id = 'acct_${DateTime.now().microsecondsSinceEpoch}';
                  await _repository.addAccount(
                    FinanceAccount(
                      id: id,
                      name: cleanName,
                      type: type,
                      balance: opening.isFinite ? opening : 0.0,
                    ),
                  );
                } else {
                  await _repository.updateAccount(
                    FinanceAccount(
                      id: existing.id,
                      name: cleanName,
                      type: existing.type,
                      balance: existing.balance,
                      currency: existing.currency,
                    ),
                  );
                }
                if (ctx.mounted) Navigator.pop(ctx, true);
              },
              child: Text(existing == null ? l10n.add : l10n.save),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
    balCtrl.dispose();

    if (saved == true) {
      await _load();
      widget.onChanged?.call();
    }
  }

  Future<void> _commitPendingDelete(
    FinanceAccount account, {
    bool reload = true,
  }) async {
    try {
      await _repository.deleteAccount(account.id);
      if (reload && mounted) {
        await _load();
      }
      widget.onChanged?.call();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)
                  .accountsManagerRemoveFailed(e.toString()),
            ),
          ),
        );
      }
    }
  }

  Future<void> _deleteAccount(FinanceAccount account) async {
    final activeCount = _accounts
        .where((a) => _pendingDelete?.id != a.id)
        .length;
    if (activeCount <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context).accountsManagerKeepOneAccount,
          ),
        ),
      );
      return;
    }
    final prev = _pendingDelete;
    if (prev != null && prev.id != account.id) {
      await _commitPendingDelete(prev, reload: false);
    }
    if (!mounted) return;
    setState(() {
      _pendingDelete = account;
      _undoToken++;
    });
  }

  void _undoPendingDelete() {
    if (_pendingDelete == null) return;
    setState(() => _pendingDelete = null);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final visibleAccounts = _pendingDelete == null
        ? _accounts
        : _accounts.where((a) => a.id != _pendingDelete!.id).toList();
    final total = _fxLedger.totalBalanceInBase(visibleAccounts);
    final baseSym = MultiCurrencyLedger.symbolFor(_fxLedger.baseCurrency);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyZ, meta: true):
            _undoPendingDelete,
        const SingleActivator(LogicalKeyboardKey.keyZ, control: true):
            _undoPendingDelete,
      },
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: SizedBox(
            height: 490,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.cardsAccountsTitle,
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: () => _openForm(),
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(l10n.accountsManagerAddNew),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: l10n.accountsManagerCloseTooltip,
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.accountsManagerTotalBalance(
                          visibleAccounts.length,
                          '$baseSym${total.toStringAsFixed(2)}',
                          _fxLedger.baseCurrency,
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _recalculating ? null : _recalculateBalances,
                      icon: _recalculating
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh_rounded, size: 16),
                      label: Text(l10n.accountsManagerRecalculate),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: Stack(
                    children: [
                      _loading
                          ? const Center(child: CircularProgressIndicator())
                          : _accounts.isEmpty
                          ? Center(child: Text(l10n.accountsManagerEmpty))
                          : ListView.builder(
                              itemCount: _accounts.length,
                              itemBuilder: (context, index) {
                                final a = _accounts[index];
                                return AnimatedDeletableItem(
                                  isDeleted: _pendingDelete?.id == a.id,
                                  child: Card(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    child: ListTile(
                                      leading: CircleAvatar(
                                        child: Icon(_iconFor(a.type), size: 20),
                                      ),
                                      title: Text(
                                        a.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      subtitle: Text(() {
                                        final nativeSym =
                                            MultiCurrencyLedger.symbolFor(
                                              a.currency,
                                            );
                                        final isSameCurrency =
                                            a.currency.toUpperCase() ==
                                            _fxLedger.baseCurrency
                                                .toUpperCase();
                                        if (isSameCurrency) {
                                          return '${_displayAccountType(l10n, a.type)} • $nativeSym${a.balance.toStringAsFixed(2)}';
                                        }
                                        final converted = _fxLedger
                                            .accountBalanceInBase(a);
                                        return '${_displayAccountType(l10n, a.type)} • $nativeSym${a.balance.toStringAsFixed(2)} ${a.currency} (≈ $baseSym${converted.toStringAsFixed(2)})';
                                      }()),
                                      trailing: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            tooltip: l10n
                                                .accountsManagerRenameTooltip,
                                            icon: const Icon(
                                              Icons.edit_outlined,
                                              size: 19,
                                            ),
                                            onPressed: () =>
                                                _openForm(existing: a),
                                          ),
                                          IconButton(
                                            tooltip: l10n.moveToTrashTooltip,
                                            icon: const Icon(
                                              Icons.delete_outline,
                                              size: 19,
                                            ),
                                            onPressed: () => _deleteAccount(a),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                      if (_pendingDelete != null)
                        Positioned(
                          left: 4,
                          right: 4,
                          bottom: 8,
                          child: Center(
                            child: UndoDeleteBanner(
                              key: ValueKey('acct_undo_$_undoToken'),
                              duration: const Duration(seconds: 4),
                              message: l10n.accountsManagerDeleted(
                                _pendingDelete!.name,
                              ),
                              accentColor: theme.colorScheme.primary,
                              onUndo: _undoPendingDelete,
                              onTimeout: () {
                                final acct = _pendingDelete;
                                if (acct != null) {
                                  setState(() => _pendingDelete = null);
                                  unawaited(_commitPendingDelete(acct));
                                }
                              },
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
