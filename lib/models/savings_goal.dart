class SavingsGoal {
  const SavingsGoal({
    required this.id,
    required this.name,
    required this.targetAmount,
    required this.savedAmount,
    required this.createdAt,
    required this.updatedAt,
    this.targetDate,
  });

  final String id;
  final String name;
  final double targetAmount;
  final double savedAmount;
  final DateTime? targetDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  double get progress =>
      targetAmount <= 0 ? 0 : (savedAmount / targetAmount).clamp(0.0, 1.0);

  double get remaining => (targetAmount - savedAmount).clamp(0.0, targetAmount);

  factory SavingsGoal.fromMap(Map<String, Object?> map) => SavingsGoal(
    id: map['id'] as String,
    name: map['name'] as String,
    targetAmount: (map['target_amount'] as num).toDouble(),
    savedAmount: (map['saved_amount'] as num).toDouble(),
    targetDate: DateTime.tryParse(map['target_date'] as String? ?? ''),
    createdAt: DateTime.parse(map['created_at'] as String),
    updatedAt: DateTime.parse(map['updated_at'] as String),
  );
}
