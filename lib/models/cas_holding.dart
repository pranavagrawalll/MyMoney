import 'dart:convert';

class CasCashflow {
  final DateTime date;
  final double amount; // negative = purchase/outflow, positive = redemption/current value

  const CasCashflow({required this.date, required this.amount});

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'amount': amount,
  };

  factory CasCashflow.fromJson(Map<String, dynamic> json) => CasCashflow(
    date: DateTime.parse(json['date'] as String),
    amount: (json['amount'] as num).toDouble(),
  );
}

class CasHolding {
  final String id;
  final String folio;
  final String amc;
  final String schemeName;
  final String? isin;
  final double units;
  final double nav;
  final double investedValue;
  final double currentValue;
  final List<CasCashflow> cashflows;
  final DateTime asOfDate;
  final String? sourceFile;

  const CasHolding({
    required this.id,
    required this.folio,
    required this.amc,
    required this.schemeName,
    this.isin,
    required this.units,
    required this.nav,
    required this.investedValue,
    required this.currentValue,
    this.cashflows = const [],
    required this.asOfDate,
    this.sourceFile,
  });

  double get unrealizedGain => currentValue - investedValue;
  double get gainPercent =>
      investedValue > 0 ? ((currentValue - investedValue) / investedValue) * 100 : 0;

  Map<String, dynamic> toMap() {
    final now = DateTime.now().toIso8601String();
    return {
      'id': id,
      'folio': folio,
      'amc': amc,
      'scheme_name': schemeName,
      'isin': isin,
      'units': units,
      'nav': nav,
      'invested_value': investedValue,
      'current_value': currentValue,
      'cashflows_json': cashflows.isEmpty
          ? null
          : jsonEncode(cashflows.map((c) => c.toJson()).toList()),
      'as_of_date': asOfDate.toIso8601String(),
      'source_file': sourceFile,
      'created_at': now,
      'updated_at': now,
    };
  }

  factory CasHolding.fromMap(Map<String, dynamic> map) {
    final rawCf = map['cashflows_json']?.toString();
    List<CasCashflow> cfs = const [];
    if (rawCf != null && rawCf.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawCf) as List<dynamic>;
        cfs = decoded
            .map((e) => CasCashflow.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      } catch (_) {}
    }
    return CasHolding(
      id: map['id'] as String,
      folio: map['folio'] as String,
      amc: map['amc'] as String,
      schemeName: map['scheme_name'] as String,
      isin: map['isin'] as String?,
      units: (map['units'] as num).toDouble(),
      nav: (map['nav'] as num).toDouble(),
      investedValue: (map['invested_value'] as num).toDouble(),
      currentValue: (map['current_value'] as num).toDouble(),
      cashflows: cfs,
      asOfDate: DateTime.parse(map['as_of_date'] as String),
      sourceFile: map['source_file'] as String?,
    );
  }
}
