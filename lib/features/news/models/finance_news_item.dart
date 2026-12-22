import 'package:mymoney/features/news/models/finance_news_text.dart';

class FinanceNewsItem {
  final String headline;
  final String summary;
  final String source;
  final DateTime publishedAt;
  final String category;
  final Uri url;

  const FinanceNewsItem({
    required this.headline,
    required this.summary,
    required this.source,
    required this.publishedAt,
    required this.category,
    required this.url,
  });

  factory FinanceNewsItem.fromMap(Map<String, dynamic> map) {
    final url = Uri.tryParse((map['url'] ?? map['link'])?.toString() ?? '');
    final publishedAt = DateTime.tryParse(
      (map['publishedAt'] ?? map['published_at'])?.toString() ?? '',
    );
    final headline = FinanceNewsText.clean(
      (map['headline'] ?? map['title'])?.toString() ?? '',
    );
    final source = FinanceNewsText.clean(
      (map['source'] ?? map['publisher'])?.toString() ?? 'Finance news',
    );
    final summary = FinanceNewsText.clean(
      (map['summary'] ?? map['description'])?.toString() ?? '',
    );
    if (url == null ||
        url.scheme != 'https' ||
        url.host.isEmpty ||
        url.userInfo.isNotEmpty ||
        publishedAt == null ||
        headline.isEmpty) {
      throw const FormatException('Invalid finance news item.');
    }
    final cleanSource = source.isEmpty ? 'Finance news' : source;
    final cleanSummary =
        summary.isEmpty || _normalize(summary) == _normalize(headline)
        ? 'Tap Read to open the full story on $cleanSource.'
        : summary;
    return FinanceNewsItem(
      headline: headline,
      summary: cleanSummary,
      source: cleanSource,
      publishedAt: publishedAt.toLocal(),
      category: FinanceNewsText.clean(map['category']?.toString() ?? 'Markets'),
      url: url,
    );
  }

  Map<String, Object?> toMap() => {
    'headline': headline,
    'summary': summary,
    'source': source,
    'publishedAt': publishedAt.toUtc().toIso8601String(),
    'category': category,
    'url': url.toString(),
  };

  static String _normalize(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}
