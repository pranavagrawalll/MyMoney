class TransactionSplit {
  final String id;
  final String transactionId;
  final String label;
  final String category;
  final List<String> tags;
  final double amount;

  const TransactionSplit({
    required this.id,
    required this.transactionId,
    required this.label,
    required this.category,
    this.tags = const [],
    required this.amount,
  });

  String get tagsSerialized =>
      tags.map((t) => t.trim()).where((t) => t.isNotEmpty).join(',');

  Map<String, dynamic> toMap() => {
    'id': id,
    'transaction_id': transactionId,
    'label': label,
    'category': category,
    'tags': tagsSerialized.isEmpty ? null : tagsSerialized,
    'amount': amount,
    'created_at': DateTime.now().toIso8601String(),
  };

  factory TransactionSplit.fromMap(Map<String, dynamic> map) {
    final rawTags = map['tags']?.toString() ?? '';
    return TransactionSplit(
      id: map['id'] as String,
      transactionId: map['transaction_id'] as String,
      label: map['label'] as String,
      category: map['category'] as String,
      tags: rawTags
          .split(',')
          .map((t) => t.trim())
          .where((t) => t.isNotEmpty)
          .toList(),
      amount: (map['amount'] as num).toDouble(),
    );
  }

  /// Validates that non-empty split items are positive and sum cleanly to
  /// [transactionTotal] within a 1-paise floating point tolerance.
  static String? validateSplits({
    required double transactionTotal,
    required List<TransactionSplit> splits,
  }) {
    if (splits.isEmpty) return 'Add at least one split item.';
    var sum = 0.0;
    for (final s in splits) {
      if (s.label.trim().isEmpty) return 'Every split item needs a label.';
      if (s.category.trim().isEmpty) return 'Every split item needs a category.';
      if (!s.amount.isFinite || s.amount <= 0) {
        return 'Split amounts must be greater than zero.';
      }
      sum += s.amount;
    }
    final diff = (sum - transactionTotal).abs();
    if (diff > 0.01) {
      final remaining = transactionTotal - sum;
      return remaining > 0
          ? 'Splits are short by ₹${remaining.toStringAsFixed(2)}.'
          : 'Splits exceed total by ₹${(-remaining).toStringAsFixed(2)}.';
    }
    return null;
  }
}
