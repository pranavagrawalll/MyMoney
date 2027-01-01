import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/config/app_remote_config.dart';
import 'package:mymoney/features/offers/data/card_catalog_data.dart';
import 'package:mymoney/features/offers/data/student_offers_data.dart';
import 'package:mymoney/features/security/services/app_lock_service.dart';
import 'package:mymoney/features/security/widgets/app_lock_screen.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/finance_transaction.dart';
import 'package:mymoney/models/finance_transfer.dart';
import 'package:mymoney/models/lending_entry.dart';
import 'package:mymoney/models/safekeeping_entry.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/screens/calendar_screen.dart';
import 'package:mymoney/screens/overview_screen.dart';
import 'package:mymoney/services/amount_visibility_service.dart';
import 'package:mymoney/services/data_export_service.dart';
import 'package:mymoney/services/member_link_service.dart';
import 'package:mymoney/services/widget_sync_service.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/app_update_widgets.dart';
import 'package:mymoney/widgets/transactions_account_layouts.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrap(Widget child) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

const _palette = ThemePalette(
  accent: Color(0xFF065F46),
  background: Color(0xFFF3F7F5),
  card: Colors.white,
  chart: Color(0xFF10B981),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AmountVisibilityService.instance.resetForTesting();
    MemberLinkService.instance.resetForTesting();
  });

  group('1. Calendar full-date background highlight & grey past empty dates', () {
    testWidgets('colors activity days and tints past empty dates grey', (tester) async {
      final now = DateTime.now();
      final txDate = DateTime(now.year, now.month, now.day);
      final txs = [
        Transaction(
          id: 't1',
          accountId: 'a1',
          title: 'Salary',
          category: 'Salary',
          method: 'UPI',
          amount: 5000,
          isIncome: true,
          date: txDate,
        ),
      ];
      await tester.pumpWidget(
        _wrap(CalendarViewSection(transactions: txs, palette: _palette, embedded: true)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Past empty'), findsOneWidget);
      final materials = tester.widgetList<Material>(find.byType(Material)).toList();
      final hasTintedPastOrFlowCell = materials.any((m) => m.color != null && m.color != Colors.transparent);
      expect(hasTintedPastOrFlowCell, isTrue);
    });
  });

  group('2. First-time App Password prompt & unlock without login password', () {
    test('prompts unconfigured new device once and supports alphanumeric app password', () async {
      final service = AppLockService(
        capabilityChecker: () async => true,
        verifier: (_) async => true,
      );
      await service.load(accountId: 'user_new_device');
      await service.promptAppPasswordSetupIfUnconfigured(accountId: 'user_new_device');
      expect(service.needsOptionalSetupPrompt, isTrue);
      expect(service.needsSetupPrompt, isTrue);
      expect(service.isLocked, isTrue);

      await service.completeMandatoryPinSetup('MyApp#27', accountId: 'user_new_device');
      expect(service.needsOptionalSetupPrompt, isFalse);
      expect(service.hasAppPassword, isTrue);
      expect(service.isLocked, isFalse);
      expect(await service.checkAppPassword('MyApp#27', accountId: 'user_new_device'), isTrue);
      expect(await service.checkAppPassword('wrong', accountId: 'user_new_device'), isFalse);
    });

    testWidgets('AppLockScreen shows Set Up App Password & Skip when optional', (tester) async {
      final service = AppLockService(
        capabilityChecker: () async => true,
        verifier: (_) async => true,
      );
      await service.load(accountId: 'u_opt');
      await service.promptAppPasswordSetupIfUnconfigured(accountId: 'u_opt');

      await tester.pumpWidget(
        _wrap(AppLockScreen(service: service, onUsePasswordFallback: () {})),
      );
      await tester.pump();

      expect(find.text('Set Up App Password'), findsOneWidget);
      expect(find.byKey(const ValueKey('app_lock_skip_setup_btn')), findsOneWidget);
      expect(find.text('Also enable Passkey / Biometric unlock'), findsOneWidget);
    });
  });

  group('3. Transactions 6-layout switcher & account grouping', () {
    test('inferAccountGroupName groups Bank 1 and Bank 2 under Bank', () {
      final b1 = FinanceAccount(
        id: 'b1',
        name: 'Bank 1',
        type: 'Bank',
        balance: 10000,
      );
      final b2 = FinanceAccount(
        id: 'b2',
        name: 'Bank 2',
        type: 'Bank',
        balance: 25000,
      );
      expect(inferAccountGroupName(b1), 'Bank');
      expect(inferAccountGroupName(b2), 'Bank');
      expect(TransactionViewLayout.values.length, 6);
    });

    testWidgets('renders Carousel, Grid, Compact, Grouped, and Stacked layouts', (tester) async {
      final accounts = [
        const FinanceAccount(
          id: 'b1',
          name: 'Bank 1',
          type: 'Bank',
          balance: 15000,
        ),
        const FinanceAccount(
          id: 'b2',
          name: 'Bank 2',
          type: 'Bank',
          balance: 25000,
        ),
      ];
      final summaries = buildAccountFlowSummaries(
        accounts: accounts,
        transactions: [
          Transaction(
            id: 'tx1',
            accountId: 'b1',
            title: 'Groceries',
            category: 'Food',
            method: 'Bank',
            amount: 500,
            isIncome: false,
            date: DateTime(2026, 12, 1),
          ),
        ],
      );

      for (final layout in TransactionViewLayout.values.where((l) => l != TransactionViewLayout.list)) {
        await tester.pumpWidget(
          _wrap(
            SingleChildScrollView(
              child: TransactionsAccountLayoutSection(
                layout: layout,
                summaries: summaries,
                selectedAccountId: 'b1',
                onSelectAccount: (_) {},
                palette: _palette,
                currency: '₹',
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.text('Bank 1'), findsWidgets);
        if (layout == TransactionViewLayout.grouped) {
          expect(find.text('Bank (2)'), findsOneWidget);
        }
      }
    });
  });

  group('4. Home Screen Overall vs Monthly scope switcher', () {
    testWidgets('switches between Monthly and Overall figures cleanly', (tester) async {
      await tester.pumpWidget(
        _wrap(
          OverviewScreen(
            palette: _palette,
            currency: '₹',
            isLoading: false,
            loadError: null,
            totalBalance: 50000,
            monthlyIncome: 0,
            monthlyExpense: 0,
            overallIncome: 120000,
            overallExpense: 70000,
            totalInvestedAmount: 20000,
            cashBalance: 10000,
            cardBalance: 15000,
            upiBalance: 25000,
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
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('home_scope_switcher')), findsOneWidget);
      expect(find.text('Monthly'), findsOneWidget);
      expect(find.text('Overall'), findsOneWidget);

      await tester.tap(find.text('Overall'));
      await tester.pump();
      expect(find.text('Overall Income'), findsOneWidget);
      expect(find.text('Overall Expenses'), findsOneWidget);
    });
  });

  group('5. Clean uniform rounded-dot masking', () {
    test('uses clean uniform rounded dots instead of messy ASCII characters', () {
      final m1 = AmountVisibilityService.buildSpecialMask('12500.00', length: 6, sessionSeed: 42);
      final m2 = AmountVisibilityService.buildCleanMask(length: 6);
      expect(m1, equals('••••••'));
      expect(m2, equals('••••••'));
      expect(RegExp(r'^•{6}$').hasMatch(m1), isTrue);
    });
  });

  group('6. Contextual wording: Informational purpose', () {
    test('disclaimers use Informational purpose phrasing', () async {
      final l10n = await AppLocalizations.delegate.load(const Locale('en'));
      expect(l10n.moreFooter, contains('Informational Purpose'));
      expect(l10n.suggestionsEducationOnly, contains('Informational'));
      expect(l10n.suggestionsProductDisclaimer, contains('Informational'));
      expect(l10n.suggestionsRiskDisclaimer, contains('informational purposes'));
    });
  });

  group('7. Optional Member Linking & in-app notifications', () {
    test('Lending & Safekeeping persist optional member fields and queue reminders', () async {
      final lend = LendingEntry(
        id: 'l1',
        counterparty: 'Rohan',
        direction: LendingDirection.lent,
        principalAmount: 2000,
        startDate: DateTime(2026, 12, 1),
        linkedMemberName: 'Rohan',
        linkedMemberIdentifier: 'rohan@example.com',
        linkedMemberStatus: 'pending',
      );
      expect(lend.hasLinkedMember, isTrue);
      final restoredLend = LendingEntry.fromMap(lend.toMap());
      expect(restoredLend.linkedMemberIdentifier, 'rohan@example.com');
      expect(restoredLend.linkedMemberStatus, 'pending');

      final safe = SafekeepingEntry(
        id: 's1',
        counterparty: 'Meera',
        direction: SafekeepingDirection.given,
        amount: 5000,
        date: DateTime(2026, 12, 5),
        linkedMemberName: 'Meera',
        linkedMemberIdentifier: '+919999999999',
        linkedMemberStatus: 'accepted',
      );
      expect(safe.hasLinkedMember, isTrue);
      final restoredSafe = SafekeepingEntry.fromMap(safe.toMap());
      expect(restoredSafe.linkedMemberStatus, 'accepted');

      final note = await MemberLinkService.instance.sendMemberNotification(
        sourceType: 'lending',
        entryId: 'l1',
        memberName: 'Rohan',
        memberIdentifier: 'rohan@example.com',
        title: 'Reminder',
        message: 'Due in 2 days',
      );
      expect(note, isNotNull);
      expect(MemberLinkService.instance.unreadCount, 1);
    });
  });

  group('8. Upgraded detailed CA Report', () {
    test('includes accounting invariant checks, operating split, and CA sign-off', () {
      final now = DateTime(2026, 12, 15);
      final bundle = ExportDataBundle(
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 31),
        sections: ExportSection.values.toSet(),
        reportType: ReportType.ca,
        accounts: [
          const FinanceAccount(
            id: 'a1',
            name: 'Cash Wallet',
            type: 'Cash',
            balance: 12000,
          ),
        ],
        transactions: [
          FinanceTransaction(
            id: 't1',
            accountId: 'a1',
            title: 'Stipend',
            amount: 15000,
            category: 'Income',
            paymentMethod: 'Cash',
            isIncome: true,
            date: now,
          ),
          FinanceTransaction(
            id: 't2',
            accountId: 'a1',
            title: 'Hospital Emergency',
            amount: 3000,
            category: 'Health',
            paymentMethod: 'Cash',
            isIncome: false,
            isEmergency: true,
            emergencyReason: 'Urgent ER visit',
            date: now,
          ),
        ],
        transfers: [
          FinanceTransfer(
            id: 'tr1',
            fromAccountId: 'a1',
            toAccountId: 'a1',
            amount: 1000,
            date: now,
          ),
        ],
      );

      expect(bundle.reconciliationDelta, lessThan(0.01));
      final checks = bundle.accountingInvariantChecks;
      expect(checks.length, greaterThanOrEqualTo(5));
      expect(checks.every((c) => c['status'] == 'PASS'), isTrue);

      final txt = DataExportService.buildCaText(bundle);
      expect(txt, contains('1C. ACCOUNTING INVARIANT VERIFICATION'));
      expect(txt, contains('5. CA SIGN-OFF & VERIFICATION BLOCK'));

      final jsonMap = jsonDecode(DataExportService.buildCaJson(bundle)) as Map;
      expect(jsonMap['accounting_invariant_checks'], isList);
      expect(jsonMap['ca_signoff_template'], isMap);

      final csv = DataExportService.buildCaCsv(bundle);
      expect(csv, contains('# ACCOUNTING INVARIANT VERIFICATION'));
      expect(csv, contains('# CA SIGN-OFF BLOCK'));
    });
  });

  group('9. Expanded customisable widgets', () {
    test('round-trips new widget customization options cleanly', () {
      const custom = WidgetCustomization(
        compactMode: true,
        showSparkline: false,
        requireAuthToUnhide: true,
        cornerStyle: 'sharp',
        activeWidgetPreset: 'budget_pulse',
      );
      final decoded = WidgetCustomization.fromJson(custom.toJson());
      expect(decoded.compactMode, isTrue);
      expect(decoded.showSparkline, isFalse);
      expect(decoded.requireAuthToUnhide, isTrue);
      expect(decoded.cornerStyle, 'sharp');
      expect(decoded.activeWidgetPreset, 'budget_pulse');
    });
  });

  group('10. Remove HDFC preset cards in Cards & Offers', () {
    test('contains zero HDFC Bank presets', () {
      final hdfcEntries = kIndianCardCatalog.where(
        (c) =>
            c.bank.toLowerCase().contains('hdfc') ||
            c.name.toLowerCase().contains('hdfc'),
      );
      expect(hdfcEntries, isEmpty);
      expect(kIndianCardCatalog.isNotEmpty, isTrue);
    });
  });

  group('11. Expanded Student Offers with How to Avail & official links', () {
    test('includes verified 2027 offers with official https links and steps', () {
      expect(studentOffersSnapshotDate, '2027-01-01');
      final m365 = kStudentOffers.firstWhere((o) => o.id == 'mm-m365-edu-2027');
      final adobe = kStudentOffers.firstWhere((o) => o.id == 'mm-adobe-cc-india-2027');
      expect(m365.claimUrl, startsWith('https://www.microsoft.com/'));
      expect(m365.howToClaimSteps, isNotEmpty);
      expect(adobe.claimUrl, startsWith('https://www.adobe.com/'));
      expect(adobe.howToClaimSteps, isNotEmpty);
    });
  });

  group('12 & 13. Server-driven Live Push & Forced App Update Popup', () {
    test('supports live push without reinstall and forced update version gate', () {
      final rc = AppRemoteConfig.instance;
      rc.applyRemoteMapForTesting({
        'remote_config_version': 9,
        'push_mode': 'live_push',
        'remote_announcement_banner': 'Live tweak pushed!',
        'remote_copy_overrides': {'home_title': 'MyMoney Live'},
        'remote_feature_badges': {'student_offers': 'NEW'},
        'force_update_enabled': false,
        'min_supported_version': '1.0.0',
        'latest_app_version': '1.2.0',
      });
      expect(rc.remoteConfigVersion, 9);
      expect(rc.copyOr('home_title', 'Fallback'), 'MyMoney Live');
      expect(rc.badgeFor('student_offers'), 'NEW');
      expect(rc.requiresForcedUpdate('1.0.0'), isFalse);

      rc.applyRemoteMapForTesting({
        'push_mode': 'force_update',
        'force_update_enabled': true,
        'latest_app_version': '2.0.0',
        'force_update_message': 'New version available, kindly update the app',
        'force_update_download_url': 'https://github.com/pranavagrawalll/MyMoney/releases/latest',
      });
      expect(rc.requiresForcedUpdate('1.0.0'), isTrue);
    });

    testWidgets('showForceAppUpdateDialog renders message and clickable link', (tester) async {
      Uri? launched;
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (ctx) => FilledButton(
              onPressed: () => showForceAppUpdateDialog(
                context: ctx,
                message: 'New version available, kindly update the app',
                downloadUrl: 'https://github.com/pranavagrawalll/MyMoney/releases/latest',
                latestVersion: '2.0.0',
                urlLauncher: (uri) async {
                  launched = uri;
                  return true;
                },
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('force_update_dialog')), findsOneWidget);
      expect(find.text('New version available, kindly update the app'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('force_update_download_btn')));
      await tester.pump();
      expect(launched.toString(), 'https://github.com/pranavagrawalll/MyMoney/releases/latest');
    });
  });
}
