import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/account/widgets/account_screen.dart';
import 'package:mymoney/features/account/widgets/global_account_avatar.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:mymoney/features/auth/services/auth_service.dart';
import 'package:mymoney/features/config/app_remote_config.dart';
import 'package:mymoney/features/news/services/finance_news_preferences.dart';
import 'package:mymoney/features/news/widgets/finance_news_screen.dart';
import 'package:mymoney/features/offers/widgets/card_offers_screen.dart';
import 'package:mymoney/features/offers/widgets/student_offers_screen.dart';
import 'package:mymoney/features/security/services/app_lock_service.dart';
import 'package:mymoney/features/security/widgets/app_lock_screen.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';
import 'package:mymoney/features/sync/widgets/cloud_sync_status_pill.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/features/suggestions/models/finance_suggestion_snapshot.dart';
import 'package:mymoney/features/auth/widgets/welcome_splash_screen.dart';
import 'package:mymoney/features/auth/widgets/reset_password_screen.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/autopay_mandate.dart';
import 'package:mymoney/models/finance_transaction.dart';
import 'package:mymoney/models/finance_transfer.dart';
import 'package:mymoney/models/household_group.dart';
import 'package:mymoney/models/investment_transaction.dart';
import 'package:mymoney/models/lending_entry.dart';
import 'package:mymoney/models/page_tutorial.dart';
import 'package:mymoney/models/safekeeping_entry.dart';
import 'package:mymoney/models/savings_goal.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/repositories/account_repository.dart';
import 'package:mymoney/repositories/autopay_repository.dart';
import 'package:mymoney/repositories/budget_repository.dart';
import 'package:mymoney/repositories/coins_repository.dart';
import 'package:mymoney/repositories/investment_repository.dart';
import 'package:mymoney/repositories/lending_repository.dart';
import 'package:mymoney/repositories/safekeeping_repository.dart';
import 'package:mymoney/repositories/savings_goal_repository.dart';
import 'package:mymoney/repositories/transaction_repository.dart';
import 'package:mymoney/repositories/transfer_repository.dart';
import 'package:mymoney/screens/accounts_manager_sheet.dart';
import 'package:mymoney/screens/analysis_screen.dart';
import 'package:mymoney/services/tutorial_preferences.dart';
import 'package:mymoney/widgets/bottom_nav_bar.dart';
import 'package:mymoney/widgets/page_tutorial_overlay.dart';
import 'package:mymoney/screens/autopay_screen.dart';
import 'package:mymoney/screens/budget_screen.dart';
import 'package:mymoney/screens/calendar_screen.dart';
import 'package:mymoney/screens/emergency_screen.dart';
import 'package:mymoney/screens/export_data_screen.dart';
import 'package:mymoney/screens/feedback_screen.dart';
import 'package:mymoney/screens/finance_assistant_screen.dart';
import 'package:mymoney/screens/gst_awareness_screen.dart';
import 'package:mymoney/screens/household_screen.dart';
import 'package:mymoney/screens/investment_screen.dart';
import 'package:mymoney/screens/launcher_view_screen.dart';
import 'package:mymoney/screens/more_screen.dart';
import 'package:mymoney/screens/overview_screen.dart';
import 'package:mymoney/screens/refund_tracker_screen.dart';
import 'package:mymoney/screens/smart_calculator_screen.dart';
import 'package:mymoney/screens/smart_rules_screen.dart';
import 'package:mymoney/screens/transactions_screen.dart';
import 'package:mymoney/screens/suggestions_screen.dart';
import 'package:mymoney/screens/terms_and_conditions_screen.dart';
import 'package:mymoney/screens/trash_screen.dart';
import 'package:mymoney/screens/tx_detector_settings_screen.dart';
import 'package:mymoney/screens/widget_settings_screen.dart';
import 'package:mymoney/services/android_tx_detector_service.dart';
import 'package:mymoney/services/amount_visibility_service.dart';
import 'package:mymoney/services/app_notification_service.dart';
import 'package:mymoney/services/app_update_service.dart';
import 'package:mymoney/services/autopay_alert_service.dart';
import 'package:mymoney/services/bill_scan_service.dart';
import 'package:mymoney/services/budget_alert_service.dart';
import 'package:mymoney/services/custom_category_service.dart';
import 'package:mymoney/services/household_sync_service.dart';
import 'package:mymoney/services/locale_service.dart';
import 'package:mymoney/services/macos_menubar_service.dart';
import 'package:mymoney/services/member_link_service.dart';
import 'package:mymoney/services/notification_transaction_parser.dart';
import 'package:mymoney/services/transaction_template_service.dart';
import 'package:mymoney/services/widget_sync_service.dart';
import 'package:mymoney/services/windows_tray_service.dart';
import 'package:mymoney/widgets/hide_amount_toggle_button.dart';
import 'package:mymoney/widgets/language_picker_sheet.dart';
import 'package:mymoney/widgets/notification_center_sheet.dart';
import 'package:mymoney/widgets/permission_onboarding_flow.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/app_animations.dart';
import 'package:mymoney/widgets/app_global_search.dart';
import 'package:mymoney/widgets/app_update_widgets.dart';
import 'package:mymoney/widgets/bill_widgets.dart';
import 'package:mymoney/widgets/detected_transaction_dialog.dart';
import 'package:mymoney/widgets/statement_import_flow.dart';
import 'package:mymoney/widgets/transaction_sheets.dart';
import 'package:mymoney/widgets/mymoney_logo.dart';
import 'package:mymoney/widgets/undo_delete_toast.dart';
import 'package:mymoney/widgets/video_sidebar.dart';
import 'package:mymoney/widgets/widget_quick_log_dialog.dart';

export 'package:mymoney/models/ui_transaction.dart';
export 'package:mymoney/theme/app_theme.dart'
    show ThemeController, ThemePalette;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppDatabase.initializePlatform();
  runApp(const MyMoneyApp());
}

class MyMoneyApp extends StatefulWidget {
  final AuthService? authService;
  const MyMoneyApp({super.key, this.authService});

  @override
  State<MyMoneyApp> createState() => _MyMoneyAppState();
}

class _MyMoneyAppState extends State<MyMoneyApp> {
  final ThemeController controller = ThemeController();
  final AppRemoteConfig _remoteConfig = AppRemoteConfig.instance;
  late final AuthService _authService =
      widget.authService ?? AuthService.instance;
  final GlobalKey<NavigatorState> _rootNavKey = GlobalKey<NavigatorState>();
  String? _loadedScopeAccountId;
  bool _quickLogOverlayOpen = false;

  @override
  void initState() {
    super.initState();
    _authService.addListener(_onAuthChanged);
    if (!kIsWeb) {
      WidgetSyncService.instance.pendingDeepLinkNotifier.addListener(
        _onGlobalPendingWidgetDeepLink,
      );
    }
    _bootstrap();
  }

  void _onGlobalPendingWidgetDeepLink() {
    if (kIsWeb) return;
    final link = WidgetSyncService.instance.pendingDeepLinkNotifier.value;
    if (link == null) return;
    final isQuickAdd =
        link.target == WidgetDeepLinkTarget.addExpense ||
        link.target == WidgetDeepLinkTarget.addIncome ||
        link.target == WidgetDeepLinkTarget.addTransfer;
    if (!isQuickAdd) return;
    // If the user is already authenticated, MainScreen handles the deep link directly.
    if (_authService.currentAccount != null) return;
    if (_quickLogOverlayOpen) return;

    // Never leave the user on the Login / Onboarding screen for a quick-add widget tap!
    final consumed = WidgetSyncService.instance.consumePendingDeepLink();
    if (consumed == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final ctx = _rootNavKey.currentContext;
      if (ctx == null || _quickLogOverlayOpen) return;
      _quickLogOverlayOpen = true;
      try {
        await WidgetQuickLogDialog.show(
          ctx,
          initialIsIncome: consumed.target == WidgetDeepLinkTarget.addIncome,
        );
      } finally {
        _quickLogOverlayOpen = false;
      }
    });
  }

  Future<void> _bootstrap() async {
    AppDatabase.setEnforceAccountScope(true);
    // Restore local session first so persisted users skip onboarding immediately
    // on cold/warm launch (including widget deep-link taps) without waiting on
    // remote config network requests.
    if (!_authService.isInitialized) {
      // Keep verified users signed in across restarts; AppLockScreen enforces
      // separate Passkey / PIN lock protection on unlock.
      await _authService.initialize(restorePersistentSession: true);
    }
    _loadedScopeAccountId = _authService.activeAccountId;
    if (!kIsWeb) {
      unawaited(
        WidgetSyncService.instance.initialize(
          onDeepLink: WidgetSyncService.instance.setPendingDeepLink,
        ),
      );
    }
    await LocaleService.instance.load();
    await controller.load(accountId: _loadedScopeAccountId);
    unawaited(_remoteConfig.load());
  }

  void _onAuthChanged() {
    final nextId = _authService.activeAccountId;
    if (nextId != _loadedScopeAccountId) {
      _loadedScopeAccountId = nextId;
      unawaited(controller.load(accountId: nextId));
      unawaited(TransactionTemplateService.instance.load(accountId: nextId));
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        controller,
        _authService,
        _remoteConfig,
        LocaleService.instance,
      ]),
      builder: (context, _) {
        final palette = controller.paletteFor(0);
        final activeAccount = _authService.currentAccount;
        Widget homeWidget;
        if (!_authService.isInitialized) {
          homeWidget = const Scaffold(
            key: ValueKey('auth_bootstrap_loader'),
            backgroundColor: Color(0xFF064635),
            body: Center(child: CircularProgressIndicator(color: Colors.white)),
          );
        } else if (activeAccount == null) {
          homeWidget = WelcomeSplashScreen(
            key: const ValueKey('welcome_splash_screen'),
            authService: _authService,
          );
        } else {
          homeWidget = MainScreen(
            key: ValueKey('main_${activeAccount.id}'),
            controller: controller,
            authService: _authService,
          );
        }
        if (_remoteConfig.isLoaded && !_remoteConfig.publicSiteLive) {
          homeWidget = MaintenanceScreen(
            message: _remoteConfig.maintenanceMessage,
          );
        }

        final routeName =
            WidgetsBinding.instance.platformDispatcher.defaultRouteName;
        final disableAnimations = WidgetsBinding
            .instance
            .platformDispatcher
            .accessibilityFeatures
            .disableAnimations;
        return LiquidGlassScope(
          enabled: controller.liquidGlass,
          child: MaterialApp(
          navigatorKey: _rootNavKey,
          debugShowCheckedModeBanner: false,
          title: 'MyMoney',
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          locale: LocaleService.instance.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: buildAppTheme(
            palette,
            Brightness.light,
            liquidGlass: controller.liquidGlass,
          ),
          darkTheme: buildAppTheme(
            palette,
            Brightness.dark,
            liquidGlass: controller.liquidGlass,
          ),
          themeMode: controller.mode,
          builder: (context, child) {
            final mediaQuery = MediaQuery.of(context);
            final systemFactor = mediaQuery.textScaler.scale(1.0);
            final combinedFactor = (systemFactor * controller.fontScale.factor)
                .clamp(0.80, 1.45);
            final scaledChild = MediaQuery(
              data: mediaQuery.copyWith(
                textScaler: TextScaler.linear(combinedFactor),
              ),
              child: child ?? const SizedBox.shrink(),
            );
            if (!controller.liquidGlass) {
              return scaledChild;
            }
            return LiquidGlassBackdrop(
              palette: palette,
              enabledOverride: true,
              child: scaledChild,
            );
          },
          // The normal home remains reactive to authentication changes. Only
          // a browser that explicitly opens the recovery path gets a route.
          home: AnimatedSwitcher(
            duration: disableAnimations ? Duration.zero : MotionTokens.normal,
            switchInCurve: MotionTokens.easeOut,
            switchOutCurve: Curves.easeInCubic,
            child: homeWidget,
          ),
          initialRoute: routeName == '/reset-password' ? routeName : null,
          onGenerateRoute: (settings) {
            if (settings.name == '/reset-password') {
              return MaterialPageRoute(
                settings: settings,
                builder: (_) => ResetPasswordScreen(authService: _authService),
              );
            }
            return null;
          },
          onUnknownRoute: (_) => MaterialPageRoute(
            builder: (_) => WelcomeSplashScreen(
              key: const ValueKey('welcome_splash_screen_unknown_guard'),
              authService: _authService,
            ),
          ),
        ),
        );
      },
    );
  }

  @override
  void dispose() {
    if (!kIsWeb) {
      WidgetSyncService.instance.pendingDeepLinkNotifier.removeListener(
        _onGlobalPendingWidgetDeepLink,
      );
    }
    _authService.removeListener(_onAuthChanged);
    controller.dispose();
    super.dispose();
  }
}

class _DisabledFeatureScreen extends StatelessWidget {
  final String feature;

  const _DisabledFeatureScreen(this.feature);

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.visibility_off_outlined,
                  size: 32,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(height: 12),
                Text(
                  AppLocalizations.of(context)
                      .mainDisabledFeatureMessage(feature),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  AppLocalizations.of(context).mainDisabledFeatureUnavailable,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class MaintenanceScreen extends StatelessWidget {
  const MaintenanceScreen({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xfff7faf8),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const MyMoneyLogo(size: 56),
              const SizedBox(height: 20),
              Text(
                'MyMoney',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: const Color(0xff064635),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                AppLocalizations.of(context).mainMaintenanceBackSoon,
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: Colors.black54),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class MainScreen extends StatefulWidget {
  final ThemeController controller;
  final AuthService? authService;
  final CloudSyncService? cloudSyncService;
  const MainScreen({
    super.key,
    required this.controller,
    this.authService,
    this.cloudSyncService,
  });

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  AppRemoteConfig get _remoteConfig => AppRemoteConfig.instance;
  bool get _newsEnabled =>
      _newsPreferences.enabled && _remoteConfig.effectiveNewsEnabled;
  AuthService get _authService => widget.authService ?? AuthService.instance;
  CloudSyncService get _cloudSyncService =>
      widget.cloudSyncService ?? CloudSyncService.instance;
  final FinanceNewsPreferences _newsPreferences =
      FinanceNewsPreferences.instance;
  bool _lastNewsEnabled = false;
  bool _lastSmsAutodetectEnabled = true;
  String? _lastCheckedUpdateSignature;
  int selectedIndex = 0;
  double _sidebarWidth = 242;
  bool _sidebarCollapsed = false;
  static const double _minSidebarWidth = 210;
  static const double _maxSidebarWidth = 340;

  ThemePalette get palette => effectivePalette(
    widget.controller.paletteFor(selectedIndex),
    Theme.of(context).brightness,
  );

  final AccountRepository _accountRepository = AccountRepository();
  final TransactionRepository _transactionRepository = TransactionRepository();
  final TransferRepository _transferRepository = TransferRepository();
  final InvestmentRepository _investmentRepository = InvestmentRepository();
  final SavingsGoalRepository _savingsGoalRepository = SavingsGoalRepository();
  final AutopayRepository _autopayRepository = AutopayRepository();
  final BudgetRepository _budgetRepository = BudgetRepository();
  final CoinsRepository _coinsRepository = CoinsRepository();
  final LendingRepository _lendingRepository = LendingRepository();
  final SafekeepingRepository _safekeepingRepository = SafekeepingRepository();
  final BudgetAlertService _budgetAlertService = BudgetAlertService.instance;
  final AutopayAlertService _autopayAlertService = AutopayAlertService.instance;
  int _coinsBalance = 0;

  bool _showingBudgetAlert = false;
  bool _showingAutopayAlert = false;
  bool _showingDetectedTxPrompt = false;
  bool _widgetQuickAddPopupActive = false;
  Transaction? _pendingDeleteTx;
  List<String>? _pendingBulkDeleteIds;
  int _undoToastToken = 0;
  StreamSubscription<DetectedTransactionCandidate>? _txDetectorSub;
  WidgetDeepLink? _pendingPostUnlockDeepLink;
  BudgetRecord? _homeBudget;
  SavingsGoal? _savingsGoal;
  bool _budgetOverviewLoading = true;
  String? _analysisInitialSection;
  String _activeAnalysisSection = 'Overview';
  String? _txSearchSeed;
  String? _investmentSearchSeed;
  String? _investmentInitialSectionMode;
  String _activeInvestmentMode = 'Portfolio';
  int _investmentNavigationRequestId = 0;

  bool _isLoadingFinanceData = true;
  String? _loadError;
  int _financeDataLoadGeneration = 0;
  late int _cloudSyncDataRevision;

  double cashBalance = 0;
  double cardBalance = 0;
  double upiBalance = 0;
  double monthlyIncome = 0;
  double monthlyExpense = 0;
  double overallIncome = 0;
  double overallExpense = 0;
  double totalInvestedAmount = 0;

  final List<Transaction> transactions = [];
  final List<FinanceAccount> _accounts = [];
  final List<InvestmentHolding> _investmentHoldings = [];
  final List<AutopayMandate> _autopayMandates = [];
  final List<LendingEntry> _lendingEntries = [];
  final List<SafekeepingEntry> _safekeepingEntries = [];
  final List<HouseholdGroup> _householdGroups = [];
  final Map<String, FinanceAccount> _accountsByType = {};
  final Set<String> _seenTxIds = {};
  final Set<String> _seenInvKeys = {};
  bool _seenStateLoaded = false;

  static const String _prefSeenTxKey = 'mymoney_seen_tx_ids';
  static const String _prefSeenInvKey = 'mymoney_seen_inv_keys';

  double get totalBalance => cashBalance + cardBalance + upiBalance;
  double get totalLentReceivable => _lendingEntries
      .where((e) => !e.isSettled && e.direction == LendingDirection.lent)
      .fold<double>(0, (s, e) => s + e.remainingBalance());
  double get totalBorrowedPayable => _lendingEntries
      .where((e) => !e.isSettled && e.direction == LendingDirection.borrowed)
      .fold<double>(0, (s, e) => s + e.remainingBalance());
  double get totalSafekeepingGiven => _safekeepingEntries
      .where((e) => !e.isReturned && e.direction == SafekeepingDirection.given)
      .fold<double>(0, (s, e) => s + e.finalAmount);
  double get totalSafekeepingTaken => _safekeepingEntries
      .where((e) => !e.isReturned && e.direction == SafekeepingDirection.taken)
      .fold<double>(0, (s, e) => s + e.finalAmount);
  String get currency => '₹';

  static const int _groupSplittingTabIndex = 5;
  static const int _newsTabIndex = 6;
  static const _remoteFeatureKeys = [
    'finance_news_enabled',
    'market_watch_enabled',
    'suggestions_enabled',
    'ai_chatbot_enabled',
    'budget_planner_enabled',
    'refund_tracker_enabled',
    'autopay_reminders_enabled',
    'bank_import_enabled',
    'sms_autodetect_enabled',
    'emergency_payments_enabled',
    'calendar_view_enabled',
    'investments_enabled',
    'cloud_sync_enabled',
    'group_splitting_enabled',
    'hide_amounts_enabled',
    'transaction_templates_enabled',
    'custom_categories_enabled',
  ];
  Map<String, bool> _lastRemoteFeatureStates = {};

  int get _moreTabIndex => _newsEnabled ? _newsTabIndex + 1 : _newsTabIndex;

  List<({IconData icon, String label})> get _navigationItems {
    final l10n = AppLocalizations.of(context);
    return [
      (icon: Icons.home_rounded, label: l10n.navHome),
      (icon: Icons.receipt_long_rounded, label: l10n.navTransactions),
      (icon: Icons.analytics_rounded, label: l10n.navAnalysis),
      (icon: Icons.trending_up_rounded, label: l10n.navInvestment),
      (icon: Icons.lightbulb_outline_rounded, label: l10n.navSuggestions),
      (icon: Icons.groups_rounded, label: l10n.householdTitle),
      if (_newsEnabled) (icon: Icons.newspaper_rounded, label: l10n.navNews),
      (icon: Icons.grid_view_rounded, label: l10n.navMore),
    ];
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AppLockService.instance.addListener(_onAppLockChanged);
    unawaited(
      AppLockService.instance
          .load(
            accountId: _authService.currentAccount?.id,
            requireLockWhenConfigured: true,
          )
          .then((_) async {
            if (_remoteConfig.mandatoryAppLockEnabled) {
              AppLockService.instance.requireMandatoryLockSetupIfUnconfigured();
            } else {
              await AppLockService.instance.promptAppPasswordSetupIfUnconfigured(
                accountId: _authService.currentAccount?.id,
              );
            }
          }),
    );
    AmountVisibilityService.instance.addListener(_onAmountVisibilityChanged);
    unawaited(
      AmountVisibilityService.instance.load(
        accountId: _authService.currentAccount?.id,
      ),
    );
    unawaited(
      AppNotificationService.instance.load(
        accountId: _authService.currentAccount?.id,
      ),
    );
    unawaited(
      MemberLinkService.instance.load(
        accountId: _authService.currentAccount?.id,
      ),
    );
    _lastNewsEnabled = _newsEnabled;
    _lastSmsAutodetectEnabled = _remoteConfig.smsAutodetectEnabled;
    _lastRemoteFeatureStates = {
      for (final key in _remoteFeatureKeys) key: _featureEnabled(key),
    };
    _newsPreferences.addListener(_onNewsPreferenceChanged);
    _remoteConfig.addListener(_onNewsPreferenceChanged);
    unawaited(
      _newsPreferences.load(accountId: _authService.currentAccount?.id),
    );
    unawaited(
      TutorialPreferences.instance.load(
        accountId: _authService.currentAccount?.id,
      ),
    );
    unawaited(
      TransactionTemplateService.instance.load(
        accountId: _authService.currentAccount?.id,
      ),
    );
    _cloudSyncDataRevision = _cloudSyncService.dataRevision;
    _cloudSyncService.addListener(_onCloudSyncChanged);
    final activeAccount = _authService.currentAccount;
    if (activeAccount != null) {
      _cloudSyncService.attachActiveAccount(activeAccount);
      unawaited(
        _cloudSyncService.startRealtimeSubscription(account: activeAccount),
      );
      _cloudSyncService.scheduleAutoSync(
        account: activeAccount,
        delay: const Duration(milliseconds: 250),
      );
    }
    _budgetAlertService.onNotificationTap = () {
      if (mounted) _openBudget();
    };
    if (_remoteConfig.budgetPlannerEnabled) {
      unawaited(_budgetAlertService.initialize());
    }
    _loadSeenBadges();
    _loadFinanceData();
    _loadSidebarWidth();
    if (!kIsWeb && _remoteConfig.smsAutodetectEnabled) {
      unawaited(_initTxDetector());
    }
    if (!kIsWeb) {
      unawaited(
        WidgetSyncService.instance.initialize(
          onDeepLink: _handleWidgetDeepLink,
        ),
      );
    }
    unawaited(
      WindowsTrayService.instance.initialize(
        onDeepLink: _handleWidgetDeepLink,
        onQuit: _confirmExit,
      ),
    );
    unawaited(
      MacOsMenuBarService.instance.initialize(
        onDeepLink: _handleWidgetDeepLink,
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        if (!kIsWeb) {
          final pending = WidgetSyncService.instance.consumePendingDeepLink();
          if (pending != null) {
            _handleWidgetDeepLink(pending);
          }
          unawaited(PermissionOnboardingFlow.runIfNeeded(context));
        }
        unawaited(_checkForAppUpdate());
      }
    });
  }

  Future<void> _checkForAppUpdate() async {
    const runningVersion = AppUpdateService.defaultCurrentVersion;
    final signature =
        '${_remoteConfig.isLoaded}|${_remoteConfig.remoteConfigVersion}|'
        '${_remoteConfig.pushMode}|${_remoteConfig.forceUpdateEnabled}|'
        '${_remoteConfig.latestAppVersion}|${_remoteConfig.minSupportedVersion}';
    if (_lastCheckedUpdateSignature == signature) return;
    _lastCheckedUpdateSignature = signature;

    if (_remoteConfig.requiresForcedUpdate(runningVersion)) {
      if (!mounted) return;
      await showForceAppUpdateDialog(
        context: context,
        message: _remoteConfig.effectiveUpdateMessage,
        downloadUrl: _remoteConfig.forceUpdateDownloadUrl,
        latestVersion: _remoteConfig.latestAppVersion,
        service: AppUpdateService.instance,
      );
      return;
    }

    if (_remoteConfig.requiresOptionalUpdate(runningVersion)) {
      final tagName = 'v${AppUpdateService.normalizeVersion(_remoteConfig.latestAppVersion)}';
      if (await AppUpdateService.instance.isSuppressed(tagName)) {
        return;
      }
      if (!mounted) return;
      final optionalUpdate = AppUpdateInfo(
        currentVersion: AppUpdateService.normalizeVersion(runningVersion),
        latestVersion: AppUpdateService.normalizeVersion(
          _remoteConfig.latestAppVersion,
        ),
        tagName: tagName,
        releaseName: 'MyMoney $tagName',
        releaseNotes: _remoteConfig.effectiveUpdateMessage,
        releaseUrl: _remoteConfig.forceUpdateDownloadUrl,
      );
      await showAppUpdateDialog(
        context: context,
        update: optionalUpdate,
        service: AppUpdateService.instance,
      );
      return;
    }

    final update = await AppUpdateService.instance.checkForUpdate();
    if (!mounted || update == null) return;
    await showAppUpdateDialog(
      context: context,
      update: update,
      service: AppUpdateService.instance,
    );
  }

  void _onNewsPreferenceChanged() {
    if (!mounted) return;
    final newsEnabled = _newsEnabled;
    final smsAutodetectEnabled = _remoteConfig.smsAutodetectEnabled;
    final wasSmsAutodetectEnabled = _lastSmsAutodetectEnabled;
    final featureStates = {
      for (final key in _remoteFeatureKeys) key: _featureEnabled(key),
    };
    final changedFeatures = featureStates.keys
        .where((key) => _lastRemoteFeatureStates[key] != featureStates[key])
        .toSet();
    setState(() {
      if (_lastNewsEnabled != newsEnabled) {
        if (newsEnabled && selectedIndex == _newsTabIndex) {
          selectedIndex = _newsTabIndex + 1;
        } else if (!newsEnabled && selectedIndex >= _newsTabIndex) {
          selectedIndex = _newsTabIndex;
        }
      }
      _lastNewsEnabled = newsEnabled;
      _lastSmsAutodetectEnabled = smsAutodetectEnabled;
      _lastRemoteFeatureStates = featureStates;
    });
    if (!kIsWeb && smsAutodetectEnabled != wasSmsAutodetectEnabled) {
      if (smsAutodetectEnabled) {
        unawaited(_initTxDetector());
      } else {
        unawaited(_stopTxDetector());
      }
    }
    if (changedFeatures.contains('budget_planner_enabled') ||
        changedFeatures.contains('investments_enabled')) {
      unawaited(_loadFinanceData());
    }
    unawaited(_checkForAppUpdate());
  }

  void _onCloudSyncChanged() {
    final revision = _cloudSyncService.dataRevision;
    if (revision == _cloudSyncDataRevision) return;
    _cloudSyncDataRevision = revision;
    unawaited(_loadFinanceData());
  }

  void _onAmountVisibilityChanged() {
    if (mounted) setState(() {});
    if (!kIsWeb) {
      unawaited(
        WidgetSyncService.instance.syncPrivacyState(
          AmountVisibilityService.instance.isHidden,
        ),
      );
    }
  }

  String _holdingBadgeKey(InvestmentHolding h) =>
      '${h.assetType}|${h.symbol ?? ''}|${h.assetName}';

  Future<void> _loadSeenBadges() async {
    final prefs = await SharedPreferences.getInstance();
    final txKey = AccountStorageService.instance.scopedPrefKey(_prefSeenTxKey);
    final invKey = AccountStorageService.instance.scopedPrefKey(
      _prefSeenInvKey,
    );
    final txIds = prefs.getStringList(txKey) ?? const <String>[];
    final invKeys = prefs.getStringList(invKey) ?? const <String>[];
    if (!mounted) return;
    setState(() {
      _seenTxIds
        ..clear()
        ..addAll(txIds);
      _seenInvKeys
        ..clear()
        ..addAll(invKeys);
      _seenStateLoaded = true;
    });
  }

  Future<void> _persistSeenTxIds() async {
    final prefs = await SharedPreferences.getInstance();
    final txKey = AccountStorageService.instance.scopedPrefKey(_prefSeenTxKey);
    await prefs.setStringList(txKey, _seenTxIds.toList());
  }

  Future<void> _persistSeenInvKeys() async {
    final prefs = await SharedPreferences.getInstance();
    final invKey = AccountStorageService.instance.scopedPrefKey(
      _prefSeenInvKey,
    );
    await prefs.setStringList(invKey, _seenInvKeys.toList());
  }

  void _markTransactionsSeen() {
    var changed = false;
    for (final tx in transactions) {
      if (_seenTxIds.add(tx.id)) changed = true;
    }
    if (changed) unawaited(_persistSeenTxIds());
  }

  void _markInvestmentsSeen() {
    var changed = false;
    for (final h in _investmentHoldings) {
      if (_seenInvKeys.add(_holdingBadgeKey(h))) changed = true;
    }
    if (changed) unawaited(_persistSeenInvKeys());
  }

  void _selectTab(int index) {
    ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
    setState(() {
      selectedIndex = index;
      if (index == 1) _markTransactionsSeen();
      if (index == 3) _markInvestmentsSeen();
    });
  }

  bool get _isViewingLauncher =>
      widget.controller.launcherViewEnabled && selectedIndex == 0;

  void _toggleLauncherView() {
    ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
    if (_isViewingLauncher) {
      widget.controller.setLauncherViewEnabled(false);
      return;
    }
    widget.controller.setLauncherViewEnabled(true);
    if (selectedIndex != 0) _selectTab(0);
  }

  void _openLiveMarketsFromHome() {
    if (!_requireFeature('investments_enabled')) return;
    setState(() {
      _investmentInitialSectionMode = _remoteConfig.marketWatchEnabled
          ? 'Market Watch'
          : 'Portfolio';
      _investmentSearchSeed = null;
      _investmentNavigationRequestId++;
      selectedIndex = 3;
      _markInvestmentsSeen();
    });
  }

  void _onAppLockChanged() {
    if (!mounted) return;
    final unlocked = !AppLockService.instance.isLocked;
    setState(() {});
    if (unlocked && _pendingPostUnlockDeepLink != null) {
      final pending = _pendingPostUnlockDeepLink!;
      _pendingPostUnlockDeepLink = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _handleWidgetDeepLink(pending);
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      final active = _authService.currentAccount;
      if (active != null) {
        unawaited(
          _cloudSyncService.flushPendingSync(
            account: active,
            timeout: const Duration(seconds: 4),
          ),
        );
      }
      AppLockService.instance.lockNow();
    } else if (state == AppLifecycleState.resumed) {
      if (!kIsWeb) {
        unawaited(WidgetSyncService.instance.pullPrivacyFromWidgetIfChanged());
      }
      final active = _authService.currentAccount;
      if (active != null) {
        _cloudSyncService.attachActiveAccount(active);
        unawaited(_cloudSyncService.startRealtimeSubscription(account: active));
        _cloudSyncService.scheduleAutoSync(
          account: active,
          delay: const Duration(milliseconds: 150),
        );
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    AppLockService.instance.removeListener(_onAppLockChanged);
    AmountVisibilityService.instance.removeListener(_onAmountVisibilityChanged);
    if (_pendingDeleteTx != null) {
      unawaited(_commitPendingDelete(_pendingDeleteTx!, reload: false));
    }
    if (_pendingBulkDeleteIds != null && _pendingBulkDeleteIds!.isNotEmpty) {
      unawaited(
        _commitPendingBulkDelete(_pendingBulkDeleteIds!, reload: false),
      );
    }
    _txDetectorSub?.cancel();
    _newsPreferences.removeListener(_onNewsPreferenceChanged);
    _remoteConfig.removeListener(_onNewsPreferenceChanged);
    _cloudSyncService.cancelPendingTimers();
    _cloudSyncService.removeListener(_onCloudSyncChanged);
    if (!kIsWeb) {
      unawaited(WidgetSyncService.instance.disposeListeners());
    }
    WindowsTrayService.instance.dispose();
    MacOsMenuBarService.instance.dispose();
    super.dispose();
  }

  Future<void> _initTxDetector() async {
    // Never initialize SMS/overlay detection or prompts on Web builds.
    if (kIsWeb || !_remoteConfig.smsAutodetectEnabled) return;
    final detector = AndroidTxDetectorService.instance;
    await detector.startListening();
    if (_txDetectorSub != null) return;
    _txDetectorSub = detector.onCandidateDetected.listen((candidate) {
      if (mounted) {
        _promptDetectedTransactions([candidate]);
      }
    });
    try {
      final pending = await detector.pollPendingNativeDetections();
      if (mounted && pending.isNotEmpty) {
        _promptDetectedTransactions(pending);
      }
    } catch (_) {
      // Ignore if DB closed during navigation/test teardown.
    }
  }

  Future<void> _stopTxDetector() async {
    await _txDetectorSub?.cancel();
    _txDetectorSub = null;
    await AndroidTxDetectorService.instance.stopListening();
  }

  bool _featureEnabled(String key) => switch (key) {
    'finance_news_enabled' => _remoteConfig.effectiveNewsEnabled,
    'news_feed_enabled' => _remoteConfig.effectiveNewsEnabled,
    'market_watch_enabled' => _remoteConfig.marketWatchEnabled,
    'suggestions_enabled' => _remoteConfig.suggestionsEnabled,
    'ai_chatbot_enabled' => _remoteConfig.aiChatbotEnabled,
    'budget_planner_enabled' => _remoteConfig.budgetPlannerEnabled,
    'refund_tracker_enabled' => _remoteConfig.refundTrackerEnabled,
    'autopay_reminders_enabled' => _remoteConfig.autopayRemindersEnabled,
    'bank_import_enabled' => _remoteConfig.bankImportEnabled,
    'sms_autodetect_enabled' => _remoteConfig.smsAutodetectEnabled,
    'emergency_payments_enabled' => _remoteConfig.emergencyPaymentsEnabled,
    'calendar_view_enabled' => _remoteConfig.calendarViewEnabled,
    'investments_enabled' => _remoteConfig.investmentsEnabled,
    'cloud_sync_enabled' => _remoteConfig.cloudSyncEnabled,
    'smart_calculator_enabled' => _remoteConfig.smartCalculatorEnabled,
    'duplicate_charge_tracker_enabled' =>
      _remoteConfig.duplicateChargeTrackerEnabled,
    'bill_scan_and_attach_enabled' => _remoteConfig.billScanAndAttachEnabled,
    'mymoney_coins_enabled' => _remoteConfig.mymoneyCoinsEnabled,
    'passkey_login_enabled' => _remoteConfig.passkeyLoginEnabled,
    'help_support_enabled' => _remoteConfig.helpSupportEnabled,
    _ => true,
  };

  bool _requireFeature(String key) {
    if (_featureEnabled(key)) return true;
    final l10n = AppLocalizations.of(context);
    final feature = switch (key) {
      'investments_enabled' => l10n.navInvestment,
      'emergency_payments_enabled' => l10n.emergencyPaymentsTitle,
      'budget_planner_enabled' => l10n.budgetPlannerTitle,
      'refund_tracker_enabled' => l10n.refundTrackerTitle,
      'autopay_reminders_enabled' => l10n.autopayTitle,
      'sms_autodetect_enabled' => l10n.smsAutoDetectTitle,
      'calendar_view_enabled' => l10n.calendarViewTitle,
      'bank_import_enabled' => l10n.mainFeatureBankImport,
      'ai_chatbot_enabled' => l10n.aiAssistantTitle,
      _ => l10n.mainGenericFeature,
    };
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.mainFeatureDisabledByAdmin(feature))),
    );
    return false;
  }

  Future<void> _promptDetectedTransactions(
    List<DetectedTransactionCandidate> candidates,
  ) async {
    // Never show native/overlay popups on Web builds.
    if (kIsWeb ||
        !mounted ||
        !_remoteConfig.smsAutodetectEnabled ||
        _showingDetectedTxPrompt ||
        candidates.isEmpty) {
      return;
    }
    _showingDetectedTxPrompt = true;
    try {
      for (final candidate in candidates) {
        if (!mounted) break;
        await handleDetectedTransactionPrompt(
          context: context,
          candidate: candidate,
          accounts: _accounts,
          cardColor: palette.card,
          onSaveTransaction: addTransaction,
          currency: currency,
        );
      }
    } finally {
      _showingDetectedTxPrompt = false;
    }
  }

  Future<void> _loadSidebarWidth() async {
    final prefs = await SharedPreferences.getInstance();
    final widthKey = AccountStorageService.instance.scopedPrefKey(
      'mymoney_sidebar_width',
    );
    final savedWidth = prefs.getDouble(widthKey);
    if (!mounted || savedWidth == null) return;
    setState(() {
      _sidebarWidth = savedWidth
          .clamp(_minSidebarWidth, _maxSidebarWidth)
          .toDouble();
    });
  }

  Future<void> _saveSidebarWidth() async {
    final prefs = await SharedPreferences.getInstance();
    final widthKey = AccountStorageService.instance.scopedPrefKey(
      'mymoney_sidebar_width',
    );
    await prefs.setDouble(widthKey, _sidebarWidth);
  }

  Future<void> _loadFinanceData() async {
    final loadGeneration = ++_financeDataLoadGeneration;
    try {
      final loadResults = await Future.wait<Object?>([
        _accountRepository.getAccounts(),
        _transactionRepository.getTransactions(),
        _transferRepository
            .getTransfers()
            .then<Object?>((items) => items)
            .catchError((Object error, StackTrace stackTrace) {
              debugPrint('MYMONEY TRANSFERS LOAD ERROR: $error');
              debugPrintStack(stackTrace: stackTrace);
              return <FinanceTransfer>[];
            }),
        _investmentRepository
            .getActivity()
            .then<Object?>((items) => items)
            .catchError((Object error, StackTrace stackTrace) {
              debugPrint('MYMONEY INVESTMENT ACTIVITY LOAD ERROR: $error');
              debugPrintStack(stackTrace: stackTrace);
              return <InvestmentTransaction>[];
            }),
        _investmentRepository
            .getHoldings()
            .then<Object?>((items) => items)
            .catchError((Object error, StackTrace stackTrace) {
              debugPrint('MYMONEY INVESTMENT HOLDINGS LOAD ERROR: $error');
              debugPrintStack(stackTrace: stackTrace);
              return <InvestmentHolding>[];
            }),
        _savingsGoalRepository
            .getPrimaryGoal()
            .then<Object?>((goal) => goal)
            .catchError((Object error, StackTrace stackTrace) {
              debugPrint('MYMONEY SAVINGS GOAL LOAD ERROR: $error');
              debugPrintStack(stackTrace: stackTrace);
              return null;
            }),
        _autopayRepository
            .getMandates()
            .then<Object?>((items) => items)
            .catchError((Object error, StackTrace stackTrace) {
              debugPrint('MYMONEY AUTOPAY LOAD ERROR: $error');
              debugPrintStack(stackTrace: stackTrace);
              return <AutopayMandate>[];
            }),
        _coinsRepository
            .getBalance()
            .then<Object?>((b) => b)
            .catchError((Object _) => 0),
        _lendingRepository
            .getEntries()
            .then<Object?>((items) => items)
            .catchError((Object _) => <LendingEntry>[]),
        _safekeepingRepository
            .getEntries()
            .then<Object?>((items) => items)
            .catchError((Object _) => <SafekeepingEntry>[]),
        HouseholdSyncService.instance
            .loadGroups()
            .then<Object?>((items) => items)
            .catchError((Object _) => <HouseholdGroup>[]),
      ]);

      var accounts = loadResults[0] as List<FinanceAccount>;
      final loadedTransactions = loadResults[1] as List<FinanceTransaction>;
      final loadedTransfers = loadResults[2] as List<FinanceTransfer>;
      final loadedInvestmentActivity =
          loadResults[3] as List<InvestmentTransaction>;
      final loadedInvestmentHoldings =
          loadResults[4] as List<InvestmentHolding>;
      final loadedSavingsGoal = loadResults[5] as SavingsGoal?;
      final loadedAutopayMandates = loadResults[6] as List<AutopayMandate>;
      final loadedCoinsBalance = (loadResults[7] as int?) ?? 0;
      final loadedLending = loadResults[8] as List<LendingEntry>;
      final loadedSafekeeping = loadResults[9] as List<SafekeepingEntry>;
      final loadedHouseholdGroups = loadResults[10] as List<HouseholdGroup>;
      final investedTotal = loadedInvestmentHoldings.fold<double>(
        0.0,
        (total, holding) => total + holding.investedAmount,
      );

      if (accounts.isEmpty) {
        final starterAccounts = [
          const FinanceAccount(
            id: 'default_cash',
            name: 'Cash',
            type: 'Cash',
            balance: 0,
          ),
          const FinanceAccount(
            id: 'default_card',
            name: 'Card',
            type: 'Card',
            balance: 0,
          ),
          const FinanceAccount(
            id: 'default_upi',
            name: 'UPI',
            type: 'UPI',
            balance: 0,
          ),
        ];
        for (final account in starterAccounts) {
          await _accountRepository.addAccount(account);
        }
        accounts = await _accountRepository.getAccounts();
      }

      final accountMap = <String, FinanceAccount>{};
      for (final account in accounts) {
        final normalizedType = account.type.toLowerCase();
        if (normalizedType.contains('cash')) {
          accountMap.putIfAbsent('Cash', () => account);
        } else if (normalizedType.contains('card')) {
          accountMap.putIfAbsent('Card', () => account);
        } else {
          accountMap.putIfAbsent('UPI', () => account);
        }
      }

      for (final entry in [
        ('Cash', 'default_cash'),
        ('Card', 'default_card'),
        ('UPI', 'default_upi'),
      ]) {
        if (!accountMap.containsKey(entry.$1)) {
          final account = FinanceAccount(
            id: entry.$2,
            name: entry.$1,
            type: entry.$1,
            balance: 0,
          );
          await _accountRepository.addAccount(account);
          accountMap[entry.$1] = account;
          accounts = [...accounts, account];
        }
      }

      var sumCash = 0.0;
      var sumCard = 0.0;
      var sumUpi = 0.0;
      for (final account in accounts) {
        final t = account.type.toLowerCase();
        if (t.contains('cash')) {
          sumCash += account.balance;
        } else if (t.contains('card')) {
          sumCard += account.balance;
        } else {
          sumUpi += account.balance;
        }
      }
      final accountById = {for (final a in accounts) a.id: a};

      final current = DateTime.now();
      final monthTransactions = loadedTransactions.where(
        (item) =>
            item.date.year == current.year && item.date.month == current.month,
      );

      var income = 0.0;
      var expense = 0.0;
      var allTimeIncome = 0.0;
      var allTimeExpense = 0.0;
      for (final item in loadedTransactions) {
        if (item.isIncome) {
          allTimeIncome += item.amount;
        } else {
          allTimeExpense += item.amount;
        }
      }
      for (final item in monthTransactions) {
        if (item.isIncome) {
          income += item.amount;
        } else {
          expense += item.amount;
        }
      }
      // Investment BUY counts once as an investment expense; SELL credits the
      // account balance without inflating income.
      for (final item in loadedInvestmentActivity) {
        if (item.isBuy) {
          allTimeExpense += item.totalAmount;
          if (item.date.year == current.year &&
              item.date.month == current.month) {
            expense += item.totalAmount;
          }
        }
      }

      if (!mounted || loadGeneration != _financeDataLoadGeneration) return;
      setState(() {
        _accounts
          ..clear()
          ..addAll(accounts);
        _investmentHoldings
          ..clear()
          ..addAll(loadedInvestmentHoldings);
        _autopayMandates
          ..clear()
          ..addAll(loadedAutopayMandates);
        _lendingEntries
          ..clear()
          ..addAll(loadedLending);
        _safekeepingEntries
          ..clear()
          ..addAll(loadedSafekeeping);
        _householdGroups
          ..clear()
          ..addAll(loadedHouseholdGroups);
        _savingsGoal = loadedSavingsGoal;
        _coinsBalance = loadedCoinsBalance;
        _accountsByType
          ..clear()
          ..addAll(accountMap);
        cashBalance = sumCash;
        cardBalance = sumCard;
        upiBalance = sumUpi;
        monthlyIncome = income;
        monthlyExpense = expense;
        overallIncome = allTimeIncome;
        overallExpense = allTimeExpense;
        totalInvestedAmount = investedTotal;
        transactions
          ..clear()
          ..addAll(
            [
              ...loadedTransactions.map(
                (item) => Transaction(
                  id: item.id,
                  accountId: item.accountId,
                  accountName: accountById[item.accountId]?.name,
                  title: item.title,
                  category: item.category,
                  method: item.paymentMethod,
                  amount: item.amount,
                  isIncome: item.isIncome,
                  date: item.date,
                  isEmergency: item.isEmergency,
                  emergencyReason: item.emergencyReason,
                  billAttachmentPath: item.billAttachmentPath,
                  billAttachmentName: item.billAttachmentName,
                  billFingerprint: item.billFingerprint,
                  isBillScanned: item.isBillScanned,
                  nickname: item.nickname,
                  transactionTime: item.transactionTime,
                  timezoneOffset: item.timezoneOffset,
                ),
              ),
              ...loadedInvestmentActivity.map(
                (item) => Transaction(
                  id: item.id,
                  accountId: item.accountId,
                  accountName: accountById[item.accountId]?.name,
                  title:
                      '${item.isBuy ? AppLocalizations.of(context).investmentBuyLabel : AppLocalizations.of(context).investmentSellLabel} • ${item.assetName}',
                  category: item.assetType,
                  method: item.paymentMethod,
                  amount: item.totalAmount,
                  isIncome: !item.isBuy,
                  date: item.date,
                  isInvestment: true,
                  showOnHome: item.showOnHome,
                ),
              ),
              ...loadedTransfers.map((trf) {
                final fromName =
                    accountById[trf.fromAccountId]?.name ??
                    AppLocalizations.of(context).accountTitle;
                final toName =
                    accountById[trf.toAccountId]?.name ??
                    AppLocalizations.of(context).accountTitle;
                final note = trf.description?.trim();
                return Transaction(
                  id: trf.id,
                  accountId: trf.fromAccountId,
                  accountName: '$fromName → $toName',
                  title: (note != null && note.isNotEmpty)
                      ? note
                      : AppLocalizations.of(context)
                            .mainTransferTitle(fromName, toName),
                  category: 'Transfer',
                  method: 'Transfer',
                  amount: trf.amount,
                  isIncome: false,
                  date: trf.date,
                  isTransfer: true,
                  fromAccountId: trf.fromAccountId,
                  toAccountId: trf.toAccountId,
                );
              }),
              ...loadedLending.expand((entry) {
                final isLent = entry.direction == LendingDirection.lent;
                final total = entry.totalPayable();
                return [
                  Transaction(
                    id: 'lending_${entry.id}',
                    accountId: null,
                    accountName: entry.counterparty,
                    title:
                        '${isLent ? AppLocalizations.of(context).lentShort : AppLocalizations.of(context).borrowedShort} • ${entry.counterparty}',
                    category: isLent ? 'Lent' : 'Borrowed / Loan',
                    method: AppLocalizations.of(context).lendingTitle,
                    amount: total,
                    isIncome: !isLent,
                    date: entry.startDate,
                    isLending: true,
                    counterparty: entry.counterparty,
                    principalAmount: entry.principalAmount,
                    interestRate: entry.interestType == LendingInterestType.none
                        ? 0
                        : entry.interestRate,
                    finalAmount: total,
                    entryStatus: entry.isSettled ? 'settled' : 'active',
                  ),
                  for (final rep in entry.repayments)
                    Transaction(
                      id: 'lending_rep_${rep.id}',
                      accountId: null,
                      accountName: entry.counterparty,
                      title:
                          '${AppLocalizations.of(context).repayLabel} • ${entry.counterparty}',
                      category: 'Repayment',
                      method: AppLocalizations.of(context).lendingTitle,
                      amount: rep.amount,
                      isIncome: isLent,
                      date: rep.repaymentDate,
                      isLending: true,
                      counterparty: entry.counterparty,
                      principalAmount: rep.amount,
                      interestRate: 0,
                      finalAmount: rep.amount,
                      entryStatus: 'repaid',
                    ),
                ];
              }),
              ...loadedSafekeeping.map((entry) {
                final isGiven = entry.direction == SafekeepingDirection.given;
                return Transaction(
                  id: 'safekeeping_${entry.id}',
                  accountId: null,
                  accountName: entry.counterparty,
                  title:
                      '${isGiven ? AppLocalizations.of(context).safeKeepingGiven : AppLocalizations.of(context).safeKeepingTaken} • ${entry.counterparty}',
                  category: AppLocalizations.of(context).safeKeepingTitle,
                  method: AppLocalizations.of(context).safeKeepingTitle,
                  amount: entry.finalAmount,
                  isIncome: !isGiven,
                  date: entry.date,
                  isSafekeeping: true,
                  counterparty: entry.counterparty,
                  principalAmount: entry.principalAmount,
                  interestRate: 0,
                  finalAmount: entry.finalAmount,
                  entryStatus: entry.isReturned ? 'returned' : 'open',
                );
              }),
            ]..sort((a, b) => b.date.compareTo(a.date)),
          );
        _isLoadingFinanceData = false;
        _loadError = null;
        if (selectedIndex == 1) _markTransactionsSeen();
        if (selectedIndex == 3) _markInvestmentsSeen();
      });
      await _loadBudgetOverview(loadGeneration: loadGeneration);
      await _checkAutopayAlerts();
      unawaited(CustomCategoryService.instance.load());
      unawaited(
        TransactionTemplateService.instance.load(
          accountId: _authService.activeAccountId,
        ),
      );
      if (!kIsWeb) unawaited(_syncWidgets());
    } catch (error, stackTrace) {
      debugPrint('MYMONEY DATABASE ERROR: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted || loadGeneration != _financeDataLoadGeneration) return;
      setState(() {
        _isLoadingFinanceData = false;
        _loadError = error.toString();
      });
    }
  }

  Future<void> _loadBudgetOverview({required int loadGeneration}) async {
    if (!_remoteConfig.budgetPlannerEnabled) {
      if (mounted && loadGeneration == _financeDataLoadGeneration) {
        setState(() {
          _homeBudget = null;
          _budgetOverviewLoading = false;
        });
      }
      return;
    }
    try {
      final budgets = await _budgetRepository.getBudgets();
      final today = DateTime.now();
      final active = budgets.where((budget) {
        final start = DateTime(
          budget.startDate.year,
          budget.startDate.month,
          budget.startDate.day,
        );
        final end = DateTime(
          budget.endDate.year,
          budget.endDate.month,
          budget.endDate.day,
        );
        final current = DateTime(today.year, today.month, today.day);
        return !current.isBefore(start) && !current.isAfter(end);
      }).toList();
      active.sort((a, b) {
        if (a.categoryName == null && b.categoryName != null) return -1;
        if (a.categoryName != null && b.categoryName == null) return 1;
        return a.startDate.compareTo(b.startDate);
      });
      final fallback = budgets.isEmpty ? null : budgets.first;
      if (!mounted || loadGeneration != _financeDataLoadGeneration) return;
      setState(() {
        _homeBudget = active.isNotEmpty ? active.first : fallback;
        _budgetOverviewLoading = false;
      });
      await _checkBudgetAlerts();
    } catch (error) {
      debugPrint('MYMONEY BUDGET OVERVIEW ERROR: $error');
      if (!mounted || loadGeneration != _financeDataLoadGeneration) return;
      setState(() {
        _homeBudget = null;
        _budgetOverviewLoading = false;
      });
    }
  }

  Future<void> _checkBudgetAlerts() async {
    if (!mounted ||
        !_remoteConfig.budgetPlannerEnabled ||
        _showingBudgetAlert) {
      return;
    }
    try {
      final alerts = await _budgetAlertService.checkAndNotify();
      if (!mounted || alerts.isEmpty) return;
      _showingBudgetAlert = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        try {
          for (final alert in alerts) {
            if (!mounted) break;
            await showDialog<void>(
              context: context,
              barrierDismissible: true,
              builder: (dialogContext) => AlertDialog(
                icon: Icon(
                  alert.isExceeded
                      ? Icons.error_outline_rounded
                      : Icons.warning_amber_rounded,
                  color: alert.isExceeded
                      ? Theme.of(dialogContext).colorScheme.error
                      : Colors.orange.shade700,
                  size: 34,
                ),
                title: Text(
                  alert.isExceeded
                      ? AppLocalizations.of(dialogContext)
                            .mainBudgetExceededTitle
                      : AppLocalizations.of(dialogContext)
                            .mainBudgetWarningTitle,
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      alert.budgetName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      AppLocalizations.of(dialogContext)
                          .mainAlertSpent('₹${alert.spent.toStringAsFixed(2)}'),
                    ),
                    Text(
                      AppLocalizations.of(dialogContext)
                          .mainAlertLimit('₹${alert.limit.toStringAsFixed(2)}'),
                    ),
                    Text(
                      AppLocalizations.of(dialogContext).mainAlertRemaining(
                        alert.remaining >= 0
                            ? '₹${alert.remaining.toStringAsFixed(2)}'
                            : '-₹${alert.remaining.abs().toStringAsFixed(2)}',
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      alert.isExceeded
                          ? AppLocalizations.of(dialogContext)
                                .mainBudgetExceededBody
                          : AppLocalizations.of(dialogContext)
                                .mainBudgetWarningBody,
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: Text(AppLocalizations.of(dialogContext).mainGotIt),
                  ),
                  FilledButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      _openBudget();
                    },
                    child: Text(
                      AppLocalizations.of(dialogContext).mainViewBudget,
                    ),
                  ),
                ],
              ),
            );
          }
        } finally {
          _showingBudgetAlert = false;
        }
      });
    } catch (error) {
      debugPrint('MYMONEY BUDGET ALERT ERROR: $error');
    }
  }

  Future<void> _checkAutopayAlerts() async {
    if (!mounted ||
        !_remoteConfig.autopayRemindersEnabled ||
        _showingAutopayAlert) {
      return;
    }
    try {
      final dueAlerts = await _autopayAlertService.checkDueAlerts();
      if (!mounted || dueAlerts.isEmpty) return;
      _showingAutopayAlert = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        try {
          if (!mounted) return;
          await showDialog<void>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              icon: Icon(
                Icons.notifications_active_rounded,
                color: Colors.amber.shade700,
                size: 32,
              ),
              title: Text(
                AppLocalizations.of(dialogContext).mainAutopayReminderTitle,
              ),
              content: SizedBox(
                width: 380,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocalizations.of(dialogContext)
                          .mainAutopayReminderIntro,
                      style: TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 10),
                    ...dueAlerts.map((alert) {
                      final m = alert.mandate;
                      final acctName =
                          alert.linkedAccount?.name ??
                          _localizedPaymentMethod(
                            AppLocalizations.of(dialogContext),
                            m.paymentMethod,
                          );
                      final when = alert.daysRemaining == 0
                          ? AppLocalizations.of(dialogContext).autopayToday
                          : alert.daysRemaining == 1
                          ? AppLocalizations.of(dialogContext).autopayTomorrow
                          : AppLocalizations.of(dialogContext)
                                .autopayInDays(alert.daysRemaining);
                      final l10n = AppLocalizations.of(dialogContext);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          '• ${l10n.mainAutopayDueItem(m.name, '$currency${m.amount.toStringAsFixed(0)}', when, acctName)}'
                          '${alert.isLowBalance ? ' ${l10n.mainAutopayLowBalance('$currency${alert.linkedAccount!.balance.toStringAsFixed(0)}')}' : ''}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: alert.isLowBalance
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: alert.isLowBalance
                                ? Theme.of(dialogContext).colorScheme.error
                                : null,
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(
                    AppLocalizations.of(dialogContext).suggestionsDismiss,
                  ),
                ),
                FilledButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    _openAutopay();
                  },
                  child: Text(
                    AppLocalizations.of(dialogContext).mainViewAutopay,
                  ),
                ),
              ],
            ),
          );
        } finally {
          _showingAutopayAlert = false;
        }
      });
    } catch (error) {
      debugPrint('MYMONEY AUTOPAY ALERT ERROR: $error');
    }
  }

  String _accountTypeForMethod(String method) {
    if (method == 'Cash') return 'Cash';
    if (method == 'Debit Card' || method == 'Credit Card') return 'Card';
    return 'UPI';
  }

  String _localizedPaymentMethod(AppLocalizations l10n, String method) =>
      switch (method) {
        'Cash' => l10n.cashLabel,
        'Debit Card' || 'Credit Card' => l10n.cardLabel,
        'UPI' || 'Google Pay' || 'PhonePe' || 'Paytm' => l10n.upiLabel,
        _ => method,
      };

  FinanceAccount? _resolveAccount({String? accountId, required String method}) {
    if (accountId != null) {
      for (final a in _accounts) {
        if (a.id == accountId) return a;
      }
    }
    final fallbackType = _accountTypeForMethod(method);
    return _accountsByType[fallbackType];
  }

  Future<void> _triggerSavedTemplate(TransactionTemplate tpl) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await addTransaction(
        title: tpl.title,
        category: tpl.category,
        method: tpl.method,
        amount: tpl.amount,
        isIncome: tpl.isIncome,
        accountId: tpl.accountId,
        date: DateTime.now(),
      );
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Logged "${tpl.title}" now!')),
      );
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Could not log "${tpl.title}": $error'),
        ),
      );
    }
  }

  Future<void> addTransaction({
    required String title,
    required String category,
    required String method,
    required double amount,
    required bool isIncome,
    String? accountId,
    bool isEmergency = false,
    String? emergencyReason,
    DateTime? date,
    String? billAttachmentPath,
    String? billAttachmentName,
    String? billFingerprint,
    String? billContentHash,
    String? billGstin,
    String? billInvoiceNumber,
    bool isBillScanned = false,
  }) async {
    if (isEmergency && !_remoteConfig.emergencyPaymentsEnabled) {
      throw StateError(
        AppLocalizations.of(context).mainFeatureDisabledByAdmin(
          AppLocalizations.of(context).emergencyPaymentsTitle,
        ),
      );
    }
    if (isEmergency &&
        (emergencyReason == null || emergencyReason.trim().isEmpty)) {
      throw ArgumentError(
        AppLocalizations.of(context).mainEmergencyReasonRequired,
      );
    }
    final account = _resolveAccount(accountId: accountId, method: method);
    if (account == null) {
      throw StateError(
        AppLocalizations.of(context).mainAccountMethodNotFound(
          _localizedPaymentMethod(AppLocalizations.of(context), method),
        ),
      );
    }

    final signedAmount = isIncome ? amount : -amount;
    final updatedBalance = account.balance + signedAmount;
    final txDate = date ?? DateTime.now();
    final txId = DateTime.now().microsecondsSinceEpoch.toString();

    final tzOffset = txDate.timeZoneOffset;
    final tzSign = tzOffset.isNegative ? '-' : '+';
    final tzAbsMins = tzOffset.inMinutes.abs();
    final tzFormatted =
        '$tzSign${(tzAbsMins ~/ 60).toString().padLeft(2, '0')}:${(tzAbsMins % 60).toString().padLeft(2, '0')}';
    final timeFormatted =
        '${txDate.hour.toString().padLeft(2, '0')}:${txDate.minute.toString().padLeft(2, '0')}';

    final financeTransaction = FinanceTransaction(
      id: txId,
      accountId: account.id,
      title: title,
      category: category,
      paymentMethod: method,
      amount: amount,
      isIncome: isIncome,
      date: txDate,
      isEmergency: isEmergency,
      emergencyReason: isEmergency ? emergencyReason!.trim() : null,
      billAttachmentPath: billAttachmentPath,
      billAttachmentName: billAttachmentName,
      billFingerprint: billFingerprint,
      billContentHash: billContentHash,
      billGstin: billGstin,
      billInvoiceNumber: billInvoiceNumber,
      isBillScanned: isBillScanned,
      transactionTime: timeFormatted,
      timezoneOffset: tzFormatted,
    );

    // Optimistic UI update (0ms perceived latency) — rolled back if SQLite fails.
    final prevCash = cashBalance;
    final prevCard = cardBalance;
    final prevUpi = upiBalance;
    final prevMonthInc = monthlyIncome;
    final prevMonthExp = monthlyExpense;
    final prevAllInc = overallIncome;
    final prevAllExp = overallExpense;
    final optimisticTx = Transaction(
      id: txId,
      accountId: account.id,
      accountName: account.name,
      title: title,
      category: category,
      method: method,
      amount: amount,
      isIncome: isIncome,
      date: txDate,
      isEmergency: isEmergency,
      emergencyReason: isEmergency ? emergencyReason!.trim() : null,
      billAttachmentPath: billAttachmentPath,
      billAttachmentName: billAttachmentName,
      billFingerprint: billFingerprint,
      isBillScanned: isBillScanned,
    );
    final now = DateTime.now();
    final sameMonth = txDate.year == now.year && txDate.month == now.month;
    if (mounted) {
      setState(() {
        transactions.insert(0, optimisticTx);
        final acctType = account.type.toLowerCase();
        if (acctType.contains('cash')) {
          cashBalance += signedAmount;
        } else if (acctType.contains('card')) {
          cardBalance += signedAmount;
        } else {
          upiBalance += signedAmount;
        }
        if (isIncome) {
          overallIncome += amount;
          if (sameMonth) monthlyIncome += amount;
        } else {
          overallExpense += amount;
          if (sameMonth) monthlyExpense += amount;
        }
      });
    }

    try {
      await _transactionRepository.addTransactionWithBalance(
        financeTransaction,
        updatedBalance,
      );
      await _loadFinanceData();
    } catch (_) {
      if (mounted) {
        setState(() {
          transactions.removeWhere((t) => t.id == txId);
          cashBalance = prevCash;
          cardBalance = prevCard;
          upiBalance = prevUpi;
          monthlyIncome = prevMonthInc;
          monthlyExpense = prevMonthExp;
          overallIncome = prevAllInc;
          overallExpense = prevAllExp;
        });
      }
      rethrow;
    }
  }

  Future<void> _openCoinsWallet() async {
    await showCoinsWalletSheet(
      context: context,
      palette: palette,
      coinsRepository: _coinsRepository,
    );
    if (mounted) {
      final latest = await _coinsRepository.getBalance();
      if (mounted) setState(() => _coinsBalance = latest);
    }
  }

  Future<BillScanResult?> _startBillScan() async {
    return handleBillScanFlow(
      context: context,
      accounts: _accounts,
      palette: palette,
      onSaveTransaction: addTransaction,
    );
  }

  void _openGstTools() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GstAwarenessScreen(
          onScanBill: _remoteConfig.billScanAndAttachEnabled
              ? _startBillScan
              : null,
          onScanBillResult: _remoteConfig.billScanAndAttachEnabled
              ? _startBillScan
              : null,
          onOpenCoinsWallet: _remoteConfig.mymoneyCoinsEnabled
              ? _openCoinsWallet
              : null,
        ),
      ),
    );
  }

  void _openAnalysisSection(String section) {
    setState(() {
      _analysisInitialSection = section;
      _activeAnalysisSection = section;
    });
    _selectTab(2);
  }

  void _openSafekeeping() {
    _openAnalysisSection('Safekeeping');
  }

  void _openLending() {
    _openAnalysisSection('Lending');
  }

  Future<void> _addTransfer({
    required String fromAccountId,
    required String toAccountId,
    required double amount,
    String? note,
  }) async {
    final transfer = FinanceTransfer(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      fromAccountId: fromAccountId,
      toAccountId: toAccountId,
      amount: amount,
      date: DateTime.now(),
      description: note,
    );
    await _transferRepository.addTransfer(transfer);
    await _loadFinanceData();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(context)
              .mainTransferSuccess('₹${amount.toStringAsFixed(0)}'),
        ),
      ),
    );
  }

  Future<void> _saveSavingsGoal({
    String? id,
    required String name,
    required double targetAmount,
    required double savedAmount,
    DateTime? targetDate,
  }) async {
    final goal = await _savingsGoalRepository.saveGoal(
      id: id,
      name: name,
      targetAmount: targetAmount,
      savedAmount: savedAmount,
      targetDate: targetDate,
    );
    if (mounted) setState(() => _savingsGoal = goal);
  }

  void showAddTransaction({
    String? category,
    String? method,
    String? title,
    double? amount,
    bool isIncome = false,
  }) {
    final liquidGlass = widget.controller.liquidGlass;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: liquidGlass ? Colors.transparent : palette.card,
      builder: (_) => LiquidGlassSurface(
        enabledOverride: liquidGlass,
        isModal: true,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        tintColor: palette.card,
        accentColor: palette.accent,
        child: AddTransactionSheet(
        accounts: _accounts,
        initialAmount: amount,
        onSave: addTransaction,
        onSaveWithBill:
            ({
              required String title,
              required String category,
              required String method,
              required double amount,
              required bool isIncome,
              String? accountId,
              String? billAttachmentPath,
              String? billAttachmentName,
            }) => addTransaction(
              title: title,
              category: category,
              method: method,
              amount: amount,
              isIncome: isIncome,
              accountId: accountId,
              billAttachmentPath: billAttachmentPath,
              billAttachmentName: billAttachmentName,
            ),
        onSaveWithDate:
            ({
              required String title,
              required String category,
              required String method,
              required double amount,
              required bool isIncome,
              String? accountId,
              DateTime? date,
              String? billAttachmentPath,
              String? billAttachmentName,
            }) => addTransaction(
              title: title,
              category: category,
              method: method,
              amount: amount,
              isIncome: isIncome,
              accountId: accountId,
              date: date,
              billAttachmentPath: billAttachmentPath,
              billAttachmentName: billAttachmentName,
            ),
        onScanBill: _startBillScan,
        onSaveTransfer: _addTransfer,
        initialMode: isIncome ? AddEntryMode.income : AddEntryMode.expense,
        initialTitle: title,
        initialCategory: category,
        initialMethod: method,
        onSaveEmergency:
            ({
              required String title,
              required String category,
              required String method,
              required double amount,
              required String reason,
              String? accountId,
            }) => addTransaction(
              title: title,
              category: category,
              method: method,
              amount: amount,
              isIncome: false,
              accountId: accountId,
              isEmergency: true,
              emergencyReason: reason,
            ),
      ),
      ),
    );
  }

  void showTransferSheet() {
    if (_accounts.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context).mainTransferAccountsRequired,
          ),
        ),
      );
      return;
    }
    final liquidGlass = widget.controller.liquidGlass;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: liquidGlass ? Colors.transparent : palette.card,
      builder: (_) => LiquidGlassSurface(
        enabledOverride: liquidGlass,
        isModal: true,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        tintColor: palette.card,
        accentColor: palette.accent,
        child: AccountTransferSheet(accounts: _accounts, onSave: _addTransfer),
      ),
    );
  }

  void showAddEmergencyTransaction() {
    if (!_requireFeature('emergency_payments_enabled')) {
      return;
    }
    final liquidGlass = widget.controller.liquidGlass;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: liquidGlass ? Colors.transparent : palette.card,
      builder: (_) => LiquidGlassSurface(
        enabledOverride: liquidGlass,
        isModal: true,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        tintColor: palette.card,
        accentColor: palette.accent,
        child: AddEmergencyTransactionSheet(
        accounts: _accounts,
        onSave:
            ({
              required String title,
              required String category,
              required String method,
              required double amount,
              required String reason,
              String? accountId,
            }) => addTransaction(
              title: title,
              category: category,
              method: method,
              amount: amount,
              isIncome: false,
              accountId: accountId,
              isEmergency: true,
              emergencyReason: reason,
            ),
      ),
      ),
    );
  }

  Future<void> _editEmergencyTransaction(Transaction transaction) async {
    if (!_requireFeature('emergency_payments_enabled')) {
      return;
    }
    try {
      final existing = await _transactionRepository.getTransactionById(
        transaction.id,
      );
      if (existing == null || !mounted) return;

      final liquidGlass = LiquidGlassScope.of(context);
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: liquidGlass ? Colors.transparent : palette.card,
        builder: (_) => LiquidGlassSurface(
          enabledOverride: liquidGlass,
          isModal: true,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          tintColor: palette.card,
          accentColor: palette.accent,
          child: AddEmergencyTransactionSheet(
            accounts: _accounts,
            initialTransaction: existing,
            onSave:
                ({
                  required String title,
                  required String category,
                  required String method,
                  required double amount,
                  required String reason,
                  String? accountId,
                }) async {
                  final account = _resolveAccount(
                    accountId: accountId,
                    method: method,
                  );
                if (account == null) {
                  throw StateError(
                    AppLocalizations.of(context).mainSelectedAccountNotFound,
                  );
                }

                final updated = FinanceTransaction(
                  id: existing.id,
                  accountId: account.id,
                  title: title,
                  category: category,
                  paymentMethod: method,
                  amount: amount,
                  isIncome: false,
                  date: existing.date,
                  description: existing.description,
                  isEmergency: true,
                  emergencyReason: reason,
                );

                await _transactionRepository.updateTransaction(updated);
                await _loadFinanceData();
              },
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)
                .mainEditEmergencyFailed(error.toString()),
          ),
        ),
      );
    }
  }

  Future<void> _commitPendingDelete(
    Transaction transaction, {
    bool reload = true,
  }) async {
    try {
      if (transaction.isTransfer) {
        await _transferRepository.deleteTransfer(transaction.id);
      } else if (transaction.isInvestment) {
        await _investmentRepository.deleteActivity(transaction.id);
      } else {
        await _transactionRepository.deleteTransaction(transaction.id);
      }
      if (reload && mounted) {
        await _loadFinanceData();
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)
                  .mainDeleteTransactionFailed(error.toString()),
            ),
          ),
        );
      }
    }
  }

  Future<void> _commitPendingBulkDelete(
    List<String> ids, {
    bool reload = true,
  }) async {
    if (ids.isEmpty) return;
    try {
      await _transactionRepository.deleteTransactions(ids);
      if (reload && mounted) {
        await _loadFinanceData();
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)
                  .mainMoveTransactionsFailed(error.toString()),
            ),
          ),
        );
      }
    }
  }

  Future<void> _deleteTransaction(Transaction transaction) async {
    final previousSingle = _pendingDeleteTx;
    final previousBulk = _pendingBulkDeleteIds;
    if (previousSingle != null && previousSingle.id != transaction.id) {
      await _commitPendingDelete(previousSingle, reload: false);
    }
    if (previousBulk != null && previousBulk.isNotEmpty) {
      await _commitPendingBulkDelete(previousBulk, reload: false);
    }
    if (!mounted) return;
    setState(() {
      _pendingBulkDeleteIds = null;
      _pendingDeleteTx = transaction;
      _undoToastToken++;
    });
  }

  void _undoPendingDelete() {
    final tx = _pendingDeleteTx;
    final bulk = _pendingBulkDeleteIds;
    if (tx == null && (bulk == null || bulk.isEmpty)) return;
    // Cancel the queued soft-delete so the transaction (and any bill-scan coins)
    // remains intact immediately.
    setState(() {
      _pendingDeleteTx = null;
      _pendingBulkDeleteIds = null;
    });
  }

  Future<void> _deleteSelectedTransactions(List<String> ids) async {
    final count = ids.length;
    if (count == 0) return;
    final previousSingle = _pendingDeleteTx;
    final previousBulk = _pendingBulkDeleteIds;
    if (previousSingle != null) {
      await _commitPendingDelete(previousSingle, reload: false);
    }
    if (previousBulk != null && previousBulk.isNotEmpty) {
      await _commitPendingBulkDelete(previousBulk, reload: false);
    }
    if (!mounted) return;
    setState(() {
      _pendingDeleteTx = null;
      _pendingBulkDeleteIds = List<String>.from(ids);
      _undoToastToken++;
    });
  }

  void showThemeSettings() {
    final liquidGlass = widget.controller.liquidGlass;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: liquidGlass
          ? Colors.transparent
          : Theme.of(context).colorScheme.surface,
      builder: (_) => ThemeSettingsSheet(
        controller: widget.controller,
        selectedTab: selectedIndex,
        tabNames: _navigationItems.map((e) => e.label).toList(),
      ),
    );
  }

  Future<void> _openBudget() async {
    if (!_requireFeature('budget_planner_enabled')) return;
    await Navigator.of(context).push(
      AnimatedScreenRoute(
        builder: (_) => BudgetScreen(onChanged: _loadFinanceData),
      ),
    );
    if (mounted) {
      await _loadFinanceData();
    }
  }

  Future<void> _openManageAccounts() async {
    final liquidGlass = LiquidGlassScope.of(context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: liquidGlass ? Colors.transparent : palette.card,
      builder: (_) => LiquidGlassSurface(
        enabledOverride: liquidGlass,
        isModal: true,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        tintColor: palette.card,
        accentColor: palette.accent,
        child: AccountsManagerSheet(onChanged: _loadFinanceData),
      ),
    );
    if (mounted) {
      await _loadFinanceData();
    }
  }

  Future<void> _recordRefundReceivedInLedger({
    required String source,
    required double amount,
    required String accountId,
    required DateTime date,
  }) async {
    if (!_requireFeature('refund_tracker_enabled')) return;
    FinanceAccount? target;
    for (final a in _accounts) {
      if (a.id == accountId) {
        target = a;
        break;
      }
    }
    final method = target == null
        ? 'UPI'
        : target.type == 'Card'
        ? 'Debit Card'
        : target.type;
    await addTransaction(
      title: 'Refund • $source',
      category: 'Refund',
      method: method,
      amount: amount,
      isIncome: true,
      accountId: accountId,
      date: date,
    );
  }

  Future<void> _openSmartCalculator() async {
    await Navigator.of(context).push(
      AnimatedScreenRoute(
        builder: (calcCtx) => SmartCalculatorScreen(
          palette: palette,
          currency: currency,
          onUseInTransaction: ({required double amount, String? title}) {
            Navigator.of(calcCtx).pop();
            showAddTransaction(amount: amount, title: title);
          },
        ),
      ),
    );
  }

  Future<void> _openRefunds() async {
    if (!_requireFeature('refund_tracker_enabled')) return;
    await Navigator.of(context).push(
      AnimatedScreenRoute(
        builder: (_) => RefundTrackerScreen(
          palette: palette,
          currency: currency,
          accounts: _accounts,
          onRecordReceivedInLedger: _recordRefundReceivedInLedger,
        ),
      ),
    );
    if (mounted) {
      await _loadFinanceData();
    }
  }

  Future<void> _openAutopay() async {
    if (!_requireFeature('autopay_reminders_enabled')) {
      return;
    }
    await Navigator.of(context).push(
      AnimatedScreenRoute(
        builder: (_) => AutopayScreen(
          palette: palette,
          currency: currency,
          accounts: _accounts,
          onRecordDebitInLedger:
              ({
                required String title,
                required double amount,
                required String accountId,
                required String method,
                required DateTime date,
              }) => addTransaction(
                title: title,
                category: 'Bills',
                method: method,
                amount: amount,
                isIncome: false,
                accountId: accountId,
                date: date,
              ),
        ),
      ),
    );
    if (mounted) {
      await _loadFinanceData();
    }
  }

  Future<WidgetSnapshot?> _syncWidgets({bool force = false}) {
    if (kIsWeb) return Future<WidgetSnapshot?>.value(null);
    final totalBalance = cashBalance + cardBalance + upiBalance;
    return WidgetSyncService.instance.sync(
      totalBalance: totalBalance,
      cashBalance: cashBalance,
      cardBalance: cardBalance,
      upiBalance: upiBalance,
      monthlyIncome: monthlyIncome,
      monthlyExpense: monthlyExpense,
      transactions: List<Transaction>.from(transactions),
      force: force,
    );
  }

  void _handleWidgetDeepLink(WidgetDeepLink link) {
    if (kIsWeb || !mounted) return;
    if (AppLockService.instance.isLocked) {
      _pendingPostUnlockDeepLink = link;
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      switch (link.target) {
        case WidgetDeepLinkTarget.addExpense:
        case WidgetDeepLinkTarget.addIncome:
          final isIncome = link.target == WidgetDeepLinkTarget.addIncome;
          setState(() => _widgetQuickAddPopupActive = true);
          unawaited(
            WidgetQuickLogDialog.show(
              context,
              initialIsIncome: isIncome,
              onSwitchToTransfer: showTransferSheet,
              onCommit: (entry) async {
                await addTransaction(
                  title: entry.title,
                  amount: entry.amount,
                  category: entry.category,
                  method: entry.method,
                  isIncome: entry.isIncome,
                  date: entry.createdAt,
                );
                unawaited(_syncWidgets(force: true));
              },
            ).whenComplete(() {
              if (mounted) setState(() => _widgetQuickAddPopupActive = false);
            }),
          );
        case WidgetDeepLinkTarget.addTransfer:
          showTransferSheet();
        case WidgetDeepLinkTarget.markets:
          _openLiveMarketsFromHome();
        case WidgetDeepLinkTarget.analytics:
          _selectTab(2);
        case WidgetDeepLinkTarget.calculator:
          if (_remoteConfig.smartCalculatorEnabled) {
            unawaited(_openSmartCalculator());
          }
      }
    });
  }

  List<LauncherItem> _buildLauncherItems(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return [
      // Core & Ledger
      LauncherItem(
        id: 'overview',
        categoryKey: 'core',
        title: l10n.navHome,
        subtitle: l10n.launcherItemOverviewSub,
        icon: Icons.home_rounded,
        keywords: const ['home', 'dashboard', 'balance', 'overview'],
        onTap: () {
          widget.controller.setLauncherViewEnabled(false);
          _selectTab(0);
        },
      ),
      LauncherItem(
        id: 'transactions',
        categoryKey: 'core',
        title: l10n.navTransactions,
        subtitle: l10n.launcherItemTransactionsSub,
        icon: Icons.receipt_long_rounded,
        keywords: const ['ledger', 'history', 'expense', 'income', 'tx'],
        onTap: () => _selectTab(1),
      ),
      LauncherItem(
        id: 'manage_accounts',
        categoryKey: 'core',
        title: l10n.cardsAccountsTitle,
        subtitle: l10n.cardsAccountsSubtitle,
        icon: Icons.account_balance_wallet_outlined,
        keywords: const ['cash', 'card', 'upi', 'wallet', 'account'],
        onTap: _openManageAccounts,
      ),
      if (_remoteConfig.calendarViewEnabled)
        LauncherItem(
          id: 'calendar',
          categoryKey: 'core',
          title: l10n.calendarViewTitle,
          subtitle: l10n.calendarViewSubtitle,
          icon: Icons.calendar_month_rounded,
          keywords: const ['date', 'daily', 'schedule', 'calendar'],
          onTap: _openCalendar,
        ),
      if (_remoteConfig.emergencyPaymentsEnabled)
        LauncherItem(
          id: 'emergency',
          categoryKey: 'core',
          title: l10n.emergencyPaymentsTitle,
          subtitle: l10n.emergencyPaymentsSubtitle,
          icon: Icons.emergency_outlined,
          tint: const Color(0xFFB91C1C),
          keywords: const ['urgent', 'emergency', 'medical'],
          onTap: _openEmergency,
        ),
      // Planning & Analysis
      LauncherItem(
        id: 'analysis',
        categoryKey: 'planning',
        title: l10n.navAnalysis,
        subtitle: l10n.launcherItemAnalysisSub,
        icon: Icons.analytics_rounded,
        keywords: const ['chart', 'report', 'spending', 'category', 'analytics'],
        onTap: () => _selectTab(2),
      ),
      if (_remoteConfig.suggestionsEnabled)
        LauncherItem(
          id: 'suggestions',
          categoryKey: 'planning',
          title: l10n.navSuggestions,
          subtitle: l10n.launcherItemAnalysisSub,
          icon: Icons.lightbulb_outline_rounded,
          keywords: const ['tips', 'suggestions', 'advice', 'insights', 'smart'],
          onTap: () => _selectTab(4),
        ),
      if (_remoteConfig.budgetPlannerEnabled)
        LauncherItem(
          id: 'budget',
          categoryKey: 'planning',
          title: l10n.budgetPlannerTitle,
          subtitle: l10n.budgetPlannerSubtitle,
          icon: Icons.pie_chart_outline_rounded,
          keywords: const ['limit', 'budget', 'safe to spend'],
          onTap: _openBudget,
        ),
      LauncherItem(
        id: 'smart_rules',
        categoryKey: 'planning',
        title: l10n.smartRulesTitle,
        subtitle: l10n.smartRulesSubtitle,
        icon: Icons.auto_fix_high_rounded,
        keywords: const ['rules', 'auto category', 'automation'],
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => SmartRulesScreen(
              accentColor: palette.accent,
              onTransactionsUpdated: _loadFinanceData,
            ),
          ),
        ),
      ),
      LauncherItem(
        id: 'lending',
        categoryKey: 'planning',
        title: l10n.lendingTitle,
        subtitle: l10n.lendingSubtitle,
        icon: Icons.handshake_outlined,
        keywords: const ['loan', 'lend', 'borrow', 'debt', 'udhar'],
        onTap: _openLending,
      ),
      LauncherItem(
        id: 'safekeeping',
        categoryKey: 'planning',
        title: l10n.safeKeepingTitle,
        subtitle: l10n.safeKeepingSubtitle,
        icon: Icons.lock_clock_outlined,
        keywords: const ['custody', 'deposit', 'safekeeping'],
        onTap: _openSafekeeping,
      ),
      LauncherItem(
        id: 'household',
        categoryKey: 'planning',
        title: l10n.householdTitle,
        subtitle: l10n.householdSubtitle,
        icon: Icons.groups_outlined,
        keywords: const ['family', 'split', 'household', 'shared'],
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => HouseholdScreen(
              accentColor: palette.accent,
              onChanged: _loadFinanceData,
            ),
          ),
        ),
      ),
      // Investments & Market
      LauncherItem(
        id: 'investments',
        categoryKey: 'investments',
        title: l10n.navInvestment,
        subtitle: l10n.launcherItemInvestmentsSub,
        icon: Icons.trending_up_rounded,
        keywords: const ['stocks', 'mutual fund', 'mf', 'gold', 'sip', 'portfolio'],
        onTap: () => _selectTab(3),
      ),
      if (_remoteConfig.marketWatchEnabled)
        LauncherItem(
          id: 'live_markets',
          categoryKey: 'investments',
          title: l10n.liveMarketsTitle,
          subtitle: l10n.liveMarketsSubtitle,
          icon: Icons.show_chart_rounded,
          keywords: const ['gold', 'silver', 'copper', 'nifty', 'price', 'market'],
          onTap: _openLiveMarketsFromHome,
        ),
      if (_remoteConfig.effectiveNewsEnabled)
        LauncherItem(
          id: 'news',
          categoryKey: 'investments',
          title: l10n.financeNewsTitle,
          subtitle: l10n.financeNewsSubtitle,
          icon: Icons.newspaper_rounded,
          keywords: const ['news', 'market news', 'headlines'],
          onTap: () {
            if (_newsPreferences.enabled) {
              _selectTab(_newsTabIndex);
            } else {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const FinanceNewsScreen(),
                ),
              );
            }
          },
        ),
      // Import & Export
      if (_remoteConfig.bankImportEnabled)
        LauncherItem(
          id: 'import_statement',
          categoryKey: 'io',
          title: l10n.importExportTitle,
          subtitle: l10n.importExportSubtitle,
          icon: Icons.upload_file_rounded,
          keywords: const ['pdf', 'csv', 'cas', 'bank', 'statement', 'import'],
          onTap: _openStatementImport,
        ),
      if (_remoteConfig.billScanAndAttachEnabled)
        LauncherItem(
          id: 'scan_bill',
          categoryKey: 'io',
          title: l10n.billScanTitle,
          subtitle: l10n.billScanSubtitle,
          icon: Icons.document_scanner_outlined,
          keywords: const ['ocr', 'receipt', 'scan', 'bill', 'camera'],
          onTap: _startBillScan,
        ),
      LauncherItem(
        id: 'export_data',
        categoryKey: 'io',
        title: l10n.exportDataTitle,
        subtitle: l10n.exportDataSubtitle,
        icon: Icons.download_rounded,
        keywords: const ['backup', 'excel', 'csv', 'pdf', 'export'],
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ExportDataScreen(accentColor: palette.accent),
          ),
        ),
      ),
      // Utilities & Sync
      if (_remoteConfig.smartCalculatorEnabled)
        LauncherItem(
          id: 'calculator',
          categoryKey: 'utilities',
          title: l10n.smartCalculatorTitle,
          subtitle: l10n.smartCalculatorSubtitle,
          icon: Icons.calculate_outlined,
          keywords: const ['emi', 'sip', 'gst', 'fd', 'calc', 'calculator'],
          onTap: _openSmartCalculator,
        ),
      if (_remoteConfig.autopayRemindersEnabled)
        LauncherItem(
          id: 'autopay',
          categoryKey: 'utilities',
          title: l10n.autopayTitle,
          subtitle: l10n.autopaySubtitle,
          icon: Icons.autorenew_rounded,
          keywords: const ['subscription', 'bill', 'mandate', 'autopay'],
          onTap: _openAutopay,
        ),
      if (_remoteConfig.refundTrackerEnabled)
        LauncherItem(
          id: 'refunds',
          categoryKey: 'utilities',
          title: l10n.refundsTitle,
          subtitle: l10n.refundsSubtitle,
          icon: Icons.currency_exchange_rounded,
          keywords: const ['rbi', 'refund', 'tat', 'compensation', 'failed upi'],
          onTap: _openRefunds,
        ),
      if (!kIsWeb && _remoteConfig.smsAutodetectEnabled)
        LauncherItem(
          id: 'autodetect',
          categoryKey: 'utilities',
          title: l10n.smsAutoDetectTitle,
          subtitle: l10n.smsAutoDetectSubtitle,
          icon: Icons.sms_outlined,
          keywords: const ['sms', 'notification', 'auto detect'],
          onTap: _openAutoDetect,
        ),
      if (!kIsWeb)
        LauncherItem(
          id: 'widgets',
          categoryKey: 'utilities',
          title: l10n.widgetsQuickAccessTitle,
          subtitle: l10n.widgetsQuickAccessSubtitle,
          icon: Icons.widgets_outlined,
          keywords: const ['widget', 'home screen', 'quick add', 'popup'],
          onTap: _openWidgetSettings,
        ),
      LauncherItem(
        id: 'card_offers',
        categoryKey: 'utilities',
        title: l10n.searchCardOffersTitle,
        subtitle: l10n.searchCardOffersSubtitle,
        icon: Icons.card_giftcard_rounded,
        keywords: const [
          'card',
          'offers',
          'rewards',
          'cashback',
          'lounge',
          'visa',
          'mastercard',
          'rupay',
          'amex',
          'diners',
        ],
        onTap: _openCardOffers,
      ),
      LauncherItem(
        id: 'student_offers',
        categoryKey: 'utilities',
        title: l10n.searchStudentOffersTitle,
        subtitle: l10n.searchStudentOffersSubtitle,
        icon: Icons.school_rounded,
        keywords: const ['student', 'discount', 'free', 'education', 'offers'],
        onTap: _openStudentOffers,
      ),
      LauncherItem(
        id: 'gst',
        categoryKey: 'utilities',
        title: l10n.gstToolsTitle,
        subtitle: l10n.gstToolsSubtitle,
        icon: Icons.receipt_outlined,
        keywords: const ['tax', 'gst', 'slab'],
        onTap: _openGstTools,
      ),
      if (_remoteConfig.mymoneyCoinsEnabled)
        LauncherItem(
          id: 'coins',
          categoryKey: 'utilities',
          title: l10n.coinsWalletTitle,
          subtitle: l10n.coinsWalletSubtitle,
          icon: Icons.monetization_on_outlined,
          keywords: const ['rewards', 'coins', 'wallet'],
          onTap: _openCoinsWallet,
        ),
      LauncherItem(
        id: 'trash',
        categoryKey: 'utilities',
        title: l10n.trashRecoveryTitle,
        subtitle: l10n.trashRecoverySubtitle,
        icon: Icons.delete_outline_rounded,
        keywords: const ['deleted', 'restore', 'bin', 'trash'],
        onTap: _openTrash,
      ),
      // Settings & Help
      LauncherItem(
        id: 'theme_font',
        categoryKey: 'settings',
        title: l10n.themeAppearanceStudioTitle,
        subtitle: l10n.launcherItemThemeSub,
        icon: Icons.palette_outlined,
        keywords: const ['theme', 'dark', 'font size', 'launcher', 'glass'],
        onTap: showThemeSettings,
      ),
      LauncherItem(
        id: 'language',
        categoryKey: 'settings',
        title: l10n.languageTitle,
        subtitle: l10n.languageListSubtitle,
        icon: Icons.language_rounded,
        keywords: const ['hindi', 'marathi', 'english', 'language', 'locale'],
        onTap: () => LanguagePickerSheet.show(context),
      ),
      if (!kIsWeb)
        LauncherItem(
          id: 'permissions',
          categoryKey: 'settings',
          title: l10n.permissionsTitle,
          subtitle: l10n.permissionsSubtitle,
          icon: Icons.security_rounded,
          keywords: const ['permissions', 'privacy', 'sms', 'notification'],
          onTap: () =>
              PermissionOnboardingFlow.runIfNeeded(context, forceAll: true),
        ),
      if (_remoteConfig.aiChatbotEnabled)
        LauncherItem(
          id: 'assistant',
          categoryKey: 'settings',
          title: l10n.aiAssistantTitle,
          subtitle: l10n.aiAssistantSubtitle,
          icon: Icons.auto_awesome_outlined,
          keywords: const ['ai', 'chat', 'assistant', 'help'],
          onTap: _openFinanceAssistant,
        ),
      LauncherItem(
        id: 'more',
        categoryKey: 'settings',
        title: l10n.navMore,
        subtitle: l10n.launcherItemMoreSub,
        icon: Icons.menu_open_rounded,
        keywords: const ['more', 'menu', 'settings', 'manual', 'terms'],
        onTap: () => _selectTab(_moreTabIndex),
      ),
      LauncherItem(
        id: 'terms',
        categoryKey: 'settings',
        title: l10n.termsScreenTitle,
        subtitle: l10n.launcherItemTermsSub,
        icon: Icons.gavel_rounded,
        keywords: const ['legal', 'terms', 'conditions', 'privacy', 'disclaimer'],
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const TermsAndConditionsScreen(),
          ),
        ),
      ),
    ];
  }

  Future<void> _openWidgetSettings() async {
    if (kIsWeb) return;
    await Navigator.of(context).push(
      AnimatedScreenRoute(
        builder: (_) => WidgetSettingsScreen(
          palette: palette,
          onRefreshNow: () => _syncWidgets(force: true),
          onTriggerDeepLink: _handleWidgetDeepLink,
        ),
      ),
    );
  }

  Future<void> _openAutoDetect() async {
    if (kIsWeb) return;
    if (!_requireFeature('sms_autodetect_enabled')) return;
    await Navigator.of(context).push(
      AnimatedScreenRoute(
        builder: (_) => TxDetectorSettingsScreen(
          palette: palette,
          accounts: _accounts,
          onSaveTransaction: addTransaction,
          currency: currency,
        ),
      ),
    );
    if (mounted) {
      await _loadFinanceData();
    }
  }

  Future<void> _openCalendar() async {
    if (!_requireFeature('calendar_view_enabled')) return;
    await Navigator.of(context).push(
      AnimatedScreenRoute(
        builder: (_) => CalendarViewSection(
          transactions: transactions,
          palette: palette,
          currency: currency,
        ),
      ),
    );
  }

  Future<void> _openEmergency() async {
    if (!_requireFeature('emergency_payments_enabled')) {
      return;
    }
    await Navigator.of(context).push(
      AnimatedScreenRoute(
        builder: (_) => EmergencyScreen(
          allTransactions: transactions,
          palette: palette,
          currency: currency,
          onAddEmergency: showAddEmergencyTransaction,
          onEditEmergency: _editEmergencyTransaction,
          onDeleteTransaction: _commitPendingDelete,
        ),
      ),
    );
  }

  Future<void> _openTrash() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const TrashScreen()),
    );
    await _loadFinanceData();
  }

  Future<void> _openStatementImport() async {
    if (!_requireFeature('bank_import_enabled')) {
      return;
    }
    try {
      final accounts = await _accountRepository.getAccounts();
      final existing = await _transactionRepository.getTransactions();
      if (!mounted) return;
      await startBankStatementImportFlow(
        context: context,
        transactionRepository: _transactionRepository,
        accounts: accounts,
        existingTransactions: existing,
        accentColor: palette.accent,
        cardColor: palette.card,
        chartColor: palette.chart,
        onDatabaseUpdated: _loadFinanceData,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)
                .mainStatementImporterFailed(error.toString()),
          ),
        ),
      );
    }
  }

  Future<void> _openAccountScreen() async {
    await Navigator.of(context).push(
      AnimatedScreenRoute(
        builder: (_) => AccountScreen(
          authService: _authService,
          palette: palette,
          onOpenFeedback: _openFeedbackScreen,
          onOpenTerms: _openTermsScreen,
        ),
      ),
    );
  }

  FinanceSuggestionSnapshot _suggestionSnapshot() =>
      FinanceSuggestionSnapshot.fromTransactions(
        transactions: transactions,
        monthlyIncome: monthlyIncome,
        monthlyExpense: monthlyExpense,
        remainingBalance: totalBalance,
        budget: _homeBudget,
        autopayMandates: _autopayMandates,
        holdings: _investmentHoldings,
      );

  Future<void> _openTermsScreen() async {
    await Navigator.of(context).push(
      AnimatedScreenRoute(builder: (_) => const TermsAndConditionsScreen()),
    );
  }

  Future<void> _openFeedbackScreen({
    FeedbackScreenMode initialMode = FeedbackScreenMode.feedback,
  }) async {
    final account = _authService.currentAccount;
    if (account == null) return;
    await Navigator.of(context).push(
      AnimatedScreenRoute(
        builder: (_) => FeedbackScreen(
          account: account,
          palette: palette,
          initialMode: initialMode,
          helpSupportEnabled: _remoteConfig.helpSupportEnabled,
        ),
      ),
    );
  }

  Future<void> _openFinanceAssistant() async {
    if (!_requireFeature('ai_chatbot_enabled')) return;
    final account = _authService.currentAccount;
    if (account == null) return;
    await Navigator.of(context).push(
      AnimatedScreenRoute(
        builder: (_) => FinanceAssistantScreen(
          account: account,
          snapshot: _suggestionSnapshot(),
          transactions: transactions,
          palette: palette,
          onOpenTerms: _openTermsScreen,
        ),
      ),
    );
  }

  Future<void> _openCardOffers() async {
    await Navigator.of(context).push(
      AnimatedScreenRoute(
        builder: (_) => CardOffersScreen(
          palette: palette,
          account: _authService.currentAccount,
        ),
      ),
    );
  }

  Future<void> _openStudentOffers() async {
    await Navigator.of(context).push(
      AnimatedScreenRoute(
        builder: (_) => StudentOffersScreen(palette: palette),
      ),
    );
  }

  Future<void> _confirmExit() async {
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLocalizations.of(dialogContext).mainExitTitle),
        content: Text(AppLocalizations.of(dialogContext).mainExitContent),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(AppLocalizations.of(dialogContext).cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(AppLocalizations.of(dialogContext).mainExitButton),
          ),
        ],
      ),
    );
    if (shouldExit == true && mounted) {
      await SystemNavigator.pop();
    }
  }

  void _handleNotificationNavigate(AppNotificationTarget target) {
    switch (target) {
      case AppNotificationTarget.overview:
        _selectTab(0);
        return;
      case AppNotificationTarget.transactions:
        _selectTab(1);
        return;
      case AppNotificationTarget.lending:
        setState(() {
          selectedIndex = 2;
          _analysisInitialSection = 'Lending';
          _activeAnalysisSection = 'Lending';
        });
        return;
      case AppNotificationTarget.safekeeping:
        setState(() {
          selectedIndex = 2;
          _analysisInitialSection = 'Safekeeping';
          _activeAnalysisSection = 'Safekeeping';
        });
        return;
      case AppNotificationTarget.refunds:
        setState(() {
          selectedIndex = 2;
          _analysisInitialSection = 'Refunds';
          _activeAnalysisSection = 'Refunds';
        });
        return;
      case AppNotificationTarget.autopay:
        setState(() {
          selectedIndex = 2;
          _analysisInitialSection = 'Autopay';
          _activeAnalysisSection = 'Autopay';
        });
        return;
      case AppNotificationTarget.budgets:
        setState(() {
          selectedIndex = 2;
          _analysisInitialSection = 'Budgets';
          _activeAnalysisSection = 'Budgets';
        });
        return;
      case AppNotificationTarget.groupSplitting:
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => HouseholdScreen(
              accentColor: palette.accent,
              onChanged: _loadFinanceData,
            ),
          ),
        );
        return;
      case AppNotificationTarget.updates:
        unawaited(_checkForAppUpdate());
        return;
      case AppNotificationTarget.general:
        _selectTab(0);
        return;
    }
  }

  Widget _buildTopBar({
    required bool isDesktop,
    required double availableWidth,
    bool hideSidebarForLauncher = false,
  }) {
    final theme = Theme.of(context);
    final compactMobile = !isDesktop && availableWidth < 600;
    final isTablet = !isDesktop && availableWidth >= 600;
    final minTapConstraints = compactMobile
        ? const BoxConstraints(minWidth: 38, minHeight: 40)
        : const BoxConstraints(minWidth: 42, minHeight: 42);
    final iconStyle = compactMobile
        ? IconButton.styleFrom(
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            padding: const EdgeInsets.all(6),
          )
        : null;
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        isDesktop ? 22 : (compactMobile ? 10 : 16),
        isDesktop ? 12 : 8,
        isDesktop ? 22 : (compactMobile ? 6 : 12),
        4,
      ),
      child: Row(
        children: [
          if (!isDesktop)
            Expanded(
              child: Row(
                children: [
                  if (hideSidebarForLauncher)
                    Padding(
                      padding: const EdgeInsets.only(right: 2),
                      child: Builder(
                        builder: (btnContext) => Tooltip(
                          message: AppLocalizations.of(btnContext).navMore,
                          child: IconButton(
                            key: const ValueKey('launcher_menu_drawer_button'),
                            constraints: minTapConstraints,
                            style: iconStyle,
                            onPressed: () =>
                                Scaffold.maybeOf(btnContext)?.openDrawer(),
                            icon: const Icon(Icons.menu_rounded, size: 22),
                          ),
                        ),
                      ),
                    ),
                  const MyMoneyLogo(size: 26),
                  SizedBox(width: compactMobile ? 6 : 8),
                  Flexible(
                    child: Text(
                      'MyMoney',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: compactMobile ? 18 : 20,
                        fontWeight: FontWeight.bold,
                        color: MyMoneyLogo.titleColorFor(context),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Expanded(
              child: Row(
                children: [
                  if (hideSidebarForLauncher)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Builder(
                        builder: (btnContext) => Tooltip(
                          message: AppLocalizations.of(btnContext).navMore,
                          child: IconButton(
                            key: const ValueKey('launcher_menu_drawer_button'),
                            constraints: minTapConstraints,
                            style: iconStyle,
                            onPressed: () =>
                                Scaffold.maybeOf(btnContext)?.openDrawer(),
                            icon: const Icon(Icons.menu_rounded, size: 22),
                          ),
                        ),
                      ),
                    ),
                  Expanded(
                    child: Text(
                      selectedIndex == 0 &&
                              widget.controller.launcherViewEnabled
                          ? l10n.launcherViewTitle
                          : _navigationItems[selectedIndex].label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (isDesktop)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Tooltip(
                message: _isViewingLauncher
                    ? l10n.launcherSwitchToNormalView
                    : l10n.launcherViewTitle,
                child: OutlinedButton.icon(
                  key: const ValueKey('topbar_launcher_toggle'),
                  onPressed: _toggleLauncherView,
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    side: BorderSide(
                      color: _isViewingLauncher
                          ? palette.accent.withValues(alpha: 0.55)
                          : theme.colorScheme.outline.withValues(alpha: 0.45),
                    ),
                    foregroundColor: _isViewingLauncher
                        ? palette.accent
                        : theme.colorScheme.onSurface,
                  ),
                  icon: Icon(
                    _isViewingLauncher
                        ? Icons.dashboard_outlined
                        : Icons.apps_rounded,
                    size: 16,
                  ),
                  label: Text(
                    _isViewingLauncher
                        ? l10n.launcherSwitchToNormalView
                        : l10n.launcherViewTitle,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            )
          else if (isTablet)
            Tooltip(
              message: _isViewingLauncher
                  ? l10n.launcherSwitchToNormalView
                  : l10n.launcherViewTitle,
              child: IconButton(
                key: const ValueKey('topbar_launcher_toggle'),
                constraints: minTapConstraints,
                style: iconStyle,
                onPressed: _toggleLauncherView,
                icon: Icon(
                  _isViewingLauncher
                      ? Icons.dashboard_outlined
                      : Icons.apps_rounded,
                  size: 20,
                  color: _isViewingLauncher ? palette.accent : null,
                ),
              ),
            ),
          if (_remoteConfig.hideAmountsEnabled)
            HideAmountToggleButton(
              iconSize: 20,
              constraints: minTapConstraints,
              padding: compactMobile ? const EdgeInsets.all(6) : null,
            ),
          Tooltip(
            message: l10n.mainSearchTooltip,
            child: IconButton(
              constraints: minTapConstraints,
              style: iconStyle,
              onPressed: _openGlobalSearch,
              icon: const Icon(Icons.search_rounded, size: 20),
            ),
          ),
          NotificationBellButton(
            palette: palette,
            iconSize: 20,
            constraints: minTapConstraints,
            padding: compactMobile ? const EdgeInsets.all(6) : null,
            onNavigate: _handleNotificationNavigate,
          ),
          if (!compactMobile && _remoteConfig.smartCalculatorEnabled)
            Tooltip(
              message: l10n.smartCalculatorLabel,
              child: IconButton(
                constraints: minTapConstraints,
                onPressed: _openSmartCalculator,
                icon: const Icon(Icons.calculate_outlined, size: 20),
              ),
            ),
          if (isDesktop && _remoteConfig.mymoneyCoinsEnabled)
            CoinsHeaderPill(
              balance: _coinsBalance,
              palette: palette,
              onTap: _openCoinsWallet,
            ),
          if (!compactMobile)
            CloudSyncStatusPill(
              syncService: _cloudSyncService,
              compact: isTablet,
            ),
          if (compactMobile)
            PopupMenuButton<String>(
              key: const ValueKey('topbar_mobile_more_menu'),
              tooltip: 'More actions',
              icon: const Icon(Icons.more_vert_rounded, size: 20),
              padding: const EdgeInsets.all(6),
              constraints: minTapConstraints,
              onSelected: (value) {
                switch (value) {
                  case 'launcher':
                    _toggleLauncherView();
                  case 'calculator':
                    _openSmartCalculator();
                  case 'coins':
                    _openCoinsWallet();
                  case 'sync':
                    final acct = _authService.currentAccount;
                    if (acct != null) {
                      unawaited(_cloudSyncService.syncNow(account: acct));
                    }
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'launcher',
                  child: Row(
                    children: [
                      Icon(
                        _isViewingLauncher
                            ? Icons.dashboard_outlined
                            : Icons.apps_rounded,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        _isViewingLauncher
                            ? l10n.launcherSwitchToNormalView
                            : l10n.launcherViewTitle,
                      ),
                    ],
                  ),
                ),
                if (_remoteConfig.smartCalculatorEnabled)
                  PopupMenuItem(
                    value: 'calculator',
                    child: Row(
                      children: [
                        const Icon(Icons.calculate_outlined, size: 18),
                        const SizedBox(width: 10),
                        Text(l10n.smartCalculatorLabel),
                      ],
                    ),
                  ),
                if (_remoteConfig.mymoneyCoinsEnabled)
                  PopupMenuItem(
                    value: 'coins',
                    child: Row(
                      children: [
                        const Icon(Icons.monetization_on_outlined, size: 18),
                        const SizedBox(width: 10),
                        Text('Coins ($_coinsBalance)'),
                      ],
                    ),
                  ),
                const PopupMenuItem(
                  value: 'sync',
                  child: Row(
                    children: [
                      Icon(Icons.cloud_sync_outlined, size: 18),
                      SizedBox(width: 10),
                      Text('Cloud Sync'),
                    ],
                  ),
                ),
              ],
            ),
          GlobalAccountAvatar(authService: _authService, palette: palette),
        ],
      ),
    );
  }

  Widget _buildSidebarResizeHandle() {
    return MouseRegion(
      cursor: SystemMouseCursors.resizeColumn,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragUpdate: (details) {
          setState(() {
            _sidebarWidth = (_sidebarWidth + details.delta.dx)
                .clamp(_minSidebarWidth, _maxSidebarWidth)
                .toDouble();
          });
        },
        onHorizontalDragEnd: (_) => _saveSidebarWidth(),
        child: SizedBox(
          width: 8,
          child: Center(
            child: Container(
              width: 2,
              color: Theme.of(context).colorScheme.outline
                  .withValues(alpha: 0.35),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openGlobalSearch() async {
    final hit = await showAppGlobalSearchDialog(
      context: context,
      transactions: transactions,
      accounts: _accounts,
      holdings: _investmentHoldings,
      currency: currency,
    );
    if (hit != null && mounted) {
      _handleSearchHit(hit);
    }
  }

  void _handleSearchHit(GlobalSearchHit hit) {
    switch (hit.subSectionHint) {
      case 'manage_accounts':
        _openManageAccounts();
        return;
      case 'card_offers':
        _openCardOffers();
        return;
      case 'student_offers':
        _openStudentOffers();
        return;
      case 'import_statement':
        _openStatementImport();
        return;
      case 'auto_detect':
        if (!kIsWeb) _openAutoDetect();
        return;
      case 'theme_settings':
        showThemeSettings();
        return;
      case 'gst_tools':
        _openGstTools();
        return;
    }

    setState(() {
      selectedIndex = hit.targetTab;
      if (hit.targetTab == 1) {
        _txSearchSeed = hit.queryHint;
        _markTransactionsSeen();
      } else if (hit.targetTab == 2) {
        _analysisInitialSection = hit.subSectionHint ?? 'Overview';
        _activeAnalysisSection = _analysisInitialSection!;
      } else if (hit.targetTab == 3) {
        _investmentInitialSectionMode = hit.subSectionHint ?? 'Portfolio';
        _activeInvestmentMode = _investmentInitialSectionMode!;
        _investmentSearchSeed = hit.queryHint;
        _markInvestmentsSeen();
      }
    });
  }

  Widget _buildSideNavigation({VoidCallback? onAfterSelect}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final unseenTxCount = !_seenStateLoaded
        ? 0
        : visibleTransactions.where((t) => !_seenTxIds.contains(t.id)).length;
    final unseenInvCount = !_seenStateLoaded
        ? 0
        : _investmentHoldings
              .where((h) => !_seenInvKeys.contains(_holdingBadgeKey(h)))
              .length;
    final l10n = AppLocalizations.of(context);
    // Suggestions lives inside More (and Launcher/Search) to keep the
    // left navigation sidebar decluttered while keeping Group Splitting handy.
    final sidebarItems = [
      VideoSidebarNavItem(
        icon: Icons.home_rounded,
        label: l10n.navHome,
        targetIndex: 0,
      ),
      VideoSidebarNavItem(
        icon: Icons.receipt_long_rounded,
        label: l10n.navTransactions,
        badgeCount: unseenTxCount > 0 ? unseenTxCount : null,
        targetIndex: 1,
      ),
      VideoSidebarNavItem(
        icon: Icons.analytics_rounded,
        label: l10n.navAnalysis,
        targetIndex: 2,
      ),
      VideoSidebarNavItem(
        icon: Icons.trending_up_rounded,
        label: l10n.navInvestment,
        badgeCount: unseenInvCount > 0 ? unseenInvCount : null,
        targetIndex: 3,
      ),
      VideoSidebarNavItem(
        icon: Icons.groups_rounded,
        label: l10n.householdTitle,
        targetIndex: _groupSplittingTabIndex,
      ),
      if (_newsEnabled)
        VideoSidebarNavItem(
          icon: Icons.newspaper_rounded,
          label: l10n.navNews,
          targetIndex: _newsTabIndex,
        ),
      VideoSidebarNavItem(
        icon: Icons.grid_view_rounded,
        label: l10n.navMore,
        targetIndex: _moreTabIndex,
      ),
    ];

    return VideoNavigationSidebar(
      width: _sidebarWidth,
      collapsed: _sidebarCollapsed,
      selectedIndex: selectedIndex,
      palette: palette,
      isDark: isDark,
      style: widget.controller.sidebarStyle,
      items: sidebarItems,
      transactions: visibleTransactions,
      accounts: _accounts,
      currency: currency,
      onToggleCollapsed: () =>
          setState(() => _sidebarCollapsed = !_sidebarCollapsed),
      onSelectTab: (index) {
        onAfterSelect?.call();
        _selectTab(index);
      },
      onSelectSearchHit: _handleSearchHit,
      onOpenGlobalSearch: _openGlobalSearch,
      onToggleDarkMode: (dark) =>
          widget.controller.setMode(dark ? ThemeMode.dark : ThemeMode.light),
      onOpenThemeStudio: showThemeSettings,
      onAddTransaction: showAddTransaction,
      onTransfer: showTransferSheet,
      onAddEmergency: showAddEmergencyTransaction,
      onImportStatement: _openStatementImport,
      onOpenTrash: _openTrash,
    );
  }

  String _pageKeyForSelectedTab(int index) {
    if (index == 0) return PageTutorials.overviewKey;
    if (index == 1) return PageTutorials.transactionsKey;
    if (index == 2) {
      return switch (_activeAnalysisSection) {
        'Budgets' => PageTutorials.budgetsKey,
        'Emergency' => PageTutorials.emergencyKey,
        'Refunds' => PageTutorials.refundTrackerKey,
        'Autopay' => PageTutorials.autopayKey,
        'Lending' => PageTutorials.lendingKey,
        'Safekeeping' => PageTutorials.safekeepingKey,
        _ => PageTutorials.analysisKey,
      };
    }
    if (index == 3) {
      return switch (_activeInvestmentMode) {
        'Market Watch' => PageTutorials.marketWatchKey,
        'Analytical Graphs' => PageTutorials.analyticalGraphsKey,
        _ => PageTutorials.investmentKey,
      };
    }
    if (index == 4) return PageTutorials.suggestionsKey;
    if (index == _groupSplittingTabIndex) return PageTutorials.overviewKey;
    if (_newsEnabled && index == _newsTabIndex) return PageTutorials.newsKey;
    return PageTutorials.moreKey;
  }

  List<Transaction> get visibleTransactions {
    final pendingIds = _pendingBulkDeleteIds?.toSet();
    if (_pendingDeleteTx == null &&
        (pendingIds == null || pendingIds.isEmpty)) {
      return transactions;
    }
    return transactions.where((t) {
      if (_pendingDeleteTx != null && t.id == _pendingDeleteTx!.id) {
        return false;
      }
      if (pendingIds != null && pendingIds.contains(t.id)) {
        return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (_authService.currentAccount == null) {
      return WelcomeSplashScreen(
        key: const ValueKey('main_screen_splash_guard'),
        authService: _authService,
      );
    }
    final activeTransactions = visibleTransactions;
    final pages = [
      widget.controller.launcherViewEnabled
          ? LauncherViewScreen(
              palette: palette,
              items: _buildLauncherItems(context),
              totalBalance: totalBalance,
              currency: currency,
              accounts: _accounts,
              showSavedTemplates: _remoteConfig.transactionTemplatesEnabled,
              onTriggerTemplate: _triggerSavedTemplate,
              onExitLauncherView: () =>
                  widget.controller.setLauncherViewEnabled(false),
              onOpenQuickExpense: () => WidgetQuickLogDialog.show(
                context,
                initialIsIncome: false,
              ),
              onOpenQuickIncome: () => WidgetQuickLogDialog.show(
                context,
                initialIsIncome: true,
              ),
              onOpenQuickTransfer: showTransferSheet,
            )
          : OverviewScreen(
              palette: palette,
              layoutPreset: widget.controller.dashboardLayout,
              currency: currency,
              isLoading: _isLoadingFinanceData,
              loadError: _loadError,
              totalBalance: totalBalance,
              monthlyIncome: monthlyIncome,
              monthlyExpense: monthlyExpense,
              overallIncome: overallIncome,
              overallExpense: overallExpense,
              totalInvestedAmount: totalInvestedAmount,
              cashBalance: cashBalance,
              cardBalance: cardBalance,
              upiBalance: upiBalance,
              totalLentReceivable: totalLentReceivable,
              totalBorrowedPayable: totalBorrowedPayable,
              totalSafekeepingGiven: totalSafekeepingGiven,
              totalSafekeepingTaken: totalSafekeepingTaken,
              accounts: _accounts,
              homeBudget: _homeBudget,
              budgetOverviewLoading: _budgetOverviewLoading,
              savingsGoal: _savingsGoal,
              recentTransactions: activeTransactions,
              onRetry: _loadFinanceData,
              onAddTransaction: showAddTransaction,
              onAddEmergency: showAddEmergencyTransaction,
              onTransfer: showTransferSheet,
              onManageAccounts: _openManageAccounts,
              onImportStatement: _openStatementImport,
              onOpenBudget: _openBudget,
              onOpenRefunds: _openRefunds,
              onOpenAutopay: _openAutopay,
              onViewAllTransactions: () => _selectTab(1),
              onOpenInvestment: () => _selectTab(3),
              onOpenLiveMarkets: _openLiveMarketsFromHome,
              onOpenLending: _openLending,
              onOpenSafekeeping: _openSafekeeping,
              onQuickAddTransaction: showAddTransaction,
              onSaveSavingsGoal: _saveSavingsGoal,
              onOpenCustomizeLayout: showThemeSettings,
              onEditEmergency: _editEmergencyTransaction,
              onDeleteTransaction: _deleteTransaction,
              showSavedTemplates: _remoteConfig.transactionTemplatesEnabled,
              onTriggerTemplate: _triggerSavedTemplate,
            ),
      TransactionsScreen(
        allTransactions: activeTransactions,
        accounts: _accounts,
        palette: palette,
        currency: currency,
        isLoading: _isLoadingFinanceData,
        loadError: _loadError,
        initialSearchQuery: _txSearchSeed,
        onRetry: _loadFinanceData,
        onImportStatement: _openStatementImport,
        onTransfer: showTransferSheet,
        onAddTransaction: showAddTransaction,
        onScanBill: _remoteConfig.billScanAndAttachEnabled
            ? _startBillScan
            : null,
        onEditEmergency: _editEmergencyTransaction,
        onDeleteTransaction: _deleteTransaction,
        onDeleteManyTransactions: _deleteSelectedTransactions,
        onOpenRefunds: _remoteConfig.refundTrackerEnabled ? _openRefunds : null,
        onOpenLending: _openLending,
        onOpenSafekeeping: _openSafekeeping,
        duplicateTrackerEnabled: _remoteConfig.duplicateChargeTrackerEnabled,
      ),
      AnalysisScreen(
        transactions: activeTransactions,
        accounts: _accounts,
        palette: palette,
        currency: currency,
        monthlyIncome: monthlyIncome,
        monthlyExpense: monthlyExpense,
        overallIncome: overallIncome,
        overallExpense: overallExpense,
        totalInvestedAmount: totalInvestedAmount,
        totalBalance: totalBalance,
        lendingEntries: _lendingEntries,
        safekeepingEntries: _safekeepingEntries,
        householdGroups: _householdGroups,
        initialSection: _analysisInitialSection,
        onSectionChanged: (section) {
          if (_activeAnalysisSection == section) return;
          setState(() => _activeAnalysisSection = section);
        },
        onAddEmergency: showAddEmergencyTransaction,
        onEditEmergency: _editEmergencyTransaction,
        onDeleteTransaction: _deleteTransaction,
        onDataChanged: _loadFinanceData,
        onRecordRefundInLedger: _recordRefundReceivedInLedger,
      ),
      _remoteConfig.investmentsEnabled
          ? InvestmentScreen(
              onChanged: _loadFinanceData,
              marketWatchEnabled: _remoteConfig.marketWatchEnabled,
              initialSectionMode: _investmentInitialSectionMode,
              onSectionModeChanged: (mode) {
                if (_activeInvestmentMode == mode) return;
                setState(() => _activeInvestmentMode = mode);
              },
              initialSearchQuery: _investmentSearchSeed,
              navigationRequestId: _investmentNavigationRequestId,
            )
          : _DisabledFeatureScreen(
              AppLocalizations.of(context).mainDisabledInvestmentsName,
            ),
      _remoteConfig.suggestionsEnabled
          ? SuggestionsScreen(
              palette: palette,
              snapshot: _suggestionSnapshot(),
              ageYears: _authService.currentAccount?.age,
              currency: currency,
              onOpenBudget: _openBudget,
              onOpenAutopay: _openAutopay,
              onOpenCategory: (category) {
                _txSearchSeed = category;
                _selectTab(1);
              },
              onOpenTransactions: () {
                _txSearchSeed = '';
                _selectTab(1);
              },
              onOpenTerms: _openTermsScreen,
            )
          : _DisabledFeatureScreen(
              AppLocalizations.of(context).mainDisabledSuggestionsName,
            ),
      HouseholdScreen(
        embedded: true,
        accentColor: palette.accent,
        onChanged: _loadFinanceData,
      ),
      if (_newsEnabled)
        FinanceNewsScreen(onBack: () => _selectTab(0)),
      MoreScreen(
        palette: palette,
        currentAccount: _authService.currentAccount,
        onOpenAccount: _openAccountScreen,
        onOpenFeedback: _openFeedbackScreen,
        onOpenHelpSupport: _remoteConfig.helpSupportEnabled
            ? () => _openFeedbackScreen(initialMode: FeedbackScreenMode.support)
            : null,
        onOpenTerms: _openTermsScreen,
        onOpenAssistant: _remoteConfig.aiChatbotEnabled
            ? _openFinanceAssistant
            : null,
        onOpenSuggestions: _remoteConfig.suggestionsEnabled
            ? () => _selectTab(4)
            : null,
        onOpenCardOffers: _openCardOffers,
        onOpenStudentOffers: _openStudentOffers,
        onOpenLiveMarkets: _remoteConfig.marketWatchEnabled
            ? () {
                setState(() {
                  _investmentInitialSectionMode = 'Market Watch';
                  _activeInvestmentMode = 'Market Watch';
                  _investmentNavigationRequestId++;
                });
                _selectTab(3);
              }
            : null,
        onOpenNews: !_remoteConfig.effectiveNewsEnabled
            ? null
            : () {
                if (_newsPreferences.enabled) {
                  _selectTab(_newsTabIndex);
                } else {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const FinanceNewsScreen(),
                    ),
                  );
                }
              },
        onOpenStatementImport: _remoteConfig.bankImportEnabled
            ? _openStatementImport
            : null,
        onOpenManageAccounts: _openManageAccounts,
        onOpenCalculator: _remoteConfig.smartCalculatorEnabled
            ? _openSmartCalculator
            : null,
        onOpenScanBill: _remoteConfig.billScanAndAttachEnabled
            ? _startBillScan
            : null,
        onOpenCoinsWallet: _remoteConfig.mymoneyCoinsEnabled
            ? _openCoinsWallet
            : null,
        onOpenGstTools: _openGstTools,
        onOpenRefunds: _remoteConfig.refundTrackerEnabled ? _openRefunds : null,
        onOpenAutopay: _remoteConfig.autopayRemindersEnabled
            ? _openAutopay
            : null,
        onOpenAutoDetect: !kIsWeb && _remoteConfig.smsAutodetectEnabled
            ? _openAutoDetect
            : null,
        onOpenWidgetSettings: !kIsWeb ? _openWidgetSettings : null,
        onOpenBudget: _remoteConfig.budgetPlannerEnabled ? _openBudget : null,
        onOpenLending: _openLending,
        onOpenSafekeeping: _openSafekeeping,
        onOpenHousehold: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => HouseholdScreen(
                accentColor: palette.accent,
                onChanged: _loadFinanceData,
              ),
            ),
          );
        },
        onOpenSmartRules: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => SmartRulesScreen(
                accentColor: palette.accent,
                onTransactionsUpdated: _loadFinanceData,
              ),
            ),
          );
        },
        onOpenExportData: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ExportDataScreen(accentColor: palette.accent),
            ),
          );
        },
        onOpenLanguage: () => LanguagePickerSheet.show(context),
        onOpenPermissions: !kIsWeb
            ? () => PermissionOnboardingFlow.runIfNeeded(
                context,
                forceAll: true,
              )
            : null,
        onOpenEmergency: _remoteConfig.emergencyPaymentsEnabled
            ? _openEmergency
            : null,
        onOpenCalendar: _remoteConfig.calendarViewEnabled
            ? _openCalendar
            : null,
        onOpenTrash: _openTrash,
        onOpenThemeSettings: showThemeSettings,
        onConfirmExit: _confirmExit,
      ),
    ];

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyZ, meta: true):
            _undoPendingDelete,
        const SingleActivator(LogicalKeyboardKey.keyZ, control: true):
            _undoPendingDelete,
      },
      child: AppLockService.instance.isLocked
          ? AppLockScreen(
              service: AppLockService.instance,
              onVerifyPassword: (password) =>
                  _authService.verifyCurrentAccountPassword(password),
              onUsePasswordFallback: () {},
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                final isDesktop = constraints.maxWidth >= 900;
                final hideSidebarForLauncher =
                    widget.controller.launcherViewEnabled && selectedIndex == 0;
                final showPersistentSidebar =
                    isDesktop && !hideSidebarForLauncher;
                final hideBottomNavForLauncher =
                    !isDesktop && hideSidebarForLauncher;
                return Scaffold(
                  backgroundColor: widget.controller.liquidGlass
                      ? Colors.transparent
                      : palette.background,
                  extendBody:
                      widget.controller.liquidGlass &&
                      !isDesktop &&
                      !hideBottomNavForLauncher,
                  drawer: hideSidebarForLauncher
                      ? Drawer(
                          width: _sidebarWidth.clamp(220.0, 320.0),
                          child: SafeArea(
                            child: Builder(
                              builder: (drawerContext) => _buildSideNavigation(
                                onAfterSelect: () =>
                                    Navigator.of(drawerContext).maybePop(),
                              ),
                            ),
                          ),
                        )
                      : null,
                  body: SafeArea(
                      child: Stack(
                      children: [
                        Row(
                          children: [
                            if (showPersistentSidebar) ...[
                              _buildSideNavigation(),
                              if (!_sidebarCollapsed &&
                                  widget.controller.sidebarStyle ==
                                      SidebarStyle.collapsibleFlyOut)
                                _buildSidebarResizeHandle(),
                            ],
                            Expanded(
                              child: Column(
                                children: [
                                  _buildTopBar(
                                    isDesktop: isDesktop,
                                    availableWidth: constraints.maxWidth,
                                    hideSidebarForLauncher:
                                        hideSidebarForLauncher,
                                  ),
                                  RemoteAnnouncementBanner(palette: palette),
                                  AppUpdateBanner(palette: palette),
                                  Expanded(
                                    child: Align(
                                      alignment: Alignment.topCenter,
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          maxWidth: 1120,
                                        ),
                                        child: SizedBox(
                                          width: double.infinity,
                                          child: AnimatedTabStage(
                                            activeKey: ValueKey<int>(
                                              selectedIndex,
                                            ),
                                            child: pages[selectedIndex],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (_pendingDeleteTx == null &&
                            (_pendingBulkDeleteIds == null ||
                                _pendingBulkDeleteIds!.isEmpty) &&
                            !_widgetQuickAddPopupActive)
                          Positioned.fill(
                            child: IgnorePointer(
                              ignoring: false,
                              child: PageTutorialOverlay(
                                pageKey: _pageKeyForSelectedTab(selectedIndex),
                                palette: palette,
                                onChanged: () =>
                                    _cloudSyncService.notifyLocalChange(),
                                margin: EdgeInsets.fromLTRB(
                                  16,
                                  12,
                                  16,
                                  (selectedIndex == 0 || selectedIndex == 1)
                                      ? 84
                                      : 16,
                                ),
                              ),
                            ),
                          ),
                        if (_pendingDeleteTx != null ||
                            (_pendingBulkDeleteIds != null &&
                                _pendingBulkDeleteIds!.isNotEmpty))
                          Positioned(
                            left: 16,
                            right: 16,
                            bottom: 92,
                            child: Center(
                              child: UndoDeleteBanner(
                                key: ValueKey('undo_$_undoToastToken'),
                                duration: const Duration(seconds: 4),
                                message: _pendingDeleteTx != null
                                    ? '"${_pendingDeleteTx!.title}" deleted'
                                    : '${_pendingBulkDeleteIds!.length} transactions deleted',
                                accentColor: palette.accent,
                                onUndo: _undoPendingDelete,
                                onTimeout: () {
                                  final tx = _pendingDeleteTx;
                                  final bulk = _pendingBulkDeleteIds;
                                  setState(() {
                                    _pendingDeleteTx = null;
                                    _pendingBulkDeleteIds = null;
                                  });
                                  if (tx != null) {
                                    unawaited(_commitPendingDelete(tx));
                                  }
                                  if (bulk != null && bulk.isNotEmpty) {
                                    unawaited(_commitPendingBulkDelete(bulk));
                                  }
                                },
                              ),
                            ),
                          ),
                        if (_widgetQuickAddPopupActive)
                          Positioned.fill(
                            child: ColoredBox(
                              color: const Color(0xFF064635)
                                  .withValues(alpha: 0.92),
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.bolt_rounded,
                                      color: Colors.white,
                                      size: 36,
                                    ),
                                    SizedBox(height: 8),
                                    Text(
                                      AppLocalizations.of(context)
                                          .mainQuickAddTitle,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  bottomNavigationBar: (isDesktop || hideBottomNavForLauncher)
                      ? null
                      : MyMoneyBottomNavBar(
                          selectedIndex: selectedIndex < 4 ? selectedIndex : 4,
                          palette: palette,
                          onDestinationSelected: (idx) =>
                              _selectTab(idx == 4 ? _moreTabIndex : idx),
                          destinations: [
                            BottomNavDestinationItem(
                              icon: Icons.home_rounded,
                              label: AppLocalizations.of(context).navHome,
                            ),
                            BottomNavDestinationItem(
                              icon: Icons.receipt_long_rounded,
                              label: AppLocalizations.of(context)
                                  .navTransactions,
                            ),
                            BottomNavDestinationItem(
                              icon: Icons.analytics_rounded,
                              label: AppLocalizations.of(context).navAnalysis,
                            ),
                            BottomNavDestinationItem(
                              icon: Icons.trending_up_rounded,
                              label: AppLocalizations.of(context).navInvestment,
                            ),
                            BottomNavDestinationItem(
                              icon: Icons.grid_view_rounded,
                              label: AppLocalizations.of(context).navMore,
                            ),
                          ],
                        ),
                  floatingActionButton: selectedIndex == 0 || selectedIndex == 1
                      ? FloatingActionButton.extended(
                          onPressed: showAddTransaction,
                          backgroundColor: palette.accent,
                          foregroundColor: Theme.of(context)
                              .colorScheme
                              .onPrimary,
                          icon: const Icon(Icons.add),
                          label: Text(
                            AppLocalizations.of(context).addTransaction,
                          ),
                        )
                      : _remoteConfig.aiChatbotEnabled &&
                            (selectedIndex == 2 ||
                                selectedIndex == 3 ||
                                selectedIndex == 4 ||
                                selectedIndex == _moreTabIndex)
                      ? FloatingActionButton.small(
                          tooltip: AppLocalizations.of(context)
                              .aiAssistantTitle,
                          onPressed: _openFinanceAssistant,
                          backgroundColor: palette.accent,
                          foregroundColor: Theme.of(context)
                              .colorScheme
                              .onPrimary,
                          child: const Icon(Icons.auto_awesome_outlined),
                        )
                      : null,
                );
              },
            ),
    );
  }
}
