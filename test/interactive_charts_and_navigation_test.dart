import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:mymoney/features/auth/services/auth_service.dart';
import 'package:mymoney/features/news/services/finance_news_preferences.dart';
import 'package:mymoney/main.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/repositories/account_repository.dart';
import 'package:mymoney/services/tutorial_preferences.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/bottom_nav_bar.dart';
import 'package:mymoney/widgets/charts/chart_theme_helpers.dart';
import 'package:mymoney/widgets/charts/chart_zoom_controller.dart';
import 'package:mymoney/widgets/charts/interactive_chart_viewport.dart';
import 'package:mymoney/widgets/financial_analysis_charts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ChartZoomController & ChartMath edge cases', () {
    test(
      'handles empty, single-item, flat, and extreme outlier bounds safely',
      () {
        final ctrl = ChartZoomController();

        final empty = ctrl.slice(0);
        expect(empty.isEmpty, isTrue);
        expect(empty.visibleCount, 0);

        final single = ctrl.slice(1);
        expect(single.isSinglePoint, isTrue);
        expect(single.visibleCount, 1);

        ctrl.zoomBy(double.nan, totalCount: 10);
        ctrl.zoomBy(-5, totalCount: 10);
        ctrl.zoomBy(500, totalCount: 10, minVisibleItems: 3);
        final clamped = ctrl.slice(10, minVisibleItems: 3);
        expect(clamped.visibleCount, greaterThanOrEqualTo(3));

        ctrl.reset();
        expect(ctrl.isZoomed, isFalse);

        final emptyBounds = ChartMath.safeBounds(const []);
        expect(emptyBounds.min, 0);
        expect(emptyBounds.max, 100);

        final flatBounds = ChartMath.safeBounds(const [
          500.0,
          500.0,
          double.nan,
        ]);
        expect(flatBounds.max > flatBounds.min, isTrue);

        final outlierBounds = ChartMath.safeBounds(const [
          10.0,
          15.0,
          1000000.0,
        ]);
        expect(outlierBounds.min.isFinite, isTrue);
        expect(outlierBounds.max > 1000000.0, isTrue);

        expect(ChartMath.pickTickIndices(0), isEmpty);
        expect(ChartMath.pickTickIndices(1), [0]);
        expect(
          ChartMath.pickTickIndices(100, maxTicks: 5).length,
          lessThanOrEqualTo(6),
        );
      },
    );

    test('zoomIn, panByFraction, showLastItems, and reset stay in [0, 1]', () {
      final ctrl = ChartZoomController();
      ctrl.zoomIn(focalFraction: 0.75, totalCount: 60, minVisibleItems: 4);
      expect(ctrl.isZoomed, isTrue);
      expect(ctrl.zoomLevel, greaterThan(1.2));

      ctrl.panByFraction(-10.0);
      expect(ctrl.startFraction, closeTo(0.0, 1e-6));

      ctrl.panByFraction(10.0);
      expect(ctrl.endFraction, closeTo(1.0, 1e-6));

      ctrl.showLastItems(15, 60);
      final w = ctrl.slice(60);
      expect(w.endIndex, 59);
      expect(w.visibleCount, 15);

      ctrl.reset();
      expect(ctrl.isZoomed, isFalse);
      expect(ctrl.slice(60).visibleCount, 60);
    });
  });

  group('InteractiveChartViewport interactions', () {
    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      testWidgets('adapts chart height to $platform phone dimensions', (
        WidgetTester tester,
      ) async {
        debugDefaultTargetPlatformOverride = platform;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        tester.view.devicePixelRatio = 1;

        Future<double> plotHeight(Size size) async {
          tester.view.physicalSize = size;
          await tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: size.width,
                    child: InteractiveChartViewport(
                      itemCount: 6,
                      showZoomControls: false,
                      builder: (_, _, _) => const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final plot = find.byWidgetPredicate(
            (widget) =>
                widget is Semantics &&
                widget.properties.label == 'Interactive chart',
          );
          return tester.getSize(plot).height;
        }

        final compactHeight = await plotHeight(const Size(360, 640));
        final tallPhoneHeight = await plotHeight(const Size(430, 932));

        expect(tallPhoneHeight, greaterThan(compactHeight + 10));
      });
    }

    for (final platform in [TargetPlatform.macOS, TargetPlatform.windows]) {
      testWidgets('keeps $platform chart height fixed across sizes', (
        WidgetTester tester,
      ) async {
        debugDefaultTargetPlatformOverride = platform;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        tester.view.devicePixelRatio = 1;

        Future<double> plotHeight(Size size) async {
          tester.view.physicalSize = size;
          await tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: size.width,
                    child: InteractiveChartViewport(
                      itemCount: 6,
                      showZoomControls: false,
                      builder: (_, _, _) => const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final plot = find.byWidgetPredicate(
            (widget) =>
                widget is Semantics &&
                widget.properties.label == 'Interactive chart',
          );
          return tester.getSize(plot).height;
        }

        final compactHeight = await plotHeight(const Size(360, 640));
        final tallViewportHeight = await plotHeight(const Size(430, 932));

        expect(compactHeight, 230);
        expect(tallViewportHeight, 230);
      });
    }

    testWidgets('exposes accessible chart point selection actions', (
      WidgetTester tester,
    ) async {
      final semanticHandle = tester.ensureSemantics();

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: InteractiveChartViewport(
              itemCount: 3,
              title: 'Balance trend',
              subtitle: 'Net worth across three months',
              showZoomControls: false,
              builder: (context, window, selectedIndex) =>
                  const ColoredBox(color: Colors.blueGrey),
            ),
          ),
        ),
      );

      final chartSemantics = find.byKey(
        const Key('interactive-chart-data-semantics'),
      );
      expect(chartSemantics, findsOneWidget);

      var semantics = tester.widget<Semantics>(chartSemantics).properties;
      expect(semantics.label, 'Balance trend chart');
      expect(semantics.value, 'Net worth across three months');
      expect(semantics.customSemanticsActions, hasLength(2));

      final nextAction = semantics.customSemanticsActions!.entries.singleWhere(
        (entry) => entry.key.label == 'Select next data point',
      );
      nextAction.value();
      await tester.pump();

      semantics = tester.widget<Semantics>(chartSemantics).properties;
      expect(semantics.value, 'Data point 1 of 3');
      expect(semantics.liveRegion, isTrue);
      expect(tester.takeException(), isNull);
      semanticHandle.dispose();
    });

    testWidgets('chart zoom controls meet the 48px touch target minimum', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SizedBox(
              width: 300,
              child: InteractiveChartViewport(
                itemCount: 40,
                minVisibleItems: 4,
                title: 'Balance trend',
                builder: (context, window, selectedIndex) =>
                    const ColoredBox(color: Colors.blueGrey),
              ),
            ),
          ),
        ),
      );

      for (final tooltip in ['Zoom out', 'Zoom in']) {
        expect(find.byTooltip(tooltip), findsOneWidget);
        final size = tester.getSize(find.byTooltip(tooltip));
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      }
    });

    testWidgets('supports button zoom (+/-/Reset) and synced controllers', (
      WidgetTester tester,
    ) async {
      final shared = ChartZoomController();
      addTearDown(shared.dispose);
      int? lastVisibleCountA;
      int? lastVisibleCountB;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Column(
              children: [
                InteractiveChartViewport(
                  controller: shared,
                  itemCount: 40,
                  minVisibleItems: 4,
                  height: 180,
                  title: 'Synced Main',
                  builder: (context, window, _) {
                    lastVisibleCountA = window.visibleCount;
                    return const ColoredBox(color: Colors.blueGrey);
                  },
                ),
                InteractiveChartViewport(
                  controller: shared,
                  itemCount: 40,
                  minVisibleItems: 4,
                  height: 90,
                  showZoomControls: false,
                  builder: (context, window, _) {
                    lastVisibleCountB = window.visibleCount;
                    return const ColoredBox(color: Colors.teal);
                  },
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      expect(lastVisibleCountA, 40);
      expect(lastVisibleCountB, 40);
      expect(find.text('1.0x'), findsOneWidget);

      // Zoom in via + button
      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pump();
      expect(shared.isZoomed, isTrue);
      expect(lastVisibleCountA, lessThan(40));
      expect(lastVisibleCountB, lastVisibleCountA);
      expect(find.byIcon(Icons.fit_screen_rounded), findsOneWidget);

      // Reset zoom restores 1.0x and full 40 items across both synced panes
      await tester.tap(find.byIcon(Icons.fit_screen_rounded));
      await tester.pump();
      expect(shared.isZoomed, isFalse);
      expect(lastVisibleCountA, 40);
      expect(lastVisibleCountB, 40);
      expect(find.text('1.0x'), findsOneWidget);
    });

    testWidgets('vertical mouse and trackpad scroll page without chart zoom', (
      WidgetTester tester,
    ) async {
      final pageController = ScrollController();
      final chartController = ChartZoomController();
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      addTearDown(pageController.dispose);
      addTearDown(chartController.dispose);

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ListView(
              controller: pageController,
              children: [
                const SizedBox(height: 180),
                InteractiveChartViewport(
                  controller: chartController,
                  itemCount: 40,
                  height: 180,
                  builder: (context, window, _) =>
                      const ColoredBox(color: Colors.blueGrey),
                ),
                const SizedBox(height: 600),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      final pointer = TestPointer(1, PointerDeviceKind.mouse);
      var center = tester.getCenter(find.byType(InteractiveChartViewport));
      tester.binding.handlePointerEvent(pointer.hover(center));
      tester.binding.handlePointerEvent(pointer.scroll(const Offset(0, 120)));
      await tester.pump();

      expect(pageController.offset, greaterThan(0));
      expect(chartController.isZoomed, isFalse);

      chartController.zoomIn(totalCount: 40, minVisibleItems: 4);
      await tester.pump();
      final zoomLevel = chartController.zoomLevel;
      final pageOffset = pageController.offset;
      center = tester.getCenter(find.byType(InteractiveChartViewport));
      tester.binding.handlePointerEvent(pointer.hover(center));
      tester.binding.handlePointerEvent(pointer.scroll(const Offset(0, 120)));
      await tester.pump();

      expect(pageController.offset, greaterThan(pageOffset));
      expect(chartController.zoomLevel, zoomLevel);

      final trackpadPageOffset = pageController.offset;
      center = tester.getCenter(find.byType(InteractiveChartViewport));
      final trackpad = TestPointer(2, PointerDeviceKind.trackpad);
      tester.binding.handlePointerEvent(trackpad.panZoomStart(center));
      await tester.pump();
      tester.binding.handlePointerEvent(
        trackpad.panZoomUpdate(center, pan: const Offset(0, -120)),
      );
      await tester.pump();
      tester.binding.handlePointerEvent(trackpad.panZoomEnd());
      await tester.pump();

      expect(pageController.offset, greaterThan(trackpadPageOffset));
      expect(chartController.zoomLevel, zoomLevel);
    });
  });

  group('Consolidated 5-section MyMoney shell', () {
    late Directory testDbDir;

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
      testDbDir = await Directory.systemTemp.createTemp('mymoney_nav_test_');
      AccountStorageService.setRootDirectoryForTesting(testDbDir.path);
      AppDatabase.setDatabasePathForTesting('${testDbDir.path}/mymoney.db');
    });

    tearDownAll(() async {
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
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      await AuthService.instance.resetForTesting();
      final regFile = File('${testDbDir.path}/accounts_registry.json');
      if (await regFile.exists()) await regFile.delete();
      final accDir = Directory('${testDbDir.path}/accounts');
      if (await accDir.exists()) await accDir.delete(recursive: true);
      await AuthService.instance.initialize();
      final account = await AuthService.instance.signUp(
        username: 'nav_tester',
        password: 'password123',
        email: 'nav@example.com',
        fullName: 'Nav Tester',
        occupation: 'Engineer',
      );
      await AuthService.instance.markEmailVerified(accountId: account.id);
      final db = await AppDatabase.instance.database;
      await db.delete('finance_transactions');
      await db.delete('transfers');
      await db.delete('accounts');
      final repo = AccountRepository();
      await repo.addAccount(
        const FinanceAccount(
          id: 'c1',
          name: 'Cash',
          type: 'Cash',
          balance: 5000,
        ),
      );
      await repo.addAccount(
        const FinanceAccount(
          id: 'c2',
          name: 'Card',
          type: 'Card',
          balance: 10000,
        ),
      );
      await repo.addAccount(
        const FinanceAccount(id: 'c3', name: 'UPI', type: 'UPI', balance: 3000),
      );
      await TutorialPreferences.instance.setGlobalEnabled(
        false,
        accountId: AuthService.instance.currentAccount?.id,
      );
      debugDefaultTargetPlatformOverride = null;
    });

    tearDown(() async {
      await AppDatabase.instance.close();
    });

    testWidgets(
      'uses 6 top-level sections, exposes Suggestions and Market Watch inside Investment',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1280, 820));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(const MyMoneyApp());
        for (var i = 0; i < 30; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
          if (find.text('Good day! 👋').evaluate().isNotEmpty ||
              find.text('Core & Ledger').evaluate().isNotEmpty) {
            break;
          }
        }
        if (find.text('Core & Ledger').evaluate().isNotEmpty &&
            find
                .byKey(const ValueKey('topbar_launcher_toggle'))
                .evaluate()
                .isNotEmpty) {
          final toggle = find.byKey(const ValueKey('topbar_launcher_toggle'));
          final w = tester.widget(toggle);
          if (w is OutlinedButton) {
            w.onPressed?.call();
          } else if (w is IconButton) {
            w.onPressed?.call();
          }
          for (var i = 0; i < 40; i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 25)),
            );
            await tester.pump(const Duration(milliseconds: 40));
            if (find.text('Food / Mess').evaluate().isNotEmpty) break;
          }
        }

        // Suggestions moved to More to declutter the primary sidebar while keeping Group Splitting accessible.
        expect(find.text('MyMoney'), findsOneWidget);
        expect(find.text('Home'), findsAtLeastNWidgets(1));
        expect(find.text('Transactions'), findsOneWidget);
        expect(find.text('Analysis'), findsOneWidget);
        expect(find.text('Investment'), findsOneWidget);
        expect(find.text('Group Splitting'), findsOneWidget);
        expect(find.text('Suggestions'), findsNothing);
        expect(find.text('More'), findsOneWidget);
        expect(find.text('Market Watch'), findsNothing);

        // Student quick-add actions stay visible; occasional tools are grouped.
        expect(find.text('Food / Mess'), findsOneWidget);
        expect(find.text('Transfer'), findsNothing);

        // Switch to Investment -> reveals Portfolio + Market Watch switcher
        await tester.tap(find.text('Investment'));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 120)),
        );
        await tester.pump();
        expect(find.text('Portfolio'), findsOneWidget);
        expect(find.text('Market Watch'), findsOneWidget);

        // Switch to Transactions -> reveals List / Calendar switcher
        await tester.tap(find.text('Transactions'));
        await tester.pump();
        expect(find.text('List'), findsOneWidget);
        expect(find.text('Calendar'), findsOneWidget);

        // Switch to Analysis -> reveals Analytics / Budgets / Emergency switchers
        await tester.tap(find.text('Analysis'));
        await tester.pump();
        expect(find.text('Analytics'), findsOneWidget);
        expect(find.text('Budgets'), findsOneWidget);
        expect(find.text('Emergency'), findsOneWidget);

        // Add existing app actions through the editable Quick add manager.
        await tester.tap(find.text('Home').first);
        await tester.pump();
        await tester.ensureVisible(find.text('Edit'));
        await tester.tap(find.text('Edit'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('Manage Quick add'), findsOneWidget);
        for (final shortcut in ['Transfer', 'Emergency']) {
          await tester.tap(find.text('Add'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          await tester.tap(find.text(shortcut));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
        }
        expect(find.text('Transfer'), findsWidgets);
        final preferences = await SharedPreferences.getInstance();
        final shortcutsKey = AccountStorageService.instance.scopedPrefKey(
          'home_quick_shortcuts_v1',
        );
        final savedShortcuts = preferences.getString(shortcutsKey)!;
        expect(savedShortcuts, contains('tool_transfer'));
        expect(savedShortcuts, contains('tool_emergency'));
        Navigator.of(tester.element(find.text('Manage Quick add'))).pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('Emergency'), findsOneWidget);
        await tester.tap(find.text('Transfer').first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('Transfer Between Accounts'), findsOneWidget);
        await tester.ensureVisible(find.byIcon(Icons.close).last);
        await tester.tap(find.byIcon(Icons.close).last);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 250)),
        );
        await tester.pump(const Duration(seconds: 12));
      },
    );

    testWidgets(
      'renders cleanly across all 5 tabs on compact mobile layout (< 750 px)',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(const MyMoneyApp());
        for (var i = 0; i < 30; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
          if (find.text('Good day! 👋').evaluate().isNotEmpty ||
              find.text('Core & Ledger').evaluate().isNotEmpty) {
            break;
          }
        }
        if (find.text('Core & Ledger').evaluate().isNotEmpty &&
            find
                .byKey(const ValueKey('topbar_launcher_toggle'))
                .evaluate()
                .isNotEmpty) {
          final toggle = find.byKey(const ValueKey('topbar_launcher_toggle'));
          final w = tester.widget(toggle);
          if (w is OutlinedButton) {
            w.onPressed?.call();
          } else if (w is IconButton) {
            w.onPressed?.call();
          }
          for (var i = 0; i < 40; i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 25)),
            );
            await tester.pump(const Duration(milliseconds: 40));
            if (find.text('Food / Mess').evaluate().isNotEmpty) break;
          }
        }

        expect(find.byType(MyMoneyBottomNavBar), findsOneWidget);
        expect(
          tester
              .widget<MyMoneyBottomNavBar>(find.byType(MyMoneyBottomNavBar))
              .destinations
              .length,
          5,
        );

        for (final tab in [
          'Transactions',
          'Analysis',
          'Investment',
          'More',
          'Home',
        ]) {
          await tester.tap(
            find.descendant(
              of: find.byType(MyMoneyBottomNavBar),
              matching: find.text(tab),
            ),
          );
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 80)),
          );
          await tester.pump();
        }

        // Verify Analysis -> Budgets and Emergency sub-tabs + Transactions -> Calendar on 390px mobile
        await tester.tap(
          find.descendant(
            of: find.byType(MyMoneyBottomNavBar),
            matching: find.text('Analysis'),
          ),
        );
        await tester.pump();
        await tester.tap(find.text('Budgets'));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 80)),
        );
        await tester.pump();
        await tester.tap(find.text('Emergency').first);
        await tester.pump();

        await tester.tap(
          find.descendant(
            of: find.byType(MyMoneyBottomNavBar),
            matching: find.text('Transactions'),
          ),
        );
        await tester.pump();
        await tester.tap(find.text('Calendar'));
        await tester.pump();

        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump(const Duration(seconds: 12));
      },
    );

    testWidgets('keeps More aligned when the optional News tab is toggled', (
      WidgetTester tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final accountId = AuthService.instance.currentAccount!.id;
      final newsPreferences = FinanceNewsPreferences.instance;
      await newsPreferences.load(accountId: accountId);
      expect(newsPreferences.enabled, isFalse);

      await tester.pumpWidget(const MyMoneyApp());
      for (var i = 0; i < 30; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
        if (find.text('Good day! 👋').evaluate().isNotEmpty ||
            find.text('Core & Ledger').evaluate().isNotEmpty) {
          break;
        }
      }
      if (find.text('Core & Ledger').evaluate().isNotEmpty &&
          find
              .byKey(const ValueKey('topbar_launcher_toggle'))
              .evaluate()
              .isNotEmpty) {
        final toggle = find.byKey(const ValueKey('topbar_launcher_toggle'));
        final w = tester.widget(toggle);
        if (w is OutlinedButton) {
          w.onPressed?.call();
        } else if (w is IconButton) {
          w.onPressed?.call();
        }
        for (var i = 0; i < 40; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 25)),
          );
          await tester.pump(const Duration(milliseconds: 40));
          if (find.text('Good day! 👋').evaluate().isNotEmpty) break;
        }
      }

      await tester.tap(
        find.descendant(
          of: find.byType(MyMoneyBottomNavBar),
          matching: find.text('More'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      const moreSubtitle =
          'Organized shortcuts to every MyMoney tool, offer, and setting.';
      expect(find.text(moreSubtitle), findsOneWidget);

      await newsPreferences.setEnabled(true, accountId: accountId);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      var navigationBar = tester.widget<MyMoneyBottomNavBar>(
        find.byType(MyMoneyBottomNavBar),
      );
      expect(navigationBar.selectedIndex, 4);
      expect(
        navigationBar.destinations
            .map((destination) => destination.label)
            .toList(),
        ['Home', 'Transactions', 'Analysis', 'Investment', 'More'],
      );
      expect(find.text(moreSubtitle), findsOneWidget);

      await newsPreferences.setEnabled(false, accountId: accountId);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      navigationBar = tester.widget<MyMoneyBottomNavBar>(
        find.byType(MyMoneyBottomNavBar),
      );
      expect(navigationBar.selectedIndex, 4);
      expect(
        navigationBar.destinations
            .map((destination) => destination.label)
            .toList(),
        ['Home', 'Transactions', 'Analysis', 'Investment', 'More'],
      );
      expect(find.text(moreSubtitle), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
    });

    testWidgets(
      'FinancialAnalysisCharts handles dark mode, empty data, and single data point without error',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final midnightPalette = ThemeController.builtInPresets['Midnight']!;

        // Empty state check in dark mode
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            themeMode: ThemeMode.dark,
            darkTheme: buildAppTheme(midnightPalette, Brightness.dark),
            home: Scaffold(
              body: SingleChildScrollView(
                child: FinancialAnalysisCharts(
                  transactions: const [],
                  accentColor: midnightPalette.accent,
                  cardColor: midnightPalette.card,
                  chartColor: midnightPalette.chart,
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.textContaining('Add transactions'), findsWidgets);

        // Single data point check in dark mode + zoom viewport present
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            themeMode: ThemeMode.dark,
            darkTheme: buildAppTheme(midnightPalette, Brightness.dark),
            home: Scaffold(
              body: SingleChildScrollView(
                child: FinancialAnalysisCharts(
                  transactions: [
                    (
                      date: DateTime(2026, 12, 18),
                      amount: 1500,
                      isIncome: false,
                      category: 'Food',
                      isEmergency: false,
                      isInvestment: false,
                    ),
                  ],
                  accentColor: midnightPalette.accent,
                  cardColor: midnightPalette.card,
                  chartColor: midnightPalette.chart,
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.byType(InteractiveChartViewport), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
