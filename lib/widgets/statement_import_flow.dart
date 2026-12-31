import 'dart:async';
import 'dart:io';
import 'dart:developer' as developer;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/security/services/app_lock_service.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/finance_transaction.dart';
import 'package:mymoney/repositories/transaction_repository.dart';
import 'package:mymoney/services/bank_statement_parser_service.dart';
import 'package:mymoney/services/import_file_security_guard.dart';
import 'package:mymoney/services/input_sanitizer.dart';
import 'package:mymoney/services/statement_analysis_service.dart';
import 'package:mymoney/services/web_pdf_ocr_bridge.dart';
import 'package:mymoney/widgets/app_animations.dart';
import 'package:mymoney/widgets/statement_analysis_screen.dart';
import 'package:mymoney/widgets/statement_drop_zone_dialog.dart';
import 'package:mymoney/widgets/statement_import_progress_dialog.dart';

enum StatementImportMode { autoFeed, analyse, doNothing }

String _localizedStatementCategory(
  AppLocalizations localizations,
  String category,
) => switch (category) {
  'Food' => localizations.statementCategoryFood,
  'Groceries' => localizations.statementCategoryGroceries,
  'Travel' => localizations.statementCategoryTravel,
  'Fuel' => localizations.statementCategoryFuel,
  'Shopping' => localizations.statementCategoryShopping,
  'Bills' => localizations.statementCategoryBills,
  'Subscriptions' => localizations.statementCategorySubscriptions,
  'Entertainment' => localizations.statementCategoryEntertainment,
  'Health' => localizations.statementCategoryHealth,
  'Education' => localizations.statementCategoryEducation,
  'Investment' => localizations.statementCategoryInvestment,
  'Salary' => localizations.statementCategorySalary,
  'Refund' => localizations.statementCategoryRefund,
  'Work' => localizations.statementCategoryWork,
  'Transfer' => localizations.statementCategoryTransfer,
  'Personal' => localizations.statementCategoryPersonal,
  'Other' => localizations.statementCategoryOther,
  _ => category,
};

const MethodChannel _nativeFileDialogChannel = MethodChannel(
  'mymoney/native_file_dialog',
);
const MethodChannel _pdfOcrChannel = MethodChannel('mymoney/bill_ocr');
const MethodChannel _legacyOcrChannel = MethodChannel('mymoney/ocr');

Future<int?> _tryNativePdfPageCount(Uint8List pdfBytes) async {
  if (kIsWeb) return null;
  for (final channel in const [_pdfOcrChannel, _legacyOcrChannel]) {
    try {
      final count = await channel.invokeMethod<int>(
        'getPdfPageCount',
        {'bytes': pdfBytes},
      );
      if (count != null && count > 0) return count;
    } catch (_) {
      continue;
    }
  }
  return null;
}

Future<String?> _tryNativePdfPageOcr(Uint8List pdfBytes, int pageIndex) async {
  if (kIsWeb) return null;
  for (final channel in const [_pdfOcrChannel, _legacyOcrChannel]) {
    try {
      final result = await channel.invokeMethod<String>(
        'recognizePdfPage',
        {'bytes': pdfBytes, 'pageIndex': pageIndex},
      );
      final trimmed = result?.trim();
      if (trimmed != null && trimmed.isNotEmpty) return trimmed;
    } catch (_) {
      continue;
    }
  }
  return null;
}

Future<String?> _tryNativePdfOcrFallback(Uint8List pdfBytes) async {
  if (kIsWeb) return null;
  for (final channel in const [_pdfOcrChannel, _legacyOcrChannel]) {
    try {
      final result = await channel.invokeMethod<String>(
        'recognizePdfText',
        {'bytes': pdfBytes},
      );
      final trimmed = result?.trim();
      if (trimmed != null && trimmed.isNotEmpty) return trimmed;
    } catch (_) {
      continue;
    }
  }
  return null;
}

Future<({String name, Uint8List bytes})?> _pickStatementFile() async {
  return AppLockService.instance.runWithExternalPickerGuard(() async {
    if (!kIsWeb && Platform.isMacOS) {
      final res = await _nativeFileDialogChannel
          .invokeMapMethod<String, dynamic>('pickStatementFile');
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
      allowedExtensions: ImportFileSecurityGuard.allowedExtensionsList,
    );
    if (picked.isEmpty) return null;
    final file = picked.first;
    final fileSize = await file.length();
    if (fileSize != null &&
        fileSize > BankStatementParserService.maxImportFileBytes) {
      throw ArgumentError('Statement file must be 20 MB or smaller.');
    }
    final bytes = await file.readAsBytes();
    final check = ImportFileSecurityGuard.validate(
      fileName: file.name,
      bytes: bytes,
    );
    if (!check.isValid) {
      throw ArgumentError(check.errorMessage ?? 'File blocked for security.');
    }
    return (name: file.name, bytes: bytes);
  });
}

/// Creates the non-fading modal route for [StatementImportProgressDialog].
///
/// Using `Duration.zero` with an identity transition builder ensures the card
/// renders at full opacity (`1.0`) from the very first frame (e.g., `4%`) even
/// if PDF decoding immediately engages the main thread, and never lingers
/// half-transparent when replaced by the mode-selection dialog.
RawDialogRoute<void> buildStatementProgressRoute({
  required BuildContext context,
  required CapturedThemes themes,
  required String fileName,
  required ValueNotifier<StatementImportProgress> progressNotifier,
  required Color accentColor,
  required VoidCallback onCancel,
}) {
  return RawDialogRoute<void>(
    barrierDismissible: false,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: 0.56),
    transitionDuration: Duration.zero,
    transitionBuilder: (_, _, _, child) => child,
    pageBuilder: (dialogContext, _, _) => themes.wrap(
      StatementImportProgressDialog(
        fileName: fileName,
        progressNotifier: progressNotifier,
        accentColor: accentColor,
        onCancel: onCancel,
      ),
    ),
  );
}

/// Launches the end-to-end Bank Statement Import & Analysis workflow:
/// 1. Pick a `.pdf`, `.xlsx`, `.xls`, or `.csv` statement.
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
  final rootNavigator = Navigator.of(context, rootNavigator: true);
  final dialogThemes = InheritedTheme.capture(
    from: context,
    to: rootNavigator.context,
  );

  try {
    final pickedFile = await showAnimatedStatementDropZoneDialog(
      context: context,
      onPickFile: _pickStatementFile,
      accentColor: accentColor,
    );
    if (!context.mounted) return;
    if (pickedFile == null) return;

    final fileName = pickedFile.name;
    final bytes = pickedFile.bytes;
    final guardResult = ImportFileSecurityGuard.validate(
      fileName: fileName,
      bytes: bytes,
    );
    if (!guardResult.isValid) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            guardResult.errorMessage ??
                'File blocked for security. Allowed formats: PDF, XLS, XLSX, CSV, CAS.',
          ),
        ),
      );
      return;
    }
    if (bytes.isEmpty) {
      final localizations = AppLocalizations.of(context);
      messenger.showSnackBar(
        SnackBar(content: Text(localizations.statementImportNoRead)),
      );
      return;
    }

    final isPdf = fileName.trim().toLowerCase().endsWith('.pdf');
    final cancelToken = StatementImportCancellationToken();
    final progressNotifier = ValueNotifier<StatementImportProgress>(
      const StatementImportProgress(
        stage: StatementImportStage.readingFile,
        progress: 0.04,
      ),
    );
    var lastProgressUpdateMicros = 0;
    var progressDisposed = false;

    void reportProgress(StatementImportProgress progress) {
      if (progressDisposed) return;
      final now = DateTime.now().microsecondsSinceEpoch;
      final isBoundary =
          progress.progress >= 1.0 ||
          progress.stage != progressNotifier.value.stage ||
          progress.currentPage != progressNotifier.value.currentPage;
      // Throttle intermediate rebuilds to ~12 Hz unless stage/page changes.
      if (!isBoundary && now - lastProgressUpdateMicros < 80000) return;
      lastProgressUpdateMicros = now;
      progressNotifier.value = progress;
    }

    ParsedStatementResult parsed;
    WebPdfOcrBridge? webPdfOcr;
    var webOcrDisposed = false;
    void disposeWebOcrOnce() {
      if (webOcrDisposed || webPdfOcr == null) return;
      webOcrDisposed = true;
      unawaited(webPdfOcr.dispose());
    }

    final progressRoute = buildStatementProgressRoute(
      context: context,
      themes: dialogThemes,
      fileName: fileName,
      progressNotifier: progressNotifier,
      accentColor: accentColor,
      onCancel: () {
        cancelToken.cancel();
        disposeWebOcrOnce();
      },
    );
    rootNavigator.push(progressRoute);

    Future<void> closeProgressDialog() async {
      // Immediately remove the progress route without running a slow fading
      // pop transition so the card never lingers half-transparent/frozen over
      // the screen during heavy parsing or when transitioning to the next modal.
      if (progressRoute.isActive) {
        rootNavigator.removeRoute(progressRoute);
      }
      if (!progressDisposed) {
        progressDisposed = true;
        progressNotifier.dispose();
      }
      await WidgetsBinding.instance.endOfFrame;
    }

    // Yield a frame so the progress dialog renders immediately before any
    // heavy parsing/decoding starts (prevents the post-100% "Uploaded" freeze).
    await Future<void>.delayed(const Duration(milliseconds: 16));
    if (!context.mounted) {
      await closeProgressDialog();
      return;
    }

    try {
      if (isPdf) {
        if (kIsWeb) {
          webPdfOcr = createDefaultWebPdfOcrBridge();
          final supported = await webPdfOcr.isSupported();
          final bridge = supported ? webPdfOcr : null;
          parsed = await BankStatementParserService.parsePdfBytesWithOcrFallback(
            bytes,
            fileName: fileName,
            getPdfPageCount: bridge?.getPdfPageCount,
            ocrPageFallback: bridge?.ocrPdfPage,
            onProgress: reportProgress,
            cancelToken: cancelToken,
          );
        } else {
          parsed = await BankStatementParserService.parsePdfBytesWithOcrFallback(
            bytes,
            fileName: fileName,
            getPdfPageCount: _tryNativePdfPageCount,
            ocrPageFallback: _tryNativePdfPageOcr,
            ocrFallback: _tryNativePdfOcrFallback,
            onProgress: reportProgress,
            cancelToken: cancelToken,
          );
        }
      } else {
        reportProgress(
          const StatementImportProgress(
            stage: StatementImportStage.parsingTransactions,
            progress: 0.35,
          ),
        );
        await Future<void>.delayed(Duration.zero);
        parsed = await BankStatementParserService.parseBytes(
          bytes: bytes,
          fileName: fileName,
        );
        if (cancelToken.isCancelled) {
          throw const StatementImportCancelledException();
        }
        reportProgress(
          StatementImportProgress(
            stage: StatementImportStage.buildingPreview,
            progress: 0.92,
            transactionsFound: parsed.transactions.length,
          ),
        );
        await Future<void>.delayed(Duration.zero);
        reportProgress(
          StatementImportProgress(
            stage: StatementImportStage.buildingPreview,
            progress: 1.0,
            transactionsFound: parsed.transactions.length,
          ),
        );
      }
      // Yield one frame so the 100% finalizing state renders smoothly before
      // dismissing the progress dialog and presenting the Mode Selection dialog.
      await Future<void>.delayed(Duration.zero);
    } on StatementImportCancelledException {
      await closeProgressDialog();
      if (!context.mounted) return;
      final localizations = AppLocalizations.of(context);
      messenger.showSnackBar(
        SnackBar(content: Text(localizations.statementImportCancelled)),
      );
      return;
    } catch (_) {
      await closeProgressDialog();
      rethrow;
    } finally {
      if (webPdfOcr != null && !webOcrDisposed) {
        webOcrDisposed = true;
        await webPdfOcr.dispose();
      }
    }

    await closeProgressDialog();
    if (!context.mounted) return;

    if (parsed.transactions.isEmpty) {
      final localizations = AppLocalizations.of(context);
      final rawWarning = parsed.warnings.isNotEmpty ? parsed.warnings.first : '';
      final warningLower = rawWarning.toLowerCase();
      final ocrReadTextButNoRows = warningLower.contains(
        'ocr read text from this scanned pdf',
      );
      final isWebScannedPdf =
          kIsWeb &&
          isPdf &&
          !ocrReadTextButNoRows &&
          (warningLower.contains('scanned') ||
              warningLower.contains('image-only') ||
              warningLower.contains('no selectable text'));
      final title = isWebScannedPdf
          ? localizations.statementWebScannedPdfTitle
          : localizations.statementNoTransactions;
      final hint = isWebScannedPdf
          ? localizations.statementWebScannedPdfHint
          : rawWarning.isNotEmpty
          ? rawWarning
          : localizations.statementNoValidRows(parsed.fileName);
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(child: Text(hint)),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(localizations.statementOk),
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
      String? reviewedAccountId;
      String? reviewedAccountNickname;
      final reviewedParsed = await navigator.push<ParsedStatementResult>(
        AnimatedScreenRoute(
          builder: (_) => StatementCategoryReviewScreen(
            parsed: parsed,
            accounts: accounts,
            accentColor: accentColor,
            cardColor: cardColor,
            onAccountSelected: (accountId, nickname) {
              reviewedAccountId = accountId;
              reviewedAccountNickname = nickname;
            },
            onAccountNicknameUpdated: onDatabaseUpdated,
          ),
        ),
      );
      if (!context.mounted || reviewedParsed == null) return;

      final sections = await showStatementReportSectionPicker(context);
      if (!context.mounted || sections == null || sections.isEmpty) return;
      final localizations = AppLocalizations.of(context);
      final report = await StatementAnalysisReport.fromParsedAsync(
        reviewedParsed,
        localizations: localizations,
      );
      if (!context.mounted) return;
      await navigator.push(
        AnimatedScreenRoute(
          builder: (_) => StatementAnalysisScreen(
            report: report,
            parsedSource: reviewedParsed,
            initialSections: sections,
            accentColor: accentColor,
            cardColor: cardColor,
            chartColor: chartColor,
            accounts: accounts,
            initialAccountId: reviewedAccountId,
            initialAccountNickname: reviewedAccountNickname,
            onAccountNicknameUpdated: onDatabaseUpdated,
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
    final localizations = AppLocalizations.of(context);
    final message =
        error is ArgumentError &&
            error.message == 'Statement file must be 20 MB or smaller.'
        ? localizations.statementImportFileTooLarge
        : localizations.statementImportError;
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
}

Future<StatementImportMode?> showStatementImportModeDialog(
  BuildContext context,
  ParsedStatementResult parsed,
) {
  final theme = Theme.of(context);
  final localizations = AppLocalizations.of(context);
  final rootNavigator = Navigator.of(context, rootNavigator: true);
  final dialogThemes = InheritedTheme.capture(
    from: context,
    to: rootNavigator.context,
  );
  return rootNavigator.push<StatementImportMode>(
    DialogRoute<StatementImportMode>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.56),
      themes: dialogThemes,
      builder: (dialogContext) => AlertDialog(
      backgroundColor: theme.colorScheme.surface.withValues(alpha: 1.0),
      surfaceTintColor: Colors.transparent,
      title: Text(localizations.statementChooseMode),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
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
                      localizations.statementImportStats(
                        parsed.transactions.length,
                        parsed.totalIncome.toStringAsFixed(0),
                        parsed.totalExpense.toStringAsFixed(0),
                      ),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _ModeOptionCard(
                icon: Icons.playlist_add_check_rounded,
                color: const Color(0xFF159B70),
                title: localizations.statementAutoFeedMode,
                subtitle: localizations.statementAutoFeedModeDescription,
                onTap: () => Navigator.of(dialogContext)
                    .pop(StatementImportMode.autoFeed),
              ),
              const SizedBox(height: 10),
              _ModeOptionCard(
                icon: Icons.analytics_outlined,
                color: const Color(0xFF2878B5),
                title: localizations.statementAnalyseMode,
                subtitle: localizations.statementAnalyseModeDescription,
                onTap: () => Navigator.of(dialogContext)
                    .pop(StatementImportMode.analyse),
              ),
              const SizedBox(height: 10),
              _ModeOptionCard(
                icon: Icons.close_rounded,
                color: const Color(0xFF6B7280),
                title: localizations.statementDoNothingMode,
                subtitle: localizations.statementDoNothingModeDescription,
                onTap: () => Navigator.of(dialogContext)
                    .pop(StatementImportMode.doNothing),
              ),
            ],
          ),
        ),
      ),
    ),
    ),
  );
}

class StatementCategoryReviewScreen extends StatefulWidget {
  final ParsedStatementResult parsed;
  final List<FinanceAccount> accounts;
  final Color accentColor;
  final Color cardColor;
  final void Function(String? accountId, String? nickname)? onAccountSelected;
  final Future<void> Function()? onAccountNicknameUpdated;

  const StatementCategoryReviewScreen({
    super.key,
    required this.parsed,
    this.accounts = const [],
    required this.accentColor,
    required this.cardColor,
    this.onAccountSelected,
    this.onAccountNicknameUpdated,
  });

  @override
  State<StatementCategoryReviewScreen> createState() =>
      _StatementCategoryReviewScreenState();
}

class _StatementCategoryReviewScreenState
    extends State<StatementCategoryReviewScreen> {
  late final List<ParsedStatementTransaction> _rows;
  late List<FinanceAccount> _accounts;
  String? _selectedAccountId;
  bool _onlyUncategorized = false;

  @override
  void initState() {
    super.initState();
    _rows = List<ParsedStatementTransaction>.from(widget.parsed.transactions);
    _accounts = List<FinanceAccount>.from(widget.accounts);
    if (_accounts.isNotEmpty) {
      final preferred = _accounts
          .where((a) => a.type.toLowerCase() == 'upi')
          .firstOrNull;
      final initial = preferred ?? _accounts.first;
      _selectedAccountId = initial.id;
    }
  }

  Future<void> _editTransactionNickname(int index) async {
    final tx = _rows[index];
    final result = await _showEditTransactionNicknameDialog(
      context,
      transactionTitle: tx.title,
      initialNickname: tx.nickname,
    );
    if (result == null || !mounted) return;
    setState(() {
      _rows[index] = tx.copyWith(
        nickname: result.isEmpty ? null : result,
        clearNickname: result.isEmpty,
      );
    });
  }

  String _fmtDate(DateTime dt) =>
      MaterialLocalizations.of(context).formatMediumDate(dt);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = AppLocalizations.of(context);
    final autoSortedCount = _rows.where((r) => r.category != 'Other').length;
    final otherCount = _rows.length - autoSortedCount;
    final visibleIndices = <int>[
      for (var i = 0; i < _rows.length; i++)
        if (!_onlyUncategorized || _rows[i].category == 'Other') i,
    ];

    return Scaffold(
      appBar: AppBar(title: Text(localizations.statementReviewSmartCategories)),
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
                Chip(
                  label: Text(
                    localizations.statementAutoSortedCount(autoSortedCount),
                  ),
                ),
                if (otherCount > 0)
                  Chip(
                    label: Text(localizations.statementOtherCount(otherCount)),
                  ),
                FilterChip(
                  label: Text(localizations.statementShowOnlyOther),
                  selected: _onlyUncategorized,
                  onSelected: otherCount == 0
                      ? null
                      : (v) => setState(() => _onlyUncategorized = v),
                ),
                if (_accounts.isNotEmpty)
                  DropdownButton<String>(
                    value: _selectedAccountId,
                    isDense: true,
                    items: _accounts
                        .map(
                          (a) => DropdownMenuItem(
                            value: a.id,
                            child: Text(
                              a.nickname?.isNotEmpty == true
                                  ? '${a.nickname} (${a.type})'
                                  : '${a.name} (${a.type})',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val == null) return;
                      setState(() {
                        _selectedAccountId = val;
                      });
                    },
                  ),
                Chip(
                  avatar: const Icon(Icons.edit_note_rounded, size: 16),
                  label: const Text('Tap any transaction to add a nickname'),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),
          Expanded(
            child: visibleIndices.isEmpty
                ? Center(
                    child: Text(localizations.statementAllCategoriesAssigned),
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
                                        (tx.nickname != null &&
                                                tx.nickname!.trim().isNotEmpty)
                                            ? tx.nickname!.trim()
                                            : tx.title,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14.5,
                                        ),
                                      ),
                                      if (tx.nickname != null &&
                                          tx.nickname!.trim().isNotEmpty)
                                        Text(
                                          tx.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color: theme
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                        ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${_fmtDate(tx.date)} • ${tx.isIncome ? '+' : '-'}₹${tx.amount.toStringAsFixed(0)}',
                                        style: theme.textTheme.bodySmall,
                                      ),
                                      const SizedBox(height: 6),
                                      ActionChip(
                                        key: ValueKey(
                                          'review_tx_nickname_btn_$idx',
                                        ),
                                        visualDensity: VisualDensity.compact,
                                        avatar: const Icon(
                                          Icons.edit_outlined,
                                          size: 14,
                                        ),
                                        label: Text(
                                          (tx.nickname != null &&
                                                  tx.nickname!
                                                      .trim()
                                                      .isNotEmpty)
                                              ? 'Edit Nickname: ${tx.nickname!.trim()}'
                                              : 'Transaction Nickname',
                                          style: const TextStyle(fontSize: 11.5),
                                        ),
                                        onPressed: () =>
                                            _editTransactionNickname(idx),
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
                                          child: Text(
                                            _localizedStatementCategory(
                                              localizations,
                                              c,
                                            ),
                                          ),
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
                      localizations.statementTransactionsReadyForAnalysis(
                        _rows.length,
                      ),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () {
                      widget.onAccountSelected?.call(
                        _selectedAccountId,
                        null,
                      );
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
                    label: Text(localizations.statementContinueAnalyse),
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
  String? nickname;
  String category;
  String? accountOverrideId;
  final List<DuplicateMatch> matches;
  DuplicateResolution resolution;

  _ReviewRowItem({
    required this.parsed,
    required this.matches,
    required this.resolution,
  }) : title = parsed.title,
       nickname = parsed.nickname,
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
  late final List<FinanceAccount> _accountsList;
  late String _defaultAccountId;
  bool _saving = false;
  bool _onlyOtherCategories = false;

  List<FinanceAccount> get _selectableAccounts => _accountsList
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
    _accountsList = List<FinanceAccount>.from(widget.accounts);
    final selectable = _selectableAccounts.isNotEmpty
        ? _selectableAccounts
        : _accountsList;
    final defaultAcct = selectable.firstWhere(
      (a) => a.type.toLowerCase() == 'upi',
      orElse: () => selectable.first,
    );
    _defaultAccountId = defaultAcct.id;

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

  String _localizedMethodLabel(
    AppLocalizations localizations,
    FinanceAccount account,
  ) => switch (account.type.toLowerCase()) {
    'cash' => localizations.autopayCashMethod,
    'card' => localizations.autopayCardMethod,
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
      MaterialLocalizations.of(context).formatMediumDate(d);

  Future<void> _editTitle(_ReviewRowItem item) async {
    final updated = await showDialog<String>(
      context: context,
      builder: (_) => _EditTitleDialog(initialTitle: item.title),
    );
    if (updated != null && updated.trim().isNotEmpty && mounted) {
      setState(() => item.title = updated.trim());
    }
  }

  Future<void> _editNickname(_ReviewRowItem item) async {
    final updated = await _showEditTransactionNicknameDialog(
      context,
      transactionTitle: item.title,
      initialNickname: item.nickname,
    );
    if (updated == null || !mounted) return;
    setState(() => item.nickname = updated.isEmpty ? null : updated);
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
            nickname: item.nickname,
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
            nickname: item.nickname,
          ),
        );
      }
    }

    if (toInsert.isEmpty && toReplace.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context).statementNoTransactionsSelected,
          ),
        ),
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
      final localizations = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            localizations.statementImportedSummary(
              result.inserted,
              result.replaced,
            ),
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)
                .statementImportRolledBack(error.toString()),
          ),
        ),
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
    final localizations = AppLocalizations.of(context);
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
      appBar: AppBar(title: Text(localizations.statementReviewImport)),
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
                        Text(
                          localizations.statementDefaultAccount,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(width: 8),
                        DropdownButton<String>(
                          value: _defaultAccountId,
                          items: selectable
                              .map(
                                (a) => DropdownMenuItem(
                                  value: a.id,
                                  child: Text(
                                    '${a.nickname?.isNotEmpty == true ? a.nickname! : _localizedMethodLabel(localizations, a)} (₹${a.balance.toStringAsFixed(0)})',
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() {
                              _defaultAccountId = value;
                            });
                          },
                        ),
                      ],
                    ),
                    Chip(
                      label: Text(
                        localizations.statementParsedCount(_items.length),
                      ),
                    ),
                    Chip(
                      label: Text(
                        localizations.statementAutoSortedCount(autoSortedCount),
                      ),
                      backgroundColor: widget.accentColor.withValues(
                        alpha: 0.12,
                      ),
                    ),
                    if (otherCategoryCount > 0)
                      FilterChip(
                        label: Text(
                          localizations.statementReviewOtherCount(
                            otherCategoryCount,
                          ),
                        ),
                        selected: _onlyOtherCategories,
                        onSelected: (v) =>
                            setState(() => _onlyOtherCategories = v),
                      ),
                    Chip(
                      label: Text(
                        localizations.statementNewCount(_readyInsertCount),
                      ),
                      backgroundColor: const Color(0xFF159B70)
                          .withValues(alpha: 0.14),
                    ),
                    if (_duplicateCount > 0)
                      Chip(
                        label: Text(
                          localizations.statementFlaggedDuplicatesCount(
                            _duplicateCount,
                          ),
                        ),
                        backgroundColor: Colors.amber.withValues(alpha: 0.2),
                      ),
                    if (_replaceCount > 0)
                      Chip(
                        label: Text(
                          localizations.statementReplaceCount(_replaceCount),
                        ),
                      ),
                    if (_skippedCount > 0)
                      Chip(
                        label: Text(
                          localizations.statementSkippedCount(_skippedCount),
                        ),
                      ),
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
                          child: Text(localizations.statementSkipAllDuplicates),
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
                          child: Text(
                            localizations.statementReplaceAllDuplicates,
                          ),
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
                                              (item.nickname != null &&
                                                      item.nickname!
                                                          .trim()
                                                          .isNotEmpty)
                                                  ? item.nickname!.trim()
                                                  : item.title,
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
                                      if (item.nickname != null &&
                                          item.nickname!.trim().isNotEmpty)
                                        Text(
                                          item.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color: theme
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                              ),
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
                                        child: Text(
                                          _localizedStatementCategory(
                                            localizations,
                                            c,
                                          ),
                                        ),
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
                                        child: Text(
                                          _localizedMethodLabel(
                                            localizations,
                                            a,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) {
                                    setState(() => item.accountOverrideId = v);
                                  }
                                },
                              ),
                              ActionChip(
                                key: ValueKey(
                                  'autofeed_tx_nickname_btn_${item.parsed.tempId}',
                                ),
                                visualDensity: VisualDensity.compact,
                                avatar: const Icon(
                                  Icons.label_outline_rounded,
                                  size: 14,
                                ),
                                label: Text(
                                  (item.nickname != null &&
                                          item.nickname!.trim().isNotEmpty)
                                      ? 'Nickname: ${item.nickname!.trim()}'
                                      : 'Add Nickname',
                                  style: const TextStyle(fontSize: 11.5),
                                ),
                                onPressed: () => _editNickname(item),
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
                                    localizations.statementPossibleDuplicate(
                                      item.matches.first.isExactDate
                                          ? localizations
                                                .statementExactDateMatch
                                          : localizations.statementOneDayMatch,
                                      item.matches.first.existing.title,
                                      _fmtDate(
                                        item.matches.first.existing.date,
                                      ),
                                      item.matches.first.existing.amount
                                          .toStringAsFixed(2),
                                    ),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  SegmentedButton<DuplicateResolution>(
                                    segments: [
                                      ButtonSegment(
                                        value: DuplicateResolution.skip,
                                        label: Text(
                                          localizations.statementSkip,
                                        ),
                                      ),
                                      ButtonSegment(
                                        value: DuplicateResolution.importAnyway,
                                        label: Text(
                                          localizations.statementImportAnyway,
                                        ),
                                      ),
                                      ButtonSegment(
                                        value:
                                            DuplicateResolution.replaceExisting,
                                        label: Text(
                                          localizations
                                              .statementReplaceExisting,
                                        ),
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
                          localizations.statementSelectedToApply(
                            _readyInsertCount + _replaceCount,
                          ),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          localizations.statementNetBalanceEffect(
                            '${netDelta >= 0 ? '+' : '-'}₹${netDelta.abs().toStringAsFixed(2)}',
                          ),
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
                      localizations.statementImportButton(
                        _readyInsertCount + _replaceCount,
                      ),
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
    final localizations = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(localizations.statementEditTransactionTitle),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(
          labelText: localizations.statementTitleMerchant,
        ),
        onSubmitted: (v) => Navigator.of(context).pop(v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(localizations.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(localizations.save),
        ),
      ],
    );
  }
}

Future<String?> _showEditTransactionNicknameDialog(
  BuildContext context, {
  required String transactionTitle,
  String? initialNickname,
}) => showDialog<String>(
  context: context,
  builder: (_) => _EditTransactionNicknameDialog(
    transactionTitle: transactionTitle,
    initialNickname: initialNickname,
  ),
);

class _EditTransactionNicknameDialog extends StatefulWidget {
  final String transactionTitle;
  final String? initialNickname;

  const _EditTransactionNicknameDialog({
    required this.transactionTitle,
    this.initialNickname,
  });

  @override
  State<_EditTransactionNicknameDialog> createState() =>
      _EditTransactionNicknameDialogState();
}

class _EditTransactionNicknameDialogState
    extends State<_EditTransactionNicknameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialNickname ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _sanitize(String raw) => InputSanitizer.sanitizeDisplayText(
    raw,
    maxLength: InputSanitizer.maxNicknameLength,
  );

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final hasExisting =
        widget.initialNickname != null &&
        widget.initialNickname!.trim().isNotEmpty;
    return AlertDialog(
      title: const Text('Transaction Nickname'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.transactionTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            key: const ValueKey('tx_nickname_dialog_field'),
            controller: _controller,
            autofocus: true,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'Custom nickname',
              hintText: 'e.g. Friday Dinner, Office Cab',
              prefixIcon: Icon(Icons.label_outline_rounded, size: 18),
              border: OutlineInputBorder(),
            ),
            onSubmitted: (v) => Navigator.of(context).pop(_sanitize(v)),
          ),
        ],
      ),
      actions: [
        if (hasExisting)
          TextButton(
            key: const ValueKey('tx_nickname_clear_btn'),
            onPressed: () => Navigator.of(context).pop(''),
            child: const Text('Clear'),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(localizations.cancel),
        ),
        FilledButton(
          key: const ValueKey('tx_nickname_save_btn'),
          onPressed: () =>
              Navigator.of(context).pop(_sanitize(_controller.text)),
          child: Text(localizations.save),
        ),
      ],
    );
  }
}
