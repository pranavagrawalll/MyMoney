import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/services/amount_visibility_service.dart';
import 'package:mymoney/services/custom_category_service.dart';
import 'package:mymoney/services/transaction_template_service.dart';
import 'package:mymoney/utils/currency_formatter.dart';
import 'package:mymoney/widgets/undo_delete_toast.dart';

int _templateUndoSnackToken = 0;

/// Shows a transient, non-sticky floating `SnackBar` matching the deleted
/// transaction [UndoDeleteBanner] lifecycle (4s countdown ring, swipe to
/// dismiss, `clearSnackBars()` guard, and instant `Undo` restoration).
void showTemplateRemovedSnackBar(
  BuildContext context, {
  required TransactionTemplate template,
  required int? index,
  Color? accentColor,
  ScaffoldMessengerState? messenger,
}) {
  final targetMessenger = messenger ?? ScaffoldMessenger.maybeOf(context);
  if (targetMessenger == null) return;
  final theme = Theme.of(context);
  final effectiveAccent = accentColor ?? theme.colorScheme.primary;
  final token = ++_templateUndoSnackToken;
  var closed = false;
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? controller;

  void dismissIfActive() {
    if (closed || token != _templateUndoSnackToken) return;
    closed = true;
    controller?.close();
  }

  targetMessenger.removeCurrentSnackBar(reason: SnackBarClosedReason.remove);
  targetMessenger.clearSnackBars();
  controller = targetMessenger.showSnackBar(
    SnackBar(
      persist: false,
      duration: const Duration(seconds: 4),
      behavior: SnackBarBehavior.floating,
      dismissDirection: DismissDirection.horizontal,
      backgroundColor: Colors.transparent,
      elevation: 0,
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      content: Center(
        child: UndoDeleteBanner(
          key: ValueKey('template_removed_undo_$token'),
          duration: const Duration(seconds: 4),
          message: 'Removed "${template.title}" template',
          accentColor: effectiveAccent,
          onUndo: () {
            dismissIfActive();
            TransactionTemplateService.instance.restoreTemplate(
              template,
              index: index,
            );
          },
          onTimeout: dismissIfActive,
        ),
      ),
    ),
  );
  controller.closed.whenComplete(() {
    closed = true;
  });
}

/// Opens a dialog to create a new saved 1-tap template or edit an existing one.
Future<TransactionTemplate?> showTemplateEditorDialog(
  BuildContext context, {
  TransactionTemplate? existing,
  List<FinanceAccount> accounts = const [],
  String currency = '₹',
}) {
  return showDialog<TransactionTemplate>(
    context: context,
    builder: (_) => _TemplateEditorDialog(
      existing: existing,
      accounts: accounts,
      currency: currency,
    ),
  );
}

class _TemplateEditorDialog extends StatefulWidget {
  final TransactionTemplate? existing;
  final List<FinanceAccount> accounts;
  final String currency;

  const _TemplateEditorDialog({
    this.existing,
    this.accounts = const [],
    this.currency = '₹',
  });

  @override
  State<_TemplateEditorDialog> createState() => _TemplateEditorDialogState();
}

class _TemplateEditorDialogState extends State<_TemplateEditorDialog> {
  static const _methods = [
    'Cash',
    'UPI',
    'Google Pay',
    'PhonePe',
    'Paytm',
    'Debit Card',
    'Credit Card',
    'Bank Transfer',
  ];
  static const _quickCategories = [
    'Food',
    'Travel',
    'Bills',
    'Shopping',
    'Health',
    'Education',
    'Salary',
    'Other',
  ];

  late final TextEditingController _titleCtrl;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _categoryCtrl;
  late bool _isIncome;
  late String _method;
  String? _selectedAccountId;
  String? _errorText;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _titleCtrl = TextEditingController(text: existing?.title ?? '');
    _amountCtrl = TextEditingController(
      text: existing != null
          ? (existing.amount == existing.amount.roundToDouble()
                ? existing.amount.toStringAsFixed(0)
                : existing.amount.toStringAsFixed(2))
          : '',
    );
    _categoryCtrl = TextEditingController(text: existing?.category ?? 'Food');
    _isIncome = existing?.isIncome ?? false;
    _method = existing?.method ?? 'UPI';
    if (!_methods.contains(_method)) _method = 'UPI';
    _selectedAccountId = existing?.accountId;
    if (_selectedAccountId != null &&
        !widget.accounts.any((a) => a.id == _selectedAccountId)) {
      _selectedAccountId = null;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _categoryCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    final title = _titleCtrl.text.trim();
    final parsedAmount = double.tryParse(_amountCtrl.text.trim());
    final category = _categoryCtrl.text.trim().isEmpty
        ? (_isIncome ? 'Income' : 'Other')
        : _categoryCtrl.text.trim();
    if (title.isEmpty) {
      setState(() => _errorText = 'Enter a template name.');
      return;
    }
    if (parsedAmount == null || !parsedAmount.isFinite || parsedAmount <= 0) {
      setState(() => _errorText = 'Enter a valid amount greater than 0.');
      return;
    }
    setState(() => _saving = true);
    final service = TransactionTemplateService.instance;
    final existing = widget.existing;
    try {
      final saved = existing == null
          ? await service.addTemplate(
              title: title,
              amount: parsedAmount,
              category: category,
              method: _method,
              accountId: _selectedAccountId,
              isIncome: _isIncome,
            )
          : await service.updateTemplate(
              existing.id,
              title: title,
              amount: parsedAmount,
              category: category,
              method: _method,
              accountId: _selectedAccountId,
              clearAccountId: _selectedAccountId == null,
              isIncome: _isIncome,
            );
      if (mounted) {
        Navigator.of(context).pop(saved);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorText = error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    return AlertDialog(
      title: Text(existing == null ? 'New 1-Tap Template' : 'Edit Template'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment<bool>(
                  value: false,
                  icon: Icon(Icons.remove_circle_outline_rounded, size: 16),
                  label: Text('Expense'),
                ),
                ButtonSegment<bool>(
                  value: true,
                  icon: Icon(Icons.add_circle_outline_rounded, size: 16),
                  label: Text('Income'),
                ),
              ],
              selected: {_isIncome},
              onSelectionChanged: (selection) =>
                  setState(() => _isIncome = selection.first),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('template_editor_title_field'),
              controller: _titleCtrl,
              autofocus: true,
              maxLength: 60,
              decoration: const InputDecoration(
                labelText: 'Template name',
                hintText: 'e.g. Coffee, Metro, Lunch',
                border: OutlineInputBorder(),
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('template_editor_amount_field'),
              controller: _amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'Amount (${widget.currency})',
                hintText: 'e.g. 50',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('template_editor_category_field'),
              controller: _categoryCtrl,
              maxLength: 32,
              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
                counterText: '',
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final cat in _quickCategories)
                  ChoiceChip(
                    label: Text(cat, style: const TextStyle(fontSize: 11.5)),
                    selected:
                        _categoryCtrl.text.trim().toLowerCase() ==
                        cat.toLowerCase(),
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => setState(() => _categoryCtrl.text = cat),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: const ValueKey('template_editor_method_field'),
              initialValue: _method,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Payment method',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final m in _methods)
                  DropdownMenuItem(value: m, child: Text(m)),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _method = value);
                }
              },
            ),
            if (widget.accounts.isNotEmpty) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                initialValue: _selectedAccountId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Account (optional)',
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Match payment method'),
                  ),
                  for (final acct in widget.accounts)
                    DropdownMenuItem<String?>(
                      value: acct.id,
                      child: Text(
                        '${acct.name} (${acct.type})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) =>
                    setState(() => _selectedAccountId = value),
              ),
            ],
            if (_errorText != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorText!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey('template_editor_save_btn'),
          onPressed: _saving ? null : _submit,
          child: Text(existing == null ? 'Add' : 'Save'),
        ),
      ],
    );
  }
}

/// Opens a modal bottom sheet to toggle, add, edit, reorder, and delete saved
/// 1-tap transaction templates directly from the Launcher or Home screen.
Future<void> showTemplateManagerSheet(
  BuildContext context, {
  List<FinanceAccount> accounts = const [],
  String currency = '₹',
  Color? accentColor,
  bool forLauncher = true,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => TemplateManagerSheet(
      accounts: accounts,
      currency: currency,
      accentColor: accentColor,
      forLauncher: forLauncher,
    ),
  );
}

class TemplateManagerSheet extends StatefulWidget {
  final List<FinanceAccount> accounts;
  final String currency;
  final Color? accentColor;
  final bool forLauncher;

  const TemplateManagerSheet({
    super.key,
    this.accounts = const [],
    this.currency = '₹',
    this.accentColor,
    this.forLauncher = true,
  });

  @override
  State<TemplateManagerSheet> createState() => _TemplateManagerSheetState();
}

class _TemplateManagerSheetState extends State<TemplateManagerSheet> {
  ({TransactionTemplate template, int index})? _lastDeleted;
  int _undoToken = 0;

  void _undoLastDeleted() {
    final pending = _lastDeleted;
    if (pending == null) return;
    setState(() => _lastDeleted = null);
    TransactionTemplateService.instance.restoreTemplate(
      pending.template,
      index: pending.index,
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = TransactionTemplateService.instance;
    final theme = Theme.of(context);
    final accent = widget.accentColor ?? theme.colorScheme.primary;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyZ, meta: true):
            _undoLastDeleted,
        const SingleActivator(LogicalKeyboardKey.keyZ, control: true):
            _undoLastDeleted,
      },
      child: Focus(
        autofocus: true,
        child: FractionallySizedBox(
          heightFactor: 0.82,
          child: ListenableBuilder(
        listenable: Listenable.merge([
          service,
          AmountVisibilityService.instance,
          CustomCategoryService.instance,
        ]),
        builder: (context, _) {
          final templates = service.templates;
          final showBar = widget.forLauncher
              ? service.showOnLauncher
              : service.showOnHome;

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Customize 1-Tap Templates',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    FilledButton.icon(
                      key: const ValueKey('template_manager_add_btn'),
                      onPressed: () => showTemplateEditorDialog(
                        context,
                        accounts: widget.accounts,
                        currency: widget.currency,
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add'),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: SwitchListTile.adaptive(
                    key: ValueKey(
                      widget.forLauncher
                          ? 'template_manager_launcher_switch'
                          : 'template_manager_home_switch',
                    ),
                    secondary: Icon(Icons.bolt_rounded, color: accent),
                    title: Text(
                      widget.forLauncher
                          ? 'Show 1-tap templates on Launcher'
                          : 'Show 1-tap templates on Home',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      widget.forLauncher
                          ? 'Toggle the saved template buttons on this screen.'
                          : 'Show saved template pills inside Quick add.',
                    ),
                    value: showBar,
                    onChanged: (value) {
                      if (widget.forLauncher) {
                        service.setShowOnLauncher(value);
                      } else {
                        service.setShowOnHome(value);
                      }
                    },
                  ),
                ),
              ),
              Expanded(
                child: templates.isEmpty
                    ? Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.bolt_outlined,
                                size: 44,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'No saved templates yet',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Add frequent spends like "Coffee — ${widget.currency}50" to log them in one tap.',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 14),
                              FilledButton.icon(
                                onPressed: () => showTemplateEditorDialog(
                                  context,
                                  accounts: widget.accounts,
                                  currency: widget.currency,
                                ),
                                icon: const Icon(Icons.add_rounded, size: 18),
                                label: const Text('Add First Template'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ReorderableListView.builder(
                        key: const ValueKey('template_manager_reorder_list'),
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        buildDefaultDragHandles: false,
                        itemCount: templates.length,
                        onReorderItem: service.reorderTemplates,
                        itemBuilder: (context, index) {
                          final tpl = templates[index];
                          final cat = CustomCategoryService.instance.resolve(
                            tpl.category,
                          );
                          final formatted = CurrencyFormatter.formatVisible(
                            tpl.amount,
                            currency: widget.currency,
                            decimals: 0,
                          );
                          return Card(
                            key: ValueKey('template_mgr_item_${tpl.id}'),
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: ReorderableDragStartListener(
                                index: index,
                                child: Tooltip(
                                  message: 'Drag to reorder',
                                  child: Icon(
                                    Icons.drag_handle_rounded,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              title: Row(
                                children: [
                                  Icon(cat.icon, size: 17, color: cat.color),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      tpl.title,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              subtitle: Text(
                                '$formatted · ${tpl.method} · ${tpl.isIncome ? 'Income' : 'Expense'}',
                              ),
                              trailing: Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Switch.adaptive(
                                    key: ValueKey(
                                      'template_mgr_toggle_${tpl.id}',
                                    ),
                                    value: tpl.isVisible,
                                    onChanged: (value) =>
                                        service.setTemplateVisible(
                                          tpl.id,
                                          value,
                                        ),
                                  ),
                                  IconButton(
                                    key: ValueKey('template_mgr_edit_${tpl.id}'),
                                    tooltip: 'Edit template',
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: () => showTemplateEditorDialog(
                                      context,
                                      existing: tpl,
                                      accounts: widget.accounts,
                                      currency: widget.currency,
                                    ),
                                  ),
                                  IconButton(
                                    key: ValueKey(
                                      'template_mgr_delete_${tpl.id}',
                                    ),
                                    tooltip: 'Delete template',
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                    ),
                                    onPressed: () async {
                                      setState(() {
                                        _undoToken++;
                                        _lastDeleted = (
                                          template: tpl,
                                          index: index,
                                        );
                                      });
                                      await service.deleteTemplate(tpl.id);
                                    },
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              if (_lastDeleted != null)
                Builder(
                  builder: (context) {
                    final pending = _lastDeleted!;
                    final token = _undoToken;
                    return SafeArea(
                      top: false,
                      child: Padding(
                        key: const ValueKey('template_manager_undo_banner'),
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                        child: Center(
                          child: Dismissible(
                            key: ValueKey('template_manager_undo_dismiss_$token'),
                            direction: DismissDirection.horizontal,
                            onDismissed: (_) {
                              if (mounted && _undoToken == token) {
                                setState(() => _lastDeleted = null);
                              }
                            },
                            child: UndoDeleteBanner(
                              key: ValueKey('template_manager_undo_$token'),
                              duration: const Duration(seconds: 4),
                              message:
                                  'Removed "${pending.template.title}" template',
                              accentColor: accent,
                              onUndo: _undoLastDeleted,
                              onTimeout: () {
                                if (mounted && _undoToken == token) {
                                  setState(() => _lastDeleted = null);
                                }
                              },
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
            ],
          );
        },
      ),
        ),
      ),
    );
  }
}

/// Prominent one-tap Saved Transaction Templates bar displayed on the Home
/// screen. Tapping any template immediately feeds a new transaction using the
/// current local date & time.
class SavedTemplatesBar extends StatelessWidget {
  final Color accentColor;
  final String currency;
  final EdgeInsetsGeometry margin;
  final Future<void> Function(TransactionTemplate template) onTriggerTemplate;
  final VoidCallback? onAddTemplate;

  const SavedTemplatesBar({
    super.key,
    required this.accentColor,
    this.currency = '₹',
    this.margin = const EdgeInsets.fromLTRB(16, 4, 16, 8),
    required this.onTriggerTemplate,
    this.onAddTemplate,
  });

  @override
  Widget build(BuildContext context) {
    final service = TransactionTemplateService.instance;
    return ListenableBuilder(
      listenable: Listenable.merge([
        service,
        AmountVisibilityService.instance,
        CustomCategoryService.instance,
      ]),
      builder: (context, _) {
        final templates = service.visibleTemplates;
        final theme = Theme.of(context);
        return AnimatedSize(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: Container(
            key: const ValueKey('home_saved_templates_bar'),
            margin: margin,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: accentColor.withValues(alpha: 0.2),
              ),
              boxShadow: [
                BoxShadow(
                  color: accentColor.withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.bolt_rounded,
                        size: 15,
                        color: accentColor,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Quick Templates · 1-Tap Log',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (onAddTemplate != null)
                      TextButton.icon(
                        key: const ValueKey('home_add_template_btn'),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        onPressed: onAddTemplate,
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: const Text('New'),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                if (templates.isEmpty)
                  Text(
                    'Save frequent spends like "Coffee — ₹50" for instant one-tap logging.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  )
                else
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Row(
                      children: [
                        for (final tpl in templates) ...[
                          _TemplatePill(
                            template: tpl,
                            currency: currency,
                            accentColor: accentColor,
                            onTap: () => onTriggerTemplate(tpl),
                            onDelete: () async {
                              final messenger = ScaffoldMessenger.maybeOf(
                                context,
                              );
                              final idx = service.templates.indexWhere(
                                (t) => t.id == tpl.id,
                              );
                              await service.deleteTemplate(tpl.id);
                              if (!context.mounted) return;
                              showTemplateRemovedSnackBar(
                                context,
                                template: tpl,
                                index: idx >= 0 ? idx : null,
                                accentColor: accentColor,
                                messenger: messenger,
                              );
                            },
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TemplatePill extends StatelessWidget {
  final TransactionTemplate template;
  final String currency;
  final Color accentColor;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _TemplatePill({
    required this.template,
    required this.currency,
    required this.accentColor,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cat = CustomCategoryService.instance.resolve(template.category);
    final formatted = CurrencyFormatter.formatVisible(
      template.amount,
      currency: currency,
      decimals: 0,
    );
    return Material(
      color: theme.cardColor,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: ValueKey('template_pill_${template.id}'),
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        onLongPress: onDelete,
        child: Container(
          padding: const EdgeInsets.fromLTRB(13, 10, 8, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: theme.colorScheme.outline.withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(cat.icon, size: 17, color: cat.color),
              const SizedBox(width: 7),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: template.title,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    TextSpan(
                      text: ' · $formatted',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(width: 7),
              Container(
                width: 1,
                height: 14,
                color: theme.colorScheme.outline.withValues(alpha: 0.28),
              ),
              const SizedBox(width: 3),
              Tooltip(
                message: 'Remove template',
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: onDelete,
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Icon(
                      Icons.close_rounded,
                      size: 14,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
