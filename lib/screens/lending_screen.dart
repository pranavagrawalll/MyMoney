import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/lending_entry.dart';
import 'package:mymoney/models/page_tutorial.dart';
import 'package:mymoney/repositories/account_repository.dart';
import 'package:mymoney/repositories/lending_repository.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';
import 'package:mymoney/services/lending_alert_service.dart';
import 'package:mymoney/services/member_link_service.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/utils/currency_formatter.dart';
import 'package:mymoney/utils/time_unit.dart';
import 'package:mymoney/widgets/member_lookup_invite_field.dart';
import 'package:mymoney/widgets/page_tutorial_overlay.dart';

/// Dedicated Lending & Borrowing (IOU) & Loan Tracker screen.
/// Strictly separate from Total Balance (Cash + Card + UPI).
/// Ethical rule: Never displays personal loan ads or BNPL promotions.
class LendingScreen extends StatefulWidget {
  final Color accentColor;
  final bool embedded;
  final LendingRepository? repository;
  final VoidCallback? onChanged;
  const LendingScreen({
    super.key,
    this.accentColor = const Color(0xFF064635),
    this.embedded = false,
    this.repository,
    this.onChanged,
  });

  @override
  State<LendingScreen> createState() => _LendingScreenState();
}

class _LendingScreenState extends State<LendingScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final LendingRepository _repository =
      widget.repository ?? LendingRepository();

  List<LendingEntry> _entries = const [];
  List<LendingDueAlert> _dueAlerts = const [];
  List<FinanceAccount> _accounts = const [];
  bool _loading = true;
  String? _error;

  // Loan calculator state
  final TextEditingController _principalCtrl = TextEditingController(
    text: '500000',
  );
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
      final accounts = await AccountRepository().getAccounts().catchError(
        (_) => const <FinanceAccount>[],
      );
      final alerts = await LendingAlertService.instance.checkDueAlerts(
        triggerSystemNotifications: false,
        includePeriodicNoDueDate: true,
      );
      if (!mounted) return;
      setState(() {
        _entries = entries;
        _accounts = accounts;
        _dueAlerts = alerts;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = AppLocalizations.of(context).lendingLoadError;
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
    final l10n = AppLocalizations.of(context);
    final nameCtrl = TextEditingController(text: existing?.counterparty ?? '');
    final amountCtrl = TextEditingController(
      text: existing == null ? '' : existing.principalAmount.toStringAsFixed(2),
    );
    final rateCtrl = TextEditingController(
      text: existing == null ? '0' : existing.interestRate.toString(),
    );
    final reminderCtrl = TextEditingController(
      text: (existing?.reminderDaysBefore ?? 3).toString(),
    );
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    final memberNameCtrl = TextEditingController(
      text: existing?.linkedMemberName ?? '',
    );
    final memberIdCtrl = TextEditingController(
      text: existing?.linkedMemberIdentifier ?? '',
    );
    var direction = existing?.direction ?? LendingDirection.lent;
    var interestType = existing?.interestType ?? LendingInterestType.none;
    var startDate = existing?.startDate ?? DateTime.now();
    DateTime? dueDate = existing?.dueDate;
    String? selectedAccountId = existing?.accountId ??
        (_accounts.isNotEmpty ? _accounts.first.id : null);

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final previewPrincipal = double.tryParse(amountCtrl.text.trim()) ?? 0;
          final previewRate = interestType == LendingInterestType.none
              ? 0.0
              : (double.tryParse(rateCtrl.text.trim()) ?? 0);
          final previewEntry = LendingEntry(
            id: existing?.id ?? 'preview',
            counterparty: nameCtrl.text.trim(),
            direction: direction,
            principalAmount: previewPrincipal > 0 ? previewPrincipal : 0,
            interestRate: previewRate,
            interestType: interestType,
            startDate: startDate,
            dueDate: dueDate,
          );
          final previewFinal = previewEntry.totalPayable();
          return AlertDialog(
            title: Text(
              existing == null ? l10n.lendingAddEntryTitle : l10n.lendingEditEntryTitle,
            ),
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
                          label: Text(l10n.iLentLabel),
                          icon: const Icon(Icons.call_made_rounded, size: 16),
                        ),
                        ButtonSegment(
                          value: LendingDirection.borrowed,
                          label: Text(l10n.iBorrowedLabel),
                          icon: const Icon(
                            Icons.call_received_rounded,
                            size: 16,
                          ),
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
                        labelText: l10n.personCounterpartyLabel,
                        hintText: l10n.personNameHint,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    MemberLookupInviteField(
                      memberNameController: memberNameCtrl,
                      memberIdController: memberIdCtrl,
                      accentColor: widget.accentColor,
                      keyPrefix: 'lending',
                      onChanged: () => setModalState(() {}),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: amountCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) => setModalState(() {}),
                      decoration: InputDecoration(
                        labelText: l10n.principalAmountInr,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    if (_accounts.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _accounts.any((a) => a.id == selectedAccountId)
                            ? selectedAccountId
                            : _accounts.first.id,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: direction == LendingDirection.lent
                              ? 'Deduct from Account'
                              : 'Credit to Account',
                          border: const OutlineInputBorder(),
                        ),
                        items: _accounts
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
                        onChanged: (v) =>
                            setModalState(() => selectedAccountId = v),
                      ),
                    ],
                    const SizedBox(height: 12),
                    DropdownButtonFormField<LendingInterestType>(
                      initialValue: interestType,
                      decoration: InputDecoration(
                        labelText: l10n.interestTypeOptional,
                        border: const OutlineInputBorder(),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: LendingInterestType.none,
                          child: Text(l10n.noInterestLabel),
                        ),
                        DropdownMenuItem(
                          value: LendingInterestType.simple,
                          child: Text(l10n.simpleInterestLabel),
                        ),
                        DropdownMenuItem(
                          value: LendingInterestType.compound,
                          child: Text(l10n.compoundInterestAnnual),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          setModalState(() {
                            interestType = v;
                            if (v == LendingInterestType.none) {
                              rateCtrl.text = '0';
                            }
                          });
                        }
                      },
                    ),
                    if (interestType != LendingInterestType.none) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: rateCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setModalState(() {}),
                        decoration: InputDecoration(
                          labelText: l10n.annualInterestRateLabel,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: widget.accentColor.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: widget.accentColor.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Wrap(
                        spacing: 16,
                        runSpacing: 6,
                        children: [
                          _LendingMiniMetric(
                            label: l10n.principalAmountShort,
                            value: CurrencyFormatter.format(previewPrincipal),
                          ),
                          _LendingMiniMetric(
                            label: l10n.interestRateShort,
                            value:
                                interestType == LendingInterestType.none ||
                                        previewRate <= 0
                                    ? l10n.zeroPercentNoInterest
                                    : '${previewRate.toStringAsFixed(previewRate % 1 == 0 ? 0 : 2)}% p.a.',
                          ),
                          _LendingMiniMetric(
                            label: l10n.finalAmountShort,
                            value: CurrencyFormatter.format(previewFinal),
                            color: widget.accentColor,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.today_outlined, size: 18),
                            label: Text(
                              '${l10n.startDateLabel}: ${startDate.toIso8601String().split('T').first}',
                            ),
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: ctx,
                                initialDate: startDate,
                                firstDate: DateTime(2015),
                                lastDate: DateTime(2100),
                              );
                              if (picked != null) {
                                setModalState(() => startDate = picked);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.event_outlined, size: 18),
                            label: Text(
                              dueDate == null
                                  ? l10n.optionalDueDateLabel
                                  : '${l10n.dueDateShortLabel}: ${dueDate!.toIso8601String().split('T').first}',
                            ),
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: ctx,
                                initialDate:
                                    dueDate ??
                                    DateTime.now().add(
                                      const Duration(days: 30),
                                    ),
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
                            tooltip: l10n.clearDueDateTooltip,
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () =>
                                setModalState(() => dueDate = null),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.remindBeforeDueDateLabel,
                      style: Theme.of(ctx).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      children: [1, 3, 7].map((days) {
                        final active = int.tryParse(reminderCtrl.text) == days;
                        return ChoiceChip(
                          label: Text(l10n.lendingReminderDaysChip(days)),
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
                        labelText: l10n.customReminderDaysLabel,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: notesCtrl,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: l10n.notesOptionalLabel,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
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
                  final name = nameCtrl.text.trim();
                  final amt = double.tryParse(amountCtrl.text.trim());
                  final rate = interestType == LendingInterestType.none
                      ? 0.0
                      : (double.tryParse(rateCtrl.text.trim()) ?? 0.0);
                  if (name.isEmpty ||
                      amt == null ||
                      !amt.isFinite ||
                      amt <= 0 ||
                      !rate.isFinite ||
                      rate < 0) {
                    return;
                  }
                  Navigator.of(ctx).pop(true);
                },
                child: Text(l10n.save),
              ),
            ],
          );
        },
      ),
    );

    if (saved != true) return;
    final rawRate = double.tryParse(rateCtrl.text.trim()) ?? 0;
    final parsedRate = interestType == LendingInterestType.none ||
            !rawRate.isFinite ||
            rawRate < 0
        ? 0.0
        : rawRate;
    final entry = LendingEntry(
      id: existing?.id ?? 'lend_${DateTime.now().microsecondsSinceEpoch}',
      counterparty: nameCtrl.text.trim(),
      direction: direction,
      principalAmount: double.parse(amountCtrl.text.trim()),
      interestRate: parsedRate,
      interestType: interestType,
      startDate: startDate,
      dueDate: dueDate,
      reminderDaysBefore: (int.tryParse(reminderCtrl.text.trim()) ?? 3).clamp(
        0,
        90,
      ),
      lastAlertForDate: existing?.lastAlertForDate,
      notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
      accountId: selectedAccountId,
      linkedMemberName: memberNameCtrl.text.trim().isEmpty
          ? null
          : memberNameCtrl.text.trim(),
      linkedMemberIdentifier: memberIdCtrl.text.trim().isEmpty
          ? null
          : memberIdCtrl.text.trim(),
      linkedMemberStatus: memberIdCtrl.text.trim().isEmpty
          ? 'none'
          : (existing?.linkedMemberIdentifier == memberIdCtrl.text.trim()
                ? existing!.linkedMemberStatus
                : 'pending'),
      isSettled: existing?.isSettled ?? false,
      repayments: existing?.repayments ?? const [],
    );
    if (existing != null) {
      await _repository.updateEntry(entry);
    } else {
      await _repository.addEntry(entry);
    }
    if (entry.hasLinkedMember &&
        (existing == null ||
            existing.linkedMemberIdentifier != entry.linkedMemberIdentifier)) {
      await MemberLinkService.instance.sendInviteRequest(
        sourceType: 'lending',
        entryId: entry.id,
        targetName: entry.linkedMemberName ?? entry.counterparty,
        targetIdentifier: entry.linkedMemberIdentifier!,
        title: entry.direction == LendingDirection.lent
            ? 'New Lending Record Invite'
            : 'New Borrowing Record Invite',
        message:
            '${entry.counterparty} • ${CurrencyFormatter.format(entry.principalAmount, decimals: 0)}. Accept to receive reminders & updates.',
      );
    }
    widget.onChanged?.call();
    await _load();
  }

  Future<void> _showAddRepaymentDialog(LendingEntry entry) async {
    final rem = entry.remainingBalance();
    final amtCtrl = TextEditingController(text: rem.toStringAsFixed(0));
    final noteCtrl = TextEditingController();
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.lendingLogRepaymentTitle(entry.counterparty)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.lendingRemainingBalanceLabel(
                CurrencyFormatter.format(rem, decimals: 2),
              ),
              style: Theme.of(ctx).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: amtCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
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
              final amt = double.tryParse(amtCtrl.text.trim());
              if (amt == null || !amt.isFinite || amt <= 0) return;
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
    widget.onChanged?.call();
    await _load();
  }

  Future<void> _deleteEntry(LendingEntry entry) async {
    await _repository.deleteEntry(entry.id);
    widget.onChanged?.call();
    await _load();
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          persist: false,
          duration: const Duration(seconds: 4),
          behavior: SnackBarBehavior.floating,
          showCloseIcon: true,
          dismissDirection: DismissDirection.horizontal,
          content: Text(l10n.safeKeepingDeleted),
          action: SnackBarAction(
            label: l10n.safeKeepingUndo,
            onPressed: () async {
              await _repository.restoreEntry(entry.id);
              widget.onChanged?.call();
              await _load();
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final palette = ThemePalette(
      accent: widget.accentColor,
      background: theme.scaffoldBackgroundColor,
      card: theme.colorScheme.surface,
      chart: theme.colorScheme.secondary,
    );

    final tabBar = TutorialAnchor(
      id: 'lending.tabs',
      child: TabBar(
        controller: _tabController,
        indicatorColor: widget.accentColor,
        labelColor: widget.accentColor,
        tabs: [
          Tab(
            text: l10n.tabLentBorrowed,
            icon: const Icon(Icons.swap_horiz_rounded),
          ),
          Tab(
            text: l10n.tabLoanCalculator,
            icon: const Icon(Icons.calculate_outlined),
          ),
        ],
      ),
    );

    final noticeBanner = Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: widget.embedded ? 12 : 16,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: widget.accentColor.withValues(alpha: 0.08),
        borderRadius: widget.embedded ? BorderRadius.circular(12) : null,
      ),
      child: Row(
        children: [
          Icon(
            Icons.shield_outlined,
            size: 16,
            color: widget.accentColor,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              l10n.noAdsLoanNotice,
              style: theme.textTheme.labelSmall?.copyWith(
                color: widget.accentColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    final tabViews = TabBarView(
      controller: _tabController,
      children: [_buildLedgerTab(theme), _buildCalculatorTab(theme)],
    );

    if (widget.embedded) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.lendingTitle,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: widget.accentColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.noAdsLoanNotice,
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                TutorialAnchor(
                  id: 'lending.add',
                  child: ElevatedButton.icon(
                    onPressed: () => _showAddEntryDialog(),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(l10n.newIouLabel),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: widget.accentColor,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          tabBar,
          const SizedBox(height: 6),
          Expanded(child: tabViews),
        ],
      );
    }

    return Scaffold(
      floatingActionButton: TutorialAnchor(
        id: 'lending.add',
        child: FloatingActionButton.extended(
          backgroundColor: widget.accentColor,
          foregroundColor: Colors.white,
          onPressed: () => _showAddEntryDialog(),
          icon: const Icon(Icons.add_rounded),
          label: Text(l10n.newIouLabel),
        ),
      ),
      body: Stack(
        children: [
          NestedScrollView(
            headerSliverBuilder: (context, _) => [
              SliverAppBar(
                title: Text(l10n.lendingTitle),
                floating: true,
                snap: true,
                pinned: false,
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(72),
                  child: tabBar,
                ),
              ),
              SliverToBoxAdapter(child: noticeBanner),
            ],
            body: tabViews,
          ),
          Positioned.fill(
            child: PageTutorialOverlay(
              pageKey: PageTutorials.lendingKey,
              palette: palette,
              onChanged: () => CloudSyncService.instance.notifyLocalChange(),
            ),
          ),
        ],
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
              const Icon(
                Icons.error_outline,
                size: 36,
                color: Colors.redAccent,
              ),
              const SizedBox(height: 8),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _load,
                child: Text(AppLocalizations.of(context).retry),
              ),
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
        padding: EdgeInsets.fromLTRB(
          widget.embedded ? 0 : 16,
          widget.embedded ? 8 : 12,
          widget.embedded ? 0 : 16,
          96,
        ),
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
                        '${alert.entry.counterparty}: ${alert.isOverdue
                            ? "${-alert.daysRemaining}d overdue"
                            : alert.daysRemaining == 0
                            ? "Due today"
                            : "Due in ${alert.daysRemaining}d"} • ${CurrencyFormatter.format(alert.entry.remainingBalance())} remaining',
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
          TutorialAnchor(
            id: 'lending.summary',
            child: Row(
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
          ),
          const SizedBox(height: 16),
          TutorialAnchor(
            id: 'lending.entries',
            child: _entries.isEmpty
                ? Container(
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
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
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
                : Column(
                    children: [
                      for (final entry in _entries)
                        _buildEntryCard(theme, entry),
                    ],
                  ),
          ),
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
    final l10n = AppLocalizations.of(context);
    final isLent = entry.direction == LendingDirection.lent;
    final color = entry.isSettled
        ? theme.colorScheme.onSurfaceVariant
        : (isLent ? const Color(0xFF064635) : Colors.deepOrange.shade700);
    final total = entry.totalPayable();
    final rem = entry.remainingBalance();
    final progress = entry.repaymentProgress();
    final interest = entry.calculateInterest();
    final hasInterest =
        entry.interestType != LendingInterestType.none &&
        entry.interestRate > 0;
    final rateLabel = !hasInterest
        ? l10n.zeroPercentNoInterest
        : '${entry.interestRate.toStringAsFixed(entry.interestRate % 1 == 0 ? 0 : 2)}% (${entry.interestType == LendingInterestType.compound ? l10n.compoundShort : l10n.simpleShort})';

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
                    isLent
                        ? Icons.call_made_rounded
                        : Icons.call_received_rounded,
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
                        '${isLent ? l10n.lentShort : l10n.borrowedShort}'
                        '${entry.dueDate != null ? ' • ${l10n.dueDateShortLabel} ${entry.dueDate!.toIso8601String().split('T').first}' : ''}'
                        '${interest > 0 ? ' • +${CurrencyFormatter.format(interest)}' : ''}',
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
                          ? l10n.settledLabel
                          : '${l10n.finalAmountShort}: ${CurrencyFormatter.format(total, decimals: 0)}',
                      style: theme.textTheme.labelSmall,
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
                  _LendingMiniMetric(
                    label: l10n.principalAmountShort,
                    value: CurrencyFormatter.format(
                      entry.principalAmount,
                      decimals: 2,
                    ),
                  ),
                  _LendingMiniMetric(
                    label: l10n.interestRateShort,
                    value: rateLabel,
                  ),
                  _LendingMiniMetric(
                    label: l10n.finalAmountShort,
                    value: CurrencyFormatter.format(total, decimals: 2),
                    color: color,
                  ),
                ],
              ),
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
            if (entry.hasLinkedMember)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Chip(
                      visualDensity: VisualDensity.compact,
                      avatar: Icon(
                        Icons.link_rounded,
                        size: 14,
                        color: color,
                      ),
                      label: Text(
                        '${entry.linkedMemberName ?? entry.linkedMemberIdentifier} • ${MemberLinkStatus.fromString(entry.linkedMemberStatus).label}',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                    if (!entry.isSettled)
                      ActionChip(
                        visualDensity: VisualDensity.compact,
                        avatar: const Icon(
                          Icons.notifications_active_outlined,
                          size: 14,
                        ),
                        label: const Text(
                          'Remind Member',
                          style: TextStyle(fontSize: 11),
                        ),
                        onPressed: () async {
                          await MemberLinkService.instance
                              .sendMemberNotification(
                                sourceType: 'lending',
                                entryId: entry.id,
                                memberName:
                                    entry.linkedMemberName ??
                                    entry.counterparty,
                                memberIdentifier: entry.linkedMemberIdentifier!,
                                title: 'Lending Reminder',
                                message:
                                    'Reminder for ${CurrencyFormatter.format(rem, decimals: 0)} remaining with ${entry.counterparty}.',
                              );
                          if (!mounted) return;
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
            Wrap(
              spacing: 4,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '${(progress * 100).toStringAsFixed(0)}% • ${l10n.lendingRemindBeforeDays(entry.reminderDaysBefore)}',
                  style: theme.textTheme.labelSmall,
                ),
                const SizedBox(width: 8),
                if (!entry.isSettled) ...[
                  TextButton.icon(
                    onPressed: () => _showAddRepaymentDialog(entry),
                    icon: const Icon(Icons.payments_outlined, size: 16),
                    label: Text(l10n.repayLabel),
                  ),
                  FilledButton.tonalIcon(
                    key: ValueKey('lending_settle_${entry.id}'),
                    onPressed: () async {
                      await _repository.settleEntry(
                        entry.id,
                        accountId: entry.accountId,
                      );
                      widget.onChanged?.call();
                      await _load();
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            entry.direction == LendingDirection.lent
                                ? 'Marked received & settled (mil gaya)!'
                                : 'Marked repaid & returned (lautaa diya)!',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.check_circle_rounded, size: 16),
                    label: Text(
                      entry.direction == LendingDirection.lent
                          ? 'Received (Mil gaya)'
                          : 'Repaid (Lautaa diya)',
                    ),
                  ),
                ],
                IconButton(
                  tooltip: l10n.lendingEditEntryTitle,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  onPressed: () => _showAddEntryDialog(existing: entry),
                ),
                IconButton(
                  tooltip: entry.isSettled
                      ? l10n.reopenLabel
                      : l10n.markSettledLabel,
                  icon: Icon(
                    entry.isSettled
                        ? Icons.restart_alt_rounded
                        : Icons.check_circle_outline_rounded,
                    size: 18,
                  ),
                  onPressed: () async {
                    await _repository.markSettled(
                      entry.id,
                      settled: !entry.isSettled,
                    );
                    widget.onChanged?.call();
                    await _load();
                  },
                ),
                IconButton(
                  tooltip: l10n.deleteEntryTooltip,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  onPressed: () => _deleteEntry(entry),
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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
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
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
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
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            clipBehavior: Clip.antiAlias,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: [
                  DataColumn(label: Text(_tenureUnit.shortLabel)),
                  DataColumn(
                    label: Text(AppLocalizations.of(context).paymentCol),
                  ),
                  DataColumn(
                    label: Text(AppLocalizations.of(context).principalCol),
                  ),
                  DataColumn(
                    label: Text(AppLocalizations.of(context).interestCol),
                  ),
                  DataColumn(
                    label: Text(AppLocalizations.of(context).balanceCol),
                  ),
                ],
                rows: res.schedule.take(120).map((row) {
                  return DataRow(
                    cells: [
                      DataCell(Text('${row.month}')),
                      DataCell(Text(CurrencyFormatter.format(row.emi))),
                      DataCell(
                        Text(CurrencyFormatter.format(row.principalPaid)),
                      ),
                      DataCell(
                        Text(CurrencyFormatter.format(row.interestPaid)),
                      ),
                      DataCell(
                        Text(CurrencyFormatter.format(row.remainingBalance)),
                      ),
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

class _LendingMiniMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;

  const _LendingMiniMetric({
    required this.label,
    required this.value,
    this.color,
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
            fontWeight: color != null ? FontWeight.w800 : FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}
