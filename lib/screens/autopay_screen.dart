import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/autopay_mandate.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/page_tutorial.dart';
import 'package:mymoney/repositories/autopay_repository.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/app_animations.dart';
import 'package:mymoney/widgets/from_transactions_picker.dart';
import 'package:mymoney/widgets/page_tutorial_overlay.dart';
import 'package:mymoney/widgets/undo_delete_toast.dart';

class AutopayScreen extends StatefulWidget {
  final ThemePalette? palette;
  final String currency;
  final bool embedded;
  final List<FinanceAccount> accounts;
  final AutopayRepository? repository;
  final Future<void> Function({
    required String title,
    required double amount,
    required String accountId,
    required String method,
    required DateTime date,
  })?
  onRecordDebitInLedger;

  const AutopayScreen({
    super.key,
    this.palette,
    this.currency = '₹',
    this.embedded = false,
    this.accounts = const [],
    this.repository,
    this.onRecordDebitInLedger,
  });

  @override
  State<AutopayScreen> createState() => _AutopayScreenState();
}

class _AutopayScreenState extends State<AutopayScreen> {
  late final AutopayRepository _repo;
  List<AutopayMandate> _mandates = [];
  bool _loading = true;
  String? _error;
  AutopayMandate? _pendingDelete;
  int _undoToken = 0;

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? AutopayRepository();
    _loadData();
  }

  @override
  void dispose() {
    if (_pendingDelete != null) {
      unawaited(_commitPendingDelete(_pendingDelete!, reload: false));
    }
    super.dispose();
  }

  ThemePalette _effectivePalette(BuildContext context) {
    if (widget.palette != null) return widget.palette!;
    final scheme = Theme.of(context).colorScheme;
    return ThemePalette(
      accent: scheme.primary,
      background: Theme.of(context).scaffoldBackgroundColor,
      card: scheme.surfaceContainerLow,
      chart: scheme.secondary,
    );
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await _repo.getMandates();
      if (!mounted) return;
      setState(() {
        _mandates = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = AppLocalizations.of(context).autopayLoadError(e.toString());
        _loading = false;
      });
    }
  }

  FinanceAccount? _accountFor(AutopayMandate m) {
    if (m.accountId == null) return null;
    for (final a in widget.accounts) {
      if (a.id == m.accountId) return a;
    }
    return null;
  }

  String _fmtDate(DateTime dt) =>
      MaterialLocalizations.of(context).formatMediumDate(dt);

  String _fmtAmount(double v) =>
      '${widget.currency}${v.abs().toStringAsFixed(2)}';

  String _localizedCycle(AppLocalizations localizations, String cycle) =>
      switch (cycle.toLowerCase()) {
        'weekly' => localizations.autopayWeekly,
        'monthly' => localizations.autopayMonthly,
        'quarterly' => localizations.autopayQuarterly,
        'yearly' => localizations.autopayYearly,
        _ => cycle,
      };

  Future<void> _openMandateForm({AutopayMandate? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final amountCtrl = TextEditingController(
      text: existing != null ? existing.amount.toStringAsFixed(2) : '',
    );
    final customDaysCtrl = TextEditingController(
      text: (existing != null && existing.alertDaysBefore > 2)
          ? existing.alertDaysBefore.toString()
          : '5',
    );

    String cycle = existing?.billingCycle ?? 'Monthly';
    DateTime nextDebitDate =
        existing?.nextDebitDate ?? DateTime.now().add(const Duration(days: 7));
    String? selectedAccountId =
        existing?.accountId ??
        (widget.accounts.isNotEmpty ? widget.accounts.first.id : null);
    String paymentMethod = existing?.paymentMethod ?? 'UPI';
    int alertPreset = (existing?.alertDaysBefore ?? 1);
    bool isCustomDays = alertPreset != 1 && alertPreset != 2;
    String? validationError;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: LiquidGlassScope.of(context)
          ? Colors.transparent
          : null,
      builder: (ctx) {
        final palette = _effectivePalette(ctx);
        final theme = Theme.of(ctx);
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final localizations = AppLocalizations.of(ctx);
            final liquidGlass = LiquidGlassScope.of(ctx);
            final sheetBody = Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.9,
                ),
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
                decoration: liquidGlass
                    ? null
                    : BoxDecoration(
                        color: palette.card,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(24),
                        ),
                      ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.outline.withValues(
                              alpha: 0.4,
                            ),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        existing == null
                            ? localizations.autopayFormAddTitle
                            : localizations.autopayFormEditTitle,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        localizations.autopayFormHint,
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        key: const ValueKey('autopay_from_transactions_btn'),
                        icon: const Icon(Icons.receipt_long_rounded, size: 18),
                        label: const Text('From Transactions'),
                        onPressed: () async {
                          final picked = await showFromTransactionsPicker(
                            ctx,
                            title: 'Pick Recurring Transaction',
                            currency: widget.currency,
                            accentColor: palette.accent,
                          );
                          if (picked == null) return;
                          setModalState(() {
                            nameCtrl.text = picked.title;
                            amountCtrl.text = picked.amount.toStringAsFixed(2);
                            paymentMethod = picked.paymentMethod;
                            if (picked.accountId != null &&
                                widget.accounts
                                    .any((a) => a.id == picked.accountId)) {
                              selectedAccountId = picked.accountId;
                            }
                            nextDebitDate = picked.date.add(
                              const Duration(days: 30),
                            );
                          });
                        },
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: nameCtrl,
                        decoration: InputDecoration(
                          labelText: localizations.autopayServiceName,
                          hintText: localizations.autopayServiceNameHint,
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: amountCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText: localizations.autopayAmountCurrency(
                                  widget.currency,
                                ),
                                border: const OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: cycle,
                              decoration: InputDecoration(
                                labelText: localizations.autopayBillingCycle,
                                border: OutlineInputBorder(),
                              ),
                              items: [
                                DropdownMenuItem(
                                  value: 'Weekly',
                                  child: Text(localizations.autopayWeekly),
                                ),
                                DropdownMenuItem(
                                  value: 'Monthly',
                                  child: Text(localizations.autopayMonthly),
                                ),
                                DropdownMenuItem(
                                  value: 'Quarterly',
                                  child: Text(localizations.autopayQuarterly),
                                ),
                                DropdownMenuItem(
                                  value: 'Yearly',
                                  child: Text(localizations.autopayYearly),
                                ),
                              ],
                              onChanged: (v) {
                                if (v != null) setModalState(() => cycle = v);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: nextDebitDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2100),
                          );
                          if (picked != null) {
                            setModalState(() => nextDebitDate = picked);
                          }
                        },
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: localizations.autopayNextDebitDate,
                            border: OutlineInputBorder(),
                            suffixIcon: Icon(Icons.calendar_today, size: 18),
                          ),
                          child: Text(_fmtDate(nextDebitDate)),
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (widget.accounts.isNotEmpty)
                        DropdownButtonFormField<String>(
                          initialValue:
                              widget.accounts.any(
                                (a) => a.id == selectedAccountId,
                              )
                              ? selectedAccountId
                              : widget.accounts.first.id,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: localizations.autopayLinkedAccountCard,
                            border: OutlineInputBorder(),
                          ),
                          items: widget.accounts
                              .map(
                                (a) => DropdownMenuItem(
                                  value: a.id,
                                  child: Text(
                                    '${a.name} (${a.type} • ${widget.currency}${a.balance.toStringAsFixed(0)})',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            setModalState(() {
                              selectedAccountId = v;
                              for (final a in widget.accounts) {
                                if (a.id == v) {
                                  paymentMethod = a.type;
                                  break;
                                }
                              }
                            });
                          },
                        )
                      else
                        DropdownButtonFormField<String>(
                          initialValue: paymentMethod,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: localizations.autopayPaymentMode,
                            border: OutlineInputBorder(),
                          ),
                          items: [
                            DropdownMenuItem(value: 'UPI', child: Text('UPI')),
                            DropdownMenuItem(
                              value: 'Card',
                              child: Text(localizations.autopayCardMethod),
                            ),
                            DropdownMenuItem(
                              value: 'Cash',
                              child: Text(localizations.autopayCashMethod),
                            ),
                          ],
                          onChanged: (v) {
                            if (v != null) {
                              setModalState(() => paymentMethod = v);
                            }
                          },
                        ),
                      const SizedBox(height: 12),
                      Text(
                        localizations.autopayRemindBefore,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: Text(localizations.autopayOneDayBefore),
                            selected: !isCustomDays && alertPreset == 1,
                            onSelected: (_) => setModalState(() {
                              isCustomDays = false;
                              alertPreset = 1;
                            }),
                          ),
                          ChoiceChip(
                            label: Text(localizations.autopayTwoDaysBefore),
                            selected: !isCustomDays && alertPreset == 2,
                            onSelected: (_) => setModalState(() {
                              isCustomDays = false;
                              alertPreset = 2;
                            }),
                          ),
                          ChoiceChip(
                            label: Text(localizations.autopayCustomDays),
                            selected: isCustomDays,
                            onSelected: (_) => setModalState(() {
                              isCustomDays = true;
                            }),
                          ),
                        ],
                      ),
                      if (isCustomDays) ...[
                        const SizedBox(height: 10),
                        TextField(
                          controller: customDaysCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: localizations.autopayCustomLeadTime,
                            hintText: localizations.autopayCustomDaysHint,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ],
                      if (validationError != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          validationError!,
                          style: TextStyle(
                            color: theme.colorScheme.error,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.notifications_active_outlined),
                          label: Text(
                            existing == null
                                ? localizations.autopaySaveAlert
                                : localizations.autopayUpdateMandate,
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: palette.accent,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          onPressed: () async {
                            final name = nameCtrl.text.trim();
                            final amt = double.tryParse(amountCtrl.text.trim());
                            final daysBefore = isCustomDays
                                ? int.tryParse(customDaysCtrl.text.trim())
                                : alertPreset;
                            if (name.isEmpty || amt == null || amt <= 0) {
                              setModalState(
                                () => validationError =
                                    localizations.autopayMandateValidation,
                              );
                              return;
                            }
                            if (daysBefore == null ||
                                daysBefore < 0 ||
                                daysBefore > 60) {
                              setModalState(
                                () => validationError =
                                    localizations.autopayDaysValidation,
                              );
                              return;
                            }

                            final mandate = AutopayMandate(
                              id:
                                  existing?.id ??
                                  'auto_${DateTime.now().microsecondsSinceEpoch}',
                              name: name,
                              amount: amt,
                              billingCycle: cycle,
                              nextDebitDate: nextDebitDate,
                              accountId: selectedAccountId,
                              paymentMethod: paymentMethod,
                              alertDaysBefore: daysBefore,
                              isActive: existing?.isActive ?? true,
                              lastAlertForDate:
                                  existing?.nextDebitDate == nextDebitDate
                                  ? existing?.lastAlertForDate
                                  : null,
                            );

                            if (existing == null) {
                              await _repo.addMandate(mandate);
                            } else {
                              await _repo.updateMandate(mandate);
                            }
                            if (ctx.mounted) Navigator.pop(ctx, true);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              );
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: liquidGlass
                  ? LiquidGlassSurface(
                      isModal: true,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(24),
                      ),
                      tintColor: palette.card,
                      accentColor: palette.accent,
                      child: sheetBody,
                    )
                  : sheetBody,
            );
          },
        );
      },
    );

    nameCtrl.dispose();
    amountCtrl.dispose();
    customDaysCtrl.dispose();

    if (saved == true) {
      await _loadData();
    }
  }

  Future<void> _toggleActive(AutopayMandate m, bool active) async {
    await _repo.updateMandate(m.copyWith(isActive: active));
    await _loadData();
  }

  Future<void> _advanceCycle(AutopayMandate m) async {
    final debitDate = m.nextDebitDate;
    final next = m.computeNextCycleDate();
    await _repo.updateMandate(
      AutopayMandate(
        id: m.id,
        name: m.name,
        amount: m.amount,
        billingCycle: m.billingCycle,
        nextDebitDate: next,
        accountId: m.accountId,
        paymentMethod: m.paymentMethod,
        alertDaysBefore: m.alertDaysBefore,
        isActive: m.isActive,
        lastAlertForDate: null,
      ),
    );
    // Automatically reflect autopay debit in main Transactions & Overall Balance.
    final resolvedAccountId = m.accountId ??
        (widget.accounts.isNotEmpty ? widget.accounts.first.id : null);
    if (widget.onRecordDebitInLedger != null && resolvedAccountId != null) {
      await widget.onRecordDebitInLedger!(
        title: 'Autopay • ${m.name}',
        amount: m.amount,
        accountId: resolvedAccountId,
        method: m.paymentMethod,
        date: debitDate,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Logged ${_fmtAmount(m.amount)} debit for ${m.name} and advanced cycle.',
            ),
          ),
        );
      }
    }
    await _loadData();
  }

  Future<void> _commitPendingDelete(
    AutopayMandate m, {
    bool reload = true,
  }) async {
    try {
      await _repo.deleteMandate(m.id);
      if (reload && mounted) {
        await _loadData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context).autopayDeleteError(e.toString()),
            ),
          ),
        );
      }
    }
  }

  Future<void> _deleteMandate(AutopayMandate m) async {
    final prev = _pendingDelete;
    if (prev != null && prev.id != m.id) {
      await _commitPendingDelete(prev, reload: false);
    }
    if (!mounted) return;
    setState(() {
      _pendingDelete = m;
      _undoToken++;
    });
  }

  void _undoPendingDelete() {
    if (_pendingDelete == null) return;
    setState(() => _pendingDelete = null);
  }

  @override
  Widget build(BuildContext context) {
    final palette = _effectivePalette(context);
    final theme = Theme.of(context);
    final localizations = AppLocalizations.of(context);
    final visibleMandates = _pendingDelete == null
        ? _mandates
        : _mandates.where((m) => m.id != _pendingDelete!.id).toList();
    final activeMandates = visibleMandates.where((m) => m.isActive).toList();
    final upcomingAlerts = activeMandates
        .where((m) => m.isWithinAlertWindow())
        .toList();
    final activeTotal = activeMandates.fold<double>(
      0.0,
      (sum, m) => sum + m.amount,
    );

    final body = _loading
        ? const Padding(
            padding: EdgeInsets.all(20),
            child: FintechListLoadingSkeleton(),
          )
        : _error != null
        ? Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: _loadData,
                  child: Text(localizations.autopayRetry),
                ),
              ],
            ),
          )
        : RefreshIndicator(
            onRefresh: _loadData,
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                widget.embedded ? 0 : 20,
                widget.embedded ? 4 : 16,
                widget.embedded ? 0 : 20,
                96,
              ),
              children: [
                TutorialAnchor(
                  id: 'autopay.header',
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              localizations.autopayScreenTitle,
                              style: TextStyle(
                                fontSize: widget.embedded ? 20 : 24,
                                fontWeight: FontWeight.bold,
                                color: palette.accent,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              localizations.autopayScreenSubtitle,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        onPressed: () => _openMandateForm(),
                        icon: const Icon(Icons.add_alert_rounded, size: 18),
                        label: Text(localizations.autopayAddButton),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: palette.accent,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                TutorialAnchor(
                  id: 'autopay.summary',
                  child: _buildSummaryStrip(
                    context,
                    palette,
                    activeCount: activeMandates.length,
                    upcomingCount: upcomingAlerts.length,
                    totalScheduled: activeTotal,
                  ),
                ),
                if (upcomingAlerts.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _buildUpcomingAlertsBanner(context, palette, upcomingAlerts),
                ],
                const SizedBox(height: 14),
                TutorialAnchor(
                  id: 'autopay.list',
                  child: visibleMandates.isEmpty
                      ? FintechEmptyStateMotion(
                          child: _buildEmptyState(context, palette),
                        )
                      : Column(
                          children: _mandates.asMap().entries.map(
                            (e) => AnimatedDeletableItem(
                              isDeleted: _pendingDelete?.id == e.value.id,
                              child: AnimatedEntrance(
                                index: e.key,
                                child: _buildMandateCard(
                                  context,
                                  palette,
                                  e.value,
                                ),
                              ),
                            ),
                          ).toList(),
                        ),
                ),
              ],
            ),
          );

    final withUndo = CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyZ, meta: true):
            _undoPendingDelete,
        const SingleActivator(LogicalKeyboardKey.keyZ, control: true):
            _undoPendingDelete,
      },
      child: Stack(
        children: [
          body,
          if (!widget.embedded && _pendingDelete == null)
            Positioned.fill(
              child: PageTutorialOverlay(
                pageKey: PageTutorials.autopayKey,
                palette: palette,
                onChanged: () => CloudSyncService.instance.notifyLocalChange(),
              ),
            ),
          if (_pendingDelete != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 18,
              child: Center(
                child: UndoDeleteBanner(
                  key: ValueKey('autopay_undo_$_undoToken'),
                  duration: const Duration(seconds: 4),
                  message: AppLocalizations.of(context)
                      .autopayUndoDeleted(_pendingDelete!.name),
                  accentColor: palette.accent,
                  onUndo: _undoPendingDelete,
                  onTimeout: () {
                    final item = _pendingDelete;
                    if (item != null) {
                      setState(() => _pendingDelete = null);
                      unawaited(_commitPendingDelete(item));
                    }
                  },
                ),
              ),
            ),
        ],
      ),
    );

    if (widget.embedded) return withUndo;

    final liquidGlass = LiquidGlassScope.of(context);
    return Scaffold(
      backgroundColor: liquidGlass ? Colors.transparent : palette.background,
      appBar: AppBar(
        backgroundColor: liquidGlass ? null : palette.background,
        elevation: 0,
        title: Text(localizations.autopayScreenTitle),
        actions: [
          IconButton(
            tooltip: localizations.autopayAddTooltip,
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () => _openMandateForm(),
          ),
        ],
      ),
      body: withUndo,
    );
  }

  Widget _buildSummaryStrip(
    BuildContext context,
    ThemePalette palette, {
    required int activeCount,
    required int upcomingCount,
    required double totalScheduled,
  }) {
    final theme = Theme.of(context);
    final localizations = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (ctx, constraints) {
        final w = (constraints.maxWidth - 16) / 3;
        final cardW = constraints.maxWidth < 460
            ? (constraints.maxWidth - 8) / 2
            : w;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _summaryBox(
              theme,
              palette,
              cardW,
              localizations.autopayActiveMandates,
              '$activeCount',
              palette.accent,
            ),
            _summaryBox(
              theme,
              palette,
              cardW,
              localizations.autopayScheduledTotal,
              _fmtAmount(totalScheduled),
              palette.chart,
            ),
            _summaryBox(
              theme,
              palette,
              cardW,
              localizations.autopayDueAlertWindow,
              '$upcomingCount',
              upcomingCount > 0
                  ? const Color(0xFFF59E0B)
                  : const Color(0xFF10B981),
            ),
          ],
        );
      },
    );
  }

  Widget _summaryBox(
    ThemeData theme,
    ThemePalette palette,
    double width,
    String label,
    String value,
    Color color,
  ) {
    return SizedBox(
      width: width,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: LiquidGlassScope.of(context)
              ? palette.card.withValues(
                  alpha: theme.brightness == Brightness.dark ? 0.24 : 0.28,
                )
              : palette.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: theme.colorScheme.outline.withValues(alpha: 0.35),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUpcomingAlertsBanner(
    BuildContext context,
    ThemePalette palette,
    List<AutopayMandate> alerts,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFF59E0B).withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: Color(0xFFD97706),
                size: 20,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppLocalizations.of(context).autopayMinimumBalanceReminders,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Color(0xFFD97706),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...alerts.map((m) {
            final days = m.daysUntilDebit();
            final acct = _accountFor(m);
            final acctLabel = acct?.name ?? m.paymentMethod;
            final isShort = acct != null && acct.balance < m.amount;
            final l10n = AppLocalizations.of(context);
            final when = days == 0
                ? l10n.autopayToday
                : days == 1
                ? l10n.autopayTomorrow
                : l10n.autopayInDaysLower(days);
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                l10n.autopayAlertReminder(
                      m.name,
                      _fmtAmount(m.amount),
                      when,
                      _fmtAmount(m.amount),
                      acctLabel,
                    ) +
                    (isShort
                        ? l10n.autopayShortBalanceWarning(
                            _fmtAmount(acct.balance),
                            _fmtAmount(m.amount - acct.balance),
                          )
                        : ''),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: isShort ? FontWeight.w700 : FontWeight.w500,
                  color: isShort ? const Color(0xFFEF4444) : null,
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, ThemePalette palette) {
    final theme = Theme.of(context);
    return LiquidGlassSurface(
      borderRadius: BorderRadius.circular(18),
      tintColor: palette.card,
      accentColor: palette.accent,
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Icon(
            Icons.event_repeat_rounded,
            size: 42,
            color: palette.accent.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 10),
          Text(
            AppLocalizations.of(context).autopayEmptyTitle,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            AppLocalizations.of(context).autopayEmptyHint,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMandateCard(
    BuildContext context,
    ThemePalette palette,
    AutopayMandate m,
  ) {
    final theme = Theme.of(context);
    final localizations = AppLocalizations.of(context);
    final acct = _accountFor(m);
    final days = m.daysUntilDebit();
    final isAlert = m.isWithinAlertWindow();
    final isShort = acct != null && acct.balance < m.amount;

    final statusLabel = !m.isActive
        ? localizations.autopayPaused
        : days < 0
        ? localizations.autopayOverdueDays(days.abs())
        : days == 0
        ? localizations.autopayDueToday
        : days == 1
        ? localizations.autopayDueTomorrow
        : localizations.autopayInDays(days);

    final statusColor = !m.isActive
        ? theme.colorScheme.onSurfaceVariant
        : isShort || days < 0
        ? const Color(0xFFEF4444)
        : isAlert
        ? const Color(0xFFF59E0B)
        : const Color(0xFF10B981);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LiquidGlassSurface(
        borderRadius: BorderRadius.circular(18),
        tintColor: palette.card,
        accentColor: palette.accent,
        borderColorOverride: isAlert && m.isActive
            ? const Color(0xFFF59E0B).withValues(alpha: 0.6)
            : null,
        padding: const EdgeInsets.all(16),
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
                      m.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      localizations.autopayNextDebitSummary(
                        _localizedCycle(localizations, m.billingCycle),
                        _fmtDate(m.nextDebitDate),
                      ),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                _fmtAmount(m.amount),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: palette.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _pill(statusLabel, statusColor),
              _pill(
                m.alertDaysBefore == 1
                    ? localizations.autopayAlertDaysBeforeSingular
                    : localizations.autopayAlertDaysBefore(m.alertDaysBefore),
                palette.chart,
              ),
              _pill(
                acct != null
                    ? localizations.autopayAccountBalance(
                        acct.name,
                        acct.type,
                        _fmtAmount(acct.balance),
                      )
                    : m.paymentMethod,
                isShort ? const Color(0xFFEF4444) : palette.accent,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Switch.adaptive(
                    value: m.isActive,
                    onChanged: (v) => _toggleActive(m, v),
                  ),
                  Text(
                    m.isActive
                        ? localizations.autopayActive
                        : localizations.autopayPaused,
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ],
              ),
              FilledButton.tonalIcon(
                onPressed: () => _advanceCycle(m),
                icon: const Icon(Icons.fast_forward_rounded, size: 16),
                label: Text(localizations.autopayNextCycle),
              ),
              OutlinedButton.icon(
                onPressed: () => _openMandateForm(existing: m),
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: Text(localizations.autopayEdit),
              ),
              TextButton.icon(
                onPressed: () => _deleteMandate(m),
                icon: Icon(
                  Icons.delete_outline,
                  size: 16,
                  color: theme.colorScheme.error,
                ),
                label: Text(
                  localizations.autopayDelete,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            ],
          ),
        ],
      ),
      ),
    );
  }

  Widget _pill(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
