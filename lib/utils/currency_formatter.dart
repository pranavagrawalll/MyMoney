import 'package:mymoney/services/amount_visibility_service.dart';

/// Shared Indian currency & number formatter for MyMoney.
/// Always places `-` before the currency symbol (`-₹13,000.00` / `-₹13,000`).
class CurrencyFormatter {
  const CurrencyFormatter._();

  /// Returns a clean, uniform rounded-dot mask when the global Hide Amount
  /// eye toggle is active.
  static String formatVisible(
    double amount, {
    String currency = '₹',
    int decimals = 0,
    bool showPositiveSign = false,
  }) {
    if (AmountVisibilityService.instance.isHidden) {
      return '$currency${AmountVisibilityService.instance.maskForAmount(amount, length: 5)}';
    }
    return format(
      amount,
      currency: currency,
      decimals: decimals,
      showPositiveSign: showPositiveSign,
    );
  }

  static String formatSignedVisible(
    double amount, {
    required bool isIncome,
    String currency = '₹',
    int decimals = 0,
  }) {
    if (AmountVisibilityService.instance.isHidden) {
      return '${isIncome ? '+' : '-'}$currency${AmountVisibilityService.instance.maskForAmount(amount, length: 5)}';
    }
    return formatSigned(
      amount,
      isIncome: isIncome,
      currency: currency,
      decimals: decimals,
    );
  }

  static String formatCompactVisible(
    double amount, {
    String currency = '₹',
    bool showPositiveSign = false,
  }) {
    if (AmountVisibilityService.instance.isHidden) {
      return '$currency${AmountVisibilityService.instance.maskForAmount(amount, length: 5)}';
    }
    return formatCompact(
      amount,
      currency: currency,
      showPositiveSign: showPositiveSign,
    );
  }

  static String formatIndianDigits(int value) {
    final s = value.abs().toString();
    if (s.length <= 3) return s;
    final lastThree = s.substring(s.length - 3);
    final rest = s.substring(0, s.length - 3);
    final buf = StringBuffer();
    var count = 0;
    for (var i = rest.length - 1; i >= 0; i--) {
      buf.write(rest[i]);
      count++;
      if (count % 2 == 0 && i != 0) {
        buf.write(',');
      }
    }
    final prefix = buf.toString().split('').reversed.join();
    return '$prefix,$lastThree';
  }

  static String format(
    double amount, {
    String currency = '₹',
    int decimals = 0,
    bool showPositiveSign = false,
  }) {
    final safe = amount.isFinite ? amount : 0.0;
    final sign = safe < 0 ? '-' : (showPositiveSign && safe > 0 ? '+' : '');
    final absVal = safe.abs();
    final fixed = absVal.toStringAsFixed(decimals);
    final parts = fixed.split('.');
    final intVal = int.tryParse(parts[0]) ?? 0;
    final formattedInt = formatIndianDigits(intVal);
    final suffix = decimals > 0 && parts.length > 1 ? '.${parts[1]}' : '';
    return '$sign$currency$formattedInt$suffix';
  }

  static String formatSigned(
    double amount, {
    required bool isIncome,
    String currency = '₹',
    int decimals = 0,
  }) {
    final absVal = amount.isFinite ? amount.abs() : 0.0;
    final sign = isIncome ? '+' : '-';
    final fixed = absVal.toStringAsFixed(decimals);
    final parts = fixed.split('.');
    final intVal = int.tryParse(parts[0]) ?? 0;
    final formattedInt = formatIndianDigits(intVal);
    final suffix = decimals > 0 && parts.length > 1 ? '.${parts[1]}' : '';
    return '$sign$currency$formattedInt$suffix';
  }

  static String formatCompact(
    double amount, {
    String currency = '₹',
    bool showPositiveSign = false,
  }) {
    final safe = amount.isFinite ? amount : 0.0;
    final sign = safe < 0 ? '-' : (showPositiveSign && safe > 0 ? '+' : '');
    final absVal = safe.abs();
    if (absVal >= 10000000) {
      return '$sign$currency${(absVal / 10000000).toStringAsFixed(1)}Cr';
    }
    if (absVal >= 100000) {
      return '$sign$currency${(absVal / 100000).toStringAsFixed(1)}L';
    }
    if (absVal >= 1000) {
      return '$sign$currency${(absVal / 1000).toStringAsFixed(1)}k';
    }
    return '$sign$currency${absVal.toStringAsFixed(0)}';
  }
}
