import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/page_tutorial.dart';
import 'package:mymoney/models/safekeeping_entry.dart';
import 'package:mymoney/repositories/account_repository.dart';
import 'package:mymoney/repositories/safekeeping_repository.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';
import 'package:mymoney/services/member_link_service.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/utils/currency_formatter.dart';
import 'package:mymoney/widgets/app_animations.dart';
import 'package:mymoney/widgets/member_lookup_invite_field.dart';
import 'package:mymoney/widgets/page_tutorial_overlay.dart';
import 'package:mymoney/widgets/undo_delete_toast.dart';

class SafekeepingScreen extends StatefulWidget {
  final Color? accentColor;
  final bool embedded;
  final SafekeepingRepository? repository;
  final VoidCallback? onChanged;

  const SafekeepingScreen({
    super.key,
    this.accentColor,
    this.embedded = false,
    this.repository,
    this.onChanged,
  });

  @override
  State<SafekeepingScreen> createState() => _SafekeepingScreenState();
}

class _SafekeepingScreenState extends State<SafekeepingScreen> {
  late final SafekeepingRepository _repository;
  List<SafekeepingEntry> _entries = const [];
  List<FinanceAccount> _accounts = const [];
  SafekeepingTotals _totals = const SafekeepingTotals(given: 0, taken: 0);
  bool _loading = true;
  SafekeepingEntry? _pendingDeleteEntry;
  int _undoToken = 0;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? SafekeepingRepository();
    _load();
  }

  @override
  void dispose() {
    if (_pendingDeleteEntry != null) {
      unawaited(_commitPendingDelete(_pendingDeleteEntry!, reload: false));
    }
    super.dispose();
  }

  Future<void> _load() async {
    final values = await Future.wait([
      _repository.getEntries(),
      _repository.getOpenTotals(),
      AccountRepository().getAccounts().catchError(
        (_) => const <FinanceAccount>[],
      ),
    ]);
    if (!mounted) return;
    setState(() {
      _entries = values[0] as List<SafekeepingEntry>;
      _totals = values[1] as SafekeepingTotals;
      _accounts = values[2] as List<FinanceAccount>;
      _loading = false;
    });
  }

  Future<void> _addEntry() async {
    final entry = await showDialog<SafekeepingEntry>(
      context: context,
      builder: (_) => _SafekeepingEntryDialog(accounts: _accounts),
    );
    if (entry == null || !mounted) return;
    await _repository.addEntry(entry);
    if (entry.hasLinkedMember) {
      await MemberLinkService.instance.sendInviteRequest(
        sourceType: 'safekeeping',
        entryId: entry.id,
        targetName: entry.linkedMemberName ?? entry.counterparty,
        targetIdentifier: entry.linkedMemberIdentifier!,
        title: entry.direction == SafekeepingDirection.given
            ? 'Safekeeping Deposit Invite'
            : 'Safekeeping Received Invite',
        message:
            '${entry.counterparty} • ${CurrencyFormatter.format(entry.amount, decimals: 0)}. Accept to receive reminders & updates.',
      );
    }
    widget.onChanged?.call();
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          content: Text(AppLocalizations.of(context).safeKeepingSaved),
        ),
      );
  }

  Future<void> _editEntry(SafekeepingEntry existing) async {
    final updated = await showDialog<SafekeepingEntry>(
      context: context,
      builder: (_) => _SafekeepingEntryDialog(
        existing: existing,
        accounts: _accounts,
      ),
    );
    if (updated == null || !mounted) return;
    await _repository.updateEntry(updated);
    widget.onChanged?.call();
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          content: Text(AppLocalizations.of(context).safeKeepingUpdated),
        ),
      );
  }

  Future<void> _markReturned(SafekeepingEntry entry) async {
    await _repository.markReturned(entry.id, returned: !entry.isReturned);
    widget.onChanged?.call();
    await _load();
  }

  Future<void> _commitPendingDelete(
    SafekeepingEntry entry, {
    bool reload = true,
  }) async {
    try {
      await _repository.deleteEntry(entry.id);
      widget.onChanged?.call();
      if (reload && mounted) {
        await _load();
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 3),
            content: Text(error.toString()),
          ),
        );
    }
  }

  Future<void> _deleteEntry(SafekeepingEntry entry) async {
    final prev = _pendingDeleteEntry;
    if (prev != null && prev.id != entry.id) {
      await _commitPendingDelete(prev, reload: false);
    }
    if (!mounted) return;
    setState(() {
      _pendingDeleteEntry = entry;
      _undoToken++;
    });
  }

  void _undoPendingDelete() {
    if (_pendingDeleteEntry == null) return;
    setState(() => _pendingDeleteEntry = null);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final pending = _pendingDeleteEntry;
    final visibleEntries = pending == null
        ? _entries
        : _entries.where((e) => e.id != pending.id).toList();
    final displayedGiven =
        pending != null &&
            !pending.isReturned &&
            pending.direction == SafekeepingDirection.given
        ? math.max(0.0, _totals.given - pending.amount)
        : _totals.given;
    final displayedTaken =
        pending != null &&
            !pending.isReturned &&
            pending.direction == SafekeepingDirection.taken
        ? math.max(0.0, _totals.taken - pending.amount)
        : _totals.taken;

    final accent = widget.accentColor ?? theme.colorScheme.primary;
    final palette = ThemePalette(
      accent: accent,
      background: theme.scaffoldBackgroundColor,
      card: theme.colorScheme.surface,
      chart: theme.colorScheme.secondary,
    );

    final bodyStack = Stack(
      children: [
        LayoutBuilder(
          builder: (context, constraints) => Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  widget.embedded ? 0 : 20,
                  widget.embedded ? 4 : 16,
                  widget.embedded ? 0 : 20,
                  96,
                ),
                children: [
                  if (widget.embedded) ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.safeKeepingTitle,
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: accent,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.safeKeepingSubtitle,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        TutorialAnchor(
                          id: 'safekeeping.add',
                          child: ElevatedButton.icon(
                            onPressed: _addEntry,
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: Text(l10n.safeKeepingAddEntry),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: accent,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                  ] else ...[
                    TutorialAnchor(
                      id: 'safekeeping.info',
                      child: _InfoCard(
                        icon: Icons.lock_outline_rounded,
                        title: l10n.safeKeepingSubtitle,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  TutorialAnchor(
                    id: 'safekeeping.summary',
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _BalanceCard(
                          width: math.min(
                            420,
                            (constraints.maxWidth - (widget.embedded ? 16 : 52)) /
                                2,
                          ),
                          title: l10n.safeKeepingGivenOpenBalance,
                          amount: displayedGiven,
                          icon: Icons.call_made_rounded,
                          color: accent,
                        ),
                        _BalanceCard(
                          width: math.min(
                            420,
                            (constraints.maxWidth - (widget.embedded ? 16 : 52)) /
                                2,
                          ),
                          title: l10n.safeKeepingTakenOpenBalance,
                          amount: displayedTaken,
                          icon: Icons.call_received_rounded,
                          color: theme.colorScheme.tertiary,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  TutorialAnchor(
                    id: 'safekeeping.history',
                    child: Text(
                      l10n.safeKeepingHistoryTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_loading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(28),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (visibleEntries.isEmpty)
                    _EmptyState(
                      title: l10n.safeKeepingNoEntries,
                      icon: Icons.inventory_2_outlined,
                    )
                  else
                    for (final entry in _entries)
                      AnimatedDeletableItem(
                        isDeleted: pending?.id == entry.id,
                        child: _EntryCard(
                          entry: entry,
                          onEdit: () => _editEntry(entry),
                          onMarkReturned: () => _markReturned(entry),
                          onDelete: () => _deleteEntry(entry),
                        ),
                      ),
                ],
              ),
            ),
          ),
        ),
        if (!widget.embedded && pending == null)
          Positioned.fill(
            child: PageTutorialOverlay(
              pageKey: PageTutorials.safekeepingKey,
              palette: palette,
              onChanged: () => CloudSyncService.instance.notifyLocalChange(),
            ),
          ),
        if (pending != null)
          Positioned(
            left: 16,
            right: 16,
            bottom: widget.embedded ? 18 : 92,
            child: Center(
              child: UndoDeleteBanner(
                key: ValueKey('safekeeping_undo_$_undoToken'),
                duration: const Duration(seconds: 4),
                message: l10n.safeKeepingDeleted,
                accentColor: accent,
                onUndo: _undoPendingDelete,
                onTimeout: () {
                  final entry = _pendingDeleteEntry;
                  if (entry != null) {
                    setState(() => _pendingDeleteEntry = null);
                    unawaited(_commitPendingDelete(entry));
                  }
                },
              ),
            ),
          ),
      ],
    );

    final withShortcuts = CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyZ, meta: true):
            _undoPendingDelete,
        const SingleActivator(LogicalKeyboardKey.keyZ, control: true):
            _undoPendingDelete,
      },
      child: bodyStack,
    );

    if (widget.embedded) return withShortcuts;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyZ, meta: true):
            _undoPendingDelete,
        const SingleActivator(LogicalKeyboardKey.keyZ, control: true):
            _undoPendingDelete,
      },
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.safeKeepingTitle)),
        floatingActionButton: TutorialAnchor(
          id: 'safekeeping.add',
          child: FloatingActionButton.extended(
            onPressed: _addEntry,
            icon: const Icon(Icons.add_rounded),
            label: Text(l10n.safeKeepingAddEntry),
          ),
        ),
        body: SafeArea(child: bodyStack),
      ),
    );
  }
}

class _SafekeepingEntryDialog extends StatefulWidget {
  final SafekeepingEntry? existing;
  final List<FinanceAccount> accounts;

  const _SafekeepingEntryDialog({this.existing, this.accounts = const []});

  @override
  State<_SafekeepingEntryDialog> createState() =>
      _SafekeepingEntryDialogState();
}

class _SafekeepingEntryDialogState extends State<_SafekeepingEntryDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _personController;
  late final TextEditingController _amountController;
  late final TextEditingController _notesController;
  late final TextEditingController _memberNameController;
  late final TextEditingController _memberIdController;
  late SafekeepingDirection _direction;
  late DateTime _entryDate;
  String? _selectedAccountId;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _personController = TextEditingController(
      text: existing?.counterparty ?? '',
    );
    _amountController = TextEditingController(
      text: existing != null ? existing.amount.toStringAsFixed(2) : '',
    );
    _notesController = TextEditingController(text: existing?.notes ?? '');
    _memberNameController = TextEditingController(
      text: existing?.linkedMemberName ?? '',
    );
    _memberIdController = TextEditingController(
      text: existing?.linkedMemberIdentifier ?? '',
    );
    _direction = existing?.direction ?? SafekeepingDirection.given;
    _entryDate = existing?.date ?? DateTime.now();
    _selectedAccountId = existing?.accountId ??
        (widget.accounts.isNotEmpty ? widget.accounts.first.id : null);
  }

  @override
  void dispose() {
    _personController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    _memberNameController.dispose();
    _memberIdController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final amount = double.parse(_amountController.text.trim());
    final existing = widget.existing;
    Navigator.of(context).pop(
      existing != null
          ? existing.copyWith(
              counterparty: _personController.text.trim(),
              direction: _direction,
              amount: amount,
              date: _entryDate,
              notes: _notesController.text.trim().isEmpty
                  ? null
                  : _notesController.text.trim(),
              clearNotes: _notesController.text.trim().isEmpty,
              accountId: _selectedAccountId,
              linkedMemberName: _memberNameController.text.trim().isEmpty
                  ? null
                  : _memberNameController.text.trim(),
              linkedMemberIdentifier: _memberIdController.text.trim().isEmpty
                  ? null
                  : _memberIdController.text.trim(),
              linkedMemberStatus: _memberIdController.text.trim().isEmpty
                  ? 'none'
                  : (existing.linkedMemberIdentifier ==
                            _memberIdController.text.trim()
                        ? existing.linkedMemberStatus
                        : 'pending'),
            )
          : SafekeepingEntry(
              id: DateTime.now().microsecondsSinceEpoch.toString(),
              counterparty: _personController.text.trim(),
              direction: _direction,
              amount: amount,
              date: _entryDate,
              notes: _notesController.text.trim(),
              accountId: _selectedAccountId,
              linkedMemberName: _memberNameController.text.trim().isEmpty
                  ? null
                  : _memberNameController.text.trim(),
              linkedMemberIdentifier: _memberIdController.text.trim().isEmpty
                  ? null
                  : _memberIdController.text.trim(),
              linkedMemberStatus: _memberIdController.text.trim().isEmpty
                  ? 'none'
                  : 'pending',
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final parsedAmount =
        double.tryParse(_amountController.text.trim()) ?? 0.0;
    return AlertDialog(
      title: Text(
        widget.existing == null
            ? l10n.safeKeepingAddEntry
            : l10n.safeKeepingEditEntry,
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<SafekeepingDirection>(
                  initialValue: _direction,
                  decoration: InputDecoration(labelText: l10n.safeKeepingType),
                  items: [
                    DropdownMenuItem(
                      value: SafekeepingDirection.given,
                      child: Text(l10n.safeKeepingGiven),
                    ),
                    DropdownMenuItem(
                      value: SafekeepingDirection.taken,
                      child: Text(l10n.safeKeepingTaken),
                    ),
                  ],
                  onChanged: (value) => setState(
                    () => _direction = value ?? SafekeepingDirection.given,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _personController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: l10n.safeKeepingPerson,
                    border: const OutlineInputBorder(),
                  ),
                  validator: (value) => value?.trim().isNotEmpty == true
                      ? null
                      : l10n.safeKeepingNameRequired,
                ),
                if (widget.accounts.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: widget.accounts
                            .any((a) => a.id == _selectedAccountId)
                        ? _selectedAccountId
                        : widget.accounts.first.id,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: _direction == SafekeepingDirection.given
                          ? 'Deduct from Account'
                          : 'Credit to Account',
                      border: const OutlineInputBorder(),
                    ),
                    items: widget.accounts
                        .map(
                          (a) => DropdownMenuItem(
                            value: a.id,
                            child: Text(
                              '${a.displayName} (${a.type})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _selectedAccountId = v),
                  ),
                ],
                const SizedBox(height: 12),
                MemberLookupInviteField(
                  memberNameController: _memberNameController,
                  memberIdController: _memberIdController,
                  accentColor: theme.colorScheme.primary,
                  keyPrefix: 'safekeeping',
                  onChanged: () => setState(() {}),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: l10n.principalAmountInr,
                    prefixText: '₹ ',
                    border: const OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final amount = double.tryParse(value?.trim() ?? '');
                    return amount != null && amount.isFinite && amount > 0
                        ? null
                        : l10n.safeKeepingAmountInvalid;
                  },
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  icon: const Icon(Icons.event_outlined, size: 17),
                  label: Text(
                    '${l10n.dateLabel}: ${_entryDate.day.toString().padLeft(2, '0')}/${_entryDate.month.toString().padLeft(2, '0')}/${_entryDate.year}',
                  ),
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _entryDate,
                      firstDate: DateTime(2015),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null && mounted) {
                      setState(() => _entryDate = picked);
                    }
                  },
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: theme.colorScheme.primary.withValues(alpha: 0.18),
                    ),
                  ),
                  child: Wrap(
                    spacing: 14,
                    runSpacing: 6,
                    children: [
                      _MiniMetric(
                        label: l10n.principalAmountShort,
                        value: CurrencyFormatter.format(parsedAmount),
                      ),
                      _MiniMetric(
                        label: l10n.interestRateShort,
                        value: l10n.zeroPercentSafekeeping,
                      ),
                      _MiniMetric(
                        label: l10n.finalAmountShort,
                        value: CurrencyFormatter.format(parsedAmount),
                        highlight: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: l10n.safeKeepingNotes,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(l10n.safeKeepingSave)),
      ],
    );
  }
}

class _MiniMetric extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _MiniMetric({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: highlight ? FontWeight.w800 : FontWeight.w700,
            color: highlight ? theme.colorScheme.primary : null,
          ),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;

  const _InfoCard({
    required this.icon,
    required this.title,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(child: Text(title, style: const TextStyle(height: 1.4))),
        ],
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  final double width;
  final String title;
  final double amount;
  final IconData icon;
  final Color color;

  const _BalanceCard({
    required this.width,
    required this.title,
    required this.amount,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: LiquidGlassScope.of(context)
              ? Theme.of(context).colorScheme.surface.withValues(
                  alpha: Theme.of(context).brightness == Brightness.dark
                      ? 0.24
                      : 0.28,
                )
              : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withValues(alpha: 0.18)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.1),
              foregroundColor: color,
              child: Icon(icon),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 4),
                  Text(
                    '₹${amount.toStringAsFixed(2)}',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(color: color, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  final SafekeepingEntry entry;
  final VoidCallback onEdit;
  final VoidCallback onMarkReturned;
  final VoidCallback onDelete;

  const _EntryCard({
    required this.entry,
    required this.onEdit,
    required this.onMarkReturned,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final given = entry.direction == SafekeepingDirection.given;
    final color = given
        ? theme.colorScheme.primary
        : theme.colorScheme.tertiary;
    final direction = given ? l10n.safeKeepingGiven : l10n.safeKeepingTaken;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: color.withValues(alpha: 0.1),
                  foregroundColor: color,
                  child: Icon(
                    given
                        ? Icons.call_made_rounded
                        : Icons.call_received_rounded,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.counterparty,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '$direction · ${entry.date.day}/${entry.date.month}/${entry.date.year}',
                        style: theme.textTheme.bodySmall,
                      ),
                      if (entry.notes?.isNotEmpty == true)
                        Text(
                          entry.notes!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      if (entry.hasLinkedMember)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              Chip(
                                visualDensity: VisualDensity.compact,
                                avatar: Icon(
                                  Icons.link_rounded,
                                  size: 13,
                                  color: color,
                                ),
                                label: Text(
                                  '${entry.linkedMemberName ?? entry.linkedMemberIdentifier} • ${MemberLinkStatus.fromString(entry.linkedMemberStatus).label}',
                                  style: const TextStyle(fontSize: 10.5),
                                ),
                              ),
                              if (!entry.isReturned)
                                ActionChip(
                                  visualDensity: VisualDensity.compact,
                                  avatar: const Icon(
                                    Icons.notifications_active_outlined,
                                    size: 13,
                                  ),
                                  label: const Text(
                                    'Remind',
                                    style: TextStyle(fontSize: 10.5),
                                  ),
                                  onPressed: () async {
                                    await MemberLinkService.instance
                                        .sendMemberNotification(
                                          sourceType: 'safekeeping',
                                          entryId: entry.id,
                                          memberName:
                                              entry.linkedMemberName ??
                                              entry.counterparty,
                                          memberIdentifier:
                                              entry.linkedMemberIdentifier!,
                                          title: 'Safekeeping Reminder',
                                          message:
                                              'Reminder for ${CurrencyFormatter.format(entry.amount, decimals: 0)} safekeeping entry with ${entry.counterparty}.',
                                        );
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'In-app reminder queued for ${entry.linkedMemberName ?? entry.linkedMemberIdentifier}.',
                                        ),
                                      ),
                                    );
                                  },
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      CurrencyFormatter.format(entry.finalAmount, decimals: 2),
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      entry.isReturned
                          ? l10n.safeKeepingReturned
                          : l10n.safeKeepingOpen,
                      style: theme.textTheme.bodySmall?.copyWith(color: color),
                    ),
                  ],
                ),
                IconButton(
                  tooltip: l10n.safeKeepingEditEntry,
                  icon: const Icon(Icons.edit_outlined, size: 19),
                  onPressed: onEdit,
                ),
                PopupMenuButton<String>(
                  tooltip: l10n.safeKeepingActions,
                  onSelected: (action) {
                    if (action == 'edit') onEdit();
                    if (action == 'return') onMarkReturned();
                    if (action == 'delete') onDelete();
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'edit',
                      child: Text(l10n.safeKeepingEditEntry),
                    ),
                    PopupMenuItem(
                      value: 'return',
                      child: Text(
                        entry.isReturned
                            ? l10n.safeKeepingReopenEntry
                            : l10n.safeKeepingMarkReturned,
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(l10n.safeKeepingDelete),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Wrap(
                spacing: 16,
                runSpacing: 6,
                children: [
                  _MiniMetric(
                    label: l10n.principalAmountShort,
                    value: CurrencyFormatter.format(
                      entry.principalAmount,
                      decimals: 2,
                    ),
                  ),
                  _MiniMetric(
                    label: l10n.interestRateShort,
                    value: l10n.zeroPercentSafekeeping,
                  ),
                  _MiniMetric(
                    label: l10n.finalAmountShort,
                    value: CurrencyFormatter.format(
                      entry.finalAmount,
                      decimals: 2,
                    ),
                    highlight: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String title;
  final IconData icon;

  const _EmptyState({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36),
      child: Column(
        children: [
          Icon(icon, size: 38, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 10),
          Text(title, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
