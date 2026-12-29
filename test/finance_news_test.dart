import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mymoney/features/news/models/finance_news_item.dart';
import 'package:mymoney/features/news/services/finance_news_preferences.dart';
import 'package:mymoney/features/news/widgets/finance_news_screen.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Finance News shows a back button only on a pushed route', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const Scaffold(body: FinanceNewsScreen()),
                  ),
                ),
                child: const Text('Open Finance News'),
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
    await tester.tap(find.text('Open Finance News'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Open Finance News'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('Finance News preference persists independently per account', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = FinanceNewsPreferences.instance;

    await preferences.load(accountId: 'news-user-a');
    expect(preferences.enabled, isFalse);

    await preferences.setEnabled(true, accountId: 'news-user-a');
    expect(preferences.enabled, isTrue);

    await preferences.load(accountId: 'news-user-b');
    expect(preferences.enabled, isFalse);

    await preferences.load(accountId: 'news-user-a');
    expect(preferences.enabled, isTrue);
    expect(await preferences.profileSettingsForSync('news-user-a'), {
      'finance_news_enabled': true,
    });
  });

  test('news cards reject non-HTTPS publisher links', () {
    expect(
      () => FinanceNewsItem.fromMap({
        'headline': 'Test story',
        'summary': 'Summary',
        'source': 'Publisher',
        'publishedAt': '2026-12-22T00:00:00Z',
        'category': 'Markets',
        'url': 'http://example.com/story',
      }),
      throwsFormatException,
    );
  });

  test('normalizes legacy categories and deduplicates/ranks stories', () {
    final now = DateTime.utc(2026, 12, 22, 12, 0);
    final scam = FinanceNewsItem.fromMap({
      'headline': 'Digital arrest scam alert issued for UPI users',
      'summary': 'Police warn against fake CBI video calls.',
      'source': 'Safety Desk',
      'publishedAt': now.subtract(const Duration(hours: 2)).toIso8601String(),
      'category': 'Scam & Fraud Alerts',
      'url': 'https://example.com/scam-1',
    });
    final scamDup = FinanceNewsItem.fromMap({
      'headline': 'Digital arrest scam alert issued for UPI users!',
      'summary': 'Duplicate headline from another feed.',
      'source': 'Mirror Feed',
      'publishedAt': now.subtract(const Duration(hours: 3)).toIso8601String(),
      'category': 'Scam Alerts',
      'url': 'https://example.com/scam-mirror',
    });
    final cyber = FinanceNewsItem.fromMap({
      'headline': 'Bank payment outage hits evening UPI transfers',
      'summary': 'Temporary disruption resolved after two hours.',
      'source': 'Tech Desk',
      'publishedAt': now.subtract(const Duration(hours: 1)).toIso8601String(),
      'category': 'Cyberattacks & Security',
      'url': 'https://example.com/cyber-1',
    });
    final finance = FinanceNewsItem.fromMap({
      'headline': 'Credit card reward rules updated for utility bills',
      'summary': 'Check monthly caps before paying.',
      'source': 'Money Desk',
      'publishedAt': now.subtract(const Duration(hours: 1)).toIso8601String(),
      'category': 'Markets',
      'url': 'https://example.com/finance-1',
    });
    final policy = FinanceNewsItem.fromMap({
      'headline': 'RBI releases updated circular on digital lending',
      'summary': 'Official regulatory update for lenders.',
      'source': 'RBI',
      'publishedAt': now.toIso8601String(),
      'category': 'RBI / Policy',
      'url': 'https://example.com/rbi-1',
    });

    expect(scam.category, 'Scam Alerts');
    expect(scam.badgeLabel, 'Scam Alert');
    expect(cyber.category, 'Cyber Crime');
    expect(cyber.badgeLabel, 'Cyber');
    expect(finance.category, 'Finance');
    expect(finance.badgeLabel, 'Finance');
    expect(policy.category, 'RBI & Policy');

    final ranked = FinanceNewsItem.deduplicateAndRank([
      policy,
      scamDup,
      finance,
      cyber,
      scam,
    ]);
    expect(ranked.length, 4);
    expect(ranked.first.category, 'Scam Alerts');
    expect(ranked.last.category, 'RBI & Policy');
  });

  testWidgets(
    'filters all 5 categories and renders quick cards with zero overflow at 360px',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      SharedPreferences.setMockInitialValues({});
      await FinanceNewsPreferences.instance.load(accountId: null);
      await FinanceNewsPreferences.instance.setEnabled(true, accountId: null);

      final now = DateTime.now();
      final items = [
        FinanceNewsItem(
          headline: 'Digital arrest scam: fake police video calls target senior citizens',
          summary: 'Never transfer money under threat on a video call; hang up and verify via official helpline.',
          source: 'Cyber Safety India',
          publishedAt: now.subtract(const Duration(hours: 1)),
          category: 'Scam Alerts',
          url: Uri.parse('https://example.com/scam'),
        ),
        FinanceNewsItem(
          headline: 'Major fintech vendor reports credential breach',
          summary:
              'Affected users are advised to rotate passwords and enable 2FA.',
          source: 'SecWatch',
          publishedAt: now.subtract(const Duration(hours: 2)),
          category: 'Cyber Crime',
          url: Uri.parse('https://example.com/cyber'),
        ),
        FinanceNewsItem(
          headline: 'New UPI autopay reminder rule starts next month',
          summary: 'Banks must alert customers before recurring debits.',
          source: 'Daily Money',
          publishedAt: now.subtract(const Duration(hours: 3)),
          category: 'Finance',
          url: Uri.parse('https://example.com/finance'),
        ),
        FinanceNewsItem(
          headline: 'RBI publishes quarterly monetary policy statement',
          summary: 'Key benchmark rates remain unchanged this cycle.',
          source: 'Reserve Bank of India',
          publishedAt: now.subtract(const Duration(hours: 4)),
          category: 'RBI & Policy',
          url: Uri.parse('https://example.com/rbi'),
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: FinanceNewsScreen(initialItems: items)),
        ),
      );
      await tester.pumpAndSettle();

      // Verify all 5 category filter chips exist.
      for (final chip in [
        'All',
        'Scam Alerts',
        'Cyber Crime',
        'Finance',
        'RBI & Policy',
      ]) {
        expect(find.widgetWithText(FilterChip, chip), findsOneWidget);
      }

      // All feed shows all 4 cards.
      expect(find.textContaining('Digital arrest scam'), findsOneWidget);
      expect(find.textContaining('credential breach'), findsOneWidget);
      expect(find.textContaining('UPI autopay reminder'), findsOneWidget);
      expect(find.textContaining('monetary policy statement'), findsOneWidget);

      // Filter to Scam Alerts.
      final scamChip = find.widgetWithText(FilterChip, 'Scam Alerts');
      await tester.ensureVisible(scamChip);
      await tester.pumpAndSettle();
      await tester.tap(scamChip);
      await tester.pumpAndSettle();
      expect(find.textContaining('Digital arrest scam'), findsOneWidget);
      expect(find.textContaining('credential breach'), findsNothing);
      expect(find.textContaining('monetary policy statement'), findsNothing);

      // Filter to Cyber Crime.
      final cyberChip = find.widgetWithText(FilterChip, 'Cyber Crime');
      await tester.ensureVisible(cyberChip);
      await tester.pumpAndSettle();
      await tester.tap(cyberChip);
      await tester.pumpAndSettle();
      expect(find.textContaining('credential breach'), findsOneWidget);
      expect(find.textContaining('Digital arrest scam'), findsNothing);

      // Filter to Finance.
      final financeChip = find.widgetWithText(FilterChip, 'Finance');
      await tester.ensureVisible(financeChip);
      await tester.pumpAndSettle();
      await tester.tap(financeChip);
      await tester.pumpAndSettle();
      expect(find.textContaining('UPI autopay reminder'), findsOneWidget);
      expect(find.textContaining('credential breach'), findsNothing);

      // Filter to RBI & Policy.
      final rbiChip = find.widgetWithText(FilterChip, 'RBI & Policy');
      await tester.ensureVisible(rbiChip);
      await tester.pumpAndSettle();
      await tester.tap(rbiChip);
      await tester.pumpAndSettle();
      expect(find.textContaining('monetary policy statement'), findsOneWidget);
      expect(find.textContaining('Digital arrest scam'), findsNothing);

      expect(tester.takeException(), isNull);
    },
  );
}
