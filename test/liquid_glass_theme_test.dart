import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/bottom_nav_bar.dart';
import 'package:mymoney/widgets/dashboard_layouts/analytics_suite_layout.dart';
import 'package:mymoney/widgets/dashboard_layouts/clean_bento_layout.dart';
import 'package:mymoney/widgets/dashboard_layouts/dashboard_shared_widgets.dart';
import 'package:mymoney/widgets/dashboard_layouts/portal_glass_layout.dart';
import 'package:mymoney/widgets/dashboard_layouts/split_summary_layout.dart';
import 'package:mymoney/widgets/video_sidebar.dart';
import 'package:shared_preferences/shared_preferences.dart';

DashboardViewData _sampleDashboardData() {
  final palette = ThemeController.builtInPresets['Emerald Green']!;
  return DashboardViewData(
    palette: palette,
    currency: 'INR',
    totalBalance: 45200,
    monthlyIncome: 75000,
    monthlyExpense: 29800,
    totalInvestedAmount: 18500,
    cashBalance: 5200,
    cardBalance: 10000,
    upiBalance: 30000,
    accounts: const [
      FinanceAccount(id: '1', name: 'Cash', type: 'Cash', balance: 5200),
      FinanceAccount(id: '2', name: 'UPI', type: 'UPI', balance: 30000),
      FinanceAccount(id: '3', name: 'Card', type: 'Card', balance: 10000),
    ],
    homeBudget: null,
    budgetOverviewLoading: false,
    recentTransactions: const [],
    onAddTransaction: () {},
    onAddEmergency: () {},
    onTransfer: () {},
    onManageAccounts: () {},
    onImportStatement: () {},
    onOpenBudget: () {},
    onOpenRefunds: () {},
    onOpenAutopay: () {},
    onViewAllTransactions: () {},
    onOpenInvestment: () {},
    onOpenLiveMarkets: () {},
    onEditEmergency: (_) async {},
    onDeleteTransaction: (_) async {},
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('ThemeController persists and reloads liquidGlass state', () async {
    final controller = ThemeController();
    await controller.load();
    expect(controller.liquidGlass, isFalse);

    controller.setLiquidGlass(true);
    expect(controller.liquidGlass, isTrue);
    // Wait for async SharedPreferences persistence to complete.
    await Future<void>.delayed(const Duration(milliseconds: 20));

    final reloaded = ThemeController();
    await reloaded.load();
    expect(reloaded.liquidGlass, isTrue);

    // Reloading under a different accountId still preserves the global
    // preference so the user never has to re-toggle after restart/switch.
    final switchedAccount = ThemeController();
    await switchedAccount.load(accountId: 'another_account_id');
    expect(switchedAccount.liquidGlass, isTrue);

    // Explicitly toggling off persists as false.
    switchedAccount.setLiquidGlass(false);
    await switchedAccount.flushPersistence();
    final afterDisable = ThemeController();
    await afterDisable.load();
    expect(afterDisable.liquidGlass, isFalse);
  });

  test('ThemeController prevents stale load() from clobbering liquidGlass and related settings', () async {
    final controller = ThemeController();
    await controller.load(accountId: 'account_a');

    // Fire a concurrent load() then immediately toggle Liquid Glass and theme settings.
    final staleLoad = controller.load(accountId: 'account_a');
    controller.setLiquidGlass(true);
    controller.setMode(ThemeMode.dark);
    controller.setDashboardLayout(DashboardLayoutPreset.portalGlass);
    controller.setSidebarStyle(SidebarStyle.floatingPillAccordion);
    await staleLoad;
    await controller.flushPersistence();

    expect(controller.liquidGlass, isTrue);
    expect(controller.mode, ThemeMode.dark);
    expect(controller.dashboardLayout, DashboardLayoutPreset.portalGlass);
    expect(controller.sidebarStyle, SidebarStyle.floatingPillAccordion);

    // Simulating a full app restart or web reload under the same or new account.
    final reloaded = ThemeController();
    await reloaded.load(accountId: 'account_b');
    expect(reloaded.liquidGlass, isTrue);
    expect(reloaded.mode, ThemeMode.dark);
    expect(reloaded.dashboardLayout, DashboardLayoutPreset.portalGlass);
    expect(reloaded.sidebarStyle, SidebarStyle.floatingPillAccordion);
  });

  testWidgets('DashboardCommitmentsCard action pills render frosted glass surfaces instead of opaque white', (
    tester,
  ) async {
    var lendingTapped = 0;
    var safekeepingTapped = 0;
    final baseData = _sampleDashboardData();
    final data = DashboardViewData(
      palette: baseData.palette,
      currency: baseData.currency,
      totalBalance: baseData.totalBalance,
      monthlyIncome: baseData.monthlyIncome,
      monthlyExpense: baseData.monthlyExpense,
      totalInvestedAmount: baseData.totalInvestedAmount,
      cashBalance: baseData.cashBalance,
      cardBalance: baseData.cardBalance,
      upiBalance: baseData.upiBalance,
      accounts: baseData.accounts,
      homeBudget: baseData.homeBudget,
      budgetOverviewLoading: baseData.budgetOverviewLoading,
      recentTransactions: baseData.recentTransactions,
      onAddTransaction: baseData.onAddTransaction,
      onAddEmergency: baseData.onAddEmergency,
      onTransfer: baseData.onTransfer,
      onManageAccounts: baseData.onManageAccounts,
      onImportStatement: baseData.onImportStatement,
      onOpenBudget: baseData.onOpenBudget,
      onOpenRefunds: baseData.onOpenRefunds,
      onOpenAutopay: baseData.onOpenAutopay,
      onViewAllTransactions: baseData.onViewAllTransactions,
      onOpenInvestment: baseData.onOpenInvestment,
      onOpenLiveMarkets: baseData.onOpenLiveMarkets,
      onOpenLending: () => lendingTapped++,
      onOpenSafekeeping: () => safekeepingTapped++,
      onEditEmergency: baseData.onEditEmergency,
      onDeleteTransaction: baseData.onDeleteTransaction,
    );

    for (final brightness in [Brightness.light, Brightness.dark]) {
      lendingTapped = 0;
      safekeepingTapped = 0;
      final palette = brightness == Brightness.dark
          ? ThemeController.builtInPresets['Emerald Dark Glass']!
          : data.palette;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          theme: buildAppTheme(palette, brightness, liquidGlass: true),
          home: LiquidGlassScope(
            enabled: true,
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: DashboardCommitmentsCard(data: data),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Match Quick add frosted translucent glass pills (no opaque ActionChip).
      expect(find.byType(LiquidGlassPillSurface), findsNWidgets(2));
      expect(find.byType(ActionChip), findsNothing);
      final pills = tester.widgetList<LiquidGlassPillSurface>(
        find.byType(LiquidGlassPillSurface),
      );
      for (final pill in pills) {
        expect(pill.borderRadius, equals(BorderRadius.circular(14)));
      }

      await tester.tap(find.text('Lending & Borrowing'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Safekeeping'));
      await tester.pumpAndSettle();
      expect(lendingTapped, equals(1));
      expect(safekeepingTapped, equals(1));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('VideoNavigationSidebar replaces Live Markets with GST & Bills across locales and collapsed/expanded states', (
    tester,
  ) async {
    final palette = ThemeController.builtInPresets['Emerald Green']!;
    String? lastHint;
    final expectedLabels = <Locale, String>{
      const Locale('en'): 'GST & Bills',
      const Locale('hi'): 'GST और बिल',
      const Locale('mr'): 'GST आणि बिले',
    };

    for (final entry in expectedLabels.entries) {
      lastHint = null;
      // Expanded state
      await tester.pumpWidget(
        MaterialApp(
          locale: entry.key,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          theme: buildAppTheme(palette, Brightness.light, liquidGlass: true),
          home: LiquidGlassScope(
            enabled: true,
            child: Scaffold(
              body: Row(
                children: [
                  VideoNavigationSidebar(
                    width: 260,
                    collapsed: false,
                    selectedIndex: 0,
                    palette: palette,
                    isDark: false,
                    items: const [
                      VideoSidebarNavItem(icon: Icons.home_rounded, label: 'Home'),
                    ],
                    transactions: const [],
                    accounts: const [],
                    currency: 'INR',
                    onToggleCollapsed: () {},
                    onSelectTab: (_) {},
                    onSelectSearchHit: (hit) => lastHint = hit.subSectionHint,
                    onOpenGlobalSearch: () {},
                    onToggleDarkMode: (_) {},
                    onOpenThemeStudio: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(entry.value), findsOneWidget);
      expect(find.text('Live Markets'), findsNothing);
      await tester.ensureVisible(find.text(entry.value));
      await tester.tap(find.text(entry.value));
      await tester.pumpAndSettle();
      expect(lastHint, equals('gst_tools'));
      expect(tester.takeException(), isNull);

      // Collapsed state renders cleanly without overflow
      await tester.pumpWidget(
        MaterialApp(
          locale: entry.key,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          theme: buildAppTheme(palette, Brightness.light, liquidGlass: true),
          home: LiquidGlassScope(
            enabled: true,
            child: Scaffold(
              body: Row(
                children: [
                  VideoNavigationSidebar(
                    width: 260,
                    collapsed: true,
                    selectedIndex: 0,
                    palette: palette,
                    isDark: false,
                    items: const [
                      VideoSidebarNavItem(icon: Icons.home_rounded, label: 'Home'),
                    ],
                    transactions: const [],
                    accounts: const [],
                    currency: 'INR',
                    onToggleCollapsed: () {},
                    onSelectTab: (_) {},
                    onSelectSearchHit: (_) {},
                    onOpenGlobalSearch: () {},
                    onToggleDarkMode: (_) {},
                    onOpenThemeStudio: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('LiquidGlassSurface uses higher opacity for modal sheets than cards', (
    tester,
  ) async {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      final palette = brightness == Brightness.dark
          ? ThemeController.builtInPresets['Emerald Dark Glass']!
          : ThemeController.builtInPresets['Emerald Green']!;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(palette, brightness, liquidGlass: true),
          home: Scaffold(
            body: LiquidGlassSurface(
              enabledOverride: true,
              enableBlurOverride: true,
              isModal: true,
              tintColor: palette.card,
              accentColor: palette.accent,
              child: const SizedBox(width: 300, height: 200),
            ),
          ),
        ),
      );
      expect(find.byType(BackdropFilter), findsOneWidget);

      final decoratedBoxes = tester.widgetList<DecoratedBox>(
        find.descendant(
          of: find.byType(LiquidGlassSurface),
          matching: find.byType(DecoratedBox),
        ),
      );
      final gradientDecoration = decoratedBoxes
          .map((box) => box.decoration)
          .whereType<BoxDecoration>()
          .firstWhere((d) => d.gradient != null);
      final gradient = gradientDecoration.gradient! as LinearGradient;
      final midAlpha = gradient.colors[1].a;
      if (brightness == Brightness.light) {
        expect(midAlpha, inInclusiveRange(0.92, 0.97));
      } else {
        expect(midAlpha, inInclusiveRange(0.90, 0.95));
      }

      // Theme chipTheme is translucent instead of opaque white.
      final theme = buildAppTheme(palette, brightness, liquidGlass: true);
      expect(theme.chipTheme.backgroundColor!.a, lessThan(0.35));
      expect(theme.chipTheme.color!.resolve({})!.a, lessThan(0.35));
      expect(
        theme.chipTheme.color!.resolve({WidgetState.selected})!.a,
        inInclusiveRange(0.18, 0.42),
      );
      expect(theme.chipTheme.surfaceTintColor, equals(Colors.transparent));
      expect(theme.chipTheme.elevation, equals(0));

      // High-legibility modal dialog & bottom sheet fills + clear barriers.
      final modalRange = brightness == Brightness.light
          ? inInclusiveRange(0.92, 0.97)
          : inInclusiveRange(0.90, 0.96);
      expect(theme.dialogTheme.backgroundColor!.a, modalRange);
      expect(theme.bottomSheetTheme.backgroundColor!.a, modalRange);
      expect(
        theme.dialogTheme.barrierColor!.a,
        greaterThanOrEqualTo(brightness == Brightness.light ? 0.40 : 0.58),
      );
      expect(
        theme.bottomSheetTheme.modalBarrierColor!.a,
        greaterThanOrEqualTo(brightness == Brightness.light ? 0.40 : 0.58),
      );

      // Theme scaffoldBackgroundColor is transparent in Liquid Glass mode so
      // the global LiquidGlassBackdrop renders behind all main & pushed routes.
      expect(theme.scaffoldBackgroundColor, equals(Colors.transparent));
      expect(theme.cardTheme.color!.a, lessThan(0.35));
      expect(theme.cardTheme.surfaceTintColor, equals(Colors.transparent));

      final solidTheme = buildAppTheme(palette, brightness, liquidGlass: false);
      expect(solidTheme.scaffoldBackgroundColor.a, equals(1.0));
      expect(solidTheme.cardTheme.color!.a, equals(1.0));

      // Popup / Dropdown menu glass surfaces (~0.90–0.96 high-legibility frosted fill).
      expect(theme.popupMenuTheme.color!.a, inInclusiveRange(0.90, 0.96));
      expect(theme.popupMenuTheme.surfaceTintColor, equals(Colors.transparent));
      expect(
        theme.dropdownMenuTheme.menuStyle!.backgroundColor!.resolve({})!.a,
        inInclusiveRange(0.90, 0.96),
      );
      expect(
        theme.dropdownMenuTheme.menuStyle!.surfaceTintColor!.resolve({}),
        equals(Colors.transparent),
      );
      expect(theme.canvasColor.a, inInclusiveRange(0.90, 0.96));
    }
  });

  testWidgets('LiquidGlass popup menu and dropdown surfaces stay frosted and legible', (
    tester,
  ) async {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      final palette = brightness == Brightness.dark
          ? ThemeController.builtInPresets['Emerald Dark Glass']!
          : ThemeController.builtInPresets['Emerald Green']!;
      final theme = buildAppTheme(palette, brightness, liquidGlass: true);

      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: LiquidGlassScope(
            enabled: true,
            child: Scaffold(
              body: Center(
                child: DropdownButton<String>(
                  value: 'Gold',
                  items: const [
                    DropdownMenuItem(value: 'Gold', child: Text('Gold (IBJA)')),
                    DropdownMenuItem(value: 'Silver', child: Text('Silver')),
                  ],
                  onChanged: (_) {},
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byType(DropdownButton<String>));
      await tester.pumpAndSettle();
      expect(find.text('Silver'), findsOneWidget);
      expect(theme.canvasColor.a, inInclusiveRange(0.90, 0.96));
      expect(tester.takeException(), isNull);
      // Dismiss popup before switching brightness.
      await tester.tap(find.text('Silver').last);
      await tester.pumpAndSettle();
    }
  });

  testWidgets('Unselected sub-tab glass ChoiceChips use translucent fill and clear active state', (
    tester,
  ) async {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      final palette = brightness == Brightness.dark
          ? ThemeController.builtInPresets['Emerald Dark Glass']!
          : ThemeController.builtInPresets['Emerald Green']!;
      final theme = buildAppTheme(palette, brightness, liquidGlass: true);

      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: LiquidGlassScope(
            enabled: true,
            child: Scaffold(
              body: Wrap(
                spacing: 6,
                children: [
                  for (final label in ['Budgets', 'Emergency', 'Safekeeping'])
                    ChoiceChip(
                      label: Text(label),
                      selected: label == 'Safekeeping',
                      onSelected: (_) {},
                    ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final resolvedUnselected = theme.chipTheme.color!.resolve({});
      final resolvedSelected = theme.chipTheme.color!.resolve({
        WidgetState.selected,
      });
      expect(resolvedUnselected!.a, lessThan(0.35));
      expect(resolvedSelected, isNot(equals(resolvedUnselected)));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('ThemeSettingsSheet toggles Liquid Glass mode', (tester) async {
    final controller = ThemeController();
    await controller.load();

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildAppTheme(controller.globalPalette, Brightness.light),
        home: Scaffold(
          body: ThemeSettingsSheet(
            controller: controller,
            selectedTab: 0,
            tabNames: const ['Home', 'Transactions', 'Analysis', 'Investment', 'More'],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final toggle = find.byKey(const ValueKey('theme_liquid_glass_toggle'));
    expect(toggle, findsOneWidget);
    expect(controller.liquidGlass, isFalse);

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(controller.liquidGlass, isTrue);
  });

  testWidgets('LiquidGlassSurface uses BackdropFilter when enabled and falls back cleanly', (
    tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LiquidGlassSurface(
            enabledOverride: true,
            enableBlurOverride: true,
            child: ListTile(
              title: const Text('Blurred Glass Tile'),
              onTap: () => tapped = true,
            ),
          ),
        ),
      ),
    );
    expect(find.byType(BackdropFilter), findsOneWidget);
    await tester.tap(find.text('Blurred Glass Tile'));
    await tester.pumpAndSettle();
    expect(tapped, isTrue);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: LiquidGlassSurface(
            enabledOverride: true,
            enableBlurOverride: false,
            child: ListTile(title: Text('Fallback Glass Tile')),
          ),
        ),
      ),
    );
    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.text('Fallback Glass Tile'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: LiquidGlassSurface(
              enabledOverride: true,
              child: ListTile(title: Text('Reduced Motion Fallback')),
            ),
          ),
        ),
      ),
    );
    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.text('Reduced Motion Fallback'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('LiquidGlassSurface uses translucent fill, specular rim, and blur when enabled', (
    tester,
  ) async {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      final palette = brightness == Brightness.dark
          ? ThemeController.builtInPresets['Emerald Dark Glass']!
          : ThemeController.builtInPresets['Emerald Green']!;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(palette, brightness),
          home: Scaffold(
            body: LiquidGlassSurface(
              enabledOverride: true,
              enableBlurOverride: true,
              tintColor: palette.card,
              accentColor: palette.accent,
              child: const SizedBox(width: 200, height: 100),
            ),
          ),
        ),
      );
      expect(find.byType(BackdropFilter), findsOneWidget);

      final decoratedBoxes = tester.widgetList<DecoratedBox>(
        find.descendant(
          of: find.byType(LiquidGlassSurface),
          matching: find.byType(DecoratedBox),
        ),
      );
      final gradientDecoration = decoratedBoxes
          .map((box) => box.decoration)
          .whereType<BoxDecoration>()
          .firstWhere((d) => d.gradient != null);
      final gradient = gradientDecoration.gradient! as LinearGradient;
      final midAlpha = gradient.colors[1].a;
      if (brightness == Brightness.light) {
        expect(midAlpha, inInclusiveRange(0.14, 0.28));
      } else {
        expect(midAlpha, inInclusiveRange(0.16, 0.30));
      }

      // Layered specular rim foreground painter is attached.
      final customPaints = tester.widgetList<CustomPaint>(
        find.descendant(
          of: find.byType(LiquidGlassSurface),
          matching: find.byType(CustomPaint),
        ),
      );
      expect(
        customPaints.any((cp) => cp.foregroundPainter is SpecularGlassRimPainter),
        isTrue,
      );
    }

    // Disabled mode renders opaque fill without BackdropFilter.
    final lightPalette = ThemeController.builtInPresets['Emerald Green']!;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(lightPalette, Brightness.light),
        home: Scaffold(
          body: LiquidGlassSurface(
            enabledOverride: false,
            tintColor: lightPalette.card,
            accentColor: lightPalette.accent,
            child: const SizedBox(width: 200, height: 100),
          ),
        ),
      ),
    );
    expect(find.byType(BackdropFilter), findsNothing);
    final opaqueContainer = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(LiquidGlassSurface),
            matching: find.byType(Container),
          )
          .first,
    );
    final opaqueDeco = opaqueContainer.decoration! as BoxDecoration;
    expect(opaqueDeco.color!.a, equals(1.0));
  });

  testWidgets('LiquidGlassBackdrop renders ambient glow layers only when enabled', (
    tester,
  ) async {
    final palette = ThemeController.builtInPresets['Emerald Green']!;
    await tester.pumpWidget(
      MaterialApp(
        home: LiquidGlassBackdrop(
          enabledOverride: true,
          palette: palette,
          child: const Text('Foreground Content'),
        ),
      ),
    );
    expect(find.text('Foreground Content'), findsOneWidget);
    expect(find.byType(IgnorePointer), findsWidgets);
    expect(
      find.descendant(
        of: find.byType(LiquidGlassBackdrop),
        matching: find.byType(RepaintBoundary),
      ),
      findsWidgets,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: LiquidGlassBackdrop(
          enabledOverride: false,
          palette: palette,
          child: const Text('Plain Content'),
        ),
      ),
    );
    expect(find.text('Plain Content'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(LiquidGlassBackdrop),
        matching: find.byType(DecoratedBox),
      ),
      findsNothing,
    );
  });

  testWidgets('All four dashboard layouts and bottom nav render cleanly with Liquid Glass', (
    tester,
  ) async {
    final data = _sampleDashboardData();
    final layouts = <String, Widget>{
      'CleanBento': CleanBentoDashboardLayout(data: data, wide: false),
      'PortalGlass': PortalGlassDashboardLayout(data: data, wide: false),
      'AnalyticsSuite': AnalyticsSuiteDashboardLayout(data: data, wide: false),
      'SplitSummary': SplitSummaryDashboardLayout(data: data, wide: false),
    };

    for (final brightness in [Brightness.light, Brightness.dark]) {
      final palette = brightness == Brightness.dark
          ? ThemeController.builtInPresets['Emerald Dark Glass']!
          : data.palette;
      for (final enabled in [false, true]) {
        for (final entry in layouts.entries) {
          await tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: const [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              theme: buildAppTheme(palette, brightness),
              home: LiquidGlassScope(
                enabled: enabled,
                child: Scaffold(
                  body: LiquidGlassBackdrop(
                    palette: palette,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: entry.value,
                    ),
                  ),
                  bottomNavigationBar: MyMoneyBottomNavBar(
                    selectedIndex: 0,
                    palette: palette,
                    onDestinationSelected: (_) {},
                    destinations: const [
                      BottomNavDestinationItem(
                        icon: Icons.home_rounded,
                        label: 'Home',
                      ),
                      BottomNavDestinationItem(
                        icon: Icons.receipt_long_rounded,
                        label: 'Activity',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: '${entry.key} failed ($brightness, glass=$enabled)',
          );
          if (enabled) {
            expect(
              find.byType(BackdropFilter),
              findsWidgets,
              reason: '${entry.key} should render blurred glass surfaces',
            );
          }
        }
      }
    }
  });

  test('All 6 default palettes maintain readable Liquid Glass contrast in light and dark modes', () {
    const presets = [
      'Emerald Green',
      'Coral Dark Glass',
      'Rose Latte',
      'Ocean Teal',
      'Midnight',
      'Soft Warm Glass',
    ];
    for (final name in presets) {
      final palette = ThemeController.builtInPresets[name]!;
      for (final brightness in [Brightness.light, Brightness.dark]) {
        final effective = effectivePalette(palette, brightness);
        final theme = buildAppTheme(palette, brightness, liquidGlass: true);
        final bg = effective.background;
        final card = effective.card;

        expect(
          contrastRatio(theme.colorScheme.onSurface, card),
          greaterThanOrEqualTo(4.5),
          reason: '$name ($brightness) onSurface on card contrast too low',
        );
        expect(
          contrastRatio(theme.colorScheme.onSurfaceVariant, card),
          greaterThanOrEqualTo(4.5),
          reason:
              '$name ($brightness) onSurfaceVariant on card contrast too low',
        );
        expect(
          contrastRatio(theme.colorScheme.onSurfaceVariant, bg),
          greaterThanOrEqualTo(4.5),
          reason: '$name ($brightness) onSurfaceVariant on bg contrast too low',
        );
        expect(
          contrastRatio(theme.colorScheme.primary, card),
          greaterThanOrEqualTo(4.5),
          reason: '$name ($brightness) primary accent on card contrast too low',
        );
        expect(
          contrastRatio(theme.colorScheme.primary, bg),
          greaterThanOrEqualTo(4.5),
          reason: '$name ($brightness) primary accent on bg contrast too low',
        );
        // Modal sheets must stay high-opacity frosted glass so text never bleeds through.
        expect(
          theme.bottomSheetTheme.backgroundColor!.a,
          greaterThanOrEqualTo(0.92),
          reason: '$name ($brightness) modal sheet opacity too low',
        );
      }
    }
  });
}
