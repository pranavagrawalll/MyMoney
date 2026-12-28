import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mymoney/features/assistant/services/finance_assistant_service.dart';
import 'package:mymoney/features/offers/data/student_offers_data.dart';
import 'package:mymoney/features/offers/services/card_offers_service.dart';
import 'package:mymoney/features/offers/widgets/student_offers_screen.dart';
import 'package:mymoney/features/security/services/app_lock_service.dart';
import 'package:mymoney/features/security/widgets/app_lock_screen.dart';
import 'package:mymoney/features/suggestions/models/asset_education_profile.dart';
import 'package:mymoney/features/suggestions/models/finance_suggestion_snapshot.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/investment_transaction.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/dashboard_layouts/dashboard_shared_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('1. Grow Money personalized asset card snapshots', () {
    final snapshot = FinanceSuggestionSnapshot(
      monthlyIncome: 80000,
      monthlyExpense: 30000,
      remainingBalance: 50000,
      categorySpending: const {'Food': 10000, 'Bills': 20000},
      budget: null,
      activeMandates: const [],
      holdings: [
        InvestmentHolding(
          assetType: 'Gold',
          assetName: '24K Gold Coin',
          quantity: 5,
          quantityUnit: 'g',
          investedAmount: 40000,
          averageBuyPrice: 8000,
        ),
        InvestmentHolding(
          assetType: 'Stock',
          assetName: 'Nifty 50 ETF',
          quantity: 100,
          quantityUnit: 'shares',
          investedAmount: 60000,
          averageBuyPrice: 600,
        ),
      ],
      investmentActivityCount: 2,
    );

    test('Gold & Silver snapshot includes holdings and saved price/g', () {
      final profile = AssetEducationProfile.all.firstWhere(
        (p) => p.kind == AssetEducationKind.goldSilver,
      );
      final userSnap = profile.buildUserSnapshot(
        snapshot: snapshot,
        currency: '₹',
        goldPricePerGram: 8000,
        silverPricePerGram: 95,
      );
      expect(userSnap.title, contains('Gold & Silver'));
      final combined = userSnap.highlights.join('\n');
      expect(combined, contains('40,000'));
      expect(combined, contains('40.0%'));
      expect(combined, contains('8,000'));
    });

    test('Stocks snapshot compares current equity vs target allocation', () {
      final profile = AssetEducationProfile.all.firstWhere(
        (p) => p.kind == AssetEducationKind.stocks,
      );
      final userSnap = profile.buildUserSnapshot(
        snapshot: snapshot,
        currency: '₹',
      );
      final combined = userSnap.highlights.join('\n');
      expect(combined, contains('60,000'));
      expect(combined, contains('60.0%'));
      expect(combined, contains('Balanced target equity exposure'));
    });

    test('FDs / RDs snapshot shows emergency-buffer coverage', () {
      final profile = AssetEducationProfile.all.firstWhere(
        (p) => p.kind == AssetEducationKind.fdsRds,
      );
      final userSnap = profile.buildUserSnapshot(
        snapshot: snapshot,
        currency: '₹',
      );
      final combined = userSnap.highlights.join('\n');
      expect(combined, contains('1.7 months'));
      expect(combined, contains('Gap to 3-month reserve'));
    });
  });

  group('2. SSE stream chunk parsing', () {
    test('parses meta, delta, done, error, and ignores invalid lines', () {
      expect(FinanceAssistantService.parseSseDataLine(''), isNull);
      expect(FinanceAssistantService.parseSseDataLine(': keep-alive'), isNull);
      expect(FinanceAssistantService.parseSseDataLine('data: {bad'), isNull);

      final meta = FinanceAssistantService.parseSseDataLine(
        'data: {"type":"meta","provider":"gemini","model":"gemini-3.5-flash-lite"}',
      );
      expect(meta?.isLiveAi, isTrue);
      expect(meta?.provider, 'gemini');
      expect(meta?.model, 'gemini-3.5-flash-lite');

      final delta = FinanceAssistantService.parseSseDataLine(
        'data: {"type":"delta","provider":"gemini","text":"Hello "}',
      );
      expect(delta?.textDelta, 'Hello ');
      expect(delta?.isLiveAi, isTrue);
      expect(delta?.isDone, isFalse);

      final done = FinanceAssistantService.parseSseDataLine(
        'data: {"type":"done","provider":"gemini","model":"gemini-3.5-flash-lite"}',
      );
      expect(done?.isDone, isTrue);
      expect(done?.isLiveAi, isTrue);

      final err = FinanceAssistantService.parseSseDataLine(
        'data: {"type":"error","fallbackReason":"stream_timeout"}',
      );
      expect(err?.isDone, isTrue);
      expect(err?.fallbackReason, 'stream_timeout');
    });
  });

  group('3. Home streak pill widget', () {
    testWidgets('shows current streak and opens streak summary sheet on tap', (
      tester,
    ) async {
      final now = DateTime.now();
      final data = DashboardViewData(
        palette: ThemeController.builtInPresets['Emerald Green']!,
        currency: '₹',
        totalBalance: 10000,
        monthlyIncome: 50000,
        monthlyExpense: 20000,
        totalInvestedAmount: 0,
        cashBalance: 10000,
        cardBalance: 0,
        upiBalance: 0,
        accounts: const [],
        homeBudget: null,
        budgetOverviewLoading: false,
        recentTransactions: [
          Transaction(
            id: '1',
            title: 'Coffee',
            amount: 120,
            category: 'Food',
            method: 'UPI',
            accountId: 'upi-1',
            date: now,
            isIncome: false,
          ),
          Transaction(
            id: '2',
            title: 'Lunch',
            amount: 250,
            category: 'Food',
            method: 'UPI',
            accountId: 'upi-1',
            date: now.subtract(const Duration(days: 1)),
            isIncome: false,
          ),
        ],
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

      expect(data.loggingStreak, 2);
      expect(data.bestLoggingStreak, 2);
      expect(data.loggedToday, isTrue);

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: DashboardStreakPill(data: data)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('2 day streak'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('home_streak_pill')));
      await tester.pumpAndSettle();
      expect(find.text('Logging Streak'), findsOneWidget);
      expect(find.text('Logged'), findsOneWidget);
    });
  });

  group('4. Card Offers validation & parsing', () {
    test('validates card name and parses numeric points cleanly', () {
      expect(CardOffersService.validateCardName(''), isNotNull);
      expect(CardOffersService.validateCardName('ab'), isNotNull);
      expect(
        CardOffersService.validateCardName('HDFC Regalia Gold'),
        isNull,
      );
      expect(CardOffersService.parsePoints('12,500 pts'), 12500);
      expect(CardOffersService.parsePoints(''), 0);
    });
  });

  group('5. Student Offers offline catalog, search & category filter', () {
    testWidgets('loads offers from studentoffers.co and filters live', (
      tester,
    ) async {
      expect(kStudentOffers.length, greaterThan(50));
      expect(kStudentOfferCategories.length, greaterThan(5));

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

      await tester.enterText(
        find.byKey(const ValueKey('student_offers_search')),
        'AMD',
      );
      await tester.pumpAndSettle();
      expect(find.text('AMD AI Developer Program'), findsOneWidget);
      expect(find.text('Open Offer'), findsWidgets);
    });
  });

  group('6. Passkey / Biometric App Lock service & screen', () {
    test('enable, lock, unlock, and disable flow', () async {
      var allowVerify = true;
      final service = AppLockService(
        capabilityChecker: () async => true,
        verifier: (_) async => allowVerify,
      );
      await service.load(accountId: 'test-user');
      expect(service.isEnabled, isFalse);

      final enabledRes = await service.enable(accountId: 'test-user');
      expect(enabledRes.success, isTrue);
      expect(service.isEnabled, isTrue);
      expect(service.isLocked, isFalse);

      service.lockNow();
      expect(service.isLocked, isTrue);

      allowVerify = false;
      expect(await service.unlock(), isFalse);
      expect(service.isLocked, isTrue);

      allowVerify = true;
      expect(await service.unlock(), isTrue);
      expect(service.isLocked, isFalse);

      final disabledRes = await service.disable(accountId: 'test-user');
      expect(disabledRes.success, isTrue);
      expect(service.isEnabled, isFalse);
    });

    testWidgets('AppLockScreen renders unlock and password fallback buttons', (
      tester,
    ) async {
      var usedFallback = false;
      final service = AppLockService(
        capabilityChecker: () async => true,
        verifier: (_) async => true,
      );
      service.resetForTest(enabled: true, supported: true);

      await tester.pumpWidget(
        MaterialApp(
          home: AppLockScreen(
            service: service,
            onUsePasswordFallback: () => usedFallback = true,
          ),
        ),
      );

      expect(find.text('MyMoney is locked'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('app_lock_password_fallback_btn')),
      );
      expect(usedFallback, isTrue);
    });
  });
}
