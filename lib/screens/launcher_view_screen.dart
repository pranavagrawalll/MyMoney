import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/utils/fuzzy_search.dart';
import 'package:mymoney/widgets/mymoney_logo.dart';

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
  final VoidCallback? onOpenQuickExpense;
  final VoidCallback? onOpenQuickIncome;
  final VoidCallback? onOpenQuickTransfer;

  const LauncherViewScreen({
    super.key,
    required this.palette,
    required this.items,
    required this.onExitLauncherView,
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
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        alignment: WrapAlignment.spaceBetween,
                        children: [
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 520),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const MyMoneyLogo(
                                  size: 38,
                                  borderRadiusRatio: 0.26,
                                  showBorderOnDark: false,
                                ),
                                const SizedBox(width: 12),
                                Flexible(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        l10n.launcherViewTitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 19,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        l10n.launcherViewSubtitle,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          OutlinedButton.icon(
                            key: const ValueKey('launcher_exit_button'),
                            onPressed: widget.onExitLauncherView,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Colors.white54),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 9,
                              ),
                            ),
                            icon: const Icon(
                              Icons.dashboard_outlined,
                              size: 17,
                            ),
                            label: Text(l10n.launcherSwitchToNormalView),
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
