import 'package:material_ui/material_ui.dart';
import 'package:mymoney/services/custom_category_service.dart';

/// Single-tap multicolour radio/pill selector replacing the category dropdown
/// in Add Transaction, with an inline "+ Manage" button to add, hide, or
/// delete custom categories.
class CategorySelectorPills extends StatelessWidget {
  final String selectedCategory;
  final ValueChanged<String> onSelected;
  final bool isIncome;
  final bool allowCustomize;

  const CategorySelectorPills({
    super.key,
    required this.selectedCategory,
    required this.onSelected,
    this.isIncome = false,
    this.allowCustomize = true,
  });

  @override
  Widget build(BuildContext context) {
    final service = CustomCategoryService.instance;
    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        final categories = service.visibleCategories(
          forType: isIncome ? 'income' : 'expense',
        );
        // Always include the currently selected category even if hidden/custom.
        final hasSelected = categories.any(
          (c) => c.name.toLowerCase() == selectedCategory.toLowerCase(),
        );
        final displayed = hasSelected
            ? categories
            : [service.resolve(selectedCategory), ...categories];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Category',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                if (allowCustomize)
                  TextButton.icon(
                    key: const ValueKey('manage_categories_button'),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: () => showManageCategoriesSheet(
                      context,
                      onCreated: (item) => onSelected(item.name),
                    ),
                    icon: const Icon(Icons.tune_rounded, size: 16),
                    label: const Text('Customize'),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              key: const ValueKey('category_radio_pills_wrap'),
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final item in displayed)
                  _CategoryRadioPill(
                    item: item,
                    selected:
                        item.name.toLowerCase() ==
                        selectedCategory.toLowerCase(),
                    isDark: isDark,
                    onTap: () => onSelected(item.name),
                  ),
                if (allowCustomize)
                  ActionChip(
                    key: const ValueKey('add_category_chip'),
                    avatar: const Icon(Icons.add_rounded, size: 16),
                    label: const Text('Add'),
                    onPressed: () => showManageCategoriesSheet(
                      context,
                      openAddImmediately: true,
                      onCreated: (item) => onSelected(item.name),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _CategoryRadioPill extends StatelessWidget {
  final AppCategoryItem item;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _CategoryRadioPill({
    required this.item,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final baseColor = item.color;
    final fg = selected
        ? Colors.white
        : (isDark ? Color.lerp(baseColor, Colors.white, 0.35)! : baseColor);
    final bg = selected
        ? baseColor
        : baseColor.withValues(alpha: isDark ? 0.18 : 0.10);

    return Semantics(
      button: true,
      selected: selected,
      label: '${item.name} category',
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          key: ValueKey('cat_pill_${item.name.toLowerCase()}'),
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected
                    ? baseColor
                    : baseColor.withValues(alpha: isDark ? 0.45 : 0.35),
                width: selected ? 1.6 : 1.0,
              ),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: baseColor.withValues(alpha: 0.32),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(item.icon, size: 15, color: fg),
                const SizedBox(width: 5),
                Text(
                  item.name,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: fg,
                  ),
                ),
                if (selected) ...[
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 14,
                    color: Colors.white,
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

/// Modal sheet to add custom categories (label, color, icon) or hide/delete
/// existing categories cleanly.
Future<void> showManageCategoriesSheet(
  BuildContext context, {
  bool openAddImmediately = false,
  ValueChanged<AppCategoryItem>? onCreated,
}) async {
  await CustomCategoryService.instance.load();
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => _ManageCategoriesSheet(
      openAddImmediately: openAddImmediately,
      onCreated: onCreated,
    ),
  );
}

class _ManageCategoriesSheet extends StatefulWidget {
  final bool openAddImmediately;
  final ValueChanged<AppCategoryItem>? onCreated;

  const _ManageCategoriesSheet({
    this.openAddImmediately = false,
    this.onCreated,
  });

  @override
  State<_ManageCategoriesSheet> createState() => _ManageCategoriesSheetState();
}

class _ManageCategoriesSheetState extends State<_ManageCategoriesSheet> {
  final TextEditingController _nameCtrl = TextEditingController();
  Color _selectedColor = CustomCategoryService.selectableColors[5];
  IconData _selectedIcon = CustomCategoryService.selectableIcons[1];
  String _type = 'both';
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    try {
      final item = await CustomCategoryService.instance.addCategory(
        name: _nameCtrl.text,
        color: _selectedColor,
        icon: _selectedIcon,
        type: _type,
      );
      _nameCtrl.clear();
      setState(() => _error = null);
      widget.onCreated?.call(item);
      if (mounted && widget.openAddImmediately) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      setState(() => _error = e.toString().replaceFirst('Invalid argument(s): ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = CustomCategoryService.instance;
    final theme = Theme.of(context);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            4,
            18,
            MediaQuery.viewInsetsOf(context).bottom + 18,
          ),
          child: SingleChildScrollView(
            child: ListenableBuilder(
              listenable: service,
              builder: (context, _) {
                final all = service.allCategories;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Customize Categories',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Add custom multicolour categories or hide built-in ones.',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const ValueKey('custom_category_name_field'),
                      controller: _nameCtrl,
                      decoration: InputDecoration(
                        labelText: 'New category name',
                        hintText: 'e.g. Coffee, Gym, Rent',
                        errorText: _error,
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'expense', label: Text('Expense')),
                        ButtonSegment(value: 'income', label: Text('Income')),
                        ButtonSegment(value: 'both', label: Text('Both')),
                      ],
                      selected: {_type},
                      onSelectionChanged: (s) =>
                          setState(() => _type = s.first),
                    ),
                    const SizedBox(height: 10),
                    Text('Color', style: theme.textTheme.labelMedium),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final c in CustomCategoryService.selectableColors)
                          InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () => setState(() => _selectedColor = c),
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: c,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _selectedColor == c
                                      ? theme.colorScheme.onSurface
                                      : Colors.transparent,
                                  width: 2.5,
                                ),
                              ),
                              child: _selectedColor == c
                                  ? const Icon(
                                      Icons.check_rounded,
                                      size: 16,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text('Icon', style: theme.textTheme.labelMedium),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final icon in CustomCategoryService.selectableIcons)
                          InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => setState(() => _selectedIcon = icon),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: _selectedIcon == icon
                                    ? _selectedColor.withValues(alpha: 0.2)
                                    : theme.colorScheme.surfaceContainerHighest
                                          .withValues(alpha: 0.45),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: _selectedIcon == icon
                                      ? _selectedColor
                                      : Colors.transparent,
                                ),
                              ),
                              child: Icon(
                                icon,
                                size: 18,
                                color: _selectedIcon == icon
                                    ? _selectedColor
                                    : theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      key: const ValueKey('save_custom_category_btn'),
                      onPressed: _add,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add Category'),
                    ),
                    const Divider(height: 24),
                    Text(
                      'All Categories',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    for (final cat in all)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          radius: 15,
                          backgroundColor: cat.color.withValues(alpha: 0.16),
                          child: Icon(cat.icon, size: 16, color: cat.color),
                        ),
                        title: Text(
                          cat.name,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            decoration: cat.isHidden
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        subtitle: Text(
                          cat.isCustom ? 'Custom · ${cat.type}' : cat.type,
                          style: theme.textTheme.labelSmall,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: cat.isHidden ? 'Show' : 'Hide',
                              icon: Icon(
                                cat.isHidden
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                size: 19,
                              ),
                              onPressed: () =>
                                  service.setHidden(cat.name, !cat.isHidden),
                            ),
                            if (cat.isCustom)
                              IconButton(
                                tooltip: 'Delete',
                                icon: Icon(
                                  Icons.delete_outline_rounded,
                                  size: 19,
                                  color: theme.colorScheme.error,
                                ),
                                onPressed: () =>
                                    service.deleteCustomCategory(cat.id),
                              ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
