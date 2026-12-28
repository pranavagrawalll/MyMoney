import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/dashboard_layouts/dashboard_shared_widgets.dart';
import 'package:mymoney/widgets/dashboard_layouts/portal_glass_layout.dart';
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
  });

  testWidgets('PortalGlassDashboardLayout renders smoothly with Liquid Glass on and off', (
    tester,
  ) async {
    final data = _sampleDashboardData();
    for (final enabled in [false, true]) {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          theme: buildAppTheme(data.palette, Brightness.light),
          home: LiquidGlassScope(
            enabled: enabled,
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: PortalGlassDashboardLayout(data: data, wide: false),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.textContaining('Invested Portfolio'), findsOneWidget);
    }
  });
}
