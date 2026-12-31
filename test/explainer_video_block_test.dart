import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/suggestions/models/asset_education_profile.dart';
import 'package:mymoney/features/suggestions/models/finance_suggestion_snapshot.dart';
import 'package:mymoney/features/suggestions/widgets/explainer_video_block.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/screens/suggestions_screen.dart';
import 'package:mymoney/theme/app_theme.dart';

void main() {
  group('AssetEducationProfile explainer video URLs', () {
    test('contains exact Supabase URLs for all 5 categories', () {
      final urlsByKind = {
        for (final profile in AssetEducationProfile.all)
          profile.kind: profile.explainerVideoUrl,
      };

      expect(urlsByKind, {
        AssetEducationKind.stocks:
            'https://sqfmybmrgkjygxnvwwyo.supabase.co/storage/v1/object/public/explainer-videos/stocks_explainer_v5_genz.mp4',
        AssetEducationKind.ipos:
            'https://sqfmybmrgkjygxnvwwyo.supabase.co/storage/v1/object/public/explainer-videos/ipos_explainer.mp4',
        AssetEducationKind.goldSilver:
            'https://sqfmybmrgkjygxnvwwyo.supabase.co/storage/v1/object/public/explainer-videos/gold_silver_explainer.mp4',
        AssetEducationKind.mutualIndexFunds:
            'https://sqfmybmrgkjygxnvwwyo.supabase.co/storage/v1/object/public/explainer-videos/mutual_funds_explainer.mp4',
        AssetEducationKind.fdsRds:
            'https://sqfmybmrgkjygxnvwwyo.supabase.co/storage/v1/object/public/explainer-videos/fds_rds_explainer.mp4',
      });
    });
  });

  testWidgets(
    'AssetExplainerVideoBlock is lazy-loaded and shows safe fallback on error',
    (tester) async {
      var factoryCalls = 0;
      const disclaimer = AssetEducationProfile.explainerVideoDisclaimer;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AssetExplainerVideoBlock(
              title: 'Stocks',
              videoUrl:
                  'https://sqfmybmrgkjygxnvwwyo.supabase.co/storage/v1/object/public/explainer-videos/stocks_explainer_v5_genz.mp4',
              disclaimer: disclaimer,
              accentColor: const Color(0xFF064635),
              controllerFactory: (uri) {
                factoryCalls++;
                throw Exception('Simulated unsupported codec');
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Must NOT create/stream any controller before user taps to open.
      expect(factoryCalls, 0);
      expect(find.text('Watch Stocks Explainer'), findsOneWidget);
      expect(find.text('9:16'), findsOneWidget);
      expect(find.text(disclaimer), findsOneWidget);

      // Tap to open dialog -> triggers lazy factory call and shows fallback.
      await tester.tap(find.text('Play video'));
      await tester.pumpAndSettle();

      expect(factoryCalls, 1);
      expect(find.text('Stocks · Explainer'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.text('Open in browser'), findsNothing);
      expect(find.text(disclaimer), findsNWidgets(2));

      // Retry invokes factory again.
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(factoryCalls, 2);

      // Close dialog cleanly.
      await tester.tap(find.byTooltip('Close video'));
      await tester.pumpAndSettle();
      expect(find.text('Stocks · Explainer'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'SuggestionsScreen shows explainer video block inside expanded cards',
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
            loadHistoricalTrends: () async => const [],
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Grow Money'));
      await tester.pumpAndSettle();

      // Expand Stocks card.
      final stocks = find.text('Stocks');
      await tester.ensureVisible(stocks);
      await tester.tap(stocks);
      await tester.pumpAndSettle();

      // Existing content + new explainer block + both disclaimers present.
      expect(find.text('Your Snapshot for Stocks'), findsOneWidget);
      expect(find.text('Watch Stocks Explainer'), findsOneWidget);
      expect(
        find.text(AssetEducationProfile.explainerVideoDisclaimer),
        findsOneWidget,
      );
      expect(find.text('How it works'), findsOneWidget);
      expect(find.text('Key checklist before investing'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
