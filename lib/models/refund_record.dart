import 'dart:convert';
import 'dart:math' as math;

/// Transaction categories mapped to settlement deadlines under the
/// RBI Digital Payments – Customer Protection Directions, 2026
/// (`RBI/DPSS/2026-27/484`, effective Dec 24, 2026).
enum RbiTransactionType {
  // T + 1 calendar day
  upiP2p('upi_p2p', 1, 'UPI P2P Transfer'),
  imps('imps', 1, 'IMPS Transfer'),
  cardToCard('card_to_card', 1, 'Card-to-Card Transfer'),

  // T + 5 calendar days
  upiMerchant('upi_merchant', 5, 'UPI Merchant Payment'),
  atmCash('atm_cash', 5, 'ATM Cash Withdrawal'),
  cardPosEcom('card_pos_ecom', 5, 'Card PoS / E-commerce');

  final String storageKey;
  final int deadlineDays;
  final String displayLabel;

  const RbiTransactionType(
    this.storageKey,
    this.deadlineDays,
    this.displayLabel,
  );

  static RbiTransactionType? fromStorageKey(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    for (final value in RbiTransactionType.values) {
      if (value.storageKey == raw) return value;
    }
    return null;
  }
}

/// Lifecycle status of a refund under RBI Protection Mode.
enum RbiRefundStatus {
  withinDeadline,
  overdue,
  refundedOnTime,
  refundedLate,
}

class RefundRecord {
  static const String typeGeneral = 'general';
  static const String typeDuplicateCharge = 'duplicate_charge';
  static const int defaultDuplicateEtaDays = 7;
  static const double rbiDailyCompensationInr = 100.0;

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
  final RbiTransactionType? rbiTransactionType;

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
    this.rbiTransactionType,
  });

  bool get isReceived => status == 'received' && receivedDate != null;

  bool get isDuplicateCharge => refundType == typeDuplicateCharge;

  /// Whether this record is tracked under RBI Protection Mode guidelines.
  bool get isRbiTracked => rbiTransactionType != null;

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

  /// Expected refund before interest:
  /// - Standard Mode: `expectedAmount` (original blocked amount).
  /// - RBI Protection Mode: `expectedAmount + rbiEstimatedCompensation`
  ///   (no interest is added to Expected Refund).
  double effectiveExpectedRefund({DateTime? asOf}) {
    if (isRbiTracked) {
      return expectedAmount + rbiEstimatedCompensation(asOf: asOf);
    }
    return expectedAmount;
  }

  /// Final expected amount:
  /// - Standard Mode: `expectedAmount + estimatedInterest`.
  /// - RBI Protection Mode: `expectedAmount + rbiEstimatedCompensation`
  ///   (interest is NOT added into Expected Refund).
  double finalExpectedAmount({DateTime? asOf}) {
    if (isRbiTracked) {
      return effectiveExpectedRefund(asOf: asOf);
    }
    return expectedAmount + estimatedInterest(asOf: asOf);
  }

  /// Daily compound interest calculated on the increasing daily amount across
  /// the tracked period.
  ///
  /// For RBI-tracked entries, the principal starts at [expectedAmount] and
  /// grows by [rbiDailyCompensationInr] (`₹100/day`) for each overdue calendar
  /// day past the RBI settlement deadline (`T+1` or `T+5`). Interest compounds
  /// daily at `annualInterestRate / 100 / 365`.
  ///
  /// Safely returns `0.0` for non-positive/non-finite inputs.
  double compoundInterestOnIncreasingDailyAmount({DateTime? asOf}) {
    final days = daysBlocked(asOf: asOf);
    if (days <= 0 ||
        !expectedAmount.isFinite ||
        expectedAmount <= 0 ||
        !annualInterestRate.isFinite ||
        annualInterestRate <= 0) {
      return 0.0;
    }

    final dailyRate = (annualInterestRate / 100.0) / 365.0;
    if (!dailyRate.isFinite || dailyRate <= 0) return 0.0;

    final deadline = rbiTransactionType?.deadlineDays;
    var balance = expectedAmount;
    var principalWithComp = expectedAmount;

    for (var day = 1; day <= days; day++) {
      if (deadline != null && day > deadline) {
        balance += rbiDailyCompensationInr;
        principalWithComp += rbiDailyCompensationInr;
      }
      balance *= (1.0 + dailyRate);
      if (!balance.isFinite) return 0.0;
    }

    final interest = balance - principalWithComp;
    if (!interest.isFinite || interest < 0) return 0.0;
    return interest;
  }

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

  /// Calendar deadline days (`1` for T+1, `5` for T+5) if an RBI transaction
  /// type is assigned.
  int? get rbiDeadlineDays => rbiTransactionType?.deadlineDays;

  /// Calendar due date (`blockedDate + deadlineDays`) normalized to midnight,
  /// or `null` if no RBI transaction type is set.
  DateTime? get rbiDueDate {
    final days = rbiDeadlineDays;
    if (days == null) return null;
    final startDay = DateTime(
      blockedDate.year,
      blockedDate.month,
      blockedDate.day,
    );
    return DateTime(startDay.year, startDay.month, startDay.day + days);
  }

  /// Days remaining until the RBI due date (`0` = due today, negative = overdue).
  /// Returns `null` if no RBI transaction type is set.
  int? rbiDaysRemaining({DateTime? asOf}) {
    final due = rbiDueDate;
    if (due == null) return null;
    final ref = receivedDate ?? asOf ?? DateTime.now();
    final refDay = DateTime(ref.year, ref.month, ref.day);
    return due.difference(refDay).inDays;
  }

  /// Number of calendar days past the RBI due date.
  /// For unsettled refunds this compares `asOf` (or today) vs `rbiDueDate`.
  /// For settled refunds this compares `receivedDate` vs `rbiDueDate`.
  int rbiOverdueDays({DateTime? asOf}) {
    final remaining = rbiDaysRemaining(asOf: asOf);
    if (remaining == null || remaining >= 0) return 0;
    return -remaining;
  }

  /// Estimated delay compensation under RBI Directions 2026 (`overdueDays * ₹100`).
  double rbiEstimatedCompensation({DateTime? asOf}) {
    return rbiOverdueDays(asOf: asOf) * rbiDailyCompensationInr;
  }

  /// RBI Protection Mode status badge category, or `null` if no RBI
  /// transaction type is set on this refund.
  RbiRefundStatus? rbiStatus({DateTime? asOf}) {
    final due = rbiDueDate;
    if (due == null) return null;
    if (isReceived && receivedDate != null) {
      final recDay = DateTime(
        receivedDate!.year,
        receivedDate!.month,
        receivedDate!.day,
      );
      return recDay.isAfter(due)
          ? RbiRefundStatus.refundedLate
          : RbiRefundStatus.refundedOnTime;
    }
    final now = asOf ?? DateTime.now();
    final nowDay = DateTime(now.year, now.month, now.day);
    return nowDay.isAfter(due)
        ? RbiRefundStatus.overdue
        : RbiRefundStatus.withinDeadline;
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
    RbiTransactionType? rbiTransactionType,
    bool clearRbiTransactionType = false,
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
      rbiTransactionType: clearRbiTransactionType
          ? null
          : (rbiTransactionType ?? this.rbiTransactionType),
    );
  }

  /// Embeds duplicate and RBI metadata inside `notes` as a hidden marker so
  /// existing SQLite schemas and Supabase `refund_trackers` rows sync cleanly
  /// without remote schema errors or migration risk.
  String? _encodeNotesWithMeta() {
    final clean = displayNotes;
    if (!isDuplicateCharge &&
        sourceTransactionId == null &&
        expectedEtaDate == null &&
        utrRef == null &&
        detectionSource == null &&
        duplicateGroupId == null &&
        rbiTransactionType == null) {
      return clean;
    }
    final meta = <String, dynamic>{
      't': refundType,
      if (sourceTransactionId != null) 'tx': sourceTransactionId,
      if (expectedEtaDate != null) 'eta': expectedEtaDate!.toIso8601String(),
      if (utrRef != null && utrRef!.isNotEmpty) 'utr': utrRef,
      if (detectionSource != null) 'src': detectionSource,
      if (duplicateGroupId != null) 'grp': duplicateGroupId,
      if (rbiTransactionType != null) 'rbi': rbiTransactionType!.storageKey,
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
      rbiTransactionType: RbiTransactionType.fromStorageKey(
        (map['rbi_transaction_type'] as String?) ??
            (noteMeta?['rbi'] as String?),
      ),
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
      expected += r.effectiveExpectedRefund(asOf: asOf);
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

class RbiRefundSummary {
  final int trackedCount;
  final int untaggedCount;
  final int withinDeadlineCount;
  final int overdueCount;
  final int refundedOnTimeCount;
  final int refundedLateCount;
  final double totalEstimatedCompensation;
  final double activeOverdueCompensation;

  const RbiRefundSummary({
    required this.trackedCount,
    required this.untaggedCount,
    required this.withinDeadlineCount,
    required this.overdueCount,
    required this.refundedOnTimeCount,
    required this.refundedLateCount,
    required this.totalEstimatedCompensation,
    required this.activeOverdueCompensation,
  });

  factory RbiRefundSummary.fromRecords(
    List<RefundRecord> records, {
    DateTime? asOf,
  }) {
    var tracked = 0;
    var untagged = 0;
    var withinDeadline = 0;
    var overdue = 0;
    var onTime = 0;
    var late = 0;
    var totalComp = 0.0;
    var activeComp = 0.0;

    for (final r in records) {
      final status = r.rbiStatus(asOf: asOf);
      if (status == null) {
        untagged++;
        continue;
      }
      tracked++;
      final comp = r.rbiEstimatedCompensation(asOf: asOf);
      totalComp += comp;
      switch (status) {
        case RbiRefundStatus.withinDeadline:
          withinDeadline++;
          break;
        case RbiRefundStatus.overdue:
          overdue++;
          activeComp += comp;
          break;
        case RbiRefundStatus.refundedOnTime:
          onTime++;
          break;
        case RbiRefundStatus.refundedLate:
          late++;
          break;
      }
    }

    return RbiRefundSummary(
      trackedCount: tracked,
      untaggedCount: untagged,
      withinDeadlineCount: withinDeadline,
      overdueCount: overdue,
      refundedOnTimeCount: onTime,
      refundedLateCount: late,
      totalEstimatedCompensation: totalComp,
      activeOverdueCompensation: activeComp,
    );
  }
}
