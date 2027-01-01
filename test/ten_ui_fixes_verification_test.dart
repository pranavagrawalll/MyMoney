import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/household_group.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/finance_transaction.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/screens/household_screen.dart';
import 'package:mymoney/screens/launcher_view_screen.dart';
import 'package:mymoney/screens/overview_screen.dart';
import 'package:mymoney/services/amount_visibility_service.dart';
import 'package:mymoney/services/bank_statement_parser_service.dart';
import 'package:mymoney/services/group_splitting_service.dart';
import 'package:mymoney/services/investment_historical_price_service.dart';
import 'package:mymoney/services/market_graph_preferences.dart';
import 'package:mymoney/services/transaction_template_service.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/account_qr_dialog.dart';
import 'package:mymoney/widgets/dashboard_layouts/dashboard_shared_widgets.dart';
import 'package:mymoney/widgets/market_charts/market_price_painters.dart';
import 'package:mymoney/widgets/statement_import_flow.dart';
import 'package:mymoney/widgets/transaction_tile.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _testPalette = ThemePalette(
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

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AmountVisibilityService.instance.resetForTesting();
    TransactionTemplateService.instance.resetForTesting();
  });

  group('Item 1: Launcher View banner shows MyMoney, Total Balance & compact eye', () {
    testWidgets('displays MyMoney brand name, formatted total balance, and toggles masking', (tester) async {
      await tester.pumpWidget(
        _wrap(
          LauncherViewScreen(
            palette: _testPalette,
            items: const [],
            totalBalance: 45250.5,
            currency: '₹',
            onExitLauncherView: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('launcher_app_name')), findsOneWidget);
      expect(find.text('MyMoney'), findsOneWidget);
      expect(find.text('₹45,250.50'), findsOneWidget);
      expect(find.text('Launcher View'), findsNothing);
      expect(find.byKey(const ValueKey('launcher_exit_button')), findsNothing);
      expect(find.text('Normal View'), findsNothing);

      final eyeToggle = find.byKey(const ValueKey('global_hide_amount_toggle'));
      expect(eyeToggle, findsOneWidget);
      await tester.tap(eyeToggle);
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Text &&
              w.data != null &&
              RegExp(r'^₹[*#%&@?~!]{4,10}$').hasMatch(w.data!),
        ),
        findsOneWidget,
      );
    });

    testWidgets('supports toggleable and customisable 1-tap template buttons on Launcher', (tester) async {
      await TransactionTemplateService.instance.addTemplate(
        title: 'Coffee',
        amount: 70,
        category: 'Food',
        method: 'UPI',
      );
      TransactionTemplate? triggered;
      await tester.pumpWidget(
        _wrap(
          LauncherViewScreen(
            palette: _testPalette,
            items: const [],
            totalBalance: -80,
            currency: '₹',
            onExitLauncherView: () {},
            onTriggerTemplate: (tpl) async {
              triggered = tpl;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('launcher_templates_section')), findsOneWidget);
      expect(find.textContaining('Coffee'), findsOneWidget);

      // 1-tap logs immediately
      await tester.tap(find.textContaining('Coffee'));
      await tester.pumpAndSettle();
      expect(triggered?.title, 'Coffee');
      expect(triggered?.amount, 70);

      // Toggle hides and shows the template buttons
      await tester.tap(find.byKey(const ValueKey('launcher_templates_toggle_btn')));
      await tester.pumpAndSettle();
      expect(TransactionTemplateService.instance.showOnLauncher, isFalse);
      expect(find.byKey(const ValueKey('launcher_templates_wrap')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('launcher_templates_toggle_btn')));
      await tester.pumpAndSettle();
      expect(TransactionTemplateService.instance.showOnLauncher, isTrue);
      expect(find.byKey(const ValueKey('launcher_templates_wrap')), findsOneWidget);

      // Customize sheet allows adding, editing, reordering, and deleting
      await tester.tap(find.byKey(const ValueKey('launcher_templates_customize_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Customize 1-Tap Templates'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('template_manager_add_btn')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('template_editor_title_field')),
        'Metro',
      );
      await tester.enterText(
        find.byKey(const ValueKey('template_editor_amount_field')),
        '40',
      );
      await tester.tap(find.byKey(const ValueKey('template_editor_save_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Metro'), findsOneWidget);
      expect(TransactionTemplateService.instance.templates.map((t) => t.title), ['Metro', 'Coffee']);

      // Reorder Metro after Coffee (index 0 -> index 1)
      await TransactionTemplateService.instance.reorderTemplates(0, 1);
      await tester.pumpAndSettle();
      expect(TransactionTemplateService.instance.templates.map((t) => t.title), ['Coffee', 'Metro']);

      // Edit Metro -> Auto Ride ₹60
      final metroTpl = TransactionTemplateService.instance.templates.firstWhere((t) => t.title == 'Metro');
      await tester.tap(find.byKey(ValueKey('template_mgr_edit_${metroTpl.id}')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('template_editor_title_field')),
        'Auto Ride',
      );
      await tester.enterText(
        find.byKey(const ValueKey('template_editor_amount_field')),
        '60',
      );
      await tester.tap(find.byKey(const ValueKey('template_editor_save_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Auto Ride'), findsOneWidget);

      // Remove Auto Ride and verify transient UndoDeleteBanner restores it
      await tester.tap(find.byKey(ValueKey('template_mgr_delete_${metroTpl.id}')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(TransactionTemplateService.instance.templates.any((t) => t.title == 'Auto Ride'), isFalse);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(TransactionTemplateService.instance.templates.any((t) => t.title == 'Auto Ride'), isTrue);

      // Remove Auto Ride again and verify UndoDeleteBanner auto-dismisses after 4s
      await tester.tap(find.byKey(ValueKey('template_mgr_delete_${metroTpl.id}')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Undo'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text('Undo'), findsNothing);
    });
  });

  group('Item 2: Home Hero Balance card eye toggle', () {
    testWidgets('masks and unmasks total balance from top-right eye icon', (tester) async {
      final data = DashboardViewData(
        palette: _testPalette,
        currency: '₹',
        totalBalance: 18500,
        monthlyIncome: 50000,
        monthlyExpense: 20000,
        totalInvestedAmount: 100000,
        cashBalance: 3500,
        cardBalance: 5000,
        upiBalance: 10000,
        accounts: const [
          FinanceAccount(id: 'a1', name: 'Cash', type: 'Cash', balance: 3500),
          FinanceAccount(id: 'a2', name: 'Card', type: 'Card', balance: 5000),
          FinanceAccount(id: 'a3', name: 'UPI', type: 'UPI', balance: 10000),
        ],
        homeBudget: null,
        budgetOverviewLoading: false,
        recentTransactions: const [],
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
      );

      await tester.pumpWidget(_wrap(DashboardHeroBalanceCard(data: data)));
      await tester.pumpAndSettle();

      expect(find.text('₹18,500.00'), findsOneWidget);
      expect(find.byKey(const ValueKey('hero_balance_eye_toggle_wrapper')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('global_hide_amount_toggle')));
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Text &&
              w.data != null &&
              RegExp(r'^₹[*#%&@?~!]{4,10}$').hasMatch(w.data!),
        ),
        findsOneWidget,
      );
    });
  });

  group('Item 4: Saved templates render directly inside Quick add', () {
    testWidgets('shows saved template 1-tap button inside Quick add without standalone top banner', (tester) async {
      await TransactionTemplateService.instance.addTemplate(
        title: 'Chai',
        amount: 20,
        category: 'Food',
        method: 'UPI',
      );
      TransactionTemplate? triggered;
      await tester.pumpWidget(
        _wrap(
          OverviewScreen(
            palette: _testPalette,
            currency: '₹',
            isLoading: false,
            loadError: null,
            totalBalance: 12000,
            monthlyIncome: 25000,
            monthlyExpense: 5000,
            totalInvestedAmount: 0,
            cashBalance: 2000,
            cardBalance: 4000,
            upiBalance: 6000,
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
            showSavedTemplates: true,
            onTriggerTemplate: (tpl) async {
              triggered = tpl;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Standalone top banner is removed; template renders inside Quick add.
      expect(find.byKey(const ValueKey('home_saved_templates_bar')), findsNothing);
      expect(find.text('Quick Templates · 1-Tap Log'), findsNothing);
      expect(find.byKey(const ValueKey('quick_add_templates_wrap')), findsOneWidget);
      expect(find.textContaining('Chai'), findsOneWidget);

      await tester.ensureVisible(find.textContaining('Chai'));
      await tester.tap(find.textContaining('Chai'));
      await tester.pump();
      expect(triggered?.title, 'Chai');
      expect(triggered?.amount, 20);
    });

    test('concurrent load() never overwrites newly added template', () async {
      final inFlightLoad = TransactionTemplateService.instance.load();
      await TransactionTemplateService.instance.addTemplate(
        title: 'Coffee',
        amount: 70,
        category: 'Food',
        method: 'UPI',
      );
      await inFlightLoad;

      expect(TransactionTemplateService.instance.templates.map((t) => t.title), ['Coffee']);
      await TransactionTemplateService.instance.load();
      expect(TransactionTemplateService.instance.templates.map((t) => t.title), ['Coffee']);
    });

    testWidgets('OverviewScreen auto-loads persisted templates and renders Coffee button', (tester) async {
      // Persist directly while service starts unloaded (simulates cold start).
      await TransactionTemplateService.instance.addTemplate(
        title: 'Coffee',
        amount: 70,
        category: 'Food',
        method: 'UPI',
      );
      TransactionTemplateService.instance.resetForTesting();
      expect(TransactionTemplateService.instance.isLoaded, isFalse);

      TransactionTemplate? triggered;
      await tester.pumpWidget(
        _wrap(
          OverviewScreen(
            palette: _testPalette,
            currency: '₹',
            isLoading: false,
            loadError: null,
            totalBalance: -80,
            monthlyIncome: 0,
            monthlyExpense: 70,
            totalInvestedAmount: 0,
            cashBalance: 0,
            cardBalance: 0,
            upiBalance: -80,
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
            showSavedTemplates: true,
            onTriggerTemplate: (tpl) async {
              triggered = tpl;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('quick_add_templates_wrap')), findsOneWidget);
      expect(find.textContaining('Coffee'), findsOneWidget);
      await tester.ensureVisible(find.textContaining('Coffee'));
      await tester.tap(find.textContaining('Coffee'));
      await tester.pump();
      expect(triggered?.title, 'Coffee');
      expect(triggered?.amount, 70);
    });
  });

  group('Item 10: Group Splitting label removes Household everywhere', () {
    test('localized householdTitle and householdSubtitle omit Household across EN/HI/MR', () {
      for (final locale in const [Locale('en'), Locale('hi'), Locale('mr')]) {
        final l10n = lookupAppLocalizations(locale);
        expect(l10n.householdTitle.toLowerCase().contains('household'), isFalse);
        expect(l10n.householdTitle.contains('परिवार'), isFalse);
        expect(l10n.householdTitle.contains('कुटुंब'), isFalse);
      }
      expect(lookupAppLocalizations(const Locale('en')).householdTitle, 'Group Splitting');
      expect(lookupAppLocalizations(const Locale('hi')).householdTitle, 'ग्रुप विभाजन');
      expect(lookupAppLocalizations(const Locale('mr')).householdTitle, 'गट विभागणी');
    });
  });

  group('Item 5: Volume series calculation for candles', () {
    test('converts strictly cumulative intraday volume to accurate per-bar deltas', () {
      HistoricalPricePoint pt(int min, double vol) => HistoricalPricePoint(
        date: DateTime(2026, 12, 31, 9, min),
        price: 100 + min.toDouble(),
        assetType: 'Stocks',
        purity: 'CUSTOM',
        source: 'Groww',
        market: 'NSE',
        volume: vol,
        isIntraday: true,
      );
      final cumulative = [
        pt(15, 1000),
        pt(20, 3500),
        pt(25, 4000),
        pt(30, 9500),
      ];
      final deltas = computeEffectiveVolumeSeries(cumulative, isIntraday: true);
      expect(deltas, [1000, 2500, 500, 5500]);
    });

    test('preserves normal non-cumulative volume series untouched', () {
      HistoricalPricePoint pt(int d, double vol) => HistoricalPricePoint(
        date: DateTime(2026, 12, d),
        price: 100,
        assetType: 'Stocks',
        purity: 'CUSTOM',
        source: 'Groww',
        market: 'NSE',
        volume: vol,
      );
      final normal = [pt(1, 5000), pt(2, 1800), pt(3, 9200), pt(4, 3100)];
      final vols = computeEffectiveVolumeSeries(normal, isIntraday: true);
      expect(vols, [5000, 1800, 9200, 3100]);
    });
  });

  group('Item 6: Gold purity graph visibility preference', () {
    test('includes goldPurity and persists hidden state', () async {
      expect(MarketGraphPreferences.labels.containsKey('goldPurity'), isTrue);
      final next = MarketGraphPreferences.defaults..remove('goldPurity');
      next.remove('comparison');
      await MarketGraphPreferences.save(next);
      final loaded = await MarketGraphPreferences.load();
      expect(loaded.contains('goldPurity'), isFalse);
      expect(loaded.contains('comparison'), isFalse);
    });
  });

  group('Item 8: Editable Transaction Nickname in Smart Categories Review', () {
    testWidgets('replaces Account Nickname with editable per-transaction nickname', (tester) async {
      final parsed = ParsedStatementResult(
        fileName: 'hdfc.csv',
        fileType: 'csv',
        transactions: [
          ParsedStatementTransaction(
            tempId: 't1',
            date: DateTime(2026, 12, 1),
            title: 'Swiggy Order',
            rawDescription: 'UPI/SWIGGY',
            category: 'Food',
            amount: 250,
            isIncome: false,
          ),
        ],
      );
      await tester.pumpWidget(
        _wrap(
          StatementCategoryReviewScreen(
            parsed: parsed,
            accounts: const [
              FinanceAccount(
                id: 'upi_1',
                name: 'UPI',
                type: 'UPI',
                balance: 5000,
              ),
            ],
            accentColor: _testPalette.accent,
            cardColor: Colors.white,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('review_account_nickname_field')),
        findsNothing,
      );
      expect(find.text('Account Nickname'), findsNothing);

      final nickBtn = find.byKey(const ValueKey('review_tx_nickname_btn_0'));
      expect(nickBtn, findsOneWidget);
      await tester.tap(nickBtn);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('tx_nickname_dialog_field')),
        'Late Night Biryani',
      );
      await tester.tap(find.byKey(const ValueKey('tx_nickname_save_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Late Night Biryani'), findsOneWidget);
      expect(find.text('Swiggy Order'), findsOneWidget);

      // Clearing the nickname restores the original transaction title cleanly.
      await tester.tap(nickBtn);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tx_nickname_clear_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Late Night Biryani'), findsNothing);
      expect(find.text('Swiggy Order'), findsOneWidget);
    });

    testWidgets('FinanceTransaction persists transaction_nickname and TransactionTile displays it', (tester) async {
      final ft = FinanceTransaction(
        id: 'tx_nick_1',
        accountId: 'upi_1',
        title: 'UPI/ZOMATO/99881',
        nickname: 'Team Lunch',
        category: 'Food',
        paymentMethod: 'UPI',
        amount: 640,
        isIncome: false,
        date: DateTime(2026, 12, 15, 13, 30),
      );
      final map = ft.toMap();
      expect(map['transaction_nickname'], 'Team Lunch');
      final restored = FinanceTransaction.fromMap(map);
      expect(restored.nickname, 'Team Lunch');

      await tester.pumpWidget(
        _wrap(
          TransactionTile(
            palette: _testPalette,
            transaction: Transaction(
              id: restored.id,
              accountId: restored.accountId,
              title: restored.title,
              nickname: restored.nickname,
              category: restored.category,
              method: restored.paymentMethod,
              amount: restored.amount,
              isIncome: restored.isIncome,
              date: restored.date,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Team Lunch'), findsOneWidget);
      expect(find.text('UPI/ZOMATO/99881'), findsOneWidget);
    });
  });

  group('Item 9: Group Splitting QR round-trip & no default Me, Spouse', () {
    test('round-trips Group QR payload cleanly', () {
      final group = HouseholdGroup(
        id: 'grp_goa',
        name: 'Goa Trip',
        monthlyBudget: 25000,
        members: const ['Pranav', 'Asha'],
        expenses: const [],
        createdAt: DateTime(2026, 12, 1),
      );
      final payload = GroupSplittingService.buildGroupQrPayload(
        group,
        invitedBy: 'Pranav',
      );
      final parsed = GroupSplittingService.parseGroupQrPayload(payload);
      expect(parsed?.id, 'grp_goa');
      expect(parsed?.name, 'Goa Trip');
      expect(parsed?.monthlyBudget, 25000);
      expect(parsed?.invitedBy, 'Pranav');
    });

    testWidgets('ScannableQrCard renders valid QR inside dialog', (tester) async {
      final account = UserAccount(
        id: 'u_1',
        username: 'pranav',
        fullName: 'Pranav Agrawal',
        occupation: 'Engineer',
        email: 'p@example.com',
        passwordHash: 'h',
        passwordSalt: 's',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );
      await tester.pumpWidget(
        _wrap(
          Center(
            child: ScannableQrCard(
              payload: GroupSplittingService.buildAccountQrPayload(account),
              qrKey: const ValueKey('account_qr_image'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('account_qr_image')), findsOneWidget);
      expect(find.text('Could not generate QR code.'), findsNothing);
    });

    testWidgets('Create Group dialog has empty members field (no Me, Spouse) and Join Group button visible', (tester) async {
      await tester.pumpWidget(
        _wrap(const HouseholdScreen(embedded: true)),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('group_join_qr_button')),
        findsOneWidget,
      );

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      expect(find.text('Create Group'), findsOneWidget);
      expect(find.text('Me, Spouse'), findsNothing);
      expect(find.text('Add real users directly'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('dialog_add_member_mode_username')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('dialog_add_member_mode_email')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('dialog_add_member_mode_phone')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('dialog_add_member_mode_contacts')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('dialog_add_member_mode_qr')),
        findsOneWidget,
      );
      final field = tester.widget<TextField>(
        find.byKey(const ValueKey('create_group_members_field')),
      );
      expect(field.controller?.text, isEmpty);

      // Directly add a real user by username inside Create Group.
      await tester.enterText(
        find.byKey(const ValueKey('create_group_members_field')),
        '@rahul',
      );
      await tester.tap(find.byKey(const ValueKey('dialog_add_member_submit_btn')));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(InputChip, '@rahul'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('group_name_field')),
        'Goa Trip',
      );
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();

      // Group member list shows Add User directly instead of nickname pencil buttons.
      expect(find.text('Add User'), findsOneWidget);
      expect(find.widgetWithText(Chip, '@rahul'), findsOneWidget);
      expect(find.byIcon(Icons.edit_outlined), findsNothing);
    });
  });
}
