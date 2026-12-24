import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/services/investment_historical_price_service.dart';

class AddGrowwInstrumentDialog extends StatefulWidget {
  final InvestmentHistoricalPriceService service;
  final bool isEtf;

  const AddGrowwInstrumentDialog({
    super.key,
    required this.service,
    required this.isEtf,
  });

  @override
  State<AddGrowwInstrumentDialog> createState() =>
      _AddGrowwInstrumentDialogState();
}

class _AddGrowwInstrumentDialogState extends State<AddGrowwInstrumentDialog> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  List<StockSearchResult> _results = [];
  bool _searching = false;
  String? _error;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _runSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) {
      if (!mounted) return;
      setState(() {
        _results = [];
        _searching = false;
        _error = null;
      });
      return;
    }
    if (!mounted) return;
    setState(() {
      _searching = true;
      _error = null;
    });
    try {
      final matches = await widget.service.searchStocks(trimmed);
      if (!mounted) return;
      setState(() {
        _results = matches;
        _searching = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _searching = false;
        _error = error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.isEtf ? 'Add ETF (Groww)' : 'Add custom stock'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: widget.isEtf
                    ? 'ETF symbol or name'
                    : 'Stock name or symbol',
                hintText: widget.isEtf
                    ? 'e.g. NIFTYBEES, GOLDBEES, BANKBEES'
                    : 'e.g. RELIANCE, TCS, Tata Motors',
                helperText: 'Powered by Groww (NSE/BSE)',
              ),
              onChanged: (value) {
                _debounce?.cancel();
                _debounce = Timer(
                  const Duration(milliseconds: 350),
                  () => _runSearch(value),
                );
              },
              onSubmitted: (value) => Navigator.of(context).pop(value),
            ),
            if (_searching)
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: LinearProgressIndicator(minHeight: 2),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _error!,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ),
            if (_results.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 8),
                constraints: const BoxConstraints(maxHeight: 210),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _results.length,
                  itemBuilder: (context, index) {
                    final item = _results[index];
                    return ListTile(
                      dense: true,
                      title: Text(item.title),
                      subtitle: Text('${item.exchange}: ${item.symbol}'),
                      trailing: const Icon(Icons.add_circle_outline),
                      onTap: () => Navigator.of(context).pop(item.normalizedTicker),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(AppLocalizations.of(context).cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(widget.isEtf ? 'Add ETF' : 'Add stock'),
        ),
      ],
    );
  }
}
