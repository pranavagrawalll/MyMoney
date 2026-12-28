import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;

import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/autopay_mandate.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/refund_record.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/repositories/autopay_repository.dart';
import 'package:mymoney/repositories/budget_repository.dart';
import 'package:mymoney/repositories/refund_repository.dart';
import 'package:mymoney/screens/autopay_screen.dart';
import 'package:mymoney/screens/budget_screen.dart';
import 'package:mymoney/screens/emergency_screen.dart';
import 'package:mymoney/screens/refund_tracker_screen.dart';
import 'package:mymoney/services/refund_interest_service.dart';
import 'package:mymoney/services/tutorial_preferences.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/app_animations.dart';
import 'package:mymoney/widgets/transaction_sheets.dart';
import 'package:mymoney/widgets/undo_delete_toast.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory testDir;
  late RefundRepository refundRepo;
  late AutopayRepository autopayRepo;
  late BudgetRepository budgetRepo;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await TutorialPreferences.instance.setGlobalEnabled(false);
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    testDir = await Directory.systemTemp.createTemp('mymoney_undo_anim_');
    AppDatabase.setDatabasePathForTesting(p.join(testDir.path, 'mymoney.db'));
    refundRepo = RefundRepository();
    autopayRepo = AutopayRepository();
    budgetRepo = BudgetRepository();
  });

  tearDownAll(() async {
    await AppDatabase.instance.close();
    AppDatabase.setDatabasePathForTesting(null);
    if (await testDir.exists()) {
      await testDir.delete(recursive: true);
    }
  });

  group('Universal Undo with Minimal Timer (Non-Trash)', () {
    testWidgets(
      'UndoDeleteBanner defaults to 4s minimal timer and counts down',
      (tester) async {
        var timedOut = false;
        const banner = UndoDeleteBanner(
          message: '"Demo" deleted',
          accentColor: Color(0xFF10B981),
          onUndo: _noop,
          onTimeout: _noop,
        );
        expect(banner.duration, const Duration(seconds: 4));

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Center(
                child: UndoDeleteBanner(
                  message: '"Groceries" deleted',
                  accentColor: const Color(0xFF10B981),
                  onUndo: () {},
                  onTimeout: () => timedOut = true,
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.text('Undo'), findsOneWidget);
        expect(find.text('4'), findsOneWidget);

        await tester.pump(const Duration(seconds: 2));
        expect(find.text('2'), findsOneWidget);
        expect(timedOut, isFalse);

        await tester.pump(const Duration(seconds: 3));
        expect(timedOut, isTrue);
      },
    );

    testWidgets(
      'RefundTrackerScreen shows UndoDeleteBanner on delete and restores on Undo',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1000, 1400));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final service = RefundInterestService(
          client: MockClient((_) async => http.Response('{}', 500)),
        );
        addTearDown(service.close);

        await tester.runAsync(() async {
          await refundRepo.addRefund(
            RefundRecord(
              id: 'ref_undo_1',
              source: 'IRCTC Double Charge',
              reason: 'Server error debit',
              expectedAmount: 1450,
              blockedDate: DateTime(2026, 12, 1),
            ),
          );
        });

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: RefundTrackerScreen(
              repository: refundRepo,
              interestService: service,
            ),
          ),
        );
        for (var i = 0; i < 20; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)),
          );
          await tester.pump();
          if (find.text('IRCTC Double Charge').evaluate().isNotEmpty) break;
        }
        await tester.pumpAndSettle();

        expect(find.text('IRCTC Double Charge'), findsOneWidget);

        await tester.ensureVisible(find.text('Delete').first);
        await tester.tap(find.text('Delete').first);
        await tester.pump();

        expect(find.text('"IRCTC Double Charge" deleted'), findsOneWidget);
        expect(find.text('Undo'), findsOneWidget);

        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();

        expect(find.text('IRCTC Double Charge'), findsOneWidget);
        final stillInDb = await tester.runAsync(() => refundRepo.getRefunds());
        expect(stillInDb!.any((r) => r.id == 'ref_undo_1'), isTrue);

        // Now delete again and let the 4s minimal timer expire to commit removal.
        await tester.ensureVisible(find.text('Delete').first);
        await tester.tap(find.text('Delete').first);
        await tester.pump();
        await tester.pump(const Duration(seconds: 4));
        await tester.pump(const Duration(milliseconds: 200));
        for (var i = 0; i < 15; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)),
          );
          await tester.pump();
        }
        await tester.pumpAndSettle();

        final afterTimeout = await tester.runAsync(
          () => refundRepo.getRefunds(),
        );
        expect(afterTimeout!.any((r) => r.id == 'ref_undo_1'), isFalse);
      },
    );

    testWidgets(
      'AutopayScreen shows UndoDeleteBanner on delete and supports Undo',
      (tester) async {
        await tester.runAsync(() async {
          await autopayRepo.addMandate(
            AutopayMandate(
              id: 'auto_undo_1',
              name: 'Fiber Internet',
              amount: 999,
              nextDebitDate: DateTime.now().add(const Duration(days: 5)),
              paymentMethod: 'UPI',
            ),
          );
        });

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: AutopayScreen(repository: autopayRepo),
          ),
        );
        for (var i = 0; i < 20; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)),
          );
          await tester.pump();
          if (find.text('Fiber Internet').evaluate().isNotEmpty) break;
        }
        await tester.pumpAndSettle();

        expect(find.text('Fiber Internet'), findsOneWidget);

        await tester.ensureVisible(find.text('Delete').first);
        await tester.tap(find.text('Delete').first);
        await tester.pump();

        expect(find.text('"Fiber Internet" deleted'), findsOneWidget);
        expect(find.text('Undo'), findsOneWidget);

        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();

        expect(find.text('Fiber Internet'), findsOneWidget);
      },
    );

    testWidgets(
      'BudgetScreen shows UndoDeleteBanner on delete and restores on Undo',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1000, 1400));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final now = DateTime.now();
        await tester.runAsync(() async {
          await budgetRepo.saveBudget(
            name: 'Dining Cap',
            amount: 4000,
            startDate: DateTime(now.year, now.month, 1),
            endDate: DateTime(now.year, now.month + 1, 0),
          );
        });

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: BudgetScreen(),
          ),
        );
        for (var i = 0; i < 20; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)),
          );
          await tester.pump();
          if (find.text('Dining Cap').evaluate().isNotEmpty) break;
        }
        await tester.pumpAndSettle();

        expect(find.text('Dining Cap'), findsOneWidget);

        await tester.ensureVisible(find.byType(PopupMenuButton<String>).first);
        await tester.tap(find.byType(PopupMenuButton<String>).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete'));
        await tester.pump();

        expect(find.text('"Dining Cap" deleted'), findsOneWidget);
        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
        expect(find.text('Dining Cap'), findsOneWidget);
      },
    );

    testWidgets(
      'EmergencyScreen (standalone) shows UndoDeleteBanner and cancels delete on Undo',
      (tester) async {
        var commitCalled = false;
        final tx = Transaction(
          id: 'em_undo_1',
          accountId: 'acc_cash',
          title: 'Urgent Clinic',
          category: 'Health',
          method: 'Cash',
          amount: 750,
          isIncome: false,
          date: DateTime.now(),
          isEmergency: true,
          emergencyReason: 'Fever clinic visit',
        );

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: EmergencyScreen(
              allTransactions: [tx],
              palette: ThemeController.builtInPresets['Ocean Teal']!,
              onAddEmergency: () {},
              onEditEmergency: (_) async {},
              onDeleteTransaction: (_) async {
                commitCalled = true;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byIcon(Icons.more_vert).first);
        await tester.tap(find.byIcon(Icons.more_vert).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Move to Trash'));
        await tester.pump();

        expect(find.text('"Urgent Clinic" deleted'), findsOneWidget);
        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
        expect(commitCalled, isFalse);
        expect(find.text('Urgent Clinic'), findsOneWidget);
      },
    );
  });

  group('Reusable App Animations & Transitions', () {
    testWidgets(
      'AnimatedTabStage, AnimatedChartReveal, AnimatedMetricValue, AnimatedFractionBar settle cleanly',
      (tester) async {
        var activeKey = const ValueKey<int>(0);
        var metric = 1200.0;

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) {
              return MaterialApp(
                home: Scaffold(
                  body: Column(
                    children: [
                      ElevatedButton(
                        onPressed: () => setState(() {
                          activeKey = const ValueKey<int>(1);
                          metric = 2400.0;
                        }),
                        child: const Text('Switch'),
                      ),
                      AnimatedTabStage(
                        activeKey: activeKey,
                        child: Column(
                          children: [
                            Text('Tab ${activeKey.value}'),
                            AnimatedMetricValue(
                              value: metric,
                              builder: (_, v) => Text('Val ${v.round()}'),
                            ),
                            AnimatedChartReveal(
                              revealKey: activeKey,
                              builder: (_, prog) =>
                                  Text('Prog ${prog.toStringAsFixed(1)}'),
                            ),
                            const AnimatedFractionBar(
                              fraction: 0.65,
                              color: Colors.teal,
                              trackColor: Colors.black12,
                            ),
                            const AnimatedDeletableItem(
                              isDeleted: false,
                              child: Text('Row Alive'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Tab 0'), findsOneWidget);
        expect(find.text('Val 1200'), findsOneWidget);
        expect(find.text('Prog 1.0'), findsOneWidget);

        await tester.tap(find.text('Switch'));
        await tester.pump();
        // Previous tab is NOT kept as a ghost duplicate in the widget tree.
        expect(find.text('Tab 0'), findsNothing);
        expect(find.text('Tab 1'), findsOneWidget);

        await tester.pumpAndSettle();
        expect(find.text('Val 2400'), findsOneWidget);
      },
    );

    testWidgets(
      'AddTransactionSheet animates mode transitions and swap rotation',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: AddTransactionSheet(
                accounts: const [
                  FinanceAccount(
                    id: 'a1',
                    name: 'Cash Wallet',
                    type: 'Cash',
                    balance: 3000,
                  ),
                  FinanceAccount(
                    id: 'a2',
                    name: 'HDFC UPI',
                    type: 'UPI',
                    balance: 12000,
                  ),
                ],
                onSave: ({
                  required String title,
                  required String category,
                  required String method,
                  required double amount,
                  required bool isIncome,
                  String? accountId,
                }) async {},
                onSaveTransfer: ({
                  required String fromAccountId,
                  required String toAccountId,
                  required double amount,
                  String? note,
                }) async {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Transfer'));
        await tester.pumpAndSettle();
        expect(find.text('From Account / Card'), findsOneWidget);

        await tester.tap(find.byTooltip('Swap accounts'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'ScrollReveal & ScrollChartReveal wait until scrolled into view and respect reduced motion',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(420, 400));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final scrollCtrl = ScrollController();
        addTearDown(scrollCtrl.dispose);

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                controller: scrollCtrl,
                child: Column(
                  children: [
                    const SizedBox(height: 900, child: Text('Top Spacer')),
                    const ScrollReveal(
                      child: SizedBox(
                        height: 80,
                        child: Text('Below Fold Card'),
                      ),
                    ),
                    ScrollChartReveal(
                      builder: (_, prog) =>
                          Text('ChartProg ${prog.toStringAsFixed(1)}'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Below fold: chart has NOT started drawing yet.
        expect(find.text('ChartProg 0.0'), findsOneWidget);

        // Scroll down to bring both widgets into the viewport.
        scrollCtrl.jumpTo(750);
        await tester.pump();
        await tester.pumpAndSettle();

        expect(find.text('ChartProg 1.0'), findsOneWidget);
        expect(find.text('Below Fold Card'), findsOneWidget);

        // Reduced motion completes immediately without waiting for scroll reveal.
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: MaterialApp(
              home: Scaffold(
                body: Column(
                  children: [
                    const ScrollReveal(child: Text('Reduced Reveal')),
                    ScrollChartReveal(
                      builder: (_, prog) =>
                          Text('ReducedChart ${prog.toStringAsFixed(1)}'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.text('Reduced Reveal'), findsOneWidget);
        expect(find.text('ReducedChart 1.0'), findsOneWidget);
      },
    );

    testWidgets(
      'Motion graphics (AnimatedQuoteFlash, LimitWarningPulse, BreathingAccentIcon, AnimatedCheckmarkGraphic) settle cleanly',
      (tester) async {
        var quote = 7450.0;
        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) {
              return MaterialApp(
                home: Scaffold(
                  body: Column(
                    children: [
                      ElevatedButton(
                        onPressed: () => setState(() => quote = 7620.0),
                        child: const Text('Tick Up'),
                      ),
                      AnimatedQuoteFlash(
                        numericValue: quote,
                        child: Text('₹${quote.toStringAsFixed(0)}'),
                      ),
                      const LimitWarningPulse(
                        active: true,
                        warningColor: Colors.orange,
                        child: Text('Budget Warning'),
                      ),
                      const BreathingAccentIcon(
                        icon: Icons.savings_outlined,
                        color: Colors.teal,
                      ),
                      const AnimatedCheckmarkGraphic(color: Colors.green),
                    ],
                  ),
                ),
              );
            },
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tick Up'));
        await tester.pumpAndSettle();
        expect(find.text('₹7620'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'AddTransactionSheet supports all 4 modes including Emergency on 390x844',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        String? savedEmergencyReason;
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: AddTransactionSheet(
                accounts: const [
                  FinanceAccount(
                    id: 'a1',
                    name: 'Cash Wallet',
                    type: 'Cash',
                    balance: 3000,
                  ),
                  FinanceAccount(
                    id: 'a2',
                    name: 'HDFC UPI',
                    type: 'UPI',
                    balance: 12000,
                  ),
                ],
                onSave: ({
                  required String title,
                  required String category,
                  required String method,
                  required double amount,
                  required bool isIncome,
                  String? accountId,
                }) async {},
                onSaveTransfer: ({
                  required String fromAccountId,
                  required String toAccountId,
                  required double amount,
                  String? note,
                }) async {},
                onSaveEmergency:
                    ({
                      required String title,
                      required String category,
                      required String method,
                      required double amount,
                      required String reason,
                      String? accountId,
                    }) async {
                      savedEmergencyReason = reason;
                    },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Emergency'));
        await tester.pumpAndSettle();
        expect(find.text('Emergency Reason (Required)'), findsOneWidget);

        await tester.enterText(find.byType(TextField).at(0), 'Urgent Dental');
        await tester.enterText(find.byType(TextField).at(1), '1200');
        await tester.enterText(
          find.byType(TextField).at(2),
          'Emergency extraction',
        );

        await tester.ensureVisible(find.text('Save Emergency'));
        await tester.tap(find.text('Save Emergency'));
        await tester.pump();
        expect(savedEmergencyReason, 'Emergency extraction');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}

void _noop() {}
