import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/refund_record.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/repositories/refund_repository.dart';
import 'package:mymoney/screens/calendar_screen.dart';
import 'package:mymoney/services/duplicate_detection_service.dart';
import 'package:mymoney/services/notification_transaction_parser.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/utils/currency_formatter.dart';
import 'package:mymoney/utils/fuzzy_search.dart';
import 'package:mymoney/utils/transaction_selection_logic.dart';
import 'package:mymoney/widgets/app_animations.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:mymoney/widgets/page_tutorial_overlay.dart';
import 'package:mymoney/widgets/transaction_tile.dart';
import 'package:mymoney/widgets/transactions_account_layouts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TransactionsScreen extends StatefulWidget {
  final List<Transaction> allTransactions;
  final List<FinanceAccount> accounts;
  final ThemePalette palette;
  final String currency;
  final bool isLoading;
  final String? loadError;
  final VoidCallback onRetry;
  final VoidCallback onImportStatement;
  final VoidCallback onTransfer;
  final VoidCallback onAddTransaction;
  final VoidCallback? onScanBill;
  final Future<void> Function(Transaction) onEditEmergency;
  final Future<void> Function(Transaction) onDeleteTransaction;
  final Future<void> Function(List<String> ids) onDeleteManyTransactions;
  final String? initialSearchQuery;
  final VoidCallback? onOpenRefunds;
  final VoidCallback? onOpenLending;
  final VoidCallback? onOpenSafekeeping;
  final RefundRepository? refundRepository;
  final bool duplicateTrackerEnabled;

  const TransactionsScreen({
    super.key,
    required this.allTransactions,
    this.accounts = const [],
    required this.palette,
    this.currency = '₹',
    required this.isLoading,
    required this.loadError,
    required this.onRetry,
    required this.onImportStatement,
    required this.onTransfer,
    required this.onAddTransaction,
    this.onScanBill,
    required this.onEditEmergency,
    required this.onDeleteTransaction,
    required this.onDeleteManyTransactions,
    this.initialSearchQuery,
    this.onOpenRefunds,
    this.onOpenLending,
    this.onOpenSafekeeping,
    this.refundRepository,
    this.duplicateTrackerEnabled = true,
  });

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  static const String _layoutPrefKey = 'mymoney_tx_layout_v1';
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;
  String _searchQuery = '';
  String _viewMode = 'List'; // 'List' | 'Calendar'
  TransactionViewLayout _txLayout = TransactionViewLayout.list;
  String? _activeLayoutAccountId;
  String _typeFilter = 'All';
  String _paymentFilter = 'All';
  String? _categoryFilter;
  String? _accountFilterId;
  DateTimeRange? _dateRangeFilter;
  double? _minAmountFilter;
  double? _maxAmountFilter;
  String? _amountPresetLabel;
  bool _selectionMode = false;
  final Set<String> _selectedIds = {};
  List<RefundRecord> _refundRecords = const [];
  Set<String> _dismissedDupGroups = const {};
  Set<String> _dismissedCreditMatches = const {};
  List<LedgerDuplicateAlert>? _cachedDupAlerts;
  List<RefundCreditMatchAlert>? _cachedCreditMatches;
  List<Transaction>? _lastDupTxRef;
  List<RefundRecord>? _lastDupRefundRef;
  Set<String>? _lastDismissedDupRef;
  Set<String>? _lastDismissedCreditRef;

  // Performance memoization caches to eliminate lag & jank with hundreds of txns.
  List<Transaction>? _lastSummaryTxRef;
  List<FinanceAccount>? _lastSummaryAccRef;
  List<AccountFlowSummary>? _cachedAccountSummaries;
  List<Transaction>? _cachedFiltered;
  String? _lastFilterCacheKey;
  List<Transaction>? _cachedDisplayedVisible;
  String? _lastDisplayedCacheKey;
  List<Object>? _cachedFlattenedRows; // DateTime header or Transaction tile
  Map<DateTime, List<Transaction>>? _cachedGrouped;

  void _ensureDuplicateAlertsCache() {
    if (_cachedDupAlerts != null &&
        _cachedCreditMatches != null &&
        identical(_lastDupTxRef, widget.allTransactions) &&
        identical(_lastDupRefundRef, _refundRecords) &&
        identical(_lastDismissedDupRef, _dismissedDupGroups) &&
        identical(_lastDismissedCreditRef, _dismissedCreditMatches)) {
      return;
    }
    _lastDupTxRef = widget.allTransactions;
    _lastDupRefundRef = _refundRecords;
    _lastDismissedDupRef = _dismissedDupGroups;
    _lastDismissedCreditRef = _dismissedCreditMatches;
    final trackedTxIds = _refundRecords
        .where((r) => r.sourceTransactionId != null)
        .map((r) => r.sourceTransactionId!)
        .toSet();
    _cachedDupAlerts = DuplicateDetectionService.detectLedgerDuplicates(
      widget.allTransactions,
      dismissedGroupIds: _dismissedDupGroups,
      alreadyTrackedTxIds: trackedTxIds,
    );
    _cachedCreditMatches = DuplicateDetectionService.detectRefundCreditMatches(
      transactions: widget.allTransactions,
      refunds: _refundRecords,
      dismissedMatchKeys: _dismissedCreditMatches,
    );
  }

  RefundRepository get _refundRepo =>
      widget.refundRepository ?? RefundRepository();

  Future<void> _loadDuplicateContext() async {
    try {
      final results = await Future.wait([
        _refundRepo.getRefunds(),
        DuplicateDetectionService.loadDismissedGroups(),
        DuplicateDetectionService.loadDismissedCreditMatches(),
      ]);
      if (!mounted) return;
      setState(() {
        _refundRecords = results[0] as List<RefundRecord>;
        _dismissedDupGroups = results[1] as Set<String>;
        _dismissedCreditMatches = results[2] as Set<String>;
      });
    } catch (_) {
      // Safe no-op in isolated widget tests without an initialized DB.
    }
  }

  Future<void> _trackDuplicateAsRefund({
    required Transaction transaction,
    String? groupId,
    String detectionSource = 'auto_detect',
    int extraCount = 1,
  }) async {
    final now = DateTime.now();
    final record = RefundRecord(
      id: 'dup_ref_${now.microsecondsSinceEpoch}',
      source: transaction.title,
      reason: 'Duplicate charge refund ($extraCount extra deduction)',
      expectedAmount: transaction.amount * extraCount,
      blockedDate: transaction.date,
      expectedEtaDate: transaction.date.add(
        const Duration(days: RefundRecord.defaultDuplicateEtaDays),
      ),
      refundType: RefundRecord.typeDuplicateCharge,
      sourceTransactionId: transaction.id,
      utrRef: NotificationTransactionParser.extractUtrRef(transaction.title),
      detectionSource: detectionSource,
      duplicateGroupId: groupId ?? 'manual_${transaction.id}',
      notes: 'Auto-created from MyMoney Duplicate Charge Tracker.',
    );
    await _refundRepo.addRefund(record);
    await _loadDuplicateContext();
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          persist: false,
          duration: const Duration(seconds: 4),
          behavior: SnackBarBehavior.floating,
          content: Text(
            l10n.transactionTrackedDuplicateRefund(
              CurrencyFormatter.formatVisible(
                record.expectedAmount,
                currency: widget.currency,
              ),
            ),
          ),
          action: widget.onOpenRefunds != null
              ? SnackBarAction(
                  label: l10n.transactionViewRefunds,
                  onPressed: widget.onOpenRefunds!,
                )
              : null,
        ),
      );
  }

  Future<void> _markRefundMatched(RefundCreditMatchAlert match) async {
    final updated = match.pendingRefund.copyWith(
      status: 'received',
      receivedDate: match.creditTransaction.date,
      actualReceivedAmount: match.creditTransaction.amount,
    );
    await _refundRepo.updateRefund(updated);
    await _loadDuplicateContext();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(context).transactionMarkedRefunded(
            match.pendingRefund.source,
            CurrencyFormatter.formatVisible(
              match.creditTransaction.amount,
              currency: widget.currency,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _dismissDuplicateAlert(String groupId) async {
    await DuplicateDetectionService.dismissGroup(groupId);
    if (!mounted) return;
    setState(() {
      _dismissedDupGroups = {..._dismissedDupGroups, groupId};
    });
  }

  Future<void> _dismissCreditMatch(RefundCreditMatchAlert match) async {
    await DuplicateDetectionService.dismissCreditMatch(
      match.pendingRefund.id,
      match.creditTransaction.id,
    );
    if (!mounted) return;
    setState(() {
      _dismissedCreditMatches = {
        ..._dismissedCreditMatches,
        '${match.pendingRefund.id}:${match.creditTransaction.id}',
      };
    });
  }

  List<Widget> _buildDuplicateAndRefundBanners(BuildContext context) {
    if (!widget.duplicateTrackerEnabled) {
      return const [];
    }
    if (widget.allTransactions.isEmpty && _refundRecords.isEmpty) {
      return const [];
    }
    _ensureDuplicateAlertsCache();
    final dupAlerts = _cachedDupAlerts!;
    final creditMatches = _cachedCreditMatches!;
    final widgets = <Widget>[];
    final theme = Theme.of(context);

    for (final match in creditMatches.take(2)) {
      widgets.add(
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF10B981).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFF10B981).withValues(alpha: 0.35),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.check_circle_outline_rounded,
                    color: Color(0xFF059669),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      AppLocalizations.of(context)
                          .transactionPendingDuplicateRefundArrived(
                            CurrencyFormatter.formatVisible(
                              match.pendingRefund.expectedAmount,
                              currency: widget.currency,
                            ),
                          ),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  FilledButton.tonal(
                    onPressed: () => _markRefundMatched(match),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF059669),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 40),
                    ),
                    child: Text(
                      AppLocalizations.of(context).transactionMarkRefunded,
                    ),
                  ),
                  TextButton(
                    onPressed: () => _dismissCreditMatch(match),
                    style: TextButton.styleFrom(minimumSize: const Size(0, 40)),
                    child: Text(
                      AppLocalizations.of(context).transactionDismiss,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    for (final alert in dupAlerts.take(2)) {
      widgets.add(
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFFF59E0B).withValues(alpha: 0.4),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: Color(0xFFB45309),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      alert.occurrenceCount == 2
                          ? AppLocalizations.of(context)
                                .transactionPossibleDuplicateTwice(
                                  CurrencyFormatter.formatVisible(
                                    alert.singleAmount,
                                    currency: widget.currency,
                                  ),
                                )
                          : AppLocalizations.of(context)
                                .transactionPossibleDuplicateMultiple(
                                  CurrencyFormatter.formatVisible(
                                    alert.singleAmount,
                                    currency: widget.currency,
                                  ),
                                ),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                AppLocalizations.of(context).transactionDuplicateMerchantReason(
                  alert.merchant,
                  alert.reason,
                ),
                style: TextStyle(
                  fontSize: 11.5,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  FilledButton.tonal(
                    onPressed: () => _trackDuplicateAsRefund(
                      transaction: alert.extraTransactions.first,
                      groupId: alert.groupId,
                      extraCount: alert.extraTransactions.length,
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: widget.palette.accent,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 40),
                    ),
                    child: Text(
                      alert.isAmbiguous
                          ? AppLocalizations.of(context)
                                .transactionChargedTwiceTrackRefund
                          : AppLocalizations.of(context).transactionTrackRefund,
                    ),
                  ),
                  OutlinedButton(
                    onPressed: () => _dismissDuplicateAlert(alert.groupId),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                    ),
                    child: Text(
                      alert.isAmbiguous
                          ? AppLocalizations.of(context)
                                .transactionSamePaymentMerge
                          : AppLocalizations.of(context).transactionDismiss,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    return widgets;
  }

  @override
  void initState() {
    super.initState();
    _loadSavedLayout();
    final q = widget.initialSearchQuery?.trim() ?? '';
    if (q.isNotEmpty) {
      _searchQuery = q;
      _searchController.text = q;
    }
    _loadDuplicateContext();
  }

  @override
  void didUpdateWidget(covariant TransactionsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialSearchQuery != null &&
        widget.initialSearchQuery != oldWidget.initialSearchQuery) {
      final q = widget.initialSearchQuery!.trim();
      _searchQuery = q;
      _searchController.text = q;
    }
    if (oldWidget.allTransactions.length != widget.allTransactions.length) {
      _loadDuplicateContext();
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchInputChanged(String value) {
    _searchDebounce?.cancel();
    if (value.trim().isEmpty) {
      if (_searchQuery.isNotEmpty) {
        setState(() => _searchQuery = '');
      }
      return;
    }
    _searchDebounce = Timer(const Duration(milliseconds: 120), () {
      if (!mounted || value == _searchQuery) return;
      setState(() => _searchQuery = value);
    });
  }

  List<AccountFlowSummary> _getAccountSummariesCached() {
    if (_cachedAccountSummaries != null &&
        identical(_lastSummaryTxRef, widget.allTransactions) &&
        identical(_lastSummaryAccRef, widget.accounts)) {
      return _cachedAccountSummaries!;
    }
    _lastSummaryTxRef = widget.allTransactions;
    _lastSummaryAccRef = widget.accounts;
    _cachedAccountSummaries = buildAccountFlowSummaries(
      accounts: widget.accounts,
      transactions: widget.allTransactions,
    );
    return _cachedAccountSummaries!;
  }

  List<Transaction> _getFilteredCached() {
    final filterKey =
        '${identityHashCode(widget.allTransactions)}|${widget.allTransactions.length}|'
        '$_searchQuery|$_typeFilter|$_paymentFilter|$_categoryFilter|'
        '$_accountFilterId|${_dateRangeFilter?.start.millisecondsSinceEpoch}-'
        '${_dateRangeFilter?.end.millisecondsSinceEpoch}|$_minAmountFilter|$_maxAmountFilter';
    if (_cachedFiltered != null && _lastFilterCacheKey == filterKey) {
      return _cachedFiltered!;
    }
    _lastFilterCacheKey = filterKey;
    _cachedFiltered = _filtered();
    return _cachedFiltered!;
  }

  ({
    List<Transaction> displayed,
    Map<DateTime, List<Transaction>> grouped,
    List<Object> rows,
  })
  _getDisplayedAndRowsCached(
    List<Transaction> visible,
    String? effectiveLayoutAccountId,
  ) {
    final key = '$_lastFilterCacheKey|$effectiveLayoutAccountId|${identityHashCode(visible)}';
    if (_cachedDisplayedVisible != null &&
        _cachedGrouped != null &&
        _cachedFlattenedRows != null &&
        _lastDisplayedCacheKey == key) {
      return (
        displayed: _cachedDisplayedVisible!,
        grouped: _cachedGrouped!,
        rows: _cachedFlattenedRows!,
      );
    }
    final displayed = effectiveLayoutAccountId == null
        ? visible
        : visible.where((tx) {
            if (tx.accountId != null && tx.accountId!.isNotEmpty) {
              return tx.accountId == effectiveLayoutAccountId;
            }
            final activeAcc = widget.accounts.firstWhere(
              (a) => a.id == effectiveLayoutAccountId,
            );
            return tx.method.trim().toLowerCase() ==
                activeAcc.type.trim().toLowerCase();
          }).toList();
    final grouped = <DateTime, List<Transaction>>{};
    for (final tx in displayed) {
      final date = DateTime(tx.date.year, tx.date.month, tx.date.day);
      grouped.putIfAbsent(date, () => []).add(tx);
    }
    final dates = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
    final rows = <Object>[];
    for (final date in dates) {
      rows.add(date);
      rows.addAll(grouped[date]!);
    }
    _lastDisplayedCacheKey = key;
    _cachedDisplayedVisible = displayed;
    _cachedGrouped = grouped;
    _cachedFlattenedRows = rows;
    return (displayed: displayed, grouped: grouped, rows: rows);
  }

  static const List<({String label, double? min, double? max})> _amountPresets =
      [
        (label: 'Under ₹100', min: null, max: 100),
        (label: 'Under ₹500', min: null, max: 500),
        (label: 'Above ₹100', min: 100, max: null),
        (label: 'Above ₹500', min: 500, max: null),
        (label: '₹500 – ₹2,000', min: 500, max: 2000),
        (label: 'Above ₹5,000', min: 5000, max: null),
      ];

  String _formatFilterDate(DateTime date) {
    final l10n = AppLocalizations.of(context);
    final months = [
      l10n.transactionMonthJan,
      l10n.transactionMonthFeb,
      l10n.transactionMonthMar,
      l10n.transactionMonthApr,
      l10n.transactionMonthMay,
      l10n.transactionMonthJun,
      l10n.transactionMonthJul,
      l10n.transactionMonthAug,
      l10n.transactionMonthSep,
      l10n.transactionMonthOct,
      l10n.transactionMonthNov,
      l10n.transactionMonthDec,
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _localizedFilterType(String value) {
    final l10n = AppLocalizations.of(context);
    return switch (value) {
      'All' => l10n.filterAll,
      'Income' => l10n.filterIncome,
      'Expense' => l10n.filterExpense,
      'Transfer' => l10n.filterTransfer,
      'Emergency' => l10n.transactionFilterEmergency,
      'Investment' => l10n.transactionFilterInvestment,
      'Lending' => l10n.lendingTitle,
      'Safekeeping' => l10n.safeKeepingTitle,
      _ => value,
    };
  }

  String _localizedPaymentMode(String value) {
    final l10n = AppLocalizations.of(context);
    return switch (value) {
      'All' => l10n.filterAll,
      'Cash' => l10n.cashLabel,
      'UPI' => l10n.upiLabel,
      'Card' => l10n.cardLabel,
      _ => value,
    };
  }

  String _localizedCategory(String category) => switch (category) {
    'Food' => AppLocalizations.of(context).budgetCategoryFood,
    'Travel' => AppLocalizations.of(context).budgetCategoryTravel,
    'Personal' => AppLocalizations.of(context).budgetCategoryPersonal,
    'Work' => AppLocalizations.of(context).budgetCategoryWork,
    'Bills' => AppLocalizations.of(context).budgetCategoryBills,
    'Shopping' => AppLocalizations.of(context).budgetCategoryShopping,
    'Health' => AppLocalizations.of(context).budgetCategoryHealth,
    'Education' => AppLocalizations.of(context).budgetCategoryEducation,
    'Other' => AppLocalizations.of(context).budgetCategoryOther,
    _ => category,
  };

  String _localizedAmountPreset(String label) {
    final l10n = AppLocalizations.of(context);
    return switch (label) {
      'Under ₹100' => l10n.transactionUnderAmount('100'),
      'Under ₹500' => l10n.transactionUnderAmount('500'),
      'Above ₹100' => l10n.transactionAboveAmount('100'),
      'Above ₹500' => l10n.transactionAboveAmount('500'),
      '₹500 – ₹2,000' => l10n.transactionAmount500To2000,
      'Above ₹5,000' => l10n.transactionAboveAmount('5,000'),
      _ => label,
    };
  }

  Future<void> _loadSavedLayout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = AccountStorageService.instance.scopedPrefKey(_layoutPrefKey);
      final saved = prefs.getString(key);
      if (saved != null && mounted) {
        setState(() {
          _txLayout = TransactionViewLayout.fromId(saved);
        });
      }
    } catch (_) {}
  }

  Future<void> _setTxLayout(TransactionViewLayout next) async {
    setState(() {
      _viewMode = 'List';
      _txLayout = next;
      if (next != TransactionViewLayout.list &&
          _activeLayoutAccountId == null &&
          widget.accounts.isNotEmpty) {
        _activeLayoutAccountId = widget.accounts.first.id;
      }
    });
    _clearSelection();
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = AccountStorageService.instance.scopedPrefKey(_layoutPrefKey);
      await prefs.setString(key, next.id);
    } catch (_) {}
  }

  Future<void> _openLayoutPicker() async {
    final chosen = await showTransactionsLayoutPickerSheet(
      context: context,
      current: _txLayout,
      palette: widget.palette,
    );
    if (chosen != null && mounted) {
      await _setTxLayout(chosen);
    }
  }

  List<String> _availableCategories() {
    final set = <String>{};
    for (final tx in widget.allTransactions) {
      if (tx.category.trim().isNotEmpty) set.add(tx.category.trim());
    }
    final list = set.toList()..sort();
    return list;
  }

  String _accountName(String id) {
    for (final a in widget.accounts) {
      if (a.id == id) return a.name;
    }
    return AppLocalizations.of(context).cardAccountLabel;
  }

  bool _matchesPaymentFilter(Transaction transaction) {
    final method = transaction.method.toLowerCase();
    final account = (transaction.accountName ?? '').toLowerCase();
    final isCashMethod = method.contains('cash');
    final isUpiMethod = [
      'upi',
      'google pay',
      'gpay',
      'phonepe',
      'paytm',
      'bhim',
    ].any(method.contains);
    final isCardMethod = [
      'card',
      'debit',
      'credit',
      'visa',
      'mastercard',
    ].any(method.contains);
    final hasClassifiedMethod = isCashMethod || isUpiMethod || isCardMethod;
    switch (_paymentFilter) {
      case 'Cash':
        return isCashMethod ||
            (!hasClassifiedMethod && account.contains('cash'));
      case 'UPI':
        return isUpiMethod || (!hasClassifiedMethod && account.contains('upi'));
      case 'Card':
        return isCardMethod ||
            (!hasClassifiedMethod && account.contains('card'));
      default:
        return true;
    }
  }

  String get _activeAmountChipLabel {
    final l10n = AppLocalizations.of(context);
    if (_amountPresetLabel != null) {
      return l10n.transactionAmountPrefix(
        _localizedAmountPreset(_amountPresetLabel!),
      );
    }
    if (_minAmountFilter != null && _maxAmountFilter != null) {
      return l10n.transactionAmountPrefix(
        l10n.transactionAmountRange(
          _minAmountFilter!.toStringAsFixed(0),
          _maxAmountFilter!.toStringAsFixed(0),
        ),
      );
    }
    if (_minAmountFilter != null) {
      return l10n.transactionAmountPrefix(
        l10n.transactionAmountMinimum(_minAmountFilter!.toStringAsFixed(0)),
      );
    }
    if (_maxAmountFilter != null) {
      return l10n.transactionAmountPrefix(
        l10n.transactionAmountMaximum(_maxAmountFilter!.toStringAsFixed(0)),
      );
    }
    return '';
  }

  List<Transaction> _filtered() {
    final q = _searchQuery.trim().toLowerCase();
    final items = widget.allTransactions.where((tx) {
      if (q.isNotEmpty) {
        final matches = FuzzySearch.matches(
          query: q,
          fields: [
            tx.title,
            tx.category,
            tx.method,
            tx.accountName ?? '',
            tx.counterparty ?? '',
            tx.entryStatus ?? '',
            tx.amount.toStringAsFixed(2),
            tx.emergencyReason ?? '',
          ],
        );
        if (!matches) return false;
      }
      if (_dateRangeFilter != null) {
        final day = DateTime(tx.date.year, tx.date.month, tx.date.day);
        if (day.isBefore(_dateRangeFilter!.start) ||
            day.isAfter(_dateRangeFilter!.end)) {
          return false;
        }
      }
      if (_categoryFilter != null && tx.category != _categoryFilter) {
        return false;
      }
      if (!_matchesPaymentFilter(tx)) return false;
      if (_accountFilterId != null) {
        final matchesDirect = tx.accountId == _accountFilterId;
        final matchesTransfer =
            tx.fromAccountId == _accountFilterId ||
            tx.toAccountId == _accountFilterId;
        if (!matchesDirect && !matchesTransfer) return false;
      }
      if (_minAmountFilter != null && tx.amount < _minAmountFilter!) {
        return false;
      }
      if (_maxAmountFilter != null && tx.amount > _maxAmountFilter!) {
        return false;
      }
      switch (_typeFilter) {
        case 'Income':
          return tx.isIncome && !tx.isEmergency && !tx.isTransfer;
        case 'Expense':
          return !tx.isIncome && !tx.isEmergency && !tx.isTransfer;
        case 'Transfer':
          return tx.isTransfer;
        case 'Emergency':
          return tx.isEmergency;
        case 'Investment':
          return tx.isInvestment;
        case 'Lending':
          return tx.isLending;
        case 'Safekeeping':
          return tx.isSafekeeping;
        default:
          return true;
      }
    }).toList();
    items.sort((a, b) => b.date.compareTo(a.date));
    return items;
  }

  void _toggleSelect(Transaction tx) {
    setState(() {
      _selectionMode = true;
      if (_selectedIds.contains(tx.id)) {
        _selectedIds.remove(tx.id);
      } else {
        _selectedIds.add(tx.id);
      }
    });
  }

  void _clearSelection() {
    setState(() {
      _selectedIds.clear();
      _selectionMode = false;
    });
  }

  void _selectAllVisible(List<Transaction> visible) {
    final visibleIds = visible
        .where(
          (transaction) =>
              !transaction.isInvestment &&
              !transaction.isTransfer &&
              !transaction.isLending &&
              !transaction.isSafekeeping,
        )
        .map((transaction) => transaction.id)
        .toList();
    final nextSelection = TransactionSelectionLogic.toggleVisible(
      selectedIds: _selectedIds,
      visibleIds: visibleIds,
    );
    setState(() {
      _selectedIds
        ..clear()
        ..addAll(nextSelection);
      _selectionMode = true;
    });
  }

  Future<void> _openFilterModal() async {
    var tempType = _typeFilter;
    var tempPayment = _paymentFilter;
    var tempCat = _categoryFilter;
    var tempAcctId = _accountFilterId;
    var tempRange = _dateRangeFilter;
    double? tempMin = _minAmountFilter;
    double? tempMax = _maxAmountFilter;
    String? tempPreset = _amountPresetLabel;
    var amountInputRevision = 0;
    final categories = _availableCategories();
    final now = DateTime.now();

    final applied = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setModalState) {
          return AlertDialog(
            title: Text(AppLocalizations.of(context).filterTransactionsTitle),
            content: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      AppLocalizations.of(context).transactionTypeLabel,
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final type in const [
                          'All',
                          'Income',
                          'Expense',
                          'Transfer',
                          'Emergency',
                          'Investment',
                          'Lending',
                          'Safekeeping',
                        ])
                          ChoiceChip(
                            label: Text(_localizedFilterType(type)),
                            selected: tempType == type,
                            onSelected: (_) =>
                                setModalState(() => tempType = type),
                          ),
                      ],
                    ),
                    if (widget.accounts.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(
                        AppLocalizations.of(context).cardAccountLabel,
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String?>(
                        initialValue:
                            widget.accounts.any((a) => a.id == tempAcctId)
                            ? tempAcctId
                            : null,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: AppLocalizations.of(context)
                              .cardAccountLabel,
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          DropdownMenuItem<String?>(
                            value: null,
                            child: Text(
                              AppLocalizations.of(context)
                                  .transactionAllAccountsCards,
                            ),
                          ),
                          ...widget.accounts.map(
                            (a) => DropdownMenuItem<String?>(
                              value: a.id,
                              child: Text(
                                '${a.name} (${a.type})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (value) =>
                            setModalState(() => tempAcctId = value),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Text(
                      AppLocalizations.of(context).paymentModeLabel,
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final mode in const ['All', 'Cash', 'UPI', 'Card'])
                          ChoiceChip(
                            label: Text(_localizedPaymentMode(mode)),
                            selected: tempPayment == mode,
                            onSelected: (_) =>
                                setModalState(() => tempPayment = mode),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      AppLocalizations.of(context).amountFilterLabel,
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: Text(
                            AppLocalizations.of(context).transactionAnyAmount,
                          ),
                          selected: tempMin == null && tempMax == null,
                          onSelected: (_) => setModalState(() {
                            tempMin = null;
                            tempMax = null;
                            tempPreset = null;
                            amountInputRevision++;
                          }),
                        ),
                        for (final p in _amountPresets)
                          ChoiceChip(
                            label: Text(_localizedAmountPreset(p.label)),
                            selected: tempPreset == p.label,
                            onSelected: (_) => setModalState(() {
                              tempPreset = p.label;
                              tempMin = p.min;
                              tempMax = p.max;
                              amountInputRevision++;
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            key: ValueKey('filter_min_$amountInputRevision'),
                            initialValue: tempMin?.toStringAsFixed(0) ?? '',
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: AppLocalizations.of(context)
                                  .transactionMinAmount,
                              prefixText: '₹ ',
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (v) => setModalState(() {
                              tempPreset = null;
                              tempMin = double.tryParse(v.trim());
                            }),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            key: ValueKey('filter_max_$amountInputRevision'),
                            initialValue: tempMax?.toStringAsFixed(0) ?? '',
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: AppLocalizations.of(context)
                                  .transactionMaxAmount,
                              prefixText: '₹ ',
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (v) => setModalState(() {
                              tempPreset = null;
                              tempMax = double.tryParse(v.trim());
                            }),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      AppLocalizations.of(context).categoryLabel,
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String?>(
                      initialValue: categories.contains(tempCat)
                          ? tempCat
                          : null,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: AppLocalizations.of(context)
                            .allCategoriesLabel,
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        DropdownMenuItem<String?>(
                          value: null,
                          child: Text(
                            AppLocalizations.of(context)
                                .transactionAllCategories,
                          ),
                        ),
                        ...categories.map(
                          (c) => DropdownMenuItem<String?>(
                            value: c,
                            child: Text(_localizedCategory(c)),
                          ),
                        ),
                      ],
                      onChanged: (value) =>
                          setModalState(() => tempCat = value),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      AppLocalizations.of(context).dateRangeLabel,
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(
                              Icons.calendar_today_outlined,
                              size: 16,
                            ),
                            label: Text(
                              tempRange == null
                                  ? AppLocalizations.of(context)
                                        .transactionFromDate
                                  : _formatFilterDate(tempRange!.start),
                              overflow: TextOverflow.ellipsis,
                            ),
                            onPressed: () async {
                              final date = await showDatePicker(
                                context: dialogContext,
                                initialDate: tempRange?.start ?? now,
                                firstDate: DateTime(2000),
                                lastDate: DateTime(now.year + 5),
                              );
                              if (date == null) return;
                              setModalState(() {
                                final s = DateTime(
                                  date.year,
                                  date.month,
                                  date.day,
                                );
                                final e = tempRange?.end ?? s;
                                tempRange = DateTimeRange(
                                  start: s,
                                  end: e.isBefore(s) ? s : e,
                                );
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.event_outlined, size: 16),
                            label: Text(
                              tempRange == null
                                  ? AppLocalizations.of(context)
                                        .transactionToDate
                                  : _formatFilterDate(tempRange!.end),
                              overflow: TextOverflow.ellipsis,
                            ),
                            onPressed: () async {
                              final date = await showDatePicker(
                                context: dialogContext,
                                initialDate:
                                    tempRange?.end ?? tempRange?.start ?? now,
                                firstDate: DateTime(2000),
                                lastDate: DateTime(now.year + 5),
                              );
                              if (date == null) return;
                              setModalState(() {
                                final e = DateTime(
                                  date.year,
                                  date.month,
                                  date.day,
                                );
                                final s = tempRange?.start ?? e;
                                tempRange = DateTimeRange(
                                  start: s.isAfter(e) ? e : s,
                                  end: e,
                                );
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                    if (tempRange != null)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () =>
                              setModalState(() => tempRange = null),
                          child: Text(
                            AppLocalizations.of(context).clearDatesLabel,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  setModalState(() {
                    tempType = 'All';
                    tempPayment = 'All';
                    tempCat = null;
                    tempAcctId = null;
                    tempRange = null;
                    tempMin = null;
                    tempMax = null;
                    tempPreset = null;
                    amountInputRevision++;
                  });
                },
                child: Text(AppLocalizations.of(context).resetAllLabel),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(AppLocalizations.of(context).cancel),
              ),
              FilledButton(
                onPressed: () {
                  if (tempMin != null &&
                      tempMax != null &&
                      tempMin! > tempMax!) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          AppLocalizations.of(context).transactionMinExceedsMax,
                        ),
                      ),
                    );
                    return;
                  }
                  Navigator.pop(dialogContext, true);
                },
                child: Text(AppLocalizations.of(context).applyLabel),
              ),
            ],
          );
        },
      ),
    );
    if (applied == true && mounted) {
      setState(() {
        _typeFilter = tempType;
        _paymentFilter = tempPayment;
        _categoryFilter = tempCat;
        _accountFilterId = tempAcctId;
        _dateRangeFilter = tempRange;
        _minAmountFilter = tempMin;
        _maxAmountFilter = tempMax;
        _amountPresetLabel = tempPreset;
      });
      _clearSelection();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final horizontalPad = MediaQuery.sizeOf(context).width < 400 ? 14.0 : 22.0;
    final visible = _getFilteredCached();
    final selectableVisibleIds = visible
        .where(
          (transaction) =>
              !transaction.isInvestment &&
              !transaction.isTransfer &&
              !transaction.isLending &&
              !transaction.isSafekeeping,
        )
        .map((transaction) => transaction.id)
        .toList();
    final allVisibleSelected = TransactionSelectionLogic.areAllVisibleSelected(
      selectedIds: _selectedIds,
      visibleIds: selectableVisibleIds,
    );
    final hasAmountFilter =
        _minAmountFilter != null || _maxAmountFilter != null;
    final activeFilterCount = [
      _typeFilter != 'All',
      _paymentFilter != 'All',
      _categoryFilter != null,
      _accountFilterId != null,
      _dateRangeFilter != null,
      hasAmountFilter,
    ].where((active) => active).length;
    final hasFilter = activeFilterCount > 0;

    final accountSummaries = _getAccountSummariesCached();
    final effectiveLayoutAccountId =
        (_txLayout != TransactionViewLayout.list &&
            _viewMode == 'List' &&
            widget.accounts.isNotEmpty)
        ? (widget.accounts.any((a) => a.id == _activeLayoutAccountId)
              ? _activeLayoutAccountId!
              : widget.accounts.first.id)
        : null;
    final cachedSlice = _getDisplayedAndRowsCached(
      visible,
      effectiveLayoutAccountId,
    );
    final displayedVisible = cachedSlice.displayed;
    final grouped = cachedSlice.grouped;
    final flatRows = cachedSlice.rows;
    final isListReady =
        _viewMode == 'List' &&
        !widget.isLoading &&
        widget.loadError == null &&
        displayedVisible.isNotEmpty;

    return SizedBox.expand(
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(horizontalPad, 10, horizontalPad, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  _selectionMode
                      ? AppLocalizations.of(context)
                            .transactionSelectedCount(_selectedIds.length)
                      : AppLocalizations.of(context).navTransactions,
                  style: TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.bold,
                    color: widget.palette.accent,
                  ),
                ),
                TutorialAnchor(
                  id: 'transactions.actions',
                  child: Wrap(
                    spacing: 0,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (_selectionMode) ...[
                      TextButton.icon(
                        onPressed: () => _selectAllVisible(visible),
                        icon: Icon(
                          allVisibleSelected
                              ? Icons.deselect_rounded
                              : Icons.select_all_rounded,
                        ),
                        label: Text(
                          allVisibleSelected
                              ? AppLocalizations.of(context).deselectAllLabel
                              : AppLocalizations.of(context).statementSelectAll,
                        ),
                      ),
                      IconButton(
                        tooltip: AppLocalizations.of(context)
                            .cancelSelectionLabel,
                        onPressed: _clearSelection,
                        icon: const Icon(Icons.close),
                      ),
                      IconButton(
                        tooltip: AppLocalizations.of(context)
                            .transactionMoveSelectedToTrash,
                        onPressed: () async {
                          final ids = _selectedIds.toList();
                          await widget.onDeleteManyTransactions(ids);
                          _clearSelection();
                        },
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ] else ...[
                      if (widget.onScanBill != null)
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 40),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                            ),
                            onPressed: widget.onScanBill,
                            icon: const Icon(
                              Icons.document_scanner_outlined,
                              size: 16,
                            ),
                            label: Text(
                              AppLocalizations.of(context).scanBillLabel,
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ),
                        ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: AppLocalizations.of(context)
                            .transferBetweenAccountsTooltip,
                        onPressed: widget.onTransfer,
                        icon: Icon(
                          Icons.sync_alt_rounded,
                          color: widget.palette.accent,
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: AppLocalizations.of(context)
                            .transactionImportStatementTooltip,
                          onPressed: widget.onImportStatement,
                          icon: Icon(
                            Icons.upload_file_rounded,
                            color: widget.palette.accent,
                          ),
                        ),
                      if (_viewMode == 'List') ...[
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: activeFilterCount == 0
                              ? AppLocalizations.of(context)
                                    .transactionFilterTooltip
                              : AppLocalizations.of(context)
                                    .transactionFilterActiveTooltip(
                                      activeFilterCount,
                                    ),
                          onPressed: _openFilterModal,
                          icon: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Icon(
                                Icons.tune_rounded,
                                color: hasFilter ? widget.palette.accent : null,
                              ),
                              if (activeFilterCount > 0)
                                Positioned(
                                  right: -7,
                                  top: -7,
                                  child: Container(
                                    constraints: const BoxConstraints(
                                      minWidth: 16,
                                      minHeight: 16,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: widget.palette.accent,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      '$activeFilterCount',
                                      style: TextStyle(
                                        color:
                                            ThemeData.estimateBrightnessForColor(
                                                  widget.palette.accent,
                                                ) ==
                                                Brightness.dark
                                            ? Colors.white
                                            : Colors.black,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: visible.isEmpty
                              ? null
                              : () => _selectAllVisible(visible),
                          child: Text(AppLocalizations.of(context).selectLabel),
                        ),
                      ],
                    ],
                  ],
                ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TutorialAnchor(
              id: 'transactions.search',
              child: LiquidGlassSurface(
                borderRadius: BorderRadius.circular(14),
                tintColor: widget.palette.card,
                accentColor: widget.palette.accent,
                child: TextField(
                  controller: _searchController,
                  onChanged: _onSearchInputChanged,
                  decoration: InputDecoration(
                    isDense: true,
                    filled: !LiquidGlassScope.of(context),
                    fillColor: LiquidGlassScope.of(context)
                        ? Colors.transparent
                        : widget.palette.card,
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    hintText: AppLocalizations.of(context)
                        .searchTransactionsLongHint,
                    suffixIcon: _searchQuery.isNotEmpty || _searchController.text.isNotEmpty
                        ? IconButton(
                            tooltip: AppLocalizations.of(context)
                                .transactionClearSearchTooltip,
                            onPressed: () {
                              _searchDebounce?.cancel();
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                            icon: const Icon(Icons.close, size: 18),
                          )
                        : null,
                    border: LiquidGlassScope.of(context)
                        ? InputBorder.none
                        : OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                    enabledBorder: LiquidGlassScope.of(context)
                        ? InputBorder.none
                        : null,
                    focusedBorder: LiquidGlassScope.of(context)
                        ? InputBorder.none
                        : null,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: [
                LiquidGlassSurface(
                  borderRadius: BorderRadius.circular(999),
                  tintColor: widget.palette.card,
                  accentColor: widget.palette.accent,
                  child: SegmentedButton<String>(
                    showSelectedIcon: false,
                    style: LiquidGlassScope.of(context)
                        ? ButtonStyle(
                            backgroundColor: WidgetStateProperty.resolveWith((
                              states,
                            ) {
                              if (states.contains(WidgetState.selected)) {
                                return widget.palette.accent.withValues(
                                  alpha: 0.20,
                                );
                              }
                              return Colors.transparent;
                            }),
                            side: const WidgetStatePropertyAll(BorderSide.none),
                          )
                        : null,
                    segments: [
                      ButtonSegment(
                        value: 'List',
                        icon: Icon(Icons.view_list_rounded, size: 17),
                        label: Text(AppLocalizations.of(context).listViewLabel),
                      ),
                      ButtonSegment(
                        value: 'Calendar',
                        icon: Icon(Icons.calendar_month_rounded, size: 17),
                        label: Text(
                          AppLocalizations.of(context).calendarViewLabel,
                        ),
                      ),
                    ],
                    selected: {_viewMode},
                    onSelectionChanged: (value) {
                      setState(() => _viewMode = value.first);
                      _clearSelection();
                    },
                  ),
                ),
                ActionChip(
                  key: const ValueKey('tx_layout_picker_btn'),
                  avatar: Icon(
                    _txLayout.icon,
                    size: 16,
                    color: widget.palette.accent,
                  ),
                  label: Text(
                    _txLayout == TransactionViewLayout.list
                        ? 'Layout'
                        : 'Layout: ${_txLayout.label}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: _openLayoutPicker,
                ),
                if (_viewMode == 'List')
                  Text(
                    AppLocalizations.of(context)
                        .transactionEntriesCount(displayedVisible.length),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            AnimatedTabStage(
              activeKey: ValueKey<String>('${_viewMode}_${_txLayout.id}'),
              child: _viewMode == 'Calendar'
                  ? CalendarViewSection(
                      transactions: visible,
                      palette: widget.palette,
                      currency: widget.currency,
                      embedded: true,
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_txLayout != TransactionViewLayout.list) ...[
                          TransactionsAccountLayoutSection(
                            layout: _txLayout,
                            summaries: accountSummaries,
                            selectedAccountId: effectiveLayoutAccountId,
                            palette: widget.palette,
                            currency: widget.currency,
                            onSelectAccount: (accId) => setState(() {
                              _activeLayoutAccountId = accId;
                            }),
                          ),
                          const SizedBox(height: 14),
                          if (effectiveLayoutAccountId != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.filter_alt_outlined,
                                    size: 16,
                                    color: widget.palette.accent,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Filtered to ${_accountName(effectiveLayoutAccountId)} (${displayedVisible.length})',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: widget.palette.accent,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                        if (hasFilter) ...[
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              if (_typeFilter != 'All')
                                InputChip(
                                  label: Text(
                                    _localizedFilterType(_typeFilter),
                                  ),
                                  onDeleted: () =>
                                      setState(() => _typeFilter = 'All'),
                                  deleteIcon: const Icon(Icons.close, size: 16),
                                ),
                              if (_paymentFilter != 'All')
                                InputChip(
                                  label: Text(
                                    _localizedPaymentMode(_paymentFilter),
                                  ),
                                  onDeleted: () =>
                                      setState(() => _paymentFilter = 'All'),
                                  deleteIcon: const Icon(Icons.close, size: 16),
                                ),
                              if (_accountFilterId != null)
                                InputChip(
                                  avatar: const Icon(
                                    Icons.credit_card_outlined,
                                    size: 15,
                                  ),
                                  label: Text(_accountName(_accountFilterId!)),
                                  onDeleted: () =>
                                      setState(() => _accountFilterId = null),
                                  deleteIcon: const Icon(Icons.close, size: 16),
                                ),
                              if (hasAmountFilter)
                                InputChip(
                                  avatar: const Icon(
                                    Icons.currency_rupee,
                                    size: 15,
                                  ),
                                  label: Text(_activeAmountChipLabel),
                                  onDeleted: () => setState(() {
                                    _minAmountFilter = null;
                                    _maxAmountFilter = null;
                                    _amountPresetLabel = null;
                                  }),
                                  deleteIcon: const Icon(Icons.close, size: 16),
                                ),
                              if (_categoryFilter != null)
                                InputChip(
                                  label: Text(
                                    _localizedCategory(_categoryFilter!),
                                  ),
                                  onDeleted: () =>
                                      setState(() => _categoryFilter = null),
                                  deleteIcon: const Icon(Icons.close, size: 16),
                                ),
                              if (_dateRangeFilter != null)
                                InputChip(
                                  avatar: const Icon(
                                    Icons.date_range,
                                    size: 15,
                                  ),
                                  label: Text(
                                    '${_formatFilterDate(_dateRangeFilter!.start)} – ${_formatFilterDate(_dateRangeFilter!.end)}',
                                  ),
                                  onDeleted: () =>
                                      setState(() => _dateRangeFilter = null),
                                  deleteIcon: const Icon(Icons.close, size: 16),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                        ],
                        ..._buildDuplicateAndRefundBanners(context),
                        if (widget.isLoading)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 48),
                            child: FintechListLoadingSkeleton(),
                          )
                        else if (widget.loadError != null)
                          Center(
                            child: Column(
                              children: [
                                Text(
                                  AppLocalizations.of(context)
                                      .couldNotLoadTransactions,
                                ),
                                const SizedBox(height: 8),
                                FilledButton(
                                  onPressed: widget.onRetry,
                                  child: Text(
                                    AppLocalizations.of(context).retry,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else if (displayedVisible.isEmpty)
                          FintechEmptyStateMotion(
                            child: LiquidGlassSurface(
                              borderRadius: BorderRadius.circular(18),
                              tintColor: widget.palette.card,
                              accentColor: widget.palette.accent,
                              padding: const EdgeInsets.symmetric(
                                vertical: 34,
                                horizontal: 20,
                              ),
                              child: SizedBox(
                                width: double.infinity,
                                child: Column(
                                  children: [
                                    BreathingAccentIcon(
                                      icon: Icons.receipt_long_outlined,
                                      color: widget.palette.accent,
                                      size: 34,
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      widget.allTransactions.isEmpty
                                          ? AppLocalizations.of(context)
                                                .noTransactionsYet
                                          : AppLocalizations.of(context)
                                                .noTransactionsFilterEmpty,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    if (hasFilter)
                                      TextButton(
                                        onPressed: () => setState(() {
                                          _typeFilter = 'All';
                                          _paymentFilter = 'All';
                                          _categoryFilter = null;
                                          _accountFilterId = null;
                                          _dateRangeFilter = null;
                                          _minAmountFilter = null;
                                          _maxAmountFilter = null;
                                          _amountPresetLabel = null;
                                        }),
                                        child: Text(
                                          AppLocalizations.of(context)
                                              .transactionClearFilters,
                                        ),
                                      )
                                    else
                                      FilledButton.icon(
                                        onPressed: widget.onAddTransaction,
                                        icon: const Icon(Icons.add),
                                        label: Text(
                                          AppLocalizations.of(context)
                                              .addTransaction,
                                        ),
                                      ),
                                  ],
                                ),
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
          if (isListReady)
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPad),
              sliver: SliverList.builder(
                itemCount: flatRows.length,
                itemBuilder: (context, index) {
                  final row = flatRows[index];
                  if (row is DateTime) {
                    return TransactionDateHeader(
                      key: ValueKey('tx_hdr_${row.millisecondsSinceEpoch}'),
                      date: row,
                      dayTransactions: grouped[row] ?? const [],
                      palette: widget.palette,
                      currency: widget.currency,
                    );
                  }
                  final tx = row as Transaction;
                  return RepaintBoundary(
                    child: TransactionTile(
                      key: ValueKey('tx_tile_${tx.id}'),
                      transaction: tx,
                      palette: widget.palette,
                      currency: widget.currency,
                      selectable:
                          !tx.isInvestment &&
                          !tx.isTransfer &&
                          !tx.isLending &&
                          !tx.isSafekeeping,
                      selectionMode: _selectionMode,
                      isSelected: _selectedIds.contains(tx.id),
                      onToggleSelect: () => _toggleSelect(tx),
                      onEditEmergency: () => widget.onEditEmergency(tx),
                      onFlagDuplicate: () => _trackDuplicateAsRefund(
                        transaction: tx,
                        detectionSource: 'manual',
                      ),
                      onDelete: () => widget.onDeleteTransaction(tx),
                      onOpenLending: widget.onOpenLending,
                      onOpenSafekeeping: widget.onOpenSafekeeping,
                    ),
                  );
                },
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 108)),
        ],
      ),
    );
  }
}
