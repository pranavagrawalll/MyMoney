import 'dart:convert';
import 'dart:ui';

import 'package:flutter/foundation.dart' show kIsWeb;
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
  final background = isDark
      ? (palette.background.computeLuminance() > 0.5
            ? const Color(0xFF101A2A)
            : palette.background)
      : (palette.background.computeLuminance() < 0.08
            ? const Color(0xFFF3F6FA)
            : palette.background);
  final card = isDark
      ? (palette.card.computeLuminance() > 0.5
            ? const Color(0xFF1B2A40)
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

ThemeData buildAppTheme(ThemePalette palette, Brightness brightness) {
  final effective = effectivePalette(palette, brightness);
  final textSurfaces = [effective.background, effective.card];
  final onCard = bestOnSurfaces(textSurfaces);
  final onCardMuted = ensureContrastOnSurfaces(
    brightness == Brightness.dark
        ? const Color(0xFFB8C4D6)
        : const Color(0xFF596579),
    textSurfaces,
    minimum: 4.5,
    toward: onCard,
  );
  final onAccent = bestOnColor(effective.accent);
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
        outline: brightness == Brightness.dark
            ? const Color(0xFF3E4E66)
            : const Color(0xFFD5DEE9),
      );

  final baseTextTheme = ThemeData(
    brightness: brightness,
    useMaterial3: true,
  ).textTheme;

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: effective.background,
    cardColor: effective.card,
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
      backgroundColor: effective.background,
      foregroundColor: onCard,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    cardTheme: CardThemeData(
      color: effective.card,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: scheme.outline.withValues(alpha: 0.45)),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outline.withValues(alpha: 0.5),
    ),
    inputDecorationTheme: InputDecorationTheme(
      labelStyle: TextStyle(color: onCardMuted),
      hintStyle: TextStyle(color: onCardMuted),
      prefixStyle: TextStyle(color: onCard),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: scheme.outline),
        borderRadius: BorderRadius.circular(12),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(color: scheme.primary, width: 1.8),
        borderRadius: BorderRadius.circular(12),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: effective.card,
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
      backgroundColor: effective.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: TextStyle(
        color: onCard,
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
      contentTextStyle: TextStyle(color: onCardMuted),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: effective.card,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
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

  Future<void> load({String? accountId}) async {
    mode = ThemeMode.light;
    dashboardLayout = DashboardLayoutPreset.cleanBento;
    sidebarStyle = SidebarStyle.collapsibleFlyOut;
    liquidGlass = false;
    globalPalette = ThemeController.builtInPresets['Emerald Green']!;
    tabOverrides.clear();
    customPresets.clear();
    activePreset = 'Emerald Green';

    final prefs = await SharedPreferences.getInstance();
    final savedMode = prefs.getString(
      _k('mymoney_theme_mode', accountId: accountId),
    );
    if (savedMode != null) {
      mode = ThemeMode.values.firstWhere(
        (e) => e.name == savedMode,
        orElse: () => ThemeMode.light,
      );
    }
    final global = prefs.getString(
      _k('mymoney_global_palette', accountId: accountId),
    );
    if (global != null) {
      globalPalette = ThemePalette.fromMap(
        jsonDecode(global) as Map<String, dynamic>,
      );
    }
    final overrides = prefs.getString(
      _k('mymoney_tab_overrides', accountId: accountId),
    );
    if (overrides != null) {
      final decoded = jsonDecode(overrides) as Map<String, dynamic>;
      for (final entry in decoded.entries) {
        final savedIndex = int.tryParse(entry.key) ?? 0;
        final restoredIndex = _migrateLegacyTabIndex(savedIndex);
        tabOverrides[restoredIndex] = ThemePalette.fromMap(
          entry.value as Map<String, dynamic>,
        );
      }
    }
    final customs = prefs.getString(
      _k('mymoney_custom_presets', accountId: accountId),
    );
    if (customs != null) {
      final decoded = jsonDecode(customs) as Map<String, dynamic>;
      for (final entry in decoded.entries) {
        customPresets[entry.key] = ThemePalette.fromMap(
          entry.value as Map<String, dynamic>,
        );
      }
    }
    activePreset =
        prefs.getString(_k('mymoney_active_preset', accountId: accountId)) ??
        'Emerald Green';
    final savedLayout = prefs.getString(
      _k('mymoney_dashboard_layout', accountId: accountId),
    );
    if (savedLayout != null) {
      dashboardLayout = DashboardLayoutPreset.values.firstWhere(
        (e) => e.name == savedLayout,
        orElse: () => DashboardLayoutPreset.cleanBento,
      );
    }
    final savedSidebar = prefs.getString(
      _k('mymoney_sidebar_style', accountId: accountId),
    );
    if (savedSidebar != null) {
      sidebarStyle = SidebarStyle.values.firstWhere(
        (e) => e.name == savedSidebar,
        orElse: () => SidebarStyle.collapsibleFlyOut,
      );
    }
    liquidGlass =
        prefs.getBool(_k('mymoney_liquid_glass', accountId: accountId)) ?? false;
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_k('mymoney_theme_mode'), mode.name);
    await prefs.setString(_k('mymoney_dashboard_layout'), dashboardLayout.name);
    await prefs.setString(_k('mymoney_sidebar_style'), sidebarStyle.name);
    await prefs.setBool(_k('mymoney_liquid_glass'), liquidGlass);
    await prefs.setString(
      _k('mymoney_global_palette'),
      jsonEncode(globalPalette.toMap()),
    );
    await prefs.setString(
      _k('mymoney_tab_overrides'),
      jsonEncode({
        for (final entry in tabOverrides.entries)
          entry.key.toString(): entry.value.toMap(),
      }),
    );
    await prefs.setString(
      _k('mymoney_custom_presets'),
      jsonEncode({
        for (final entry in customPresets.entries)
          entry.key: entry.value.toMap(),
      }),
    );
    await prefs.setString(_k('mymoney_active_preset'), activePreset);
  }

  void setMode(ThemeMode value) {
    mode = value;
    notifyListeners();
    _persist();
  }

  void setDashboardLayout(DashboardLayoutPreset value) {
    dashboardLayout = value;
    notifyListeners();
    _persist();
  }

  void setSidebarStyle(SidebarStyle value) {
    sidebarStyle = value;
    notifyListeners();
    _persist();
  }

  void setLiquidGlass(bool value) {
    if (liquidGlass == value) return;
    liquidGlass = value;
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

        return SafeArea(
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

/// High-legibility translucent / frosted glass container with crisp hairline
/// borders, soft specular edge highlight, and automatic fallback when backdrop
/// blur is expensive or disabled (e.g., Web or reduced-motion accessibility).
///
/// Wraps [child] in a transparent [Material] so nested [ListTile] / [InkWell]
/// ink splashes render without framework assertions.
class LiquidGlassSurface extends StatelessWidget {
  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry? padding;
  final Color? tintColor;
  final Color? accentColor;
  final double blurSigma;
  final bool? enabledOverride;
  final bool? enableBlurOverride;
  final List<BoxShadow>? shadows;

  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.padding,
    this.tintColor,
    this.accentColor,
    this.blurSigma = 14.0,
    this.enabledOverride,
    this.enableBlurOverride,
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
            color: theme.colorScheme.outline.withValues(alpha: 0.35),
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
    final useBlur = enableBlurOverride ?? (!kIsWeb && !disableAnimations);

    // Higher opacity when falling back without blur to preserve crisp legibility.
    final fillAlpha = useBlur ? (isDark ? 0.68 : 0.78) : (isDark ? 0.88 : 0.92);
    final highlightTop = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : Colors.white.withValues(alpha: 0.55);
    final highlightBottom = isDark
        ? accent.withValues(alpha: 0.08)
        : accent.withValues(alpha: 0.04);
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.18)
        : accent.withValues(alpha: 0.28);

    final inner = Container(
      decoration: BoxDecoration(
        color: baseSurface.withValues(alpha: fillAlpha),
        borderRadius: borderRadius,
        border: Border.all(color: borderColor, width: 1.1),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(highlightTop, baseSurface.withValues(alpha: fillAlpha)),
            Color.alphaBlend(highlightBottom, baseSurface.withValues(alpha: fillAlpha)),
          ],
        ),
        boxShadow: shadows ??
            [
              BoxShadow(
                color: (isDark ? Colors.black : accent)
                    .withValues(alpha: isDark ? 0.26 : 0.08),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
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

    if (!useBlur) {
      return ClipRRect(borderRadius: borderRadius, child: inner);
    }

    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: inner,
      ),
    );
  }
}
