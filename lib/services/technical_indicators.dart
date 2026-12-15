import 'dart:math' as math;

import 'package:mymoney/services/investment_historical_price_service.dart';

/// Standard Groww-style technical analysis indicators supported on Market Watch charts.
enum TechnicalIndicator {
  sma20,
  ema9,
  ema20,
  bollinger,
  vwap,
  rsi14,
  macd,
}

extension TechnicalIndicatorMeta on TechnicalIndicator {
  String get shortLabel {
    switch (this) {
      case TechnicalIndicator.sma20:
        return 'SMA 20';
      case TechnicalIndicator.ema9:
        return 'EMA 9';
      case TechnicalIndicator.ema20:
        return 'EMA 20';
      case TechnicalIndicator.bollinger:
        return 'BB (20,2)';
      case TechnicalIndicator.vwap:
        return 'VWAP';
      case TechnicalIndicator.rsi14:
        return 'RSI (14)';
      case TechnicalIndicator.macd:
        return 'MACD (12,26,9)';
    }
  }

  String get description {
    switch (this) {
      case TechnicalIndicator.sma20:
        return '20-period Simple Moving Average';
      case TechnicalIndicator.ema9:
        return '9-period Exponential Moving Average (fast trend)';
      case TechnicalIndicator.ema20:
        return '20-period Exponential Moving Average (medium trend)';
      case TechnicalIndicator.bollinger:
        return 'Bollinger Bands (20 SMA ± 2σ volatility envelope)';
      case TechnicalIndicator.vwap:
        return 'Volume-Weighted Average Price';
      case TechnicalIndicator.rsi14:
        return 'Relative Strength Index (14) momentum oscillator';
      case TechnicalIndicator.macd:
        return 'Moving Average Convergence Divergence (12, 26, 9)';
    }
  }

  bool get isOverlay {
    switch (this) {
      case TechnicalIndicator.sma20:
      case TechnicalIndicator.ema9:
      case TechnicalIndicator.ema20:
      case TechnicalIndicator.bollinger:
      case TechnicalIndicator.vwap:
        return true;
      case TechnicalIndicator.rsi14:
      case TechnicalIndicator.macd:
        return false;
    }
  }
}

class BollingerBandsResult {
  final List<double?> upper;
  final List<double?> middle;
  final List<double?> lower;

  const BollingerBandsResult({
    required this.upper,
    required this.middle,
    required this.lower,
  });
}

class MacdResult {
  final List<double?> macdLine;
  final List<double?> signalLine;
  final List<double?> histogram;

  const MacdResult({
    required this.macdLine,
    required this.signalLine,
    required this.histogram,
  });
}

/// Pure mathematical calculations for price-action & momentum indicators.
/// All outputs match the input list length with `null` values during warmup bars.
class TechnicalIndicators {
  const TechnicalIndicators._();

  static List<double?> sma(List<double> values, int period) {
    final result = List<double?>.filled(values.length, null);
    if (period <= 0 || values.length < period) return result;
    var sum = 0.0;
    for (var i = 0; i < values.length; i++) {
      sum += values[i];
      if (i >= period) {
        sum -= values[i - period];
      }
      if (i >= period - 1) {
        result[i] = sum / period;
      }
    }
    return result;
  }

  static List<double?> ema(List<double> values, int period) {
    final result = List<double?>.filled(values.length, null);
    if (period <= 0 || values.length < period) return result;

    var seedSum = 0.0;
    for (var i = 0; i < period; i++) {
      seedSum += values[i];
    }
    var prevEma = seedSum / period;
    result[period - 1] = prevEma;

    final multiplier = 2.0 / (period + 1);
    for (var i = period; i < values.length; i++) {
      prevEma = (values[i] - prevEma) * multiplier + prevEma;
      result[i] = prevEma;
    }
    return result;
  }

  static BollingerBandsResult bollingerBands(
    List<double> values, {
    int period = 20,
    double stdDevMultiplier = 2.0,
  }) {
    final n = values.length;
    final middle = sma(values, period);
    final upper = List<double?>.filled(n, null);
    final lower = List<double?>.filled(n, null);
    if (period <= 0 || n < period) {
      return BollingerBandsResult(upper: upper, middle: middle, lower: lower);
    }

    for (var i = period - 1; i < n; i++) {
      final mean = middle[i];
      if (mean == null) continue;
      var sqSum = 0.0;
      for (var j = i - period + 1; j <= i; j++) {
        final diff = values[j] - mean;
        sqSum += diff * diff;
      }
      final sigma = math.sqrt(sqSum / period);
      upper[i] = mean + stdDevMultiplier * sigma;
      lower[i] = mean - stdDevMultiplier * sigma;
    }
    return BollingerBandsResult(upper: upper, middle: middle, lower: lower);
  }

  /// Computes cumulative VWAP from OHLCV bars, resetting at calendar day boundaries
  /// for intraday series. When volume is missing or zero across bars, uses equal
  /// weight on typical price `(high + low + close) / 3` so cumulative typical average
  /// still remains informative rather than returning all-null.
  static List<double?> vwap(List<HistoricalPricePoint> points) {
    final result = List<double?>.filled(points.length, null);
    if (points.isEmpty) return result;

    final hasAnyVolume = points.any((p) => (p.volume ?? 0) > 0);
    var cumPV = 0.0;
    var cumVol = 0.0;
    DateTime? currentDay;

    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final local = p.date.toLocal();
      final day = DateTime(local.year, local.month, local.day);
      if (p.isIntraday && currentDay != null && day != currentDay) {
        cumPV = 0.0;
        cumVol = 0.0;
      }
      currentDay = day;

      final hi = p.high ?? p.price;
      final lo = p.low ?? p.price;
      final typical = (hi + lo + p.price) / 3.0;
      final vol = hasAnyVolume ? math.max(0.0, p.volume ?? 0.0) : 1.0;
      cumPV += typical * vol;
      cumVol += vol;
      if (cumVol > 0) {
        result[i] = cumPV / cumVol;
      }
    }
    return result;
  }

  /// Computes Wilder's Relative Strength Index (RSI) scaled in `[0, 100]`.
  static List<double?> rsi(List<double> values, {int period = 14}) {
    final result = List<double?>.filled(values.length, null);
    if (period <= 0 || values.length <= period) return result;

    var gainSum = 0.0;
    var lossSum = 0.0;
    for (var i = 1; i <= period; i++) {
      final change = values[i] - values[i - 1];
      if (change >= 0) {
        gainSum += change;
      } else {
        lossSum += -change;
      }
    }

    var avgGain = gainSum / period;
    var avgLoss = lossSum / period;
    result[period] = _rsiFromAverages(avgGain, avgLoss);

    for (var i = period + 1; i < values.length; i++) {
      final change = values[i] - values[i - 1];
      final gain = change > 0 ? change : 0.0;
      final loss = change < 0 ? -change : 0.0;
      avgGain = ((avgGain * (period - 1)) + gain) / period;
      avgLoss = ((avgLoss * (period - 1)) + loss) / period;
      result[i] = _rsiFromAverages(avgGain, avgLoss);
    }
    return result;
  }

  static double _rsiFromAverages(double avgGain, double avgLoss) {
    if (avgLoss == 0 && avgGain == 0) return 50.0;
    if (avgLoss == 0) return 100.0;
    final rs = avgGain / avgLoss;
    return 100.0 - (100.0 / (1.0 + rs));
  }

  /// Computes MACD line (`EMA(fast) - EMA(slow)`), Signal line (`EMA(signal)` of
  /// MACD line), and Histogram (`MACD - Signal`).
  static MacdResult macd(
    List<double> values, {
    int fastPeriod = 12,
    int slowPeriod = 26,
    int signalPeriod = 9,
  }) {
    final n = values.length;
    final macdLine = List<double?>.filled(n, null);
    final signalLine = List<double?>.filled(n, null);
    final histogram = List<double?>.filled(n, null);

    if (fastPeriod <= 0 ||
        slowPeriod <= fastPeriod ||
        signalPeriod <= 0 ||
        n < slowPeriod) {
      return MacdResult(
        macdLine: macdLine,
        signalLine: signalLine,
        histogram: histogram,
      );
    }

    final fastEma = ema(values, fastPeriod);
    final slowEma = ema(values, slowPeriod);
    final compactMacd = <double>[];
    final compactIndices = <int>[];

    for (var i = 0; i < n; i++) {
      final f = fastEma[i];
      final s = slowEma[i];
      if (f != null && s != null) {
        final diff = f - s;
        macdLine[i] = diff;
        compactMacd.add(diff);
        compactIndices.add(i);
      }
    }

    final compactSignal = ema(compactMacd, signalPeriod);
    for (var j = 0; j < compactSignal.length; j++) {
      final sig = compactSignal[j];
      if (sig != null) {
        final origIdx = compactIndices[j];
        signalLine[origIdx] = sig;
        histogram[origIdx] = (macdLine[origIdx] ?? 0) - sig;
      }
    }

    return MacdResult(
      macdLine: macdLine,
      signalLine: signalLine,
      histogram: histogram,
    );
  }
}
