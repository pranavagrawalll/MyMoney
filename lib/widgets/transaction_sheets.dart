import 'package:material_ui/material_ui.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/finance_transaction.dart';

enum AddEntryMode { expense, income, transfer }

class AddTransactionSheet extends StatefulWidget {
  final List<FinanceAccount> accounts;
  final Future<void> Function({
    required String title,
    required String category,
    required String method,
    required double amount,
    required bool isIncome,
    String? accountId,
  })
  onSave;
  final Future<void> Function({
    required String fromAccountId,
    required String toAccountId,
    required double amount,
    String? note,
  })?
  onSaveTransfer;
  final AddEntryMode initialMode;
  final String? initialTitle;
  final double? initialAmount;
  final String? initialCategory;
  final String? initialMethod;

  const AddTransactionSheet({
    super.key,
    required this.onSave,
    this.accounts = const [],
    this.onSaveTransfer,
    this.initialMode = AddEntryMode.expense,
    this.initialTitle,
    this.initialAmount,
    this.initialCategory,
    this.initialMethod,
  });

  @override
  State<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<AddTransactionSheet> {
  late final TextEditingController titleController;
  late final TextEditingController amountController;
  final TextEditingController noteController = TextEditingController();

  late AddEntryMode _mode;
  String category = 'Food';
  String method = 'Cash';
  String? _selectedAccountId;
  String? _fromAccountId;
  String? _toAccountId;
  bool isSaving = false;

  static const List<String> _categories = [
    'Food',
    'Groceries',
    'Fuel',
    'Travel',
    'Shopping',
    'Bills',
    'Subscriptions',
    'Entertainment',
    'Clothing',
    'Friends',
    'Education',
    'Health',
    'Personal',
    'Salary',
    'Business',
    'Work',
    'Other',
  ];

  static const List<String> _methods = [
    'Cash',
    'Google Pay',
    'PhonePe',
    'Paytm',
    'Other UPI',
    'Debit Card',
    'Credit Card',
    'Bank Transfer',
  ];

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    titleController = TextEditingController(text: widget.initialTitle ?? '');
    amountController = TextEditingController(
      text: widget.initialAmount != null
          ? widget.initialAmount!.toStringAsFixed(2)
          : '',
    );
    if (widget.initialCategory != null &&
        _categories.contains(widget.initialCategory)) {
      category = widget.initialCategory!;
    }
    if (widget.initialMethod != null && _methods.contains(widget.initialMethod)) {
      method = widget.initialMethod!;
    }
    if (widget.accounts.isNotEmpty) {
      _selectedAccountId = _matchInitialAccountId(method) ?? widget.accounts.first.id;
      _syncMethodFromSelectedAccount();
      _fromAccountId = widget.accounts.first.id;
      _toAccountId = widget.accounts.length > 1
          ? widget.accounts[1].id
          : widget.accounts.first.id;
    }
  }

  String? _matchInitialAccountId(String channel) {
    final c = channel.toLowerCase();
    for (final a in widget.accounts) {
      final t = a.type.toLowerCase();
      if (c == 'cash' && t.contains('cash')) return a.id;
      if ((c.contains('card') || c.contains('credit') || c.contains('debit')) &&
          t.contains('card')) {
        return a.id;
      }
      if ((c.contains('upi') ||
              c.contains('gpay') ||
              c.contains('google') ||
              c.contains('phonepe') ||
              c.contains('paytm')) &&
          (t.contains('upi') || t.contains('bank'))) {
        return a.id;
      }
    }
    return null;
  }

  void _syncMethodFromSelectedAccount() {
    if (_selectedAccountId == null || widget.accounts.isEmpty) return;
    final acct = widget.accounts.firstWhere(
      (a) => a.id == _selectedAccountId,
      orElse: () => widget.accounts.first,
    );
    final t = acct.type.toLowerCase();
    if (t.contains('cash')) {
      method = 'Cash';
    } else if (t.contains('card')) {
      if (!method.contains('Card')) method = 'Debit Card';
    } else if (t.contains('bank')) {
      if (method == 'Cash' || method.contains('Card')) method = 'Bank Transfer';
    } else {
      if (method == 'Cash' || method.contains('Card')) method = 'Google Pay';
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    amountController.dispose();
    noteController.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final amount = double.tryParse(amountController.text.trim());
    if (amount == null || !amount.isFinite || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid positive amount.')),
      );
      return;
    }

    if (_mode == AddEntryMode.transfer) {
      if (_fromAccountId == null ||
          _toAccountId == null ||
          _fromAccountId == _toAccountId) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Choose two different accounts or cards for transfer.'),
          ),
        );
        return;
      }
      if (widget.onSaveTransfer == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Account transfer handler unavailable.')),
        );
        return;
      }
      setState(() => isSaving = true);
      try {
        await widget.onSaveTransfer!(
          fromAccountId: _fromAccountId!,
          toAccountId: _toAccountId!,
          amount: amount,
          note: noteController.text.trim().isEmpty
              ? null
              : noteController.text.trim(),
        );
        if (mounted) Navigator.pop(context);
      } catch (e) {
        if (!mounted) return;
        setState(() => isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save transfer: $e')),
        );
      }
      return;
    }

    final title = titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a description.')),
      );
      return;
    }

    setState(() => isSaving = true);
    try {
      await widget.onSave(
        title: title,
        category: category,
        method: method,
        amount: amount,
        isIncome: _mode == AddEntryMode.income,
        accountId: _selectedAccountId,
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      setState(() => isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save transaction: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasMultiAccounts = widget.accounts.length >= 2;
    return Padding(
      padding: EdgeInsets.only(
        left: 22,
        right: 22,
        top: 22,
        bottom: MediaQuery.of(context).viewInsets.bottom + 22,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Add Transaction',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SegmentedButton<AddEntryMode>(
              showSelectedIcon: false,
              segments: [
                const ButtonSegment(
                  value: AddEntryMode.expense,
                  label: Text('Expense'),
                  icon: Icon(Icons.arrow_upward, size: 17),
                ),
                const ButtonSegment(
                  value: AddEntryMode.income,
                  label: Text('Income'),
                  icon: Icon(Icons.arrow_downward, size: 17),
                ),
                if (widget.onSaveTransfer != null)
                  const ButtonSegment(
                    value: AddEntryMode.transfer,
                    label: Text('Transfer'),
                    icon: Icon(Icons.sync_alt_rounded, size: 17),
                  ),
              ],
              selected: {_mode},
              onSelectionChanged: (value) {
                setState(() => _mode = value.first);
              },
            ),
            const SizedBox(height: 18),
            if (_mode == AddEntryMode.transfer) ...[
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Moves money between Cash, Cards, and Bank/UPI accounts without affecting Total Balance, Total Income, or Total Expense.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
              const SizedBox(height: 14),
              if (!hasMultiAccounts)
                const Text(
                  'Create at least two accounts or cards to record a transfer.',
                )
              else ...[
                DropdownButtonFormField<String>(
                  initialValue: _fromAccountId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'From Account / Card',
                    border: OutlineInputBorder(),
                  ),
                  items: widget.accounts
                      .map(
                        (a) => DropdownMenuItem(
                          value: a.id,
                          child: Text(
                            '${a.name} (${a.type} • ₹${a.balance.toStringAsFixed(0)})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _fromAccountId = value;
                      if (_toAccountId == value && widget.accounts.length > 1) {
                        _toAccountId = widget.accounts
                            .firstWhere((a) => a.id != value)
                            .id;
                      }
                    });
                  },
                ),
                const SizedBox(height: 10),
                Center(
                  child: IconButton.outlined(
                    tooltip: 'Swap accounts',
                    onPressed: () {
                      setState(() {
                        final tmp = _fromAccountId;
                        _fromAccountId = _toAccountId;
                        _toAccountId = tmp;
                      });
                    },
                    icon: const Icon(Icons.swap_vert_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _toAccountId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'To Account / Card',
                    border: OutlineInputBorder(),
                  ),
                  items: widget.accounts
                      .map(
                        (a) => DropdownMenuItem(
                          value: a.id,
                          child: Text(
                            '${a.name} (${a.type} • ₹${a.balance.toStringAsFixed(0)})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _toAccountId = value);
                  },
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Amount (₹)',
                    prefixText: '₹ ',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: noteController,
                  decoration: const InputDecoration(
                    labelText: 'Note (Optional)',
                    hintText: 'e.g. ATM withdrawal, UPI top-up, Card payment',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ] else ...[
              TextField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'e.g. Lunch, Salary, Travel',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Amount (₹)',
                  prefixText: '₹ ',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                ),
                items: _categories
                    .map(
                      (value) =>
                          DropdownMenuItem(value: value, child: Text(value)),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => category = value);
                },
              ),
              const SizedBox(height: 14),
              if (widget.accounts.isNotEmpty) ...[
                DropdownButtonFormField<String>(
                  initialValue: _selectedAccountId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Account / Card',
                    border: OutlineInputBorder(),
                  ),
                  items: widget.accounts
                      .map(
                        (a) => DropdownMenuItem(
                          value: a.id,
                          child: Text(
                            '${a.name} (${a.type} • ₹${a.balance.toStringAsFixed(0)})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _selectedAccountId = value;
                      _syncMethodFromSelectedAccount();
                    });
                  },
                ),
                const SizedBox(height: 14),
              ],
              DropdownButtonFormField<String>(
                initialValue: method,
                decoration: const InputDecoration(
                  labelText: 'Payment Channel',
                  border: OutlineInputBorder(),
                ),
                items: _methods
                    .map(
                      (value) =>
                          DropdownMenuItem(value: value, child: Text(value)),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => method = value);
                },
              ),
            ],
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                ),
                onPressed: isSaving ? null : save,
                child: Text(
                  isSaving
                      ? 'Saving...'
                      : (_mode == AddEntryMode.transfer
                            ? 'Confirm Transfer'
                            : 'Save Transaction'),
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AddEmergencyTransactionSheet extends StatefulWidget {
  final Future<void> Function({
    required String title,
    required String category,
    required String method,
    required double amount,
    required String reason,
    String? accountId,
  })
  onSave;
  final FinanceTransaction? initialTransaction;
  final List<FinanceAccount> accounts;

  const AddEmergencyTransactionSheet({
    super.key,
    required this.onSave,
    this.initialTransaction,
    this.accounts = const [],
  });

  @override
  State<AddEmergencyTransactionSheet> createState() =>
      _AddEmergencyTransactionSheetState();
}

class _AddEmergencyTransactionSheetState
    extends State<AddEmergencyTransactionSheet> {
  final titleController = TextEditingController();
  final amountController = TextEditingController();
  final reasonController = TextEditingController();

  String category = 'Health';
  String method = 'Cash';
  String? _selectedAccountId;
  bool isSaving = false;

  final categories = const [
    'Health',
    'Travel',
    'Family',
    'Home',
    'Education',
    'Safety',
    'Other',
  ];
  final methods = const [
    'Cash',
    'Google Pay',
    'PhonePe',
    'FamPay',
    'Other UPI',
    'Debit Card',
    'Credit Card',
  ];

  @override
  void initState() {
    super.initState();
    final item = widget.initialTransaction;
    if (item != null) {
      titleController.text = item.title;
      amountController.text = item.amount.toStringAsFixed(2);
      reasonController.text = item.emergencyReason ?? '';
      category = categories.contains(item.category) ? item.category : 'Other';
      method = methods.contains(item.paymentMethod)
          ? item.paymentMethod
          : 'Other UPI';
      _selectedAccountId = item.accountId;
    }
    if (_selectedAccountId == null && widget.accounts.isNotEmpty) {
      _selectedAccountId = widget.accounts.first.id;
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    amountController.dispose();
    reasonController.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final title = titleController.text.trim();
    final amount = double.tryParse(amountController.text.trim());
    final reason = reasonController.text.trim();

    if (title.isEmpty ||
        amount == null ||
        !amount.isFinite ||
        amount <= 0 ||
        reason.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Enter a description, valid amount and emergency reason.',
          ),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          widget.initialTransaction == null
              ? 'Confirm emergency payment'
              : 'Confirm emergency update',
        ),
        content: Text(
          '${widget.initialTransaction == null ? 'Save' : 'Update'} ₹${amount.toStringAsFixed(2)} as an emergency payment?\n\nReason: $reason',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Review'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              widget.initialTransaction == null
                  ? 'Confirm & Save'
                  : 'Confirm & Update',
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => isSaving = true);
    try {
      await widget.onSave(
        title: title,
        category: category,
        method: method,
        amount: amount,
        reason: reason,
        accountId: _selectedAccountId,
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      setState(() => isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save emergency payment: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 22,
        right: 22,
        top: 22,
        bottom: MediaQuery.of(context).viewInsets.bottom + 22,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.initialTransaction == null
                        ? 'Add Emergency Payment'
                        : 'Edit Emergency Payment',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Deducts from the selected account, requires a reason, and is excluded from normal budget spending.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 18),
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: 'Payment description',
                hintText: 'e.g. Hospital bill',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Amount (₹)',
                prefixText: '₹ ',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: category,
              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
              ),
              items: categories
                  .map(
                    (value) =>
                        DropdownMenuItem(value: value, child: Text(value)),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => category = value);
              },
            ),
            if (widget.accounts.isNotEmpty) ...[
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _selectedAccountId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Account / Card',
                  border: OutlineInputBorder(),
                ),
                items: widget.accounts
                    .map(
                      (a) => DropdownMenuItem(
                        value: a.id,
                        child: Text(
                          '${a.name} (${a.type} • ₹${a.balance.toStringAsFixed(0)})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _selectedAccountId = value);
                },
              ),
            ],
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: method,
              decoration: const InputDecoration(
                labelText: 'Payment method',
                border: OutlineInputBorder(),
              ),
              items: methods
                  .map(
                    (value) =>
                        DropdownMenuItem(value: value, child: Text(value)),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => method = value);
              },
            ),
            const SizedBox(height: 14),
            TextField(
              controller: reasonController,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Why is this an emergency? (Required)',
                hintText: 'Enter a brief reason',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton.icon(
                onPressed: isSaving ? null : save,
                icon: isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  isSaving
                      ? (widget.initialTransaction == null
                            ? 'Saving...'
                            : 'Updating...')
                      : (widget.initialTransaction == null
                            ? 'Save Emergency Payment'
                            : 'Update Emergency Payment'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Transfers money cleanly between any two money accounts/cards without changing
/// Total Balance or inflating income/expenses.
class AccountTransferSheet extends StatefulWidget {
  final List<FinanceAccount> accounts;
  final Future<void> Function({
    required String fromAccountId,
    required String toAccountId,
    required double amount,
    String? note,
  })
  onSave;

  const AccountTransferSheet({
    super.key,
    required this.accounts,
    required this.onSave,
  });

  @override
  State<AccountTransferSheet> createState() => _AccountTransferSheetState();
}

class _AccountTransferSheetState extends State<AccountTransferSheet> {
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  late String _fromId;
  late String _toId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _fromId = widget.accounts.first.id;
    _toId = widget.accounts.length > 1
        ? widget.accounts[1].id
        : widget.accounts.first.id;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || !amount.isFinite || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid transfer amount.')),
      );
      return;
    }
    if (_fromId == _toId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select two different accounts to transfer between.'),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await widget.onSave(
        fromAccountId: _fromId,
        toAccountId: _toId,
        amount: amount,
        note: _noteController.text.trim().isEmpty
            ? null
            : _noteController.text.trim(),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not complete transfer: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(
        left: 22,
        right: 22,
        top: 22,
        bottom: MediaQuery.of(context).viewInsets.bottom + 22,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Transfer Between Accounts',
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Moves funds cleanly between Cash, Cards, and Bank/UPI accounts without changing Total Balance or inflating expenses.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _fromId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'From',
                      border: OutlineInputBorder(),
                    ),
                    items: widget.accounts
                        .map(
                          (a) => DropdownMenuItem(
                            value: a.id,
                            child: Text(
                              '${a.name} (₹${a.balance.toStringAsFixed(0)})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        _fromId = value;
                        if (_toId == value && widget.accounts.length > 1) {
                          _toId = widget.accounts
                              .firstWhere((a) => a.id != value)
                              .id;
                        }
                      });
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: IconButton.outlined(
                    tooltip: 'Swap accounts',
                    onPressed: () {
                      setState(() {
                        final tmp = _fromId;
                        _fromId = _toId;
                        _toId = tmp;
                      });
                    },
                    icon: const Icon(Icons.swap_horiz_rounded),
                  ),
                ),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _toId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'To',
                      border: OutlineInputBorder(),
                    ),
                    items: widget.accounts
                        .map(
                          (a) => DropdownMenuItem(
                            value: a.id,
                            child: Text(
                              '${a.name} (₹${a.balance.toStringAsFixed(0)})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setState(() => _toId = value);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Amount (₹)',
                prefixText: '₹ ',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _noteController,
              decoration: const InputDecoration(
                labelText: 'Note (Optional)',
                hintText: 'e.g. ATM withdrawal, UPI top-up',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton.icon(
                onPressed: _saving ? null : _submit,
                icon: const Icon(Icons.sync_alt_rounded),
                label: Text(_saving ? 'Transferring...' : 'Confirm Transfer'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
