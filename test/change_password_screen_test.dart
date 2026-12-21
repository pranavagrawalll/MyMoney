import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/auth/services/auth_service.dart';
import 'package:mymoney/features/auth/widgets/change_password_screen.dart';

void main() {
  testWidgets('password form shows strength and inline validation', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 860));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          home: ChangePasswordScreen(
            authService: AuthService(hashIterations: 300),
          ),
        ),
      ),
    );

    final newPasswordField = find.byKey(const ValueKey('change_password_new'));
    final showPassword = find.descendant(
      of: newPasswordField,
      matching: find.byTooltip('Show password'),
    );
    expect(showPassword, findsOneWidget);
    await tester.tap(showPassword);
    await tester.pump();
    expect(
      find.descendant(
        of: newPasswordField,
        matching: find.byTooltip('Hide password'),
      ),
      findsOneWidget,
    );
    expect(tester.widget<TextField>(newPasswordField).obscureText, isFalse);

    await tester.enterText(
      find.byKey(const ValueKey('change_password_new')),
      'short',
    );
    await tester.pump();
    expect(find.text('Use at least 8 characters.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('change_password_new')),
      'StrongPassword1!',
    );
    await tester.pump();
    await tester.enterText(
      find.byKey(const ValueKey('change_password_confirm')),
      'DifferentPassword1!',
    );
    await tester.pump();

    expect(find.text('Strength: Excellent'), findsOneWidget);
    expect(find.text('Passwords do not match.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('password card is centered and uses the active theme', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const accent = Color(0xFFE76F73);
    final theme = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        brightness: Brightness.dark,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: ChangePasswordScreen(
          authService: AuthService(hashIterations: 300),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final cardFinder = find.byType(Card);
    final card = tester.widget<Card>(cardFinder);
    final cardRect = tester.getRect(cardFinder);
    expect(card.color, theme.colorScheme.surface);
    expect(cardRect.center.dx, closeTo(640, 2));
    expect(cardRect.center.dy, closeTo(450, 2));

    final brandContainer = tester.widget<Container>(
      find
          .ancestor(
            of: find.text('Update your password'),
            matching: find.byType(Container),
          )
          .first,
    );
    final decoration = brandContainer.decoration! as BoxDecoration;
    expect(decoration.gradient!.colors[1], theme.colorScheme.primary);
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(
      button.style!.backgroundColor!.resolve({}),
      theme.colorScheme.primary,
    );
    expect(tester.takeException(), isNull);
  });
}
