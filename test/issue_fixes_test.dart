import 'package:flutter_test/flutter_test.dart';
import 'package:mymoney/features/news/models/finance_news_item.dart';
import 'package:mymoney/features/news/models/finance_news_text.dart';
import 'package:mymoney/features/suggestions/models/finance_personalized_suggestion.dart';
import 'package:mymoney/features/suggestions/models/finance_suggestion_snapshot.dart';
import 'package:mymoney/models/investment_transaction.dart';
import 'package:mymoney/services/copper_benchmark_service.dart';
import 'package:mymoney/utils/transaction_selection_logic.dart';

void main() {
  group('transaction selection state', () {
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
