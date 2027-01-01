import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/offers/data/card_catalog_data.dart';
import 'package:mymoney/features/offers/widgets/card_offers_screen.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/screens/terms_and_conditions_screen.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/utils/fuzzy_search.dart';
import 'package:mymoney/widgets/app_global_search.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrap(Widget child, {Locale locale = const Locale('en')}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    theme: ThemeData(useMaterial3: true),
    home: Scaffold(body: child),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('FuzzySearch', () {
    test('handles insertions, deletions, substitutions, and transpositions', () {
      expect(FuzzySearch.matches(query: 'bugdet', fields: ['Budget Planner']), isTrue);
      expect(FuzzySearch.matches(query: 'budgt', fields: ['Budget Planner']), isTrue);
      expect(FuzzySearch.matches(query: 'buudget', fields: ['Budget Planner']), isTrue);
      expect(FuzzySearch.matches(query: 'invstmnt', fields: ['Investment Portfolio']), isTrue);
      expect(FuzzySearch.matches(query: 'transfr', fields: ['Transfers']), isTrue);
      expect(FuzzySearch.matches(query: 'hfdc', fields: ['HDFC Regalia Gold']), isTrue);
      expect(FuzzySearch.matches(query: 'rupya', fields: ['RuPay Credit']), isTrue);
      expect(FuzzySearch.matches(query: 'zzzzqqq', fields: ['Budget Planner']), isFalse);
    });

    test('ranks exact matches above fuzzy matches', () {
      final results = FuzzySearch.filterAndRank<String>(
        query: 'budget',
        items: const ['Budgt Misc', 'Budget Planner', 'Bugdet Tips'],
        fieldsOf: (s) => [s],
      );
      expect(results.first, 'Budget Planner');
      expect(results.length, 3);
    });

    testWidgets('queryMyMoneyApp finds sections, accounts, and transactions with typos', (tester) async {
      late AppLocalizations l10n;
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) {
              l10n = AppLocalizations.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      final hits = queryMyMoneyApp(
        query: 'emergncy',
        localizations: l10n,
        transactions: [
          Transaction(
            id: 't1',
            accountId: 'a1',
            accountName: 'HDFC Card',
            title: 'Swiggy Dinner',
            category: 'Food',
            method: 'Credit Card',
            amount: 420,
            isIncome: false,
            date: DateTime(2026, 12, 20),
          ),
        ],
        accounts: const [
          FinanceAccount(
            id: 'a1',
            name: 'HDFC Card',
            type: 'Card',
            balance: 5000,
          ),
        ],
      );
      expect(hits.any((h) => h.subSectionHint == 'Emergency'), isTrue);

      final txHits = queryMyMoneyApp(
        query: 'swigy dinnr',
        localizations: l10n,
        transactions: [
          Transaction(
            id: 't1',
            accountId: 'a1',
            accountName: 'HDFC Card',
            title: 'Swiggy Dinner',
            category: 'Food',
            method: 'Credit Card',
            amount: 420,
            isIncome: false,
            date: DateTime(2026, 12, 20),
          ),
        ],
        accounts: const [],
      );
      expect(txHits.any((h) => h.title == 'Swiggy Dinner'), isTrue);
    });
  });

  group('TermsAndConditionsScreen lawyer-review banner removed', () {
    for (final locale in const [Locale('en'), Locale('hi'), Locale('mr')]) {
      testWidgets('no lawyer-review warning in ${locale.languageCode}', (tester) async {
        await tester.pumpWidget(
          _wrap(const TermsAndConditionsScreen(), locale: locale),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('legal advocate'), findsNothing);
        expect(find.textContaining('Non-Legal-Advice Notice'), findsNothing);
        expect(find.textContaining('वकील'), findsNothing);
        expect(find.textContaining('वकिलाकडून'), findsNothing);
      });
    }
  });

  group('Expanded Card Catalog & CardOffersScreen', () {
    test('includes broad Indian banks and all major networks', () {
      expect(kCardNetworks, containsAll(['Visa', 'Mastercard', 'RuPay', 'Amex', 'Diners Club']));

      final banks = kIndianCardBanks;
      expect(banks, isNot(contains('HDFC Bank')));
      for (final requiredBank in const [
        'ICICI Bank',
        'SBI Card',
        'Axis Bank',
        'Kotak Mahindra Bank',
        'IndusInd Bank',
        'Yes Bank',
        'IDFC FIRST Bank',
        'Bank of Baroda',
        'Punjab National Bank (PNB)',
        'Canara Bank',
        'Union Bank of India',
        'Federal Bank',
        'RBL Bank',
        'AU Small Finance Bank',
        'HSBC',
        'American Express',
        'Citibank / Partner',
      ]) {
        expect(banks, contains(requiredBank), reason: 'Missing $requiredBank');
      }
      expect(kIndianCardCatalog.any((c) => c.cardType == 'Debit'), isTrue);
      expect(kIndianCardCatalog.any((c) => c.category == 'Student'), isTrue);
      expect(kIndianCardCatalog.any((c) => c.category == 'Fuel'), isTrue);
    });

    testWidgets('filters catalog by network and typo-tolerant search', (tester) async {
      tester.view.physicalSize = const Size(1000, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _wrap(
          CardOffersScreen(
            palette: ThemeController.builtInPresets['Emerald Green']!,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const ValueKey('card_net_rupay')));
      await tester.tap(find.byKey(const ValueKey('card_net_rupay')));
      await tester.pumpAndSettle();

      expect(find.text('ICICI Coral RuPay'), findsOneWidget);
      expect(find.text('Amex Platinum Travel'), findsNothing);

      // Search with typo "bpcl octne"
      await tester.ensureVisible(find.byKey(const ValueKey('card_catalog_search_input')));
      await tester.enterText(
        find.byKey(const ValueKey('card_catalog_search_input')),
        'bpcl octne',
      );
      await tester.pumpAndSettle();
      expect(find.text('SBI BPCL Octane'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
