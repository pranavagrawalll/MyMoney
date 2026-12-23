import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_mr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi'),
    Locale('mr'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'MyMoney'**
  String get appTitle;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navTransactions.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get navTransactions;

  /// No description provided for @navAnalysis.
  ///
  /// In en, this message translates to:
  /// **'Analysis'**
  String get navAnalysis;

  /// No description provided for @navInvestment.
  ///
  /// In en, this message translates to:
  /// **'Investment'**
  String get navInvestment;

  /// No description provided for @navSuggestions.
  ///
  /// In en, this message translates to:
  /// **'Suggestions'**
  String get navSuggestions;

  /// No description provided for @navMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get navMore;

  /// No description provided for @navNews.
  ///
  /// In en, this message translates to:
  /// **'News'**
  String get navNews;

  /// No description provided for @totalBalanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Total Balance'**
  String get totalBalanceLabel;

  /// No description provided for @balanceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Cash + Card + UPI only'**
  String get balanceSubtitle;

  /// No description provided for @lendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Lending & Borrowing'**
  String get lendingTitle;

  /// No description provided for @tabLentBorrowed.
  ///
  /// In en, this message translates to:
  /// **'Lent / Borrowed'**
  String get tabLentBorrowed;

  /// No description provided for @tabLoanCalculator.
  ///
  /// In en, this message translates to:
  /// **'Loan Calculator'**
  String get tabLoanCalculator;

  /// No description provided for @tabPortfolio.
  ///
  /// In en, this message translates to:
  /// **'Portfolio'**
  String get tabPortfolio;

  /// No description provided for @tabMarketWatch.
  ///
  /// In en, this message translates to:
  /// **'Market Watch'**
  String get tabMarketWatch;

  /// No description provided for @tabAnalyticalGraphs.
  ///
  /// In en, this message translates to:
  /// **'Graphs'**
  String get tabAnalyticalGraphs;

  /// No description provided for @importCasPdf.
  ///
  /// In en, this message translates to:
  /// **'Import CAS PDF (CAMS / KFintech)'**
  String get importCasPdf;

  /// No description provided for @exportDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Export Data & Reports'**
  String get exportDataTitle;

  /// No description provided for @smartRulesTitle.
  ///
  /// In en, this message translates to:
  /// **'Smart Rules & AI Engine'**
  String get smartRulesTitle;

  /// No description provided for @householdTitle.
  ///
  /// In en, this message translates to:
  /// **'Household & Group Splitting'**
  String get householdTitle;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTitle;

  /// No description provided for @permissionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get permissionsTitle;

  /// No description provided for @allow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get allow;

  /// No description provided for @dontAskAgain.
  ///
  /// In en, this message translates to:
  /// **'Don\'t ask again'**
  String get dontAskAgain;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @settle.
  ///
  /// In en, this message translates to:
  /// **'Settle'**
  String get settle;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get signOut;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// No description provided for @noAdsLoanNotice.
  ///
  /// In en, this message translates to:
  /// **'Local-only tracker. Zero loan ads or BNPL promotions.'**
  String get noAdsLoanNotice;

  /// No description provided for @addTransaction.
  ///
  /// In en, this message translates to:
  /// **'Add Transaction'**
  String get addTransaction;

  /// No description provided for @addIncome.
  ///
  /// In en, this message translates to:
  /// **'Add Income'**
  String get addIncome;

  /// No description provided for @addExpense.
  ///
  /// In en, this message translates to:
  /// **'Add Expense'**
  String get addExpense;

  /// No description provided for @transfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get transfer;

  /// No description provided for @helpAndFeedback.
  ///
  /// In en, this message translates to:
  /// **'Help & Feedback'**
  String get helpAndFeedback;

  /// No description provided for @helpAndFeedbackSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Send feedback, feature requests, or raise a support ticket'**
  String get helpAndFeedbackSubtitle;

  /// No description provided for @chooseLanguage.
  ///
  /// In en, this message translates to:
  /// **'Choose Language'**
  String get chooseLanguage;

  /// No description provided for @languageAppliesImmediately.
  ///
  /// In en, this message translates to:
  /// **'Changes apply immediately across the app.'**
  String get languageAppliesImmediately;

  /// No description provided for @moreSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Organized shortcuts to every MyMoney tool, offer, and setting.'**
  String get moreSubtitle;

  /// No description provided for @moreFooter.
  ///
  /// In en, this message translates to:
  /// **'MyMoney • Educational Purpose Only'**
  String get moreFooter;

  /// No description provided for @sectionAccountQuickSettings.
  ///
  /// In en, this message translates to:
  /// **'Account & Quick Settings'**
  String get sectionAccountQuickSettings;

  /// No description provided for @sectionAiPlanning.
  ///
  /// In en, this message translates to:
  /// **'AI & Planning'**
  String get sectionAiPlanning;

  /// No description provided for @sectionOffersPerks.
  ///
  /// In en, this message translates to:
  /// **'Offers & Perks'**
  String get sectionOffersPerks;

  /// No description provided for @sectionToolsTrackers.
  ///
  /// In en, this message translates to:
  /// **'Tools & Trackers'**
  String get sectionToolsTrackers;

  /// No description provided for @sectionAccountData.
  ///
  /// In en, this message translates to:
  /// **'Account & Data'**
  String get sectionAccountData;

  /// No description provided for @languageListSubtitle.
  ///
  /// In en, this message translates to:
  /// **'English, हिन्दी (Hindi), मराठी (Marathi)'**
  String get languageListSubtitle;

  /// No description provided for @accountSecurityTitle.
  ///
  /// In en, this message translates to:
  /// **'Account & Security'**
  String get accountSecurityTitle;

  /// No description provided for @accountSecuritySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Profile, Passkey / Biometric lock & account switching'**
  String get accountSecuritySubtitle;

  /// No description provided for @accountSecuritySubtitleUser.
  ///
  /// In en, this message translates to:
  /// **'Passkey / Biometric lock & 2FA'**
  String get accountSecuritySubtitleUser;

  /// No description provided for @aiAssistantTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Finance Assistant'**
  String get aiAssistantTitle;

  /// No description provided for @aiAssistantSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Real-time streaming answers grounded in your records'**
  String get aiAssistantSubtitle;

  /// No description provided for @suggestionsGrowTitle.
  ///
  /// In en, this message translates to:
  /// **'Suggestions / Grow Money'**
  String get suggestionsGrowTitle;

  /// No description provided for @suggestionsGrowSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Personalized saving ideas, allocation planner & asset guides'**
  String get suggestionsGrowSubtitle;

  /// No description provided for @financeNewsTitle.
  ///
  /// In en, this message translates to:
  /// **'Finance News'**
  String get financeNewsTitle;

  /// No description provided for @financeNewsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Indian markets, policy updates, and fraud alerts'**
  String get financeNewsSubtitle;

  /// No description provided for @cardOffersTitle.
  ///
  /// In en, this message translates to:
  /// **'Card Offers & Points'**
  String get cardOffersTitle;

  /// No description provided for @cardOffersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Discounts, lounge access & reward redemption optimizer'**
  String get cardOffersSubtitle;

  /// No description provided for @studentOffersTitle.
  ///
  /// In en, this message translates to:
  /// **'Student Offers'**
  String get studentOffersTitle;

  /// No description provided for @studentOffersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'79+ curated discounts for software, AI tools & cloud'**
  String get studentOffersSubtitle;

  /// No description provided for @budgetPlannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Budget Planner'**
  String get budgetPlannerTitle;

  /// No description provided for @budgetPlannerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Spending limits & emergency-excluded tracking'**
  String get budgetPlannerSubtitle;

  /// No description provided for @lendingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'IOUs, custom reminders & loan calculator'**
  String get lendingSubtitle;

  /// No description provided for @householdSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Shared family budgets & unlimited free bill splitting'**
  String get householdSubtitle;

  /// No description provided for @smartRulesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'UPI cleanup, smart matching rules & batch sorting'**
  String get smartRulesSubtitle;

  /// No description provided for @smartCalculatorTitle.
  ///
  /// In en, this message translates to:
  /// **'Smart Calculator & FX'**
  String get smartCalculatorTitle;

  /// No description provided for @smartCalculatorSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Basic/Scientific, live currency rates, EMI, Loan, SIP, GST & split'**
  String get smartCalculatorSubtitle;

  /// No description provided for @billScanTitle.
  ///
  /// In en, this message translates to:
  /// **'Bill Scan'**
  String get billScanTitle;

  /// No description provided for @billScanSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Scan receipts to auto-fill expenses & earn coins'**
  String get billScanSubtitle;

  /// No description provided for @coinsWalletTitle.
  ///
  /// In en, this message translates to:
  /// **'Coins Wallet'**
  String get coinsWalletTitle;

  /// No description provided for @coinsWalletSubtitle.
  ///
  /// In en, this message translates to:
  /// **'View earned rewards, scan streaks & reward history'**
  String get coinsWalletSubtitle;

  /// No description provided for @refundsTitle.
  ///
  /// In en, this message translates to:
  /// **'Duplicate Charges & Refunds'**
  String get refundsTitle;

  /// No description provided for @refundsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Track duplicate debits, days held & opportunity interest'**
  String get refundsSubtitle;

  /// No description provided for @autopayTitle.
  ///
  /// In en, this message translates to:
  /// **'Autopay Reminders'**
  String get autopayTitle;

  /// No description provided for @autopaySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage recurring debits & minimum balance alerts'**
  String get autopaySubtitle;

  /// No description provided for @liveMarketsTitle.
  ///
  /// In en, this message translates to:
  /// **'Live Markets'**
  String get liveMarketsTitle;

  /// No description provided for @liveMarketsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Gold, Silver, Copper benchmark, Scrap & stock charts'**
  String get liveMarketsSubtitle;

  /// No description provided for @emergencyPaymentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency Payments'**
  String get emergencyPaymentsTitle;

  /// No description provided for @emergencyPaymentsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Urgent expenses with mandatory reasons'**
  String get emergencyPaymentsSubtitle;

  /// No description provided for @calendarViewTitle.
  ///
  /// In en, this message translates to:
  /// **'Calendar View'**
  String get calendarViewTitle;

  /// No description provided for @calendarViewSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Inspect daily net movement and cashflows'**
  String get calendarViewSubtitle;

  /// No description provided for @cardsAccountsTitle.
  ///
  /// In en, this message translates to:
  /// **'Cards & Accounts'**
  String get cardsAccountsTitle;

  /// No description provided for @cardsAccountsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Named Cash, Cards, and Bank/UPI accounts'**
  String get cardsAccountsSubtitle;

  /// No description provided for @importExportTitle.
  ///
  /// In en, this message translates to:
  /// **'Import & Export'**
  String get importExportTitle;

  /// No description provided for @importExportSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Smart-sort CSV, Excel (.xlsx) or PDF statements'**
  String get importExportSubtitle;

  /// No description provided for @exportDataSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Custom PDF charts, Excel (.xlsx), CSV & backup file'**
  String get exportDataSubtitle;

  /// No description provided for @permissionsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Review Notifications, Camera, Location & device access'**
  String get permissionsSubtitle;

  /// No description provided for @smsAutoDetectTitle.
  ///
  /// In en, this message translates to:
  /// **'SMS & App Auto-Detect'**
  String get smsAutoDetectTitle;

  /// No description provided for @smsAutoDetectSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Configure Android SMS/notification listeners'**
  String get smsAutoDetectSubtitle;

  /// No description provided for @widgetsQuickAccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Widgets & Quick Access'**
  String get widgetsQuickAccessTitle;

  /// No description provided for @widgetsQuickAccessSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Home screen widgets, themes, backgrounds & shortcuts'**
  String get widgetsQuickAccessSubtitle;

  /// No description provided for @trashRecoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Trash & Recovery'**
  String get trashRecoveryTitle;

  /// No description provided for @trashRecoverySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Restore or permanently erase deleted records'**
  String get trashRecoverySubtitle;

  /// No description provided for @appearanceThemesTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance & Themes'**
  String get appearanceThemesTitle;

  /// No description provided for @appearanceThemesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Light, Dark, System modes and custom palettes'**
  String get appearanceThemesSubtitle;

  /// No description provided for @legalRiskTitle.
  ///
  /// In en, this message translates to:
  /// **'Legal & Risk Disclosure'**
  String get legalRiskTitle;

  /// No description provided for @legalRiskSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Beta notice, financial risk info & terms'**
  String get legalRiskSubtitle;

  /// No description provided for @exitAppTitle.
  ///
  /// In en, this message translates to:
  /// **'Exit MyMoney'**
  String get exitAppTitle;

  /// No description provided for @exitAppSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Close the app safely (data stays local)'**
  String get exitAppSubtitle;

  /// No description provided for @appLockTitle.
  ///
  /// In en, this message translates to:
  /// **'MyMoney is locked'**
  String get appLockTitle;

  /// No description provided for @appLockSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Verify with Face ID, Touch ID, Fingerprint, or Passkey to continue.'**
  String get appLockSubtitle;

  /// No description provided for @appLockVerifying.
  ///
  /// In en, this message translates to:
  /// **'Verifying…'**
  String get appLockVerifying;

  /// No description provided for @appLockUnlockWithPin.
  ///
  /// In en, this message translates to:
  /// **'Unlock with PIN'**
  String get appLockUnlockWithPin;

  /// No description provided for @appLockUnlockBiometrics.
  ///
  /// In en, this message translates to:
  /// **'Unlock with Biometrics / Passkey'**
  String get appLockUnlockBiometrics;

  /// No description provided for @appLockUsePin.
  ///
  /// In en, this message translates to:
  /// **'Use Fallback PIN'**
  String get appLockUsePin;

  /// No description provided for @appLockSignInPassword.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Password'**
  String get appLockSignInPassword;

  /// No description provided for @cashLabel.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get cashLabel;

  /// No description provided for @cardLabel.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get cardLabel;

  /// No description provided for @upiLabel.
  ///
  /// In en, this message translates to:
  /// **'UPI'**
  String get upiLabel;

  /// No description provided for @incomeLabel.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get incomeLabel;

  /// No description provided for @expenseLabel.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get expenseLabel;

  /// No description provided for @monthlyIncome.
  ///
  /// In en, this message translates to:
  /// **'Monthly Income'**
  String get monthlyIncome;

  /// No description provided for @monthlyExpense.
  ///
  /// In en, this message translates to:
  /// **'Monthly Expense'**
  String get monthlyExpense;

  /// No description provided for @netSavings.
  ///
  /// In en, this message translates to:
  /// **'Net Savings'**
  String get netSavings;

  /// No description provided for @recentTransactions.
  ///
  /// In en, this message translates to:
  /// **'Recent Transactions'**
  String get recentTransactions;

  /// No description provided for @seeAll.
  ///
  /// In en, this message translates to:
  /// **'See All'**
  String get seeAll;

  /// No description provided for @noTransactionsYet.
  ///
  /// In en, this message translates to:
  /// **'No transactions yet'**
  String get noTransactionsYet;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search transactions, categories…'**
  String get searchHint;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get filterIncome;

  /// No description provided for @filterExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get filterExpense;

  /// No description provided for @filterTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get filterTransfer;

  /// No description provided for @spendingBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Spending Breakdown'**
  String get spendingBreakdown;

  /// No description provided for @incomeVsExpense.
  ///
  /// In en, this message translates to:
  /// **'Income vs Expense'**
  String get incomeVsExpense;

  /// No description provided for @monthlyTrend.
  ///
  /// In en, this message translates to:
  /// **'Monthly Trend'**
  String get monthlyTrend;

  /// No description provided for @totalLent.
  ///
  /// In en, this message translates to:
  /// **'Total Lent'**
  String get totalLent;

  /// No description provided for @totalBorrowed.
  ///
  /// In en, this message translates to:
  /// **'Total Borrowed'**
  String get totalBorrowed;

  /// No description provided for @indicatorsLabel.
  ///
  /// In en, this message translates to:
  /// **'Indicators'**
  String get indicatorsLabel;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @goodDayGreeting.
  ///
  /// In en, this message translates to:
  /// **'Good day! 👋'**
  String get goodDayGreeting;

  /// No description provided for @financialOverviewSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Here is your financial overview.'**
  String get financialOverviewSubtitle;

  /// No description provided for @totalBalanceUpper.
  ///
  /// In en, this message translates to:
  /// **'TOTAL BALANCE'**
  String get totalBalanceUpper;

  /// No description provided for @quickAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick add'**
  String get quickAddTitle;

  /// No description provided for @manageQuickAdd.
  ///
  /// In en, this message translates to:
  /// **'Manage Quick add'**
  String get manageQuickAdd;

  /// No description provided for @monthlyExpensesTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly Expenses'**
  String get monthlyExpensesTitle;

  /// No description provided for @monthlySavingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly Savings'**
  String get monthlySavingsTitle;

  /// No description provided for @monthlySavingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Current month net cashflow'**
  String get monthlySavingsSubtitle;

  /// No description provided for @overallSavingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Overall Savings'**
  String get overallSavingsTitle;

  /// No description provided for @overallSavingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Cumulative across history'**
  String get overallSavingsSubtitle;

  /// No description provided for @investedAmountSeparateTitle.
  ///
  /// In en, this message translates to:
  /// **'Invested Amount (Separate from Savings)'**
  String get investedAmountSeparateTitle;

  /// No description provided for @investedAmountSeparateSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Net principal across active holdings'**
  String get investedAmountSeparateSubtitle;

  /// No description provided for @monthlyIncomeVsExpensesTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly Income vs Expenses'**
  String get monthlyIncomeVsExpensesTitle;

  /// No description provided for @monthlyExpensesInclBuy.
  ///
  /// In en, this message translates to:
  /// **'Monthly Expenses (incl. Buy)'**
  String get monthlyExpensesInclBuy;

  /// No description provided for @scanBillLabel.
  ///
  /// In en, this message translates to:
  /// **'Scan Bill'**
  String get scanBillLabel;

  /// No description provided for @searchTransactionsLongHint.
  ///
  /// In en, this message translates to:
  /// **'Search transactions by title, category, card, or amount...'**
  String get searchTransactionsLongHint;

  /// No description provided for @noTransactionsFilterEmpty.
  ///
  /// In en, this message translates to:
  /// **'No transactions match the active filter.'**
  String get noTransactionsFilterEmpty;

  /// No description provided for @listViewLabel.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get listViewLabel;

  /// No description provided for @calendarViewLabel.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get calendarViewLabel;

  /// No description provided for @analyticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Analytics'**
  String get analyticsTitle;

  /// No description provided for @budgetsTitle.
  ///
  /// In en, this message translates to:
  /// **'Budgets'**
  String get budgetsTitle;

  /// No description provided for @emergencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency'**
  String get emergencyTitle;

  /// No description provided for @refundsShortTitle.
  ///
  /// In en, this message translates to:
  /// **'Refunds'**
  String get refundsShortTitle;

  /// No description provided for @autopayShortTitle.
  ///
  /// In en, this message translates to:
  /// **'Autopay'**
  String get autopayShortTitle;

  /// No description provided for @transferBetweenAccountsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Transfer between accounts'**
  String get transferBetweenAccountsTooltip;

  /// No description provided for @cashflowPortfolioMix.
  ///
  /// In en, this message translates to:
  /// **'Cashflow & Portfolio Mix'**
  String get cashflowPortfolioMix;

  /// No description provided for @investedLabel.
  ///
  /// In en, this message translates to:
  /// **'Invested'**
  String get investedLabel;

  /// No description provided for @mixLabel.
  ///
  /// In en, this message translates to:
  /// **'Mix'**
  String get mixLabel;

  /// No description provided for @budgetCreateMonthlyLimit.
  ///
  /// In en, this message translates to:
  /// **'Create a monthly limit (excludes emergencies).'**
  String get budgetCreateMonthlyLimit;

  /// No description provided for @myAccountsAndCards.
  ///
  /// In en, this message translates to:
  /// **'My Accounts & Cards'**
  String get myAccountsAndCards;

  /// No description provided for @manageLabel.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get manageLabel;

  /// No description provided for @searchInvestmentsHint.
  ///
  /// In en, this message translates to:
  /// **'Search investments (Gold, Silver, Stocks, Mutual Funds)...'**
  String get searchInvestmentsHint;

  /// No description provided for @totalInvestedUpper.
  ///
  /// In en, this message translates to:
  /// **'TOTAL INVESTED'**
  String get totalInvestedUpper;

  /// No description provided for @activeHoldingsLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 active holding} other{{count} active holdings}}'**
  String activeHoldingsLabel(int count);

  /// No description provided for @currentMarketValueWaiting.
  ///
  /// In en, this message translates to:
  /// **'Current market value: Waiting for a supported quote'**
  String get currentMarketValueWaiting;

  /// No description provided for @currentMarketValuePriced.
  ///
  /// In en, this message translates to:
  /// **'Current market value (priced holdings): {value}'**
  String currentMarketValuePriced(String value);

  /// No description provided for @buyLabel.
  ///
  /// In en, this message translates to:
  /// **'Buy'**
  String get buyLabel;

  /// No description provided for @sellLabel.
  ///
  /// In en, this message translates to:
  /// **'Sell'**
  String get sellLabel;

  /// No description provided for @myHoldingsTitle.
  ///
  /// In en, this message translates to:
  /// **'My Holdings'**
  String get myHoldingsTitle;

  /// No description provided for @assetsCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{count} assets'**
  String assetsCountLabel(int count);

  /// No description provided for @casHoldingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Mutual Funds / CAS Holdings'**
  String get casHoldingsTitle;

  /// No description provided for @importCasLabel.
  ///
  /// In en, this message translates to:
  /// **'Import CAS'**
  String get importCasLabel;

  /// No description provided for @casSeparateSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Separate from Cash + Card + UPI Total Balance'**
  String get casSeparateSubtitle;

  /// No description provided for @casDescriptionText.
  ///
  /// In en, this message translates to:
  /// **'Import a CAMS / KFintech CAS PDF to extract folios, units, NAV, invested vs current value, and automatic XIRR locally.'**
  String get casDescriptionText;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'hi', 'mr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'hi':
      return AppLocalizationsHi();
    case 'mr':
      return AppLocalizationsMr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
