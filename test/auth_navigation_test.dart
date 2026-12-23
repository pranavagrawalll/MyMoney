import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/auth/services/auth_service.dart';
import 'package:mymoney/features/auth/widgets/welcome_auth_screen.dart';
import 'package:mymoney/l10n/app_localizations.dart';

void main() {
  testWidgets('Create Account back arrow falls back to Welcome at route root', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: WelcomeAuthScreen(
          authService: AuthService(hashIterations: 300),
          initialMode: AuthInitialMode.register,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Back to Welcome'), findsOneWidget);

    await tester.tap(find.byTooltip('Back to Welcome'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome to\nMyMoney'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('WelcomeAuthScreen uses Hindi strings for registration', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('hi'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: WelcomeAuthScreen(
          authService: AuthService(hashIterations: 300),
          initialMode: AuthInitialMode.register,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('नई सदस्यता'), findsOneWidget);
    expect(find.text('खाता बनाएँ'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
