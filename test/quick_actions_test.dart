import 'package:flutter_test/flutter_test.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/dashboard_layouts/dashboard_shared_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    AccountStorageService.instance.setActiveAccountId('shortcut-test');
  });

  tearDown(() {
    AccountStorageService.instance.setActiveAccountId(null);
  });

  testWidgets('shortcuts can be managed and restored from preferences', (
    tester,
  ) async {
    var budgetOpened = false;
    var importOpened = false;
    var refundsOpened = false;
    var investmentsOpened = false;
    var liveMarketsOpened = false;
    final data = DashboardViewData(
      palette: ThemeController.builtInPresets['Emerald Green']!,
      currency: '₹',
      totalBalance: 0,
      monthlyIncome: 0,
      monthlyExpense: 0,
      totalInvestedAmount: 0,
      cashBalance: 0,
      cardBalance: 0,
      upiBalance: 0,
      accounts: const [],
      homeBudget: null,
      budgetOverviewLoading: false,
      recentTransactions: const [],
      onAddTransaction: () {},
      onAddEmergency: () {},
      onTransfer: () {},
      onManageAccounts: () {},
      onImportStatement: () => importOpened = true,
      onOpenBudget: () => budgetOpened = true,
      onOpenRefunds: () => refundsOpened = true,
      onOpenAutopay: () {},
      onViewAllTransactions: () {},
      onOpenInvestment: () => investmentsOpened = true,
      onOpenLiveMarkets: () => liveMarketsOpened = true,
      onEditEmergency: (_) async {},
      onDeleteTransaction: (_) async {},
    );

    Widget home(Key key) => MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            child: DashboardQuickActionsBar(key: key, data: data),
          ),
        ),
      ),
    );

    await tester.pumpWidget(home(const ValueKey('first')));
    await tester.pumpAndSettle();
    expect(find.text('Food / Mess'), findsOneWidget);

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Budget Planner'));
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.text('Manage Quick add'))).pop();
    await tester.pumpAndSettle();
    expect(find.text('Budget Planner'), findsOneWidget);

    final preferences = await SharedPreferences.getInstance();
    final key = AccountStorageService.instance.scopedPrefKey(
      'home_quick_shortcuts_v1',
    );
    expect(preferences.getString(key), contains('tool_budget'));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(home(const ValueKey('restored')));
    await tester.pumpAndSettle();
    expect(find.text('Budget Planner'), findsOneWidget);
    await tester.tap(find.text('Budget Planner'));
    expect(budgetOpened, isTrue);

    Future<void> addAndActivate(String label, bool Function() opened) async {
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      final action = find.text(label);
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.text('Manage Quick add'))).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      expect(opened(), isTrue, reason: '$label should open its destination');
    }

    await addAndActivate('Import a file', () => importOpened);
    await addAndActivate('Refund Tracker', () => refundsOpened);
    await addAndActivate('Investments', () => investmentsOpened);
    await addAndActivate('Live Markets', () => liveMarketsOpened);

    final savedShortcuts = preferences.getString(key)!;
    for (final id in [
      'tool_import',
      'tool_refunds',
      'tool_investments',
      'tool_live_markets',
    ]) {
      expect(savedShortcuts, contains(id));
    }
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(home(const ValueKey('tools-restored')));
    await tester.pumpAndSettle();
    for (final label in [
      'Import a file',
      'Refund Tracker',
      'Investments',
      'Live Markets',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });
}
