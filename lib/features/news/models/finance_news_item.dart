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
    final url = Uri.tryParse(map['url']?.toString() ?? '');
    final publishedAt = DateTime.tryParse(map['publishedAt']?.toString() ?? '');
    if (url == null ||
        url.scheme != 'https' ||
        url.host.isEmpty ||
        publishedAt == null) {
      throw const FormatException('Invalid finance news item.');
    }
    return FinanceNewsItem(
      headline: map['headline']?.toString().trim() ?? '',
      summary: map['summary']?.toString().trim() ?? '',
      source: map['source']?.toString().trim() ?? 'Finance news',
      publishedAt: publishedAt.toLocal(),
      category: map['category']?.toString() ?? 'Markets',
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
}
