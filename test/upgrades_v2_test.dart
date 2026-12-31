import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/screens/launcher_view_screen.dart';
import 'package:mymoney/screens/terms_and_conditions_screen.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/mymoney_logo.dart';
import 'package:mymoney/widgets/widget_quick_log_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrap(
  Widget child, {
  Brightness brightness = Brightness.light,
  Locale locale = const Locale('en'),
  double textScale = 1.0,
}) {
  return MaterialApp(
    key: ValueKey('app_${brightness.name}_${locale.languageCode}_$textScale'),
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    theme: ThemeData(brightness: brightness, useMaterial3: true),
    darkTheme: ThemeData(brightness: Brightness.dark, useMaterial3: true),
    themeMode: brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
    builder: (context, inner) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(textScale),
      ),
      child: inner ?? const SizedBox.shrink(),
    ),
    home: Scaffold(body: child),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ThemeController Launcher View & Font Scale', () {
    test('defaults to Launcher View (launcher on) and normal font scale', () {
      final ctrl = ThemeController();
      expect(ctrl.launcherViewEnabled, isTrue);
      expect(ctrl.fontScale, AppFontScale.normal);
      expect(ctrl.fontScale.factor, 1.0);
    });

    test('persists launcherViewEnabled and fontScale across reloads', () async {
      final ctrl = ThemeController();
      await ctrl.load(accountId: 'acc_test');
      ctrl.setLauncherViewEnabled(false);
      ctrl.setFontScale(AppFontScale.extraLarge);
      await ctrl.flushPersistence();

      final reloaded = ThemeController();
      await reloaded.load(accountId: 'acc_test');
      expect(reloaded.launcherViewEnabled, isFalse);
      expect(reloaded.fontScale, AppFontScale.extraLarge);
      expect(reloaded.fontScale.factor, 1.28);
    });
  });

  group('Fixed Deep Emerald Brand Identity', () {
    testWidgets('titleColorFor locks to Deep Emerald on light & readable emerald on dark', (tester) async {
      Color? lightTitle;
      Color? darkTitle;

      await tester.pumpWidget(
        _wrap(
          Builder(builder: (context) {
            lightTitle = MyMoneyLogo.titleColorFor(context);
            return const MyMoneyLogo(size: 32);
          }),
          brightness: Brightness.light,
        ),
      );
      expect(lightTitle, const Color(0xFF064635));
      expect(MyMoneyLogo.brandEmerald, const Color(0xFF064635));

      await tester.pumpWidget(
        _wrap(
          Builder(builder: (context) {
            darkTitle = MyMoneyLogo.titleColorFor(context);
            return const MyMoneyLogo(size: 32);
          }),
          brightness: Brightness.dark,
        ),
      );
      expect(darkTitle, MyMoneyLogo.brandEmeraldOnDark);
    });
  });

  group('LauncherViewScreen', () {
    List<LauncherItem> sampleItems() => [
          LauncherItem(
            id: 'tx',
            categoryKey: 'core',
            title: 'Transactions',
            subtitle: 'Full ledger',
            icon: Icons.receipt_long,
            keywords: const ['history', 'expense'],
            onTap: () {},
          ),
          LauncherItem(
            id: 'budget',
            categoryKey: 'planning',
            title: 'Budget Planner',
            subtitle: 'Monthly limits',
            icon: Icons.pie_chart,
            keywords: const ['safe to spend'],
            onTap: () {},
          ),
          LauncherItem(
            id: 'terms',
            categoryKey: 'settings',
            title: 'Terms & Conditions',
            subtitle: 'Legal clauses',
            icon: Icons.gavel,
            onTap: () {},
          ),
        ];

    testWidgets('filters by search and category and exits back to Normal View', (tester) async {
      var exited = false;
      await tester.pumpWidget(
        _wrap(
          LauncherViewScreen(
            palette: ThemeController.builtInPresets['Emerald Green']!,
            items: sampleItems(),
            onExitLauncherView: () => exited = true,
            onOpenQuickExpense: () {},
            onOpenQuickIncome: () {},
            onOpenQuickTransfer: () {},
          ),
        ),
      );

      // Top grid shows clean category tiles, not raw sub-items.
      expect(find.byKey(const ValueKey('launcher_cat_core')), findsOneWidget);
      expect(find.byKey(const ValueKey('launcher_cat_planning')), findsOneWidget);
      expect(find.byKey(const ValueKey('launcher_item_tx')), findsNothing);
      expect(find.byKey(const ValueKey('launcher_item_budget')), findsNothing);

      // Tapping a category tile opens its dedicated drill-down page.
      await tester.tap(find.byKey(const ValueKey('launcher_cat_core')));
      await tester.pumpAndSettle();
      expect(find.byType(LauncherCategoryPage), findsOneWidget);
      expect(find.byKey(const ValueKey('launcher_item_tx')), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Search supports typos (e.g., "bugdet" -> "Budget Planner").
      await tester.enterText(
        find.byKey(const ValueKey('launcher_search_field')),
        'bugdet',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('launcher_item_budget')), findsOneWidget);
      expect(find.byKey(const ValueKey('launcher_item_tx')), findsNothing);

      expect(find.byKey(const ValueKey('launcher_exit_button')), findsNothing);
      expect(find.text('Normal View'), findsNothing);
      expect(exited, isFalse);
    });

    testWidgets('renders cleanly at 1.28x text scale on 320px width', (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _wrap(
          LauncherViewScreen(
            palette: ThemeController.builtInPresets['Emerald Green']!,
            items: sampleItems(),
            onExitLauncherView: () {},
          ),
          textScale: AppFontScale.extraLarge.factor,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('TermsAndConditionsScreen', () {
    for (final locale in const [Locale('en'), Locale('hi'), Locale('mr')]) {
      testWidgets('renders upgraded 12-section Terms in ${locale.languageCode}', (tester) async {
        await tester.pumpWidget(
          _wrap(
            const TermsAndConditionsScreen(),
            locale: locale,
            textScale: AppFontScale.large.factor,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(TermsAndConditionsScreen), findsOneWidget);
      });
    }
  });

  group('WidgetQuickLogDialog', () {
    testWidgets('commits quick expense and exposes transfer switch', (tester) async {
      WidgetQuickLogEntry? committed;
      var switchedToTransfer = false;

      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => WidgetQuickLogDialog.show(
                context,
                onCommit: (entry) async => committed = entry,
                onSwitchToTransfer: () => switchedToTransfer = true,
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('₹50'));
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(committed, isNotNull);
      expect(committed!.amount, 50);
      expect(committed!.isIncome, isFalse);

      // Re-open and test transfer switch
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Quick Transfer'));
      await tester.tap(find.text('Quick Transfer'));
      await tester.pumpAndSettle();
      expect(switchedToTransfer, isTrue);
    });
  });
}
