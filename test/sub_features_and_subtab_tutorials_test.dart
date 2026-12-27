import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/page_tutorial.dart';
import 'package:mymoney/screens/analysis_screen.dart';
import 'package:mymoney/screens/lending_screen.dart';
import 'package:mymoney/screens/safekeeping_screen.dart';
import 'package:mymoney/services/permission_onboarding_service.dart';
import 'package:mymoney/services/tutorial_preferences.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/page_tutorial_overlay.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _testPalette = ThemePalette(
  accent: Color(0xFF0F766E),
  background: Color(0xFFF8FAFC),
  card: Color(0xFFFFFFFF),
  chart: Color(0xFF2563EB),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory testDir;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    testDir = await Directory.systemTemp.createTemp('mymoney_subtab_tutorials_');
    AppDatabase.setDatabasePathForTesting('${testDir.path}/mymoney.db');
  });

  tearDownAll(() async {
    if (await testDir.exists()) {
      try {
        await testDir.delete(recursive: true);
      } catch (_) {}
    }
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await TutorialPreferences.instance.load(accountId: 'acc_sub', force: true);
  });

  group('Sub-feature navigation consistency in AnalysisScreen', () {
    testWidgets(
        'Lending & Borrowing and Safekeeping stay embedded like Autopay',
        (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final sectionsSeen = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: AnalysisScreen(
              transactions: const [],
              palette: _testPalette,
              monthlyIncome: 0,
              monthlyExpense: 0,
              overallIncome: 0,
              overallExpense: 0,
              totalInvestedAmount: 0,
              onSectionChanged: sectionsSeen.add,
              onAddEmergency: () {},
              onEditEmergency: (_) async {},
              onDeleteTransaction: (_) async {},
              onDataChanged: () async {},
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Tap Lending & Borrowing chip — must embed inside AnalysisScreen,
      // NOT push a full-screen route with a BackButton/AppBar.
      await tester.tap(find.widgetWithText(ChoiceChip, 'Lending & Borrowing'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(sectionsSeen, contains('Lending'));
      final lendingWidget = tester.widget<LendingScreen>(
        find.byType(LendingScreen),
      );
      expect(lendingWidget.embedded, isTrue);
      expect(find.byType(BackButton), findsNothing);
      // Analysis chips remain visible because we stayed inside the shell.
      expect(
        find.widgetWithText(ChoiceChip, 'Safekeeping'),
        findsOneWidget,
      );

      // Tap Safekeeping chip — must also embed inside AnalysisScreen.
      await tester.tap(find.widgetWithText(ChoiceChip, 'Safekeeping'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(sectionsSeen, contains('Safekeeping'));
      final safekeepingWidget = tester.widget<SafekeepingScreen>(
        find.byType(SafekeepingScreen),
      );
      expect(safekeepingWidget.embedded, isTrue);
      expect(find.byType(BackButton), findsNothing);
      expect(find.widgetWithText(ChoiceChip, 'Autopay'), findsOneWidget);
    });
  });

  group('Sub-tab and sub-feature tutorial coverage', () {
    test('all sub-tabs have dedicated PageTutorial entries with targetIds', () {
      const subTabKeys = [
        PageTutorials.budgetsKey,
        PageTutorials.emergencyKey,
        PageTutorials.refundTrackerKey,
        PageTutorials.autopayKey,
        PageTutorials.lendingKey,
        PageTutorials.safekeepingKey,
        PageTutorials.individualsKey,
        PageTutorials.marketWatchKey,
        PageTutorials.analyticalGraphsKey,
      ];

      for (final key in subTabKeys) {
        final tutorial = PageTutorials.byKey(key);
        expect(tutorial, isNotNull, reason: 'Missing tutorial for $key');
        expect(tutorial!.steps, isNotEmpty);
        for (final step in tutorial.steps) {
          expect(step.title.trim(), isNotEmpty);
          expect(step.description.trim(), isNotEmpty);
          expect(step.targetId, isNotNull);
        }
      }
    });

    test('skipping one sub-tab only disables that sub-tab', () async {
      final prefs = TutorialPreferences.instance;
      await prefs.skipPage(PageTutorials.lendingKey, accountId: 'acc_sub');

      expect(prefs.shouldShowForPage(PageTutorials.lendingKey), isFalse);
      expect(prefs.shouldShowForPage(PageTutorials.safekeepingKey), isTrue);
      expect(prefs.shouldShowForPage(PageTutorials.autopayKey), isTrue);
      expect(prefs.shouldShowForPage(PageTutorials.marketWatchKey), isTrue);

      await prefs.resetAllPages(accountId: 'acc_sub');
      expect(prefs.shouldShowForPage(PageTutorials.lendingKey), isTrue);
    });

    testWidgets(
        'sub-tab tutorial respects permission-first gate and triggers after',
        (tester) async {
      final prefs = TutorialPreferences.instance;
      final perm = PermissionOnboardingService.instance;
      perm.beginPromptFlow();
      addTearDown(() {
        while (perm.isPromptActive) {
          perm.endPromptFlow();
        }
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                const Positioned(
                  left: 16,
                  right: 16,
                  top: 40,
                  height: 48,
                  child: TutorialAnchor(
                    id: 'lending.tabs',
                    child: SizedBox(height: 48),
                  ),
                ),
                PageTutorialOverlay(
                  pageKey: PageTutorials.lendingKey,
                  palette: _testPalette,
                  preferences: prefs,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('tutorial_card_analysis_lending')),
        findsNothing,
      );

      perm.endPromptFlow();
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('tutorial_card_analysis_lending')),
        findsOneWidget,
      );
      expect(
        find.textContaining('Lending & Borrowing Guide • 1 of'),
        findsOneWidget,
      );
    });
  });

  group('Spotlight highlighting on Investment / Market Watch', () {
    testWidgets(
        'Market Watch spotlight highlights live anchors and re-dims on Next',
        (tester) async {
      tester.view.physicalSize = const Size(420, 840);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final prefs = TutorialPreferences.instance;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                Positioned(
                  left: 16,
                  right: 16,
                  top: 40,
                  height: 48,
                  child: TutorialAnchor(
                    id: 'investment.modes',
                    child: Container(
                      key: const ValueKey('inv_modes'),
                      color: Colors.teal,
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  top: 120,
                  height: 60,
                  child: TutorialAnchor(
                    id: 'market.search',
                    child: Container(
                      key: const ValueKey('mkt_search'),
                      color: Colors.indigo,
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  top: 220,
                  height: 160,
                  child: TutorialAnchor(
                    id: 'market.list',
                    child: Container(
                      key: const ValueKey('mkt_list'),
                      color: Colors.amber,
                    ),
                  ),
                ),
                PageTutorialOverlay(
                  pageKey: PageTutorials.marketWatchKey,
                  palette: _testPalette,
                  preferences: prefs,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final modesRect = tester.getRect(find.byKey(const ValueKey('inv_modes')));
      final searchRect =
          tester.getRect(find.byKey(const ValueKey('mkt_search')));

      final step1Painter = tester
          .widget<CustomPaint>(
            find.byKey(const ValueKey('tutorial_backdrop_investment_market_watch')),
          )
          .painter! as SpotlightBackdropPainter;
      expect(step1Painter.spotlight, equals(modesRect.inflate(6)));

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      final step2Painter = tester
          .widget<CustomPaint>(
            find.byKey(const ValueKey('tutorial_backdrop_investment_market_watch')),
          )
          .painter! as SpotlightBackdropPainter;
      expect(step2Painter.spotlight, equals(searchRect.inflate(6)));
      expect(step2Painter.spotlight, isNot(equals(modesRect.inflate(6))));
    });
  });
}
