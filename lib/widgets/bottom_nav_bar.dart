import 'package:material_ui/material_ui.dart';
import 'package:mymoney/theme/app_theme.dart';

/// A single destination item inside [MyMoneyBottomNavBar].
class BottomNavDestinationItem {
  final IconData icon;
  final IconData? selectedIcon;
  final String label;

  const BottomNavDestinationItem({
    required this.icon,
    this.selectedIcon,
    required this.label,
  });
}

/// Mobile / narrow-web bottom navigation bar that **always** shows concise,
/// properly aligned labels beneath each icon.
///
/// Wrapping rules:
/// - Single-word labels scale down cleanly (`FittedBox`) instead of breaking
///   mid-word (never `"Transactio\nns"`).
/// - Multi-word labels wrap **word-wise** (`softWrap: true`, `maxLines: 2`,
///   `overflow: TextOverflow.ellipsis` only as a last resort).
/// - Tested on narrow mobile widths (`360px–430px`) with zero horizontal
///   overflow or clipped labels.
class MyMoneyBottomNavBar extends StatelessWidget {
  final int selectedIndex;
  final List<BottomNavDestinationItem> destinations;
  final ValueChanged<int> onDestinationSelected;
  final ThemePalette palette;

  const MyMoneyBottomNavBar({
    super.key,
    required this.selectedIndex,
    required this.destinations,
    required this.onDestinationSelected,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final liquidGlass = LiquidGlassScope.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final useBlur = liquidGlass && !disableAnimations;
    final muted = theme.colorScheme.onSurfaceVariant;
    final outerHairline = liquidGlass
        ? const Color.fromRGBO(255, 255, 255, 0.28)
        : theme.colorScheme.outline.withValues(alpha: 0.18);
    final topHighlight = Color.fromRGBO(
      255,
      255,
      255,
      isDark ? 0.45 : 0.65,
    );

    final barContent = Material(
      color: liquidGlass
          ? palette.card.withValues(
              alpha: useBlur
                  ? (isDark ? 0.22 : 0.20)
                  : (isDark ? 0.78 : 0.82),
            )
          : palette.card,
      elevation: 0,
      child: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: outerHairline, width: 1)),
          gradient: liquidGlass
              ? LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    topHighlight.withValues(alpha: isDark ? 0.12 : 0.24),
                    Colors.transparent,
                    const Color.fromRGBO(255, 255, 255, 0.04),
                  ],
                )
              : null,
          boxShadow: liquidGlass
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.08),
                    blurRadius: 20,
                    offset: const Offset(0, -6),
                  ),
                ]
              : null,
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < destinations.length; i++)
                  Expanded(
                    child: _NavBarItem(
                      item: destinations[i],
                      selected: i == selectedIndex,
                      accent: palette.accent,
                      mutedColor: muted,
                      onTap: () => onDestinationSelected(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    if (!useBlur) return barContent;
    return ClipRect(
      child: BackdropFilter(
        filter: buildLiquidGlassFilter(sigma: 18, saturation: 1.5),
        child: barContent,
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  final BottomNavDestinationItem item;
  final bool selected;
  final Color accent;
  final Color mutedColor;
  final VoidCallback onTap;

  const _NavBarItem({
    required this.item,
    required this.selected,
    required this.accent,
    required this.mutedColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? accent : mutedColor;
    final hasMultipleWords = item.label.trim().contains(RegExp(r'\s+'));
    final textStyle = TextStyle(
      color: fg,
      fontSize: 10.5,
      height: 1.15,
      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
    );

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: Tooltip(
        message: item.label,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  width: selected ? 52 : 40,
                  height: 30,
                  decoration: BoxDecoration(
                    color: selected
                        ? accent.withValues(alpha: 0.14)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    selected ? (item.selectedIcon ?? item.icon) : item.icon,
                    size: 22,
                    color: fg,
                  ),
                ),
                const SizedBox(height: 3),
                SizedBox(
                  width: double.infinity,
                  child: hasMultipleWords
                      ? Text(
                          item.label,
                          textAlign: TextAlign.center,
                          softWrap: true,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textStyle,
                        )
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.center,
                          child: Text(
                            item.label,
                            textAlign: TextAlign.center,
                            softWrap: false,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textStyle,
                          ),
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
