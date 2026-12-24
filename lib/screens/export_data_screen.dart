import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/repositories/cas_repository.dart';
import 'package:mymoney/repositories/category_rule_repository.dart';
import 'package:mymoney/repositories/investment_repository.dart';
import 'package:mymoney/repositories/lending_repository.dart';
import 'package:mymoney/repositories/refund_repository.dart';
import 'package:mymoney/repositories/transaction_repository.dart';
import 'package:mymoney/services/data_export_service.dart';

/// Settings → Export Data & Reports screen with two clean modes:
/// 1. Detailed Analysis Report (PDF/CSV with charts & category breakdown)
/// 2. Complete App Data Export (date range, 7 selectable sections, PDF/XLSX/CSV/JSON)
class ExportDataScreen extends StatefulWidget {
  final Color accentColor;
  const ExportDataScreen({super.key, this.accentColor = const Color(0xFF064635)});

  @override
  State<ExportDataScreen> createState() => _ExportDataScreenState();
}

class _ExportDataScreenState extends State<ExportDataScreen> {
  String _mode = 'complete'; // 'analysis' | 'complete'
  ExportFormat _format = ExportFormat.pdf;
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 90));
  DateTime _endDate = DateTime.now();
  bool _exporting = false;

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

  Future<void> _runExport() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final txs = await TransactionRepository().getTransactions();
      final invs = await InvestmentRepository().getActivity();
      final cas = await CasRepository().getHoldings();
      final refunds = await RefundRepository().getRefunds();
      final lending = await LendingRepository().getEntries();
      final rules = await CategoryRuleRepository().getRules();

      final sections = _mode == 'analysis'
          ? {ExportSection.analysis, ExportSection.transactions}
          : _selectedSections;

      final bundle = ExportDataBundle(
        startDate: _startDate,
        endDate: _endDate,
        sections: sections,
        transactions: txs,
        investments: invs,
        casHoldings: cas,
        refunds: refunds,
        lendingEntries: lending,
        rules: rules,
      );

      final format = _mode == 'analysis' &&
              (_format == ExportFormat.json || _format == ExportFormat.xlsx)
          ? ExportFormat.pdf
          : _format;
      final bytes = await DataExportService.export(bundle: bundle, format: format);
      final ext = switch (format) {
        ExportFormat.pdf => 'pdf',
        ExportFormat.xlsx => 'xlsx',
        ExportFormat.csv => 'csv',
        ExportFormat.json => 'json',
      };
      final fileName =
          'mymoney_${_mode}_${DateTime.now().toIso8601String().split('T').first}.$ext';

      final savedPath = await FilePicker.saveFile(
        dialogTitle: 'Save MyMoney Export',
        fileName: fileName,
        bytes: bytes,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            savedPath == null
                ? 'Export prepared ($fileName, ${(bytes.length / 1024).toStringAsFixed(1)} KB).'
                : 'Saved $fileName successfully.',
          ),
        ),
      );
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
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
          const SizedBox(height: 16),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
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
            'Export Format',
            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: (_mode == 'analysis'
                    ? [ExportFormat.pdf, ExportFormat.csv]
                    : ExportFormat.values)
                .map((f) {
              final label = switch (f) {
                ExportFormat.pdf => 'PDF',
                ExportFormat.xlsx => 'Excel (.xlsx)',
                ExportFormat.csv => 'CSV',
                ExportFormat.json => 'JSON Backup',
              };
              return ChoiceChip(
                label: Text(label),
                selected: _format == f,
                onSelected: (_) => setState(() => _format = f),
              );
            }).toList(),
          ),
          if (_mode == 'complete') ...[
            const SizedBox(height: 16),
            Text(
              'Sections to Include',
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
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
            label: Text(_exporting ? 'Generating Report...' : 'Generate & Export'),
          ),
        ],
      ),
    );
  }
}
