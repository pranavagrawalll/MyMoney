import 'package:flutter_test/flutter_test.dart';
import 'package:mymoney/features/news/models/finance_news_item.dart';
import 'package:mymoney/features/news/services/finance_news_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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
