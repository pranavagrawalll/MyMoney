import 'package:flutter_test/flutter_test.dart';
import 'package:mymoney/services/investment_historical_price_service.dart';
import 'package:mymoney/services/technical_indicators.dart';

void main() {
  group('TechnicalIndicators', () {
    test('sma computes rolling arithmetic mean after warmup period', () {
      final values = [10.0, 20.0, 30.0, 40.0, 50.0];
      final res = TechnicalIndicators.sma(values, 3);
      expect(res, [null, null, 20.0, 30.0, 40.0]);
    });

    test('ema seeds with SMA and applies smoothing multiplier', () {
      final values = [2.0, 4.0, 6.0, 8.0, 10.0];
      final res = TechnicalIndicators.ema(values, 3);
      expect(res[0], isNull);
      expect(res[1], isNull);
      // Seed SMA(3) = (2 + 4 + 6) / 3 = 4.0
      expect(res[2], closeTo(4.0, 1e-9));
      // k = 2 / (3 + 1) = 0.5 -> (8 - 4) * 0.5 + 4 = 6.0
      expect(res[3], closeTo(6.0, 1e-9));
      // (10 - 6) * 0.5 + 6 = 8.0
      expect(res[4], closeTo(8.0, 1e-9));
    });

    test('bollingerBands produces symmetric upper/lower bands around middle SMA', () {
      final values = List<double>.generate(25, (i) => 100.0 + (i.isEven ? 2.0 : -2.0));
      final bb = TechnicalIndicators.bollingerBands(values, period: 20);
      expect(bb.middle[18], isNull);
      expect(bb.middle[19], closeTo(100.0, 1e-9));
      // Constant +/-2 around 100 has sample population stddev = 2 -> upper=104, lower=96
      expect(bb.upper[19], closeTo(104.0, 1e-9));
      expect(bb.lower[19], closeTo(96.0, 1e-9));
    });

    test('vwap weights typical price by bar volume', () {
      final day = DateTime(2026, 12, 15, 9, 15);
      final pts = [
        HistoricalPricePoint(
          date: day,
          price: 100,
          high: 102,
          low: 98,
          open: 99,
          volume: 100,
          isIntraday: true,
          assetType: 'ETFs',
          purity: 'ETF',
          source: 'Groww',
          market: 'NSE',
        ),
        HistoricalPricePoint(
          date: day.add(const Duration(minutes: 5)),
          price: 110,
          high: 113,
          low: 107,
          open: 108,
          volume: 300,
          isIntraday: true,
          assetType: 'ETFs',
          purity: 'ETF',
          source: 'Groww',
          market: 'NSE',
        ),
      ];
      final res = TechnicalIndicators.vwap(pts);
      // Bar 0 typical = 100 * 100 = 10000 / 100 = 100
      expect(res[0], closeTo(100.0, 1e-9));
      // Bar 1 typical = 110 * 300 = 33000 -> total 43000 / 400 = 107.5
      expect(res[1], closeTo(107.5, 1e-9));
    });

    test('rsi stays bounded [0, 100] and detects uptrend/flat markets', () {
      final up = List<double>.generate(20, (i) => 100.0 + i * 2.0);
      final upRsi = TechnicalIndicators.rsi(up, period: 14);
      expect(upRsi[13], isNull);
      expect(upRsi[14], closeTo(100.0, 1e-9));

      final flat = List<double>.filled(20, 100.0);
      final flatRsi = TechnicalIndicators.rsi(flat, period: 14);
      expect(flatRsi[14], closeTo(50.0, 1e-9));
    });

    test('macd emits macdLine after slow period and signal/histogram after signal warmup', () {
      final trend = List<double>.generate(40, (i) => 100.0 + i * 1.5);
      final m = TechnicalIndicators.macd(trend);
      expect(m.macdLine[24], isNull);
      expect(m.macdLine[25], isNotNull);
      expect(m.macdLine[25]!, greaterThan(0));
      expect(m.signalLine[32], isNull);
      expect(m.signalLine[33], isNotNull);
      expect(m.histogram[33], closeTo(m.macdLine[33]! - m.signalLine[33]!, 1e-9));
    });
  });
}
