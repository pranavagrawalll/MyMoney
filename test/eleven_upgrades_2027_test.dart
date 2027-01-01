import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/offers/widgets/card_offers_screen.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/investment_market_price.dart';
import 'package:mymoney/models/investment_transaction.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/screens/analysis_screen.dart';
import 'package:mymoney/screens/transactions_screen.dart';
import 'package:mymoney/services/amount_visibility_service.dart';
import 'package:mymoney/services/app_notification_service.dart';
import 'package:mymoney/services/market_graph_preferences.dart';
import 'package:mymoney/services/member_link_service.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/utils/currency_formatter.dart';
import 'package:mymoney/widgets/investment_market_watch.dart';
import 'package:mymoney/widgets/member_lookup_invite_field.dart';
import 'package:mymoney/widgets/notification_center_sheet.dart';
import 'package:mymoney/widgets/transactions_account_layouts.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _palette = ThemePalette(
  accent: Color(0xFF065F46),
  background: Color(0xFFF3F7F5),
  card: Colors.white,
  chart: Color(0xFF10B981),
);

Widget _wrap(Widget child) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AmountVisibilityService.instance.resetForTesting();
    AppNotificationService.instance.resetForTesting();
    MemberLinkService.instance.resetForTesting();
  });

  group('1. Transactions virtualization & performance', () {
    testWidgets('renders 350 transactions smoothly with SliverList.builder', (tester) async {
      final now = DateTime(2027, 1, 1);
      final txns = List.generate(
        350,
        (i) => Transaction(
          id: 'tx_$i',
          accountId: 'a1',
          title: 'Expense Item $i',
          category: 'Food',
          method: 'UPI',
          amount: 100.0 + i,
          isIncome: i % 5 == 0,
          date: now.subtract(Duration(hours: i)),
        ),
      );
      await tester.pumpWidget(
        _wrap(
          TransactionsScreen(
            allTransactions: txns,
            accounts: const [
              FinanceAccount(id: 'a1', name: 'Primary UPI', type: 'UPI', balance: 50000),
            ],
            palette: _palette,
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
      );
      await tester.pump();
      expect(find.byType(CustomScrollView), findsOneWidget);
      expect(find.byType(SliverList), findsOneWidget);
      expect(find.text('Expense Item 0'), findsOneWidget);
      // Far off-screen item should be lazily virtualized (not built eagerly).
      expect(find.text('Expense Item 349'), findsNothing);
    });
  });

  group('2. Transactions Stacked layout without overlap', () {
    testWidgets('shows clean peek headers and cycles Prev / Next smoothly', (tester) async {
      String selectedId = 'a1';
      final accounts = const [
        FinanceAccount(id: 'a1', name: 'Cash Wallet', type: 'Cash', balance: 4500),
        FinanceAccount(id: 'a2', name: 'Primary UPI', type: 'UPI', balance: 28000),
        FinanceAccount(id: 'a3', name: 'Travel Card', type: 'Card', balance: 12000),
      ];
      final summaries = buildAccountFlowSummaries(
        accounts: accounts,
        transactions: const [],
      );
      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (ctx, setState) => SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: TransactionsAccountLayoutSection(
                layout: TransactionViewLayout.stacked,
                summaries: summaries,
                selectedAccountId: selectedId,
                onSelectAccount: (id) => setState(() => selectedId = id),
                palette: _palette,
                currency: '₹',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('1 / 3'), findsOneWidget);
      expect(find.text('Tap to view'), findsNWidgets(2));
      expect(find.byKey(const ValueKey('stacked_next_btn')), findsOneWidget);
      expect(find.byKey(const ValueKey('stacked_prev_btn')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('stacked_next_btn')));
      await tester.pumpAndSettle();
      expect(selectedId, 'a2');
      expect(find.text('2 / 3'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('stacked_prev_btn')));
      await tester.pumpAndSettle();
      expect(selectedId, 'a1');
      expect(find.text('1 / 3'), findsOneWidget);
    });
  });

  group('3. Clean reference-style dot masking', () {
    test('formats clean uniform bullets with currency prefix', () async {
      await AmountVisibilityService.instance.setHidden(true);
      expect(CurrencyFormatter.formatVisible(12345.0), '₹•••••');
      expect(CurrencyFormatter.formatSignedVisible(500.0, isIncome: true), '+₹•••••');
      expect(CurrencyFormatter.formatCompactVisible(99000.0), '₹•••••');
      expect(AmountVisibilityService.buildSpecialMask('any', length: 6), '••••••');
      expect(AmountVisibilityService.buildSpecialMask('any').contains('*'), isFalse);
      expect(AmountVisibilityService.buildSpecialMask('any').contains('#'), isFalse);
    });
  });

  group('4 & 5. Single default comparison graph, Copper/Scrap toggles & invested assets live rates', () {
    test('defaults keep goldPurity off so only one comparison graph is shown initially', () {
      final defaults = MarketGraphPreferences.defaults;
      expect(defaults.contains('comparison'), isTrue);
      expect(defaults.contains('goldPurity'), isFalse);
      expect(defaults.contains('investedRates'), isTrue);
      expect(defaults.contains('copper'), isTrue);
      expect(defaults.contains('copperScrap'), isTrue);
    });

    testWidgets('Market Watch shows invested assets live rates and Customize sheet', (tester) async {
      final holdings = [
        const InvestmentHolding(
          assetType: 'Stocks',
          assetName: 'TCS',
          symbol: 'TCS.NS',
          quantityUnit: 'shares',
          quantity: 10,
          investedAmount: 35000,
          averageBuyPrice: 3500,
        ),
        const InvestmentHolding(
          assetType: 'Gold',
          assetName: 'Gold 24K',
          purity: '24K',
          quantityUnit: 'grams',
          quantity: 2,
          investedAmount: 15000,
          averageBuyPrice: 7500,
        ),
      ];
      await tester.pumpWidget(
        _wrap(
          InvestmentMarketWatch(
            viewMode: 'prices_only',
            scrollable: true,
            holdings: holdings,
            heldStockPrices: const {'TCS': 4100.0},
            heldMarketPrices: [
              InvestmentMarketPrice(
                assetType: 'Gold',
                side: 'BUY',
                price: 8250.0,
                currency: 'INR',
                unit: 'gram',
                market: 'INDIA',
                source: 'IBJA',
                asOf: DateTime(2027, 1, 1),
                fetchedAt: DateTime(2027, 1, 1),
                status: 'fresh',
              ),
            ],
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('market_invested_holdings_card')), findsOneWidget);
      expect(find.text('Your Invested Assets — Live Rates'), findsOneWidget);
      expect(find.text('TCS'), findsOneWidget);
      expect(find.text('₹4100.00'), findsOneWidget);
      expect(find.text('₹8250.00'), findsOneWidget);
      expect(find.byKey(const ValueKey('market_customize_btn')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('market_customize_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const ValueKey('market_toggle_copper')), findsOneWidget);
      expect(find.byKey(const ValueKey('market_toggle_copperScrap')), findsOneWidget);
    });
  });

  group('6. Member lookup, accept reminders & rejection notification', () {
    test('searches users, accepts requests, and sends rejection notification to requester', () async {
      final users = [
        UserAccount(
          id: 'u2',
          username: 'rohan_dev',
          fullName: 'Rohan Sharma',
          occupation: 'Engineer',
          email: 'rohan@example.com',
          phoneNumber: '9876543210',
          passwordHash: 'h',
          passwordSalt: 's',
          dateOfBirth: DateTime(2000, 1, 1),
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
        ),
      ];
      final matches = await MemberLinkService.instance.searchUsers(
        'rohan',
        localAccounts: users,
      );
      expect(matches.length, 1);
      expect(matches.first.fullName, 'Rohan Sharma');
      expect(matches.first.preferredIdentifier, '@rohan_dev');

      final req = await MemberLinkService.instance.sendInviteRequest(
        sourceType: 'lending',
        entryId: 'l_1',
        targetName: 'Rohan Sharma',
        targetIdentifier: '@rohan_dev',
        title: 'Lending Invite',
        message: '₹2,000 lent',
        isIncoming: true,
      );
      expect(req, isNotNull);
      expect(AppNotificationService.instance.unreadCount, 1);

      await MemberLinkService.instance.rejectRequest(
        req!.id,
        responderName: 'Rohan Sharma',
      );
      final rejectedNote = AppNotificationService.instance.items.first;
      expect(rejectedNote.actionType, 'member_rejected');
      expect(rejectedNote.title, contains('rejected by Rohan Sharma'));
      expect(rejectedNote.target, AppNotificationTarget.lending);
    });

    testWidgets('MemberLookupInviteField renders search results and selects match', (tester) async {
      final nameCtrl = TextEditingController();
      final idCtrl = TextEditingController();
      final users = [
        UserAccount(
          id: 'u2',
          username: 'meera_k',
          fullName: 'Meera Kulkarni',
          occupation: 'Designer',
          email: 'meera@example.com',
          phoneNumber: '9988776655',
          passwordHash: 'h',
          passwordSalt: 's',
          dateOfBirth: DateTime(1999, 5, 10),
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
        ),
      ];
      await tester.pumpWidget(
        _wrap(
          Padding(
            padding: const EdgeInsets.all(16),
            child: MemberLookupInviteField(
              memberNameController: nameCtrl,
              memberIdController: idCtrl,
              accentColor: _palette.accent,
              keyPrefix: 'lending',
              localAccountsOverride: users,
            ),
          ),
        ),
      );
      await tester.enterText(find.byKey(const ValueKey('lending_member_id_field')), 'meera');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();

      expect(find.text('Meera Kulkarni'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('lending_member_match_0')));
      await tester.pump();
      expect(nameCtrl.text, 'Meera Kulkarni');
      expect(idCtrl.text, '@meera_k');
    });
  });

  group('7. Notification Bell, click-to-navigate & delete', () {
    testWidgets('shows unread badge, navigates on tap, and deletes notifications', (tester) async {
      AppNotificationTarget? navigatedTo;
      final n1 = await AppNotificationService.instance.push(
        title: 'Autopay due tomorrow',
        message: 'Netflix ₹499',
        target: AppNotificationTarget.autopay,
        triggerSystemNotification: false,
      );
      await AppNotificationService.instance.push(
        title: 'Refund credited',
        message: 'Amazon ₹1,200',
        target: AppNotificationTarget.refunds,
        triggerSystemNotification: false,
      );

      await tester.pumpWidget(
        _wrap(
          NotificationBellButton(
            palette: _palette,
            onNavigate: (target) => navigatedTo = target,
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('topbar_notification_badge')), findsOneWidget);
      expect(find.text('2'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('topbar_notification_bell_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Autopay due tomorrow'), findsOneWidget);
      expect(find.text('Refund credited'), findsOneWidget);

      // Delete one notification.
      await tester.tap(find.byKey(ValueKey('notif_delete_${n1.id}')));
      await tester.pumpAndSettle();
      expect(find.text('Autopay due tomorrow'), findsNothing);
      expect(AppNotificationService.instance.items.length, 1);

      // Tap remaining notification to navigate.
      await tester.tap(find.text('Refund credited'));
      await tester.pumpAndSettle();
      expect(navigatedTo, AppNotificationTarget.refunds);
    });
  });

  group('10. Analysis Export action', () {
    testWidgets('shows Export button and opens format picker sheet', (tester) async {
      await tester.pumpWidget(
        _wrap(
          AnalysisScreen(
            transactions: const [],
            palette: _palette,
            monthlyIncome: 10000,
            monthlyExpense: 4000,
            overallIncome: 50000,
            overallExpense: 20000,
            totalInvestedAmount: 15000,
            onAddEmergency: () {},
            onEditEmergency: (_) async {},
            onDeleteTransaction: (_) async {},
            onDataChanged: () async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('analysis_export_btn')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('analysis_export_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('analysis_export_pdf_btn')), findsOneWidget);
      expect(find.byKey(const ValueKey('analysis_export_csv_btn')), findsOneWidget);
      expect(find.byKey(const ValueKey('analysis_open_full_export_btn')), findsOneWidget);
    });
  });

  group('11. Card Offers has no hardcoded bank quick-preset chips', () {
    testWidgets('does not render ICICI or HDFC preset chips at the top', (tester) async {
      await tester.pumpWidget(
        _wrap(const CardOffersScreen(palette: _palette)),
      );
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ActionChip, 'ICICI Amazon Pay'), findsNothing);
      expect(find.widgetWithText(ActionChip, 'ICICI Sapphiro'), findsNothing);
      expect(find.widgetWithText(ActionChip, 'ICICI Emeralde Private Metal'), findsNothing);
      expect(find.widgetWithText(ActionChip, 'ICICI Coral RuPay'), findsNothing);
      expect(find.widgetWithText(ActionChip, 'ICICI HPCL Super Saver'), findsNothing);
      expect(find.widgetWithText(ActionChip, 'ICICI Platinum Chip Debit'), findsNothing);
      expect(find.widgetWithText(ActionChip, 'HDFC Regalia Gold'), findsNothing);
      // Catalog search & browser remain intact.
      expect(find.byKey(const ValueKey('card_catalog_search_input')), findsOneWidget);
      expect(find.byKey(const ValueKey('card_bank_dropdown')), findsOneWidget);
    });
  });
}
