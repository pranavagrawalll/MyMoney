class AutopayMandate {
  final String id;
  final String name;
  final double amount;
  final String billingCycle; // Weekly | Monthly | Quarterly | Yearly
  final DateTime nextDebitDate;
  final String? accountId;
  final String paymentMethod;
  final int alertDaysBefore;
  final bool isActive;
  final String? lastAlertForDate;

  const AutopayMandate({
    required this.id,
    required this.name,
    required this.amount,
    this.billingCycle = 'Monthly',
    required this.nextDebitDate,
    this.accountId,
    this.paymentMethod = 'UPI',
    this.alertDaysBefore = 1,
    this.isActive = true,
    this.lastAlertForDate,
  });

  String get cycleKey =>
      '${nextDebitDate.year.toString().padLeft(4, '0')}-'
      '${nextDebitDate.month.toString().padLeft(2, '0')}-'
      '${nextDebitDate.day.toString().padLeft(2, '0')}';

  int daysUntilDebit({DateTime? from}) {
    final base = from ?? DateTime.now();
    final today = DateTime(base.year, base.month, base.day);
    final due = DateTime(
      nextDebitDate.year,
      nextDebitDate.month,
      nextDebitDate.day,
    );
    return due.difference(today).inDays;
  }

  bool isWithinAlertWindow({DateTime? asOf}) {
    if (!isActive) return false;
    final days = daysUntilDebit(from: asOf);
    return days >= 0 && days <= alertDaysBefore;
  }

  DateTime computeNextCycleDate() {
    return switch (billingCycle) {
      'Weekly' => nextDebitDate.add(const Duration(days: 7)),
      'Quarterly' => DateTime(
        nextDebitDate.year,
        nextDebitDate.month + 3,
        nextDebitDate.day,
      ),
      'Yearly' => DateTime(
        nextDebitDate.year + 1,
        nextDebitDate.month,
        nextDebitDate.day,
      ),
      _ => DateTime(
        nextDebitDate.year,
        nextDebitDate.month + 1,
        nextDebitDate.day,
      ),
    };
  }

  AutopayMandate copyWith({
    String? name,
    double? amount,
    String? billingCycle,
    DateTime? nextDebitDate,
    String? accountId,
    String? paymentMethod,
    int? alertDaysBefore,
    bool? isActive,
    String? lastAlertForDate,
  }) {
    return AutopayMandate(
      id: id,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      billingCycle: billingCycle ?? this.billingCycle,
      nextDebitDate: nextDebitDate ?? this.nextDebitDate,
      accountId: accountId ?? this.accountId,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      alertDaysBefore: alertDaysBefore ?? this.alertDaysBefore,
      isActive: isActive ?? this.isActive,
      lastAlertForDate: lastAlertForDate ?? this.lastAlertForDate,
    );
  }

  Map<String, dynamic> toMap() {
    final now = DateTime.now().toIso8601String();
    return {
      'id': id,
      'name': name,
      'amount': amount,
      'billing_cycle': billingCycle,
      'next_debit_date': nextDebitDate.toIso8601String(),
      'account_id': accountId,
      'payment_method': paymentMethod,
      'alert_days_before': alertDaysBefore,
      'is_active': isActive ? 1 : 0,
      'last_alert_for_date': lastAlertForDate,
      'created_at': now,
      'updated_at': now,
    };
  }

  factory AutopayMandate.fromMap(Map<String, dynamic> map) {
    return AutopayMandate(
      id: map['id'] as String,
      name: map['name'] as String,
      amount: (map['amount'] as num).toDouble(),
      billingCycle: map['billing_cycle'] as String? ?? 'Monthly',
      nextDebitDate: DateTime.parse(map['next_debit_date'] as String),
      accountId: map['account_id'] as String?,
      paymentMethod: map['payment_method'] as String? ?? 'UPI',
      alertDaysBefore: (map['alert_days_before'] as num?)?.toInt() ?? 1,
      isActive: ((map['is_active'] as num?)?.toInt() ?? 1) == 1,
      lastAlertForDate: map['last_alert_for_date'] as String?,
    );
  }
}
