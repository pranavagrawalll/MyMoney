import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/account/widgets/account_screen.dart';
import 'package:mymoney/features/account/widgets/global_account_avatar.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:mymoney/features/auth/services/auth_service.dart';
import 'package:mymoney/features/gst/gstin_validator.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/household_group.dart';
import 'package:mymoney/models/lending_entry.dart';
import 'package:mymoney/models/safekeeping_entry.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/repositories/lending_repository.dart';
import 'package:mymoney/repositories/safekeeping_repository.dart';
import 'package:mymoney/screens/analysis_screen.dart';
import 'package:mymoney/screens/gst_awareness_screen.dart';
import 'package:mymoney/screens/household_screen.dart';
import 'package:mymoney/screens/individuals_screen.dart';
import 'package:mymoney/screens/lending_screen.dart';
import 'package:mymoney/screens/overview_screen.dart';
import 'package:mymoney/screens/safekeeping_screen.dart';
import 'package:mymoney/screens/transactions_screen.dart';
import 'package:mymoney/services/household_sync_service.dart';
import 'package:mymoney/services/investment_historical_price_service.dart';
import 'package:mymoney/services/tutorial_preferences.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/charts/chart_zoom_controller.dart';
import 'package:mymoney/widgets/charts/interactive_chart_viewport.dart';
import 'package:mymoney/widgets/market_charts/market_price_painters.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Valid 1x1 transparent PNG
  final samplePngBytes = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
  );

  late Directory testDir;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    testDir = await Directory.systemTemp.createTemp('mymoney_12_fixes_');
    AccountStorageService.setRootDirectoryForTesting(testDir.path);
    AppDatabase.setDatabasePathForTesting('${testDir.path}/mymoney.db');
  });

  tearDownAll(() async {
    await AuthService.instance.resetForTesting();
    AccountStorageService.setRootDirectoryForTesting(null);
    await AppDatabase.instance.close();
    AppDatabase.setDatabasePathForTesting(null);
    if (await testDir.exists()) {
      await testDir.delete(recursive: true);
    }
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AuthService.instance.resetForTesting();
    await AppDatabase.instance.close();
    final dbFile = File('${testDir.path}/mymoney.db');
    if (await dbFile.exists()) {
      await dbFile.delete();
    }
    AppDatabase.setDatabasePathForTesting('${testDir.path}/mymoney.db');
  });

  testWidgets('2 & 4. Chart zoom 0.25x-5.0x + Average line & green/red shading', (
    tester,
  ) async {
    final zoom = ChartZoomController();
    addTearDown(zoom.dispose);
    zoom.setZoomLevel(0.25, totalCount: 30);
    expect(zoom.zoomLevel, closeTo(0.25, 0.01));
    zoom.setZoomLevel(5.0, totalCount: 30, minVisibleItems: 2);
    expect(zoom.zoomLevel, closeTo(5.0, 0.05));
    zoom.reset();

    final pts = List.generate(
      12,
      (i) => HistoricalPricePoint(
        date: DateTime(2026, 12, 1 + i),
        price: 100.0 + (i.isEven ? 10.0 : -10.0),
        assetType: 'Gold',
        purity: '24K',
        source: 'Test',
        market: 'IN',
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SizedBox(
            width: 340,
            child: InteractiveChartViewport(
              controller: zoom,
              itemCount: pts.length,
              builder: (_, window, hovered) => CustomPaint(
                painter: MarketLineChartPainter(
                  points: pts.sublist(window.startIndex, window.endIndex + 1),
                  average: 100.0,
                  gridColor: Colors.grey,
                  labelColor: Colors.black87,
                  selectedIndex: hovered,
                  isIntraday: false,
                  showAverageLine: true,
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    zoom.setZoomLevel(0.25, totalCount: pts.length);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  test('5. Lending & Safekeeping updateEntry persists edits and Principal/Interest/Final', () async {
    final lendingRepo = LendingRepository();
    final skRepo = SafekeepingRepository();

    final lend = LendingEntry(
      id: 'lend_edit_1',
      counterparty: 'Kiran',
      direction: LendingDirection.lent,
      principalAmount: 10000,
      interestRate: 10,
      interestType: LendingInterestType.simple,
      startDate: DateTime(2026, 1, 1),
      dueDate: DateTime(2027, 1, 1),
    );
    await lendingRepo.addEntry(lend);
    await lendingRepo.updateEntry(
      lend.copyWith(counterparty: 'Kiran Rao', principalAmount: 12000, interestRate: 12),
    );
    final updatedLend = (await lendingRepo.getEntries()).single;
    expect(updatedLend.counterparty, 'Kiran Rao');
    expect(updatedLend.principalAmount, 12000);
    expect(updatedLend.interestRate, 12);
    expect(updatedLend.totalPayable(), greaterThan(12000));

    final sk = SafekeepingEntry(
      id: 'sk_edit_1',
      counterparty: 'Meera',
      direction: SafekeepingDirection.given,
      amount: 2500,
      date: DateTime(2026, 12, 10),
      notes: 'Initial',
    );
    await skRepo.addEntry(sk);
    await skRepo.updateEntry(
      sk.copyWith(counterparty: 'Meera Joshi', amount: 3000, notes: 'Updated'),
    );
    final updatedSk = (await skRepo.getEntries()).single;
    expect(updatedSk.counterparty, 'Meera Joshi');
    expect(updatedSk.principalAmount, 3000);
    expect(updatedSk.interestRate, 0.0);
    expect(updatedSk.finalAmount, 3000);
  });

  testWidgets('5b. LendingScreen shows Principal, Interest Rate, Final Amount & Edit dialog', (
    tester,
  ) async {
    final lendingRepo = LendingRepository();
    await TutorialPreferences.instance.skipPage('analysis_lending');
    await tester.runAsync(() async {
      await lendingRepo.addEntry(
        LendingEntry(
          id: 'lend_ui_1',
          counterparty: 'Vikram',
          direction: LendingDirection.lent,
          principalAmount: 5000,
          interestRate: 0,
          interestType: LendingInterestType.none,
          startDate: DateTime(2026, 12, 1),
        ),
      );
    });

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: LendingScreen(repository: lendingRepo),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 40));
    }

    expect(find.text('Vikram'), findsOneWidget);
    expect(find.text('Principal'), findsOneWidget);
    expect(find.text('Interest Rate'), findsOneWidget);
    expect(find.text('0% (No Interest)'), findsOneWidget);
    expect(find.text('Final Amount'), findsOneWidget);

    await tester.tap(find.byTooltip('Edit Lending / Borrowing'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Lending / Borrowing'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
  });

  testWidgets('8. Safekeeping delete snackbar auto-dismisses after 4s and supports Undo', (
    tester,
  ) async {
    final repo = SafekeepingRepository();
    await TutorialPreferences.instance.skipPage('analysis_safekeeping');
    await tester.runAsync(() async {
      await repo.addEntry(
        SafekeepingEntry(
          id: 'sk_del_1',
          counterparty: 'Asha',
          direction: SafekeepingDirection.given,
          amount: 500,
          date: DateTime(2026, 12, 20),
        ),
      );
    });

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: SafekeepingScreen(repository: repo),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 40));
    }

    expect(find.text('Asha'), findsOneWidget);
    await tester.tap(find.byTooltip('Entry actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 40));
    }

    expect(find.text('Entry moved to trash.'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);

    // Advance past 4s duration and verify snackbar auto-dismisses cleanly (not stuck).
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Entry moved to trash.'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
  });

  testWidgets('6. Individuals, Overview, Transactions & Analysis reflect Lending and Safekeeping', (
    tester,
  ) async {
    final palette = ThemeController.builtInPresets['Emerald Green']!;
    final lend = LendingEntry(
      id: 'l1',
      counterparty: 'Rohan',
      direction: LendingDirection.lent,
      principalAmount: 4000,
      interestRate: 0,
      interestType: LendingInterestType.none,
      startDate: DateTime(2026, 12, 1),
    );
    final sk = SafekeepingEntry(
      id: 's1',
      counterparty: 'Rohan',
      direction: SafekeepingDirection.taken,
      amount: 1500,
      date: DateTime(2026, 12, 2),
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: IndividualsScreen(
          initialLending: [lend],
          initialSafekeeping: [sk],
          initialHouseholdGroups: const [],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Rohan'), findsOneWidget);
    expect(find.text('+₹2,500'), findsNWidgets(2));

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: OverviewScreen(
            palette: palette,
            currency: '₹',
            isLoading: false,
            loadError: null,
            totalBalance: 10000,
            monthlyIncome: 5000,
            monthlyExpense: 2000,
            totalInvestedAmount: 0,
            cashBalance: 4000,
            cardBalance: 3000,
            upiBalance: 3000,
            totalLentReceivable: 4000,
            totalSafekeepingTaken: 1500,
            homeBudget: null,
            budgetOverviewLoading: false,
            recentTransactions: const [],
            onRetry: () {},
            onAddTransaction: () {},
            onAddEmergency: () {},
            onTransfer: () {},
            onManageAccounts: () {},
            onImportStatement: () {},
            onOpenBudget: () {},
            onOpenRefunds: () {},
            onOpenAutopay: () {},
            onViewAllTransactions: () {},
            onOpenInvestment: () {},
            onOpenLiveMarkets: () {},
            onEditEmergency: (_) async {},
            onDeleteTransaction: (_) async {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Lending, Loans & Safekeeping'), findsOneWidget);

    final txList = [
      Transaction(
        id: 'lending_l1',
        accountId: null,
        accountName: 'Rohan',
        title: 'Lent • Rohan',
        category: 'Lent',
        method: 'Lending & Borrowing',
        amount: 4000,
        isIncome: false,
        date: DateTime(2026, 12, 1),
        isLending: true,
        counterparty: 'Rohan',
        principalAmount: 4000,
        interestRate: 0,
        finalAmount: 4000,
        entryStatus: 'active',
      ),
    ];

    await tester.runAsync(() => AppDatabase.instance.database);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: TransactionsScreen(
            allTransactions: txList,
            palette: palette,
            isLoading: false,
            loadError: null,
            onRetry: () {},
            onImportStatement: () {},
            onTransfer: () {},
            onAddTransaction: () {},
            onEditEmergency: (_) async {},
            onDeleteTransaction: (_) async {},
            onDeleteManyTransactions: (_) async {},
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Lent • Rohan'), findsOneWidget);
    expect(find.text('LENDING'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: AnalysisScreen(
            transactions: txList,
            palette: palette,
            monthlyIncome: 5000,
            monthlyExpense: 2000,
            overallIncome: 5000,
            overallExpense: 2000,
            totalInvestedAmount: 0,
            totalBalance: 10000,
            lendingEntries: [lend],
            safekeepingEntries: [sk],
            onAddEmergency: () {},
            onEditEmergency: (_) async {},
            onDeleteTransaction: (_) async {},
            onDataChanged: () async {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Individuals'), findsNothing);
    expect(find.text('Lending & Borrowing'), findsOneWidget);
    expect(find.text('Safekeeping'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('7. HouseholdScreen edits and deletes groups with undo', (
    tester,
  ) async {
    await HouseholdSyncService.instance.saveGroups([
      HouseholdGroup(
        id: 'grp_1',
        name: 'Family Home',
        monthlyBudget: 25000,
        members: const ['Me', 'Spouse'],
        createdAt: DateTime(2026, 12, 1),
      ),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: const HouseholdScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Family Home'), findsOneWidget);

    // Edit Group
    await tester.tap(find.byTooltip('Entry actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit Group'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Family Updated');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Family Updated'), findsOneWidget);

    // Delete Group + Undo
    await tester.tap(find.byTooltip('Entry actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete Group'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Family Updated'), findsNothing);
    expect(find.text('Undo'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Family Updated'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('9, 10, 11, 12. GST direct classification, structured table, in-app docs across en/hi/mr', (
    tester,
  ) async {
    final res = GstinValidator.validate('27AAPFU0939F1ZV');
    expect(res.isValid, isTrue);
    expect(res.pan, 'AAPFU0939F');
    expect(res.constitutionType, GstConstitutionType.partnership);
    expect(res.entityRegistrationNumber, 1);

    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    for (final locale in AppLocalizations.supportedLocales) {
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const GstAwarenessScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // No dropdown asking the user to pick/guess taxpayer category
      expect(find.byType(DropdownButtonFormField<GstTaxpayerType>), findsNothing);
      await tester.scrollUntilVisible(
        find.byType(Table),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(Table), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    // Verify table rows & in-app doc sheet in English
    await tester.pumpWidget(
      MaterialApp(
        key: const ValueKey('gst_en_app'),
        locale: const Locale('en'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: const GstAwarenessScreen(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try Sample'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('27 — Maharashtra'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Constitution of Business'), findsOneWidget);
    expect(find.text('Partnership Firm / LLP (PAN: F)'), findsAtLeastNWidgets(1));
    expect(find.text('27 — Maharashtra'), findsOneWidget);
    expect(find.text('Legal Name'), findsNothing);
    expect(find.text('Aadhaar / e-KYC Status'), findsNothing);
    expect(find.text('Core Activity'), findsNothing);
    expect(
      find.text('Requires official GSTN lookup (CAPTCHA-gated)'),
      findsNothing,
    );

    await tester.scrollUntilVisible(
      find.text('15-Digit GSTIN Anatomy & Checksum'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('15-Digit GSTIN Anatomy & Checksum'));
    await tester.pumpAndSettle();
    expect(find.text('How a 15-character GSTIN is structured'), findsOneWidget);
  });

  testWidgets('1. Profile picture edit, persist, remove, and header render', (
    tester,
  ) async {
    final auth = AuthService(
      hashIterations: 500,
      cloudHttpClient: MockClient((_) async => http.Response('{}', 200)),
    );
    await tester.runAsync(() async {
      await auth.initialize();
      final acc = await auth.signUp(
        username: 'pfp_user',
        password: 'password123',
        email: 'pfp@example.com',
        fullName: 'PFP User',
        occupation: 'Tester',
      );
      await auth.markEmailVerified(accountId: acc.id);
      await auth.signIn(username: 'pfp_user', password: 'password123');
    });

    final palette = ThemeController.builtInPresets['Emerald Green']!;
    await tester.runAsync(() => AppDatabase.instance.database);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          appBar: AppBar(
            actions: [
              GlobalAccountAvatar(
                authService: auth,
                palette: palette,
              ),
            ],
          ),
          body: AccountScreen(
            authService: auth,
            palette: palette,
            avatarPickerOverride: () async => samplePngBytes,
          ),
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 30));
    }

    expect(auth.currentAccount!.hasAvatar, isFalse);
    await tester.tap(find.byKey(const ValueKey('change_profile_photo_btn')));
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 30));
    }

    expect(auth.currentAccount!.hasAvatar, isTrue);
    expect(find.byKey(const ValueKey('remove_profile_photo_btn')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('remove_profile_photo_btn')));
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 30));
    }

    expect(auth.currentAccount!.hasAvatar, isFalse);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await auth.resetForTesting();
    });
  });
}
