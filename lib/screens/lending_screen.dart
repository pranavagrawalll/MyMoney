import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/lending_entry.dart';
import 'package:mymoney/repositories/lending_repository.dart';
import 'package:mymoney/services/lending_alert_service.dart';
import 'package:mymoney/utils/currency_formatter.dart';
import 'package:mymoney/utils/time_unit.dart';

/// Dedicated Lending & Borrowing (IOU) & Loan Tracker screen.
/// Strictly separate from Total Balance (Cash + Card + UPI).
/// Ethical rule: Never displays personal loan ads or BNPL promotions.
class LendingScreen extends StatefulWidget {
  final Color accentColor;
  const LendingScreen({super.key, this.accentColor = const Color(0xFF064635)});

  @override
  State<LendingScreen> createState() => _LendingScreenState();
}

class _LendingScreenState extends State<LendingScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final LendingRepository _repository = LendingRepository();

  List<LendingEntry> _entries = const [];
  List<LendingDueAlert> _dueAlerts = const [];
  bool _loading = true;
  String? _error;

  // Loan calculator state
  final TextEditingController _principalCtrl =
      TextEditingController(text: '500000');
  final TextEditingController _rateCtrl = TextEditingController(text: '9.5');
  final TextEditingController _tenureCtrl = TextEditingController(text: '36');
  TimeUnit _tenureUnit = TimeUnit.months;
  LoanAmortizationResult? _calcResult;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _recalculateLoan();
    unawaited(_load());
  }

  @override
  void dispose() {
    _tabController.dispose();
    _principalCtrl.dispose();
    _rateCtrl.dispose();
    _tenureCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final entries = await _repository.getEntries();
      final alerts = await LendingAlertService.instance.checkDueAlerts(
        triggerSystemNotifications: false,
      );
      if (!mounted) return;
      setState(() {
        _entries = entries;
        _dueAlerts = alerts;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load lending records: $e';
        _loading = false;
      });
    }
  }

  void _recalculateLoan() {
    final p = double.tryParse(_principalCtrl.text.trim()) ?? 0;
    final r = double.tryParse(_rateCtrl.text.trim()) ?? 0;
    final n = int.tryParse(_tenureCtrl.text.trim()) ?? 0;
    setState(() {
      _calcResult = LoanAmortizationResult.calculateForUnit(
        principal: p,
        annualRatePercent: r,
        tenure: n.clamp(0, 3650),
        unit: _tenureUnit,
      );
    });
  }

  Future<void> _showAddEntryDialog({LendingEntry? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.counterparty ?? '');
    final amountCtrl = TextEditingController(
      text: existing == null ? '' : existing.principalAmount.toStringAsFixed(0),
    );
    final rateCtrl = TextEditingController(
      text: existing == null ? '0' : existing.interestRate.toString(),
    );
    final reminderCtrl = TextEditingController(
      text: (existing?.reminderDaysBefore ?? 3).toString(),
    );
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    var direction = existing?.direction ?? LendingDirection.lent;
    var interestType = existing?.interestType ?? LendingInterestType.none;
    DateTime? dueDate = existing?.dueDate;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(existing == null ? 'Add Lending / Borrowing' : 'Edit Entry'),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SegmentedButton<LendingDirection>(
                    segments: [
                      ButtonSegment(
                        value: LendingDirection.lent,
                        label: Text(AppLocalizations.of(context).iLentLabel),
                        icon: Icon(Icons.call_made_rounded, size: 16),
                      ),
                      ButtonSegment(
                        value: LendingDirection.borrowed,
                        label: Text(AppLocalizations.of(context).iBorrowedLabel),
                        icon: Icon(Icons.call_received_rounded, size: 16),
                      ),
                    ],
                    selected: {direction},
                    onSelectionChanged: (s) =>
                        setModalState(() => direction = s.first),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameCtrl,
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context).personCounterpartyLabel,
                      hintText: AppLocalizations.of(context).personNameHint,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: amountCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context).principalAmountInr,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<LendingInterestType>(
                    initialValue: interestType,
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context).interestTypeOptional,
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: LendingInterestType.none,
                        child: Text(AppLocalizations.of(context).noInterestLabel),
                      ),
                      DropdownMenuItem(
                        value: LendingInterestType.simple,
                        child: Text(AppLocalizations.of(context).simpleInterestLabel),
                      ),
                      DropdownMenuItem(
                        value: LendingInterestType.compound,
                        child: Text(AppLocalizations.of(context).compoundInterestAnnual),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        setModalState(() => interestType = v);
                      }
                    },
                  ),
                  if (interestType != LendingInterestType.none) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: rateCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: AppLocalizations.of(context).annualInterestRateLabel,
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.event_outlined, size: 18),
                          label: Text(
                            dueDate == null
                                ? 'Optional Due Date'
                                : 'Due: ${dueDate!.toIso8601String().split('T').first}',
                          ),
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate:
                                  dueDate ?? DateTime.now().add(const Duration(days: 30)),
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2100),
                            );
                            if (picked != null) {
                              setModalState(() => dueDate = picked);
                            }
                          },
                        ),
                      ),
                      if (dueDate != null)
                        IconButton(
                          tooltip: AppLocalizations.of(context).clearDueDateTooltip,
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () => setModalState(() => dueDate = null),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text('Remind me before due date:', style: Theme.of(ctx).textTheme.bodySmall),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    children: [1, 3, 7].map((days) {
                      final active = int.tryParse(reminderCtrl.text) == days;
                      return ChoiceChip(
                        label: Text('$days day${days == 1 ? '' : 's'}'),
                        selected: active,
                        onSelected: (_) => setModalState(
                          () => reminderCtrl.text = days.toString(),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: reminderCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context).customReminderDaysLabel,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notesCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context).notesOptionalLabel,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(AppLocalizations.of(context).cancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: widget.accentColor),
              onPressed: () {
                final name = nameCtrl.text.trim();
                final amt = double.tryParse(amountCtrl.text.trim()) ?? 0;
                if (name.isEmpty || amt <= 0) return;
                Navigator.of(ctx).pop(true);
              },
              child: Text(AppLocalizations.of(context).save),
            ),
          ],
        ),
      ),
    );

    if (saved != true) return;
    final entry = LendingEntry(
      id: existing?.id ?? 'lend_${DateTime.now().microsecondsSinceEpoch}',
      counterparty: nameCtrl.text.trim(),
      direction: direction,
      principalAmount: double.parse(amountCtrl.text.trim()),
      interestRate: double.tryParse(rateCtrl.text.trim()) ?? 0,
      interestType: interestType,
      startDate: existing?.startDate ?? DateTime.now(),
      dueDate: dueDate,
      reminderDaysBefore:
          (int.tryParse(reminderCtrl.text.trim()) ?? 3).clamp(0, 90),
      notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
      isSettled: existing?.isSettled ?? false,
      repayments: existing?.repayments ?? const [],
    );
    await _repository.addEntry(entry);
    await _load();
  }

  Future<void> _showAddRepaymentDialog(LendingEntry entry) async {
    final rem = entry.remainingBalance();
    final amtCtrl = TextEditingController(text: rem.toStringAsFixed(0));
    final noteCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Log Repayment • ${entry.counterparty}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Remaining balance: ${CurrencyFormatter.format(rem, decimals: 2)}',
              style: Theme.of(ctx).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: amtCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context).repaymentAmountInr,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteCtrl,
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context).noteOptionalLabel,
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(AppLocalizations.of(context).cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: widget.accentColor),
            onPressed: () {
              final amt = double.tryParse(amtCtrl.text.trim()) ?? 0;
              if (amt <= 0) return;
              Navigator.of(ctx).pop(true);
            },
            child: Text(AppLocalizations.of(context).recordLabel),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final amt = double.parse(amtCtrl.text.trim());
    await _repository.addRepayment(
      LendingRepayment(
        id: 'rep_${DateTime.now().microsecondsSinceEpoch}',
        lendingId: entry.id,
        amount: amt,
        repaymentDate: DateTime.now(),
        notes: noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim(),
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: widget.accentColor,
        foregroundColor: Colors.white,
        onPressed: () => _showAddEntryDialog(),
        icon: const Icon(Icons.add_rounded),
        label: Text(AppLocalizations.of(context).newIouLabel),
      ),
      body: NestedScrollView(
        headerSliverBuilder: (context, _) => [
          SliverAppBar(
            title: Text(AppLocalizations.of(context).lendingTitle),
            floating: true,
            snap: true,
            pinned: false,
            bottom: TabBar(
              controller: _tabController,
              indicatorColor: widget.accentColor,
              labelColor: widget.accentColor,
              tabs: [
                Tab(
                  text: AppLocalizations.of(context).tabLentBorrowed,
                  icon: const Icon(Icons.swap_horiz_rounded),
                ),
                Tab(
                  text: AppLocalizations.of(context).tabLoanCalculator,
                  icon: const Icon(Icons.calculate_outlined),
                ),
              ],
            ),
          ),
          SliverToBoxAdapter(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: widget.accentColor.withValues(alpha: 0.08),
              child: Row(
                children: [
                  Icon(Icons.shield_outlined, size: 16, color: widget.accentColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      AppLocalizations.of(context).noAdsLoanNotice,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: widget.accentColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildLedgerTab(theme),
            _buildCalculatorTab(theme),
          ],
        ),
      ),
    );
  }

  Widget _buildLedgerTab(ThemeData theme) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 36, color: Colors.redAccent),
              const SizedBox(height: 8),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: _load, child: Text(AppLocalizations.of(context).retry)),
            ],
          ),
        ),
      );
    }

    final totalLent = _entries
        .where((e) => !e.isSettled && e.direction == LendingDirection.lent)
        .fold<double>(0, (s, e) => s + e.remainingBalance());
    final totalBorrowed = _entries
        .where((e) => !e.isSettled && e.direction == LendingDirection.borrowed)
        .fold<double>(0, (s, e) => s + e.remainingBalance());

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          if (_dueAlerts.isNotEmpty) ...[
            for (final alert in _dueAlerts)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: (alert.isOverdue ? Colors.red : Colors.amber)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: (alert.isOverdue ? Colors.red : Colors.amber)
                        .withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      alert.isOverdue
                          ? Icons.warning_amber_rounded
                          : Icons.notifications_active_outlined,
                      color: alert.isOverdue
                          ? Colors.red.shade700
                          : Colors.amber.shade900,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${alert.entry.counterparty}: ${alert.isOverdue ? "${-alert.daysRemaining}d overdue" : alert.daysRemaining == 0 ? "Due today" : "Due in ${alert.daysRemaining}d"} • ${CurrencyFormatter.format(alert.entry.remainingBalance())} remaining',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 6),
          ],
          Row(
            children: [
              Expanded(
                child: _summaryCard(
                  theme,
                  label: 'To Receive (Lent)',
                  amount: totalLent,
                  color: const Color(0xFF064635),
                  icon: Icons.call_made_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _summaryCard(
                  theme,
                  label: 'To Pay (Borrowed)',
                  amount: totalBorrowed,
                  color: Colors.deepOrange.shade700,
                  icon: Icons.call_received_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_entries.isEmpty)
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: theme.colorScheme.outline.withValues(alpha: 0.25),
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.handshake_outlined,
                    size: 42,
                    color: widget.accentColor.withValues(alpha: 0.7),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'No Lent or Borrowed entries yet',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Track money given or taken from friends/family with optional interest, partial repayments, and custom reminders.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            )
          else
            for (final entry in _entries) _buildEntryCard(theme, entry),
        ],
      ),
    );
  }

  Widget _summaryCard(
    ThemeData theme, {
    required String label,
    required double amount,
    required Color color,
    required IconData icon,
  }) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: color.withValues(alpha: 0.22)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          CurrencyFormatter.format(amount, decimals: 0),
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    ),
  );

  Widget _buildEntryCard(ThemeData theme, LendingEntry entry) {
    final isLent = entry.direction == LendingDirection.lent;
    final color = entry.isSettled
        ? theme.colorScheme.onSurfaceVariant
        : (isLent ? const Color(0xFF064635) : Colors.deepOrange.shade700);
    final total = entry.totalPayable();
    final rem = entry.remainingBalance();
    final progress = entry.repaymentProgress();
    final interest = entry.calculateInterest();

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: color.withValues(alpha: 0.12),
                  child: Icon(
                    isLent ? Icons.call_made_rounded : Icons.call_received_rounded,
                    color: color,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.counterparty,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        '${isLent ? 'Lent' : 'Borrowed'}'
                        '${entry.dueDate != null ? ' • Due ${entry.dueDate!.toIso8601String().split('T').first}' : ''}'
                        '${interest > 0 ? ' • +${CurrencyFormatter.format(interest)} int.' : ''}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      CurrencyFormatter.format(rem, decimals: 0),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: color,
                      ),
                    ),
                    Text(
                      entry.isSettled
                          ? 'Settled'
                          : 'of ${CurrencyFormatter.format(total, decimals: 0)}',
                      style: theme.textTheme.labelSmall,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: entry.isSettled ? 1.0 : progress,
                minHeight: 7,
                backgroundColor: color.withValues(alpha: 0.12),
                color: color,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  '${(progress * 100).toStringAsFixed(0)}% repaid • Remind ${entry.reminderDaysBefore}d before',
                  style: theme.textTheme.labelSmall,
                ),
                const Spacer(),
                if (!entry.isSettled)
                  TextButton.icon(
                    onPressed: () => _showAddRepaymentDialog(entry),
                    icon: const Icon(Icons.payments_outlined, size: 16),
                    label: Text(AppLocalizations.of(context).repayLabel),
                  ),
                IconButton(
                  tooltip: AppLocalizations.of(context).deleteEntryTooltip,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  onPressed: () async {
                    await _repository.deleteEntry(entry.id);
                    await _load();
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCalculatorTab(ThemeData theme) {
    final res = _calcResult;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Local Loan Amortization Calculator',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: widget.accentColor,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _principalCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(context).loanPrincipalInr,
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => _recalculateLoan(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _rateCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(context).annualRatePercent,
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => _recalculateLoan(),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: _tenureCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Tenure (${_tenureUnit.label})',
                          border: const OutlineInputBorder(),
                        ),
                        onChanged: (_) => _recalculateLoan(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: TimeUnitDropdown(
                        value: _tenureUnit,
                        labelText: AppLocalizations.of(context).unitLabel,
                        onChanged: (next) {
                          if (next == _tenureUnit) return;
                          final current =
                              double.tryParse(_tenureCtrl.text.trim()) ?? 0;
                          if (current > 0) {
                            final converted = _tenureUnit
                                .convert(current, target: next)
                                .round()
                                .clamp(1, 3650);
                            _tenureCtrl.text = converted.toString();
                          }
                          _tenureUnit = next;
                          _recalculateLoan();
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (res != null && res.emi > 0) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _summaryCard(
                  theme,
                  label: switch (_tenureUnit) {
                    TimeUnit.days => 'Daily Payment',
                    TimeUnit.weeks => 'Weekly Payment',
                    TimeUnit.months => 'Monthly EMI',
                    TimeUnit.years => 'Yearly Payment',
                  },
                  amount: res.emi,
                  color: widget.accentColor,
                  icon: Icons.event_repeat_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _summaryCard(
                  theme,
                  label: 'Total Interest',
                  amount: res.totalInterest,
                  color: Colors.deepOrange.shade700,
                  icon: Icons.percent_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            '${_tenureUnit.singularLabel}-by-${_tenureUnit.singularLabel} Schedule (${res.schedule.length} ${_tenureUnit.label.toLowerCase()})',
            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            clipBehavior: Clip.antiAlias,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: [
                  DataColumn(label: Text(_tenureUnit.shortLabel)),
                  DataColumn(label: Text(AppLocalizations.of(context).paymentCol)),
                  DataColumn(label: Text(AppLocalizations.of(context).principalCol)),
                  DataColumn(label: Text(AppLocalizations.of(context).interestCol)),
                  DataColumn(label: Text(AppLocalizations.of(context).balanceCol)),
                ],
                rows: res.schedule.take(120).map((row) {
                  return DataRow(
                    cells: [
                      DataCell(Text('${row.month}')),
                      DataCell(Text(CurrencyFormatter.format(row.emi))),
                      DataCell(Text(CurrencyFormatter.format(row.principalPaid))),
                      DataCell(Text(CurrencyFormatter.format(row.interestPaid))),
                      DataCell(Text(CurrencyFormatter.format(row.remainingBalance))),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
