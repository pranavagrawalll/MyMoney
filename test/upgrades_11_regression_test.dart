import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/news/models/finance_news_item.dart';
import 'package:mymoney/features/news/widgets/finance_news_screen.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/screens/household_screen.dart';
import 'package:mymoney/screens/more_screen.dart';
import 'package:mymoney/screens/smart_calculator_screen.dart';
import 'package:mymoney/services/locale_service.dart';
import 'package:mymoney/services/widget_sync_service.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('FinanceNewsScreen provides Material ancestor for FilterChip', (
    tester,
  ) async {
    final sample = [
      FinanceNewsItem(
        headline: 'RBI issues updated digital payment guidance',
        source: 'RBI',
        summary: 'Key consumer safety reminders for UPI users.',
        category: 'RBI & Policy',
        publishedAt: DateTime.now(),
        url: Uri.parse('https://example.com/rbi'),
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: FinanceNewsScreen(initialItems: sample),
      ),
    );
    await tester.pumpAndSettle();

    final turnOn = find.text('Turn on Finance News');
    if (turnOn.evaluate().isNotEmpty) {
      await tester.tap(turnOn);
      await tester.pumpAndSettle();
    }

    expect(find.byType(FilterChip), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('LocaleService live-switches AppLocalizations between en/hi/mr', (
    tester,
  ) async {
    await LocaleService.instance.setLocale(const Locale('en'));

    await tester.pumpWidget(
      AnimatedBuilder(
        animation: LocaleService.instance,
        builder: (_, _) => MaterialApp(
          locale: LocaleService.instance.locale,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (ctx) => Scaffold(
              body: Text(AppLocalizations.of(ctx).navMore),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('More'), findsOneWidget);

    await LocaleService.instance.setLocale(const Locale('hi'));
    await tester.pumpAndSettle();
    expect(find.text('अधिक'), findsOneWidget);

    await LocaleService.instance.setLocale(const Locale('mr'));
    await tester.pumpAndSettle();
    expect(find.text('अधिक'), findsOneWidget);

    await LocaleService.instance.setLocale(const Locale('en'));
  });

  testWidgets('SmartCalculatorScreen uses mode dropdown including Loan Calculator', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SmartCalculatorScreen(initialTabIndex: 8),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('smart_calc_mode_dropdown')), findsOneWidget);
    expect(find.text('Loan Calculator'), findsWidgets);
  });

  testWidgets('HouseholdScreen shows friendly copy with no Supabase RLS jargon', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: HouseholdScreen(accentColor: Color(0xFF064635)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Supabase'), findsNothing);
    expect(find.textContaining('RLS'), findsNothing);
    expect(
      find.textContaining('Syncs securely when signed in'),
      findsOneWidget,
    );
  });

  testWidgets('MoreScreen puts Language at top and merges Help & Feedback', (
    tester,
  ) async {
    final controller = ThemeController();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: MoreScreen(
            palette: controller.paletteFor(0),
            onOpenManageAccounts: () {},
            onOpenLanguage: () {},
            onOpenFeedback: () {},
            onOpenHelpSupport: () {},
            onOpenTrash: () {},
            onOpenThemeSettings: () {},
            onConfirmExit: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Account & Quick Settings'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Help & Feedback'), findsOneWidget);
    expect(find.text('Feedback & Requests'), findsNothing);
    expect(find.text('Help & Support'), findsNothing);
  });

  test('WidgetCustomization round-trips JSON and pending deep link queues cleanly', () {
    const custom = WidgetCustomization(
      themeId: 'midnight',
      backgroundStyle: 'visual',
      visualPresetId: 'night_horizon',
      showMonthlySummary: false,
      showQuickActions: true,
      hideBalance: true,
    );
    final decoded = WidgetCustomization.fromJson(custom.toJson());
    expect(decoded.themeId, 'midnight');
    expect(decoded.backgroundStyle, 'visual');
    expect(decoded.visualPresetId, 'night_horizon');
    expect(decoded.showMonthlySummary, isFalse);
    expect(decoded.showQuickActions, isTrue);
    expect(decoded.hideBalance, isTrue);

    final link = WidgetDeepLink(
      target: WidgetDeepLinkTarget.addExpense,
      uri: WidgetDeepLink.uriFor(WidgetDeepLinkTarget.addExpense),
    );
    WidgetSyncService.instance.setPendingDeepLink(link);
    expect(
      WidgetSyncService.instance.consumePendingDeepLink()?.target,
      WidgetDeepLinkTarget.addExpense,
    );
    expect(WidgetSyncService.instance.consumePendingDeepLink(), isNull);
  });
}
