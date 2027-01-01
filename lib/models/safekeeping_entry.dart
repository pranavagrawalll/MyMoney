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
  final String? linkedMemberName;
  final String? linkedMemberIdentifier;
  final String linkedMemberStatus;

  const SafekeepingEntry({
    required this.id,
    required this.counterparty,
    required this.direction,
    required this.amount,
    required this.date,
    this.notes,
    this.isReturned = false,
    this.accountId,
    this.linkedMemberName,
    this.linkedMemberIdentifier,
    this.linkedMemberStatus = 'none',
  });

  bool get hasLinkedMember =>
      linkedMemberIdentifier != null &&
      linkedMemberIdentifier!.trim().isNotEmpty;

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
    String? linkedMemberName,
    String? linkedMemberIdentifier,
    String? linkedMemberStatus,
  }) => SafekeepingEntry(
    id: id,
    counterparty: counterparty ?? this.counterparty,
    direction: direction ?? this.direction,
    amount: amount ?? this.amount,
    date: date ?? this.date,
    notes: clearNotes ? null : (notes ?? this.notes),
    isReturned: isReturned ?? this.isReturned,
    accountId: clearAccountId ? null : (accountId ?? this.accountId),
    linkedMemberName: linkedMemberName ?? this.linkedMemberName,
    linkedMemberIdentifier:
        linkedMemberIdentifier ?? this.linkedMemberIdentifier,
    linkedMemberStatus: linkedMemberStatus ?? this.linkedMemberStatus,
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
      'linked_member_name': linkedMemberName,
      'linked_member_identifier': linkedMemberIdentifier,
      'linked_member_status': linkedMemberStatus,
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
      linkedMemberName: map['linked_member_name'] as String?,
      linkedMemberIdentifier: map['linked_member_identifier'] as String?,
      linkedMemberStatus:
          (map['linked_member_status'] as String?) ?? 'none',
    );
  }
}
