enum RuleMatchType { contains, prefix, regex }

class CategoryRule {
  final String id;
  final String pattern;
  final RuleMatchType matchType;
  final String category;
  final List<String> tags;
  final int priority;
  final bool isEnabled;

  const CategoryRule({
    required this.id,
    required this.pattern,
    this.matchType = RuleMatchType.contains,
    required this.category,
    this.tags = const [],
    this.priority = 0,
    this.isEnabled = true,
  });

  bool matches(String input) {
    if (!isEnabled || pattern.trim().isEmpty) return false;
    final cleanInput = input.trim();
    final p = pattern.trim();
    switch (matchType) {
      case RuleMatchType.contains:
        final needle = p.replaceAll('*', '').toLowerCase();
        return needle.isNotEmpty && cleanInput.toLowerCase().contains(needle);
      case RuleMatchType.prefix:
        final needle = p.replaceAll('*', '').toLowerCase();
        return needle.isNotEmpty && cleanInput.toLowerCase().startsWith(needle);
      case RuleMatchType.regex:
        try {
          return RegExp(p, caseSensitive: false).hasMatch(cleanInput);
        } catch (_) {
          return false;
        }
    }
  }

  Map<String, dynamic> toMap() {
    final now = DateTime.now().toIso8601String();
    return {
      'id': id,
      'pattern': pattern,
      'match_type': switch (matchType) {
        RuleMatchType.contains => 'contains',
        RuleMatchType.prefix => 'prefix',
        RuleMatchType.regex => 'regex',
      },
      'category': category,
      'tags': tags.isEmpty ? null : tags.join(','),
      'priority': priority,
      'is_enabled': isEnabled ? 1 : 0,
      'created_at': now,
      'updated_at': now,
    };
  }

  factory CategoryRule.fromMap(Map<String, dynamic> map) {
    final rawType = (map['match_type']?.toString() ?? 'contains').toLowerCase();
    final rawTags = map['tags']?.toString() ?? '';
    return CategoryRule(
      id: map['id'] as String,
      pattern: map['pattern'] as String,
      matchType: switch (rawType) {
        'prefix' => RuleMatchType.prefix,
        'regex' => RuleMatchType.regex,
        _ => RuleMatchType.contains,
      },
      category: map['category'] as String,
      tags: rawTags
          .split(',')
          .map((t) => t.trim())
          .where((t) => t.isNotEmpty)
          .toList(),
      priority: (map['priority'] as num?)?.toInt() ?? 0,
      isEnabled: ((map['is_enabled'] as num?)?.toInt() ?? 1) == 1,
    );
  }
}
