import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/offers/widgets/card_offers_screen.dart';
import 'package:mymoney/features/offers/widgets/student_offers_screen.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/screens/calendar_screen.dart';
import 'package:mymoney/screens/terms_and_conditions_screen.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/statement_drop_zone_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('localized calendar, offers, and legal screens fit common widths', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final palette = ThemeController.builtInPresets['Emerald Green']!;
    final locales = [
      const Locale('en'),
      const Locale('hi'),
      const Locale('mr'),
    ];
    final screenNames = ['calendar', 'card offers', 'student offers', 'terms'];

    for (final width in [360.0, 1280.0]) {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;

      for (final locale in locales) {
        for (var screen = 0; screen < screenNames.length; screen++) {
          final child = switch (screen) {
            0 => CalendarViewSection(transactions: const [], palette: palette),
            1 => CardOffersScreen(palette: palette),
            2 => StudentOffersScreen(palette: palette),
            _ => const TermsAndConditionsScreen(),
          };

          await tester.pumpWidget(
            MaterialApp(
              locale: locale,
              localizationsDelegates: [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              theme: buildAppTheme(palette, Brightness.light),
              home: child,
            ),
          );
          await tester.pumpAndSettle();

          expect(
            tester.takeException(),
            isNull,
            reason:
                '${screenNames[screen]} overflowed at ${width.toInt()}px in ${locale.languageCode}',
          );
        }
      }
    }
  });

  testWidgets('statement import dialog translates and fits on a phone', (
    tester,
  ) async {
    final palette = ThemeController.builtInPresets['Emerald Green']!;
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const locales = [Locale('en'), Locale('hi'), Locale('mr')];
    const titles = [
      'Import Bank Statement',
      'बैंक स्टेटमेंट आयात करें',
      'बँक स्टेटमेंट आयात करा',
    ];
    const descriptions = [
      'Select a .pdf, .xlsx, .xls, or .csv bank / UPI statement.',
      '.pdf, .xlsx, .xls या .csv बैंक / UPI स्टेटमेंट चुनें।',
      '.pdf, .xlsx, .xls किंवा .csv बँक / UPI स्टेटमेंट निवडा.',
    ];
    const cancelLabels = ['Cancel', 'रद्द करें', 'रद्द करा'];

    for (var i = 0; i < locales.length; i++) {
      await tester.pumpWidget(
        MaterialApp(
          locale: locales[i],
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          theme: buildAppTheme(palette, Brightness.light),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  key: const ValueKey('open_import'),
                  onPressed: () => showAnimatedStatementDropZoneDialog(
                    context: context,
                    onPickFile: () async => null,
                    accentColor: palette.accent,
                  ),
                  child: const Text('Open import dialog'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('open_import')));
      await tester.pumpAndSettle();

      expect(find.text(titles[i]), findsOneWidget);
      expect(find.text(descriptions[i]), findsOneWidget);
      expect(find.text(cancelLabels[i]), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text(cancelLabels[i]));
      await tester.pumpAndSettle();
    }
  });
}
