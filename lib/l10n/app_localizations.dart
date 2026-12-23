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

  /// No description provided for @mainDisabledFeatureMessage.
  ///
  /// In en, this message translates to:
  /// **'{feature} is disabled by an administrator.'**
  String mainDisabledFeatureMessage(String feature);

  /// No description provided for @mainDisabledFeatureUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This feature is temporarily unavailable.'**
  String get mainDisabledFeatureUnavailable;

  /// No description provided for @mainMaintenanceBackSoon.
  ///
  /// In en, this message translates to:
  /// **'We\'ll be back soon'**
  String get mainMaintenanceBackSoon;

  /// No description provided for @mainFeatureDisabledByAdmin.
  ///
  /// In en, this message translates to:
  /// **'{feature} is disabled by an administrator.'**
  String mainFeatureDisabledByAdmin(String feature);

  /// No description provided for @mainFeatureBankImport.
  ///
  /// In en, this message translates to:
  /// **'Bank Statement Import'**
  String get mainFeatureBankImport;

  /// No description provided for @mainGenericFeature.
  ///
  /// In en, this message translates to:
  /// **'This feature'**
  String get mainGenericFeature;

  /// No description provided for @mainEmergencyReasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter the emergency reason.'**
  String get mainEmergencyReasonRequired;

  /// No description provided for @mainAccountMethodNotFound.
  ///
  /// In en, this message translates to:
  /// **'Could not find an active account for {method}.'**
  String mainAccountMethodNotFound(String method);

  /// No description provided for @mainTransferSuccess.
  ///
  /// In en, this message translates to:
  /// **'Transferred {amount} cleanly. Total Balance unchanged.'**
  String mainTransferSuccess(String amount);

  /// No description provided for @mainTransferAccountsRequired.
  ///
  /// In en, this message translates to:
  /// **'Create at least two active accounts to transfer.'**
  String get mainTransferAccountsRequired;

  /// No description provided for @mainSelectedAccountNotFound.
  ///
  /// In en, this message translates to:
  /// **'Could not find the selected account.'**
  String get mainSelectedAccountNotFound;

  /// No description provided for @mainEditEmergencyFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not edit emergency payment: {error}'**
  String mainEditEmergencyFailed(String error);

  /// No description provided for @mainDeleteTransactionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete transaction: {error}'**
  String mainDeleteTransactionFailed(String error);

  /// No description provided for @mainMoveTransactionsFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not move selected transactions: {error}'**
  String mainMoveTransactionsFailed(String error);

  /// No description provided for @mainStatementImporterFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open statement importer: {error}'**
  String mainStatementImporterFailed(String error);

  /// No description provided for @mainBudgetExceededTitle.
  ///
  /// In en, this message translates to:
  /// **'Budget limit exceeded'**
  String get mainBudgetExceededTitle;

  /// No description provided for @mainBudgetWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Budget warning — 80% used'**
  String get mainBudgetWarningTitle;

  /// No description provided for @mainAlertSpent.
  ///
  /// In en, this message translates to:
  /// **'Spent: {amount}'**
  String mainAlertSpent(String amount);

  /// No description provided for @mainAlertLimit.
  ///
  /// In en, this message translates to:
  /// **'Budget limit: {amount}'**
  String mainAlertLimit(String amount);

  /// No description provided for @mainAlertRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining: {amount}'**
  String mainAlertRemaining(String amount);

  /// No description provided for @mainBudgetExceededBody.
  ///
  /// In en, this message translates to:
  /// **'You have crossed this budget. Review your remaining spending.'**
  String get mainBudgetExceededBody;

  /// No description provided for @mainBudgetWarningBody.
  ///
  /// In en, this message translates to:
  /// **'You have used at least 80% of this budget. Keep an eye on your remaining spending.'**
  String get mainBudgetWarningBody;

  /// No description provided for @mainGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get mainGotIt;

  /// No description provided for @mainViewBudget.
  ///
  /// In en, this message translates to:
  /// **'View Budget'**
  String get mainViewBudget;

  /// No description provided for @mainAutopayReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Upcoming Auto-Debit Reminder'**
  String get mainAutopayReminderTitle;

  /// No description provided for @mainAutopayReminderIntro.
  ///
  /// In en, this message translates to:
  /// **'Maintain the minimum required balance ahead of scheduled autopays:'**
  String get mainAutopayReminderIntro;

  /// No description provided for @mainAutopayDueItem.
  ///
  /// In en, this message translates to:
  /// **'{name} ({amount}) is due {when}. Keep the minimum balance in {account}.'**
  String mainAutopayDueItem(
    String name,
    String amount,
    String when,
    String account,
  );

  /// No description provided for @mainAutopayLowBalance.
  ///
  /// In en, this message translates to:
  /// **'Current balance: {balance} — SHORT!'**
  String mainAutopayLowBalance(String balance);

  /// No description provided for @mainViewAutopay.
  ///
  /// In en, this message translates to:
  /// **'View Auto-Debits'**
  String get mainViewAutopay;

  /// No description provided for @mainTransferTitle.
  ///
  /// In en, this message translates to:
  /// **'Transfer: {from} → {to}'**
  String mainTransferTitle(String from, String to);

  /// No description provided for @mainExitTitle.
  ///
  /// In en, this message translates to:
  /// **'Exit MyMoney?'**
  String get mainExitTitle;

  /// No description provided for @mainExitContent.
  ///
  /// In en, this message translates to:
  /// **'Your saved transactions and account data will remain safe. Are you sure you want to close the app?'**
  String get mainExitContent;

  /// No description provided for @mainExitButton.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get mainExitButton;

  /// No description provided for @mainSearchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Search anywhere in MyMoney'**
  String get mainSearchTooltip;

  /// No description provided for @mainQuickAddTitle.
  ///
  /// In en, this message translates to:
  /// **'MyMoney Quick Add'**
  String get mainQuickAddTitle;

  /// No description provided for @mainDisabledInvestmentsName.
  ///
  /// In en, this message translates to:
  /// **'Investments & Portfolio'**
  String get mainDisabledInvestmentsName;

  /// No description provided for @mainDisabledSuggestionsName.
  ///
  /// In en, this message translates to:
  /// **'Smart Suggestions'**
  String get mainDisabledSuggestionsName;

  /// No description provided for @dashboardBalanceIncludedEmpty.
  ///
  /// In en, this message translates to:
  /// **'Money accounts included in Total Balance (Cash, Card, UPI)'**
  String get dashboardBalanceIncludedEmpty;

  /// No description provided for @dashboardBalanceIncludedAccounts.
  ///
  /// In en, this message translates to:
  /// **'Included in Total Balance: {accounts}'**
  String dashboardBalanceIncludedAccounts(String accounts);

  /// No description provided for @dashboardActiveAccounts.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} active account} other{{count} active accounts}}'**
  String dashboardActiveAccounts(int count);

  /// No description provided for @dashboardWeekdayMondayShort.
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get dashboardWeekdayMondayShort;

  /// No description provided for @dashboardWeekdayTuesdayShort.
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get dashboardWeekdayTuesdayShort;

  /// No description provided for @dashboardWeekdayWednesdayShort.
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get dashboardWeekdayWednesdayShort;

  /// No description provided for @dashboardWeekdayThursdayShort.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get dashboardWeekdayThursdayShort;

  /// No description provided for @dashboardWeekdayFridayShort.
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get dashboardWeekdayFridayShort;

  /// No description provided for @dashboardWeekdaySaturdayShort.
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get dashboardWeekdaySaturdayShort;

  /// No description provided for @dashboardWeekdaySundayShort.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get dashboardWeekdaySundayShort;

  /// No description provided for @dashboardBalanceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Cash + Card + UPI only • Investments tracked separately'**
  String get dashboardBalanceSubtitle;

  /// No description provided for @dashboardShortcutFoodMess.
  ///
  /// In en, this message translates to:
  /// **'Food / Mess'**
  String get dashboardShortcutFoodMess;

  /// No description provided for @dashboardShortcutInvestments.
  ///
  /// In en, this message translates to:
  /// **'Investments'**
  String get dashboardShortcutInvestments;

  /// No description provided for @dashboardShortcutEmergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency'**
  String get dashboardShortcutEmergency;

  /// No description provided for @dashboardShortcutPocketMoney.
  ///
  /// In en, this message translates to:
  /// **'Pocket money'**
  String get dashboardShortcutPocketMoney;

  /// No description provided for @dashboardShortcutImportFile.
  ///
  /// In en, this message translates to:
  /// **'Import a file'**
  String get dashboardShortcutImportFile;

  /// No description provided for @dashboardCustomCategory.
  ///
  /// In en, this message translates to:
  /// **'Custom category'**
  String get dashboardCustomCategory;

  /// No description provided for @dashboardAddShortcutTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a shortcut'**
  String get dashboardAddShortcutTitle;

  /// No description provided for @dashboardNewShortcutTitle.
  ///
  /// In en, this message translates to:
  /// **'New shortcut'**
  String get dashboardNewShortcutTitle;

  /// No description provided for @dashboardEditShortcutTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit shortcut'**
  String get dashboardEditShortcutTitle;

  /// No description provided for @dashboardShortcutName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get dashboardShortcutName;

  /// No description provided for @dashboardTransactionCategory.
  ///
  /// In en, this message translates to:
  /// **'Transaction category'**
  String get dashboardTransactionCategory;

  /// No description provided for @dashboardShortcutIcon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get dashboardShortcutIcon;

  /// No description provided for @dashboardRenameShortcutTooltip.
  ///
  /// In en, this message translates to:
  /// **'Rename or change icon'**
  String get dashboardRenameShortcutTooltip;

  /// No description provided for @dashboardDeleteShortcutTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete shortcut'**
  String get dashboardDeleteShortcutTooltip;

  /// No description provided for @dashboardShortcutRefundInterest.
  ///
  /// In en, this message translates to:
  /// **'Refunds & Interest'**
  String get dashboardShortcutRefundInterest;

  /// No description provided for @dashboardShortcutStatements.
  ///
  /// In en, this message translates to:
  /// **'CSV, Excel & PDF statements'**
  String get dashboardShortcutStatements;

  /// No description provided for @dashboardShortcutAppAction.
  ///
  /// In en, this message translates to:
  /// **'App action'**
  String get dashboardShortcutAppAction;

  /// No description provided for @dashboardSavingsLabel.
  ///
  /// In en, this message translates to:
  /// **'Savings'**
  String get dashboardSavingsLabel;

  /// No description provided for @dashboardSafeToSpendToday.
  ///
  /// In en, this message translates to:
  /// **'Safe to spend today'**
  String get dashboardSafeToSpendToday;

  /// No description provided for @dashboardBudgetStartsLater.
  ///
  /// In en, this message translates to:
  /// **'Budget starts later'**
  String get dashboardBudgetStartsLater;

  /// No description provided for @dashboardBudgetEnded.
  ///
  /// In en, this message translates to:
  /// **'Budget period ended'**
  String get dashboardBudgetEnded;

  /// No description provided for @dashboardSpentOf.
  ///
  /// In en, this message translates to:
  /// **'Spent {spent} of {limit}'**
  String dashboardSpentOf(String spent, String limit);

  /// No description provided for @dashboardOverBudgetLimit.
  ///
  /// In en, this message translates to:
  /// **'Over this limit'**
  String get dashboardOverBudgetLimit;

  /// No description provided for @dashboardBudgetRemaining.
  ///
  /// In en, this message translates to:
  /// **'Left in this budget'**
  String get dashboardBudgetRemaining;

  /// No description provided for @dashboardSetSavingsGoal.
  ///
  /// In en, this message translates to:
  /// **'Set a savings goal'**
  String get dashboardSetSavingsGoal;

  /// No description provided for @dashboardEditSavingsGoal.
  ///
  /// In en, this message translates to:
  /// **'Edit goal'**
  String get dashboardEditSavingsGoal;

  /// No description provided for @dashboardSavingsGoalPurpose.
  ///
  /// In en, this message translates to:
  /// **'What are you saving for?'**
  String get dashboardSavingsGoalPurpose;

  /// No description provided for @dashboardSavingsGoalExample.
  ///
  /// In en, this message translates to:
  /// **'Trip, laptop, hostel deposit…'**
  String get dashboardSavingsGoalExample;

  /// No description provided for @dashboardGoalAmount.
  ///
  /// In en, this message translates to:
  /// **'Goal amount'**
  String get dashboardGoalAmount;

  /// No description provided for @dashboardSavedSoFar.
  ///
  /// In en, this message translates to:
  /// **'Saved so far'**
  String get dashboardSavedSoFar;

  /// No description provided for @dashboardGoalValidation.
  ///
  /// In en, this message translates to:
  /// **'Enter a goal name and valid amounts.'**
  String get dashboardGoalValidation;

  /// No description provided for @dashboardSaveGoal.
  ///
  /// In en, this message translates to:
  /// **'Save goal'**
  String get dashboardSaveGoal;

  /// No description provided for @dashboardStreakTitle.
  ///
  /// In en, this message translates to:
  /// **'Logging Streak'**
  String get dashboardStreakTitle;

  /// No description provided for @dashboardStreakAlreadyLogged.
  ///
  /// In en, this message translates to:
  /// **'You have already logged today!'**
  String get dashboardStreakAlreadyLogged;

  /// No description provided for @dashboardStreakLogToday.
  ///
  /// In en, this message translates to:
  /// **'Log a transaction today to keep building momentum.'**
  String get dashboardStreakLogToday;

  /// No description provided for @dashboardStreakCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get dashboardStreakCurrent;

  /// No description provided for @dashboardStreakDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{# day} other{# days}}'**
  String dashboardStreakDays(int count);

  /// No description provided for @dashboardStreakBest.
  ///
  /// In en, this message translates to:
  /// **'Best'**
  String get dashboardStreakBest;

  /// No description provided for @dashboardStreakToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get dashboardStreakToday;

  /// No description provided for @dashboardStreakLogged.
  ///
  /// In en, this message translates to:
  /// **'Logged'**
  String get dashboardStreakLogged;

  /// No description provided for @dashboardStreakPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get dashboardStreakPending;

  /// No description provided for @dashboardStartStreak.
  ///
  /// In en, this message translates to:
  /// **'Start streak'**
  String get dashboardStartStreak;

  /// No description provided for @dashboardStreakTooltip.
  ///
  /// In en, this message translates to:
  /// **'View logging streak summary'**
  String get dashboardStreakTooltip;

  /// No description provided for @dashboardStreakPill.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{# day streak} other{# day streak}}'**
  String dashboardStreakPill(int count);

  /// No description provided for @dashboardTopCategory.
  ///
  /// In en, this message translates to:
  /// **'Your top category was {category}.'**
  String dashboardTopCategory(String category);

  /// No description provided for @accountsManagerRecalculated.
  ///
  /// In en, this message translates to:
  /// **'Account balances recalculated from ledger.'**
  String get accountsManagerRecalculated;

  /// No description provided for @accountsManagerRecalculateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not recalculate balances: {error}'**
  String accountsManagerRecalculateFailed(String error);

  /// No description provided for @accountsManagerAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Account / Card'**
  String get accountsManagerAddTitle;

  /// No description provided for @accountsManagerRenameTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename Account / Card'**
  String get accountsManagerRenameTitle;

  /// No description provided for @accountsManagerSensitiveInfoNotice.
  ///
  /// In en, this message translates to:
  /// **'Use simple friendly names (e.g. Card 1, Card 2, Account 1). Never enter sensitive card numbers, PINs, or CVVs.'**
  String get accountsManagerSensitiveInfoNotice;

  /// No description provided for @accountsManagerFriendlyName.
  ///
  /// In en, this message translates to:
  /// **'Friendly Name'**
  String get accountsManagerFriendlyName;

  /// No description provided for @accountsManagerNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Card 2, HDFC Bank, Cash Wallet'**
  String get accountsManagerNameHint;

  /// No description provided for @accountsManagerAccountType.
  ///
  /// In en, this message translates to:
  /// **'Account Type'**
  String get accountsManagerAccountType;

  /// No description provided for @accountsManagerOpeningBalance.
  ///
  /// In en, this message translates to:
  /// **'Opening Balance (₹)'**
  String get accountsManagerOpeningBalance;

  /// No description provided for @accountsManagerInvalidName.
  ///
  /// In en, this message translates to:
  /// **'Enter an account or card name.'**
  String get accountsManagerInvalidName;

  /// No description provided for @accountsManagerRemoveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not remove account: {error}'**
  String accountsManagerRemoveFailed(String error);

  /// No description provided for @accountsManagerKeepOneAccount.
  ///
  /// In en, this message translates to:
  /// **'At least one money account must remain active.'**
  String get accountsManagerKeepOneAccount;

  /// No description provided for @accountsManagerAddNew.
  ///
  /// In en, this message translates to:
  /// **'Add New'**
  String get accountsManagerAddNew;

  /// No description provided for @accountsManagerCloseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Close accounts'**
  String get accountsManagerCloseTooltip;

  /// No description provided for @accountsManagerTotalBalance.
  ///
  /// In en, this message translates to:
  /// **'Total Balance across {count, plural, one{# account} other{# accounts}}: {amount} ({currency})'**
  String accountsManagerTotalBalance(int count, String amount, String currency);

  /// No description provided for @accountsManagerRecalculate.
  ///
  /// In en, this message translates to:
  /// **'Recalculate'**
  String get accountsManagerRecalculate;

  /// No description provided for @accountsManagerEmpty.
  ///
  /// In en, this message translates to:
  /// **'No accounts yet. Add an account or card to get started.'**
  String get accountsManagerEmpty;

  /// No description provided for @accountsManagerRenameTooltip.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get accountsManagerRenameTooltip;

  /// No description provided for @accountsManagerDeleted.
  ///
  /// In en, this message translates to:
  /// **'“{name}” deleted'**
  String accountsManagerDeleted(String name);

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

  /// No description provided for @viewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get viewAll;

  /// No description provided for @noTransactionsRecordedHint.
  ///
  /// In en, this message translates to:
  /// **'No transactions recorded yet. Add one using Quick Actions above.'**
  String get noTransactionsRecordedHint;

  /// No description provided for @savingsGoalTitle.
  ///
  /// In en, this message translates to:
  /// **'Savings goal'**
  String get savingsGoalTitle;

  /// No description provided for @setOneLabel.
  ///
  /// In en, this message translates to:
  /// **'Set one'**
  String get setOneLabel;

  /// No description provided for @savingsGoalEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Choose something you care about and track progress at your pace.'**
  String get savingsGoalEmptyHint;

  /// No description provided for @weeklySummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Your week, gently summed up'**
  String get weeklySummaryTitle;

  /// No description provided for @weeklySummaryEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'No spending logged this week yet. Add entries as they happen to see a helpful summary here.'**
  String get weeklySummaryEmptyHint;

  /// No description provided for @scopeMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get scopeMonthly;

  /// No description provided for @scope3M.
  ///
  /// In en, this message translates to:
  /// **'3M'**
  String get scope3M;

  /// No description provided for @scope6M.
  ///
  /// In en, this message translates to:
  /// **'6M'**
  String get scope6M;

  /// No description provided for @scopeOverall.
  ///
  /// In en, this message translates to:
  /// **'Overall'**
  String get scopeOverall;

  /// No description provided for @customizeLabel.
  ///
  /// In en, this message translates to:
  /// **'Customize'**
  String get customizeLabel;

  /// No description provided for @barGraphIncomeVsExpenses.
  ///
  /// In en, this message translates to:
  /// **'Bar Graph • {granularity} Income vs Expenses'**
  String barGraphIncomeVsExpenses(String granularity);

  /// No description provided for @barGraphLegend.
  ///
  /// In en, this message translates to:
  /// **'Green = Income • Coral = Expenses'**
  String get barGraphLegend;

  /// No description provided for @barGraphLegendAvg.
  ///
  /// In en, this message translates to:
  /// **'Green = Income • Coral = Expenses • Dashed = Avg Expense'**
  String get barGraphLegendAvg;

  /// No description provided for @emptyBarGraphHint.
  ///
  /// In en, this message translates to:
  /// **'Add transactions to render the bar graph.'**
  String get emptyBarGraphHint;

  /// No description provided for @lineGraphSavingsTrend.
  ///
  /// In en, this message translates to:
  /// **'Line Graph • Overall Savings Trend'**
  String get lineGraphSavingsTrend;

  /// No description provided for @lineGraphCumulativeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Cumulative net savings progression over time'**
  String get lineGraphCumulativeSubtitle;

  /// No description provided for @lineGraphPerPeriodSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Net cashflow per {granularity} bucket'**
  String lineGraphPerPeriodSubtitle(String granularity);

  /// No description provided for @cumulativeLabel.
  ///
  /// In en, this message translates to:
  /// **'Cumulative'**
  String get cumulativeLabel;

  /// No description provided for @perPeriodLabel.
  ///
  /// In en, this message translates to:
  /// **'Per Period'**
  String get perPeriodLabel;

  /// No description provided for @emptyLineGraphHint.
  ///
  /// In en, this message translates to:
  /// **'Add transactions to render the line graph.'**
  String get emptyLineGraphHint;

  /// No description provided for @pieChartExpenseDistribution.
  ///
  /// In en, this message translates to:
  /// **'Pie Chart • Expense Distribution ({scope})'**
  String pieChartExpenseDistribution(String scope);

  /// No description provided for @pieChartOutflowTypes.
  ///
  /// In en, this message translates to:
  /// **'Pie Chart • Outflow Types ({scope})'**
  String pieChartOutflowTypes(String scope);

  /// No description provided for @pieChartIncomeSources.
  ///
  /// In en, this message translates to:
  /// **'Pie Chart • Income Sources ({scope})'**
  String pieChartIncomeSources(String scope);

  /// No description provided for @pieChartSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pinch/scroll/tap slices to zoom or inspect share & ticket averages'**
  String get pieChartSubtitle;

  /// No description provided for @categoriesTab.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categoriesTab;

  /// No description provided for @channelsTab.
  ///
  /// In en, this message translates to:
  /// **'Channels'**
  String get channelsTab;

  /// No description provided for @noIncomePeriod.
  ///
  /// In en, this message translates to:
  /// **'No income recorded in this period.'**
  String get noIncomePeriod;

  /// No description provided for @noExpensesPeriod.
  ///
  /// In en, this message translates to:
  /// **'No expenses recorded in this period.'**
  String get noExpensesPeriod;

  /// No description provided for @goldPurityComparisonTitle.
  ///
  /// In en, this message translates to:
  /// **'Gold purity comparison (indexed to 100)'**
  String get goldPurityComparisonTitle;

  /// No description provided for @candlesLabel.
  ///
  /// In en, this message translates to:
  /// **'Candles'**
  String get candlesLabel;

  /// No description provided for @lineLabel.
  ///
  /// In en, this message translates to:
  /// **'Line'**
  String get lineLabel;

  /// No description provided for @zoomOutTooltip.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get zoomOutTooltip;

  /// No description provided for @zoomInTooltip.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get zoomInTooltip;

  /// No description provided for @resetZoomTooltip.
  ///
  /// In en, this message translates to:
  /// **'Tap to reset zoom (1.0x)'**
  String get resetZoomTooltip;

  /// No description provided for @defaultZoomTooltip.
  ///
  /// In en, this message translates to:
  /// **'Default zoom (1.0x)'**
  String get defaultZoomTooltip;

  /// No description provided for @quickLogTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick Log'**
  String get quickLogTitle;

  /// No description provided for @quickLogSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Save instantly — no login needed'**
  String get quickLogSubtitle;

  /// No description provided for @quickLogAmountHint.
  ///
  /// In en, this message translates to:
  /// **'Enter amount'**
  String get quickLogAmountHint;

  /// No description provided for @quickLogInvalidAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid amount.'**
  String get quickLogInvalidAmount;

  /// No description provided for @quickLogNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Note or category (optional)'**
  String get quickLogNoteHint;

  /// No description provided for @quickLogSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved locally! Will sync automatically.'**
  String get quickLogSaved;

  /// No description provided for @investedCapitalTitle.
  ///
  /// In en, this message translates to:
  /// **'Invested Capital (Separate Portfolio)'**
  String get investedCapitalTitle;

  /// No description provided for @openPortfolioHint.
  ///
  /// In en, this message translates to:
  /// **'Open Portfolio →'**
  String get openPortfolioHint;

  /// No description provided for @splashTagline.
  ///
  /// In en, this message translates to:
  /// **'MONEY, MADE CLEAR'**
  String get splashTagline;

  /// No description provided for @splashHeadline.
  ///
  /// In en, this message translates to:
  /// **'Feel good about\nwhere it goes.'**
  String get splashHeadline;

  /// No description provided for @splashBody.
  ///
  /// In en, this message translates to:
  /// **'Track every rupee, plan smarter, and stay in control of your money — all in one calm, clear place.'**
  String get splashBody;

  /// No description provided for @splashFeature1.
  ///
  /// In en, this message translates to:
  /// **'Know what you spent today'**
  String get splashFeature1;

  /// No description provided for @splashFeature2.
  ///
  /// In en, this message translates to:
  /// **'Make room for what matters'**
  String get splashFeature2;

  /// No description provided for @splashGetStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get splashGetStarted;

  /// No description provided for @splashPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing your space'**
  String get splashPreparing;

  /// No description provided for @splashSignInPrompt.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Sign in'**
  String get splashSignInPrompt;

  /// No description provided for @emergencySpendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency Spending'**
  String get emergencySpendingTitle;

  /// No description provided for @emergencySpendingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Urgent expenses requiring a reason — strictly excluded from regular budgets.'**
  String get emergencySpendingSubtitle;

  /// No description provided for @addEmergencyBtn.
  ///
  /// In en, this message translates to:
  /// **'Add Emergency'**
  String get addEmergencyBtn;

  /// No description provided for @noEmergencyPayments.
  ///
  /// In en, this message translates to:
  /// **'No emergency payments yet.'**
  String get noEmergencyPayments;

  /// No description provided for @noEmergencyPaymentsHint.
  ///
  /// In en, this message translates to:
  /// **'Use Add Emergency to record an urgent payment with its mandatory reason.'**
  String get noEmergencyPaymentsHint;

  /// No description provided for @trashTitle.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get trashTitle;

  /// No description provided for @automaticDeletionTitle.
  ///
  /// In en, this message translates to:
  /// **'Automatic deletion'**
  String get automaticDeletionTitle;

  /// No description provided for @automaticDeletionHint.
  ///
  /// In en, this message translates to:
  /// **'Deleted items are permanently removed after the selected period.'**
  String get automaticDeletionHint;

  /// No description provided for @restoreLabel.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restoreLabel;

  /// No description provided for @deletePermanentlyLabel.
  ///
  /// In en, this message translates to:
  /// **'Delete permanently'**
  String get deletePermanentlyLabel;

  /// No description provided for @restoreSelectedLabel.
  ///
  /// In en, this message translates to:
  /// **'Restore selected'**
  String get restoreSelectedLabel;

  /// No description provided for @deleteSelectedPermanentlyLabel.
  ///
  /// In en, this message translates to:
  /// **'Delete selected permanently'**
  String get deleteSelectedPermanentlyLabel;

  /// No description provided for @cancelSelectionLabel.
  ///
  /// In en, this message translates to:
  /// **'Cancel selection'**
  String get cancelSelectionLabel;

  /// No description provided for @selectLabel.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get selectLabel;

  /// No description provided for @applyLabel.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get applyLabel;

  /// No description provided for @resetAllLabel.
  ///
  /// In en, this message translates to:
  /// **'Reset All'**
  String get resetAllLabel;

  /// No description provided for @filterTransactionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Filter Transactions'**
  String get filterTransactionsTitle;

  /// No description provided for @transactionTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Transaction Type'**
  String get transactionTypeLabel;

  /// No description provided for @cardAccountLabel.
  ///
  /// In en, this message translates to:
  /// **'Card / Account'**
  String get cardAccountLabel;

  /// No description provided for @allAccountsCards.
  ///
  /// In en, this message translates to:
  /// **'All accounts & cards'**
  String get allAccountsCards;

  /// No description provided for @paymentModeLabel.
  ///
  /// In en, this message translates to:
  /// **'Payment Mode'**
  String get paymentModeLabel;

  /// No description provided for @amountFilterLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount Filter'**
  String get amountFilterLabel;

  /// No description provided for @anyLabel.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get anyLabel;

  /// No description provided for @categoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get categoryLabel;

  /// No description provided for @allCategoriesLabel.
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get allCategoriesLabel;

  /// No description provided for @dateRangeLabel.
  ///
  /// In en, this message translates to:
  /// **'Date Range'**
  String get dateRangeLabel;

  /// No description provided for @clearDatesLabel.
  ///
  /// In en, this message translates to:
  /// **'Clear dates'**
  String get clearDatesLabel;

  /// No description provided for @minExceedsMaxError.
  ///
  /// In en, this message translates to:
  /// **'Minimum amount cannot exceed maximum amount.'**
  String get minExceedsMaxError;

  /// No description provided for @couldNotLoadTransactions.
  ///
  /// In en, this message translates to:
  /// **'Could not load transactions.'**
  String get couldNotLoadTransactions;

  /// No description provided for @planYourSpendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Plan your spending'**
  String get planYourSpendingTitle;

  /// No description provided for @planYourSpendingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Track overall and category limits. Emergency payments are excluded.'**
  String get planYourSpendingSubtitle;

  /// No description provided for @addBudgetBtn.
  ///
  /// In en, this message translates to:
  /// **'Add Budget'**
  String get addBudgetBtn;

  /// No description provided for @noBudgetsYet.
  ///
  /// In en, this message translates to:
  /// **'No budgets created yet'**
  String get noBudgetsYet;

  /// No description provided for @noBudgetsYetHint.
  ///
  /// In en, this message translates to:
  /// **'Tap Add Budget to set your first spending limit.'**
  String get noBudgetsYetHint;

  /// No description provided for @budgetLabel.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get budgetLabel;

  /// No description provided for @budgetAnalyticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Budget Analytics'**
  String get budgetAnalyticsTitle;

  /// No description provided for @totalEligibleSpending.
  ///
  /// In en, this message translates to:
  /// **'Total eligible spending'**
  String get totalEligibleSpending;

  /// No description provided for @categoryWiseSpending.
  ///
  /// In en, this message translates to:
  /// **'Category-wise spending'**
  String get categoryWiseSpending;

  /// No description provided for @noEligibleSpendingPeriod.
  ///
  /// In en, this message translates to:
  /// **'No eligible spending recorded in this period.'**
  String get noEligibleSpendingPeriod;

  /// No description provided for @overallBudgetLabel.
  ///
  /// In en, this message translates to:
  /// **'Overall budget'**
  String get overallBudgetLabel;

  /// No description provided for @customizeVisualAnalytics.
  ///
  /// In en, this message translates to:
  /// **'Customize Visual Analytics'**
  String get customizeVisualAnalytics;

  /// No description provided for @timeGranularityLabel.
  ///
  /// In en, this message translates to:
  /// **'Time Granularity (Bar & Line)'**
  String get timeGranularityLabel;

  /// No description provided for @histogramBracketsLabel.
  ///
  /// In en, this message translates to:
  /// **'Histogram Brackets'**
  String get histogramBracketsLabel;

  /// No description provided for @visibleChartsLabel.
  ///
  /// In en, this message translates to:
  /// **'Visible Charts'**
  String get visibleChartsLabel;

  /// No description provided for @chartBarLabel.
  ///
  /// In en, this message translates to:
  /// **'Bar Graph • Income vs Expenses'**
  String get chartBarLabel;

  /// No description provided for @chartLineLabel.
  ///
  /// In en, this message translates to:
  /// **'Line Graph • Savings Trajectory'**
  String get chartLineLabel;

  /// No description provided for @chartPieLabel.
  ///
  /// In en, this message translates to:
  /// **'Pie Chart • Expense Distribution'**
  String get chartPieLabel;

  /// No description provided for @chartHistogramLabel.
  ///
  /// In en, this message translates to:
  /// **'Histogram • Spend Size Distribution'**
  String get chartHistogramLabel;

  /// No description provided for @chartWeekdayLabel.
  ///
  /// In en, this message translates to:
  /// **'Day-of-Week Outflow Pattern'**
  String get chartWeekdayLabel;

  /// No description provided for @donutStyleLabel.
  ///
  /// In en, this message translates to:
  /// **'Donut style (off = filled Pie)'**
  String get donutStyleLabel;

  /// No description provided for @showDashedAvgLabel.
  ///
  /// In en, this message translates to:
  /// **'Show dashed average line'**
  String get showDashedAvgLabel;

  /// No description provided for @areaShadingLabel.
  ///
  /// In en, this message translates to:
  /// **'Area shading under Savings line'**
  String get areaShadingLabel;

  /// No description provided for @includeInvBuyLabel.
  ///
  /// In en, this message translates to:
  /// **'Include Investment BUY outflows'**
  String get includeInvBuyLabel;

  /// No description provided for @includeEmergencyLabel.
  ///
  /// In en, this message translates to:
  /// **'Include Emergency expenses'**
  String get includeEmergencyLabel;

  /// No description provided for @visualAnalyticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Visual Analytics'**
  String get visualAnalyticsTitle;

  /// No description provided for @accountTitle.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get accountTitle;

  /// No description provided for @noActiveAccountSignedIn.
  ///
  /// In en, this message translates to:
  /// **'No active account signed in.'**
  String get noActiveAccountSignedIn;

  /// No description provided for @editProfileLabel.
  ///
  /// In en, this message translates to:
  /// **'Edit Profile'**
  String get editProfileLabel;

  /// No description provided for @personalProfileUpper.
  ///
  /// In en, this message translates to:
  /// **'PERSONAL PROFILE'**
  String get personalProfileUpper;

  /// No description provided for @authenticatorAppLabel.
  ///
  /// In en, this message translates to:
  /// **'Authenticator app'**
  String get authenticatorAppLabel;

  /// No description provided for @appLockPasskeyLabel.
  ///
  /// In en, this message translates to:
  /// **'App Lock / Passkey'**
  String get appLockPasskeyLabel;

  /// No description provided for @changePasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Change Password'**
  String get changePasswordLabel;

  /// No description provided for @changePasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Verify your current password and choose a new one'**
  String get changePasswordSubtitle;

  /// No description provided for @switchAccountUpper.
  ///
  /// In en, this message translates to:
  /// **'SWITCH SIGNED-IN ACCOUNT'**
  String get switchAccountUpper;

  /// No description provided for @activeLabel.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get activeLabel;

  /// No description provided for @cloudSyncTitle.
  ///
  /// In en, this message translates to:
  /// **'Cloud Sync'**
  String get cloudSyncTitle;

  /// No description provided for @autoSyncWhenOnline.
  ///
  /// In en, this message translates to:
  /// **'Auto-sync when online'**
  String get autoSyncWhenOnline;

  /// No description provided for @syncProfileSettingsLabel.
  ///
  /// In en, this message translates to:
  /// **'Sync profile settings'**
  String get syncProfileSettingsLabel;

  /// No description provided for @syncProfileSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Share feature preferences across signed-in devices'**
  String get syncProfileSettingsSubtitle;

  /// No description provided for @settingsFeaturesUpper.
  ///
  /// In en, this message translates to:
  /// **'SETTINGS · FEATURES'**
  String get settingsFeaturesUpper;

  /// No description provided for @financeNewsFeedLabel.
  ///
  /// In en, this message translates to:
  /// **'Finance News Feed'**
  String get financeNewsFeedLabel;

  /// No description provided for @financeNewsFeedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Show Indian finance headlines and safety alerts'**
  String get financeNewsFeedSubtitle;

  /// No description provided for @syncWidgetDataNow.
  ///
  /// In en, this message translates to:
  /// **'Sync Widget Data Now'**
  String get syncWidgetDataNow;

  /// No description provided for @syncSnapshotNow.
  ///
  /// In en, this message translates to:
  /// **'Sync Snapshot Now'**
  String get syncSnapshotNow;

  /// No description provided for @autoSyncWidgetsTitle.
  ///
  /// In en, this message translates to:
  /// **'Auto-Sync Widgets'**
  String get autoSyncWidgetsTitle;

  /// No description provided for @autoSyncWidgetsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Push snapshots automatically whenever transactions, budgets, or cached rates update.'**
  String get autoSyncWidgetsSubtitle;

  /// No description provided for @lastSyncedLabel.
  ///
  /// In en, this message translates to:
  /// **'Last Synced'**
  String get lastSyncedLabel;

  /// No description provided for @marketWatchSymbolsTitle.
  ///
  /// In en, this message translates to:
  /// **'Market Watch Widget Symbols'**
  String get marketWatchSymbolsTitle;

  /// No description provided for @marketWatchSymbolsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose up to 4 cached market rates shown on your Live Market Rates widget.'**
  String get marketWatchSymbolsSubtitle;

  /// No description provided for @quickActionDeepLinksTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick-Action Deep Links'**
  String get quickActionDeepLinksTitle;

  /// No description provided for @quickActionDeepLinksSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap any shortcut to preview how home-screen widgets and the Windows tray launch screens.'**
  String get quickActionDeepLinksSubtitle;

  /// No description provided for @customizeAppearanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Customize Appearance'**
  String get customizeAppearanceTitle;

  /// No description provided for @customizeMarketChart.
  ///
  /// In en, this message translates to:
  /// **'Customize Market Chart'**
  String get customizeMarketChart;

  /// No description provided for @visibleZoomWindowBars.
  ///
  /// In en, this message translates to:
  /// **'Visible Zoom Window (Bars)'**
  String get visibleZoomWindowBars;

  /// No description provided for @showVolumeBars.
  ///
  /// In en, this message translates to:
  /// **'Show Volume histogram bars'**
  String get showVolumeBars;

  /// No description provided for @showGridlinesGuides.
  ///
  /// In en, this message translates to:
  /// **'Show Gridlines & Vertical time guides'**
  String get showGridlinesGuides;

  /// No description provided for @hollowBullishCandles.
  ///
  /// In en, this message translates to:
  /// **'Hollow bullish candles'**
  String get hollowBullishCandles;

  /// No description provided for @floatingOhlcvHud.
  ///
  /// In en, this message translates to:
  /// **'Floating OHLCV crosshair HUD'**
  String get floatingOhlcvHud;

  /// No description provided for @dashedAvgBaseline.
  ///
  /// In en, this message translates to:
  /// **'Dashed average price baseline (Line)'**
  String get dashedAvgBaseline;

  /// No description provided for @gradientAreaShading.
  ///
  /// In en, this message translates to:
  /// **'Gradient area shading (Line)'**
  String get gradientAreaShading;

  /// No description provided for @tradingIndicatorsTitle.
  ///
  /// In en, this message translates to:
  /// **'Trading Indicators'**
  String get tradingIndicatorsTitle;

  /// No description provided for @priceOverlaysLabel.
  ///
  /// In en, this message translates to:
  /// **'Price Overlays'**
  String get priceOverlaysLabel;

  /// No description provided for @momentumOscillatorsLabel.
  ///
  /// In en, this message translates to:
  /// **'Momentum Oscillators'**
  String get momentumOscillatorsLabel;

  /// No description provided for @clearAllLabel.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get clearAllLabel;

  /// No description provided for @marketChartsLiveCandles.
  ///
  /// In en, this message translates to:
  /// **'Market Charts & Live Candles'**
  String get marketChartsLiveCandles;

  /// No description provided for @visibleGraphsSeries.
  ///
  /// In en, this message translates to:
  /// **'Visible Graphs & Series'**
  String get visibleGraphsSeries;

  /// No description provided for @addEtfLabel.
  ///
  /// In en, this message translates to:
  /// **'Add ETF'**
  String get addEtfLabel;

  /// No description provided for @selectStockLabel.
  ///
  /// In en, this message translates to:
  /// **'Select a stock'**
  String get selectStockLabel;

  /// No description provided for @addStockLabel.
  ///
  /// In en, this message translates to:
  /// **'Add stock'**
  String get addStockLabel;

  /// No description provided for @range1Day.
  ///
  /// In en, this message translates to:
  /// **'1 day'**
  String get range1Day;

  /// No description provided for @range30Days.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get range30Days;

  /// No description provided for @range90Days.
  ///
  /// In en, this message translates to:
  /// **'90 days'**
  String get range90Days;

  /// No description provided for @range6Months.
  ///
  /// In en, this message translates to:
  /// **'6 months'**
  String get range6Months;

  /// No description provided for @range1Year.
  ///
  /// In en, this message translates to:
  /// **'1 year'**
  String get range1Year;

  /// No description provided for @rangeAllHistory.
  ///
  /// In en, this message translates to:
  /// **'All history'**
  String get rangeAllHistory;

  /// No description provided for @customWatchlistEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your custom stock watchlist is empty.'**
  String get customWatchlistEmpty;

  /// No description provided for @addFirstStock.
  ///
  /// In en, this message translates to:
  /// **'Add your first stock'**
  String get addFirstStock;

  /// No description provided for @dailyBenchmarkNotice.
  ///
  /// In en, this message translates to:
  /// **'Daily benchmark feed publishes a daily settlement rate (no intraday O/H/L).'**
  String get dailyBenchmarkNotice;

  /// No description provided for @monthlyAverageLabel.
  ///
  /// In en, this message translates to:
  /// **'Monthly average'**
  String get monthlyAverageLabel;

  /// No description provided for @noMonthlyAveragesRange.
  ///
  /// In en, this message translates to:
  /// **'No monthly averages available for this range.'**
  String get noMonthlyAveragesRange;

  /// No description provided for @notEnoughPriceRecords.
  ///
  /// In en, this message translates to:
  /// **'Not enough price records to calculate movement.'**
  String get notEnoughPriceRecords;

  /// No description provided for @weeklyAverageLabel.
  ///
  /// In en, this message translates to:
  /// **'Weekly average'**
  String get weeklyAverageLabel;

  /// No description provided for @noWeeklyAverages.
  ///
  /// In en, this message translates to:
  /// **'No weekly averages available.'**
  String get noWeeklyAverages;

  /// No description provided for @priceDistributionHistogram.
  ///
  /// In en, this message translates to:
  /// **'Price distribution (histogram)'**
  String get priceDistributionHistogram;

  /// No description provided for @copperSyncingLabel.
  ///
  /// In en, this message translates to:
  /// **'Copper: syncing…'**
  String get copperSyncingLabel;

  /// No description provided for @notEnoughAlignedHistory.
  ///
  /// In en, this message translates to:
  /// **'Not enough aligned history to compare assets yet.'**
  String get notEnoughAlignedHistory;

  /// No description provided for @notEnoughAlignedGoldPurity.
  ///
  /// In en, this message translates to:
  /// **'Not enough aligned Gold purity data.'**
  String get notEnoughAlignedGoldPurity;

  /// No description provided for @chooseVisibleGraphsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Choose visible graphs and series'**
  String get chooseVisibleGraphsTooltip;

  /// No description provided for @refreshChartDataTooltip.
  ///
  /// In en, this message translates to:
  /// **'Refresh chart data'**
  String get refreshChartDataTooltip;

  /// No description provided for @removeSelectedStockTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove selected stock'**
  String get removeSelectedStockTooltip;

  /// No description provided for @chooseReportSections.
  ///
  /// In en, this message translates to:
  /// **'Choose Report Sections'**
  String get chooseReportSections;

  /// No description provided for @chooseReportSectionsHint.
  ///
  /// In en, this message translates to:
  /// **'Select the charts and summary tables to render on screen and include in your PDF export.'**
  String get chooseReportSectionsHint;

  /// No description provided for @viewAnalysisLabel.
  ///
  /// In en, this message translates to:
  /// **'View Analysis'**
  String get viewAnalysisLabel;

  /// No description provided for @customizeChartsPdfReport.
  ///
  /// In en, this message translates to:
  /// **'Customize Charts & PDF Report'**
  String get customizeChartsPdfReport;

  /// No description provided for @timePeriodGrouping.
  ///
  /// In en, this message translates to:
  /// **'Time Period Grouping'**
  String get timePeriodGrouping;

  /// No description provided for @topMerchantsLimit.
  ///
  /// In en, this message translates to:
  /// **'Top Merchants Limit'**
  String get topMerchantsLimit;

  /// No description provided for @donutRingStyleLabel.
  ///
  /// In en, this message translates to:
  /// **'Donut ring style (off = full Pie)'**
  String get donutRingStyleLabel;

  /// No description provided for @showAxisGridlinesLabel.
  ///
  /// In en, this message translates to:
  /// **'Show axis gridlines & rupee scales'**
  String get showAxisGridlinesLabel;

  /// No description provided for @showAvgBenchmarkLine.
  ///
  /// In en, this message translates to:
  /// **'Show average benchmark line'**
  String get showAvgBenchmarkLine;

  /// No description provided for @includeExecutiveInsights.
  ///
  /// In en, this message translates to:
  /// **'Include Executive Insights box'**
  String get includeExecutiveInsights;

  /// No description provided for @includeWeekdayChart.
  ///
  /// In en, this message translates to:
  /// **'Include Day-of-Week Outflow chart'**
  String get includeWeekdayChart;

  /// No description provided for @includeTop10Largest.
  ///
  /// In en, this message translates to:
  /// **'Include Top 10 Largest Transactions'**
  String get includeTop10Largest;

  /// No description provided for @exportDetailedPdfReport.
  ///
  /// In en, this message translates to:
  /// **'Export Detailed PDF Report'**
  String get exportDetailedPdfReport;

  /// No description provided for @openPrintPdf.
  ///
  /// In en, this message translates to:
  /// **'Open / Print PDF'**
  String get openPrintPdf;

  /// No description provided for @savePdfFile.
  ///
  /// In en, this message translates to:
  /// **'Save PDF File'**
  String get savePdfFile;

  /// No description provided for @statementAnalysisStandalone.
  ///
  /// In en, this message translates to:
  /// **'Statement Analysis (Standalone)'**
  String get statementAnalysisStandalone;

  /// No description provided for @exportAsPdf.
  ///
  /// In en, this message translates to:
  /// **'Export as PDF'**
  String get exportAsPdf;

  /// No description provided for @readOnlyDbUntouched.
  ///
  /// In en, this message translates to:
  /// **'Read-only • DB untouched'**
  String get readOnlyDbUntouched;

  /// No description provided for @noTransactionsToPlot.
  ///
  /// In en, this message translates to:
  /// **'No transactions to plot.'**
  String get noTransactionsToPlot;

  /// No description provided for @noDataToPlot.
  ///
  /// In en, this message translates to:
  /// **'No data to plot.'**
  String get noDataToPlot;

  /// No description provided for @noDebitCategories.
  ///
  /// In en, this message translates to:
  /// **'No debit categories present.'**
  String get noDebitCategories;

  /// No description provided for @noDataAvailable.
  ///
  /// In en, this message translates to:
  /// **'No data available.'**
  String get noDataAvailable;

  /// No description provided for @noMerchantRows.
  ///
  /// In en, this message translates to:
  /// **'No merchant rows available.'**
  String get noMerchantRows;

  /// No description provided for @merchantCol.
  ///
  /// In en, this message translates to:
  /// **'Merchant'**
  String get merchantCol;

  /// No description provided for @typeCol.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get typeCol;

  /// No description provided for @txnsCol.
  ///
  /// In en, this message translates to:
  /// **'Txns'**
  String get txnsCol;

  /// No description provided for @totalCol.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get totalCol;

  /// No description provided for @dateCol.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get dateCol;

  /// No description provided for @titleCol.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get titleCol;

  /// No description provided for @amountCol.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amountCol;

  /// No description provided for @customizeChartsBinsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Customize charts & bins'**
  String get customizeChartsBinsTooltip;

  /// No description provided for @chooseReportSectionsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Choose report sections'**
  String get chooseReportSectionsTooltip;

  /// No description provided for @enterValidPositiveAmount.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid positive amount.'**
  String get enterValidPositiveAmount;

  /// No description provided for @chooseDifferentAccounts.
  ///
  /// In en, this message translates to:
  /// **'Choose two different accounts or cards for transfer.'**
  String get chooseDifferentAccounts;

  /// No description provided for @transferHandlerUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Account transfer handler unavailable.'**
  String get transferHandlerUnavailable;

  /// No description provided for @enterDescriptionError.
  ///
  /// In en, this message translates to:
  /// **'Please enter a description.'**
  String get enterDescriptionError;

  /// No description provided for @enterEmergencyReasonError.
  ///
  /// In en, this message translates to:
  /// **'Please enter the mandatory emergency reason.'**
  String get enterEmergencyReasonError;

  /// No description provided for @emergencyHandlerUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Emergency handler unavailable.'**
  String get emergencyHandlerUnavailable;

  /// No description provided for @createTwoAccountsTransfer.
  ///
  /// In en, this message translates to:
  /// **'Create at least two accounts or cards to record a transfer.'**
  String get createTwoAccountsTransfer;

  /// No description provided for @removeBillTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove bill'**
  String get removeBillTooltip;

  /// No description provided for @savedLabel.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get savedLabel;

  /// No description provided for @emergencyRequiredFieldsError.
  ///
  /// In en, this message translates to:
  /// **'Enter a description, valid amount and emergency reason.'**
  String get emergencyRequiredFieldsError;

  /// No description provided for @reviewLabel.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get reviewLabel;

  /// No description provided for @enterValidTransferAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid transfer amount.'**
  String get enterValidTransferAmount;

  /// No description provided for @selectDifferentAccountsError.
  ///
  /// In en, this message translates to:
  /// **'Select two different accounts to transfer between.'**
  String get selectDifferentAccountsError;

  /// No description provided for @closeAddTransactionTooltip.
  ///
  /// In en, this message translates to:
  /// **'Close Add Transaction'**
  String get closeAddTransactionTooltip;

  /// No description provided for @fromAccountCard.
  ///
  /// In en, this message translates to:
  /// **'From Account / Card'**
  String get fromAccountCard;

  /// No description provided for @swapAccountsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Swap accounts'**
  String get swapAccountsTooltip;

  /// No description provided for @toAccountCard.
  ///
  /// In en, this message translates to:
  /// **'To Account / Card'**
  String get toAccountCard;

  /// No description provided for @amountInrLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount (₹)'**
  String get amountInrLabel;

  /// No description provided for @noteOptionalLabel.
  ///
  /// In en, this message translates to:
  /// **'Note (Optional)'**
  String get noteOptionalLabel;

  /// No description provided for @transferNoteHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. ATM withdrawal, UPI top-up, Card payment'**
  String get transferNoteHint;

  /// No description provided for @descriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get descriptionLabel;

  /// No description provided for @txDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Lunch, Salary, Travel'**
  String get txDescriptionHint;

  /// No description provided for @accountCardLabel.
  ///
  /// In en, this message translates to:
  /// **'Account / Card'**
  String get accountCardLabel;

  /// No description provided for @paymentChannelLabel.
  ///
  /// In en, this message translates to:
  /// **'Payment Channel'**
  String get paymentChannelLabel;

  /// No description provided for @emergencyReasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Emergency Reason (Required)'**
  String get emergencyReasonRequired;

  /// No description provided for @emergencyReasonHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Medical checkup (excluded from regular budgets)'**
  String get emergencyReasonHint;

  /// No description provided for @paymentDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Payment description'**
  String get paymentDescriptionLabel;

  /// No description provided for @hospitalBillHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Hospital bill'**
  String get hospitalBillHint;

  /// No description provided for @paymentMethodLabel.
  ///
  /// In en, this message translates to:
  /// **'Payment method'**
  String get paymentMethodLabel;

  /// No description provided for @whyEmergencyRequired.
  ///
  /// In en, this message translates to:
  /// **'Why is this an emergency? (Required)'**
  String get whyEmergencyRequired;

  /// No description provided for @enterBriefReasonHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a brief reason'**
  String get enterBriefReasonHint;

  /// No description provided for @fromLabel.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get fromLabel;

  /// No description provided for @toLabel.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get toLabel;

  /// No description provided for @referenceInterestRateTitle.
  ///
  /// In en, this message translates to:
  /// **'Reference Interest Rate (% p.a.)'**
  String get referenceInterestRateTitle;

  /// No description provided for @saveRateLabel.
  ///
  /// In en, this message translates to:
  /// **'Save Rate'**
  String get saveRateLabel;

  /// No description provided for @refundReceivedQuestion.
  ///
  /// In en, this message translates to:
  /// **'Refund Received?'**
  String get refundReceivedQuestion;

  /// No description provided for @refundReceivedHint.
  ///
  /// In en, this message translates to:
  /// **'Enable to enter actual refund date and amount'**
  String get refundReceivedHint;

  /// No description provided for @alsoRecordRefundAccount.
  ///
  /// In en, this message translates to:
  /// **'Also record actual refund into an account'**
  String get alsoRecordRefundAccount;

  /// No description provided for @alsoRecordRefundHint.
  ///
  /// In en, this message translates to:
  /// **'Optional: adds an Income entry to update account balance'**
  String get alsoRecordRefundHint;

  /// No description provided for @refundTrackerTitle.
  ///
  /// In en, this message translates to:
  /// **'Refund Tracker'**
  String get refundTrackerTitle;

  /// No description provided for @refundTrackerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Monitor blocked refunds, days held, opportunity interest & recovery difference.'**
  String get refundTrackerSubtitle;

  /// No description provided for @addRefundLabel.
  ///
  /// In en, this message translates to:
  /// **'Add Refund'**
  String get addRefundLabel;

  /// No description provided for @fetchPublicRateLabel.
  ///
  /// In en, this message translates to:
  /// **'Fetch Public Rate'**
  String get fetchPublicRateLabel;

  /// No description provided for @editRateLabel.
  ///
  /// In en, this message translates to:
  /// **'Edit Rate'**
  String get editRateLabel;

  /// No description provided for @noRefundEntriesYet.
  ///
  /// In en, this message translates to:
  /// **'No Refund Entries Yet'**
  String get noRefundEntriesYet;

  /// No description provided for @duplicateBadge.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get duplicateBadge;

  /// No description provided for @overdueBadge.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get overdueBadge;

  /// No description provided for @markReceivedLabel.
  ///
  /// In en, this message translates to:
  /// **'Mark Received'**
  String get markReceivedLabel;

  /// No description provided for @annualInterestRateLabel.
  ///
  /// In en, this message translates to:
  /// **'Annual Interest Rate (%)'**
  String get annualInterestRateLabel;

  /// No description provided for @sourceMerchantBankLabel.
  ///
  /// In en, this message translates to:
  /// **'Source / Merchant / Bank'**
  String get sourceMerchantBankLabel;

  /// No description provided for @refundSourceHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. IRCTC, Amazon, HDFC UPI Double Debit'**
  String get refundSourceHint;

  /// No description provided for @reasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get reasonLabel;

  /// No description provided for @refundReasonHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Double deduction on server timeout / order cancelled'**
  String get refundReasonHint;

  /// No description provided for @interestRatePaLabel.
  ///
  /// In en, this message translates to:
  /// **'Interest Rate (% p.a.)'**
  String get interestRatePaLabel;

  /// No description provided for @dateMoneyBlockedLabel.
  ///
  /// In en, this message translates to:
  /// **'Date Money Deducted / Blocked'**
  String get dateMoneyBlockedLabel;

  /// No description provided for @dateReceivedLabel.
  ///
  /// In en, this message translates to:
  /// **'Date Received'**
  String get dateReceivedLabel;

  /// No description provided for @creditToAccountCard.
  ///
  /// In en, this message translates to:
  /// **'Credit To Account / Card'**
  String get creditToAccountCard;

  /// No description provided for @notesReferenceIdOptional.
  ///
  /// In en, this message translates to:
  /// **'Notes / Reference ID (optional)'**
  String get notesReferenceIdOptional;

  /// No description provided for @savedDeviceCloudUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Saved on this device; cloud settings sync is unavailable.'**
  String get savedDeviceCloudUnavailable;

  /// No description provided for @couldNotUpdateNewsSettings.
  ///
  /// In en, this message translates to:
  /// **'Could not update Finance News settings.'**
  String get couldNotUpdateNewsSettings;

  /// No description provided for @cloudProfileSyncUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Cloud profile settings could not sync right now.'**
  String get cloudProfileSyncUnavailable;

  /// No description provided for @couldNotUpdateProfileSync.
  ///
  /// In en, this message translates to:
  /// **'Could not update profile sync settings.'**
  String get couldNotUpdateProfileSync;

  /// No description provided for @couldNotUpdateAutoSync.
  ///
  /// In en, this message translates to:
  /// **'Could not update auto-sync settings.'**
  String get couldNotUpdateAutoSync;

  /// No description provided for @helpLegalUpper.
  ///
  /// In en, this message translates to:
  /// **'HELP & LEGAL'**
  String get helpLegalUpper;

  /// No description provided for @feedbackFeatureRequests.
  ///
  /// In en, this message translates to:
  /// **'Feedback & Feature Requests'**
  String get feedbackFeatureRequests;

  /// No description provided for @feedbackFeatureRequestsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Send a private note to the developer'**
  String get feedbackFeatureRequestsSubtitle;

  /// No description provided for @termsRiskDisclosure.
  ///
  /// In en, this message translates to:
  /// **'Terms & Risk Disclosure'**
  String get termsRiskDisclosure;

  /// No description provided for @termsRiskDisclosureSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Beta notice, risks, and terms of use'**
  String get termsRiskDisclosureSubtitle;

  /// No description provided for @addAnotherAccount.
  ///
  /// In en, this message translates to:
  /// **'Add another account'**
  String get addAnotherAccount;

  /// No description provided for @addAnotherAccountSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add existing account or create a new isolated profile'**
  String get addAnotherAccountSubtitle;

  /// No description provided for @logOutLabel.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logOutLabel;

  /// No description provided for @logOutSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out safely while preserving your account vault on disk'**
  String get logOutSubtitle;

  /// No description provided for @deleteAccountLabel.
  ///
  /// In en, this message translates to:
  /// **'Delete Account'**
  String get deleteAccountLabel;

  /// No description provided for @deleteAccountSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete this profile, credentials & account vault folder'**
  String get deleteAccountSubtitle;

  /// No description provided for @couldNotDeleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Could not delete this account. Please try again.'**
  String get couldNotDeleteAccount;

  /// No description provided for @fullNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get fullNameLabel;

  /// No description provided for @ageLabel.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get ageLabel;

  /// No description provided for @occupationLabel.
  ///
  /// In en, this message translates to:
  /// **'Occupation'**
  String get occupationLabel;

  /// No description provided for @emailIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Email ID'**
  String get emailIdLabel;

  /// No description provided for @goalNotesOptional.
  ///
  /// In en, this message translates to:
  /// **'Goal / Notes (Optional)'**
  String get goalNotesOptional;

  /// No description provided for @calcPositiveAmountFirst.
  ///
  /// In en, this message translates to:
  /// **'Calculate a positive amount first.'**
  String get calcPositiveAmountFirst;

  /// No description provided for @labelCalculationTitle.
  ///
  /// In en, this message translates to:
  /// **'Label Calculation'**
  String get labelCalculationTitle;

  /// No description provided for @smartCalculatorLabel.
  ///
  /// In en, this message translates to:
  /// **'Smart Calculator'**
  String get smartCalculatorLabel;

  /// No description provided for @useInTransactionLabel.
  ///
  /// In en, this message translates to:
  /// **'Use in Transaction'**
  String get useInTransactionLabel;

  /// No description provided for @liveCurrencyExchanger.
  ///
  /// In en, this message translates to:
  /// **'Live Currency Exchanger'**
  String get liveCurrencyExchanger;

  /// No description provided for @favoriteCurrenciesLabel.
  ///
  /// In en, this message translates to:
  /// **'Favorite Currencies'**
  String get favoriteCurrenciesLabel;

  /// No description provided for @addGstLabel.
  ///
  /// In en, this message translates to:
  /// **'Add GST'**
  String get addGstLabel;

  /// No description provided for @removeGstLabel.
  ///
  /// In en, this message translates to:
  /// **'Remove GST'**
  String get removeGstLabel;

  /// No description provided for @unitConverterLabel.
  ///
  /// In en, this message translates to:
  /// **'Unit Converter'**
  String get unitConverterLabel;

  /// No description provided for @clearLabel.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearLabel;

  /// No description provided for @optionalLabelHint.
  ///
  /// In en, this message translates to:
  /// **'Optional label (e.g., Hostel rent)'**
  String get optionalLabelHint;

  /// No description provided for @calculatorModeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Calculator mode'**
  String get calculatorModeTooltip;

  /// No description provided for @refreshRatesTooltip.
  ///
  /// In en, this message translates to:
  /// **'Refresh rates'**
  String get refreshRatesTooltip;

  /// No description provided for @swapCurrenciesTooltip.
  ///
  /// In en, this message translates to:
  /// **'Swap currencies'**
  String get swapCurrenciesTooltip;

  /// No description provided for @unitLabel.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get unitLabel;

  /// No description provided for @customGstPercent.
  ///
  /// In en, this message translates to:
  /// **'Custom GST %'**
  String get customGstPercent;

  /// No description provided for @addOrEditLabelTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add or edit label'**
  String get addOrEditLabelTooltip;

  /// No description provided for @sidebarExpandTooltip.
  ///
  /// In en, this message translates to:
  /// **'Expand sidebar'**
  String get sidebarExpandTooltip;

  /// No description provided for @sidebarSmartWealthSuite.
  ///
  /// In en, this message translates to:
  /// **'SMART WEALTH SUITE'**
  String get sidebarSmartWealthSuite;

  /// No description provided for @sidebarSearchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Search anywhere in MyMoney'**
  String get sidebarSearchTooltip;

  /// No description provided for @sidebarSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search app...'**
  String get sidebarSearchHint;

  /// No description provided for @sidebarClearSearchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get sidebarClearSearchTooltip;

  /// No description provided for @sidebarTabColorsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Tab Colours & Picker'**
  String get sidebarTabColorsTooltip;

  /// No description provided for @sidebarTabColorsStudioTooltip.
  ///
  /// In en, this message translates to:
  /// **'Tab Colour Studio & Picker'**
  String get sidebarTabColorsStudioTooltip;

  /// No description provided for @sidebarTabColorsReady.
  ///
  /// In en, this message translates to:
  /// **'MyMoney • Tab Colours Ready'**
  String get sidebarTabColorsReady;

  /// No description provided for @sidebarAddTransactionTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add Transaction'**
  String get sidebarAddTransactionTooltip;

  /// No description provided for @sidebarTransferFundsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Transfer Funds'**
  String get sidebarTransferFundsTooltip;

  /// No description provided for @sidebarRecordEmergencyTooltip.
  ///
  /// In en, this message translates to:
  /// **'Record Emergency Spend'**
  String get sidebarRecordEmergencyTooltip;

  /// No description provided for @sidebarImportStatementTooltip.
  ///
  /// In en, this message translates to:
  /// **'Import Statement (PDF / Excel / CSV)'**
  String get sidebarImportStatementTooltip;

  /// No description provided for @sidebarNoLocalMatches.
  ///
  /// In en, this message translates to:
  /// **'No local matches'**
  String get sidebarNoLocalMatches;

  /// No description provided for @sidebarFullSearch.
  ///
  /// In en, this message translates to:
  /// **'Full Search'**
  String get sidebarFullSearch;

  /// No description provided for @sidebarResultsCount.
  ///
  /// In en, this message translates to:
  /// **'RESULTS ({count})'**
  String sidebarResultsCount(int count);

  /// No description provided for @sidebarExpand.
  ///
  /// In en, this message translates to:
  /// **'Expand'**
  String get sidebarExpand;

  /// No description provided for @sidebarMenu.
  ///
  /// In en, this message translates to:
  /// **'MENU'**
  String get sidebarMenu;

  /// No description provided for @sidebarWorkspaceTools.
  ///
  /// In en, this message translates to:
  /// **'WORKSPACE TOOLS'**
  String get sidebarWorkspaceTools;

  /// No description provided for @sidebarBudgetPlanner.
  ///
  /// In en, this message translates to:
  /// **'Budget Planner'**
  String get sidebarBudgetPlanner;

  /// No description provided for @sidebarRefundsInterest.
  ///
  /// In en, this message translates to:
  /// **'Refunds & Interest'**
  String get sidebarRefundsInterest;

  /// No description provided for @sidebarAutopayReminders.
  ///
  /// In en, this message translates to:
  /// **'Autopay Reminders'**
  String get sidebarAutopayReminders;

  /// No description provided for @sidebarLiveMarkets.
  ///
  /// In en, this message translates to:
  /// **'Live Markets'**
  String get sidebarLiveMarkets;

  /// No description provided for @sidebarTrashRecovery.
  ///
  /// In en, this message translates to:
  /// **'Trash & Recovery'**
  String get sidebarTrashRecovery;

  /// No description provided for @sidebarWorkspaceAccordion.
  ///
  /// In en, this message translates to:
  /// **'WORKSPACE ACCORDION'**
  String get sidebarWorkspaceAccordion;

  /// No description provided for @calculatorModeCalculator.
  ///
  /// In en, this message translates to:
  /// **'Calculator'**
  String get calculatorModeCalculator;

  /// No description provided for @calculatorModeCurrency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get calculatorModeCurrency;

  /// No description provided for @calculatorModeEmi.
  ///
  /// In en, this message translates to:
  /// **'EMI'**
  String get calculatorModeEmi;

  /// No description provided for @calculatorModeSip.
  ///
  /// In en, this message translates to:
  /// **'SIP'**
  String get calculatorModeSip;

  /// No description provided for @calculatorModeGst.
  ///
  /// In en, this message translates to:
  /// **'GST'**
  String get calculatorModeGst;

  /// No description provided for @calculatorModeSplit.
  ///
  /// In en, this message translates to:
  /// **'Split'**
  String get calculatorModeSplit;

  /// No description provided for @calculatorModeUnits.
  ///
  /// In en, this message translates to:
  /// **'Units'**
  String get calculatorModeUnits;

  /// No description provided for @calculatorModeHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get calculatorModeHistory;

  /// No description provided for @loanCalculatorLabel.
  ///
  /// In en, this message translates to:
  /// **'Loan Calculator'**
  String get loanCalculatorLabel;

  /// No description provided for @calcInvalidExpression.
  ///
  /// In en, this message translates to:
  /// **'Invalid expression'**
  String get calcInvalidExpression;

  /// No description provided for @calcErrorEmptyExpression.
  ///
  /// In en, this message translates to:
  /// **'Empty expression'**
  String get calcErrorEmptyExpression;

  /// No description provided for @calcErrorUnexpectedSyntax.
  ///
  /// In en, this message translates to:
  /// **'Unexpected syntax'**
  String get calcErrorUnexpectedSyntax;

  /// No description provided for @calcErrorMathError.
  ///
  /// In en, this message translates to:
  /// **'Math error'**
  String get calcErrorMathError;

  /// No description provided for @calcErrorInvalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Invalid number'**
  String get calcErrorInvalidNumber;

  /// No description provided for @calcErrorUnknownToken.
  ///
  /// In en, this message translates to:
  /// **'Unknown token: {token}'**
  String calcErrorUnknownToken(String token);

  /// No description provided for @calcErrorUnsupportedSymbol.
  ///
  /// In en, this message translates to:
  /// **'Unsupported symbol: {symbol}'**
  String calcErrorUnsupportedSymbol(String symbol);

  /// No description provided for @calcErrorDivisionByZero.
  ///
  /// In en, this message translates to:
  /// **'Cannot divide by zero'**
  String get calcErrorDivisionByZero;

  /// No description provided for @calcErrorIncompleteExpression.
  ///
  /// In en, this message translates to:
  /// **'Incomplete expression'**
  String get calcErrorIncompleteExpression;

  /// No description provided for @calcErrorMissingBracket.
  ///
  /// In en, this message translates to:
  /// **'Missing closing bracket'**
  String get calcErrorMissingBracket;

  /// No description provided for @calcErrorUnexpectedToken.
  ///
  /// In en, this message translates to:
  /// **'Unexpected token: {token}'**
  String calcErrorUnexpectedToken(String token);

  /// No description provided for @calcErrorUndefined.
  ///
  /// In en, this message translates to:
  /// **'Undefined'**
  String get calcErrorUndefined;

  /// No description provided for @calcErrorInvalidDomain.
  ///
  /// In en, this message translates to:
  /// **'Invalid domain'**
  String get calcErrorInvalidDomain;

  /// No description provided for @calcErrorUnknownFunction.
  ///
  /// In en, this message translates to:
  /// **'Unknown function: {name}'**
  String calcErrorUnknownFunction(String name);

  /// No description provided for @calcErrorFactorialWholeNumber.
  ///
  /// In en, this message translates to:
  /// **'Factorial needs a whole number'**
  String get calcErrorFactorialWholeNumber;

  /// No description provided for @calcErrorOverflow.
  ///
  /// In en, this message translates to:
  /// **'Overflow'**
  String get calcErrorOverflow;

  /// No description provided for @calcCopiedToClipboard.
  ///
  /// In en, this message translates to:
  /// **'Copied {amount} to clipboard.'**
  String calcCopiedToClipboard(String amount);

  /// No description provided for @calcScientificMode.
  ///
  /// In en, this message translates to:
  /// **'Scientific'**
  String get calcScientificMode;

  /// No description provided for @calcBasicMode.
  ///
  /// In en, this message translates to:
  /// **'Basic'**
  String get calcBasicMode;

  /// No description provided for @calcAmountCurrency.
  ///
  /// In en, this message translates to:
  /// **'Amount ({currency})'**
  String calcAmountCurrency(String currency);

  /// No description provided for @calcRatesUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Rates unavailable (check internet or cached base).'**
  String get calcRatesUnavailable;

  /// No description provided for @calcExchangeRate.
  ///
  /// In en, this message translates to:
  /// **'1 {from} = {rate} {to}'**
  String calcExchangeRate(String from, String rate, String to);

  /// No description provided for @calcCurrencyRateDelta.
  ///
  /// In en, this message translates to:
  /// **'{percent}% ({absolute} {currency}) · {days}D'**
  String calcCurrencyRateDelta(
    String percent,
    String absolute,
    String currency,
    int days,
  );

  /// No description provided for @calcLastUpdated.
  ///
  /// In en, this message translates to:
  /// **'Last updated: {date} · {source}'**
  String calcLastUpdated(String date, String source);

  /// No description provided for @calcOfflineCache.
  ///
  /// In en, this message translates to:
  /// **'Offline cache'**
  String get calcOfflineCache;

  /// No description provided for @calcLiveViaFrankfurter.
  ///
  /// In en, this message translates to:
  /// **'Live via Frankfurter'**
  String get calcLiveViaFrankfurter;

  /// No description provided for @calcConvertedTitle.
  ///
  /// In en, this message translates to:
  /// **'Converted {amount} {currency}'**
  String calcConvertedTitle(String amount, String currency);

  /// No description provided for @calcDailyPayment.
  ///
  /// In en, this message translates to:
  /// **'Daily Payment'**
  String get calcDailyPayment;

  /// No description provided for @calcWeeklyPayment.
  ///
  /// In en, this message translates to:
  /// **'Weekly Payment'**
  String get calcWeeklyPayment;

  /// No description provided for @calcMonthlyEmi.
  ///
  /// In en, this message translates to:
  /// **'Monthly EMI'**
  String get calcMonthlyEmi;

  /// No description provided for @calcYearlyPayment.
  ///
  /// In en, this message translates to:
  /// **'Yearly Payment'**
  String get calcYearlyPayment;

  /// No description provided for @calcEmiLoanCalculator.
  ///
  /// In en, this message translates to:
  /// **'EMI / Loan Calculator'**
  String get calcEmiLoanCalculator;

  /// No description provided for @calcLoanPrincipal.
  ///
  /// In en, this message translates to:
  /// **'Loan Principal ({currency})'**
  String calcLoanPrincipal(String currency);

  /// No description provided for @calcAnnualInterestRate.
  ///
  /// In en, this message translates to:
  /// **'Annual Interest Rate (%)'**
  String get calcAnnualInterestRate;

  /// No description provided for @calcTenure.
  ///
  /// In en, this message translates to:
  /// **'Tenure ({unit})'**
  String calcTenure(String unit);

  /// No description provided for @calcTotalInterest.
  ///
  /// In en, this message translates to:
  /// **'Total Interest'**
  String get calcTotalInterest;

  /// No description provided for @calcTotalPayment.
  ///
  /// In en, this message translates to:
  /// **'Total Payment'**
  String get calcTotalPayment;

  /// No description provided for @calcUseInTransaction.
  ///
  /// In en, this message translates to:
  /// **'Use {label} in Transaction'**
  String calcUseInTransaction(String label);

  /// No description provided for @calcLoanTitle.
  ///
  /// In en, this message translates to:
  /// **'Loan {label}'**
  String calcLoanTitle(String label);

  /// No description provided for @calcSipCompoundCalculator.
  ///
  /// In en, this message translates to:
  /// **'SIP / Compound Calculator'**
  String get calcSipCompoundCalculator;

  /// No description provided for @calcMonthlyInvestment.
  ///
  /// In en, this message translates to:
  /// **'Monthly Investment ({currency})'**
  String calcMonthlyInvestment(String currency);

  /// No description provided for @calcExpectedAnnualReturn.
  ///
  /// In en, this message translates to:
  /// **'Expected Annual Return (%)'**
  String get calcExpectedAnnualReturn;

  /// No description provided for @calcTimePeriod.
  ///
  /// In en, this message translates to:
  /// **'Time Period ({unit})'**
  String calcTimePeriod(String unit);

  /// No description provided for @calcTotalInvested.
  ///
  /// In en, this message translates to:
  /// **'Total Invested'**
  String get calcTotalInvested;

  /// No description provided for @calcEstimatedReturns.
  ///
  /// In en, this message translates to:
  /// **'Est. Returns'**
  String get calcEstimatedReturns;

  /// No description provided for @calcEstimatedValue.
  ///
  /// In en, this message translates to:
  /// **'Estimated Value'**
  String get calcEstimatedValue;

  /// No description provided for @calcUseMonthlySipInTransaction.
  ///
  /// In en, this message translates to:
  /// **'Use Monthly SIP in Transaction'**
  String get calcUseMonthlySipInTransaction;

  /// No description provided for @calcMonthlySipTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly SIP'**
  String get calcMonthlySipTitle;

  /// No description provided for @calcGstStackedDiscount.
  ///
  /// In en, this message translates to:
  /// **'GST & Stacked Discount'**
  String get calcGstStackedDiscount;

  /// No description provided for @calcGstRateExamples.
  ///
  /// In en, this message translates to:
  /// **'e.g., 0.25, 2.5, 3, 7.5'**
  String get calcGstRateExamples;

  /// No description provided for @calcDiscountNumber.
  ///
  /// In en, this message translates to:
  /// **'Discount {count} (%)'**
  String calcDiscountNumber(int count);

  /// No description provided for @calcTaxableValue.
  ///
  /// In en, this message translates to:
  /// **'Taxable Value'**
  String get calcTaxableValue;

  /// No description provided for @calcGstAtRate.
  ///
  /// In en, this message translates to:
  /// **'GST ({rate}%)'**
  String calcGstAtRate(String rate);

  /// No description provided for @calcFinalTotal.
  ///
  /// In en, this message translates to:
  /// **'Final Total'**
  String get calcFinalTotal;

  /// No description provided for @calcUseTotalInTransaction.
  ///
  /// In en, this message translates to:
  /// **'Use Total in Transaction'**
  String get calcUseTotalInTransaction;

  /// No description provided for @calcPurchaseIncludingGst.
  ///
  /// In en, this message translates to:
  /// **'Purchase (incl. GST)'**
  String get calcPurchaseIncludingGst;

  /// No description provided for @calcSplitBillTip.
  ///
  /// In en, this message translates to:
  /// **'Split Bill & Tip'**
  String get calcSplitBillTip;

  /// No description provided for @calcPeopleLabel.
  ///
  /// In en, this message translates to:
  /// **'People: '**
  String get calcPeopleLabel;

  /// No description provided for @calcNoTip.
  ///
  /// In en, this message translates to:
  /// **'No tip'**
  String get calcNoTip;

  /// No description provided for @calcTipPercent.
  ///
  /// In en, this message translates to:
  /// **'+{percent}% tip'**
  String calcTipPercent(int percent);

  /// No description provided for @calcTotalBill.
  ///
  /// In en, this message translates to:
  /// **'Total Bill ({currency})'**
  String calcTotalBill(String currency);

  /// No description provided for @calcTipAmount.
  ///
  /// In en, this message translates to:
  /// **'Tip Amount'**
  String get calcTipAmount;

  /// No description provided for @calcGrandTotal.
  ///
  /// In en, this message translates to:
  /// **'Grand Total'**
  String get calcGrandTotal;

  /// No description provided for @calcPerPerson.
  ///
  /// In en, this message translates to:
  /// **'Per Person'**
  String get calcPerPerson;

  /// No description provided for @calcAddMyShare.
  ///
  /// In en, this message translates to:
  /// **'Add my share'**
  String get calcAddMyShare;

  /// No description provided for @calcSplitBillShareTitle.
  ///
  /// In en, this message translates to:
  /// **'Split bill share'**
  String get calcSplitBillShareTitle;

  /// No description provided for @calcValueLabel.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get calcValueLabel;

  /// No description provided for @calcHistoryEmptyState.
  ///
  /// In en, this message translates to:
  /// **'Your saved calculations will appear here. Press = in the Calculator tab to save entries with optional labels.'**
  String get calcHistoryEmptyState;

  /// No description provided for @calcHistoryTapeCount.
  ///
  /// In en, this message translates to:
  /// **'Smart History Tape ({count})'**
  String calcHistoryTapeCount(int count);

  /// No description provided for @calcUnitCategoryLength.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get calcUnitCategoryLength;

  /// No description provided for @calcUnitCategoryWeight.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get calcUnitCategoryWeight;

  /// No description provided for @calcUnitCategoryArea.
  ///
  /// In en, this message translates to:
  /// **'Area'**
  String get calcUnitCategoryArea;

  /// No description provided for @calcUnitCategoryData.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get calcUnitCategoryData;

  /// No description provided for @calcUnitCategoryTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get calcUnitCategoryTime;

  /// No description provided for @calcUnitCategoryTemperature.
  ///
  /// In en, this message translates to:
  /// **'Temperature'**
  String get calcUnitCategoryTemperature;

  /// No description provided for @durationDays.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get durationDays;

  /// No description provided for @durationWeeks.
  ///
  /// In en, this message translates to:
  /// **'Weeks'**
  String get durationWeeks;

  /// No description provided for @durationMonths.
  ///
  /// In en, this message translates to:
  /// **'Months'**
  String get durationMonths;

  /// No description provided for @durationYears.
  ///
  /// In en, this message translates to:
  /// **'Years'**
  String get durationYears;

  /// No description provided for @calcUnitMillimeter.
  ///
  /// In en, this message translates to:
  /// **'Millimeter'**
  String get calcUnitMillimeter;

  /// No description provided for @calcUnitCentimeter.
  ///
  /// In en, this message translates to:
  /// **'Centimeter'**
  String get calcUnitCentimeter;

  /// No description provided for @calcUnitMeter.
  ///
  /// In en, this message translates to:
  /// **'Meter'**
  String get calcUnitMeter;

  /// No description provided for @calcUnitKilometer.
  ///
  /// In en, this message translates to:
  /// **'Kilometer'**
  String get calcUnitKilometer;

  /// No description provided for @calcUnitInch.
  ///
  /// In en, this message translates to:
  /// **'Inch'**
  String get calcUnitInch;

  /// No description provided for @calcUnitFoot.
  ///
  /// In en, this message translates to:
  /// **'Foot'**
  String get calcUnitFoot;

  /// No description provided for @calcUnitYard.
  ///
  /// In en, this message translates to:
  /// **'Yard'**
  String get calcUnitYard;

  /// No description provided for @calcUnitMile.
  ///
  /// In en, this message translates to:
  /// **'Mile'**
  String get calcUnitMile;

  /// No description provided for @calcUnitMilligram.
  ///
  /// In en, this message translates to:
  /// **'Milligram'**
  String get calcUnitMilligram;

  /// No description provided for @calcUnitGram.
  ///
  /// In en, this message translates to:
  /// **'Gram'**
  String get calcUnitGram;

  /// No description provided for @calcUnitKilogram.
  ///
  /// In en, this message translates to:
  /// **'Kilogram'**
  String get calcUnitKilogram;

  /// No description provided for @calcUnitMetricTon.
  ///
  /// In en, this message translates to:
  /// **'Metric Ton'**
  String get calcUnitMetricTon;

  /// No description provided for @calcUnitOunce.
  ///
  /// In en, this message translates to:
  /// **'Ounce'**
  String get calcUnitOunce;

  /// No description provided for @calcUnitPound.
  ///
  /// In en, this message translates to:
  /// **'Pound'**
  String get calcUnitPound;

  /// No description provided for @calcUnitSquareMeter.
  ///
  /// In en, this message translates to:
  /// **'Square Meter'**
  String get calcUnitSquareMeter;

  /// No description provided for @calcUnitSquareFoot.
  ///
  /// In en, this message translates to:
  /// **'Square Foot'**
  String get calcUnitSquareFoot;

  /// No description provided for @calcUnitSquareKm.
  ///
  /// In en, this message translates to:
  /// **'Square Km'**
  String get calcUnitSquareKm;

  /// No description provided for @calcUnitAcre.
  ///
  /// In en, this message translates to:
  /// **'Acre'**
  String get calcUnitAcre;

  /// No description provided for @calcUnitHectare.
  ///
  /// In en, this message translates to:
  /// **'Hectare'**
  String get calcUnitHectare;

  /// No description provided for @calcUnitByte.
  ///
  /// In en, this message translates to:
  /// **'Byte'**
  String get calcUnitByte;

  /// No description provided for @calcUnitKilobyte.
  ///
  /// In en, this message translates to:
  /// **'Kilobyte'**
  String get calcUnitKilobyte;

  /// No description provided for @calcUnitMegabyte.
  ///
  /// In en, this message translates to:
  /// **'Megabyte'**
  String get calcUnitMegabyte;

  /// No description provided for @calcUnitGigabyte.
  ///
  /// In en, this message translates to:
  /// **'Gigabyte'**
  String get calcUnitGigabyte;

  /// No description provided for @calcUnitTerabyte.
  ///
  /// In en, this message translates to:
  /// **'Terabyte'**
  String get calcUnitTerabyte;

  /// No description provided for @calcUnitSecond.
  ///
  /// In en, this message translates to:
  /// **'Second'**
  String get calcUnitSecond;

  /// No description provided for @calcUnitMinute.
  ///
  /// In en, this message translates to:
  /// **'Minute'**
  String get calcUnitMinute;

  /// No description provided for @calcUnitHour.
  ///
  /// In en, this message translates to:
  /// **'Hour'**
  String get calcUnitHour;

  /// No description provided for @calcUnitCelsius.
  ///
  /// In en, this message translates to:
  /// **'Celsius'**
  String get calcUnitCelsius;

  /// No description provided for @calcUnitFahrenheit.
  ///
  /// In en, this message translates to:
  /// **'Fahrenheit'**
  String get calcUnitFahrenheit;

  /// No description provided for @calcUnitKelvin.
  ///
  /// In en, this message translates to:
  /// **'Kelvin'**
  String get calcUnitKelvin;

  /// No description provided for @accountAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add another account'**
  String get accountAddTitle;

  /// No description provided for @accountAddDescription.
  ///
  /// In en, this message translates to:
  /// **'Switch between your personal money profiles without losing your current session or data.'**
  String get accountAddDescription;

  /// No description provided for @accountAddExistingTitle.
  ///
  /// In en, this message translates to:
  /// **'Add existing account'**
  String get accountAddExistingTitle;

  /// No description provided for @accountAddExistingDescription.
  ///
  /// In en, this message translates to:
  /// **'Sign in to another profile and keep this session active'**
  String get accountAddExistingDescription;

  /// No description provided for @accountCreateNewTitle.
  ///
  /// In en, this message translates to:
  /// **'Create a new account'**
  String get accountCreateNewTitle;

  /// No description provided for @accountCreateNewDescription.
  ///
  /// In en, this message translates to:
  /// **'Set up a fresh profile with private data and email verification'**
  String get accountCreateNewDescription;

  /// No description provided for @accountLogoutQuestion.
  ///
  /// In en, this message translates to:
  /// **'Log out of @{username}?'**
  String accountLogoutQuestion(String username);

  /// No description provided for @accountLogoutDescription.
  ///
  /// In en, this message translates to:
  /// **'Your financial records, investments, balances, and custom theme will stay safely saved in your personal account folder. You can sign back in anytime to resume right where you left off.'**
  String get accountLogoutDescription;

  /// No description provided for @accountSwitchTo.
  ///
  /// In en, this message translates to:
  /// **'Switch to @{username}'**
  String accountSwitchTo(String username);

  /// No description provided for @accountUnlockTitle.
  ///
  /// In en, this message translates to:
  /// **'Unlock @{username}'**
  String accountUnlockTitle(String username);

  /// No description provided for @accountUnlockDescription.
  ///
  /// In en, this message translates to:
  /// **'Enter the password for this account to switch safely.'**
  String get accountUnlockDescription;

  /// No description provided for @accountPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get accountPasswordLabel;

  /// No description provided for @accountShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get accountShowPassword;

  /// No description provided for @accountHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get accountHidePassword;

  /// No description provided for @accountSwitchFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not switch accounts: {error}'**
  String accountSwitchFailed(String error);

  /// No description provided for @accountUnlocking.
  ///
  /// In en, this message translates to:
  /// **'Unlocking...'**
  String get accountUnlocking;

  /// No description provided for @accountUnlockButton.
  ///
  /// In en, this message translates to:
  /// **'Unlock Account'**
  String get accountUnlockButton;

  /// No description provided for @accountDeleteQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete @{username}?'**
  String accountDeleteQuestion(String username);

  /// No description provided for @accountDeleteDescription.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes ONLY this user profile, saved preferences, and dedicated account vault folder. Other accounts on this device will not be affected. This cannot be undone.'**
  String get accountDeleteDescription;

  /// No description provided for @accountDeleteConfirmationHint.
  ///
  /// In en, this message translates to:
  /// **'Type DELETE or {username}'**
  String accountDeleteConfirmationHint(String username);

  /// No description provided for @accountReenterPassword.
  ///
  /// In en, this message translates to:
  /// **'Re-enter your Password'**
  String get accountReenterPassword;

  /// No description provided for @accountDeletePermanently.
  ///
  /// In en, this message translates to:
  /// **'Delete Permanently'**
  String get accountDeletePermanently;

  /// No description provided for @noExactMatchesMyMoney.
  ///
  /// In en, this message translates to:
  /// **'No exact matches in MyMoney.'**
  String get noExactMatchesMyMoney;

  /// No description provided for @globalSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search transactions, stocks, budgets, refunds, themes...'**
  String get globalSearchHint;

  /// No description provided for @clearSearchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearchTooltip;

  /// No description provided for @iLentLabel.
  ///
  /// In en, this message translates to:
  /// **'I Lent'**
  String get iLentLabel;

  /// No description provided for @iBorrowedLabel.
  ///
  /// In en, this message translates to:
  /// **'I Borrowed'**
  String get iBorrowedLabel;

  /// No description provided for @noInterestLabel.
  ///
  /// In en, this message translates to:
  /// **'No Interest'**
  String get noInterestLabel;

  /// No description provided for @simpleInterestLabel.
  ///
  /// In en, this message translates to:
  /// **'Simple Interest'**
  String get simpleInterestLabel;

  /// No description provided for @compoundInterestAnnual.
  ///
  /// In en, this message translates to:
  /// **'Compound Interest (Annual)'**
  String get compoundInterestAnnual;

  /// No description provided for @remindBeforeDueDate.
  ///
  /// In en, this message translates to:
  /// **'Remind me before due date:'**
  String get remindBeforeDueDate;

  /// No description provided for @recordLabel.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get recordLabel;

  /// No description provided for @newIouLabel.
  ///
  /// In en, this message translates to:
  /// **'New IOU'**
  String get newIouLabel;

  /// No description provided for @noLentBorrowedYet.
  ///
  /// In en, this message translates to:
  /// **'No Lent or Borrowed entries yet'**
  String get noLentBorrowedYet;

  /// No description provided for @repayLabel.
  ///
  /// In en, this message translates to:
  /// **'Repay'**
  String get repayLabel;

  /// No description provided for @loanAmortizationTitle.
  ///
  /// In en, this message translates to:
  /// **'Local Loan Amortization Calculator'**
  String get loanAmortizationTitle;

  /// No description provided for @paymentCol.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get paymentCol;

  /// No description provided for @principalCol.
  ///
  /// In en, this message translates to:
  /// **'Principal'**
  String get principalCol;

  /// No description provided for @interestCol.
  ///
  /// In en, this message translates to:
  /// **'Interest'**
  String get interestCol;

  /// No description provided for @balanceCol.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get balanceCol;

  /// No description provided for @personCounterpartyLabel.
  ///
  /// In en, this message translates to:
  /// **'Person / Counterparty'**
  String get personCounterpartyLabel;

  /// No description provided for @personNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Rahul Sharma'**
  String get personNameHint;

  /// No description provided for @principalAmountInr.
  ///
  /// In en, this message translates to:
  /// **'Principal Amount (₹)'**
  String get principalAmountInr;

  /// No description provided for @interestTypeOptional.
  ///
  /// In en, this message translates to:
  /// **'Interest Type (Optional)'**
  String get interestTypeOptional;

  /// No description provided for @clearDueDateTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear due date'**
  String get clearDueDateTooltip;

  /// No description provided for @customReminderDaysLabel.
  ///
  /// In en, this message translates to:
  /// **'Custom reminder days before due date'**
  String get customReminderDaysLabel;

  /// No description provided for @notesOptionalLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes (Optional)'**
  String get notesOptionalLabel;

  /// No description provided for @repaymentAmountInr.
  ///
  /// In en, this message translates to:
  /// **'Repayment Amount (₹)'**
  String get repaymentAmountInr;

  /// No description provided for @deleteEntryTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete entry'**
  String get deleteEntryTooltip;

  /// No description provided for @loanPrincipalInr.
  ///
  /// In en, this message translates to:
  /// **'Loan Principal (₹)'**
  String get loanPrincipalInr;

  /// No description provided for @annualRatePercent.
  ///
  /// In en, this message translates to:
  /// **'Annual Rate (%)'**
  String get annualRatePercent;

  /// No description provided for @widgetStyleSavedSynced.
  ///
  /// In en, this message translates to:
  /// **'Widget style saved and synced.'**
  String get widgetStyleSavedSynced;

  /// No description provided for @galleryImageSelected.
  ///
  /// In en, this message translates to:
  /// **'Gallery image selected. Preview updated for this session.'**
  String get galleryImageSelected;

  /// No description provided for @couldNotOpenGallery.
  ///
  /// In en, this message translates to:
  /// **'Could not open the photo gallery.'**
  String get couldNotOpenGallery;

  /// No description provided for @keepOneMarketSymbol.
  ///
  /// In en, this message translates to:
  /// **'Keep at least 1 market symbol selected.'**
  String get keepOneMarketSymbol;

  /// No description provided for @maxFourMarketSymbols.
  ///
  /// In en, this message translates to:
  /// **'Widgets display up to 4 market symbols.'**
  String get maxFourMarketSymbols;

  /// No description provided for @widgetsRefreshedLatest.
  ///
  /// In en, this message translates to:
  /// **'Widgets refreshed with latest data.'**
  String get widgetsRefreshedLatest;

  /// No description provided for @addToIosHomeScreen.
  ///
  /// In en, this message translates to:
  /// **'Add to iOS Home Screen'**
  String get addToIosHomeScreen;

  /// No description provided for @iosPinRestrictionNotice.
  ///
  /// In en, this message translates to:
  /// **'Apple restricts apps from pinning widgets automatically. Follow these 3 quick steps:'**
  String get iosPinRestrictionNotice;

  /// No description provided for @quickBalanceWidgetName.
  ///
  /// In en, this message translates to:
  /// **'Quick Balance (Cash + Card + UPI)'**
  String get quickBalanceWidgetName;

  /// No description provided for @monthlySummaryWidgetName.
  ///
  /// In en, this message translates to:
  /// **'Monthly Summary'**
  String get monthlySummaryWidgetName;

  /// No description provided for @liveMarketRatesWidgetName.
  ///
  /// In en, this message translates to:
  /// **'Live Market Rates'**
  String get liveMarketRatesWidgetName;

  /// No description provided for @customizeAppearanceDesc.
  ///
  /// In en, this message translates to:
  /// **'Pick colors, background style, and what appears on your home-screen widgets.'**
  String get customizeAppearanceDesc;

  /// No description provided for @colorThemeLabel.
  ///
  /// In en, this message translates to:
  /// **'Color Theme'**
  String get colorThemeLabel;

  /// No description provided for @visualBackgroundLabel.
  ///
  /// In en, this message translates to:
  /// **'Visual Background'**
  String get visualBackgroundLabel;

  /// No description provided for @galleryPhotoLabel.
  ///
  /// In en, this message translates to:
  /// **'Gallery Photo'**
  String get galleryPhotoLabel;

  /// No description provided for @hideBalanceByDefault.
  ///
  /// In en, this message translates to:
  /// **'Hide balance by default'**
  String get hideBalanceByDefault;

  /// No description provided for @hideBalanceByDefaultHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the eye icon right on the widget to reveal or hide'**
  String get hideBalanceByDefaultHint;

  /// No description provided for @showMonthlySummaryLabel.
  ///
  /// In en, this message translates to:
  /// **'Show monthly summary'**
  String get showMonthlySummaryLabel;

  /// No description provided for @showQuickActionButtons.
  ///
  /// In en, this message translates to:
  /// **'Show quick action buttons'**
  String get showQuickActionButtons;

  /// No description provided for @liveWidgetPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'MyMoney Live Widget Preview'**
  String get liveWidgetPreviewTitle;

  /// No description provided for @totalBalanceBreakdownLabel.
  ///
  /// In en, this message translates to:
  /// **'Total Balance (Cash + Card + UPI)'**
  String get totalBalanceBreakdownLabel;

  /// No description provided for @includedAcrossPlatforms.
  ///
  /// In en, this message translates to:
  /// **'Included Across Platforms'**
  String get includedAcrossPlatforms;

  /// No description provided for @widgetTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Widget Type'**
  String get widgetTypeLabel;

  /// No description provided for @chartCacheReadError.
  ///
  /// In en, this message translates to:
  /// **'Could not read saved chart data: {error}'**
  String chartCacheReadError(String error);

  /// No description provided for @marketTickerAlreadyTracked.
  ///
  /// In en, this message translates to:
  /// **'{ticker} is already in your list.'**
  String marketTickerAlreadyTracked(String ticker);

  /// No description provided for @marketAddInstrumentError.
  ///
  /// In en, this message translates to:
  /// **'Could not add {instrument}: {error}'**
  String marketAddInstrumentError(String instrument, String error);

  /// No description provided for @marketProviderServerError.
  ///
  /// In en, this message translates to:
  /// **'Data provider returned HTTP 500. Showing saved data; try refresh later.'**
  String get marketProviderServerError;

  /// No description provided for @marketProviderUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Data provider temporarily unavailable. Showing saved data; try again later.'**
  String get marketProviderUnavailable;

  /// No description provided for @marketProviderRefreshError.
  ///
  /// In en, this message translates to:
  /// **'Could not refresh the provider. Showing saved data where available. {error}'**
  String marketProviderRefreshError(String error);

  /// No description provided for @marketAllInRange.
  ///
  /// In en, this message translates to:
  /// **'All in range'**
  String get marketAllInRange;

  /// No description provided for @marketLastBars.
  ///
  /// In en, this message translates to:
  /// **'Last {count}'**
  String marketLastBars(int count);

  /// No description provided for @refundPreviewDaysBlocked.
  ///
  /// In en, this message translates to:
  /// **'Live Opportunity Cost Preview ({count} days blocked)'**
  String refundPreviewDaysBlocked(int count);

  /// No description provided for @refundPreviewInterestAndExpected.
  ///
  /// In en, this message translates to:
  /// **'Est. bank interest: {interest} • Final expected: {expected}'**
  String refundPreviewInterestAndExpected(String interest, String expected);

  /// No description provided for @refundDeleteError.
  ///
  /// In en, this message translates to:
  /// **'Could not delete refund entry: {error}'**
  String refundDeleteError(String error);

  /// No description provided for @refundRestoreError.
  ///
  /// In en, this message translates to:
  /// **'Could not restore refund entry: {error}'**
  String refundRestoreError(String error);

  /// No description provided for @refundFilterAllCount.
  ///
  /// In en, this message translates to:
  /// **'All ({count})'**
  String refundFilterAllCount(int count);

  /// No description provided for @refundFilterDuplicatesCount.
  ///
  /// In en, this message translates to:
  /// **'Duplicates ({count})'**
  String refundFilterDuplicatesCount(int count);

  /// No description provided for @refundFilterPendingCount.
  ///
  /// In en, this message translates to:
  /// **'Pending ({count})'**
  String refundFilterPendingCount(int count);

  /// No description provided for @refundFilterReceivedCount.
  ///
  /// In en, this message translates to:
  /// **'Received ({count})'**
  String refundFilterReceivedCount(int count);

  /// No description provided for @refundFilterOverdueCount.
  ///
  /// In en, this message translates to:
  /// **'Overdue ({count})'**
  String refundFilterOverdueCount(int count);

  /// No description provided for @refundUndoDeleted.
  ///
  /// In en, this message translates to:
  /// **'\"{source}\" deleted'**
  String refundUndoDeleted(String source);

  /// No description provided for @statementHistogramBins.
  ///
  /// In en, this message translates to:
  /// **'{count} bins'**
  String statementHistogramBins(int count);

  /// No description provided for @statementTopMerchants.
  ///
  /// In en, this message translates to:
  /// **'Top {count}'**
  String statementTopMerchants(int count);

  /// No description provided for @statementPdfOpened.
  ///
  /// In en, this message translates to:
  /// **'Opened {name} in system PDF viewer'**
  String statementPdfOpened(String name);

  /// No description provided for @statementPdfSaved.
  ///
  /// In en, this message translates to:
  /// **'PDF report saved: {location}'**
  String statementPdfSaved(String location);

  /// No description provided for @statementPdfExportError.
  ///
  /// In en, this message translates to:
  /// **'Could not export PDF: {error}'**
  String statementPdfExportError(String error);

  /// No description provided for @transactionSaveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save transaction: {error}'**
  String transactionSaveError(String error);

  /// No description provided for @transferSaveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save transfer: {error}'**
  String transferSaveError(String error);

  /// No description provided for @emergencyPaymentSaveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save emergency payment: {error}'**
  String emergencyPaymentSaveError(String error);

  /// No description provided for @transferCompleteError.
  ///
  /// In en, this message translates to:
  /// **'Could not complete transfer: {error}'**
  String transferCompleteError(String error);

  /// No description provided for @emergencyConfirmDetails.
  ///
  /// In en, this message translates to:
  /// **'{action} ₹{amount} as an emergency payment?\n\nReason: {reason}'**
  String emergencyConfirmDetails(String action, String amount, String reason);

  /// No description provided for @investmentNoActiveAccount.
  ///
  /// In en, this message translates to:
  /// **'No active money account was found.'**
  String get investmentNoActiveAccount;

  /// No description provided for @investmentCouldNotLoad.
  ///
  /// In en, this message translates to:
  /// **'Could not load investment data.'**
  String get investmentCouldNotLoad;

  /// No description provided for @clearInvestmentSearchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear investment search'**
  String get clearInvestmentSearchTooltip;

  /// No description provided for @portfolioCostValueTitle.
  ///
  /// In en, this message translates to:
  /// **'Portfolio Cost vs Value'**
  String get portfolioCostValueTitle;

  /// No description provided for @portfolioCostValueSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Compare invested cost and latest value per asset • Zoomable'**
  String get portfolioCostValueSubtitle;

  /// No description provided for @moveToTrashTooltip.
  ///
  /// In en, this message translates to:
  /// **'Move to Trash'**
  String get moveToTrashTooltip;

  /// No description provided for @assetTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Asset type'**
  String get assetTypeLabel;

  /// No description provided for @goldPurityLabel.
  ///
  /// In en, this message translates to:
  /// **'Gold purity'**
  String get goldPurityLabel;

  /// No description provided for @selectHoldingLabel.
  ///
  /// In en, this message translates to:
  /// **'Select holding'**
  String get selectHoldingLabel;

  /// No description provided for @schemeOrFundNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Scheme / Mutual Fund name'**
  String get schemeOrFundNameLabel;

  /// No description provided for @assetNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Asset name'**
  String get assetNameLabel;

  /// No description provided for @stockSymbolLabel.
  ///
  /// In en, this message translates to:
  /// **'Stock symbol (Groww live & historical)'**
  String get stockSymbolLabel;

  /// No description provided for @mfSchemeCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'AMFI scheme code (optional)'**
  String get mfSchemeCodeLabel;

  /// No description provided for @etfTickerSymbolLabel.
  ///
  /// In en, this message translates to:
  /// **'ETF / Ticker symbol (optional)'**
  String get etfTickerSymbolLabel;

  /// No description provided for @optionalSymbolLabel.
  ///
  /// In en, this message translates to:
  /// **'Symbol (optional)'**
  String get optionalSymbolLabel;

  /// No description provided for @quantityUnitLabel.
  ///
  /// In en, this message translates to:
  /// **'Quantity unit'**
  String get quantityUnitLabel;

  /// No description provided for @gramUnit.
  ///
  /// In en, this message translates to:
  /// **'Gram'**
  String get gramUnit;

  /// No description provided for @kilogramUnit.
  ///
  /// In en, this message translates to:
  /// **'Kilogram'**
  String get kilogramUnit;

  /// No description provided for @shareUnit.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get shareUnit;

  /// No description provided for @genericUnit.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get genericUnit;

  /// No description provided for @amountInvestedLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount invested (₹)'**
  String get amountInvestedLabel;

  /// No description provided for @quantityLabel.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get quantityLabel;

  /// No description provided for @validRateError.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid rate'**
  String get validRateError;

  /// No description provided for @moneyAccountLabel.
  ///
  /// In en, this message translates to:
  /// **'Money account'**
  String get moneyAccountLabel;

  /// No description provided for @transactionDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Transaction date'**
  String get transactionDateLabel;

  /// No description provided for @confirmSaleLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm Sale'**
  String get confirmSaleLabel;

  /// No description provided for @confirmPurchaseLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm Purchase'**
  String get confirmPurchaseLabel;

  /// No description provided for @investmentRefreshMarketPrices.
  ///
  /// In en, this message translates to:
  /// **'Refresh saved market prices'**
  String get investmentRefreshMarketPrices;

  /// No description provided for @investmentRefreshSuccess.
  ///
  /// In en, this message translates to:
  /// **'Market prices refreshed successfully.'**
  String get investmentRefreshSuccess;

  /// No description provided for @investmentRefreshFallback.
  ///
  /// In en, this message translates to:
  /// **'Could not refresh now. Showing the last saved market prices.'**
  String get investmentRefreshFallback;

  /// No description provided for @autopayScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Auto-Debit Alerts'**
  String get autopayScreenTitle;

  /// No description provided for @autopayScreenSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Track autopay dates & receive balance maintenance reminders ahead of each debit.'**
  String get autopayScreenSubtitle;

  /// No description provided for @autopayAddButton.
  ///
  /// In en, this message translates to:
  /// **'Add Autopay'**
  String get autopayAddButton;

  /// No description provided for @autopayEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No Auto-Debit Mandates'**
  String get autopayEmptyTitle;

  /// No description provided for @autopayEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Add subscriptions, SIPs, EMIs, or card autopays and choose 1 day, 2 days, or custom days advance alerts.'**
  String get autopayEmptyHint;

  /// No description provided for @autopayRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get autopayRetry;

  /// No description provided for @feedbackNoExactMatches.
  ///
  /// In en, this message translates to:
  /// **'No exact matches in MyMoney.'**
  String get feedbackNoExactMatches;

  /// No description provided for @refundLoadError.
  ///
  /// In en, this message translates to:
  /// **'Failed to load refund records: {error}'**
  String refundLoadError(String error);

  /// No description provided for @marketStocksSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Groww Live Stocks (NSE/BSE) • {symbol}'**
  String marketStocksSubtitle(String symbol);

  /// No description provided for @marketEtfsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Groww Live ETFs • {symbol} • ₹/unit'**
  String marketEtfsSubtitle(String symbol);

  /// No description provided for @marketCopperSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{source} + Frankfurter USD/INR • ₹/kg'**
  String marketCopperSubtitle(String source);

  /// No description provided for @marketDefaultSubtitle.
  ///
  /// In en, this message translates to:
  /// **'TrackLivePrice + Dharun IBJA daily benchmark • ₹/gram'**
  String get marketDefaultSubtitle;

  /// No description provided for @searchHomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Home Overview'**
  String get searchHomeTitle;

  /// No description provided for @searchHomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Total balance, monthly income/expense, and quick actions'**
  String get searchHomeSubtitle;

  /// No description provided for @searchTransactionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Transactions & Filters'**
  String get searchTransactionsTitle;

  /// No description provided for @searchTransactionsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Search all entries, filter by amount, card, category or date'**
  String get searchTransactionsSubtitle;

  /// No description provided for @searchAnalysisTitle.
  ///
  /// In en, this message translates to:
  /// **'Analysis & Insights'**
  String get searchAnalysisTitle;

  /// No description provided for @searchAnalysisSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Bar, line, pie, histogram charts & card/account breakdown'**
  String get searchAnalysisSubtitle;

  /// No description provided for @searchBudgetsTitle.
  ///
  /// In en, this message translates to:
  /// **'Budgets'**
  String get searchBudgetsTitle;

  /// No description provided for @searchBudgetsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Spending limits and monthly budget tracking'**
  String get searchBudgetsSubtitle;

  /// No description provided for @searchEmergencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency Payments'**
  String get searchEmergencyTitle;

  /// No description provided for @searchEmergencySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Urgent expenses excluded from regular budgets'**
  String get searchEmergencySubtitle;

  /// No description provided for @searchRefundsTitle.
  ///
  /// In en, this message translates to:
  /// **'Refund Tracker'**
  String get searchRefundsTitle;

  /// No description provided for @searchRefundsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Blocked refunds, days held, bank interest & shortfall math'**
  String get searchRefundsSubtitle;

  /// No description provided for @searchAutopayTitle.
  ///
  /// In en, this message translates to:
  /// **'Auto-Debit Alerts (Autopay)'**
  String get searchAutopayTitle;

  /// No description provided for @searchAutopaySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Recurring mandates & minimum balance reminders'**
  String get searchAutopaySubtitle;

  /// No description provided for @searchPortfolioTitle.
  ///
  /// In en, this message translates to:
  /// **'Investment Portfolio'**
  String get searchPortfolioTitle;

  /// No description provided for @searchPortfolioSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Holdings, Gold, Silver, Stocks, Mutual Funds & Buy/Sell'**
  String get searchPortfolioSubtitle;

  /// No description provided for @searchMarketsTitle.
  ///
  /// In en, this message translates to:
  /// **'Market Watch & Live Charts'**
  String get searchMarketsTitle;

  /// No description provided for @searchMarketsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Live Gold, Silver, Copper, Scrap, ETFs & Groww Stock candles'**
  String get searchMarketsSubtitle;

  /// No description provided for @searchBullionTitle.
  ///
  /// In en, this message translates to:
  /// **'Gold & Silver Live Rates'**
  String get searchBullionTitle;

  /// No description provided for @searchBullionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Market Watch • Indian bullion & historical graphs'**
  String get searchBullionSubtitle;

  /// No description provided for @searchCopperTitle.
  ///
  /// In en, this message translates to:
  /// **'Physical Copper & Scrap'**
  String get searchCopperTitle;

  /// No description provided for @searchCopperSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Market Watch • LME/INR copper & scrap prices'**
  String get searchCopperSubtitle;

  /// No description provided for @searchEtfsTitle.
  ///
  /// In en, this message translates to:
  /// **'ETFs & Custom Stocks (Groww)'**
  String get searchEtfsTitle;

  /// No description provided for @searchEtfsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Market Watch • NIFTYBEES, GOLDBEES, TCS, RELIANCE & live lookup'**
  String get searchEtfsSubtitle;

  /// No description provided for @searchAccountsTitle.
  ///
  /// In en, this message translates to:
  /// **'Cards & Accounts Manager'**
  String get searchAccountsTitle;

  /// No description provided for @searchAccountsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add & rename named Cash, Card & Bank/UPI accounts'**
  String get searchAccountsSubtitle;

  /// No description provided for @searchStatementTitle.
  ///
  /// In en, this message translates to:
  /// **'Bank Statement Import & PDF Analysis'**
  String get searchStatementTitle;

  /// No description provided for @searchStatementSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Smart-sort CSV, Excel (.xlsx) & PDF statements'**
  String get searchStatementSubtitle;

  /// No description provided for @searchSmsTitle.
  ///
  /// In en, this message translates to:
  /// **'SMS & Notification Auto-Detect'**
  String get searchSmsTitle;

  /// No description provided for @searchSmsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Configure Android SMS/UPI app listeners & auto-feed alerts'**
  String get searchSmsSubtitle;

  /// No description provided for @searchCardOffersTitle.
  ///
  /// In en, this message translates to:
  /// **'Card Offers & Points Optimizer'**
  String get searchCardOffersTitle;

  /// No description provided for @searchCardOffersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Discounts, lounge access, fee waivers & reward redemption'**
  String get searchCardOffersSubtitle;

  /// No description provided for @searchStudentOffersTitle.
  ///
  /// In en, this message translates to:
  /// **'Student Offers & Discounts'**
  String get searchStudentOffersTitle;

  /// No description provided for @searchStudentOffersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Curated free software, AI tools, cloud & student deals'**
  String get searchStudentOffersSubtitle;

  /// No description provided for @searchThemesTitle.
  ///
  /// In en, this message translates to:
  /// **'Tab Colour Studio & Themes'**
  String get searchThemesTitle;

  /// No description provided for @searchThemesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Full per-tab colour palette & HSV colour picker'**
  String get searchThemesSubtitle;

  /// No description provided for @statementSelectChartsDescription.
  ///
  /// In en, this message translates to:
  /// **'Select the charts and summary tables to render on screen and include in your PDF export.'**
  String get statementSelectChartsDescription;

  /// No description provided for @statementClearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get statementClearAll;

  /// No description provided for @statementSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get statementSelectAll;

  /// No description provided for @statementPeriodGrouping.
  ///
  /// In en, this message translates to:
  /// **'Time Period Grouping'**
  String get statementPeriodGrouping;

  /// No description provided for @statementHistogramBrackets.
  ///
  /// In en, this message translates to:
  /// **'Histogram Brackets'**
  String get statementHistogramBrackets;

  /// No description provided for @statementTopMerchantsLimit.
  ///
  /// In en, this message translates to:
  /// **'Top Merchants Limit'**
  String get statementTopMerchantsLimit;

  /// No description provided for @statementNoPeriodBars.
  ///
  /// In en, this message translates to:
  /// **'No period bars available.'**
  String get statementNoPeriodBars;

  /// No description provided for @statementNoCashflow.
  ///
  /// In en, this message translates to:
  /// **'No cashflow trajectory available.'**
  String get statementNoCashflow;

  /// No description provided for @statementNoExpenseCategories.
  ///
  /// In en, this message translates to:
  /// **'No expense categories found in statement.'**
  String get statementNoExpenseCategories;

  /// No description provided for @statementNoHistogramBins.
  ///
  /// In en, this message translates to:
  /// **'No bins available.'**
  String get statementNoHistogramBins;

  /// No description provided for @statementExecutiveInsightsTitle.
  ///
  /// In en, this message translates to:
  /// **'Executive Financial Insights'**
  String get statementExecutiveInsightsTitle;

  /// No description provided for @statementExecutiveInsightsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Key cashflow, merchant & spending patterns computed automatically from this file'**
  String get statementExecutiveInsightsSubtitle;

  /// No description provided for @statementWeekdayPatternTitle.
  ///
  /// In en, this message translates to:
  /// **'Day-of-Week Outflow Pattern'**
  String get statementWeekdayPatternTitle;

  /// No description provided for @statementWeekdayPatternSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Weekday vs weekend spending distribution (Mon – Sun) • Zoomable'**
  String get statementWeekdayPatternSubtitle;

  /// No description provided for @statementBracketTooltip.
  ///
  /// In en, this message translates to:
  /// **'Bracket ₹{value}'**
  String statementBracketTooltip(String value);

  /// No description provided for @statementLargestTransactionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Top {count} Largest Transactions'**
  String statementLargestTransactionsTitle(int count);

  /// No description provided for @statementLargestTransactionsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Highest single-ticket inflows & outflows in statement'**
  String get statementLargestTransactionsSubtitle;

  /// No description provided for @statementTopMerchantsTitle.
  ///
  /// In en, this message translates to:
  /// **'Top merchants & payees'**
  String get statementTopMerchantsTitle;

  /// No description provided for @statementTopMerchantsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Top merchants & payees ranked by total amount ({count} shown)'**
  String statementTopMerchantsSubtitle(int count);

  /// No description provided for @statementSectionIncomeExpenseTitle.
  ///
  /// In en, this message translates to:
  /// **'Income vs. Expense Bar Chart'**
  String get statementSectionIncomeExpenseTitle;

  /// No description provided for @statementSectionIncomeExpenseSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Compare credits vs debits across customizable days, weeks, or months'**
  String get statementSectionIncomeExpenseSubtitle;

  /// No description provided for @statementSectionCashflowTitle.
  ///
  /// In en, this message translates to:
  /// **'Cumulative Net Cashflow / Savings Line Graph'**
  String get statementSectionCashflowTitle;

  /// No description provided for @statementSectionCashflowSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Running net cashflow, peak/trough & savings trajectory'**
  String get statementSectionCashflowSubtitle;

  /// No description provided for @statementSectionCategoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Category-Wise Spending Donut / Pie Chart'**
  String get statementSectionCategoryTitle;

  /// No description provided for @statementSectionCategorySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Share of spending grouped by merchant category'**
  String get statementSectionCategorySubtitle;

  /// No description provided for @statementSectionHistogramTitle.
  ///
  /// In en, this message translates to:
  /// **'Transaction Amount Distribution Histogram'**
  String get statementSectionHistogramTitle;

  /// No description provided for @statementSectionHistogramSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Frequency distribution across configurable rupee brackets'**
  String get statementSectionHistogramSubtitle;

  /// No description provided for @statementSectionMerchantsTitle.
  ///
  /// In en, this message translates to:
  /// **'Top Merchants / Transactions Summary Table'**
  String get statementSectionMerchantsTitle;

  /// No description provided for @statementSectionMerchantsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Ranked merchants, largest transactions & cashflow insights'**
  String get statementSectionMerchantsSubtitle;

  /// No description provided for @statementInsightTopCategory.
  ///
  /// In en, this message translates to:
  /// **'Top expense category: {category} ({percent}% of spending across {count} txns).'**
  String statementInsightTopCategory(
    String category,
    String percent,
    int count,
  );

  /// No description provided for @statementInsightHighestPayee.
  ///
  /// In en, this message translates to:
  /// **'Highest spend payee: {merchant} ({count}x, total Rs. {amount}).'**
  String statementInsightHighestPayee(
    String merchant,
    int count,
    String amount,
  );

  /// No description provided for @statementInsightPeakOutflow.
  ///
  /// In en, this message translates to:
  /// **'Peak outflow period: {period} (Rs. {amount} spent).'**
  String statementInsightPeakOutflow(String period, String amount);

  /// No description provided for @statementInsightWeekdayWeekend.
  ///
  /// In en, this message translates to:
  /// **'Weekday vs Weekend spend: Rs. {weekday} weekday vs Rs. {weekend} weekend ({percent}%).'**
  String statementInsightWeekdayWeekend(
    String weekday,
    String weekend,
    String percent,
  );

  /// No description provided for @statementInsightCoverage.
  ///
  /// In en, this message translates to:
  /// **'Cashflow coverage ratio: {ratio}x inflows over outflows over {days} day(s).'**
  String statementInsightCoverage(String ratio, int days);

  /// No description provided for @statementPeriodSummary.
  ///
  /// In en, this message translates to:
  /// **'Period: {start} – {end} • {transactions} transactions ({incomeCount} credits, {expenseCount} debits) • {fileType}'**
  String statementPeriodSummary(
    String start,
    String end,
    int transactions,
    int incomeCount,
    int expenseCount,
    String fileType,
  );

  /// No description provided for @statementTotalIncome.
  ///
  /// In en, this message translates to:
  /// **'Total Income'**
  String get statementTotalIncome;

  /// No description provided for @statementTotalExpense.
  ///
  /// In en, this message translates to:
  /// **'Total Expense'**
  String get statementTotalExpense;

  /// No description provided for @statementNetCashflow.
  ///
  /// In en, this message translates to:
  /// **'Net Cashflow'**
  String get statementNetCashflow;

  /// No description provided for @statementSavingsRate.
  ///
  /// In en, this message translates to:
  /// **'Savings Rate'**
  String get statementSavingsRate;

  /// No description provided for @statementAverageDailySpend.
  ///
  /// In en, this message translates to:
  /// **'Avg Daily Spend'**
  String get statementAverageDailySpend;

  /// No description provided for @statementMedianAverageDebit.
  ///
  /// In en, this message translates to:
  /// **'Median / Avg Debit'**
  String get statementMedianAverageDebit;

  /// No description provided for @statementIncomeExpenseChartHint.
  ///
  /// In en, this message translates to:
  /// **'Pinch, scroll wheel or use + / − to zoom; hover or tap any bar for exact breakdown'**
  String get statementIncomeExpenseChartHint;

  /// No description provided for @statementCashflowPeakLow.
  ///
  /// In en, this message translates to:
  /// **'Peak {peak} • Low {low}'**
  String statementCashflowPeakLow(String peak, String low);

  /// No description provided for @statementHistogramDistribution.
  ///
  /// In en, this message translates to:
  /// **'{count}-bracket transaction size distribution • Zoomable'**
  String statementHistogramDistribution(int count);

  /// No description provided for @statementExportReady.
  ///
  /// In en, this message translates to:
  /// **'Your customized standalone executive report (KPI grid, insights, Y-axis vector graphs, and merchant tables) is ready:'**
  String get statementExportReady;

  /// No description provided for @statementSaveDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Save Statement Analysis Report'**
  String get statementSaveDialogTitle;

  /// No description provided for @statementIncomeLegend.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get statementIncomeLegend;

  /// No description provided for @statementExpenseLegend.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get statementExpenseLegend;

  /// No description provided for @statementOutflowLegend.
  ///
  /// In en, this message translates to:
  /// **'Outflow'**
  String get statementOutflowLegend;

  /// No description provided for @statementMarginLabel.
  ///
  /// In en, this message translates to:
  /// **'margin'**
  String get statementMarginLabel;

  /// No description provided for @statementCumulativeLabel.
  ///
  /// In en, this message translates to:
  /// **'Cumulative'**
  String get statementCumulativeLabel;

  /// No description provided for @statementCategoryChartSummary.
  ///
  /// In en, this message translates to:
  /// **'Pinch/scroll/tap slices • {total} total spending across {count} categories'**
  String statementCategoryChartSummary(String total, int count);

  /// No description provided for @statementCategorySelectionSummary.
  ///
  /// In en, this message translates to:
  /// **'{category}: {amount} ({percent}% • {count} txns • avg {average})'**
  String statementCategorySelectionSummary(
    String category,
    String amount,
    String percent,
    int count,
    String average,
  );

  /// No description provided for @statementAllLabel.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get statementAllLabel;

  /// No description provided for @autopayLoadError.
  ///
  /// In en, this message translates to:
  /// **'Failed to load auto-debit mandates: {error}'**
  String autopayLoadError(String error);

  /// No description provided for @autopayFormAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Auto-Debit Mandate'**
  String get autopayFormAddTitle;

  /// No description provided for @autopayFormEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Auto-Debit Mandate'**
  String get autopayFormEditTitle;

  /// No description provided for @autopayFormHint.
  ///
  /// In en, this message translates to:
  /// **'Get reminded ahead of recurring debits so your linked card or account keeps enough balance.'**
  String get autopayFormHint;

  /// No description provided for @autopayServiceName.
  ///
  /// In en, this message translates to:
  /// **'Service / Mandate Name'**
  String get autopayServiceName;

  /// No description provided for @autopayServiceNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Netflix, SIP, Home WiFi, Credit Bill'**
  String get autopayServiceNameHint;

  /// No description provided for @autopayAmountCurrency.
  ///
  /// In en, this message translates to:
  /// **'Amount ({currency})'**
  String autopayAmountCurrency(String currency);

  /// No description provided for @autopayBillingCycle.
  ///
  /// In en, this message translates to:
  /// **'Billing Cycle'**
  String get autopayBillingCycle;

  /// No description provided for @autopayWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get autopayWeekly;

  /// No description provided for @autopayMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get autopayMonthly;

  /// No description provided for @autopayQuarterly.
  ///
  /// In en, this message translates to:
  /// **'Quarterly'**
  String get autopayQuarterly;

  /// No description provided for @autopayYearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get autopayYearly;

  /// No description provided for @autopayNextDebitDate.
  ///
  /// In en, this message translates to:
  /// **'Next Auto-Debit Date'**
  String get autopayNextDebitDate;

  /// No description provided for @autopayLinkedAccountCard.
  ///
  /// In en, this message translates to:
  /// **'Linked Account / Card'**
  String get autopayLinkedAccountCard;

  /// No description provided for @autopayPaymentMode.
  ///
  /// In en, this message translates to:
  /// **'Payment Mode'**
  String get autopayPaymentMode;

  /// No description provided for @autopayCardMethod.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get autopayCardMethod;

  /// No description provided for @autopayCashMethod.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get autopayCashMethod;

  /// No description provided for @autopayRemindBefore.
  ///
  /// In en, this message translates to:
  /// **'Remind me before auto-debit'**
  String get autopayRemindBefore;

  /// No description provided for @autopayOneDayBefore.
  ///
  /// In en, this message translates to:
  /// **'1 day before'**
  String get autopayOneDayBefore;

  /// No description provided for @autopayTwoDaysBefore.
  ///
  /// In en, this message translates to:
  /// **'2 days before'**
  String get autopayTwoDaysBefore;

  /// No description provided for @autopayCustomDays.
  ///
  /// In en, this message translates to:
  /// **'Custom days'**
  String get autopayCustomDays;

  /// No description provided for @autopayCustomLeadTime.
  ///
  /// In en, this message translates to:
  /// **'Custom alert lead time (days)'**
  String get autopayCustomLeadTime;

  /// No description provided for @autopayCustomDaysHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 3, 5, 7'**
  String get autopayCustomDaysHint;

  /// No description provided for @autopayMandateValidation.
  ///
  /// In en, this message translates to:
  /// **'Enter mandate name and a positive amount.'**
  String get autopayMandateValidation;

  /// No description provided for @autopayDaysValidation.
  ///
  /// In en, this message translates to:
  /// **'Alert days before must be between 0 and 60.'**
  String get autopayDaysValidation;

  /// No description provided for @autopaySaveAlert.
  ///
  /// In en, this message translates to:
  /// **'Save Auto-Debit Alert'**
  String get autopaySaveAlert;

  /// No description provided for @autopayUpdateMandate.
  ///
  /// In en, this message translates to:
  /// **'Update Mandate'**
  String get autopayUpdateMandate;

  /// No description provided for @autopayDeleteError.
  ///
  /// In en, this message translates to:
  /// **'Could not delete auto-debit: {error}'**
  String autopayDeleteError(String error);

  /// No description provided for @autopayUndoDeleted.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" deleted'**
  String autopayUndoDeleted(String name);

  /// No description provided for @autopayActiveMandates.
  ///
  /// In en, this message translates to:
  /// **'Active Mandates'**
  String get autopayActiveMandates;

  /// No description provided for @autopayScheduledTotal.
  ///
  /// In en, this message translates to:
  /// **'Scheduled Total'**
  String get autopayScheduledTotal;

  /// No description provided for @autopayDueAlertWindow.
  ///
  /// In en, this message translates to:
  /// **'Due in Alert Window'**
  String get autopayDueAlertWindow;

  /// No description provided for @autopayMinimumBalanceReminders.
  ///
  /// In en, this message translates to:
  /// **'Minimum Balance Maintenance Reminders'**
  String get autopayMinimumBalanceReminders;

  /// No description provided for @autopayDueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get autopayDueToday;

  /// No description provided for @autopayDueTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Due tomorrow'**
  String get autopayDueTomorrow;

  /// No description provided for @autopayPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get autopayPaused;

  /// No description provided for @autopayInDays.
  ///
  /// In en, this message translates to:
  /// **'In {days} days'**
  String autopayInDays(int days);

  /// No description provided for @autopayOverdueDays.
  ///
  /// In en, this message translates to:
  /// **'{days}d overdue'**
  String autopayOverdueDays(int days);

  /// No description provided for @autopayAlertDaysBefore.
  ///
  /// In en, this message translates to:
  /// **'Alert: {days} days before'**
  String autopayAlertDaysBefore(int days);

  /// No description provided for @autopayAlertDaysBeforeSingular.
  ///
  /// In en, this message translates to:
  /// **'Alert: 1 day before'**
  String get autopayAlertDaysBeforeSingular;

  /// No description provided for @autopayNextDebitSummary.
  ///
  /// In en, this message translates to:
  /// **'{cycle} • Next debit {date}'**
  String autopayNextDebitSummary(String cycle, String date);

  /// No description provided for @autopayAccountBalance.
  ///
  /// In en, this message translates to:
  /// **'{name} ({type} • Bal {balance})'**
  String autopayAccountBalance(String name, String type, String balance);

  /// No description provided for @autopayActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get autopayActive;

  /// No description provided for @autopayNextCycle.
  ///
  /// In en, this message translates to:
  /// **'Next Cycle'**
  String get autopayNextCycle;

  /// No description provided for @autopayEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get autopayEdit;

  /// No description provided for @autopayDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get autopayDelete;

  /// No description provided for @autopayToday.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get autopayToday;

  /// No description provided for @autopayTomorrow.
  ///
  /// In en, this message translates to:
  /// **'tomorrow'**
  String get autopayTomorrow;

  /// No description provided for @autopayInDaysLower.
  ///
  /// In en, this message translates to:
  /// **'in {days} days'**
  String autopayInDaysLower(int days);

  /// No description provided for @autopayAlertReminder.
  ///
  /// In en, this message translates to:
  /// **'• {name} ({amount}) debits {when} — maintain at least {required} in {account}.'**
  String autopayAlertReminder(
    String name,
    String amount,
    String when,
    String required,
    String account,
  );

  /// No description provided for @autopayShortBalanceWarning.
  ///
  /// In en, this message translates to:
  /// **' Current balance {balance} is short by {shortfall}!'**
  String autopayShortBalanceWarning(String balance, String shortfall);

  /// No description provided for @autopayAddTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add Autopay'**
  String get autopayAddTooltip;

  /// No description provided for @statementCreditType.
  ///
  /// In en, this message translates to:
  /// **'Credit'**
  String get statementCreditType;

  /// No description provided for @statementDebitType.
  ///
  /// In en, this message translates to:
  /// **'Debit'**
  String get statementDebitType;

  /// No description provided for @statementSpendLabel.
  ///
  /// In en, this message translates to:
  /// **'Spend'**
  String get statementSpendLabel;

  /// No description provided for @statementDebitsLabel.
  ///
  /// In en, this message translates to:
  /// **'Debits'**
  String get statementDebitsLabel;

  /// No description provided for @statementTransactionsLabel.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get statementTransactionsLabel;

  /// No description provided for @feedbackBugReport.
  ///
  /// In en, this message translates to:
  /// **'Bug Report'**
  String get feedbackBugReport;

  /// No description provided for @feedbackFeatureRequest.
  ///
  /// In en, this message translates to:
  /// **'Feature Request'**
  String get feedbackFeatureRequest;

  /// No description provided for @feedbackUiUxSuggestion.
  ///
  /// In en, this message translates to:
  /// **'UI/UX Suggestion'**
  String get feedbackUiUxSuggestion;

  /// No description provided for @feedbackGeneralFeedback.
  ///
  /// In en, this message translates to:
  /// **'General Feedback'**
  String get feedbackGeneralFeedback;

  /// No description provided for @feedbackSyncCategory.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get feedbackSyncCategory;

  /// No description provided for @feedbackBalanceCategory.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get feedbackBalanceCategory;

  /// No description provided for @feedbackTransactionsCategory.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get feedbackTransactionsCategory;

  /// No description provided for @feedbackInvestmentsCategory.
  ///
  /// In en, this message translates to:
  /// **'Investments'**
  String get feedbackInvestmentsCategory;

  /// No description provided for @feedbackBillsCategory.
  ///
  /// In en, this message translates to:
  /// **'Bills'**
  String get feedbackBillsCategory;

  /// No description provided for @feedbackAccountCategory.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get feedbackAccountCategory;

  /// No description provided for @feedbackOtherCategory.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get feedbackOtherCategory;

  /// No description provided for @feedbackTitle.
  ///
  /// In en, this message translates to:
  /// **'Feedback & Feature Requests'**
  String get feedbackTitle;

  /// No description provided for @feedbackHelpSupport.
  ///
  /// In en, this message translates to:
  /// **'Help & Support'**
  String get feedbackHelpSupport;

  /// No description provided for @feedbackTab.
  ///
  /// In en, this message translates to:
  /// **'Feedback'**
  String get feedbackTab;

  /// No description provided for @feedbackHeading.
  ///
  /// In en, this message translates to:
  /// **'Help us make MyMoney better'**
  String get feedbackHeading;

  /// No description provided for @feedbackPrivacyHint.
  ///
  /// In en, this message translates to:
  /// **'Submissions are private to the development team and are stored securely.'**
  String get feedbackPrivacyHint;

  /// No description provided for @feedbackTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Feedback type'**
  String get feedbackTypeLabel;

  /// No description provided for @feedbackOptionalRating.
  ///
  /// In en, this message translates to:
  /// **'Optional rating'**
  String get feedbackOptionalRating;

  /// No description provided for @feedbackOneStar.
  ///
  /// In en, this message translates to:
  /// **'1 star'**
  String get feedbackOneStar;

  /// No description provided for @feedbackStarCount.
  ///
  /// In en, this message translates to:
  /// **'{count} stars'**
  String feedbackStarCount(int count);

  /// No description provided for @feedbackClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get feedbackClear;

  /// No description provided for @feedbackTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get feedbackTitleLabel;

  /// No description provided for @feedbackShortTitleValidation.
  ///
  /// In en, this message translates to:
  /// **'Enter a short descriptive title.'**
  String get feedbackShortTitleValidation;

  /// No description provided for @feedbackDetailsLabel.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get feedbackDetailsLabel;

  /// No description provided for @feedbackDetailsValidation.
  ///
  /// In en, this message translates to:
  /// **'Please provide at least 10 characters.'**
  String get feedbackDetailsValidation;

  /// No description provided for @feedbackAllowEmail.
  ///
  /// In en, this message translates to:
  /// **'Allow follow-up by email'**
  String get feedbackAllowEmail;

  /// No description provided for @feedbackEmailIncludedHint.
  ///
  /// In en, this message translates to:
  /// **'Your email is attached privately to this submission.'**
  String get feedbackEmailIncludedHint;

  /// No description provided for @feedbackEmailExcludedHint.
  ///
  /// In en, this message translates to:
  /// **'Your profile email is not included.'**
  String get feedbackEmailExcludedHint;

  /// No description provided for @feedbackContactEmail.
  ///
  /// In en, this message translates to:
  /// **'Contact email'**
  String get feedbackContactEmail;

  /// No description provided for @feedbackEmailValidation.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get feedbackEmailValidation;

  /// No description provided for @feedbackEmailPromptValidation.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid contact email or turn off email follow-up.'**
  String get feedbackEmailPromptValidation;

  /// No description provided for @feedbackSubmitting.
  ///
  /// In en, this message translates to:
  /// **'Submitting…'**
  String get feedbackSubmitting;

  /// No description provided for @feedbackSubmitButton.
  ///
  /// In en, this message translates to:
  /// **'Submit feedback'**
  String get feedbackSubmitButton;

  /// No description provided for @feedbackThankYouSnack.
  ///
  /// In en, this message translates to:
  /// **'Thanks—your feedback was submitted.'**
  String get feedbackThankYouSnack;

  /// No description provided for @feedbackMaxIssuePoints.
  ///
  /// In en, this message translates to:
  /// **'You can add up to {count} issue points per ticket.'**
  String feedbackMaxIssuePoints(int count);

  /// No description provided for @feedbackImageTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Choose an image that is {size} or smaller.'**
  String feedbackImageTooLarge(String size);

  /// No description provided for @feedbackImageReadError.
  ///
  /// In en, this message translates to:
  /// **'The selected image could not be read.'**
  String get feedbackImageReadError;

  /// No description provided for @feedbackImagePickerError.
  ///
  /// In en, this message translates to:
  /// **'Could not open the image picker.'**
  String get feedbackImagePickerError;

  /// No description provided for @feedbackNeedHelpHeading.
  ///
  /// In en, this message translates to:
  /// **'Need help with MyMoney?'**
  String get feedbackNeedHelpHeading;

  /// No description provided for @feedbackSupportIntro.
  ///
  /// In en, this message translates to:
  /// **'List your issue in quick bullet points. We save your ticket securely and route it to {email}.'**
  String feedbackSupportIntro(String email);

  /// No description provided for @feedbackIssueCategory.
  ///
  /// In en, this message translates to:
  /// **'Issue category'**
  String get feedbackIssueCategory;

  /// No description provided for @feedbackShortSubject.
  ///
  /// In en, this message translates to:
  /// **'Short subject'**
  String get feedbackShortSubject;

  /// No description provided for @feedbackSubjectHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., Balance mismatch after UPI transfer'**
  String get feedbackSubjectHint;

  /// No description provided for @feedbackSubjectValidation.
  ///
  /// In en, this message translates to:
  /// **'Enter a brief subject (at least 3 characters).'**
  String get feedbackSubjectValidation;

  /// No description provided for @feedbackIssueDetails.
  ///
  /// In en, this message translates to:
  /// **'Issue details (bullet points)'**
  String get feedbackIssueDetails;

  /// No description provided for @feedbackAddPoint.
  ///
  /// In en, this message translates to:
  /// **'Add another point'**
  String get feedbackAddPoint;

  /// No description provided for @feedbackFirstBulletHint.
  ///
  /// In en, this message translates to:
  /// **'Describe what happened or what you expected…'**
  String get feedbackFirstBulletHint;

  /// No description provided for @feedbackNextBulletHint.
  ///
  /// In en, this message translates to:
  /// **'Add another detail or step to reproduce…'**
  String get feedbackNextBulletHint;

  /// No description provided for @feedbackIssuePointValidation.
  ///
  /// In en, this message translates to:
  /// **'Add at least one issue detail point.'**
  String get feedbackIssuePointValidation;

  /// No description provided for @feedbackRemovePoint.
  ///
  /// In en, this message translates to:
  /// **'Remove point'**
  String get feedbackRemovePoint;

  /// No description provided for @feedbackNoSecretDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics attached automatically (no secrets)'**
  String get feedbackNoSecretDiagnostics;

  /// No description provided for @feedbackLocalProfile.
  ///
  /// In en, this message translates to:
  /// **'Local profile'**
  String get feedbackLocalProfile;

  /// No description provided for @feedbackAccountVersionPlatform.
  ///
  /// In en, this message translates to:
  /// **'Account: {account} • Version: {version} • Platform: {platform}'**
  String feedbackAccountVersionPlatform(
    String account,
    String version,
    String platform,
  );

  /// No description provided for @feedbackSendingTicket.
  ///
  /// In en, this message translates to:
  /// **'Sending ticket…'**
  String get feedbackSendingTicket;

  /// No description provided for @feedbackSendSupportQuery.
  ///
  /// In en, this message translates to:
  /// **'Send Help & Support Query'**
  String get feedbackSendSupportQuery;

  /// No description provided for @feedbackAttachScreenshot.
  ///
  /// In en, this message translates to:
  /// **'Attach optional screenshot (max {size})'**
  String feedbackAttachScreenshot(String size);

  /// No description provided for @feedbackRemoveImage.
  ///
  /// In en, this message translates to:
  /// **'Remove image'**
  String get feedbackRemoveImage;

  /// No description provided for @feedbackSupportRequestLogged.
  ///
  /// In en, this message translates to:
  /// **'Support Request Logged'**
  String get feedbackSupportRequestLogged;

  /// No description provided for @feedbackReferenceId.
  ///
  /// In en, this message translates to:
  /// **'Ref: {reference}'**
  String feedbackReferenceId(String reference);

  /// No description provided for @feedbackOpenEmailApp.
  ///
  /// In en, this message translates to:
  /// **'Open Email App'**
  String get feedbackOpenEmailApp;

  /// No description provided for @feedbackCopyQuery.
  ///
  /// In en, this message translates to:
  /// **'Copy Query'**
  String get feedbackCopyQuery;

  /// No description provided for @feedbackDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get feedbackDone;

  /// No description provided for @feedbackConfirmationThankYou.
  ///
  /// In en, this message translates to:
  /// **'Thank you for helping MyMoney improve.'**
  String get feedbackConfirmationThankYou;

  /// No description provided for @feedbackConfirmationSent.
  ///
  /// In en, this message translates to:
  /// **'Your submission was securely sent to the development team.'**
  String get feedbackConfirmationSent;

  /// No description provided for @feedbackSupportReady.
  ///
  /// In en, this message translates to:
  /// **'Support request {reference} ready.'**
  String feedbackSupportReady(String reference);

  /// No description provided for @feedbackEmailAppUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not open email app. Copy the query or email {email}.'**
  String feedbackEmailAppUnavailable(String email);

  /// No description provided for @feedbackEmailDirect.
  ///
  /// In en, this message translates to:
  /// **'Could not open email app. Email {email} directly.'**
  String feedbackEmailDirect(String email);

  /// No description provided for @feedbackCopiedToClipboard.
  ///
  /// In en, this message translates to:
  /// **'Support details copied to clipboard.'**
  String get feedbackCopiedToClipboard;

  /// No description provided for @feedbackSupportEmailSent.
  ///
  /// In en, this message translates to:
  /// **'Support ticket {reference} was saved and emailed to {email}.'**
  String feedbackSupportEmailSent(String reference, String email);

  /// No description provided for @feedbackSupportSaved.
  ///
  /// In en, this message translates to:
  /// **'Support ticket {reference} was saved. Contact {email} if you need more help.'**
  String feedbackSupportSaved(String reference, String email);

  /// No description provided for @feedbackSupportNeedsEmail.
  ///
  /// In en, this message translates to:
  /// **'Ticket {reference} is ready to send to {email} using your email app.'**
  String feedbackSupportNeedsEmail(String reference, String email);

  /// No description provided for @statementImportNoRead.
  ///
  /// In en, this message translates to:
  /// **'Could not read the selected file.'**
  String get statementImportNoRead;

  /// No description provided for @statementNoTransactions.
  ///
  /// In en, this message translates to:
  /// **'No Transactions Found'**
  String get statementNoTransactions;

  /// No description provided for @statementNoValidRows.
  ///
  /// In en, this message translates to:
  /// **'No valid date and amount rows were detected in {fileName}.'**
  String statementNoValidRows(String fileName);

  /// No description provided for @statementImportFileTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Statement file must be 20 MB or smaller.'**
  String get statementImportFileTooLarge;

  /// No description provided for @statementImportError.
  ///
  /// In en, this message translates to:
  /// **'Could not import statement. Check that the file is a supported PDF, Excel, or CSV statement and try again.'**
  String get statementImportError;

  /// No description provided for @statementChooseMode.
  ///
  /// In en, this message translates to:
  /// **'Choose Statement Mode'**
  String get statementChooseMode;

  /// No description provided for @statementImportStats.
  ///
  /// In en, this message translates to:
  /// **'{count} transactions parsed • +₹{income} in • −₹{expense} out'**
  String statementImportStats(int count, String income, String expense);

  /// No description provided for @statementAutoFeedMode.
  ///
  /// In en, this message translates to:
  /// **'Auto feed'**
  String get statementAutoFeedMode;

  /// No description provided for @statementAutoFeedModeDescription.
  ///
  /// In en, this message translates to:
  /// **'Smart-sort categories, review duplicates, pick Cash / Card / UPI, and import directly into MyMoney.'**
  String get statementAutoFeedModeDescription;

  /// No description provided for @statementAnalyseMode.
  ///
  /// In en, this message translates to:
  /// **'Analyse'**
  String get statementAnalyseMode;

  /// No description provided for @statementAnalyseModeDescription.
  ///
  /// In en, this message translates to:
  /// **'Review smart-sorted categories, generate visual charts & export PDF without changing any balances.'**
  String get statementAnalyseModeDescription;

  /// No description provided for @statementDoNothingMode.
  ///
  /// In en, this message translates to:
  /// **'Do nothing'**
  String get statementDoNothingMode;

  /// No description provided for @statementDoNothingModeDescription.
  ///
  /// In en, this message translates to:
  /// **'Close this file without importing transactions or running analysis.'**
  String get statementDoNothingModeDescription;

  /// No description provided for @statementReviewSmartCategories.
  ///
  /// In en, this message translates to:
  /// **'Review Smart Categories'**
  String get statementReviewSmartCategories;

  /// No description provided for @statementAutoSortedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} Auto-sorted'**
  String statementAutoSortedCount(int count);

  /// No description provided for @statementOtherCount.
  ///
  /// In en, this message translates to:
  /// **'{count} Other'**
  String statementOtherCount(int count);

  /// No description provided for @statementShowOnlyOther.
  ///
  /// In en, this message translates to:
  /// **'Show Only \'Other\''**
  String get statementShowOnlyOther;

  /// No description provided for @statementAllCategoriesAssigned.
  ///
  /// In en, this message translates to:
  /// **'Every transaction has a specific category!'**
  String get statementAllCategoriesAssigned;

  /// No description provided for @statementTransactionsReadyForAnalysis.
  ///
  /// In en, this message translates to:
  /// **'{count} transactions ready for analysis'**
  String statementTransactionsReadyForAnalysis(int count);

  /// No description provided for @statementContinueAnalyse.
  ///
  /// In en, this message translates to:
  /// **'Continue to Analyse'**
  String get statementContinueAnalyse;

  /// No description provided for @statementReviewImport.
  ///
  /// In en, this message translates to:
  /// **'Review Statement Import'**
  String get statementReviewImport;

  /// No description provided for @statementDefaultAccount.
  ///
  /// In en, this message translates to:
  /// **'Default account:'**
  String get statementDefaultAccount;

  /// No description provided for @statementParsedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} Parsed'**
  String statementParsedCount(int count);

  /// No description provided for @statementReviewOtherCount.
  ///
  /// In en, this message translates to:
  /// **'Review \'Other\' ({count})'**
  String statementReviewOtherCount(int count);

  /// No description provided for @statementNewCount.
  ///
  /// In en, this message translates to:
  /// **'{count} New'**
  String statementNewCount(int count);

  /// No description provided for @statementFlaggedDuplicatesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} Flagged Duplicates'**
  String statementFlaggedDuplicatesCount(int count);

  /// No description provided for @statementReplaceCount.
  ///
  /// In en, this message translates to:
  /// **'{count} Replace'**
  String statementReplaceCount(int count);

  /// No description provided for @statementSkippedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} Skipped'**
  String statementSkippedCount(int count);

  /// No description provided for @statementSkipAllDuplicates.
  ///
  /// In en, this message translates to:
  /// **'Skip all duplicates'**
  String get statementSkipAllDuplicates;

  /// No description provided for @statementReplaceAllDuplicates.
  ///
  /// In en, this message translates to:
  /// **'Replace all duplicates'**
  String get statementReplaceAllDuplicates;

  /// No description provided for @statementPossibleDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Possible duplicate ({match}): \"{title}\" on {date} (₹{amount})'**
  String statementPossibleDuplicate(
    String match,
    String title,
    String date,
    String amount,
  );

  /// No description provided for @statementExactDateMatch.
  ///
  /// In en, this message translates to:
  /// **'exact date'**
  String get statementExactDateMatch;

  /// No description provided for @statementOneDayMatch.
  ///
  /// In en, this message translates to:
  /// **'±1 day match'**
  String get statementOneDayMatch;

  /// No description provided for @statementSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get statementSkip;

  /// No description provided for @statementImportAnyway.
  ///
  /// In en, this message translates to:
  /// **'Import Anyway'**
  String get statementImportAnyway;

  /// No description provided for @statementReplaceExisting.
  ///
  /// In en, this message translates to:
  /// **'Replace Existing'**
  String get statementReplaceExisting;

  /// No description provided for @statementSelectedToApply.
  ///
  /// In en, this message translates to:
  /// **'{count} selected to apply'**
  String statementSelectedToApply(int count);

  /// No description provided for @statementNetBalanceEffect.
  ///
  /// In en, this message translates to:
  /// **'Net balance effect: {amount}'**
  String statementNetBalanceEffect(String amount);

  /// No description provided for @statementImportButton.
  ///
  /// In en, this message translates to:
  /// **'Import ({count})'**
  String statementImportButton(int count);

  /// No description provided for @statementImportedSummary.
  ///
  /// In en, this message translates to:
  /// **'Imported {inserted} new & replaced {replaced} duplicate transaction(s).'**
  String statementImportedSummary(int inserted, int replaced);

  /// No description provided for @statementImportRolledBack.
  ///
  /// In en, this message translates to:
  /// **'Import failed and rolled back: {error}'**
  String statementImportRolledBack(String error);

  /// No description provided for @statementEditTransactionTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Transaction Title'**
  String get statementEditTransactionTitle;

  /// No description provided for @statementTitleMerchant.
  ///
  /// In en, this message translates to:
  /// **'Title / Merchant'**
  String get statementTitleMerchant;

  /// No description provided for @statementCategoryFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get statementCategoryFood;

  /// No description provided for @statementCategoryGroceries.
  ///
  /// In en, this message translates to:
  /// **'Groceries'**
  String get statementCategoryGroceries;

  /// No description provided for @statementCategoryTravel.
  ///
  /// In en, this message translates to:
  /// **'Travel'**
  String get statementCategoryTravel;

  /// No description provided for @statementCategoryFuel.
  ///
  /// In en, this message translates to:
  /// **'Fuel'**
  String get statementCategoryFuel;

  /// No description provided for @statementCategoryShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get statementCategoryShopping;

  /// No description provided for @statementCategoryBills.
  ///
  /// In en, this message translates to:
  /// **'Bills'**
  String get statementCategoryBills;

  /// No description provided for @statementCategorySubscriptions.
  ///
  /// In en, this message translates to:
  /// **'Subscriptions'**
  String get statementCategorySubscriptions;

  /// No description provided for @statementCategoryEntertainment.
  ///
  /// In en, this message translates to:
  /// **'Entertainment'**
  String get statementCategoryEntertainment;

  /// No description provided for @statementCategoryHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get statementCategoryHealth;

  /// No description provided for @statementCategoryEducation.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get statementCategoryEducation;

  /// No description provided for @statementCategoryInvestment.
  ///
  /// In en, this message translates to:
  /// **'Investment'**
  String get statementCategoryInvestment;

  /// No description provided for @statementCategorySalary.
  ///
  /// In en, this message translates to:
  /// **'Salary'**
  String get statementCategorySalary;

  /// No description provided for @statementCategoryRefund.
  ///
  /// In en, this message translates to:
  /// **'Refund'**
  String get statementCategoryRefund;

  /// No description provided for @statementCategoryWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get statementCategoryWork;

  /// No description provided for @statementCategoryTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get statementCategoryTransfer;

  /// No description provided for @statementCategoryPersonal.
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get statementCategoryPersonal;

  /// No description provided for @statementCategoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get statementCategoryOther;

  /// No description provided for @statementOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get statementOk;

  /// No description provided for @marketSelectedOhlcSummary.
  ///
  /// In en, this message translates to:
  /// **'{date} • O ₹{open} H ₹{high} L ₹{low} C ₹{close}{volume}'**
  String marketSelectedOhlcSummary(
    String date,
    String open,
    String high,
    String low,
    String close,
    String volume,
  );

  /// No description provided for @marketSelectedPriceSummary.
  ///
  /// In en, this message translates to:
  /// **'{date} • ₹{price} / {unit}'**
  String marketSelectedPriceSummary(String date, String price, String unit);

  /// No description provided for @marketVolume.
  ///
  /// In en, this message translates to:
  /// **' • Vol {volume}'**
  String marketVolume(String volume);

  /// No description provided for @marketUnitGram.
  ///
  /// In en, this message translates to:
  /// **'gram'**
  String get marketUnitGram;

  /// No description provided for @marketUnitKilogram.
  ///
  /// In en, this message translates to:
  /// **'kg'**
  String get marketUnitKilogram;

  /// No description provided for @marketUnitShare.
  ///
  /// In en, this message translates to:
  /// **'share'**
  String get marketUnitShare;

  /// No description provided for @marketUnit.
  ///
  /// In en, this message translates to:
  /// **'unit'**
  String get marketUnit;

  /// No description provided for @marketNoCopperSource.
  ///
  /// In en, this message translates to:
  /// **'Copper benchmark source unavailable'**
  String get marketNoCopperSource;

  /// No description provided for @marketCustomize.
  ///
  /// In en, this message translates to:
  /// **'Customize'**
  String get marketCustomize;

  /// No description provided for @marketLastCandles.
  ///
  /// In en, this message translates to:
  /// **'Last {count}'**
  String marketLastCandles(int count);

  /// No description provided for @marketIndicators.
  ///
  /// In en, this message translates to:
  /// **'Indicators'**
  String get marketIndicators;

  /// No description provided for @marketIndicatorsCount.
  ///
  /// In en, this message translates to:
  /// **'Indicators ({count})'**
  String marketIndicatorsCount(int count);

  /// No description provided for @marketAssetGold.
  ///
  /// In en, this message translates to:
  /// **'Gold (IBJA)'**
  String get marketAssetGold;

  /// No description provided for @marketAssetSilver.
  ///
  /// In en, this message translates to:
  /// **'Silver (IBJA)'**
  String get marketAssetSilver;

  /// No description provided for @marketAssetCopper.
  ///
  /// In en, this message translates to:
  /// **'Physical Copper (LME)'**
  String get marketAssetCopper;

  /// No description provided for @marketAssetEtfs.
  ///
  /// In en, this message translates to:
  /// **'ETFs (Groww Live)'**
  String get marketAssetEtfs;

  /// No description provided for @marketAssetStocks.
  ///
  /// In en, this message translates to:
  /// **'Custom Stocks (Groww Live)'**
  String get marketAssetStocks;

  /// No description provided for @marketLoadingHistorical.
  ///
  /// In en, this message translates to:
  /// **'Loading historical prices from the free data sources…'**
  String get marketLoadingHistorical;

  /// No description provided for @marketNoSavedHistory.
  ///
  /// In en, this message translates to:
  /// **'No saved {asset} history is available for this range yet.'**
  String marketNoSavedHistory(String asset);

  /// No description provided for @marketFeedUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Feed unavailable and no saved records were found. {error}'**
  String marketFeedUnavailable(String error);

  /// No description provided for @marketNotEnoughGoldPurity.
  ///
  /// In en, this message translates to:
  /// **'Not enough aligned Gold purity data.'**
  String get marketNotEnoughGoldPurity;

  /// No description provided for @marketPurityIndex.
  ///
  /// In en, this message translates to:
  /// **'Purity Index ({index})'**
  String marketPurityIndex(int index);

  /// No description provided for @marketDatedPriceHistory.
  ///
  /// In en, this message translates to:
  /// **'Dated price history ({count} records)'**
  String marketDatedPriceHistory(int count);

  /// No description provided for @investmentSearchRates.
  ///
  /// In en, this message translates to:
  /// **'Search \"{query}\" rates & graph in Market Watch'**
  String investmentSearchRates(String query);

  /// No description provided for @investmentMatchingHoldings.
  ///
  /// In en, this message translates to:
  /// **'{matching} of {total} matching'**
  String investmentMatchingHoldings(int matching, int total);

  /// No description provided for @investmentPortfolioEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your portfolio is empty'**
  String get investmentPortfolioEmpty;

  /// No description provided for @investmentNoMatchingHoldings.
  ///
  /// In en, this message translates to:
  /// **'No matching holdings'**
  String get investmentNoMatchingHoldings;

  /// No description provided for @investmentAddFirst.
  ///
  /// In en, this message translates to:
  /// **'Add your first investment using the Buy button.'**
  String get investmentAddFirst;

  /// No description provided for @investmentTryAnotherSearch.
  ///
  /// In en, this message translates to:
  /// **'Try another search term or check Market Watch.'**
  String get investmentTryAnotherSearch;

  /// No description provided for @investmentActivityTitle.
  ///
  /// In en, this message translates to:
  /// **'Investment Activity'**
  String get investmentActivityTitle;

  /// No description provided for @investmentEntriesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} entries'**
  String investmentEntriesCount(int count);

  /// No description provided for @investmentMatchingCount.
  ///
  /// In en, this message translates to:
  /// **'{count} matching'**
  String investmentMatchingCount(int count);

  /// No description provided for @investmentNoActivity.
  ///
  /// In en, this message translates to:
  /// **'No investment activity yet'**
  String get investmentNoActivity;

  /// No description provided for @investmentNoMatchingActivity.
  ///
  /// In en, this message translates to:
  /// **'No matching investment activity'**
  String get investmentNoMatchingActivity;

  /// No description provided for @investmentPurchasesAndSales.
  ///
  /// In en, this message translates to:
  /// **'Your purchases and sales will appear here.'**
  String get investmentPurchasesAndSales;

  /// No description provided for @investmentClearOrAdjustSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear or adjust your search query.'**
  String get investmentClearOrAdjustSearch;

  /// No description provided for @investmentValuationDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Current value and unrealized profit/loss use the latest saved SELL quote for supported assets. Values are indicative and depend on quote freshness; unsupported assets remain unvalued until a price source is connected.'**
  String get investmentValuationDisclaimer;

  /// No description provided for @investmentMarketCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Your invested assets • Market rates'**
  String get investmentMarketCardTitle;

  /// No description provided for @investmentMarketCardDescription.
  ///
  /// In en, this message translates to:
  /// **'Prices are shown only for asset types in your active holdings. India indicative rates are quoted per gram and are not city-specific.'**
  String get investmentMarketCardDescription;

  /// No description provided for @investmentFreshQuote.
  ///
  /// In en, this message translates to:
  /// **'Fresh quote'**
  String get investmentFreshQuote;

  /// No description provided for @investmentDelayedQuote.
  ///
  /// In en, this message translates to:
  /// **'Delayed quote'**
  String get investmentDelayedQuote;

  /// No description provided for @investmentSavedStaleQuote.
  ///
  /// In en, this message translates to:
  /// **'Saved quote • Stale'**
  String get investmentSavedStaleQuote;

  /// No description provided for @investmentPriceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Price unavailable'**
  String get investmentPriceUnavailable;

  /// No description provided for @investmentBuyUnit.
  ///
  /// In en, this message translates to:
  /// **'Buy / {unit}'**
  String investmentBuyUnit(String unit);

  /// No description provided for @investmentSellUnit.
  ///
  /// In en, this message translates to:
  /// **'Sell / {unit}'**
  String investmentSellUnit(String unit);

  /// No description provided for @investmentSourceUpdated.
  ///
  /// In en, this message translates to:
  /// **'Source: {source} • Updated {date}'**
  String investmentSourceUpdated(String source, String date);

  /// No description provided for @investmentNoSavedQuote.
  ///
  /// In en, this message translates to:
  /// **'No saved market quote yet. Open Market Watch to check the latest available rate.'**
  String get investmentNoSavedQuote;

  /// No description provided for @investmentPortfolioSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Holdings, Mutual Funds / CAS & XIRR (separate from Total Balance).'**
  String get investmentPortfolioSubtitle;

  /// No description provided for @investmentMarketWatchSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Current prices & 24h deltas — crisp minimalist quotes.'**
  String get investmentMarketWatchSubtitle;

  /// No description provided for @investmentAnalyticalGraphsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Historical price charts, trend graphs & comparative visuals.'**
  String get investmentAnalyticalGraphsSubtitle;

  /// No description provided for @investmentGoldAssetType.
  ///
  /// In en, this message translates to:
  /// **'Gold'**
  String get investmentGoldAssetType;

  /// No description provided for @investmentSilverAssetType.
  ///
  /// In en, this message translates to:
  /// **'Silver'**
  String get investmentSilverAssetType;

  /// No description provided for @investmentBuyLabel.
  ///
  /// In en, this message translates to:
  /// **'Buy'**
  String get investmentBuyLabel;

  /// No description provided for @investmentSellLabel.
  ///
  /// In en, this message translates to:
  /// **'Sell'**
  String get investmentSellLabel;

  /// No description provided for @investmentCurrentLabel.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get investmentCurrentLabel;

  /// No description provided for @investmentInvestedLabel.
  ///
  /// In en, this message translates to:
  /// **'Invested'**
  String get investmentInvestedLabel;

  /// No description provided for @investmentUnvaluedLabel.
  ///
  /// In en, this message translates to:
  /// **'Unvalued'**
  String get investmentUnvaluedLabel;

  /// No description provided for @investmentGainLossLabel.
  ///
  /// In en, this message translates to:
  /// **'Gain / Loss'**
  String get investmentGainLossLabel;

  /// No description provided for @investmentUndoDeleted.
  ///
  /// In en, this message translates to:
  /// **'\"{asset}\" deleted'**
  String investmentUndoDeleted(String asset);

  /// No description provided for @investmentStocksAssetType.
  ///
  /// In en, this message translates to:
  /// **'Stocks'**
  String get investmentStocksAssetType;

  /// No description provided for @investmentMutualFundsAssetType.
  ///
  /// In en, this message translates to:
  /// **'Mutual Funds'**
  String get investmentMutualFundsAssetType;

  /// No description provided for @investmentOtherAssetType.
  ///
  /// In en, this message translates to:
  /// **'Others'**
  String get investmentOtherAssetType;

  /// No description provided for @investmentBuyFormTitle.
  ///
  /// In en, this message translates to:
  /// **'Buy Investment'**
  String get investmentBuyFormTitle;

  /// No description provided for @investmentSellFormTitle.
  ///
  /// In en, this message translates to:
  /// **'Sell Investment'**
  String get investmentSellFormTitle;

  /// No description provided for @investmentStockNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Reliance Industries, Tata Motors'**
  String get investmentStockNameHint;

  /// No description provided for @investmentFundNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Parag Parikh Flexi Cap, SBI Nifty 50'**
  String get investmentFundNameHint;

  /// No description provided for @investmentOtherNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. NIFTYBEES ETF, Fixed Deposit, PPF'**
  String get investmentOtherNameHint;

  /// No description provided for @investmentMetalNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 24K Gold, Fine Silver'**
  String get investmentMetalNameHint;

  /// No description provided for @investmentFundCodeHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 122639 or search fund name above'**
  String get investmentFundCodeHint;

  /// No description provided for @investmentSymbolHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. RELIANCE, NIFTYBEES'**
  String get investmentSymbolHint;

  /// No description provided for @investmentEnterAssetName.
  ///
  /// In en, this message translates to:
  /// **'Enter asset name'**
  String get investmentEnterAssetName;

  /// No description provided for @investmentFetchRate.
  ///
  /// In en, this message translates to:
  /// **'Fetch rate'**
  String get investmentFetchRate;

  /// No description provided for @investmentAmfiSchemeCode.
  ///
  /// In en, this message translates to:
  /// **'AMFI Scheme Code: {code}'**
  String investmentAmfiSchemeCode(String code);

  /// No description provided for @investmentAvailableQuantity.
  ///
  /// In en, this message translates to:
  /// **'Available: {quantity} {unit}'**
  String investmentAvailableQuantity(String quantity, String unit);

  /// No description provided for @investmentEnterTotalInvested.
  ///
  /// In en, this message translates to:
  /// **'Enter total ₹ invested directly'**
  String get investmentEnterTotalInvested;

  /// No description provided for @investmentAmountBasedEntry.
  ///
  /// In en, this message translates to:
  /// **'Amount-based entry: enter total ₹ invested. Rate defaults to ₹1.'**
  String get investmentAmountBasedEntry;

  /// No description provided for @investmentValidInvestedAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid invested amount'**
  String get investmentValidInvestedAmount;

  /// No description provided for @investmentValidQuantity.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid quantity'**
  String get investmentValidQuantity;

  /// No description provided for @investmentSilverBenchmark.
  ///
  /// In en, this message translates to:
  /// **'Silver benchmark: 999 purity (per gram).'**
  String get investmentSilverBenchmark;

  /// No description provided for @investmentAmountUnit.
  ///
  /// In en, this message translates to:
  /// **'Amt. (₹ invested)'**
  String get investmentAmountUnit;

  /// No description provided for @investmentSavedSideQuote.
  ///
  /// In en, this message translates to:
  /// **'Saved {side} quote • {date} • {source}.'**
  String investmentSavedSideQuote(String side, String date, String source);

  /// No description provided for @investmentLiveSideQuoteNoDate.
  ///
  /// In en, this message translates to:
  /// **'Live {side} quote • {source}.'**
  String investmentLiveSideQuoteNoDate(String side, String source);

  /// No description provided for @investmentLiveSideQuote.
  ///
  /// In en, this message translates to:
  /// **'Live {side} quote • {date} • {source} • {status}.'**
  String investmentLiveSideQuote(
    String side,
    String date,
    String source,
    String status,
  );

  /// No description provided for @investmentMarketClosedRate.
  ///
  /// In en, this message translates to:
  /// **'Market closed on {requested}; using latest published IBJA {purity} rate ({date} • {source}).'**
  String investmentMarketClosedRate(
    String requested,
    String purity,
    String date,
    String source,
  );

  /// No description provided for @investmentAutoFetchedBenchmark.
  ///
  /// In en, this message translates to:
  /// **'Auto-fetched IBJA {purity} rate • {date} • {source}.'**
  String investmentAutoFetchedBenchmark(
    String purity,
    String date,
    String source,
  );

  /// No description provided for @investmentNoIbjaNearby.
  ///
  /// In en, this message translates to:
  /// **'No IBJA rate published near {date}. Enter the actual transaction rate manually.'**
  String investmentNoIbjaNearby(String date);

  /// No description provided for @investmentRateLookupUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Rate auto-fetch unavailable. Enter the transaction rate manually. ({error})'**
  String investmentRateLookupUnavailable(String error);

  /// No description provided for @investmentFetchingHistoricalRate.
  ///
  /// In en, this message translates to:
  /// **'Fetching {side} rate for {date}…'**
  String investmentFetchingHistoricalRate(String side, String date);

  /// No description provided for @investmentFetchingGrowwRate.
  ///
  /// In en, this message translates to:
  /// **'Fetching Groww rate for \"{symbol}\" on {date}…'**
  String investmentFetchingGrowwRate(String symbol, String date);

  /// No description provided for @investmentNoStockCloseNearby.
  ///
  /// In en, this message translates to:
  /// **'No stock close found near {date} for \"{symbol}\". Enter rate manually.'**
  String investmentNoStockCloseNearby(String date, String symbol);

  /// No description provided for @investmentEnterStockOrName.
  ///
  /// In en, this message translates to:
  /// **'Enter a stock symbol or name (e.g. RELIANCE, TCS, Tata Motors) to auto-fetch its date-wise rate.'**
  String get investmentEnterStockOrName;

  /// No description provided for @investmentMarketClosedStockRate.
  ///
  /// In en, this message translates to:
  /// **'Market closed on {requested}; using latest trading close ({date} • {source}).'**
  String investmentMarketClosedStockRate(
    String requested,
    String date,
    String source,
  );

  /// No description provided for @investmentAutoFetchedStockRate.
  ///
  /// In en, this message translates to:
  /// **'Auto-fetched {symbol} • {date} • {source}.'**
  String investmentAutoFetchedStockRate(
    String symbol,
    String date,
    String source,
  );

  /// No description provided for @investmentStockFetchError.
  ///
  /// In en, this message translates to:
  /// **'Could not fetch stock rate for \"{symbol}\": {error}'**
  String investmentStockFetchError(String symbol, String error);

  /// No description provided for @investmentFetchingAmfiNav.
  ///
  /// In en, this message translates to:
  /// **'Fetching AMFI NAV for \"{fund}\" on {date}…'**
  String investmentFetchingAmfiNav(String fund, String date);

  /// No description provided for @investmentNoNavNearby.
  ///
  /// In en, this message translates to:
  /// **'No NAV found near {date} for \"{fund}\". Enter NAV or switch unit to Amt.'**
  String investmentNoNavNearby(String date, String fund);

  /// No description provided for @investmentSearchMutualFundOrCode.
  ///
  /// In en, this message translates to:
  /// **'Search a Mutual Fund scheme name or AMFI code to auto-fetch its date-wise NAV.'**
  String get investmentSearchMutualFundOrCode;

  /// No description provided for @investmentMarketClosedNav.
  ///
  /// In en, this message translates to:
  /// **'No NAV published on {requested}; using latest NAV ({date} • {source}).'**
  String investmentMarketClosedNav(
    String requested,
    String date,
    String source,
  );

  /// No description provided for @investmentAutoFetchedNav.
  ///
  /// In en, this message translates to:
  /// **'Auto-fetched AMFI NAV • {date} • {source}.'**
  String investmentAutoFetchedNav(String date, String source);

  /// No description provided for @investmentFundNavError.
  ///
  /// In en, this message translates to:
  /// **'Could not fetch mutual fund NAV: {error}'**
  String investmentFundNavError(String error);

  /// No description provided for @searchAccountBalance.
  ///
  /// In en, this message translates to:
  /// **'Account balance: {currency}{balance}'**
  String searchAccountBalance(String currency, String balance);

  /// No description provided for @searchHoldingDetails.
  ///
  /// In en, this message translates to:
  /// **'Holding ({assetType}) • Qty {quantity} • Invested {currency}{amount}'**
  String searchHoldingDetails(
    String assetType,
    String quantity,
    String currency,
    String amount,
  );

  /// No description provided for @marketCopperFetchError.
  ///
  /// In en, this message translates to:
  /// **'Copper LME: {error}'**
  String marketCopperFetchError(String error);

  /// No description provided for @marketHistogramFrequencyCount.
  ///
  /// In en, this message translates to:
  /// **'{count} bar(s)'**
  String marketHistogramFrequencyCount(int count);

  /// No description provided for @marketRemovedStockWatchlist.
  ///
  /// In en, this message translates to:
  /// **'Removed {symbol} from watchlist'**
  String marketRemovedStockWatchlist(String symbol);

  /// No description provided for @transactionSaveTransaction.
  ///
  /// In en, this message translates to:
  /// **'Save Transaction'**
  String get transactionSaveTransaction;

  /// No description provided for @transactionSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get transactionSaving;

  /// No description provided for @transactionAccountChoice.
  ///
  /// In en, this message translates to:
  /// **'{name} ({type} • {currency}{balance})'**
  String transactionAccountChoice(
    String name,
    String type,
    String currency,
    String balance,
  );

  /// No description provided for @transactionAccountBalance.
  ///
  /// In en, this message translates to:
  /// **'{name} ({currency}{balance})'**
  String transactionAccountBalance(
    String name,
    String currency,
    String balance,
  );

  /// No description provided for @transactionBankType.
  ///
  /// In en, this message translates to:
  /// **'Bank'**
  String get transactionBankType;

  /// No description provided for @statementNoTransactionsSelected.
  ///
  /// In en, this message translates to:
  /// **'No transactions selected to import.'**
  String get statementNoTransactionsSelected;

  /// No description provided for @transactionChooseDifferentAccounts.
  ///
  /// In en, this message translates to:
  /// **'Choose two different accounts or cards for transfer.'**
  String get transactionChooseDifferentAccounts;

  /// No description provided for @transactionAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Transaction'**
  String get transactionAddTitle;

  /// No description provided for @transactionScanBill.
  ///
  /// In en, this message translates to:
  /// **'Scan Bill'**
  String get transactionScanBill;

  /// No description provided for @transactionExpenseMode.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get transactionExpenseMode;

  /// No description provided for @transactionIncomeMode.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get transactionIncomeMode;

  /// No description provided for @transactionTransferMode.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get transactionTransferMode;

  /// No description provided for @transactionEmergencyMode.
  ///
  /// In en, this message translates to:
  /// **'Emergency'**
  String get transactionEmergencyMode;

  /// No description provided for @transactionTransferDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Moves money between Cash, Cards, and Bank/UPI accounts without affecting Total Balance, Total Income, or Total Expense.'**
  String get transactionTransferDisclaimer;

  /// No description provided for @transactionTwoAccountsRequired.
  ///
  /// In en, this message translates to:
  /// **'Create at least two accounts or cards to record a transfer.'**
  String get transactionTwoAccountsRequired;

  /// No description provided for @emergencyConfirmPayment.
  ///
  /// In en, this message translates to:
  /// **'Confirm emergency payment'**
  String get emergencyConfirmPayment;

  /// No description provided for @emergencyConfirmUpdate.
  ///
  /// In en, this message translates to:
  /// **'Confirm emergency update'**
  String get emergencyConfirmUpdate;

  /// No description provided for @emergencyUpdateAction.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get emergencyUpdateAction;

  /// No description provided for @emergencyConfirmAndSave.
  ///
  /// In en, this message translates to:
  /// **'Confirm & Save'**
  String get emergencyConfirmAndSave;

  /// No description provided for @emergencyConfirmAndUpdate.
  ///
  /// In en, this message translates to:
  /// **'Confirm & Update'**
  String get emergencyConfirmAndUpdate;

  /// No description provided for @emergencySaveAction.
  ///
  /// In en, this message translates to:
  /// **'Save Emergency'**
  String get emergencySaveAction;

  /// No description provided for @emergencySavingStatus.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get emergencySavingStatus;

  /// No description provided for @emergencyUpdatingStatus.
  ///
  /// In en, this message translates to:
  /// **'Updating…'**
  String get emergencyUpdatingStatus;

  /// No description provided for @emergencyAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Emergency Payment'**
  String get emergencyAddTitle;

  /// No description provided for @emergencyEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Emergency Payment'**
  String get emergencyEditTitle;

  /// No description provided for @emergencyDescription.
  ///
  /// In en, this message translates to:
  /// **'Deducts from the selected account, requires a reason, and is excluded from normal budget spending.'**
  String get emergencyDescription;

  /// No description provided for @emergencyValidation.
  ///
  /// In en, this message translates to:
  /// **'Enter a description, valid amount and emergency reason.'**
  String get emergencyValidation;

  /// No description provided for @transferBetweenAccountsTitle.
  ///
  /// In en, this message translates to:
  /// **'Transfer Between Accounts'**
  String get transferBetweenAccountsTitle;

  /// No description provided for @transferDescription.
  ///
  /// In en, this message translates to:
  /// **'Moves funds cleanly between Cash, Cards, and Bank/UPI accounts without changing Total Balance or inflating expenses.'**
  String get transferDescription;

  /// No description provided for @transferNoteHintExample.
  ///
  /// In en, this message translates to:
  /// **'e.g. ATM withdrawal, UPI top-up'**
  String get transferNoteHintExample;

  /// No description provided for @transferInProgress.
  ///
  /// In en, this message translates to:
  /// **'Transferring...'**
  String get transferInProgress;

  /// No description provided for @transferConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm Transfer'**
  String get transferConfirm;

  /// No description provided for @refundUpdatedRate.
  ///
  /// In en, this message translates to:
  /// **'Updated reference rate: {rate}% p.a. ({source})'**
  String refundUpdatedRate(String rate, String source);

  /// No description provided for @refundUsingRateFallback.
  ///
  /// In en, this message translates to:
  /// **'Public sources unavailable; using {rate}% p.a. ({source})'**
  String refundUsingRateFallback(String rate, String source);

  /// No description provided for @refundExpectedAmountCurrency.
  ///
  /// In en, this message translates to:
  /// **'Expected Refund ({currency})'**
  String refundExpectedAmountCurrency(String currency);

  /// No description provided for @refundActualReceivedCurrency.
  ///
  /// In en, this message translates to:
  /// **'Actual Received ({currency})'**
  String refundActualReceivedCurrency(String currency);

  /// No description provided for @refundAccountOption.
  ///
  /// In en, this message translates to:
  /// **'{name} ({type})'**
  String refundAccountOption(String name, String type);

  /// No description provided for @refundEtaDate.
  ///
  /// In en, this message translates to:
  /// **'ETA: {date}'**
  String refundEtaDate(String date);

  /// No description provided for @refundDefaultEtaDays.
  ///
  /// In en, this message translates to:
  /// **'Default ETA: {days} days'**
  String refundDefaultEtaDays(int days);

  /// No description provided for @refundOverdueCount.
  ///
  /// In en, this message translates to:
  /// **'{count} Overdue'**
  String refundOverdueCount(int count);

  /// No description provided for @refundNoDuplicatesMonth.
  ///
  /// In en, this message translates to:
  /// **'No duplicate deductions tracked in {month}. Same-UTR PhonePe/GPay + Bank SMS alerts auto-merge silently; real double deductions appear here.'**
  String refundNoDuplicatesMonth(String month);

  /// No description provided for @refundDuplicateEvents.
  ///
  /// In en, this message translates to:
  /// **'Duplicate Events'**
  String get refundDuplicateEvents;

  /// No description provided for @refundExtraChargeCount.
  ///
  /// In en, this message translates to:
  /// **'{count} extra charge(s)'**
  String refundExtraChargeCount(int count);

  /// No description provided for @refundExtraDeducted.
  ///
  /// In en, this message translates to:
  /// **'Extra Deducted'**
  String get refundExtraDeducted;

  /// No description provided for @refundThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get refundThisMonth;

  /// No description provided for @refundRefundReceived.
  ///
  /// In en, this message translates to:
  /// **'Refund Received'**
  String get refundRefundReceived;

  /// No description provided for @refundSettledCount.
  ///
  /// In en, this message translates to:
  /// **'{count} settled'**
  String refundSettledCount(int count);

  /// No description provided for @refundPendingRefund.
  ///
  /// In en, this message translates to:
  /// **'Pending Refund'**
  String get refundPendingRefund;

  /// No description provided for @refundPendingCountEta.
  ///
  /// In en, this message translates to:
  /// **'{count} pending • {eta}'**
  String refundPendingCountEta(int count, String eta);

  /// No description provided for @refundReferenceRate.
  ///
  /// In en, this message translates to:
  /// **'Reference Interest Rate: {rate}% p.a.'**
  String refundReferenceRate(String rate);

  /// No description provided for @refundDefaultBenchmarkAsOf.
  ///
  /// In en, this message translates to:
  /// **'Indicative default benchmark (6.00% p.a., editable) • As of {date}'**
  String refundDefaultBenchmarkAsOf(String date);

  /// No description provided for @refundSourceAsOf.
  ///
  /// In en, this message translates to:
  /// **'{source} • As of {date}'**
  String refundSourceAsOf(String source, String date);

  /// No description provided for @refundStatusExpectedBy.
  ///
  /// In en, this message translates to:
  /// **'Expected by {date} ({days}d overdue)'**
  String refundStatusExpectedBy(String date, int days);

  /// No description provided for @refundExpectedEta.
  ///
  /// In en, this message translates to:
  /// **'Expected ETA: {date}'**
  String refundExpectedEta(String date);

  /// No description provided for @refundUtr.
  ///
  /// In en, this message translates to:
  /// **'UTR: {reference}'**
  String refundUtr(String reference);

  /// No description provided for @refundDaysBlocked.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String refundDaysBlocked(int days);

  /// No description provided for @refundInterestAtRate.
  ///
  /// In en, this message translates to:
  /// **'Est. Interest ({rate}%)'**
  String refundInterestAtRate(String rate);

  /// No description provided for @refundRateExplanation.
  ///
  /// In en, this message translates to:
  /// **'Used only to estimate opportunity interest while funds are blocked. Informational only.'**
  String get refundRateExplanation;

  /// No description provided for @refundReceivedStatus.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get refundReceivedStatus;

  /// No description provided for @refundPendingStatus.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get refundPendingStatus;

  /// No description provided for @refundRecoveredDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Recovered duplicate charge'**
  String get refundRecoveredDuplicate;

  /// No description provided for @refundNoEntriesTitle.
  ///
  /// In en, this message translates to:
  /// **'No Refund Entries Yet'**
  String get refundNoEntriesTitle;

  /// No description provided for @refundNoEntriesDescription.
  ///
  /// In en, this message translates to:
  /// **'Log duplicate bank deductions, cancelled online orders, or delayed settlements to track days held and interest impact.'**
  String get refundNoEntriesDescription;

  /// No description provided for @refundDaysBlockedLabel.
  ///
  /// In en, this message translates to:
  /// **'Days Blocked'**
  String get refundDaysBlockedLabel;

  /// No description provided for @refundBlockedDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Blocked Date'**
  String get refundBlockedDateLabel;

  /// No description provided for @refundExpectedRefundLabel.
  ///
  /// In en, this message translates to:
  /// **'Expected Refund'**
  String get refundExpectedRefundLabel;

  /// No description provided for @refundFinalExpectedLabel.
  ///
  /// In en, this message translates to:
  /// **'Final Expected'**
  String get refundFinalExpectedLabel;

  /// No description provided for @refundReceivedDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Received Date'**
  String get refundReceivedDateLabel;

  /// No description provided for @refundActualReceivedLabel.
  ///
  /// In en, this message translates to:
  /// **'Actual Received'**
  String get refundActualReceivedLabel;

  /// No description provided for @refundDifferenceLabel.
  ///
  /// In en, this message translates to:
  /// **'Difference'**
  String get refundDifferenceLabel;

  /// No description provided for @refundRateBasis.
  ///
  /// In en, this message translates to:
  /// **'Rate basis: {source}'**
  String refundRateBasis(String source);

  /// No description provided for @refundNote.
  ///
  /// In en, this message translates to:
  /// **'Note: {note}'**
  String refundNote(String note);

  /// No description provided for @marketChartsLiveCandlesTitle.
  ///
  /// In en, this message translates to:
  /// **'Market Charts & Live Candles'**
  String get marketChartsLiveCandlesTitle;

  /// No description provided for @marketVisibleGraphSeries.
  ///
  /// In en, this message translates to:
  /// **'Visible Graphs & Series'**
  String get marketVisibleGraphSeries;

  /// No description provided for @marketLiveBadge.
  ///
  /// In en, this message translates to:
  /// **'LIVE'**
  String get marketLiveBadge;

  /// No description provided for @marketDailyBenchmarkHint.
  ///
  /// In en, this message translates to:
  /// **'Daily benchmark feed publishes a daily settlement rate (no intraday O/H/L).'**
  String get marketDailyBenchmarkHint;

  /// No description provided for @marketOpenGoldLiveCandles.
  ///
  /// In en, this message translates to:
  /// **'Open 1D Live Candles (GOLDBEES.NS)'**
  String get marketOpenGoldLiveCandles;

  /// No description provided for @marketOpenSilverLiveCandles.
  ///
  /// In en, this message translates to:
  /// **'Open 1D Live Candles (SILVERBEES.NS)'**
  String get marketOpenSilverLiveCandles;

  /// No description provided for @marketOhlLabel.
  ///
  /// In en, this message translates to:
  /// **'O / H'**
  String get marketOhlLabel;

  /// No description provided for @marketLcLabel.
  ///
  /// In en, this message translates to:
  /// **'L / C'**
  String get marketLcLabel;

  /// No description provided for @marketPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get marketPriceLabel;

  /// No description provided for @refundTotalExpected.
  ///
  /// In en, this message translates to:
  /// **'Total Refund Expected'**
  String get refundTotalExpected;

  /// No description provided for @refundTotalTimeBlocked.
  ///
  /// In en, this message translates to:
  /// **'Total Time Blocked'**
  String get refundTotalTimeBlocked;

  /// No description provided for @refundTotalReceived.
  ///
  /// In en, this message translates to:
  /// **'Total Refund Received'**
  String get refundTotalReceived;

  /// No description provided for @refundTotalEstimatedInterest.
  ///
  /// In en, this message translates to:
  /// **'Total Est. Interest'**
  String get refundTotalEstimatedInterest;

  /// No description provided for @refundNetDifference.
  ///
  /// In en, this message translates to:
  /// **'Net Difference'**
  String get refundNetDifference;

  /// No description provided for @refundPendingSettled.
  ///
  /// In en, this message translates to:
  /// **'{pending} pending • {received} settled'**
  String refundPendingSettled(int pending, int received);

  /// No description provided for @refundAcrossTrackerEntries.
  ///
  /// In en, this message translates to:
  /// **'Across {count} tracker entries'**
  String refundAcrossTrackerEntries(int count);

  /// No description provided for @refundInformationalUnlessLogged.
  ///
  /// In en, this message translates to:
  /// **'Informational unless logged'**
  String get refundInformationalUnlessLogged;

  /// No description provided for @refundInstitutionOpportunityCost.
  ///
  /// In en, this message translates to:
  /// **'Institution opportunity cost'**
  String get refundInstitutionOpportunityCost;

  /// No description provided for @refundActualVsExpectedInterest.
  ///
  /// In en, this message translates to:
  /// **'Actual vs expected + interest'**
  String get refundActualVsExpectedInterest;

  /// No description provided for @authCloseAccountForm.
  ///
  /// In en, this message translates to:
  /// **'Close account form'**
  String get authCloseAccountForm;

  /// No description provided for @authCreateAnotherAccount.
  ///
  /// In en, this message translates to:
  /// **'Create Another Account'**
  String get authCreateAnotherAccount;

  /// No description provided for @authAddExistingAccount.
  ///
  /// In en, this message translates to:
  /// **'Add Existing Account'**
  String get authAddExistingAccount;

  /// No description provided for @widgetThemeEmerald.
  ///
  /// In en, this message translates to:
  /// **'Emerald'**
  String get widgetThemeEmerald;

  /// No description provided for @widgetThemeMidnight.
  ///
  /// In en, this message translates to:
  /// **'Midnight'**
  String get widgetThemeMidnight;

  /// No description provided for @widgetThemeMinimalWhite.
  ///
  /// In en, this message translates to:
  /// **'Minimal White'**
  String get widgetThemeMinimalWhite;

  /// No description provided for @widgetThemeAmber.
  ///
  /// In en, this message translates to:
  /// **'Amber'**
  String get widgetThemeAmber;

  /// No description provided for @widgetThemeOcean.
  ///
  /// In en, this message translates to:
  /// **'Ocean'**
  String get widgetThemeOcean;

  /// No description provided for @widgetPresetEmeraldAurora.
  ///
  /// In en, this message translates to:
  /// **'Emerald Aurora'**
  String get widgetPresetEmeraldAurora;

  /// No description provided for @widgetPresetSunsetMesh.
  ///
  /// In en, this message translates to:
  /// **'Sunset Mesh'**
  String get widgetPresetSunsetMesh;

  /// No description provided for @widgetPresetMinimalSlate.
  ///
  /// In en, this message translates to:
  /// **'Minimal Slate'**
  String get widgetPresetMinimalSlate;

  /// No description provided for @widgetPresetNightHorizon.
  ///
  /// In en, this message translates to:
  /// **'Night Horizon'**
  String get widgetPresetNightHorizon;

  /// No description provided for @couldNotRefreshWidgets.
  ///
  /// In en, this message translates to:
  /// **'Could not refresh widgets: {error}'**
  String couldNotRefreshWidgets(String error);

  /// No description provided for @widgetDirectPinUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Your launcher does not support direct pinning. Long-press the Home Screen and pick MyMoney under Widgets.'**
  String get widgetDirectPinUnsupported;

  /// No description provided for @confirmWidgetPinPrompt.
  ///
  /// In en, this message translates to:
  /// **'Confirm the widget prompt on your Android Home Screen.'**
  String get confirmWidgetPinPrompt;

  /// No description provided for @couldNotOpenWidgetPinPrompt.
  ///
  /// In en, this message translates to:
  /// **'Could not open the widget pin prompt. Try adding MyMoney from the launcher widget picker.'**
  String get couldNotOpenWidgetPinPrompt;

  /// No description provided for @widgetPinFailed.
  ///
  /// In en, this message translates to:
  /// **'Widget pin failed: {error}'**
  String widgetPinFailed(String error);

  /// No description provided for @iosWidgetGuideStepOne.
  ///
  /// In en, this message translates to:
  /// **'Long-press an empty area on your iOS Home Screen until icons jiggle.'**
  String get iosWidgetGuideStepOne;

  /// No description provided for @iosWidgetGuideStepTwo.
  ///
  /// In en, this message translates to:
  /// **'Tap Edit (or the + button in the top-left corner), then choose Add Widget.'**
  String get iosWidgetGuideStepTwo;

  /// No description provided for @iosWidgetGuideStepThree.
  ///
  /// In en, this message translates to:
  /// **'Search for MyMoney, pick your preferred widget size, and tap Add Widget.'**
  String get iosWidgetGuideStepThree;

  /// No description provided for @macWidgetGuideTitle.
  ///
  /// In en, this message translates to:
  /// **'macOS Menu Bar & Widgets'**
  String get macWidgetGuideTitle;

  /// No description provided for @macWidgetGuideStepOne.
  ///
  /// In en, this message translates to:
  /// **'Look for the MyMoney M icon in the macOS menu bar for instant balance and quick-add.'**
  String get macWidgetGuideStepOne;

  /// No description provided for @macWidgetGuideStepTwo.
  ///
  /// In en, this message translates to:
  /// **'To pin desktop widgets, right-click the desktop, choose Edit Widgets, then search MyMoney.'**
  String get macWidgetGuideStepTwo;

  /// No description provided for @windowsWidgetGuideTitle.
  ///
  /// In en, this message translates to:
  /// **'Windows Tray Quick Access'**
  String get windowsWidgetGuideTitle;

  /// No description provided for @windowsWidgetGuideStepOne.
  ///
  /// In en, this message translates to:
  /// **'Look for the MyMoney M icon in the Windows System Tray (near the clock).'**
  String get windowsWidgetGuideStepOne;

  /// No description provided for @windowsWidgetGuideStepTwo.
  ///
  /// In en, this message translates to:
  /// **'Right-click the tray icon to jump to Add Expense, Add Income, Markets, or Calculator.'**
  String get windowsWidgetGuideStepTwo;

  /// No description provided for @pinWidgetToHomeScreen.
  ///
  /// In en, this message translates to:
  /// **'Pin Widget to Home Screen'**
  String get pinWidgetToHomeScreen;

  /// No description provided for @quickAccessDesktopWidgets.
  ///
  /// In en, this message translates to:
  /// **'Quick Access & Desktop Widgets'**
  String get quickAccessDesktopWidgets;

  /// No description provided for @androidWidgetCardDescription.
  ///
  /// In en, this message translates to:
  /// **'Pick a MyMoney widget and pin it directly to your Android Home Screen.'**
  String get androidWidgetCardDescription;

  /// No description provided for @iosWidgetCardDescription.
  ///
  /// In en, this message translates to:
  /// **'Follow a 3-step guide to place MyMoney widgets on your iOS Home Screen and sync data instantly.'**
  String get iosWidgetCardDescription;

  /// No description provided for @desktopWidgetCardDescription.
  ///
  /// In en, this message translates to:
  /// **'Keep MyMoney balance and quick-add shortcuts handy from your Menu Bar or System Tray.'**
  String get desktopWidgetCardDescription;

  /// No description provided for @addToHomeScreen.
  ///
  /// In en, this message translates to:
  /// **'Add to Home Screen'**
  String get addToHomeScreen;

  /// No description provided for @showSetupGuide.
  ///
  /// In en, this message translates to:
  /// **'Show Setup Guide'**
  String get showSetupGuide;

  /// No description provided for @widgetNotSyncedYet.
  ///
  /// In en, this message translates to:
  /// **'Not synced yet'**
  String get widgetNotSyncedYet;

  /// No description provided for @showBalanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Show balance'**
  String get showBalanceLabel;

  /// No description provided for @hideBalanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Hide balance'**
  String get hideBalanceLabel;

  /// No description provided for @widgetSyncedAt.
  ///
  /// In en, this message translates to:
  /// **'{date} at {time}'**
  String widgetSyncedAt(String date, String time);

  /// No description provided for @syncingLabel.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get syncingLabel;

  /// No description provided for @refreshLabel.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refreshLabel;

  /// No description provided for @transferLabel.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get transferLabel;

  /// No description provided for @marketsLabel.
  ///
  /// In en, this message translates to:
  /// **'Markets'**
  String get marketsLabel;

  /// No description provided for @analyticsLabel.
  ///
  /// In en, this message translates to:
  /// **'Analytics'**
  String get analyticsLabel;

  /// No description provided for @calculatorLabel.
  ///
  /// In en, this message translates to:
  /// **'Calculator'**
  String get calculatorLabel;

  /// No description provided for @savingsLabel.
  ///
  /// In en, this message translates to:
  /// **'Savings'**
  String get savingsLabel;

  /// No description provided for @expenseAbbreviation.
  ///
  /// In en, this message translates to:
  /// **'− Exp'**
  String get expenseAbbreviation;

  /// No description provided for @incomeAbbreviation.
  ///
  /// In en, this message translates to:
  /// **'+ Inc'**
  String get incomeAbbreviation;

  /// No description provided for @calculatorAbbreviation.
  ///
  /// In en, this message translates to:
  /// **'Calc'**
  String get calculatorAbbreviation;

  /// No description provided for @widgetPlatformAvailability.
  ///
  /// In en, this message translates to:
  /// **'• Android: 4 home-screen widgets (Quick Balance, Monthly Summary, Market Rates, Recent Transactions).\n• iOS & macOS: Home Screen and desktop widgets sync automatically with your latest balance and theme.\n• Windows: System tray quick-access menu for balance, adding income or expenses, markets, and calculator.'**
  String get widgetPlatformAvailability;

  /// No description provided for @settingsSavedCloudSyncUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Saved on this device; cloud settings sync is unavailable.'**
  String get settingsSavedCloudSyncUnavailable;

  /// No description provided for @notSetLabel.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get notSetLabel;

  /// No description provided for @phoneVerified.
  ///
  /// In en, this message translates to:
  /// **'Phone verified'**
  String get phoneVerified;

  /// No description provided for @verifyPhone.
  ///
  /// In en, this message translates to:
  /// **'Verify phone'**
  String get verifyPhone;

  /// No description provided for @linkPhone.
  ///
  /// In en, this message translates to:
  /// **'Link phone'**
  String get linkPhone;

  /// No description provided for @emailVerified.
  ///
  /// In en, this message translates to:
  /// **'Email verified'**
  String get emailVerified;

  /// No description provided for @verifyEmail.
  ///
  /// In en, this message translates to:
  /// **'Verify email'**
  String get verifyEmail;

  /// No description provided for @dateOfBirthLabel.
  ///
  /// In en, this message translates to:
  /// **'Date of Birth'**
  String get dateOfBirthLabel;

  /// No description provided for @accountAgeYears.
  ///
  /// In en, this message translates to:
  /// **'{age, plural, one{{age} year} other{{age} years}}'**
  String accountAgeYears(int age);

  /// No description provided for @phoneNumberOptional.
  ///
  /// In en, this message translates to:
  /// **'Phone Number (optional)'**
  String get phoneNumberOptional;

  /// No description provided for @notLinkedLabel.
  ///
  /// In en, this message translates to:
  /// **'Not linked'**
  String get notLinkedLabel;

  /// No description provided for @checkingSecuritySettings.
  ///
  /// In en, this message translates to:
  /// **'Checking security settings…'**
  String get checkingSecuritySettings;

  /// No description provided for @optionalTwoFactorAuthentication.
  ///
  /// In en, this message translates to:
  /// **'Optional two-factor authentication'**
  String get optionalTwoFactorAuthentication;

  /// No description provided for @authenticatorAppEnabledDescription.
  ///
  /// In en, this message translates to:
  /// **'Enabled · your authenticator app protects this account'**
  String get authenticatorAppEnabledDescription;

  /// No description provided for @appLockEnabledDescription.
  ///
  /// In en, this message translates to:
  /// **'Protected with biometric or device lock on launch and resume'**
  String get appLockEnabledDescription;

  /// No description provided for @appLockEnableDescription.
  ///
  /// In en, this message translates to:
  /// **'Require fingerprint, Face ID, Touch ID, or device lock'**
  String get appLockEnableDescription;

  /// No description provided for @appLockSupportedDescription.
  ///
  /// In en, this message translates to:
  /// **'Supported on Android and macOS devices with screen lock'**
  String get appLockSupportedDescription;

  /// No description provided for @cloudSyncDisabledByAdminDescription.
  ///
  /// In en, this message translates to:
  /// **'Cloud Sync is disabled by admin. Your data remains saved on this device.'**
  String get cloudSyncDisabledByAdminDescription;

  /// No description provided for @cloudSyncLocalStandby.
  ///
  /// In en, this message translates to:
  /// **'Saved locally on this device · Cloud sync standby'**
  String get cloudSyncLocalStandby;

  /// No description provided for @verifyEmailForCloudSync.
  ///
  /// In en, this message translates to:
  /// **'Verify your email above to sync across macOS, Android & Web'**
  String get verifyEmailForCloudSync;

  /// No description provided for @cloudChangesReadyToSync.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} change ready to sync across devices} other{{count} changes ready to sync across devices}}'**
  String cloudChangesReadyToSync(int count);

  /// No description provided for @cloudSyncReadyAcrossDevices.
  ///
  /// In en, this message translates to:
  /// **'Ready to sync across macOS, Android & Web'**
  String get cloudSyncReadyAcrossDevices;

  /// No description provided for @cloudSyncComplete.
  ///
  /// In en, this message translates to:
  /// **'Cloud sync complete'**
  String get cloudSyncComplete;

  /// No description provided for @disabledByAdminLabel.
  ///
  /// In en, this message translates to:
  /// **'Disabled by admin'**
  String get disabledByAdminLabel;

  /// No description provided for @syncNowLabel.
  ///
  /// In en, this message translates to:
  /// **'Sync Now'**
  String get syncNowLabel;

  /// No description provided for @ageAutoCalculatedFromDob.
  ///
  /// In en, this message translates to:
  /// **'Auto-calculated from DOB'**
  String get ageAutoCalculatedFromDob;

  /// No description provided for @setDateOfBirth.
  ///
  /// In en, this message translates to:
  /// **'Set DOB'**
  String get setDateOfBirth;

  /// No description provided for @phoneNumberWithCountry.
  ///
  /// In en, this message translates to:
  /// **'Phone Number (optional, {countryCode})'**
  String phoneNumberWithCountry(String countryCode);

  /// No description provided for @couldNotSaveProfile.
  ///
  /// In en, this message translates to:
  /// **'Could not save profile: {error}'**
  String couldNotSaveProfile(String error);

  /// No description provided for @marketDateAtTime.
  ///
  /// In en, this message translates to:
  /// **'{date} at {time}'**
  String marketDateAtTime(String date, String time);

  /// No description provided for @marketYahooCopperSource.
  ///
  /// In en, this message translates to:
  /// **'Yahoo Finance HG=F copper futures'**
  String get marketYahooCopperSource;

  /// No description provided for @marketWestmetallCopperSource.
  ///
  /// In en, this message translates to:
  /// **'Westmetall LME Copper cash'**
  String get marketWestmetallCopperSource;

  /// No description provided for @indicatorSmaDescription.
  ///
  /// In en, this message translates to:
  /// **'20-period Simple Moving Average'**
  String get indicatorSmaDescription;

  /// No description provided for @indicatorEmaFastDescription.
  ///
  /// In en, this message translates to:
  /// **'9-period Exponential Moving Average (fast trend)'**
  String get indicatorEmaFastDescription;

  /// No description provided for @indicatorEmaMediumDescription.
  ///
  /// In en, this message translates to:
  /// **'20-period Exponential Moving Average (medium trend)'**
  String get indicatorEmaMediumDescription;

  /// No description provided for @indicatorBollingerDescription.
  ///
  /// In en, this message translates to:
  /// **'Bollinger Bands (20 SMA ± 2σ volatility envelope)'**
  String get indicatorBollingerDescription;

  /// No description provided for @indicatorVwapDescription.
  ///
  /// In en, this message translates to:
  /// **'Volume-Weighted Average Price'**
  String get indicatorVwapDescription;

  /// No description provided for @indicatorRsiDescription.
  ///
  /// In en, this message translates to:
  /// **'Relative Strength Index (14) momentum oscillator'**
  String get indicatorRsiDescription;

  /// No description provided for @indicatorMacdDescription.
  ///
  /// In en, this message translates to:
  /// **'Moving Average Convergence Divergence (12, 26, 9)'**
  String get indicatorMacdDescription;

  /// No description provided for @marketLowLabel.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get marketLowLabel;

  /// No description provided for @marketHighLabel.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get marketHighLabel;

  /// No description provided for @marketAverageLabel.
  ///
  /// In en, this message translates to:
  /// **'Average'**
  String get marketAverageLabel;

  /// No description provided for @marketChangeLabel.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get marketChangeLabel;

  /// No description provided for @marketRecordsLabel.
  ///
  /// In en, this message translates to:
  /// **'Records'**
  String get marketRecordsLabel;

  /// No description provided for @marketAverageChartHint.
  ///
  /// In en, this message translates to:
  /// **'Green ≥ average • Red < average • Pinch or wheel to zoom'**
  String get marketAverageChartHint;

  /// No description provided for @marketIntradayMovementTitle.
  ///
  /// In en, this message translates to:
  /// **'Intraday / step percentage movement'**
  String get marketIntradayMovementTitle;

  /// No description provided for @marketDailyMovementTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily percentage movement'**
  String get marketDailyMovementTitle;

  /// No description provided for @marketMovementSummary.
  ///
  /// In en, this message translates to:
  /// **'Avg {average} • Best {best} • Worst {worst}'**
  String marketMovementSummary(String average, String best, String worst);

  /// No description provided for @marketMoveLabel.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get marketMoveLabel;

  /// No description provided for @marketOverallWeeklyAverage.
  ///
  /// In en, this message translates to:
  /// **'Overall weekly avg ₹{value}'**
  String marketOverallWeeklyAverage(String value);

  /// No description provided for @marketHistogramRecordCount.
  ///
  /// In en, this message translates to:
  /// **'{count} total records across price bands'**
  String marketHistogramRecordCount(int count);

  /// No description provided for @marketBandLabel.
  ///
  /// In en, this message translates to:
  /// **'Band {index}'**
  String marketBandLabel(int index);

  /// No description provided for @marketFrequencyLabel.
  ///
  /// In en, this message translates to:
  /// **'Frequency'**
  String get marketFrequencyLabel;

  /// No description provided for @marketStockComparisonTitle.
  ///
  /// In en, this message translates to:
  /// **'Stock vs Gold/Silver/Copper performance (indexed to 100)'**
  String get marketStockComparisonTitle;

  /// No description provided for @marketAssetComparisonTitle.
  ///
  /// In en, this message translates to:
  /// **'Gold vs Silver vs Copper performance (indexed to 100)'**
  String get marketAssetComparisonTitle;

  /// No description provided for @marketCopperSource.
  ///
  /// In en, this message translates to:
  /// **'Copper source: {source}'**
  String marketCopperSource(String source);

  /// No description provided for @marketAlignedPoint.
  ///
  /// In en, this message translates to:
  /// **'Aligned Point {index}'**
  String marketAlignedPoint(int index);

  /// No description provided for @marketGoldPurityLabel.
  ///
  /// In en, this message translates to:
  /// **'Gold {purity}'**
  String marketGoldPurityLabel(String purity);

  /// No description provided for @marketCopperLmeLabel.
  ///
  /// In en, this message translates to:
  /// **'Copper LME'**
  String get marketCopperLmeLabel;

  /// No description provided for @marketStockSymbolLabel.
  ///
  /// In en, this message translates to:
  /// **'Stock {symbol}'**
  String marketStockSymbolLabel(String symbol);

  /// No description provided for @authWelcomeHeroTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to\nMyMoney'**
  String get authWelcomeHeroTitle;

  /// No description provided for @authWelcomeHeroDescription.
  ///
  /// In en, this message translates to:
  /// **'Track every rupee, plan smarter, and stay in control of your money — all in one calm, clear place.'**
  String get authWelcomeHeroDescription;

  /// No description provided for @authCashCardUpi.
  ///
  /// In en, this message translates to:
  /// **'Cash + Card + UPI'**
  String get authCashCardUpi;

  /// No description provided for @authKeyLockTwoFactor.
  ///
  /// In en, this message translates to:
  /// **'Key-Lock 2FA'**
  String get authKeyLockTwoFactor;

  /// No description provided for @authPerUserVaults.
  ///
  /// In en, this message translates to:
  /// **'Per-User Vaults'**
  String get authPerUserVaults;

  /// No description provided for @authGetStarted.
  ///
  /// In en, this message translates to:
  /// **'GET STARTED'**
  String get authGetStarted;

  /// No description provided for @authChooseHowToEnter.
  ///
  /// In en, this message translates to:
  /// **'Choose how to enter'**
  String get authChooseHowToEnter;

  /// No description provided for @authChooseHowToEnterDescription.
  ///
  /// In en, this message translates to:
  /// **'Sign in to pick up where you left off, or create a separate encrypted profile.'**
  String get authChooseHowToEnterDescription;

  /// No description provided for @authUnlockRememberedAccount.
  ///
  /// In en, this message translates to:
  /// **'Unlock @{username} with Password'**
  String authUnlockRememberedAccount(String username);

  /// No description provided for @authSwitchAccountAnotherUser.
  ///
  /// In en, this message translates to:
  /// **'Switch account / Sign in as another user'**
  String get authSwitchAccountAnotherUser;

  /// No description provided for @authLoginExistingAccount.
  ///
  /// In en, this message translates to:
  /// **'Log in to an existing account'**
  String get authLoginExistingAccount;

  /// No description provided for @authCreateNewAccount.
  ///
  /// In en, this message translates to:
  /// **'Create a new account'**
  String get authCreateNewAccount;

  /// No description provided for @authLocalProfilesDevice.
  ///
  /// In en, this message translates to:
  /// **'LOCAL PROFILES ON THIS DEVICE'**
  String get authLocalProfilesDevice;

  /// No description provided for @authLastSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Last signed in · {name}'**
  String authLastSignedIn(String name);

  /// No description provided for @authPasswordRequiredOnLaunch.
  ///
  /// In en, this message translates to:
  /// **'@{username} · Password required on launch'**
  String authPasswordRequiredOnLaunch(String username);

  /// No description provided for @authMoneyMadeClear.
  ///
  /// In en, this message translates to:
  /// **'MONEY, MADE CLEAR'**
  String get authMoneyMadeClear;

  /// No description provided for @authWelcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome\nBack!'**
  String get authWelcomeBack;

  /// No description provided for @authWelcomeBackDescription.
  ///
  /// In en, this message translates to:
  /// **'Sign in to pick up where you left off and see what your money is doing.'**
  String get authWelcomeBackDescription;

  /// No description provided for @authYourMoneyYourWay.
  ///
  /// In en, this message translates to:
  /// **'YOUR MONEY, YOUR WAY'**
  String get authYourMoneyYourWay;

  /// No description provided for @authWelcomeRegister.
  ///
  /// In en, this message translates to:
  /// **'Welcome!'**
  String get authWelcomeRegister;

  /// No description provided for @authWelcomeRegisterDescription.
  ///
  /// In en, this message translates to:
  /// **'Start with the spending you have. Build a clearer picture one entry at a time.'**
  String get authWelcomeRegisterDescription;

  /// No description provided for @authBackToWelcome.
  ///
  /// In en, this message translates to:
  /// **'Back to Welcome'**
  String get authBackToWelcome;

  /// No description provided for @authWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get authWelcome;

  /// No description provided for @authMemberAccess.
  ///
  /// In en, this message translates to:
  /// **'MEMBER ACCESS'**
  String get authMemberAccess;

  /// No description provided for @authSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get authSignIn;

  /// No description provided for @authUsernameOrEmail.
  ///
  /// In en, this message translates to:
  /// **'Username or Email'**
  String get authUsernameOrEmail;

  /// No description provided for @authPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPassword;

  /// No description provided for @authSigningIn.
  ///
  /// In en, this message translates to:
  /// **'Signing In...'**
  String get authSigningIn;

  /// No description provided for @authTryOtherWays.
  ///
  /// In en, this message translates to:
  /// **'Try other ways'**
  String get authTryOtherWays;

  /// No description provided for @authForgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password'**
  String get authForgotPassword;

  /// No description provided for @authLoginUsingPasskey.
  ///
  /// In en, this message translates to:
  /// **'Login using Passkey'**
  String get authLoginUsingPasskey;

  /// No description provided for @authDontHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get authDontHaveAccount;

  /// No description provided for @authSignUp.
  ///
  /// In en, this message translates to:
  /// **'Sign Up'**
  String get authSignUp;

  /// No description provided for @authNewMembership.
  ///
  /// In en, this message translates to:
  /// **'NEW MEMBERSHIP'**
  String get authNewMembership;

  /// No description provided for @authCreateAccount.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get authCreateAccount;

  /// No description provided for @authUsername.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get authUsername;

  /// No description provided for @authAgeCalculatedFromDob.
  ///
  /// In en, this message translates to:
  /// **'Auto-calculated from DOB'**
  String get authAgeCalculatedFromDob;

  /// No description provided for @authDateOfBirth.
  ///
  /// In en, this message translates to:
  /// **'Date of Birth'**
  String get authDateOfBirth;

  /// No description provided for @authTapToSelectDateOfBirth.
  ///
  /// In en, this message translates to:
  /// **'Tap to select Date of Birth'**
  String get authTapToSelectDateOfBirth;

  /// No description provided for @authConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get authConfirmPassword;

  /// No description provided for @authGoalNotesOptional.
  ///
  /// In en, this message translates to:
  /// **'Personal Financial Goal / Note (Optional)'**
  String get authGoalNotesOptional;

  /// No description provided for @authTermsAgreementIntro.
  ///
  /// In en, this message translates to:
  /// **'I have read and agree to the '**
  String get authTermsAgreementIntro;

  /// No description provided for @authTermsAndConditions.
  ///
  /// In en, this message translates to:
  /// **'Terms & Conditions'**
  String get authTermsAndConditions;

  /// No description provided for @authCreatingAccount.
  ///
  /// In en, this message translates to:
  /// **'Creating Account...'**
  String get authCreatingAccount;

  /// No description provided for @authAlreadyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get authAlreadyHaveAccount;

  /// No description provided for @authShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get authShowPassword;

  /// No description provided for @authHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get authHidePassword;

  /// No description provided for @authEmailVerificationRequired.
  ///
  /// In en, this message translates to:
  /// **'Email verification is required to continue.'**
  String get authEmailVerificationRequired;

  /// No description provided for @authAcceptTermsError.
  ///
  /// In en, this message translates to:
  /// **'Please read and accept the Terms & Conditions.'**
  String get authAcceptTermsError;

  /// No description provided for @authPasswordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match.'**
  String get authPasswordsDoNotMatch;

  /// No description provided for @authValidDateOfBirthError.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid date of birth.'**
  String get authValidDateOfBirthError;

  /// No description provided for @authSignInFailure.
  ///
  /// In en, this message translates to:
  /// **'Sign-in failed: {error}'**
  String authSignInFailure(String error);

  /// No description provided for @authPasskeySignInFailure.
  ///
  /// In en, this message translates to:
  /// **'Passkey sign-in failed: {error}'**
  String authPasskeySignInFailure(String error);

  /// No description provided for @authAccountCreationFailure.
  ///
  /// In en, this message translates to:
  /// **'Account creation failed: {error}'**
  String authAccountCreationFailure(String error);

  /// No description provided for @householdCreateGroupDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Create Household / Group'**
  String get householdCreateGroupDialogTitle;

  /// No description provided for @householdCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get householdCreate;

  /// No description provided for @householdGroupNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Group Name'**
  String get householdGroupNameLabel;

  /// No description provided for @householdGroupNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Home Budget, Goa Trip'**
  String get householdGroupNameHint;

  /// No description provided for @householdMembersLabel.
  ///
  /// In en, this message translates to:
  /// **'Members (comma-separated)'**
  String get householdMembersLabel;

  /// No description provided for @householdMonthlyBudgetLabel.
  ///
  /// In en, this message translates to:
  /// **'Monthly Budget (₹, optional)'**
  String get householdMonthlyBudgetLabel;

  /// No description provided for @householdAddExpenseTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Expense • {name}'**
  String householdAddExpenseTitle(String name);

  /// No description provided for @householdExpenseDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get householdExpenseDescriptionLabel;

  /// No description provided for @householdExpenseDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Groceries, Electricity'**
  String get householdExpenseDescriptionHint;

  /// No description provided for @householdPaidByLabel.
  ///
  /// In en, this message translates to:
  /// **'Paid By'**
  String get householdPaidByLabel;

  /// No description provided for @householdSplitEquallyLabel.
  ///
  /// In en, this message translates to:
  /// **'Split Equally Among:'**
  String get householdSplitEquallyLabel;

  /// No description provided for @householdNewGroup.
  ///
  /// In en, this message translates to:
  /// **'New Group'**
  String get householdNewGroup;

  /// No description provided for @householdSyncNotice.
  ///
  /// In en, this message translates to:
  /// **'Unlimited free group expenses • Syncs securely when signed in.'**
  String get householdSyncNotice;

  /// No description provided for @householdEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No groups yet'**
  String get householdEmptyTitle;

  /// No description provided for @householdEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Create a shared family budget or trip group to split bills and settle up cleanly.'**
  String get householdEmptyMessage;

  /// No description provided for @householdGroupExpenseCount.
  ///
  /// In en, this message translates to:
  /// **'{count} expenses'**
  String householdGroupExpenseCount(int count);

  /// No description provided for @householdSpentOf.
  ///
  /// In en, this message translates to:
  /// **'{spent} of {budget} spent'**
  String householdSpentOf(String spent, String budget);

  /// No description provided for @householdSettleUpBalances.
  ///
  /// In en, this message translates to:
  /// **'Settle-Up Balances'**
  String get householdSettleUpBalances;

  /// No description provided for @householdSettlementOwes.
  ///
  /// In en, this message translates to:
  /// **'{from} owes {to}'**
  String householdSettlementOwes(String from, String to);

  /// No description provided for @smartRuleAddDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Custom Rule'**
  String get smartRuleAddDialogTitle;

  /// No description provided for @smartRuleMatchPatternLabel.
  ///
  /// In en, this message translates to:
  /// **'Match Pattern (e.g. SWIGGY* or ^UBER)'**
  String get smartRuleMatchPatternLabel;

  /// No description provided for @smartRuleMatchTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Match Type'**
  String get smartRuleMatchTypeLabel;

  /// No description provided for @smartRuleContains.
  ///
  /// In en, this message translates to:
  /// **'Contains'**
  String get smartRuleContains;

  /// No description provided for @smartRuleStartsWith.
  ///
  /// In en, this message translates to:
  /// **'Starts with (Prefix)'**
  String get smartRuleStartsWith;

  /// No description provided for @smartRuleRegularExpression.
  ///
  /// In en, this message translates to:
  /// **'Regular Expression (Regex)'**
  String get smartRuleRegularExpression;

  /// No description provided for @smartRuleTargetCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Target Category'**
  String get smartRuleTargetCategoryLabel;

  /// No description provided for @smartRuleTagsLabel.
  ///
  /// In en, this message translates to:
  /// **'Tags (comma-separated, optional)'**
  String get smartRuleTagsLabel;

  /// No description provided for @smartRuleSave.
  ///
  /// In en, this message translates to:
  /// **'Save Rule'**
  String get smartRuleSave;

  /// No description provided for @smartRuleNoChanges.
  ///
  /// In en, this message translates to:
  /// **'All transactions already look clean and categorized!'**
  String get smartRuleNoChanges;

  /// No description provided for @smartRulePreviewUpdates.
  ///
  /// In en, this message translates to:
  /// **'Preview {count} Smart Updates'**
  String smartRulePreviewUpdates(int count);

  /// No description provided for @smartRuleApplyAll.
  ///
  /// In en, this message translates to:
  /// **'Apply All'**
  String get smartRuleApplyAll;

  /// No description provided for @smartRuleUpdatedTransactions.
  ///
  /// In en, this message translates to:
  /// **'Updated {count} transactions.'**
  String smartRuleUpdatedTransactions(int count);

  /// No description provided for @smartRuleUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get smartRuleUndo;

  /// No description provided for @smartRuleRevertedChanges.
  ///
  /// In en, this message translates to:
  /// **'Reverted batch changes.'**
  String get smartRuleRevertedChanges;

  /// No description provided for @smartRuleAddButton.
  ///
  /// In en, this message translates to:
  /// **'Add Rule'**
  String get smartRuleAddButton;

  /// No description provided for @smartRuleLivePayeeTitle.
  ///
  /// In en, this message translates to:
  /// **'Live Payee Cleanup & AI Tester'**
  String get smartRuleLivePayeeTitle;

  /// No description provided for @smartRuleTestRawTextLabel.
  ///
  /// In en, this message translates to:
  /// **'Test raw UPI / Bank text'**
  String get smartRuleTestRawTextLabel;

  /// No description provided for @smartRuleCleanedPayee.
  ///
  /// In en, this message translates to:
  /// **'Cleaned Payee: {payee}'**
  String smartRuleCleanedPayee(String payee);

  /// No description provided for @smartRuleSuggestedCategory.
  ///
  /// In en, this message translates to:
  /// **'Suggested: {category}'**
  String smartRuleSuggestedCategory(String category);

  /// No description provided for @smartRuleTagsSummary.
  ///
  /// In en, this message translates to:
  /// **'Tags: {tags}'**
  String smartRuleTagsSummary(String tags);

  /// No description provided for @smartRuleReasonSummary.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String smartRuleReasonSummary(String reason);

  /// No description provided for @smartRuleAnalyzePastTransactions.
  ///
  /// In en, this message translates to:
  /// **'Analyze & Re-categorize Past Transactions'**
  String get smartRuleAnalyzePastTransactions;

  /// No description provided for @smartRuleCustomRulesCount.
  ///
  /// In en, this message translates to:
  /// **'Custom Rules ({count})'**
  String smartRuleCustomRulesCount(int count);

  /// No description provided for @smartRuleEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'No custom rules yet. Example: Pattern \"SWIGGY*\" → Category \"Food\".'**
  String get smartRuleEmptyHint;

  /// No description provided for @smartRuleMatchTypeSummary.
  ///
  /// In en, this message translates to:
  /// **'Match type: {type}'**
  String smartRuleMatchTypeSummary(String type);

  /// No description provided for @suggestionsScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Suggestions'**
  String get suggestionsScreenTitle;

  /// No description provided for @suggestionsReadTermsAndRiskDisclosure.
  ///
  /// In en, this message translates to:
  /// **'Read Terms & Risk Disclosure'**
  String get suggestionsReadTermsAndRiskDisclosure;

  /// No description provided for @suggestionsIntro.
  ///
  /// In en, this message translates to:
  /// **'Ideas grounded in the records saved in this account.'**
  String get suggestionsIntro;

  /// No description provided for @suggestionsSaveMore.
  ///
  /// In en, this message translates to:
  /// **'Save More'**
  String get suggestionsSaveMore;

  /// No description provided for @suggestionsGrowMoney.
  ///
  /// In en, this message translates to:
  /// **'Grow Money'**
  String get suggestionsGrowMoney;

  /// No description provided for @suggestionsForYou.
  ///
  /// In en, this message translates to:
  /// **'For You (Based on Your Data)'**
  String get suggestionsForYou;

  /// No description provided for @suggestionsEducationOnly.
  ///
  /// In en, this message translates to:
  /// **'Educational insights based on your logged data — not licensed financial advice.'**
  String get suggestionsEducationOnly;

  /// No description provided for @suggestionsMonthSoFar.
  ///
  /// In en, this message translates to:
  /// **'This month, so far'**
  String get suggestionsMonthSoFar;

  /// No description provided for @suggestionsMonthSummary.
  ///
  /// In en, this message translates to:
  /// **'Tracked income {income} · tracked spending {spending}.'**
  String suggestionsMonthSummary(String income, String spending);

  /// No description provided for @suggestionsAddIncomeForRate.
  ///
  /// In en, this message translates to:
  /// **'Add income records to calculate a personal savings rate.'**
  String get suggestionsAddIncomeForRate;

  /// No description provided for @suggestionsRecordedSavingsRate.
  ///
  /// In en, this message translates to:
  /// **'Recorded savings rate: {rate}% (income less recorded spending).'**
  String suggestionsRecordedSavingsRate(String rate);

  /// No description provided for @suggestionsSavingsRateUncapped.
  ///
  /// In en, this message translates to:
  /// **'Scale shown from 0% to 100%; recorded rate is not capped.'**
  String get suggestionsSavingsRateUncapped;

  /// No description provided for @suggestionsSavingsRateLabel.
  ///
  /// In en, this message translates to:
  /// **'Recorded savings rate'**
  String get suggestionsSavingsRateLabel;

  /// No description provided for @suggestionsNoCategoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Category insights will appear here'**
  String get suggestionsNoCategoryTitle;

  /// No description provided for @suggestionsNoCategoryBody.
  ///
  /// In en, this message translates to:
  /// **'Add a few non-emergency expense records this month to get category-specific ideas.'**
  String get suggestionsNoCategoryBody;

  /// No description provided for @suggestionsReviewCategoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Review {category}'**
  String suggestionsReviewCategoryTitle(String category);

  /// No description provided for @suggestionsCategoryCut.
  ///
  /// In en, this message translates to:
  /// **'Recorded {spent} this month. If it suits you, a {percent}% cut would be about {cut}—a simple estimate, not a promised saving.'**
  String suggestionsCategoryCut(String spent, int percent, String cut);

  /// No description provided for @suggestionsWhatIf.
  ///
  /// In en, this message translates to:
  /// **'What-if:'**
  String get suggestionsWhatIf;

  /// No description provided for @suggestionsMarkDone.
  ///
  /// In en, this message translates to:
  /// **'Mark done'**
  String get suggestionsMarkDone;

  /// No description provided for @suggestionsDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get suggestionsDismiss;

  /// No description provided for @suggestionsReviewCategoryAction.
  ///
  /// In en, this message translates to:
  /// **'Review category'**
  String get suggestionsReviewCategoryAction;

  /// No description provided for @suggestionsSetSafeLimitTitle.
  ///
  /// In en, this message translates to:
  /// **'Set a safe-to-spend limit'**
  String get suggestionsSetSafeLimitTitle;

  /// No description provided for @suggestionsBudgetBufferTitle.
  ///
  /// In en, this message translates to:
  /// **'Budget buffer'**
  String get suggestionsBudgetBufferTitle;

  /// No description provided for @suggestionsCreateBudgetBody.
  ///
  /// In en, this message translates to:
  /// **'Create a budget to compare this month’s spending with a limit you choose.'**
  String get suggestionsCreateBudgetBody;

  /// No description provided for @suggestionsBudgetRemainingBody.
  ///
  /// In en, this message translates to:
  /// **'{name} has {remaining} remaining of {amount}. Review the planner before discretionary spending.'**
  String suggestionsBudgetRemainingBody(
    String name,
    String remaining,
    String amount,
  );

  /// No description provided for @suggestionsOpenBudget.
  ///
  /// In en, this message translates to:
  /// **'Open Budget Planner'**
  String get suggestionsOpenBudget;

  /// No description provided for @suggestionsMindfulHabitTitle.
  ///
  /// In en, this message translates to:
  /// **'Build a mindful-spending habit'**
  String get suggestionsMindfulHabitTitle;

  /// No description provided for @suggestionsNoRegularExpenses.
  ///
  /// In en, this message translates to:
  /// **'No regular expenses are recorded for this month yet. Log purchases as they happen, then choose a low-spend day to work toward.'**
  String get suggestionsNoRegularExpenses;

  /// No description provided for @suggestionsSpendingDays.
  ///
  /// In en, this message translates to:
  /// **'You recorded regular expenses on {days} day(s) this month. Try planning one lower-spend day and log purchases as they happen.'**
  String suggestionsSpendingDays(int days);

  /// No description provided for @suggestionsSpendingDaysFootnote.
  ///
  /// In en, this message translates to:
  /// **'This counts recorded spending days only; a day without an entry is not proof that no spending occurred.'**
  String get suggestionsSpendingDaysFootnote;

  /// No description provided for @suggestionsReviewTransactions.
  ///
  /// In en, this message translates to:
  /// **'Review transactions'**
  String get suggestionsReviewTransactions;

  /// No description provided for @suggestionsUpcomingDebitsTitle.
  ///
  /// In en, this message translates to:
  /// **'Upcoming recurring debits'**
  String get suggestionsUpcomingDebitsTitle;

  /// No description provided for @suggestionsNoUpcomingDebits.
  ///
  /// In en, this message translates to:
  /// **'No active autopay debit is recorded for the next 30 days. Confirm that your recurring bills are up to date.'**
  String get suggestionsNoUpcomingDebits;

  /// No description provided for @suggestionsUpcomingDebitCount.
  ///
  /// In en, this message translates to:
  /// **'{count} active debit(s) are due in 30 days, totalling {total} based on your saved mandates.'**
  String suggestionsUpcomingDebitCount(int count, String total);

  /// No description provided for @suggestionsReviewAutopay.
  ///
  /// In en, this message translates to:
  /// **'Review Autopay'**
  String get suggestionsReviewAutopay;

  /// No description provided for @suggestionsEmergencyBufferTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency buffer reference'**
  String get suggestionsEmergencyBufferTitle;

  /// No description provided for @suggestionsEmergencyBufferBody.
  ///
  /// In en, this message translates to:
  /// **'Three times this month’s tracked spending is {reference}. Treat this as a planning reference—not a personalized target—and adjust it for your needs.'**
  String suggestionsEmergencyBufferBody(String reference);

  /// No description provided for @suggestionsCurrentLedgerBalance.
  ///
  /// In en, this message translates to:
  /// **'Current ledger balance: {balance}. It may already be needed for bills or obligations.'**
  String suggestionsCurrentLedgerBalance(String balance);

  /// No description provided for @suggestionsAddBalances.
  ///
  /// In en, this message translates to:
  /// **'Add or review account balances to see the current ledger balance.'**
  String get suggestionsAddBalances;

  /// No description provided for @suggestionsPlanBufferAction.
  ///
  /// In en, this message translates to:
  /// **'Plan a buffer in Budget Planner'**
  String get suggestionsPlanBufferAction;

  /// No description provided for @suggestionsSurplusReferenceTitle.
  ///
  /// In en, this message translates to:
  /// **'Surplus reference, not an investable amount'**
  String get suggestionsSurplusReferenceTitle;

  /// No description provided for @suggestionsSurplusReferenceBody.
  ///
  /// In en, this message translates to:
  /// **'Current ledger balance: {balance}. A simple monthly surplus reference is {surplus} (the lower of positive monthly net and ledger balance). Keep near-term bills and an emergency buffer aside first.'**
  String suggestionsSurplusReferenceBody(String balance, String surplus);

  /// No description provided for @suggestionsSurplusFootnote.
  ///
  /// In en, this message translates to:
  /// **'This arithmetic does not consider your goals, debts, dependants, tax position, or risk capacity.'**
  String get suggestionsSurplusFootnote;

  /// No description provided for @suggestionsPortfolioTitle.
  ///
  /// In en, this message translates to:
  /// **'Portfolio recorded in MyMoney'**
  String get suggestionsPortfolioTitle;

  /// No description provided for @suggestionsNoActiveHoldings.
  ///
  /// In en, this message translates to:
  /// **'No active holdings are recorded yet.'**
  String get suggestionsNoActiveHoldings;

  /// No description provided for @suggestionsHoldingsRecorded.
  ///
  /// In en, this message translates to:
  /// **'{count} holding(s) with recorded purchase cost of {cost}. This is cost-basis data, not a live valuation.'**
  String suggestionsHoldingsRecorded(int count, String cost);

  /// No description provided for @suggestionsPortfolioFootnote.
  ///
  /// In en, this message translates to:
  /// **'No live market valuation or return estimate is used in these suggestions.'**
  String get suggestionsPortfolioFootnote;

  /// No description provided for @suggestionsLearnAssetCategories.
  ///
  /// In en, this message translates to:
  /// **'Learn about broad asset categories'**
  String get suggestionsLearnAssetCategories;

  /// No description provided for @suggestionsHowItWorks.
  ///
  /// In en, this message translates to:
  /// **'How it works'**
  String get suggestionsHowItWorks;

  /// No description provided for @suggestionsTypicalRiskReturn.
  ///
  /// In en, this message translates to:
  /// **'Typical risk & return profile'**
  String get suggestionsTypicalRiskReturn;

  /// No description provided for @suggestionsLiquidityLockIn.
  ///
  /// In en, this message translates to:
  /// **'Liquidity & lock-in'**
  String get suggestionsLiquidityLockIn;

  /// No description provided for @suggestionsTaxCostIndia.
  ///
  /// In en, this message translates to:
  /// **'Tax & cost snapshot (India)'**
  String get suggestionsTaxCostIndia;

  /// No description provided for @suggestionsBestSuitedHorizon.
  ///
  /// In en, this message translates to:
  /// **'Best suited horizon'**
  String get suggestionsBestSuitedHorizon;

  /// No description provided for @suggestionsInvestmentChecklist.
  ///
  /// In en, this message translates to:
  /// **'Key checklist before investing'**
  String get suggestionsInvestmentChecklist;

  /// No description provided for @suggestionsProductDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Educational overview only. Product terms, taxes, and risks vary; no return is guaranteed.'**
  String get suggestionsProductDisclaimer;

  /// No description provided for @suggestionsRefreshingHistory.
  ///
  /// In en, this message translates to:
  /// **'Refreshing market history'**
  String get suggestionsRefreshingHistory;

  /// No description provided for @suggestionsStoredHistory.
  ///
  /// In en, this message translates to:
  /// **'Stored market history'**
  String get suggestionsStoredHistory;

  /// No description provided for @suggestionsCheckingSavedPrices.
  ///
  /// In en, this message translates to:
  /// **'Checking available historical sources and saved Gold and Silver records…'**
  String get suggestionsCheckingSavedPrices;

  /// No description provided for @suggestionsReadingSavedPrices.
  ///
  /// In en, this message translates to:
  /// **'Reading saved Gold and Silver price history…'**
  String get suggestionsReadingSavedPrices;

  /// No description provided for @suggestionsHistoryReadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Market history could not be read'**
  String get suggestionsHistoryReadErrorTitle;

  /// No description provided for @suggestionsHistoryReadErrorBody.
  ///
  /// In en, this message translates to:
  /// **'Saved history could not be loaded. Try refreshing; no saved prices were changed.'**
  String get suggestionsHistoryReadErrorBody;

  /// No description provided for @suggestionsRefreshHistoricalPrices.
  ///
  /// In en, this message translates to:
  /// **'Refresh historical prices'**
  String get suggestionsRefreshHistoricalPrices;

  /// No description provided for @suggestionsNoSavedHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'No saved Gold/Silver history yet'**
  String get suggestionsNoSavedHistoryTitle;

  /// No description provided for @suggestionsNoSavedHistoryBody.
  ///
  /// In en, this message translates to:
  /// **'No historical benchmark is shown until a daily series is available. Refresh to check supported sources and saved records.'**
  String get suggestionsNoSavedHistoryBody;

  /// No description provided for @suggestionsRefreshing.
  ///
  /// In en, this message translates to:
  /// **'Refreshing…'**
  String get suggestionsRefreshing;

  /// No description provided for @suggestionsStoredPriceChanges.
  ///
  /// In en, this message translates to:
  /// **'Stored historical price changes'**
  String get suggestionsStoredPriceChanges;

  /// No description provided for @suggestionsHistoricalTrend.
  ///
  /// In en, this message translates to:
  /// **'{asset}: {change}% from {start} to {end}'**
  String suggestionsHistoricalTrend(
    String asset,
    String change,
    String start,
    String end,
  );

  /// No description provided for @suggestionsSource.
  ///
  /// In en, this message translates to:
  /// **'Source: {source}'**
  String suggestionsSource(String source);

  /// No description provided for @suggestionsStoredOnlyDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Calculated from stored historical observations only. Past price changes are not forecasts, expected returns, or a recommendation.'**
  String get suggestionsStoredOnlyDisclaimer;

  /// No description provided for @suggestionsHistoricalPricesUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No historical prices are available yet. Check your connection; saved records remain unchanged.'**
  String get suggestionsHistoricalPricesUnavailable;

  /// No description provided for @suggestionsHistoricalPricesChecked.
  ///
  /// In en, this message translates to:
  /// **'Historical prices checked. Showing {count} saved series.'**
  String suggestionsHistoricalPricesChecked(int count);

  /// No description provided for @suggestionsRefreshError.
  ///
  /// In en, this message translates to:
  /// **'Could not refresh historical prices. Please try again.'**
  String get suggestionsRefreshError;

  /// No description provided for @suggestionsSavingsRatePending.
  ///
  /// In en, this message translates to:
  /// **'Savings rate appears after income is recorded.'**
  String get suggestionsSavingsRatePending;

  /// No description provided for @suggestionsBudgetProgressUnavailable.
  ///
  /// In en, this message translates to:
  /// **'A progress comparison is unavailable for this budget amount.'**
  String get suggestionsBudgetProgressUnavailable;

  /// No description provided for @suggestionsBudgetProgress.
  ///
  /// In en, this message translates to:
  /// **'{spent} recorded of {amount} budgeted'**
  String suggestionsBudgetProgress(String spent, String amount);

  /// No description provided for @suggestionsLedgerBufferDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Ledger balance compared with the reference only; bills and obligations are not deducted.'**
  String get suggestionsLedgerBufferDisclaimer;

  /// No description provided for @suggestionsRiskDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Investments are subject to market risk. All suggestions in MyMoney are for informational and educational purposes only—they do not constitute financial advice or guarantee any returns. Please do your own research or consult a SEBI-registered / qualified financial advisor before investing.'**
  String get suggestionsRiskDisclaimer;

  /// No description provided for @personalizedMonthlySurplus.
  ///
  /// In en, this message translates to:
  /// **'Your recorded monthly surplus is ₹{surplus} ({rate}% of logged income). Consider first directing a manageable part of it toward an emergency fund; only consider a small, affordable SIP or RD after near-term bills and buffer needs are covered.'**
  String personalizedMonthlySurplus(String surplus, String rate);

  /// No description provided for @personalizedIncomeAtLimit.
  ///
  /// In en, this message translates to:
  /// **'Your logged expenses currently meet or exceed monthly income. Review the largest flexible expense first before committing to a recurring investment.'**
  String get personalizedIncomeAtLimit;

  /// No description provided for @personalizedAddIncome.
  ///
  /// In en, this message translates to:
  /// **'Add income records to estimate a monthly savings rate and surplus from your logged data.'**
  String get personalizedAddIncome;

  /// No description provided for @personalizedTopCategory.
  ///
  /// In en, this message translates to:
  /// **'{category} is your largest logged category at {share}% of categorized spending. A trial monthly cap near ₹{cap} (about 10% below its current logged amount) may be a practical review point.'**
  String personalizedTopCategory(String category, String share, String cap);

  /// No description provided for @personalizedEmergencyBuffer.
  ///
  /// In en, this message translates to:
  /// **'Your ledger balance is about {months} month(s) of this month’s tracked expenses; a 3–6 month emergency fund reference is ₹{low}–₹{high}. Check bills and obligations before treating any balance as available.'**
  String personalizedEmergencyBuffer(String months, String low, String high);

  /// No description provided for @personalizedNoExpenseHistory.
  ///
  /// In en, this message translates to:
  /// **'Once you have a month of expense records, MyMoney can compare your ledger balance with a 3–6 month emergency fund reference.'**
  String get personalizedNoExpenseHistory;

  /// No description provided for @personalizedNoInvestedCapital.
  ///
  /// In en, this message translates to:
  /// **'No invested capital is recorded yet. A beginner checklist: learn account and product fees, define when you may need the money, review risk and liquidity, and start only when your budget allows.'**
  String get personalizedNoInvestedCapital;

  /// No description provided for @personalizedConcentratedPortfolio.
  ///
  /// In en, this message translates to:
  /// **'Recorded purchase cost is concentrated in {asset}. Learn how diversification across asset types can change risk; MyMoney does not infer a target allocation or predict returns.'**
  String personalizedConcentratedPortfolio(String asset);

  /// No description provided for @personalizedPortfolioMix.
  ///
  /// In en, this message translates to:
  /// **'Your recorded purchase costs span {count} asset type(s). Review whether that mix matches your time horizon, liquidity needs, and comfort with loss.'**
  String personalizedPortfolioMix(int count);

  /// No description provided for @personalizedAgeContext.
  ///
  /// In en, this message translates to:
  /// **'Your profile age is recorded as {age}. Revisit time horizon, near-term needs, and risk comfort as your circumstances change; age alone does not determine a suitable investment.'**
  String personalizedAgeContext(int age);

  /// No description provided for @deselectAllLabel.
  ///
  /// In en, this message translates to:
  /// **'Deselect all'**
  String get deselectAllLabel;

  /// No description provided for @trashRestoreAllLabel.
  ///
  /// In en, this message translates to:
  /// **'Restore all'**
  String get trashRestoreAllLabel;

  /// No description provided for @trashTransactionsTab.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get trashTransactionsTab;

  /// No description provided for @trashAccountsTab.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get trashAccountsTab;

  /// No description provided for @trashInvestmentsTab.
  ///
  /// In en, this message translates to:
  /// **'Investments'**
  String get trashInvestmentsTab;

  /// No description provided for @trashTransactionRestored.
  ///
  /// In en, this message translates to:
  /// **'Transaction restored. Return to Transactions to see it.'**
  String get trashTransactionRestored;

  /// No description provided for @trashRestoreTransactionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not restore transaction: {error}'**
  String trashRestoreTransactionFailed(String error);

  /// No description provided for @trashDeleteTransactionConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete transaction?'**
  String get trashDeleteTransactionConfirmTitle;

  /// No description provided for @trashDeleteTransactionConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" will be permanently deleted. This cannot be undone.'**
  String trashDeleteTransactionConfirmMessage(String title);

  /// No description provided for @trashTransactionDeleted.
  ///
  /// In en, this message translates to:
  /// **'Transaction permanently deleted.'**
  String get trashTransactionDeleted;

  /// No description provided for @trashDeleteTransactionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete transaction: {error}'**
  String trashDeleteTransactionFailed(String error);

  /// No description provided for @trashRestoreTransactionsConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore {count} transactions?'**
  String trashRestoreTransactionsConfirmTitle(int count);

  /// No description provided for @trashRestoreTransactionsConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'All selected transactions will be restored to your transaction history and account balances.'**
  String get trashRestoreTransactionsConfirmMessage;

  /// No description provided for @trashTransactionsRestored.
  ///
  /// In en, this message translates to:
  /// **'{count} transactions restored.'**
  String trashTransactionsRestored(int count);

  /// No description provided for @trashRestoreSelectedFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not restore selected transactions: {error}'**
  String trashRestoreSelectedFailed(String error);

  /// No description provided for @trashDeleteTransactionsConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete {count} transactions?'**
  String trashDeleteTransactionsConfirmTitle(int count);

  /// No description provided for @trashDeleteTransactionsConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'This action cannot be undone. Selected transactions will be erased permanently.'**
  String get trashDeleteTransactionsConfirmMessage;

  /// No description provided for @trashTransactionsDeleted.
  ///
  /// In en, this message translates to:
  /// **'{count} transactions permanently deleted.'**
  String trashTransactionsDeleted(int count);

  /// No description provided for @trashDeleteSelectedFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not permanently delete selected transactions: {error}'**
  String trashDeleteSelectedFailed(String error);

  /// No description provided for @trashAccountRestored.
  ///
  /// In en, this message translates to:
  /// **'Account restored.'**
  String get trashAccountRestored;

  /// No description provided for @trashRestoreAccountFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not restore account: {error}'**
  String trashRestoreAccountFailed(String error);

  /// No description provided for @trashDeleteAccountConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete account?'**
  String get trashDeleteAccountConfirmTitle;

  /// No description provided for @trashDeleteAccountConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" can only be deleted if it has no transaction or transfer history.'**
  String trashDeleteAccountConfirmMessage(String name);

  /// No description provided for @trashAccountDeleted.
  ///
  /// In en, this message translates to:
  /// **'Account permanently deleted.'**
  String get trashAccountDeleted;

  /// No description provided for @trashAccountProtected.
  ///
  /// In en, this message translates to:
  /// **'Account protected: {error}'**
  String trashAccountProtected(String error);

  /// No description provided for @trashInvestmentRestored.
  ///
  /// In en, this message translates to:
  /// **'Investment record restored.'**
  String get trashInvestmentRestored;

  /// No description provided for @trashRestoreInvestmentFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not restore investment record: {error}'**
  String trashRestoreInvestmentFailed(String error);

  /// No description provided for @trashDeleteInvestmentConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete investment record?'**
  String get trashDeleteInvestmentConfirmTitle;

  /// No description provided for @trashDeleteInvestmentConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'{type} • {asset} will be permanently deleted. This cannot be undone.'**
  String trashDeleteInvestmentConfirmMessage(String type, String asset);

  /// No description provided for @trashInvestmentDeleted.
  ///
  /// In en, this message translates to:
  /// **'Investment record permanently deleted.'**
  String get trashInvestmentDeleted;

  /// No description provided for @trashDeleteInvestmentFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not permanently delete investment record: {error}'**
  String trashDeleteInvestmentFailed(String error);

  /// No description provided for @trashRestoreInvestmentsConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore {count} investments?'**
  String trashRestoreInvestmentsConfirmTitle(int count);

  /// No description provided for @trashRestoreInvestmentsConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Selected investment records will be restored.'**
  String get trashRestoreInvestmentsConfirmMessage;

  /// No description provided for @trashInvestmentsRestored.
  ///
  /// In en, this message translates to:
  /// **'{count} investment records restored.'**
  String trashInvestmentsRestored(int count);

  /// No description provided for @trashInvestmentsRestorePartial.
  ///
  /// In en, this message translates to:
  /// **'{restored} restored; {failed} could not be restored. {error}'**
  String trashInvestmentsRestorePartial(int restored, int failed, String error);

  /// No description provided for @trashDeleteInvestmentsConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete {count} investments?'**
  String trashDeleteInvestmentsConfirmTitle(int count);

  /// No description provided for @trashDeleteInvestmentsConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'This action cannot be undone.'**
  String get trashDeleteInvestmentsConfirmMessage;

  /// No description provided for @trashInvestmentsDeleted.
  ///
  /// In en, this message translates to:
  /// **'{count} investment records permanently deleted.'**
  String trashInvestmentsDeleted(int count);

  /// No description provided for @trashInvestmentsDeletePartial.
  ///
  /// In en, this message translates to:
  /// **'{deleted} deleted; {failed} could not be deleted. {error}'**
  String trashInvestmentsDeletePartial(int deleted, int failed, String error);

  /// No description provided for @trashExpiresSoon.
  ///
  /// In en, this message translates to:
  /// **'Expires soon'**
  String get trashExpiresSoon;

  /// No description provided for @trashTimeRemainingDaysHours.
  ///
  /// In en, this message translates to:
  /// **'{days} days {hours} hours remaining'**
  String trashTimeRemainingDaysHours(int days, int hours);

  /// No description provided for @trashTimeRemainingHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours}h {minutes}m remaining'**
  String trashTimeRemainingHoursMinutes(int hours, int minutes);

  /// No description provided for @trashNoInvestments.
  ///
  /// In en, this message translates to:
  /// **'No deleted investment records'**
  String get trashNoInvestments;

  /// No description provided for @trashSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String trashSelectedCount(int count);

  /// No description provided for @trashDeletedAt.
  ///
  /// In en, this message translates to:
  /// **'Deleted: {date}'**
  String trashDeletedAt(String date);

  /// No description provided for @trashCalculatingExpiry.
  ///
  /// In en, this message translates to:
  /// **'Calculating expiry…'**
  String get trashCalculatingExpiry;

  /// No description provided for @trashRetentionUpdated.
  ///
  /// In en, this message translates to:
  /// **'Trash retention updated to {days} days.'**
  String trashRetentionUpdated(int days);

  /// No description provided for @trashRetentionUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update retention: {error}'**
  String trashRetentionUpdateFailed(String error);

  /// No description provided for @trashDaysLabel.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String trashDaysLabel(int days);

  /// No description provided for @trashNoTransactions.
  ///
  /// In en, this message translates to:
  /// **'No deleted transactions'**
  String get trashNoTransactions;

  /// No description provided for @trashNoAccounts.
  ///
  /// In en, this message translates to:
  /// **'No deleted accounts'**
  String get trashNoAccounts;

  /// No description provided for @trashRefreshTooltip.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get trashRefreshTooltip;

  /// No description provided for @trashDeletedItemsHint.
  ///
  /// In en, this message translates to:
  /// **'Deleted items are permanently removed after the selected period.'**
  String get trashDeletedItemsHint;

  /// No description provided for @budgetDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete budget: {error}'**
  String budgetDeleteFailed(String error);

  /// No description provided for @budgetLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load budgets: {error}'**
  String budgetLoadFailed(String error);

  /// No description provided for @budgetDescription.
  ///
  /// In en, this message translates to:
  /// **'Track overall and category limits. Emergency payments are excluded.'**
  String get budgetDescription;

  /// No description provided for @budgetEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Tap Add Budget to set your first spending limit.'**
  String get budgetEmptyHint;

  /// No description provided for @budgetDeletedUndoMessage.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" deleted'**
  String budgetDeletedUndoMessage(String name);

  /// No description provided for @budgetRefreshTooltip.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get budgetRefreshTooltip;

  /// No description provided for @budgetLookbackDescription.
  ///
  /// In en, this message translates to:
  /// **'Last {months} months • Budget-eligible spending only'**
  String budgetLookbackDescription(int months);

  /// No description provided for @budgetSixMonthsLabel.
  ///
  /// In en, this message translates to:
  /// **'6 months'**
  String get budgetSixMonthsLabel;

  /// No description provided for @budgetOneYearLabel.
  ///
  /// In en, this message translates to:
  /// **'1 year'**
  String get budgetOneYearLabel;

  /// No description provided for @budgetTotalEligibleSpending.
  ///
  /// In en, this message translates to:
  /// **'Total eligible spending'**
  String get budgetTotalEligibleSpending;

  /// No description provided for @budgetMonthlySpendingTrend.
  ///
  /// In en, this message translates to:
  /// **'Monthly spending trend'**
  String get budgetMonthlySpendingTrend;

  /// No description provided for @budgetChartZoomHint.
  ///
  /// In en, this message translates to:
  /// **'Pinch, wheel or use + / − to zoom across months'**
  String get budgetChartZoomHint;

  /// No description provided for @budgetSpentLabel.
  ///
  /// In en, this message translates to:
  /// **'Spent'**
  String get budgetSpentLabel;

  /// No description provided for @budgetCategoryWiseSpending.
  ///
  /// In en, this message translates to:
  /// **'Category-wise spending'**
  String get budgetCategoryWiseSpending;

  /// No description provided for @budgetTopCategories.
  ///
  /// In en, this message translates to:
  /// **'Top {count} categories in this period'**
  String budgetTopCategories(int count);

  /// No description provided for @budgetNoEligibleSpending.
  ///
  /// In en, this message translates to:
  /// **'No eligible spending recorded in this period.'**
  String get budgetNoEligibleSpending;

  /// No description provided for @budgetAnalyticsExclusionNote.
  ///
  /// In en, this message translates to:
  /// **'Emergency transactions, income and deleted transactions are excluded. This view does not change your existing budget alerts.'**
  String get budgetAnalyticsExclusionNote;

  /// No description provided for @budgetExceededWarning.
  ///
  /// In en, this message translates to:
  /// **'Budget exceeded'**
  String get budgetExceededWarning;

  /// No description provided for @budgetUsedWarning.
  ///
  /// In en, this message translates to:
  /// **'You have used 80%+ of this budget'**
  String get budgetUsedWarning;

  /// No description provided for @budgetEditLabel.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get budgetEditLabel;

  /// No description provided for @budgetDeleteLabel.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get budgetDeleteLabel;

  /// No description provided for @budgetSpentAmount.
  ///
  /// In en, this message translates to:
  /// **'Spent  {amount}'**
  String budgetSpentAmount(String amount);

  /// No description provided for @budgetLimitAmount.
  ///
  /// In en, this message translates to:
  /// **'Limit  {amount}'**
  String budgetLimitAmount(String amount);

  /// No description provided for @budgetRemainingAmount.
  ///
  /// In en, this message translates to:
  /// **'{amount} remaining'**
  String budgetRemainingAmount(String amount);

  /// No description provided for @budgetOverLimitAmount.
  ///
  /// In en, this message translates to:
  /// **'{amount} over limit'**
  String budgetOverLimitAmount(String amount);

  /// No description provided for @budgetCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'Create Budget'**
  String get budgetCreateTitle;

  /// No description provided for @budgetEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Budget'**
  String get budgetEditTitle;

  /// No description provided for @budgetNameOptional.
  ///
  /// In en, this message translates to:
  /// **'Budget name (optional)'**
  String get budgetNameOptional;

  /// No description provided for @budgetNameExample.
  ///
  /// In en, this message translates to:
  /// **'e.g. Monthly spending'**
  String get budgetNameExample;

  /// No description provided for @budgetAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Budget amount'**
  String get budgetAmountLabel;

  /// No description provided for @budgetAmountValidation.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount greater than zero'**
  String get budgetAmountValidation;

  /// No description provided for @budgetTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Budget type'**
  String get budgetTypeLabel;

  /// No description provided for @budgetOverallType.
  ///
  /// In en, this message translates to:
  /// **'Overall budget'**
  String get budgetOverallType;

  /// No description provided for @budgetCategoryOption.
  ///
  /// In en, this message translates to:
  /// **'{category} category'**
  String budgetCategoryOption(String category);

  /// No description provided for @budgetCategoryDefaultName.
  ///
  /// In en, this message translates to:
  /// **'{category} Budget'**
  String budgetCategoryDefaultName(String category);

  /// No description provided for @budgetPeriodLabel.
  ///
  /// In en, this message translates to:
  /// **'Budget period'**
  String get budgetPeriodLabel;

  /// No description provided for @budgetStartDate.
  ///
  /// In en, this message translates to:
  /// **'Start: {date}'**
  String budgetStartDate(String date);

  /// No description provided for @budgetEndDate.
  ///
  /// In en, this message translates to:
  /// **'End: {date}'**
  String budgetEndDate(String date);

  /// No description provided for @budgetEmergencyExcludedNote.
  ///
  /// In en, this message translates to:
  /// **'Emergency transactions are automatically excluded from budget calculations.'**
  String get budgetEmergencyExcludedNote;

  /// No description provided for @budgetSaveLabel.
  ///
  /// In en, this message translates to:
  /// **'Save Budget'**
  String get budgetSaveLabel;

  /// No description provided for @budgetSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save budget: {error}'**
  String budgetSaveFailed(String error);

  /// No description provided for @budgetPeriodWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get budgetPeriodWeekly;

  /// No description provided for @budgetPeriodMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get budgetPeriodMonthly;

  /// No description provided for @budgetPeriodYearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get budgetPeriodYearly;

  /// No description provided for @budgetPeriodCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get budgetPeriodCustom;

  /// No description provided for @budgetCategoryFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get budgetCategoryFood;

  /// No description provided for @budgetCategoryTravel.
  ///
  /// In en, this message translates to:
  /// **'Travel'**
  String get budgetCategoryTravel;

  /// No description provided for @budgetCategoryPersonal.
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get budgetCategoryPersonal;

  /// No description provided for @budgetCategoryWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get budgetCategoryWork;

  /// No description provided for @budgetCategoryBills.
  ///
  /// In en, this message translates to:
  /// **'Bills'**
  String get budgetCategoryBills;

  /// No description provided for @budgetCategoryShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get budgetCategoryShopping;

  /// No description provided for @budgetCategoryHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get budgetCategoryHealth;

  /// No description provided for @budgetCategoryEducation.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get budgetCategoryEducation;

  /// No description provided for @budgetCategoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get budgetCategoryOther;

  /// No description provided for @transactionViewRefunds.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get transactionViewRefunds;

  /// No description provided for @transactionTrackedDuplicateRefund.
  ///
  /// In en, this message translates to:
  /// **'Tracking {amount} duplicate refund (ETA 7 days).'**
  String transactionTrackedDuplicateRefund(String amount);

  /// No description provided for @transactionMarkedRefunded.
  ///
  /// In en, this message translates to:
  /// **'Marked {source} refund ({amount}) as Refunded.'**
  String transactionMarkedRefunded(String source, String amount);

  /// No description provided for @transactionPendingDuplicateRefundArrived.
  ///
  /// In en, this message translates to:
  /// **'Looks like your pending {amount} duplicate refund arrived. Mark as Refunded?'**
  String transactionPendingDuplicateRefundArrived(String amount);

  /// No description provided for @transactionMarkRefunded.
  ///
  /// In en, this message translates to:
  /// **'Mark Refunded'**
  String get transactionMarkRefunded;

  /// No description provided for @transactionDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get transactionDismiss;

  /// No description provided for @transactionPossibleDuplicateTwice.
  ///
  /// In en, this message translates to:
  /// **'Possible duplicate charge: {amount} deducted twice. Track extra charge as Refund Pending?'**
  String transactionPossibleDuplicateTwice(String amount);

  /// No description provided for @transactionPossibleDuplicateMultiple.
  ///
  /// In en, this message translates to:
  /// **'Possible duplicate charge: {amount} deducted multiple times. Track extra charge as Refund Pending?'**
  String transactionPossibleDuplicateMultiple(String amount);

  /// No description provided for @transactionDuplicateMerchantReason.
  ///
  /// In en, this message translates to:
  /// **'{merchant} · {reason}'**
  String transactionDuplicateMerchantReason(String merchant, String reason);

  /// No description provided for @transactionChargedTwiceTrackRefund.
  ///
  /// In en, this message translates to:
  /// **'Charged twice (Track Refund)'**
  String get transactionChargedTwiceTrackRefund;

  /// No description provided for @transactionTrackRefund.
  ///
  /// In en, this message translates to:
  /// **'Track Refund'**
  String get transactionTrackRefund;

  /// No description provided for @transactionSamePaymentMerge.
  ///
  /// In en, this message translates to:
  /// **'Same payment (Merge)'**
  String get transactionSamePaymentMerge;

  /// No description provided for @transactionAllAccountsCards.
  ///
  /// In en, this message translates to:
  /// **'All accounts & cards'**
  String get transactionAllAccountsCards;

  /// No description provided for @transactionAnyAmount.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get transactionAnyAmount;

  /// No description provided for @transactionMinAmount.
  ///
  /// In en, this message translates to:
  /// **'Min Amount'**
  String get transactionMinAmount;

  /// No description provided for @transactionMaxAmount.
  ///
  /// In en, this message translates to:
  /// **'Max Amount'**
  String get transactionMaxAmount;

  /// No description provided for @transactionAllCategories.
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get transactionAllCategories;

  /// No description provided for @transactionFromDate.
  ///
  /// In en, this message translates to:
  /// **'From date'**
  String get transactionFromDate;

  /// No description provided for @transactionToDate.
  ///
  /// In en, this message translates to:
  /// **'To date'**
  String get transactionToDate;

  /// No description provided for @transactionMinExceedsMax.
  ///
  /// In en, this message translates to:
  /// **'Minimum amount cannot exceed maximum amount.'**
  String get transactionMinExceedsMax;

  /// No description provided for @transactionSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String transactionSelectedCount(int count);

  /// No description provided for @transactionMoveSelectedToTrash.
  ///
  /// In en, this message translates to:
  /// **'Move selected to Trash'**
  String get transactionMoveSelectedToTrash;

  /// No description provided for @transactionImportStatementTooltip.
  ///
  /// In en, this message translates to:
  /// **'Import bank statement (PDF, Excel, CSV)'**
  String get transactionImportStatementTooltip;

  /// No description provided for @transactionFilterTooltip.
  ///
  /// In en, this message translates to:
  /// **'Filter transactions'**
  String get transactionFilterTooltip;

  /// No description provided for @transactionFilterActiveTooltip.
  ///
  /// In en, this message translates to:
  /// **'Filter transactions ({count} active)'**
  String transactionFilterActiveTooltip(int count);

  /// No description provided for @transactionClearSearchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear transaction search'**
  String get transactionClearSearchTooltip;

  /// No description provided for @transactionEntriesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} entries'**
  String transactionEntriesCount(int count);

  /// No description provided for @transactionClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get transactionClearFilters;

  /// No description provided for @transactionAmountPrefix.
  ///
  /// In en, this message translates to:
  /// **'Amount: {amount}'**
  String transactionAmountPrefix(String amount);

  /// No description provided for @transactionAmountRange.
  ///
  /// In en, this message translates to:
  /// **'₹{min}–₹{max}'**
  String transactionAmountRange(String min, String max);

  /// No description provided for @transactionAmountMinimum.
  ///
  /// In en, this message translates to:
  /// **'≥ ₹{amount}'**
  String transactionAmountMinimum(String amount);

  /// No description provided for @transactionAmountMaximum.
  ///
  /// In en, this message translates to:
  /// **'≤ ₹{amount}'**
  String transactionAmountMaximum(String amount);

  /// No description provided for @transactionUnderAmount.
  ///
  /// In en, this message translates to:
  /// **'Under ₹{amount}'**
  String transactionUnderAmount(String amount);

  /// No description provided for @transactionAboveAmount.
  ///
  /// In en, this message translates to:
  /// **'Above ₹{amount}'**
  String transactionAboveAmount(String amount);

  /// No description provided for @transactionAmount500To2000.
  ///
  /// In en, this message translates to:
  /// **'₹500 – ₹2,000'**
  String get transactionAmount500To2000;

  /// No description provided for @transactionFilterEmergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency'**
  String get transactionFilterEmergency;

  /// No description provided for @transactionFilterInvestment.
  ///
  /// In en, this message translates to:
  /// **'Investment'**
  String get transactionFilterInvestment;

  /// No description provided for @transactionMonthJan.
  ///
  /// In en, this message translates to:
  /// **'Jan'**
  String get transactionMonthJan;

  /// No description provided for @transactionMonthFeb.
  ///
  /// In en, this message translates to:
  /// **'Feb'**
  String get transactionMonthFeb;

  /// No description provided for @transactionMonthMar.
  ///
  /// In en, this message translates to:
  /// **'Mar'**
  String get transactionMonthMar;

  /// No description provided for @transactionMonthApr.
  ///
  /// In en, this message translates to:
  /// **'Apr'**
  String get transactionMonthApr;

  /// No description provided for @transactionMonthMay.
  ///
  /// In en, this message translates to:
  /// **'May'**
  String get transactionMonthMay;

  /// No description provided for @transactionMonthJun.
  ///
  /// In en, this message translates to:
  /// **'Jun'**
  String get transactionMonthJun;

  /// No description provided for @transactionMonthJul.
  ///
  /// In en, this message translates to:
  /// **'Jul'**
  String get transactionMonthJul;

  /// No description provided for @transactionMonthAug.
  ///
  /// In en, this message translates to:
  /// **'Aug'**
  String get transactionMonthAug;

  /// No description provided for @transactionMonthSep.
  ///
  /// In en, this message translates to:
  /// **'Sep'**
  String get transactionMonthSep;

  /// No description provided for @transactionMonthOct.
  ///
  /// In en, this message translates to:
  /// **'Oct'**
  String get transactionMonthOct;

  /// No description provided for @transactionMonthNov.
  ///
  /// In en, this message translates to:
  /// **'Nov'**
  String get transactionMonthNov;

  /// No description provided for @transactionMonthDec.
  ///
  /// In en, this message translates to:
  /// **'Dec'**
  String get transactionMonthDec;

  /// No description provided for @trashInvestmentTypeBuy.
  ///
  /// In en, this message translates to:
  /// **'Buy'**
  String get trashInvestmentTypeBuy;

  /// No description provided for @trashInvestmentTypeSell.
  ///
  /// In en, this message translates to:
  /// **'Sell'**
  String get trashInvestmentTypeSell;

  /// No description provided for @themePresetSaveDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Save custom preset'**
  String get themePresetSaveDialogTitle;

  /// No description provided for @themePresetNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Preset name'**
  String get themePresetNameLabel;

  /// No description provided for @themePresetNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. My Emerald'**
  String get themePresetNameHint;

  /// No description provided for @themeAppearanceStudioTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance & Tab Colour Studio'**
  String get themeAppearanceStudioTitle;

  /// No description provided for @themeDisplayModeLabel.
  ///
  /// In en, this message translates to:
  /// **'Display Mode'**
  String get themeDisplayModeLabel;

  /// No description provided for @themeModeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeModeSystem;

  /// No description provided for @themeModeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeModeLight;

  /// No description provided for @themeModeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeModeDark;

  /// No description provided for @themeAdvancedTitle.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get themeAdvancedTitle;

  /// No description provided for @themeAdvancedDescription.
  ///
  /// In en, this message translates to:
  /// **'Layout, navigation, per-tab colours and custom controls'**
  String get themeAdvancedDescription;

  /// No description provided for @themeDashboardLayoutPresetLabel.
  ///
  /// In en, this message translates to:
  /// **'Dashboard Layout Preset'**
  String get themeDashboardLayoutPresetLabel;

  /// No description provided for @themeSidebarNavigationStyleLabel.
  ///
  /// In en, this message translates to:
  /// **'Sidebar Navigation Style'**
  String get themeSidebarNavigationStyleLabel;

  /// No description provided for @themeCustomizeTabScopeLabel.
  ///
  /// In en, this message translates to:
  /// **'Customize Per Tab or Globally'**
  String get themeCustomizeTabScopeLabel;

  /// No description provided for @themeAllTabsGlobalLabel.
  ///
  /// In en, this message translates to:
  /// **'All Tabs (Global)'**
  String get themeAllTabsGlobalLabel;

  /// No description provided for @themeGlobalPreviewLabel.
  ///
  /// In en, this message translates to:
  /// **'Global Preview'**
  String get themeGlobalPreviewLabel;

  /// No description provided for @themeTabPreviewLabel.
  ///
  /// In en, this message translates to:
  /// **'{tab} Tab Preview'**
  String themeTabPreviewLabel(String tab);

  /// No description provided for @themePreviewContrastDescription.
  ///
  /// In en, this message translates to:
  /// **'Live surface, card & chart contrast'**
  String get themePreviewContrastDescription;

  /// No description provided for @themeColorPalettesLabel.
  ///
  /// In en, this message translates to:
  /// **'Colour Palettes'**
  String get themeColorPalettesLabel;

  /// No description provided for @themeSaveCurrentPalettePreset.
  ///
  /// In en, this message translates to:
  /// **'Save current colours as preset'**
  String get themeSaveCurrentPalettePreset;

  /// No description provided for @themeCustomColorPickerAllTabs.
  ///
  /// In en, this message translates to:
  /// **'Custom Colour Picker (All Tabs)'**
  String get themeCustomColorPickerAllTabs;

  /// No description provided for @themeCustomColorPickerTab.
  ///
  /// In en, this message translates to:
  /// **'Custom Colour Picker ({tab} Tab)'**
  String themeCustomColorPickerTab(String tab);

  /// No description provided for @themeColorPickerHelp.
  ///
  /// In en, this message translates to:
  /// **'Tap any role to open the HSV spectrum & hex colour picker.'**
  String get themeColorPickerHelp;

  /// No description provided for @themeColorRoleLabel.
  ///
  /// In en, this message translates to:
  /// **'{role} Colour'**
  String themeColorRoleLabel(String role);

  /// No description provided for @themeColorValueDescription.
  ///
  /// In en, this message translates to:
  /// **'{description} • {value}'**
  String themeColorValueDescription(String description, String value);

  /// No description provided for @themeAccentColorRole.
  ///
  /// In en, this message translates to:
  /// **'Accent'**
  String get themeAccentColorRole;

  /// No description provided for @themeAccentColorDescription.
  ///
  /// In en, this message translates to:
  /// **'Buttons, highlights & active badges'**
  String get themeAccentColorDescription;

  /// No description provided for @themeBackgroundColorRole.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get themeBackgroundColorRole;

  /// No description provided for @themeBackgroundColorDescription.
  ///
  /// In en, this message translates to:
  /// **'Page canvas background'**
  String get themeBackgroundColorDescription;

  /// No description provided for @themeCardColorRole.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get themeCardColorRole;

  /// No description provided for @themeCardColorDescription.
  ///
  /// In en, this message translates to:
  /// **'Containers, tiles & sidebar'**
  String get themeCardColorDescription;

  /// No description provided for @themeChartColorRole.
  ///
  /// In en, this message translates to:
  /// **'Chart'**
  String get themeChartColorRole;

  /// No description provided for @themeChartColorDescription.
  ///
  /// In en, this message translates to:
  /// **'Graphs & secondary accents'**
  String get themeChartColorDescription;

  /// No description provided for @themeResetTabToGlobalPalette.
  ///
  /// In en, this message translates to:
  /// **'Reset {tab} tab to global palette'**
  String themeResetTabToGlobalPalette(String tab);

  /// No description provided for @themePresetEmeraldGreen.
  ///
  /// In en, this message translates to:
  /// **'Emerald Green'**
  String get themePresetEmeraldGreen;

  /// No description provided for @themePresetCoralDarkGlass.
  ///
  /// In en, this message translates to:
  /// **'Coral Dark Glass'**
  String get themePresetCoralDarkGlass;

  /// No description provided for @themePresetRoseLatte.
  ///
  /// In en, this message translates to:
  /// **'Rose Latte'**
  String get themePresetRoseLatte;

  /// No description provided for @themePresetOceanTeal.
  ///
  /// In en, this message translates to:
  /// **'Ocean Teal'**
  String get themePresetOceanTeal;

  /// No description provided for @themePresetMidnight.
  ///
  /// In en, this message translates to:
  /// **'Midnight'**
  String get themePresetMidnight;

  /// No description provided for @themePresetSoftWarmGlass.
  ///
  /// In en, this message translates to:
  /// **'Soft Warm Glass'**
  String get themePresetSoftWarmGlass;

  /// No description provided for @themeLayoutCleanBentoLabel.
  ///
  /// In en, this message translates to:
  /// **'Clean Bento'**
  String get themeLayoutCleanBentoLabel;

  /// No description provided for @themeLayoutCleanBentoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Airy grid, stat tiles & share donut'**
  String get themeLayoutCleanBentoSubtitle;

  /// No description provided for @themeLayoutPortalGlassLabel.
  ///
  /// In en, this message translates to:
  /// **'Portal Glass'**
  String get themeLayoutPortalGlassLabel;

  /// No description provided for @themeLayoutPortalGlassSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Hero KPIs, progress ring & rising bars'**
  String get themeLayoutPortalGlassSubtitle;

  /// No description provided for @themeLayoutAnalyticsSuiteLabel.
  ///
  /// In en, this message translates to:
  /// **'Analytics Suite'**
  String get themeLayoutAnalyticsSuiteLabel;

  /// No description provided for @themeLayoutAnalyticsSuiteSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Multi-series area, gauges & stacked bars'**
  String get themeLayoutAnalyticsSuiteSubtitle;

  /// No description provided for @themeLayoutSplitSummaryLabel.
  ///
  /// In en, this message translates to:
  /// **'Split Summary Panel'**
  String get themeLayoutSplitSummaryLabel;

  /// No description provided for @themeLayoutSplitSummarySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Main canvas + pinned right balance & budget panel'**
  String get themeLayoutSplitSummarySubtitle;

  /// No description provided for @themeSidebarCollapsibleFlyOutLabel.
  ///
  /// In en, this message translates to:
  /// **'Collapsible Glass Fly-Out'**
  String get themeSidebarCollapsibleFlyOutLabel;

  /// No description provided for @themeSidebarCollapsibleFlyOutSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Expanding menu, badges & hover fly-out submenus'**
  String get themeSidebarCollapsibleFlyOutSubtitle;

  /// No description provided for @themeSidebarFloatingPillAccordionLabel.
  ///
  /// In en, this message translates to:
  /// **'Floating Pill Accordion'**
  String get themeSidebarFloatingPillAccordionLabel;

  /// No description provided for @themeSidebarFloatingPillAccordionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Floating glass rail, sliding highlight & inline dropdowns'**
  String get themeSidebarFloatingPillAccordionSubtitle;

  /// No description provided for @themeColorPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Pick {component} Colour'**
  String themeColorPickerTitle(String component);

  /// No description provided for @themeColorPickerHexLabel.
  ///
  /// In en, this message translates to:
  /// **'Hex Code'**
  String get themeColorPickerHexLabel;

  /// No description provided for @themeColorPickerSample.
  ///
  /// In en, this message translates to:
  /// **'Sample Aa'**
  String get themeColorPickerSample;

  /// No description provided for @themeColorPickerQuickPalette.
  ///
  /// In en, this message translates to:
  /// **'Quick Colour Palette'**
  String get themeColorPickerQuickPalette;

  /// No description provided for @themeColorPickerApply.
  ///
  /// In en, this message translates to:
  /// **'Apply Colour'**
  String get themeColorPickerApply;

  /// No description provided for @themeSwitchDashboardLayoutTooltip.
  ///
  /// In en, this message translates to:
  /// **'Switch dashboard layout & colours'**
  String get themeSwitchDashboardLayoutTooltip;

  /// No description provided for @txDetectorIgnoredMessage.
  ///
  /// In en, this message translates to:
  /// **'Ignored: either not a valid debit/credit message, app channel is disabled, or duplicate.'**
  String get txDetectorIgnoredMessage;

  /// No description provided for @txDetectorTitle.
  ///
  /// In en, this message translates to:
  /// **'SMS & Notification Auto-Detect'**
  String get txDetectorTitle;

  /// No description provided for @txDetectorDesktopNotice.
  ///
  /// In en, this message translates to:
  /// **'Live SMS BroadcastReceiver & NotificationListenerService run natively on Android. You can configure app rules and test the 3-option detection workflow below.'**
  String get txDetectorDesktopNotice;

  /// No description provided for @txDetectorEnableTitle.
  ///
  /// In en, this message translates to:
  /// **'Enable Auto-Detection'**
  String get txDetectorEnableTitle;

  /// No description provided for @txDetectorEnableSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Detect eligible Bank SMS & payment notifications automatically'**
  String get txDetectorEnableSubtitle;

  /// No description provided for @txDetectorSmsPermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Android SMS Permission'**
  String get txDetectorSmsPermissionTitle;

  /// No description provided for @txDetectorSmsPermissionGranted.
  ///
  /// In en, this message translates to:
  /// **'Granted — listening for bank debit/credit SMS'**
  String get txDetectorSmsPermissionGranted;

  /// No description provided for @txDetectorSmsPermissionPrompt.
  ///
  /// In en, this message translates to:
  /// **'Tap to grant RECEIVE_SMS / READ_SMS permission'**
  String get txDetectorSmsPermissionPrompt;

  /// No description provided for @txDetectorAvailableOnAndroid.
  ///
  /// In en, this message translates to:
  /// **'Available on Android builds'**
  String get txDetectorAvailableOnAndroid;

  /// No description provided for @txDetectorGrantButton.
  ///
  /// In en, this message translates to:
  /// **'Grant'**
  String get txDetectorGrantButton;

  /// No description provided for @txDetectorNotificationAccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment App Notification Access'**
  String get txDetectorNotificationAccessTitle;

  /// No description provided for @txDetectorNotificationAccessEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled in Android Notification Access'**
  String get txDetectorNotificationAccessEnabled;

  /// No description provided for @txDetectorNotificationAccessPrompt.
  ///
  /// In en, this message translates to:
  /// **'Enable MyMoney inside Android Notification Access'**
  String get txDetectorNotificationAccessPrompt;

  /// No description provided for @txDetectorSettingsButton.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get txDetectorSettingsButton;

  /// No description provided for @txDetectorAppChannelControls.
  ///
  /// In en, this message translates to:
  /// **'Per-App & Channel Controls'**
  String get txDetectorAppChannelControls;

  /// No description provided for @txDetectorTestPrompt.
  ///
  /// In en, this message translates to:
  /// **'Test Detection Prompt'**
  String get txDetectorTestPrompt;

  /// No description provided for @txDetectorSourceAppSmsLabel.
  ///
  /// In en, this message translates to:
  /// **'Source App / SMS'**
  String get txDetectorSourceAppSmsLabel;

  /// No description provided for @txDetectorBankSms.
  ///
  /// In en, this message translates to:
  /// **'Bank SMS'**
  String get txDetectorBankSms;

  /// No description provided for @txDetectorSampleBodyLabel.
  ///
  /// In en, this message translates to:
  /// **'Sample SMS / Notification Body'**
  String get txDetectorSampleBodyLabel;

  /// No description provided for @txDetectorParsePromptButton.
  ///
  /// In en, this message translates to:
  /// **'Parse & Show 3-Option Popup'**
  String get txDetectorParsePromptButton;

  /// No description provided for @txDetectorRecentHistory.
  ///
  /// In en, this message translates to:
  /// **'Recent Detection History ({count})'**
  String txDetectorRecentHistory(int count);

  /// No description provided for @txDetectorNoHistory.
  ///
  /// In en, this message translates to:
  /// **'No SMS or notification alerts recorded yet.'**
  String get txDetectorNoHistory;

  /// No description provided for @txDetectorHistoryStatus.
  ///
  /// In en, this message translates to:
  /// **'Status: {status}'**
  String txDetectorHistoryStatus(String status);

  /// No description provided for @txDetectorStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get txDetectorStatusPending;

  /// No description provided for @txDetectorStatusAutoFed.
  ///
  /// In en, this message translates to:
  /// **'Automatically added'**
  String get txDetectorStatusAutoFed;

  /// No description provided for @txDetectorStatusEditedSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved after editing'**
  String get txDetectorStatusEditedSaved;

  /// No description provided for @txDetectorStatusIgnored.
  ///
  /// In en, this message translates to:
  /// **'Ignored'**
  String get txDetectorStatusIgnored;

  /// No description provided for @txDetectorStatusMerged.
  ///
  /// In en, this message translates to:
  /// **'Merged'**
  String get txDetectorStatusMerged;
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
