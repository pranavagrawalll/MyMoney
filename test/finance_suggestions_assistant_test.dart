import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/assistant/services/finance_assistant_service.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/suggestions/models/finance_suggestion_snapshot.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/screens/finance_assistant_screen.dart';
import 'package:mymoney/screens/feedback_screen.dart';
import 'package:mymoney/screens/suggestions_screen.dart';
import 'package:mymoney/screens/terms_and_conditions_screen.dart';
import 'package:mymoney/theme/app_theme.dart';

Transaction expense({
  required String id,
  required String category,
  required double amount,
  bool emergency = false,
  bool investment = false,
  bool transfer = false,
}) => Transaction(
  id: id,
  accountId: null,
  title: category,
  category: category,
  method: 'UPI',
  amount: amount,
  isIncome: false,
  date: DateTime.now(),
  isEmergency: emergency,
  isInvestment: investment,
  isTransfer: transfer,
);

class _TestFinanceAssistant extends FinanceAssistantService {
  @override
  bool get lastReplyWasLiveAi => true;

  @override
  Future<String> reply({
    required String question,
    required FinanceSuggestionSnapshot snapshot,
    required List<Transaction> transactions,
    required UserAccount account,
    List<Map<String, String>> conversationHistory = const [],
    String responseLanguage = 'en',
  }) async => '**Saved summary**\n\n- Review the next action.';
}

void main() {
  group('FinanceSuggestionSnapshot', () {
    test('derives current-month categories and surplus conservatively', () {
      final now = DateTime.now();
      final snapshot = FinanceSuggestionSnapshot.fromTransactions(
        transactions: [
          expense(id: 'food', category: 'Food', amount: 400),
          expense(id: 'rent', category: 'Rent', amount: 300),
          expense(
            id: 'emergency',
            category: 'Other',
            amount: 900,
            emergency: true,
          ),
          expense(
            id: 'investment',
            category: 'Gold',
            amount: 200,
            investment: true,
          ),
          expense(
            id: 'transfer',
            category: 'Transfer',
            amount: 100,
            transfer: true,
          ),
          Transaction(
            id: 'old',
            accountId: null,
            title: 'Old expense',
            category: 'Food',
            method: 'Cash',
            amount: 1000,
            isIncome: false,
            date: DateTime(now.year, now.month - 1, 1),
          ),
        ],
        monthlyIncome: 2500,
        monthlyExpense: 700,
        remainingBalance: 1500,
        budget: null,
        autopayMandates: const [],
        holdings: const [],
        now: now,
      );

      expect(snapshot.categorySpending, {'Food': 400, 'Rent': 300});
      expect(snapshot.topCategories.first.key, 'Food');
      expect(snapshot.savingsRatePercent, 72);
      expect(snapshot.potentialSurplusReference, 1500);
      expect(snapshot.emergencyBufferReference, 2100);
      expect(snapshot.loggedSpendingDays, 1);
    });
  });

  group('FinanceAssistantService local fallback', () {
    final snapshot = FinanceSuggestionSnapshot(
      monthlyIncome: 5000,
      monthlyExpense: 1200,
      remainingBalance: 2400,
      categorySpending: const {'Food': 700, 'Transport': 500},
      budget: null,
      activeMandates: const [],
      holdings: const [],
      investmentActivityCount: 0,
    );

    test('answers category and balance questions from saved values', () {
      expect(
        FinanceAssistantService.answerLocally(
          'How much did I spend on food this month?',
          snapshot,
        ),
        contains('₹700.00'),
      );
      expect(
        FinanceAssistantService.answerLocally(
          'What is my remaining balance?',
          snapshot,
        ),
        contains('₹2400.00'),
      );
      final combinedAnswer = FinanceAssistantService.answerLocally(
        'What is my remaining balance and how can I save ₹2,000 more?',
        snapshot,
      );
      expect(combinedAnswer, contains('₹2400.00'));
      expect(combinedAnswer, contains('set aside ₹2000'));
      expect(combinedAnswer, contains('per day'));
    });

    test('answers portfolio questions without inventing a valuation', () {
      final answer = FinanceAssistantService.answerLocally(
        'Summarize my investments',
        snapshot,
      );
      expect(answer, contains('No active investment holdings'));
      expect(answer, isNot(contains('return')));
    });

    test('spending analysis is structured and provides actionable math', () {
      final answer = FinanceAssistantService.answerLocally(
        'Where is my money going?',
        snapshot,
      );

      expect(answer, contains('**Spending snapshot'));
      expect(answer, contains('- **Food:** ₹700.00'));
      expect(answer, contains('- **Transport:** ₹500.00'));
      expect(answer, contains('₹1200.00'));
      expect(answer, contains('76.0%'));
      expect(answer, contains('Review Food first'));
    });

    test(
      'local fallback covers budget, buffer, refunds, autopays and ₹10L',
      () {
        expect(
          FinanceAssistantService.answerLocally('Check my budget', snapshot),
          contains('No active budget is recorded'),
        );
        expect(
          FinanceAssistantService.answerLocally(
            'How is my emergency buffer?',
            snapshot,
          ),
          contains('2.0 months'),
        );
        expect(
          FinanceAssistantService.answerLocally(
            'Summarize my refunds',
            snapshot,
          ),
          contains('0 pending refund(s)'),
        );
        expect(
          FinanceAssistantService.answerLocally('Review my autopays', snapshot),
          contains('0 active mandate(s)'),
        );
        final target = FinanceAssistantService.answerLocally(
          'Plan my ₹10L',
          snapshot,
        );
        expect(target, contains('Illustrative allocation for ₹10,00,000.00'));
        expect(target, contains('Index funds:'));
        final custom = FinanceAssistantService.answerLocally(
          'Plan my ₹5,000 for 1 week',
          snapshot,
        );
        expect(custom, contains('Illustrative allocation for ₹5,000.00'));
        expect(custom, contains('7 day(s)'));
        expect(custom, contains('Gold:'));
        final tiny = FinanceAssistantService.answerLocally(
          'Plan my ₹1 for 5 years',
          snapshot,
        );
        expect(tiny, contains('Illustrative allocation for ₹1.00'));
        expect(tiny, contains('Index funds:'));
      },
    );

    test(
      'answers metal price and savings deficit questions from saved values',
      () {
        final prices = FinanceAssistantService.answerLocally(
          'Show Gold, Silver and Copper prices',
          snapshot,
          marketPrices: const {
            'goldPerGram': 7200,
            'silverPerGram': 90,
            'copperPerKg': 820,
          },
        );
        expect(prices, contains('₹7,200.00 per g'));
        expect(prices, contains('₹90.00 per g'));
        expect(prices, contains('₹820.00 per kg'));

        final deficit = FinanceAssistantService.answerLocally(
          'What is my savings rate?',
          FinanceSuggestionSnapshot(
            monthlyIncome: 1000,
            monthlyExpense: 1200,
            remainingBalance: 0,
            categorySpending: const {},
            budget: null,
            activeMandates: const [],
            holdings: const [],
            investmentActivityCount: 0,
          ),
        );
        expect(
          deficit,
          contains('Spending currently exceeds income by ₹200.00'),
        );
      },
    );
  });

  testWidgets(
    'assistant bubbles use emerald sent and surfaced received styles',
    (tester) async {
      final palette = ThemeController.builtInPresets['Emerald Green']!;
      final now = DateTime.utc(2026, 12, 22);
      final account = UserAccount(
        id: 'assistant-user',
        username: 'testuser',
        fullName: 'Test User',
        occupation: 'Tester',
        email: 'test@example.com',
        passwordHash: 'hash',
        passwordSalt: 'salt',
        termsVersion: 'Version 1.0',
        termsAcceptedAt: now,
        createdAt: now,
        updatedAt: now,
      );
      final snapshot = FinanceSuggestionSnapshot(
        monthlyIncome: 5000,
        monthlyExpense: 1200,
        remainingBalance: 2400,
        categorySpending: const {'Food': 700},
        budget: null,
        activeMandates: const [],
        holdings: const [],
        investmentActivityCount: 0,
      );
      Future<void> showAssistant(Brightness brightness) async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            theme: buildAppTheme(palette, brightness),
            home: FinanceAssistantScreen(
              account: account,
              snapshot: snapshot,
              transactions: const [],
              palette: palette,
              onOpenTerms: () {},
              assistant: _TestFinanceAssistant(),
            ),
          ),
        );
        await tester.tap(find.text('Analyze my spending').first);
        await tester.pumpAndSettle();
      }

      await showAssistant(Brightness.light);
      final userBubbleFinder = find.byKey(
        const ValueKey('user-message-bubble'),
      );
      final userBubble = tester.widget<Container>(userBubbleFinder);
      expect(
        (userBubble.decoration as BoxDecoration).color,
        const Color(0xFF064635),
      );
      final sentText = tester.widget<Text>(
        find.descendant(
          of: userBubbleFinder,
          matching: find.text('Analyze my spending'),
        ),
      );
      expect(sentText.style?.color, Colors.white);

      final assistantBubbleFinder = find.byKey(
        const ValueKey('assistant-message-bubble'),
      );
      final assistantBubble = tester.widget<Container>(assistantBubbleFinder);
      final receivedDecoration = assistantBubble.decoration as BoxDecoration;
      expect(receivedDecoration.color, Colors.white);
      expect(
        (receivedDecoration.border! as Border).top.color,
        const Color(0xFF064635).withValues(alpha: .28),
      );
      expect(find.byIcon(Icons.auto_awesome_rounded), findsOneWidget);
      expect(find.byTooltip('Copy reply'), findsOneWidget);
      expect(find.byTooltip('Clear chat'), findsOneWidget);

      await tester.tap(find.byTooltip('Clear chat'));
      await tester.pumpAndSettle();
      expect(assistantBubbleFinder, findsNothing);
      expect(find.text('How can I help?'), findsOneWidget);

      await showAssistant(Brightness.dark);
      final darkBubble = tester.widget<Container>(assistantBubbleFinder);
      expect(
        (darkBubble.decoration as BoxDecoration).color,
        Theme.of(tester.element(assistantBubbleFinder))
            .colorScheme
            .surfaceContainerHigh,
      );
    },
  );

  test('terms acceptance metadata survives account serialization', () {
    final acceptedAt = DateTime.utc(2026, 12, 21, 12);
    final account = UserAccount(
      id: 'account-1',
      username: 'testuser',
      fullName: 'Test User',
      occupation: 'Tester',
      email: 'test@example.com',
      passwordHash: 'hash',
      passwordSalt: 'salt',
      termsVersion: 'Version 1.0',
      termsAcceptedAt: acceptedAt,
      createdAt: acceptedAt,
      updatedAt: acceptedAt,
    );

    final restored = UserAccount.fromMap(account.toMap());
    expect(restored.termsVersion, 'Version 1.0');
    expect(restored.termsAcceptedAt, acceptedAt);
  });

  testWidgets(
    'Suggestions repeats the risk disclaimer above and below content',
    (tester) async {
      final palette = ThemeController.builtInPresets['Emerald Green']!;
      final snapshot = FinanceSuggestionSnapshot(
        monthlyIncome: 5000,
        monthlyExpense: 1200,
        remainingBalance: 2400,
        categorySpending: const {'Food': 700},
        budget: null,
        activeMandates: const [],
        holdings: const [],
        investmentActivityCount: 0,
      );
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: buildAppTheme(palette, Brightness.light),
          home: SuggestionsScreen(
            palette: palette,
            snapshot: snapshot,
            currency: '₹',
            onOpenBudget: () {},
            onOpenAutopay: () {},
            onOpenCategory: (_) {},
            onOpenTransactions: () {},
            onOpenTerms: () {},
            loadHistoricalTrends: () async => [
              HistoricalMarketTrend(
                assetType: 'Gold',
                startDate: DateTime(2025, 12, 21),
                endDate: DateTime(2026, 12, 21),
                changePercent: 4.2,
                source: 'Test fixture',
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Build a mindful-spending habit'), findsOneWidget);
      await tester.tap(find.text('Grow Money'));
      await tester.pumpAndSettle();

      expect(find.text('Stocks'), findsOneWidget);
      expect(find.textContaining('Gold: +4.2%'), findsOneWidget);
      expect(find.text('Source: Test fixture'), findsOneWidget);
      expect(
        find.textContaining(
          'not forecasts, expected returns, or a recommendation',
        ),
        findsOneWidget,
      );
      final disclaimerFinder = find.text(
        'Investments are subject to market risk. All suggestions in MyMoney are for informational and educational purposes only—they do not constitute financial advice or guarantee any returns. Please do your own research or consult a SEBI-registered / qualified financial advisor before investing.',
      );
      expect(disclaimerFinder, findsNWidgets(2));
      final plannerFinder = find.text(
        'Smart Allocation Planner (Based on Your Live Balance)',
      );
      expect(plannerFinder, findsOneWidget);
      expect(
        tester.getTopLeft(disclaimerFinder.first).dy,
        lessThan(tester.getTopLeft(plannerFinder).dy),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Save More formats Indian currency and offers adjustable tips', (
    tester,
  ) async {
    final palette = ThemeController.builtInPresets['Emerald Green']!;
    final snapshot = FinanceSuggestionSnapshot(
      monthlyIncome: 112200,
      monthlyExpense: 49099,
      remainingBalance: 147297,
      categorySpending: const {'Food': 4910},
      budget: null,
      activeMandates: const [],
      holdings: const [],
      investmentActivityCount: 0,
    );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildAppTheme(palette, Brightness.light),
        home: SuggestionsScreen(
          palette: palette,
          snapshot: snapshot,
          currency: '₹',
          onOpenBudget: () {},
          onOpenAutopay: () {},
          onOpenCategory: (_) {},
          onOpenTransactions: () {},
          onOpenTerms: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('₹1,12,200'), findsOneWidget);
    expect(find.textContaining('₹49,099'), findsAtLeastNWidgets(1));
    expect(find.textContaining('₹4,910'), findsOneWidget);
    expect(find.textContaining('₹1,47,297'), findsAtLeastNWidgets(1));
    expect(find.widgetWithText(ChoiceChip, '5%'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, '10%'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, '15%'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, '20%'), findsOneWidget);
  });

  testWidgets('Save More tips can be completed, dismissed, and opened', (
    tester,
  ) async {
    final palette = ThemeController.builtInPresets['Emerald Green']!;
    final snapshot = FinanceSuggestionSnapshot(
      monthlyIncome: 5000,
      monthlyExpense: 1200,
      remainingBalance: 2400,
      categorySpending: const {'Food': 700},
      budget: null,
      activeMandates: const [],
      holdings: const [],
      investmentActivityCount: 0,
    );
    String? openedCategory;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildAppTheme(palette, Brightness.light),
        home: SuggestionsScreen(
          palette: palette,
          snapshot: snapshot,
          currency: '₹',
          onOpenBudget: () {},
          onOpenAutopay: () {},
          onOpenCategory: (category) => openedCategory = category,
          onOpenTransactions: () {},
          onOpenTerms: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    final reviewButton = find.text('Review category');
    await tester.ensureVisible(reviewButton);
    await tester.tap(reviewButton);
    expect(openedCategory, 'Food');

    final markDoneButton = find.text('Mark done');
    await tester.ensureVisible(markDoneButton);
    await tester.tap(markDoneButton);
    await tester.pumpAndSettle();
    expect(find.text('Done'), findsOneWidget);

    final dismissButton = find.text('Dismiss');
    await tester.ensureVisible(dismissButton);
    await tester.tap(dismissButton);
    await tester.pumpAndSettle();
    expect(find.text('Review Food'), findsNothing);
  });

  testWidgets('Grow Money cards expand and terms link navigates', (
    tester,
  ) async {
    final palette = ThemeController.builtInPresets['Emerald Green']!;
    final snapshot = FinanceSuggestionSnapshot(
      monthlyIncome: 5000,
      monthlyExpense: 1200,
      remainingBalance: 2400,
      categorySpending: const {'Food': 700},
      budget: null,
      activeMandates: const [],
      holdings: const [],
      investmentActivityCount: 0,
    );
    var openedTerms = false;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildAppTheme(palette, Brightness.light),
        home: SuggestionsScreen(
          palette: palette,
          snapshot: snapshot,
          currency: '₹',
          onOpenBudget: () {},
          onOpenAutopay: () {},
          onOpenCategory: (_) {},
          onOpenTransactions: () {},
          onOpenTerms: () => openedTerms = true,
          loadHistoricalTrends: () async => const [],
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Grow Money'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Investments are subject to market risk'),
      findsAtLeastNWidgets(1),
    );
    final stocks = find.text('Stocks');
    await tester.ensureVisible(stocks);
    await tester.tap(stocks);
    await tester.pumpAndSettle();
    expect(find.text('How it works'), findsOneWidget);
    expect(find.text('Your Snapshot for Stocks'), findsOneWidget);
    expect(find.text('Key checklist before investing'), findsOneWidget);

    final terms = find.text('Read Terms & Risk Disclosure');
    await tester.ensureVisible(terms);
    await tester.tap(terms);
    expect(openedTerms, isTrue);
  });

  testWidgets('Historical price refresh shows progress and feedback', (
    tester,
  ) async {
    final palette = ThemeController.builtInPresets['Emerald Green']!;
    final snapshot = FinanceSuggestionSnapshot(
      monthlyIncome: 5000,
      monthlyExpense: 1200,
      remainingBalance: 2400,
      categorySpending: const {'Food': 700},
      budget: null,
      activeMandates: const [],
      holdings: const [],
      investmentActivityCount: 0,
    );
    final reloads = <Completer<List<HistoricalMarketTrend>>>[];
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildAppTheme(palette, Brightness.light),
        home: Scaffold(
          body: SuggestionsScreen(
            palette: palette,
            snapshot: snapshot,
            currency: '₹',
            onOpenBudget: () {},
            onOpenAutopay: () {},
            onOpenCategory: (_) {},
            onOpenTransactions: () {},
            onOpenTerms: () {},
            loadHistoricalTrends: () {
              final completer = Completer<List<HistoricalMarketTrend>>();
              reloads.add(completer);
              return completer.future;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Grow Money'));
    await tester.pump();
    expect(reloads, hasLength(1));
    expect(find.byType(LinearProgressIndicator), findsAtLeastNWidgets(1));
    reloads.first.complete(const []);
    await tester.pumpAndSettle();

    final refreshButton = find.text('Refresh historical prices');
    await tester.ensureVisible(refreshButton);
    await tester.tap(refreshButton);
    await tester.pump();
    expect(reloads, hasLength(2));
    expect(find.byType(LinearProgressIndicator), findsAtLeastNWidgets(1));

    reloads.last.complete(const []);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('No historical prices are available yet'),
      findsOneWidget,
    );
  });

  testWidgets('Feedback form keeps profile email opt-in and private', (
    tester,
  ) async {
    final acceptedAt = DateTime.utc(2026, 12, 21);
    final account = UserAccount(
      id: 'feedback-user',
      username: 'testuser',
      fullName: 'Test User',
      occupation: 'Tester',
      email: 'test@example.com',
      passwordHash: 'hash',
      passwordSalt: 'salt',
      createdAt: acceptedAt,
      updatedAt: acceptedAt,
    );
    final palette = ThemeController.builtInPresets['Emerald Green']!;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildAppTheme(palette, Brightness.light),
        home: FeedbackScreen(account: account, palette: palette),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bug Report'), findsOneWidget);
    expect(find.text('Optional rating'), findsOneWidget);
    expect(find.text('test@example.com'), findsNothing);
    final toggle = find.byType(SwitchListTile);
    await tester.scrollUntilVisible(
      toggle,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsNWidgets(3));
    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).last)
          .controller!
          .text,
      'test@example.com',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Terms screen shows beta and financial-risk disclosures', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const TermsAndConditionsScreen(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Terms & Conditions'), findsAtLeastNWidgets(1));
    expect(
      find.textContaining('active development and beta testing'),
      findsOneWidget,
    );
    expect(
      find.textContaining('not a SEBI-registered investment adviser'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.textContaining('maximum extent permitted by applicable law'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('maximum extent permitted by applicable law'),
      findsOneWidget,
    );
  });
}
