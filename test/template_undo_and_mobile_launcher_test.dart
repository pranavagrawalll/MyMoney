import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:mymoney/features/auth/services/auth_service.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/main.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/repositories/account_repository.dart';
import 'package:mymoney/screens/launcher_view_screen.dart';
import 'package:mymoney/screens/overview_screen.dart';
import 'package:mymoney/services/amount_visibility_service.dart';
import 'package:mymoney/services/transaction_template_service.dart';
import 'package:mymoney/services/tutorial_preferences.dart';
import 'package:mymoney/widgets/bottom_nav_bar.dart';
import 'package:mymoney/widgets/saved_templates_bar.dart';
import 'package:mymoney/widgets/undo_delete_toast.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _testPalette = ThemePalette(
  accent: Color(0xFF065F46),
  background: Color(0xFFF3F7F5),
  card: Colors.white,
  chart: Color(0xFF10B981),
);

Widget _wrapScaffold(Widget child) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

Widget _buildOverview({
  Future<void> Function(TransactionTemplate)? onTriggerTemplate,
}) => OverviewScreen(
  palette: _testPalette,
  currency: '₹',
  isLoading: false,
  loadError: null,
  totalBalance: 12000,
  monthlyIncome: 25000,
  monthlyExpense: 5000,
  totalInvestedAmount: 0,
  cashBalance: 2000,
  cardBalance: 4000,
  upiBalance: 6000,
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
  showSavedTemplates: true,
  onTriggerTemplate: onTriggerTemplate ?? (_) async {},
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Template removal Undo snackbar & modal banner lifecycle', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      AmountVisibilityService.instance.resetForTesting();
      TransactionTemplateService.instance.resetForTesting();
    });

    testWidgets(
      'Home Quick add delete shows non-persistent floating UndoDeleteBanner SnackBar that auto-dismisses',
      (tester) async {
        final coffee = await TransactionTemplateService.instance.addTemplate(
          title: 'Coffee',
          amount: 40,
          category: 'Food',
          method: 'UPI',
        );

        await tester.pumpWidget(_wrapScaffold(_buildOverview()));
        await tester.pumpAndSettle();

        final removeBtn = find.descendant(
          of: find.byKey(ValueKey('template_pill_${coffee.id}')),
          matching: find.byIcon(Icons.close_rounded),
        );
        await tester.ensureVisible(removeBtn);
        await tester.tap(removeBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(SnackBar), findsOneWidget);
        expect(find.byType(UndoDeleteBanner), findsOneWidget);
        expect(find.text('Removed "Coffee" template'), findsOneWidget);

        final snack = tester.widget<SnackBar>(find.byType(SnackBar));
        expect(snack.persist, isFalse);
        expect(snack.duration, const Duration(seconds: 4));
        expect(snack.behavior, SnackBarBehavior.floating);
        expect(snack.dismissDirection, DismissDirection.horizontal);

        // Template is removed immediately.
        expect(
          TransactionTemplateService.instance.templates.any(
            (t) => t.id == coffee.id,
          ),
          isFalse,
        );

        // Auto-dismisses cleanly after 4 seconds (never stays stuck).
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        expect(find.byType(UndoDeleteBanner), findsNothing);
        expect(find.byType(SnackBar), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Home Quick add Undo restores template at original index and rapid deletes do not stack',
      (tester) async {
        final first = await TransactionTemplateService.instance.addTemplate(
          title: 'Metro',
          amount: 30,
          category: 'Travel',
          method: 'UPI',
        );
        final second = await TransactionTemplateService.instance.addTemplate(
          title: 'Coffee',
          amount: 50,
          category: 'Food',
          method: 'Cash',
        );
        // addTemplate prepends, so order is [Coffee, Metro].
        expect(
          TransactionTemplateService.instance.templates.map((t) => t.title),
          ['Coffee', 'Metro'],
        );

        await tester.pumpWidget(_wrapScaffold(_buildOverview()));
        await tester.pumpAndSettle();

        // Delete Coffee first.
        final coffeeClose = find.descendant(
          of: find.byKey(ValueKey('template_pill_${second.id}')),
          matching: find.byIcon(Icons.close_rounded),
        );
        await tester.ensureVisible(coffeeClose);
        await tester.tap(coffeeClose);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('Removed "Coffee" template'), findsOneWidget);

        // Delete Metro rapidly before timeout — replaces previous snackbar cleanly.
        final metroClose = find.descendant(
          of: find.byKey(ValueKey('template_pill_${first.id}')),
          matching: find.byIcon(Icons.close_rounded),
        );
        await tester.ensureVisible(metroClose);
        await tester.tap(metroClose);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(find.byType(UndoDeleteBanner), findsOneWidget);
        expect(find.text('Removed "Coffee" template'), findsNothing);
        expect(find.text('Removed "Metro" template'), findsOneWidget);

        // Undo restores Metro and closes the banner immediately.
        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
        expect(
          TransactionTemplateService.instance.templates.map((t) => t.title),
          ['Metro'],
        );
        expect(find.byType(UndoDeleteBanner), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'TemplateManagerSheet UndoDeleteBanner auto-dismisses, supports swipe dismiss, and disposes cleanly',
      (tester) async {
        final coffee = await TransactionTemplateService.instance.addTemplate(
          title: 'Coffee',
          amount: 70,
          category: 'Food',
          method: 'UPI',
        );
        final tea = await TransactionTemplateService.instance.addTemplate(
          title: 'Tea',
          amount: 20,
          category: 'Food',
          method: 'Cash',
        );

        await tester.pumpWidget(
          _wrapScaffold(
            Builder(
              builder: (ctx) => FilledButton(
                onPressed: () => showTemplateManagerSheet(ctx),
                child: const Text('Open'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        // 1) Delete Tea -> shows UndoDeleteBanner -> auto-dismisses after 4s.
        await tester.tap(find.byKey(ValueKey('template_mgr_delete_${tea.id}')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byType(UndoDeleteBanner), findsOneWidget);
        expect(find.text('Removed "Tea" template'), findsOneWidget);

        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        expect(find.byType(UndoDeleteBanner), findsNothing);

        // 2) Delete Coffee -> swipe horizontally to dismiss cleanly.
        await tester.tap(
          find.byKey(ValueKey('template_mgr_delete_${coffee.id}')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byType(UndoDeleteBanner), findsOneWidget);

        await tester.drag(find.byType(UndoDeleteBanner), const Offset(500, 0));
        await tester.pumpAndSettle();
        expect(find.byType(UndoDeleteBanner), findsNothing);

        // 3) Add a new template, delete it, close sheet while banner is active.
        final snack = await TransactionTemplateService.instance.addTemplate(
          title: 'Samosa',
          amount: 15,
          category: 'Food',
          method: 'Cash',
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(ValueKey('template_mgr_delete_${snack.id}')),
        );
        await tester.pump();
        Navigator.of(tester.element(find.byType(TemplateManagerSheet))).pop();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Home Quick add & Launcher template styling and alignment', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      AmountVisibilityService.instance.resetForTesting();
      TransactionTemplateService.instance.resetForTesting();
    });

    testWidgets(
      'Home template pill flows in same Wrap as Quick add chips with matching height and single icon',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final tpl = await TransactionTemplateService.instance.addTemplate(
          title: 'eqhfef',
          amount: 40,
          category: 'Food',
          method: 'UPI',
        );

        await tester.pumpWidget(_wrapScaffold(_buildOverview()));
        await tester.pumpAndSettle();

        final wrap = find.byKey(const ValueKey('quick_add_templates_wrap'));
        final tplPill = find.byKey(ValueKey('template_pill_${tpl.id}'));
        final foodChip = find.byKey(const ValueKey('food_mess'));

        expect(wrap, findsOneWidget);
        expect(find.descendant(of: wrap, matching: tplPill), findsOneWidget);
        expect(find.descendant(of: wrap, matching: foodChip), findsOneWidget);

        // No redundant bolt icon inside the template pill itself.
        expect(
          find.descendant(of: tplPill, matching: find.byIcon(Icons.bolt_rounded)),
          findsNothing,
        );

        // Matching pill height with surrounding Quick add buttons.
        final tplSize = tester.getSize(tplPill);
        final foodSize = tester.getSize(foodChip);
        expect((tplSize.height - foodSize.height).abs(), lessThanOrEqualTo(2.0));
      },
    );

    testWidgets(
      'Launcher templates header spans full card width with balanced Add pill',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final tpl = await TransactionTemplateService.instance.addTemplate(
          title: 'Coffee',
          amount: 40,
          category: 'Food',
          method: 'UPI',
        );

        await tester.pumpWidget(
          _wrapScaffold(
            LauncherViewScreen(
              palette: _testPalette,
              items: const [],
              totalBalance: 5000,
              currency: '₹',
              onExitLauncherView: () {},
              onTriggerTemplate: (_) async {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        final sectionRect = tester.getRect(
          find.byKey(const ValueKey('launcher_templates_section')),
        );
        final customizeRect = tester.getRect(
          find.byKey(const ValueKey('launcher_templates_customize_btn')),
        );
        final titleRect = tester.getRect(find.text('1-Tap Templates'));

        // Title sits on the left side and Customize sits flush near the right edge.
        expect(titleRect.left - sectionRect.left, lessThan(60));
        expect(sectionRect.right - customizeRect.right, lessThan(24));

        // Template pill and Add pill have identical height and no redundant bolt icon.
        final tplPill = find.byKey(ValueKey('launcher_template_pill_${tpl.id}'));
        final addPill = find.byKey(const ValueKey('launcher_templates_add_btn'));
        expect(
          find.descendant(of: tplPill, matching: find.byIcon(Icons.bolt_rounded)),
          findsNothing,
        );
        expect(
          (tester.getSize(tplPill).height - tester.getSize(addPill).height).abs(),
          lessThanOrEqualTo(1.5),
        );
      },
    );
  });

  group('Mobile Launcher hides bottom navigation bar (Android & iOS)', () {
    late Directory testDbDir;
    var dbSeq = 0;

    setUpAll(() async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('home_widget'),
            (_) async => null,
          );
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('home_widget/updates'),
            (_) async => null,
          );
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      testDbDir = await Directory.systemTemp.createTemp(
        'mymoney_mobile_launcher_test_',
      );
      AccountStorageService.setRootDirectoryForTesting(testDbDir.path);
    });

    tearDownAll(() async {
      debugDefaultTargetPlatformOverride = null;
      await AuthService.instance.resetForTesting();
      AccountStorageService.setRootDirectoryForTesting(null);
      await AppDatabase.instance.close();
      AppDatabase.setDatabasePathForTesting(null);
      if (await testDbDir.exists()) {
        await testDbDir.delete(recursive: true);
      }
    });

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await AppDatabase.instance.close();
      AppDatabase.setDatabasePathForTesting(
        '${testDbDir.path}/mymoney_${++dbSeq}.db',
      );
      await AuthService.instance.resetForTesting();
      final regFile = File('${testDbDir.path}/accounts_registry.json');
      if (await regFile.exists()) await regFile.delete();
      final accDir = Directory('${testDbDir.path}/accounts');
      if (await accDir.exists()) await accDir.delete(recursive: true);
      await AuthService.instance.initialize();
      final account = await AuthService.instance.signUp(
        username: 'mobile_launcher',
        password: 'password123',
        email: 'mobile@example.com',
        fullName: 'Mobile Tester',
        occupation: 'Engineer',
      );
      await AuthService.instance.markEmailVerified(accountId: account.id);
      final db = await AppDatabase.instance.database;
      await db.delete('finance_transactions');
      await db.delete('transfers');
      await db.delete('accounts');
      await AccountRepository().addAccount(
        const FinanceAccount(
          id: 'c1',
          name: 'Cash',
          type: 'Cash',
          balance: 5000,
        ),
      );
      await TutorialPreferences.instance.setGlobalEnabled(
        false,
        accountId: account.id,
      );
    });

    tearDown(() async {
      debugDefaultTargetPlatformOverride = null;
      await AppDatabase.instance.close();
    });

    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      testWidgets(
        'hides MyMoneyBottomNavBar in Launcher View on ${platform.name} and restores it on Normal View & other tabs',
        (tester) async {
          debugDefaultTargetPlatformOverride = platform;
          await tester.binding.setSurfaceSize(const Size(390, 844));
          addTearDown(() => tester.binding.setSurfaceSize(null));

          await tester.pumpWidget(const MyMoneyApp());
          for (var i = 0; i < 60; i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 50)),
            );
            await tester.pump(const Duration(milliseconds: 20));
            if (find
                    .byKey(const ValueKey('launcher_view_scroll'))
                    .evaluate()
                    .isNotEmpty &&
                find.text('₹5,000.00').evaluate().isNotEmpty) {
              break;
            }
          }

          if (find
              .byKey(const ValueKey('launcher_view_scroll'))
              .evaluate()
              .isEmpty) {
            final texts = find
                .byType(Text)
                .evaluate()
                .map((e) => (e.widget as Text).data)
                .whereType<String>()
                .take(20)
                .toList();
            debugPrint('DEBUG[$platform] visible texts: $texts');
          }

          // Starts in Launcher View -> bottom nav bar hidden, drawer menu button shown.
          try {
            expect(
              find.byKey(const ValueKey('launcher_view_scroll')),
              findsOneWidget,
            );
            expect(find.byType(MyMoneyBottomNavBar), findsNothing);
            expect(
              find.byKey(const ValueKey('launcher_menu_drawer_button')),
              findsOneWidget,
            );

            // Open Launcher drawer and navigate to Transactions -> bottom nav restored.
            await tester.tap(
              find.byKey(const ValueKey('launcher_menu_drawer_button')),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 350));
            expect(find.byType(Drawer), findsOneWidget);
            await tester.tap(
              find.descendant(
                of: find.byType(Drawer),
                matching: find.text('Transactions'),
              ),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 450));
            expect(find.byType(MyMoneyBottomNavBar), findsOneWidget);

            // Toggle back to Launcher View via top bar -> bottom nav hidden again.
            await tester.tap(
              find.byKey(const ValueKey('topbar_launcher_toggle')),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 450));
            expect(
              find.byKey(const ValueKey('launcher_view_scroll')),
              findsOneWidget,
            );
            expect(find.byType(MyMoneyBottomNavBar), findsNothing);

            // Toggle to Normal View -> bottom nav bar restored cleanly.
            await tester.tap(
              find.byKey(const ValueKey('topbar_launcher_toggle')),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 450));
            expect(find.byType(MyMoneyBottomNavBar), findsOneWidget);
            expect(tester.takeException(), isNull);
          } finally {
            debugDefaultTargetPlatformOverride = null;
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 400)),
            );
            await tester.pump(const Duration(seconds: 12));
          }
        },
      );
    }
  });
}
