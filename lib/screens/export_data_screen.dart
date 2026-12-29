import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/security/services/app_lock_service.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/repositories/account_repository.dart';
import 'package:mymoney/repositories/autopay_repository.dart';
import 'package:mymoney/repositories/cas_repository.dart';
import 'package:mymoney/repositories/category_rule_repository.dart';
import 'package:mymoney/repositories/investment_repository.dart';
import 'package:mymoney/repositories/lending_repository.dart';
import 'package:mymoney/repositories/refund_repository.dart';
import 'package:mymoney/repositories/safekeeping_repository.dart';
import 'package:mymoney/repositories/transaction_repository.dart';
import 'package:mymoney/repositories/transfer_repository.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/services/data_export_service.dart';

typedef ExportDataLoader = Future<ExportDataBundle> Function({
  required DateTime startDate,
  required DateTime endDate,
  required Set<ExportSection> sections,
  required ReportType reportType,
});

typedef ExportSaveFileHandler = Future<String?> Function({
  required String dialogTitle,
  required String fileName,
  required Uint8List bytes,
});

/// Settings → Export Data & Reports screen with two modes:
/// 1. Detailed Analysis Report (PDF/CSV/TXT with category breakdown)
/// 2. Complete App Data Export with explicit choice of:
///    - Regular Report (existing export behavior and selectable sections)
///    - CA Report (Chartered Accountant–grade report with reconciliation & audit notes)
class ExportDataScreen extends StatefulWidget {
  final Color accentColor;
  final ExportDataLoader? dataLoader;
  final ExportSaveFileHandler? saveFileHandler;

  const ExportDataScreen({
    super.key,
    this.accentColor = const Color(0xFF064635),
    this.dataLoader,
    this.saveFileHandler,
  });

  @override
  State<ExportDataScreen> createState() => _ExportDataScreenState();
}

class _ExportDataScreenState extends State<ExportDataScreen> {
  String _mode = 'complete'; // 'analysis' | 'complete'
  ReportType _reportType = ReportType.regular;
  ExportFormat _format = ExportFormat.pdf;
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 90));
  DateTime _endDate = DateTime.now();
  bool _exporting = false;
  String? _lastSavedMessage;

  final Set<ExportSection> _selectedSections = {
    ExportSection.transactions,
    ExportSection.analysis,
    ExportSection.investments,
    ExportSection.refundStatus,
    ExportSection.duplicates,
    ExportSection.lendingLedger,
    ExportSection.tagsAndRules,
  };

  static const _sectionLabels = <ExportSection, String>{
    ExportSection.transactions: 'Transactions',
    ExportSection.analysis: 'Analysis & Graphs',
    ExportSection.investments: 'Investments & Portfolio',
    ExportSection.refundStatus: 'Refund Status',
    ExportSection.duplicates: 'Duplicate Transactions',
    ExportSection.lendingLedger: 'Lent / Borrowed Ledger',
    ExportSection.tagsAndRules: 'Tags & Custom Rules',
  };

  Future<void> _pickDateRange() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2018),
      lastDate: DateTime(2100),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
    );
    if (range != null && mounted) {
      setState(() {
        _startDate = range.start;
        _endDate = range.end;
      });
    }
  }

  Future<ExportDataBundle> _defaultLoadBundle({
    required DateTime startDate,
    required DateTime endDate,
    required Set<ExportSection> sections,
    required ReportType reportType,
  }) async {
    final txs = await TransactionRepository().getTransactions();
    final invs = await InvestmentRepository().getActivity();
    final cas = await CasRepository().getHoldings();
    final refunds = await RefundRepository().getRefunds();
    final lending = await LendingRepository().getEntries();
    final rules = await CategoryRuleRepository().getRules();

    if (reportType == ReportType.ca) {
      final accounts = await AccountRepository().getAccounts();
      final transfers = await TransferRepository().getTransfers();
      final safekeeping = await SafekeepingRepository().getEntries();
      final autopay = await AutopayRepository().getMandates();
      return ExportDataBundle(
        startDate: startDate,
        endDate: endDate,
        sections: ExportSection.values.toSet(),
        reportType: ReportType.ca,
        transactions: txs,
        accounts: accounts,
        transfers: transfers,
        investments: invs,
        casHoldings: cas,
        refunds: refunds,
        lendingEntries: lending,
        safekeepingEntries: safekeeping,
        autopayMandates: autopay,
        rules: rules,
      );
    }

    return ExportDataBundle(
      startDate: startDate,
      endDate: endDate,
      sections: sections,
      reportType: ReportType.regular,
      transactions: txs,
      investments: invs,
      casHoldings: cas,
      refunds: refunds,
      lendingEntries: lending,
      rules: rules,
    );
  }

  Future<void> _runExport() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final isCaReport = _mode == 'complete' && _reportType == ReportType.ca;
      final sections = _mode == 'analysis'
          ? {ExportSection.analysis, ExportSection.transactions}
          : (isCaReport ? ExportSection.values.toSet() : _selectedSections);

      final loader = widget.dataLoader ?? _defaultLoadBundle;
      final bundle = await loader(
        startDate: _startDate,
        endDate: _endDate,
        sections: sections,
        reportType: isCaReport ? ReportType.ca : ReportType.regular,
      );

      final format = _mode == 'analysis' &&
              (_format == ExportFormat.json || _format == ExportFormat.xlsx)
          ? ExportFormat.pdf
          : _format;
      final bytes = await DataExportService.export(
        bundle: bundle,
        format: format,
      );
      final ext = switch (format) {
        ExportFormat.pdf => 'pdf',
        ExportFormat.xlsx => 'xlsx',
        ExportFormat.csv => 'csv',
        ExportFormat.json => 'json',
        ExportFormat.txt => 'txt',
      };
      final slug = isCaReport ? 'ca_report' : _mode;
      final fileName =
          'mymoney_${slug}_${DateTime.now().toIso8601String().split('T').first}.$ext';

      final saveHandler = widget.saveFileHandler ??
          ({
            required String dialogTitle,
            required String fileName,
            required Uint8List bytes,
          }) async =>
              (await FilePicker.saveFile(
                dialogTitle: dialogTitle,
                fileName: fileName,
                bytes: bytes,
              ))
                  ?.toString();

      final savedPath = await AppLockService.instance
          .runWithExternalPickerGuard(
            () => saveHandler(
              dialogTitle: isCaReport
                  ? 'Save MyMoney CA Report'
                  : 'Save MyMoney Export',
              fileName: fileName,
              bytes: bytes,
            ),
          );

      if (!mounted) return;
      final msg = savedPath == null
          ? 'Export prepared ($fileName, ${(bytes.length / 1024).toStringAsFixed(1)} KB).'
          : 'Saved $fileName to $savedPath';
      setState(() => _lastSavedMessage = msg);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } catch (e) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.exportFailedError(e.toString()))),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Widget _reportTypeCard({
    required ReportType type,
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    final selected = _reportType == type;
    final theme = Theme.of(context);
    return Expanded(
      child: Material(
        color: selected
            ? widget.accentColor.withValues(
                alpha: LiquidGlassScope.of(context) ? 0.20 : 0.10,
              )
            : (LiquidGlassScope.of(context)
                  ? theme.colorScheme.surface.withValues(
                      alpha: theme.brightness == Brightness.dark ? 0.22 : 0.26,
                    )
                  : theme.colorScheme.surface),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          key: ValueKey('export_report_type_${type.name}'),
          borderRadius: BorderRadius.circular(14),
          onTap: () => setState(() => _reportType = type),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected
                    ? widget.accentColor
                    : theme.colorScheme.outline.withValues(alpha: 0.45),
                width: selected ? 2 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      icon,
                      size: 20,
                      color: selected
                          ? widget.accentColor
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                    const Spacer(),
                    Icon(
                      selected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      size: 18,
                      color: selected
                          ? widget.accentColor
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: selected ? widget.accentColor : null,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 11.2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final isCaReport = _mode == 'complete' && _reportType == ReportType.ca;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.exportDataTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<String>(
            segments: [
              ButtonSegment(
                value: 'analysis',
                label: Text(l10n.exportAnalysisReport),
                icon: const Icon(Icons.bar_chart_rounded, size: 18),
              ),
              ButtonSegment(
                value: 'complete',
                label: Text(l10n.exportCompleteExport),
                icon: const Icon(Icons.inventory_2_outlined, size: 18),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: (s) => setState(() => _mode = s.first),
          ),
          if (_mode == 'complete') ...[
            const SizedBox(height: 16),
            Text(
              l10n.exportReportTypeLabel,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _reportTypeCard(
                  type: ReportType.regular,
                  title: l10n.exportReportRegularTitle,
                  subtitle: l10n.exportReportRegularSubtitle,
                  icon: Icons.description_outlined,
                ),
                const SizedBox(width: 10),
                _reportTypeCard(
                  type: ReportType.ca,
                  title: l10n.exportReportCaTitle,
                  subtitle: l10n.exportReportCaSubtitle,
                  icon: Icons.account_balance_outlined,
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            child: ListTile(
              leading: Icon(Icons.date_range_rounded, color: widget.accentColor),
              title: Text(l10n.exportDateRange),
              subtitle: Text(
                '${_startDate.toIso8601String().split('T').first}  →  ${_endDate.toIso8601String().split('T').first}',
              ),
              trailing: Text(l10n.exportChangeLabel),
              onTap: _pickDateRange,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              ('30D', 30),
              ('90D', 90),
              ('1Y', 365),
              ('All', 3650),
            ].map((p) {
              return ActionChip(
                label: Text(p.$1),
                onPressed: () => setState(() {
                  _endDate = DateTime.now();
                  _startDate = _endDate.subtract(Duration(days: p.$2));
                }),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.exportFormatLabel,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: (_mode == 'analysis'
                    ? [ExportFormat.pdf, ExportFormat.csv, ExportFormat.txt]
                    : ExportFormat.values)
                .map((f) {
              final label = switch (f) {
                ExportFormat.pdf => 'PDF',
                ExportFormat.xlsx => 'Excel (.xlsx)',
                ExportFormat.csv => 'CSV',
                ExportFormat.json => 'JSON Backup',
                ExportFormat.txt => l10n.exportFormatTxt,
              };
              return ChoiceChip(
                key: ValueKey('export_format_${f.name}'),
                label: Text(label),
                selected: _format == f,
                onSelected: (_) => setState(() => _format = f),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                Icons.folder_open_rounded,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.exportSaveDestinationNote,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
          if (isCaReport) ...[
            const SizedBox(height: 16),
            Card(
              key: const ValueKey('export_ca_schedules_card'),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: widget.accentColor.withValues(alpha: 0.35),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.fact_check_outlined,
                          size: 18,
                          color: widget.accentColor,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.exportCaSchedulesTitle,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: widget.accentColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.exportCaSchedulesList,
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            size: 16,
                            color: Colors.amber,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l10n.exportCaDisclaimerShort,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 11.2,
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
          ] else if (_mode == 'complete') ...[
            const SizedBox(height: 16),
            Text(
              'Sections to Include',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: ExportSection.values.map((section) {
                  final checked = _selectedSections.contains(section);
                  return CheckboxListTile(
                    value: checked,
                    activeColor: widget.accentColor,
                    title: Text(_sectionLabels[section]!),
                    onChanged: (v) {
                      setState(() {
                        if (v == true) {
                          _selectedSections.add(section);
                        } else if (_selectedSections.length > 1) {
                          _selectedSections.remove(section);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton.icon(
            key: const ValueKey('export_generate_button'),
            style: FilledButton.styleFrom(
              backgroundColor: widget.accentColor,
              minimumSize: const Size.fromHeight(50),
            ),
            onPressed: _exporting ? null : _runExport,
            icon: _exporting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.download_rounded),
            label: Text(
              _exporting
                  ? 'Generating Report...'
                  : (isCaReport
                      ? 'Generate & Save CA Report'
                      : 'Generate & Export'),
            ),
          ),
          if (_lastSavedMessage != null) ...[
            const SizedBox(height: 10),
            Text(
              _lastSavedMessage!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: widget.accentColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
