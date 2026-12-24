import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/offers/data/student_offers_data.dart';
import 'package:mymoney/features/offers/widgets/card_offers_screen.dart';
import 'package:mymoney/features/offers/widgets/student_offers_screen.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/dashboard_layouts/dashboard_shared_widgets.dart';
import 'package:mymoney/widgets/market_charts/market_price_painters.dart';
import 'package:mymoney/widgets/undo_delete_toast.dart';

DashboardViewData _makeData(List<Transaction> txs) => DashboardViewData(
  palette: ThemeController.builtInPresets['Emerald Green']!,
  currency: '₹',
  totalBalance: 50000,
  monthlyIncome: 100000,
  monthlyExpense: 25000,
  totalInvestedAmount: 128416,
  cashBalance: 10000,
  cardBalance: 10000,
  upiBalance: 30000,
  accounts: const [],
  homeBudget: null,
  budgetOverviewLoading: false,
  recentTransactions: txs,
  onAddTransaction: () {},
  onAddEmergency: () {},
  onTransfer: () {},
  onManageAccounts: () {},
  onImportStatement: () {},
  onOpenBudget: () {},
  onOpenRefunds: () {},
  onOpenAutopay: () {},
  onViewAllTransactions: () {},
  onOpenInvestment: () {},
  onOpenLiveMarkets: () {},
  onEditEmergency: (_) async {},
  onDeleteTransaction: (_) async {},
);

void main() {
  group('Logging streak regression tests', () {
    testWidgets('counts today INVESTMENT buy transaction in streak and sheet', (
      tester,
    ) async {
      final now = DateTime.now();
      final data = _makeData([
        Transaction(
          id: 'inv-today-1',
          title: 'Buy • testing',
          amount: 128416,
          category: 'INVESTMENT',
          method: 'UPI',
          accountId: 'upi-1',
          date: now,
          isIncome: false,
          isInvestment: true,
        ),
      ]);

      expect(data.loggedToday, isTrue);
      expect(data.loggingStreak, 1);
      expect(data.bestLoggingStreak, 1);

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: DashboardStreakPill(data: data)),
        ),
      );

      final streakPill = find.byKey(const ValueKey('home_streak_pill'));
      final streakText = AppLocalizations.of(tester.element(streakPill))
          .dashboardStreakPill(1);
      expect(
        find.descendant(of: streakPill, matching: find.text(streakText)),
        findsOneWidget,
      );
      await tester.tap(streakPill);
      await tester.pumpAndSettle();
      expect(find.text('Logging Streak'), findsOneWidget);
      expect(find.text('Logged'), findsOneWidget);
      expect(find.text('Pending'), findsNothing);
    });

    test('normalizes UTC timestamp to local calendar date', () {
      final now = DateTime.now();
      final todayLocalMorning = DateTime(now.year, now.month, now.day, 10, 38);
      final todayAsUtc = todayLocalMorning.toUtc();
      final data = _makeData([
        Transaction(
          id: 'utc-today',
          title: 'Buy • Nifty ETF',
          amount: 5000,
          category: 'INVESTMENT',
          method: 'UPI',
          accountId: 'upi-1',
          date: todayAsUtc,
          isIncome: false,
          isInvestment: true,
        ),
      ]);

      expect(data.loggedToday, isTrue);
      expect(data.loggingStreak, 1);
      expect(data.bestLoggingStreak, 1);
    });

    test('ignores transfers when computing streak', () {
      final now = DateTime.now();
      final data = _makeData([
        Transaction(
          id: 'tr-1',
          title: 'UPI to Cash',
          amount: 1000,
          category: 'Transfer',
          method: 'UPI',
          accountId: 'upi-1',
          date: now,
          isIncome: false,
          isTransfer: true,
        ),
      ]);

      expect(data.loggedToday, isFalse);
      expect(data.loggingStreak, 0);
      expect(data.bestLoggingStreak, 0);
    });
  });

  group('Offers How to Avail guides', () {
    testWidgets('Student Offers opens How to Avail sheet cleanly on 360px', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 780);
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

      final firstOffer = kStudentOffers.first;
      final guideBtn = find.byKey(
        ValueKey('student_offer_guide_${firstOffer.id}'),
      );
      expect(guideBtn, findsOneWidget);
      await tester.tap(guideBtn);
      await tester.pumpAndSettle();

      expect(find.text('How to Avail'), findsWidgets);
      expect(find.text('1. Eligibility Requirements'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('how_to_avail_open_link_btn')),
        findsOneWidget,
      );
      await tester.drag(find.byType(ListView).last, const Offset(0, -250));
      await tester.pumpAndSettle();
      expect(find.text('2. Step-by-Step Redemption'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Card Offers renders cleanly on narrow phone width', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: CardOffersScreen(
            palette: ThemeController.builtInPresets['Emerald Green']!,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Card Offers & Points Optimizer'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Undo snackbar platform-aware shortcut & MarketBarChartPainter', () {
    test('returns null on Android/Web and command-Z on native macOS', () {
      expect(
        UndoDeleteBanner.shortcutHintForPlatform(
          platform: TargetPlatform.android,
          isWeb: false,
        ),
        isNull,
      );
      expect(
        UndoDeleteBanner.shortcutHintForPlatform(
          platform: TargetPlatform.macOS,
          isWeb: true,
        ),
        isNull,
      );
      expect(
        UndoDeleteBanner.shortcutHintForPlatform(
          platform: TargetPlatform.android,
          isWeb: true,
        ),
        isNull,
      );
      expect(
        UndoDeleteBanner.shortcutHintForPlatform(
          platform: TargetPlatform.macOS,
          isWeb: false,
        ),
        '⌘Z',
      );
    });

    testWidgets('renders Undo button clearly at 360px without Ctrl+Z', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      var undone = false;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Stack(
              children: [
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 92,
                  child: Center(
                    child: UndoDeleteBanner(
                      message: '"Travel" deleted',
                      accentColor: const Color(0xFF064635),
                      shortcutHintOverride: '',
                      onUndo: () => undone = true,
                      onTimeout: () {},
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Undo'), findsOneWidget);
      expect(find.textContaining('Ctrl+Z'), findsNothing);
      await tester.tap(find.text('Undo'));
      expect(undone, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('MarketBarChartPainter renders 1, 2, and 6 bars cleanly', (
      tester,
    ) async {
      for (final values in [
        <double>[100.0],
        <double>[95.0, 105.0],
        <double>[90.0, 100.0, 102.0, 98.0, 110.0, 105.0],
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SizedBox(
                width: 320,
                height: 150,
                child: CustomPaint(
                  painter: MarketBarChartPainter(
                    values: values,
                    average: 100,
                    gridColor: Colors.grey.shade300,
                  ),
                ),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
      }
    });
  });
}
