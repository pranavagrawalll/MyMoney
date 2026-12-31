import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/services/amount_visibility_service.dart';
import 'package:mymoney/services/custom_category_service.dart';
import 'package:mymoney/services/transaction_template_service.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/utils/currency_formatter.dart';
import 'package:mymoney/utils/fuzzy_search.dart';
import 'package:mymoney/widgets/hide_amount_toggle_button.dart';
import 'package:mymoney/widgets/mymoney_logo.dart';
import 'package:mymoney/widgets/saved_templates_bar.dart';

class LauncherItem {
  final String id;
  final String categoryKey;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color? tint;
  final List<String> keywords;
  final VoidCallback onTap;

  const LauncherItem({
    required this.id,
    required this.categoryKey,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.tint,
    this.keywords = const [],
    required this.onTap,
  });
}

/// Computes a balanced, symmetrical column count for icon/category grids
/// based on available [width], viewport [aspectRatio], [textScale], and
/// [itemCount] to avoid awkward orphan gaps.
int computeBalancedGridColumns({
  required double width,
  required int itemCount,
  double textScale = 1.0,
  double aspectRatio = 1.0,
  int compactCols = 2,
  int mediumCols = 3,
  int wideMaxCols = 4,
}) {
  if (itemCount <= 1 || width < 320 || textScale > 1.35) {
    return 1;
  }
  final int baseMax;
  if (width >= 1320 && textScale <= 1.15 && aspectRatio >= 1.45) {
    baseMax = wideMaxCols + 2;
  } else if (width >= 960) {
    baseMax = textScale > 1.2 ? mediumCols : wideMaxCols;
  } else if (width >= 600) {
    baseMax = textScale > 1.25 ? compactCols : mediumCols;
  } else {
    baseMax = compactCols;
  }
  final capped = baseMax.clamp(1, itemCount);
  if (itemCount <= capped) return itemCount;
  // Prefer an exact divisor near baseMax so rows stay symmetrical (no orphans).
  for (var cols = capped; cols >= compactCols; cols--) {
    if (itemCount % cols == 0) return cols;
  }
  return capped;
}

class LauncherCategory {
  final String key;
  final String label;
  final IconData icon;
  final Color? tint;

  const LauncherCategory({
    required this.key,
    required this.label,
    required this.icon,
    this.tint,
  });
}

/// Default category-organized Launcher View.
///
/// Shows clean top-level category tiles (icon + name only) on the main grid.
/// Tapping any category opens a dedicated drill-down page with all sub-options,
/// tools, and search/filter controls. Users can switch to Normal View anytime.
class LauncherViewScreen extends StatefulWidget {
  final ThemePalette palette;
  final List<LauncherItem> items;
  final VoidCallback onExitLauncherView;
  final double totalBalance;
  final String currency;
  final List<FinanceAccount> accounts;
  final bool showSavedTemplates;
  final Future<void> Function(TransactionTemplate)? onTriggerTemplate;
  final VoidCallback? onOpenQuickExpense;
  final VoidCallback? onOpenQuickIncome;
  final VoidCallback? onOpenQuickTransfer;

  const LauncherViewScreen({
    super.key,
    required this.palette,
    required this.items,
    required this.onExitLauncherView,
    this.totalBalance = 0,
    this.currency = '₹',
    this.accounts = const [],
    this.showSavedTemplates = true,
    this.onTriggerTemplate,
    this.onOpenQuickExpense,
    this.onOpenQuickIncome,
    this.onOpenQuickTransfer,
  });

  @override
  State<LauncherViewScreen> createState() => _LauncherViewScreenState();
}

class _LauncherViewScreenState extends State<LauncherViewScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  Map<String, List<LauncherItem>> _groupedByCategory = const {};
  List<LauncherItem> _cachedSearchResults = const [];

  @override
  void initState() {
    super.initState();
    _rebuildGroupedCache();
    TransactionTemplateService.instance.ensureLoaded();
  }

  @override
  void didUpdateWidget(covariant LauncherViewScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.items, widget.items)) {
      _rebuildGroupedCache();
      _rebuildSearchCache();
    }
  }

  void _rebuildGroupedCache() {
    final map = <String, List<LauncherItem>>{};
    for (final item in widget.items) {
      map.putIfAbsent(item.categoryKey, () => []).add(item);
    }
    _groupedByCategory = map;
  }

  void _rebuildSearchCache() {
    final q = _query.trim();
    if (q.isEmpty) {
      _cachedSearchResults = const [];
      return;
    }
    _cachedSearchResults = FuzzySearch.filterAndRank<LauncherItem>(
      query: q,
      items: widget.items,
      fieldsOf: (item) => [item.title, item.subtitle, ...item.keywords],
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<LauncherCategory> _categories(AppLocalizations l10n) => [
    LauncherCategory(
      key: 'core',
      label: l10n.launcherCategoryCore,
      icon: Icons.account_balance_wallet_rounded,
      tint: const Color(0xFF065F46),
    ),
    LauncherCategory(
      key: 'planning',
      label: l10n.launcherCategoryPlanning,
      icon: Icons.analytics_rounded,
      tint: const Color(0xFF1D4ED8),
    ),
    LauncherCategory(
      key: 'investments',
      label: l10n.launcherCategoryInvestments,
      icon: Icons.trending_up_rounded,
      tint: const Color(0xFF7C3AED),
    ),
    LauncherCategory(
      key: 'io',
      label: l10n.launcherCategoryImportExport,
      icon: Icons.upload_file_rounded,
      tint: const Color(0xFF0E7490),
    ),
    LauncherCategory(
      key: 'utilities',
      label: l10n.launcherCategoryUtilities,
      icon: Icons.widgets_rounded,
      tint: const Color(0xFFB45309),
    ),
    LauncherCategory(
      key: 'settings',
      label: l10n.launcherCategorySettings,
      icon: Icons.settings_rounded,
      tint: const Color(0xFF475569),
    ),
  ];

  List<LauncherItem> get _searchResults => _cachedSearchResults;

  void _openCategoryPage(
    BuildContext context,
    LauncherCategory category,
    List<LauncherItem> items,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LauncherCategoryPage(
          palette: widget.palette,
          category: category,
          items: items,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final allCategories = _categories(l10n);
    final grouped = _groupedByCategory;
    final visibleCategories = allCategories
        .where((c) => (grouped[c.key]?.isNotEmpty ?? false))
        .toList();
    final categoryLabels = {for (final c in allCategories) c.key: c.label};

    final isSearching = _query.trim().isNotEmpty;
    final searchResults = isSearching ? _searchResults : const <LauncherItem>[];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final viewportSize = MediaQuery.sizeOf(context);
        final aspectRatio = viewportSize.height > 0
            ? viewportSize.width / viewportSize.height
            : 1.0;
        final textScale = MediaQuery.of(context).textScaler.scale(1.0);
        final horizontalPad = width >= 900 ? 24.0 : 16.0;
        const spacing = 14.0;

        // Balanced, symmetrical columns for top-level Category Icon + Name grid.
        final int categoryCols = computeBalancedGridColumns(
          width: width,
          itemCount: visibleCategories.length,
          textScale: textScale,
          aspectRatio: aspectRatio,
          compactCols: 2,
          mediumCols: 3,
          wideMaxCols: 4,
        );
        // Uniform row height adapts slightly to larger text scales.
        final double categoryTileHeight = (textScale > 1.25 ? 168.0 : 144.0)
            .clamp(136.0, 220.0);

        // Search result columns
        final int resultCols = width >= 1040
            ? (textScale > 1.2 ? 2 : 3)
            : width >= 640
            ? 2
            : 1;
        final resultTileWidth =
            ((width - horizontalPad * 2 - 10.0 * (resultCols - 1)).clamp(
              160.0,
              2000.0,
            )) /
            resultCols;

        return CustomScrollView(
          key: const ValueKey('launcher_view_scroll'),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                horizontalPad,
                12,
                horizontalPad,
                14,
              ),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Clean branded header
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            MyMoneyLogo.brandEmerald,
                            MyMoneyLogo.brandEmeraldDark,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: MyMoneyLogo.brandEmeraldOnDark.withValues(
                            alpha: 0.25,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          const MyMoneyLogo(
                            size: 40,
                            borderRadiusRatio: 0.26,
                            showBorderOnDark: false,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ListenableBuilder(
                              listenable: AmountVisibilityService.instance,
                              builder: (context, _) {
                                final formattedTotal =
                                    CurrencyFormatter.formatVisible(
                                      widget.totalBalance,
                                      currency: widget.currency,
                                      decimals: 2,
                                    );
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text(
                                      'MyMoney',
                                      key: ValueKey('launcher_app_name'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.2,
                                        height: 1.15,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 1,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          l10n.totalBalanceUpper,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white70,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 0.9,
                                          ),
                                        ),
                                        AnimatedSwitcher(
                                          duration: const Duration(
                                            milliseconds: 220,
                                          ),
                                          switchInCurve: Curves.easeOutCubic,
                                          child: Text(
                                            formattedTotal,
                                            key: ValueKey(formattedTotal),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 19,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: -0.2,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          const HideAmountToggleButton(
                            key: ValueKey('launcher_banner_eye_toggle'),
                            color: Colors.white,
                            iconSize: 18,
                            constraints: BoxConstraints.tightFor(
                              width: 34,
                              height: 34,
                            ),
                            padding: EdgeInsets.all(6),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Fast 1-tap quick actions for common tasks
                    if (widget.onOpenQuickExpense != null ||
                        widget.onOpenQuickIncome != null ||
                        widget.onOpenQuickTransfer != null) ...[
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (widget.onOpenQuickExpense != null)
                            FilledButton.tonalIcon(
                              onPressed: widget.onOpenQuickExpense,
                              icon: const Icon(
                                Icons.remove_circle_outline_rounded,
                                size: 18,
                              ),
                              label: Text(l10n.widgetQuickExpenseLabel),
                            ),
                          if (widget.onOpenQuickIncome != null)
                            FilledButton.tonalIcon(
                              onPressed: widget.onOpenQuickIncome,
                              icon: const Icon(
                                Icons.add_circle_outline_rounded,
                                size: 18,
                              ),
                              label: Text(l10n.widgetQuickIncomeLabel),
                            ),
                          if (widget.onOpenQuickTransfer != null)
                            FilledButton.tonalIcon(
                              onPressed: widget.onOpenQuickTransfer,
                              icon: const Icon(
                                Icons.swap_horiz_rounded,
                                size: 18,
                              ),
                              label: Text(l10n.widgetQuickTransferLabel),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Toggleable & customisable 1-tap saved template feed buttons
                    if (widget.showSavedTemplates) ...[
                      _LauncherTemplatesSection(
                        palette: widget.palette,
                        currency: widget.currency,
                        accounts: widget.accounts,
                        onTriggerTemplate: widget.onTriggerTemplate,
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Typo-tolerant search bar
                    TextField(
                      key: const ValueKey('launcher_search_field'),
                      controller: _searchCtrl,
                      onChanged: (v) => setState(() {
                        _query = v;
                        _rebuildSearchCache();
                      }),
                      decoration: InputDecoration(
                        hintText: l10n.launcherSearchHint,
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: isSearching
                            ? IconButton(
                                tooltip: l10n.clearSearchTooltip,
                                icon: const Icon(Icons.clear_rounded),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() {
                                    _query = '';
                                    _cachedSearchResults = const [];
                                  });
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: theme.cardColor,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: theme.colorScheme.outline.withValues(
                              alpha: 0.35,
                            ),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: theme.colorScheme.outline.withValues(
                              alpha: 0.35,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // When searching: show direct typo-tolerant feature matches
            if (isSearching)
              if (searchResults.isEmpty)
                SliverPadding(
                  padding: EdgeInsets.symmetric(
                    horizontal: horizontalPad,
                    vertical: 42,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.search_off_rounded,
                            size: 42,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            l10n.launcherNoResults,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 12),
                          TextButton.icon(
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: Text(l10n.clearSearchTooltip),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPad,
                    2,
                    horizontalPad,
                    24,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: searchResults.map((item) {
                        return SizedBox(
                          width: resultTileWidth,
                          child: _LauncherItemTile(
                            item: item,
                            palette: widget.palette,
                            categoryLabel: categoryLabels[item.categoryKey],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                )
            // Default view: balanced, symmetrical Category Icon + Name grid
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPad,
                  6,
                  horizontalPad,
                  24,
                ),
                sliver: SliverGrid(
                  key: const ValueKey('launcher_category_grid'),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: categoryCols,
                    mainAxisSpacing: spacing,
                    crossAxisSpacing: spacing,
                    mainAxisExtent: categoryTileHeight,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final cat = visibleCategories[index];
                      final catItems = grouped[cat.key] ?? const [];
                      final accent = cat.tint ?? widget.palette.accent;
                      return Material(
                        color: theme.cardColor,
                        borderRadius: BorderRadius.circular(22),
                        child: InkWell(
                          key: ValueKey('launcher_cat_${cat.key}'),
                          onTap: () =>
                              _openCategoryPage(context, cat, catItems),
                          borderRadius: BorderRadius.circular(22),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 16,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: theme.colorScheme.outline.withValues(
                                  alpha: 0.35,
                                ),
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    color: accent.withValues(
                                      alpha: theme.brightness == Brightness.dark
                                          ? 0.25
                                          : 0.11,
                                    ),
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: Icon(
                                    cat.icon,
                                    size: 28,
                                    color: theme.brightness == Brightness.dark
                                        ? Color.lerp(
                                            accent,
                                            Colors.white,
                                            0.45,
                                          )
                                        : accent,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Flexible(
                                  child: Text(
                                    cat.label,
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      height: 1.2,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                    childCount: visibleCategories.length,
                  ),
                ),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: 84)),
          ],
        );
      },
    );
  }
}

/// Dedicated drill-down page opened when a user taps a Launcher category tile.
class LauncherCategoryPage extends StatefulWidget {
  final ThemePalette palette;
  final LauncherCategory category;
  final List<LauncherItem> items;

  const LauncherCategoryPage({
    super.key,
    required this.palette,
    required this.category,
    required this.items,
  });

  @override
  State<LauncherCategoryPage> createState() => _LauncherCategoryPageState();
}

class _LauncherCategoryPageState extends State<LauncherCategoryPage> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  List<LauncherItem> _cachedFilteredItems = const [];

  @override
  void initState() {
    super.initState();
    _cachedFilteredItems = widget.items;
  }

  @override
  void didUpdateWidget(covariant LauncherCategoryPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.items, widget.items)) {
      _rebuildFilteredItems();
    }
  }

  void _rebuildFilteredItems() {
    final q = _query.trim();
    if (q.isEmpty) {
      _cachedFilteredItems = widget.items;
      return;
    }
    _cachedFilteredItems = FuzzySearch.filterAndRank<LauncherItem>(
      query: q,
      items: widget.items,
      fieldsOf: (item) => [item.title, item.subtitle, ...item.keywords],
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<LauncherItem> get _filteredItems => _cachedFilteredItems;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final filtered = _filteredItems;
    final catAccent = widget.category.tint ?? widget.palette.accent;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(widget.category.icon, size: 22, color: catAccent),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                widget.category.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: TextField(
                  key: const ValueKey('launcher_category_search_field'),
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() {
                    _query = v;
                    _rebuildFilteredItems();
                  }),
                  decoration: InputDecoration(
                    hintText: l10n.launcherSearchHint,
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            tooltip: l10n.clearSearchTooltip,
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() {
                                _query = '';
                                _cachedFilteredItems = widget.items;
                              });
                            },
                          )
                        : null,
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.search_off_rounded,
                              size: 40,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              l10n.launcherNoResults,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 10),
                            TextButton.icon(
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _query = '');
                              },
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: Text(l10n.clearSearchTooltip),
                            ),
                          ],
                        ),
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          final width = constraints.maxWidth;
                          final viewportSize = MediaQuery.sizeOf(context);
                          final aspectRatio = viewportSize.height > 0
                              ? viewportSize.width / viewportSize.height
                              : 1.0;
                          final textScale = MediaQuery.of(context)
                              .textScaler
                              .scale(1.0);
                          final cols = computeBalancedGridColumns(
                            width: width,
                            itemCount: filtered.length,
                            textScale: textScale,
                            aspectRatio: aspectRatio,
                            compactCols: 2,
                            mediumCols: 3,
                            wideMaxCols: 4,
                          );
                          final tileHeight = (textScale > 1.25 ? 176.0 : 148.0)
                              .clamp(140.0, 210.0);
                          return GridView.builder(
                            key: const ValueKey(
                              'launcher_category_items_grid',
                            ),
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: cols,
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 12,
                                  mainAxisExtent: tileHeight,
                                ),
                            itemCount: filtered.length,
                            itemBuilder: (context, index) =>
                                _LauncherIconGridCard(
                                  item: filtered[index],
                                  palette: widget.palette,
                                  fallbackAccent: catAccent,
                                  popBeforeTap: true,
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
  }
}

class _LauncherIconGridCard extends StatelessWidget {
  final LauncherItem item;
  final ThemePalette palette;
  final Color fallbackAccent;
  final bool popBeforeTap;

  const _LauncherIconGridCard({
    required this.item,
    required this.palette,
    required this.fallbackAccent,
    this.popBeforeTap = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final tileAccent = item.tint ?? fallbackAccent;
    final iconFg = isDark
        ? Color.lerp(tileAccent, Colors.white, 0.42)!
        : tileAccent;

    return Material(
      color: theme.cardColor,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        key: ValueKey('launcher_item_${item.id}'),
        onTap: () {
          if (popBeforeTap && Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
          item.onTap();
        },
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: theme.colorScheme.outline.withValues(alpha: 0.3),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: tileAccent.withValues(alpha: isDark ? 0.24 : 0.11),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(item.icon, size: 25, color: iconFg),
              ),
              const SizedBox(height: 10),
              Text(
                item.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1.18,
                ),
              ),
              if (item.subtitle.trim().isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  item.subtitle,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 11,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _LauncherTemplatesSection extends StatelessWidget {
  final ThemePalette palette;
  final String currency;
  final List<FinanceAccount> accounts;
  final Future<void> Function(TransactionTemplate)? onTriggerTemplate;

  const _LauncherTemplatesSection({
    required this.palette,
    required this.currency,
    required this.accounts,
    this.onTriggerTemplate,
  });

  @override
  Widget build(BuildContext context) {
    final service = TransactionTemplateService.instance;
    final theme = Theme.of(context);
    final accent = palette.accent;

    return ListenableBuilder(
      listenable: Listenable.merge([
        service,
        AmountVisibilityService.instance,
        CustomCategoryService.instance,
      ]),
      builder: (context, _) {
        final showBar = service.showOnLauncher;
        final visibleTemplates = service.visibleTemplates;

        return Container(
          key: const ValueKey('launcher_templates_section'),
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: theme.colorScheme.outline.withValues(alpha: 0.28),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, headerConstraints) {
                  final titleGroup = Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Icon(
                          Icons.bolt_rounded,
                          size: 15,
                          color: accent,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          '1-Tap Templates',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  );
                  final actionGroup = Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        key: const ValueKey('launcher_templates_toggle_btn'),
                        tooltip: showBar ? 'Hide templates' : 'Show templates',
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints.tightFor(
                          width: 32,
                          height: 32,
                        ),
                        padding: EdgeInsets.zero,
                        icon: Icon(
                          showBar
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          size: 18,
                          color: showBar
                              ? accent
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                        onPressed: () => service.setShowOnLauncher(!showBar),
                      ),
                      const SizedBox(width: 2),
                      TextButton.icon(
                        key: const ValueKey('launcher_templates_customize_btn'),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () => showTemplateManagerSheet(
                          context,
                          accounts: accounts,
                          currency: currency,
                          accentColor: accent,
                          forLauncher: true,
                        ),
                        icon: const Icon(Icons.tune_rounded, size: 15),
                        label: const Text('Customize'),
                      ),
                    ],
                  );
                  final textScale = MediaQuery.textScalerOf(context).scale(1.0);
                  final useWrappedHeader =
                      headerConstraints.maxWidth < 290 || textScale > 1.2;
                  if (useWrappedHeader) {
                    return Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [titleGroup, actionGroup],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: titleGroup),
                      const SizedBox(width: 8),
                      actionGroup,
                    ],
                  );
                },
              ),
              if (showBar) ...[
                const SizedBox(height: 10),
                if (visibleTemplates.isEmpty)
                  Wrap(
                    spacing: 9,
                    runSpacing: 9,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Text(
                          'No active templates yet. Save quick 1-tap buttons like Coffee or Metro.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      _LauncherAddTemplatePill(
                        key: const ValueKey('launcher_templates_add_empty_btn'),
                        accent: accent,
                        onTap: () => showTemplateEditorDialog(
                          context,
                          accounts: accounts,
                          currency: currency,
                        ),
                      ),
                    ],
                  )
                else
                  Wrap(
                    key: const ValueKey('launcher_templates_wrap'),
                    spacing: 9,
                    runSpacing: 9,
                    children: [
                      for (final tpl in visibleTemplates)
                        _LauncherTemplateButton(
                          template: tpl,
                          currency: currency,
                          onTap: () {
                            if (onTriggerTemplate != null) {
                              onTriggerTemplate!(tpl);
                            } else {
                              showTemplateEditorDialog(
                                context,
                                existing: tpl,
                                accounts: accounts,
                                currency: currency,
                              );
                            }
                          },
                          onLongPress: () => showTemplateEditorDialog(
                            context,
                            existing: tpl,
                            accounts: accounts,
                            currency: currency,
                          ),
                        ),
                      _LauncherAddTemplatePill(
                        key: const ValueKey('launcher_templates_add_btn'),
                        accent: accent,
                        onTap: () => showTemplateEditorDialog(
                          context,
                          accounts: accounts,
                          currency: currency,
                        ),
                      ),
                    ],
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _LauncherAddTemplatePill extends StatefulWidget {
  final Color accent;
  final VoidCallback onTap;

  const _LauncherAddTemplatePill({
    super.key,
    required this.accent,
    required this.onTap,
  });

  @override
  State<_LauncherAddTemplatePill> createState() =>
      _LauncherAddTemplatePillState();
}

class _LauncherAddTemplatePillState extends State<_LauncherAddTemplatePill> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedScale(
      scale: _pressed
          ? 0.96
          : _hovered
          ? 1.025
          : 1,
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOutCubic,
      child: Material(
        color: theme.colorScheme.surfaceContainerHighest.withValues(
          alpha: theme.brightness == Brightness.dark ? 0.35 : 0.45,
        ),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: widget.onTap,
          onHover: (hovered) => setState(() => _hovered = hovered),
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _hovered
                    ? widget.accent.withValues(alpha: 0.72)
                    : theme.colorScheme.outline.withValues(alpha: 0.34),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add_rounded, size: 17, color: widget.accent),
                const SizedBox(width: 6),
                Text(
                  'Add',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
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

class _LauncherTemplateButton extends StatefulWidget {
  final TransactionTemplate template;
  final String currency;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _LauncherTemplateButton({
    required this.template,
    required this.currency,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  State<_LauncherTemplateButton> createState() =>
      _LauncherTemplateButtonState();
}

class _LauncherTemplateButtonState extends State<_LauncherTemplateButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cat = CustomCategoryService.instance.resolve(widget.template.category);
    final formatted = CurrencyFormatter.formatVisible(
      widget.template.amount,
      currency: widget.currency,
      decimals: 0,
    );
    return AnimatedScale(
      scale: _pressed
          ? 0.96
          : _hovered
          ? 1.025
          : 1,
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOutCubic,
      child: Tooltip(
        message:
            'Tap to log ${widget.template.title} ($formatted · ${widget.template.method}). Hold to edit.',
        child: Material(
          color: isDark
              ? theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.42,
                )
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            key: ValueKey('launcher_template_pill_${widget.template.id}'),
            borderRadius: BorderRadius.circular(14),
            onTap: widget.onTap,
            onLongPress: widget.onLongPress,
            onHover: (hovered) => setState(() => _hovered = hovered),
            onTapDown: (_) => setState(() => _pressed = true),
            onTapUp: (_) => setState(() => _pressed = false),
            onTapCancel: () => setState(() => _pressed = false),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _hovered
                      ? cat.color.withValues(alpha: 0.78)
                      : theme.colorScheme.outline.withValues(alpha: 0.36),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(cat.icon, size: 17, color: cat.color),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: widget.template.title,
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
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LauncherItemTile extends StatelessWidget {
  final LauncherItem item;
  final ThemePalette palette;
  final String? categoryLabel;

  const _LauncherItemTile({
    required this.item,
    required this.palette,
    this.categoryLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tileAccent = item.tint ?? palette.accent;
    return Material(
      color: theme.cardColor,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: ValueKey('launcher_item_${item.id}'),
        onTap: item.onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: theme.colorScheme.outline.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: tileAccent.withValues(
                    alpha: theme.brightness == Brightness.dark ? 0.25 : 0.12,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  item.icon,
                  size: 21,
                  color: theme.brightness == Brightness.dark
                      ? Color.lerp(tileAccent, Colors.white, 0.4)
                      : tileAccent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (categoryLabel != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        categoryLabel!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: tileAccent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
