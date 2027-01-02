class InvestmentTransaction {
  final String id;
  final String assetType;
  final String assetName;
  final String? symbol;
  final String? purity;
  final String? accountId;
  final String paymentMethod;
  final String transactionType;
  final double quantity;
  final String quantityUnit;
  final double unitPrice;
  final double totalAmount;
  final String currency;
  final DateTime date;
  final String? notes;
  final bool showOnHome;
  final DateTime? deletedAt;

  const InvestmentTransaction({
    required this.id,
    required this.assetType,
    required this.assetName,
    this.symbol,
    this.purity,
    required this.accountId,
    required this.paymentMethod,
    required this.transactionType,
    required this.quantity,
    required this.quantityUnit,
    required this.unitPrice,
    required this.totalAmount,
    this.currency = 'INR',
    required this.date,
    this.notes,
    this.showOnHome = false,
    this.deletedAt,
  });

  bool get isBuy => transactionType.toUpperCase() == 'BUY';

  InvestmentTransaction copyWith({
    bool? showOnHome,
  }) => InvestmentTransaction(
    id: id,
    assetType: assetType,
    assetName: assetName,
    symbol: symbol,
    purity: purity,
    accountId: accountId,
    paymentMethod: paymentMethod,
    transactionType: transactionType,
    quantity: quantity,
    quantityUnit: quantityUnit,
    unitPrice: unitPrice,
    totalAmount: totalAmount,
    currency: currency,
    date: date,
    notes: notes,
    showOnHome: showOnHome ?? this.showOnHome,
    deletedAt: deletedAt,
  );

  Map<String, dynamic> toMap() {
    final now = DateTime.now().toIso8601String();
    return {
      'id': id,
      'asset_type': assetType,
      'asset_name': assetName,
      'symbol': symbol,
      'purity': purity,
      'account_id': accountId,
      'payment_method': paymentMethod,
      'transaction_type': transactionType.toUpperCase(),
      'quantity': quantity,
      'quantity_unit': quantityUnit,
      'unit_price': unitPrice,
      'total_amount': totalAmount,
      'currency': currency,
      'transaction_date': date.toIso8601String(),
      'notes': notes,
      'show_on_home': showOnHome ? 1 : 0,
      'created_at': now,
      'updated_at': now,
      'sync_status': 'pending',
    };
  }

  factory InvestmentTransaction.fromMap(Map<String, dynamic> map) {
    final rawShowOnHome = map['show_on_home'];
    return InvestmentTransaction(
      id: map['id'] as String,
      assetType: map['asset_type'] as String,
      assetName: map['asset_name'] as String,
      symbol: map['symbol'] as String?,
      purity: map['purity'] as String?,
      accountId: map['account_id'] as String?,
      paymentMethod: map['payment_method'] as String? ?? 'Cash',
      transactionType: map['transaction_type'] as String,
      quantity: (map['quantity'] as num).toDouble(),
      quantityUnit: map['quantity_unit'] as String? ?? 'unit',
      unitPrice: (map['unit_price'] as num).toDouble(),
      totalAmount: (map['total_amount'] as num).toDouble(),
      currency: map['currency'] as String? ?? 'INR',
      date: DateTime.parse(map['transaction_date'] as String),
      notes: map['notes'] as String?,
      showOnHome:
          rawShowOnHome == 1 || rawShowOnHome == true || rawShowOnHome == '1',
      deletedAt: map['deleted_at'] == null
          ? null
          : DateTime.tryParse(map['deleted_at'] as String),
    );
  }
}

class InvestmentHolding {
  final String assetType;
  final String? purity;
  final String assetName;
  final String? symbol;
  final String quantityUnit;
  final double quantity;
  final double investedAmount;
  final double averageBuyPrice;

  const InvestmentHolding({
    required this.assetType,
    this.purity,
    required this.assetName,
    this.symbol,
    required this.quantityUnit,
    required this.quantity,
    required this.investedAmount,
    required this.averageBuyPrice,
  });
}
