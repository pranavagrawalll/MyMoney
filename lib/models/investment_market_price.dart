class InvestmentMarketPrice {
  final String assetType;
  final String side;
  final double price;
  final String currency;
  final String unit;
  final String market;
  final String source;
  final String status;
  final DateTime asOf;
  final DateTime fetchedAt;

  const InvestmentMarketPrice({
    required this.assetType,
    required this.side,
    required this.price,
    required this.currency,
    required this.unit,
    required this.market,
    required this.source,
    required this.status,
    required this.asOf,
    required this.fetchedAt,
  });

  factory InvestmentMarketPrice.fromMap(Map<String, Object?> map) {
    return InvestmentMarketPrice(
      assetType: map['asset_type'] as String,
      side: (map['symbol'] as String?) ?? 'SELL',
      price: (map['price'] as num).toDouble(),
      currency: (map['currency'] as String?) ?? 'INR',
      unit: (map['price_unit'] as String?) ?? 'gram',
      market: (map['market'] as String?) ?? 'INDIA',
      source: (map['source'] as String?) ?? 'Unknown',
      status: (map['price_status'] as String?) ?? 'stale',
      asOf:
          DateTime.tryParse((map['as_of'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      fetchedAt:
          DateTime.tryParse((map['fetched_at'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  String get formattedPrice => '₹${price.toStringAsFixed(2)}';
}
