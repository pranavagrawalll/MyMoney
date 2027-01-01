import 'dart:math' as math;

import 'package:mymoney/utils/time_unit.dart';

enum LendingDirection { lent, borrowed }

enum LendingInterestType { none, simple, compound }

class LendingRepayment {
  final String id;
  final String lendingId;
  final double amount;
  final DateTime repaymentDate;
  final String? notes;
  final String? accountId;

  const LendingRepayment({
    required this.id,
    required this.lendingId,
    required this.amount,
    required this.repaymentDate,
    this.notes,
    this.accountId,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'lending_id': lendingId,
    'amount': amount,
    'repayment_date': repaymentDate.toIso8601String(),
    'notes': notes,
    'account_id': accountId,
    'created_at': DateTime.now().toIso8601String(),
  };

  factory LendingRepayment.fromMap(Map<String, dynamic> map) =>
      LendingRepayment(
        id: map['id'] as String,
        lendingId: map['lending_id'] as String,
        amount: (map['amount'] as num).toDouble(),
        repaymentDate: DateTime.parse(map['repayment_date'] as String),
        notes: map['notes'] as String?,
        accountId: map['account_id'] as String?,
      );
}

class LendingEntry {
  final String id;
  final String counterparty;
  final LendingDirection direction;
  final double principalAmount;
  final double interestRate; // annual %
  final LendingInterestType interestType;
  final DateTime startDate;
  final DateTime? dueDate;
  final int reminderDaysBefore;
  final String? lastAlertForDate;
  final String? notes;
  final bool isSettled;
  final String? accountId;
  final String? linkedMemberName;
  final String? linkedMemberIdentifier;
  final String linkedMemberStatus;
  final List<LendingRepayment> repayments;

  const LendingEntry({
    required this.id,
    required this.counterparty,
    required this.direction,
    required this.principalAmount,
    this.interestRate = 0,
    this.interestType = LendingInterestType.none,
    required this.startDate,
    this.dueDate,
    this.reminderDaysBefore = 3,
    this.lastAlertForDate,
    this.notes,
    this.isSettled = false,
    this.accountId,
    this.linkedMemberName,
    this.linkedMemberIdentifier,
    this.linkedMemberStatus = 'none',
    this.repayments = const [],
  });

  bool get hasLinkedMember =>
      linkedMemberIdentifier != null &&
      linkedMemberIdentifier!.trim().isNotEmpty;

  /// Duration in years used to calculate accrued interest up to [asOf]
  /// (or [dueDate] if provided and earlier/target calculation is requested).
  double accruedYears({DateTime? asOf}) {
    final target = asOf ?? dueDate ?? DateTime.now();
    final days = target.difference(startDate).inDays;
    if (days <= 0) return 0;
    return days / 365.0;
  }

  /// Auto-calculated simple or annual compound interest.
  double calculateInterest({DateTime? asOf}) {
    if (interestType == LendingInterestType.none || interestRate <= 0) {
      return 0;
    }
    final r = interestRate / 100.0;
    final t = accruedYears(asOf: asOf);
    if (t <= 0) return 0;
    if (interestType == LendingInterestType.simple) {
      return _round2(principalAmount * r * t);
    }
    // Annual compounding: A = P * (1 + r)^t
    final amount = principalAmount * math.pow(1 + r, t).toDouble();
    return _round2(amount - principalAmount);
  }

  double totalPayable({DateTime? asOf}) =>
      _round2(principalAmount + calculateInterest(asOf: asOf));

  double get totalRepaid =>
      _round2(repayments.fold<double>(0, (sum, r) => sum + r.amount));

  double remainingBalance({DateTime? asOf}) {
    final rem = totalPayable(asOf: asOf) - totalRepaid;
    return rem <= 0.01 ? 0 : _round2(rem);
  }

  double repaymentProgress({DateTime? asOf}) {
    final total = totalPayable(asOf: asOf);
    if (total <= 0) return 1.0;
    return (totalRepaid / total).clamp(0.0, 1.0);
  }

  int? daysUntilDue({DateTime? asOf}) {
    final due = dueDate;
    if (due == null) return null;
    final now = asOf ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(due.year, due.month, due.day);
    return dueDay.difference(today).inDays;
  }

  bool isWithinReminderWindow({DateTime? asOf}) {
    if (isSettled) return false;
    final days = daysUntilDue(asOf: asOf);
    if (days == null) return false;
    return days <= reminderDaysBefore;
  }

  bool isOverdue({DateTime? asOf}) {
    if (isSettled) return false;
    final days = daysUntilDue(asOf: asOf);
    return days != null && days < 0;
  }

  LendingEntry copyWith({
    String? counterparty,
    LendingDirection? direction,
    double? principalAmount,
    double? interestRate,
    LendingInterestType? interestType,
    DateTime? startDate,
    DateTime? dueDate,
    int? reminderDaysBefore,
    String? lastAlertForDate,
    String? notes,
    bool? isSettled,
    String? accountId,
    String? linkedMemberName,
    String? linkedMemberIdentifier,
    String? linkedMemberStatus,
    List<LendingRepayment>? repayments,
  }) => LendingEntry(
    id: id,
    counterparty: counterparty ?? this.counterparty,
    direction: direction ?? this.direction,
    principalAmount: principalAmount ?? this.principalAmount,
    interestRate: interestRate ?? this.interestRate,
    interestType: interestType ?? this.interestType,
    startDate: startDate ?? this.startDate,
    dueDate: dueDate ?? this.dueDate,
    reminderDaysBefore: reminderDaysBefore ?? this.reminderDaysBefore,
    lastAlertForDate: lastAlertForDate ?? this.lastAlertForDate,
    notes: notes ?? this.notes,
    isSettled: isSettled ?? this.isSettled,
    accountId: accountId ?? this.accountId,
    linkedMemberName: linkedMemberName ?? this.linkedMemberName,
    linkedMemberIdentifier:
        linkedMemberIdentifier ?? this.linkedMemberIdentifier,
    linkedMemberStatus: linkedMemberStatus ?? this.linkedMemberStatus,
    repayments: repayments ?? this.repayments,
  );

  Map<String, dynamic> toMap() {
    final now = DateTime.now().toIso8601String();
    return {
      'id': id,
      'counterparty': counterparty,
      'direction': direction == LendingDirection.lent ? 'LENT' : 'BORROWED',
      'principal_amount': principalAmount,
      'interest_rate': interestRate,
      'interest_type': switch (interestType) {
        LendingInterestType.none => 'none',
        LendingInterestType.simple => 'simple',
        LendingInterestType.compound => 'compound',
      },
      'start_date': startDate.toIso8601String(),
      'due_date': dueDate?.toIso8601String(),
      'reminder_days_before': reminderDaysBefore,
      'last_alert_for_date': lastAlertForDate,
      'notes': notes,
      'account_id': accountId,
      'linked_member_name': linkedMemberName,
      'linked_member_identifier': linkedMemberIdentifier,
      'linked_member_status': linkedMemberStatus,
      'status': isSettled ? 'settled' : 'active',
      'created_at': now,
      'updated_at': now,
    };
  }

  factory LendingEntry.fromMap(
    Map<String, dynamic> map, {
    List<LendingRepayment> repayments = const [],
  }) {
    final dirStr = (map['direction']?.toString() ?? 'LENT').toUpperCase();
    final intStr = (map['interest_type']?.toString() ?? 'none').toLowerCase();
    return LendingEntry(
      id: map['id'] as String,
      counterparty: map['counterparty'] as String,
      direction: dirStr == 'BORROWED'
          ? LendingDirection.borrowed
          : LendingDirection.lent,
      principalAmount: (map['principal_amount'] as num).toDouble(),
      interestRate: (map['interest_rate'] as num?)?.toDouble() ?? 0,
      interestType: switch (intStr) {
        'simple' => LendingInterestType.simple,
        'compound' => LendingInterestType.compound,
        _ => LendingInterestType.none,
      },
      startDate: DateTime.parse(map['start_date'] as String),
      dueDate: map['due_date'] != null
          ? DateTime.tryParse(map['due_date'] as String)
          : null,
      reminderDaysBefore:
          (map['reminder_days_before'] as num?)?.toInt() ?? 3,
      lastAlertForDate: map['last_alert_for_date'] as String?,
      notes: map['notes'] as String?,
      accountId: map['account_id'] as String?,
      linkedMemberName: map['linked_member_name'] as String?,
      linkedMemberIdentifier: map['linked_member_identifier'] as String?,
      linkedMemberStatus:
          (map['linked_member_status'] as String?) ?? 'none',
      isSettled: (map['status']?.toString() ?? 'active') == 'settled',
      repayments: repayments,
    );
  }
}

class AmortizationRow {
  final int month;
  final double emi;
  final double principalPaid;
  final double interestPaid;
  final double remainingBalance;

  const AmortizationRow({
    required this.month,
    required this.emi,
    required this.principalPaid,
    required this.interestPaid,
    required this.remainingBalance,
  });
}

class LoanAmortizationResult {
  final double principal;
  final double annualRatePercent;
  final int tenureMonths;
  final int tenureValue;
  final TimeUnit tenureUnit;
  final double emi;
  final double totalInterest;
  final double totalPayment;
  final List<AmortizationRow> schedule;

  const LoanAmortizationResult({
    required this.principal,
    required this.annualRatePercent,
    required this.tenureMonths,
    int? tenureValue,
    this.tenureUnit = TimeUnit.months,
    required this.emi,
    required this.totalInterest,
    required this.totalPayment,
    required this.schedule,
  }) : tenureValue = tenureValue ?? tenureMonths;

  /// Pure local reducing-balance EMI & month-by-month amortization schedule.
  static LoanAmortizationResult calculate({
    required double principal,
    required double annualRatePercent,
    required int tenureMonths,
  }) {
    return calculateForUnit(
      principal: principal,
      annualRatePercent: annualRatePercent,
      tenure: tenureMonths,
      unit: TimeUnit.months,
    );
  }

  /// Pure local reducing-balance amortization supporting Days, Weeks, Months, and Years.
  static LoanAmortizationResult calculateForUnit({
    required double principal,
    required double annualRatePercent,
    required int tenure,
    required TimeUnit unit,
  }) {
    final safeTenure = tenure.clamp(0, 3650);
    final equivMonths = safeTenure == 0 ? 0 : unit.toWholeMonths(safeTenure);
    if (principal <= 0 || safeTenure <= 0) {
      return LoanAmortizationResult(
        principal: principal,
        annualRatePercent: annualRatePercent,
        tenureMonths: equivMonths,
        tenureValue: safeTenure,
        tenureUnit: unit,
        emi: 0,
        totalInterest: 0,
        totalPayment: 0,
        schedule: const [],
      );
    }
    final periodicRate = annualRatePercent / unit.periodsPerYear / 100.0;
    final double installment;
    if (periodicRate <= 0) {
      installment = principal / safeTenure;
    } else {
      final factor = math.pow(1 + periodicRate, safeTenure).toDouble();
      installment = principal * periodicRate * factor / (factor - 1);
    }

    var balance = principal;
    var totalInterest = 0.0;
    final rows = <AmortizationRow>[];
    for (var p = 1; p <= safeTenure; p++) {
      final interest = periodicRate <= 0 ? 0.0 : balance * periodicRate;
      var principalPart = installment - interest;
      var actualPayment = installment;
      if (p == safeTenure || principalPart > balance) {
        principalPart = balance;
        actualPayment = principalPart + interest;
      }
      balance = (balance - principalPart);
      if (balance < 0.01) balance = 0;
      totalInterest += interest;
      rows.add(
        AmortizationRow(
          month: p,
          emi: _round2(actualPayment),
          principalPaid: _round2(principalPart),
          interestPaid: _round2(interest),
          remainingBalance: _round2(balance),
        ),
      );
    }

    return LoanAmortizationResult(
      principal: _round2(principal),
      annualRatePercent: annualRatePercent,
      tenureMonths: equivMonths,
      tenureValue: safeTenure,
      tenureUnit: unit,
      emi: _round2(installment),
      totalInterest: _round2(totalInterest),
      totalPayment: _round2(principal + totalInterest),
      schedule: rows,
    );
  }
}

double _round2(double v) => (v * 100).roundToDouble() / 100;
