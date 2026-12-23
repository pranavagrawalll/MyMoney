import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/refund_record.dart';
import 'package:mymoney/repositories/refund_repository.dart';
import 'package:mymoney/services/refund_interest_service.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/utils/currency_formatter.dart';
import 'package:mymoney/widgets/app_animations.dart';
import 'package:mymoney/widgets/undo_delete_toast.dart';

class RefundTrackerScreen extends StatefulWidget {
  final ThemePalette? palette;
  final String currency;
  final bool embedded;
  final RefundRepository? repository;
  final RefundInterestService? interestService;
  final List<FinanceAccount> accounts;
  final Future<void> Function({
    required String source,
    required double amount,
    required String accountId,
    required DateTime date,
  })?
  onRecordReceivedInLedger;

  const RefundTrackerScreen({
    super.key,
    this.palette,
    this.currency = '₹',
    this.embedded = false,
    this.repository,
    this.interestService,
    this.accounts = const [],
    this.onRecordReceivedInLedger,
  });

  @override
  State<RefundTrackerScreen> createState() => _RefundTrackerScreenState();
}

class _RefundTrackerScreenState extends State<RefundTrackerScreen> {
  late final RefundRepository _repo;
  late final RefundInterestService _interestService;
  bool _ownsInterestService = false;

  List<RefundRecord> _records = [];
  ReferenceInterestRateQuote? _rateQuote;
  bool _loading = true;
  bool _fetchingRate = false;
  String? _error;
  String _statusFilter = 'All'; // All | pending | received
  RefundRecord? _pendingDelete;
  int _undoToken = 0;

  @override
  void initState() {
    super.initState();
    _rateQuote = ReferenceInterestRateQuote(
      annualRatePercent: RefundInterestService.defaultIndicativeRate,
      sourceLabel: 'Indicative default benchmark (6.00% p.a., editable)',
      fetchedAt: DateTime.now(),
      isLivePublicSource: false,
    );
    _repo = widget.repository ?? RefundRepository();
    if (widget.interestService != null) {
      _interestService = widget.interestService!;
    } else {
      _interestService = RefundInterestService();
      _ownsInterestService = true;
    }
    _loadData();
  }

  @override
  void dispose() {
    if (_pendingDelete != null) {
      unawaited(_commitPendingDelete(_pendingDelete!, reload: false));
    }
    if (_ownsInterestService) {
      _interestService.close();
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
      final results = await Future.wait([
        _repo.getRefunds(),
        _interestService.getSavedOrIndicativeRate(),
      ]);
      if (!mounted) return;
      setState(() {
        _records = results[0] as List<RefundRecord>;
        _rateQuote = results[1] as ReferenceInterestRateQuote;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = AppLocalizations.of(context).refundLoadError(e.toString());
        _loading = false;
      });
    }
  }

  Future<void> _fetchPublicRate() async {
    setState(() => _fetchingRate = true);
    try {
      final quote = await _interestService.fetchPublicReferenceRate();
      if (!mounted) return;
      setState(() {
        _rateQuote = quote;
        _fetchingRate = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            quote.wasFetchedNow
                ? AppLocalizations.of(context).refundUpdatedRate(
                    quote.annualRatePercent.toStringAsFixed(2),
                    quote.sourceLabel,
                  )
                : AppLocalizations.of(context).refundUsingRateFallback(
                    quote.annualRatePercent.toStringAsFixed(2),
                    quote.sourceLabel,
                  ),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _fetchingRate = false);
    }
  }

  Future<void> _editDefaultRate() async {
    final controller = TextEditingController(
      text: (_rateQuote?.annualRatePercent ?? 6.0).toStringAsFixed(2),
    );
    final updated = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppLocalizations.of(context).referenceInterestRateTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppLocalizations.of(context).refundRateExplanation,
              style: const TextStyle(fontSize: 12.5),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context).annualInterestRateLabel,
                suffixText: '% p.a.',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(AppLocalizations.of(context).cancel),
          ),
          ElevatedButton(
            onPressed: () {
              final val = double.tryParse(controller.text.trim());
              if (val != null && val >= 0 && val <= 50) {
                Navigator.pop(ctx, val);
              }
            },
            child: Text(AppLocalizations.of(context).saveRateLabel),
          ),
        ],
      ),
    );
    controller.dispose();
    if (updated != null) {
      await _interestService.saveUserOverrideRate(updated);
      final quote = await _interestService.getSavedOrIndicativeRate();
      if (!mounted) return;
      setState(() => _rateQuote = quote);
    }
  }

  String _fmtDate(DateTime dt) {
    return MaterialLocalizations.of(context).formatMediumDate(dt);
  }

  String _fmtDateTime(DateTime dt) {
    final local = dt.toLocal();
    return '${_fmtDate(local)} ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(local))}';
  }

  String _fmtAmount(double v) =>
      CurrencyFormatter.format(v, currency: widget.currency, decimals: 2);

  Future<void> _openRefundForm({
    RefundRecord? existing,
    bool forceReceivedMode = false,
  }) async {
    final activeQuote =
        _rateQuote ?? await _interestService.getSavedOrIndicativeRate();
    if (!mounted) return;

    final sourceCtrl = TextEditingController(text: existing?.source ?? '');
    final reasonCtrl = TextEditingController(text: existing?.reason ?? '');
    final expectedCtrl = TextEditingController(
      text: existing != null ? existing.expectedAmount.toStringAsFixed(2) : '',
    );
    final rateCtrl = TextEditingController(
      text: (existing?.annualInterestRate ?? activeQuote.annualRatePercent)
          .toStringAsFixed(2),
    );
    final actualCtrl = TextEditingController(
      text: existing?.actualReceivedAmount != null
          ? existing!.actualReceivedAmount!.toStringAsFixed(2)
          : (forceReceivedMode && existing != null
                ? existing.expectedAmount.toStringAsFixed(2)
                : ''),
    );
    final notesCtrl = TextEditingController(text: existing?.displayNotes ?? '');

    DateTime blockedDate = existing?.blockedDate ?? DateTime.now();
    bool isReceived =
        forceReceivedMode || (existing?.status ?? 'pending') == 'received';
    DateTime receivedDate = existing?.receivedDate ?? DateTime.now();
    bool alsoCreditLedger = false;
    String? selectedAccountId = widget.accounts.isNotEmpty
        ? widget.accounts.first.id
        : null;
    String? validationError;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final palette = _effectivePalette(ctx);
        final theme = Theme.of(ctx);
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final parsedExpected =
                double.tryParse(expectedCtrl.text.trim()) ?? 0.0;
            final parsedRate =
                double.tryParse(rateCtrl.text.trim()) ??
                activeQuote.annualRatePercent;
            final previewEnd = isReceived ? receivedDate : DateTime.now();
            final startDay = DateTime(
              blockedDate.year,
              blockedDate.month,
              blockedDate.day,
            );
            final endDay = DateTime(
              previewEnd.year,
              previewEnd.month,
              previewEnd.day,
            );
            final previewDays = math.max(0, endDay.difference(startDay).inDays);
            final previewInterest = parsedExpected > 0 && parsedRate > 0
                ? parsedExpected * (parsedRate / 100.0) * (previewDays / 365.0)
                : 0.0;
            final previewFinalExpected = parsedExpected + previewInterest;

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.9,
                ),
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
                decoration: BoxDecoration(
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
                            ? 'Track Expected Refund'
                            : (forceReceivedMode
                                  ? 'Record Refund Received'
                                  : 'Edit Refund Entry'),
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Informational tracker — Cash/Card/UPI balances only change if you explicitly log a ledger credit.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: sourceCtrl,
                        decoration: InputDecoration(
                          labelText: AppLocalizations.of(context)
                              .sourceMerchantBankLabel,
                          hintText: AppLocalizations.of(context)
                              .refundSourceHint,
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: reasonCtrl,
                        decoration: InputDecoration(
                          labelText: AppLocalizations.of(context).reasonLabel,
                          hintText: AppLocalizations.of(context)
                              .refundReasonHint,
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: expectedCtrl,
                              onChanged: (_) => setModalState(() {}),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText: AppLocalizations.of(
                                  context,
                                ).refundExpectedAmountCurrency(widget.currency),
                                border: const OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: rateCtrl,
                              onChanged: (_) => setModalState(() {}),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText: AppLocalizations.of(context)
                                    .interestRatePaLabel,
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: blockedDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now(),
                          );
                          if (picked != null) {
                            setModalState(() => blockedDate = picked);
                          }
                        },
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: AppLocalizations.of(context)
                                .dateMoneyBlockedLabel,
                            border: OutlineInputBorder(),
                            suffixIcon: Icon(Icons.calendar_today, size: 18),
                          ),
                          child: Text(_fmtDate(blockedDate)),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: palette.accent.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppLocalizations.of(context)
                                  .refundPreviewDaysBlocked(previewDays),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: palette.accent,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              AppLocalizations.of(context)
                                  .refundPreviewInterestAndExpected(
                                    _fmtAmount(previewInterest),
                                    _fmtAmount(previewFinalExpected),
                                  ),
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Refund Received?',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: const Text(
                          'Enable to enter actual refund date and amount',
                          style: TextStyle(fontSize: 12),
                        ),
                        value: isReceived,
                        onChanged: (v) {
                          setModalState(() {
                            isReceived = v;
                            if (v && actualCtrl.text.trim().isEmpty) {
                              actualCtrl.text = expectedCtrl.text.trim();
                            }
                          });
                        },
                      ),
                      if (isReceived) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: () async {
                                  final picked = await showDatePicker(
                                    context: ctx,
                                    initialDate: receivedDate,
                                    firstDate: blockedDate,
                                    lastDate: DateTime.now(),
                                  );
                                  if (picked != null) {
                                    setModalState(() => receivedDate = picked);
                                  }
                                },
                                child: InputDecorator(
                                  decoration: InputDecoration(
                                    labelText: AppLocalizations.of(context)
                                        .dateReceivedLabel,
                                    border: OutlineInputBorder(),
                                    suffixIcon: Icon(
                                      Icons.event_available,
                                      size: 18,
                                    ),
                                  ),
                                  child: Text(_fmtDate(receivedDate)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: actualCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: InputDecoration(
                                  labelText: AppLocalizations.of(context)
                                      .refundActualReceivedCurrency(
                                        widget.currency,
                                      ),
                                  border: const OutlineInputBorder(),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (widget.onRecordReceivedInLedger != null &&
                            widget.accounts.isNotEmpty &&
                            (existing == null || !existing.isReceived)) ...[
                          const SizedBox(height: 8),
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: alsoCreditLedger,
                            onChanged: (v) => setModalState(
                              () => alsoCreditLedger = v ?? false,
                            ),
                            title: const Text(
                              'Also record actual refund into an account',
                              style: TextStyle(fontSize: 13),
                            ),
                            subtitle: const Text(
                              'Optional: adds an Income entry to update account balance',
                              style: TextStyle(fontSize: 11.5),
                            ),
                          ),
                          if (alsoCreditLedger)
                            DropdownButtonFormField<String>(
                              initialValue:
                                  widget.accounts.any(
                                    (a) => a.id == selectedAccountId,
                                  )
                                  ? selectedAccountId
                                  : widget.accounts.first.id,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: AppLocalizations.of(context)
                                    .creditToAccountCard,
                                border: OutlineInputBorder(),
                              ),
                              items: widget.accounts
                                  .map(
                                    (a) => DropdownMenuItem(
                                      value: a.id,
                                      child: Text(
                                        AppLocalizations.of(
                                          context,
                                        ).refundAccountOption(a.name, a.type),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) =>
                                  setModalState(() => selectedAccountId = val),
                            ),
                        ],
                      ],
                      const SizedBox(height: 10),
                      TextField(
                        controller: notesCtrl,
                        decoration: InputDecoration(
                          labelText: AppLocalizations.of(context)
                              .notesReferenceIdOptional,
                          border: OutlineInputBorder(),
                        ),
                      ),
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
                          icon: const Icon(Icons.save_rounded),
                          label: Text(
                            existing == null
                                ? 'Save Refund Entry'
                                : 'Update Entry',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: palette.accent,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          onPressed: () async {
                            final src = sourceCtrl.text.trim();
                            final rsn = reasonCtrl.text.trim();
                            final exp = double.tryParse(
                              expectedCtrl.text.trim(),
                            );
                            final rate =
                                double.tryParse(rateCtrl.text.trim()) ??
                                activeQuote.annualRatePercent;
                            if (src.isEmpty ||
                                rsn.isEmpty ||
                                exp == null ||
                                exp <= 0) {
                              setModalState(
                                () => validationError = 'Enter source, reason, and a positive expected amount.',
                              );
                              return;
                            }
                            double? actual;
                            if (isReceived) {
                              actual = double.tryParse(actualCtrl.text.trim());
                              if (actual == null || actual < 0) {
                                setModalState(
                                  () => validationError = 'Enter the actual refund amount received.',
                                );
                                return;
                              }
                            }

                            final record = RefundRecord(
                              id:
                                  existing?.id ??
                                  'ref_${DateTime.now().microsecondsSinceEpoch}',
                              source: src,
                              reason: rsn,
                              expectedAmount: exp,
                              blockedDate: blockedDate,
                              annualInterestRate: rate
                                  .clamp(0.0, 50.0)
                                  .toDouble(),
                              interestSource:
                                  existing?.interestSource ??
                                  activeQuote.sourceLabel,
                              receivedDate: isReceived ? receivedDate : null,
                              actualReceivedAmount: isReceived ? actual : null,
                              status: isReceived ? 'received' : 'pending',
                              notes: notesCtrl.text.trim().isEmpty
                                  ? null
                                  : notesCtrl.text.trim(),
                            );

                            if (existing == null) {
                              await _repo.addRefund(record);
                            } else {
                              await _repo.updateRefund(record);
                            }

                            if (isReceived &&
                                alsoCreditLedger &&
                                selectedAccountId != null &&
                                widget.onRecordReceivedInLedger != null &&
                                (existing == null || !existing.isReceived)) {
                              await widget.onRecordReceivedInLedger!(
                                source: src,
                                amount: actual!,
                                accountId: selectedAccountId!,
                                date: receivedDate,
                              );
                            }
                            if (ctx.mounted) Navigator.pop(ctx, true);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    sourceCtrl.dispose();
    reasonCtrl.dispose();
    expectedCtrl.dispose();
    rateCtrl.dispose();
    actualCtrl.dispose();
    notesCtrl.dispose();

    if (saved == true) {
      await _loadData();
    }
  }

  Future<void> _commitPendingDelete(
    RefundRecord record, {
    bool reload = true,
  }) async {
    try {
      await _repo.deleteRefund(record.id);
      if (reload && mounted) {
        await _loadData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context).refundDeleteError(e.toString()),
            ),
          ),
        );
      }
    }
  }

  Future<void> _deleteEntry(RefundRecord record) async {
    final prev = _pendingDelete;
    if (prev != null && prev.id != record.id) {
      await _commitPendingDelete(prev, reload: false);
    }
    if (!mounted) return;
    setState(() {
      _pendingDelete = record;
      _undoToken++;
    });
  }

  void _undoPendingDelete() {
    final record = _pendingDelete;
    if (record == null) return;
    setState(() => _pendingDelete = null);
    unawaited(_restorePendingRefund(record));
  }

  Future<void> _restorePendingRefund(RefundRecord record) async {
    try {
      await _repo.restoreRefund(record.id);
      if (!mounted) return;
      await _loadData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context).refundRestoreError(e.toString()),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = _effectivePalette(context);
    final theme = Theme.of(context);
    final visibleRecords = _pendingDelete == null
        ? _records
        : _records.where((r) => r.id != _pendingDelete!.id).toList();
    final summary = RefundPortfolioSummary.fromRecords(visibleRecords);
    final dupSummary = DuplicateRefundMonthlySummary.fromRecords(
      visibleRecords,
    );
    final duplicateCount = visibleRecords
        .where((r) => r.isDuplicateCharge)
        .length;
    final filtered = _records.where((r) {
      if (_statusFilter == 'All') return true;
      if (_statusFilter == 'duplicates') return r.isDuplicateCharge;
      if (_statusFilter == 'overdue') return r.isOverdue();
      return r.status == _statusFilter;
    }).toList();
    final hasVisibleFiltered = filtered.any((r) => r.id != _pendingDelete?.id);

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
                  child: Text(AppLocalizations.of(context).retry),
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
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Refund Tracker',
                            style: TextStyle(
                              fontSize: widget.embedded ? 20 : 24,
                              fontWeight: FontWeight.bold,
                              color: palette.accent,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Monitor blocked refunds, days held, opportunity interest & recovery difference.',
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
                      onPressed: () => _openRefundForm(),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(AppLocalizations.of(context).addRefundLabel),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: palette.accent,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _buildSummaryDashboard(context, palette, summary),
                const SizedBox(height: 12),
                _buildDuplicateMonthlySection(context, palette, dupSummary),
                const SizedBox(height: 12),
                _buildRateBanner(context, palette),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ChoiceChip(
                      label: Text(
                        AppLocalizations.of(context)
                            .refundFilterAllCount(_records.length),
                      ),
                      selected: _statusFilter == 'All',
                      onSelected: (_) => setState(() => _statusFilter = 'All'),
                    ),
                    ChoiceChip(
                      label: Text(
                        AppLocalizations.of(context)
                            .refundFilterDuplicatesCount(duplicateCount),
                      ),
                      selected: _statusFilter == 'duplicates',
                      onSelected: (_) =>
                          setState(() => _statusFilter = 'duplicates'),
                    ),
                    ChoiceChip(
                      label: Text(
                        AppLocalizations.of(context)
                            .refundFilterPendingCount(summary.pendingCount),
                      ),
                      selected: _statusFilter == 'pending',
                      onSelected: (_) =>
                          setState(() => _statusFilter = 'pending'),
                    ),
                    ChoiceChip(
                      label: Text(
                        AppLocalizations.of(context)
                            .refundFilterReceivedCount(summary.receivedCount),
                      ),
                      selected: _statusFilter == 'received',
                      onSelected: (_) =>
                          setState(() => _statusFilter = 'received'),
                    ),
                    if (dupSummary.overdueCount > 0)
                      ChoiceChip(
                        label: Text(
                          AppLocalizations.of(
                            context,
                          ).refundFilterOverdueCount(dupSummary.overdueCount),
                        ),
                        selected: _statusFilter == 'overdue',
                        selectedColor: const Color(0xFFDC2626)
                            .withValues(alpha: 0.16),
                        onSelected: (_) =>
                            setState(() => _statusFilter = 'overdue'),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (!hasVisibleFiltered)
                  FintechEmptyStateMotion(
                    child: _buildEmptyState(context, palette),
                  )
                else
                  ...filtered.asMap().entries.map(
                    (e) => AnimatedDeletableItem(
                      isDeleted: _pendingDelete?.id == e.value.id,
                      child: AnimatedEntrance(
                        index: e.key,
                        child: _buildRefundCard(context, palette, e.value),
                      ),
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
          if (_pendingDelete != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 18,
              child: Center(
                child: UndoDeleteBanner(
                  key: ValueKey('refund_undo_$_undoToken'),
                  duration: const Duration(seconds: 4),
                  message: AppLocalizations.of(context)
                      .refundUndoDeleted(_pendingDelete!.source),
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

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        backgroundColor: palette.background,
        elevation: 0,
        title: Text(AppLocalizations.of(context).refundTrackerTitle),
        actions: [
          IconButton(
            tooltip: AppLocalizations.of(context).addRefundLabel,
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () => _openRefundForm(),
          ),
        ],
      ),
      body: withUndo,
    );
  }

  Widget _buildDuplicateMonthlySection(
    BuildContext context,
    ThemePalette palette,
    DuplicateRefundMonthlySummary dup,
  ) {
    final theme = Theme.of(context);
    final localizations = AppLocalizations.of(context);
    final hasAny = dup.totalEntries > 0;
    final monthLabel = MaterialLocalizations.of(context)
        .formatMonthYear(DateTime(dup.year, dup.month));
    final etaText = dup.earliestPendingEta == null
        ? localizations.refundDefaultEtaDays(7)
        : localizations.refundEtaDate(_fmtDate(dup.earliestPendingEta!));

    Widget metricTile(String label, String value, String sub, Color color) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: theme.colorScheme.outline.withValues(alpha: 0.28),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: color,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              sub,
              style: TextStyle(
                fontSize: 10.5,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color:
              (dup.overdueCount > 0 ? const Color(0xFFDC2626) : palette.accent)
                  .withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.content_copy_rounded,
                    size: 18,
                    color: palette.accent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Duplicate Charges & Refunds',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: palette.accent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      monthLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: palette.accent,
                      ),
                    ),
                  ),
                  if (dup.overdueCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDC2626).withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        localizations.refundOverdueCount(dup.overdueCount),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFDC2626),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (!hasAny)
            Text(
              localizations.refundNoDuplicatesMonth(monthLabel),
              style: TextStyle(
                fontSize: 12,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final cols = constraints.maxWidth >= 680 ? 4 : 2;
                final spacing = 8.0;
                final width =
                    (constraints.maxWidth - spacing * (cols - 1)) / cols;
                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: [
                    SizedBox(
                      width: width,
                      child: metricTile(
                        localizations.refundDuplicateEvents,
                        '${dup.duplicateEventCount}',
                        localizations.refundExtraChargeCount(dup.totalEntries),
                        palette.accent,
                      ),
                    ),
                    SizedBox(
                      width: width,
                      child: metricTile(
                        localizations.refundExtraDeducted,
                        _fmtAmount(dup.totalExtraDeducted),
                        localizations.refundThisMonth,
                        const Color(0xFFE16D55),
                      ),
                    ),
                    SizedBox(
                      width: width,
                      child: metricTile(
                        localizations.refundRefundReceived,
                        _fmtAmount(dup.refundReceivedAmount),
                        localizations.refundSettledCount(
                          dup.refundReceivedCount,
                        ),
                        const Color(0xFF10B981),
                      ),
                    ),
                    SizedBox(
                      width: width,
                      child: metricTile(
                        localizations.refundPendingRefund,
                        _fmtAmount(dup.pendingRefundAmount),
                        localizations.refundPendingCountEta(
                          dup.pendingRefundCount,
                          etaText,
                        ),
                        dup.overdueCount > 0
                            ? const Color(0xFFDC2626)
                            : const Color(0xFFF59E0B),
                      ),
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildSummaryDashboard(
    BuildContext context,
    ThemePalette palette,
    RefundPortfolioSummary summary,
  ) {
    final theme = Theme.of(context);
    final localizations = AppLocalizations.of(context);
    final items = [
      (
        label: localizations.refundTotalExpected,
        numValue: summary.totalExpected,
        format: (double v) => _fmtAmount(v),
        sub: localizations.refundPendingSettled(
          summary.pendingCount,
          summary.receivedCount,
        ),
        color: palette.accent,
      ),
      (
        label: localizations.refundTotalTimeBlocked,
        numValue: summary.totalDaysBlocked.toDouble(),
        format: (double v) => localizations.refundDaysBlocked(v.round()),
        sub: localizations.refundAcrossTrackerEntries(_records.length),
        color: const Color(0xFFF59E0B),
      ),
      (
        label: localizations.refundTotalReceived,
        numValue: summary.totalReceived,
        format: (double v) => _fmtAmount(v),
        sub: localizations.refundInformationalUnlessLogged,
        color: const Color(0xFF10B981),
      ),
      (
        label: localizations.refundTotalEstimatedInterest,
        numValue: summary.totalEstimatedInterest,
        format: (double v) => _fmtAmount(v),
        sub: localizations.refundInstitutionOpportunityCost,
        color: palette.chart,
      ),
      (
        label: localizations.refundNetDifference,
        numValue: summary.totalDifference,
        format: (double v) => '${v >= 0 ? '+' : ''}${_fmtAmount(v)}',
        sub: localizations.refundActualVsExpectedInterest,
        color: summary.totalDifference >= 0
            ? const Color(0xFF10B981)
            : const Color(0xFFEF4444),
      ),
    ];

    return LayoutBuilder(
      builder: (ctx, constraints) {
        final wide = constraints.maxWidth >= 680;
        final cardWidth = wide
            ? (constraints.maxWidth - 20) / 3
            : (constraints.maxWidth - 10) / 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: items.asMap().entries.map((entry) {
            final item = entry.value;
            return SizedBox(
              width: cardWidth,
              child: ScrollReveal(
                index: entry.key,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: palette.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: theme.colorScheme.outline.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.label,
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
                        child: AnimatedMetricValue(
                          value: item.numValue,
                          builder: (context, v) => Text(
                            item.format(v),
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              color: item.color,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.sub,
                        style: TextStyle(
                          fontSize: 11,
                          color: theme.colorScheme.onSurfaceVariant,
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
    );
  }

  Widget _buildRateBanner(BuildContext context, ThemePalette palette) {
    final theme = Theme.of(context);
    final localizations = AppLocalizations.of(context);
    final quote = _rateQuote;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.35),
        ),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.percent_rounded, color: palette.accent, size: 20),
                const SizedBox(width: 10),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        localizations.refundReferenceRate(
                          (quote?.annualRatePercent ?? 6.0).toStringAsFixed(2),
                        ),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        quote == null
                            ? localizations.refundDefaultBenchmarkAsOf(
                                _fmtDateTime(DateTime.now()),
                              )
                            : localizations.refundSourceAsOf(
                                quote.sourceLabel,
                                _fmtDateTime(quote.fetchedAt),
                              ),
                        style: TextStyle(
                          fontSize: 11.5,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              OutlinedButton.icon(
                onPressed: _fetchingRate ? null : _fetchPublicRate,
                icon: _fetchingRate
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.public, size: 16),
                label: Text(AppLocalizations.of(context).fetchPublicRateLabel),
              ),
              OutlinedButton.icon(
                onPressed: _editDefaultRate,
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: Text(AppLocalizations.of(context).editRateLabel),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, ThemePalette palette) {
    final theme = Theme.of(context);
    final localizations = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 42,
            color: palette.accent.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 10),
          Text(
            localizations.refundNoEntriesTitle,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            localizations.refundNoEntriesDescription,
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

  Widget _buildRefundCard(
    BuildContext context,
    ThemePalette palette,
    RefundRecord r,
  ) {
    final theme = Theme.of(context);
    final localizations = AppLocalizations.of(context);
    final days = r.daysBlocked();
    final interest = r.estimatedInterest();
    final finalExpected = r.finalExpectedAmount();
    final diff = r.differenceVsExpectedWithInterest();
    final received = r.isReceived;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.source,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      r.reason,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color:
                      (received
                              ? const Color(0xFF10B981)
                              : const Color(0xFFF59E0B))
                          .withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  received
                      ? localizations.refundReceivedStatus
                      : localizations.refundPendingStatus,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: received
                        ? const Color(0xFF10B981)
                        : const Color(0xFFF59E0B),
                  ),
                ),
              ),
            ],
          ),
          if (r.isDuplicateCharge) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: palette.accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Duplicate',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: palette.accent,
                    ),
                  ),
                ),
                if (r.isOverdue())
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDC2626).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'Overdue',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFDC2626),
                      ),
                    ),
                  ),
                Text(
                  received
                      ? localizations.refundRecoveredDuplicate
                      : (r.isOverdue()
                            ? localizations.refundStatusExpectedBy(
                                _fmtDate(r.effectiveEtaDate),
                                r.daysOverdue(),
                              )
                            : localizations.refundExpectedEta(
                                _fmtDate(r.effectiveEtaDate),
                              )),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: r.isOverdue()
                        ? const Color(0xFFDC2626)
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (r.utrRef != null && r.utrRef!.isNotEmpty)
                  Text(
                    localizations.refundUtr(r.utrRef!),
                    style: TextStyle(
                      fontSize: 11.5,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 14,
            runSpacing: 8,
            children: [
              _detailChip(
                localizations.refundBlockedDateLabel,
                _fmtDate(r.blockedDate),
              ),
              _detailChip(
                localizations.refundDaysBlockedLabel,
                localizations.refundDaysBlocked(days),
              ),
              _detailChip(
                localizations.refundExpectedRefundLabel,
                _fmtAmount(r.expectedAmount),
              ),
              _detailChip(
                localizations.refundInterestAtRate(
                  r.annualInterestRate.toStringAsFixed(2),
                ),
                _fmtAmount(interest),
              ),
              _detailChip(
                localizations.refundFinalExpectedLabel,
                _fmtAmount(finalExpected),
              ),
              if (received && r.receivedDate != null)
                _detailChip(
                  localizations.refundReceivedDateLabel,
                  _fmtDate(r.receivedDate!),
                ),
              if (received && r.actualReceivedAmount != null)
                _detailChip(
                  localizations.refundActualReceivedLabel,
                  _fmtAmount(r.actualReceivedAmount!),
                ),
              if (diff != null)
                _detailChip(
                  localizations.refundDifferenceLabel,
                  '${diff >= 0 ? '+' : ''}${_fmtAmount(diff)}',
                  valueColor: diff >= 0
                      ? const Color(0xFF10B981)
                      : const Color(0xFFEF4444),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            localizations.refundRateBasis(r.interestSource),
            style: TextStyle(
              fontSize: 11,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (r.displayNotes != null && r.displayNotes!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              localizations.refundNote(r.displayNotes!),
              style: TextStyle(
                fontSize: 11.5,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (!received)
                FilledButton.tonalIcon(
                  onPressed: () =>
                      _openRefundForm(existing: r, forceReceivedMode: true),
                  icon: const Icon(Icons.check_circle_outline, size: 16),
                  label: Text(AppLocalizations.of(context).markReceivedLabel),
                ),
              OutlinedButton.icon(
                onPressed: () => _openRefundForm(existing: r),
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: Text(AppLocalizations.of(context).edit),
              ),
              TextButton.icon(
                onPressed: () => _deleteEntry(r),
                icon: Icon(
                  Icons.delete_outline,
                  size: 16,
                  color: theme.colorScheme.error,
                ),
                label: Text(
                  localizations.delete,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _detailChip(String label, String value, {Color? valueColor}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}
