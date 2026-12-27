import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mymoney/features/auth/services/otp_delivery_service.dart';
import 'package:mymoney/features/auth/widgets/key_lock_otp_screen.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/page_tutorial.dart';
import 'package:mymoney/screens/more_screen.dart';
import 'package:mymoney/services/permission_onboarding_service.dart';
import 'package:mymoney/services/tutorial_preferences.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/bottom_nav_bar.dart';
import 'package:mymoney/widgets/page_tutorial_overlay.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _testPalette = ThemePalette(
  accent: Color(0xFF0F766E),
  background: Color(0xFFF8FAFC),
  card: Color(0xFFFFFFFF),
  chart: Color(0xFF2563EB),
);

class _FakeOtpGateway implements OtpDeliveryGateway {
  @override
  Future<OtpChallenge> sendCode({
    required OtpChannelMode mode,
    required String destination,
  }) async {
    return OtpChallenge(
      challengeId: 'ch_test_1',
      mode: mode,
      destination: destination,
      expiresAt: DateTime.now().add(const Duration(minutes: 5)),
      nextResendAt: DateTime.now().add(const Duration(seconds: 30)),
      attemptsRemaining: 5,
      providerLabel: 'Test OTP',
    );
  }

  @override
  Future<OtpChallenge> resendCode(OtpChallenge previous) => sendCode(
        mode: previous.mode,
        destination: previous.destination,
      );

  @override
  Future<OtpVerificationResult> verifyCode({
    required OtpChallenge challenge,
    required String enteredCode,
  }) async {
    return const OtpVerificationResult(
      success: true,
      message: 'Verified',
      attemptsRemaining: 4,
    );
  }
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await TutorialPreferences.instance.load(accountId: 'acc_t1', force: true);
  });

  group('TutorialPreferences unit tests', () {
    test('defaults to enabled with no dismissed pages', () {
      final prefs = TutorialPreferences.instance;
      expect(prefs.isGlobalEnabled, isTrue);
      expect(prefs.dismissedPages, isEmpty);
      expect(prefs.shouldShowForPage(PageTutorials.overviewKey), isTrue);
      expect(prefs.shouldShowForPage(PageTutorials.transactionsKey), isTrue);
    });

    test('skipping Page A only disables Page A and leaves Page B enabled',
        () async {
      final prefs = TutorialPreferences.instance;

      await prefs.skipPage(PageTutorials.overviewKey, accountId: 'acc_t1');

      expect(prefs.shouldShowForPage(PageTutorials.overviewKey), isFalse);
      expect(prefs.shouldShowForPage(PageTutorials.transactionsKey), isTrue);
      expect(prefs.shouldShowForPage(PageTutorials.analysisKey), isTrue);
      expect(prefs.dismissedCount, 1);
    });

    test('turning global toggle off disables all; turning back on re-enables all',
        () async {
      final prefs = TutorialPreferences.instance;
      await prefs.skipPage(PageTutorials.overviewKey, accountId: 'acc_t1');

      await prefs.setGlobalEnabled(false, accountId: 'acc_t1');
      expect(prefs.isGlobalEnabled, isFalse);
      expect(prefs.shouldShowForPage(PageTutorials.overviewKey), isFalse);
      expect(prefs.shouldShowForPage(PageTutorials.transactionsKey), isFalse);

      await prefs.setGlobalEnabled(true, accountId: 'acc_t1');
      expect(prefs.isGlobalEnabled, isTrue);
      expect(prefs.dismissedPages, isEmpty);
      expect(prefs.shouldShowForPage(PageTutorials.overviewKey), isTrue);
      expect(prefs.shouldShowForPage(PageTutorials.transactionsKey), isTrue);
    });

    test('profileSettingsForSync and applyProfileSettings round-trip cleanly',
        () async {
      final prefs = TutorialPreferences.instance;
      await prefs.skipPage(PageTutorials.overviewKey, accountId: 'acc_t1');
      await prefs.skipPage(PageTutorials.investmentKey, accountId: 'acc_t1');

      final syncMap = await prefs.profileSettingsForSync('acc_t1');
      expect(syncMap[TutorialPreferences.syncGlobalEnabledKey], isTrue);
      expect(
        syncMap[TutorialPreferences.syncDismissedPagesKey],
        [PageTutorials.investmentKey, PageTutorials.overviewKey],
      );

      // Apply to a separate account
      await prefs.applyProfileSettings(
        {
          TutorialPreferences.syncGlobalEnabledKey: false,
          TutorialPreferences.syncDismissedPagesKey: [PageTutorials.analysisKey],
        },
        accountId: 'acc_t2',
      );
      expect(prefs.isGlobalEnabled, isFalse);
      expect(prefs.dismissedPages, {PageTutorials.analysisKey});
    });
  });

  group('PageTutorials expanded coverage', () {
    test('all pages have rich multi-step tutorials with target anchors', () {
      expect(PageTutorials.overview.steps.length, greaterThanOrEqualTo(5));
      expect(PageTutorials.transactions.steps.length, greaterThanOrEqualTo(5));
      expect(PageTutorials.analysis.steps.length, greaterThanOrEqualTo(6));
      expect(PageTutorials.investment.steps.length, greaterThanOrEqualTo(5));
      expect(PageTutorials.suggestions.steps.length, greaterThanOrEqualTo(4));
      expect(PageTutorials.news.steps.length, greaterThanOrEqualTo(3));
      expect(PageTutorials.more.steps.length, greaterThanOrEqualTo(4));
      expect(PageTutorials.refundTracker.steps.length, greaterThanOrEqualTo(4));

      for (final tutorial in PageTutorials.all) {
        for (final step in tutorial.steps) {
          expect(step.title.trim(), isNotEmpty);
          expect(step.description.trim(), isNotEmpty);
          expect(step.targetId, isNotNull);
        }
      }
    });

    test('Analysis tutorial mentions all key sub-tabs and trackers', () {
      final combined = PageTutorials.analysis.steps
          .map((s) => '${s.title} ${s.description}')
          .join(' ');
      for (final keyword in [
        'Analytics',
        'Budgets',
        'Emergency',
        'Refunds',
        'Autopay',
        'Lending & Borrowing',
        'Safekeeping',
        'Individuals',
      ]) {
        expect(combined, contains(keyword));
      }
    });
  });

  group('PageTutorialOverlay widget tests', () {
    testWidgets('advances steps with Next/Done and Skip only disables that page',
        (tester) async {
      final prefs = TutorialPreferences.instance;
      final overviewCount = PageTutorials.overview.steps.length;
      final txCount = PageTutorials.transactions.steps.length;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                PageTutorialOverlay(
                  pageKey: PageTutorials.overviewKey,
                  palette: _testPalette,
                  preferences: prefs,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Spotlight backdrop is rendered.
      expect(
        find.byKey(const ValueKey('tutorial_backdrop_overview')),
        findsOneWidget,
      );
      expect(
        find.textContaining('Home Guide • 1 of $overviewCount'),
        findsOneWidget,
      );
      expect(find.text('Next'), findsOneWidget);
      expect(find.text('Skip'), findsOneWidget);

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Home Guide • 2 of $overviewCount'),
        findsOneWidget,
      );

      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('tutorial_card_overview')), findsNothing);
      expect(prefs.shouldShowForPage(PageTutorials.overviewKey), isFalse);
      expect(prefs.shouldShowForPage(PageTutorials.transactionsKey), isTrue);

      // Switch to Transactions page — its tutorial must still appear
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                PageTutorialOverlay(
                  pageKey: PageTutorials.transactionsKey,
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
        find.textContaining('Transactions Guide • 1 of $txCount'),
        findsOneWidget,
      );

      // Advance to the last step and tap Done
      for (var i = 1; i < txCount; i++) {
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
      }
      expect(find.text('Done'), findsOneWidget);

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('tutorial_card_transactions')),
        findsNothing,
      );
    });

    testWidgets(
        'positions coachmark card near anchored target widget within viewport',
        (tester) async {
      tester.view.physicalSize = const Size(400, 800);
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
                  left: 20,
                  right: 20,
                  top: 60,
                  height: 52,
                  child: TutorialAnchor(
                    id: 'analysis.sections',
                    child: Container(color: Colors.teal),
                  ),
                ),
                PageTutorialOverlay(
                  pageKey: PageTutorials.analysisKey,
                  palette: _testPalette,
                  preferences: prefs,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final cardRect = tester.getRect(
        find.byKey(const ValueKey('tutorial_card_analysis')),
      );
      // Positioned below the top anchor and strictly inside viewport bounds.
      expect(cardRect.top, greaterThan(100));
      expect(cardRect.top, lessThan(220));
      expect(cardRect.left, greaterThanOrEqualTo(0));
      expect(cardRect.right, lessThanOrEqualTo(400));
      expect(cardRect.bottom, lessThanOrEqualTo(800));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'hides tutorial while permission flow is active and shows after resolution',
        (tester) async {
      final prefs = TutorialPreferences.instance;
      final permService = PermissionOnboardingService.instance;
      permService.beginPromptFlow();
      addTearDown(() {
        while (permService.isPromptActive) {
          permService.endPromptFlow();
        }
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                const Center(child: Text('Home Content')),
                PageTutorialOverlay(
                  pageKey: PageTutorials.overviewKey,
                  palette: _testPalette,
                  preferences: prefs,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // While a permission dialog/flow is active, tutorial must stay hidden.
      expect(find.byKey(const ValueKey('tutorial_card_overview')), findsNothing);
      expect(
        find.byKey(const ValueKey('tutorial_backdrop_overview')),
        findsNothing,
      );

      // Once permission flow resolves, tutorial appears cleanly.
      permService.endPromptFlow();
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('tutorial_card_overview')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('tutorial_backdrop_overview')),
        findsOneWidget,
      );
    });

    testWidgets(
        'spotlight cutout tracks active step anchor and re-dims previous on Next',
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
                  left: 20,
                  right: 20,
                  top: 60,
                  height: 110,
                  child: TutorialAnchor(
                    id: 'overview.balance',
                    child: Container(
                      key: const ValueKey('balance_card'),
                      color: Colors.teal,
                    ),
                  ),
                ),
                Positioned(
                  left: 20,
                  right: 20,
                  top: 220,
                  height: 64,
                  child: TutorialAnchor(
                    id: 'overview.actions',
                    child: Container(
                      key: const ValueKey('actions_bar'),
                      color: Colors.blue,
                    ),
                  ),
                ),
                PageTutorialOverlay(
                  pageKey: PageTutorials.overviewKey,
                  palette: _testPalette,
                  preferences: prefs,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final balanceRect = tester.getRect(find.byKey(const ValueKey('balance_card')));
      final actionsRect = tester.getRect(find.byKey(const ValueKey('actions_bar')));

      final step1Painter = tester
          .widget<CustomPaint>(
            find.byKey(const ValueKey('tutorial_backdrop_overview')),
          )
          .painter! as SpotlightBackdropPainter;
      expect(step1Painter.spotlight, equals(balanceRect.inflate(6)));

      final step1CardRect = tester.getRect(
        find.byKey(const ValueKey('tutorial_card_overview')),
      );
      expect(step1CardRect.overlaps(balanceRect), isFalse);

      // Advance to Step 2 — previous balance card is re-dimmed and spotlight
      // moves cleanly to the actions bar.
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      final step2Painter = tester
          .widget<CustomPaint>(
            find.byKey(const ValueKey('tutorial_backdrop_overview')),
          )
          .painter! as SpotlightBackdropPainter;
      expect(step2Painter.spotlight, equals(actionsRect.inflate(6)));
      expect(step2Painter.spotlight, isNot(equals(balanceRect.inflate(6))));

      final step2CardRect = tester.getRect(
        find.byKey(const ValueKey('tutorial_card_overview')),
      );
      expect(step2CardRect.overlaps(actionsRect), isFalse);
      expect(tester.takeException(), isNull);
    });

    test('SpotlightBackdropPainter builds 4 non-overlapping scrim bands', () {
      const size = Size(400, 800);
      const balanceTarget = Rect.fromLTWH(20, 60, 360, 120);
      final regions1 = SpotlightBackdropPainter.buildScrimRegions(
        size,
        balanceTarget,
      );
      expect(regions1.length, 4);
      for (final region in regions1) {
        expect(region.overlaps(balanceTarget), isFalse);
      }
      // Total scrim area + target area equals full viewport area.
      final scrimArea1 = regions1.fold<double>(
        0,
        (sum, r) => sum + (r.width * r.height),
      );
      expect(
        scrimArea1 + (balanceTarget.width * balanceTarget.height),
        closeTo(size.width * size.height, 0.001),
      );

      // Moving to Step 2 target leaves the new target un-dimmed and re-dims
      // the previous target.
      const actionsTarget = Rect.fromLTWH(20, 260, 360, 70);
      final regions2 = SpotlightBackdropPainter.buildScrimRegions(
        size,
        actionsTarget,
      );
      for (final region in regions2) {
        expect(region.overlaps(actionsTarget), isFalse);
      }
      expect(
        regions2.any((r) => r.overlaps(balanceTarget)),
        isTrue,
      );
    });
  });

  group('KeyLockOtpScreen spam folder notice tests', () {
    testWidgets('shows spam folder notice in email verification mode (en)',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: KeyLockOtpScreen(
            mode: OtpChannelMode.verifyEmail,
            destination: 'user@example.com',
            maskedDestination: 'u***@example.com',
            gateway: _FakeOtpGateway(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(
        find.byKey(const ValueKey('otp_email_spam_notice')),
        findsOneWidget,
      );
      expect(find.textContaining('Spam / Junk'), findsOneWidget);
    });

    testWidgets('shows localized spam folder notice for hi and mr',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('hi'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: KeyLockOtpScreen(
            mode: OtpChannelMode.verifyEmail,
            destination: 'user@example.com',
            maskedDestination: 'u***@example.com',
            gateway: _FakeOtpGateway(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('स्पैम'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('mr'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: KeyLockOtpScreen(
            mode: OtpChannelMode.verifyEmail,
            destination: 'user@example.com',
            maskedDestination: 'u***@example.com',
            gateway: _FakeOtpGateway(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('स्पॅम'), findsOneWidget);
    });

    testWidgets('does not show email spam notice in phone verification mode',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: KeyLockOtpScreen(
            mode: OtpChannelMode.verifyPhone,
            destination: '+919876543210',
            maskedDestination: '+91 ******3210',
            gateway: _FakeOtpGateway(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(
        find.byKey(const ValueKey('otp_email_spam_notice')),
        findsNothing,
      );
    });
  });

  group('MoreScreen Tutorials toggle widget tests', () {
    testWidgets('re-enables skipped page tutorials from More', (tester) async {
      final prefs = TutorialPreferences.instance;
      await prefs.skipPage(PageTutorials.overviewKey, accountId: 'acc_t1');

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: MoreScreen(
              palette: _testPalette,
              onOpenManageAccounts: () {},
              onOpenTrash: () {},
              onOpenThemeSettings: () {},
              onConfirmExit: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('more_tutorials_card')), findsOneWidget);
      expect(find.text('Tutorials'), findsOneWidget);
      expect(find.textContaining('1 page skipped'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('more_tutorials_reset_button')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('more_tutorials_reset_button')));
      await tester.pumpAndSettle();

      expect(prefs.isGlobalEnabled, isTrue);
      expect(prefs.dismissedPages, isEmpty);
      expect(prefs.shouldShowForPage(PageTutorials.overviewKey), isTrue);
      expect(
        find.text('On — guided tips active across all pages'),
        findsOneWidget,
      );

      // Toggle global switch OFF
      await tester.tap(find.byKey(const ValueKey('more_tutorials_toggle')));
      await tester.pumpAndSettle();
      expect(prefs.isGlobalEnabled, isFalse);
      expect(prefs.shouldShowForPage(PageTutorials.overviewKey), isFalse);
      expect(
        find.text('Off globally — turn on to show page guides again'),
        findsOneWidget,
      );

      // Toggle global switch back ON
      await tester.tap(find.byKey(const ValueKey('more_tutorials_toggle')));
      await tester.pumpAndSettle();
      expect(prefs.isGlobalEnabled, isTrue);
      expect(prefs.shouldShowForPage(PageTutorials.overviewKey), isTrue);
    });
  });

  group('MyMoneyBottomNavBar widget tests', () {
    for (final width in [360.0, 390.0, 430.0]) {
      testWidgets(
          'shows all icon labels without overflow on ${width.toInt()}px width',
          (tester) async {
        tester.view.physicalSize = Size(width, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        var tappedIndex = -1;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: const SizedBox.expand(),
              bottomNavigationBar: MyMoneyBottomNavBar(
                selectedIndex: 0,
                palette: _testPalette,
                onDestinationSelected: (idx) => tappedIndex = idx,
                destinations: const [
                  BottomNavDestinationItem(
                    icon: Icons.home_rounded,
                    label: 'Home',
                  ),
                  BottomNavDestinationItem(
                    icon: Icons.receipt_long_rounded,
                    label: 'Transactions',
                  ),
                  BottomNavDestinationItem(
                    icon: Icons.analytics_rounded,
                    label: 'Analysis',
                  ),
                  BottomNavDestinationItem(
                    icon: Icons.trending_up_rounded,
                    label: 'Investment',
                  ),
                  BottomNavDestinationItem(
                    icon: Icons.grid_view_rounded,
                    label: 'More',
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Every label must be visible (not only selected tab)
        for (final label in [
          'Home',
          'Transactions',
          'Analysis',
          'Investment',
          'More',
        ]) {
          expect(find.text(label), findsOneWidget);
          final textWidget = tester.widget<Text>(find.text(label));
          // Single-word labels never break mid-word
          expect(textWidget.maxLines, 1);
          expect(textWidget.softWrap, isFalse);
        }

        await tester.tap(find.text('Analysis'));
        expect(tappedIndex, 2);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('wraps multi-word labels word-wise with maxLines 2',
        (tester) async {
      tester.view.physicalSize = const Size(360, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: const SizedBox.expand(),
            bottomNavigationBar: MyMoneyBottomNavBar(
              selectedIndex: 0,
              palette: _testPalette,
              onDestinationSelected: (_) {},
              destinations: const [
                BottomNavDestinationItem(
                  icon: Icons.home_rounded,
                  label: 'Home',
                ),
                BottomNavDestinationItem(
                  icon: Icons.receipt_long_rounded,
                  label: 'Refund Tracker',
                ),
                BottomNavDestinationItem(
                  icon: Icons.show_chart_rounded,
                  label: 'Live Markets',
                ),
                BottomNavDestinationItem(
                  icon: Icons.grid_view_rounded,
                  label: 'More Options',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (final label in ['Refund Tracker', 'Live Markets', 'More Options']) {
        final textWidget = tester.widget<Text>(find.text(label));
        expect(textWidget.softWrap, isTrue);
        expect(textWidget.maxLines, 2);
        expect(textWidget.overflow, TextOverflow.ellipsis);
      }
      expect(tester.takeException(), isNull);
    });
  });
}
