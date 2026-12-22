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
    final rawCategory = FinanceNewsText.clean(
      map['category']?.toString() ?? 'Finance',
    );
    return FinanceNewsItem(
      headline: headline,
      summary: cleanSummary,
      source: cleanSource,
      publishedAt: publishedAt.toLocal(),
      category: normalizeCategory(rawCategory),
      url: url,
    );
  }

  /// Normalizes upstream/cached category labels into the current 4 filter buckets.
  static String normalizeCategory(String raw) {
    final key = raw.toLowerCase().trim();
    if (key.contains('scam') || key.contains('fraud') || key.contains('phish')) {
      return 'Scam Alerts';
    }
    if (key.contains('cyber') ||
        key.contains('breach') ||
        key.contains('attack') ||
        key.contains('security') ||
        key.contains('outage')) {
      return 'Cyber Crime';
    }
    if (key.contains('rbi') || key.contains('sebi') || key.contains('policy')) {
      return 'RBI & Policy';
    }
    return 'Finance';
  }

  /// Short badge label shown inside compact news cards.
  String get badgeLabel => switch (category) {
    'Scam Alerts' => 'Scam Alert',
    'Cyber Crime' => 'Cyber',
    'RBI & Policy' => 'RBI & Policy',
    _ => 'Finance',
  };

  /// Deduplicates by URL and normalized headline, then ranks recent real-life
  /// scam, cyber-crime, and everyday finance stories prominently in `All`.
  static List<FinanceNewsItem> deduplicateAndRank(
    List<FinanceNewsItem> items,
  ) {
    final byUrl = <String, FinanceNewsItem>{};
    final byHeadline = <String, FinanceNewsItem>{};

    for (final item in items) {
      final urlKey = item.url.toString().toLowerCase().trim();
      final headKey = _normalize(item.headline);
      final existingUrl = byUrl[urlKey];
      if (existingUrl != null &&
          !item.publishedAt.isAfter(existingUrl.publishedAt)) {
        continue;
      }
      final existingHead = headKey.isEmpty ? null : byHeadline[headKey];
      if (existingHead != null &&
          !item.publishedAt.isAfter(existingHead.publishedAt)) {
        continue;
      }
      if (existingHead != null) {
        byUrl.remove(existingHead.url.toString().toLowerCase().trim());
      }
      byUrl[urlKey] = item;
      if (headKey.isNotEmpty) byHeadline[headKey] = item;
    }

    int categoryWeight(String category) => switch (category) {
      'Scam Alerts' => 3,
      'Cyber Crime' => 2,
      'Finance' => 1,
      _ => 0,
    };

    final deduped = byUrl.values.toList();
    // Sort by recency with a gentle boost (6h/tier) so fresh scam & cyber stories
    // surface prominently without burying breaking official RBI circulars.
    deduped.sort((a, b) {
      final aScore =
          a.publishedAt.millisecondsSinceEpoch +
          categoryWeight(a.category) * const Duration(hours: 6).inMilliseconds;
      final bScore =
          b.publishedAt.millisecondsSinceEpoch +
          categoryWeight(b.category) * const Duration(hours: 6).inMilliseconds;
      return bScore.compareTo(aScore);
    });
    return deduped;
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
