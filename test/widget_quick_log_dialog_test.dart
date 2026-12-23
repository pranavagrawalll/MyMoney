import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/widgets/widget_quick_log_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> openQuickLog(WidgetTester tester, {Locale? locale}) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => WidgetQuickLogDialog.show(context),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  testWidgets('empty amount shows localized validation error', (tester) async {
    await openQuickLog(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    await tester.tap(find.text(l10n.save));
    await tester.pump();

    expect(find.text(l10n.quickLogInvalidAmount), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('quick amount chip populates the amount field', (tester) async {
    await openQuickLog(tester);

    await tester.tap(find.text('₹10'));
    await tester.pump();

    final amountField = tester.widget<TextField>(find.byType(TextField).first);
    expect(amountField.controller!.text, '10');
  });

  testWidgets('Expense and Income selections update the mode', (tester) async {
    await openQuickLog(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    final modeButton = find.byType(SegmentedButton<bool>);

    expect(tester.widget<SegmentedButton<bool>>(modeButton).selected, {false});
    await tester.tap(find.text(l10n.incomeLabel));
    await tester.pump();
    expect(tester.widget<SegmentedButton<bool>>(modeButton).selected, {true});

    await tester.tap(find.text(l10n.expenseLabel));
    await tester.pump();
    expect(tester.widget<SegmentedButton<bool>>(modeButton).selected, {false});
  });

  testWidgets('Save queues an entry without redirecting to login', (
    tester,
  ) async {
    await openQuickLog(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    await tester.tap(find.text('₹10'));
    await tester.tap(find.text(l10n.save));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    final queue = jsonDecode(
      prefs.getString(WidgetQuickLogQueue.prefQueueKey)!,
    ) as List<dynamic>;
    expect(queue, hasLength(1));
    expect(queue.single['amount'], 10);
    expect(queue.single['isIncome'], false);
    expect(find.textContaining('Sign in'), findsNothing);
    expect(find.textContaining('Log in'), findsNothing);
  });

  testWidgets('Hindi and Marathi dialog fit at 360px without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final locale in const [Locale('hi'), Locale('mr')]) {
      await openQuickLog(tester, locale: locale);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
    }
  });
}
