import 'package:material_ui/material_ui.dart';
import 'package:mymoney/core/motion/motion_graphics.dart';
import 'package:mymoney/core/motion/motion_tokens.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/finance_transaction.dart';
import 'package:mymoney/services/bill_scan_service.dart';

enum AddEntryMode { expense, income, transfer, emergency }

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
  final Future<void> Function({
    required String title,
    required String category,
    required String method,
    required double amount,
    required String reason,
    String? accountId,
  })?
  onSaveEmergency;
  final Future<void> Function({
    required String title,
    required String category,
    required String method,
    required double amount,
    required bool isIncome,
    String? accountId,
    String? billAttachmentPath,
    String? billAttachmentName,
  })?
  onSaveWithBill;
  final VoidCallback? onScanBill;
  final AddEntryMode initialMode;
  final String? initialTitle;
  final double? initialAmount;
  final String? initialCategory;
  final String? initialMethod;

  const AddTransactionSheet({
    super.key,
    required this.onSave,
    this.onSaveWithBill,
    this.onScanBill,
    this.accounts = const [],
    this.onSaveTransfer,
    this.onSaveEmergency,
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
  final TextEditingController reasonController = TextEditingController();

  late AddEntryMode _mode;
  String category = 'Food';
  String method = 'Cash';
  String? _selectedAccountId;
  String? _fromAccountId;
  String? _toAccountId;
  bool isSaving = false;
  bool _savedSuccess = false;
  double _swapTurns = 0.0;
  PickedBillAttachment? _attachedBill;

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
    if (widget.initialMethod != null &&
        _methods.contains(widget.initialMethod)) {
      method = widget.initialMethod!;
    }
    if (widget.accounts.isNotEmpty) {
      _selectedAccountId =
          _matchInitialAccountId(method) ?? widget.accounts.first.id;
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
    reasonController.dispose();
    super.dispose();
  }

  Future<void> _finishWithSuccessPulse() async {
    if (!mounted) return;
    if (MotionTokens.reducedMotion(context)) {
      Navigator.pop(context);
      return;
    }
    setState(() => _savedSuccess = true);
    await Future<void>.delayed(const Duration(milliseconds: 220));
    if (mounted) Navigator.pop(context);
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
            content: Text(
              'Choose two different accounts or cards for transfer.',
            ),
          ),
        );
        return;
      }
      if (widget.onSaveTransfer == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Account transfer handler unavailable.'),
          ),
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
        await _finishWithSuccessPulse();
      } catch (e) {
        if (!mounted) return;
        setState(() => isSaving = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not save transfer: $e')));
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

    if (_mode == AddEntryMode.emergency) {
      final reason = reasonController.text.trim();
      if (reason.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter the mandatory emergency reason.'),
          ),
        );
        return;
      }
      if (widget.onSaveEmergency == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Emergency handler unavailable.')),
        );
        return;
      }
      setState(() => isSaving = true);
      try {
        await widget.onSaveEmergency!(
          title: title,
          category: category,
          method: method,
          amount: amount,
          reason: reason,
          accountId: _selectedAccountId,
        );
        await _finishWithSuccessPulse();
      } catch (error) {
        if (!mounted) return;
        setState(() => isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save emergency payment: $error')),
        );
      }
      return;
    }

    setState(() => isSaving = true);
    try {
      if (widget.onSaveWithBill != null) {
        await widget.onSaveWithBill!(
          title: title,
          category: category,
          method: method,
          amount: amount,
          isIncome: _mode == AddEntryMode.income,
          accountId: _selectedAccountId,
          billAttachmentPath: _attachedBill?.path,
          billAttachmentName: _attachedBill?.name,
        );
      } else {
        await widget.onSave(
          title: title,
          category: category,
          method: method,
          amount: amount,
          isIncome: _mode == AddEntryMode.income,
          accountId: _selectedAccountId,
        );
      }
      await _finishWithSuccessPulse();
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
                if (widget.onScanBill != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 38),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      onPressed: () {
                        Navigator.pop(context);
                        widget.onScanBill!();
                      },
                      icon: const Icon(
                        Icons.document_scanner_outlined,
                        size: 16,
                      ),
                      label: const Text(
                        'Scan Bill',
                        style: TextStyle(fontSize: 12.5),
                      ),
                    ),
                  ),
                IconButton(
                  tooltip: 'Close Add Transaction',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final options =
                    <
                      ({
                        AddEntryMode mode,
                        String label,
                        IconData icon,
                        Color color,
                      })
                    >[
                      (
                        mode: AddEntryMode.expense,
                        label: 'Expense',
                        icon: Icons.arrow_upward_rounded,
                        color: theme.colorScheme.error,
                      ),
                      (
                        mode: AddEntryMode.income,
                        label: 'Income',
                        icon: Icons.arrow_downward_rounded,
                        color: const Color(0xFF159B70),
                      ),
                      if (widget.onSaveTransfer != null)
                        (
                          mode: AddEntryMode.transfer,
                          label: 'Transfer',
                          icon: Icons.sync_alt_rounded,
                          color: theme.colorScheme.primary,
                        ),
                      if (widget.onSaveEmergency != null)
                        (
                          mode: AddEntryMode.emergency,
                          label: 'Emergency',
                          icon: Icons.emergency_rounded,
                          color: theme.colorScheme.error,
                        ),
                    ];
                final useGrid =
                    constraints.maxWidth < 430 && options.length > 2;
                final pillWidth = useGrid
                    ? (constraints.maxWidth - 8) / 2
                    : (constraints.maxWidth - (options.length - 1) * 8) /
                          options.length;
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: options.map((opt) {
                    final selected = _mode == opt.mode;
                    return SizedBox(
                      width: pillWidth,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => setState(() => _mode = opt.mode),
                        child: AnimatedContainer(
                          duration: MotionTokens.resolveDuration(
                            context,
                            MotionTokens.fast,
                          ),
                          curve: MotionTokens.easeOut,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? opt.color.withValues(alpha: 0.14)
                                : theme.colorScheme.surfaceContainerHighest
                                      .withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selected
                                  ? opt.color
                                  : theme.colorScheme.outline.withValues(
                                      alpha: 0.35,
                                    ),
                              width: selected ? 1.5 : 1.0,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                opt.icon,
                                size: 16,
                                color: selected
                                    ? opt.color
                                    : theme.colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  opt.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                    color: selected
                                        ? opt.color
                                        : theme.colorScheme.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
            const SizedBox(height: 18),
            AnimatedSize(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutCubic,
                child: _mode == AddEntryMode.transfer
                    ? Column(
                        key: const ValueKey('mode_transfer'),
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary.withValues(
                                alpha: 0.08,
                              ),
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
                                  if (_toAccountId == value &&
                                      widget.accounts.length > 1) {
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
                                    _swapTurns += 0.5;
                                  });
                                },
                                icon: AnimatedRotation(
                                  turns: _swapTurns,
                                  duration: const Duration(milliseconds: 280),
                                  curve: Curves.easeOutCubic,
                                  child: const Icon(Icons.swap_vert_rounded),
                                ),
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
                                if (value != null) {
                                  setState(() => _toAccountId = value);
                                }
                              },
                            ),
                            const SizedBox(height: 14),
                            TextField(
                              controller: amountController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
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
                        ],
                      )
                    : Column(
                        key: ValueKey('mode_${_mode.name}'),
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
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
                                  (value) => DropdownMenuItem(
                                    value: value,
                                    child: Text(value),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => category = value);
                              }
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
                                  (value) => DropdownMenuItem(
                                    value: value,
                                    child: Text(value),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value != null) setState(() => method = value);
                            },
                          ),
                          if (_mode == AddEntryMode.emergency) ...[
                            const SizedBox(height: 14),
                            TextField(
                              controller: reasonController,
                              minLines: 2,
                              maxLines: 3,
                              decoration: const InputDecoration(
                                labelText: 'Emergency Reason (Required)',
                                hintText: 'e.g. Medical checkup (excluded from regular budgets)',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ],
                          if (_mode == AddEntryMode.expense ||
                              _mode == AddEntryMode.income) ...[
                            const SizedBox(height: 14),
                            SizedBox(
                              width: double.infinity,
                              height: 44,
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  try {
                                    final picked = await BillScanService()
                                        .pickBillAttachment();
                                    if (picked != null && mounted) {
                                      setState(() => _attachedBill = picked);
                                    }
                                  } catch (error) {
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          error.toString().replaceFirst(
                                            'Invalid argument(s): ',
                                            '',
                                          ),
                                        ),
                                      ),
                                    );
                                  }
                                },
                                icon: Icon(
                                  _attachedBill == null
                                      ? Icons.attach_file_rounded
                                      : Icons.check_circle_outline_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  _attachedBill == null
                                      ? 'Attach Bill / Receipt (Optional)'
                                      : _attachedBill!.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            if (_attachedBill != null)
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton.icon(
                                  onPressed: () =>
                                      setState(() => _attachedBill = null),
                                  icon: const Icon(Icons.close_rounded, size: 16),
                                  label: const Text('Remove bill'),
                                ),
                              ),
                          ],
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: _savedSuccess
                      ? const Color(0xFF159B70)
                      : (_mode == AddEntryMode.emergency
                            ? theme.colorScheme.error
                            : theme.colorScheme.primary),
                ),
                onPressed: isSaving ? null : save,
                child: AnimatedSwitcher(
                  duration: MotionTokens.fast,
                  child: _savedSuccess
                      ? const Row(
                          key: ValueKey('saved_ok'),
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedCheckmarkGraphic(
                              color: Colors.white,
                              size: 20,
                              strokeWidth: 2.2,
                              duration: Duration(milliseconds: 220),
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Saved',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        )
                      : Text(
                          isSaving
                              ? 'Saving...'
                              : switch (_mode) {
                                  AddEntryMode.transfer => 'Confirm Transfer',
                                  AddEntryMode.emergency => 'Save Emergency',
                                  _ => 'Save Transaction',
                                },
                          key: ValueKey('${isSaving}_${_mode.name}'),
                          style: const TextStyle(fontSize: 16),
                        ),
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
