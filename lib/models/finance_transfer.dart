class FinanceTransfer {
  final String id;
  final String fromAccountId;
  final String toAccountId;
  final double amount;
  final DateTime date;
  final String? description;
  final DateTime? deletedAt;

  const FinanceTransfer({
    required this.id,
    required this.fromAccountId,
    required this.toAccountId,
    required this.amount,
    required this.date,
    this.description,
    this.deletedAt,
  });

  Map<String, dynamic> toMap() {
    final now = DateTime.now().toIso8601String();
    return {
      'id': id,
      'from_account_id': fromAccountId,
      'to_account_id': toAccountId,
      'amount': amount,
      'transfer_date': date.toIso8601String(),
      'description': description,
      'created_at': now,
      'updated_at': now,
      'sync_status': 'pending',
    };
  }

  factory FinanceTransfer.fromMap(Map<String, dynamic> map) {
    return FinanceTransfer(
      id: map['id'] as String,
      fromAccountId: map['from_account_id'] as String,
      toAccountId: map['to_account_id'] as String,
      amount: (map['amount'] as num).toDouble(),
      date: DateTime.parse(map['transfer_date'] as String),
      description: map['description'] as String?,
      deletedAt: map['deleted_at'] == null
          ? null
          : DateTime.tryParse(map['deleted_at'] as String),
    );
  }
}
