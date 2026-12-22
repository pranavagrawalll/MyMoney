import 'dart:convert';
import 'dart:math' as math;

class RefundRecord {
  static const String typeGeneral = 'general';
  static const String typeDuplicateCharge = 'duplicate_charge';
  static const int defaultDuplicateEtaDays = 7;

  static final RegExp _metaMarkerRegex = RegExp(
    r'\n?<!--mm_dup:(\{.*?\})-->',
    dotAll: true,
  );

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
  final String refundType; // 'general' | 'duplicate_charge'
  final String? sourceTransactionId;
  final DateTime? expectedEtaDate;
  final String? utrRef;
  final String? detectionSource; // 'auto_detect' | 'manual' | 'upi_sms_merge'
  final String? duplicateGroupId;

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
    this.refundType = typeGeneral,
    this.sourceTransactionId,
    this.expectedEtaDate,
    this.utrRef,
    this.detectionSource,
    this.duplicateGroupId,
  });

  bool get isReceived => status == 'received' && receivedDate != null;

  bool get isDuplicateCharge => refundType == typeDuplicateCharge;

  /// Clean notes text with any internal sync metadata marker removed.
  String? get displayNotes {
    final raw = notes;
    if (raw == null || raw.isEmpty) return null;
    final stripped = raw.replaceAll(_metaMarkerRegex, '').trim();
    return stripped.isEmpty ? null : stripped;
  }

  /// Expected refund ETA (defaults to 7 days after blockedDate for duplicates).
  DateTime get effectiveEtaDate =>
      expectedEtaDate ??
      blockedDate.add(const Duration(days: defaultDuplicateEtaDays));

  bool isOverdue({DateTime? asOf}) {
    if (isReceived || !isDuplicateCharge) return false;
    final now = asOf ?? DateTime.now();
    final etaDay = DateTime(
      effectiveEtaDate.year,
      effectiveEtaDate.month,
      effectiveEtaDate.day,
    );
    final nowDay = DateTime(now.year, now.month, now.day);
    return nowDay.isAfter(etaDay);
  }

  int daysOverdue({DateTime? asOf}) {
    if (!isOverdue(asOf: asOf)) return 0;
    final now = asOf ?? DateTime.now();
    final etaDay = DateTime(
      effectiveEtaDate.year,
      effectiveEtaDate.month,
      effectiveEtaDate.day,
    );
    final nowDay = DateTime(now.year, now.month, now.day);
    return math.max(0, nowDay.difference(etaDay).inDays);
  }

  int daysUntilEta({DateTime? asOf}) {
    if (isReceived) return 0;
    final now = asOf ?? DateTime.now();
    final etaDay = DateTime(
      effectiveEtaDate.year,
      effectiveEtaDate.month,
      effectiveEtaDate.day,
    );
    final nowDay = DateTime(now.year, now.month, now.day);
    return etaDay.difference(nowDay).inDays;
  }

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
    String? refundType,
    String? sourceTransactionId,
    DateTime? expectedEtaDate,
    String? utrRef,
    String? detectionSource,
    String? duplicateGroupId,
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
      refundType: refundType ?? this.refundType,
      sourceTransactionId: sourceTransactionId ?? this.sourceTransactionId,
      expectedEtaDate: expectedEtaDate ?? this.expectedEtaDate,
      utrRef: utrRef ?? this.utrRef,
      detectionSource: detectionSource ?? this.detectionSource,
      duplicateGroupId: duplicateGroupId ?? this.duplicateGroupId,
    );
  }

  /// Embeds duplicate metadata inside `notes` as a hidden marker so existing
  /// Supabase `refund_trackers` rows sync cleanly without remote schema errors.
  String? _encodeNotesWithMeta() {
    final clean = displayNotes;
    if (!isDuplicateCharge &&
        sourceTransactionId == null &&
        expectedEtaDate == null &&
        utrRef == null &&
        detectionSource == null &&
        duplicateGroupId == null) {
      return clean;
    }
    final meta = <String, dynamic>{
      't': refundType,
      if (sourceTransactionId != null) 'tx': sourceTransactionId,
      if (expectedEtaDate != null) 'eta': expectedEtaDate!.toIso8601String(),
      if (utrRef != null && utrRef!.isNotEmpty) 'utr': utrRef,
      if (detectionSource != null) 'src': detectionSource,
      if (duplicateGroupId != null) 'grp': duplicateGroupId,
    };
    final marker = '<!--mm_dup:${jsonEncode(meta)}-->';
    return clean == null ? marker : '$clean\n$marker';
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
      'notes': _encodeNotesWithMeta(),
      'refund_type': refundType,
      'source_transaction_id': sourceTransactionId,
      'expected_eta_date': expectedEtaDate?.toIso8601String(),
      'utr_ref': utrRef,
      'detection_source': detectionSource,
      'duplicate_group_id': duplicateGroupId,
      'created_at': now,
      'updated_at': now,
    };
  }

  factory RefundRecord.fromMap(Map<String, dynamic> map) {
    final rawNotes = map['notes'] as String?;
    Map<String, dynamic>? noteMeta;
    if (rawNotes != null && rawNotes.contains('<!--mm_dup:')) {
      final m = _metaMarkerRegex.firstMatch(rawNotes);
      if (m != null) {
        try {
          final decoded = jsonDecode(m.group(1)!);
          if (decoded is Map<String, dynamic>) {
            noteMeta = decoded;
          }
        } catch (_) {}
      }
    }

    final rawType =
        (map['refund_type'] as String?) ??
        (noteMeta?['t'] as String?) ??
        typeGeneral;
    final rawEta =
        (map['expected_eta_date'] as String?) ??
        (noteMeta?['eta'] as String?);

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
      notes: rawNotes,
      refundType: rawType,
      sourceTransactionId:
          (map['source_transaction_id'] as String?) ??
          (noteMeta?['tx'] as String?),
      expectedEtaDate: rawEta == null ? null : DateTime.tryParse(rawEta),
      utrRef:
          (map['utr_ref'] as String?) ?? (noteMeta?['utr'] as String?),
      detectionSource:
          (map['detection_source'] as String?) ?? (noteMeta?['src'] as String?),
      duplicateGroupId:
          (map['duplicate_group_id'] as String?) ??
          (noteMeta?['grp'] as String?),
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

class DuplicateRefundMonthlySummary {
  final int year;
  final int month;
  final int duplicateEventCount;
  final int totalEntries;
  final double totalExtraDeducted;
  final double refundReceivedAmount;
  final int refundReceivedCount;
  final double pendingRefundAmount;
  final int pendingRefundCount;
  final int overdueCount;
  final DateTime? earliestPendingEta;

  const DuplicateRefundMonthlySummary({
    required this.year,
    required this.month,
    required this.duplicateEventCount,
    required this.totalEntries,
    required this.totalExtraDeducted,
    required this.refundReceivedAmount,
    required this.refundReceivedCount,
    required this.pendingRefundAmount,
    required this.pendingRefundCount,
    required this.overdueCount,
    this.earliestPendingEta,
  });

  factory DuplicateRefundMonthlySummary.fromRecords(
    List<RefundRecord> records, {
    DateTime? asOf,
  }) {
    final now = asOf ?? DateTime.now();
    final monthDuplicates = records
        .where(
          (r) =>
              r.isDuplicateCharge &&
              r.blockedDate.year == now.year &&
              r.blockedDate.month == now.month,
        )
        .toList();

    final events = <String>{};
    var totalExtra = 0.0;
    var receivedAmt = 0.0;
    var receivedCount = 0;
    var pendingAmt = 0.0;
    var pendingCount = 0;
    var overdueCount = 0;
    DateTime? earliestEta;

    for (final r in monthDuplicates) {
      events.add(r.duplicateGroupId ?? r.id);
      totalExtra += r.expectedAmount;
      if (r.isReceived) {
        receivedCount++;
        receivedAmt += r.actualReceivedAmount ?? r.expectedAmount;
      } else {
        pendingCount++;
        pendingAmt += r.expectedAmount;
        if (r.isOverdue(asOf: now)) {
          overdueCount++;
        }
        final eta = r.effectiveEtaDate;
        if (earliestEta == null || eta.isBefore(earliestEta)) {
          earliestEta = eta;
        }
      }
    }

    return DuplicateRefundMonthlySummary(
      year: now.year,
      month: now.month,
      duplicateEventCount: events.length,
      totalEntries: monthDuplicates.length,
      totalExtraDeducted: totalExtra,
      refundReceivedAmount: receivedAmt,
      refundReceivedCount: receivedCount,
      pendingRefundAmount: pendingAmt,
      pendingRefundCount: pendingCount,
      overdueCount: overdueCount,
      earliestPendingEta: earliestEta,
    );
  }
}
