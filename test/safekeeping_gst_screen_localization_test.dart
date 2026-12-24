import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/safekeeping_entry.dart';
import 'package:mymoney/repositories/safekeeping_repository.dart';
import 'package:mymoney/screens/gst_awareness_screen.dart';
import 'package:mymoney/screens/safekeeping_screen.dart';

class _EmptySafekeepingRepository extends SafekeepingRepository {
  @override
  Future<List<SafekeepingEntry>> getEntries() async => const [];

  @override
  Future<SafekeepingTotals> getOpenTotals() async =>
      const SafekeepingTotals(given: 0, taken: 0);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('new feature screens fit narrow phones in en, hi and mr', (
    tester,
  ) async {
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
      expect(tester.takeException(), isNull, reason: 'GST screen in $locale');

      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: SafekeepingScreen(repository: _EmptySafekeepingRepository()),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: 'Safekeeping screen in $locale',
      );
    }
  });
}
