import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/repositories/coins_repository.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/services/bill_scan_service.dart';
import 'package:mymoney/theme/app_theme.dart';

Uint8List? decodeBillDataUri(String? path) {
  if (path == null || !path.startsWith('data:')) return null;
  final commaIndex = path.indexOf(',');
  if (commaIndex < 0) return null;
  try {
    return base64Decode(path.substring(commaIndex + 1));
  } catch (_) {
    return null;
  }
}

bool isBillPdfPath(String? path, String? name) {
  if (path != null && path.startsWith('data:application/pdf')) return true;
  if (name != null && name.toLowerCase().endsWith('.pdf')) return true;
  if (path != null && path.toLowerCase().endsWith('.pdf')) return true;
  return false;
}

Future<void> showBillAttachmentPreview({
  required BuildContext context,
  required String path,
  String? fileName,
  required ThemePalette palette,
}) {
  final isPdf = isBillPdfPath(path, fileName);
  final bytes = decodeBillDataUri(path);
  final l10n = AppLocalizations.of(context);
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog(
      insetPadding: const EdgeInsets.all(20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 720),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 10, 10),
              child: Row(
                children: [
                  Icon(
                    isPdf
                        ? Icons.picture_as_pdf_rounded
                        : Icons.receipt_long_rounded,
                    color: palette.accent,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      fileName?.isNotEmpty == true
                          ? fileName!
                          : l10n.billAttachedTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.billClosePreviewTooltip,
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: isPdf
                  ? Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.picture_as_pdf_rounded,
                            size: 64,
                            color: palette.accent,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            fileName ?? 'Receipt.pdf',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            bytes != null
                                ? l10n.billPdfSavedSize(
                                    (bytes.length / 1024).toStringAsFixed(1),
                                  )
                                : l10n.billPdfAttached,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Theme.of(dialogContext)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    )
                  : bytes != null
                  ? InteractiveViewer(
                      minScale: 0.8,
                      maxScale: 4.0,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Image.memory(bytes, fit: BoxFit.contain),
                      ),
                    )
                  : Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(l10n.billImageUnavailable),
                    ),
            ),
          ],
        ),
      ),
    ),
  );
}

class CoinsHeaderPill extends StatelessWidget {
  final int balance;
  final ThemePalette palette;
  final VoidCallback onTap;

  const CoinsHeaderPill({
    super.key,
    required this.balance,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Tooltip(
      message: l10n.coinsWalletTooltip(balance),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            margin: const EdgeInsets.only(right: 4),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.38),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('🪙', style: TextStyle(fontSize: 13, height: 1.0)),
                const SizedBox(width: 4),
                Text(
                  '$balance',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Colors.amber.shade900,
                    height: 1.0,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showCoinsWalletSheet({
  required BuildContext context,
  required ThemePalette palette,
  CoinsRepository? coinsRepository,
}) {
  final repo = coinsRepository ?? CoinsRepository();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: LiquidGlassScope.of(context) ? null : palette.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => FutureBuilder<(int, List<CoinLedgerEntry>)>(
      future: () async {
        final results = await Future.wait([
          repo.getBalance(),
          repo.getHistory(),
        ]);
        return (results[0] as int, results[1] as List<CoinLedgerEntry>);
      }(),
      builder: (context, snapshot) {
        final balance = snapshot.data?.$1 ?? 0;
        final history = snapshot.data?.$2 ?? const <CoinLedgerEntry>[];
        final theme = Theme.of(context);
        final l10n = AppLocalizations.of(context);
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.78,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.outline.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Text('🪙', style: TextStyle(fontSize: 28)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.coinsWalletTitle,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              l10n.coinsWalletEarnDescription(10),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: palette.accent.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: palette.accent.withValues(alpha: 0.22),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.coinsWalletBalanceLabel,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                  color: palette.accent,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10n.coinsWalletBalance(balance),
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w900,
                                  color: palette.accent,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF59E0B)
                                .withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            l10n.coinsWalletRewardRate(10),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Colors.amber.shade900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.09),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.26),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.card_giftcard_rounded,
                          size: 18,
                          color: Colors.amber.shade900,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.coinsWalletFutureRewardsNotice,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.amber.shade900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.coinsWalletHistoryTitle,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (snapshot.connectionState == ConnectionState.waiting)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (history.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 28),
                      child: Column(
                        children: [
                          Icon(
                            Icons.document_scanner_outlined,
                            size: 38,
                            color: theme.colorScheme.onSurfaceVariant
                                .withValues(alpha: 0.6),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l10n.coinsWalletNoCoinsYet(10),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: history.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final entry = history[index];
                          final duplicate =
                              entry.reason ==
                              CoinsRepository.reasonBillDuplicate;
                          final positive = entry.delta >= 0;
                          final color = positive
                              ? const Color(0xFF159B70)
                              : const Color(0xFFE16D55);
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              radius: 18,
                              backgroundColor: color.withValues(alpha: 0.12),
                              child: Icon(
                                positive
                                    ? Icons.add_rounded
                                    : Icons.remove_rounded,
                                color: color,
                                size: 18,
                              ),
                            ),
                            title: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    entry.description ?? entry.reason,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                ),
                                if (duplicate) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          theme.colorScheme.secondaryContainer,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      l10n.coinsWalletDuplicateBillTag,
                                      style: theme.textTheme.labelSmall,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            subtitle: Text(
                              '${entry.createdAt.toLocal().day}/${entry.createdAt.toLocal().month}/${entry.createdAt.toLocal().year}',
                              style: theme.textTheme.bodySmall,
                            ),
                            trailing: Text(
                              duplicate
                                  ? l10n.coinsWalletZeroCoins
                                  : '${positive ? '+' : ''}${entry.delta} 🪙',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: color,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

enum _BillScanInputSource { camera, gallery, file }

Future<BillScanResult?> handleBillScanFlow({
  required BuildContext context,
  required List<FinanceAccount> accounts,
  required ThemePalette palette,
  required Future<void> Function({
    required String title,
    required String category,
    required String method,
    required double amount,
    required bool isIncome,
    String? accountId,
    DateTime? date,
    String? billAttachmentPath,
    String? billAttachmentName,
    String? billFingerprint,
    String? billContentHash,
    String? billGstin,
    String? billInvoiceNumber,
    bool isBillScanned,
  })
  onSaveTransaction,
  BillScanService? scanService,
}) async {
  final service = scanService ?? BillScanService();
  try {
    final l10n = AppLocalizations.of(context);
    final isMobile =
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    final canUseCamera = kIsWeb || isMobile;
    final canUseGallery =
        kIsWeb || isMobile || defaultTargetPlatform == TargetPlatform.macOS;
    final source = await showModalBottomSheet<_BillScanInputSource>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Wrap(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Text(
                l10n.billScanChooseSource,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            if (canUseCamera)
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: Text(l10n.billScanCamera),
                onTap: () =>
                    Navigator.pop(sheetContext, _BillScanInputSource.camera),
              ),
            if (canUseGallery)
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: Text(l10n.billScanGallery),
                onTap: () =>
                    Navigator.pop(sheetContext, _BillScanInputSource.gallery),
              ),
            ListTile(
              leading: const Icon(Icons.folder_open_outlined),
              title: Text(l10n.billScanFiles),
              onTap: () =>
                  Navigator.pop(sheetContext, _BillScanInputSource.file),
            ),
          ],
        ),
      ),
    );
    if (source == null || !context.mounted) return null;
    final attachment = switch (source) {
      _BillScanInputSource.camera => await service.pickBillFromCamera(),
      _BillScanInputSource.gallery => await service.pickBillFromGallery(),
      _BillScanInputSource.file => await service.pickBillAttachment(),
    };
    if (attachment == null || !context.mounted) return null;
    final scan = await service.scanBill(attachment: attachment);
    if (!context.mounted) return scan;

    final confirmed = await showDialog<BillScanResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DetectedBillDialog(
        scan: scan,
        accounts: accounts,
        palette: palette,
        onSave: onSaveTransaction,
      ),
    );
    return confirmed ?? scan;
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error
                .toString()
                .replaceFirst('Invalid argument(s): ', '')
                .replaceFirst('Bad state: ', ''),
          ),
        ),
      );
    }
    return null;
  }
}

class _DetectedBillDialog extends StatefulWidget {
  final BillScanResult scan;
  final List<FinanceAccount> accounts;
  final ThemePalette palette;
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
    String? billFingerprint,
    String? billContentHash,
    String? billGstin,
    String? billInvoiceNumber,
    bool isBillScanned,
  })
  onSave;

  const _DetectedBillDialog({
    required this.scan,
    required this.accounts,
    required this.palette,
    required this.onSave,
  });

  @override
  State<_DetectedBillDialog> createState() => _DetectedBillDialogState();
}

class _DetectedBillDialogState extends State<_DetectedBillDialog> {
  static const _categories = [
    'Food',
    'Groceries',
    'Fuel',
    'Travel',
    'Shopping',
    'Bills',
    'Subscriptions',
    'Entertainment',
    'Health',
    'Education',
    'Personal',
    'Other',
  ];

  late final TextEditingController _merchantController;
  late final TextEditingController _amountController;
  late final TextEditingController _gstinController;
  late final TextEditingController _invoiceNumberController;
  late String _category;
  late DateTime _date;
  String? _accountId;
  bool _saving = false;
  late bool _alreadyScanned;

  @override
  void initState() {
    super.initState();
    _merchantController = TextEditingController(text: widget.scan.merchant);
    _amountController = TextEditingController(
      text: widget.scan.amount > 0 ? widget.scan.amount.toStringAsFixed(2) : '',
    );
    _gstinController = TextEditingController(text: widget.scan.gstin ?? '');
    _invoiceNumberController = TextEditingController(
      text: widget.scan.invoiceNumber ?? '',
    );
    _category = _categories.contains(widget.scan.category)
        ? widget.scan.category
        : 'Bills';
    _date = widget.scan.date;
    _accountId = widget.accounts.isNotEmpty ? widget.accounts.first.id : null;
    _alreadyScanned = widget.scan.alreadyScanned;
  }

  @override
  void dispose() {
    _merchantController.dispose();
    _amountController.dispose();
    _gstinController.dispose();
    _invoiceNumberController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final merchant = _merchantController.text.trim();
    final amount = double.tryParse(_amountController.text.trim());
    if (merchant.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.billEnterMerchantOrTitle)),
      );
      return;
    }
    if (amount == null || !amount.isFinite || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.billEnterValidTotal)),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final fp = CoinsRepository.computeBillFingerprint(
        bytes: widget.scan.attachment.bytes,
        merchant: merchant,
        amount: amount,
        date: _date,
        gstin: _gstinController.text,
        invoiceNumber: _invoiceNumberController.text,
      );
      final duplicate = await CoinsRepository().isFingerprintUsed(
        fp,
        contentHash: widget.scan.contentHash,
      );
      final acct = widget.accounts.firstWhere(
        (a) => a.id == _accountId,
        orElse: () => const FinanceAccount(
          id: 'default_upi',
          name: 'UPI',
          type: 'UPI',
          balance: 0,
        ),
      );
      final cleanGstin = _gstinController.text.trim().isEmpty
          ? null
          : _gstinController.text.trim().toUpperCase();
      final cleanInvoice = _invoiceNumberController.text.trim().isEmpty
          ? null
          : _invoiceNumberController.text.trim();
      await widget.onSave(
        title: merchant,
        category: _category,
        method: acct.type == 'Card' ? 'Debit Card' : acct.type,
        amount: amount,
        isIncome: false,
        accountId: _accountId,
        date: _date,
        billAttachmentPath: widget.scan.attachment.path,
        billAttachmentName: widget.scan.attachment.name,
        billFingerprint: fp,
        billContentHash: widget.scan.contentHash,
        billGstin: cleanGstin,
        billInvoiceNumber: cleanInvoice,
        isBillScanned: true,
      );
      if (!mounted) return;
      Navigator.of(context).pop(
        BillScanResult(
          attachment: widget.scan.attachment,
          merchant: merchant,
          amount: amount,
          date: _date,
          category: _category,
          fingerprint: fp,
          contentHash: widget.scan.contentHash,
          alreadyScanned: duplicate || _alreadyScanned,
          gstin: cleanGstin,
          invoiceNumber: cleanInvoice,
          ocrEngine: widget.scan.ocrEngine,
          lineItems: widget.scan.lineItems,
          rawText: widget.scan.rawText,
        ),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            duplicate || _alreadyScanned
                ? 'Saved! This bill was already scanned — no extra coins awarded.'
                : 'Transaction saved! You earned +10 MyMoney Coins 🪙',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.billSaveFailed(error.toString()))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPdf = widget.scan.attachment.isPdf;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: widget.palette.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.document_scanner_rounded,
              color: widget.palette.accent,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Detected Transaction from Bill',
              style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_alreadyScanned)
                Container(
                  padding: const EdgeInsets.all(10),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: Colors.amber.shade900,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'This bill was already scanned — no extra coins awarded.',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.amber.shade900,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('🪙', style: TextStyle(fontSize: 16)),
                      const SizedBox(width: 6),
                      Text(
                        '+10 MyMoney Coins on save',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                          color: Colors.amber.shade900,
                        ),
                      ),
                    ],
                  ),
                ),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  height: 110,
                  color: theme.colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.5,
                  ),
                  child: isPdf
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.picture_as_pdf_rounded,
                              color: widget.palette.accent,
                              size: 32,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                widget.scan.attachment.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        )
                      : Image.memory(
                          widget.scan.attachment.bytes,
                          fit: BoxFit.cover,
                        ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _merchantController,
                decoration: const InputDecoration(
                  labelText: 'Merchant / Title',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Total Amount (₹)',
                  prefixText: '₹ ',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _gstinController,
                textCapitalization: TextCapitalization.characters,
                maxLength: 15,
                decoration: InputDecoration(
                  labelText: AppLocalizations.of(context).billScanGstinLabel,
                  border: const OutlineInputBorder(),
                  counterText: '',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _invoiceNumberController,
                decoration: InputDecoration(
                  labelText: AppLocalizations.of(context)
                      .billScanInvoiceNumberLabel,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                ),
                items: _categories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setState(() => _category = v ?? 'Bills'),
              ),
              if (widget.accounts.isNotEmpty) ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _accountId,
                  decoration: const InputDecoration(
                    labelText: 'Account',
                    border: OutlineInputBorder(),
                  ),
                  items: widget.accounts
                      .map(
                        (a) =>
                            DropdownMenuItem(value: a.id, child: Text(a.name)),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _accountId = v),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(AppLocalizations.of(context).cancel),
        ),
        FilledButton.icon(
          onPressed: _saving ? null : _save,
          icon: Icon(
            _alreadyScanned ? Icons.check_rounded : Icons.auto_awesome_rounded,
            size: 18,
          ),
          label: Text(
            _saving
                ? 'Saving…'
                : _alreadyScanned
                ? 'Save Transaction'
                : 'Save & Earn Coins',
          ),
        ),
      ],
    );
  }
}
