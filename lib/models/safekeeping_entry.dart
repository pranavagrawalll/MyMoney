enum SafekeepingDirection { given, taken }

class SafekeepingEntry {
  final String id;
  final String counterparty;
  final SafekeepingDirection direction;
  final double amount;
  final DateTime date;
  final String? notes;
  final bool isReturned;
  final String? accountId;

  const SafekeepingEntry({
    required this.id,
    required this.counterparty,
    required this.direction,
    required this.amount,
    required this.date,
    this.notes,
    this.isReturned = false,
    this.accountId,
  });

  double get principalAmount => amount;
  double get interestRate => 0.0;
  double get finalAmount => amount;

  SafekeepingEntry copyWith({
    String? counterparty,
    SafekeepingDirection? direction,
    double? amount,
    DateTime? date,
    String? notes,
    bool clearNotes = false,
    bool? isReturned,
    String? accountId,
    bool clearAccountId = false,
  }) => SafekeepingEntry(
    id: id,
    counterparty: counterparty ?? this.counterparty,
    direction: direction ?? this.direction,
    amount: amount ?? this.amount,
    date: date ?? this.date,
    notes: clearNotes ? null : (notes ?? this.notes),
    isReturned: isReturned ?? this.isReturned,
    accountId: clearAccountId ? null : (accountId ?? this.accountId),
  );

  Map<String, Object?> toMap() {
    final now = DateTime.now().toUtc().toIso8601String();
    return {
      'id': id,
      'counterparty': counterparty.trim(),
      'direction': direction.name,
      'amount': amount,
      'entry_date': date.toIso8601String(),
      'notes': notes?.trim().isEmpty == true ? null : notes?.trim(),
      'status': isReturned ? 'returned' : 'open',
      'account_id': accountId,
      'created_at': now,
      'updated_at': now,
      'deleted_at': null,
    };
  }

  factory SafekeepingEntry.fromMap(Map<String, Object?> map) {
    return SafekeepingEntry(
      id: map['id'] as String,
      counterparty: map['counterparty'] as String,
      direction: SafekeepingDirection.values.byName(map['direction'] as String),
      amount: (map['amount'] as num).toDouble(),
      date: DateTime.parse(map['entry_date'] as String),
      notes: map['notes'] as String?,
      isReturned: map['status'] == 'returned',
      accountId: map['account_id'] as String?,
    );
  }
}
