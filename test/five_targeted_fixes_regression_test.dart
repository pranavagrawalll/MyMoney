import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/safekeeping_entry.dart';
import 'package:mymoney/repositories/safekeeping_repository.dart';
import 'package:mymoney/screens/gst_awareness_screen.dart';
import 'package:mymoney/screens/safekeeping_screen.dart';
import 'package:mymoney/services/bill_scan_service.dart';
import 'package:mymoney/services/tutorial_preferences.dart';
import 'package:mymoney/widgets/charts/interactive_chart_viewport.dart';
import 'package:mymoney/widgets/investment_price_history_section.dart';
import 'package:mymoney/widgets/market_charts/market_price_painters.dart';
import 'package:mymoney/widgets/undo_delete_toast.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory testDir;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    testDir = await Directory.systemTemp.createTemp('mymoney_five_fixes_');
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
    await AppDatabase.instance.close();
    final dbFile = File('${testDir.path}/mymoney.db');
    if (await dbFile.exists()) {
      await dbFile.delete();
    }
    AppDatabase.setDatabasePathForTesting('${testDir.path}/mymoney.db');
  });

  tearDown(() async {
    await AppDatabase.instance.close();
  });

  testWidgets('1. Safekeeping uses UndoDeleteBanner matching Transactions/Investment and supports Undo + 4s auto-dismiss', (
    tester,
  ) async {
    final repo = SafekeepingRepository();
    await TutorialPreferences.instance.skipPage('analysis_safekeeping');
    await tester.runAsync(() async {
      await repo.addEntry(
        SafekeepingEntry(
          id: 'sk_undo_banner_1',
          counterparty: 'Meera',
          direction: SafekeepingDirection.given,
          amount: 1200,
          date: DateTime(2026, 12, 20),
        ),
      );
    });

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SafekeepingScreen(repository: repo),
      ),
    );
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump(const Duration(milliseconds: 30));
    }

    expect(find.text('Meera'), findsOneWidget);

    // Trigger delete -> uses UndoDeleteBanner (not SnackBar) and reduces displayed balance.
    await tester.tap(find.byTooltip('Entry actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byType(UndoDeleteBanner), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.text('Entry moved to trash.'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);
    expect(find.text('₹0.00'), findsAtLeastNWidgets(2));

    // Tapping Undo cancels pending deletion immediately and restores open balance.
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.byType(UndoDeleteBanner), findsNothing);
    expect(find.text('Meera'), findsOneWidget);
    expect(find.text('₹1200.00'), findsAtLeastNWidgets(1));

    // Trigger delete again and verify 4s auto-dismiss commits the soft-delete.
    await tester.tap(find.byTooltip('Entry actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 120)),
    );
    await tester.pump();
    expect(find.byType(UndoDeleteBanner), findsNothing);
    final remaining = await tester.runAsync(() => repo.getEntries());
    expect(remaining, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
  });

  testWidgets('2. Desktop (macOS/Windows) restores full-width chart layout while Android/iOS auto-adjust', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final db = await AppDatabase.instance.database;
      final start = DateTime.now().subtract(const Duration(days: 29));
      for (var i = 0; i < 30; i++) {
        final d = start.add(Duration(days: i));
        await db.insert('investment_price_history', {
          'id': 'gold_layout_$i',
          'asset_type': 'Gold',
          'asset_name': 'Gold 24K',
          'symbol': 'GOLD_24K',
          'market': 'INDIA',
          'purity': '24K',
          'quote_side': 'SELL',
          'price': 7500.0 + i * 10,
          'currency': 'INR',
          'price_unit': 'gram',
          'source': 'IBJA',
          'price_status': 'historical',
          'as_of': d.toIso8601String(),
          'fetched_at': DateTime.now().toIso8601String(),
          'granularity': 'daily',
        });
      }
    });

    Future<Size> measureMainViewport(TargetPlatform platform, Size windowSize) async {
      debugDefaultTargetPlatformOverride = platform;
      tester.view.physicalSize = windowSize;
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey('layout_${platform.name}_${windowSize.width}'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: InvestmentPriceHistorySection(),
            ),
          ),
        ),
      );
      for (var i = 0; i < 8; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await tester.pump(const Duration(milliseconds: 40));
      }
      final viewport = find.byType(InteractiveChartViewport).first;
      expect(viewport, findsOneWidget);
      final size = tester.getSize(viewport);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      debugDefaultTargetPlatformOverride = null;
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      return size;
    }

    // Desktop macOS & Windows expand beyond the old 520px square clamp.
    final macSize = await measureMainViewport(
      TargetPlatform.macOS,
      const Size(1200, 820),
    );
    expect(macSize.width, greaterThan(800));
    expect(macSize.height, 400);

    final winSize = await measureMainViewport(
      TargetPlatform.windows,
      const Size(1200, 820),
    );
    expect(winSize.width, greaterThan(800));
    expect(winSize.height, 400);

    // Mobile Android auto-adjusts cleanly between compact and tall phones.
    final smallAndroid = await measureMainViewport(
      TargetPlatform.android,
      const Size(360, 640),
    );
    final tallAndroid = await measureMainViewport(
      TargetPlatform.android,
      const Size(430, 932),
    );
    expect(tallAndroid.height, greaterThan(smallAndroid.height));
  });

  testWidgets('3. Indicators warm up from full history so 30D has zero mid-way start and RSI/MACD align', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final db = await AppDatabase.instance.database;
      final start = DateTime.now().subtract(const Duration(days: 79));
      for (var i = 0; i < 80; i++) {
        final d = start.add(Duration(days: i));
        final base = 100.0 + i * 0.8 + (i.isEven ? 1.2 : -0.7);
        await db.insert('investment_price_history', {
          'id': 'etf_warmup_$i',
          'asset_type': 'ETFs',
          'asset_name': 'GOLDBEES',
          'symbol': 'GOLDBEES.NS',
          'market': 'NSE',
          'purity': 'ETF',
          'quote_side': 'CLOSE',
          'price': base + 0.5,
          'currency': 'INR',
          'price_unit': 'unit',
          'source':
              'Groww • NSE [OHLC:${base.toStringAsFixed(2)}|${(base + 1.0).toStringAsFixed(2)}|${(base - 0.8).toStringAsFixed(2)}|15000]',
          'price_status': 'historical',
          'as_of': d.toIso8601String(),
          'fetched_at': DateTime.now().toIso8601String(),
          'granularity': 'daily',
        });
      }
    });

    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      debugDefaultTargetPlatformOverride = null;
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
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
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 40));
    }

    // Switch to ETFs and select 30D range (which has 50+ prior warmup days in SQLite).
    await tester.tap(find.text('Gold (IBJA)'));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.text('ETFs (Groww Live)').last);
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 40));
    }

    await tester.tap(find.text('90 days'));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.text('30 days').last);
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 40));
    }

    // Enable all 7 indicators.
    for (final label in [
      'SMA 20',
      'EMA 9',
      'EMA 20',
      'BB (20,2)',
      'VWAP',
      'RSI (14)',
      'MACD (12,26,9)',
    ]) {
      await tester.tap(find.widgetWithText(FilterChip, label));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 300));

    final candlePainter = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((w) => w.painter)
        .whereType<MarketCandlestickChartPainter>()
        .single;
    final rsiPainter = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((w) => w.painter)
        .whereType<MarketRsiChartPainter>()
        .single;
    final macdPainter = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((w) => w.painter)
        .whereType<MarketMacdChartPainter>()
        .single;

    // Every indicator starts populated at index 0 (no awkward mid-chart gap).
    expect(candlePainter.overlays, hasLength(4));
    for (final overlay in candlePainter.overlays) {
      expect(overlay.values.length, candlePainter.points.length);
      expect(overlay.values.first, isNotNull, reason: '${overlay.label} at 0');
    }
    expect(candlePainter.bollinger, isNotNull);
    expect(candlePainter.bollinger!.upper.first, isNotNull);
    expect(candlePainter.bollinger!.middle.first, isNotNull);
    expect(candlePainter.bollinger!.lower.first, isNotNull);
    expect(rsiPainter.values.length, candlePainter.points.length);
    expect(rsiPainter.values.first, isNotNull);
    expect(macdPainter.macd.macdLine.length, candlePainter.points.length);
    expect(macdPainter.macd.macdLine.first, isNotNull);
    expect(macdPainter.macd.signalLine.first, isNotNull);
    expect(macdPainter.macd.histogram.first, isNotNull);

    // Main, RSI, and MACD viewports share exact horizontal width so bars align.
    final candleSize = tester.getSize(
      find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is MarketCandlestickChartPainter,
      ),
    );
    final rsiSize = tester.getSize(
      find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is MarketRsiChartPainter,
      ),
    );
    final macdSize = tester.getSize(
      find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is MarketMacdChartPainter,
      ),
    );
    expect(rsiSize.width, closeTo(candleSize.width, 0.5));
    expect(macdSize.width, closeTo(candleSize.width, 0.5));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
  });

  testWidgets('4 & 5. Scan a bill is near top, auto-feeds GSTIN & details, and preserves transparent CAPTCHA-gated labels', (
    tester,
  ) async {
    final mockScan = BillScanResult(
      attachment: PickedBillAttachment(
        name: 'invoice.pdf',
        path: 'data:application/pdf;base64,',
        bytes: Uint8List(0),
        isPdf: true,
      ),
      merchant: 'Acme Traders',
      amount: 1450.0,
      date: DateTime(2026, 12, 20),
      category: 'Shopping',
      fingerprint: 'fp_1',
      alreadyScanned: false,
      gstin: '27AAPFU0939F1ZV',
      invoiceNumber: 'INV-2026-42',
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: GstAwarenessScreen(
          onScanBillResult: () async => mockScan,
          onOpenCoinsWallet: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Scan a bill button is positioned prominently above the GSTIN input field.
    final scanBtn = find.byKey(const ValueKey('gst_scan_bill_primary_btn'));
    final gstinInput = find.byKey(const ValueKey('gst_gstin_input'));
    expect(scanBtn, findsOneWidget);
    expect(gstinInput, findsOneWidget);
    expect(
      tester.getTopLeft(scanBtn).dy,
      lessThan(tester.getTopLeft(gstinInput).dy),
    );

    // No fake local captcha widget exists.
    expect(find.textContaining('Enter Captcha'), findsNothing);
    expect(find.textContaining('Verify Captcha'), findsNothing);

    // Tapping Scan a bill populates GSTIN & Trade Name and triggers GST check automatically.
    await tester.tap(scanBtn);
    await tester.pumpAndSettle();

    expect(find.text('27AAPFU0939F1ZV'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Format and check digit are valid'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Format and check digit are valid'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('INV-2026-42 (from scanned bill)'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('27 — Maharashtra'), findsAtLeastNWidgets(1));
    expect(find.text('Acme Traders (from scanned bill)'), findsOneWidget);
    expect(find.text('INV-2026-42 (from scanned bill)'), findsOneWidget);
    expect(find.text('Legal Name'), findsNothing);
    expect(find.text('Aadhaar / e-KYC Status'), findsNothing);
    expect(find.text('Core Activity'), findsNothing);
    expect(
      find.text('Requires official GSTN lookup (CAPTCHA-gated)'),
      findsNothing,
    );
  });
}
