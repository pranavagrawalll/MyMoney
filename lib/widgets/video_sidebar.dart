import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/mymoney_logo.dart';
import 'package:mymoney/widgets/app_global_search.dart';
import 'package:mymoney/widgets/theme_switch_button.dart';

class VideoSidebarNavItem {
  final IconData icon;
  final String label;
  final int? badgeCount;
  final int? targetIndex;

  const VideoSidebarNavItem({
    required this.icon,
    required this.label,
    this.badgeCount,
    this.targetIndex,
  });
}

/// Video-inspired collapsible navigation sidebar with:
/// - Smooth expand / collapse icon-rail transition
/// - Integrated live app-wide Search Bar at the top
/// - Glowing active section highlights + badge pills
/// - Animated Day/Night Theme Switch & Tab Colour Customizer at the bottom
class VideoNavigationSidebar extends StatefulWidget {
  final double width;
  final bool collapsed;
  final int selectedIndex;
  final ThemePalette palette;
  final bool isDark;
  final SidebarStyle style;
  final List<VideoSidebarNavItem> items;
  final List<Transaction> transactions;
  final List<FinanceAccount> accounts;
  final String currency;
  final VoidCallback onToggleCollapsed;
  final ValueChanged<int> onSelectTab;
  final ValueChanged<GlobalSearchHit> onSelectSearchHit;
  final VoidCallback onOpenGlobalSearch;
  final ValueChanged<bool> onToggleDarkMode;
  final VoidCallback onOpenThemeStudio;
  final VoidCallback? onAddTransaction;
  final VoidCallback? onTransfer;
  final VoidCallback? onAddEmergency;
  final VoidCallback? onImportStatement;
  final VoidCallback? onOpenTrash;

  const VideoNavigationSidebar({
    super.key,
    required this.width,
    required this.collapsed,
    required this.selectedIndex,
    required this.palette,
    required this.isDark,
    this.style = SidebarStyle.collapsibleFlyOut,
    required this.items,
    required this.transactions,
    required this.accounts,
    required this.currency,
    required this.onToggleCollapsed,
    required this.onSelectTab,
    required this.onSelectSearchHit,
    required this.onOpenGlobalSearch,
    required this.onToggleDarkMode,
    required this.onOpenThemeStudio,
    this.onAddTransaction,
    this.onTransfer,
    this.onAddEmergency,
    this.onImportStatement,
    this.onOpenTrash,
  });

  @override
  State<VideoNavigationSidebar> createState() => _VideoNavigationSidebarState();
}

class _VideoNavigationSidebarState extends State<VideoNavigationSidebar> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _accordionExpanded = true;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _searchQuery = '');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final collapsed = widget.collapsed;
    final palette = widget.palette;
    final effectiveWidth = collapsed ? 76.0 : widget.width.clamp(210.0, 340.0);

    final searchHits = _searchQuery.trim().isEmpty
        ? const <GlobalSearchHit>[]
        : queryMyMoneyApp(
            query: _searchQuery,
            localizations: AppLocalizations.of(context),
            transactions: widget.transactions,
            accounts: widget.accounts,
            currency: widget.currency,
          );

    final isFloating = widget.style == SidebarStyle.floatingPillAccordion;
    final liquidGlass = LiquidGlassScope.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final useBlur = liquidGlass && !disableAnimations;
    final sidebarRadius = isFloating
        ? BorderRadius.circular(24)
        : BorderRadius.zero;
    final sidebarMargin = isFloating
        ? const EdgeInsets.fromLTRB(10, 10, 4, 10)
        : EdgeInsets.zero;

    final sidebarInnerContent = AnimatedContainer(
      duration: const Duration(milliseconds: 340),
      curve: const Cubic(0.22, 1.0, 0.36, 1.0),
      width: effectiveWidth,
      decoration: BoxDecoration(
        color: liquidGlass
            ? palette.card.withValues(
                alpha: useBlur
                    ? (widget.isDark ? 0.22 : 0.20)
                    : (widget.isDark ? 0.72 : 0.74),
              )
            : palette.card.withValues(alpha: isFloating ? 0.94 : 1.0),
        borderRadius: sidebarRadius,
        border: liquidGlass && isFloating
            ? null
            : isFloating
            ? Border.all(
                color: palette.accent.withValues(alpha: 0.28),
                width: 1.1,
              )
            : Border(
                right: BorderSide(
                  color: liquidGlass
                      ? const Color.fromRGBO(255, 255, 255, 0.28)
                      : theme.colorScheme.outline.withValues(alpha: 0.25),
                ),
              ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isRail = collapsed || constraints.maxWidth < 175;
          return Material(
            color: Colors.transparent,
            child: Column(
              children: [
                // Brand + Collapse Chevron Header
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    isRail ? 10 : 14,
                    16,
                    isRail ? 10 : 14,
                    12,
                  ),
                  child: isRail
                      ? Column(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    MyMoneyLogo.brandEmerald,
                                    MyMoneyLogo.brandEmeraldDark,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: MyMoneyLogo.brandEmeraldOnDark
                                      .withValues(alpha: 0.25),
                                ),
                              ),
                              child: const MyMoneyLogo(
                                size: 28,
                                backgroundColor: Colors.transparent,
                              ),
                            ),
                            const SizedBox(height: 8),
                            IconButton(
                              tooltip: AppLocalizations.of(context)
                                  .sidebarExpandTooltip,
                              visualDensity: VisualDensity.compact,
                              onPressed: widget.onToggleCollapsed,
                              icon: const Icon(Icons.chevron_right_rounded),
                            ),
                          ],
                        )
                      : Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                MyMoneyLogo.brandEmerald,
                                MyMoneyLogo.brandEmeraldDark,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: MyMoneyLogo.brandEmeraldOnDark.withValues(
                                alpha: 0.22,
                              ),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: MyMoneyLogo.brandEmerald.withValues(
                                  alpha: 0.24,
                                ),
                                blurRadius: 14,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(11),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.24),
                                  ),
                                ),
                                child: const MyMoneyLogo(
                                  size: 26,
                                  backgroundColor: Colors.transparent,
                                ),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'MyMoney',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      AppLocalizations.of(context)
                                          .sidebarSmartWealthSuite,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 8,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              InkWell(
                                onTap: widget.onToggleCollapsed,
                                borderRadius: BorderRadius.circular(9),
                                child: Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  child: const Icon(
                                    Icons.chevron_left_rounded,
                                    color: Colors.white,
                                    size: 17,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                ),

                // Sidebar Search Bar (Expanded input vs Collapsed quick button)
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: isRail ? 14 : 14),
                  child: isRail
                      ? Tooltip(
                          message: AppLocalizations.of(context)
                              .sidebarSearchTooltip,
                          child: InkWell(
                            onTap: widget.onOpenGlobalSearch,
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              height: 42,
                              width: 46,
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surfaceContainerHighest
                                    .withValues(alpha: 0.5),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: theme.colorScheme.outline.withValues(
                                    alpha: 0.25,
                                  ),
                                ),
                              ),
                              child: const Icon(Icons.search_rounded, size: 20),
                            ),
                          ),
                        )
                      : TextField(
                          controller: _searchController,
                          onChanged: (v) => setState(() => _searchQuery = v),
                          onSubmitted: (v) {
                            if (searchHits.isNotEmpty) {
                              final first = searchHits.first;
                              _clearSearch();
                              widget.onSelectSearchHit(first);
                            } else {
                              widget.onOpenGlobalSearch();
                            }
                          },
                          style: const TextStyle(fontSize: 13),
                          decoration: InputDecoration(
                            isDense: true,
                            filled: true,
                            fillColor: theme.colorScheme.surfaceContainerHighest
                                .withValues(alpha: 0.45),
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              size: 18,
                            ),
                            hintText: AppLocalizations.of(context)
                                .sidebarSearchHint,
                            hintStyle: const TextStyle(fontSize: 12.5),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 10,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(13),
                              borderSide: BorderSide(
                                color: theme.colorScheme.outline.withValues(
                                  alpha: 0.25,
                                ),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(13),
                              borderSide: BorderSide(
                                color: theme.colorScheme.outline.withValues(
                                  alpha: 0.25,
                                ),
                              ),
                            ),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    tooltip: AppLocalizations.of(context)
                                        .sidebarClearSearchTooltip,
                                    onPressed: _clearSearch,
                                    icon: const Icon(Icons.close, size: 16),
                                  )
                                : null,
                          ),
                        ),
                ),
                const SizedBox(height: 10),

                // Either Live Search Matches OR Main Menu Items
                Expanded(
                  child: !isRail && _searchQuery.trim().isNotEmpty
                      ? _buildInlineSearchResults(context, searchHits)
                      : _buildNavigationMenu(context, isRail),
                ),

                // Bottom Pinned Theme Switch + Per-Tab Palette Studio Button
                Divider(
                  height: 1,
                  color: theme.colorScheme.outline.withValues(alpha: 0.2),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    isRail ? 10 : 14,
                    12,
                    isRail ? 10 : 14,
                    14,
                  ),
                  child: isRail
                      ? Column(
                          children: [
                            AnimatedThemeSwitchButton(
                              isDark: widget.isDark,
                              compact: true,
                              onToggle: widget.onToggleDarkMode,
                            ),
                            const SizedBox(height: 8),
                            Tooltip(
                              message: AppLocalizations.of(context)
                                  .sidebarTabColorsTooltip,
                              child: IconButton.outlined(
                                onPressed: widget.onOpenThemeStudio,
                                icon: const Icon(
                                  Icons.palette_outlined,
                                  size: 18,
                                ),
                              ),
                            ),
                          ],
                        )
                      : Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: AnimatedThemeSwitchButton(
                                    isDark: widget.isDark,
                                    onToggle: widget.onToggleDarkMode,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Tooltip(
                                  message: AppLocalizations.of(context)
                                      .sidebarTabColorsStudioTooltip,
                                  child: InkWell(
                                    onTap: widget.onOpenThemeStudio,
                                    borderRadius: BorderRadius.circular(12),
                                    child: Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: palette.accent.withValues(
                                          alpha: 0.12,
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: palette.accent.withValues(
                                            alpha: 0.3,
                                          ),
                                        ),
                                      ),
                                      child: Icon(
                                        Icons.palette_outlined,
                                        color: palette.accent,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              AppLocalizations.of(context)
                                  .sidebarTabColorsReady,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );

    final rimmedSidebar = liquidGlass && isFloating
        ? CustomPaint(
            foregroundPainter: SpecularGlassRimPainter(
              borderRadius: sidebarRadius,
              strokeWidth: 1.0,
              outerColor: const Color.fromRGBO(255, 255, 255, 0.28),
              topInnerColor: Color.fromRGBO(
                255,
                255,
                255,
                widget.isDark ? 0.45 : 0.65,
              ),
              bottomInnerColor: Color.fromRGBO(
                255,
                255,
                255,
                widget.isDark ? 0.12 : 0.15,
              ),
            ),
            child: sidebarInnerContent,
          )
        : sidebarInnerContent;

    final sidebarBody = Container(
      margin: sidebarMargin,
      decoration: BoxDecoration(
        borderRadius: sidebarRadius,
        boxShadow: isFloating || liquidGlass
            ? [
                BoxShadow(
                  color: (widget.isDark ? Colors.black : palette.accent)
                      .withValues(alpha: widget.isDark ? 0.32 : 0.12),
                  blurRadius: liquidGlass ? 24 : 18,
                  spreadRadius: liquidGlass ? -3 : 0,
                  offset: const Offset(0, 10),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: sidebarRadius,
        child: useBlur
            ? BackdropFilter(
                filter: buildLiquidGlassFilter(sigma: 18, saturation: 1.5),
                child: rimmedSidebar,
              )
            : rimmedSidebar,
      ),
    );

    if (!isFloating ||
        (widget.onAddTransaction == null && widget.onTransfer == null)) {
      return sidebarBody;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        sidebarBody,
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 18, 6, 18),
          child: LiquidGlassSurface(
            borderRadius: BorderRadius.circular(999),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            tintColor: palette.card,
            accentColor: palette.accent,
            child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.onAddTransaction != null)
                Tooltip(
                  message: AppLocalizations.of(context)
                      .sidebarAddTransactionTooltip,
                  child: IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: widget.onAddTransaction,
                    icon: Icon(Icons.add_circle_rounded, color: palette.accent),
                  ),
                ),
              if (widget.onTransfer != null)
                Tooltip(
                  message: AppLocalizations.of(context)
                      .sidebarTransferFundsTooltip,
                  child: IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: widget.onTransfer,
                    icon: Icon(Icons.sync_alt_rounded, color: palette.chart),
                  ),
                ),
              if (widget.onAddEmergency != null)
                Tooltip(
                  message: AppLocalizations.of(context)
                      .sidebarRecordEmergencyTooltip,
                  child: IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: widget.onAddEmergency,
                    icon: const Icon(
                      Icons.emergency_outlined,
                      color: Color(0xFFE16D55),
                    ),
                  ),
                ),
              if (widget.onImportStatement != null)
                Tooltip(
                  message: AppLocalizations.of(context)
                      .sidebarImportStatementTooltip,
                  child: IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: widget.onImportStatement,
                    icon: const Icon(
                      Icons.upload_file_rounded,
                      color: Color(0xFF159B70),
                    ),
                  ),
                ),
            ],
          ),
        ),
        ),
      ],
    );
  }

  Widget _buildInlineSearchResults(
    BuildContext context,
    List<GlobalSearchHit> hits,
  ) {
    final theme = Theme.of(context);
    if (hits.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                AppLocalizations.of(context).sidebarNoLocalMatches,
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: widget.onOpenGlobalSearch,
                child: Text(AppLocalizations.of(context).sidebarFullSearch),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      itemCount: hits.length + 1,
      itemBuilder: (ctx, idx) {
        if (idx == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(6, 2, 6, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    AppLocalizations.of(context)
                        .sidebarResultsCount(hits.length),
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                InkWell(
                  onTap: widget.onOpenGlobalSearch,
                  child: Text(
                    AppLocalizations.of(context).sidebarExpand,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: widget.palette.accent,
                    ),
                  ),
                ),
              ],
            ),
          );
        }
        final hit = hits[idx - 1];
        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: ListTile(
            dense: true,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(11),
            ),
            leading: Icon(hit.icon, size: 18, color: widget.palette.accent),
            title: Text(
              hit.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              hit.subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11),
            ),
            onTap: () {
              _clearSearch();
              widget.onSelectSearchHit(hit);
            },
          ),
        );
      },
    );
  }

  Widget _buildNavigationMenu(BuildContext context, bool isRail) {
    final theme = Theme.of(context);
    final collapsed = isRail;
    final palette = widget.palette;

    return ListView(
      padding: EdgeInsets.symmetric(
        horizontal: collapsed ? 10 : 12,
        vertical: 4,
      ),
      children: [
        if (!collapsed)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 2, 8, 6),
            child: Text(
              AppLocalizations.of(context).sidebarMenu,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ...List.generate(widget.items.length, (index) {
          final item = widget.items[index];
          final targetIndex = item.targetIndex ?? index;
          final selected = widget.selectedIndex == targetIndex;
          return Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Tooltip(
              message: collapsed ? item.label : '',
              child: InkWell(
                onTap: () => widget.onSelectTab(targetIndex),
                borderRadius: BorderRadius.circular(14),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 280),
                  curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                  padding: EdgeInsets.symmetric(
                    horizontal: collapsed ? 0 : 12,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: selected
                        ? LinearGradient(
                            colors: [
                              palette.accent.withValues(alpha: 0.18),
                              palette.accent.withValues(alpha: 0.06),
                            ],
                          )
                        : null,
                    border: selected
                        ? Border.all(
                            color: palette.accent.withValues(alpha: 0.35),
                          )
                        : null,
                  ),
                  child: collapsed
                      ? Center(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              shape:
                                  widget.style ==
                                      SidebarStyle.floatingPillAccordion
                                  ? BoxShape.circle
                                  : BoxShape.rectangle,
                              borderRadius:
                                  widget.style ==
                                      SidebarStyle.floatingPillAccordion
                                  ? null
                                  : BorderRadius.circular(12),
                              color: selected
                                  ? palette.accent.withValues(alpha: 0.2)
                                  : Colors.transparent,
                              boxShadow:
                                  selected &&
                                      widget.style ==
                                          SidebarStyle.floatingPillAccordion
                                  ? [
                                      BoxShadow(
                                        color: palette.accent.withValues(
                                          alpha: 0.28,
                                        ),
                                        blurRadius: 10,
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Icon(
                              item.icon,
                              color: selected
                                  ? palette.accent
                                  : theme.colorScheme.onSurfaceVariant,
                              size: 21,
                            ),
                          ),
                        )
                      : Row(
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 280),
                              curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                              width: 3.5,
                              height: selected ? 18 : 0,
                              margin: EdgeInsets.only(right: selected ? 9 : 0),
                              decoration: BoxDecoration(
                                color: palette.accent,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            Icon(
                              item.icon,
                              size: 20,
                              color: selected
                                  ? palette.accent
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Text(
                                item.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: selected
                                      ? palette.accent
                                      : theme.colorScheme.onSurface,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                            if (item.badgeCount != null && item.badgeCount! > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: palette.accent.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '${item.badgeCount}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: palette.accent,
                                  ),
                                ),
                              ),
                          ],
                        ),
                ),
              ),
            ),
          );
        }),
        if (!collapsed) ...[
          const SizedBox(height: 12),
          if (widget.style == SidebarStyle.collapsibleFlyOut)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
              child: Text(
                AppLocalizations.of(context).sidebarWorkspaceTools,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else
            _buildAccordionToolsHeader(context, palette),
          if (widget.style == SidebarStyle.collapsibleFlyOut ||
              _accordionExpanded) ...[
            _ShortcutRow(
              icon: Icons.account_balance_wallet_outlined,
              label: AppLocalizations.of(context).sidebarBudgetPlanner,
              accent: palette.accent,
              onTap: () => widget.onSelectSearchHit(
                const GlobalSearchHit(
                  kind: GlobalSearchKind.section,
                  title: 'Budget Planner',
                  subtitle: 'Budgets',
                  icon: Icons.account_balance_wallet_outlined,
                  targetTab: 2,
                  subSectionHint: 'Budgets',
                ),
              ),
            ),
            _ShortcutRow(
              icon: Icons.receipt_long_outlined,
              label: AppLocalizations.of(context).sidebarRefundsInterest,
              accent: palette.accent,
              onTap: () => widget.onSelectSearchHit(
                const GlobalSearchHit(
                  kind: GlobalSearchKind.section,
                  title: 'Refunds & Interest',
                  subtitle: 'Refunds',
                  icon: Icons.receipt_long_outlined,
                  targetTab: 2,
                  subSectionHint: 'Refunds',
                ),
              ),
            ),
            _ShortcutRow(
              icon: Icons.notifications_active_outlined,
              label: AppLocalizations.of(context).sidebarAutopayReminders,
              accent: palette.accent,
              onTap: () => widget.onSelectSearchHit(
                const GlobalSearchHit(
                  kind: GlobalSearchKind.section,
                  title: 'Autopay Reminders',
                  subtitle: 'Autopay',
                  icon: Icons.notifications_active_outlined,
                  targetTab: 2,
                  subSectionHint: 'Autopay',
                ),
              ),
            ),
            _ShortcutRow(
              icon: Icons.receipt_rounded,
              label: AppLocalizations.of(context).sidebarGstBills,
              accent: palette.accent,
              onTap: () => widget.onSelectSearchHit(
                GlobalSearchHit(
                  kind: GlobalSearchKind.section,
                  title: AppLocalizations.of(context).sidebarGstBills,
                  subtitle: 'GST & Bills',
                  icon: Icons.receipt_rounded,
                  targetTab: 5,
                  subSectionHint: 'gst_tools',
                ),
              ),
            ),
            if (widget.onOpenTrash != null)
              _ShortcutRow(
                icon: Icons.delete_outline_rounded,
                label: AppLocalizations.of(context).sidebarTrashRecovery,
                accent: palette.accent,
                onTap: widget.onOpenTrash!,
              ),
          ],
        ],
      ],
    );
  }

  Widget _buildAccordionToolsHeader(
    BuildContext context,
    ThemePalette palette,
  ) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: () => setState(() => _accordionExpanded = !_accordionExpanded),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
        child: Row(
          children: [
            Expanded(
              child: Text(
                AppLocalizations.of(context).sidebarWorkspaceAccordion,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Icon(
              _accordionExpanded
                  ? Icons.expand_less_rounded
                  : Icons.expand_more_rounded,
              size: 16,
              color: palette.accent,
            ),
          ],
        ),
      ),
    );
  }
}

class _ShortcutRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  const _ShortcutRow({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          children: [
            Icon(icon, size: 17, color: accent.withValues(alpha: 0.85)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 16,
              color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
            ),
          ],
        ),
      ),
    );
  }
}
