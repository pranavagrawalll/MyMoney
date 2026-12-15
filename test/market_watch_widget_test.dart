import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:mymoney/database/app_database.dart';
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
      const MaterialApp(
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
      const MaterialApp(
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
    expect(tester.takeException(), isNull);
  });
}
