import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/news/models/finance_news_item.dart';
import 'package:mymoney/features/news/models/finance_news_text.dart';
import 'package:mymoney/features/suggestions/models/finance_personalized_suggestion.dart';
import 'package:mymoney/features/suggestions/models/finance_suggestion_snapshot.dart';
import 'package:mymoney/features/suggestions/models/smart_allocation_plan.dart';
import 'package:mymoney/models/investment_transaction.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/screens/transactions_screen.dart';
import 'package:mymoney/services/copper_benchmark_service.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/utils/transaction_selection_logic.dart';
import 'package:mymoney/widgets/transaction_tile.dart';

void main() {
  group('transaction selection state', () {
    testWidgets('deselect all keeps selection mode and checkboxes visible', (
      tester,
    ) async {
      final transactions = [
        Transaction(
          id: 'one',
          accountId: null,
          title: 'Lunch',
          category: 'Food',
          method: 'UPI',
          amount: 100,
          isIncome: false,
          date: DateTime(2026, 12, 21),
        ),
        Transaction(
          id: 'two',
          accountId: null,
          title: 'Bus',
          category: 'Transport',
          method: 'Cash',
          amount: 50,
          isIncome: false,
          date: DateTime(2026, 12, 20),
        ),
      ];
      final palette = ThemeController.builtInPresets['Emerald Green']!;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: buildAppTheme(palette, Brightness.light),
          home: Scaffold(
            body: TransactionsScreen(
              allTransactions: transactions,
              palette: palette,
              isLoading: false,
              loadError: null,
              onRetry: () {},
              onImportStatement: () {},
              onTransfer: () {},
              onAddTransaction: () {},
              onEditEmergency: (_) async {},
              onDeleteTransaction: (_) async {},
              onDeleteManyTransactions: (_) async {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final firstTile = find.byWidgetPredicate(
        (widget) => widget is TransactionTile && widget.transaction.id == 'one',
      );
      await tester.longPress(firstTile);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Select all'));
      await tester.pumpAndSettle();
      expect(find.text('Deselect all'), findsOneWidget);

      await tester.tap(find.text('Deselect all'));
      await tester.pumpAndSettle();

      expect(find.text('Select all'), findsOneWidget);
      expect(find.byType(Checkbox), findsNWidgets(2));
      expect(find.byTooltip('Cancel selection'), findsOneWidget);
    });

    test(
      'selects visible rows then deselects when all visible are selected',
      () {
        final selected = <String>{'off-screen'};

        final allSelected = TransactionSelectionLogic.toggleVisible(
          selectedIds: selected,
          visibleIds: const ['one', 'two'],
        );
        expect(allSelected, {'one', 'two'});
        expect(
          TransactionSelectionLogic.toggleVisible(
            selectedIds: allSelected,
            visibleIds: const ['one', 'two'],
          ),
          isEmpty,
        );
      },
    );

    test('all-selected state is based only on selectable visible rows', () {
      expect(
        TransactionSelectionLogic.areAllVisibleSelected(
          selectedIds: {'one', 'off-screen'},
          visibleIds: const ['one', 'two'],
        ),
        isFalse,
      );
      expect(
        TransactionSelectionLogic.areAllVisibleSelected(
          selectedIds: {'one', 'two', 'off-screen'},
          visibleIds: const ['one', 'two'],
        ),
        isTrue,
      );
      expect(
        TransactionSelectionLogic.areAllVisibleSelected(
          selectedIds: {'one'},
          visibleIds: const [],
        ),
        isFalse,
      );
    });
  });

  test('news text strips anchor HTML, URLs and decodes common entities', () {
    expect(
      FinanceNewsText.clean(
        '<![CDATA[&lt;a href=&quot;https://news.example/story?a=1&amp;b=2&quot;&gt;Read &#39;more&#39;&nbsp;now&lt;/a&gt;]]>',
      ),
      "Read 'more' now",
    );
  });

  test(
    'news model replaces duplicate-link summaries and rejects empty items',
    () {
      final item = FinanceNewsItem.fromMap({
        'headline': 'Markets rise as investors await policy update',
        'summary': '''<![CDATA[<a href="https://news.google.com/story">Markets rise as investors await policy update</a>]]>''',
        'source': 'Business Standard',
        'publishedAt': '2026-12-22T08:30:00Z',
        'url': 'https://news.google.com/story',
      });
      expect(
        item.summary,
        'Tap Read to open the full story on Business Standard.',
      );
      expect(item.headline, isNot(contains('<')));
      expect(
        () => FinanceNewsItem.fromMap({
          'headline': '<a href="https://news.google.com/story"></a>',
          'summary': '',
          'source': 'Google News',
          'publishedAt': '2026-12-22T08:30:00Z',
          'url': 'https://news.google.com/story',
        }),
        throwsFormatException,
      );
    },
  );

  test(
    'personalized suggestions use recorded surplus and emergency balance',
    () {
      final snapshot = FinanceSuggestionSnapshot(
        monthlyIncome: 50000,
        monthlyExpense: 40000,
        remainingBalance: 60000,
        categorySpending: const {'Food': 16000, 'Transport': 4000},
        budget: null,
        activeMandates: const [],
        holdings: const <InvestmentHolding>[],
        investmentActivityCount: 0,
        loggedSpendingDays: 0,
      );

      final suggestions = FinancePersonalizedSuggestion.generate(
        snapshot,
        ageYears: 32,
      );

      expect(suggestions, isNotEmpty);
      expect(suggestions.join(' '), contains('monthly surplus'));
      expect(suggestions.join(' '), contains('Food'));
      expect(suggestions.join(' '), contains('emergency fund'));
      expect(suggestions.join(' '), contains('32'));
    },
  );

  test('Copper USD/tonne converts to INR/kg using USD/INR', () {
    expect(
      CopperBenchmarkService.calculateInrPerKg(11696, 92.19),
      closeTo(11696 * 92.19 / 1000, 0.001),
    );
  });

  test('Copper USD/lb futures convert to INR/kg using USD/INR', () {
    expect(
      CopperBenchmarkService.calculateInrPerKgFromUsdPerPound(4.5, 92.19),
      closeTo(4.5 * 2.20462262185 * 92.19, 0.001),
    );
    expect(
      CopperBenchmarkService.usdPerPoundToUsdPerTonne(4.5),
      closeTo(4.5 * 2204.62262185, 0.001),
    );
  });

  test(
    'smart allocation fully allocates ₹10,00,000 after emergency reserve',
    () {
      final plan = SmartAllocationPlan.calculate(
        amount: 1000000,
        monthlyExpenses: 50000,
        riskProfile: AllocationRiskProfile.balanced,
        timeHorizon: AllocationTimeHorizon.medium,
        prioritizeEmergencyBuffer: true,
        goldPricePerGram: 12000,
        silverPricePerGram: 100,
      );

      expect(plan.emergencyMonths, 4);
      expect(plan.emergencyFund, 200000);
      expect(plan.indexFunds + plan.largeCapStocks, greaterThan(0));
      expect(plan.allocatedTotal, closeTo(1000000, 0.001));
      expect(plan.percentageOf(plan.emergencyFund), 20);
      expect(plan.approximateGoldGrams, closeTo(plan.gold / 12000, 0.001));
      expect(plan.approximateSilverGrams, closeTo(plan.silver / 100, 0.001));
    },
  );

  test('smart allocation handles empty expenses and invalid amount/prices', () {
    final plan = SmartAllocationPlan.calculate(
      amount: -1,
      monthlyExpenses: 0,
      riskProfile: AllocationRiskProfile.growth,
      timeHorizon: AllocationTimeHorizon.short,
      goldPricePerGram: 0,
      silverPricePerGram: double.nan,
    );

    expect(plan.totalAmount, 0);
    expect(plan.emergencyFund, 0);
    expect(plan.allocatedTotal, 0);
    expect(plan.approximateGoldGrams, isNull);
    expect(plan.approximateSilverGrams, isNull);
  });

  test(
    'Copper parser accepts current European LME dates and grouped prices',
    () {
      final rows = CopperBenchmarkService().parseWestmetallRows('''
      <table>
        <tr><td>22.12.2026</td><td>11.696,50</td><td>11.950,00</td></tr>
        <tr><td>2026-12-21</td><td>11,702.25</td><td>11,960.00</td></tr>
      </table>
    ''');

      expect(rows, hasLength(2));
      expect(rows.first.date, DateTime(2026, 12, 22));
      expect(rows.first.cashUsdPerTonne, 11696.5);
      expect(rows.first.threeMonthUsdPerTonne, 11950);
      expect(rows.last.date, DateTime(2026, 12, 21));
    },
  );
}
