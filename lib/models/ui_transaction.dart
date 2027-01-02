/// UI projection model combining cash/card/bank/UPI finance transactions,
/// internal transfers, and investment activity for ledger, calendar, and analytics views.
class Transaction {
  final String id;
  final String? accountId;
  final String? accountName;
  final String title;
  final String category;
  final String method;
  final double amount;
  final bool isIncome;
  final DateTime date;
  final bool isEmergency;
  final String? emergencyReason;
  final bool isInvestment;
  final bool showOnHome;
  final bool isTransfer;
  final String? fromAccountId;
  final String? toAccountId;
  final String? billAttachmentPath;
  final String? billAttachmentName;
  final String? billFingerprint;
  final bool isBillScanned;
  final bool isLending;
  final bool isSafekeeping;
  final String? counterparty;
  final double? principalAmount;
  final double? interestRate;
  final double? finalAmount;
  final String? entryStatus;
  final String? nickname;
  final String? transactionTime;
  final String? timezoneOffset;

  const Transaction({
    required this.id,
    required this.accountId,
    this.accountName,
    required this.title,
    required this.category,
    required this.method,
    required this.amount,
    required this.isIncome,
    required this.date,
    this.isEmergency = false,
    this.emergencyReason,
    this.isInvestment = false,
    this.showOnHome = false,
    this.isTransfer = false,
    this.fromAccountId,
    this.toAccountId,
    this.billAttachmentPath,
    this.billAttachmentName,
    this.billFingerprint,
    this.isBillScanned = false,
    this.isLending = false,
    this.isSafekeeping = false,
    this.counterparty,
    this.principalAmount,
    this.interestRate,
    this.finalAmount,
    this.entryStatus,
    this.nickname,
    this.transactionTime,
    this.timezoneOffset,
  });

  bool get hasBillAttachment =>
      billAttachmentPath != null && billAttachmentPath!.trim().isNotEmpty;

  /// Controls visibility on the main Home Screen recent transactions feed.
  /// Non-investment entries are always visible; investment BUY/SELL entries
  /// are hidden by default and only appear when explicitly pinned by the user.
  bool get isVisibleOnHome => !isInvestment || showOnHome;
}
