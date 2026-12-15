class FinanceAccount {
  final String id;
  final String name;
  final String type;
  final double balance;
  final String currency;

  const FinanceAccount({
    required this.id,
    required this.name,
    required this.type,
    required this.balance,
    this.currency = 'INR',
  });

  Map<String, dynamic> toMap() {
    final now = DateTime.now().toIso8601String();

    return {
      'id': id,
      'name': name,
      'type': type,
      'balance': balance,
      'currency': currency,
      'created_at': now,
      'updated_at': now,
    };
  }

  factory FinanceAccount.fromMap(Map<String, dynamic> map) {
    return FinanceAccount(
      id: map['id'] as String,
      name: map['name'] as String,
      type: map['type'] as String,
      balance: (map['balance'] as num).toDouble(),
      currency: map['currency'] as String? ?? 'INR',
    );
  }
}
