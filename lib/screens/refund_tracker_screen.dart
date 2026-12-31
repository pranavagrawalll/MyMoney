import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/page_tutorial.dart';
import 'package:mymoney/models/refund_record.dart';
import 'package:mymoney/repositories/refund_repository.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';
import 'package:mymoney/services/refund_interest_service.dart';
import 'package:mymoney/services/refund_mode_preferences.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/utils/currency_formatter.dart';
import 'package:mymoney/widgets/app_animations.dart';
import 'package:mymoney/widgets/from_transactions_picker.dart';
import 'package:mymoney/widgets/page_tutorial_overlay.dart';
import 'package:mymoney/widgets/undo_delete_toast.dart';
import 'package:url_launcher/url_launcher.dart';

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
  RefundTrackingMode _trackingMode = RefundModePreferences.instance.mode;
  RefundRecord? _pendingDelete;
  int _undoToken = 0;

  bool get _isRbiMode => _trackingMode.isRbiProtection;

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
    RefundModePreferences.instance.addListener(_onModePreferenceChanged);
    _loadData();
  }

  @override
  void dispose() {
    RefundModePreferences.instance.removeListener(_onModePreferenceChanged);
    if (_pendingDelete != null) {
      unawaited(_commitPendingDelete(_pendingDelete!, reload: false));
    }
    if (_ownsInterestService) {
      _interestService.close();
    }
    super.dispose();
  }

  void _onModePreferenceChanged() {
    if (!mounted) return;
    setState(() {
      _trackingMode = RefundModePreferences.instance.mode;
      if (!_isRbiMode && _statusFilter == 'overdue') {
        final hasDupOverdue = _records.any((r) => r.isOverdue());
        if (!hasDupOverdue) _statusFilter = 'All';
      }
    });
  }

  Future<void> _setTrackingMode(RefundTrackingMode mode) async {
    setState(() {
      _trackingMode = mode;
      if (!mode.isRbiProtection && _statusFilter == 'overdue') {
        final hasDupOverdue = _records.any((r) => r.isOverdue());
        if (!hasDupOverdue) _statusFilter = 'All';
      }
    });
    await RefundModePreferences.instance.setMode(mode);
    CloudSyncService.instance.notifyLocalChange();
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
        RefundModePreferences.instance.load(),
      ]);
      if (!mounted) return;
      setState(() {
        _records = results[0] as List<RefundRecord>;
        _rateQuote = results[1] as ReferenceInterestRateQuote;
        _trackingMode = RefundModePreferences.instance.mode;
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

  String _fmtInr(double v) =>
      CurrencyFormatter.format(v, currency: '₹', decimals: 0);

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
    String? sourceTransactionId = existing?.sourceTransactionId;
    String? selectedAccountId = widget.accounts.isNotEmpty
        ? widget.accounts.first.id
        : null;
    RbiTransactionType? selectedRbiType = existing?.rbiTransactionType;
    final showRbiSelector = _isRbiMode || existing?.rbiTransactionType != null;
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

            final sheetBody = Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.9,
                ),
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
                decoration: LiquidGlassScope.of(ctx)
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
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        key: const ValueKey('refund_from_transactions_btn'),
                        icon: const Icon(Icons.receipt_long_rounded, size: 18),
                        label: const Text('From Transactions'),
                        onPressed: () async {
                          final picked = await showFromTransactionsPicker(
                            ctx,
                            title: 'Link Refund to Transaction',
                            currency: widget.currency,
                            accentColor: palette.accent,
                          );
                          if (picked == null) return;
                          setModalState(() {
                            sourceTransactionId = picked.id;
                            sourceCtrl.text = picked.title;
                            expectedCtrl.text = picked.amount.toStringAsFixed(2);
                            blockedDate = picked.date;
                            if (reasonCtrl.text.trim().isEmpty) {
                              reasonCtrl.text =
                                  'Refund for ${picked.category} transaction';
                            }
                            if (picked.accountId != null &&
                                widget.accounts
                                    .any((a) => a.id == picked.accountId)) {
                              selectedAccountId = picked.accountId;
                            }
                            alsoCreditLedger = true;
                          });
                        },
                      ),
                      const SizedBox(height: 10),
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
                      if (showRbiSelector) ...[
                        DropdownButtonFormField<String>(
                          key: const ValueKey('refund_rbi_tx_type_dropdown'),
                          initialValue:
                              selectedRbiType?.storageKey ?? '__rbi_none__',
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: AppLocalizations.of(ctx).rbiTxTypeLabel,
                            border: const OutlineInputBorder(),
                            prefixIcon: const Icon(
                              Icons.shield_outlined,
                              size: 18,
                            ),
                          ),
                          items: [
                            DropdownMenuItem<String>(
                              value: '__rbi_none__',
                              child: Text(
                                AppLocalizations.of(ctx).rbiTxTypeNone,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            DropdownMenuItem<String>(
                              enabled: false,
                              value: '__rbi_hdr_t1__',
                              child: Text(
                                AppLocalizations.of(ctx).rbiGroupT1,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: palette.accent,
                                ),
                              ),
                            ),
                            ...RbiTransactionType.values
                                .where((t) => t.deadlineDays == 1)
                                .map(
                                  (t) => DropdownMenuItem<String>(
                                    value: t.storageKey,
                                    child: Text(
                                      _rbiTypeLabel(ctx, t),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                            DropdownMenuItem<String>(
                              enabled: false,
                              value: '__rbi_hdr_t5__',
                              child: Text(
                                AppLocalizations.of(ctx).rbiGroupT5,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: palette.accent,
                                ),
                              ),
                            ),
                            ...RbiTransactionType.values
                                .where((t) => t.deadlineDays == 5)
                                .map(
                                  (t) => DropdownMenuItem<String>(
                                    value: t.storageKey,
                                    child: Text(
                                      _rbiTypeLabel(ctx, t),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                          ],
                          onChanged: (val) => setModalState(() {
                            selectedRbiType =
                                (val == null || val.startsWith('__rbi_'))
                                ? null
                                : RbiTransactionType.fromStorageKey(val);
                          }),
                        ),
                        const SizedBox(height: 10),
                      ],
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
                            if (showRbiSelector && selectedRbiType != null) ...[
                              Builder(
                                builder: (previewCtx) {
                                  final previewRec = RefundRecord(
                                    id: 'preview',
                                    source: 'preview',
                                    reason: 'preview',
                                    expectedAmount: parsedExpected > 0
                                        ? parsedExpected
                                        : 0.0,
                                    blockedDate: blockedDate,
                                    annualInterestRate: parsedRate,
                                    receivedDate: isReceived
                                        ? receivedDate
                                        : null,
                                    status: isReceived ? 'received' : 'pending',
                                    rbiTransactionType: selectedRbiType,
                                  );
                                  final due = previewRec.rbiDueDate!;
                                  final overdueDays = previewRec
                                      .rbiOverdueDays();
                                  final estComp = previewRec
                                      .rbiEstimatedCompensation();
                                  final rbiExpectedRefund = previewRec
                                      .effectiveExpectedRefund();
                                  final rbiSimpleInterest = previewRec
                                      .estimatedInterest();
                                  final rbiCompoundInterest = previewRec
                                      .compoundInterestOnIncreasingDailyAmount();
                                  final statusInfo = _rbiStatusDisplay(
                                    previewCtx,
                                    previewRec,
                                    palette,
                                  );
                                  final l10n = AppLocalizations.of(previewCtx);
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Expected Refund (incl. RBI comp, no interest): ${_fmtAmount(rbiExpectedRefund)}',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Est. Interest (on Original Amount ${_fmtAmount(parsedExpected > 0 ? parsedExpected : 0.0)}): ${_fmtAmount(rbiSimpleInterest)}',
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Compound Interest (on Increasing Daily Amount): ${_fmtAmount(rbiCompoundInterest)}',
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                      const SizedBox(height: 8),
                                      Divider(
                                        height: 1,
                                        color: palette.accent.withValues(
                                          alpha: 0.18,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 4,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Text(
                                            '${l10n.rbiDueDateLabel}: ${_fmtDate(due)} (T+${selectedRbiType!.deadlineDays})',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: statusInfo.color
                                                  .withValues(alpha: 0.14),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              statusInfo.label,
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: statusInfo.color,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (overdueDays > 0) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          '${l10n.rbiEstCompensationLabel}: ${l10n.rbiEstCompensationValue(_fmtInr(estComp), overdueDays)}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFFDC2626),
                                          ),
                                        ),
                                      ],
                                    ],
                                  );
                                },
                              ),
                            ] else ...[
                              Text(
                                AppLocalizations.of(context)
                                    .refundPreviewInterestAndExpected(
                                      _fmtAmount(previewInterest),
                                      _fmtAmount(previewFinalExpected),
                                    ),
                                style: const TextStyle(fontSize: 12.5),
                              ),
                            ],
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
                              refundType:
                                  existing?.refundType ??
                                  RefundRecord.typeGeneral,
                              sourceTransactionId: sourceTransactionId,
                              expectedEtaDate: existing?.expectedEtaDate,
                              utrRef: existing?.utrRef,
                              detectionSource: existing?.detectionSource,
                              duplicateGroupId: existing?.duplicateGroupId,
                              rbiTransactionType: showRbiSelector
                                  ? selectedRbiType
                                  : existing?.rbiTransactionType,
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
              );
            final liquidGlass = LiquidGlassScope.of(ctx);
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
    final rbiSummary = RbiRefundSummary.fromRecords(visibleRecords);
    final duplicateCount = visibleRecords
        .where((r) => r.isDuplicateCharge)
        .length;
    final overdueFilterCount = _isRbiMode
        ? visibleRecords
              .where(
                (r) =>
                    r.isOverdue() || r.rbiStatus() == RbiRefundStatus.overdue,
              )
              .length
        : dupSummary.overdueCount;
    final filtered = _records.where((r) {
      if (_statusFilter == 'All') return true;
      if (_statusFilter == 'duplicates') return r.isDuplicateCharge;
      if (_statusFilter == 'overdue') {
        return r.isOverdue() ||
            (_isRbiMode && r.rbiStatus() == RbiRefundStatus.overdue);
      }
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
                    TutorialAnchor(
                      id: 'refund.add',
                      child: ElevatedButton.icon(
                        onPressed: () => _openRefundForm(),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: Text(AppLocalizations.of(context).addRefundLabel),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: palette.accent,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TutorialAnchor(
                  id: 'refund.mode',
                  child: _buildModeSwitcher(context, palette),
                ),
                const SizedBox(height: 14),
                TutorialAnchor(
                  id: 'refund.summary',
                  child: _buildSummaryDashboard(context, palette, summary),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: _isRbiMode
                      ? Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: _buildRbiSummarySection(
                            context,
                            palette,
                            rbiSummary,
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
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
                    if (overdueFilterCount > 0)
                      ChoiceChip(
                        label: Text(
                          AppLocalizations.of(
                            context,
                          ).refundFilterOverdueCount(overdueFilterCount),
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
                const SizedBox(height: 18),
                Container(
                  key: const ValueKey('rbi_complaint_card'),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF991B1B),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF991B1B).withValues(alpha: 0.25),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.gavel_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'No proper refund received',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'File an official grievance on the RBI Complaint Management System (CMS).',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        key: const ValueKey('rbi_complaint_button'),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF991B1B),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                          ),
                        ),
                        onPressed: () async {
                          final messenger = ScaffoldMessenger.of(context);
                          final uri = Uri.parse('https://cms.rbi.org.in/');
                          final launched = await launchUrl(
                            uri,
                            mode: LaunchMode.externalApplication,
                          );
                          if (!launched && mounted) {
                            messenger.showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Open https://cms.rbi.org.in/ in your browser.',
                                ),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.open_in_new_rounded, size: 16),
                        label: const Text('RBI Complaint'),
                      ),
                    ],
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
                pageKey: PageTutorials.refundTrackerKey,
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

    final liquidGlass = LiquidGlassScope.of(context);
    return Scaffold(
      backgroundColor: liquidGlass ? Colors.transparent : palette.background,
      appBar: AppBar(
        backgroundColor: liquidGlass ? null : palette.background,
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

  String _rbiTypeLabel(BuildContext context, RbiTransactionType type) {
    final l10n = AppLocalizations.of(context);
    switch (type) {
      case RbiTransactionType.upiP2p:
        return l10n.rbiTxTypeUpiP2p;
      case RbiTransactionType.imps:
        return l10n.rbiTxTypeImps;
      case RbiTransactionType.cardToCard:
        return l10n.rbiTxTypeCardToCard;
      case RbiTransactionType.upiMerchant:
        return l10n.rbiTxTypeUpiMerchant;
      case RbiTransactionType.atmCash:
        return l10n.rbiTxTypeAtmCash;
      case RbiTransactionType.cardPosEcom:
        return l10n.rbiTxTypeCardPosEcom;
    }
  }

  ({String label, String detail, Color color, IconData icon}) _rbiStatusDisplay(
    BuildContext context,
    RefundRecord r,
    ThemePalette palette,
  ) {
    final l10n = AppLocalizations.of(context);
    final status = r.rbiStatus() ?? RbiRefundStatus.withinDeadline;
    final remaining = r.rbiDaysRemaining() ?? 0;
    final overdueDays = r.rbiOverdueDays();

    switch (status) {
      case RbiRefundStatus.withinDeadline:
        final countdown = remaining == 0
            ? l10n.rbiDueToday
            : remaining == 1
            ? l10n.rbiDueTomorrow
            : l10n.rbiDaysLeft(remaining);
        return (
          label: l10n.rbiStatusWithinDeadline,
          detail: countdown,
          color: remaining == 0 ? const Color(0xFFD97706) : palette.accent,
          icon: Icons.schedule_rounded,
        );
      case RbiRefundStatus.overdue:
        return (
          label: l10n.rbiStatusOverdue,
          detail: l10n.rbiDaysOverdueCount(overdueDays),
          color: const Color(0xFFDC2626),
          icon: Icons.warning_amber_rounded,
        );
      case RbiRefundStatus.refundedOnTime:
        return (
          label: l10n.rbiStatusRefundedOnTime,
          detail: '',
          color: const Color(0xFF10B981),
          icon: Icons.check_circle_rounded,
        );
      case RbiRefundStatus.refundedLate:
        return (
          label: l10n.rbiStatusRefundedLate(overdueDays),
          detail: '',
          color: const Color(0xFFD97706),
          icon: Icons.history_rounded,
        );
    }
  }

  Widget _buildModeSwitcher(BuildContext context, ThemePalette palette) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final liquidGlass = LiquidGlassScope.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: liquidGlass
            ? palette.card.withValues(alpha: isDark ? 0.24 : 0.28)
            : palette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: (_isRbiMode ? palette.accent : theme.colorScheme.outline)
              .withValues(alpha: _isRbiMode ? 0.42 : 0.28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<RefundTrackingMode>(
              key: const ValueKey('refund_mode_segmented_toggle'),
              segments: [
                ButtonSegment<RefundTrackingMode>(
                  value: RefundTrackingMode.standard,
                  icon: const Icon(Icons.receipt_long_outlined, size: 16),
                  label: Text(l10n.refundModeStandardLabel),
                ),
                ButtonSegment<RefundTrackingMode>(
                  value: RefundTrackingMode.rbiProtection,
                  icon: const Icon(Icons.shield_outlined, size: 16),
                  label: Text(l10n.refundModeRbiLabel),
                ),
              ],
              selected: {_trackingMode},
              onSelectionChanged: (selection) =>
                  _setTrackingMode(selection.first),
            ),
          ),
          const SizedBox(height: 8),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Row(
              key: ValueKey(_trackingMode),
              children: [
                Icon(
                  _isRbiMode
                      ? Icons.verified_user_outlined
                      : Icons.info_outline_rounded,
                  size: 14,
                  color: _isRbiMode
                      ? palette.accent
                      : theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _isRbiMode
                        ? l10n.refundModeRbiSubtitle
                        : l10n.refundModeStandardSubtitle,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRbiSummarySection(
    BuildContext context,
    ThemePalette palette,
    RbiRefundSummary rbi,
  ) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final liquidGlass = LiquidGlassScope.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final hasOverdue = rbi.overdueCount > 0;
    final borderColor = hasOverdue ? const Color(0xFFDC2626) : palette.accent;

    Widget tile(String label, String value, Color color) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: liquidGlass
              ? theme.colorScheme.surface.withValues(
                  alpha: isDark ? 0.22 : 0.26,
                )
              : theme.colorScheme.surface,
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
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: liquidGlass
            ? palette.card.withValues(alpha: isDark ? 0.24 : 0.28)
            : palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.verified_user_rounded,
                size: 18,
                color: borderColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.rbiSummaryTitle,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      l10n.rbiSummarySubtitle,
                      style: TextStyle(
                        fontSize: 11,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (rbi.untaggedCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    l10n.rbiUntaggedCount(rbi.untaggedCount),
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 680 ? 4 : 2;
              const spacing = 8.0;
              final width =
                  (constraints.maxWidth - spacing * (cols - 1)) / cols;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  SizedBox(
                    width: width,
                    child: tile(
                      l10n.rbiSummaryTotalComp,
                      _fmtInr(rbi.totalEstimatedCompensation),
                      rbi.totalEstimatedCompensation > 0
                          ? const Color(0xFFDC2626)
                          : const Color(0xFF10B981),
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: tile(
                      l10n.rbiSummaryOverdue,
                      '${rbi.overdueCount}',
                      rbi.overdueCount > 0
                          ? const Color(0xFFDC2626)
                          : theme.colorScheme.onSurface,
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: tile(
                      l10n.rbiSummaryWithinDeadline,
                      '${rbi.withinDeadlineCount}',
                      palette.accent,
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: tile(
                      l10n.rbiSummaryLateSettled,
                      '${rbi.refundedLateCount}',
                      rbi.refundedLateCount > 0
                          ? const Color(0xFFD97706)
                          : theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              );
            },
          ),
          if (rbi.untaggedCount > 0) ...[
            const SizedBox(height: 8),
            Text(
              l10n.rbiUntaggedHint,
              style: TextStyle(
                fontSize: 11.5,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRbiCardPanel(
    BuildContext context,
    ThemePalette palette,
    RefundRecord r,
  ) {
    final type = r.rbiTransactionType;
    final due = r.rbiDueDate;
    if (type == null || due == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final statusInfo = _rbiStatusDisplay(context, r, palette);
    final overdueDays = r.rbiOverdueDays();
    final comp = r.rbiEstimatedCompensation();

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: statusInfo.color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: statusInfo.color.withValues(alpha: 0.28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusInfo.color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusInfo.icon, size: 13, color: statusInfo.color),
                    const SizedBox(width: 4),
                    Text(
                      statusInfo.detail.isEmpty
                          ? statusInfo.label
                          : '${statusInfo.label} • ${statusInfo.detail}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: statusInfo.color,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _rbiTypeLabel(context, type),
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _detailChip(
                l10n.rbiDueDateLabel,
                _fmtDate(due),
              ),
              if (overdueDays > 0)
                _detailChip(
                  l10n.rbiEstCompensationLabel,
                  l10n.rbiEstCompensationValue(_fmtInr(comp), overdueDays),
                  valueColor: r.isReceived
                      ? const Color(0xFFD97706)
                      : const Color(0xFFDC2626),
                ),
            ],
          ),
          const SizedBox(height: 8),
          _RbiInterestBreakdownDropdown(
            key: ValueKey('rbi_interest_breakdown_${r.id}'),
            record: r,
            palette: palette,
            formatAmount: _fmtAmount,
          ),
          const SizedBox(height: 6),
          Text(
            l10n.rbiDisclaimerNote(type.deadlineDays),
            style: TextStyle(
              fontSize: 10.5,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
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

    final liquidGlass = LiquidGlassScope.of(context);
    final isDark = theme.brightness == Brightness.dark;
    Widget metricTile(String label, String value, String sub, Color color) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: liquidGlass
              ? theme.colorScheme.surface.withValues(
                  alpha: isDark ? 0.22 : 0.26,
                )
              : theme.colorScheme.surface,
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
        color: liquidGlass
            ? palette.card.withValues(alpha: isDark ? 0.24 : 0.28)
            : palette.card,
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
                    color: LiquidGlassScope.of(context)
                        ? palette.card.withValues(
                            alpha: theme.brightness == Brightness.dark
                                ? 0.24
                                : 0.28,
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
        color: LiquidGlassScope.of(context)
            ? palette.card.withValues(
                alpha: theme.brightness == Brightness.dark ? 0.24 : 0.28,
              )
            : palette.card,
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
    final effectiveExpected = r.effectiveExpectedRefund();
    final finalExpected = r.finalExpectedAmount();
    final diff = r.differenceVsExpectedWithInterest();
    final received = r.isReceived;
    final isRbi = r.isRbiTracked;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: LiquidGlassScope.of(context)
            ? palette.card.withValues(
                alpha: theme.brightness == Brightness.dark ? 0.24 : 0.28,
              )
            : palette.card,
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
          if (isRbi)
            _buildRbiCardPanel(context, palette, r),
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
              if (isRbi) ...[
                _detailChip(
                  'Original Amount',
                  _fmtAmount(r.expectedAmount),
                ),
                _detailChip(
                  localizations.refundInterestAtRate(
                    r.annualInterestRate.toStringAsFixed(2),
                  ),
                  _fmtAmount(interest),
                ),
                _detailChip(
                  localizations.refundExpectedRefundLabel,
                  _fmtAmount(effectiveExpected),
                  valueColor: palette.accent,
                ),
              ] else ...[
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
              ],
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

class _RbiInterestBreakdownDropdown extends StatefulWidget {
  final RefundRecord record;
  final ThemePalette palette;
  final String Function(double) formatAmount;

  const _RbiInterestBreakdownDropdown({
    super.key,
    required this.record,
    required this.palette,
    required this.formatAmount,
  });

  @override
  State<_RbiInterestBreakdownDropdown> createState() =>
      _RbiInterestBreakdownDropdownState();
}

class _RbiInterestBreakdownDropdownState
    extends State<_RbiInterestBreakdownDropdown> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final r = widget.record;
    final fmt = widget.formatAmount;
    final days = r.daysBlocked();
    final comp = r.rbiEstimatedCompensation();
    final expectedRefund = r.effectiveExpectedRefund();
    final simpleInterest = r.estimatedInterest();
    final compoundInterest = r.compoundInterestOnIncreasingDailyAmount();
    final rateLabel = r.annualInterestRate.toStringAsFixed(2);
    final referenceTotalWithCompound = expectedRefund + compoundInterest;

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: widget.palette.accent.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.calculate_outlined,
                    size: 16,
                    color: widget.palette.accent,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Interest & Daily Compounding Breakdown',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                  Text(
                    fmt(compoundInterest),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: widget.palette.chart,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Divider(
                    height: 1,
                    color: theme.colorScheme.outline.withValues(alpha: 0.22),
                  ),
                  const SizedBox(height: 8),
                  _breakdownRow(
                    theme,
                    label:
                        'Est. Interest (on Original Amount ${fmt(r.expectedAmount)})',
                    sublabel: '$rateLabel% p.a. simple • ${days}d',
                    value: fmt(simpleInterest),
                    valueColor: theme.colorScheme.onSurface,
                  ),
                  const SizedBox(height: 8),
                  _breakdownRow(
                    theme,
                    label: 'Compound Interest (on Increasing Daily Amount)',
                    sublabel:
                        '$rateLabel% p.a. daily compounded • ${fmt(r.expectedAmount)} → ${fmt(expectedRefund)}',
                    value: fmt(compoundInterest),
                    valueColor: widget.palette.chart,
                  ),
                  const SizedBox(height: 8),
                  Divider(
                    height: 1,
                    color: theme.colorScheme.outline.withValues(alpha: 0.18),
                  ),
                  const SizedBox(height: 6),
                  _breakdownRow(
                    theme,
                    label: 'Expected Refund (no interest added)',
                    sublabel: comp > 0
                        ? '${fmt(r.expectedAmount)} + ${fmt(comp)} RBI compensation'
                        : 'Original blocked amount',
                    value: fmt(expectedRefund),
                    valueColor: widget.palette.accent,
                    bold: true,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Reference incl. daily compound interest: ${fmt(referenceTotalWithCompound)}',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 200),
          ),
        ],
      ),
    );
  }

  Widget _breakdownRow(
    ThemeData theme, {
    required String label,
    required String sublabel,
    required String value,
    required Color valueColor,
    bool bold = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                sublabel,
                style: TextStyle(
                  fontSize: 10.5,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
