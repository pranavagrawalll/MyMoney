import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mymoney/services/currency_exchange_service.dart';
import 'package:mymoney/services/smart_calculator_engine.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('SmartCalculatorEngine Expression Parser', () {
    test('evaluates basic expressions with operator precedence', () {
      expect(SmartCalculatorEngine.evaluate('2+3×4').value, 14);
      expect(SmartCalculatorEngine.evaluate('(2+3)×4').value, 20);
      expect(SmartCalculatorEngine.evaluate('100÷4−5').value, 20);
      expect(SmartCalculatorEngine.evaluate('200×15%').value, 30);
      expect(SmartCalculatorEngine.evaluate('-5+8').value, 3);
      expect(SmartCalculatorEngine.evaluate('10/0').isValid, isFalse);
    });

    test('evaluates scientific expressions in DEG and RAD modes', () {
      expect(
        SmartCalculatorEngine.evaluate('sin(30)', degreeMode: true).value!,
        closeTo(0.5, 1e-9),
      );
      expect(
        SmartCalculatorEngine.evaluate('cos(60)', degreeMode: true).value!,
        closeTo(0.5, 1e-9),
      );
      expect(
        SmartCalculatorEngine.evaluate('tan(45)', degreeMode: true).value!,
        closeTo(1.0, 1e-9),
      );
      expect(
        SmartCalculatorEngine.evaluate('sin(π/2)', degreeMode: false).value!,
        closeTo(1.0, 1e-9),
      );
      expect(
        SmartCalculatorEngine.evaluate('log(1000)').value!,
        closeTo(3.0, 1e-9),
      );
      expect(
        SmartCalculatorEngine.evaluate('ln(e)').value!,
        closeTo(1.0, 1e-9),
      );
      expect(SmartCalculatorEngine.evaluate('√(144)').value, 12);
      expect(SmartCalculatorEngine.evaluate('2^10').value, 1024);
      expect(SmartCalculatorEngine.evaluate('5!').value, 120);
      expect(
        SmartCalculatorEngine.evaluate('2π').value!,
        closeTo(2 * math.pi, 1e-9),
      );
      expect(SmartCalculatorEngine.evaluate('2(3+4)').value, 14);
    });
  });

  group('Finance Formulas & Unit Converter', () {
    test('calculates EMI accurately', () {
      final res = SmartCalculatorEngine.calculateEmi(
        principal: 100000,
        annualRatePercent: 12,
        tenureMonths: 12,
      );
      expect(res.monthlyEmi, closeTo(8884.88, 0.05));
      expect(res.totalInterest, closeTo(6618.55, 0.5));
    });

    test('calculates SIP accurately', () {
      final res = SmartCalculatorEngine.calculateSip(
        monthlyAmount: 5000,
        expectedAnnualReturnPercent: 12,
        years: 10,
      );
      expect(res.totalInvested, 600000);
      expect(res.estimatedValue, greaterThan(1100000));
    });

    test('calculates GST add/remove with stacked discounts', () {
      final add = SmartCalculatorEngine.calculateGst(
        amount: 1000,
        gstPercent: 18,
        isExclusive: true,
        discount1Percent: 10,
        discount2Percent: 10,
      );
      expect(add.taxableAmount, closeTo(810, 1e-6));
      expect(add.gstAmount, closeTo(145.8, 1e-6));
      expect(add.totalAmount, closeTo(955.8, 1e-6));

      final remove = SmartCalculatorEngine.calculateGst(
        amount: 1180,
        gstPercent: 18,
        isExclusive: false,
      );
      expect(remove.taxableAmount, closeTo(1000, 1e-6));
      expect(remove.gstAmount, closeTo(180, 1e-6));
    });

    test('calculates split bill and tip', () {
      final split = SmartCalculatorEngine.calculateSplitBill(
        totalAmount: 1000,
        people: 4,
        tipPercent: 10,
      );
      expect(split.tipAmount, 100);
      expect(split.grandTotal, 1100);
      expect(split.perPerson, 275);
    });

    test('converts units across categories including temperature', () {
      expect(
        SmartCalculatorEngine.convertUnit(
          category: UnitCategory.length,
          value: 1,
          fromSymbol: 'km',
          toSymbol: 'm',
        ),
        1000,
      );
      expect(
        SmartCalculatorEngine.convertUnit(
          category: UnitCategory.temperature,
          value: 100,
          fromSymbol: '°C',
          toSymbol: '°F',
        ),
        closeTo(212, 1e-6),
      );
      expect(
        SmartCalculatorEngine.convertUnit(
          category: UnitCategory.data,
          value: 1,
          fromSymbol: 'GB',
          toSymbol: 'MB',
        ),
        1024,
      );
    });

    test('persists Smart History Tape with editable labels', () async {
      final entry = CalculatorHistoryEntry(
        id: 'h1',
        expression: '4500+1200',
        result: 5700,
        formattedResult: '5700',
        label: 'Hostel rent',
        createdAt: DateTime(2026, 12, 22),
      );
      await SmartCalculatorEngine.saveHistory([entry]);
      final loaded = await SmartCalculatorEngine.loadHistory();
      expect(loaded, hasLength(1));
      expect(loaded.first.label, 'Hostel rent');
      expect(loaded.first.result, 5700);
    });
  });

  group('CurrencyExchangeService', () {
    test('fetches live rates, computes delta, and falls back to offline cache', () async {
      var failNetwork = false;
      final client = MockClient((req) async {
        if (failNetwork) {
          throw http.ClientException('Offline');
        }
        if (req.url.path.endsWith('/latest')) {
          return http.Response(
            jsonEncode({
              'base': 'USD',
              'date': '2026-12-22',
              'rates': {'INR': 85.0, 'EUR': 0.92},
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'base': 'USD',
            'date': '2026-12-15',
            'rates': {'INR': 84.0},
          }),
          200,
        );
      });

      final service = CurrencyExchangeService(client: client);
      final live = await service.fetchLatestRates(baseCurrency: 'USD');
      expect(live, isNotNull);
      expect(live!.isFromCache, isFalse);
      expect(live.rateFor('INR'), 85.0);

      final delta = await service.fetchHistoricalDelta(
        baseCurrency: 'USD',
        targetCurrency: 'INR',
        currentRate: 85.0,
        daysAgo: 7,
      );
      expect(delta, isNotNull);
      expect(delta!.absoluteChange, closeTo(1.0, 1e-6));
      expect(delta.percentChange, closeTo(1.1905, 0.01));

      failNetwork = true;
      final cached = await service.fetchLatestRates(baseCurrency: 'USD');
      expect(cached, isNotNull);
      expect(cached!.isFromCache, isTrue);
      expect(cached.rateFor('INR'), 85.0);
    });
  });
}
