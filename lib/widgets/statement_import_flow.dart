import 'dart:io';
import 'dart:developer' as developer;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/finance_transaction.dart';
import 'package:mymoney/repositories/transaction_repository.dart';
import 'package:mymoney/services/bank_statement_parser_service.dart';
import 'package:mymoney/services/statement_analysis_service.dart';
import 'package:mymoney/widgets/app_animations.dart';
import 'package:mymoney/widgets/statement_analysis_screen.dart';
import 'package:mymoney/widgets/statement_drop_zone_dialog.dart';

enum StatementImportMode { autoFeed, analyse, doNothing }

const MethodChannel _nativeFileDialogChannel = MethodChannel(
  'mymoney/native_file_dialog',
);

Future<({String name, Uint8List bytes})?> _pickStatementFile() async {
  if (!kIsWeb && Platform.isMacOS) {
    final res = await _nativeFileDialogChannel.invokeMapMethod<String, dynamic>(
      'pickStatementFile',
    );
    if (res == null) return null;
    final name = res['name'] as String?;
    final rawBytes = res['bytes'];
    if (name == null || rawBytes is! Uint8List) return null;
    if (rawBytes.length > BankStatementParserService.maxImportFileBytes) {
      throw ArgumentError('Statement file must be 20 MB or smaller.');
    }
    return (name: name, bytes: rawBytes);
  }

  final picked = await FilePicker.pickFiles(
    type: FileType.custom,
    allowedExtensions: const ['pdf', 'xlsx', 'csv'],
  );
  if (picked.isEmpty) return null;
  final file = picked.first;
  final fileSize = await file.length();
  if (fileSize != null &&
      fileSize > BankStatementParserService.maxImportFileBytes) {
    throw ArgumentError('Statement file must be 20 MB or smaller.');
  }
  final bytes = await file.readAsBytes();
  return (name: file.name, bytes: bytes);
}

/// Launches the end-to-end Bank Statement Import & Analysis workflow:
/// 1. Pick a `.pdf`, `.xlsx`, or `.csv` statement.
/// 2. Parse transactions.
/// 3. Show the 2-option Mode Popup (Auto Feed vs. Analyse).
/// 4. Route to Auto Feed duplicate-resolution review OR standalone Analyse view.
Future<void> startBankStatementImportFlow({
  required BuildContext context,
  required TransactionRepository transactionRepository,
  required List<FinanceAccount> accounts,
  required List<FinanceTransaction> existingTransactions,
  required Color accentColor,
  required Color cardColor,
  required Color chartColor,
  required Future<void> Function() onDatabaseUpdated,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context);

  try {
    final pickedFile = await showAnimatedStatementDropZoneDialog(
      context: context,
      onPickFile: _pickStatementFile,
      accentColor: accentColor,
    );
    if (pickedFile == null) return;

    final fileName = pickedFile.name;
    final bytes = pickedFile.bytes;
    if (bytes.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not read the selected file.')),
      );
      return;
    }

    final parsed = await BankStatementParserService.parseBytes(
      bytes: bytes,
      fileName: fileName,
    );
    if (!context.mounted) return;

    if (parsed.transactions.isEmpty) {
      final hint = parsed.warnings.isNotEmpty
          ? parsed.warnings.first
          : 'No valid date and amount rows were detected in ${parsed.fileName}.';
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('No Transactions Found'),
          content: Text(hint),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    final mode = await showStatementImportModeDialog(context, parsed);
    if (!context.mounted ||
        mode == null ||
        mode == StatementImportMode.doNothing) {
      return;
    }

    if (mode == StatementImportMode.analyse) {
      final reviewedParsed = await navigator.push<ParsedStatementResult>(
        AnimatedScreenRoute(
          builder: (_) => StatementCategoryReviewScreen(
            parsed: parsed,
            accentColor: accentColor,
            cardColor: cardColor,
          ),
        ),
      );
      if (!context.mounted || reviewedParsed == null) return;

      final sections = await showStatementReportSectionPicker(context);
      if (!context.mounted || sections == null || sections.isEmpty) return;
      final report = StatementAnalysisReport.fromParsed(reviewedParsed);
      await navigator.push(
        AnimatedScreenRoute(
          builder: (_) => StatementAnalysisScreen(
            report: report,
            parsedSource: reviewedParsed,
            initialSections: sections,
            accentColor: accentColor,
            cardColor: cardColor,
            chartColor: chartColor,
          ),
        ),
      );
      return;
    }

    // Mode 1: Auto Feed
    final imported = await navigator.push<bool>(
      AnimatedScreenRoute(
        builder: (_) => StatementAutoFeedReviewScreen(
          parsed: parsed,
          accounts: accounts,
          existingTransactions: existingTransactions,
          transactionRepository: transactionRepository,
          accentColor: accentColor,
          cardColor: cardColor,
        ),
      ),
    );
    if (imported == true) {
      await onDatabaseUpdated();
    }
  } catch (error, stackTrace) {
    developer.log(
      'Bank statement import failed.',
      name: 'MyMoney.StatementImport',
      error: error,
      stackTrace: stackTrace,
    );
    if (!context.mounted) return;
    final message =
        error is ArgumentError &&
            error.message == 'Statement file must be 20 MB or smaller.'
        ? error.message as String
        : 'Could not import statement. Check that the file is a supported PDF, Excel, or CSV statement and try again.';
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
}

Future<StatementImportMode?> showStatementImportModeDialog(
  BuildContext context,
  ParsedStatementResult parsed,
) {
  final theme = Theme.of(context);
  return showDialog<StatementImportMode>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Choose Statement Mode'),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.45,
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${parsed.fileName} (${parsed.fileType.toUpperCase()})',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${parsed.transactions.length} transactions parsed  •  '
                    '+₹${parsed.totalIncome.toStringAsFixed(0)} in  •  '
                    '-₹${parsed.totalExpense.toStringAsFixed(0)} out',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _ModeOptionCard(
              icon: Icons.playlist_add_check_rounded,
              color: const Color(0xFF159B70),
              title: 'Auto feed',
              subtitle: 'Smart-sort categories, review duplicates, pick Cash / Card / UPI, and import directly into MyMoney.',
              onTap: () =>
                  Navigator.of(dialogContext).pop(StatementImportMode.autoFeed),
            ),
            const SizedBox(height: 10),
            _ModeOptionCard(
              icon: Icons.analytics_outlined,
              color: const Color(0xFF2878B5),
              title: 'Analyse',
              subtitle: 'Review smart-sorted categories, generate visual charts & export PDF without changing any balances.',
              onTap: () =>
                  Navigator.of(dialogContext).pop(StatementImportMode.analyse),
            ),
            const SizedBox(height: 10),
            _ModeOptionCard(
              icon: Icons.close_rounded,
              color: const Color(0xFF6B7280),
              title: 'Do nothing',
              subtitle: 'Close this file without importing transactions or running analysis.',
              onTap: () =>
                  Navigator.of(dialogContext)
                      .pop(StatementImportMode.doNothing),
            ),
          ],
        ),
      ),
    ),
  );
}

class StatementCategoryReviewScreen extends StatefulWidget {
  final ParsedStatementResult parsed;
  final Color accentColor;
  final Color cardColor;

  const StatementCategoryReviewScreen({
    super.key,
    required this.parsed,
    required this.accentColor,
    required this.cardColor,
  });

  @override
  State<StatementCategoryReviewScreen> createState() =>
      _StatementCategoryReviewScreenState();
}

class _StatementCategoryReviewScreenState
    extends State<StatementCategoryReviewScreen> {
  late final List<ParsedStatementTransaction> _rows;
  bool _onlyUncategorized = false;

  @override
  void initState() {
    super.initState();
    _rows = List<ParsedStatementTransaction>.from(widget.parsed.transactions);
  }

  String _fmtDate(DateTime dt) =>
      '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final autoSortedCount = _rows.where((r) => r.category != 'Other').length;
    final otherCount = _rows.length - autoSortedCount;
    final visibleIndices = <int>[
      for (var i = 0; i < _rows.length; i++)
        if (!_onlyUncategorized || _rows[i].category == 'Other') i,
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Review Smart Categories')),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            decoration: BoxDecoration(
              color: widget.cardColor,
              border: Border(
                bottom: BorderSide(
                  color: theme.dividerColor.withValues(alpha: 0.45),
                ),
              ),
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Chip(label: Text('$autoSortedCount Auto-sorted')),
                if (otherCount > 0) Chip(label: Text('$otherCount Other')),
                FilterChip(
                  label: const Text("Show Only 'Other'"),
                  selected: _onlyUncategorized,
                  onSelected: otherCount == 0
                      ? null
                      : (v) => setState(() => _onlyUncategorized = v),
                ),
              ],
            ),
          ),
          Expanded(
            child: visibleIndices.isEmpty
                ? const Center(
                    child: Text('Every transaction has a specific category!'),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(14),
                    itemCount: visibleIndices.length,
                    itemBuilder: (ctx, pos) {
                      final idx = visibleIndices[pos];
                      final tx = _rows[idx];
                      final cats = <String>{
                        ...BankStatementParserService.supportedCategories,
                        tx.category,
                      }.toList();
                      return ScrollReveal(
                        index: pos,
                        child: Card(
                          color: widget.cardColor,
                          elevation: 0,
                          margin: const EdgeInsets.only(bottom: 10),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        tx.title,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14.5,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${_fmtDate(tx.date)} • ${tx.isIncome ? '+' : '-'}₹${tx.amount.toStringAsFixed(0)}',
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                DropdownButton<String>(
                                  value: tx.category,
                                  isDense: true,
                                  items: cats
                                      .map(
                                        (c) => DropdownMenuItem(
                                          value: c,
                                          child: Text(c),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (val) {
                                    if (val != null) {
                                      setState(() {
                                        _rows[idx] = tx.copyWith(category: val);
                                      });
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: BoxDecoration(
                color: widget.cardColor,
                border: Border(
                  top: BorderSide(
                    color: theme.dividerColor.withValues(alpha: 0.45),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${_rows.length} transactions ready for analysis',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop(
                        ParsedStatementResult(
                          fileName: widget.parsed.fileName,
                          fileType: widget.parsed.fileType,
                          transactions: _rows,
                          warnings: widget.parsed.warnings,
                        ),
                      );
                    },
                    icon: const Icon(Icons.analytics_outlined),
                    label: const Text('Continue to Analyse'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeOptionCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ModeOptionCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.35)),
          color: color.withValues(alpha: 0.06),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.16),
              foregroundColor: color,
              child: Icon(icon),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(subtitle, style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}

class _ReviewRowItem {
  final ParsedStatementTransaction parsed;
  String title;
  String category;
  String? accountOverrideId;
  final List<DuplicateMatch> matches;
  DuplicateResolution resolution;

  _ReviewRowItem({
    required this.parsed,
    required this.matches,
    required this.resolution,
  }) : title = parsed.title,
       category = parsed.category;

  bool get isFlaggedDuplicate => matches.isNotEmpty;
}

class StatementAutoFeedReviewScreen extends StatefulWidget {
  final ParsedStatementResult parsed;
  final List<FinanceAccount> accounts;
  final List<FinanceTransaction> existingTransactions;
  final TransactionRepository transactionRepository;
  final Color accentColor;
  final Color cardColor;

  const StatementAutoFeedReviewScreen({
    super.key,
    required this.parsed,
    required this.accounts,
    required this.existingTransactions,
    required this.transactionRepository,
    required this.accentColor,
    required this.cardColor,
  });

  @override
  State<StatementAutoFeedReviewScreen> createState() =>
      _StatementAutoFeedReviewScreenState();
}

class _StatementAutoFeedReviewScreenState
    extends State<StatementAutoFeedReviewScreen> {
  late final List<_ReviewRowItem> _items;
  late String _defaultAccountId;
  bool _saving = false;
  bool _onlyOtherCategories = false;

  List<FinanceAccount> get _selectableAccounts => widget.accounts
      .where(
        (a) =>
            a.type.toLowerCase() == 'cash' ||
            a.type.toLowerCase() == 'card' ||
            a.type.toLowerCase() == 'upi' ||
            a.type.toLowerCase() == 'bank',
      )
      .toList();

  @override
  void initState() {
    super.initState();
    final selectable = _selectableAccounts.isNotEmpty
        ? _selectableAccounts
        : widget.accounts;
    _defaultAccountId = selectable
        .firstWhere(
          (a) => a.type.toLowerCase() == 'upi',
          orElse: () => selectable.first,
        )
        .id;

    _items = widget.parsed.transactions.map((tx) {
      final matches = BankStatementParserService.findPotentialDuplicates(
        candidate: tx,
        existingTransactions: widget.existingTransactions,
      );
      final item = _ReviewRowItem(
        parsed: tx,
        matches: matches,
        resolution: matches.isEmpty
            ? DuplicateResolution.importNew
            : DuplicateResolution.skip,
      );
      if (tx.suggestedMethod != null) {
        final suggested = selectable.where(
          (a) =>
              _methodLabel(a).toLowerCase() ==
              tx.suggestedMethod!.toLowerCase(),
        );
        if (suggested.isNotEmpty) {
          item.accountOverrideId = suggested.first.id;
        }
      }
      return item;
    }).toList();
  }

  String _methodLabel(FinanceAccount account) =>
      switch (account.type.toLowerCase()) {
        'cash' => 'Cash',
        'card' => 'Card',
        'upi' => 'UPI',
        _ => account.name,
      };

  FinanceAccount _accountFor(_ReviewRowItem item) {
    final targetId = item.accountOverrideId ?? _defaultAccountId;
    return widget.accounts.firstWhere(
      (a) => a.id == targetId,
      orElse: () => widget.accounts.first,
    );
  }

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _editTitle(_ReviewRowItem item) async {
    final updated = await showDialog<String>(
      context: context,
      builder: (_) => _EditTitleDialog(initialTitle: item.title),
    );
    if (updated != null && updated.trim().isNotEmpty && mounted) {
      setState(() => item.title = updated.trim());
    }
  }

  int get _readyInsertCount => _items
      .where(
        (i) =>
            i.resolution == DuplicateResolution.importNew ||
            i.resolution == DuplicateResolution.importAnyway,
      )
      .length;

  int get _replaceCount => _items
      .where((i) => i.resolution == DuplicateResolution.replaceExisting)
      .length;

  int get _duplicateCount => _items.where((i) => i.isFlaggedDuplicate).length;

  int get _skippedCount =>
      _items.where((i) => i.resolution == DuplicateResolution.skip).length;

  Future<void> _commitImport() async {
    if (_saving) return;
    final toInsert = <FinanceTransaction>[];
    final toReplace = <FinanceTransaction>[];
    final baseMicros = DateTime.now().microsecondsSinceEpoch;
    var seq = 0;

    for (final item in _items) {
      if (item.resolution == DuplicateResolution.skip) continue;
      final account = _accountFor(item);
      final method = _methodLabel(account);
      if (item.resolution == DuplicateResolution.replaceExisting &&
          item.matches.isNotEmpty) {
        final target = item.matches.first.existing;
        toReplace.add(
          FinanceTransaction(
            id: target.id,
            accountId: account.id,
            title: item.title,
            category: item.category,
            paymentMethod: method,
            amount: item.parsed.amount,
            isIncome: item.parsed.isIncome,
            date: item.parsed.date,
            description: item.parsed.rawDescription,
            isEmergency: target.isEmergency,
            emergencyReason: target.emergencyReason,
          ),
        );
      } else {
        seq++;
        toInsert.add(
          FinanceTransaction(
            id: 'stmt_${baseMicros}_$seq',
            accountId: account.id,
            title: item.title,
            category: item.category,
            paymentMethod: method,
            amount: item.parsed.amount,
            isIncome: item.parsed.isIncome,
            date: item.parsed.date,
            description: item.parsed.rawDescription,
          ),
        );
      }
    }

    if (toInsert.isEmpty && toReplace.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No transactions selected to import.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final result = await widget.transactionRepository.importStatementBatch(
        toInsert: toInsert,
        toReplace: toReplace,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Imported ${result.inserted} new & replaced ${result.replaced} duplicate transaction(s).',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Import failed and rolled back: $error')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectable = _selectableAccounts.isNotEmpty
        ? _selectableAccounts
        : widget.accounts;
    final theme = Theme.of(context);
    var netDelta = 0.0;
    for (final item in _items) {
      if (item.resolution == DuplicateResolution.skip) continue;
      final effect = item.parsed.isIncome
          ? item.parsed.amount
          : -item.parsed.amount;
      if (item.resolution == DuplicateResolution.replaceExisting &&
          item.matches.isNotEmpty) {
        final old = item.matches.first.existing;
        final oldEffect = old.isIncome ? old.amount : -old.amount;
        netDelta += effect - oldEffect;
      } else {
        netDelta += effect;
      }
    }

    final visibleItems = _onlyOtherCategories
        ? _items.where((i) => i.category == 'Other').toList()
        : _items;
    final autoSortedCount = _items.where((i) => i.category != 'Other').length;
    final otherCategoryCount = _items.length - autoSortedCount;

    return Scaffold(
      appBar: AppBar(title: const Text('Review Statement Import')),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            decoration: BoxDecoration(
              color: widget.cardColor,
              border: Border(
                bottom: BorderSide(
                  color: theme.dividerColor.withValues(alpha: 0.5),
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Default account:',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(width: 8),
                        DropdownButton<String>(
                          value: _defaultAccountId,
                          items: selectable
                              .map(
                                (a) => DropdownMenuItem(
                                  value: a.id,
                                  child: Text(
                                    '${_methodLabel(a)} (₹${a.balance.toStringAsFixed(0)})',
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _defaultAccountId = value);
                          },
                        ),
                      ],
                    ),
                    Chip(label: Text('${_items.length} Parsed')),
                    Chip(
                      label: Text('$autoSortedCount Auto-sorted'),
                      backgroundColor: widget.accentColor.withValues(
                        alpha: 0.12,
                      ),
                    ),
                    if (otherCategoryCount > 0)
                      FilterChip(
                        label: Text("Review 'Other' ($otherCategoryCount)"),
                        selected: _onlyOtherCategories,
                        onSelected: (v) =>
                            setState(() => _onlyOtherCategories = v),
                      ),
                    Chip(
                      label: Text('$_readyInsertCount New'),
                      backgroundColor: const Color(0xFF159B70)
                          .withValues(alpha: 0.14),
                    ),
                    if (_duplicateCount > 0)
                      Chip(
                        label: Text('$_duplicateCount Flagged Duplicates'),
                        backgroundColor: Colors.amber.withValues(alpha: 0.2),
                      ),
                    if (_replaceCount > 0)
                      Chip(label: Text('$_replaceCount Replace')),
                    if (_skippedCount > 0)
                      Chip(label: Text('$_skippedCount Skipped')),
                  ],
                ),
                if (_duplicateCount > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Wrap(
                      spacing: 8,
                      children: [
                        TextButton(
                          onPressed: () => setState(() {
                            for (final i in _items) {
                              if (i.isFlaggedDuplicate) {
                                i.resolution = DuplicateResolution.skip;
                              }
                            }
                          }),
                          child: const Text('Skip all duplicates'),
                        ),
                        TextButton(
                          onPressed: () => setState(() {
                            for (final i in _items) {
                              if (i.isFlaggedDuplicate) {
                                i.resolution =
                                    DuplicateResolution.replaceExisting;
                              }
                            }
                          }),
                          child: const Text('Replace all duplicates'),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: visibleItems.length,
              itemBuilder: (context, index) {
                final item = visibleItems[index];
                final parsed = item.parsed;
                final categories = <String>{
                  ...BankStatementParserService.supportedCategories,
                  item.category,
                }.toList();
                final effectiveAcctId =
                    item.accountOverrideId ?? _defaultAccountId;
                final isSkipped = item.resolution == DuplicateResolution.skip;

                return ScrollReveal(
                  index: index,
                  child: Card(
                    color: widget.cardColor,
                    elevation: 0,
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: item.isFlaggedDuplicate
                            ? Colors.amber.shade700.withValues(alpha: 0.55)
                            : theme.dividerColor.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (!item.isFlaggedDuplicate)
                                Checkbox(
                                  value: !isSkipped,
                                  onChanged: (checked) {
                                    setState(() {
                                      item.resolution = (checked ?? false)
                                          ? DuplicateResolution.importNew
                                          : DuplicateResolution.skip;
                                    });
                                  },
                                ),
                              Expanded(
                                child: InkWell(
                                  onTap: () => _editTitle(item),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              item.title,
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w700,
                                                decoration: isSkipped
                                                    ? TextDecoration.lineThrough
                                                    : null,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Icon(
                                            Icons.edit_outlined,
                                            size: 14,
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${_fmtDate(parsed.date)} • ${parsed.rawDescription}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: theme
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${parsed.isIncome ? '+' : '-'}₹${parsed.amount.toStringAsFixed(2)}',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: parsed.isIncome
                                      ? const Color(0xFF159B70)
                                      : const Color(0xFFE16D55),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 12,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              DropdownButton<String>(
                                value: item.category,
                                isDense: true,
                                items: categories
                                    .map(
                                      (c) => DropdownMenuItem(
                                        value: c,
                                        child: Text(c),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) {
                                    setState(() => item.category = v);
                                  }
                                },
                              ),
                              DropdownButton<String>(
                                value:
                                    selectable.any(
                                      (a) => a.id == effectiveAcctId,
                                    )
                                    ? effectiveAcctId
                                    : selectable.first.id,
                                isDense: true,
                                items: selectable
                                    .map(
                                      (a) => DropdownMenuItem(
                                        value: a.id,
                                        child: Text(_methodLabel(a)),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) {
                                    setState(() => item.accountOverrideId = v);
                                  }
                                },
                              ),
                            ],
                          ),
                          if (item.isFlaggedDuplicate) ...[
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.amber.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Possible duplicate (${item.matches.first.isExactDate ? 'exact date' : '±1 day match'}): '
                                    '"${item.matches.first.existing.title}" on ${_fmtDate(item.matches.first.existing.date)} '
                                    '(₹${item.matches.first.existing.amount.toStringAsFixed(2)})',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  SegmentedButton<DuplicateResolution>(
                                    segments: const [
                                      ButtonSegment(
                                        value: DuplicateResolution.skip,
                                        label: Text('Skip'),
                                      ),
                                      ButtonSegment(
                                        value: DuplicateResolution.importAnyway,
                                        label: Text('Import Anyway'),
                                      ),
                                      ButtonSegment(
                                        value:
                                            DuplicateResolution.replaceExisting,
                                        label: Text('Replace Existing'),
                                      ),
                                    ],
                                    selected: {item.resolution},
                                    onSelectionChanged: (value) => setState(
                                      () => item.resolution = value.first,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: BoxDecoration(
                color: widget.cardColor,
                border: Border(
                  top: BorderSide(
                    color: theme.dividerColor.withValues(alpha: 0.5),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${_readyInsertCount + _replaceCount} selected to apply',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          'Net balance effect: ${netDelta >= 0 ? '+' : '-'}₹${netDelta.abs().toStringAsFixed(2)}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed:
                        (_saving || (_readyInsertCount + _replaceCount == 0))
                        ? null
                        : _commitImport,
                    icon: _saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check_circle_outline),
                    label: Text(
                      'Import (${_readyInsertCount + _replaceCount})',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditTitleDialog extends StatefulWidget {
  final String initialTitle;

  const _EditTitleDialog({required this.initialTitle});

  @override
  State<_EditTitleDialog> createState() => _EditTitleDialogState();
}

class _EditTitleDialogState extends State<_EditTitleDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialTitle);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Transaction Title'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: const InputDecoration(labelText: 'Title / Merchant'),
        onSubmitted: (v) => Navigator.of(context).pop(v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
