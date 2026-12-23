import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/screens/smart_calculator_screen.dart';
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

    test('formats currency metadata with symbol, code, name, and country', () {
      expect(
        CurrencyExchangeService.formatCurrencyLabel('INR'),
        '₹ INR — Indian Rupee (India)',
      );
      expect(
        CurrencyExchangeService.formatCurrencyLabel('USD'),
        '\$ USD — US Dollar (United States)',
      );
      expect(
        CurrencyExchangeService.formatCurrencyLabel('GBP'),
        '£ GBP — British Pound (United Kingdom)',
      );
      expect(
        CurrencyExchangeService.formatCurrencyLabel('EUR'),
        '€ EUR — Euro (Eurozone)',
      );
      expect(
        CurrencyExchangeService.formatCurrencyLabel('AED'),
        'د.إ AED — UAE Dirham (UAE)',
      );
      expect(
        CurrencyExchangeService.formatCurrencyLabel('CHF'),
        'CHF — Swiss Franc (Switzerland)',
      );
    });
  });

  group('Physical Keyboard Mapping & GST Widget Tests', () {
    test('maps digits, operators, enter, backspace, and clear cleanly', () {
      expect(
        SmartCalculatorScreen.mapPhysicalKey(LogicalKeyboardKey.digit7)?.token,
        '7',
      );
      expect(
        SmartCalculatorScreen.mapPhysicalKey(LogicalKeyboardKey.numpad9)?.token,
        '9',
      );
      expect(
        SmartCalculatorScreen.mapPhysicalKey(LogicalKeyboardKey.period)?.token,
        '.',
      );
      expect(
        SmartCalculatorScreen.mapPhysicalKey(
          LogicalKeyboardKey.numpadMultiply,
        )?.token,
        '×',
      );
      expect(
        SmartCalculatorScreen.mapPhysicalKey(
          LogicalKeyboardKey.numpadDivide,
        )?.token,
        '÷',
      );
      expect(
        SmartCalculatorScreen.mapPhysicalKey(
          LogicalKeyboardKey.minus,
        )?.token,
        '−',
      );
      expect(
        SmartCalculatorScreen.mapPhysicalKey(
          LogicalKeyboardKey.enter,
        )?.type,
        CalculatorKeyActionType.evaluate,
      );
      expect(
        SmartCalculatorScreen.mapPhysicalKey(
          LogicalKeyboardKey.equal,
        )?.type,
        CalculatorKeyActionType.evaluate,
      );
      expect(
        SmartCalculatorScreen.mapPhysicalKey(
          LogicalKeyboardKey.backspace,
        )?.type,
        CalculatorKeyActionType.backspace,
      );
      expect(
        SmartCalculatorScreen.mapPhysicalKey(
          LogicalKeyboardKey.escape,
        )?.type,
        CalculatorKeyActionType.clear,
      );
      expect(
        SmartCalculatorScreen.mapPhysicalKey(
          LogicalKeyboardKey.keyC,
        )?.type,
        CalculatorKeyActionType.clear,
      );
    });

    testWidgets(
      'GST tab supports 0% preset and decimal custom % (2.5% on 1000 -> 25 GST, 1025 total)',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final mockFx = CurrencyExchangeService(
          client: MockClient((_) async => http.Response('{}', 503)),
        );
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SmartCalculatorScreen(
              initialTabIndex: 4,
              exchangeService: mockFx,
              enablePhysicalKeyboard: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('0%'), findsOneWidget);
        expect(find.byKey(const ValueKey('gst_custom_rate_field')), findsOneWidget);

        await tester.enterText(
          find.byKey(const ValueKey('gst_custom_rate_field')),
          '2.5',
        );
        await tester.pumpAndSettle();

        expect(find.text('GST (2.5%)'), findsOneWidget);
        expect(find.text('₹25.00'), findsOneWidget);
        expect(find.text('₹1,025.00'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Currency tab renders metadata labels with zero overflow at 360px mobile and desktop',
      (tester) async {
        final mockFx = CurrencyExchangeService(
          client: MockClient((_) async => http.Response(
            jsonEncode({
              'base': 'USD',
              'date': '2026-12-22',
              'rates': {'INR': 85.0, 'EUR': 0.92, 'GBP': 0.79, 'AED': 3.67},
            }),
            200,
          )),
        );

        for (final size in const [Size(360, 800), Size(1280, 800)]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          await tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: SmartCalculatorScreen(
                initialTabIndex: 1,
                exchangeService: mockFx,
                enablePhysicalKeyboard: size.width >= 900,
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byKey(const ValueKey('fx_from_dropdown')), findsOneWidget);
          expect(find.byKey(const ValueKey('fx_to_dropdown')), findsOneWidget);
          expect(
            find.text('₹ INR — Indian Rupee (India)'),
            findsWidgets,
          );
          expect(tester.takeException(), isNull);
        }
        tester.view.resetPhysicalSize();
      },
    );

    testWidgets(
      'Physical keyboard listener is active on desktop/web and disabled on Android/iOS',
      (tester) async {
        final mockFx = CurrencyExchangeService(
          client: MockClient((_) async => http.Response('{}', 503)),
        );

        // Disabled mode (Android / iOS)
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SmartCalculatorScreen(
              initialTabIndex: 0,
              exchangeService: mockFx,
              enablePhysicalKeyboard: false,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('calculator_keyboard_listener')),
          findsNothing,
        );

        // Enabled mode (Desktop / Web)
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SmartCalculatorScreen(
              initialTabIndex: 0,
              exchangeService: mockFx,
              enablePhysicalKeyboard: true,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('calculator_keyboard_listener')),
          findsOneWidget,
        );

        // Verify physical key presses evaluate an expression: 2 + 3 Enter -> 5
        await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
        await tester.sendKeyEvent(LogicalKeyboardKey.numpadAdd);
        await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
        await tester.pumpAndSettle();
        expect(find.text('2+3'), findsOneWidget);
        expect(find.text('= 5'), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(find.text('5'), findsWidgets);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text('0'), findsWidgets);
      },
    );

    testWidgets(
      'Physical keyboard shortcuts are ignored when a TextField has focus',
      (tester) async {
        final mockFx = CurrencyExchangeService(
          client: MockClient((_) async => http.Response('{}', 503)),
        );
        final externalCtrl = TextEditingController();
        addTearDown(externalCtrl.dispose);

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SmartCalculatorScreen(
              initialTabIndex: 1,
              exchangeService: mockFx,
              enablePhysicalKeyboard: true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final amountField = find.byType(TextField).first;
        await tester.tap(amountField);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.digit9);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
