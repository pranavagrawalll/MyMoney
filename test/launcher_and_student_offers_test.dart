import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mymoney/features/offers/data/student_offers_data.dart';
import 'package:mymoney/features/offers/widgets/student_offers_screen.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/screens/launcher_view_screen.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Launcher View default & Normal View toggle', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test(
      'defaults launcherViewEnabled to true for new sessions and new accounts',
      () async {
        final controller = ThemeController();
        expect(controller.launcherViewEnabled, isTrue);

        await controller.load(accountId: 'account-a');
        expect(controller.launcherViewEnabled, isTrue);

        controller.setLauncherViewEnabled(false);
        await controller.flushPersistence();
        expect(controller.launcherViewEnabled, isFalse);

        // Reloading the same account preserves its saved choice.
        final reloadedA = ThemeController();
        await reloadedA.load(accountId: 'account-a');
        expect(reloadedA.launcherViewEnabled, isFalse);

        // A brand-new account must still default to Launcher View (true).
        final freshB = ThemeController();
        await freshB.load(accountId: 'account-b');
        expect(freshB.launcherViewEnabled, isTrue);
      },
    );

    testWidgets(
      'displays 6 clean category tiles and one-tap Normal View toggle',
      (tester) async {
        var exited = false;
        final palette = ThemeController.builtInPresets['Emerald Green']!;
        final items = [
          LauncherItem(
            id: 'overview',
            categoryKey: 'core',
            title: 'Home',
            subtitle: 'Dashboard',
            icon: Icons.home_rounded,
            onTap: () {},
          ),
          LauncherItem(
            id: 'analysis',
            categoryKey: 'planning',
            title: 'Analysis',
            subtitle: 'Charts',
            icon: Icons.analytics_rounded,
            onTap: () {},
          ),
          LauncherItem(
            id: 'investments',
            categoryKey: 'investments',
            title: 'Investments',
            subtitle: 'Holdings',
            icon: Icons.trending_up_rounded,
            onTap: () {},
          ),
          LauncherItem(
            id: 'export',
            categoryKey: 'io',
            title: 'Export',
            subtitle: 'CSV',
            icon: Icons.upload_rounded,
            onTap: () {},
          ),
          LauncherItem(
            id: 'student_offers',
            categoryKey: 'utilities',
            title: 'Student Offers',
            subtitle: 'Perks',
            icon: Icons.school_rounded,
            onTap: () {},
          ),
          LauncherItem(
            id: 'theme',
            categoryKey: 'settings',
            title: 'Theme',
            subtitle: 'Appearance',
            icon: Icons.palette_rounded,
            onTap: () {},
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: LauncherViewScreen(
                palette: palette,
                items: items,
                onExitLauncherView: () => exited = true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Core & Ledger'), findsOneWidget);
        expect(find.text('Planning & Analysis'), findsOneWidget);
        expect(find.text('Investments & Market'), findsOneWidget);
        expect(find.text('Import'), findsOneWidget);
        expect(find.text('Import & Export'), findsNothing);
        expect(find.text('Utilities & Sync'), findsOneWidget);
        expect(find.text('Settings & Help'), findsOneWidget);

        // Sub-item subtitles should not appear on the main category grid.
        expect(find.text('Dashboard'), findsNothing);
        expect(find.text('Charts'), findsNothing);

        final normalViewBtn = find.byKey(
          const ValueKey('launcher_exit_button'),
        );
        expect(normalViewBtn, findsOneWidget);
        await tester.tap(normalViewBtn);
        expect(exited, isTrue);
      },
    );
  });

  group('Expanded Student Offers (Railways, .edu & College ID Card)', () {
    test('includes Travel & Railways, ID Card, and Email perks', () {
      expect(
        kStudentOfferGroups,
        containsAll([
          'Travel & Railways',
          'Tech & Developer',
          'Productivity & Learning',
          'Lifestyle & Shopping',
          'Food & Entertainment',
        ]),
      );

      final railwayOffer = kStudentOffers.firstWhere(
        (o) => o.id == 'mm-ir-concession',
      );
      expect(railwayOffer.perkGroup, 'Travel & Railways');
      expect(railwayOffer.verificationType, StudentOfferVerification.both);
      expect(railwayOffer.howToClaimSteps, isNotEmpty);
      expect(railwayOffer.verificationNote, isNotNull);

      expect(
        kStudentOffers.any(
          (o) => o.verificationType == StudentOfferVerification.studentId,
        ),
        isTrue,
      );
      expect(
        kStudentOffers.any(
          (o) => o.verificationType == StudentOfferVerification.collegeEmail,
        ),
        isTrue,
      );
      expect(
        kStudentOffers.any(
          (o) => o.verificationType == StudentOfferVerification.both,
        ),
        isTrue,
      );
    });

    testWidgets(
      'filters by Travel & Railways and College ID Card and opens detailed guide',
      (tester) async {
        tester.view.physicalSize = const Size(420, 860);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: StudentOffersScreen(
              palette: ThemeController.builtInPresets['Emerald Green']!,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Filter to Travel & Railways.
        await tester.tap(
          find.byKey(const ValueKey('student_offers_group_Travel & Railways')),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Indian Railways — Student Concession (Hometown & Vacation)'),
          findsOneWidget,
        );
        expect(find.text('Both (ID + Email)'), findsWidgets);

        // Open detailed How to Avail sheet for Indian Railways concession.
        final guideBtn = find.byKey(
          const ValueKey('student_offer_guide_mm-ir-concession'),
        );
        await tester.scrollUntilVisible(
          guideBtn,
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        await tester.tap(guideBtn);
        await tester.pumpAndSettle();

        expect(find.textContaining('Railway Board circulars'), findsOneWidget);
        final step1Finder = find.textContaining(
          'prescribed Indian Railways student concession',
        );
        await tester.scrollUntilVisible(
          step1Finder,
          180,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        expect(step1Finder, findsOneWidget);
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        // Filter further to College ID Card only.
        final verifyIdChip = find.byKey(
          const ValueKey('student_offers_verify_id'),
        );
        await tester.ensureVisible(verifyIdChip);
        await tester.pumpAndSettle();
        await tester.tap(verifyIdChip);
        await tester.pumpAndSettle();

        final indigoFinder = find.text(
          'IndiGo — Student Fare Discount & Extra Baggage',
        );
        await tester.scrollUntilVisible(
          indigoFinder,
          -200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        expect(indigoFinder, findsOneWidget);
        expect(
          find.text('Indian Railways — Student Concession (Hometown & Vacation)'),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
