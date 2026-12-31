class FinanceTransaction {
  final String id;
  final String? accountId;
  final String title;
  final String category;
  final String paymentMethod;
  final double amount;
  final bool isIncome;
  final DateTime date;
  final String? description;
  final bool isEmergency;
  final String? emergencyReason;
  final String? billAttachmentPath;
  final String? billAttachmentName;
  final String? billFingerprint;
  final String? billContentHash;
  final String? billGstin;
  final String? billInvoiceNumber;
  final bool isBillScanned;
  final String? tags;
  final String? nickname;
  final String? transactionTime;
  final String? timezoneOffset;

  const FinanceTransaction({
    required this.id,
    this.accountId,
    required this.title,
    required this.category,
    required this.paymentMethod,
    required this.amount,
    required this.isIncome,
    required this.date,
    this.description,
    this.isEmergency = false,
    this.emergencyReason,
    this.billAttachmentPath,
    this.billAttachmentName,
    this.billFingerprint,
    this.billContentHash,
    this.billGstin,
    this.billInvoiceNumber,
    this.isBillScanned = false,
    this.tags,
    this.nickname,
    this.transactionTime,
    this.timezoneOffset,
  });

  // Convert transaction into SQLite-compatible data.
  Map<String, dynamic> toMap() {
    final now = DateTime.now().toIso8601String();

    return {
      'id': id,
      'account_id': accountId,
      'title': title,
      'category': category,
      'payment_method': paymentMethod,
      'amount': amount,
      'is_income': isIncome ? 1 : 0,
      'transaction_date': date.toIso8601String(),
      'description': description,
      'is_emergency': isEmergency ? 1 : 0,
      'emergency_reason': emergencyReason,
      'bill_attachment_path': billAttachmentPath,
      'bill_attachment_name': billAttachmentName,
      'bill_fingerprint': billFingerprint,
      'bill_content_hash': billContentHash,
      'bill_gstin': billGstin,
      'bill_invoice_number': billInvoiceNumber,
      'is_bill_scanned': isBillScanned ? 1 : 0,
      'tags': tags,
      'transaction_nickname': nickname,
      'transaction_time': transactionTime,
      'timezone_offset': timezoneOffset,
      'created_at': now,
      'updated_at': now,
      'sync_status': 'pending',
    };
  }

  // Convert SQLite data back into a transaction.
  factory FinanceTransaction.fromMap(Map<String, dynamic> map) {
    return FinanceTransaction(
      id: map['id'] as String,
      accountId: map['account_id'] as String?,
      title: map['title'] as String,
      category: map['category'] as String,
      paymentMethod: map['payment_method'] as String,
      amount: (map['amount'] as num).toDouble(),
      isIncome: (map['is_income'] as num).toInt() == 1,
      date: DateTime.parse(map['transaction_date'] as String),
      description: map['description'] as String?,
      isEmergency: ((map['is_emergency'] as num?)?.toInt() ?? 0) == 1,
      emergencyReason: map['emergency_reason'] as String?,
      billAttachmentPath: map['bill_attachment_path'] as String?,
      billAttachmentName: map['bill_attachment_name'] as String?,
      billFingerprint: map['bill_fingerprint'] as String?,
      billContentHash: map['bill_content_hash'] as String?,
      billGstin: map['bill_gstin'] as String?,
      billInvoiceNumber: map['bill_invoice_number'] as String?,
      isBillScanned: ((map['is_bill_scanned'] as num?)?.toInt() ?? 0) == 1,
      tags: map['tags'] as String?,
      nickname: map['transaction_nickname'] as String?,
      transactionTime: map['transaction_time'] as String?,
      timezoneOffset: map['timezone_offset'] as String?,
    );
  }
}
