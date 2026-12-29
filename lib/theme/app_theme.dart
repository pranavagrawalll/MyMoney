import 'dart:convert';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:mymoney/core/motion/motion_page_transitions.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/widgets/color_picker_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// WCAG contrast helpers ensuring foreground text/icons remain readable
/// against any user-selected light, dark, or custom palette surfaces.
double contrastRatio(Color foreground, Color background) {
  final a = foreground.computeLuminance();
  final b = background.computeLuminance();
  final lighter = a > b ? a : b;
  final darker = a > b ? b : a;
  return (lighter + 0.05) / (darker + 0.05);
}

Color bestOnColor(Color background) {
  const white = Colors.white;
  const black = Color(0xFF000000);
  return contrastRatio(white, background) >= contrastRatio(black, background)
      ? white
      : black;
}

Color bestOnSurfaces(List<Color> surfaces) {
  const white = Colors.white;
  const black = Color(0xFF000000);
  final whiteScore = surfaces
      .map((s) => contrastRatio(white, s))
      .reduce((a, b) => a < b ? a : b);
  final blackScore = surfaces
      .map((s) => contrastRatio(black, s))
      .reduce((a, b) => a < b ? a : b);
  return whiteScore >= blackScore ? white : black;
}

Color ensureContrastOnSurfaces(
  Color foreground,
  List<Color> surfaces, {
  double minimum = 4.5,
  required Color toward,
}) {
  bool passes(Color candidate) =>
      surfaces.every((surface) => contrastRatio(candidate, surface) >= minimum);
  if (passes(foreground)) return foreground;
  for (var step = 1; step <= 20; step++) {
    final candidate = Color.lerp(foreground, toward, step / 20)!;
    if (passes(candidate)) return candidate;
  }
  return bestOnSurfaces(surfaces);
}

Color ensureContrast(
  Color foreground,
  Color background, {
  double minimum = 4.5,
  required Color toward,
}) {
  if (contrastRatio(foreground, background) >= minimum) return foreground;
  for (var step = 1; step <= 20; step++) {
    final candidate = Color.lerp(foreground, toward, step / 20)!;
    if (contrastRatio(candidate, background) >= minimum) return candidate;
  }
  return bestOnColor(background);
}

ThemePalette effectivePalette(ThemePalette palette, Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final accentHsl = HSLColor.fromColor(palette.accent);
  final bgHsl = HSLColor.fromColor(palette.background);
  final hue = bgHsl.saturation >= 0.08 ? bgHsl.hue : accentHsl.hue;
  final sat = bgHsl.saturation >= 0.08
      ? bgHsl.saturation.clamp(0.10, 0.28)
      : accentHsl.saturation.clamp(0.10, 0.26);

  final background = isDark
      ? (palette.background.computeLuminance() > 0.45
            ? HSLColor.fromAHSL(1.0, hue, sat, 0.075).toColor()
            : palette.background)
      : (palette.background.computeLuminance() < 0.08
            ? HSLColor.fromAHSL(1.0, hue, sat * 0.65, 0.965).toColor()
            : palette.background);
  final card = isDark
      ? (palette.card.computeLuminance() > 0.45
            ? HSLColor.fromAHSL(1.0, hue, sat, 0.125).toColor()
            : palette.card)
      : (palette.card.computeLuminance() < 0.08 ? Colors.white : palette.card);
  final target = isDark ? Colors.white : const Color(0xFF000000);
  final accent = ensureContrastOnSurfaces(
    palette.accent,
    [background, card],
    minimum: 4.5,
    toward: target,
  );
  final chart = ensureContrast(
    palette.chart,
    card,
    minimum: 3.0,
    toward: target,
  );
  return palette.copyWith(
    accent: accent,
    background: background,
    card: card,
    chart: chart,
  );
}

ThemeData buildAppTheme(
  ThemePalette palette,
  Brightness brightness, {
  bool liquidGlass = false,
}) {
  final effective = effectivePalette(palette, brightness);
  final isDark = brightness == Brightness.dark;
  final textSurfaces = [effective.background, effective.card];
  final onCard = bestOnSurfaces(textSurfaces);
  final onCardMuted = ensureContrastOnSurfaces(
    isDark ? const Color(0xFFC2CEE0) : const Color(0xFF4B5668),
    textSurfaces,
    minimum: 5.0,
    toward: onCard,
  );
  final onAccent = bestOnColor(effective.accent);
  final glassBorderColor = Color.fromRGBO(
    255,
    255,
    255,
    isDark ? 0.28 : 0.58,
  );
  final glassCardColor = liquidGlass
      ? effective.card.withValues(alpha: isDark ? 0.24 : 0.22)
      : effective.card;
  final modalGlassColor = liquidGlass
      ? effective.card.withValues(alpha: isDark ? 0.94 : 0.96)
      : effective.card;
  final modalGlassBorderColor = Color.fromRGBO(
    255,
    255,
    255,
    isDark ? 0.36 : 0.78,
  );
  final modalBarrierTint = liquidGlass
      ? Colors.black.withValues(alpha: isDark ? 0.68 : 0.48)
      : null;
  final menuGlassColor = liquidGlass
      ? effective.card.withValues(alpha: isDark ? 0.93 : 0.94)
      : effective.card;
  final menuGlassBorder = liquidGlass
      ? BorderSide(
          color: isDark
              ? const Color.fromRGBO(255, 255, 255, 0.30)
              : effective.accent.withValues(alpha: 0.24),
        )
      : BorderSide(color: (isDark ? const Color(0xFF3E4E66) : const Color(0xFFD5DEE9)).withValues(alpha: 0.45));
  final chipBorderColor = isDark
      ? const Color.fromRGBO(255, 255, 255, 0.28)
      : effective.accent.withValues(alpha: 0.28);
  final chipUnselectedColor = Color.lerp(
    effective.background,
    effective.accent,
    isDark ? 0.14 : 0.08,
  )!.withValues(alpha: isDark ? 0.26 : 0.18);
  final chipSelectedColor = effective.accent.withValues(
    alpha: isDark ? 0.40 : 0.20,
  );
  final scheme =
      ColorScheme.fromSeed(
        seedColor: effective.accent,
        brightness: brightness,
      ).copyWith(
        primary: effective.accent,
        onPrimary: onAccent,
        secondary: effective.chart,
        onSecondary: bestOnColor(effective.chart),
        surface: effective.card,
        onSurface: onCard,
        onSurfaceVariant: onCardMuted,
        outline: isDark ? const Color(0xFF3E4E66) : const Color(0xFFD5DEE9),
      );

  final baseTextTheme = ThemeData(
    brightness: brightness,
    useMaterial3: true,
  ).textTheme;

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: liquidGlass
        ? Colors.transparent
        : effective.background,
    canvasColor: menuGlassColor,
    cardColor: glassCardColor,
    fontFamily: 'Arial',
    textTheme: baseTextTheme.apply(bodyColor: onCard, displayColor: onCard),
    iconTheme: IconThemeData(color: onCardMuted),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FintechPageTransitionsBuilder(),
        TargetPlatform.iOS: FintechPageTransitionsBuilder(),
        TargetPlatform.linux: FintechPageTransitionsBuilder(),
        TargetPlatform.macOS: FintechPageTransitionsBuilder(),
        TargetPlatform.windows: FintechPageTransitionsBuilder(),
        TargetPlatform.fuchsia: FintechPageTransitionsBuilder(),
      },
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: liquidGlass
          ? effective.background.withValues(alpha: isDark ? 0.36 : 0.34)
          : effective.background,
      foregroundColor: onCard,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    cardTheme: CardThemeData(
      color: glassCardColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: liquidGlass
              ? glassBorderColor
              : scheme.outline.withValues(alpha: 0.45),
        ),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: liquidGlass
          ? glassBorderColor.withValues(alpha: isDark ? 0.22 : 0.38)
          : scheme.outline.withValues(alpha: 0.5),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: liquidGlass,
      fillColor: liquidGlass
          ? effective.card.withValues(alpha: isDark ? 0.22 : 0.24)
          : null,
      labelStyle: TextStyle(color: onCardMuted),
      hintStyle: TextStyle(color: onCardMuted),
      prefixStyle: TextStyle(color: onCard),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(
          color: liquidGlass ? glassBorderColor : scheme.outline,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(color: scheme.primary, width: 1.8),
        borderRadius: BorderRadius.circular(12),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: glassCardColor,
      indicatorColor: effective.accent.withValues(alpha: 0.16),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          color: selected ? effective.accent : onCardMuted,
          fontSize: 11.5,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(color: selected ? effective.accent : onCardMuted);
      }),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: effective.accent,
      foregroundColor: onAccent,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: modalGlassColor,
      barrierColor: modalBarrierTint,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: liquidGlass
            ? BorderSide(color: modalGlassBorderColor)
            : BorderSide.none,
      ),
      titleTextStyle: TextStyle(
        color: onCard,
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
      contentTextStyle: TextStyle(color: onCardMuted),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: menuGlassColor,
      surfaceTintColor: Colors.transparent,
      elevation: liquidGlass ? 8 : 3,
      shadowColor: liquidGlass
          ? Colors.black.withValues(alpha: isDark ? 0.38 : 0.14)
          : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: menuGlassBorder,
      ),
      textStyle: TextStyle(color: onCard, fontSize: 14),
    ),
    dropdownMenuTheme: DropdownMenuThemeData(
      menuStyle: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(menuGlassColor),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: WidgetStatePropertyAll(liquidGlass ? 8 : 3),
        shadowColor: liquidGlass
            ? WidgetStatePropertyAll(
                Colors.black.withValues(alpha: isDark ? 0.38 : 0.14),
              )
            : null,
        side: WidgetStatePropertyAll(menuGlassBorder),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    ),
    chipTheme: liquidGlass
        ? ChipThemeData(
            color: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.disabled)) {
                return effective.card.withValues(alpha: 0.14);
              }
              if (states.contains(WidgetState.selected)) {
                return chipSelectedColor;
              }
              return chipUnselectedColor;
            }),
            backgroundColor: chipUnselectedColor,
            selectedColor: chipSelectedColor,
            disabledColor: effective.card.withValues(alpha: 0.14),
            secondarySelectedColor: chipSelectedColor,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            pressElevation: 0,
            shadowColor: Colors.transparent,
            side: BorderSide(color: chipBorderColor),
            shape: const StadiumBorder(),
            labelStyle: TextStyle(
              color: onCard,
              fontWeight: FontWeight.w500,
            ),
            secondaryLabelStyle: TextStyle(
              color: isDark ? Colors.white : effective.accent,
              fontWeight: FontWeight.w700,
            ),
            iconTheme: IconThemeData(color: onCardMuted, size: 16),
          )
        : null,
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: modalGlassColor,
      modalBarrierColor: modalBarrierTint,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        side: liquidGlass
            ? BorderSide(color: modalGlassBorderColor)
            : BorderSide.none,
      ),
    ),
  );
}

class ThemePalette {
  final Color accent;
  final Color background;
  final Color card;
  final Color chart;

  const ThemePalette({
    required this.accent,
    required this.background,
    required this.card,
    required this.chart,
  });

  ThemePalette copyWith({
    Color? accent,
    Color? background,
    Color? card,
    Color? chart,
  }) {
    return ThemePalette(
      accent: accent ?? this.accent,
      background: background ?? this.background,
      card: card ?? this.card,
      chart: chart ?? this.chart,
    );
  }

  Map<String, int> toMap() => {
    'accent': accent.toARGB32(),
    'background': background.toARGB32(),
    'card': card.toARGB32(),
    'chart': chart.toARGB32(),
  };

  factory ThemePalette.fromMap(Map<String, dynamic> map) => ThemePalette(
    accent: Color((map['accent'] as num).toInt()),
    background: Color((map['background'] as num).toInt()),
    card: Color((map['card'] as num).toInt()),
    chart: Color((map['chart'] as num).toInt()),
  );
}

enum DashboardLayoutPreset {
  cleanBento,
  portalGlass,
  analyticsSuite,
  splitSummary,
}

extension DashboardLayoutPresetX on DashboardLayoutPreset {
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    DashboardLayoutPreset.cleanBento => l10n.themeLayoutCleanBentoLabel,
    DashboardLayoutPreset.portalGlass => l10n.themeLayoutPortalGlassLabel,
    DashboardLayoutPreset.analyticsSuite => l10n.themeLayoutAnalyticsSuiteLabel,
    DashboardLayoutPreset.splitSummary => l10n.themeLayoutSplitSummaryLabel,
  };

  String localizedSubtitle(AppLocalizations l10n) => switch (this) {
    DashboardLayoutPreset.cleanBento => l10n.themeLayoutCleanBentoSubtitle,
    DashboardLayoutPreset.portalGlass => l10n.themeLayoutPortalGlassSubtitle,
    DashboardLayoutPreset.analyticsSuite =>
      l10n.themeLayoutAnalyticsSuiteSubtitle,
    DashboardLayoutPreset.splitSummary => l10n.themeLayoutSplitSummarySubtitle,
  };

  IconData get icon => switch (this) {
    DashboardLayoutPreset.cleanBento => Icons.grid_view_rounded,
    DashboardLayoutPreset.portalGlass => Icons.donut_large_rounded,
    DashboardLayoutPreset.analyticsSuite => Icons.stacked_line_chart_rounded,
    DashboardLayoutPreset.splitSummary => Icons.view_sidebar_rounded,
  };
}

enum AppFontScale {
  compact,
  normal,
  large,
  extraLarge,
}

extension AppFontScaleX on AppFontScale {
  double get factor => switch (this) {
    AppFontScale.compact => 0.88,
    AppFontScale.normal => 1.0,
    AppFontScale.large => 1.14,
    AppFontScale.extraLarge => 1.28,
  };

  String get shortLabel => switch (this) {
    AppFontScale.compact => 'Small',
    AppFontScale.normal => 'Default',
    AppFontScale.large => 'Large',
    AppFontScale.extraLarge => 'XL',
  };

  String localizedLabel(AppLocalizations l10n) => switch (this) {
    AppFontScale.compact => l10n.fontScaleCompact,
    AppFontScale.normal => l10n.fontScaleNormal,
    AppFontScale.large => l10n.fontScaleLarge,
    AppFontScale.extraLarge => l10n.fontScaleExtraLarge,
  };

  String get percentLabel => '${(factor * 100).round()}%';
}

enum SidebarStyle { collapsibleFlyOut, floatingPillAccordion }

extension SidebarStyleX on SidebarStyle {
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    SidebarStyle.collapsibleFlyOut => l10n.themeSidebarCollapsibleFlyOutLabel,
    SidebarStyle.floatingPillAccordion =>
      l10n.themeSidebarFloatingPillAccordionLabel,
  };

  String localizedSubtitle(AppLocalizations l10n) => switch (this) {
    SidebarStyle.collapsibleFlyOut =>
      l10n.themeSidebarCollapsibleFlyOutSubtitle,
    SidebarStyle.floatingPillAccordion =>
      l10n.themeSidebarFloatingPillAccordionSubtitle,
  };

  IconData get icon => switch (this) {
    SidebarStyle.collapsibleFlyOut => Icons.menu_open_rounded,
    SidebarStyle.floatingPillAccordion => Icons.view_carousel_outlined,
  };
}

class ThemeController extends ChangeNotifier {
  ThemeMode mode = ThemeMode.light;
  DashboardLayoutPreset dashboardLayout = DashboardLayoutPreset.cleanBento;
  SidebarStyle sidebarStyle = SidebarStyle.collapsibleFlyOut;
  bool liquidGlass = false;
  AppFontScale fontScale = AppFontScale.normal;
  bool launcherViewEnabled = true;
  ThemePalette globalPalette = ThemeController.builtInPresets['Emerald Green']!;
  final Map<int, ThemePalette> tabOverrides = {};
  final Map<String, ThemePalette> customPresets = {};
  String activePreset = 'Emerald Green';

  static const Map<String, ThemePalette> builtInPresets = {
    'Airy Teal Light': ThemePalette(
      accent: Color(0xFF0D9488),
      background: Color(0xFFEEF7F6),
      card: Color(0xFFFFFFFF),
      chart: Color(0xFF14B8A6),
    ),
    'Emerald Dark Glass': ThemePalette(
      accent: Color(0xFF10B981),
      background: Color(0xFF0A1211),
      card: Color(0xFF13201D),
      chart: Color(0xFF34D399),
    ),
    'Coral Dark Glass': ThemePalette(
      accent: Color(0xFFF43F5E),
      background: Color(0xFF140D0E),
      card: Color(0xFF211618),
      chart: Color(0xFFFB7185),
    ),
    'Cyber Dark Analytics': ThemePalette(
      accent: Color(0xFF22D3EE),
      background: Color(0xFF080D14),
      card: Color(0xFF111926),
      chart: Color(0xFF10B981),
    ),
    'Mocha Dark Panel': ThemePalette(
      accent: Color(0xFFD97706),
      background: Color(0xFF14110F),
      card: Color(0xFF201A17),
      chart: Color(0xFFF59E0B),
    ),
    'Soft Warm Glass': ThemePalette(
      accent: Color(0xFF9D4B5D),
      background: Color(0xFFF7F1EF),
      card: Color(0xFFFFFFFF),
      chart: Color(0xFFC06C84),
    ),
    'Navy': ThemePalette(
      accent: Color(0xFF193B66),
      background: Color(0xFFF3F6FA),
      card: Colors.white,
      chart: Color(0xFF3D78B8),
    ),
    'Emerald Green': ThemePalette(
      accent: Color(0xFF064635),
      background: Color(0xFFFAF8F4),
      card: Colors.white,
      chart: Color(0xFF20A477),
    ),
    'Midnight': ThemePalette(
      accent: Color(0xFF8DB7F0),
      background: Color(0xFF101A2A),
      card: Color(0xFF1B2A40),
      chart: Color(0xFF63A5F5),
    ),
    'Violet': ThemePalette(
      accent: Color(0xFF6846A5),
      background: Color(0xFFF6F3FA),
      card: Colors.white,
      chart: Color(0xFF9875D1),
    ),
    'Emerald Noir': ThemePalette(
      accent: Color(0xFF10B981),
      background: Color(0xFF0B1315),
      card: Color(0xFF131E21),
      chart: Color(0xFF34D399),
    ),
    'Rose Latte': ThemePalette(
      accent: Color(0xFFB34B63),
      background: Color(0xFFFAF5F6),
      card: Colors.white,
      chart: Color(0xFFE11D48),
    ),
    'Crimson Dark': ThemePalette(
      accent: Color(0xFFF87171),
      background: Color(0xFF181114),
      card: Color(0xFF24191D),
      chart: Color(0xFFFB7185),
    ),
    'Copper Amber': ThemePalette(
      accent: Color(0xFFB36A24),
      background: Color(0xFFFCF7F1),
      card: Colors.white,
      chart: Color(0xFFF59E0B),
    ),
    'Ocean Teal': ThemePalette(
      accent: Color(0xFF0D9488),
      background: Color(0xFFF0FDFA),
      card: Colors.white,
      chart: Color(0xFF0EA5E9),
    ),
    'Obsidian Cyan': ThemePalette(
      accent: Color(0xFF38BDF8),
      background: Color(0xFF0B1120),
      card: Color(0xFF151E32),
      chart: Color(0xFF22D3EE),
    ),
  };

  ThemePalette paletteFor(int tabIndex) =>
      tabOverrides[tabIndex] ?? globalPalette;

  int _migrateLegacyTabIndex(int savedIndex) {
    // Legacy 8-tab indices: 0 Home, 1 Tx, 2 Analysis, 3 Calendar, 4 Emergency,
    // 5 Investment, 6 Market Watch, 7 More -> New 5-tab layout.
    return switch (savedIndex) {
      0 => 0,
      1 || 3 => 1,
      2 || 4 => 2,
      5 || 6 => 3,
      7 => 4,
      _ => savedIndex.clamp(0, 4),
    };
  }

  String _k(String baseKey, {String? accountId}) => AccountStorageService
      .instance
      .scopedPrefKey(baseKey, accountId: accountId);

  static const String _liquidGlassGlobalKey = 'mymoney_liquid_glass';
  static const String _fontScaleKey = 'mymoney_font_scale';
  static const String _launcherViewKey = 'mymoney_launcher_view';
  static const String _themeModeKey = 'mymoney_theme_mode';
  static const String _dashboardLayoutKey = 'mymoney_dashboard_layout';
  static const String _sidebarStyleKey = 'mymoney_sidebar_style';
  static const String _globalPaletteKey = 'mymoney_global_palette';
  static const String _tabOverridesKey = 'mymoney_tab_overrides';
  static const String _customPresetsKey = 'mymoney_custom_presets';
  static const String _activePresetKey = 'mymoney_active_preset';

  int _loadGeneration = 0;
  String? _loadedAccountId;
  Future<void> _persistChain = Future<void>.value();

  /// Completes once all queued persistence writes have finished.
  Future<void> flushPersistence() => _persistChain;

  String? _readScopedOrGlobalString(
    SharedPreferences prefs,
    String baseKey, {
    String? accountId,
  }) =>
      prefs.getString(_k(baseKey, accountId: accountId)) ??
      prefs.getString(baseKey);

  Future<void> load({String? accountId}) async {
    final generation = ++_loadGeneration;
    final targetAccountId =
        accountId ?? AccountStorageService.instance.activeAccountId;

    // Wait for any in-flight write so we never read stale values during an
    // account transition or rapid restart/reload sequence.
    await _persistChain;
    final prefs = await SharedPreferences.getInstance();
    if (generation != _loadGeneration) return;

    _loadedAccountId = targetAccountId;

    var nextMode = ThemeMode.light;
    final savedMode = _readScopedOrGlobalString(
      prefs,
      _themeModeKey,
      accountId: targetAccountId,
    );
    if (savedMode != null) {
      nextMode = ThemeMode.values.firstWhere(
        (e) => e.name == savedMode,
        orElse: () => ThemeMode.light,
      );
    }

    var nextGlobalPalette = ThemeController.builtInPresets['Emerald Green']!;
    final global = prefs.getString(
      _k(_globalPaletteKey, accountId: targetAccountId),
    );
    if (global != null) {
      try {
        nextGlobalPalette = ThemePalette.fromMap(
          jsonDecode(global) as Map<String, dynamic>,
        );
      } catch (_) {}
    }

    final nextTabOverrides = <int, ThemePalette>{};
    final overrides = prefs.getString(
      _k(_tabOverridesKey, accountId: targetAccountId),
    );
    if (overrides != null) {
      try {
        final decoded = jsonDecode(overrides) as Map<String, dynamic>;
        for (final entry in decoded.entries) {
          final savedIndex = int.tryParse(entry.key) ?? 0;
          final restoredIndex = _migrateLegacyTabIndex(savedIndex);
          nextTabOverrides[restoredIndex] = ThemePalette.fromMap(
            entry.value as Map<String, dynamic>,
          );
        }
      } catch (_) {}
    }

    final nextCustomPresets = <String, ThemePalette>{};
    final customs = prefs.getString(
      _k(_customPresetsKey, accountId: targetAccountId),
    );
    if (customs != null) {
      try {
        final decoded = jsonDecode(customs) as Map<String, dynamic>;
        for (final entry in decoded.entries) {
          nextCustomPresets[entry.key] = ThemePalette.fromMap(
            entry.value as Map<String, dynamic>,
          );
        }
      } catch (_) {}
    }

    final nextActivePreset =
        prefs.getString(_k(_activePresetKey, accountId: targetAccountId)) ??
        'Emerald Green';

    var nextLayout = DashboardLayoutPreset.cleanBento;
    final savedLayout = _readScopedOrGlobalString(
      prefs,
      _dashboardLayoutKey,
      accountId: targetAccountId,
    );
    if (savedLayout != null) {
      nextLayout = DashboardLayoutPreset.values.firstWhere(
        (e) => e.name == savedLayout,
        orElse: () => DashboardLayoutPreset.cleanBento,
      );
    }

    var nextSidebar = SidebarStyle.collapsibleFlyOut;
    final savedSidebar = _readScopedOrGlobalString(
      prefs,
      _sidebarStyleKey,
      accountId: targetAccountId,
    );
    if (savedSidebar != null) {
      nextSidebar = SidebarStyle.values.firstWhere(
        (e) => e.name == savedSidebar,
        orElse: () => SidebarStyle.collapsibleFlyOut,
      );
    }

    final scopedLiquidGlassKey = _k(
      _liquidGlassGlobalKey,
      accountId: targetAccountId,
    );
    final nextLiquidGlass =
        prefs.getBool(scopedLiquidGlassKey) ??
        prefs.getBool(_liquidGlassGlobalKey) ??
        false;

    var nextFontScale = AppFontScale.normal;
    final savedFontScale = _readScopedOrGlobalString(
      prefs,
      _fontScaleKey,
      accountId: targetAccountId,
    );
    if (savedFontScale != null) {
      nextFontScale = AppFontScale.values.firstWhere(
        (e) => e.name == savedFontScale,
        orElse: () => AppFontScale.normal,
      );
    }

    final scopedLauncherViewKey = _k(
      _launcherViewKey,
      accountId: targetAccountId,
    );
    final nextLauncherView =
        prefs.getBool(scopedLauncherViewKey) ??
        (targetAccountId == null ? prefs.getBool(_launcherViewKey) : null) ??
        true;

    mode = nextMode;
    dashboardLayout = nextLayout;
    sidebarStyle = nextSidebar;
    globalPalette = nextGlobalPalette;
    tabOverrides
      ..clear()
      ..addAll(nextTabOverrides);
    customPresets
      ..clear()
      ..addAll(nextCustomPresets);
    activePreset = nextActivePreset;
    liquidGlass = nextLiquidGlass;
    fontScale = nextFontScale;
    launcherViewEnabled = nextLauncherView;
    notifyListeners();
  }

  Future<void> _persist({String? accountId}) {
    final targetAccountId =
        accountId ??
        _loadedAccountId ??
        AccountStorageService.instance.activeAccountId;
    final snapshotMode = mode.name;
    final snapshotLayout = dashboardLayout.name;
    final snapshotSidebar = sidebarStyle.name;
    final snapshotLiquidGlass = liquidGlass;
    final snapshotFontScale = fontScale.name;
    final snapshotLauncherView = launcherViewEnabled;
    final snapshotGlobalPalette = jsonEncode(globalPalette.toMap());
    final snapshotTabOverrides = jsonEncode({
      for (final entry in tabOverrides.entries)
        entry.key.toString(): entry.value.toMap(),
    });
    final snapshotCustomPresets = jsonEncode({
      for (final entry in customPresets.entries)
        entry.key: entry.value.toMap(),
    });
    final snapshotActivePreset = activePreset;

    _persistChain = _persistChain.then((_) async {
      final prefs = await SharedPreferences.getInstance();
      final scopedModeKey = _k(_themeModeKey, accountId: targetAccountId);
      final scopedLayoutKey = _k(
        _dashboardLayoutKey,
        accountId: targetAccountId,
      );
      final scopedSidebarKey = _k(_sidebarStyleKey, accountId: targetAccountId);
      final scopedGlassKey = _k(
        _liquidGlassGlobalKey,
        accountId: targetAccountId,
      );
      final scopedFontScaleKey = _k(
        _fontScaleKey,
        accountId: targetAccountId,
      );
      final scopedLauncherViewKey = _k(
        _launcherViewKey,
        accountId: targetAccountId,
      );
      final scopedPaletteKey = _k(
        _globalPaletteKey,
        accountId: targetAccountId,
      );
      final scopedOverridesKey = _k(
        _tabOverridesKey,
        accountId: targetAccountId,
      );
      final scopedCustomsKey = _k(
        _customPresetsKey,
        accountId: targetAccountId,
      );
      final scopedPresetKey = _k(_activePresetKey, accountId: targetAccountId);

      // Write both account-scoped and global keys for shell/appearance toggles
      // so Liquid Glass, mode, layout, and sidebar style survive restarts and
      // auth transitions, while keeping palette/preset selections strictly
      // isolated per account.
      await prefs.setString(scopedModeKey, snapshotMode);
      await prefs.setString(_themeModeKey, snapshotMode);
      await prefs.setString(scopedLayoutKey, snapshotLayout);
      await prefs.setString(_dashboardLayoutKey, snapshotLayout);
      await prefs.setString(scopedSidebarKey, snapshotSidebar);
      await prefs.setString(_sidebarStyleKey, snapshotSidebar);
      await prefs.setBool(scopedGlassKey, snapshotLiquidGlass);
      await prefs.setBool(_liquidGlassGlobalKey, snapshotLiquidGlass);
      await prefs.setString(scopedFontScaleKey, snapshotFontScale);
      await prefs.setString(_fontScaleKey, snapshotFontScale);
      await prefs.setBool(scopedLauncherViewKey, snapshotLauncherView);
      if (targetAccountId == null) {
        await prefs.setBool(_launcherViewKey, snapshotLauncherView);
      }
      await prefs.setString(scopedPaletteKey, snapshotGlobalPalette);
      await prefs.setString(scopedOverridesKey, snapshotTabOverrides);
      await prefs.setString(scopedCustomsKey, snapshotCustomPresets);
      await prefs.setString(scopedPresetKey, snapshotActivePreset);
    });
    return _persistChain;
  }

  void setMode(ThemeMode value) {
    _loadGeneration++;
    mode = value;
    notifyListeners();
    _persist();
  }

  void setDashboardLayout(DashboardLayoutPreset value) {
    _loadGeneration++;
    dashboardLayout = value;
    notifyListeners();
    _persist();
  }

  void setSidebarStyle(SidebarStyle value) {
    _loadGeneration++;
    sidebarStyle = value;
    notifyListeners();
    _persist();
  }

  void setLiquidGlass(bool value) {
    _loadGeneration++;
    if (liquidGlass == value) return;
    liquidGlass = value;
    notifyListeners();
    _persist();
  }

  void setFontScale(AppFontScale value) {
    _loadGeneration++;
    if (fontScale == value) return;
    fontScale = value;
    notifyListeners();
    _persist();
  }

  void setLauncherViewEnabled(bool value) {
    _loadGeneration++;
    if (launcherViewEnabled == value) return;
    launcherViewEnabled = value;
    notifyListeners();
    _persist();
  }

  void applyPreset(String name, {int? tabIndex}) {
    final selected = builtInPresets[name] ?? customPresets[name];
    if (selected == null) return;
    activePreset = name;
    if (tabIndex == null) {
      globalPalette = selected;
      tabOverrides.clear();
    } else {
      tabOverrides[tabIndex] = selected;
    }
    notifyListeners();
    _persist();
  }

  void setColor({
    required String component,
    required Color color,
    int? tabIndex,
  }) {
    final current = tabIndex == null ? globalPalette : paletteFor(tabIndex);
    final updated = switch (component) {
      'Accent' => current.copyWith(accent: color),
      'Background' => current.copyWith(background: color),
      'Card' => current.copyWith(card: color),
      'Chart' => current.copyWith(chart: color),
      _ => current,
    };
    if (tabIndex == null) {
      globalPalette = updated;
    } else {
      tabOverrides[tabIndex] = updated;
    }
    activePreset = 'Custom';
    notifyListeners();
    _persist();
  }

  void resetTab(int tabIndex) {
    tabOverrides.remove(tabIndex);
    notifyListeners();
    _persist();
  }

  void saveCustomPreset(String name, ThemePalette palette) {
    customPresets[name] = palette;
    activePreset = name;
    notifyListeners();
    _persist();
  }
}

class ThemeSettingsSheet extends StatefulWidget {
  final ThemeController controller;
  final int selectedTab;
  final List<String> tabNames;

  const ThemeSettingsSheet({
    super.key,
    required this.controller,
    required this.selectedTab,
    required this.tabNames,
  });

  @override
  State<ThemeSettingsSheet> createState() => _ThemeSettingsSheetState();
}

class _ThemeSettingsSheetState extends State<ThemeSettingsSheet> {
  late bool applyGlobally;
  late int _editingTabIndex;
  bool _advancedExpanded = false;

  @override
  void initState() {
    super.initState();
    _editingTabIndex = widget.selectedTab.clamp(
      0,
      widget.tabNames.isEmpty ? 0 : widget.tabNames.length - 1,
    );
    applyGlobally = !widget.controller.tabOverrides.containsKey(
      _editingTabIndex,
    );
  }

  ThemePalette get editingPalette => applyGlobally
      ? widget.controller.globalPalette
      : widget.controller.paletteFor(_editingTabIndex);

  int? get targetTab => applyGlobally ? null : _editingTabIndex;

  List<String> get presetNames => [
    'Emerald Green',
    'Coral Dark Glass',
    'Rose Latte',
    'Ocean Teal',
    'Midnight',
    'Soft Warm Glass',
    ...widget.controller.customPresets.keys,
  ];

  ThemePalette? _presetByName(String name) =>
      ThemeController.builtInPresets[name] ??
      widget.controller.customPresets[name];

  String _localizedPresetName(AppLocalizations l10n, String name) =>
      switch (name) {
        'Emerald Green' => l10n.themePresetEmeraldGreen,
        'Coral Dark Glass' => l10n.themePresetCoralDarkGlass,
        'Rose Latte' => l10n.themePresetRoseLatte,
        'Ocean Teal' => l10n.themePresetOceanTeal,
        'Midnight' => l10n.themePresetMidnight,
        'Soft Warm Glass' => l10n.themePresetSoftWarmGlass,
        _ => name,
      };

  Future<void> _chooseColor(
    String component,
    String componentLabel,
    Color currentColor,
  ) async {
    final selected = await showColorPickerDialog(
      context: context,
      componentName: componentLabel,
      initialColor: currentColor,
    );

    if (selected != null) {
      widget.controller.setColor(
        component: component,
        color: selected,
        tabIndex: targetTab,
      );
    }
  }

  Future<void> _savePreset() async {
    final l10n = AppLocalizations.of(context);
    final nameController = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.themePresetSaveDialogTitle),
        content: TextField(
          controller: nameController,
          autofocus: true,
          maxLength: 24,
          decoration: InputDecoration(
            labelText: l10n.themePresetNameLabel,
            hintText: l10n.themePresetNameHint,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () {
              final value = nameController.text.trim();
              if (value.isNotEmpty) Navigator.pop(dialogContext, value);
            },
            child: Text(l10n.save),
          ),
        ],
      ),
    );
    nameController.dispose();

    if (name != null && name.trim().isNotEmpty) {
      widget.controller.saveCustomPreset(name.trim(), editingPalette);
    }
  }

  Widget _colorOption(
    String component,
    String role,
    String description,
    Color color,
  ) {
    final l10n = AppLocalizations.of(context);
    final hex =
        '#${(color.toARGB32() & 0x00FFFFFF).toRadixString(16).toUpperCase().padLeft(6, '0')}';
    return InkWell(
      onTap: () => _chooseColor(component, role, color),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Theme.of(context).colorScheme.outline
                .withValues(alpha: 0.45),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: Theme.of(context).colorScheme.outline,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.themeColorRoleLabel(role),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    l10n.themeColorValueDescription(description, hex),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const Icon(Icons.colorize_rounded, size: 19),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final l10n = AppLocalizations.of(context);
        final palette = editingPalette;
        final preview = effectivePalette(palette, Theme.of(context).brightness);
        final tabName = _editingTabIndex < widget.tabNames.length
            ? widget.tabNames[_editingTabIndex]
            : widget.tabNames.first;
        final liquidGlass = LiquidGlassScope.of(context);

        final sheetContent = SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              18,
              20,
              MediaQuery.of(context).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.themeAppearanceStudioTitle,
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.themeDisplayModeLabel,
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<ThemeMode>(
                    segments: [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text(l10n.themeModeSystem),
                        icon: Icon(Icons.settings_suggest),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text(l10n.themeModeLight),
                        icon: Icon(Icons.light_mode),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text(l10n.themeModeDark),
                        icon: Icon(Icons.dark_mode),
                      ),
                    ],
                    selected: {widget.controller.mode},
                    onSelectionChanged: (value) =>
                        widget.controller.setMode(value.first),
                  ),
                  const SizedBox(height: 10),
                  Material(
                    color: widget.controller.liquidGlass
                        ? preview.accent.withValues(alpha: 0.08)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    child: SwitchListTile(
                      key: const ValueKey('theme_liquid_glass_toggle'),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 2,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: widget.controller.liquidGlass
                              ? preview.accent.withValues(alpha: 0.45)
                              : Theme.of(context).colorScheme.outline
                                    .withValues(alpha: 0.35),
                        ),
                      ),
                      secondary: Icon(
                        Icons.blur_on_rounded,
                        color: widget.controller.liquidGlass
                            ? preview.accent
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      title: Text(
                        l10n.themeLiquidGlassTitle,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(l10n.themeLiquidGlassSubtitle),
                      value: widget.controller.liquidGlass,
                      activeThumbColor: preview.accent,
                      onChanged: widget.controller.setLiquidGlass,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Material(
                    color: widget.controller.launcherViewEnabled
                        ? preview.accent.withValues(alpha: 0.08)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    child: SwitchListTile(
                      key: const ValueKey('theme_launcher_view_toggle'),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 2,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: widget.controller.launcherViewEnabled
                              ? preview.accent.withValues(alpha: 0.45)
                              : Theme.of(context).colorScheme.outline
                                    .withValues(alpha: 0.35),
                        ),
                      ),
                      secondary: Icon(
                        Icons.apps_rounded,
                        color: widget.controller.launcherViewEnabled
                            ? preview.accent
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      title: Text(
                        l10n.launcherViewToggleTitle,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(l10n.launcherViewToggleSubtitle),
                      value: widget.controller.launcherViewEnabled,
                      activeThumbColor: preview.accent,
                      onChanged: widget.controller.setLauncherViewEnabled,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    key: const ValueKey('theme_font_size_section'),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outline
                            .withValues(alpha: 0.35),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.text_fields_rounded,
                              size: 20,
                              color: preview.accent,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l10n.fontScaleTitle,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: preview.accent.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                widget.controller.fontScale.percentLabel,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: preview.accent,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.fontScaleSubtitle,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: AppFontScale.values.map((scale) {
                            final selected =
                                widget.controller.fontScale == scale;
                            return ChoiceChip(
                              key: ValueKey('font_scale_${scale.name}'),
                              label: Text(
                                '${scale.localizedLabel(l10n)} (${scale.percentLabel})',
                              ),
                              selected: selected,
                              onSelected: (_) =>
                                  widget.controller.setFontScale(scale),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: preview.background.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            l10n.fontScalePreviewText,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5 * widget.controller.fontScale.factor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      l10n.themeAdvancedTitle,
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(l10n.themeAdvancedDescription),
                    trailing: Icon(
                      _advancedExpanded
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                    ),
                    onTap: () =>
                        setState(() => _advancedExpanded = !_advancedExpanded),
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 320),
                    curve: Curves.easeOutCubic,
                    child: _advancedExpanded
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 8),
                              Text(
                                l10n.themeDashboardLayoutPresetLabel,
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: DashboardLayoutPreset.values.map((
                                  preset,
                                ) {
                                  final active =
                                      widget.controller.dashboardLayout ==
                                      preset;
                                  return InkWell(
                                    onTap: () => widget.controller
                                        .setDashboardLayout(preset),
                                    borderRadius: BorderRadius.circular(14),
                                    child: Container(
                                      width: 215,
                                      padding: const EdgeInsets.all(11),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: active
                                              ? preview.accent
                                              : Theme.of(context)
                                                    .colorScheme
                                                    .outline
                                                    .withValues(alpha: 0.4),
                                          width: active ? 2 : 1,
                                        ),
                                        color: active
                                            ? preview.accent.withValues(
                                                alpha: 0.1,
                                              )
                                            : null,
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            preset.icon,
                                            size: 20,
                                            color: active
                                                ? preview.accent
                                                : Theme.of(context)
                                                      .colorScheme
                                                      .onSurfaceVariant,
                                          ),
                                          const SizedBox(width: 9),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  preset.localizedLabel(l10n),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: active
                                                        ? preview.accent
                                                        : null,
                                                  ),
                                                ),
                                                Text(
                                                  preset.localizedSubtitle(
                                                    l10n,
                                                  ),
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 10.5,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 18),
                              Text(
                                l10n.themeSidebarNavigationStyleLabel,
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: SidebarStyle.values.map((style) {
                                  final active =
                                      widget.controller.sidebarStyle == style;
                                  return InkWell(
                                    onTap: () => widget.controller
                                        .setSidebarStyle(style),
                                    borderRadius: BorderRadius.circular(14),
                                    child: Container(
                                      width: 215,
                                      padding: const EdgeInsets.all(11),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: active
                                              ? preview.accent
                                              : Theme.of(context)
                                                    .colorScheme
                                                    .outline
                                                    .withValues(alpha: 0.4),
                                          width: active ? 2 : 1,
                                        ),
                                        color: active
                                            ? preview.accent.withValues(
                                                alpha: 0.1,
                                              )
                                            : null,
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            style.icon,
                                            size: 20,
                                            color: active
                                                ? preview.accent
                                                : Theme.of(context)
                                                      .colorScheme
                                                      .onSurfaceVariant,
                                          ),
                                          const SizedBox(width: 9),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  style.localizedLabel(l10n),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: active
                                                        ? preview.accent
                                                        : null,
                                                  ),
                                                ),
                                                Text(
                                                  style.localizedSubtitle(l10n),
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 10.5,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 18),
                              Text(
                                l10n.themeCustomizeTabScopeLabel,
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  ChoiceChip(
                                    avatar: const Icon(Icons.public, size: 16),
                                    label: Text(l10n.themeAllTabsGlobalLabel),
                                    selected: applyGlobally,
                                    onSelected: (_) =>
                                        setState(() => applyGlobally = true),
                                  ),
                                  for (
                                    var i = 0;
                                    i < widget.tabNames.length;
                                    i++
                                  )
                                    Builder(
                                      builder: (ctx) {
                                        final tabPal = widget.controller
                                            .paletteFor(i);
                                        final hasOverride = widget
                                            .controller
                                            .tabOverrides
                                            .containsKey(i);
                                        final selected =
                                            !applyGlobally &&
                                            _editingTabIndex == i;
                                        return ChoiceChip(
                                          avatar: Container(
                                            width: 14,
                                            height: 14,
                                            decoration: BoxDecoration(
                                              color: tabPal.accent,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          label: Text(
                                            hasOverride
                                                ? '${widget.tabNames[i]} •'
                                                : widget.tabNames[i],
                                          ),
                                          selected: selected,
                                          onSelected: (_) => setState(() {
                                            applyGlobally = false;
                                            _editingTabIndex = i;
                                          }),
                                        );
                                      },
                                    ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              // Live Mini Preview Card for selected scope
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: preview.background,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: preview.accent.withValues(
                                      alpha: 0.35,
                                    ),
                                  ),
                                ),
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: preview.card,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 10,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: preview.accent,
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              applyGlobally
                                                  ? l10n.themeGlobalPreviewLabel
                                                  : l10n.themeTabPreviewLabel(
                                                      tabName,
                                                    ),
                                              style: TextStyle(
                                                color: preview.accent,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 13.5,
                                              ),
                                            ),
                                            Text(
                                              l10n.themePreviewContrastDescription,
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                color: bestOnColor(preview.card)
                                                    .withValues(alpha: 0.7),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          for (final h in const [
                                            12.0,
                                            22.0,
                                            17.0,
                                            28.0,
                                          ])
                                            Container(
                                              width: 6,
                                              height: h,
                                              margin: const EdgeInsets.only(
                                                left: 3,
                                              ),
                                              decoration: BoxDecoration(
                                                color: preview.chart,
                                                borderRadius:
                                                    BorderRadius.circular(3),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          )
                        : const SizedBox.shrink(),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    l10n.themeColorPalettesLabel,
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: presetNames.map((name) {
                      final p = _presetByName(name)!;
                      final active =
                          editingPalette.accent.toARGB32() ==
                              p.accent.toARGB32() &&
                          editingPalette.background.toARGB32() ==
                              p.background.toARGB32() &&
                          editingPalette.card.toARGB32() == p.card.toARGB32();
                      return InkWell(
                        onTap: () => widget.controller.applyPreset(
                          name,
                          tabIndex: targetTab,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: active
                                  ? p.accent
                                  : Theme.of(context).colorScheme.outline
                                        .withValues(alpha: 0.4),
                              width: active ? 2 : 1,
                            ),
                            color: active
                                ? p.accent.withValues(alpha: 0.08)
                                : null,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (final c in [
                                p.accent,
                                p.chart,
                                p.background,
                                p.card,
                              ])
                                Container(
                                  width: 11,
                                  height: 11,
                                  margin: const EdgeInsets.only(right: 3),
                                  decoration: BoxDecoration(
                                    color: c,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.black26,
                                      width: 0.6,
                                    ),
                                  ),
                                ),
                              const SizedBox(width: 4),
                              Text(
                                _localizedPresetName(l10n, name),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 320),
                    curve: Curves.easeOutCubic,
                    child: _advancedExpanded
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 10),
                              OutlinedButton.icon(
                                onPressed: _savePreset,
                                icon: const Icon(Icons.bookmark_add_outlined),
                                label: Text(l10n.themeSaveCurrentPalettePreset),
                              ),
                              const SizedBox(height: 18),
                              Text(
                                applyGlobally
                                    ? l10n.themeCustomColorPickerAllTabs
                                    : l10n.themeCustomColorPickerTab(tabName),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10n.themeColorPickerHelp,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              const SizedBox(height: 10),
                              _colorOption(
                                'Accent',
                                l10n.themeAccentColorRole,
                                l10n.themeAccentColorDescription,
                                palette.accent,
                              ),
                              _colorOption(
                                'Background',
                                l10n.themeBackgroundColorRole,
                                l10n.themeBackgroundColorDescription,
                                palette.background,
                              ),
                              _colorOption(
                                'Card',
                                l10n.themeCardColorRole,
                                l10n.themeCardColorDescription,
                                palette.card,
                              ),
                              _colorOption(
                                'Chart',
                                l10n.themeChartColorRole,
                                l10n.themeChartColorDescription,
                                palette.chart,
                              ),
                              if (!applyGlobally &&
                                  widget.controller.tabOverrides.containsKey(
                                    _editingTabIndex,
                                  ))
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: TextButton.icon(
                                    onPressed: () => widget.controller.resetTab(
                                      _editingTabIndex,
                                    ),
                                    icon: const Icon(Icons.restart_alt),
                                    label: Text(
                                      l10n.themeResetTabToGlobalPalette(
                                        tabName,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
        );

        if (!liquidGlass) return sheetContent;
        return LiquidGlassSurface(
          isModal: true,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          tintColor: preview.card,
          accentColor: preview.accent,
          child: sheetContent,
        );
      },
    );
  }
}

/// Propagates whether optional **Liquid Glass / Translucent** mode is enabled
/// across dashboard surfaces and cards without altering layout constructors.
class LiquidGlassScope extends InheritedWidget {
  final bool enabled;

  const LiquidGlassScope({
    super.key,
    required this.enabled,
    required super.child,
  });

  static bool of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<LiquidGlassScope>();
    return scope?.enabled ?? false;
  }

  @override
  bool updateShouldNotify(LiquidGlassScope oldWidget) =>
      enabled != oldWidget.enabled;
}

/// Chains a Gaussian backdrop blur with an optical saturation boost using
/// [ImageFilter.compose] so colors behind frosted glass glow vibrantly instead
/// of turning muddy or gray.
ImageFilter buildLiquidGlassFilter({
  double sigma = 18.0,
  double saturation = 1.5,
}) {
  final s = saturation;
  final invS = 1.0 - s;
  const r = 0.2126;
  const g = 0.7152;
  const b = 0.0722;
  final matrix = <double>[
    r * invS + s, g * invS,     b * invS,     0, 0,
    r * invS,     g * invS + s, b * invS,     0, 0,
    r * invS,     g * invS,     b * invS + s, 0, 0,
    0,            0,            0,            1, 0,
  ];
  return ImageFilter.compose(
    outer: ColorFilter.matrix(matrix),
    inner: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
  );
}

/// High-legibility translucent / frosted glass container with crisp layered
/// specular rim highlights, optical saturation + blur, soft depth shadows, and
/// automatic fallback only when reduced-motion accessibility disables
/// animations.
///
/// Wraps [child] in a transparent [Material] so nested [ListTile] / [InkWell]
/// ink splashes render without framework assertions.
class LiquidGlassSurface extends StatelessWidget {
  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry? padding;
  final Color? tintColor;
  final Color? accentColor;
  final Color? borderColorOverride;
  final double borderWidth;
  final double blurSigma;
  final double saturation;
  final bool? enabledOverride;
  final bool? enableBlurOverride;
  final double? fillAlphaOverride;
  final bool isModal;
  final List<BoxShadow>? shadows;

  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.padding,
    this.tintColor,
    this.accentColor,
    this.borderColorOverride,
    this.borderWidth = 1.0,
    this.blurSigma = 18.0,
    this.saturation = 1.5,
    this.enabledOverride,
    this.enableBlurOverride,
    this.fillAlphaOverride,
    this.isModal = false,
    this.shadows,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final enabled = enabledOverride ?? LiquidGlassScope.of(context);
    final baseSurface = tintColor ?? theme.colorScheme.surface;
    final accent = accentColor ?? theme.colorScheme.primary;

    if (!enabled) {
      return Container(
        decoration: BoxDecoration(
          color: baseSurface,
          borderRadius: borderRadius,
          border: Border.all(
            color: borderColorOverride ??
                theme.colorScheme.outline.withValues(alpha: 0.35),
            width: borderWidth,
          ),
          boxShadow: shadows,
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: borderRadius,
          clipBehavior: Clip.antiAlias,
          child: padding != null
              ? Padding(padding: padding!, child: child)
              : child,
        ),
      );
    }

    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final useBlur = enableBlurOverride ?? !disableAnimations;

    // Genuinely translucent frosted glass fills (~0.14–0.24 light,
    // ~0.16–0.28 dark) for standard cards and pills when blur is active.
    // Modal sheets/dialogs use a higher-opacity frosted fill (~0.94–0.96 light,
    // ~0.92–0.95 dark) so form labels, inputs, and amounts stay crisp and
    // readable without background text bleeding through.
    final fillAlpha = fillAlphaOverride ??
        (isModal
            ? (isDark ? 0.92 : 0.95)
            : (useBlur ? (isDark ? 0.22 : 0.18) : (isDark ? 0.72 : 0.74)));
    final topLeftAlpha = (fillAlpha + (isModal ? 0.02 : 0.05)).clamp(
      0.0,
      isModal ? (isDark ? 0.95 : 0.97) : 0.96,
    );
    final midAlpha = fillAlpha.clamp(0.0, 0.96);
    final bottomRightAlpha = (fillAlpha + (isModal ? 0.01 : 0.03)).clamp(
      0.0,
      isModal ? (isDark ? 0.94 : 0.96) : 0.96,
    );

    final topLeftColor = Color.lerp(
      baseSurface,
      Colors.white,
      isModal ? (isDark ? 0.06 : 0.18) : (isDark ? 0.12 : 0.22),
    )!.withValues(alpha: topLeftAlpha);
    final midColor = baseSurface.withValues(alpha: midAlpha);
    final bottomRightColor = Color.lerp(
      baseSurface,
      accent,
      isDark ? 0.16 : 0.10,
    )!.withValues(alpha: bottomRightAlpha);

    final outerBorderColor =
        borderColorOverride ??
        Color.fromRGBO(255, 255, 255, isModal ? (isDark ? 0.34 : 0.72) : 0.28);
    final topInnerHighlight = Color.fromRGBO(
      255,
      255,
      255,
      isDark ? 0.45 : 0.65,
    );
    final bottomInnerRim = Color.fromRGBO(
      255,
      255,
      255,
      isDark ? 0.12 : 0.15,
    );

    final innerContent = Material(
      type: MaterialType.transparency,
      borderRadius: borderRadius,
      clipBehavior: Clip.antiAlias,
      child: padding != null ? Padding(padding: padding!, child: child) : child,
    );

    final glassBody = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0.0, 0.5, 1.0],
          colors: [topLeftColor, midColor, bottomRightColor],
        ),
      ),
      child: CustomPaint(
        foregroundPainter: SpecularGlassRimPainter(
          borderRadius: borderRadius,
          strokeWidth: borderWidth,
          outerColor: outerBorderColor,
          topInnerColor: topInnerHighlight,
          bottomInnerColor: bottomInnerRim,
        ),
        child: innerContent,
      ),
    );

    final effectiveShadows = shadows ??
        [
          BoxShadow(
            color: (isDark ? Colors.black : accent)
                .withValues(alpha: isDark ? 0.34 : 0.14),
            blurRadius: 24,
            spreadRadius: -4,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.06),
            blurRadius: 8,
            spreadRadius: -2,
            offset: const Offset(0, 3),
          ),
        ];

    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: effectiveShadows,
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: useBlur
            ? BackdropFilter(
                filter: buildLiquidGlassFilter(
                  sigma: blurSigma,
                  saturation: saturation,
                ),
                child: glassBody,
              )
            : glassBody,
      ),
    );
  }
}

/// Frosted translucent pill wrapper for action chips, sub-tab chips, and
/// compact capsule buttons when Liquid Glass mode is enabled.
///
/// Renders [child] directly when Liquid Glass is disabled so standard themes
/// remain completely unchanged.
class LiquidGlassPillSurface extends StatelessWidget {
  final Widget child;
  final bool selected;
  final Color? tintColor;
  final Color? accentColor;
  final BorderRadius borderRadius;
  final bool? enabledOverride;

  const LiquidGlassPillSurface({
    super.key,
    required this.child,
    this.selected = false,
    this.tintColor,
    this.accentColor,
    this.borderRadius = const BorderRadius.all(Radius.circular(999)),
    this.enabledOverride,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = enabledOverride ?? LiquidGlassScope.of(context);
    if (!enabled) return child;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = accentColor ?? theme.colorScheme.primary;

    return LiquidGlassSurface(
      enabledOverride: true,
      borderRadius: borderRadius,
      blurSigma: 16,
      tintColor: selected ? accent : (tintColor ?? theme.colorScheme.surface),
      accentColor: accent,
      borderColorOverride: selected
          ? (isDark
                ? Colors.white.withValues(alpha: 0.50)
                : accent.withValues(alpha: 0.65))
          : null,
      fillAlphaOverride: selected ? (isDark ? 0.44 : 0.22) : null,
      shadows: selected
          ? [
              BoxShadow(
                color: accent.withValues(alpha: isDark ? 0.36 : 0.20),
                blurRadius: 14,
                spreadRadius: -2,
                offset: const Offset(0, 6),
              ),
            ]
          : [
              BoxShadow(
                color: accent.withValues(alpha: isDark ? 0.16 : 0.08),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
      child: child,
    );
  }
}

/// Paints layered Apple-style specular glass bevel highlights:
/// - Outer hairline border (`rgba(255,255,255,0.28)` by default)
/// - Top inner highlight (`rgba(255,255,255,0.65)` by default)
/// - Bottom inner rim (`rgba(255,255,255,0.15)` by default)
class SpecularGlassRimPainter extends CustomPainter {
  final BorderRadius borderRadius;
  final double strokeWidth;
  final Color outerColor;
  final Color topInnerColor;
  final Color bottomInnerColor;

  const SpecularGlassRimPainter({
    required this.borderRadius,
    this.strokeWidth = 1.0,
    this.outerColor = const Color.fromRGBO(255, 255, 255, 0.28),
    this.topInnerColor = const Color.fromRGBO(255, 255, 255, 0.65),
    this.bottomInnerColor = const Color.fromRGBO(255, 255, 255, 0.15),
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;

    // 1. Outer hairline border
    final outerRRect = borderRadius.toRRect(rect).deflate(strokeWidth / 2);
    final outerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = outerColor;
    canvas.drawRRect(outerRRect, outerPaint);

    // 2. Layered inner specular bevel (top highlight fading into bottom rim)
    final innerInset = strokeWidth + 0.5;
    if (rect.width <= innerInset * 2 || rect.height <= innerInset * 2) return;
    final innerRRect = borderRadius.toRRect(rect).deflate(innerInset);
    final bevelPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: const [0.0, 0.32, 0.68, 1.0],
        colors: [
          topInnerColor,
          topInnerColor.withValues(alpha: topInnerColor.a * 0.18),
          bottomInnerColor.withValues(alpha: bottomInnerColor.a * 0.18),
          bottomInnerColor,
        ],
      ).createShader(rect);
    canvas.drawRRect(innerRRect, bevelPaint);
  }

  @override
  bool shouldRepaint(covariant SpecularGlassRimPainter oldDelegate) =>
      oldDelegate.borderRadius != borderRadius ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.outerColor != outerColor ||
      oldDelegate.topInnerColor != topInnerColor ||
      oldDelegate.bottomInnerColor != bottomInnerColor;
}

/// Rich ambient mesh/gradient backdrop placed behind scrollable content when
/// **Liquid Glass / Translucent** mode is active so [BackdropFilter] visibly
/// refracts and saturates layered emerald, teal, and soft warm color depth
/// behind every frosted card, dialog, and pill.
///
/// Renders [child] directly when Liquid Glass is disabled.
class LiquidGlassBackdrop extends StatelessWidget {
  final Widget child;
  final ThemePalette palette;
  final bool? enabledOverride;

  const LiquidGlassBackdrop({
    super.key,
    required this.child,
    required this.palette,
    this.enabledOverride,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = enabledOverride ?? LiquidGlassScope.of(context);
    if (!enabled) return child;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseBg = palette.background;
    final accentHsl = HSLColor.fromColor(palette.accent);
    final chartHsl = HSLColor.fromColor(palette.chart);

    // Derive cohesive ambient orbs directly from the active palette so every
    // theme (Emerald Green, Coral Dark Glass, Rose Latte, Ocean Teal, Midnight,
    // Soft Warm Glass, and custom presets) refracts harmoniously without muddy
    // emerald/peach color clashes.
    final primaryGlow = accentHsl
        .withSaturation(accentHsl.saturation.clamp(0.28, 0.72))
        .withLightness(isDark ? 0.38 : 0.58)
        .toColor();
    final secondaryGlow = chartHsl
        .withSaturation(chartHsl.saturation.clamp(0.26, 0.70))
        .withLightness(isDark ? 0.40 : 0.62)
        .toColor();
    final analogousGlow = HSLColor.fromAHSL(
      1.0,
      (accentHsl.hue + 28.0) % 360.0,
      accentHsl.saturation.clamp(0.24, 0.64),
      isDark ? 0.36 : 0.72,
    ).toColor();
    final complementGlow = HSLColor.fromAHSL(
      1.0,
      (chartHsl.hue + 332.0) % 360.0,
      chartHsl.saturation.clamp(0.22, 0.58),
      isDark ? 0.30 : 0.80,
    ).toColor();
    final softTintGlow = Color.lerp(
      baseBg,
      secondaryGlow,
      isDark ? 0.32 : 0.26,
    )!;

    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    stops: const [0.0, 0.48, 1.0],
                    colors: [
                      Color.lerp(baseBg, primaryGlow, isDark ? 0.14 : 0.08)!,
                      Color.lerp(baseBg, secondaryGlow, isDark ? 0.16 : 0.10)!,
                      Color.lerp(baseBg, complementGlow, isDark ? 0.14 : 0.14)!,
                    ],
                  ),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Positioned(
                      top: -130,
                      left: -90,
                      child: _AmbientGlowOrb(
                        size: 420,
                        color: primaryGlow.withValues(
                          alpha: isDark ? 0.34 : 0.26,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 60,
                      right: -120,
                      child: _AmbientGlowOrb(
                        size: 400,
                        color: analogousGlow.withValues(
                          alpha: isDark ? 0.28 : 0.26,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 260,
                      left: 110,
                      child: _AmbientGlowOrb(
                        size: 320,
                        color: softTintGlow.withValues(
                          alpha: isDark ? 0.20 : 0.28,
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 100,
                      left: -80,
                      child: _AmbientGlowOrb(
                        size: 380,
                        color: complementGlow.withValues(
                          alpha: isDark ? 0.24 : 0.30,
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: -110,
                      right: -40,
                      child: _AmbientGlowOrb(
                        size: 440,
                        color: secondaryGlow.withValues(
                          alpha: isDark ? 0.30 : 0.24,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _AmbientGlowOrb extends StatelessWidget {
  final double size;
  final Color color;

  const _AmbientGlowOrb({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            color,
            color.withValues(alpha: color.a * 0.45),
            color.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.52, 1.0],
        ),
      ),
    );
  }
}
