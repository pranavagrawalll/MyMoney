import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/security/services/app_lock_service.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/cas_holding.dart';
import 'package:mymoney/repositories/cas_repository.dart';
import 'package:mymoney/services/cas_pdf_parser_service.dart';
import 'package:mymoney/utils/currency_formatter.dart';

/// Displays Mutual Fund / CAS holdings & XIRR inside the Portfolio sub-tab,
/// with local CAMS / KFintech CAS PDF import. Strictly separate from
/// Cash + Card + UPI Total Balance.
class CasPortfolioSection extends StatefulWidget {
  final Color accentColor;
  const CasPortfolioSection({
    super.key,
    this.accentColor = const Color(0xFF064635),
  });

  @override
  State<CasPortfolioSection> createState() => _CasPortfolioSectionState();
}

class _CasPortfolioSectionState extends State<CasPortfolioSection> {
  final CasRepository _repo = CasRepository();
  List<CasHolding> _holdings = const [];
  bool _loading = true;
  bool _importing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await _repo.getHoldings();
    if (!mounted) return;
    setState(() {
      _holdings = items;
      _loading = false;
    });
  }

  Future<void> _importCasPdf() async {
    if (_importing) return;
    final files = await AppLockService.instance.runWithExternalPickerGuard(
      () => FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
      ),
    );
    if (files.isEmpty) return;
    final file = files.first;
    setState(() => _importing = true);
    try {
      final bytes = await file.readAsBytes();
      var result = CasPdfParserService.parsePdfBytes(
        bytes: bytes,
        fileName: file.name,
      );
      if (result.holdings.isEmpty && mounted) {
        final pwCtrl = TextEditingController();
        final l10n = AppLocalizations.of(context);
        final password = await showDialog<String>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(l10n.casPasswordTitle),
            content: TextField(
              controller: pwCtrl,
              obscureText: true,
              decoration: InputDecoration(
                labelText: l10n.casPasswordLabel,
                border: const OutlineInputBorder(),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(null),
                child: Text(l10n.casSkipLabel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(pwCtrl.text.trim()),
                child: Text(l10n.autopayRetry),
              ),
            ],
          ),
        );
        if (password != null && password.isNotEmpty) {
          result = CasPdfParserService.parsePdfBytes(
            bytes: bytes,
            fileName: file.name,
            password: password,
          );
        }
      }

      if (result.holdings.isNotEmpty) {
        await _repo.upsertHoldings(result.holdings);
        await _load();
        if (!mounted) return;
        final xirrStr = result.portfolioXirrPercent != null
            ? ' • XIRR ${result.portfolioXirrPercent!.toStringAsFixed(2)}%'
            : '';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Imported ${result.holdings.length} scheme(s) from ${result.sourceProvider ?? 'CAS'}$xirrStr.',
            ),
          ),
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result.warnings.isNotEmpty
                  ? result.warnings.first
                  : 'No holdings detected in CAS PDF.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalInvested =
        _holdings.fold<double>(0, (s, h) => s + h.investedValue);
    final totalCurrent =
        _holdings.fold<double>(0, (s, h) => s + h.currentValue);
    final allCashflows = <CasCashflow>[
      for (final h in _holdings) ...h.cashflows,
    ];
    final xirr = allCashflows.length >= 2
        ? CasPdfParserService.calculateXirr(allCashflows)
        : null;

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.account_balance_rounded,
                    color: widget.accentColor, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppLocalizations.of(context).casHoldingsTitle,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        AppLocalizations.of(context).casSeparateSubtitle,
                        style: theme.textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: _importing ? null : _importCasPdf,
                  icon: _importing
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.upload_file_rounded, size: 16),
                  label: Text(AppLocalizations.of(context).importCasLabel),
                ),
              ],
            ),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_holdings.isEmpty) ...[
              const SizedBox(height: 10),
              Text(
                AppLocalizations.of(context).casDescriptionText,
                style: theme.textTheme.bodySmall,
              ),
            ] else ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Invested: ${CurrencyFormatter.format(totalInvested)}',
                      style: theme.textTheme.labelMedium,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Current: ${CurrencyFormatter.format(totalCurrent)}',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: widget.accentColor,
                      ),
                    ),
                  ),
                  if (xirr != null)
                    Chip(
                      label: Text(
                        'XIRR ${xirr.toStringAsFixed(1)}%',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      ),
                    ),
                ],
              ),
              const Divider(height: 16),
              for (final h in _holdings.take(12))
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    h.schemeName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Folio ${h.folio} • ${h.units.toStringAsFixed(2)} units @ ₹${h.nav.toStringAsFixed(2)}',
                  ),
                  trailing: Text(
                    CurrencyFormatter.format(h.currentValue),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
