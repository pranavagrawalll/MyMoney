import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/core/motion/motion_graphics.dart';
import 'package:mymoney/core/motion/motion_tokens.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/finance_transaction.dart';
import 'package:mymoney/services/bill_scan_service.dart';
import 'package:mymoney/services/custom_category_service.dart';
import 'package:mymoney/services/transaction_template_service.dart';
import 'package:mymoney/widgets/category_selector_pills.dart';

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
  final Future<void> Function({
    required String title,
    required String category,
    required String method,
    required double amount,
    required bool isIncome,
    String? accountId,
    DateTime? date,
    String? billAttachmentPath,
    String? billAttachmentName,
  })?
  onSaveWithDate;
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
    this.onSaveWithDate,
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
  TimeOfDay? _selectedTime;
  bool _autoLocalTime = true;
  bool _saveAsTemplate = false;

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
        widget.initialCategory!.trim().isNotEmpty) {
      category = widget.initialCategory!;
    }
    CustomCategoryService.instance.load();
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

  String _accountTypeLabel(
    AppLocalizations localizations,
    FinanceAccount account,
  ) => switch (account.type.toLowerCase()) {
    'cash' => localizations.autopayCashMethod,
    'card' => localizations.autopayCardMethod,
    'upi' => 'UPI',
    'bank' => localizations.transactionBankType,
    _ => account.type,
  };

  String _accountChoiceLabel(
    AppLocalizations localizations,
    FinanceAccount account,
  ) => localizations.transactionAccountChoice(
    account.name,
    _accountTypeLabel(localizations, account),
    '₹',
    account.balance.toStringAsFixed(0),
  );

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
    final localizations = AppLocalizations.of(context);
    final amount = double.tryParse(amountController.text.trim());
    if (amount == null || !amount.isFinite || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).enterValidPositiveAmount),
        ),
      );
      return;
    }

    if (_mode == AddEntryMode.transfer) {
      if (_fromAccountId == null ||
          _toAccountId == null ||
          _fromAccountId == _toAccountId) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(localizations.transactionChooseDifferentAccounts),
          ),
        );
        return;
      }
      if (widget.onSaveTransfer == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context).transferHandlerUnavailable,
            ),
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context).transferSaveError(e.toString()),
            ),
          ),
        );
      }
      return;
    }

    final title = titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).enterDescriptionError),
        ),
      );
      return;
    }

    if (_mode == AddEntryMode.emergency) {
      final reason = reasonController.text.trim();
      if (reason.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context).enterEmergencyReasonError,
            ),
          ),
        );
        return;
      }
      if (widget.onSaveEmergency == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context).emergencyHandlerUnavailable,
            ),
          ),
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
          SnackBar(
            content: Text(
              AppLocalizations.of(context)
                  .emergencyPaymentSaveError(error.toString()),
            ),
          ),
        );
      }
      return;
    }

    final nowLocal = DateTime.now();
    final effectiveTime = _autoLocalTime
        ? TimeOfDay.fromDateTime(nowLocal)
        : (_selectedTime ?? TimeOfDay.fromDateTime(nowLocal));
    final txDateTime = DateTime(
      nowLocal.year,
      nowLocal.month,
      nowLocal.day,
      effectiveTime.hour,
      effectiveTime.minute,
    );

    setState(() => isSaving = true);
    try {
      if (widget.onSaveWithDate != null) {
        await widget.onSaveWithDate!(
          title: title,
          category: category,
          method: method,
          amount: amount,
          isIncome: _mode == AddEntryMode.income,
          accountId: _selectedAccountId,
          date: txDateTime,
          billAttachmentPath: _attachedBill?.path,
          billAttachmentName: _attachedBill?.name,
        );
      } else if (widget.onSaveWithBill != null) {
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
      if (_saveAsTemplate) {
        await TransactionTemplateService.instance.addTemplate(
          title: title,
          amount: amount,
          category: category,
          method: method,
          accountId: _selectedAccountId,
          isIncome: _mode == AddEntryMode.income,
        );
      }
      await _finishWithSuccessPulse();
    } catch (error) {
      if (!mounted) return;
      setState(() => isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context).transactionSaveError(error.toString()),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = AppLocalizations.of(context);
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
                Expanded(
                  child: Text(
                    localizations.transactionAddTitle,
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
                      label: Text(
                        localizations.transactionScanBill,
                        style: TextStyle(fontSize: 12.5),
                      ),
                    ),
                  ),
                IconButton(
                  tooltip: AppLocalizations.of(context)
                      .closeAddTransactionTooltip,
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
                        label: localizations.transactionExpenseMode,
                        icon: Icons.arrow_upward_rounded,
                        color: theme.colorScheme.error,
                      ),
                      (
                        mode: AddEntryMode.income,
                        label: localizations.transactionIncomeMode,
                        icon: Icons.arrow_downward_rounded,
                        color: const Color(0xFF159B70),
                      ),
                      if (widget.onSaveTransfer != null)
                        (
                          mode: AddEntryMode.transfer,
                          label: localizations.transactionTransferMode,
                          icon: Icons.sync_alt_rounded,
                          color: theme.colorScheme.primary,
                        ),
                      if (widget.onSaveEmergency != null)
                        (
                          mode: AddEntryMode.emergency,
                          label: localizations.transactionEmergencyMode,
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
                              localizations.transactionTransferDisclaimer,
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (!hasMultiAccounts)
                            Text(localizations.transactionTwoAccountsRequired)
                          else ...[
                            DropdownButtonFormField<String>(
                              initialValue: _fromAccountId,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: AppLocalizations.of(context)
                                    .fromAccountCard,
                                border: OutlineInputBorder(),
                              ),
                              items: widget.accounts
                                  .map(
                                    (a) => DropdownMenuItem(
                                      value: a.id,
                                      child: Text(
                                        _accountChoiceLabel(
                                          AppLocalizations.of(context),
                                          a,
                                        ),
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
                                tooltip: AppLocalizations.of(context)
                                    .swapAccountsTooltip,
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
                              decoration: InputDecoration(
                                labelText: AppLocalizations.of(context)
                                    .toAccountCard,
                                border: OutlineInputBorder(),
                              ),
                              items: widget.accounts
                                  .map(
                                    (a) => DropdownMenuItem(
                                      value: a.id,
                                      child: Text(
                                        _accountChoiceLabel(
                                          AppLocalizations.of(context),
                                          a,
                                        ),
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
                              decoration: InputDecoration(
                                labelText: AppLocalizations.of(context)
                                    .amountInrLabel,
                                prefixText: '₹ ',
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextField(
                              controller: noteController,
                              decoration: InputDecoration(
                                labelText: AppLocalizations.of(context)
                                    .noteOptionalLabel,
                                hintText: AppLocalizations.of(context)
                                    .transferNoteHint,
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
                            decoration: InputDecoration(
                              labelText: AppLocalizations.of(context)
                                  .descriptionLabel,
                              hintText: AppLocalizations.of(context)
                                  .txDescriptionHint,
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: amountController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: AppLocalizations.of(context)
                                  .amountInrLabel,
                              prefixText: '₹ ',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 14),
                          CategorySelectorPills(
                            selectedCategory: category,
                            isIncome: _mode == AddEntryMode.income,
                            onSelected: (value) =>
                                setState(() => category = value),
                          ),
                          const SizedBox(height: 14),
                          // Optional Transaction Time + Auto Local Timezone Time
                          Builder(
                            builder: (ctx) {
                              final now = DateTime.now();
                              final tz = now.timeZoneName;
                              final dispTime = _autoLocalTime
                                  ? TimeOfDay.fromDateTime(now).format(ctx)
                                  : (_selectedTime ??
                                            TimeOfDay.fromDateTime(now))
                                        .format(ctx);
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: theme
                                      .colorScheme
                                      .surfaceContainerHighest
                                      .withValues(alpha: 0.35),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.schedule_rounded,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Time: $dispTime ($tz)',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    TextButton(
                                      key: const ValueKey(
                                        'tx_pick_time_button',
                                      ),
                                      onPressed: () async {
                                        final picked = await showTimePicker(
                                          context: ctx,
                                          initialTime:
                                              _selectedTime ??
                                              TimeOfDay.fromDateTime(
                                                DateTime.now(),
                                              ),
                                        );
                                        if (picked != null) {
                                          setState(() {
                                            _selectedTime = picked;
                                            _autoLocalTime = false;
                                          });
                                        }
                                      },
                                      child: const Text('Set'),
                                    ),
                                    if (!_autoLocalTime)
                                      TextButton(
                                        onPressed: () => setState(
                                          () => _autoLocalTime = true,
                                        ),
                                        child: const Text('Auto'),
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 10),
                          if (_mode == AddEntryMode.expense ||
                              _mode == AddEntryMode.income)
                            CheckboxListTile(
                              key: const ValueKey('save_as_template_checkbox'),
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              value: _saveAsTemplate,
                              onChanged: (v) =>
                                  setState(() => _saveAsTemplate = v ?? false),
                              title: const Text(
                                'Save as quick one-tap template',
                                style: TextStyle(fontSize: 13),
                              ),
                              subtitle: const Text(
                                'Appears on Home screen for instant logging later.',
                                style: TextStyle(fontSize: 11.5),
                              ),
                            ),
                          const SizedBox(height: 10),
                          if (widget.accounts.isNotEmpty) ...[
                            DropdownButtonFormField<String>(
                              initialValue: _selectedAccountId,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: AppLocalizations.of(context)
                                    .accountCardLabel,
                                border: OutlineInputBorder(),
                              ),
                              items: widget.accounts
                                  .map(
                                    (a) => DropdownMenuItem(
                                      value: a.id,
                                      child: Text(
                                        _accountChoiceLabel(
                                          AppLocalizations.of(context),
                                          a,
                                        ),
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
                            decoration: InputDecoration(
                              labelText: AppLocalizations.of(context)
                                  .paymentChannelLabel,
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
                              decoration: InputDecoration(
                                labelText: AppLocalizations.of(context)
                                    .emergencyReasonRequired,
                                hintText: AppLocalizations.of(context)
                                    .emergencyReasonHint,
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
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    AppLocalizations.of(context)
                                        .removeBillTooltip,
                                  ),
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
                              ? AppLocalizations.of(context).transactionSaving
                              : switch (_mode) {
                                  AddEntryMode.transfer => AppLocalizations.of(
                                    context,
                                  ).transferConfirm,
                                  AddEntryMode.emergency => AppLocalizations.of(
                                    context,
                                  ).emergencySaveAction,
                                  _ => AppLocalizations.of(
                                    context,
                                  ).transactionSaveTransaction,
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

  String _accountChoiceLabel(
    AppLocalizations localizations,
    FinanceAccount account,
  ) {
    final type = switch (account.type.toLowerCase()) {
      'cash' => localizations.autopayCashMethod,
      'card' => localizations.autopayCardMethod,
      'upi' => 'UPI',
      'bank' => localizations.transactionBankType,
      _ => account.type,
    };
    return localizations.transactionAccountChoice(
      account.name,
      type,
      '₹',
      account.balance.toStringAsFixed(0),
    );
  }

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
        SnackBar(
          content: Text(AppLocalizations.of(context).emergencyValidation),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          widget.initialTransaction == null
              ? AppLocalizations.of(context).emergencyConfirmPayment
              : AppLocalizations.of(context).emergencyConfirmUpdate,
        ),
        content: Text(
          AppLocalizations.of(context).emergencyConfirmDetails(
            widget.initialTransaction == null
                ? AppLocalizations.of(context).save
                : AppLocalizations.of(context).emergencyUpdateAction,
            amount.toStringAsFixed(2),
            reason,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(AppLocalizations.of(context).reviewLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              widget.initialTransaction == null
                  ? AppLocalizations.of(context).emergencyConfirmAndSave
                  : AppLocalizations.of(context).emergencyConfirmAndUpdate,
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
        SnackBar(
          content: Text(
            AppLocalizations.of(context)
                .emergencyPaymentSaveError(error.toString()),
          ),
        ),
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
                        ? AppLocalizations.of(context).emergencyAddTitle
                        : AppLocalizations.of(context).emergencyEditTitle,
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
              AppLocalizations.of(context).emergencyDescription,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 18),
            TextField(
              controller: titleController,
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context).paymentDescriptionLabel,
                hintText: AppLocalizations.of(context).hospitalBillHint,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context).amountInrLabel,
                prefixText: '₹ ',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: category,
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context).categoryLabel,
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
                decoration: InputDecoration(
                  labelText: AppLocalizations.of(context).accountCardLabel,
                  border: OutlineInputBorder(),
                ),
                items: widget.accounts
                    .map(
                      (a) => DropdownMenuItem(
                        value: a.id,
                        child: Text(
                          _accountChoiceLabel(AppLocalizations.of(context), a),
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
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context).paymentMethodLabel,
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
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context).whyEmergencyRequired,
                hintText: AppLocalizations.of(context).enterBriefReasonHint,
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
                            ? AppLocalizations.of(context).emergencySavingStatus
                            : AppLocalizations.of(context)
                                  .emergencyUpdatingStatus)
                      : (widget.initialTransaction == null
                            ? AppLocalizations.of(context).emergencySaveAction
                            : AppLocalizations.of(context)
                                  .emergencyConfirmAndUpdate),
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
        SnackBar(
          content: Text(AppLocalizations.of(context).enterValidTransferAmount),
        ),
      );
      return;
    }
    if (_fromId == _toId) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context).selectDifferentAccountsError,
          ),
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
        SnackBar(
          content: Text(
            AppLocalizations.of(context).transferCompleteError(e.toString()),
          ),
        ),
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
                Expanded(
                  child: Text(
                    AppLocalizations.of(context).transferBetweenAccountsTitle,
                    style: const TextStyle(
                      fontSize: 21,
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
            const SizedBox(height: 4),
            Text(
              AppLocalizations.of(context).transferDescription,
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
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context).fromLabel,
                      border: OutlineInputBorder(),
                    ),
                    items: widget.accounts
                        .map(
                          (a) => DropdownMenuItem(
                            value: a.id,
                            child: Text(
                              AppLocalizations.of(context)
                                  .transactionAccountBalance(
                                    a.name,
                                    '₹',
                                    a.balance.toStringAsFixed(0),
                                  ),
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
                    tooltip: AppLocalizations.of(context).swapAccountsTooltip,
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
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context).toLabel,
                      border: OutlineInputBorder(),
                    ),
                    items: widget.accounts
                        .map(
                          (a) => DropdownMenuItem(
                            value: a.id,
                            child: Text(
                              AppLocalizations.of(context)
                                  .transactionAccountBalance(
                                    a.name,
                                    '₹',
                                    a.balance.toStringAsFixed(0),
                                  ),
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
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context).amountInrLabel,
                prefixText: '₹ ',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _noteController,
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context).noteOptionalLabel,
                hintText: AppLocalizations.of(context).transferNoteHintExample,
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
                label: Text(
                  _saving
                      ? AppLocalizations.of(context).transferInProgress
                      : AppLocalizations.of(context).transferConfirm,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
