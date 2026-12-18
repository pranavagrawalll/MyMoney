import 'dart:math' as math;

class RefundRecord {
  final String id;
  final String source;
  final String reason;
  final double expectedAmount;
  final DateTime blockedDate;
  final double annualInterestRate;
  final String interestSource;
  final DateTime? receivedDate;
  final double? actualReceivedAmount;
  final String status; // 'pending' | 'received'
  final String? notes;

  const RefundRecord({
    required this.id,
    required this.source,
    required this.reason,
    required this.expectedAmount,
    required this.blockedDate,
    this.annualInterestRate = 6.0,
    this.interestSource = 'Indicative standard rate (editable)',
    this.receivedDate,
    this.actualReceivedAmount,
    this.status = 'pending',
    this.notes,
  });

  bool get isReceived => status == 'received' && receivedDate != null;

  int daysBlocked({DateTime? asOf}) {
    final end = receivedDate ?? asOf ?? DateTime.now();
    final startDay = DateTime(
      blockedDate.year,
      blockedDate.month,
      blockedDate.day,
    );
    final endDay = DateTime(end.year, end.month, end.day);
    return math.max(0, endDay.difference(startDay).inDays);
  }

  /// Estimated simple interest / opportunity cost accrued while blocked.
  double estimatedInterest({DateTime? asOf}) {
    final days = daysBlocked(asOf: asOf);
    if (days <= 0 || expectedAmount <= 0 || annualInterestRate <= 0) return 0.0;
    return expectedAmount * (annualInterestRate / 100.0) * (days / 365.0);
  }

  double finalExpectedAmount({DateTime? asOf}) =>
      expectedAmount + estimatedInterest(asOf: asOf);

  /// Difference vs expected + estimated interest (positive = bonus, negative = shortfall).
  double? differenceVsExpectedWithInterest({DateTime? asOf}) {
    if (actualReceivedAmount == null) return null;
    return actualReceivedAmount! - finalExpectedAmount(asOf: asOf);
  }

  /// Difference vs principal only.
  double? differenceVsPrincipal() {
    if (actualReceivedAmount == null) return null;
    return actualReceivedAmount! - expectedAmount;
  }

  RefundRecord copyWith({
    String? source,
    String? reason,
    double? expectedAmount,
    DateTime? blockedDate,
    double? annualInterestRate,
    String? interestSource,
    DateTime? receivedDate,
    double? actualReceivedAmount,
    String? status,
    String? notes,
  }) {
    return RefundRecord(
      id: id,
      source: source ?? this.source,
      reason: reason ?? this.reason,
      expectedAmount: expectedAmount ?? this.expectedAmount,
      blockedDate: blockedDate ?? this.blockedDate,
      annualInterestRate: annualInterestRate ?? this.annualInterestRate,
      interestSource: interestSource ?? this.interestSource,
      receivedDate: receivedDate ?? this.receivedDate,
      actualReceivedAmount: actualReceivedAmount ?? this.actualReceivedAmount,
      status: status ?? this.status,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toMap() {
    final now = DateTime.now().toIso8601String();
    return {
      'id': id,
      'source': source,
      'reason': reason,
      'expected_amount': expectedAmount,
      'blocked_date': blockedDate.toIso8601String(),
      'annual_interest_rate': annualInterestRate,
      'interest_source': interestSource,
      'received_date': receivedDate?.toIso8601String(),
      'actual_received_amount': actualReceivedAmount,
      'status': status,
      'notes': notes,
      'created_at': now,
      'updated_at': now,
    };
  }

  factory RefundRecord.fromMap(Map<String, dynamic> map) {
    return RefundRecord(
      id: map['id'] as String,
      source: map['source'] as String,
      reason: map['reason'] as String,
      expectedAmount: (map['expected_amount'] as num).toDouble(),
      blockedDate: DateTime.parse(map['blocked_date'] as String),
      annualInterestRate:
          (map['annual_interest_rate'] as num?)?.toDouble() ?? 6.0,
      interestSource:
          map['interest_source'] as String? ??
          'Indicative standard rate (editable)',
      receivedDate: map['received_date'] == null
          ? null
          : DateTime.tryParse(map['received_date'] as String),
      actualReceivedAmount: (map['actual_received_amount'] as num?)?.toDouble(),
      status: map['status'] as String? ?? 'pending',
      notes: map['notes'] as String?,
    );
  }
}

class RefundPortfolioSummary {
  final double totalExpected;
  final int totalDaysBlocked;
  final double totalReceived;
  final double totalEstimatedInterest;
  final double totalDifference;
  final int pendingCount;
  final int receivedCount;

  const RefundPortfolioSummary({
    required this.totalExpected,
    required this.totalDaysBlocked,
    required this.totalReceived,
    required this.totalEstimatedInterest,
    required this.totalDifference,
    required this.pendingCount,
    required this.receivedCount,
  });

  factory RefundPortfolioSummary.fromRecords(
    List<RefundRecord> records, {
    DateTime? asOf,
  }) {
    var expected = 0.0;
    var days = 0;
    var received = 0.0;
    var interest = 0.0;
    var difference = 0.0;
    var pending = 0;
    var settled = 0;

    for (final r in records) {
      expected += r.expectedAmount;
      days += r.daysBlocked(asOf: asOf);
      interest += r.estimatedInterest(asOf: asOf);
      if (r.isReceived && r.actualReceivedAmount != null) {
        settled++;
        received += r.actualReceivedAmount!;
        difference += r.differenceVsExpectedWithInterest(asOf: asOf) ?? 0.0;
      } else {
        pending++;
      }
    }

    return RefundPortfolioSummary(
      totalExpected: expected,
      totalDaysBlocked: days,
      totalReceived: received,
      totalEstimatedInterest: interest,
      totalDifference: difference,
      pendingCount: pending,
      receivedCount: settled,
    );
  }
}
