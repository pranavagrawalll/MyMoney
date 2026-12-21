import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/transaction_tile.dart';

void main() {
  testWidgets('transaction selection is available to screen readers', (
    tester,
  ) async {
    final semanticHandle = tester.ensureSemantics();
    var selectedCount = 0;
    final transaction = Transaction(
      id: 'transaction-1',
      accountId: 'cash',
      title: 'Lunch',
      category: 'Food',
      method: 'UPI',
      amount: 125,
      isIncome: false,
      date: DateTime(2026, 12, 21, 12, 30),
      isEmergency: true,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TransactionTile(
            transaction: transaction,
            palette: ThemeController.builtInPresets['Navy']!,
            onToggleSelect: () => selectedCount++,
          ),
        ),
      ),
    );

    final selectionSemantics = find.byKey(
      const ValueKey('transaction-selection-transaction-1'),
    );
    expect(selectionSemantics, findsOneWidget);

    final properties = tester.widget<Semantics>(selectionSemantics).properties;
    expect(properties.label, 'Lunch');
    expect(properties.value, contains('Food'));
    expect(properties.value, contains('UPI'));
    expect(properties.value, contains('Emergency'));
    expect(properties.value, contains('₹'));
    expect(properties.button, isTrue);
    expect(properties.selected, isFalse);
    expect(properties.onTap, isNotNull);

    properties.onTap!();
    expect(selectedCount, 1);
    semanticHandle.dispose();
  });
}
