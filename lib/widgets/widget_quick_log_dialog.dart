import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/services/widget_sync_service.dart';
import 'package:mymoney/widgets/mymoney_logo.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Represents a quick-logged transaction queued from a home-screen widget,
/// floating overlay, interactive AppIntent, tray menu, or unauthenticated
/// quick-add popup.
class WidgetQuickLogEntry {
  final String id;
  final double amount;
  final bool isIncome;
  final String method; // 'UPI', 'Cash', 'Card'
  final String category;
  final String title;
  final DateTime createdAt;

  const WidgetQuickLogEntry({
    required this.id,
    required this.amount,
    required this.isIncome,
    required this.method,
    required this.category,
    required this.title,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'amount': amount,
    'isIncome': isIncome,
    'method': method,
    'category': category,
    'title': title,
    'createdAt': createdAt.toIso8601String(),
  };

  factory WidgetQuickLogEntry.fromJson(Map<String, dynamic> json) {
    final isInc = json['isIncome'] == true;
    final rawAmt = json['amount'];
    final parsedAmt = rawAmt is num
        ? rawAmt.toDouble()
        : (double.tryParse(rawAmt?.toString() ?? '') ?? 0.0);
    return WidgetQuickLogEntry(
      id:
          json['id']?.toString() ??
          'wql_${DateTime.now().microsecondsSinceEpoch}',
      amount: parsedAmt,
      isIncome: isInc,
      method: json['method']?.toString() ?? 'UPI',
      category: json['category']?.toString() ?? (isInc ? 'Income' : 'General'),
      title:
          json['title']?.toString() ??
          (isInc ? 'Quick Income' : 'Quick Expense'),
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

/// Persistent offline queue shared between Flutter, Android QuickAddWidgetActivity,
/// and iOS/macOS WidgetKit AppIntents.
class WidgetQuickLogQueue {
  static const String prefQueueKey = 'mymoney_widget_quick_log_queue';

  static Future<void> enqueue(WidgetQuickLogEntry entry) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(prefQueueKey);
    final list = <Map<String, dynamic>>[];
    if (existing != null && existing.isNotEmpty) {
      try {
        final decoded = jsonDecode(existing);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map) {
              list.add(Map<String, dynamic>.from(item));
            }
          }
        }
      } catch (_) {}
    }
    list.add(entry.toJson());
    await prefs.setString(prefQueueKey, jsonEncode(list));
  }

  static Future<List<WidgetQuickLogEntry>> drainAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(prefQueueKey);
    if (raw == null || raw.isEmpty) return const [];
    final entries = <WidgetQuickLogEntry>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        for (final item in decoded) {
          if (item is Map) {
            final entry = WidgetQuickLogEntry.fromJson(
              Map<String, dynamic>.from(item),
            );
            if (entry.amount > 0 && entry.amount.isFinite) {
              entries.add(entry);
            }
          }
        }
      }
    } catch (_) {}
    await prefs.remove(prefQueueKey);
    return entries;
  }
}

/// Frictionless floating Quick-Log popup triggered from any Home Screen widget,
/// desktop tray/menu bar, or web shortcut.
///
/// Never forces the user onto the Login/Onboarding screen to record a quick
/// transaction like ₹10 on UPI.
class WidgetQuickLogDialog extends StatefulWidget {
  final bool initialIsIncome;
  final Future<void> Function(WidgetQuickLogEntry entry)? onCommit;
  final VoidCallback? onSwitchToTransfer;

  const WidgetQuickLogDialog({
    super.key,
    this.initialIsIncome = false,
    this.onCommit,
    this.onSwitchToTransfer,
  });

  static Future<WidgetQuickLogEntry?> show(
    BuildContext context, {
    bool initialIsIncome = false,
    Future<void> Function(WidgetQuickLogEntry entry)? onCommit,
    VoidCallback? onSwitchToTransfer,
  }) {
    return showDialog<WidgetQuickLogEntry>(
      context: context,
      barrierDismissible: true,
      builder: (_) => WidgetQuickLogDialog(
        initialIsIncome: initialIsIncome,
        onCommit: onCommit,
        onSwitchToTransfer: onSwitchToTransfer,
      ),
    );
  }

  @override
  State<WidgetQuickLogDialog> createState() => _WidgetQuickLogDialogState();
}

class _WidgetQuickLogDialogState extends State<WidgetQuickLogDialog> {
  static const Color _emerald = Color(0xFF064635);
  static const List<int> _presetAmounts = [10, 20, 50, 100, 500];
  static const List<String> _channels = ['UPI', 'Cash', 'Card'];

  late bool _isIncome = widget.initialIsIncome;
  String _method = 'UPI';
  bool _saving = false;
  final TextEditingController _amountCtrl = TextEditingController();
  final TextEditingController _noteCtrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final parsed = double.tryParse(_amountCtrl.text.trim());
    if (parsed == null || !parsed.isFinite || parsed <= 0) {
      setState(
        () => _error = AppLocalizations.of(context).quickLogInvalidAmount,
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final note = _noteCtrl.text.trim();
    final entry = WidgetQuickLogEntry(
      id: 'wql_${DateTime.now().microsecondsSinceEpoch}',
      amount: parsed,
      isIncome: _isIncome,
      method: _method,
      category: note.isNotEmpty ? note : (_isIncome ? 'Income' : 'General'),
      title: note.isNotEmpty
          ? note
          : (_isIncome ? 'Quick Income' : 'Quick Expense'),
      createdAt: DateTime.now(),
    );

    try {
      if (widget.onCommit != null) {
        await widget.onCommit!(entry);
      } else {
        await WidgetQuickLogQueue.enqueue(entry);
      }
      // Best-effort snapshot balance preview update
      final current = WidgetSyncService.instance.latestSnapshot.value;
      if (current != null) {
        final delta = _isIncome ? parsed : -parsed;
        WidgetSyncService.instance.latestSnapshot.value = WidgetSnapshot(
          totalBalance: current.totalBalance + delta,
          monthlyIncome: current.monthlyIncome + (_isIncome ? parsed : 0),
          monthlyExpense: current.monthlyExpense + (_isIncome ? 0 : parsed),
          netSavings: current.netSavings + delta,
          dailyExpenses7d: current.dailyExpenses7d,
          marketRates: current.marketRates,
          recentTransactions: [
            WidgetTransactionItem(
              id: entry.id,
              title: entry.title,
              category: entry.category,
              amount: entry.amount,
              isIncome: entry.isIncome,
              dateIso: entry.createdAt.toIso8601String(),
            ),
            ...current.recentTransactions.take(3),
          ],
          currencySymbol: current.currencySymbol,
          updatedAt: DateTime.now(),
          customization: current.customization,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(entry);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = '$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final activeAccent = _isIncome
        ? (isDark ? const Color(0xFF4CD995) : const Color(0xFF159B70))
        : (isDark ? const Color(0xFFFF7A6B) : const Color(0xFFE16D55));

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const MyMoneyLogo(size: 32),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.quickLogTitle,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: MyMoneyLogo.titleColorFor(context),
                            ),
                          ),
                          Text(
                            l10n.quickLogSubtitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, size: 20),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(
                      value: false,
                      label: Text(l10n.expenseLabel),
                      icon: const Icon(Icons.remove_circle_outline, size: 16),
                    ),
                    ButtonSegment(
                      value: true,
                      label: Text(l10n.incomeLabel),
                      icon: const Icon(Icons.add_circle_outline, size: 16),
                    ),
                  ],
                  selected: {_isIncome},
                  onSelectionChanged: (v) =>
                      setState(() => _isIncome = v.first),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _amountCtrl,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: activeAccent,
                  ),
                  decoration: InputDecoration(
                    prefixText: '₹ ',
                    prefixStyle: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: activeAccent,
                    ),
                    hintText: l10n.quickLogAmountHint,
                    errorText: _error,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onSubmitted: (_) => _save(),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _presetAmounts
                      .map(
                        (amt) => ActionChip(
                          label: Text('₹$amt'),
                          visualDensity: VisualDensity.compact,
                          onPressed: () {
                            _amountCtrl.text = '$amt';
                            setState(() => _error = null);
                          },
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: _channels
                      .map(
                        (ch) => ChoiceChip(
                          label: Text(switch (ch) {
                            'Cash' => l10n.cashLabel,
                            'Card' => l10n.cardLabel,
                            _ => l10n.upiLabel,
                          }),
                          selected: _method == ch,
                          onSelected: (_) => setState(() => _method = ch),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _noteCtrl,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    hintText: l10n.quickLogNoteHint,
                    prefixIcon: const Icon(Icons.edit_note_rounded, size: 20),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onSubmitted: (_) => _save(),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: _emerald,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_rounded, size: 18),
                  label: Text(l10n.save),
                ),
                if (widget.onSwitchToTransfer != null) ...[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.onSwitchToTransfer?.call();
                    },
                    icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                    label: Text(l10n.widgetQuickTransferLabel),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
