import 'package:mymoney/models/category_rule.dart';
import 'package:mymoney/models/finance_transaction.dart';

class RecategorizeSuggestion {
  final FinanceTransaction transaction;
  final String cleanedPayee;
  final String suggestedCategory;
  final List<String> suggestedTags;
  final String reason;

  const RecategorizeSuggestion({
    required this.transaction,
    required this.cleanedPayee,
    required this.suggestedCategory,
    required this.suggestedTags,
    required this.reason,
  });
}

/// Unified Smart Rules & AI Categorization Engine:
/// - Cleans messy UPI/IMPS/NEFT strings into readable merchant names.
/// - Matches user-defined regex/prefix/contains rules first (highest priority).
/// - Falls back to smart keyword/heuristic categorization & tagging.
class SmartRulesEngine {
  const SmartRulesEngine._();

  static final List<({RegExp pattern, String category, List<String> tags, String label})>
  _builtInRules = [
    (
      pattern: RegExp(r'\b(swiggy|zomato|eatsure|dominos|pizza|mcdonald|kfc|starbucks|cafe|chai|restaurant|biryani|bakery)\b', caseSensitive: false),
      category: 'Food',
      tags: ['dining'],
      label: 'Food keyword',
    ),
    (
      pattern: RegExp(r'\b(dmart|bigbasket|blinkit|zepto|instamart|grocery|supermarket|kirana|reliance fresh|milk)\b', caseSensitive: false),
      category: 'Groceries',
      tags: ['groceries'],
      label: 'Grocery keyword',
    ),
    (
      pattern: RegExp(r'\b(uber|ola|rapido|metro|irctc|train|flight|indigo|makemytrip|redbus|auto|cab)\b', caseSensitive: false),
      category: 'Travel',
      tags: ['commute'],
      label: 'Travel keyword',
    ),
    (
      pattern: RegExp(r'\b(petrol|diesel|fuel|hpcl|bpcl|indianoil|iocl|shell|ev charge)\b', caseSensitive: false),
      category: 'Fuel',
      tags: ['vehicle'],
      label: 'Fuel keyword',
    ),
    (
      pattern: RegExp(r'\b(amazon|flipkart|myntra|ajio|meesho|nykaa|croma|decathlon|shopping)\b', caseSensitive: false),
      category: 'Shopping',
      tags: ['shopping'],
      label: 'Shopping keyword',
    ),
    (
      pattern: RegExp(r'\b(apollo|medplus|1mg|pharmeasy|pharmacy|hospital|clinic|doctor|lab|diagnostic|health)\b', caseSensitive: false),
      category: 'Health',
      tags: ['medical'],
      label: 'Health keyword',
    ),
    (
      pattern: RegExp(r'\b(airtel|jio|vi|vodafone|bsnl|bescom|mseb|tata power|electricity|water bill|broadband|wifi|recharge|gas)\b', caseSensitive: false),
      category: 'Bills',
      tags: ['utility'],
      label: 'Utility bill keyword',
    ),
    (
      pattern: RegExp(r'\b(netflix|spotify|hotstar|prime video|youtube|apple\.com|google play|subscription)\b', caseSensitive: false),
      category: 'Entertainment',
      tags: ['subscription'],
      label: 'Subscription keyword',
    ),
    (
      pattern: RegExp(r'\b(salary|payroll|stipend|dividend|interest credit|cashback|refund)\b', caseSensitive: false),
      category: 'Income',
      tags: ['inflow'],
      label: 'Income keyword',
    ),
    (
      pattern: RegExp(r'\b(zerodha|groww|upstox|kuvera|coin|mutual fund|sip|nps|ppf|gold)\b', caseSensitive: false),
      category: 'Investment',
      tags: ['investment'],
      label: 'Investment keyword',
    ),
    (
      pattern: RegExp(r'\b(rent|landlord|society|maintenance|brokerage)\b', caseSensitive: false),
      category: 'Rent',
      tags: ['housing'],
      label: 'Housing keyword',
    ),
    (
      pattern: RegExp(r'\b(udemy|coursera|school|college|tuition|books|exam|fees)\b', caseSensitive: false),
      category: 'Education',
      tags: ['learning'],
      label: 'Education keyword',
    ),
  ];

  /// Normalizes messy UPI / bank merchant descriptions into crisp titles.
  /// Example: `UPI/DR/429812345/SWIGGY@ICICI/Food Order` -> `Swiggy`
  static String cleanPayeeName(String raw) {
    var s = raw.trim();
    if (s.isEmpty) return 'Unknown Merchant';

    // Handle UPI slash-separated formats (e.g. UPI/DR/123456/SWIGGY@OKAXIS/...)
    if (s.contains('/')) {
      final parts = s
          .split('/')
          .map((p) => p.trim())
          .where((p) => p.isNotEmpty)
          .toList();
      final filtered = parts.where((p) {
        final u = p.toUpperCase();
        if (u == 'UPI' ||
            u == 'DR' ||
            u == 'CR' ||
            u == 'IMPS' ||
            u == 'NEFT' ||
            u == 'RTGS' ||
            u == 'POS' ||
            u == 'PAY' ||
            u == 'PAYMENT' ||
            u == 'PAID TO') {
          return false;
        }
        // Skip pure numeric reference IDs / UTRs
        if (RegExp(r'^\d{5,}$').hasMatch(p)) return false;
        if (RegExp(r'^[A-Z]{4}\d{7}$').hasMatch(u)) return false; // IFSC
        return true;
      }).toList();
      if (filtered.isNotEmpty) {
        s = filtered.first;
      }
    }

    // Strip VPA handle suffixes like @okaxis, @ybl, @paytm, @icici
    s = s.replaceAll(RegExp(r'@[a-zA-Z0-9._-]+'), ' ');
    // Strip common prefixes
    s = s.replaceAll(
      RegExp(r'^(UPI[\-\s]*|POS[\-\s]*|IMPS[\-\s]*|NEFT[\-\s]*|ACH[\-\s]*|PYTM[\-\s]*)', caseSensitive: false),
      '',
    );
    // Strip trailing/standalone long numeric refs and asterisks
    s = s.replaceAll(RegExp(r'\*+'), ' ');
    s = s.replaceAll(RegExp(r'\b\d{5,}\b'), ' ');
    s = s.replaceAll(RegExp(r'[_\-]+'), ' ');
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();

    if (s.isEmpty) return raw.trim();

    return s
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) {
          if (w.length <= 2 && w.toUpperCase() == w) return w.toUpperCase();
          return '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}';
        })
        .join(' ');
  }

  /// Suggests a category, tags, and match rationale using custom rules first,
  /// then built-in AI/keyword heuristics.
  static ({String category, List<String> tags, String reason}) suggest({
    required String text,
    List<CategoryRule> customRules = const [],
    bool isIncome = false,
  }) {
    final cleaned = cleanPayeeName(text);
    final combined = '$cleaned $text';

    // 1. Custom user rules sorted by priority
    final sorted = customRules.where((r) => r.isEnabled).toList()
      ..sort((a, b) => b.priority.compareTo(a.priority));
    for (final rule in sorted) {
      if (rule.matches(text) || rule.matches(cleaned)) {
        return (
          category: rule.category,
          tags: rule.tags,
          reason: 'Custom rule "${rule.pattern}"',
        );
      }
    }

    // 2. Built-in smart heuristics
    for (final r in _builtInRules) {
      if (r.pattern.hasMatch(combined)) {
        if (isIncome && r.category != 'Income') continue;
        return (
          category: r.category,
          tags: r.tags,
          reason: r.label,
        );
      }
    }

    return (
      category: isIncome ? 'Income' : 'Other',
      tags: const [],
      reason: 'Default',
    );
  }

  /// Scans past transactions and returns only items whose cleaned payee name,
  /// category, or tags would meaningfully improve.
  static List<RecategorizeSuggestion> analyzeTransactions({
    required List<FinanceTransaction> transactions,
    required List<CategoryRule> customRules,
  }) {
    final suggestions = <RecategorizeSuggestion>[];
    for (final tx in transactions) {
      final raw = '${tx.title} ${tx.description ?? ''}';
      final cleaned = cleanPayeeName(tx.title);
      final match = suggest(
        text: raw,
        customRules: customRules,
        isIncome: tx.isIncome,
      );
      final categoryChanged =
          match.category != 'Other' && match.category != tx.category;
      final payeeChanged = cleaned != tx.title && cleaned.length >= 2;
      final tagsChanged =
          match.tags.isNotEmpty &&
          (tx.tags == null || tx.tags!.trim().isEmpty);

      if (categoryChanged || payeeChanged || tagsChanged) {
        suggestions.add(
          RecategorizeSuggestion(
            transaction: tx,
            cleanedPayee: cleaned,
            suggestedCategory:
                match.category != 'Other' ? match.category : tx.category,
            suggestedTags: match.tags,
            reason: match.reason,
          ),
        );
      }
    }
    return suggestions;
  }
}
