import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/screens/more_screen.dart';
import 'package:mymoney/screens/user_manual_screen.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _testPalette = ThemePalette(
  accent: Color(0xFF0F766E),
  background: Color(0xFFF8FAFC),
  card: Color(0xFFFFFFFF),
  chart: Color(0xFF2563EB),
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('User Manual entry in MoreScreen', () {
    testWidgets('shows User Manual tile and opens UserManualScreen on tap',
        (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: MoreScreen(
              palette: _testPalette,
              onOpenManageAccounts: () {},
              onOpenTrash: () {},
              onOpenThemeSettings: () {},
              onConfirmExit: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final manualTile = find.byKey(const ValueKey('more_user_manual_tile'));
      await tester.scrollUntilVisible(manualTile, 200);
      await tester.pumpAndSettle();

      expect(manualTile, findsOneWidget);
      expect(find.text('User Manual'), findsOneWidget);
      expect(
        find.text('Complete step-by-step guide to every MyMoney feature'),
        findsOneWidget,
      );

      await tester.tap(manualTile);
      await tester.pumpAndSettle();

      expect(find.byType(UserManualScreen), findsOneWidget);
      expect(
        find.byKey(const ValueKey('user_manual_section_getting_started')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('UserManualScreen content, search, and filters', () {
    testWidgets('displays all 6 sections and expands Refund RBI details',
        (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const UserManualScreen(palette: _testPalette),
        ),
      );
      await tester.pumpAndSettle();

      // Expand all so we can verify every required topic and formula.
      await tester.tap(find.byKey(const ValueKey('user_manual_toggle_all')));
      await tester.pumpAndSettle();

      final listScrollable = find.byType(Scrollable).first;
      // Check each section title by scrolling lazily built ListView.
      for (final title in [
        '1. Getting Started & Navigation',
        '2. Accounts, Transactions',
        '3. Refunds & RBI Protection Mode',
        '4. Investments, Market Watch',
        '5. Guided Tutorials & Permissions',
        '6. Privacy, Security, Cloud Sync',
      ]) {
        await tester.scrollUntilVisible(
          find.textContaining(title),
          300,
          scrollable: listScrollable,
        );
        expect(find.textContaining(title), findsOneWidget);
      }

      // Scroll back up to verify Refund RBI formulas.
      await tester.drag(listScrollable, const Offset(0, 3000));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.textContaining('Expected Refund = Original Amount + Compensation'),
        300,
        scrollable: listScrollable,
      );
      expect(
        find.textContaining('Expected Refund = Original Amount + Compensation'),
        findsOneWidget,
      );
      expect(find.textContaining('T + 1'), findsWidgets);
      expect(find.textContaining('T + 5'), findsWidgets);
      expect(find.textContaining('₹100/day'), findsWidgets);

      await tester.scrollUntilVisible(
        find.textContaining('Spam / Junk folder (and Promotions'),
        300,
        scrollable: listScrollable,
      );
      expect(find.textContaining('Spam / Junk'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('search and category chips filter sections and clear cleanly',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const UserManualScreen(palette: _testPalette),
        ),
      );
      await tester.pumpAndSettle();

      // Search for a unique phrase inside Security section.
      await tester.enterText(
        find.byKey(const ValueKey('user_manual_search_field')),
        'Supabase',
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('user_manual_section_security_sync_troubleshooting')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('user_manual_section_refunds_rbi')),
        findsNothing,
      );

      // Clear search and test category filter chip.
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('user_manual_filter_refunds')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('user_manual_section_refunds_rbi')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('user_manual_section_getting_started')),
        findsNothing,
      );

      // Unmatched query displays empty state with reset action.
      await tester.enterText(
        find.byKey(const ValueKey('user_manual_search_field')),
        'zzzz_nonexistent_topic',
      );
      await tester.pumpAndSettle();
      expect(
        find.text('No manual sections match your search.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Clear search & filters'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('user_manual_section_getting_started')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders localized manual titles in hi and mr', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('hi'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const UserManualScreen(palette: _testPalette),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('उपयोगकर्ता पुस्तिका'), findsWidgets);
      expect(find.textContaining('1. शुरुआत और नेविगेशन'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('mr'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const UserManualScreen(palette: _testPalette),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('वापरकर्ता पुस्तिका'), findsWidgets);
      expect(find.textContaining('1. सुरुवात आणि नेव्हिगेशन'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
