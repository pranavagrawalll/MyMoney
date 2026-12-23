import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;

import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/screens/investment_screen.dart';
import 'package:mymoney/screens/overview_screen.dart';
import 'package:mymoney/screens/transactions_screen.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/app_global_search.dart';
import 'package:mymoney/widgets/color_picker_dialog.dart';
import 'package:mymoney/widgets/investment_market_watch.dart';
import 'package:mymoney/widgets/theme_switch_button.dart';
import 'package:mymoney/widgets/video_sidebar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory testDir;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    testDir = await Directory.systemTemp.createTemp('mymoney_ui_template_');
    AppDatabase.setDatabasePathForTesting(p.join(testDir.path, 'mymoney.db'));
  });

  tearDownAll(() async {
    await AppDatabase.instance.close();
    AppDatabase.setDatabasePathForTesting(null);
    if (await testDir.exists()) {
      await testDir.delete(recursive: true);
    }
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppDatabase.instance.database;
  });

  group(
    'Requirement 1: Per-Tab Colour Palettes & Interactive HSV Colour Picker',
    () {
      testWidgets(
        'ThemeSettingsSheet assigns independent palettes per tab and custom HSV/Hex colour',
        (tester) async {
          await tester.binding.setSurfaceSize(const Size(900, 820));
          addTearDown(() => tester.binding.setSurfaceSize(null));

          final controller = ThemeController();
          addTearDown(controller.dispose);

          await tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: ThemeSettingsSheet(
                  controller: controller,
                  selectedTab: 0,
                  tabNames: const [
                    'Home',
                    'Transactions',
                    'Analysis',
                    'Investment',
                    'More',
                  ],
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Advanced'));
          await tester.pumpAndSettle();

          // Switch scope to Home tab specifically and apply Rose Latte
          await tester.ensureVisible(find.text('Home'));
          await tester.tap(find.text('Home'));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('Rose Latte'));
          await tester.tap(find.text('Rose Latte'));
          await tester.pumpAndSettle();

          // Switch scope to Transactions tab specifically and apply Ocean Teal
          await tester.ensureVisible(find.text('Transactions'));
          await tester.tap(find.text('Transactions'));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('Ocean Teal'));
          await tester.tap(find.text('Ocean Teal'));
          await tester.pumpAndSettle();

          expect(
            controller.paletteFor(0).accent.toARGB32(),
            ThemeController.builtInPresets['Rose Latte']!.accent.toARGB32(),
          );
          expect(
            controller.paletteFor(1).accent.toARGB32(),
            ThemeController.builtInPresets['Ocean Teal']!.accent.toARGB32(),
          );
          expect(
            controller.paletteFor(0).accent.toARGB32(),
            isNot(controller.paletteFor(1).accent.toARGB32()),
          );

          // Open HSV & Hex colour picker for Transactions Accent Colour
          await tester.ensureVisible(find.text('Accent Colour'));
          await tester.tap(find.text('Accent Colour'));
          await tester.pumpAndSettle();

          expect(find.text('Pick Accent Colour'), findsOneWidget);
          await tester.enterText(find.byType(TextField), '#FF5500');
          await tester.pump();
          await tester.tap(find.text('Apply Colour'));
          await tester.pumpAndSettle();

          expect(controller.paletteFor(1).accent.toARGB32(), 0xFFFF5500);
          expect(
            controller.paletteFor(0).accent.toARGB32(),
            ThemeController.builtInPresets['Rose Latte']!.accent.toARGB32(),
          );
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'showColorPickerDialog renders interactive spectrum & applies swatch cleanly',
        (tester) async {
          Color? picked;
          await tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Builder(
                builder: (context) => Scaffold(
                  body: ElevatedButton(
                    onPressed: () async {
                      picked = await showColorPickerDialog(
                        context: context,
                        componentName: 'Chart',
                        initialColor: const Color(0xFF193B66),
                      );
                    },
                    child: const Text('Pick'),
                  ),
                ),
              ),
            ),
          );

          await tester.tap(find.text('Pick'));
          await tester.pumpAndSettle();

          expect(find.text('Quick Colour Palette'), findsOneWidget);
          await tester.enterText(find.byType(TextField), '#0EA5E9');
          await tester.pump();
          await tester.tap(find.text('Apply Colour'));
          await tester.pumpAndSettle();

          expect(picked?.toARGB32(), 0xFF0EA5E9);
        },
      );
    },
  );

  group('Requirement 2 & 5: Video Sidebar Search Bar, Collapse Rail & Bottom Theme Button', () {
    testWidgets(
      'VideoNavigationSidebar searches app, collapses smoothly, and toggles bottom ThemeSwitchButton',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1280, 820));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        bool dark = false;
        bool collapsed = false;
        int selectedTab = 0;
        GlobalSearchHit? clickedHit;
        bool openedStudio = false;

        final sampleTxs = [
          Transaction(
            id: 'tx_1',
            accountId: 'card_1',
            accountName: 'HDFC Card 1',
            title: 'Swiggy Dinner',
            category: 'Food',
            method: 'Credit Card',
            amount: 540,
            isIncome: false,
            date: DateTime(2026, 12, 18),
          ),
        ];
        const sampleAccounts = [
          FinanceAccount(
            id: 'card_1',
            name: 'HDFC Card 1',
            type: 'Card',
            balance: 15000,
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: StatefulBuilder(
              builder: (context, setLocalState) => Scaffold(
                body: Row(
                  children: [
                    VideoNavigationSidebar(
                      width: 245,
                      collapsed: collapsed,
                      selectedIndex: selectedTab,
                      palette: ThemeController.builtInPresets['Navy']!,
                      isDark: dark,
                      items: const [
                        VideoSidebarNavItem(
                          icon: Icons.home_rounded,
                          label: 'Home',
                        ),
                        VideoSidebarNavItem(
                          icon: Icons.receipt_long_rounded,
                          label: 'Transactions',
                          badgeCount: 1,
                        ),
                        VideoSidebarNavItem(
                          icon: Icons.analytics_rounded,
                          label: 'Analysis',
                        ),
                        VideoSidebarNavItem(
                          icon: Icons.trending_up_rounded,
                          label: 'Investment',
                        ),
                        VideoSidebarNavItem(
                          icon: Icons.grid_view_rounded,
                          label: 'More',
                        ),
                      ],
                      transactions: sampleTxs,
                      accounts: sampleAccounts,
                      currency: '₹',
                      onToggleCollapsed: () =>
                          setLocalState(() => collapsed = !collapsed),
                      onSelectTab: (i) => setLocalState(() => selectedTab = i),
                      onSelectSearchHit: (hit) =>
                          setLocalState(() => clickedHit = hit),
                      onOpenGlobalSearch: () {},
                      onToggleDarkMode: (v) => setLocalState(() => dark = v),
                      onOpenThemeStudio: () =>
                          setLocalState(() => openedStudio = true),
                    ),
                    const Expanded(child: SizedBox.shrink()),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Sidebar search bar searches across transactions & app features
        await tester.enterText(find.byType(TextField), 'Swiggy');
        await tester.pumpAndSettle();
        expect(find.text('Swiggy Dinner'), findsOneWidget);
        await tester.tap(find.text('Swiggy Dinner'));
        await tester.pumpAndSettle();
        expect(clickedHit?.targetTab, 1);
        expect(clickedHit?.queryHint, 'Swiggy Dinner');

        // Animated Theme Switch pinned at the bottom of the sidebar
        expect(find.byType(AnimatedThemeSwitchButton), findsOneWidget);
        await tester.tap(find.byType(AnimatedThemeSwitchButton));
        await tester.pumpAndSettle();
        expect(dark, isTrue);

        // Tab Colour Studio shortcut button next to theme toggle
        await tester.tap(find.byTooltip('Tab Colour Studio & Picker'));
        await tester.pumpAndSettle();
        expect(openedStudio, isTrue);

        // Collapse sidebar into compact 76px icon rail & expand back without error
        await tester.tap(find.byIcon(Icons.chevron_left_rounded));
        await tester.pumpAndSettle();
        expect(collapsed, isTrue);
        await tester.tap(find.byTooltip('Expand sidebar'));
        await tester.pumpAndSettle();
        expect(collapsed, isFalse);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group(
    'Requirement 3 & 4: Search Bars in Transactions, Investment & Market Watch',
    () {
      testWidgets(
        'TransactionsScreen search bar filters live by title, category, card or amount',
        (tester) async {
          await tester.binding.setSurfaceSize(const Size(390, 844));
          addTearDown(() => tester.binding.setSurfaceSize(null));

          final txs = [
            Transaction(
              id: '1',
              accountId: 'c1',
              accountName: 'Card 1',
              title: 'Starbucks Coffee',
              category: 'Food',
              method: 'Credit Card',
              amount: 380,
              isIncome: false,
              date: DateTime(2026, 12, 18),
            ),
            Transaction(
              id: '2',
              accountId: 'u1',
              accountName: 'Primary UPI',
              title: 'Metro Pass',
              category: 'Travel',
              method: 'UPI',
              amount: 1200,
              isIncome: false,
              date: DateTime(2026, 12, 18),
            ),
          ];

          await tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: TransactionsScreen(
                  allTransactions: txs,
                  accounts: const [
                    FinanceAccount(
                      id: 'c1',
                      name: 'Card 1',
                      type: 'Card',
                      balance: 4000,
                    ),
                    FinanceAccount(
                      id: 'u1',
                      name: 'Primary UPI',
                      type: 'UPI',
                      balance: 7000,
                    ),
                  ],
                  palette: ThemeController.builtInPresets['Navy']!,
                  isLoading: false,
                  loadError: null,
                  onRetry: () {},
                  onImportStatement: () {},
                  onTransfer: () {},
                  onAddTransaction: () {},
                  onEditEmergency: (_) async {},
                  onDeleteTransaction: (_) async {},
                  onDeleteManyTransactions: (_) async {},
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          await tester.enterText(find.byType(TextField).first, 'Starbucks');
          await tester.pumpAndSettle();
          expect(find.text('Starbucks Coffee'), findsOneWidget);
          expect(find.text('Metro Pass'), findsNothing);

          // Search by card name or amount
          await tester.enterText(find.byType(TextField).first, 'Primary UPI');
          await tester.pumpAndSettle();
          expect(find.text('Metro Pass'), findsOneWidget);
          expect(find.text('Starbucks Coffee'), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'InvestmentScreen & InvestmentMarketWatch expose working search bars',
        (tester) async {
          await tester.binding.setSurfaceSize(const Size(390, 844));
          addTearDown(() => tester.binding.setSurfaceSize(null));

          await tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(body: InvestmentScreen()),
            ),
          );
          for (var i = 0; i < 20; i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 50)),
            );
            await tester.pump();
            if (find.byType(TextField).evaluate().isNotEmpty) break;
          }

          expect(find.byType(TextField), findsOneWidget);

          await tester.enterText(find.byType(TextField).first, 'RELIANCE');
          await tester.pump();
          expect(
            find.text('Search "RELIANCE" rates & graph in Market Watch'),
            findsOneWidget,
          );

          // Market Watch dedicated search bar
          await tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(body: InvestmentMarketWatch()),
            ),
          );
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 100)),
          );
          await tester.pump();

          await tester.enterText(find.byType(TextField).first, 'Copper');
          await tester.pump();
          expect(find.text('Physical Copper • View Graph'), findsOneWidget);

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 150)),
          );
          await tester.pump(const Duration(seconds: 12));
        },
      );

      testWidgets(
        'OverviewScreen Bento layout renders cleanly on desktop (1280px) and mobile (390px)',
        (tester) async {
          for (final size in const [Size(1280, 820), Size(390, 844)]) {
            await tester.binding.setSurfaceSize(size);
            await tester.pumpWidget(
              MaterialApp(
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  body: OverviewScreen(
                    palette: ThemeController.builtInPresets['Navy']!,
                    currency: '₹',
                    isLoading: false,
                    loadError: null,
                    totalBalance: 25000,
                    monthlyIncome: 50000,
                    monthlyExpense: 18000,
                    totalInvestedAmount: 12000,
                    cashBalance: 5000,
                    cardBalance: 10000,
                    upiBalance: 10000,
                    accounts: const [
                      FinanceAccount(
                        id: 'cash',
                        name: 'Cash',
                        type: 'Cash',
                        balance: 5000,
                      ),
                      FinanceAccount(
                        id: 'card',
                        name: 'Card 1',
                        type: 'Card',
                        balance: 10000,
                      ),
                      FinanceAccount(
                        id: 'upi',
                        name: 'UPI',
                        type: 'UPI',
                        balance: 10000,
                      ),
                    ],
                    homeBudget: null,
                    budgetOverviewLoading: false,
                    recentTransactions: const [],
                    onRetry: () {},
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
                  ),
                ),
              ),
            );
            await tester.pump();
            expect(find.text('TOTAL BALANCE'), findsOneWidget);
            expect(tester.takeException(), isNull);
          }
          await tester.binding.setSurfaceSize(null);
        },
      );
    },
  );
}
