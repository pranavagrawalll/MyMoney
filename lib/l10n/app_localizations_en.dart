// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'MyMoney';

  @override
  String mainDisabledFeatureMessage(String feature) {
    return '$feature is disabled by an administrator.';
  }

  @override
  String get mainDisabledFeatureUnavailable =>
      'This feature is temporarily unavailable.';

  @override
  String get mainMaintenanceBackSoon => 'We\'ll be back soon';

  @override
  String mainFeatureDisabledByAdmin(String feature) {
    return '$feature is disabled by an administrator.';
  }

  @override
  String get mainFeatureBankImport => 'Bank Statement Import';

  @override
  String get mainGenericFeature => 'This feature';

  @override
  String get mainEmergencyReasonRequired =>
      'Please enter the emergency reason.';

  @override
  String mainAccountMethodNotFound(String method) {
    return 'Could not find an active account for $method.';
  }

  @override
  String mainTransferSuccess(String amount) {
    return 'Transferred $amount cleanly. Total Balance unchanged.';
  }

  @override
  String get mainTransferAccountsRequired =>
      'Create at least two active accounts to transfer.';

  @override
  String get mainSelectedAccountNotFound =>
      'Could not find the selected account.';

  @override
  String mainEditEmergencyFailed(String error) {
    return 'Could not edit emergency payment: $error';
  }

  @override
  String mainDeleteTransactionFailed(String error) {
    return 'Could not delete transaction: $error';
  }

  @override
  String mainMoveTransactionsFailed(String error) {
    return 'Could not move selected transactions: $error';
  }

  @override
  String mainStatementImporterFailed(String error) {
    return 'Could not open statement importer: $error';
  }

  @override
  String get mainBudgetExceededTitle => 'Budget limit exceeded';

  @override
  String get mainBudgetWarningTitle => 'Budget warning — 80% used';

  @override
  String mainAlertSpent(String amount) {
    return 'Spent: $amount';
  }

  @override
  String mainAlertLimit(String amount) {
    return 'Budget limit: $amount';
  }

  @override
  String mainAlertRemaining(String amount) {
    return 'Remaining: $amount';
  }

  @override
  String get mainBudgetExceededBody =>
      'You have crossed this budget. Review your remaining spending.';

  @override
  String get mainBudgetWarningBody =>
      'You have used at least 80% of this budget. Keep an eye on your remaining spending.';

  @override
  String get mainGotIt => 'Got it';

  @override
  String get mainViewBudget => 'View Budget';

  @override
  String get mainAutopayReminderTitle => 'Upcoming Auto-Debit Reminder';

  @override
  String get mainAutopayReminderIntro =>
      'Maintain the minimum required balance ahead of scheduled autopays:';

  @override
  String mainAutopayDueItem(
    String name,
    String amount,
    String when,
    String account,
  ) {
    return '$name ($amount) is due $when. Keep the minimum balance in $account.';
  }

  @override
  String mainAutopayLowBalance(String balance) {
    return 'Current balance: $balance — SHORT!';
  }

  @override
  String get mainViewAutopay => 'View Auto-Debits';

  @override
  String mainTransferTitle(String from, String to) {
    return 'Transfer: $from → $to';
  }

  @override
  String get mainExitTitle => 'Exit MyMoney?';

  @override
  String get mainExitContent =>
      'Your saved transactions and account data will remain safe. Are you sure you want to close the app?';

  @override
  String get mainExitButton => 'Exit';

  @override
  String get mainSearchTooltip => 'Search anywhere in MyMoney';

  @override
  String get mainQuickAddTitle => 'MyMoney Quick Add';

  @override
  String get mainDisabledInvestmentsName => 'Investments & Portfolio';

  @override
  String get mainDisabledSuggestionsName => 'Smart Suggestions';

  @override
  String get dashboardBalanceIncludedEmpty =>
      'Money accounts included in Total Balance (Cash, Card, UPI)';

  @override
  String dashboardBalanceIncludedAccounts(String accounts) {
    return 'Included in Total Balance: $accounts';
  }

  @override
  String dashboardActiveAccounts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count active accounts',
      one: '$count active account',
    );
    return '$_temp0';
  }

  @override
  String get dashboardWeekdayMondayShort => 'Mon';

  @override
  String get dashboardWeekdayTuesdayShort => 'Tue';

  @override
  String get dashboardWeekdayWednesdayShort => 'Wed';

  @override
  String get dashboardWeekdayThursdayShort => 'Thu';

  @override
  String get dashboardWeekdayFridayShort => 'Fri';

  @override
  String get dashboardWeekdaySaturdayShort => 'Sat';

  @override
  String get dashboardWeekdaySundayShort => 'Sun';

  @override
  String get dashboardBalanceSubtitle =>
      'Cash + Card + UPI only • Investments tracked separately';

  @override
  String get dashboardShortcutFoodMess => 'Food / Mess';

  @override
  String get dashboardShortcutInvestments => 'Investments';

  @override
  String get dashboardShortcutEmergency => 'Emergency';

  @override
  String get dashboardShortcutPocketMoney => 'Pocket money';

  @override
  String get dashboardShortcutImportFile => 'Import a file';

  @override
  String get dashboardCustomCategory => 'Custom category';

  @override
  String get dashboardAddShortcutTitle => 'Add a shortcut';

  @override
  String get dashboardNewShortcutTitle => 'New shortcut';

  @override
  String get dashboardEditShortcutTitle => 'Edit shortcut';

  @override
  String get dashboardShortcutName => 'Name';

  @override
  String get dashboardTransactionCategory => 'Transaction category';

  @override
  String get dashboardShortcutIcon => 'Icon';

  @override
  String get dashboardRenameShortcutTooltip => 'Rename or change icon';

  @override
  String get dashboardDeleteShortcutTooltip => 'Delete shortcut';

  @override
  String get dashboardShortcutRefundInterest => 'Refunds & Interest';

  @override
  String get dashboardShortcutStatements => 'CSV, Excel & PDF statements';

  @override
  String get dashboardShortcutAppAction => 'App action';

  @override
  String get dashboardSavingsLabel => 'Savings';

  @override
  String get dashboardSafeToSpendToday => 'Safe to spend today';

  @override
  String get dashboardBudgetStartsLater => 'Budget starts later';

  @override
  String get dashboardBudgetEnded => 'Budget period ended';

  @override
  String dashboardSpentOf(String spent, String limit) {
    return 'Spent $spent of $limit';
  }

  @override
  String get dashboardOverBudgetLimit => 'Over this limit';

  @override
  String get dashboardBudgetRemaining => 'Left in this budget';

  @override
  String get dashboardSetSavingsGoal => 'Set a savings goal';

  @override
  String get dashboardEditSavingsGoal => 'Edit goal';

  @override
  String get dashboardSavingsGoalPurpose => 'What are you saving for?';

  @override
  String get dashboardSavingsGoalExample => 'Trip, laptop, hostel deposit…';

  @override
  String get dashboardGoalAmount => 'Goal amount';

  @override
  String get dashboardSavedSoFar => 'Saved so far';

  @override
  String get dashboardGoalValidation => 'Enter a goal name and valid amounts.';

  @override
  String get dashboardSaveGoal => 'Save goal';

  @override
  String get dashboardStreakTitle => 'Logging Streak';

  @override
  String get dashboardStreakAlreadyLogged => 'You have already logged today!';

  @override
  String get dashboardStreakLogToday =>
      'Log a transaction today to keep building momentum.';

  @override
  String get dashboardStreakCurrent => 'Current';

  @override
  String dashboardStreakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '# days',
      one: '# day',
    );
    return '$_temp0';
  }

  @override
  String get dashboardStreakBest => 'Best';

  @override
  String get dashboardStreakToday => 'Today';

  @override
  String get dashboardStreakLogged => 'Logged';

  @override
  String get dashboardStreakPending => 'Pending';

  @override
  String get dashboardStartStreak => 'Start streak';

  @override
  String get dashboardStreakTooltip => 'View logging streak summary';

  @override
  String dashboardStreakPill(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count day streak',
      one: '$count day streak',
    );
    return '$_temp0';
  }

  @override
  String dashboardTopCategory(String category) {
    return 'Your top category was $category.';
  }

  @override
  String get accountsManagerRecalculated =>
      'Account balances recalculated from ledger.';

  @override
  String accountsManagerRecalculateFailed(String error) {
    return 'Could not recalculate balances: $error';
  }

  @override
  String get accountsManagerAddTitle => 'Add Account / Card';

  @override
  String get accountsManagerRenameTitle => 'Rename Account / Card';

  @override
  String get accountsManagerSensitiveInfoNotice =>
      'Use simple friendly names (e.g. Card 1, Card 2, Account 1). Never enter sensitive card numbers, PINs, or CVVs.';

  @override
  String get accountsManagerFriendlyName => 'Friendly Name';

  @override
  String get accountsManagerNameHint => 'e.g. Card 2, HDFC Bank, Cash Wallet';

  @override
  String get accountsManagerAccountType => 'Account Type';

  @override
  String get accountsManagerOpeningBalance => 'Opening Balance (₹)';

  @override
  String get accountsManagerInvalidName => 'Enter an account or card name.';

  @override
  String accountsManagerRemoveFailed(String error) {
    return 'Could not remove account: $error';
  }

  @override
  String get accountsManagerKeepOneAccount =>
      'At least one money account must remain active.';

  @override
  String get accountsManagerAddNew => 'Add New';

  @override
  String get accountsManagerCloseTooltip => 'Close accounts';

  @override
  String accountsManagerTotalBalance(
    int count,
    String amount,
    String currency,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '# accounts',
      one: '# account',
    );
    return 'Total Balance across $_temp0: $amount ($currency)';
  }

  @override
  String get accountsManagerRecalculate => 'Recalculate';

  @override
  String get accountsManagerEmpty =>
      'No accounts yet. Add an account or card to get started.';

  @override
  String get accountsManagerRenameTooltip => 'Rename';

  @override
  String accountsManagerDeleted(String name) {
    return '“$name” deleted';
  }

  @override
  String get navHome => 'Home';

  @override
  String get navTransactions => 'Transactions';

  @override
  String get navAnalysis => 'Analysis';

  @override
  String get navInvestment => 'Investment';

  @override
  String get navSuggestions => 'Suggestions';

  @override
  String get navMore => 'More';

  @override
  String get navNews => 'News';

  @override
  String get totalBalanceLabel => 'Total Balance';

  @override
  String get balanceSubtitle => 'Cash + Card + UPI only';

  @override
  String get lendingTitle => 'Lending & Borrowing';

  @override
  String get tabLentBorrowed => 'Lent / Borrowed';

  @override
  String get tabLoanCalculator => 'Loan Calculator';

  @override
  String get tabPortfolio => 'Portfolio';

  @override
  String get tabMarketWatch => 'Market Watch';

  @override
  String get tabAnalyticalGraphs => 'Graphs';

  @override
  String get importCasPdf => 'Import CAS PDF (CAMS / KFintech)';

  @override
  String get exportDataTitle => 'Export Data & Reports';

  @override
  String get smartRulesTitle => 'Smart Rules & AI Engine';

  @override
  String get householdTitle => 'Household & Group Splitting';

  @override
  String get languageTitle => 'Language';

  @override
  String get permissionsTitle => 'Permissions';

  @override
  String get allow => 'Allow';

  @override
  String get dontAskAgain => 'Don\'t ask again';

  @override
  String get retry => 'Retry';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get add => 'Add';

  @override
  String get settle => 'Settle';

  @override
  String get close => 'Close';

  @override
  String get done => 'Done';

  @override
  String get confirm => 'Confirm';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get refresh => 'Refresh';

  @override
  String get signOut => 'Sign Out';

  @override
  String get loading => 'Loading…';

  @override
  String get noAdsLoanNotice =>
      'Local-only tracker. Zero loan ads or BNPL promotions.';

  @override
  String get addTransaction => 'Add Transaction';

  @override
  String get addIncome => 'Add Income';

  @override
  String get addExpense => 'Add Expense';

  @override
  String get transfer => 'Transfer';

  @override
  String get helpAndFeedback => 'Help & Feedback';

  @override
  String get helpAndFeedbackSubtitle =>
      'Send feedback, feature requests, or raise a support ticket';

  @override
  String get chooseLanguage => 'Choose Language';

  @override
  String get languageAppliesImmediately =>
      'Changes apply immediately across the app.';

  @override
  String get moreSubtitle =>
      'Organized shortcuts to every MyMoney tool, offer, and setting.';

  @override
  String get moreFooter => 'MyMoney • Educational Purpose Only';

  @override
  String get sectionAccountQuickSettings => 'Account & Quick Settings';

  @override
  String get sectionAiPlanning => 'AI & Planning';

  @override
  String get sectionOffersPerks => 'Offers & Perks';

  @override
  String get sectionToolsTrackers => 'Tools & Trackers';

  @override
  String get sectionAccountData => 'Account & Data';

  @override
  String get languageListSubtitle => 'English, हिन्दी (Hindi), मराठी (Marathi)';

  @override
  String get accountSecurityTitle => 'Account & Security';

  @override
  String get accountSecuritySubtitle =>
      'Profile, Passkey / Biometric lock & account switching';

  @override
  String get accountSecuritySubtitleUser => 'Passkey / Biometric lock & 2FA';

  @override
  String get aiAssistantTitle => 'AI Finance Assistant';

  @override
  String get aiAssistantSubtitle =>
      'Real-time streaming answers grounded in your records';

  @override
  String get suggestionsGrowTitle => 'Suggestions / Grow Money';

  @override
  String get suggestionsGrowSubtitle =>
      'Personalized saving ideas, allocation planner & asset guides';

  @override
  String get financeNewsTitle => 'Finance News';

  @override
  String get financeNewsSubtitle =>
      'Indian markets, policy updates, and fraud alerts';

  @override
  String get cardOffersTitle => 'Card Offers & Points';

  @override
  String get cardOffersSubtitle =>
      'Discounts, lounge access & reward redemption optimizer';

  @override
  String get studentOffersTitle => 'Student Offers';

  @override
  String get studentOffersSubtitle =>
      '79+ curated discounts for software, AI tools & cloud';

  @override
  String get budgetPlannerTitle => 'Budget Planner';

  @override
  String get budgetPlannerSubtitle =>
      'Spending limits & emergency-excluded tracking';

  @override
  String get lendingSubtitle => 'IOUs, custom reminders & loan calculator';

  @override
  String get householdSubtitle =>
      'Shared family budgets & unlimited free bill splitting';

  @override
  String get smartRulesSubtitle =>
      'UPI cleanup, smart matching rules & batch sorting';

  @override
  String get smartCalculatorTitle => 'Smart Calculator & FX';

  @override
  String get smartCalculatorSubtitle =>
      'Basic/Scientific, live currency rates, EMI, Loan, SIP, GST & split';

  @override
  String get billScanTitle => 'Bill Scan';

  @override
  String get billScanSubtitle =>
      'Scan receipts to auto-fill expenses & earn coins';

  @override
  String get coinsWalletTitle => 'Coins Wallet';

  @override
  String get coinsWalletSubtitle =>
      'View earned rewards, scan streaks & reward history';

  @override
  String get refundsTitle => 'Duplicate Charges & Refunds';

  @override
  String get refundsSubtitle =>
      'Track duplicate debits, days held & opportunity interest';

  @override
  String get autopayTitle => 'Autopay Reminders';

  @override
  String get autopaySubtitle =>
      'Manage recurring debits & minimum balance alerts';

  @override
  String get liveMarketsTitle => 'Live Markets';

  @override
  String get liveMarketsSubtitle =>
      'Gold, Silver, Copper benchmark, Scrap & stock charts';

  @override
  String get emergencyPaymentsTitle => 'Emergency Payments';

  @override
  String get emergencyPaymentsSubtitle =>
      'Urgent expenses with mandatory reasons';

  @override
  String get calendarViewTitle => 'Calendar View';

  @override
  String get calendarViewSubtitle => 'Inspect daily net movement and cashflows';

  @override
  String get cardsAccountsTitle => 'Cards & Accounts';

  @override
  String get cardsAccountsSubtitle =>
      'Named Cash, Cards, and Bank/UPI accounts';

  @override
  String get importExportTitle => 'Import';

  @override
  String get importExportSubtitle =>
      'Smart-sort CSV, Excel (.xlsx) or PDF statements';

  @override
  String get exportDataSubtitle =>
      'Custom PDF charts, Excel (.xlsx), CSV & backup file';

  @override
  String get permissionsSubtitle =>
      'Review Notifications, Camera, Location & device access';

  @override
  String get smsAutoDetectTitle => 'SMS & App Auto-Detect';

  @override
  String get smsAutoDetectSubtitle =>
      'Configure Android SMS/notification listeners';

  @override
  String get widgetsQuickAccessTitle => 'Widgets & Quick Access';

  @override
  String get widgetsQuickAccessSubtitle =>
      'Home screen widgets, themes, backgrounds & shortcuts';

  @override
  String get trashRecoveryTitle => 'Trash & Recovery';

  @override
  String get trashRecoverySubtitle =>
      'Restore or permanently erase deleted records';

  @override
  String get appearanceThemesTitle => 'Appearance & Themes';

  @override
  String get appearanceThemesSubtitle =>
      'Light, Dark, System modes and custom palettes';

  @override
  String get legalRiskTitle => 'Legal & Risk Disclosure';

  @override
  String get legalRiskSubtitle => 'Beta notice, financial risk info & terms';

  @override
  String get exitAppTitle => 'Exit MyMoney';

  @override
  String get exitAppSubtitle => 'Close the app safely (data stays local)';

  @override
  String get appLockTitle => 'MyMoney is locked';

  @override
  String get appLockSubtitle =>
      'Verify with Face ID, Touch ID, Fingerprint, or Passkey to continue.';

  @override
  String get appLockVerifying => 'Verifying…';

  @override
  String get appLockUnlockWithPin => 'Unlock with PIN';

  @override
  String get appLockUnlockBiometrics => 'Unlock with Biometrics / Passkey';

  @override
  String get appLockUsePin => 'Use Fallback PIN';

  @override
  String get appLockSignInPassword => 'Sign in with Password';

  @override
  String get cashLabel => 'Cash';

  @override
  String get cardLabel => 'Card';

  @override
  String get upiLabel => 'UPI';

  @override
  String get incomeLabel => 'Income';

  @override
  String get expenseLabel => 'Expense';

  @override
  String get monthlyIncome => 'Monthly Income';

  @override
  String get monthlyExpense => 'Monthly Expense';

  @override
  String get netSavings => 'Net Savings';

  @override
  String get recentTransactions => 'Recent Transactions';

  @override
  String get seeAll => 'See All';

  @override
  String get noTransactionsYet => 'No transactions yet';

  @override
  String get searchHint => 'Search transactions, categories…';

  @override
  String get filterAll => 'All';

  @override
  String get filterIncome => 'Income';

  @override
  String get filterExpense => 'Expense';

  @override
  String get filterTransfer => 'Transfer';

  @override
  String get spendingBreakdown => 'Spending Breakdown';

  @override
  String get incomeVsExpense => 'Income vs Expense';

  @override
  String get monthlyTrend => 'Monthly Trend';

  @override
  String get totalLent => 'Total Lent';

  @override
  String get totalBorrowed => 'Total Borrowed';

  @override
  String get indicatorsLabel => 'Indicators';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get goodDayGreeting => 'Good day! 👋';

  @override
  String get financialOverviewSubtitle => 'Here is your financial overview.';

  @override
  String get totalBalanceUpper => 'TOTAL BALANCE';

  @override
  String get quickAddTitle => 'Quick add';

  @override
  String get manageQuickAdd => 'Manage Quick add';

  @override
  String get monthlyExpensesTitle => 'Monthly Expenses';

  @override
  String get monthlySavingsTitle => 'Monthly Savings';

  @override
  String get monthlySavingsSubtitle => 'Current month net cashflow';

  @override
  String get overallSavingsTitle => 'Overall Savings';

  @override
  String get overallSavingsSubtitle => 'Cumulative across history';

  @override
  String get investedAmountSeparateTitle =>
      'Invested Amount (Separate from Savings)';

  @override
  String get investedAmountSeparateSubtitle =>
      'Net principal across active holdings';

  @override
  String get monthlyIncomeVsExpensesTitle => 'Monthly Income vs Expenses';

  @override
  String get monthlyExpensesInclBuy => 'Monthly Expenses (incl. Buy)';

  @override
  String get scanBillLabel => 'Scan Bill';

  @override
  String get searchTransactionsLongHint =>
      'Search transactions by title, category, card, or amount...';

  @override
  String get noTransactionsFilterEmpty =>
      'No transactions match the active filter.';

  @override
  String get listViewLabel => 'List';

  @override
  String get calendarViewLabel => 'Calendar';

  @override
  String get analyticsTitle => 'Analytics';

  @override
  String get budgetsTitle => 'Budgets';

  @override
  String get emergencyTitle => 'Emergency';

  @override
  String get refundsShortTitle => 'Refunds';

  @override
  String get autopayShortTitle => 'Autopay';

  @override
  String get transferBetweenAccountsTooltip => 'Transfer between accounts';

  @override
  String get cashflowPortfolioMix => 'Cashflow & Portfolio Mix';

  @override
  String get investedLabel => 'Invested';

  @override
  String get mixLabel => 'Mix';

  @override
  String get budgetCreateMonthlyLimit =>
      'Create a monthly limit (excludes emergencies).';

  @override
  String get myAccountsAndCards => 'My Accounts & Cards';

  @override
  String get manageLabel => 'Manage';

  @override
  String get searchInvestmentsHint =>
      'Search investments (Gold, Silver, Stocks, Mutual Funds)...';

  @override
  String get totalInvestedUpper => 'TOTAL INVESTED';

  @override
  String activeHoldingsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count active holdings',
      one: '1 active holding',
    );
    return '$_temp0';
  }

  @override
  String get currentMarketValueWaiting =>
      'Current market value: Waiting for a supported quote';

  @override
  String currentMarketValuePriced(String value) {
    return 'Current market value (priced holdings): $value';
  }

  @override
  String get buyLabel => 'Buy';

  @override
  String get sellLabel => 'Sell';

  @override
  String get myHoldingsTitle => 'My Holdings';

  @override
  String assetsCountLabel(int count) {
    return '$count assets';
  }

  @override
  String get casHoldingsTitle => 'Mutual Funds / CAS Holdings';

  @override
  String get importCasLabel => 'Import CAS';

  @override
  String get casSeparateSubtitle =>
      'Separate from Cash + Card + UPI Total Balance';

  @override
  String get casDescriptionText =>
      'Import a CAMS / KFintech CAS PDF to extract folios, units, NAV, invested vs current value, and automatic XIRR locally.';

  @override
  String get viewAll => 'View all';

  @override
  String get noTransactionsRecordedHint =>
      'No transactions recorded yet. Add one using Quick Actions above.';

  @override
  String get savingsGoalTitle => 'Savings goal';

  @override
  String get setOneLabel => 'Set one';

  @override
  String get savingsGoalEmptyHint =>
      'Choose something you care about and track progress at your pace.';

  @override
  String get weeklySummaryTitle => 'Your week, gently summed up';

  @override
  String get weeklySummaryEmptyHint =>
      'No spending logged this week yet. Add entries as they happen to see a helpful summary here.';

  @override
  String get scopeMonthly => 'Monthly';

  @override
  String get scope3M => '3M';

  @override
  String get scope6M => '6M';

  @override
  String get scopeOverall => 'Overall';

  @override
  String get customizeLabel => 'Customize';

  @override
  String barGraphIncomeVsExpenses(String granularity) {
    return 'Bar Graph • $granularity Income vs Expenses';
  }

  @override
  String get barGraphLegend => 'Green = Income • Coral = Expenses';

  @override
  String get barGraphLegendAvg =>
      'Green = Income • Coral = Expenses • Dashed = Avg Expense';

  @override
  String get emptyBarGraphHint => 'Add transactions to render the bar graph.';

  @override
  String get lineGraphSavingsTrend => 'Line Graph • Overall Savings Trend';

  @override
  String get lineGraphCumulativeSubtitle =>
      'Cumulative net savings progression over time';

  @override
  String lineGraphPerPeriodSubtitle(String granularity) {
    return 'Net cashflow per $granularity bucket';
  }

  @override
  String get cumulativeLabel => 'Cumulative';

  @override
  String get perPeriodLabel => 'Per Period';

  @override
  String get emptyLineGraphHint => 'Add transactions to render the line graph.';

  @override
  String pieChartExpenseDistribution(String scope) {
    return 'Pie Chart • Expense Distribution ($scope)';
  }

  @override
  String pieChartOutflowTypes(String scope) {
    return 'Pie Chart • Outflow Types ($scope)';
  }

  @override
  String pieChartIncomeSources(String scope) {
    return 'Pie Chart • Income Sources ($scope)';
  }

  @override
  String get pieChartSubtitle =>
      'Pinch/scroll/tap slices to zoom or inspect share & ticket averages';

  @override
  String get categoriesTab => 'Categories';

  @override
  String get channelsTab => 'Channels';

  @override
  String get noIncomePeriod => 'No income recorded in this period.';

  @override
  String get noExpensesPeriod => 'No expenses recorded in this period.';

  @override
  String get goldPurityComparisonTitle =>
      'Gold purity comparison (indexed to 100)';

  @override
  String get candlesLabel => 'Candles';

  @override
  String get lineLabel => 'Line';

  @override
  String get zoomOutTooltip => 'Zoom out';

  @override
  String get zoomInTooltip => 'Zoom in';

  @override
  String get resetZoomTooltip => 'Tap to reset zoom (1.0x)';

  @override
  String get defaultZoomTooltip => 'Default zoom (1.0x)';

  @override
  String get quickLogTitle => 'Quick Log';

  @override
  String get quickLogSubtitle => 'Save instantly — no login needed';

  @override
  String get quickLogAmountHint => 'Enter amount';

  @override
  String get quickLogInvalidAmount => 'Enter a valid amount.';

  @override
  String get quickLogNoteHint => 'Note or category (optional)';

  @override
  String get quickLogSaved => 'Saved locally! Will sync automatically.';

  @override
  String get investedCapitalTitle => 'Invested Capital (Separate Portfolio)';

  @override
  String get openPortfolioHint => 'Open Portfolio →';

  @override
  String get splashTagline => 'MONEY, MADE CLEAR';

  @override
  String get splashHeadline => 'Feel good about\nwhere it goes.';

  @override
  String get splashBody =>
      'Track every rupee, plan smarter, and stay in control of your money — all in one calm, clear place.';

  @override
  String get splashFeature1 => 'Know what you spent today';

  @override
  String get splashFeature2 => 'Make room for what matters';

  @override
  String get splashGetStarted => 'Get started';

  @override
  String get splashPreparing => 'Preparing your space';

  @override
  String get splashSignInPrompt => 'Already have an account? Sign in';

  @override
  String get emergencySpendingTitle => 'Emergency Spending';

  @override
  String get emergencySpendingSubtitle =>
      'Urgent expenses requiring a reason — strictly excluded from regular budgets.';

  @override
  String get addEmergencyBtn => 'Add Emergency';

  @override
  String get noEmergencyPayments => 'No emergency payments yet.';

  @override
  String get noEmergencyPaymentsHint =>
      'Use Add Emergency to record an urgent payment with its mandatory reason.';

  @override
  String get trashTitle => 'Trash';

  @override
  String get automaticDeletionTitle => 'Automatic deletion';

  @override
  String get automaticDeletionHint =>
      'Deleted items are permanently removed after the selected period.';

  @override
  String get restoreLabel => 'Restore';

  @override
  String get deletePermanentlyLabel => 'Delete permanently';

  @override
  String get restoreSelectedLabel => 'Restore selected';

  @override
  String get deleteSelectedPermanentlyLabel => 'Delete selected permanently';

  @override
  String get cancelSelectionLabel => 'Cancel selection';

  @override
  String get selectLabel => 'Select';

  @override
  String get applyLabel => 'Apply';

  @override
  String get resetAllLabel => 'Reset All';

  @override
  String get filterTransactionsTitle => 'Filter Transactions';

  @override
  String get transactionTypeLabel => 'Transaction Type';

  @override
  String get cardAccountLabel => 'Card / Account';

  @override
  String get allAccountsCards => 'All accounts & cards';

  @override
  String get paymentModeLabel => 'Payment Mode';

  @override
  String get amountFilterLabel => 'Amount Filter';

  @override
  String get anyLabel => 'Any';

  @override
  String get categoryLabel => 'Category';

  @override
  String get allCategoriesLabel => 'All categories';

  @override
  String get dateRangeLabel => 'Date Range';

  @override
  String get clearDatesLabel => 'Clear dates';

  @override
  String get minExceedsMaxError =>
      'Minimum amount cannot exceed maximum amount.';

  @override
  String get couldNotLoadTransactions => 'Could not load transactions.';

  @override
  String get planYourSpendingTitle => 'Plan your spending';

  @override
  String get planYourSpendingSubtitle =>
      'Track overall and category limits. Emergency payments are excluded.';

  @override
  String get addBudgetBtn => 'Add Budget';

  @override
  String get noBudgetsYet => 'No budgets created yet';

  @override
  String get noBudgetsYetHint =>
      'Tap Add Budget to set your first spending limit.';

  @override
  String get budgetLabel => 'Budget';

  @override
  String get budgetAnalyticsTitle => 'Budget Analytics';

  @override
  String get totalEligibleSpending => 'Total eligible spending';

  @override
  String get categoryWiseSpending => 'Category-wise spending';

  @override
  String get noEligibleSpendingPeriod =>
      'No eligible spending recorded in this period.';

  @override
  String get overallBudgetLabel => 'Overall budget';

  @override
  String get customizeVisualAnalytics => 'Customize Visual Analytics';

  @override
  String get timeGranularityLabel => 'Time Granularity (Bar & Line)';

  @override
  String get histogramBracketsLabel => 'Histogram Brackets';

  @override
  String get visibleChartsLabel => 'Visible Charts';

  @override
  String get chartBarLabel => 'Bar Graph • Income vs Expenses';

  @override
  String get chartLineLabel => 'Line Graph • Savings Trajectory';

  @override
  String get chartPieLabel => 'Pie Chart • Expense Distribution';

  @override
  String get chartHistogramLabel => 'Histogram • Spend Size Distribution';

  @override
  String get chartWeekdayLabel => 'Day-of-Week Outflow Pattern';

  @override
  String get donutStyleLabel => 'Donut style (off = filled Pie)';

  @override
  String get showDashedAvgLabel => 'Show dashed average line';

  @override
  String get areaShadingLabel => 'Area shading under Savings line';

  @override
  String get includeInvBuyLabel => 'Include Investment BUY outflows';

  @override
  String get includeEmergencyLabel => 'Include Emergency expenses';

  @override
  String get visualAnalyticsTitle => 'Visual Analytics';

  @override
  String get accountTitle => 'Account';

  @override
  String get noActiveAccountSignedIn => 'No active account signed in.';

  @override
  String get editProfileLabel => 'Edit Profile';

  @override
  String get personalProfileUpper => 'PERSONAL PROFILE';

  @override
  String get authenticatorAppLabel => 'Authenticator app';

  @override
  String get appLockPasskeyLabel => 'App Lock / Passkey';

  @override
  String get changePasswordLabel => 'Change Password';

  @override
  String get changePasswordSubtitle =>
      'Verify your current password and choose a new one';

  @override
  String get switchAccountUpper => 'SWITCH SIGNED-IN ACCOUNT';

  @override
  String get activeLabel => 'Active';

  @override
  String get cloudSyncTitle => 'Cloud Sync';

  @override
  String get autoSyncWhenOnline => 'Auto-sync when online';

  @override
  String get syncProfileSettingsLabel => 'Sync profile settings';

  @override
  String get syncProfileSettingsSubtitle =>
      'Share feature preferences across signed-in devices';

  @override
  String get settingsFeaturesUpper => 'SETTINGS · FEATURES';

  @override
  String get financeNewsFeedLabel => 'Finance News Feed';

  @override
  String get financeNewsFeedSubtitle =>
      'Show Indian finance headlines and safety alerts';

  @override
  String get syncWidgetDataNow => 'Sync Widget Data Now';

  @override
  String get syncSnapshotNow => 'Sync Snapshot Now';

  @override
  String get autoSyncWidgetsTitle => 'Auto-Sync Widgets';

  @override
  String get autoSyncWidgetsSubtitle =>
      'Push snapshots automatically whenever transactions, budgets, or cached rates update.';

  @override
  String get lastSyncedLabel => 'Last Synced';

  @override
  String get marketWatchSymbolsTitle => 'Market Watch Widget Symbols';

  @override
  String get marketWatchSymbolsSubtitle =>
      'Choose up to 4 cached market rates shown on your Live Market Rates widget.';

  @override
  String get quickActionDeepLinksTitle => 'Quick-Action Deep Links';

  @override
  String get quickActionDeepLinksSubtitle =>
      'Tap any shortcut to preview how home-screen widgets and the Windows tray launch screens.';

  @override
  String get customizeAppearanceTitle => 'Customize Appearance';

  @override
  String get customizeMarketChart => 'Customize Market Chart';

  @override
  String get visibleZoomWindowBars => 'Visible Zoom Window (Bars)';

  @override
  String get showVolumeBars => 'Show Volume histogram bars';

  @override
  String get showGridlinesGuides => 'Show Gridlines & Vertical time guides';

  @override
  String get hollowBullishCandles => 'Hollow bullish candles';

  @override
  String get floatingOhlcvHud => 'Floating OHLCV crosshair HUD';

  @override
  String get dashedAvgBaseline => 'Dashed average price baseline (Line)';

  @override
  String get gradientAreaShading => 'Gradient area shading (Line)';

  @override
  String get tradingIndicatorsTitle => 'Trading Indicators';

  @override
  String get priceOverlaysLabel => 'Price Overlays';

  @override
  String get momentumOscillatorsLabel => 'Momentum Oscillators';

  @override
  String get clearAllLabel => 'Clear all';

  @override
  String get marketChartsLiveCandles => 'Market Charts & Live Candles';

  @override
  String get visibleGraphsSeries => 'Visible Graphs & Series';

  @override
  String get addEtfLabel => 'Add ETF';

  @override
  String get selectStockLabel => 'Select a stock';

  @override
  String get addStockLabel => 'Add stock';

  @override
  String get range1Day => '1 day';

  @override
  String get range30Days => '30 days';

  @override
  String get range90Days => '90 days';

  @override
  String get range6Months => '6 months';

  @override
  String get range1Year => '1 year';

  @override
  String get rangeAllHistory => 'All history';

  @override
  String get customWatchlistEmpty => 'Your custom stock watchlist is empty.';

  @override
  String get addFirstStock => 'Add your first stock';

  @override
  String get dailyBenchmarkNotice =>
      'Daily benchmark feed publishes a daily settlement rate (no intraday O/H/L).';

  @override
  String get monthlyAverageLabel => 'Monthly average';

  @override
  String get noMonthlyAveragesRange =>
      'No monthly averages available for this range.';

  @override
  String get notEnoughPriceRecords =>
      'Not enough price records to calculate movement.';

  @override
  String get weeklyAverageLabel => 'Weekly average';

  @override
  String get noWeeklyAverages => 'No weekly averages available.';

  @override
  String get priceDistributionHistogram => 'Price distribution (histogram)';

  @override
  String get copperSyncingLabel => 'Copper: syncing…';

  @override
  String get notEnoughAlignedHistory =>
      'Not enough aligned history to compare assets yet.';

  @override
  String get notEnoughAlignedGoldPurity =>
      'Not enough aligned Gold purity data.';

  @override
  String get chooseVisibleGraphsTooltip => 'Choose visible graphs and series';

  @override
  String get refreshChartDataTooltip => 'Refresh chart data';

  @override
  String get removeSelectedStockTooltip => 'Remove selected stock';

  @override
  String get chooseReportSections => 'Choose Report Sections';

  @override
  String get chooseReportSectionsHint =>
      'Select the charts and summary tables to render on screen and include in your PDF export.';

  @override
  String get viewAnalysisLabel => 'View Analysis';

  @override
  String get customizeChartsPdfReport => 'Customize Charts & PDF Report';

  @override
  String get timePeriodGrouping => 'Time Period Grouping';

  @override
  String get topMerchantsLimit => 'Top Merchants Limit';

  @override
  String get donutRingStyleLabel => 'Donut ring style (off = full Pie)';

  @override
  String get showAxisGridlinesLabel => 'Show axis gridlines & rupee scales';

  @override
  String get showAvgBenchmarkLine => 'Show average benchmark line';

  @override
  String get includeExecutiveInsights => 'Include Executive Insights box';

  @override
  String get includeWeekdayChart => 'Include Day-of-Week Outflow chart';

  @override
  String get includeTop10Largest => 'Include Top 10 Largest Transactions';

  @override
  String get exportDetailedPdfReport => 'Export Detailed PDF Report';

  @override
  String get openPrintPdf => 'Open / Print PDF';

  @override
  String get savePdfFile => 'Save PDF File';

  @override
  String get statementAnalysisStandalone => 'Statement Analysis';

  @override
  String get exportAsPdf => 'Export as PDF';

  @override
  String get readOnlyDbUntouched => 'Read-only • DB untouched';

  @override
  String get noTransactionsToPlot => 'No transactions to plot.';

  @override
  String get noDataToPlot => 'No data to plot.';

  @override
  String get noDebitCategories => 'No debit categories present.';

  @override
  String get noDataAvailable => 'No data available.';

  @override
  String get noMerchantRows => 'No merchant rows available.';

  @override
  String get merchantCol => 'Merchant';

  @override
  String get typeCol => 'Type';

  @override
  String get txnsCol => 'Txns';

  @override
  String get totalCol => 'Total';

  @override
  String get dateCol => 'Date';

  @override
  String get titleCol => 'Title';

  @override
  String get amountCol => 'Amount';

  @override
  String get customizeChartsBinsTooltip => 'Customize charts & bins';

  @override
  String get chooseReportSectionsTooltip => 'Choose report sections';

  @override
  String get enterValidPositiveAmount =>
      'Please enter a valid positive amount.';

  @override
  String get chooseDifferentAccounts =>
      'Choose two different accounts or cards for transfer.';

  @override
  String get transferHandlerUnavailable =>
      'Account transfer handler unavailable.';

  @override
  String get enterDescriptionError => 'Please enter a description.';

  @override
  String get enterEmergencyReasonError =>
      'Please enter the mandatory emergency reason.';

  @override
  String get emergencyHandlerUnavailable => 'Emergency handler unavailable.';

  @override
  String get createTwoAccountsTransfer =>
      'Create at least two accounts or cards to record a transfer.';

  @override
  String get removeBillTooltip => 'Remove bill';

  @override
  String get savedLabel => 'Saved';

  @override
  String get emergencyRequiredFieldsError =>
      'Enter a description, valid amount and emergency reason.';

  @override
  String get reviewLabel => 'Review';

  @override
  String get enterValidTransferAmount => 'Enter a valid transfer amount.';

  @override
  String get selectDifferentAccountsError =>
      'Select two different accounts to transfer between.';

  @override
  String get closeAddTransactionTooltip => 'Close Add Transaction';

  @override
  String get fromAccountCard => 'From Account / Card';

  @override
  String get swapAccountsTooltip => 'Swap accounts';

  @override
  String get toAccountCard => 'To Account / Card';

  @override
  String get amountInrLabel => 'Amount (₹)';

  @override
  String get noteOptionalLabel => 'Note (Optional)';

  @override
  String get transferNoteHint =>
      'e.g. ATM withdrawal, UPI top-up, Card payment';

  @override
  String get descriptionLabel => 'Description';

  @override
  String get txDescriptionHint => 'e.g. Lunch, Salary, Travel';

  @override
  String get accountCardLabel => 'Account / Card';

  @override
  String get paymentChannelLabel => 'Payment Channel';

  @override
  String get emergencyReasonRequired => 'Emergency Reason (Required)';

  @override
  String get emergencyReasonHint =>
      'e.g. Medical checkup (excluded from regular budgets)';

  @override
  String get paymentDescriptionLabel => 'Payment description';

  @override
  String get hospitalBillHint => 'e.g. Hospital bill';

  @override
  String get paymentMethodLabel => 'Payment method';

  @override
  String get whyEmergencyRequired => 'Why is this an emergency? (Required)';

  @override
  String get enterBriefReasonHint => 'Enter a brief reason';

  @override
  String get fromLabel => 'From';

  @override
  String get toLabel => 'To';

  @override
  String get referenceInterestRateTitle => 'Reference Interest Rate (% p.a.)';

  @override
  String get saveRateLabel => 'Save Rate';

  @override
  String get refundReceivedQuestion => 'Refund Received?';

  @override
  String get refundReceivedHint =>
      'Enable to enter actual refund date and amount';

  @override
  String get alsoRecordRefundAccount =>
      'Also record actual refund into an account';

  @override
  String get alsoRecordRefundHint =>
      'Optional: adds an Income entry to update account balance';

  @override
  String get refundTrackerTitle => 'Refund Tracker';

  @override
  String get refundTrackerSubtitle =>
      'Monitor blocked refunds, days held, opportunity interest & recovery difference.';

  @override
  String get addRefundLabel => 'Add Refund';

  @override
  String get fetchPublicRateLabel => 'Fetch Public Rate';

  @override
  String get editRateLabel => 'Edit Rate';

  @override
  String get noRefundEntriesYet => 'No Refund Entries Yet';

  @override
  String get duplicateBadge => 'Duplicate';

  @override
  String get overdueBadge => 'Overdue';

  @override
  String get markReceivedLabel => 'Mark Received';

  @override
  String get annualInterestRateLabel => 'Annual Interest Rate (%)';

  @override
  String get sourceMerchantBankLabel => 'Source / Merchant / Bank';

  @override
  String get refundSourceHint => 'e.g. IRCTC, Amazon, HDFC UPI Double Debit';

  @override
  String get reasonLabel => 'Reason';

  @override
  String get refundReasonHint =>
      'e.g. Double deduction on server timeout / order cancelled';

  @override
  String get interestRatePaLabel => 'Interest Rate (% p.a.)';

  @override
  String get dateMoneyBlockedLabel => 'Date Money Deducted / Blocked';

  @override
  String get dateReceivedLabel => 'Date Received';

  @override
  String get creditToAccountCard => 'Credit To Account / Card';

  @override
  String get notesReferenceIdOptional => 'Notes / Reference ID (optional)';

  @override
  String get savedDeviceCloudUnavailable =>
      'Saved on this device; cloud settings sync is unavailable.';

  @override
  String get couldNotUpdateNewsSettings =>
      'Could not update Finance News settings.';

  @override
  String get cloudProfileSyncUnavailable =>
      'Cloud profile settings could not sync right now.';

  @override
  String get couldNotUpdateProfileSync =>
      'Could not update profile sync settings.';

  @override
  String get couldNotUpdateAutoSync => 'Could not update auto-sync settings.';

  @override
  String get helpLegalUpper => 'HELP & LEGAL';

  @override
  String get feedbackFeatureRequests => 'Feedback & Feature Requests';

  @override
  String get feedbackFeatureRequestsSubtitle =>
      'Send a private note to the developer';

  @override
  String get termsRiskDisclosure => 'Terms & Risk Disclosure';

  @override
  String get termsRiskDisclosureSubtitle =>
      'Beta notice, risks, and terms of use';

  @override
  String get addAnotherAccount => 'Add another account';

  @override
  String get addAnotherAccountSubtitle =>
      'Add existing account or create a new isolated profile';

  @override
  String get logOutLabel => 'Log out';

  @override
  String get logOutSubtitle =>
      'Sign out safely while preserving your account vault on disk';

  @override
  String get deleteAccountLabel => 'Delete Account';

  @override
  String get deleteAccountSubtitle =>
      'Permanently delete this profile, credentials & account vault folder';

  @override
  String get couldNotDeleteAccount =>
      'Could not delete this account. Please try again.';

  @override
  String get fullNameLabel => 'Full Name';

  @override
  String get ageLabel => 'Age';

  @override
  String get occupationLabel => 'Occupation';

  @override
  String get emailIdLabel => 'Email ID';

  @override
  String get goalNotesOptional => 'Goal / Notes (Optional)';

  @override
  String get calcPositiveAmountFirst => 'Calculate a positive amount first.';

  @override
  String get labelCalculationTitle => 'Label Calculation';

  @override
  String get smartCalculatorLabel => 'Smart Calculator';

  @override
  String get useInTransactionLabel => 'Use in Transaction';

  @override
  String get liveCurrencyExchanger => 'Live Currency Exchanger';

  @override
  String get favoriteCurrenciesLabel => 'Favorite Currencies';

  @override
  String get addGstLabel => 'Add GST';

  @override
  String get removeGstLabel => 'Remove GST';

  @override
  String get unitConverterLabel => 'Unit Converter';

  @override
  String get clearLabel => 'Clear';

  @override
  String get optionalLabelHint => 'Optional label (e.g., Hostel rent)';

  @override
  String get calculatorModeTooltip => 'Calculator mode';

  @override
  String get refreshRatesTooltip => 'Refresh rates';

  @override
  String get swapCurrenciesTooltip => 'Swap currencies';

  @override
  String get unitLabel => 'Unit';

  @override
  String get customGstPercent => 'Custom GST %';

  @override
  String get addOrEditLabelTooltip => 'Add or edit label';

  @override
  String get sidebarExpandTooltip => 'Expand sidebar';

  @override
  String get sidebarSmartWealthSuite => 'SMART WEALTH SUITE';

  @override
  String get sidebarSearchTooltip => 'Search anywhere in MyMoney';

  @override
  String get sidebarSearchHint => 'Search app...';

  @override
  String get sidebarClearSearchTooltip => 'Clear search';

  @override
  String get sidebarTabColorsTooltip => 'Tab Colours & Picker';

  @override
  String get sidebarTabColorsStudioTooltip => 'Tab Colour Studio & Picker';

  @override
  String get sidebarTabColorsReady => 'MyMoney • Tab Colours Ready';

  @override
  String get sidebarAddTransactionTooltip => 'Add Transaction';

  @override
  String get sidebarTransferFundsTooltip => 'Transfer Funds';

  @override
  String get sidebarRecordEmergencyTooltip => 'Record Emergency Spend';

  @override
  String get sidebarImportStatementTooltip =>
      'Import Statement (PDF / Excel / CSV)';

  @override
  String get sidebarNoLocalMatches => 'No local matches';

  @override
  String get sidebarFullSearch => 'Full Search';

  @override
  String sidebarResultsCount(int count) {
    return 'RESULTS ($count)';
  }

  @override
  String get sidebarExpand => 'Expand';

  @override
  String get sidebarMenu => 'MENU';

  @override
  String get sidebarWorkspaceTools => 'WORKSPACE TOOLS';

  @override
  String get sidebarBudgetPlanner => 'Budget Planner';

  @override
  String get sidebarRefundsInterest => 'Refunds & Interest';

  @override
  String get sidebarAutopayReminders => 'Autopay Reminders';

  @override
  String get sidebarLiveMarkets => 'Live Markets';

  @override
  String get sidebarGstBills => 'GST & Bills';

  @override
  String get sidebarTrashRecovery => 'Trash & Recovery';

  @override
  String get sidebarWorkspaceAccordion => 'WORKSPACE ACCORDION';

  @override
  String get calculatorModeCalculator => 'Calculator';

  @override
  String get calculatorModeCurrency => 'Currency';

  @override
  String get calculatorModeEmi => 'EMI';

  @override
  String get calculatorModeSip => 'SIP';

  @override
  String get calculatorModeGst => 'GST';

  @override
  String get calculatorModeSplit => 'Split';

  @override
  String get calculatorModeUnits => 'Units';

  @override
  String get calculatorModeHistory => 'History';

  @override
  String get loanCalculatorLabel => 'Loan Calculator';

  @override
  String get calcInvalidExpression => 'Invalid expression';

  @override
  String get calcErrorEmptyExpression => 'Empty expression';

  @override
  String get calcErrorUnexpectedSyntax => 'Unexpected syntax';

  @override
  String get calcErrorMathError => 'Math error';

  @override
  String get calcErrorInvalidNumber => 'Invalid number';

  @override
  String calcErrorUnknownToken(String token) {
    return 'Unknown token: $token';
  }

  @override
  String calcErrorUnsupportedSymbol(String symbol) {
    return 'Unsupported symbol: $symbol';
  }

  @override
  String get calcErrorDivisionByZero => 'Cannot divide by zero';

  @override
  String get calcErrorIncompleteExpression => 'Incomplete expression';

  @override
  String get calcErrorMissingBracket => 'Missing closing bracket';

  @override
  String calcErrorUnexpectedToken(String token) {
    return 'Unexpected token: $token';
  }

  @override
  String get calcErrorUndefined => 'Undefined';

  @override
  String get calcErrorInvalidDomain => 'Invalid domain';

  @override
  String calcErrorUnknownFunction(String name) {
    return 'Unknown function: $name';
  }

  @override
  String get calcErrorFactorialWholeNumber => 'Factorial needs a whole number';

  @override
  String get calcErrorOverflow => 'Overflow';

  @override
  String calcCopiedToClipboard(String amount) {
    return 'Copied $amount to clipboard.';
  }

  @override
  String get calcScientificMode => 'Scientific';

  @override
  String get calcBasicMode => 'Basic';

  @override
  String calcAmountCurrency(String currency) {
    return 'Amount ($currency)';
  }

  @override
  String get calcRatesUnavailable =>
      'Rates unavailable (check internet or cached base).';

  @override
  String calcExchangeRate(String from, String rate, String to) {
    return '1 $from = $rate $to';
  }

  @override
  String calcCurrencyRateDelta(
    String percent,
    String absolute,
    String currency,
    int days,
  ) {
    return '$percent% ($absolute $currency) · ${days}D';
  }

  @override
  String calcLastUpdated(String date, String source) {
    return 'Last updated: $date · $source';
  }

  @override
  String get calcOfflineCache => 'Offline cache';

  @override
  String get calcLiveViaFrankfurter => 'Live via Frankfurter';

  @override
  String calcConvertedTitle(String amount, String currency) {
    return 'Converted $amount $currency';
  }

  @override
  String get calcDailyPayment => 'Daily Payment';

  @override
  String get calcWeeklyPayment => 'Weekly Payment';

  @override
  String get calcMonthlyEmi => 'Monthly EMI';

  @override
  String get calcYearlyPayment => 'Yearly Payment';

  @override
  String get calcEmiLoanCalculator => 'EMI / Loan Calculator';

  @override
  String calcLoanPrincipal(String currency) {
    return 'Loan Principal ($currency)';
  }

  @override
  String get calcAnnualInterestRate => 'Annual Interest Rate (%)';

  @override
  String calcTenure(String unit) {
    return 'Tenure ($unit)';
  }

  @override
  String get calcTotalInterest => 'Total Interest';

  @override
  String get calcTotalPayment => 'Total Payment';

  @override
  String calcUseInTransaction(String label) {
    return 'Use $label in Transaction';
  }

  @override
  String calcLoanTitle(String label) {
    return 'Loan $label';
  }

  @override
  String get calcSipCompoundCalculator => 'SIP / Compound Calculator';

  @override
  String calcMonthlyInvestment(String currency) {
    return 'Monthly Investment ($currency)';
  }

  @override
  String get calcExpectedAnnualReturn => 'Expected Annual Return (%)';

  @override
  String calcTimePeriod(String unit) {
    return 'Time Period ($unit)';
  }

  @override
  String get calcTotalInvested => 'Total Invested';

  @override
  String get calcEstimatedReturns => 'Est. Returns';

  @override
  String get calcEstimatedValue => 'Estimated Value';

  @override
  String get calcUseMonthlySipInTransaction => 'Use Monthly SIP in Transaction';

  @override
  String get calcMonthlySipTitle => 'Monthly SIP';

  @override
  String get calcGstStackedDiscount => 'GST & Stacked Discount';

  @override
  String get calcGstRateExamples => 'e.g., 0.25, 2.5, 3, 7.5';

  @override
  String calcDiscountNumber(int count) {
    return 'Discount $count (%)';
  }

  @override
  String get calcTaxableValue => 'Taxable Value';

  @override
  String calcGstAtRate(String rate) {
    return 'GST ($rate%)';
  }

  @override
  String get calcFinalTotal => 'Final Total';

  @override
  String get calcUseTotalInTransaction => 'Use Total in Transaction';

  @override
  String get calcPurchaseIncludingGst => 'Purchase (incl. GST)';

  @override
  String get calcSplitBillTip => 'Split Bill & Tip';

  @override
  String get calcPeopleLabel => 'People: ';

  @override
  String get calcNoTip => 'No tip';

  @override
  String calcTipPercent(int percent) {
    return '+$percent% tip';
  }

  @override
  String calcTotalBill(String currency) {
    return 'Total Bill ($currency)';
  }

  @override
  String get calcTipAmount => 'Tip Amount';

  @override
  String get calcGrandTotal => 'Grand Total';

  @override
  String get calcPerPerson => 'Per Person';

  @override
  String get calcAddMyShare => 'Add my share';

  @override
  String get calcSplitBillShareTitle => 'Split bill share';

  @override
  String get calcValueLabel => 'Value';

  @override
  String get calcHistoryEmptyState =>
      'Your saved calculations will appear here. Press = in the Calculator tab to save entries with optional labels.';

  @override
  String calcHistoryTapeCount(int count) {
    return 'Smart History Tape ($count)';
  }

  @override
  String get calcUnitCategoryLength => 'Length';

  @override
  String get calcUnitCategoryWeight => 'Weight';

  @override
  String get calcUnitCategoryArea => 'Area';

  @override
  String get calcUnitCategoryData => 'Data';

  @override
  String get calcUnitCategoryTime => 'Time';

  @override
  String get calcUnitCategoryTemperature => 'Temperature';

  @override
  String get durationDays => 'Days';

  @override
  String get durationWeeks => 'Weeks';

  @override
  String get durationMonths => 'Months';

  @override
  String get durationYears => 'Years';

  @override
  String get calcUnitMillimeter => 'Millimeter';

  @override
  String get calcUnitCentimeter => 'Centimeter';

  @override
  String get calcUnitMeter => 'Meter';

  @override
  String get calcUnitKilometer => 'Kilometer';

  @override
  String get calcUnitInch => 'Inch';

  @override
  String get calcUnitFoot => 'Foot';

  @override
  String get calcUnitYard => 'Yard';

  @override
  String get calcUnitMile => 'Mile';

  @override
  String get calcUnitMilligram => 'Milligram';

  @override
  String get calcUnitGram => 'Gram';

  @override
  String get calcUnitKilogram => 'Kilogram';

  @override
  String get calcUnitMetricTon => 'Metric Ton';

  @override
  String get calcUnitOunce => 'Ounce';

  @override
  String get calcUnitPound => 'Pound';

  @override
  String get calcUnitSquareMeter => 'Square Meter';

  @override
  String get calcUnitSquareFoot => 'Square Foot';

  @override
  String get calcUnitSquareKm => 'Square Km';

  @override
  String get calcUnitAcre => 'Acre';

  @override
  String get calcUnitHectare => 'Hectare';

  @override
  String get calcUnitByte => 'Byte';

  @override
  String get calcUnitKilobyte => 'Kilobyte';

  @override
  String get calcUnitMegabyte => 'Megabyte';

  @override
  String get calcUnitGigabyte => 'Gigabyte';

  @override
  String get calcUnitTerabyte => 'Terabyte';

  @override
  String get calcUnitSecond => 'Second';

  @override
  String get calcUnitMinute => 'Minute';

  @override
  String get calcUnitHour => 'Hour';

  @override
  String get calcUnitCelsius => 'Celsius';

  @override
  String get calcUnitFahrenheit => 'Fahrenheit';

  @override
  String get calcUnitKelvin => 'Kelvin';

  @override
  String get accountAddTitle => 'Add another account';

  @override
  String get accountAddDescription =>
      'Switch between your personal money profiles without losing your current session or data.';

  @override
  String get accountAddExistingTitle => 'Add existing account';

  @override
  String get accountAddExistingDescription =>
      'Sign in to another profile and keep this session active';

  @override
  String get accountCreateNewTitle => 'Create a new account';

  @override
  String get accountCreateNewDescription =>
      'Set up a fresh profile with private data and email verification';

  @override
  String accountLogoutQuestion(String username) {
    return 'Log out of @$username?';
  }

  @override
  String get accountLogoutDescription =>
      'Your financial records, investments, balances, and custom theme will stay safely saved in your personal account folder. You can sign back in anytime to resume right where you left off.';

  @override
  String accountSwitchTo(String username) {
    return 'Switch to @$username';
  }

  @override
  String accountUnlockTitle(String username) {
    return 'Unlock @$username';
  }

  @override
  String get accountUnlockDescription =>
      'Enter the password for this account to switch safely.';

  @override
  String get accountPasswordLabel => 'Password';

  @override
  String get accountShowPassword => 'Show password';

  @override
  String get accountHidePassword => 'Hide password';

  @override
  String accountSwitchFailed(String error) {
    return 'Could not switch accounts: $error';
  }

  @override
  String get accountUnlocking => 'Unlocking...';

  @override
  String get accountUnlockButton => 'Unlock Account';

  @override
  String accountDeleteQuestion(String username) {
    return 'Delete @$username?';
  }

  @override
  String get accountDeleteDescription =>
      'This permanently deletes ONLY this user profile, saved preferences, and dedicated account vault folder. Other accounts on this device will not be affected. This cannot be undone.';

  @override
  String accountDeleteConfirmationHint(String username) {
    return 'Type DELETE or $username';
  }

  @override
  String get accountReenterPassword => 'Re-enter your Password';

  @override
  String get accountDeletePermanently => 'Delete Permanently';

  @override
  String get noExactMatchesMyMoney => 'No exact matches in MyMoney.';

  @override
  String get globalSearchHint =>
      'Search transactions, stocks, budgets, refunds, themes...';

  @override
  String get clearSearchTooltip => 'Clear search';

  @override
  String get iLentLabel => 'I Lent';

  @override
  String get iBorrowedLabel => 'I Borrowed';

  @override
  String get noInterestLabel => 'No Interest';

  @override
  String get simpleInterestLabel => 'Simple Interest';

  @override
  String get compoundInterestAnnual => 'Compound Interest (Annual)';

  @override
  String get remindBeforeDueDate => 'Remind me before due date:';

  @override
  String get recordLabel => 'Record';

  @override
  String get newIouLabel => 'New IOU';

  @override
  String get noLentBorrowedYet => 'No Lent or Borrowed entries yet';

  @override
  String get repayLabel => 'Repay';

  @override
  String get loanAmortizationTitle => 'Local Loan Amortization Calculator';

  @override
  String get paymentCol => 'Payment';

  @override
  String get principalCol => 'Principal';

  @override
  String get interestCol => 'Interest';

  @override
  String get balanceCol => 'Balance';

  @override
  String get personCounterpartyLabel => 'Person / Counterparty';

  @override
  String get personNameHint => 'e.g. Rahul Sharma';

  @override
  String get principalAmountInr => 'Principal Amount (₹)';

  @override
  String get interestTypeOptional => 'Interest Type (Optional)';

  @override
  String get clearDueDateTooltip => 'Clear due date';

  @override
  String get customReminderDaysLabel => 'Custom reminder days before due date';

  @override
  String get notesOptionalLabel => 'Notes (Optional)';

  @override
  String get repaymentAmountInr => 'Repayment Amount (₹)';

  @override
  String get deleteEntryTooltip => 'Delete entry';

  @override
  String get loanPrincipalInr => 'Loan Principal (₹)';

  @override
  String get annualRatePercent => 'Annual Rate (%)';

  @override
  String get widgetStyleSavedSynced => 'Widget style saved and synced.';

  @override
  String get galleryImageSelected =>
      'Gallery image selected. Preview updated for this session.';

  @override
  String get couldNotOpenGallery => 'Could not open the photo gallery.';

  @override
  String get keepOneMarketSymbol => 'Keep at least 1 market symbol selected.';

  @override
  String get maxFourMarketSymbols => 'Widgets display up to 4 market symbols.';

  @override
  String get widgetsRefreshedLatest => 'Widgets refreshed with latest data.';

  @override
  String get addToIosHomeScreen => 'Add to iOS Home Screen';

  @override
  String get iosPinRestrictionNotice =>
      'Apple restricts apps from pinning widgets automatically. Follow these 3 quick steps:';

  @override
  String get quickBalanceWidgetName => 'Quick Balance (Cash + Card + UPI)';

  @override
  String get monthlySummaryWidgetName => 'Monthly Summary';

  @override
  String get liveMarketRatesWidgetName => 'Live Market Rates';

  @override
  String get customizeAppearanceDesc =>
      'Pick colors, background style, and what appears on your home-screen widgets.';

  @override
  String get colorThemeLabel => 'Color Theme';

  @override
  String get visualBackgroundLabel => 'Visual Background';

  @override
  String get galleryPhotoLabel => 'Gallery Photo';

  @override
  String get hideBalanceByDefault => 'Hide balance by default';

  @override
  String get hideBalanceByDefaultHint =>
      'Tap the eye icon right on the widget to reveal or hide';

  @override
  String get showMonthlySummaryLabel => 'Show monthly summary';

  @override
  String get showQuickActionButtons => 'Show quick action buttons';

  @override
  String get liveWidgetPreviewTitle => 'MyMoney Live Widget Preview';

  @override
  String get totalBalanceBreakdownLabel => 'Total Balance (Cash + Card + UPI)';

  @override
  String get includedAcrossPlatforms => 'Included Across Platforms';

  @override
  String get widgetTypeLabel => 'Widget Type';

  @override
  String chartCacheReadError(String error) {
    return 'Could not read saved chart data: $error';
  }

  @override
  String marketTickerAlreadyTracked(String ticker) {
    return '$ticker is already in your list.';
  }

  @override
  String marketAddInstrumentError(String instrument, String error) {
    return 'Could not add $instrument: $error';
  }

  @override
  String get marketProviderServerError =>
      'Data provider returned HTTP 500. Showing saved data; try refresh later.';

  @override
  String get marketProviderUnavailable =>
      'Data provider temporarily unavailable. Showing saved data; try again later.';

  @override
  String marketProviderRefreshError(String error) {
    return 'Could not refresh the provider. Showing saved data where available. $error';
  }

  @override
  String get marketAllInRange => 'All in range';

  @override
  String marketLastBars(int count) {
    return 'Last $count';
  }

  @override
  String refundPreviewDaysBlocked(int count) {
    return 'Live Opportunity Cost Preview ($count days blocked)';
  }

  @override
  String refundPreviewInterestAndExpected(String interest, String expected) {
    return 'Est. bank interest: $interest • Final expected: $expected';
  }

  @override
  String refundDeleteError(String error) {
    return 'Could not delete refund entry: $error';
  }

  @override
  String refundRestoreError(String error) {
    return 'Could not restore refund entry: $error';
  }

  @override
  String refundFilterAllCount(int count) {
    return 'All ($count)';
  }

  @override
  String refundFilterDuplicatesCount(int count) {
    return 'Duplicates ($count)';
  }

  @override
  String refundFilterPendingCount(int count) {
    return 'Pending ($count)';
  }

  @override
  String refundFilterReceivedCount(int count) {
    return 'Received ($count)';
  }

  @override
  String refundFilterOverdueCount(int count) {
    return 'Overdue ($count)';
  }

  @override
  String refundUndoDeleted(String source) {
    return '\"$source\" deleted';
  }

  @override
  String statementHistogramBins(int count) {
    return '$count bins';
  }

  @override
  String statementTopMerchants(int count) {
    return 'Top $count';
  }

  @override
  String statementPdfOpened(String name) {
    return 'Opened $name in system PDF viewer';
  }

  @override
  String statementPdfSaved(String location) {
    return 'PDF report saved: $location';
  }

  @override
  String statementPdfExportError(String error) {
    return 'Could not export PDF: $error';
  }

  @override
  String transactionSaveError(String error) {
    return 'Could not save transaction: $error';
  }

  @override
  String transferSaveError(String error) {
    return 'Could not save transfer: $error';
  }

  @override
  String emergencyPaymentSaveError(String error) {
    return 'Could not save emergency payment: $error';
  }

  @override
  String transferCompleteError(String error) {
    return 'Could not complete transfer: $error';
  }

  @override
  String emergencyConfirmDetails(String action, String amount, String reason) {
    return '$action ₹$amount as an emergency payment?\n\nReason: $reason';
  }

  @override
  String get investmentNoActiveAccount => 'No active money account was found.';

  @override
  String get investmentCouldNotLoad => 'Could not load investment data.';

  @override
  String get clearInvestmentSearchTooltip => 'Clear investment search';

  @override
  String get portfolioCostValueTitle => 'Portfolio Cost vs Value';

  @override
  String get portfolioCostValueSubtitle =>
      'Compare invested cost and latest value per asset • Zoomable';

  @override
  String get moveToTrashTooltip => 'Move to Trash';

  @override
  String get assetTypeLabel => 'Asset type';

  @override
  String get goldPurityLabel => 'Gold purity';

  @override
  String get selectHoldingLabel => 'Select holding';

  @override
  String get schemeOrFundNameLabel => 'Scheme / Mutual Fund name';

  @override
  String get assetNameLabel => 'Asset name';

  @override
  String get stockSymbolLabel => 'Stock symbol (Groww live & historical)';

  @override
  String get mfSchemeCodeLabel => 'AMFI scheme code (optional)';

  @override
  String get etfTickerSymbolLabel => 'ETF / Ticker symbol (optional)';

  @override
  String get optionalSymbolLabel => 'Symbol (optional)';

  @override
  String get quantityUnitLabel => 'Quantity unit';

  @override
  String get gramUnit => 'Gram';

  @override
  String get kilogramUnit => 'Kilogram';

  @override
  String get shareUnit => 'Share';

  @override
  String get genericUnit => 'Unit';

  @override
  String get amountInvestedLabel => 'Amount invested (₹)';

  @override
  String get quantityLabel => 'Quantity';

  @override
  String get validRateError => 'Enter a valid rate';

  @override
  String get moneyAccountLabel => 'Money account';

  @override
  String get transactionDateLabel => 'Transaction date';

  @override
  String get confirmSaleLabel => 'Confirm Sale';

  @override
  String get confirmPurchaseLabel => 'Confirm Purchase';

  @override
  String get investmentRefreshMarketPrices => 'Refresh saved market prices';

  @override
  String get investmentRefreshSuccess =>
      'Market prices refreshed successfully.';

  @override
  String get investmentRefreshFallback =>
      'Could not refresh now. Showing the last saved market prices.';

  @override
  String get autopayScreenTitle => 'Auto-Debit Alerts';

  @override
  String get autopayScreenSubtitle =>
      'Track autopay dates & receive balance maintenance reminders ahead of each debit.';

  @override
  String get autopayAddButton => 'Add Autopay';

  @override
  String get autopayEmptyTitle => 'No Auto-Debit Mandates';

  @override
  String get autopayEmptyHint =>
      'Add subscriptions, SIPs, EMIs, or card autopays and choose 1 day, 2 days, or custom days advance alerts.';

  @override
  String get autopayRetry => 'Retry';

  @override
  String get feedbackNoExactMatches => 'No exact matches in MyMoney.';

  @override
  String refundLoadError(String error) {
    return 'Failed to load refund records: $error';
  }

  @override
  String marketStocksSubtitle(String symbol) {
    return 'Groww Live Stocks (NSE/BSE) • $symbol';
  }

  @override
  String marketEtfsSubtitle(String symbol) {
    return 'Groww Live ETFs • $symbol • ₹/unit';
  }

  @override
  String marketCopperSubtitle(String source) {
    return '$source + Frankfurter USD/INR • ₹/kg';
  }

  @override
  String get marketDefaultSubtitle =>
      'TrackLivePrice + Dharun IBJA daily benchmark • ₹/gram';

  @override
  String get searchHomeTitle => 'Home Overview';

  @override
  String get searchHomeSubtitle =>
      'Total balance, monthly income/expense, and quick actions';

  @override
  String get searchTransactionsTitle => 'Transactions & Filters';

  @override
  String get searchTransactionsSubtitle =>
      'Search all entries, filter by amount, card, category or date';

  @override
  String get searchAnalysisTitle => 'Analysis & Insights';

  @override
  String get searchAnalysisSubtitle =>
      'Bar, line, pie, histogram charts & card/account breakdown';

  @override
  String get searchBudgetsTitle => 'Budgets';

  @override
  String get searchBudgetsSubtitle =>
      'Spending limits and monthly budget tracking';

  @override
  String get searchEmergencyTitle => 'Emergency Payments';

  @override
  String get searchEmergencySubtitle =>
      'Urgent expenses excluded from regular budgets';

  @override
  String get searchRefundsTitle => 'Refund Tracker';

  @override
  String get searchRefundsSubtitle =>
      'Blocked refunds, days held, bank interest & shortfall math';

  @override
  String get searchAutopayTitle => 'Auto-Debit Alerts (Autopay)';

  @override
  String get searchAutopaySubtitle =>
      'Recurring mandates & minimum balance reminders';

  @override
  String get searchPortfolioTitle => 'Investment Portfolio';

  @override
  String get searchPortfolioSubtitle =>
      'Holdings, Gold, Silver, Stocks, Mutual Funds & Buy/Sell';

  @override
  String get searchMarketsTitle => 'Market Watch & Live Charts';

  @override
  String get searchMarketsSubtitle =>
      'Live Gold, Silver, Copper, Scrap, ETFs & Groww Stock candles';

  @override
  String get searchBullionTitle => 'Gold & Silver Live Rates';

  @override
  String get searchBullionSubtitle =>
      'Market Watch • Indian bullion & historical graphs';

  @override
  String get searchCopperTitle => 'Physical Copper & Scrap';

  @override
  String get searchCopperSubtitle =>
      'Market Watch • LME/INR copper & scrap prices';

  @override
  String get searchEtfsTitle => 'ETFs & Custom Stocks (Groww)';

  @override
  String get searchEtfsSubtitle =>
      'Market Watch • NIFTYBEES, GOLDBEES, TCS, RELIANCE & live lookup';

  @override
  String get searchAccountsTitle => 'Cards & Accounts Manager';

  @override
  String get searchAccountsSubtitle =>
      'Add & rename named Cash, Card & Bank/UPI accounts';

  @override
  String get searchStatementTitle => 'Bank Statement Import & PDF Analysis';

  @override
  String get searchStatementSubtitle =>
      'Smart-sort CSV, Excel (.xlsx) & PDF statements';

  @override
  String get searchSmsTitle => 'SMS & Notification Auto-Detect';

  @override
  String get searchSmsSubtitle =>
      'Configure Android SMS/UPI app listeners & auto-feed alerts';

  @override
  String get searchCardOffersTitle => 'Card Offers & Points Optimizer';

  @override
  String get searchCardOffersSubtitle =>
      'Discounts, lounge access, fee waivers & reward redemption';

  @override
  String get searchStudentOffersTitle => 'Student Offers & Discounts';

  @override
  String get searchStudentOffersSubtitle =>
      'Curated free software, AI tools, cloud & student deals';

  @override
  String get searchThemesTitle => 'Tab Colour Studio & Themes';

  @override
  String get searchThemesSubtitle =>
      'Full per-tab colour palette & HSV colour picker';

  @override
  String get statementSelectChartsDescription =>
      'Select the charts and summary tables to render on screen and include in your PDF export.';

  @override
  String get statementClearAll => 'Clear all';

  @override
  String get statementSelectAll => 'Select all';

  @override
  String get statementPeriodGrouping => 'Time Period Grouping';

  @override
  String get statementHistogramBrackets => 'Histogram Brackets';

  @override
  String get statementTopMerchantsLimit => 'Top Merchants Limit';

  @override
  String get statementNoPeriodBars => 'No period bars available.';

  @override
  String get statementNoCashflow => 'No cashflow trajectory available.';

  @override
  String get statementNoExpenseCategories =>
      'No expense categories found in statement.';

  @override
  String get statementNoHistogramBins => 'No bins available.';

  @override
  String get statementExecutiveInsightsTitle => 'Executive Financial Insights';

  @override
  String get statementExecutiveInsightsSubtitle =>
      'Key cashflow, merchant & spending patterns computed automatically from this file';

  @override
  String get statementWeekdayPatternTitle => 'Day-of-Week Outflow Pattern';

  @override
  String get statementWeekdayPatternSubtitle =>
      'Weekday vs weekend spending distribution (Mon – Sun) • Zoomable';

  @override
  String statementBracketTooltip(String value) {
    return 'Bracket ₹$value';
  }

  @override
  String statementLargestTransactionsTitle(int count) {
    return 'Top $count Largest Transactions';
  }

  @override
  String get statementLargestTransactionsSubtitle =>
      'Highest single-ticket inflows & outflows in statement';

  @override
  String get statementTopMerchantsTitle => 'Top merchants & payees';

  @override
  String statementTopMerchantsSubtitle(int count) {
    return 'Top merchants & payees ranked by total amount ($count shown)';
  }

  @override
  String get statementSectionIncomeExpenseTitle =>
      'Income vs. Expense Bar Chart';

  @override
  String get statementSectionIncomeExpenseSubtitle =>
      'Compare credits vs debits across customizable days, weeks, or months';

  @override
  String get statementSectionCashflowTitle =>
      'Cumulative Net Cashflow / Savings Line Graph';

  @override
  String get statementSectionCashflowSubtitle =>
      'Running net cashflow, peak/trough & savings trajectory';

  @override
  String get statementSectionCategoryTitle =>
      'Category-Wise Spending Donut / Pie Chart';

  @override
  String get statementSectionCategorySubtitle =>
      'Share of spending grouped by merchant category';

  @override
  String get statementSectionHistogramTitle =>
      'Transaction Amount Distribution Histogram';

  @override
  String get statementSectionHistogramSubtitle =>
      'Frequency distribution across configurable rupee brackets';

  @override
  String get statementSectionMerchantsTitle =>
      'Top Merchants / Transactions Summary Table';

  @override
  String get statementSectionMerchantsSubtitle =>
      'Ranked merchants, largest transactions & cashflow insights';

  @override
  String statementInsightTopCategory(
    String category,
    String percent,
    int count,
  ) {
    return 'Top expense category: $category ($percent% of spending across $count txns).';
  }

  @override
  String statementInsightHighestPayee(
    String merchant,
    int count,
    String amount,
  ) {
    return 'Highest spend payee: $merchant (${count}x, total Rs. $amount).';
  }

  @override
  String statementInsightPeakOutflow(String period, String amount) {
    return 'Peak outflow period: $period (Rs. $amount spent).';
  }

  @override
  String statementInsightWeekdayWeekend(
    String weekday,
    String weekend,
    String percent,
  ) {
    return 'Weekday vs Weekend spend: Rs. $weekday weekday vs Rs. $weekend weekend ($percent%).';
  }

  @override
  String statementInsightCoverage(String ratio, int days) {
    return 'Cashflow coverage ratio: ${ratio}x inflows over outflows over $days day(s).';
  }

  @override
  String statementPeriodSummary(
    String start,
    String end,
    int transactions,
    int incomeCount,
    int expenseCount,
    String fileType,
  ) {
    return 'Period: $start – $end • $transactions transactions ($incomeCount credits, $expenseCount debits) • $fileType';
  }

  @override
  String get statementTotalIncome => 'Total Income';

  @override
  String get statementTotalExpense => 'Total Expense';

  @override
  String get statementNetCashflow => 'Net Cashflow';

  @override
  String get statementSavingsRate => 'Savings Rate';

  @override
  String get statementAverageDailySpend => 'Avg Daily Spend';

  @override
  String get statementMedianAverageDebit => 'Median / Avg Debit';

  @override
  String get statementIncomeExpenseChartHint =>
      'Pinch, scroll wheel or use + / − to zoom; hover or tap any bar for exact breakdown';

  @override
  String statementCashflowPeakLow(String peak, String low) {
    return 'Peak $peak • Low $low';
  }

  @override
  String statementHistogramDistribution(int count) {
    return '$count-bracket transaction size distribution • Zoomable';
  }

  @override
  String get statementExportReady =>
      'Your customized standalone executive report (KPI grid, insights, Y-axis vector graphs, and merchant tables) is ready:';

  @override
  String get statementSaveDialogTitle => 'Save Statement Analysis Report';

  @override
  String get statementIncomeLegend => 'Income';

  @override
  String get statementExpenseLegend => 'Expense';

  @override
  String get statementOutflowLegend => 'Outflow';

  @override
  String get statementMarginLabel => 'margin';

  @override
  String get statementCumulativeLabel => 'Cumulative';

  @override
  String statementCategoryChartSummary(String total, int count) {
    return 'Pinch/scroll/tap slices • $total total spending across $count categories';
  }

  @override
  String statementCategorySelectionSummary(
    String category,
    String amount,
    String percent,
    int count,
    String average,
  ) {
    return '$category: $amount ($percent% • $count txns • avg $average)';
  }

  @override
  String get statementAllLabel => 'All';

  @override
  String autopayLoadError(String error) {
    return 'Failed to load auto-debit mandates: $error';
  }

  @override
  String get autopayFormAddTitle => 'Add Auto-Debit Mandate';

  @override
  String get autopayFormEditTitle => 'Edit Auto-Debit Mandate';

  @override
  String get autopayFormHint =>
      'Get reminded ahead of recurring debits so your linked card or account keeps enough balance.';

  @override
  String get autopayServiceName => 'Service / Mandate Name';

  @override
  String get autopayServiceNameHint =>
      'e.g. Netflix, SIP, Home WiFi, Credit Bill';

  @override
  String autopayAmountCurrency(String currency) {
    return 'Amount ($currency)';
  }

  @override
  String get autopayBillingCycle => 'Billing Cycle';

  @override
  String get autopayWeekly => 'Weekly';

  @override
  String get autopayMonthly => 'Monthly';

  @override
  String get autopayQuarterly => 'Quarterly';

  @override
  String get autopayYearly => 'Yearly';

  @override
  String get autopayNextDebitDate => 'Next Auto-Debit Date';

  @override
  String get autopayLinkedAccountCard => 'Linked Account / Card';

  @override
  String get autopayPaymentMode => 'Payment Mode';

  @override
  String get autopayCardMethod => 'Card';

  @override
  String get autopayCashMethod => 'Cash';

  @override
  String get autopayRemindBefore => 'Remind me before auto-debit';

  @override
  String get autopayOneDayBefore => '1 day before';

  @override
  String get autopayTwoDaysBefore => '2 days before';

  @override
  String get autopayCustomDays => 'Custom days';

  @override
  String get autopayCustomLeadTime => 'Custom alert lead time (days)';

  @override
  String get autopayCustomDaysHint => 'e.g. 3, 5, 7';

  @override
  String get autopayMandateValidation =>
      'Enter mandate name and a positive amount.';

  @override
  String get autopayDaysValidation =>
      'Alert days before must be between 0 and 60.';

  @override
  String get autopaySaveAlert => 'Save Auto-Debit Alert';

  @override
  String get autopayUpdateMandate => 'Update Mandate';

  @override
  String autopayDeleteError(String error) {
    return 'Could not delete auto-debit: $error';
  }

  @override
  String autopayUndoDeleted(String name) {
    return '\"$name\" deleted';
  }

  @override
  String get autopayActiveMandates => 'Active Mandates';

  @override
  String get autopayScheduledTotal => 'Scheduled Total';

  @override
  String get autopayDueAlertWindow => 'Due in Alert Window';

  @override
  String get autopayMinimumBalanceReminders =>
      'Minimum Balance Maintenance Reminders';

  @override
  String get autopayDueToday => 'Due today';

  @override
  String get autopayDueTomorrow => 'Due tomorrow';

  @override
  String get autopayPaused => 'Paused';

  @override
  String autopayInDays(int days) {
    return 'In $days days';
  }

  @override
  String autopayOverdueDays(int days) {
    return '${days}d overdue';
  }

  @override
  String autopayAlertDaysBefore(int days) {
    return 'Alert: $days days before';
  }

  @override
  String get autopayAlertDaysBeforeSingular => 'Alert: 1 day before';

  @override
  String autopayNextDebitSummary(String cycle, String date) {
    return '$cycle • Next debit $date';
  }

  @override
  String autopayAccountBalance(String name, String type, String balance) {
    return '$name ($type • Bal $balance)';
  }

  @override
  String get autopayActive => 'Active';

  @override
  String get autopayNextCycle => 'Next Cycle';

  @override
  String get autopayEdit => 'Edit';

  @override
  String get autopayDelete => 'Delete';

  @override
  String get autopayToday => 'today';

  @override
  String get autopayTomorrow => 'tomorrow';

  @override
  String autopayInDaysLower(int days) {
    return 'in $days days';
  }

  @override
  String autopayAlertReminder(
    String name,
    String amount,
    String when,
    String required,
    String account,
  ) {
    return '• $name ($amount) debits $when — maintain at least $required in $account.';
  }

  @override
  String autopayShortBalanceWarning(String balance, String shortfall) {
    return ' Current balance $balance is short by $shortfall!';
  }

  @override
  String get autopayAddTooltip => 'Add Autopay';

  @override
  String get statementCreditType => 'Credit';

  @override
  String get statementDebitType => 'Debit';

  @override
  String get statementSpendLabel => 'Spend';

  @override
  String get statementDebitsLabel => 'Debits';

  @override
  String get statementTransactionsLabel => 'Transactions';

  @override
  String get feedbackBugReport => 'Bug Report';

  @override
  String get feedbackFeatureRequest => 'Feature Request';

  @override
  String get feedbackUiUxSuggestion => 'UI/UX Suggestion';

  @override
  String get feedbackGeneralFeedback => 'General Feedback';

  @override
  String get feedbackSyncCategory => 'Sync';

  @override
  String get feedbackBalanceCategory => 'Balance';

  @override
  String get feedbackTransactionsCategory => 'Transactions';

  @override
  String get feedbackInvestmentsCategory => 'Investments';

  @override
  String get feedbackBillsCategory => 'Bills';

  @override
  String get feedbackAccountCategory => 'Account';

  @override
  String get feedbackOtherCategory => 'Other';

  @override
  String get feedbackTitle => 'Feedback & Feature Requests';

  @override
  String get feedbackHelpSupport => 'Help & Support';

  @override
  String get feedbackTab => 'Feedback';

  @override
  String get feedbackHeading => 'Help us make MyMoney better';

  @override
  String get feedbackPrivacyHint =>
      'Submissions are private to the development team and are stored securely.';

  @override
  String get feedbackTypeLabel => 'Feedback type';

  @override
  String get feedbackOptionalRating => 'Optional rating';

  @override
  String get feedbackOneStar => '1 star';

  @override
  String feedbackStarCount(int count) {
    return '$count stars';
  }

  @override
  String get feedbackClear => 'Clear';

  @override
  String get feedbackTitleLabel => 'Title';

  @override
  String get feedbackShortTitleValidation => 'Enter a short descriptive title.';

  @override
  String get feedbackDetailsLabel => 'Details';

  @override
  String get feedbackDetailsValidation =>
      'Please provide at least 10 characters.';

  @override
  String get feedbackAllowEmail => 'Allow follow-up by email';

  @override
  String get feedbackEmailIncludedHint =>
      'Your email is attached privately to this submission.';

  @override
  String get feedbackEmailExcludedHint => 'Your profile email is not included.';

  @override
  String get feedbackContactEmail => 'Contact email';

  @override
  String get feedbackEmailValidation => 'Enter a valid email address.';

  @override
  String get feedbackEmailPromptValidation =>
      'Enter a valid contact email or turn off email follow-up.';

  @override
  String get feedbackSubmitting => 'Submitting…';

  @override
  String get feedbackSubmitButton => 'Submit feedback';

  @override
  String get feedbackThankYouSnack => 'Thanks—your feedback was submitted.';

  @override
  String feedbackMaxIssuePoints(int count) {
    return 'You can add up to $count issue points per ticket.';
  }

  @override
  String feedbackImageTooLarge(String size) {
    return 'Choose an image that is $size or smaller.';
  }

  @override
  String get feedbackImageReadError => 'The selected image could not be read.';

  @override
  String get feedbackImagePickerError => 'Could not open the image picker.';

  @override
  String get feedbackNeedHelpHeading => 'Need help with MyMoney?';

  @override
  String feedbackSupportIntro(String email) {
    return 'List your issue in quick bullet points. We save your ticket securely and route it to $email.';
  }

  @override
  String get feedbackIssueCategory => 'Issue category';

  @override
  String get feedbackShortSubject => 'Short subject';

  @override
  String get feedbackSubjectHint => 'e.g., Balance mismatch after UPI transfer';

  @override
  String get feedbackSubjectValidation =>
      'Enter a brief subject (at least 3 characters).';

  @override
  String get feedbackIssueDetails => 'Issue details (bullet points)';

  @override
  String get feedbackAddPoint => 'Add another point';

  @override
  String get feedbackFirstBulletHint =>
      'Describe what happened or what you expected…';

  @override
  String get feedbackNextBulletHint =>
      'Add another detail or step to reproduce…';

  @override
  String get feedbackIssuePointValidation =>
      'Add at least one issue detail point.';

  @override
  String get feedbackRemovePoint => 'Remove point';

  @override
  String get feedbackNoSecretDiagnostics =>
      'Diagnostics attached automatically (no secrets)';

  @override
  String get feedbackLocalProfile => 'Local profile';

  @override
  String feedbackAccountVersionPlatform(
    String account,
    String version,
    String platform,
  ) {
    return 'Account: $account • Version: $version • Platform: $platform';
  }

  @override
  String get feedbackSendingTicket => 'Sending ticket…';

  @override
  String get feedbackSendSupportQuery => 'Send Help & Support Query';

  @override
  String feedbackAttachScreenshot(String size) {
    return 'Attach optional screenshot (max $size)';
  }

  @override
  String get feedbackRemoveImage => 'Remove image';

  @override
  String get feedbackSupportRequestLogged => 'Support Request Logged';

  @override
  String feedbackReferenceId(String reference) {
    return 'Ref: $reference';
  }

  @override
  String get feedbackOpenEmailApp => 'Open Email App';

  @override
  String get feedbackCopyQuery => 'Copy Query';

  @override
  String get feedbackDone => 'Done';

  @override
  String get feedbackConfirmationThankYou =>
      'Thank you for helping MyMoney improve.';

  @override
  String get feedbackConfirmationSent =>
      'Your submission was securely sent to the development team.';

  @override
  String feedbackSupportReady(String reference) {
    return 'Support request $reference ready.';
  }

  @override
  String feedbackEmailAppUnavailable(String email) {
    return 'Could not open email app. Copy the query or email $email.';
  }

  @override
  String feedbackEmailDirect(String email) {
    return 'Could not open email app. Email $email directly.';
  }

  @override
  String get feedbackCopiedToClipboard =>
      'Support details copied to clipboard.';

  @override
  String feedbackSupportEmailSent(String reference, String email) {
    return 'Support ticket $reference was saved and emailed to $email.';
  }

  @override
  String feedbackSupportSaved(String reference, String email) {
    return 'Support ticket $reference was saved. Contact $email if you need more help.';
  }

  @override
  String feedbackSupportNeedsEmail(String reference, String email) {
    return 'Ticket $reference is ready to send to $email using your email app.';
  }

  @override
  String get statementImportNoRead => 'Could not read the selected file.';

  @override
  String get statementNoTransactions => 'No Transactions Found';

  @override
  String statementNoValidRows(String fileName) {
    return 'No valid date and amount rows were detected in $fileName.';
  }

  @override
  String get statementWebScannedPdfTitle => 'Scanned PDF OCR Unavailable';

  @override
  String get statementWebScannedPdfHint =>
      'This PDF appears to be scanned or image-only (no selectable text), and browser OCR could not extract transactions right now (it may be offline, blocked by browser security, or low contrast). Download a text-selectable PDF, .xlsx, .xls, or .csv statement from your bank or UPI app, or import this scanned PDF using the MyMoney desktop or mobile app.';

  @override
  String get statementImportFileTooLarge =>
      'Statement file must be 20 MB or smaller.';

  @override
  String get statementImportError =>
      'Could not import statement. Check that the file is a supported PDF, Excel, or CSV statement and try again.';

  @override
  String get statementChooseMode => 'Choose Statement Mode';

  @override
  String statementImportStats(int count, String income, String expense) {
    return '$count transactions parsed • +₹$income in • −₹$expense out';
  }

  @override
  String get statementAutoFeedMode => 'Auto feed';

  @override
  String get statementAutoFeedModeDescription =>
      'Smart-sort categories, review duplicates, pick Cash / Card / UPI, and import directly into MyMoney.';

  @override
  String get statementAnalyseMode => 'Analyse';

  @override
  String get statementAnalyseModeDescription =>
      'Review smart-sorted categories, generate visual charts & export PDF without changing any balances.';

  @override
  String get statementDoNothingMode => 'Do nothing';

  @override
  String get statementDoNothingModeDescription =>
      'Close this file without importing transactions or running analysis.';

  @override
  String get statementReviewSmartCategories => 'Review Smart Categories';

  @override
  String statementAutoSortedCount(int count) {
    return '$count Auto-sorted';
  }

  @override
  String statementOtherCount(int count) {
    return '$count Other';
  }

  @override
  String get statementShowOnlyOther => 'Show Only \'Other\'';

  @override
  String get statementAllCategoriesAssigned =>
      'Every transaction has a specific category!';

  @override
  String statementTransactionsReadyForAnalysis(int count) {
    return '$count transactions ready for analysis';
  }

  @override
  String get statementContinueAnalyse => 'Continue to Analyse';

  @override
  String get statementReviewImport => 'Review Statement Import';

  @override
  String get statementDefaultAccount => 'Default account:';

  @override
  String statementParsedCount(int count) {
    return '$count Parsed';
  }

  @override
  String statementReviewOtherCount(int count) {
    return 'Review \'Other\' ($count)';
  }

  @override
  String statementNewCount(int count) {
    return '$count New';
  }

  @override
  String statementFlaggedDuplicatesCount(int count) {
    return '$count Flagged Duplicates';
  }

  @override
  String statementReplaceCount(int count) {
    return '$count Replace';
  }

  @override
  String statementSkippedCount(int count) {
    return '$count Skipped';
  }

  @override
  String get statementSkipAllDuplicates => 'Skip all duplicates';

  @override
  String get statementReplaceAllDuplicates => 'Replace all duplicates';

  @override
  String statementPossibleDuplicate(
    String match,
    String title,
    String date,
    String amount,
  ) {
    return 'Possible duplicate ($match): \"$title\" on $date (₹$amount)';
  }

  @override
  String get statementExactDateMatch => 'exact date';

  @override
  String get statementOneDayMatch => '±1 day match';

  @override
  String get statementSkip => 'Skip';

  @override
  String get statementImportAnyway => 'Import Anyway';

  @override
  String get statementReplaceExisting => 'Replace Existing';

  @override
  String statementSelectedToApply(int count) {
    return '$count selected to apply';
  }

  @override
  String statementNetBalanceEffect(String amount) {
    return 'Net balance effect: $amount';
  }

  @override
  String statementImportButton(int count) {
    return 'Import ($count)';
  }

  @override
  String statementImportedSummary(int inserted, int replaced) {
    return 'Imported $inserted new & replaced $replaced duplicate transaction(s).';
  }

  @override
  String statementImportRolledBack(String error) {
    return 'Import failed and rolled back: $error';
  }

  @override
  String get statementEditTransactionTitle => 'Edit Transaction Title';

  @override
  String get statementTitleMerchant => 'Title / Merchant';

  @override
  String get statementCategoryFood => 'Food';

  @override
  String get statementCategoryGroceries => 'Groceries';

  @override
  String get statementCategoryTravel => 'Travel';

  @override
  String get statementCategoryFuel => 'Fuel';

  @override
  String get statementCategoryShopping => 'Shopping';

  @override
  String get statementCategoryBills => 'Bills';

  @override
  String get statementCategorySubscriptions => 'Subscriptions';

  @override
  String get statementCategoryEntertainment => 'Entertainment';

  @override
  String get statementCategoryHealth => 'Health';

  @override
  String get statementCategoryEducation => 'Education';

  @override
  String get statementCategoryInvestment => 'Investment';

  @override
  String get statementCategorySalary => 'Salary';

  @override
  String get statementCategoryRefund => 'Refund';

  @override
  String get statementCategoryWork => 'Work';

  @override
  String get statementCategoryTransfer => 'Transfer';

  @override
  String get statementCategoryPersonal => 'Personal';

  @override
  String get statementCategoryOther => 'Other';

  @override
  String get statementOk => 'OK';

  @override
  String marketSelectedOhlcSummary(
    String date,
    String open,
    String high,
    String low,
    String close,
    String volume,
  ) {
    return '$date • O ₹$open H ₹$high L ₹$low C ₹$close$volume';
  }

  @override
  String marketSelectedPriceSummary(String date, String price, String unit) {
    return '$date • ₹$price / $unit';
  }

  @override
  String marketVolume(String volume) {
    return ' • Vol $volume';
  }

  @override
  String get marketUnitGram => 'gram';

  @override
  String get marketUnitKilogram => 'kg';

  @override
  String get marketUnitShare => 'share';

  @override
  String get marketUnit => 'unit';

  @override
  String get marketNoCopperSource => 'Copper benchmark source unavailable';

  @override
  String get marketCustomize => 'Customize';

  @override
  String marketLastCandles(int count) {
    return 'Last $count';
  }

  @override
  String get marketIndicators => 'Indicators';

  @override
  String marketIndicatorsCount(int count) {
    return 'Indicators ($count)';
  }

  @override
  String get marketAssetGold => 'Gold (IBJA)';

  @override
  String get marketAssetSilver => 'Silver (IBJA)';

  @override
  String get marketAssetCopper => 'Physical Copper (LME)';

  @override
  String get marketAssetEtfs => 'ETFs (Groww Live)';

  @override
  String get marketAssetStocks => 'Custom Stocks (Groww Live)';

  @override
  String get marketLoadingHistorical =>
      'Loading historical prices from the free data sources…';

  @override
  String marketNoSavedHistory(String asset) {
    return 'No saved $asset history is available for this range yet.';
  }

  @override
  String marketFeedUnavailable(String error) {
    return 'Feed unavailable and no saved records were found. $error';
  }

  @override
  String get marketNotEnoughGoldPurity =>
      'Not enough aligned Gold purity data.';

  @override
  String marketPurityIndex(int index) {
    return 'Purity Index ($index)';
  }

  @override
  String marketDatedPriceHistory(int count) {
    return 'Dated price history ($count records)';
  }

  @override
  String investmentSearchRates(String query) {
    return 'Search \"$query\" rates & graph in Market Watch';
  }

  @override
  String investmentMatchingHoldings(int matching, int total) {
    return '$matching of $total matching';
  }

  @override
  String get investmentPortfolioEmpty => 'Your portfolio is empty';

  @override
  String get investmentNoMatchingHoldings => 'No matching holdings';

  @override
  String get investmentAddFirst =>
      'Add your first investment using the Buy button.';

  @override
  String get investmentTryAnotherSearch =>
      'Try another search term or check Market Watch.';

  @override
  String get investmentActivityTitle => 'Investment Activity';

  @override
  String investmentEntriesCount(int count) {
    return '$count entries';
  }

  @override
  String investmentMatchingCount(int count) {
    return '$count matching';
  }

  @override
  String get investmentNoActivity => 'No investment activity yet';

  @override
  String get investmentNoMatchingActivity => 'No matching investment activity';

  @override
  String get investmentPurchasesAndSales =>
      'Your purchases and sales will appear here.';

  @override
  String get investmentClearOrAdjustSearch =>
      'Clear or adjust your search query.';

  @override
  String get investmentValuationDisclaimer =>
      'Current value and unrealized profit/loss use the latest saved SELL quote for supported assets. Values are indicative and depend on quote freshness; unsupported assets remain unvalued until a price source is connected.';

  @override
  String get investmentMarketCardTitle => 'Your invested assets • Market rates';

  @override
  String get investmentMarketCardDescription =>
      'Prices are shown only for asset types in your active holdings. India indicative rates are quoted per gram and are not city-specific.';

  @override
  String get investmentFreshQuote => 'Fresh quote';

  @override
  String get investmentDelayedQuote => 'Delayed quote';

  @override
  String get investmentSavedStaleQuote => 'Saved quote • Stale';

  @override
  String get investmentPriceUnavailable => 'Price unavailable';

  @override
  String investmentBuyUnit(String unit) {
    return 'Buy / $unit';
  }

  @override
  String investmentSellUnit(String unit) {
    return 'Sell / $unit';
  }

  @override
  String investmentSourceUpdated(String source, String date) {
    return 'Source: $source • Updated $date';
  }

  @override
  String get investmentNoSavedQuote =>
      'No saved market quote yet. Open Market Watch to check the latest available rate.';

  @override
  String get investmentPortfolioSubtitle =>
      'Holdings, Mutual Funds / CAS & XIRR (separate from Total Balance).';

  @override
  String get investmentMarketWatchSubtitle =>
      'Current prices & 24h deltas — crisp minimalist quotes.';

  @override
  String get investmentAnalyticalGraphsSubtitle =>
      'Historical price charts, trend graphs & comparative visuals.';

  @override
  String get investmentGoldAssetType => 'Gold';

  @override
  String get investmentSilverAssetType => 'Silver';

  @override
  String get investmentBuyLabel => 'Buy';

  @override
  String get investmentSellLabel => 'Sell';

  @override
  String get investmentCurrentLabel => 'Current';

  @override
  String get investmentInvestedLabel => 'Invested';

  @override
  String get investmentUnvaluedLabel => 'Unvalued';

  @override
  String get investmentGainLossLabel => 'Gain / Loss';

  @override
  String investmentUndoDeleted(String asset) {
    return '\"$asset\" deleted';
  }

  @override
  String get investmentStocksAssetType => 'Stocks';

  @override
  String get investmentMutualFundsAssetType => 'Mutual Funds';

  @override
  String get investmentOtherAssetType => 'Others';

  @override
  String get investmentBuyFormTitle => 'Buy Investment';

  @override
  String get investmentSellFormTitle => 'Sell Investment';

  @override
  String get investmentStockNameHint => 'e.g. Reliance Industries, Tata Motors';

  @override
  String get investmentFundNameHint =>
      'e.g. Parag Parikh Flexi Cap, SBI Nifty 50';

  @override
  String get investmentOtherNameHint =>
      'e.g. NIFTYBEES ETF, Fixed Deposit, PPF';

  @override
  String get investmentMetalNameHint => 'e.g. 24K Gold, Fine Silver';

  @override
  String get investmentFundCodeHint => 'e.g. 122639 or search fund name above';

  @override
  String get investmentSymbolHint => 'e.g. RELIANCE, NIFTYBEES';

  @override
  String get investmentEnterAssetName => 'Enter asset name';

  @override
  String get investmentFetchRate => 'Fetch rate';

  @override
  String investmentAmfiSchemeCode(String code) {
    return 'AMFI Scheme Code: $code';
  }

  @override
  String investmentAvailableQuantity(String quantity, String unit) {
    return 'Available: $quantity $unit';
  }

  @override
  String get investmentEnterTotalInvested => 'Enter total ₹ invested directly';

  @override
  String get investmentAmountBasedEntry =>
      'Amount-based entry: enter total ₹ invested. Rate defaults to ₹1.';

  @override
  String get investmentValidInvestedAmount => 'Enter a valid invested amount';

  @override
  String get investmentValidQuantity => 'Enter a valid quantity';

  @override
  String get investmentSilverBenchmark =>
      'Silver benchmark: 999 purity (per gram).';

  @override
  String get investmentAmountUnit => 'Amt. (₹ invested)';

  @override
  String investmentSavedSideQuote(String side, String date, String source) {
    return 'Saved $side quote • $date • $source.';
  }

  @override
  String investmentLiveSideQuoteNoDate(String side, String source) {
    return 'Live $side quote • $source.';
  }

  @override
  String investmentLiveSideQuote(
    String side,
    String date,
    String source,
    String status,
  ) {
    return 'Live $side quote • $date • $source • $status.';
  }

  @override
  String investmentMarketClosedRate(
    String requested,
    String purity,
    String date,
    String source,
  ) {
    return 'Market closed on $requested; using latest published IBJA $purity rate ($date • $source).';
  }

  @override
  String investmentAutoFetchedBenchmark(
    String purity,
    String date,
    String source,
  ) {
    return 'Auto-fetched IBJA $purity rate • $date • $source.';
  }

  @override
  String investmentNoIbjaNearby(String date) {
    return 'No IBJA rate published near $date. Enter the actual transaction rate manually.';
  }

  @override
  String investmentRateLookupUnavailable(String error) {
    return 'Rate auto-fetch unavailable. Enter the transaction rate manually. ($error)';
  }

  @override
  String investmentFetchingHistoricalRate(String side, String date) {
    return 'Fetching $side rate for $date…';
  }

  @override
  String investmentFetchingGrowwRate(String symbol, String date) {
    return 'Fetching Groww rate for \"$symbol\" on $date…';
  }

  @override
  String investmentNoStockCloseNearby(String date, String symbol) {
    return 'No stock close found near $date for \"$symbol\". Enter rate manually.';
  }

  @override
  String get investmentEnterStockOrName =>
      'Enter a stock symbol or name (e.g. RELIANCE, TCS, Tata Motors) to auto-fetch its date-wise rate.';

  @override
  String investmentMarketClosedStockRate(
    String requested,
    String date,
    String source,
  ) {
    return 'Market closed on $requested; using latest trading close ($date • $source).';
  }

  @override
  String investmentAutoFetchedStockRate(
    String symbol,
    String date,
    String source,
  ) {
    return 'Auto-fetched $symbol • $date • $source.';
  }

  @override
  String investmentStockFetchError(String symbol, String error) {
    return 'Could not fetch stock rate for \"$symbol\": $error';
  }

  @override
  String investmentFetchingAmfiNav(String fund, String date) {
    return 'Fetching AMFI NAV for \"$fund\" on $date…';
  }

  @override
  String investmentNoNavNearby(String date, String fund) {
    return 'No NAV found near $date for \"$fund\". Enter NAV or switch unit to Amt.';
  }

  @override
  String get investmentSearchMutualFundOrCode =>
      'Search a Mutual Fund scheme name or AMFI code to auto-fetch its date-wise NAV.';

  @override
  String investmentMarketClosedNav(
    String requested,
    String date,
    String source,
  ) {
    return 'No NAV published on $requested; using latest NAV ($date • $source).';
  }

  @override
  String investmentAutoFetchedNav(String date, String source) {
    return 'Auto-fetched AMFI NAV • $date • $source.';
  }

  @override
  String investmentFundNavError(String error) {
    return 'Could not fetch mutual fund NAV: $error';
  }

  @override
  String searchAccountBalance(String currency, String balance) {
    return 'Account balance: $currency$balance';
  }

  @override
  String searchHoldingDetails(
    String assetType,
    String quantity,
    String currency,
    String amount,
  ) {
    return 'Holding ($assetType) • Qty $quantity • Invested $currency$amount';
  }

  @override
  String marketCopperFetchError(String error) {
    return 'Copper LME: $error';
  }

  @override
  String marketHistogramFrequencyCount(int count) {
    return '$count bar(s)';
  }

  @override
  String marketRemovedStockWatchlist(String symbol) {
    return 'Removed $symbol from watchlist';
  }

  @override
  String get transactionSaveTransaction => 'Save Transaction';

  @override
  String get transactionSaving => 'Saving…';

  @override
  String transactionAccountChoice(
    String name,
    String type,
    String currency,
    String balance,
  ) {
    return '$name ($type • $currency$balance)';
  }

  @override
  String transactionAccountBalance(
    String name,
    String currency,
    String balance,
  ) {
    return '$name ($currency$balance)';
  }

  @override
  String get transactionBankType => 'Bank';

  @override
  String get statementNoTransactionsSelected =>
      'No transactions selected to import.';

  @override
  String get transactionChooseDifferentAccounts =>
      'Choose two different accounts or cards for transfer.';

  @override
  String get transactionAddTitle => 'Add Transaction';

  @override
  String get transactionScanBill => 'Scan Bill';

  @override
  String get transactionExpenseMode => 'Expense';

  @override
  String get transactionIncomeMode => 'Income';

  @override
  String get transactionTransferMode => 'Transfer';

  @override
  String get transactionEmergencyMode => 'Emergency';

  @override
  String get transactionTransferDisclaimer =>
      'Moves money between Cash, Cards, and Bank/UPI accounts without affecting Total Balance, Total Income, or Total Expense.';

  @override
  String get transactionTwoAccountsRequired =>
      'Create at least two accounts or cards to record a transfer.';

  @override
  String get emergencyConfirmPayment => 'Confirm emergency payment';

  @override
  String get emergencyConfirmUpdate => 'Confirm emergency update';

  @override
  String get emergencyUpdateAction => 'Update';

  @override
  String get emergencyConfirmAndSave => 'Confirm & Save';

  @override
  String get emergencyConfirmAndUpdate => 'Confirm & Update';

  @override
  String get emergencySaveAction => 'Save Emergency';

  @override
  String get emergencySavingStatus => 'Saving…';

  @override
  String get emergencyUpdatingStatus => 'Updating…';

  @override
  String get emergencyAddTitle => 'Add Emergency Payment';

  @override
  String get emergencyEditTitle => 'Edit Emergency Payment';

  @override
  String get emergencyDescription =>
      'Deducts from the selected account, requires a reason, and is excluded from normal budget spending.';

  @override
  String get emergencyValidation =>
      'Enter a description, valid amount and emergency reason.';

  @override
  String get transferBetweenAccountsTitle => 'Transfer Between Accounts';

  @override
  String get transferDescription =>
      'Moves funds cleanly between Cash, Cards, and Bank/UPI accounts without changing Total Balance or inflating expenses.';

  @override
  String get transferNoteHintExample => 'e.g. ATM withdrawal, UPI top-up';

  @override
  String get transferInProgress => 'Transferring...';

  @override
  String get transferConfirm => 'Confirm Transfer';

  @override
  String refundUpdatedRate(String rate, String source) {
    return 'Updated reference rate: $rate% p.a. ($source)';
  }

  @override
  String refundUsingRateFallback(String rate, String source) {
    return 'Public sources unavailable; using $rate% p.a. ($source)';
  }

  @override
  String refundExpectedAmountCurrency(String currency) {
    return 'Expected Refund ($currency)';
  }

  @override
  String refundActualReceivedCurrency(String currency) {
    return 'Actual Received ($currency)';
  }

  @override
  String refundAccountOption(String name, String type) {
    return '$name ($type)';
  }

  @override
  String refundEtaDate(String date) {
    return 'ETA: $date';
  }

  @override
  String refundDefaultEtaDays(int days) {
    return 'Default ETA: $days days';
  }

  @override
  String refundOverdueCount(int count) {
    return '$count Overdue';
  }

  @override
  String refundNoDuplicatesMonth(String month) {
    return 'No duplicate deductions tracked in $month. Same-UTR PhonePe/GPay + Bank SMS alerts auto-merge silently; real double deductions appear here.';
  }

  @override
  String get refundDuplicateEvents => 'Duplicate Events';

  @override
  String refundExtraChargeCount(int count) {
    return '$count extra charge(s)';
  }

  @override
  String get refundExtraDeducted => 'Extra Deducted';

  @override
  String get refundThisMonth => 'This month';

  @override
  String get refundRefundReceived => 'Refund Received';

  @override
  String refundSettledCount(int count) {
    return '$count settled';
  }

  @override
  String get refundPendingRefund => 'Pending Refund';

  @override
  String refundPendingCountEta(int count, String eta) {
    return '$count pending • $eta';
  }

  @override
  String refundReferenceRate(String rate) {
    return 'Reference Interest Rate: $rate% p.a.';
  }

  @override
  String refundDefaultBenchmarkAsOf(String date) {
    return 'Indicative default benchmark (6.00% p.a., editable) • As of $date';
  }

  @override
  String refundSourceAsOf(String source, String date) {
    return '$source • As of $date';
  }

  @override
  String refundStatusExpectedBy(String date, int days) {
    return 'Expected by $date (${days}d overdue)';
  }

  @override
  String refundExpectedEta(String date) {
    return 'Expected ETA: $date';
  }

  @override
  String refundUtr(String reference) {
    return 'UTR: $reference';
  }

  @override
  String refundDaysBlocked(int days) {
    return '$days days';
  }

  @override
  String refundInterestAtRate(String rate) {
    return 'Est. Interest ($rate%)';
  }

  @override
  String get refundRateExplanation =>
      'Used only to estimate opportunity interest while funds are blocked. Informational only.';

  @override
  String get refundReceivedStatus => 'Received';

  @override
  String get refundPendingStatus => 'Pending';

  @override
  String get refundRecoveredDuplicate => 'Recovered duplicate charge';

  @override
  String get refundNoEntriesTitle => 'No Refund Entries Yet';

  @override
  String get refundNoEntriesDescription =>
      'Log duplicate bank deductions, cancelled online orders, or delayed settlements to track days held and interest impact.';

  @override
  String get refundDaysBlockedLabel => 'Days Blocked';

  @override
  String get refundBlockedDateLabel => 'Blocked Date';

  @override
  String get refundExpectedRefundLabel => 'Expected Refund';

  @override
  String get refundFinalExpectedLabel => 'Final Expected';

  @override
  String get refundReceivedDateLabel => 'Received Date';

  @override
  String get refundActualReceivedLabel => 'Actual Received';

  @override
  String get refundDifferenceLabel => 'Difference';

  @override
  String refundRateBasis(String source) {
    return 'Rate basis: $source';
  }

  @override
  String refundNote(String note) {
    return 'Note: $note';
  }

  @override
  String get marketChartsLiveCandlesTitle => 'Market Charts & Live Candles';

  @override
  String get marketVisibleGraphSeries => 'Visible Graphs & Series';

  @override
  String get marketLiveBadge => 'LIVE';

  @override
  String get marketDailyBenchmarkHint =>
      'Daily benchmark feed publishes a daily settlement rate (no intraday O/H/L).';

  @override
  String get marketOpenGoldLiveCandles => 'Open 1D Live Candles (GOLDBEES.NS)';

  @override
  String get marketOpenSilverLiveCandles =>
      'Open 1D Live Candles (SILVERBEES.NS)';

  @override
  String get marketOhlLabel => 'O / H';

  @override
  String get marketLcLabel => 'L / C';

  @override
  String get marketPriceLabel => 'Price';

  @override
  String get refundTotalExpected => 'Total Refund Expected';

  @override
  String get refundTotalTimeBlocked => 'Total Time Blocked';

  @override
  String get refundTotalReceived => 'Total Refund Received';

  @override
  String get refundTotalEstimatedInterest => 'Total Est. Interest';

  @override
  String get refundNetDifference => 'Net Difference';

  @override
  String refundPendingSettled(int pending, int received) {
    return '$pending pending • $received settled';
  }

  @override
  String refundAcrossTrackerEntries(int count) {
    return 'Across $count tracker entries';
  }

  @override
  String get refundInformationalUnlessLogged => 'Informational unless logged';

  @override
  String get refundInstitutionOpportunityCost => 'Institution opportunity cost';

  @override
  String get refundActualVsExpectedInterest => 'Actual vs expected + interest';

  @override
  String get authCloseAccountForm => 'Close account form';

  @override
  String get authCreateAnotherAccount => 'Create Another Account';

  @override
  String get authAddExistingAccount => 'Add Existing Account';

  @override
  String get widgetThemeEmerald => 'Emerald';

  @override
  String get widgetThemeMidnight => 'Midnight';

  @override
  String get widgetThemeMinimalWhite => 'Minimal White';

  @override
  String get widgetThemeAmber => 'Amber';

  @override
  String get widgetThemeOcean => 'Ocean';

  @override
  String get widgetPresetEmeraldAurora => 'Emerald Aurora';

  @override
  String get widgetPresetSunsetMesh => 'Sunset Mesh';

  @override
  String get widgetPresetMinimalSlate => 'Minimal Slate';

  @override
  String get widgetPresetNightHorizon => 'Night Horizon';

  @override
  String couldNotRefreshWidgets(String error) {
    return 'Could not refresh widgets: $error';
  }

  @override
  String get widgetDirectPinUnsupported =>
      'Your launcher does not support direct pinning. Long-press the Home Screen and pick MyMoney under Widgets.';

  @override
  String get confirmWidgetPinPrompt =>
      'Confirm the widget prompt on your Android Home Screen.';

  @override
  String get couldNotOpenWidgetPinPrompt =>
      'Could not open the widget pin prompt. Try adding MyMoney from the launcher widget picker.';

  @override
  String widgetPinFailed(String error) {
    return 'Widget pin failed: $error';
  }

  @override
  String get iosWidgetGuideStepOne =>
      'Long-press an empty area on your iOS Home Screen until icons jiggle.';

  @override
  String get iosWidgetGuideStepTwo =>
      'Tap Edit (or the + button in the top-left corner), then choose Add Widget.';

  @override
  String get iosWidgetGuideStepThree =>
      'Search for MyMoney, pick your preferred widget size, and tap Add Widget.';

  @override
  String get macWidgetGuideTitle => 'macOS Menu Bar & Widgets';

  @override
  String get macWidgetGuideStepOne =>
      'Look for the MyMoney M icon in the macOS menu bar for instant balance and quick-add.';

  @override
  String get macWidgetGuideStepTwo =>
      'To pin desktop widgets, right-click the desktop, choose Edit Widgets, then search MyMoney.';

  @override
  String get windowsWidgetGuideTitle => 'Windows Tray Quick Access';

  @override
  String get windowsWidgetGuideStepOne =>
      'Look for the MyMoney M icon in the Windows System Tray (near the clock).';

  @override
  String get windowsWidgetGuideStepTwo =>
      'Right-click the tray icon to jump to Add Expense, Add Income, Markets, or Calculator.';

  @override
  String get pinWidgetToHomeScreen => 'Pin Widget to Home Screen';

  @override
  String get quickAccessDesktopWidgets => 'Quick Access & Desktop Widgets';

  @override
  String get androidWidgetCardDescription =>
      'Pick a MyMoney widget and pin it directly to your Android Home Screen.';

  @override
  String get iosWidgetCardDescription =>
      'Follow a 3-step guide to place MyMoney widgets on your iOS Home Screen and sync data instantly.';

  @override
  String get desktopWidgetCardDescription =>
      'Keep MyMoney balance and quick-add shortcuts handy from your Menu Bar or System Tray.';

  @override
  String get addToHomeScreen => 'Add to Home Screen';

  @override
  String get showSetupGuide => 'Show Setup Guide';

  @override
  String get widgetNotSyncedYet => 'Not synced yet';

  @override
  String get showBalanceLabel => 'Show balance';

  @override
  String get hideBalanceLabel => 'Hide balance';

  @override
  String widgetSyncedAt(String date, String time) {
    return '$date at $time';
  }

  @override
  String get syncingLabel => 'Syncing…';

  @override
  String get refreshLabel => 'Refresh';

  @override
  String get transferLabel => 'Transfer';

  @override
  String get marketsLabel => 'Markets';

  @override
  String get analyticsLabel => 'Analytics';

  @override
  String get calculatorLabel => 'Calculator';

  @override
  String get savingsLabel => 'Savings';

  @override
  String get expenseAbbreviation => '− Exp';

  @override
  String get incomeAbbreviation => '+ Inc';

  @override
  String get calculatorAbbreviation => 'Calc';

  @override
  String get widgetPlatformAvailability =>
      '• Android: 4 home-screen widgets (Quick Balance, Monthly Summary, Market Rates, Recent Transactions).\n• iOS & macOS: Home Screen and desktop widgets sync automatically with your latest balance and theme.\n• Windows: System tray quick-access menu for balance, adding income or expenses, markets, and calculator.';

  @override
  String get settingsSavedCloudSyncUnavailable =>
      'Saved on this device; cloud settings sync is unavailable.';

  @override
  String get notSetLabel => 'Not set';

  @override
  String get phoneVerified => 'Phone verified';

  @override
  String get verifyPhone => 'Verify phone';

  @override
  String get linkPhone => 'Link phone';

  @override
  String get emailVerified => 'Email verified';

  @override
  String get verifyEmail => 'Verify email';

  @override
  String get dateOfBirthLabel => 'Date of Birth';

  @override
  String accountAgeYears(int age) {
    String _temp0 = intl.Intl.pluralLogic(
      age,
      locale: localeName,
      other: '$age years',
      one: '$age year',
    );
    return '$_temp0';
  }

  @override
  String get phoneNumberOptional => 'Phone Number (optional)';

  @override
  String get notLinkedLabel => 'Not linked';

  @override
  String get checkingSecuritySettings => 'Checking security settings…';

  @override
  String get optionalTwoFactorAuthentication =>
      'Optional two-factor authentication';

  @override
  String get authenticatorAppEnabledDescription =>
      'Enabled · your authenticator app protects this account';

  @override
  String get appLockEnabledDescription =>
      'Protected with biometric or device lock on launch and resume';

  @override
  String get appLockEnableDescription =>
      'Require fingerprint, Face ID, Touch ID, or device lock';

  @override
  String get appLockSupportedDescription =>
      'Supported on Android and macOS devices with screen lock';

  @override
  String get cloudSyncDisabledByAdminDescription =>
      'Cloud Sync is disabled by admin. Your data remains saved on this device.';

  @override
  String get cloudSyncLocalStandby =>
      'Saved locally on this device · Cloud sync standby';

  @override
  String get verifyEmailForCloudSync =>
      'Verify your email above to sync across macOS, Android & Web';

  @override
  String cloudChangesReadyToSync(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes ready to sync across devices',
      one: '$count change ready to sync across devices',
    );
    return '$_temp0';
  }

  @override
  String get cloudSyncReadyAcrossDevices =>
      'Ready to sync across macOS, Android & Web';

  @override
  String get cloudSyncComplete => 'Cloud sync complete';

  @override
  String get disabledByAdminLabel => 'Disabled by admin';

  @override
  String get syncNowLabel => 'Sync Now';

  @override
  String get ageAutoCalculatedFromDob => 'Auto-calculated from DOB';

  @override
  String get setDateOfBirth => 'Set DOB';

  @override
  String phoneNumberWithCountry(String countryCode) {
    return 'Phone Number (optional, $countryCode)';
  }

  @override
  String couldNotSaveProfile(String error) {
    return 'Could not save profile: $error';
  }

  @override
  String marketDateAtTime(String date, String time) {
    return '$date at $time';
  }

  @override
  String get marketYahooCopperSource => 'Yahoo Finance HG=F copper futures';

  @override
  String get marketWestmetallCopperSource => 'Westmetall LME Copper cash';

  @override
  String get indicatorSmaDescription => '20-period Simple Moving Average';

  @override
  String get indicatorEmaFastDescription =>
      '9-period Exponential Moving Average (fast trend)';

  @override
  String get indicatorEmaMediumDescription =>
      '20-period Exponential Moving Average (medium trend)';

  @override
  String get indicatorBollingerDescription =>
      'Bollinger Bands (20 SMA ± 2σ volatility envelope)';

  @override
  String get indicatorVwapDescription => 'Volume-Weighted Average Price';

  @override
  String get indicatorRsiDescription =>
      'Relative Strength Index (14) momentum oscillator';

  @override
  String get indicatorMacdDescription =>
      'Moving Average Convergence Divergence (12, 26, 9)';

  @override
  String get marketLowLabel => 'Low';

  @override
  String get marketHighLabel => 'High';

  @override
  String get marketAverageLabel => 'Average';

  @override
  String get marketChangeLabel => 'Change';

  @override
  String get marketRecordsLabel => 'Records';

  @override
  String get marketAverageChartHint =>
      'Green ≥ average • Red < average • Pinch or wheel to zoom';

  @override
  String get marketIntradayMovementTitle =>
      'Intraday / step percentage movement';

  @override
  String get marketDailyMovementTitle => 'Daily percentage movement';

  @override
  String marketMovementSummary(String average, String best, String worst) {
    return 'Avg $average • Best $best • Worst $worst';
  }

  @override
  String get marketMoveLabel => 'Move';

  @override
  String marketOverallWeeklyAverage(String value) {
    return 'Overall weekly avg ₹$value';
  }

  @override
  String marketHistogramRecordCount(int count) {
    return '$count total records across price bands';
  }

  @override
  String marketBandLabel(int index) {
    return 'Band $index';
  }

  @override
  String get marketFrequencyLabel => 'Frequency';

  @override
  String get marketStockComparisonTitle =>
      'Stock vs Gold/Silver/Copper performance (indexed to 100)';

  @override
  String get marketAssetComparisonTitle =>
      'Gold vs Silver vs Copper performance (indexed to 100)';

  @override
  String marketCopperSource(String source) {
    return 'Copper source: $source';
  }

  @override
  String marketAlignedPoint(int index) {
    return 'Aligned Point $index';
  }

  @override
  String marketGoldPurityLabel(String purity) {
    return 'Gold $purity';
  }

  @override
  String get marketCopperLmeLabel => 'Copper LME';

  @override
  String marketStockSymbolLabel(String symbol) {
    return 'Stock $symbol';
  }

  @override
  String get authWelcomeHeroTitle => 'Welcome to\nMyMoney';

  @override
  String get authWelcomeHeroDescription =>
      'Track every rupee, plan smarter, and stay in control of your money — all in one calm, clear place.';

  @override
  String get authCashCardUpi => 'Cash + Card + UPI';

  @override
  String get authKeyLockTwoFactor => 'Key-Lock 2FA';

  @override
  String get authPerUserVaults => 'Per-User Vaults';

  @override
  String get authGetStarted => 'GET STARTED';

  @override
  String get authChooseHowToEnter => 'Choose how to enter';

  @override
  String get authChooseHowToEnterDescription =>
      'Sign in to pick up where you left off, or create a separate encrypted profile.';

  @override
  String authUnlockRememberedAccount(String username) {
    return 'Unlock @$username with Password';
  }

  @override
  String get authSwitchAccountAnotherUser =>
      'Switch account / Sign in as another user';

  @override
  String get authLoginExistingAccount => 'Log in to an existing account';

  @override
  String get authCreateNewAccount => 'Create a new account';

  @override
  String get authLocalProfilesDevice => 'LOCAL PROFILES ON THIS DEVICE';

  @override
  String authLastSignedIn(String name) {
    return 'Last signed in · $name';
  }

  @override
  String authPasswordRequiredOnLaunch(String username) {
    return '@$username · Password required on launch';
  }

  @override
  String get authMoneyMadeClear => 'MONEY, MADE CLEAR';

  @override
  String get authWelcomeBack => 'Welcome\nBack!';

  @override
  String get authWelcomeBackDescription =>
      'Sign in to pick up where you left off and see what your money is doing.';

  @override
  String get authYourMoneyYourWay => 'YOUR MONEY, YOUR WAY';

  @override
  String get authWelcomeRegister => 'Welcome!';

  @override
  String get authWelcomeRegisterDescription =>
      'Start with the spending you have. Build a clearer picture one entry at a time.';

  @override
  String get authBackToWelcome => 'Back to Welcome';

  @override
  String get authWelcome => 'Welcome';

  @override
  String get authMemberAccess => 'MEMBER ACCESS';

  @override
  String get authSignIn => 'Sign In';

  @override
  String get authUsernameOrEmail => 'Username or Email';

  @override
  String get authPassword => 'Password';

  @override
  String get authSigningIn => 'Signing In...';

  @override
  String get authTryOtherWays => 'Try other ways';

  @override
  String get authForgotPassword => 'Forgot password';

  @override
  String get authLoginUsingPasskey => 'Login using Passkey';

  @override
  String get authDontHaveAccount => 'Don\'t have an account?';

  @override
  String get authSignUp => 'Sign Up';

  @override
  String get authNewMembership => 'NEW MEMBERSHIP';

  @override
  String get authCreateAccount => 'Create Account';

  @override
  String get authUsername => 'Username';

  @override
  String get authAgeCalculatedFromDob => 'Auto-calculated from DOB';

  @override
  String get authDateOfBirth => 'Date of Birth';

  @override
  String get authTapToSelectDateOfBirth => 'Tap to select Date of Birth';

  @override
  String get authConfirmPassword => 'Confirm Password';

  @override
  String get authGoalNotesOptional =>
      'Personal Financial Goal / Note (Optional)';

  @override
  String get authTermsAgreementIntro => 'I have read and agree to the ';

  @override
  String get authTermsAndConditions => 'Terms & Conditions';

  @override
  String get authCreatingAccount => 'Creating Account...';

  @override
  String get authAlreadyHaveAccount => 'Already have an account?';

  @override
  String get authShowPassword => 'Show password';

  @override
  String get authHidePassword => 'Hide password';

  @override
  String get authEmailVerificationRequired =>
      'Email verification is required to continue.';

  @override
  String get authAcceptTermsError =>
      'Please read and accept the Terms & Conditions.';

  @override
  String get authPasswordsDoNotMatch => 'Passwords do not match.';

  @override
  String get authValidDateOfBirthError => 'Please enter a valid date of birth.';

  @override
  String authSignInFailure(String error) {
    return 'Sign-in failed: $error';
  }

  @override
  String authPasskeySignInFailure(String error) {
    return 'Passkey sign-in failed: $error';
  }

  @override
  String authAccountCreationFailure(String error) {
    return 'Account creation failed: $error';
  }

  @override
  String get householdCreateGroupDialogTitle => 'Create Household / Group';

  @override
  String get householdCreate => 'Create';

  @override
  String get householdGroupNameLabel => 'Group Name';

  @override
  String get householdGroupNameHint => 'e.g. Home Budget, Goa Trip';

  @override
  String get householdMembersLabel => 'Members (comma-separated)';

  @override
  String get householdMonthlyBudgetLabel => 'Monthly Budget (₹, optional)';

  @override
  String householdAddExpenseTitle(String name) {
    return 'Add Expense • $name';
  }

  @override
  String get householdExpenseDescriptionLabel => 'Description';

  @override
  String get householdExpenseDescriptionHint => 'e.g. Groceries, Electricity';

  @override
  String get householdPaidByLabel => 'Paid By';

  @override
  String get householdSplitEquallyLabel => 'Split Equally Among:';

  @override
  String get householdNewGroup => 'New Group';

  @override
  String get householdSyncNotice =>
      'Unlimited free group expenses • Syncs securely when signed in.';

  @override
  String get householdEmptyTitle => 'No groups yet';

  @override
  String get householdEmptyMessage =>
      'Create a shared family budget or trip group to split bills and settle up cleanly.';

  @override
  String householdGroupExpenseCount(int count) {
    return '$count expenses';
  }

  @override
  String householdSpentOf(String spent, String budget) {
    return '$spent of $budget spent';
  }

  @override
  String get householdSettleUpBalances => 'Settle-Up Balances';

  @override
  String householdSettlementOwes(String from, String to) {
    return '$from owes $to';
  }

  @override
  String get smartRuleAddDialogTitle => 'Add Custom Rule';

  @override
  String get smartRuleMatchPatternLabel =>
      'Match Pattern (e.g. SWIGGY* or ^UBER)';

  @override
  String get smartRuleMatchTypeLabel => 'Match Type';

  @override
  String get smartRuleContains => 'Contains';

  @override
  String get smartRuleStartsWith => 'Starts with (Prefix)';

  @override
  String get smartRuleRegularExpression => 'Regular Expression (Regex)';

  @override
  String get smartRuleTargetCategoryLabel => 'Target Category';

  @override
  String get smartRuleTagsLabel => 'Tags (comma-separated, optional)';

  @override
  String get smartRuleSave => 'Save Rule';

  @override
  String get smartRuleNoChanges =>
      'All transactions already look clean and categorized!';

  @override
  String smartRulePreviewUpdates(int count) {
    return 'Preview $count Smart Updates';
  }

  @override
  String get smartRuleApplyAll => 'Apply All';

  @override
  String smartRuleUpdatedTransactions(int count) {
    return 'Updated $count transactions.';
  }

  @override
  String get smartRuleUndo => 'Undo';

  @override
  String get smartRuleRevertedChanges => 'Reverted batch changes.';

  @override
  String get smartRuleAddButton => 'Add Rule';

  @override
  String get smartRuleLivePayeeTitle => 'Live Payee Cleanup & AI Tester';

  @override
  String get smartRuleTestRawTextLabel => 'Test raw UPI / Bank text';

  @override
  String smartRuleCleanedPayee(String payee) {
    return 'Cleaned Payee: $payee';
  }

  @override
  String smartRuleSuggestedCategory(String category) {
    return 'Suggested: $category';
  }

  @override
  String smartRuleTagsSummary(String tags) {
    return 'Tags: $tags';
  }

  @override
  String smartRuleReasonSummary(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get smartRuleAnalyzePastTransactions =>
      'Analyze & Re-categorize Past Transactions';

  @override
  String smartRuleCustomRulesCount(int count) {
    return 'Custom Rules ($count)';
  }

  @override
  String get smartRuleEmptyHint =>
      'No custom rules yet. Example: Pattern \"SWIGGY*\" → Category \"Food\".';

  @override
  String smartRuleMatchTypeSummary(String type) {
    return 'Match type: $type';
  }

  @override
  String get suggestionsScreenTitle => 'Suggestions';

  @override
  String get suggestionsReadTermsAndRiskDisclosure =>
      'Read Terms & Risk Disclosure';

  @override
  String get suggestionsIntro =>
      'Ideas grounded in the records saved in this account.';

  @override
  String get suggestionsSaveMore => 'Save More';

  @override
  String get suggestionsGrowMoney => 'Grow Money';

  @override
  String get suggestionsForYou => 'For You (Based on Your Data)';

  @override
  String get suggestionsEducationOnly =>
      'Educational insights based on your logged data — not licensed financial advice.';

  @override
  String get suggestionsMonthSoFar => 'This month, so far';

  @override
  String suggestionsMonthSummary(String income, String spending) {
    return 'Tracked income $income · tracked spending $spending.';
  }

  @override
  String get suggestionsAddIncomeForRate =>
      'Add income records to calculate a personal savings rate.';

  @override
  String suggestionsRecordedSavingsRate(String rate) {
    return 'Recorded savings rate: $rate% (income less recorded spending).';
  }

  @override
  String get suggestionsSavingsRateUncapped =>
      'Scale shown from 0% to 100%; recorded rate is not capped.';

  @override
  String get suggestionsSavingsRateLabel => 'Recorded savings rate';

  @override
  String get suggestionsNoCategoryTitle => 'Category insights will appear here';

  @override
  String get suggestionsNoCategoryBody =>
      'Add a few non-emergency expense records this month to get category-specific ideas.';

  @override
  String suggestionsReviewCategoryTitle(String category) {
    return 'Review $category';
  }

  @override
  String suggestionsCategoryCut(String spent, int percent, String cut) {
    return 'Recorded $spent this month. If it suits you, a $percent% cut would be about $cut—a simple estimate, not a promised saving.';
  }

  @override
  String get suggestionsWhatIf => 'What-if:';

  @override
  String get suggestionsMarkDone => 'Mark done';

  @override
  String get suggestionsDismiss => 'Dismiss';

  @override
  String get suggestionsReviewCategoryAction => 'Review category';

  @override
  String get suggestionsSetSafeLimitTitle => 'Set a safe-to-spend limit';

  @override
  String get suggestionsBudgetBufferTitle => 'Budget buffer';

  @override
  String get suggestionsCreateBudgetBody =>
      'Create a budget to compare this month’s spending with a limit you choose.';

  @override
  String suggestionsBudgetRemainingBody(
    String name,
    String remaining,
    String amount,
  ) {
    return '$name has $remaining remaining of $amount. Review the planner before discretionary spending.';
  }

  @override
  String get suggestionsOpenBudget => 'Open Budget Planner';

  @override
  String get suggestionsMindfulHabitTitle => 'Build a mindful-spending habit';

  @override
  String get suggestionsNoRegularExpenses =>
      'No regular expenses are recorded for this month yet. Log purchases as they happen, then choose a low-spend day to work toward.';

  @override
  String suggestionsSpendingDays(int days) {
    return 'You recorded regular expenses on $days day(s) this month. Try planning one lower-spend day and log purchases as they happen.';
  }

  @override
  String get suggestionsSpendingDaysFootnote =>
      'This counts recorded spending days only; a day without an entry is not proof that no spending occurred.';

  @override
  String get suggestionsReviewTransactions => 'Review transactions';

  @override
  String get suggestionsUpcomingDebitsTitle => 'Upcoming recurring debits';

  @override
  String get suggestionsNoUpcomingDebits =>
      'No active autopay debit is recorded for the next 30 days. Confirm that your recurring bills are up to date.';

  @override
  String suggestionsUpcomingDebitCount(int count, String total) {
    return '$count active debit(s) are due in 30 days, totalling $total based on your saved mandates.';
  }

  @override
  String get suggestionsReviewAutopay => 'Review Autopay';

  @override
  String get suggestionsEmergencyBufferTitle => 'Emergency buffer reference';

  @override
  String suggestionsEmergencyBufferBody(String reference) {
    return 'Three times this month’s tracked spending is $reference. Treat this as a planning reference—not a personalized target—and adjust it for your needs.';
  }

  @override
  String suggestionsCurrentLedgerBalance(String balance) {
    return 'Current ledger balance: $balance. It may already be needed for bills or obligations.';
  }

  @override
  String get suggestionsAddBalances =>
      'Add or review account balances to see the current ledger balance.';

  @override
  String get suggestionsPlanBufferAction => 'Plan a buffer in Budget Planner';

  @override
  String get suggestionsSurplusReferenceTitle =>
      'Surplus reference, not an investable amount';

  @override
  String suggestionsSurplusReferenceBody(String balance, String surplus) {
    return 'Current ledger balance: $balance. A simple monthly surplus reference is $surplus (the lower of positive monthly net and ledger balance). Keep near-term bills and an emergency buffer aside first.';
  }

  @override
  String get suggestionsSurplusFootnote =>
      'This arithmetic does not consider your goals, debts, dependants, tax position, or risk capacity.';

  @override
  String get suggestionsPortfolioTitle => 'Portfolio recorded in MyMoney';

  @override
  String get suggestionsNoActiveHoldings =>
      'No active holdings are recorded yet.';

  @override
  String suggestionsHoldingsRecorded(int count, String cost) {
    return '$count holding(s) with recorded purchase cost of $cost. This is cost-basis data, not a live valuation.';
  }

  @override
  String get suggestionsPortfolioFootnote =>
      'No live market valuation or return estimate is used in these suggestions.';

  @override
  String get suggestionsLearnAssetCategories =>
      'Learn about broad asset categories';

  @override
  String get suggestionsHowItWorks => 'How it works';

  @override
  String get suggestionsTypicalRiskReturn => 'Typical risk & return profile';

  @override
  String get suggestionsLiquidityLockIn => 'Liquidity & lock-in';

  @override
  String get suggestionsTaxCostIndia => 'Tax & cost snapshot (India)';

  @override
  String get suggestionsBestSuitedHorizon => 'Best suited horizon';

  @override
  String get suggestionsInvestmentChecklist => 'Key checklist before investing';

  @override
  String get suggestionsProductDisclaimer =>
      'Educational overview only. Product terms, taxes, and risks vary; no return is guaranteed.';

  @override
  String get suggestionsRefreshingHistory => 'Refreshing market history';

  @override
  String get suggestionsStoredHistory => 'Stored market history';

  @override
  String get suggestionsCheckingSavedPrices =>
      'Checking available historical sources and saved Gold and Silver records…';

  @override
  String get suggestionsReadingSavedPrices =>
      'Reading saved Gold and Silver price history…';

  @override
  String get suggestionsHistoryReadErrorTitle =>
      'Market history could not be read';

  @override
  String get suggestionsHistoryReadErrorBody =>
      'Saved history could not be loaded. Try refreshing; no saved prices were changed.';

  @override
  String get suggestionsRefreshHistoricalPrices => 'Refresh historical prices';

  @override
  String get suggestionsNoSavedHistoryTitle =>
      'No saved Gold/Silver history yet';

  @override
  String get suggestionsNoSavedHistoryBody =>
      'No historical benchmark is shown until a daily series is available. Refresh to check supported sources and saved records.';

  @override
  String get suggestionsRefreshing => 'Refreshing…';

  @override
  String get suggestionsStoredPriceChanges => 'Stored historical price changes';

  @override
  String suggestionsHistoricalTrend(
    String asset,
    String change,
    String start,
    String end,
  ) {
    return '$asset: $change% from $start to $end';
  }

  @override
  String suggestionsSource(String source) {
    return 'Source: $source';
  }

  @override
  String get suggestionsStoredOnlyDisclaimer =>
      'Calculated from stored historical observations only. Past price changes are not forecasts, expected returns, or a recommendation.';

  @override
  String get suggestionsHistoricalPricesUnavailable =>
      'No historical prices are available yet. Check your connection; saved records remain unchanged.';

  @override
  String suggestionsHistoricalPricesChecked(int count) {
    return 'Historical prices checked. Showing $count saved series.';
  }

  @override
  String get suggestionsRefreshError =>
      'Could not refresh historical prices. Please try again.';

  @override
  String get suggestionsSavingsRatePending =>
      'Savings rate appears after income is recorded.';

  @override
  String get suggestionsBudgetProgressUnavailable =>
      'A progress comparison is unavailable for this budget amount.';

  @override
  String suggestionsBudgetProgress(String spent, String amount) {
    return '$spent recorded of $amount budgeted';
  }

  @override
  String get suggestionsLedgerBufferDisclaimer =>
      'Ledger balance compared with the reference only; bills and obligations are not deducted.';

  @override
  String get suggestionsRiskDisclaimer =>
      'Investments are subject to market risk. All suggestions in MyMoney are for informational and educational purposes only—they do not constitute financial advice or guarantee any returns. Please do your own research or consult a SEBI-registered / qualified financial advisor before investing.';

  @override
  String personalizedMonthlySurplus(String surplus, String rate) {
    return 'Your recorded monthly surplus is ₹$surplus ($rate% of logged income). Consider first directing a manageable part of it toward an emergency fund; only consider a small, affordable SIP or RD after near-term bills and buffer needs are covered.';
  }

  @override
  String get personalizedIncomeAtLimit =>
      'Your logged expenses currently meet or exceed monthly income. Review the largest flexible expense first before committing to a recurring investment.';

  @override
  String get personalizedAddIncome =>
      'Add income records to estimate a monthly savings rate and surplus from your logged data.';

  @override
  String personalizedTopCategory(String category, String share, String cap) {
    return '$category is your largest logged category at $share% of categorized spending. A trial monthly cap near ₹$cap (about 10% below its current logged amount) may be a practical review point.';
  }

  @override
  String personalizedEmergencyBuffer(String months, String low, String high) {
    return 'Your ledger balance is about $months month(s) of this month’s tracked expenses; a 3–6 month emergency fund reference is ₹$low–₹$high. Check bills and obligations before treating any balance as available.';
  }

  @override
  String get personalizedNoExpenseHistory =>
      'Once you have a month of expense records, MyMoney can compare your ledger balance with a 3–6 month emergency fund reference.';

  @override
  String get personalizedNoInvestedCapital =>
      'No invested capital is recorded yet. A beginner checklist: learn account and product fees, define when you may need the money, review risk and liquidity, and start only when your budget allows.';

  @override
  String personalizedConcentratedPortfolio(String asset) {
    return 'Recorded purchase cost is concentrated in $asset. Learn how diversification across asset types can change risk; MyMoney does not infer a target allocation or predict returns.';
  }

  @override
  String personalizedPortfolioMix(int count) {
    return 'Your recorded purchase costs span $count asset type(s). Review whether that mix matches your time horizon, liquidity needs, and comfort with loss.';
  }

  @override
  String personalizedAgeContext(int age) {
    return 'Your profile age is recorded as $age. Revisit time horizon, near-term needs, and risk comfort as your circumstances change; age alone does not determine a suitable investment.';
  }

  @override
  String get deselectAllLabel => 'Deselect all';

  @override
  String get trashRestoreAllLabel => 'Restore all';

  @override
  String get trashTransactionsTab => 'Transactions';

  @override
  String get trashAccountsTab => 'Accounts';

  @override
  String get trashInvestmentsTab => 'Investments';

  @override
  String get trashTransactionRestored =>
      'Transaction restored. Return to Transactions to see it.';

  @override
  String trashRestoreTransactionFailed(String error) {
    return 'Could not restore transaction: $error';
  }

  @override
  String get trashDeleteTransactionConfirmTitle =>
      'Permanently delete transaction?';

  @override
  String trashDeleteTransactionConfirmMessage(String title) {
    return '\"$title\" will be permanently deleted. This cannot be undone.';
  }

  @override
  String get trashTransactionDeleted => 'Transaction permanently deleted.';

  @override
  String trashDeleteTransactionFailed(String error) {
    return 'Could not delete transaction: $error';
  }

  @override
  String trashRestoreTransactionsConfirmTitle(int count) {
    return 'Restore $count transactions?';
  }

  @override
  String get trashRestoreTransactionsConfirmMessage =>
      'All selected transactions will be restored to your transaction history and account balances.';

  @override
  String trashTransactionsRestored(int count) {
    return '$count transactions restored.';
  }

  @override
  String trashRestoreSelectedFailed(String error) {
    return 'Could not restore selected transactions: $error';
  }

  @override
  String trashDeleteTransactionsConfirmTitle(int count) {
    return 'Permanently delete $count transactions?';
  }

  @override
  String get trashDeleteTransactionsConfirmMessage =>
      'This action cannot be undone. Selected transactions will be erased permanently.';

  @override
  String trashTransactionsDeleted(int count) {
    return '$count transactions permanently deleted.';
  }

  @override
  String trashDeleteSelectedFailed(String error) {
    return 'Could not permanently delete selected transactions: $error';
  }

  @override
  String get trashAccountRestored => 'Account restored.';

  @override
  String trashRestoreAccountFailed(String error) {
    return 'Could not restore account: $error';
  }

  @override
  String get trashDeleteAccountConfirmTitle => 'Permanently delete account?';

  @override
  String trashDeleteAccountConfirmMessage(String name) {
    return '\"$name\" can only be deleted if it has no transaction or transfer history.';
  }

  @override
  String get trashAccountDeleted => 'Account permanently deleted.';

  @override
  String trashAccountProtected(String error) {
    return 'Account protected: $error';
  }

  @override
  String get trashInvestmentRestored => 'Investment record restored.';

  @override
  String trashRestoreInvestmentFailed(String error) {
    return 'Could not restore investment record: $error';
  }

  @override
  String get trashDeleteInvestmentConfirmTitle =>
      'Permanently delete investment record?';

  @override
  String trashDeleteInvestmentConfirmMessage(String type, String asset) {
    return '$type • $asset will be permanently deleted. This cannot be undone.';
  }

  @override
  String get trashInvestmentDeleted => 'Investment record permanently deleted.';

  @override
  String trashDeleteInvestmentFailed(String error) {
    return 'Could not permanently delete investment record: $error';
  }

  @override
  String trashRestoreInvestmentsConfirmTitle(int count) {
    return 'Restore $count investments?';
  }

  @override
  String get trashRestoreInvestmentsConfirmMessage =>
      'Selected investment records will be restored.';

  @override
  String trashInvestmentsRestored(int count) {
    return '$count investment records restored.';
  }

  @override
  String trashInvestmentsRestorePartial(
    int restored,
    int failed,
    String error,
  ) {
    return '$restored restored; $failed could not be restored. $error';
  }

  @override
  String trashDeleteInvestmentsConfirmTitle(int count) {
    return 'Permanently delete $count investments?';
  }

  @override
  String get trashDeleteInvestmentsConfirmMessage =>
      'This action cannot be undone.';

  @override
  String trashInvestmentsDeleted(int count) {
    return '$count investment records permanently deleted.';
  }

  @override
  String trashInvestmentsDeletePartial(int deleted, int failed, String error) {
    return '$deleted deleted; $failed could not be deleted. $error';
  }

  @override
  String get trashExpiresSoon => 'Expires soon';

  @override
  String trashTimeRemainingDaysHours(int days, int hours) {
    return '$days days $hours hours remaining';
  }

  @override
  String trashTimeRemainingHoursMinutes(int hours, int minutes) {
    return '${hours}h ${minutes}m remaining';
  }

  @override
  String get trashNoInvestments => 'No deleted investment records';

  @override
  String trashSelectedCount(int count) {
    return '$count selected';
  }

  @override
  String trashDeletedAt(String date) {
    return 'Deleted: $date';
  }

  @override
  String get trashCalculatingExpiry => 'Calculating expiry…';

  @override
  String trashRetentionUpdated(int days) {
    return 'Trash retention updated to $days days.';
  }

  @override
  String trashRetentionUpdateFailed(String error) {
    return 'Could not update retention: $error';
  }

  @override
  String trashDaysLabel(int days) {
    return '$days days';
  }

  @override
  String get trashNoTransactions => 'No deleted transactions';

  @override
  String get trashNoAccounts => 'No deleted accounts';

  @override
  String get trashRefreshTooltip => 'Refresh';

  @override
  String get trashDeletedItemsHint =>
      'Deleted items are permanently removed after the selected period.';

  @override
  String budgetDeleteFailed(String error) {
    return 'Could not delete budget: $error';
  }

  @override
  String budgetLoadFailed(String error) {
    return 'Could not load budgets: $error';
  }

  @override
  String get budgetDescription =>
      'Track overall and category limits. Emergency payments are excluded.';

  @override
  String get budgetEmptyHint =>
      'Tap Add Budget to set your first spending limit.';

  @override
  String budgetDeletedUndoMessage(String name) {
    return '\"$name\" deleted';
  }

  @override
  String get budgetRefreshTooltip => 'Refresh';

  @override
  String budgetLookbackDescription(int months) {
    return 'Last $months months • Budget-eligible spending only';
  }

  @override
  String get budgetSixMonthsLabel => '6 months';

  @override
  String get budgetOneYearLabel => '1 year';

  @override
  String get budgetTotalEligibleSpending => 'Total eligible spending';

  @override
  String get budgetMonthlySpendingTrend => 'Monthly spending trend';

  @override
  String get budgetChartZoomHint =>
      'Pinch, wheel or use + / − to zoom across months';

  @override
  String get budgetSpentLabel => 'Spent';

  @override
  String get budgetCategoryWiseSpending => 'Category-wise spending';

  @override
  String budgetTopCategories(int count) {
    return 'Top $count categories in this period';
  }

  @override
  String get budgetNoEligibleSpending =>
      'No eligible spending recorded in this period.';

  @override
  String get budgetAnalyticsExclusionNote =>
      'Emergency transactions, income and deleted transactions are excluded. This view does not change your existing budget alerts.';

  @override
  String get budgetExceededWarning => 'Budget exceeded';

  @override
  String get budgetUsedWarning => 'You have used 80%+ of this budget';

  @override
  String get budgetEditLabel => 'Edit';

  @override
  String get budgetDeleteLabel => 'Delete';

  @override
  String budgetSpentAmount(String amount) {
    return 'Spent  $amount';
  }

  @override
  String budgetLimitAmount(String amount) {
    return 'Limit  $amount';
  }

  @override
  String budgetRemainingAmount(String amount) {
    return '$amount remaining';
  }

  @override
  String budgetOverLimitAmount(String amount) {
    return '$amount over limit';
  }

  @override
  String get budgetCreateTitle => 'Create Budget';

  @override
  String get budgetEditTitle => 'Edit Budget';

  @override
  String get budgetNameOptional => 'Budget name (optional)';

  @override
  String get budgetNameExample => 'e.g. Monthly spending';

  @override
  String get budgetAmountLabel => 'Budget amount';

  @override
  String get budgetAmountValidation => 'Enter an amount greater than zero';

  @override
  String get budgetTypeLabel => 'Budget type';

  @override
  String get budgetOverallType => 'Overall budget';

  @override
  String budgetCategoryOption(String category) {
    return '$category category';
  }

  @override
  String budgetCategoryDefaultName(String category) {
    return '$category Budget';
  }

  @override
  String get budgetPeriodLabel => 'Budget period';

  @override
  String budgetStartDate(String date) {
    return 'Start: $date';
  }

  @override
  String budgetEndDate(String date) {
    return 'End: $date';
  }

  @override
  String get budgetEmergencyExcludedNote =>
      'Emergency transactions are automatically excluded from budget calculations.';

  @override
  String get budgetSaveLabel => 'Save Budget';

  @override
  String budgetSaveFailed(String error) {
    return 'Could not save budget: $error';
  }

  @override
  String get budgetPeriodWeekly => 'Weekly';

  @override
  String get budgetPeriodMonthly => 'Monthly';

  @override
  String get budgetPeriodYearly => 'Yearly';

  @override
  String get budgetPeriodCustom => 'Custom';

  @override
  String get budgetCategoryFood => 'Food';

  @override
  String get budgetCategoryTravel => 'Travel';

  @override
  String get budgetCategoryPersonal => 'Personal';

  @override
  String get budgetCategoryWork => 'Work';

  @override
  String get budgetCategoryBills => 'Bills';

  @override
  String get budgetCategoryShopping => 'Shopping';

  @override
  String get budgetCategoryHealth => 'Health';

  @override
  String get budgetCategoryEducation => 'Education';

  @override
  String get budgetCategoryOther => 'Other';

  @override
  String get transactionViewRefunds => 'View';

  @override
  String transactionTrackedDuplicateRefund(String amount) {
    return 'Tracking $amount duplicate refund (ETA 7 days).';
  }

  @override
  String transactionMarkedRefunded(String source, String amount) {
    return 'Marked $source refund ($amount) as Refunded.';
  }

  @override
  String transactionPendingDuplicateRefundArrived(String amount) {
    return 'Looks like your pending $amount duplicate refund arrived. Mark as Refunded?';
  }

  @override
  String get transactionMarkRefunded => 'Mark Refunded';

  @override
  String get transactionDismiss => 'Dismiss';

  @override
  String transactionPossibleDuplicateTwice(String amount) {
    return 'Possible duplicate charge: $amount deducted twice. Track extra charge as Refund Pending?';
  }

  @override
  String transactionPossibleDuplicateMultiple(String amount) {
    return 'Possible duplicate charge: $amount deducted multiple times. Track extra charge as Refund Pending?';
  }

  @override
  String transactionDuplicateMerchantReason(String merchant, String reason) {
    return '$merchant · $reason';
  }

  @override
  String get transactionChargedTwiceTrackRefund =>
      'Charged twice (Track Refund)';

  @override
  String get transactionTrackRefund => 'Track Refund';

  @override
  String get transactionSamePaymentMerge => 'Same payment (Merge)';

  @override
  String get transactionAllAccountsCards => 'All accounts & cards';

  @override
  String get transactionAnyAmount => 'Any';

  @override
  String get transactionMinAmount => 'Min Amount';

  @override
  String get transactionMaxAmount => 'Max Amount';

  @override
  String get transactionAllCategories => 'All categories';

  @override
  String get transactionFromDate => 'From date';

  @override
  String get transactionToDate => 'To date';

  @override
  String get transactionMinExceedsMax =>
      'Minimum amount cannot exceed maximum amount.';

  @override
  String transactionSelectedCount(int count) {
    return '$count selected';
  }

  @override
  String get transactionMoveSelectedToTrash => 'Move selected to Trash';

  @override
  String get transactionImportStatementTooltip =>
      'Import bank statement (PDF, Excel, CSV)';

  @override
  String get transactionFilterTooltip => 'Filter transactions';

  @override
  String transactionFilterActiveTooltip(int count) {
    return 'Filter transactions ($count active)';
  }

  @override
  String get transactionClearSearchTooltip => 'Clear transaction search';

  @override
  String transactionEntriesCount(int count) {
    return '$count entries';
  }

  @override
  String get transactionClearFilters => 'Clear filters';

  @override
  String transactionAmountPrefix(String amount) {
    return 'Amount: $amount';
  }

  @override
  String transactionAmountRange(String min, String max) {
    return '₹$min–₹$max';
  }

  @override
  String transactionAmountMinimum(String amount) {
    return '≥ ₹$amount';
  }

  @override
  String transactionAmountMaximum(String amount) {
    return '≤ ₹$amount';
  }

  @override
  String transactionUnderAmount(String amount) {
    return 'Under ₹$amount';
  }

  @override
  String transactionAboveAmount(String amount) {
    return 'Above ₹$amount';
  }

  @override
  String get transactionAmount500To2000 => '₹500 – ₹2,000';

  @override
  String get transactionFilterEmergency => 'Emergency';

  @override
  String get transactionFilterInvestment => 'Investment';

  @override
  String get transactionMonthJan => 'Jan';

  @override
  String get transactionMonthFeb => 'Feb';

  @override
  String get transactionMonthMar => 'Mar';

  @override
  String get transactionMonthApr => 'Apr';

  @override
  String get transactionMonthMay => 'May';

  @override
  String get transactionMonthJun => 'Jun';

  @override
  String get transactionMonthJul => 'Jul';

  @override
  String get transactionMonthAug => 'Aug';

  @override
  String get transactionMonthSep => 'Sep';

  @override
  String get transactionMonthOct => 'Oct';

  @override
  String get transactionMonthNov => 'Nov';

  @override
  String get transactionMonthDec => 'Dec';

  @override
  String get trashInvestmentTypeBuy => 'Buy';

  @override
  String get trashInvestmentTypeSell => 'Sell';

  @override
  String get themePresetSaveDialogTitle => 'Save custom preset';

  @override
  String get themePresetNameLabel => 'Preset name';

  @override
  String get themePresetNameHint => 'e.g. My Emerald';

  @override
  String get themeAppearanceStudioTitle => 'Appearance & Tab Colour Studio';

  @override
  String get themeDisplayModeLabel => 'Display Mode';

  @override
  String get themeModeSystem => 'System';

  @override
  String get themeModeLight => 'Light';

  @override
  String get themeModeDark => 'Dark';

  @override
  String get themeAdvancedTitle => 'Advanced';

  @override
  String get themeAdvancedDescription =>
      'Layout, navigation, per-tab colours and custom controls';

  @override
  String get themeDashboardLayoutPresetLabel => 'Dashboard Layout Preset';

  @override
  String get themeSidebarNavigationStyleLabel => 'Sidebar Navigation Style';

  @override
  String get themeCustomizeTabScopeLabel => 'Customize Per Tab or Globally';

  @override
  String get themeAllTabsGlobalLabel => 'All Tabs (Global)';

  @override
  String get themeGlobalPreviewLabel => 'Global Preview';

  @override
  String themeTabPreviewLabel(String tab) {
    return '$tab Tab Preview';
  }

  @override
  String get themePreviewContrastDescription =>
      'Live surface, card & chart contrast';

  @override
  String get themeColorPalettesLabel => 'Colour Palettes';

  @override
  String get themeSaveCurrentPalettePreset => 'Save current colours as preset';

  @override
  String get themeCustomColorPickerAllTabs => 'Custom Colour Picker (All Tabs)';

  @override
  String themeCustomColorPickerTab(String tab) {
    return 'Custom Colour Picker ($tab Tab)';
  }

  @override
  String get themeColorPickerHelp =>
      'Tap any role to open the HSV spectrum & hex colour picker.';

  @override
  String themeColorRoleLabel(String role) {
    return '$role Colour';
  }

  @override
  String themeColorValueDescription(String description, String value) {
    return '$description • $value';
  }

  @override
  String get themeAccentColorRole => 'Accent';

  @override
  String get themeAccentColorDescription =>
      'Buttons, highlights & active badges';

  @override
  String get themeBackgroundColorRole => 'Background';

  @override
  String get themeBackgroundColorDescription => 'Page canvas background';

  @override
  String get themeCardColorRole => 'Card';

  @override
  String get themeCardColorDescription => 'Containers, tiles & sidebar';

  @override
  String get themeChartColorRole => 'Chart';

  @override
  String get themeChartColorDescription => 'Graphs & secondary accents';

  @override
  String themeResetTabToGlobalPalette(String tab) {
    return 'Reset $tab tab to global palette';
  }

  @override
  String get themePresetEmeraldGreen => 'Emerald Green';

  @override
  String get themePresetCoralDarkGlass => 'Coral Dark Glass';

  @override
  String get themePresetRoseLatte => 'Rose Latte';

  @override
  String get themePresetOceanTeal => 'Ocean Teal';

  @override
  String get themePresetMidnight => 'Midnight';

  @override
  String get themePresetSoftWarmGlass => 'Soft Warm Glass';

  @override
  String get themeLayoutCleanBentoLabel => 'Clean Bento';

  @override
  String get themeLayoutCleanBentoSubtitle =>
      'Airy grid, stat tiles & share donut';

  @override
  String get themeLayoutPortalGlassLabel => 'Portal Glass';

  @override
  String get themeLayoutPortalGlassSubtitle =>
      'Hero KPIs, progress ring & rising bars';

  @override
  String get themeLayoutAnalyticsSuiteLabel => 'Analytics Suite';

  @override
  String get themeLayoutAnalyticsSuiteSubtitle =>
      'Multi-series area, gauges & stacked bars';

  @override
  String get themeLayoutSplitSummaryLabel => 'Split Summary Panel';

  @override
  String get themeLayoutSplitSummarySubtitle =>
      'Main canvas + pinned right balance & budget panel';

  @override
  String get themeSidebarCollapsibleFlyOutLabel => 'Collapsible Glass Fly-Out';

  @override
  String get themeSidebarCollapsibleFlyOutSubtitle =>
      'Expanding menu, badges & hover fly-out submenus';

  @override
  String get themeSidebarFloatingPillAccordionLabel =>
      'Floating Pill Accordion';

  @override
  String get themeSidebarFloatingPillAccordionSubtitle =>
      'Floating glass rail, sliding highlight & inline dropdowns';

  @override
  String themeColorPickerTitle(String component) {
    return 'Pick $component Colour';
  }

  @override
  String get themeColorPickerHexLabel => 'Hex Code';

  @override
  String get themeColorPickerSample => 'Sample Aa';

  @override
  String get themeColorPickerQuickPalette => 'Quick Colour Palette';

  @override
  String get themeColorPickerApply => 'Apply Colour';

  @override
  String get themeSwitchDashboardLayoutTooltip =>
      'Switch dashboard layout & colours';

  @override
  String get txDetectorIgnoredMessage =>
      'Ignored: either not a valid debit/credit message, app channel is disabled, or duplicate.';

  @override
  String get txDetectorTitle => 'SMS & Notification Auto-Detect';

  @override
  String get txDetectorDesktopNotice =>
      'Live SMS BroadcastReceiver & NotificationListenerService run natively on Android. You can configure app rules and test the 3-option detection workflow below.';

  @override
  String get txDetectorEnableTitle => 'Enable Auto-Detection';

  @override
  String get txDetectorEnableSubtitle =>
      'Detect eligible Bank SMS & payment notifications automatically';

  @override
  String get txDetectorSmsPermissionTitle => 'Android SMS Permission';

  @override
  String get txDetectorSmsPermissionGranted =>
      'Granted — listening for bank debit/credit SMS';

  @override
  String get txDetectorSmsPermissionPrompt =>
      'Tap to grant RECEIVE_SMS / READ_SMS permission';

  @override
  String get txDetectorAvailableOnAndroid => 'Available on Android builds';

  @override
  String get txDetectorGrantButton => 'Grant';

  @override
  String get txDetectorNotificationAccessTitle =>
      'Payment App Notification Access';

  @override
  String get txDetectorNotificationAccessEnabled =>
      'Enabled in Android Notification Access';

  @override
  String get txDetectorNotificationAccessPrompt =>
      'Enable MyMoney inside Android Notification Access';

  @override
  String get txDetectorSettingsButton => 'Settings';

  @override
  String get txDetectorAppChannelControls => 'Per-App & Channel Controls';

  @override
  String get txDetectorTestPrompt => 'Test Detection Prompt';

  @override
  String get txDetectorSourceAppSmsLabel => 'Source App / SMS';

  @override
  String get txDetectorBankSms => 'Bank SMS';

  @override
  String get txDetectorSampleBodyLabel => 'Sample SMS / Notification Body';

  @override
  String get txDetectorParsePromptButton => 'Parse & Show 3-Option Popup';

  @override
  String txDetectorRecentHistory(int count) {
    return 'Recent Detection History ($count)';
  }

  @override
  String get txDetectorNoHistory =>
      'No SMS or notification alerts recorded yet.';

  @override
  String txDetectorHistoryStatus(String status) {
    return 'Status: $status';
  }

  @override
  String get txDetectorStatusPending => 'Pending';

  @override
  String get txDetectorStatusAutoFed => 'Automatically added';

  @override
  String get txDetectorStatusEditedSaved => 'Saved after editing';

  @override
  String get txDetectorStatusIgnored => 'Ignored';

  @override
  String get txDetectorStatusMerged => 'Merged';

  @override
  String get analysisOverallIncomeVsExpenses => 'Overall Income vs Expenses';

  @override
  String get analysisOverallIncome => 'Overall Income';

  @override
  String get analysisOverallExpensesInclBuy => 'Overall Expenses (incl. Buy)';

  @override
  String get analysisCardsAccountsBreakdown => 'Cards & Accounts Breakdown';

  @override
  String get analysisCardsAccountsSubtitle =>
      'Balances, income, spending, and transfers per card/account (transfers do not alter Total Balance).';

  @override
  String analysisIncomeAmount(String value) {
    return 'Income: $value';
  }

  @override
  String analysisSpentAmount(String value) {
    return 'Spent: $value';
  }

  @override
  String analysisTransferOutAmount(String value) {
    return 'Transfer Out: $value';
  }

  @override
  String get analysisNoExpenseCategories =>
      'No expense categories yet. Add a transaction to see your breakdown.';

  @override
  String get analysisNoAccountActivity =>
      'No card or account activity recorded yet.';

  @override
  String get analysisCategoryBreakdown => 'Category Breakdown';

  @override
  String chartHistogramTitle(String scope) {
    return 'Histogram • Spend Size Distribution ($scope)';
  }

  @override
  String chartHistogramSubtitle(int count) {
    return '$count-bracket transaction size distribution with exact counts';
  }

  @override
  String get chartHistogramEmpty => 'No expense transactions for histogram.';

  @override
  String chartWeekdayTitle(String scope) {
    return 'Weekday Pattern • Spending by Day ($scope)';
  }

  @override
  String get chartWeekdaySubtitle =>
      'Mon–Fri vs weekend (Sat–Sun) outflow intensity across active days';

  @override
  String get chartInteractiveLabel => 'Interactive chart';

  @override
  String chartTitleLabel(String title) {
    return '$title chart';
  }

  @override
  String chartBandLabel(int index) {
    return 'Band $index';
  }

  @override
  String get chartRangeLabel => 'Range';

  @override
  String get chartTransactionsLabel => 'Transactions';

  @override
  String chartDebitCount(int count) {
    return '$count debits';
  }

  @override
  String get chartSpendLabel => 'Spend';

  @override
  String get chartCountLabel => 'Count';

  @override
  String chartDataPointCount(int count) {
    return '$count data points';
  }

  @override
  String chartSelectedDataPoint(int index, int total) {
    return 'Data point $index of $total';
  }

  @override
  String get chartPointNavigationHint =>
      'Use the previous and next data point accessibility actions to inspect the chart.';

  @override
  String get chartSelectPreviousPoint => 'Select previous data point';

  @override
  String get chartSelectNextPoint => 'Select next data point';

  @override
  String get marketWatchSubtitleLocalized =>
      'Indian gold & silver • Indicative tradeable rates';

  @override
  String get marketSearchChartsHint =>
      'Search stocks, ETFs, Gold, Silver, Copper graphs...';

  @override
  String get marketSearchRatesHint =>
      'Search stocks, ETFs, Gold, Silver, Copper live rates...';

  @override
  String get marketClearSearch => 'Clear search';

  @override
  String marketViewGraph(String asset) {
    return '$asset • View Graph';
  }

  @override
  String marketLoadChart(String symbol) {
    return 'Load \"$symbol\" chart';
  }

  @override
  String get marketRefreshPrices => 'Refresh prices';

  @override
  String get marketAutoRefresh => 'Auto refresh';

  @override
  String get marketRefreshAutomatic => 'Automatic (6 hours)';

  @override
  String marketRefreshEveryHours(int hours) {
    return 'Every $hours hours';
  }

  @override
  String get marketCheckingLatestPrices => 'Checking latest prices…';

  @override
  String get marketManualRefreshAvailable => 'Manual refresh is available';

  @override
  String marketNextManualRefresh(int seconds) {
    return 'Next manual refresh in ${seconds}s';
  }

  @override
  String get marketLastUpdatedUnavailable => 'Last updated: Not yet available';

  @override
  String marketLastUpdated(String date) {
    return 'Last updated: $date';
  }

  @override
  String marketNextAutomaticCheck(String date) {
    return 'Next automatic check: $date';
  }

  @override
  String get marketSourceDisclaimer =>
      'Source: OroPocket public price feed. Rates are INR per gram, before GST on buy rates. These are published tradeable quotes, not city-specific retail rates or a global spot benchmark. Existing saved prices remain visible if the source is unavailable.';

  @override
  String get marketSavedQuote => 'Saved quote';

  @override
  String get marketNoSavedQuote => 'No saved quote';

  @override
  String get marketStaleQuote => 'Stale quote';

  @override
  String get marketNoSavedQuoteYet => 'No saved quote yet';

  @override
  String marketLastSavedPrice(String date) {
    return 'Last saved price from $date';
  }

  @override
  String get marketPhysicalCopperTitle =>
      'Physical Copper — LME Cathode Benchmark';

  @override
  String get marketCopperGradeSourceLine =>
      'Grade-A Copper cash • Indicative INR/kg • Westmetall LME + Frankfurter FX';

  @override
  String get marketRefreshCopperBenchmark => 'Refresh copper benchmark';

  @override
  String marketLmePublicationDate(String date) {
    return 'LME publication date: $date';
  }

  @override
  String get marketCopperBenchmarkDisclaimer =>
      'Global LME cash-settlement benchmark converted using Frankfurter USD/INR. Distinct from local Copper Scrap rates; excludes India premium, GST and freight.';

  @override
  String get marketDailyBenchmarkHistory => 'Daily benchmark history';

  @override
  String marketSavedRecords(int count) {
    return '$count saved records';
  }

  @override
  String get marketCopperHistoryEmpty =>
      'No history yet. Refresh to save the first record.';

  @override
  String get marketCopperNoSavedBenchmark => 'No saved benchmark yet';

  @override
  String marketCopperBenchmarkUpdated(int count, String date) {
    return 'Updated $count daily records. Latest LME date: $date';
  }

  @override
  String get marketCopperBenchmarkUnavailable =>
      'Source temporarily unavailable; the last saved price and date are retained.';

  @override
  String get marketCopperBenchmarkLoadError =>
      'Could not load saved copper benchmark.';

  @override
  String get marketCopperRefreshError =>
      'Could not refresh the copper benchmark.';

  @override
  String get marketScrapTitle => 'Copper & Scrap Market';

  @override
  String get marketReloadSavedRates => 'Reload saved rates';

  @override
  String get marketSelectCity => 'Select city';

  @override
  String get marketSelectMarketCity => 'Select market city';

  @override
  String get marketSearchIndianCity => 'Search Indian city';

  @override
  String marketUpdatedMaterialRates(int count) {
    return 'Updated $count material rates; local quotes and the India-wide stainless benchmark are labelled by source.';
  }

  @override
  String get marketNoSupportedMetalQuotes =>
      'Source returned no supported metal quotes.';

  @override
  String get marketSourceUnavailableSavedQuotes =>
      'Market source temporarily unavailable; last saved quotes are shown.';

  @override
  String get marketCopperScrap => 'Copper Scrap';

  @override
  String get marketIronScrap => 'Iron Scrap';

  @override
  String get marketSteelScrap => 'Steel Scrap';

  @override
  String get marketIronSteelScrap => 'Iron / Steel Scrap';

  @override
  String get marketAluminiumScrap => 'Aluminium Scrap';

  @override
  String get marketBrassScrap => 'Brass Scrap';

  @override
  String get marketZincScrap => 'Zinc Scrap';

  @override
  String get marketLeadScrap => 'Lead Scrap';

  @override
  String get marketNickelScrap => 'Nickel Scrap';

  @override
  String get marketStainlessSteelScrap => 'Stainless Steel Scrap';

  @override
  String get marketFresh => 'Fresh';

  @override
  String get marketDelayed => 'Delayed';

  @override
  String get marketStale => 'Stale';

  @override
  String marketFreshnessWithDate(String status, String date) {
    return '$status • $date';
  }

  @override
  String get marketNoVerifiedQuoteSaved => 'No verified quote saved';

  @override
  String get marketNoQuote => 'No quote';

  @override
  String marketRatePerUnit(String unit) {
    return 'Rate / $unit';
  }

  @override
  String marketSourcePrefix(String source) {
    return 'Source: $source';
  }

  @override
  String get marketNationalRecyclingSource =>
      'National Recycling (published recycler buying rate)';

  @override
  String marketPublishedRange(String low, String high) {
    return 'Published range: ₹$low–₹$high / kg';
  }

  @override
  String get marketIronSteelRateDisclaimer =>
      'Displayed rate is the indicative midpoint. Final rate depends on grade, quantity and inspection.';

  @override
  String get marketStainlessBenchmarkDisclaimer =>
      'India-wide indicative benchmark; not a city-specific recycler offer.';

  @override
  String get marketMoreScrapCategoriesHistory =>
      'More scrap categories & history';

  @override
  String get marketScrapCategoriesSubtitle =>
      'Brass, Aluminium, Zinc, Lead, Nickel, Iron/Steel & saved history';

  @override
  String get marketScrapRates => 'Scrap rates';

  @override
  String get marketScrapRatesSubtitle =>
      'Category and grade-wise recycler rates • INR/kg';

  @override
  String get marketSavedHistory => 'Saved history';

  @override
  String get marketUnknownDate => 'Unknown date';

  @override
  String get marketUnknownSource => 'Unknown source';

  @override
  String get marketNoScrapQuoteDisclaimer =>
      'No verified Copper/Scrap quote is saved for this service area. Only published source rates are displayed; unsupported prices are not estimated.';

  @override
  String get marketNoSavedScrapRate =>
      'No verified quote saved for this service area.';

  @override
  String get marketNoHistoryYet => 'No saved price history is available yet.';

  @override
  String get marketCopperNoQuote => 'No saved Copper/Scrap price yet.';

  @override
  String get marketSourceUpdated =>
      'Source: National Recycling (published recycler buying rate)';

  @override
  String get syncStatusSyncing => 'Syncing…';

  @override
  String get syncStatusSynced => 'Synced';

  @override
  String get syncStatusOfflineQueued => 'Offline — queued';

  @override
  String get syncStatusPaused => 'Sync paused';

  @override
  String marketCopperSourceDetails(
    String source,
    String cash,
    String threeMonth,
    String fx,
    String date,
  ) {
    return '$source; Cash $cash USD/t$threeMonth; USD/INR $fx; FX date $date. Indicative benchmark only; India premium, GST and freight excluded.';
  }

  @override
  String get marketHistoricalAnalysis => 'Historical Market Analysis';

  @override
  String get marketHistoricalAnalysisSubtitle =>
      'Charts, comparisons and price history';

  @override
  String get marketSearchGoldSubtitle => 'Live Indian bullion rate & chart';

  @override
  String get marketSearchSilverSubtitle => 'Live Indian silver rate & chart';

  @override
  String get marketSearchPhysicalCopper => 'Physical Copper';

  @override
  String get marketSearchPhysicalCopperSubtitle =>
      'LME/INR copper benchmark & chart';

  @override
  String get marketSearchEtfSubtitle => 'Groww live ETF rate & candles';

  @override
  String analysisInvestmentCategory(String category) {
    return 'Investment • $category';
  }

  @override
  String analysisTransferInAmount(String value) {
    return 'Transfer In: $value';
  }

  @override
  String get syncErrorAuthentication =>
      'Sync paused: sign out and sign in again to reconnect securely.';

  @override
  String get syncErrorRateLimit =>
      'Sync paused: too many requests. Please try again shortly.';

  @override
  String get syncErrorGeneric =>
      'Sync paused: your data is safe on this device. Try again shortly.';

  @override
  String get lendingLoadError =>
      'Could not load lending records. Please try again.';

  @override
  String get calendarTitle => 'Calendar';

  @override
  String get calendarDescription =>
      'Tap any date to inspect cashflow and investment flows.';

  @override
  String get calendarToday => 'Today';

  @override
  String get calendarPreviousMonth => 'Previous month';

  @override
  String get calendarNextMonth => 'Next month';

  @override
  String get calendarMonthSummary => 'MONTH SUMMARY';

  @override
  String get calendarIncome => 'Income';

  @override
  String get calendarExpenses => 'Expenses';

  @override
  String get calendarInvestmentBuy => 'Investment BUY';

  @override
  String get calendarInvestmentSell => 'Investment SELL';

  @override
  String get calendarNetMovement => 'Net Movement';

  @override
  String get calendarOneTransaction => '1 transaction';

  @override
  String calendarTransactionCount(int count) {
    return '$count transactions';
  }

  @override
  String get calendarNoTransactions => 'No transactions on this date.';

  @override
  String get termsVersion => 'Version 2.0 · Effective 29 December 2026';

  @override
  String get termsScreenTitle => 'Terms & Conditions';

  @override
  String get termsIntro =>
      'Please read these Terms & Conditions carefully before accessing or using MyMoney. By installing, creating an account, or using any feature of the app, you acknowledge and agree to these terms.';

  @override
  String get termsSection1Title =>
      '1. Nature of Service & Non-Regulated Status';

  @override
  String get termsSection1Body =>
      'MyMoney is a personal finance tracking, budgeting, record-keeping, and informational utility. It is NOT a bank, NBFC, payment aggregator, payment system operator, SEBI-registered investment adviser, research analyst, stockbroker, depository participant, chartered accountant, or legal/tax authority. MyMoney does not hold customer funds, execute payments or trades, process UPI transactions, or guarantee financial outcomes.';

  @override
  String get termsSection2Title =>
      '2. No Financial, Investment, Tax, or Legal Advice';

  @override
  String get termsSection2Body =>
      'Nothing displayed inside MyMoney—including budgets, charts, suggestions, spending alerts, savings projections, calculators (EMI, SIP, GST, FD, RD), or automated insights—constitutes financial, investment, legal, accounting, or tax advice. All investments (stocks, IPOs, mutual funds, gold, silver, commodities, FDs/RDs) carry risk; market-linked products can lose value and past performance is not indicative of future results. Always consult a qualified, SEBI-registered, or licensed professional before making financial or tax decisions.';

  @override
  String get termsSection3Title =>
      '3. Market Data, Commodity Benchmarks & External Sources';

  @override
  String get termsSection3Body =>
      'Live market rates, historical charts, FX rates, and commodity benchmarks (such as gold, silver, or copper references) are retrieved from free/public third-party sources where available. Data may be delayed, incomplete, interrupted, discontinued, or inaccurate due to upstream changes, network issues, or rate limits. MyMoney provides no warranty of real-time accuracy, completeness, or fitness for trading, and never generates synthetic or fabricated quotes as live data.';

  @override
  String get termsSection4Title =>
      '4. Statement/CAS Import, OCR Scanning & AI Assistant';

  @override
  String get termsSection4Body =>
      'Bank statement parsing (PDF/CSV), CAS portfolio imports, bill/receipt OCR scanning, SMS/notification auto-detection, and AI assistant responses are automated convenience tools that may misread amounts, dates, merchants, categories, duplicate entries, or context. You are solely responsible for reviewing and verifying every imported transaction, scanned receipt, holding quantity, balance, and AI-generated answer against your official bank, broker, CDSL/NSDL/CAMS/KFintech statements, or primary documents.';

  @override
  String get termsSection5Title =>
      '5. RBI Payment-Protection & Interest/Compensation Estimators';

  @override
  String get termsSection5Body =>
      'Features that track failed-payment timelines, turnaround time (TAT) reminders, or estimated delayed-refund interest/compensation are purely informational aids based on general reference guidelines. They do not determine legal entitlement, force refunds, or replace official grievance redressal. You must independently verify current RBI circulars, NPCI rules, and your bank/PSP/merchant terms, and pursue any dispute through official bank grievance officers or the RBI Integrated Ombudsman Scheme.';

  @override
  String get termsSection6Title =>
      '6. Local-First Storage (mymoney.db), Cloud Sync & Backups';

  @override
  String get termsSection6Body =>
      'MyMoney operates on a local-first architecture using an on-device SQLite database (mymoney.db). If you enable optional cloud sync, backups, or household sharing, your synced data is transmitted to and stored on configured third-party cloud infrastructure subject to their terms and availability. Do not rely on MyMoney as your sole copy of financial, accounting, or tax records—you are responsible for exporting and keeping independent backups.';

  @override
  String get termsSection7Title =>
      '7. Device Security, Credentials & Third-Party Services/APIs';

  @override
  String get termsSection7Body =>
      'You are responsible for safeguarding your device, screen lock, biometric/PIN app lock, account passwords, recovery keys, and any API keys or exported backup files. External features (such as authentication, cloud sync, OTP/messaging, app updates via GitHub Releases, or market-data feeds) depend on third-party services outside MyMoney\'s control. MyMoney is not responsible for outages, policy changes, security incidents, or data handling by third-party providers.';

  @override
  String get permissionNotificationsTitle => 'Notifications';

  @override
  String get permissionNotificationsRationale =>
      'Get timely alerts for budget limits, autopay debits, and Lent/Borrowed due-date reminders.';

  @override
  String get permissionSmsTitle => 'SMS / Notification Listener';

  @override
  String get permissionSmsRationale =>
      'Automatically detect UPI and bank transaction alerts on Android so you never miss logging an expense. Strictly on-device.';

  @override
  String get permissionOverlayTitle => 'Display Over Other Apps';

  @override
  String get permissionOverlayRationale =>
      'Show a lightweight quick-add prompt right after completing a payment on Android.';

  @override
  String get permissionCameraTitle => 'Camera (Bill Scan OCR)';

  @override
  String get permissionCameraRationale =>
      'Scan paper receipts and invoices directly to extract merchant, total, and line items.';

  @override
  String get permissionLocationTitle => 'Location (Regional Defaults)';

  @override
  String get permissionLocationRationale =>
      'Used solely to suggest your preferred regional language (English, Hindi, Marathi) and default currency. Never shared.';

  @override
  String permissionStepProgress(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get permissionDontAskAgain => 'Don\'t ask again';

  @override
  String get permissionNotNow => 'Not now';

  @override
  String get permissionAllow => 'Allow';

  @override
  String get newsBackTooltip => 'Back';

  @override
  String get newsRefreshingTooltip => 'Refreshing news';

  @override
  String get newsRefreshTooltip => 'Refresh news';

  @override
  String get newsFeedEnabledDescription =>
      'Cyber fraud alerts, scams, daily finance & RBI updates';

  @override
  String get newsFeedDisabledDescription =>
      'Off · no news is fetched in the background';

  @override
  String get newsFeedTurnedOff => 'Finance News is turned off';

  @override
  String get newsFeedTurnedOffDescription =>
      'Turn it on whenever you want a concise Indian finance news feed.';

  @override
  String get newsTurnOnFeed => 'Turn on Finance News';

  @override
  String get newsUnavailable =>
      'News is temporarily unavailable. Check your connection and try again.';

  @override
  String get newsRefreshShowingSaved =>
      'Could not refresh. Showing the last saved headlines.';

  @override
  String get newsCouldNotOpenArticle => 'Could not open this article.';

  @override
  String get newsJustNow => 'just now';

  @override
  String newsMinutesAgo(int count) {
    return '${count}m ago';
  }

  @override
  String newsHoursAgo(int count) {
    return '${count}h ago';
  }

  @override
  String newsDaysAgo(int count) {
    return '${count}d ago';
  }

  @override
  String newsMonthsAgo(int count) {
    return '${count}mo ago';
  }

  @override
  String get newsCategoryAll => 'All';

  @override
  String get newsCategoryScamAlerts => 'Scam Alerts';

  @override
  String get newsCategoryCyberCrime => 'Cyber Crime';

  @override
  String get newsCategoryFinance => 'Finance';

  @override
  String get newsCategoryRbiPolicy => 'RBI & Policy';

  @override
  String get newsBadgeScamAlert => 'Scam Alert';

  @override
  String get newsBadgeCyber => 'Cyber';

  @override
  String newsUpdatedAt(String time) {
    return 'Updated $time';
  }

  @override
  String get newsLoadingHeadlines => 'Loading the latest headlines…';

  @override
  String get newsNoSavedHeadlines =>
      'No saved headlines yet. Refresh when you are online.';

  @override
  String get newsNoCategoryHeadlines => 'No headlines in this category yet.';

  @override
  String get newsDisclaimer =>
      'News links open the publisher’s site. Headlines are informational and not investment advice.';

  @override
  String coinsWalletTooltip(int count) {
    return 'MyMoney Coins Wallet ($count coins)';
  }

  @override
  String coinsWalletEarnDescription(int count) {
    return 'Earn +$count coins each time you scan a unique bill';
  }

  @override
  String get coinsWalletBalanceLabel => 'CURRENT BALANCE';

  @override
  String coinsWalletBalance(int count) {
    return '$count Coins';
  }

  @override
  String coinsWalletRewardRate(int count) {
    return '+$count / bill';
  }

  @override
  String get coinsWalletFutureRewardsNotice =>
      'Rewards & redemptions are coming in future updates — keep scanning bills and collecting coins!';

  @override
  String get coinsWalletHistoryTitle => 'COIN HISTORY';

  @override
  String coinsWalletNoCoinsYet(int count) {
    return 'No coins yet. Scan a bill to earn your first +$count Coins!';
  }

  @override
  String get assistantClearChat => 'Clear chat';

  @override
  String get assistantInformationalNotice =>
      'Informational only—double-check your records. A compact finance summary and your question are sent only to the server-side assistant when configured; otherwise answers use the local analyzer.';

  @override
  String get assistantInputHint => 'Ask about your saved finances…';

  @override
  String get assistantSendMessage => 'Send message';

  @override
  String get assistantTermsAndRisk => 'Terms & Risk Disclosure';

  @override
  String get assistantWelcomeTitle => 'How can I help?';

  @override
  String get assistantWelcomeDescription =>
      'Ask about your recent expenses, monthly totals, budget, balance, or portfolio.';

  @override
  String get assistantLiveStatus => 'Live AI';

  @override
  String get assistantLocalStatus => 'Local Analyzer';

  @override
  String get assistantLiveConnected => 'Connected to Live AI';

  @override
  String assistantLiveConnectedModel(String model) {
    return 'Connected to Live AI ($model)';
  }

  @override
  String get assistantLocalAnalyzerTooltip =>
      'Using the on-device Local Analyzer';

  @override
  String get assistantCopyReply => 'Copy reply';

  @override
  String get assistantReplyCopied => 'Reply copied';

  @override
  String get assistantPromptSpending => 'Analyze my spending';

  @override
  String get assistantPromptMonthlyBreakdown => 'Show my monthly breakdown';

  @override
  String get assistantPromptSavingsRate => 'Check my savings rate';

  @override
  String get assistantPromptBudgetComparison => 'Compare budget vs actual';

  @override
  String get assistantPromptEmergencyRunway => 'Estimate emergency runway';

  @override
  String get assistantPromptUpcomingAutopays => 'Review upcoming autopays';

  @override
  String get assistantPromptRefunds => 'Check refunds';

  @override
  String get assistantPromptMetalPrices => 'Gold, Silver & Copper prices';

  @override
  String get assistantPromptSaveMore => 'How can I save more?';

  @override
  String get assistantPromptPlanAmount => 'Plan my ₹10L';

  @override
  String get assistantThinking => 'Thinking';

  @override
  String get cardOffersHeading => 'Card Offers & Points Optimizer';

  @override
  String get cardOffersDescription =>
      'Check discounts, lounge access rules, fee waivers, and the best redemption paths for your reward points.';

  @override
  String get cardOffersCardLabel => 'Which card do you have?';

  @override
  String get cardOffersCardHint => 'e.g., HDFC Regalia Gold, SBI Cashback';

  @override
  String get cardOffersPointsLabel => 'Current reward points (optional)';

  @override
  String get cardOffersPointsHint => 'e.g., 12500';

  @override
  String get cardOffersLookupLoading => 'Checking live benefits…';

  @override
  String get cardOffersLookup => 'Find Offers & Best Redemption';

  @override
  String get cardOffersSavedCards => 'Your Saved Cards';

  @override
  String get cardOffersDisclaimer =>
      'Offers and redemption policies can change — verify with your issuing bank before transacting.';

  @override
  String get cardOffersWebGrounded => 'Web-grounded';

  @override
  String get cardOffersLiveAi => 'Live AI';

  @override
  String get cardOffersOfflineGuide => 'Offline Guide';

  @override
  String get cardOffersHowToAvail => 'How to Avail';

  @override
  String get cardOffersSources => 'Sources';

  @override
  String get cardOffersInvalidCard => 'Enter a valid card name.';

  @override
  String get studentOffersOpenSource => 'Open studentoffers.co';

  @override
  String get studentOffersHeading => 'Curated Student Discounts';

  @override
  String studentOffersResultCount(int shown, int total) {
    return '$shown of $total';
  }

  @override
  String studentOffersSnapshotNotice(String date) {
    return 'Offline snapshot from studentoffers.co ($date). Verify eligibility with your .edu / college email.';
  }

  @override
  String get studentOffersSearchHint =>
      'Search GitHub, Notion, AI tools, cloud…';

  @override
  String get studentOffersClearSearch => 'Clear search';

  @override
  String studentOffersNoMatches(String query) {
    return 'No offers match “$query”.';
  }

  @override
  String get studentOffersAllCategory => 'All';

  @override
  String get studentOffersCategoryAi => 'AI & Machine Learning';

  @override
  String get studentOffersCategoryDeveloperTools => 'Developer Tools';

  @override
  String get studentOffersCategoryDesign => 'Design & Creativity';

  @override
  String get studentOffersCategoryEducation => 'Learning & Education';

  @override
  String get studentOffersCategoryMedia => 'Media & Entertainment';

  @override
  String get studentOffersCategoryProductivity => 'Productivity';

  @override
  String get studentOffersCategoryScience => 'Science & Research';

  @override
  String get studentOffersCategorySecurity => 'Security & Privacy';

  @override
  String get studentOffersCategoryShopping => 'Shopping & Lifestyle';

  @override
  String get studentOffersCategoryMemberships => 'Student Memberships';

  @override
  String get studentOffersCategoryTravel => 'Travel & Finance';

  @override
  String get studentOffersGlobal => 'Global';

  @override
  String get studentOffersLimitedCountries => 'Limited Countries';

  @override
  String get studentOffersLimitedUniversities => 'Limited Universities';

  @override
  String get studentOffersGithubPack => 'GitHub Pack';

  @override
  String get studentOffersHowToAvail => 'How to Avail';

  @override
  String get studentOffersEligibilityTitle => '1. Eligibility Requirements';

  @override
  String get studentOffersStepsTitle => '2. Step-by-Step Redemption';

  @override
  String get studentOffersOfficialLink => 'Open Official Offer Link';

  @override
  String get studentOffersOpenOffer => 'Open Offer';

  @override
  String get studentOffersEligibilityGithub =>
      'Active student (13+) verified on GitHub Education with a valid school/college email, student ID, or enrollment letter.';

  @override
  String get studentOffersEligibilityJio =>
      'Eligible Jio 5G subscriber in India on a qualifying prepaid/postpaid plan (check MyJio app for banner eligibility).';

  @override
  String get studentOffersEligibilityInternshala =>
      'Verified Indian college student with an active Internshala account and valid college ID / student email.';

  @override
  String get studentOffersEligibilityIndia =>
      'Indian resident or student at an accredited Indian university/college. Keep your college ID or .edu/.ac.in email ready.';

  @override
  String get studentOffersEligibilitySheerId =>
      'Enrolled student verified via SheerID using your college name, email, or enrollment proof.';

  @override
  String studentOffersEligibilityLocation(String location) {
    return 'Eligible students located in $location with a valid school/university email or student ID card.';
  }

  @override
  String get studentOffersEligibilityGeneral =>
      'Enrolled student with a valid .edu / institutional email address or accepted student verification (college ID / enrollment letter).';

  @override
  String get studentOffersGithubStep =>
      'Sign in to GitHub Education and confirm your GitHub Student Developer Pack is active.';

  @override
  String studentOffersOpenLinkStep(String name) {
    return 'Tap “Open Official Offer Link” below to visit $name\'s student offer page.';
  }

  @override
  String studentOffersJioStep(String name) {
    return 'Log in with your Jio number in the MyJio app and locate the $name benefit banner.';
  }

  @override
  String get studentOffersCreateAccountStep =>
      'Create an account or sign in using your institutional (.edu / college) email address.';

  @override
  String studentOffersGithubUnlockStep(String name, String benefit) {
    return 'Authorize your GitHub account on $name to automatically unlock: $benefit.';
  }

  @override
  String get studentOffersVerifyStep =>
      'Complete student verification (email OTP, SheerID, or student ID upload) if prompted.';

  @override
  String get studentOffersConfirmBenefitStep =>
      'Confirm the discount or credits appear in your billing/account page before adding any payment method.';

  @override
  String get studentOffersRenewalTip =>
      'Check renewal and auto-pay rules: set a calendar reminder before the promotional period ends to avoid being charged the full price automatically.';

  @override
  String studentOffersRegionTip(String location) {
    return 'This perk is region-restricted ($location). Availability and pricing can vary if accessed from another country or via VPN.';
  }

  @override
  String get studentOffersGeneralTip =>
      'Keep a PDF/photo of your student ID handy in case your college domain is not auto-recognized. Offers may change without notice.';

  @override
  String cardOffersSavedCardPoints(String name, int points) {
    return '$name • $points pts';
  }

  @override
  String get cardOffersEligibilityTitle => '1. Eligibility & Thresholds';

  @override
  String get cardOffersRedemptionSteps => '2. Step-by-Step Redemption';

  @override
  String get cardOffersSearchOfficialBankPage =>
      'Search Official Bank Offer Page';

  @override
  String cardOffersOpenOfficialSource(String title) {
    return 'Open Official Link ($title)';
  }

  @override
  String get importBankStatementTitle => 'Import Bank Statement';

  @override
  String get importBankStatementDescription =>
      'Select a .pdf, .xlsx, .xls, or .csv bank / UPI statement.';

  @override
  String get importUploaded => 'Uploaded';

  @override
  String get importDefaultStatementFilename => 'statement';

  @override
  String get importReleaseOrTap => 'Release or tap to upload';

  @override
  String get importDropOrBrowse =>
      'Drop file or tap to browse (.pdf, .xlsx, .csv)';

  @override
  String get importCancel => 'Cancel';

  @override
  String get safeKeepingTitle => 'Safekeeping';

  @override
  String get safeKeepingSubtitle =>
      'Money given to someone to hold—or held for someone. Separate from expenses and loans.';

  @override
  String get safeKeepingSaved => 'Safekeeping entry saved.';

  @override
  String get safeKeepingDeleted => 'Entry moved to trash.';

  @override
  String get safeKeepingUndo => 'Undo';

  @override
  String get safeKeepingHistoryTitle => 'History';

  @override
  String get safeKeepingGivenOpenBalance => 'Given to hold · not returned';

  @override
  String get safeKeepingTakenOpenBalance => 'Taken to hold · not returned';

  @override
  String get safeKeepingNoEntries => 'No safekeeping entries yet.';

  @override
  String get safeKeepingAddEntry => 'Add entry';

  @override
  String get safeKeepingType => 'Direction';

  @override
  String get safeKeepingGiven => 'Given to hold';

  @override
  String get safeKeepingTaken => 'Taken to hold';

  @override
  String get safeKeepingPerson => 'Person';

  @override
  String get safeKeepingNameRequired => 'Enter the person\'s name.';

  @override
  String get safeKeepingAmount => 'Amount';

  @override
  String get safeKeepingAmountInvalid => 'Enter an amount greater than zero.';

  @override
  String get safeKeepingNotes => 'Notes (optional)';

  @override
  String get safeKeepingSave => 'Save entry';

  @override
  String get safeKeepingReturned => 'Returned';

  @override
  String get safeKeepingOpen => 'Still holding';

  @override
  String get safeKeepingActions => 'Entry actions';

  @override
  String get safeKeepingMarkReturned => 'Mark returned';

  @override
  String get safeKeepingDelete => 'Delete';

  @override
  String get gstToolsTitle => 'GST & bills';

  @override
  String get gstToolsSubtitle =>
      'Check GSTIN structure, understand taxpayer rules, scan bills and track coins.';

  @override
  String get gstCheckerTitle => 'GST taxpayer awareness';

  @override
  String get gstinInputLabel => 'GSTIN (15 characters)';

  @override
  String get gstinValidateButton => 'Check GSTIN';

  @override
  String get gstinIssueLength => 'GSTIN must contain exactly 15 characters.';

  @override
  String get gstinIssueFormat =>
      'GSTIN does not match the required character pattern.';

  @override
  String get gstinIssueState => 'The GSTIN state code is not recognized.';

  @override
  String get gstinIssuePan => 'The PAN portion of the GSTIN is invalid.';

  @override
  String get gstinIssueEntity => 'The GSTIN entity code is invalid.';

  @override
  String get gstinIssueMarker => 'The GSTIN registration marker is invalid.';

  @override
  String get gstinIssueCheckDigit => 'The GSTIN check digit does not match.';

  @override
  String get gstinFormatValid => 'Format and check digit are valid';

  @override
  String gstinStateCodeDetails(String code, String state) {
    return 'State code $code: $state. Format only—this does not confirm registration status.';
  }

  @override
  String get gstinNoRegistrationLookup =>
      'A valid format cannot confirm that a GST registration is active.';

  @override
  String get gstTaxpayerTypeLabel =>
      'Taxpayer type (confirm from GST certificate)';

  @override
  String get gstTypeUnknown => 'Select from certificate';

  @override
  String get gstTypeRegular => 'Regular';

  @override
  String get gstTypeComposition => 'Composition';

  @override
  String get gstTypeOther => 'Other / casual / exempt';

  @override
  String get gstTypeUnknownGuidance =>
      'Choose the registration type shown on the GST certificate. If offline or unsure, verify on the official portal; do not infer status from the GSTIN format alone.';

  @override
  String get gstTypeRegularGuidance =>
      'Regular taxpayers generally issue a tax invoice and collect GST on taxable supplies; exemptions, thresholds and other conditions apply. Reverse-charge (RCM) liability may fall on the recipient.';

  @override
  String get gstTypeCompositionGuidance =>
      'Eligible composition taxpayers pay levy under the scheme, generally cannot collect GST separately, issue a bill of supply and cannot claim input tax credit. Check eligibility and exceptions under current rules.';

  @override
  String get gstTypeOtherGuidance =>
      'Casual taxable persons may require registration and pay tax; exempt supplies and other categories have different rules. RCM can make the recipient liable—do not assume that “other” means exempt or no tax.';

  @override
  String get gstManualSelectionTitle => 'Offline or manual check';

  @override
  String get gstTaxCollectionTitle => 'Collection and document guidance';

  @override
  String get gstOnlineLookupTitle => 'Official status lookup';

  @override
  String get gstOnlineLookupBody =>
      'The official search may require internet access or CAPTCHA. If unavailable, check the GST certificate and choose the matching taxpayer type above.';

  @override
  String get gstOpenOfficialSearch => 'Open official taxpayer search';

  @override
  String get gstReferencesTitle => 'Official references and rule highlights';

  @override
  String get gstReferenceSearchTitle => 'GST portal: Search taxpayer';

  @override
  String get gstReferenceSearchBody =>
      'Check publicly available registration details on the official GST portal; availability and CAPTCHA can vary.';

  @override
  String get gstReferenceRulesTitle =>
      'CBIC: GST Acts, rules and notifications';

  @override
  String get gstReferenceRulesBody =>
      'Use current CBIC material to verify tax-invoice, bill-of-supply, composition, exemption and reverse-charge rules.';

  @override
  String get gstReferenceUpdatesTitle => 'GST portal: News and updates';

  @override
  String get gstReferenceUpdatesBody =>
      'Review official announcements and notifications for changes; this app does not fetch or certify live taxpayer status.';

  @override
  String get gstDisclaimer =>
      'Awareness information only—not legal or tax advice. GST treatment depends on registration status, the supply, location, thresholds, exemptions and current rules; consult a qualified professional or the relevant authority.';

  @override
  String get gstScanBillAction => 'Scan a bill';

  @override
  String get gstOpenCoinsAction => 'Coin wallet';

  @override
  String get gstLinkUnavailable => 'Could not open the reference link.';

  @override
  String get billScanChooseSource => 'Add a bill using';

  @override
  String get billScanCamera => 'Take a photo';

  @override
  String get billScanGallery => 'Choose from photos';

  @override
  String get billScanFiles => 'Browse receipt images or PDFs';

  @override
  String get billScanGstinLabel => 'GSTIN (optional)';

  @override
  String get billScanInvoiceNumberLabel => 'Invoice / bill number (optional)';

  @override
  String get coinsWalletDuplicateBillTag => 'Duplicate Bill';

  @override
  String get coinsWalletZeroCoins => '0 Coins';

  @override
  String get editProfilePhotoLabel => 'Edit Photo';

  @override
  String get changeProfilePhoto => 'Choose Profile Photo';

  @override
  String get removeProfilePhoto => 'Remove Photo';

  @override
  String get profilePhotoUpdated => 'Profile photo updated.';

  @override
  String get profilePhotoRemoved => 'Profile photo removed.';

  @override
  String get profilePhotoTooLarge =>
      'Please choose an image smaller than 2 MB.';

  @override
  String get profilePhotoPickFailed => 'Could not load selected photo.';

  @override
  String indicatorWarmingUp(int count) {
    return 'Warming up ($count bars)';
  }

  @override
  String indicatorNeedBars(int requiredCount) {
    return 'Need ≥$requiredCount bars';
  }

  @override
  String get safeKeepingUpdated => 'Safekeeping entry updated.';

  @override
  String get safeKeepingEditEntry => 'Edit entry';

  @override
  String get safeKeepingReopenEntry => 'Mark as open';

  @override
  String get dateLabel => 'Date';

  @override
  String get deleteLabel => 'Delete';

  @override
  String get principalAmountShort => 'Principal';

  @override
  String get interestRateShort => 'Interest Rate';

  @override
  String get finalAmountShort => 'Final Amount';

  @override
  String get zeroPercentSafekeeping => '0% (Safekeeping)';

  @override
  String get zeroPercentNoInterest => '0% (No Interest)';

  @override
  String get lendingAddEntryTitle => 'Add Lending / Borrowing';

  @override
  String get lendingEditEntryTitle => 'Edit Lending / Borrowing';

  @override
  String get startDateLabel => 'Start Date';

  @override
  String get optionalDueDateLabel => 'Optional Due Date';

  @override
  String get dueDateShortLabel => 'Due';

  @override
  String get remindBeforeDueDateLabel => 'Remind me before due date:';

  @override
  String lendingReminderDaysChip(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get simpleShort => 'Simple';

  @override
  String get compoundShort => 'Compound';

  @override
  String get lentShort => 'Lent';

  @override
  String get borrowedShort => 'Borrowed';

  @override
  String get borrowedLoansShort => 'Borrowed / Loans';

  @override
  String get settledLabel => 'Settled';

  @override
  String lendingRemindBeforeDays(int days) {
    return 'Remind ${days}d before';
  }

  @override
  String get reopenLabel => 'Reopen';

  @override
  String get markSettledLabel => 'Mark Settled';

  @override
  String get individualsTitle => 'Individuals';

  @override
  String get individualsSubtitle =>
      'Per-person net balances across Lent, Borrowed & Safekeeping';

  @override
  String get individualsSearchHint => 'Search person by name...';

  @override
  String get individualsEmptyTitle => 'No individual balances yet';

  @override
  String get individualsEmptySubtitle =>
      'Add Lent/Borrowed or Safekeeping entries to see each person\'s net balance here.';

  @override
  String individualsEntrySummary(int lendingCount, int safekeepingCount) {
    return '$lendingCount lending · $safekeepingCount safekeeping';
  }

  @override
  String get toReceiveLabel => 'To Receive';

  @override
  String get toPayLabel => 'To Pay';

  @override
  String get netPositionLabel => 'Net Position';

  @override
  String get obligationsCommitmentsTitle => 'Lending, Loans & Safekeeping';

  @override
  String get householdEditGroupDialogTitle => 'Edit Group';

  @override
  String get householdGroupCreated => 'Group created.';

  @override
  String get householdGroupUpdated => 'Group updated.';

  @override
  String get householdDeleteGroupTitle => 'Delete Group';

  @override
  String householdDeleteGroupConfirm(String name) {
    return 'Delete \"$name\" and all of its split balances? You can undo right after.';
  }

  @override
  String householdGroupDeleted(String name) {
    return '\"$name\" deleted.';
  }

  @override
  String get gstConstitutionIndividual => 'Individual / Proprietorship';

  @override
  String get gstConstitutionCompany => 'Company (Pvt Ltd / Public Ltd)';

  @override
  String get gstConstitutionHuf => 'Hindu Undivided Family (HUF)';

  @override
  String get gstConstitutionPartnership => 'Partnership Firm / LLP';

  @override
  String get gstConstitutionAop => 'Association of Persons (AOP)';

  @override
  String get gstConstitutionTrust => 'Trust';

  @override
  String get gstConstitutionBoi => 'Body of Individuals (BOI)';

  @override
  String get gstConstitutionLocalAuthority => 'Local Authority';

  @override
  String get gstConstitutionArtificialJuridical =>
      'Artificial Juridical Person';

  @override
  String get gstConstitutionGovernment => 'Government Department / PSU';

  @override
  String get gstConstitutionOther => 'Other Registered Entity';

  @override
  String get gstAutoDerivedTitle => 'Automatic Taxpayer Classification & Rules';

  @override
  String get gstAutoDerivedDefaultBody =>
      'Enter any 15-character GSTIN above to auto-derive its State jurisdiction, embedded PAN, business constitution, and registration sequence. Regular vs Composition scheme status is maintained on the official GSTN registry (verify via invoice header: Tax Invoice = Regular; Bill of Supply = Composition).';

  @override
  String gstAutoDerivedValidBody(String pan, int regCount, String stateName) {
    return 'Auto-derived from GSTIN: PAN $pan · State registration #$regCount in $stateName. Note: GSTIN structure identifies entity constitution and state; live scheme type (Regular vs Composition) and active/cancelled status come from GSTN or the seller\'s Tax Invoice / Bill of Supply.';
  }

  @override
  String get gstFieldGstin => 'GSTIN';

  @override
  String get gstFieldLegalName => 'Legal Name';

  @override
  String get gstFieldTradeName => 'Trade Name';

  @override
  String get gstFieldRegistrationDate => 'Registration / Effective Date';

  @override
  String get gstFieldConstitution => 'Constitution of Business';

  @override
  String get gstFieldGstinStatus => 'GSTIN Status';

  @override
  String get gstFieldTaxpayerType => 'Taxpayer Type';

  @override
  String get gstFieldJurisdictionState => 'Jurisdiction / State';

  @override
  String get gstFieldPrincipalPlace => 'Principal Place of Business';

  @override
  String get gstFieldAadhaarKyc => 'Aadhaar / e-KYC Status';

  @override
  String get gstFieldCoreActivity => 'Core Activity';

  @override
  String get gstFieldPanAndRegCount => 'Embedded PAN & Reg. #';

  @override
  String get gstPendingInput => 'Enter a 15-character GSTIN above';

  @override
  String get gstPendingValidGstin => 'Awaiting valid GSTIN';

  @override
  String get gstLivePortalRequiredNote =>
      'Requires official GSTN lookup (CAPTCHA-gated)';

  @override
  String get gstStatusNotChecked => 'Not checked yet';

  @override
  String get gstStatusChecksumValid =>
      'Format & Mod-36 checksum valid (verify live status on GSTN)';

  @override
  String get gstTaxpayerAutoClassificationValue =>
      'Regular / Composition (check Tax Invoice vs Bill of Supply or GSTN)';

  @override
  String get gstTaxpayerDefaultClassificationValue =>
      'Regular / Composition / Casual / SEZ (derived on GSTN or invoice)';

  @override
  String gstPrincipalPlaceDerived(String stateName) {
    return 'State: $stateName (full street address on GSTN)';
  }

  @override
  String get gstTrySampleLabel => 'Try Sample';

  @override
  String get gstSummaryTableTitle => 'GST Taxpayer Summary Table';

  @override
  String get gstInAppDocsTitle => 'In-App GST Reference Guides';

  @override
  String get gstDocAnatomyTitle => '15-Digit GSTIN Anatomy & Checksum';

  @override
  String get gstDocAnatomySubtitle =>
      'Understand State Code, PAN constitution letter, entity sequence, and Mod-36 check digit.';

  @override
  String get gstDocAnatomySec1Heading =>
      'How a 15-character GSTIN is structured';

  @override
  String get gstDocAnatomySec1Body =>
      '• Digits 1–2: State/UT code (e.g., 27 = Maharashtra, 29 = Karnataka, 07 = Delhi).\n• Characters 3–12: 10-character PAN of the business or proprietor.\n• Character 13: Entity registration number in that state (1–9, then A–Z).\n• Character 14: Default \'Z\'.\n• Character 15: Mod-36 checksum character calculated from the first 14 characters.';

  @override
  String get gstDocAnatomySec2Heading =>
      'Business Constitution from PAN (4th letter of PAN)';

  @override
  String get gstDocAnatomySec2Body =>
      'P = Individual/Proprietor · C = Company · F = Partnership/LLP · H = HUF · A = AOP · T = Trust · B = BOI · L = Local Authority · G = Government · J = Artificial Juridical Person.';

  @override
  String get gstDocSchemesTitle => 'Regular vs Composition Taxpayer Rules';

  @override
  String get gstDocSchemesSubtitle =>
      'Compare Tax Invoice vs Bill of Supply, Input Tax Credit, and tax collection rules.';

  @override
  String get gstDocInvoiceChecklistTitle =>
      'Consumer Bill & Tax Verification Checklist';

  @override
  String get gstDocInvoiceChecklistSubtitle =>
      'Spot CGST + SGST vs IGST, invoice numbering, and composition billing errors.';

  @override
  String get gstDocChecklistSec1Heading =>
      'What every valid Regular GST Tax Invoice must show';

  @override
  String get gstDocChecklistSec1Body =>
      '• Heading clearly states \'Tax Invoice\'.\n• Seller\'s 15-digit GSTIN, legal/trade name, and unique sequential invoice number.\n• Itemized taxable value and split CGST + SGST (intra-state) or IGST (inter-state).\n• HSN (goods) or SAC (services) code where applicable.';

  @override
  String get gstDocChecklistSec2Heading => 'Composition dealer red flags';

  @override
  String get gstDocChecklistSec2Body =>
      '• Composition taxpayers MUST issue a \'Bill of Supply\', NOT a \'Tax Invoice\'.\n• They must print: \'Composition taxable person, not eligible to collect tax on supplies\'.\n• They CANNOT add separate GST percentages on top of your bill.';

  @override
  String get gstOptionalPortalNote =>
      'Optional external check: Only needed when you want live GSTN fields (Legal Name, Trade Name, Registration Date, Active/Cancelled status, Street Address, e-KYC, Core Activity) via the official CAPTCHA-protected GST portal.';

  @override
  String get gstScanBillHeadline => 'Scan a bill to auto-fill GSTIN';

  @override
  String get gstScanBillPrimaryHint =>
      'Detect a 15-character GSTIN from a receipt or PDF and run the GST check automatically.';

  @override
  String get gstTradeNameInputLabel => 'Trade / Merchant Name (optional)';

  @override
  String get gstTradeNameInputHint =>
      'Auto-filled from scanned bill or enter manually';

  @override
  String gstScannedBillSummary(String merchant, String gstin) {
    return 'Scanned bill: $merchant · GSTIN $gstin';
  }

  @override
  String gstScannedBillNoGstin(String merchant) {
    return 'Bill scanned ($merchant), but no valid 15-character GSTIN was detected. Enter it below to check.';
  }

  @override
  String get gstFieldInvoiceNumber => 'Invoice / Bill Number';

  @override
  String gstFromScannedBillTag(String value) {
    return '$value (from scanned bill)';
  }

  @override
  String gstUserEnteredTag(String value) {
    return '$value (entered by you)';
  }

  @override
  String get overviewLoadError => 'Could not load your financial data.';

  @override
  String lendingLogRepaymentTitle(String name) {
    return 'Log Repayment • $name';
  }

  @override
  String lendingRemainingBalanceLabel(String amount) {
    return 'Remaining balance: $amount';
  }

  @override
  String get billAttachedTitle => 'Attached Bill';

  @override
  String get billClosePreviewTooltip => 'Close preview';

  @override
  String billPdfSavedSize(String size) {
    return 'PDF bill saved safely ($size KB).';
  }

  @override
  String get billPdfAttached => 'PDF bill attached to this transaction.';

  @override
  String get billImageUnavailable => 'Bill image preview unavailable.';

  @override
  String get billEnterMerchantOrTitle => 'Please enter a merchant or title.';

  @override
  String get billEnterValidTotal => 'Enter a valid total amount (₹).';

  @override
  String billSaveFailed(String error) {
    return 'Could not save bill: $error';
  }

  @override
  String get exportAnalysisReport => 'Analysis Report';

  @override
  String get exportCompleteExport => 'Complete Export';

  @override
  String get exportDateRange => 'Date Range';

  @override
  String get exportChangeLabel => 'Change';

  @override
  String exportFailedError(String error) {
    return 'Export failed: $error';
  }

  @override
  String get splitAddLine => 'Add Line';

  @override
  String get splitSaveSplits => 'Save Splits';

  @override
  String get casPasswordTitle => 'CAS PDF Password (Optional)';

  @override
  String get casPasswordLabel => 'Enter PDF password if encrypted';

  @override
  String get casSkipLabel => 'Skip';

  @override
  String get refundModeStandardLabel => 'Standard';

  @override
  String get refundModeRbiLabel => 'RBI Protection';

  @override
  String get refundModeSettingsTitle => 'Refund Tracking Mode';

  @override
  String get refundModeSettingsSubtitle =>
      'Switch between Standard tracking and RBI Protection (T+1/T+5 deadlines & ₹100/day estimates)';

  @override
  String get refundModeStandardSubtitle => 'Standard refund tracking workflow';

  @override
  String get refundModeRbiSubtitle =>
      'Auto-deadlines & delay compensation (RBI/DPSS/2026-27/484)';

  @override
  String get rbiTxTypeLabel => 'Transaction Type (RBI Deadline)';

  @override
  String get rbiTxTypeNone => 'Not specified (skip RBI deadline)';

  @override
  String get rbiTxTypeUpiP2p => 'UPI P2P Transfer (T+1)';

  @override
  String get rbiTxTypeImps => 'IMPS Transfer (T+1)';

  @override
  String get rbiTxTypeCardToCard => 'Card-to-Card Transfer (T+1)';

  @override
  String get rbiTxTypeUpiMerchant => 'UPI Merchant Payment (T+5)';

  @override
  String get rbiTxTypeAtmCash => 'ATM Cash Withdrawal (T+5)';

  @override
  String get rbiTxTypeCardPosEcom => 'Card PoS / E-commerce (T+5)';

  @override
  String get rbiGroupT1 => 'T + 1 calendar day deadline';

  @override
  String get rbiGroupT5 => 'T + 5 calendar days deadline';

  @override
  String get rbiDueDateLabel => 'RBI Due Date';

  @override
  String rbiDeadlineDaysLabel(int days) {
    return 'T+$days Deadline';
  }

  @override
  String get rbiStatusWithinDeadline => 'Within Deadline';

  @override
  String get rbiStatusOverdue => 'Delayed / Overdue';

  @override
  String get rbiStatusRefundedOnTime => 'Refunded • On Time';

  @override
  String rbiStatusRefundedLate(int days) {
    return 'Refunded • ${days}d Late';
  }

  @override
  String get rbiDueToday => 'Due today';

  @override
  String get rbiDueTomorrow => 'Due tomorrow';

  @override
  String rbiDaysLeft(int days) {
    return '$days days left';
  }

  @override
  String rbiDaysOverdueCount(int days) {
    return '${days}d overdue';
  }

  @override
  String get rbiEstCompensationLabel => 'Est. RBI Compensation';

  @override
  String rbiEstCompensationValue(String amount, int days) {
    return '$amount (${days}d × ₹100)';
  }

  @override
  String rbiDisclaimerNote(int days) {
    return 'Estimated under RBI Directions 2026 (₹100/day after T+$days). Actual credit depends on bank eligibility & domestic transaction rules.';
  }

  @override
  String get rbiSummaryTitle => 'RBI Protection Overview';

  @override
  String get rbiSummarySubtitle =>
      'RBI/DPSS/2026-27/484 • Effective Dec 24, 2026';

  @override
  String get rbiSummaryTotalComp => 'Est. Compensation';

  @override
  String get rbiSummaryOverdue => 'Overdue Cases';

  @override
  String get rbiSummaryWithinDeadline => 'Within Deadline';

  @override
  String get rbiSummaryLateSettled => 'Settled Late';

  @override
  String get rbiUntaggedHint =>
      'Edit an entry to select its transaction type for T+1 / T+5 deadline tracking.';

  @override
  String rbiUntaggedCount(int count) {
    return '$count without transaction type';
  }

  @override
  String get userManualTitle => 'User Manual';

  @override
  String get userManualSubtitle =>
      'Complete step-by-step guide to every MyMoney feature';

  @override
  String get userManualSearchHint =>
      'Search topics, rules, formulas, or tips...';

  @override
  String get userManualClearSearch => 'Clear search';

  @override
  String get userManualExpandAll => 'Expand all';

  @override
  String get userManualCollapseAll => 'Collapse all';

  @override
  String get userManualNoMatches => 'No manual sections match your search.';

  @override
  String get userManualClearFilters => 'Clear search & filters';

  @override
  String get userManualFooter =>
      'MyMoney User Manual • Local-first personal finance guide';

  @override
  String get exportReportTypeLabel => 'Report Type';

  @override
  String get exportReportRegularTitle => 'Regular Report';

  @override
  String get exportReportRegularSubtitle =>
      'Standard MyMoney export with selectable sections';

  @override
  String get exportReportCaTitle => 'CA Report';

  @override
  String get exportReportCaSubtitle =>
      'Chartered Accountant-grade pack with schedules, transfer reconciliation & audit checklist';

  @override
  String get exportFormatLabel => 'Export Format';

  @override
  String get exportFormatTxt => 'Text (.txt)';

  @override
  String get exportSaveDestinationNote =>
      'You will choose where to save this file using your system save dialog.';

  @override
  String get exportCaDisclaimerShort =>
      'Note: Organizes ledger data for CA review; does not replace statutory audit, tax filing, or CA/SEBI certification.';

  @override
  String get exportCaSchedulesTitle => 'Included CA Schedules';

  @override
  String get exportCaSchedulesList =>
      'Executive & Accounting Summary • Cash/Card/UPI Balances • Categorized Ledger • Internal Transfer Reconciliation • GSTIN & Bill Scans • Refunds & RBI Status • Lending, Safekeeping & Autopay • Audit Checklist';

  @override
  String get themeLiquidGlassTitle => 'Liquid Glass / Translucent';

  @override
  String get themeLiquidGlassSubtitle =>
      'Subtle frosted blur, crisp hairline edges, and high-contrast translucent surfaces (with smooth fallback)';

  @override
  String get authSignInWithPasskey => 'Sign in with Passkey';

  @override
  String get updateAvailableTitle => 'Update Available';

  @override
  String updateAvailableMessage(String latestVersion, String currentVersion) {
    return 'A new version of MyMoney ($latestVersion) is available. You are currently on $currentVersion. Would you like to update now?';
  }

  @override
  String updateBannerSubtitle(String latestVersion) {
    return 'Version $latestVersion is ready on GitHub Releases.';
  }

  @override
  String get updateNow => 'Update Now';

  @override
  String get updateLater => 'Later';

  @override
  String get updateDontShowAgain => 'Don\'t Show Again';

  @override
  String get termsQuickJumpLabel => 'Jump to section';

  @override
  String get termsAcceptanceFooter =>
      'By continuing to use MyMoney, you confirm that you have read, understood, and agreed to these Terms & Conditions and acknowledge that MyMoney is a personal tracking tool—not a regulated financial institution or professional advisor.';

  @override
  String get termsSection8Title => '8. Acceptable Use & Prohibited Misuse';

  @override
  String get termsSection8Body =>
      'You agree to use MyMoney only for lawful personal or authorized household record-keeping. You must not: (a) reverse engineer, tamper with, or exploit the app or its backend services; (b) upload malicious files, unlawful content, or another person\'s private financial records without authorization; (c) attempt to bypass authentication, rate limits, or account isolation; or (d) use automated scraping or abuse third-party APIs linked from the app.';

  @override
  String get termsSection9Title => '9. Intellectual Property & License';

  @override
  String get termsSection9Body =>
      'The MyMoney brand name, logo mark, interface design, source code, illustrations, and documentation are protected by applicable intellectual property laws and remain the property of MyMoney\'s creator/contributors (or their respective open-source licensors). Subject to these terms, you are granted a limited, non-exclusive, revocable, non-transferable license to use the app for personal, non-commercial use. You retain ownership of the personal financial records you enter.';

  @override
  String get termsSection10Title => '10. Disclaimers & Limitation of Liability';

  @override
  String get termsSection10Body =>
      'MyMoney is provided \"AS IS\" and \"AS AVAILABLE\", without warranties of any kind, express or implied, including merchantability, fitness for a particular purpose, accuracy, or uninterrupted availability. To the fullest extent permitted by applicable law, MyMoney, its creator, developers, and contributors shall NOT be liable for any direct, indirect, incidental, special, punitive, or consequential damages—including financial loss, missed profits, data loss or corruption, tax penalties, delayed refunds, or disputes—arising from use of or inability to use the app, reliance on calculations/AI/market data, or third-party service failures.';

  @override
  String get termsSection11Title =>
      '11. Indemnification, Suspension & Termination';

  @override
  String get termsSection11Body =>
      'To the fullest extent permitted by applicable law, you agree to indemnify, defend, and hold harmless MyMoney, its creator, developers, and contributors from any claims, losses, liabilities, damages, and reasonable legal expenses arising out of your misuse of the app, unlawful conduct, violation of these terms, or infringement of third-party rights. We reserve the right to suspend or discontinue cloud-connected features or access to any account engaging in abuse or unlawful activity. You may stop using MyMoney and delete your local/cloud data at any time.';

  @override
  String get termsSection12Title =>
      '12. Governing Law, Jurisdiction (India) & Updates';

  @override
  String get termsSection12Body =>
      'These Terms & Conditions are governed by and construed in accordance with the laws of India, without regard to conflict-of-law principles. Any dispute arising out of or relating to these terms or MyMoney shall be subject to the exclusive jurisdiction of the competent courts in India. We may update these terms as MyMoney evolves; the current version and effective date will be shown here. Continued use after an update signifies your acknowledgment and acceptance of the revised terms.';

  @override
  String get fontScaleTitle => 'Font Size';

  @override
  String get fontScaleSubtitle =>
      'Scale text size comfortably across the entire app.';

  @override
  String get fontScaleCompact => 'Small';

  @override
  String get fontScaleNormal => 'Default';

  @override
  String get fontScaleLarge => 'Large';

  @override
  String get fontScaleExtraLarge => 'Extra Large';

  @override
  String get fontScalePreviewText =>
      'Sample balance: ₹48,250 · Cash + Card + UPI';

  @override
  String get launcherViewToggleTitle => 'Launcher View';

  @override
  String get launcherViewToggleSubtitle =>
      'Default home view with clean category tiles and quick search (turn off for Normal View).';

  @override
  String get launcherViewTitle => 'Launcher View';

  @override
  String get launcherViewSubtitle =>
      'Jump directly to any MyMoney feature, tool, or setting.';

  @override
  String get launcherSwitchToNormalView => 'Normal View';

  @override
  String get launcherSearchHint => 'Search features, tools, reports, settings…';

  @override
  String get launcherNoResults =>
      'No matching features found. Try another keyword.';

  @override
  String get launcherCategoryAll => 'All';

  @override
  String get launcherCategoryCore => 'Core & Ledger';

  @override
  String get launcherCategoryPlanning => 'Planning & Analysis';

  @override
  String get launcherCategoryInvestments => 'Investments & Market';

  @override
  String get launcherCategoryImportExport => 'Import';

  @override
  String get launcherCategoryUtilities => 'Utilities & Sync';

  @override
  String get launcherCategorySettings => 'Settings & Help';

  @override
  String get launcherItemOverviewSub => 'Dashboard summary & balances';

  @override
  String get launcherItemTransactionsSub => 'Full ledger & filters';

  @override
  String get launcherItemAnalysisSub => 'Charts & spending breakdown';

  @override
  String get launcherItemInvestmentsSub => 'Holdings, buys & sells';

  @override
  String get launcherItemNewsSub => 'Curated market updates';

  @override
  String get launcherItemThemeSub => 'Dark mode, font size & glass';

  @override
  String get launcherItemMoreSub => 'Full menu, manual & profile';

  @override
  String get launcherItemTermsSub => 'Legal clauses & disclaimers';

  @override
  String get widgetQuickExpenseLabel => 'Quick Expense';

  @override
  String get widgetQuickIncomeLabel => 'Quick Income';

  @override
  String get widgetQuickTransferLabel => 'Quick Transfer';

  @override
  String get widgetQuickCalculatorLabel => 'Calculator';

  @override
  String get widgetBudgetStatusLabel => 'Budget Status';

  @override
  String get studentOffersGroupTravel => 'Travel & Railways';

  @override
  String get studentOffersGroupTech => 'Tech & Developer';

  @override
  String get studentOffersGroupProductivity => 'Productivity & Learning';

  @override
  String get studentOffersGroupLifestyle => 'Lifestyle & Shopping';

  @override
  String get studentOffersGroupFoodEntertainment => 'Food & Entertainment';

  @override
  String get studentOffersVerifyAll => 'All Verification';

  @override
  String get studentOffersVerifyIdCard => 'College ID Card';

  @override
  String get studentOffersVerifyEmail => 'Student / .edu Email';

  @override
  String get studentOffersVerifyBoth => 'ID Card + Email';

  @override
  String get studentOffersVerifyBadgeBoth => 'Both (ID + Email)';

  @override
  String get studentOffersVerifyReminder =>
      'Always verify current terms, eligibility, age/route limits, and official portal rules before booking or purchasing.';

  @override
  String get statementProgressTitle => 'Analyzing Statement';

  @override
  String get statementProgressStageReading => 'Reading statement file...';

  @override
  String get statementProgressStageCheckingText =>
      'Checking selectable PDF text...';

  @override
  String statementProgressStageRunningOcr(int current, int total) {
    return 'Running OCR on page $current of $total...';
  }

  @override
  String get statementProgressStageRunningOcrGeneric =>
      'Running OCR on scanned pages...';

  @override
  String get statementProgressStageParsing => 'Parsing transactions...';

  @override
  String get statementProgressStagePreview => 'Building preview & CA report...';

  @override
  String statementProgressPagesRemaining(
    int current,
    int total,
    int remaining,
  ) {
    return 'Page $current of $total processed • $remaining remaining';
  }

  @override
  String statementProgressLinesFound(int count) {
    return '$count lines read';
  }

  @override
  String statementProgressTxFound(int count) {
    return '$count transactions detected';
  }

  @override
  String get statementProgressTip1 =>
      'Everything runs locally on your device — your statement never leaves your computer or phone.';

  @override
  String get statementProgressTip2 =>
      'Scanned PDFs take a little longer because each page is read carefully for accurate amounts.';

  @override
  String get statementProgressTip3 =>
      'You can review duplicates and edit categories before anything affects your balances.';

  @override
  String get statementProgressCancelling => 'Cancelling safely...';

  @override
  String get statementImportCancelled => 'Statement import cancelled.';

  @override
  String get statementProgressStatusWarming =>
      'Warming up the local scanner...';

  @override
  String get statementProgressStatusScanning =>
      'Sweeping pages for dates, narrations & amounts...';

  @override
  String get statementProgressStatusStitching =>
      'Stitching multi-line rows across page breaks...';

  @override
  String get statementProgressStatusFinishing =>
      'Double-checking totals and sorting categories...';
}
