import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/widgets/financial_analysis_charts.dart';
import 'package:mymoney/widgets/investment_market_watch.dart';
import 'package:mymoney/widgets/investment_price_history_section.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory testDir;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    testDir = await Directory.systemTemp.createTemp('mymoney_widget_watch_');
    AppDatabase.setDatabasePathForTesting('${testDir.path}/mymoney.db');
  });

  tearDownAll(() async {
    await AppDatabase.instance.close();
    AppDatabase.setDatabasePathForTesting(null);
    if (await testDir.exists()) {
      await testDir.delete(recursive: true);
    }
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    await AppDatabase.instance.close();
    await AppDatabase.instance.database;
    debugDefaultTargetPlatformOverride = null;
  });

  tearDown(() async {
    await AppDatabase.instance.close();
  });

  testWidgets('InvestmentPriceHistorySection switches to Custom Stocks, ETFs, Copper and opens/closes Add stock dialog without _dependents.isEmpty errors', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: InvestmentPriceHistorySection(),
          ),
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 250)));
    await tester.pump();

    // Switch dropdown from Gold (IBJA) to Custom Stocks (Groww Live).
    final goldDropdown = find.text('Gold (IBJA)');
    expect(goldDropdown, findsOneWidget);
    await tester.tap(goldDropdown);
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Custom Stocks (Groww Live)').last);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
    await tester.pump(const Duration(milliseconds: 300));

    // Open Add stock dialog and cancel it cleanly (regression check for _dependents.isEmpty).
    final addFirstStock = find.text('Add your first stock');
    expect(addFirstStock, findsOneWidget);
    await tester.tap(addFirstStock);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Add custom stock'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pump(const Duration(milliseconds: 300));

    // Also switch to ETFs (Groww Live) and Physical Copper (LME) cleanly.
    await tester.tap(find.text('Custom Stocks (Groww Live)'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('ETFs (Groww Live)').last);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('GOLDBEES.NS'), findsOneWidget);

    await tester.tap(find.text('ETFs (Groww Live)'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Physical Copper (LME)').last);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
    await tester.pump(const Duration(milliseconds: 300));

    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump();
  });

  testWidgets('InvestmentMarketWatch mounts Physical Copper, Copper & Scrap, and Historical Analysis cleanly', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: InvestmentMarketWatch()),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
    await tester.pump();

    expect(find.text('Physical Copper — LME Cathode Benchmark'), findsOneWidget);
    expect(find.text('Copper & Scrap Market'), findsOneWidget);
    expect(find.text('Historical Market Analysis'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
  });

  testWidgets('FinancialAnalysisCharts renders Bar, Line, Pie, and Histogram charts', (
    WidgetTester tester,
  ) async {
    final sample = <AnalysisTransactionData>[
      (
        date: DateTime(2026, 11, 5),
        amount: 20000,
        isIncome: true,
        category: 'Salary',
        isEmergency: false,
        isInvestment: false,
      ),
      (
        date: DateTime(2026, 11, 10),
        amount: 4500,
        isIncome: false,
        category: 'Food',
        isEmergency: false,
        isInvestment: false,
      ),
      (
        date: DateTime(2026, 12, 5),
        amount: 25000,
        isIncome: true,
        category: 'Salary',
        isEmergency: false,
        isInvestment: false,
      ),
      (
        date: DateTime(2026, 12, 8),
        amount: 6000,
        isIncome: false,
        category: 'Gold',
        isEmergency: false,
        isInvestment: true,
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: FinancialAnalysisCharts(
              transactions: sample,
              accentColor: const Color(0xFF193B66),
              cardColor: Colors.white,
              chartColor: const Color(0xFF3D78B8),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.textContaining('Bar Graph'), findsOneWidget);
    expect(find.textContaining('Line Graph'), findsOneWidget);
    expect(find.textContaining('Pie Chart'), findsOneWidget);
    expect(find.textContaining('Histogram'), findsOneWidget);
    expect(find.textContaining('Weekday Pattern'), findsOneWidget);
    expect(find.textContaining('Top Category:'), findsOneWidget);

    // Switch Pie Chart breakdown mode between Categories, Channels, and Income.
    await tester.ensureVisible(find.text('Channels'));
    await tester.pump();
    await tester.tap(find.text('Channels'));
    await tester.pump();
    expect(find.textContaining('Outflow Types'), findsOneWidget);
    await tester.tap(find.text('Income'));
    await tester.pump();
    expect(find.textContaining('Income Sources'), findsOneWidget);
    await tester.tap(find.text('Categories'));
    await tester.pump();
    await tester.ensureVisible(find.text('Customize'));
    await tester.pump();

    // Open & apply Customize Visual Analytics dialog cleanly.
    await tester.tap(find.text('Customize'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Customize Visual Analytics'), findsOneWidget);
    await tester.tap(find.text('8 bins'));
    await tester.tap(find.text('Apply'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Groww charts run continuously without pause, support expert indicators, and switch Candles/Line cleanly', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      final db = await AppDatabase.instance.database;
      final start = DateTime.now().subtract(const Duration(days: 35));
      for (var i = 0; i < 36; i++) {
        final d = start.add(Duration(days: i));
        final base = 60.0 + i * 0.4 + (i.isEven ? 0.5 : -0.3);
        await db.insert('investment_price_history', {
          'id': 'goldbees_$i',
          'asset_type': 'ETFs',
          'asset_name': 'GOLDBEES',
          'symbol': 'GOLDBEES.NS',
          'market': 'NSE',
          'purity': 'ETF',
          'quote_side': 'CLOSE',
          'price': base + 0.3,
          'currency': 'INR',
          'price_unit': 'unit',
          'source':
              'Groww • NSE [OHLC:${base.toStringAsFixed(2)}|${(base + 0.8).toStringAsFixed(2)}|${(base - 0.5).toStringAsFixed(2)}|12000]',
          'price_status': 'live',
          'as_of': d.toIso8601String(),
          'fetched_at': DateTime.now().toIso8601String(),
          'granularity': 'daily',
        });
      }
    });

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: InvestmentPriceHistorySection(),
          ),
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 250)));
    await tester.pump();

    // Switch to ETFs (Groww Live).
    await tester.tap(find.text('Gold (IBJA)'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('ETFs (Groww Live)').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)),
      );
      await tester.pump();
    }

    // Confirm live clock badge exists and no pause button exists.
    expect(find.textContaining('LIVE • '), findsOneWidget);
    expect(find.byTooltip('Pause live candle stream'), findsNothing);
    expect(find.byIcon(Icons.pause_circle_outline_rounded), findsNothing);

    // Advance live clock by 2 seconds and confirm timer keeps ticking without error.
    await tester.pump(const Duration(seconds: 2));
    expect(find.textContaining('LIVE • '), findsOneWidget);

    // Toggle expert indicators directly on Candles chart.
    for (final label in [
      'SMA 20',
      'EMA 9',
      'BB (20,2)',
      'VWAP',
      'RSI (14)',
      'MACD (12,26,9)',
    ]) {
      await tester.tap(find.widgetWithText(FilterChip, label));
      await tester.pump();
    }
    expect(find.text('Indicators (6)'), findsOneWidget);
    expect(find.textContaining('SMA20: ₹'), findsOneWidget);
    expect(find.textContaining('EMA9: ₹'), findsOneWidget);
    expect(find.text('RSI (14)'), findsAtLeastNWidgets(2));
    expect(find.text('MACD (12, 26, 9)'), findsOneWidget);

    // Switch to Line chart and verify overlays + oscillators + live clock continue cleanly.
    await tester.tap(find.text('Line'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('LIVE • '), findsOneWidget);
    expect(find.textContaining('SMA20: ₹'), findsOneWidget);
    expect(find.text('MACD (12, 26, 9)'), findsOneWidget);

    // Open and close the Trading Indicators dialog cleanly.
    await tester.tap(find.text('Indicators (6)'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Trading Indicators'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pump(const Duration(milliseconds: 300));

    // Open and apply Customize Market Chart zoom window cleanly.
    await tester.tap(find.text('Customize'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Customize Market Chart'), findsOneWidget);
    await tester.tap(find.text('Last 30'));
    await tester.tap(find.text('Apply'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Last 30'), findsOneWidget);

    expect(tester.takeException(), isNull);

    // Dispose widget tree so live timers cancel cleanly with zero pending timers.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
    await tester.pump();
  });
}
