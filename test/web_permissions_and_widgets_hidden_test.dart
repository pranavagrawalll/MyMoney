import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/screens/more_screen.dart';
import 'package:mymoney/screens/tx_detector_settings_screen.dart';
import 'package:mymoney/screens/widget_settings_screen.dart';
import 'package:mymoney/services/android_tx_detector_service.dart';
import 'package:mymoney/services/permission_onboarding_service.dart';
import 'package:mymoney/services/widget_sync_service.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final palette = ThemeController.builtInPresets['Emerald Green']!;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    WidgetSyncService.instance.isWebOverride = null;
    PermissionOnboardingService.instance.isWebOverride = null;
    AndroidTxDetectorService.instance.isWebOverride = null;
  });

  Widget wrapLocalized(Widget child) {
    return MaterialApp(
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: child,
    );
  }

  group('Web UI hiding', () {
    testWidgets(
      'MoreScreen hides Permissions, Auto-Detect, and Widget Settings on Web',
      (tester) async {
        final l10n = await AppLocalizations.delegate.load(const Locale('en'));

        await tester.pumpWidget(
          wrapLocalized(
            Scaffold(
              body: MoreScreen(
                palette: palette,
                isWebOverride: true,
                onOpenPermissions: () {},
                onOpenAutoDetect: () {},
                onOpenWidgetSettings: () {},
                onOpenManageAccounts: () {},
                onOpenTrash: () {},
                onOpenThemeSettings: () {},
                onConfirmExit: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.permissionsTitle), findsNothing);
        expect(find.text(l10n.smsAutoDetectTitle), findsNothing);
        expect(find.text(l10n.widgetsQuickAccessTitle), findsNothing);
        expect(find.text(l10n.cardsAccountsTitle), findsOneWidget);
      },
    );

    testWidgets(
      'MoreScreen still shows Permissions, Auto-Detect, and Widget Settings on native',
      (tester) async {
        final l10n = await AppLocalizations.delegate.load(const Locale('en'));

        await tester.pumpWidget(
          wrapLocalized(
            Scaffold(
              body: MoreScreen(
                palette: palette,
                isWebOverride: false,
                onOpenPermissions: () {},
                onOpenAutoDetect: () {},
                onOpenWidgetSettings: () {},
                onOpenManageAccounts: () {},
                onOpenTrash: () {},
                onOpenThemeSettings: () {},
                onConfirmExit: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.permissionsTitle), findsOneWidget);
        expect(find.text(l10n.smsAutoDetectTitle), findsOneWidget);
        expect(find.text(l10n.widgetsQuickAccessTitle), findsOneWidget);
      },
    );

    testWidgets(
      'WidgetSettingsScreen renders clean fallback without native controls on Web',
      (tester) async {
        var refreshCalls = 0;
        final l10n = await AppLocalizations.delegate.load(const Locale('en'));

        await tester.pumpWidget(
          wrapLocalized(
            WidgetSettingsScreen(
              palette: palette,
              isWebOverride: true,
              onRefreshNow: () async {
                refreshCalls++;
                return null;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Home Screen Widgets are not available on Web'),
          findsOneWidget,
        );
        expect(find.text(l10n.autoSyncWidgetsTitle), findsNothing);
        expect(find.text(l10n.pinWidgetToHomeScreen), findsNothing);
        expect(find.text('Go Back'), findsOneWidget);
        expect(refreshCalls, 0);
      },
    );

    testWidgets(
      'TxDetectorSettingsScreen renders clean fallback without native controls on Web',
      (tester) async {
        final l10n = await AppLocalizations.delegate.load(const Locale('en'));

        await tester.pumpWidget(
          wrapLocalized(
            TxDetectorSettingsScreen(
              palette: palette,
              isWebOverride: true,
              accounts: const [],
              onSaveTransaction: ({
                required title,
                required category,
                required method,
                required amount,
                required isIncome,
                accountId,
              }) async {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Permissions & SMS Auto-Detect are not available on Web'),
          findsOneWidget,
        );
        expect(find.text(l10n.txDetectorSmsPermissionTitle), findsNothing);
        expect(find.text(l10n.txDetectorNotificationAccessTitle), findsNothing);
        expect(find.text(l10n.txDetectorParsePromptButton), findsNothing);
        expect(find.text('Go Back'), findsOneWidget);
      },
    );
  });

  group('Web service no-ops', () {
    test('WidgetSyncService safely no-ops on Web without persisting state',
        () async {
      final service = WidgetSyncService.instance..isWebOverride = true;
      final deepLink = WidgetDeepLink(
        target: WidgetDeepLinkTarget.addExpense,
        uri: WidgetDeepLink.uriFor(WidgetDeepLinkTarget.addExpense),
      );

      service.setPendingDeepLink(deepLink);
      expect(service.consumePendingDeepLink(), isNull);
      expect(service.pendingDeepLinkNotifier.value, isNull);

      await service.initialize(onDeepLink: (_) {});
      expect(await service.isAutoSyncEnabled(), isFalse);
      await service.setAutoSyncEnabled(true);
      expect(await service.isAutoSyncEnabled(), isFalse);

      await service.setSelectedMarketSymbols(['GOLD']);
      await service.saveCustomization(const WidgetCustomization(hideBalance: true));
      await service.syncPrivacyState(true);
      expect(await service.pullPrivacyFromWidgetIfChanged(), isNull);
      expect(await service.getLastSyncedAt(), isNull);

      final snapshot = await service.sync(
        totalBalance: 1000,
        monthlyIncome: 500,
        monthlyExpense: 200,
        transactions: const [],
        force: true,
      );
      expect(snapshot, isNull);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), isEmpty);
    });

    test('PermissionOnboardingService safely no-ops on Web', () async {
      final service = PermissionOnboardingService.instance
        ..isWebOverride = true;

      service.beginPromptFlow();
      expect(service.isPromptActive, isFalse);
      service.endPromptFlow();
      expect(service.isPromptActive, isFalse);

      expect(await service.pendingPrompts(), isEmpty);
      expect(
        await service.requestPermission(OnboardingPermission.notifications),
        isFalse,
      );
      expect(
        await service.requestPermission(OnboardingPermission.smsListener),
        isFalse,
      );
      expect(
        await service.requestPermission(OnboardingPermission.camera),
        isFalse,
      );
      await service.setDecision(
        OnboardingPermission.camera,
        PermissionDecision.granted,
      );
      await service.markInitialRunSeen();
      await service.resetAll();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), isEmpty);
    });

    test('AndroidTxDetectorService safely no-ops on Web', () async {
      final service = AndroidTxDetectorService.instance..isWebOverride = true;

      expect(service.isAndroidPlatform, isFalse);
      expect(await service.isMasterEnabled(), isFalse);
      await service.setMasterEnabled(true);
      await service.setAppEnabled('GPay', false);
      expect(await service.requestSmsPermission(), isFalse);
      await service.openNotificationListenerSettings();

      final status = await service.getPermissionStatus();
      expect(status.isAndroid, isFalse);
      expect(status.smsGranted, isFalse);
      expect(status.notificationAccessGranted, isFalse);
      expect(status.masterEnabled, isFalse);

      await service.startListening();
      expect(await service.pollPendingNativeDetections(), isEmpty);
      expect(
        await service.ingestRawMessage(
          rawText: 'Rs. 500 debited from A/c XX1234 via UPI',
        ),
        isNull,
      );

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), isEmpty);
    });
  });
}
