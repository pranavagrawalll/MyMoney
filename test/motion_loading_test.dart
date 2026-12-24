import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/auth/services/auth_service.dart';
import 'package:mymoney/features/auth/widgets/auth_motion_header.dart';
import 'package:mymoney/features/auth/widgets/welcome_auth_screen.dart';
import 'package:mymoney/features/auth/widgets/welcome_splash_screen.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/widgets/app_animations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('dashboard loading skeleton fits a compact viewport', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: const Scaffold(
            body: SingleChildScrollView(child: DashboardLoadingSkeleton()),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(DashboardLoadingSkeleton), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shimmer animates and disposes without errors', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: FintechShimmer(
            child: SizedBox(
              width: 180,
              height: 48,
              child: ColoredBox(color: Colors.white),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byType(FintechShimmer), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'deletable rows fade and collapse, with reduced motion immediate',
    (tester) async {
      var isDeleted = false;
      var disableAnimations = false;
      StateSetter? update;

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(disableAnimations: disableAnimations),
                child: Scaffold(
                  body: AnimatedDeletableItem(
                    isDeleted: isDeleted,
                    child: const SizedBox(
                      height: 100,
                      child: Text('Delete me'),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
      await tester.pump();

      update!(() => isDeleted = true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final opacityFinder = find.descendant(
        of: find.byType(AnimatedDeletableItem),
        matching: find.byType(Opacity),
      );
      expect(opacityFinder, findsOneWidget);
      final opacity = tester.widget<Opacity>(opacityFinder).opacity;
      expect(opacity, greaterThan(0));
      expect(opacity, lessThan(1));

      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.getSize(find.byType(AnimatedDeletableItem)).height, 0);

      update!(() {
        disableAnimations = true;
        isDeleted = false;
      });
      await tester.pump();
      update!(() => isDeleted = true);
      await tester.pump();
      expect(tester.getSize(find.byType(AnimatedDeletableItem)).height, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('cold-start splash waits for auth initialization', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: WelcomeSplashScreen(authService: AuthService(), isReady: false),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Preparing your space'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey('splash_get_started_btn')),
          )
          .onPressed,
      isNull,
    );
    await tester.tap(find.byKey(const ValueKey('splash_get_started_btn')));
    await tester.pump();
    expect(find.byType(WelcomeAuthScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('auth diagonal header sweeps cleanly on a narrow panel', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 340,
              child: AuthMotionHeader(
                eyebrow: 'Account recovery',
                title: 'Forgot password?',
                subtitle: 'A secure way to get back into your account.',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AuthMotionHeader), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
