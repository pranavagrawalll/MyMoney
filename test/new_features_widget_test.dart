import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/models/refund_record.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/repositories/refund_repository.dart';
import 'package:mymoney/screens/refund_tracker_screen.dart';
import 'package:mymoney/screens/smart_calculator_screen.dart';
import 'package:mymoney/screens/transactions_screen.dart';
import 'package:mymoney/services/refund_interest_service.dart';
import 'package:mymoney/services/tutorial_preferences.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRefundRepo extends RefundRepository {
  final List<RefundRecord> items;
  _FakeRefundRepo(this.items);

  @override
  Future<List<RefundRecord>> getRefunds() async => List.of(items);

  @override
  Future<void> addRefund(RefundRecord record) async => items.add(record);

  @override
  Future<void> updateRefund(RefundRecord record) async {
    final idx = items.indexWhere((r) => r.id == record.id);
    if (idx != -1) items[idx] = record;
  }

  @override
  Future<void> deleteRefund(String id) async =>
      items.removeWhere((r) => r.id == id);

  @override
  Future<void> restoreRefund(String id) async {}
}

class _FakeInterestService extends RefundInterestService {
  @override
  Future<ReferenceInterestRateQuote> getSavedOrIndicativeRate() async {
    return ReferenceInterestRateQuote(
      annualRatePercent: 6.0,
      sourceLabel: 'Indicative default',
      fetchedAt: DateTime.now(),
      isLivePublicSource: false,
    );
  }
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await TutorialPreferences.instance.setGlobalEnabled(false);
  });

  final palette = ThemePalette(
    accent: const Color(0xFF064635),
    background: const Color(0xFFF6F8F7),
    card: Colors.white,
    chart: const Color(0xFF159B70),
  );

  testWidgets('SmartCalculatorScreen renders cleanly at 360px mobile width', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    double? sentAmount;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SmartCalculatorScreen(
          palette: palette,
          onUseInTransaction: ({required double amount, String? title}) {
            sentAmount = amount;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Smart Calculator'), findsOneWidget);
    await tester.tap(find.text('7'));
    await tester.tap(find.text('+'));
    await tester.tap(find.text('5'));
    await tester.pumpAndSettle();

    expect(find.text('= 12'), findsOneWidget);
    await tester.tap(find.text('Use in Transaction'));
    await tester.pumpAndSettle();
    expect(sentAmount, 12);

    // Toggle Scientific mode and verify no overflow.
    await tester.tap(find.text('Basic'));
    await tester.pumpAndSettle();
    expect(find.text('Scientific'), findsOneWidget);
    expect(find.text('sin('), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'RefundTrackerScreen shows Duplicate Charges monthly summary & Overdue badge at 360px',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final now = DateTime.now();
      final repo = _FakeRefundRepo([
        RefundRecord(
          id: 'dup_overdue',
          source: 'Delhi Metro',
          reason: 'Duplicate charge refund (1 extra deduction)',
          expectedAmount: 60,
          blockedDate: now.subtract(const Duration(days: 10)),
          expectedEtaDate: now.subtract(const Duration(days: 3)),
          refundType: RefundRecord.typeDuplicateCharge,
          duplicateGroupId: 'g1',
        ),
      ]);

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: RefundTrackerScreen(
            palette: palette,
            repository: repo,
            interestService: _FakeInterestService(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Duplicate Charges & Refunds'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Duplicate Charges & Refunds'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Overdue'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Overdue'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'TransactionsScreen shows probable duplicate banner cleanly at 360px',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final t0 = DateTime.now().subtract(const Duration(minutes: 5));
      final repo = _FakeRefundRepo([]);

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: TransactionsScreen(
              palette: palette,
              isLoading: false,
              loadError: null,
              refundRepository: repo,
              allTransactions: [
                Transaction(
                  id: 'tx1',
                  accountId: 'acc_upi',
                  title: 'Delhi Metro',
                  category: 'Travel',
                  method: 'UPI',
                  amount: 60,
                  isIncome: false,
                  date: t0,
                ),
                Transaction(
                  id: 'tx2',
                  accountId: 'acc_upi',
                  title: 'Delhi Metro',
                  category: 'Travel',
                  method: 'UPI',
                  amount: 60,
                  isIncome: false,
                  date: t0.add(const Duration(minutes: 1)),
                ),
              ],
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
      await tester.pumpAndSettle();

      expect(find.textContaining('Possible duplicate charge:'), findsOneWidget);
      expect(find.text('Track Refund'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
