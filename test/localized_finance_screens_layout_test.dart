import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/account/widgets/account_screen.dart';
import 'package:mymoney/features/account/widgets/account_actions.dart';
import 'package:mymoney/features/auth/services/auth_service.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/suggestions/models/finance_suggestion_snapshot.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/screens/accounts_manager_sheet.dart';
import 'package:mymoney/screens/budget_screen.dart';
import 'package:mymoney/screens/household_screen.dart';
import 'package:mymoney/screens/smart_calculator_screen.dart';
import 'package:mymoney/screens/suggestions_screen.dart';
import 'package:mymoney/screens/transactions_screen.dart';
import 'package:mymoney/screens/trash_screen.dart';
import 'package:mymoney/screens/tx_detector_settings_screen.dart';
import 'package:mymoney/services/currency_exchange_service.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/screens/widget_settings_screen.dart';
import 'package:mymoney/widgets/dashboard_layouts/dashboard_shared_widgets.dart';
import 'package:mymoney/widgets/investment_price_history_section.dart';
import 'package:mymoney/widgets/dashboard_layouts/portal_glass_layout.dart';
import 'package:mymoney/widgets/video_sidebar.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory testDir;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    testDir = await Directory.systemTemp.createTemp(
      'mymoney_localized_finance_',
    );
    AppDatabase.setDatabasePathForTesting(p.join(testDir.path, 'mymoney.db'));
  });

  tearDownAll(() async {
    await AppDatabase.instance.close();
    AppDatabase.setDatabasePathForTesting(null);
    if (await testDir.exists()) await testDir.delete(recursive: true);
  });

  testWidgets('Hindi and Marathi finance screen controls fit 360px layouts', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});

    final palette = ThemeController.builtInPresets['Emerald Green']!;
    final snapshot = FinanceSuggestionSnapshot(
      monthlyIncome: 50000,
      monthlyExpense: 32000,
      remainingBalance: 40000,
      categorySpending: const {'Food': 12000},
      budget: null,
      activeMandates: const [],
      holdings: const [],
      investmentActivityCount: 0,
    );

    for (final locale in const [Locale('hi'), Locale('mr')]) {
      final isHindi = locale.languageCode == 'hi';
      final l10n = await AppLocalizations.delegate.load(locale);
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: SuggestionsScreen(
            palette: palette,
            snapshot: snapshot,
            currency: '₹',
            onOpenBudget: () {},
            onOpenAutopay: () {},
            onOpenCategory: (_) {},
            onOpenTransactions: () {},
            onOpenTerms: () {},
            loadHistoricalTrends: () async => const [],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(isHindi ? 'ज़्यादा बचाएँ' : 'अधिक बचत करा'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: HouseholdScreen(accentColor: const Color(0xFF064635)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(isHindi ? 'नया समूह' : 'नवीन गट'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) {
              final l10n = AppLocalizations.of(context);
              return Scaffold(
                appBar: AppBar(title: Text(l10n.smartRulesTitle)),
                body: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FilledButton.icon(
                        onPressed: () {},
                        icon: const Icon(Icons.auto_fix_high_rounded),
                        label: Text(l10n.smartRuleAnalyzePastTransactions),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        children: [
                          ChoiceChip(
                            label: Text(l10n.smartRuleContains),
                            selected: true,
                            onSelected: (_) {},
                          ),
                          ChoiceChip(
                            label: Text(l10n.smartRuleStartsWith),
                            selected: false,
                            onSelected: (_) {},
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final dashboardData = DashboardViewData(
        palette: palette,
        currency: '₹',
        totalBalance: 42000,
        monthlyIncome: 50000,
        monthlyExpense: 32000,
        totalInvestedAmount: 5000,
        cashBalance: 10000,
        cardBalance: 20000,
        upiBalance: 12000,
        accounts: const [],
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
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  DashboardHeroBalanceCard(data: dashboardData),
                  DashboardQuickActionsBar(data: dashboardData),
                  DashboardBudgetCard(data: dashboardData),
                  DashboardAccountsSection(data: dashboardData),
                  DashboardStudentToolsSection(data: dashboardData),
                  DashboardStreakPill(data: dashboardData),
                  PortalGlassDashboardLayout(data: dashboardData, wide: false),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(l10n.dashboardBalanceSubtitle), findsWidgets);
      expect(find.text(l10n.dashboardShortcutFoodMess), findsWidgets);
      expect(find.text(l10n.dashboardWeekdayMondayShort), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
    'Hindi and Marathi widget, market chart, and account screens fit 360px',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({});

      final auth = _LayoutAuthService(
        UserAccount(
          id: 'layout_member',
          username: 'layout_member',
          fullName: 'Layout Member',
          dateOfBirth: DateTime(1995, 5, 10),
          occupation: 'Designer',
          email: 'layout@example.com',
          passwordHash: '',
          passwordSalt: '',
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        ),
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        auth.dispose();
      });

      final palette = ThemeController.builtInPresets['Emerald Green']!;
      for (final locale in const [Locale('hi'), Locale('mr')]) {
        final l10n = await AppLocalizations.delegate.load(locale);
        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: WidgetSettingsScreen(
              palette: palette,
              onRefreshNow: () async => null,
            ),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)),
        );
        await tester.pumpAndSettle();
        expect(find.text(l10n.widgetsQuickAccessTitle), findsOneWidget);
        final widgetLayoutError = tester.takeException();
        expect(
          widgetLayoutError,
          isNull,
          reason: 'Widget settings overflowed in ${locale.languageCode}',
        );

        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: InvestmentPriceHistorySection(),
              ),
            ),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 250)),
        );
        await tester.pump();
        expect(find.text(l10n.marketChartsLiveCandlesTitle), findsOneWidget);
        final chartLayoutError = tester.takeException();
        expect(
          chartLayoutError,
          isNull,
          reason: 'Market chart overflowed in ${locale.languageCode}',
        );

        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: AccountScreen(authService: auth, palette: palette),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 80)),
        );
        await tester.pumpAndSettle();
        expect(find.text(l10n.personalProfileUpper), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'Hindi and Marathi trash, budget, and transaction screens fit 360px',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({});
      await tester.runAsync(() => AppDatabase.instance.database);

      final palette = ThemeController.builtInPresets['Emerald Green']!;
      Future<void> pumpUntilVisible(Finder finder) async {
        for (
          var attempt = 0;
          attempt < 20 && finder.evaluate().isEmpty;
          attempt++
        ) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
        }
      }

      for (final locale in const [Locale('hi'), Locale('mr')]) {
        final l10n = await AppLocalizations.delegate.load(locale);
        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: BudgetScreen(),
          ),
        );
        await tester.pump();
        await pumpUntilVisible(find.text(l10n.budgetDescription));
        expect(find.text(l10n.budgetDescription), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: TrashScreen(),
          ),
        );
        await tester.pump();
        await pumpUntilVisible(find.text(l10n.trashNoTransactions));
        expect(find.text(l10n.trashTransactionsTab), findsOneWidget);
        expect(find.text(l10n.trashNoTransactions), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: TransactionsScreen(
                allTransactions: const [],
                palette: palette,
                isLoading: false,
                loadError: null,
                onRetry: () {},
                onImportStatement: () {},
                onTransfer: () {},
                onAddTransaction: () {},
                onEditEmergency: (_) async {},
                onDeleteTransaction: (_) async {},
                onDeleteManyTransactions: (_) async {},
                duplicateTrackerEnabled: false,
              ),
            ),
          ),
        );
        await tester.pump();
        await pumpUntilVisible(find.text(l10n.noTransactionsYet));
        expect(find.text(l10n.noTransactionsYet), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: AccountsManagerSheet()),
          ),
        );
        await tester.pump();
        await pumpUntilVisible(find.text(l10n.accountsManagerEmpty));
        expect(find.text(l10n.cardsAccountsTitle), findsOneWidget);
        expect(find.text(l10n.accountsManagerEmpty), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'Hindi and Marathi calculator, sidebar, and account chooser fit 360px',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({});

      final palette = ThemeController.builtInPresets['Emerald Green']!;
      for (final locale in const [Locale('hi'), Locale('mr')]) {
        final l10n = await AppLocalizations.delegate.load(locale);
        final exchangeService = CurrencyExchangeService(
          client: MockClient((_) async => http.Response('{}', 503)),
        );
        for (var tab = 0; tab < 9; tab++) {
          await tester.pumpWidget(
            MaterialApp(
              locale: locale,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              home: SmartCalculatorScreen(
                initialTabIndex: tab,
                exchangeService: exchangeService,
                enablePhysicalKeyboard: false,
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: 'Calculator tab $tab overflowed in ${locale.languageCode}',
          );
        }

        exchangeService.close();

        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: VideoNavigationSidebar(
                width: 260,
                collapsed: false,
                selectedIndex: 0,
                palette: palette,
                isDark: false,
                items: [
                  VideoSidebarNavItem(
                    icon: Icons.home_rounded,
                    label: l10n.navHome,
                  ),
                ],
                transactions: const [],
                accounts: const [],
                currency: '₹',
                onToggleCollapsed: () {},
                onSelectTab: (_) {},
                onSelectSearchHit: (_) {},
                onOpenGlobalSearch: () {},
                onToggleDarkMode: (_) {},
                onOpenThemeStudio: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(l10n.sidebarBudgetPlanner), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: FilledButton(
                    onPressed: () async {
                      await showAddAnotherAccountChooser(
                        context: context,
                        authService: AuthService.instance,
                      );
                    },
                    child: const Text('Show account chooser'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Show account chooser'));
        await tester.pumpAndSettle();
        expect(find.text(l10n.accountAddTitle), findsOneWidget);
        expect(find.text(l10n.accountAddExistingTitle), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tapAt(const Offset(180, 80));
        await tester.pumpAndSettle();
      }
    },
  );

  testWidgets(
    'Hindi and Marathi theme studio and transaction detector fit 360px',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({});
      await tester.runAsync(() async {
        await AppDatabase.instance.database;
      });

      final palette = ThemeController.builtInPresets['Emerald Green']!;
      for (final locale in const [Locale('hi'), Locale('mr')]) {
        final l10n = await AppLocalizations.delegate.load(locale);
        final controller = ThemeController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ThemeSettingsSheet(
                controller: controller,
                selectedTab: 0,
                tabNames: [l10n.navHome, l10n.sidebarBudgetPlanner],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(l10n.themeAppearanceStudioTitle), findsOneWidget);
        await tester.tap(find.text(l10n.themeAdvancedTitle));
        await tester.pumpAndSettle();
        final scopeFinder = find.text(l10n.themeCustomizeTabScopeLabel);
        await tester.scrollUntilVisible(
          scopeFinder,
          160,
          scrollable: find.byType(Scrollable).first,
        );
        expect(scopeFinder, findsOneWidget);
        expect(tester.takeException(), isNull);

        final translatedPreset = find.text(l10n.themePresetCoralDarkGlass);
        await tester.ensureVisible(translatedPreset);
        await tester.tap(translatedPreset);
        await tester.pumpAndSettle();
        expect(controller.activePreset, 'Coral Dark Glass');

        final accentRole = l10n.themeColorRoleLabel(l10n.themeAccentColorRole);
        await tester.ensureVisible(find.text(accentRole));
        await tester.tap(find.text(accentRole));
        await tester.pumpAndSettle();
        expect(find.text(l10n.themeColorPickerHexLabel), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text(l10n.cancel));
        await tester.pumpAndSettle();

        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: TxDetectorSettingsScreen(
              palette: palette,
              accounts: const [],
              onSaveTransaction: ({
                required String title,
                required String category,
                required String method,
                required double amount,
                required bool isIncome,
                String? accountId,
              }) async {},
            ),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 120)),
        );
        await tester.pumpAndSettle();
        expect(find.text(l10n.txDetectorTitle), findsOneWidget);
        expect(find.text(l10n.txDetectorEnableTitle), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );
}

class _LayoutAuthService extends AuthService {
  _LayoutAuthService(this._account);

  final UserAccount _account;

  @override
  UserAccount? get currentAccount => _account;

  @override
  List<UserAccount> get signedInAccounts => [_account];
}
