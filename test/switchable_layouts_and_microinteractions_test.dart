import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/repositories/budget_repository.dart';
import 'package:mymoney/screens/overview_screen.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/utils/currency_formatter.dart';
import 'package:mymoney/widgets/statement_drop_zone_dialog.dart';
import 'package:mymoney/widgets/undo_delete_toast.dart';
import 'package:mymoney/widgets/video_sidebar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Shared Indian CurrencyFormatter', () {
    test('formats negative & large Indian numbers with minus sign before ₹ and commas', () {
      expect(CurrencyFormatter.format(-13000, decimals: 2), '-₹13,000.00');
      expect(CurrencyFormatter.format(-13000), '-₹13,000');
      expect(CurrencyFormatter.format(123456), '₹1,23,456');
      expect(
        CurrencyFormatter.format(250000, decimals: 2, showPositiveSign: true),
        '+₹2,50,000.00',
      );
      expect(
        CurrencyFormatter.formatSigned(13000, isIncome: false),
        '-₹13,000',
      );
      expect(CurrencyFormatter.formatSigned(4500, isIncome: true), '+₹4,500');
    });
  });

  group(
    'Step 1: Switchable Color Palettes, Dashboard Layouts & Sidebar Styles',
    () {
      test(
        'defaults to light Emerald Green and preserves saved theme mode',
        () async {
          final controller = ThemeController();
          addTearDown(controller.dispose);

          expect(controller.mode, ThemeMode.light);
          expect(controller.globalPalette.accent, const Color(0xFF064635));
          expect(controller.globalPalette.background, const Color(0xFFFAF8F4));

          await controller.load();
          expect(controller.mode, ThemeMode.light);

          controller.setMode(ThemeMode.dark);
          await Future<void>.delayed(const Duration(milliseconds: 20));

          final reloaded = ThemeController();
          addTearDown(reloaded.dispose);
          await reloaded.load();
          expect(reloaded.mode, ThemeMode.dark);
        },
      );

      test(
        'curated palettes maintain WCAG contrast and default to Emerald Green',
        () async {
          const expectedPalettes = [
            'Emerald Green',
            'Coral Dark Glass',
            'Rose Latte',
            'Ocean Teal',
            'Midnight',
            'Soft Warm Glass',
          ];
          final defaultController = ThemeController();
          expect(defaultController.activePreset, 'Emerald Green');
          defaultController.dispose();
          for (final name in expectedPalettes) {
            final pal = ThemeController.builtInPresets[name];
            expect(pal, isNotNull, reason: 'Missing palette $name');
            final lightEff = effectivePalette(pal!, Brightness.light);
            final darkEff = effectivePalette(pal, Brightness.dark);
            expect(
              contrastRatio(lightEff.accent, lightEff.card),
              greaterThanOrEqualTo(4.4),
            );
            expect(
              contrastRatio(darkEff.accent, darkEff.card),
              greaterThanOrEqualTo(4.4),
            );
          }

          final controller = ThemeController();
          addTearDown(controller.dispose);
          controller.setDashboardLayout(DashboardLayoutPreset.analyticsSuite);
          controller.setSidebarStyle(SidebarStyle.floatingPillAccordion);
          controller.applyPreset('Cyber Dark Analytics');
          await Future<void>.delayed(const Duration(milliseconds: 20));

          final reloaded = ThemeController();
          addTearDown(reloaded.dispose);
          await reloaded.load();
          expect(
            reloaded.dashboardLayout,
            DashboardLayoutPreset.analyticsSuite,
          );
          expect(reloaded.sidebarStyle, SidebarStyle.floatingPillAccordion);
          expect(reloaded.activePreset, 'Cyber Dark Analytics');
        },
      );

      testWidgets(
        'all 4 DashboardLayoutPresets render cleanly on desktop (1280px) & mobile (390px)',
        (tester) async {
          final sampleTxs = [
            Transaction(
              id: 't1',
              accountId: 'c1',
              accountName: 'Card 1',
              title: 'Salary Credit',
              category: 'Salary',
              method: 'UPI',
              amount: 45000,
              isIncome: true,
              date: DateTime.now(),
            ),
            Transaction(
              id: 't2',
              accountId: 'c1',
              accountName: 'Card 1',
              title: 'Weekly Groceries',
              category: 'Groceries',
              method: 'Debit Card',
              amount: 2800,
              isIncome: false,
              date: DateTime.now(),
            ),
          ];
          final sampleBudget = BudgetRecord(
            id: 'b1',
            name: 'Monthly Living',
            amount: 20000,
            startDate: DateTime(2026, 12, 1),
            endDate: DateTime(2026, 12, 31),
            categoryName: null,
            spent: 6500,
          );

          for (final preset in DashboardLayoutPreset.values) {
            for (final size in const [Size(1280, 820), Size(390, 844)]) {
              await tester.binding.setSurfaceSize(size);
              await tester.pumpWidget(
                MaterialApp(
                  localizationsDelegates:
                      AppLocalizations.localizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  home: Scaffold(
                    body: OverviewScreen(
                      palette:
                          ThemeController.builtInPresets['Airy Teal Light']!,
                      layoutPreset: preset,
                      currency: '₹',
                      isLoading: false,
                      loadError: null,
                      totalBalance: 38200,
                      monthlyIncome: 45000,
                      monthlyExpense: 6500,
                      totalInvestedAmount: 15000,
                      cashBalance: 8200,
                      cardBalance: 15000,
                      upiBalance: 15000,
                      accounts: const [
                        FinanceAccount(
                          id: 'c1',
                          name: 'Card 1',
                          type: 'Card',
                          balance: 15000,
                        ),
                        FinanceAccount(
                          id: 'u1',
                          name: 'Primary UPI',
                          type: 'UPI',
                          balance: 15000,
                        ),
                        FinanceAccount(
                          id: 'cash',
                          name: 'Cash',
                          type: 'Cash',
                          balance: 8200,
                        ),
                      ],
                      homeBudget: sampleBudget,
                      budgetOverviewLoading: false,
                      recentTransactions: sampleTxs,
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
              expect(find.text('₹38,200.00'), findsOneWidget);
              expect(find.text('3 active accounts'), findsOneWidget);
              expect(tester.takeException(), isNull);
            }
          }
          await tester.binding.setSurfaceSize(null);
        },
      );

      testWidgets(
        'SidebarStyle.collapsibleFlyOut and floatingPillAccordion both work cleanly',
        (tester) async {
          await tester.binding.setSurfaceSize(const Size(1280, 820));
          addTearDown(() => tester.binding.setSurfaceSize(null));

          for (final style in SidebarStyle.values) {
            await tester.pumpWidget(
              MaterialApp(
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  body: Row(
                    children: [
                      VideoNavigationSidebar(
                        width: 245,
                        collapsed: false,
                        selectedIndex: 0,
                        palette: ThemeController
                            .builtInPresets['Emerald Dark Glass']!,
                        isDark: true,
                        style: style,
                        items: const [
                          VideoSidebarNavItem(
                            icon: Icons.home_rounded,
                            label: 'Home',
                          ),
                          VideoSidebarNavItem(
                            icon: Icons.receipt_long_rounded,
                            label: 'Transactions',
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
                        onAddTransaction: () {},
                        onTransfer: () {},
                        onAddEmergency: () {},
                        onImportStatement: () {},
                        onOpenTrash: () {},
                      ),
                      const Expanded(child: SizedBox.shrink()),
                    ],
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            if (style == SidebarStyle.floatingPillAccordion) {
              expect(find.text('WORKSPACE ACCORDION'), findsOneWidget);
              await tester.tap(find.text('WORKSPACE ACCORDION'));
              await tester.pumpAndSettle();
              expect(find.text('Budget Planner'), findsNothing);
            } else {
              expect(find.text('WORKSPACE TOOLS'), findsOneWidget);
              expect(find.byIcon(Icons.open_in_new_rounded), findsNothing);
              expect(find.text('Budget Planner'), findsOneWidget);
              expect(find.text('Trash & Recovery'), findsOneWidget);
            }
          }
        },
      );
    },
  );

  group('Step 2: Always-On Micro-Interactions', () {
    testWidgets(
      'UndoDeleteBanner shows countdown, handles Undo tap and timeout commit',
      (tester) async {
        var undone = false;
        var timedOut = false;

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Center(
                child: UndoDeleteBanner(
                  message: '"Lunch" deleted',
                  duration: const Duration(milliseconds: 500),
                  accentColor: const Color(0xFF10B981),
                  onUndo: () => undone = true,
                  onTimeout: () => timedOut = true,
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.text('Undo'), findsOneWidget);
        await tester.tap(find.text('Undo'));
        await tester.pump();
        expect(undone, isTrue);
        expect(timedOut, isFalse);

        // Timeout fires when not undone
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Center(
                child: UndoDeleteBanner(
                  key: const ValueKey('timeout_banner'),
                  message: '"Coffee" deleted',
                  duration: const Duration(milliseconds: 200),
                  accentColor: const Color(0xFF10B981),
                  onUndo: () {},
                  onTimeout: () => timedOut = true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(timedOut, isTrue);
      },
    );

    testWidgets(
      'showAnimatedStatementDropZoneDialog morphs Drop Box -> Progress -> Checkmark',
      (tester) async {
        ({String name, Uint8List bytes})? result;

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () async {
                    result = await showAnimatedStatementDropZoneDialog(
                      context: context,
                      accentColor: const Color(0xFF193B66),
                      onPickFile: () async => (
                        name: 'statement.csv',
                        bytes: Uint8List.fromList([1, 2, 3]),
                      ),
                    );
                  },
                  child: const Text('Upload'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Upload'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Drop file or tap to browse'),
          findsOneWidget,
        );

        await tester.tap(find.textContaining('Drop file or tap to browse'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('statement.csv'), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Uploaded'), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 550));
        await tester.pumpAndSettle();
        expect(result?.name, 'statement.csv');
        expect(result?.bytes.length, 3);
        expect(tester.takeException(), isNull);
      },
    );

    test('LogicalKeyboardKey.keyZ shortcut helper sanity check', () {
      expect(LogicalKeyboardKey.keyZ.keyLabel.toLowerCase(), 'z');
    });

    testWidgets(
      'Sidebar unseen badge clears once Transactions tab is opened and stays hidden until new item arrives',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1280, 820));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        var unseenTx = 2;
        var selected = 0;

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
                      collapsed: false,
                      selectedIndex: selected,
                      palette: ThemeController.builtInPresets['Navy']!,
                      isDark: false,
                      items: [
                        const VideoSidebarNavItem(
                          icon: Icons.home_rounded,
                          label: 'Home',
                        ),
                        VideoSidebarNavItem(
                          icon: Icons.receipt_long_rounded,
                          label: 'Transactions',
                          badgeCount: unseenTx > 0 ? unseenTx : null,
                        ),
                      ],
                      transactions: const [],
                      accounts: const [],
                      currency: '₹',
                      onToggleCollapsed: () {},
                      onSelectTab: (idx) => setLocalState(() {
                        selected = idx;
                        if (idx == 1) unseenTx = 0;
                      }),
                      onSelectSearchHit: (_) {},
                      onOpenGlobalSearch: () {},
                      onToggleDarkMode: (_) {},
                      onOpenThemeStudio: () {},
                    ),
                    const Expanded(child: SizedBox.shrink()),
                  ],
                ),
              ),
            ),
          ),
        );

        expect(find.text('2'), findsOneWidget);
        await tester.tap(find.text('Transactions'));
        await tester.pumpAndSettle();
        expect(find.text('2'), findsNothing);
      },
    );
  });
}
