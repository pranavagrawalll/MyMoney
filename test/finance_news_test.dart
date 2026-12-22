import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mymoney/features/news/models/finance_news_item.dart';
import 'package:mymoney/features/news/services/finance_news_preferences.dart';
import 'package:mymoney/features/news/widgets/finance_news_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Finance News shows a back button only on a pushed route', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      MaterialApp(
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

    expect(find.byIcon(Icons.arrow_back), findsNothing);
    await tester.tap(find.text('Open Finance News'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.arrow_back), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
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
}
