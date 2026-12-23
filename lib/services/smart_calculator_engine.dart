import 'dart:convert';
import 'dart:math' as math;

import 'package:mymoney/utils/time_unit.dart';

import 'package:shared_preferences/shared_preferences.dart';

class CalculatorResult {
  final double? value;
  final String? error;

  const CalculatorResult.ok(double this.value) : error = null;
  const CalculatorResult.err(String this.error) : value = null;

  bool get isValid => value != null && value!.isFinite && error == null;
}

class EmiResult {
  final double monthlyEmi;
  final double totalPayment;
  final double totalInterest;
  final double principal;

  const EmiResult({
    required this.monthlyEmi,
    required this.totalPayment,
    required this.totalInterest,
    required this.principal,
  });
}

class SipResult {
  final double totalInvested;
  final double estimatedReturns;
  final double estimatedValue;

  const SipResult({
    required this.totalInvested,
    required this.estimatedReturns,
    required this.estimatedValue,
  });
}

class GstResult {
  final double baseAmount;
  final double discountAmount;
  final double taxableAmount;
  final double gstAmount;
  final double totalAmount;

  const GstResult({
    required this.baseAmount,
    required this.discountAmount,
    required this.taxableAmount,
    required this.gstAmount,
    required this.totalAmount,
  });
}

class SplitBillResult {
  final double billAmount;
  final double tipAmount;
  final double grandTotal;
  final double perPerson;

  const SplitBillResult({
    required this.billAmount,
    required this.tipAmount,
    required this.grandTotal,
    required this.perPerson,
  });
}

class CalculatorHistoryEntry {
  final String id;
  final String expression;
  final double result;
  final String formattedResult;
  final String? label;
  final String tabType; // 'calc' | 'fx' | 'emi' | 'sip' | 'gst' | 'split'
  final DateTime createdAt;

  const CalculatorHistoryEntry({
    required this.id,
    required this.expression,
    required this.result,
    required this.formattedResult,
    this.label,
    this.tabType = 'calc',
    required this.createdAt,
  });

  CalculatorHistoryEntry copyWith({String? label}) => CalculatorHistoryEntry(
    id: id,
    expression: expression,
    result: result,
    formattedResult: formattedResult,
    label: label ?? this.label,
    tabType: tabType,
    createdAt: createdAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'expression': expression,
    'result': result,
    'formattedResult': formattedResult,
    'label': label,
    'tabType': tabType,
    'createdAt': createdAt.toIso8601String(),
  };

  factory CalculatorHistoryEntry.fromJson(Map<String, dynamic> json) {
    return CalculatorHistoryEntry(
      id: json['id']?.toString() ?? '',
      expression: json['expression']?.toString() ?? '',
      result: (json['result'] as num?)?.toDouble() ?? 0,
      formattedResult: json['formattedResult']?.toString() ?? '0',
      label: json['label'] as String?,
      tabType: json['tabType']?.toString() ?? 'calc',
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

enum UnitCategory { length, weight, area, data, time, temperature }

class UnitDefinition {
  final String symbol;
  final String name;
  final double toBaseFactor;

  const UnitDefinition(this.symbol, this.name, this.toBaseFactor);
}

/// Safe, pure-Dart mathematical expression engine, finance calculator, unit
/// converter, and smart history tape persistence for MyMoney.
class SmartCalculatorEngine {
  SmartCalculatorEngine._();

  static const String _historyPrefsKey = 'mymoney_smart_calc_history_v1';
  static const int maxHistoryEntries = 80;

  /// Evaluates a Basic or Scientific expression safely using a recursive
  /// descent parser (no eval, no arbitrary code execution).
  static CalculatorResult evaluate(
    String rawExpression, {
    bool degreeMode = true,
  }) {
    final normalized = _normalizeExpression(rawExpression);
    if (normalized.isEmpty) {
      return const CalculatorResult.err('Empty expression');
    }
    try {
      final tokens = _tokenize(normalized);
      if (tokens.isEmpty) {
        return const CalculatorResult.err('Empty expression');
      }
      final parser = _Parser(tokens, degreeMode: degreeMode);
      final value = parser.parseExpression();
      if (!parser.isAtEnd) {
        return const CalculatorResult.err('Unexpected syntax');
      }
      if (!value.isFinite) {
        return const CalculatorResult.err('Math error');
      }
      // Clean floating-point noise like sin(180°) = 1.22e-16 -> 0
      final cleaned = value.abs() < 1e-12 ? 0.0 : value;
      return CalculatorResult.ok(cleaned);
    } on FormatException catch (e) {
      return CalculatorResult.err(e.message);
    } catch (_) {
      return const CalculatorResult.err('Invalid expression');
    }
  }

  /// Formats a numeric result neatly for display (no trailing `.0`).
  static String formatNumber(double value) {
    if (!value.isFinite) return 'Error';
    if (value == 0) return '0';
    final abs = value.abs();
    if (abs >= 1e12 || (abs > 0 && abs < 1e-7)) {
      return value.toStringAsExponential(6).replaceFirst(RegExp(r'\.?0+e'), 'e');
    }
    if ((value - value.roundToDouble()).abs() < 1e-10) {
      return value.round().toString();
    }
    return value
        .toStringAsFixed(8)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  static EmiResult calculateEmi({
    required double principal,
    required double annualRatePercent,
    required int tenureMonths,
  }) {
    return calculateEmiForUnit(
      principal: principal,
      annualRatePercent: annualRatePercent,
      tenure: tenureMonths,
      unit: TimeUnit.months,
    );
  }

  /// Reducing-balance installment calculator supporting Days, Weeks, Months, and Years.
  static EmiResult calculateEmiForUnit({
    required double principal,
    required double annualRatePercent,
    required int tenure,
    required TimeUnit unit,
  }) {
    if (principal <= 0 || tenure <= 0) {
      return EmiResult(
        monthlyEmi: 0,
        totalPayment: math.max(0, principal),
        totalInterest: 0,
        principal: math.max(0, principal),
      );
    }
    if (annualRatePercent <= 0) {
      final installment = principal / tenure;
      return EmiResult(
        monthlyEmi: installment,
        totalPayment: principal,
        totalInterest: 0,
        principal: principal,
      );
    }
    final periodicRate = annualRatePercent / unit.periodsPerYear / 100.0;
    final factor = math.pow(1 + periodicRate, tenure).toDouble();
    final installment = principal * periodicRate * factor / (factor - 1);
    final totalPayment = installment * tenure;
    return EmiResult(
      monthlyEmi: installment,
      totalPayment: totalPayment,
      totalInterest: totalPayment - principal,
      principal: principal,
    );
  }

  static SipResult calculateSip({
    required double monthlyAmount,
    required double expectedAnnualReturnPercent,
    required int years,
  }) {
    return calculateSipForUnit(
      periodicAmount: monthlyAmount,
      expectedAnnualReturnPercent: expectedAnnualReturnPercent,
      duration: years,
      unit: TimeUnit.years,
    );
  }

  /// Compounding SIP calculator supporting Days, Weeks, Months, and Years.
  static SipResult calculateSipForUnit({
    required double periodicAmount,
    required double expectedAnnualReturnPercent,
    required int duration,
    required TimeUnit unit,
  }) {
    final months = duration <= 0 ? 0 : unit.toWholeMonths(duration);
    if (periodicAmount <= 0 || months <= 0) {
      return const SipResult(
        totalInvested: 0,
        estimatedReturns: 0,
        estimatedValue: 0,
      );
    }
    final totalInvested = periodicAmount * months;
    if (expectedAnnualReturnPercent <= 0) {
      return SipResult(
        totalInvested: totalInvested,
        estimatedReturns: 0,
        estimatedValue: totalInvested,
      );
    }
    final r = expectedAnnualReturnPercent / 12.0 / 100.0;
    final fv = periodicAmount * ((math.pow(1 + r, months) - 1) / r) * (1 + r);
    return SipResult(
      totalInvested: totalInvested,
      estimatedReturns: fv - totalInvested,
      estimatedValue: fv,
    );
  }

  /// Formats a percentage value cleanly without trailing zeros (e.g. `2.5`, `0`, `18`).
  static String formatPercentLabel(double value) {
    if (!value.isFinite) return '0';
    if ((value - value.roundToDouble()).abs() < 1e-9) {
      return value.round().toString();
    }
    return value
        .toStringAsFixed(4)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  /// Calculates GST (Add/Remove) with optional stacked discounts.
  static GstResult calculateGst({
    required double amount,
    required double gstPercent,
    required bool isExclusive,
    double discount1Percent = 0,
    double discount2Percent = 0,
  }) {
    final safeAmt = math.max(0.0, amount);
    final safeGst = math.max(0.0, gstPercent);
    final d1 = discount1Percent.clamp(0.0, 100.0);
    final d2 = discount2Percent.clamp(0.0, 100.0);
    final discounted = safeAmt * (1 - d1 / 100.0) * (1 - d2 / 100.0);
    final discountAmt = safeAmt - discounted;

    if (isExclusive) {
      final gstAmt = discounted * (safeGst / 100.0);
      return GstResult(
        baseAmount: safeAmt,
        discountAmount: discountAmt,
        taxableAmount: discounted,
        gstAmount: gstAmt,
        totalAmount: discounted + gstAmt,
      );
    } else {
      final divisor = 1 + (safeGst / 100.0);
      final taxable = divisor > 0 ? discounted / divisor : discounted;
      final gstAmt = discounted - taxable;
      return GstResult(
        baseAmount: safeAmt,
        discountAmount: discountAmt,
        taxableAmount: taxable,
        gstAmount: gstAmt,
        totalAmount: discounted,
      );
    }
  }

  static SplitBillResult calculateSplitBill({
    required double totalAmount,
    required int people,
    double tipPercent = 0,
  }) {
    final safeTotal = math.max(0.0, totalAmount);
    final safePeople = math.max(1, people);
    final safeTip = math.max(0.0, tipPercent);
    final tipAmt = safeTotal * (safeTip / 100.0);
    final grandTotal = safeTotal + tipAmt;
    return SplitBillResult(
      billAmount: safeTotal,
      tipAmount: tipAmt,
      grandTotal: grandTotal,
      perPerson: grandTotal / safePeople,
    );
  }

  static const Map<UnitCategory, List<UnitDefinition>> unitsByCategory = {
    UnitCategory.length: [
      UnitDefinition('mm', 'Millimeter', 0.001),
      UnitDefinition('cm', 'Centimeter', 0.01),
      UnitDefinition('m', 'Meter', 1.0),
      UnitDefinition('km', 'Kilometer', 1000.0),
      UnitDefinition('in', 'Inch', 0.0254),
      UnitDefinition('ft', 'Foot', 0.3048),
      UnitDefinition('yd', 'Yard', 0.9144),
      UnitDefinition('mi', 'Mile', 1609.344),
    ],
    UnitCategory.weight: [
      UnitDefinition('mg', 'Milligram', 0.000001),
      UnitDefinition('g', 'Gram', 0.001),
      UnitDefinition('kg', 'Kilogram', 1.0),
      UnitDefinition('t', 'Metric Ton', 1000.0),
      UnitDefinition('oz', 'Ounce', 0.028349523125),
      UnitDefinition('lb', 'Pound', 0.45359237),
    ],
    UnitCategory.area: [
      UnitDefinition('sq m', 'Square Meter', 1.0),
      UnitDefinition('sq ft', 'Square Foot', 0.09290304),
      UnitDefinition('sq km', 'Square Km', 1000000.0),
      UnitDefinition('acre', 'Acre', 4046.8564224),
      UnitDefinition('ha', 'Hectare', 10000.0),
    ],
    UnitCategory.data: [
      UnitDefinition('B', 'Byte', 1.0),
      UnitDefinition('KB', 'Kilobyte', 1024.0),
      UnitDefinition('MB', 'Megabyte', 1048576.0),
      UnitDefinition('GB', 'Gigabyte', 1073741824.0),
      UnitDefinition('TB', 'Terabyte', 1099511627776.0),
    ],
    UnitCategory.time: [
      UnitDefinition('s', 'Second', 1.0),
      UnitDefinition('min', 'Minute', 60.0),
      UnitDefinition('hr', 'Hour', 3600.0),
      UnitDefinition('day', 'Day', 86400.0),
      UnitDefinition('wk', 'Week', 604800.0),
    ],
    UnitCategory.temperature: [
      UnitDefinition('°C', 'Celsius', 1.0),
      UnitDefinition('°F', 'Fahrenheit', 1.0),
      UnitDefinition('K', 'Kelvin', 1.0),
    ],
  };

  static double convertUnit({
    required UnitCategory category,
    required double value,
    required String fromSymbol,
    required String toSymbol,
  }) {
    if (fromSymbol == toSymbol) return value;
    if (category == UnitCategory.temperature) {
      double celsius;
      if (fromSymbol == '°C') {
        celsius = value;
      } else if (fromSymbol == '°F') {
        celsius = (value - 32) * 5 / 9;
      } else {
        celsius = value - 273.15;
      }
      if (toSymbol == '°C') return celsius;
      if (toSymbol == '°F') return (celsius * 9 / 5) + 32;
      return celsius + 273.15;
    }

    final list = unitsByCategory[category] ?? const [];
    final from = list.firstWhere(
      (u) => u.symbol == fromSymbol,
      orElse: () => list.first,
    );
    final to = list.firstWhere(
      (u) => u.symbol == toSymbol,
      orElse: () => list.first,
    );
    return (value * from.toBaseFactor) / to.toBaseFactor;
  }

  static Future<List<CalculatorHistoryEntry>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_historyPrefsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(CalculatorHistoryEntry.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveHistory(List<CalculatorHistoryEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    final trimmed = entries.take(maxHistoryEntries).toList();
    await prefs.setString(
      _historyPrefsKey,
      jsonEncode(trimmed.map((e) => e.toJson()).toList()),
    );
  }

  static String _normalizeExpression(String input) {
    return input
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll('−', '-')
        .replaceAll('–', '-')
        .replaceAll('π', 'pi')
        .replaceAll('√', 'sqrt')
        .replaceAll(',', '')
        .trim();
  }

  static List<_Token> _tokenize(String expr) {
    final tokens = <_Token>[];
    var i = 0;

    bool shouldInsertImplicitMultiply() {
      if (tokens.isEmpty) return false;
      final prev = tokens.last.type;
      return prev == _TokenType.number ||
          prev == _TokenType.rparen ||
          prev == _TokenType.factorial ||
          prev == _TokenType.percent ||
          prev == _TokenType.constant;
    }

    while (i < expr.length) {
      final ch = expr[i];
      if (ch == ' ' || ch == '\t' || ch == '\n') {
        i++;
        continue;
      }

      if (_isDigit(ch) || ch == '.') {
        final start = i;
        var seenDot = false;
        while (i < expr.length && (_isDigit(expr[i]) || expr[i] == '.')) {
          if (expr[i] == '.') {
            if (seenDot) throw const FormatException('Invalid number');
            seenDot = true;
          }
          i++;
        }
        final numStr = expr.substring(start, i);
        final parsed = double.tryParse(numStr);
        if (parsed == null) throw const FormatException('Invalid number');
        if (shouldInsertImplicitMultiply()) {
          tokens.add(const _Token(_TokenType.op, '*'));
        }
        tokens.add(_Token(_TokenType.number, numStr, value: parsed));
        continue;
      }

      if (_isAlpha(ch)) {
        final start = i;
        while (i < expr.length && _isAlpha(expr[i])) {
          i++;
        }
        final ident = expr.substring(start, i).toLowerCase();
        if (ident == 'pi') {
          if (shouldInsertImplicitMultiply()) {
            tokens.add(const _Token(_TokenType.op, '*'));
          }
          tokens.add(
            const _Token(_TokenType.constant, 'pi', value: math.pi),
          );
        } else if (ident == 'e') {
          if (shouldInsertImplicitMultiply()) {
            tokens.add(const _Token(_TokenType.op, '*'));
          }
          tokens.add(const _Token(_TokenType.constant, 'e', value: math.e));
        } else if (const {
          'sin',
          'cos',
          'tan',
          'log',
          'ln',
          'sqrt',
          'abs',
        }.contains(ident)) {
          if (shouldInsertImplicitMultiply()) {
            tokens.add(const _Token(_TokenType.op, '*'));
          }
          tokens.add(_Token(_TokenType.func, ident));
        } else {
          throw FormatException('Unknown token: $ident');
        }
        continue;
      }

      switch (ch) {
        case '+':
        case '-':
        case '*':
        case '/':
        case '^':
          tokens.add(_Token(_TokenType.op, ch));
          break;
        case '(':
          if (shouldInsertImplicitMultiply()) {
            tokens.add(const _Token(_TokenType.op, '*'));
          }
          tokens.add(const _Token(_TokenType.lparen, '('));
          break;
        case ')':
          tokens.add(const _Token(_TokenType.rparen, ')'));
          break;
        case '!':
          tokens.add(const _Token(_TokenType.factorial, '!'));
          break;
        case '%':
          tokens.add(const _Token(_TokenType.percent, '%'));
          break;
        default:
          throw FormatException('Unsupported symbol: $ch');
      }
      i++;
    }
    return tokens;
  }

  static bool _isDigit(String ch) => ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57;
  static bool _isAlpha(String ch) {
    final c = ch.codeUnitAt(0);
    return (c >= 65 && c <= 90) || (c >= 97 && c <= 122);
  }
}

enum _TokenType { number, constant, func, op, lparen, rparen, factorial, percent }

class _Token {
  final _TokenType type;
  final String text;
  final double? value;

  const _Token(this.type, this.text, {this.value});
}

class _Parser {
  final List<_Token> tokens;
  final bool degreeMode;
  int pos = 0;

  _Parser(this.tokens, {required this.degreeMode});

  bool get isAtEnd => pos >= tokens.length;
  _Token get peek => tokens[pos];
  _Token advance() => tokens[pos++];

  double parseExpression() {
    var left = parseTerm();
    while (!isAtEnd &&
        peek.type == _TokenType.op &&
        (peek.text == '+' || peek.text == '-')) {
      final op = advance().text;
      final right = parseTerm();
      left = op == '+' ? left + right : left - right;
    }
    return left;
  }

  double parseTerm() {
    var left = parsePower();
    while (!isAtEnd &&
        peek.type == _TokenType.op &&
        (peek.text == '*' || peek.text == '/')) {
      final op = advance().text;
      final right = parsePower();
      if (op == '*') {
        left *= right;
      } else {
        if (right == 0) throw const FormatException('Cannot divide by zero');
        left /= right;
      }
    }
    return left;
  }

  double parsePower() {
    final base = parseUnary();
    if (!isAtEnd && peek.type == _TokenType.op && peek.text == '^') {
      advance();
      final exponent = parsePower(); // right-associative
      return math.pow(base, exponent).toDouble();
    }
    return base;
  }

  double parseUnary() {
    if (!isAtEnd && peek.type == _TokenType.op) {
      if (peek.text == '+') {
        advance();
        return parseUnary();
      }
      if (peek.text == '-') {
        advance();
        return -parseUnary();
      }
    }
    return parsePostfix();
  }

  double parsePostfix() {
    var value = parsePrimary();
    while (!isAtEnd) {
      if (peek.type == _TokenType.factorial) {
        advance();
        value = _factorial(value);
      } else if (peek.type == _TokenType.percent) {
        advance();
        value = value / 100.0;
      } else {
        break;
      }
    }
    return value;
  }

  double parsePrimary() {
    if (isAtEnd) throw const FormatException('Incomplete expression');
    final token = advance();
    if (token.type == _TokenType.number || token.type == _TokenType.constant) {
      return token.value!;
    }
    if (token.type == _TokenType.lparen) {
      final value = parseExpression();
      if (isAtEnd || advance().type != _TokenType.rparen) {
        throw const FormatException('Missing closing bracket');
      }
      return value;
    }
    if (token.type == _TokenType.func) {
      if (isAtEnd || peek.type != _TokenType.lparen) {
        // Support shorthand like `sqrt9` or `sin30`
        final arg = parseUnary();
        return _applyFunc(token.text, arg);
      }
      advance(); // consume '('
      final arg = parseExpression();
      if (isAtEnd || advance().type != _TokenType.rparen) {
        throw const FormatException('Missing closing bracket');
      }
      return _applyFunc(token.text, arg);
    }
    throw FormatException('Unexpected token: ${token.text}');
  }

  double _applyFunc(String name, double arg) {
    final rad = degreeMode ? arg * math.pi / 180.0 : arg;
    switch (name) {
      case 'sin':
        return math.sin(rad);
      case 'cos':
        return math.cos(rad);
      case 'tan':
        if (degreeMode && ((arg % 180).abs() - 90).abs() < 1e-9) {
          throw const FormatException('Undefined');
        }
        return math.tan(rad);
      case 'log':
        if (arg <= 0) throw const FormatException('Invalid domain');
        return math.log(arg) / math.ln10;
      case 'ln':
        if (arg <= 0) throw const FormatException('Invalid domain');
        return math.log(arg);
      case 'sqrt':
        if (arg < 0) throw const FormatException('Invalid domain');
        return math.sqrt(arg);
      case 'abs':
        return arg.abs();
      default:
        throw FormatException('Unknown function: $name');
    }
  }

  double _factorial(double value) {
    if (value < 0 || (value - value.roundToDouble()).abs() > 1e-9) {
      throw const FormatException('Factorial needs a whole number');
    }
    final n = value.round();
    if (n > 170) throw const FormatException('Overflow');
    var result = 1.0;
    for (var i = 2; i <= n; i++) {
      result *= i;
    }
    return result;
  }
}
