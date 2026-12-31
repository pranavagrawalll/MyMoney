// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Marathi (`mr`).
class AppLocalizationsMr extends AppLocalizations {
  AppLocalizationsMr([String locale = 'mr']) : super(locale);

  @override
  String get appTitle => 'MyMoney';

  @override
  String mainDisabledFeatureMessage(String feature) {
    return '$feature प्रशासकाने बंद केले आहे.';
  }

  @override
  String get mainDisabledFeatureUnavailable => 'हे फीचर तात्पुरते उपलब्ध नाही.';

  @override
  String get mainMaintenanceBackSoon => 'आम्ही लवकरच परत येऊ';

  @override
  String mainFeatureDisabledByAdmin(String feature) {
    return '$feature प्रशासकाने बंद केले आहे.';
  }

  @override
  String get mainFeatureBankImport => 'बँक स्टेटमेंट आयात';

  @override
  String get mainGenericFeature => 'हे फीचर';

  @override
  String get mainEmergencyReasonRequired => 'आपत्कालीन कारण नमूद करा.';

  @override
  String mainAccountMethodNotFound(String method) {
    return '$method साठी सक्रिय खाते सापडले नाही.';
  }

  @override
  String mainTransferSuccess(String amount) {
    return '$amount ट्रान्सफर केले. एकूण शिल्लक बदललेली नाही.';
  }

  @override
  String get mainTransferAccountsRequired =>
      'ट्रान्सफरसाठी किमान दोन सक्रिय खाती तयार करा.';

  @override
  String get mainSelectedAccountNotFound => 'निवडलेले खाते सापडले नाही.';

  @override
  String mainEditEmergencyFailed(String error) {
    return 'आपत्कालीन पेमेंट संपादित करता आले नाही: $error';
  }

  @override
  String mainDeleteTransactionFailed(String error) {
    return 'व्यवहार हटवता आला नाही: $error';
  }

  @override
  String mainMoveTransactionsFailed(String error) {
    return 'निवडलेले व्यवहार हलवता आले नाहीत: $error';
  }

  @override
  String mainStatementImporterFailed(String error) {
    return 'स्टेटमेंट आयातक उघडता आला नाही: $error';
  }

  @override
  String get mainBudgetExceededTitle => 'बजेट मर्यादा ओलांडली';

  @override
  String get mainBudgetWarningTitle => 'बजेट सूचना — 80% वापरले';

  @override
  String mainAlertSpent(String amount) {
    return 'खर्च: $amount';
  }

  @override
  String mainAlertLimit(String amount) {
    return 'बजेट मर्यादा: $amount';
  }

  @override
  String mainAlertRemaining(String amount) {
    return 'शिल्लक: $amount';
  }

  @override
  String get mainBudgetExceededBody =>
      'तुम्ही या बजेटची मर्यादा ओलांडली आहे. उर्वरित खर्चाचा आढावा घ्या.';

  @override
  String get mainBudgetWarningBody =>
      'तुम्ही या बजेटपैकी किमान 80% वापरले आहे. उर्वरित खर्चाकडे लक्ष ठेवा.';

  @override
  String get mainGotIt => 'समजले';

  @override
  String get mainViewBudget => 'बजेट पहा';

  @override
  String get mainAutopayReminderTitle => 'आगामी ऑटो-डेबिट स्मरणपत्र';

  @override
  String get mainAutopayReminderIntro =>
      'नियोजित ऑटोपेपूर्वी किमान आवश्यक शिल्लक ठेवा:';

  @override
  String mainAutopayDueItem(
    String name,
    String amount,
    String when,
    String account,
  ) {
    return '$name ($amount) $when देय आहे. $account मध्ये किमान शिल्लक ठेवा.';
  }

  @override
  String mainAutopayLowBalance(String balance) {
    return 'सध्याची शिल्लक: $balance — कमी!';
  }

  @override
  String get mainViewAutopay => 'ऑटो-डेबिट पहा';

  @override
  String mainTransferTitle(String from, String to) {
    return 'ट्रान्सफर: $from → $to';
  }

  @override
  String get mainExitTitle => 'MyMoney बंद करायचे?';

  @override
  String get mainExitContent =>
      'तुमचे जतन केलेले व्यवहार आणि खात्याचा डेटा सुरक्षित राहील. ॲप बंद करायचे आहे का?';

  @override
  String get mainExitButton => 'बाहेर पडा';

  @override
  String get mainSearchTooltip => 'MyMoney मध्ये कुठेही शोधा';

  @override
  String get mainQuickAddTitle => 'MyMoney मध्ये पटकन जोडा';

  @override
  String get mainDisabledInvestmentsName => 'गुंतवणूक आणि पोर्टफोलिओ';

  @override
  String get mainDisabledSuggestionsName => 'स्मार्ट सूचना';

  @override
  String get dashboardBalanceIncludedEmpty =>
      'एकूण शिल्लकीत समाविष्ट खाती (रोख, कार्ड, UPI)';

  @override
  String dashboardBalanceIncludedAccounts(String accounts) {
    return 'एकूण शिल्लकीत समाविष्ट: $accounts';
  }

  @override
  String dashboardActiveAccounts(int count) {
    return '$count सक्रिय खाती';
  }

  @override
  String get dashboardWeekdayMondayShort => 'सोम';

  @override
  String get dashboardWeekdayTuesdayShort => 'मंगळ';

  @override
  String get dashboardWeekdayWednesdayShort => 'बुध';

  @override
  String get dashboardWeekdayThursdayShort => 'गुरु';

  @override
  String get dashboardWeekdayFridayShort => 'शुक्र';

  @override
  String get dashboardWeekdaySaturdayShort => 'शनि';

  @override
  String get dashboardWeekdaySundayShort => 'रवि';

  @override
  String get dashboardBalanceSubtitle =>
      'फक्त रोख + कार्ड + UPI • गुंतवणूक स्वतंत्रपणे ट्रॅक केली जाते';

  @override
  String get dashboardShortcutFoodMess => 'अन्न / मेस';

  @override
  String get dashboardShortcutInvestments => 'गुंतवणूक';

  @override
  String get dashboardShortcutEmergency => 'आपत्कालीन खर्च';

  @override
  String get dashboardShortcutPocketMoney => 'खिशाचे पैसे';

  @override
  String get dashboardShortcutImportFile => 'फाइल आयात';

  @override
  String get dashboardCustomCategory => 'कस्टम श्रेणी';

  @override
  String get dashboardAddShortcutTitle => 'शॉर्टकट जोडा';

  @override
  String get dashboardNewShortcutTitle => 'नवीन शॉर्टकट';

  @override
  String get dashboardEditShortcutTitle => 'शॉर्टकट संपादित करा';

  @override
  String get dashboardShortcutName => 'नाव';

  @override
  String get dashboardTransactionCategory => 'व्यवहाराची श्रेणी';

  @override
  String get dashboardShortcutIcon => 'आयकॉन';

  @override
  String get dashboardRenameShortcutTooltip => 'नाव किंवा आयकॉन बदला';

  @override
  String get dashboardDeleteShortcutTooltip => 'शॉर्टकट हटवा';

  @override
  String get dashboardShortcutRefundInterest => 'परतावा व व्याज';

  @override
  String get dashboardShortcutStatements => 'CSV, Excel व PDF स्टेटमेंट';

  @override
  String get dashboardShortcutAppAction => 'ॲपमधील कृती';

  @override
  String get dashboardSavingsLabel => 'बचत';

  @override
  String get dashboardSafeToSpendToday => 'आज खर्चासाठी सुरक्षित';

  @override
  String get dashboardBudgetStartsLater => 'बजेट नंतर सुरू होईल';

  @override
  String get dashboardBudgetEnded => 'बजेट कालावधी संपला';

  @override
  String dashboardSpentOf(String spent, String limit) {
    return '$limit पैकी $spent खर्च';
  }

  @override
  String get dashboardOverBudgetLimit => 'या मर्यादेपेक्षा जास्त';

  @override
  String get dashboardBudgetRemaining => 'या बजेटमध्ये शिल्लक';

  @override
  String get dashboardSetSavingsGoal => 'बचतीचे ध्येय ठरवा';

  @override
  String get dashboardEditSavingsGoal => 'ध्येय संपादित करा';

  @override
  String get dashboardSavingsGoalPurpose => 'तुम्ही कशासाठी बचत करत आहात?';

  @override
  String get dashboardSavingsGoalExample => 'प्रवास, लॅपटॉप, हॉस्टेल ठेव…';

  @override
  String get dashboardGoalAmount => 'ध्येयाची रक्कम';

  @override
  String get dashboardSavedSoFar => 'आतापर्यंतची बचत';

  @override
  String get dashboardGoalValidation => 'ध्येयाचे नाव आणि योग्य रक्कम भरा.';

  @override
  String get dashboardSaveGoal => 'ध्येय जतन करा';

  @override
  String get dashboardStreakTitle => 'व्यवहार नोंदणीची सलग मालिका';

  @override
  String get dashboardStreakAlreadyLogged => 'आजचा व्यवहार आधीच नोंदवला आहे!';

  @override
  String get dashboardStreakLogToday => 'सातत्य राखण्यासाठी आज व्यवहार नोंदवा.';

  @override
  String get dashboardStreakCurrent => 'सध्याची';

  @override
  String dashboardStreakDays(int count) {
    return '$count दिवस';
  }

  @override
  String get dashboardStreakBest => 'सर्वोत्तम';

  @override
  String get dashboardStreakToday => 'आज';

  @override
  String get dashboardStreakLogged => 'नोंदवले';

  @override
  String get dashboardStreakPending => 'बाकी';

  @override
  String get dashboardStartStreak => 'सलग नोंद सुरू करा';

  @override
  String get dashboardStreakTooltip => 'व्यवहार नोंदणीची सलग मालिका पहा';

  @override
  String dashboardStreakPill(int count) {
    return '$count दिवसांची सलग मालिका';
  }

  @override
  String dashboardTopCategory(String category) {
    return 'या आठवड्यात सर्वाधिक खर्च $category वर झाला.';
  }

  @override
  String get accountsManagerRecalculated =>
      'लेजरवरून खात्यांची शिल्लक पुन्हा मोजली.';

  @override
  String accountsManagerRecalculateFailed(String error) {
    return 'खात्यांची शिल्लक पुन्हा मोजता आली नाही: $error';
  }

  @override
  String get accountsManagerAddTitle => 'खाते / कार्ड जोडा';

  @override
  String get accountsManagerRenameTitle => 'खाते / कार्डचे नाव बदला';

  @override
  String get accountsManagerSensitiveInfoNotice =>
      'सोपे ओळखण्याजोगे नाव वापरा (उदा. कार्ड 1, कार्ड 2, खाते 1). कार्ड क्रमांक, PIN किंवा CVV यांसारखी संवेदनशील माहिती कधीही भरू नका.';

  @override
  String get accountsManagerFriendlyName => 'ओळखण्याजोगे नाव';

  @override
  String get accountsManagerNameHint => 'उदा. कार्ड 2, HDFC बँक, रोख वॉलेट';

  @override
  String get accountsManagerAccountType => 'खात्याचा प्रकार';

  @override
  String get accountsManagerOpeningBalance => 'प्रारंभिक शिल्लक (₹)';

  @override
  String get accountsManagerInvalidName => 'खाते किंवा कार्डचे नाव भरा.';

  @override
  String accountsManagerRemoveFailed(String error) {
    return 'खाते काढता आले नाही: $error';
  }

  @override
  String get accountsManagerKeepOneAccount =>
      'किमान एक सक्रिय मनी खाते ठेवणे आवश्यक आहे.';

  @override
  String get accountsManagerAddNew => 'नवीन जोडा';

  @override
  String get accountsManagerCloseTooltip => 'खाते व्यवस्थापन बंद करा';

  @override
  String accountsManagerTotalBalance(
    int count,
    String amount,
    String currency,
  ) {
    return '$count खात्यांमधील एकूण शिल्लक: $amount ($currency)';
  }

  @override
  String get accountsManagerRecalculate => 'पुन्हा मोजा';

  @override
  String get accountsManagerEmpty =>
      'अद्याप कोणतेही खाते नाही. सुरू करण्यासाठी खाते किंवा कार्ड जोडा.';

  @override
  String get accountsManagerRenameTooltip => 'नाव बदला';

  @override
  String accountsManagerDeleted(String name) {
    return '“$name” हटवले';
  }

  @override
  String get navHome => 'होम';

  @override
  String get navTransactions => 'व्यवहार';

  @override
  String get navAnalysis => 'विश्लेषण';

  @override
  String get navInvestment => 'गुंतवणूक';

  @override
  String get navSuggestions => 'सूचना';

  @override
  String get navMore => 'अधिक';

  @override
  String get navNews => 'बातम्या';

  @override
  String get totalBalanceLabel => 'एकूण शिल्लक';

  @override
  String get balanceSubtitle => 'फक्त रोख + कार्ड + UPI';

  @override
  String get lendingTitle => 'उधार देणे / घेणे';

  @override
  String get tabLentBorrowed => 'दिले / घेतले';

  @override
  String get tabLoanCalculator => 'कर्ज कॅल्क्युलेटर';

  @override
  String get tabPortfolio => 'पोर्टफोलिओ';

  @override
  String get tabMarketWatch => 'मार्केट वॉच';

  @override
  String get tabAnalyticalGraphs => 'आलेख';

  @override
  String get importCasPdf => 'CAS PDF आयात करा (CAMS / KFintech)';

  @override
  String get exportDataTitle => 'डेटा व अहवाल निर्यात';

  @override
  String get smartRulesTitle => 'स्मार्ट नियम आणि AI इंजिन';

  @override
  String get householdTitle => 'कुटुंब व गट खर्च विभागणी';

  @override
  String get languageTitle => 'भाषा';

  @override
  String get permissionsTitle => 'परवानग्या';

  @override
  String get allow => 'परवानगी द्या';

  @override
  String get dontAskAgain => 'पुन्हा विचारू नका';

  @override
  String get retry => 'पुन्हा प्रयत्न करा';

  @override
  String get cancel => 'रद्द करा';

  @override
  String get save => 'जतन करा';

  @override
  String get add => 'जोडा';

  @override
  String get settle => 'निकाली काढा';

  @override
  String get close => 'बंद करा';

  @override
  String get done => 'पूर्ण झाले';

  @override
  String get confirm => 'खात्री करा';

  @override
  String get delete => 'हटवा';

  @override
  String get edit => 'संपादित करा';

  @override
  String get refresh => 'रिफ्रेश करा';

  @override
  String get signOut => 'साइन आउट';

  @override
  String get loading => 'लोड होत आहे…';

  @override
  String get noAdsLoanNotice =>
      'फक्त स्थानिक ट्रॅकर. कोणतीही कर्ज जाहिरात नाही.';

  @override
  String get addTransaction => 'व्यवहार जोडा';

  @override
  String get addIncome => 'उत्पन्न जोडा';

  @override
  String get addExpense => 'खर्च जोडा';

  @override
  String get transfer => 'ट्रान्सफर';

  @override
  String get helpAndFeedback => 'मदत व अभिप्राय';

  @override
  String get helpAndFeedbackSubtitle =>
      'अभिप्राय, नवीन फीचर विनंती किंवा मदत तिकीट पाठवा';

  @override
  String get chooseLanguage => 'भाषा निवडा';

  @override
  String get languageAppliesImmediately =>
      'बदल संपूर्ण ॲपमध्ये लगेच लागू होतात.';

  @override
  String get moreSubtitle =>
      'MyMoney मधील प्रत्येक साधन, ऑफर आणि सेटिंगसाठी सुटसुटीत शॉर्टकट.';

  @override
  String get moreFooter => 'MyMoney • फक्त शैक्षणिक हेतूसाठी';

  @override
  String get sectionAccountQuickSettings => 'खाते व जलद सेटिंग्ज';

  @override
  String get sectionAiPlanning => 'AI व नियोजन';

  @override
  String get sectionOffersPerks => 'ऑफर्स व फायदे';

  @override
  String get sectionToolsTrackers => 'साधने व ट्रॅकर्स';

  @override
  String get sectionAccountData => 'खाते व डेटा';

  @override
  String get languageListSubtitle => 'English, हिन्दी (Hindi), मराठी (Marathi)';

  @override
  String get accountSecurityTitle => 'खाते व सुरक्षा';

  @override
  String get accountSecuritySubtitle =>
      'प्रोफाइल, पासकी / बायोमेट्रिक लॉक आणि खाते बदलणे';

  @override
  String get accountSecuritySubtitleUser => 'पासकी / बायोमेट्रिक लॉक आणि 2FA';

  @override
  String get aiAssistantTitle => 'AI फायनान्स असिस्टंट';

  @override
  String get aiAssistantSubtitle => 'तुमच्या नोंदींवर आधारित रिअल-टाइम उत्तरे';

  @override
  String get suggestionsGrowTitle => 'सूचना / संपत्ती वाढवा';

  @override
  String get suggestionsGrowSubtitle =>
      'वैयक्तिक बचत कल्पना, नियोजन व गुंतवणूक मार्गदर्शन';

  @override
  String get financeNewsTitle => 'आर्थिक बातम्या';

  @override
  String get financeNewsSubtitle => 'भारतीय बाजार, धोरण अद्यतने व फसवणूक सूचना';

  @override
  String get cardOffersTitle => 'कार्ड ऑफर्स आणि पॉइंट्स';

  @override
  String get cardOffersSubtitle => 'सवलती, लाउंज प्रवेश आणि रिवॉर्ड रिडेम्पशन';

  @override
  String get studentOffersTitle => 'विद्यार्थी ऑफर्स';

  @override
  String get studentOffersSubtitle =>
      'सॉफ्टवेअर, AI टूल्स व क्लाउडवर 79+ निवडक सवलती';

  @override
  String get budgetPlannerTitle => 'बजेट प्लॅनर';

  @override
  String get budgetPlannerSubtitle =>
      'खर्च मर्यादा आणि आपत्कालीन-मुक्त ट्रॅकिंग';

  @override
  String get lendingSubtitle =>
      'उधार नोंदी, कस्टम रिमाइंडर्स व कर्ज कॅल्क्युलेटर';

  @override
  String get householdSubtitle =>
      'सामायिक कौटुंबिक बजेट व अमर्याद मोफत बिल विभागणी';

  @override
  String get smartRulesSubtitle => 'UPI स्वच्छता, स्मार्ट नियम व बॅच सॉर्टिंग';

  @override
  String get smartCalculatorTitle => 'स्मार्ट कॅल्क्युलेटर व FX';

  @override
  String get smartCalculatorSubtitle =>
      'सामान्य/वैज्ञानिक, थेट चलन दर, EMI, कर्ज, SIP, GST व विभागणी';

  @override
  String get billScanTitle => 'बिल स्कॅन';

  @override
  String get billScanSubtitle => 'पावत्या स्कॅन करून खर्च भरा व कॉईन्स मिळवा';

  @override
  String get coinsWalletTitle => 'कॉईन्स वॉलेट';

  @override
  String get coinsWalletSubtitle =>
      'मिळालेले रिवॉर्ड्स, स्कॅन स्ट्रीक आणि इतिहास पहा';

  @override
  String get refundsTitle => 'दुहेरी शुल्क व परतावा';

  @override
  String get refundsSubtitle =>
      'दुहेरी डेबिट, दिवस आणि संभाव्य व्याज ट्रॅक करा';

  @override
  String get autopayTitle => 'ऑटोपे रिमाइंडर्स';

  @override
  String get autopaySubtitle =>
      'आवर्ती डेबिट आणि किमान शिल्लक सूचना व्यवस्थापित करा';

  @override
  String get liveMarketsTitle => 'लाइव्ह मार्केट्स';

  @override
  String get liveMarketsSubtitle =>
      'सोने, चांदी, तांबे बेंचमार्क, स्क्रॅप व शेअर चार्ट';

  @override
  String get emergencyPaymentsTitle => 'आपत्कालीन देयके';

  @override
  String get emergencyPaymentsSubtitle => 'अनिवार्य कारणासह तातडीचे खर्च';

  @override
  String get calendarViewTitle => 'कॅलेंडर दृश्य';

  @override
  String get calendarViewSubtitle => 'दैनंदिन निव्वळ व्यवहार व रोकड प्रवाह पहा';

  @override
  String get cardsAccountsTitle => 'कार्ड्स व खाती';

  @override
  String get cardsAccountsSubtitle => 'नावांकित रोख, कार्ड्स आणि बँक/UPI खाती';

  @override
  String get importExportTitle => 'आयात';

  @override
  String get importExportSubtitle =>
      'CSV, Excel (.xlsx) किंवा PDF स्टेटमेंट स्मार्ट-सॉर्ट करा';

  @override
  String get exportDataSubtitle =>
      'कस्टम PDF चार्ट, Excel (.xlsx), CSV व बॅकअप फाइल';

  @override
  String get permissionsSubtitle =>
      'सूचना, कॅमेरा, स्थान व डिव्हाइस प्रवेश तपासा';

  @override
  String get smsAutoDetectTitle => 'SMS व ॲप ऑटो-डिटेक्ट';

  @override
  String get smsAutoDetectSubtitle => 'Android SMS/सूचना लिसनर कॉन्फिगर करा';

  @override
  String get widgetsQuickAccessTitle => 'विजेट्स व जलद प्रवेश';

  @override
  String get widgetsQuickAccessSubtitle =>
      'होम स्क्रीन विजेट्स, थीम, बॅकग्राउंड व शॉर्टकट';

  @override
  String get trashRecoveryTitle => 'ट्रॅश व रिकव्हरी';

  @override
  String get trashRecoverySubtitle =>
      'हटवलेल्या नोंदी परत आणा किंवा कायमच्या मिटवा';

  @override
  String get appearanceThemesTitle => 'स्वरूप व थीम';

  @override
  String get appearanceThemesSubtitle =>
      'लाइट, डार्क, सिस्टम मोड आणि कस्टम पॅलेट्स';

  @override
  String get legalRiskTitle => 'कायदेशीर व जोखीम माहिती';

  @override
  String get legalRiskSubtitle => 'बीटा सूचना, आर्थिक जोखीम माहिती आणि अटी';

  @override
  String get exitAppTitle => 'MyMoney बंद करा';

  @override
  String get exitAppSubtitle => 'ॲप सुरक्षितपणे बंद करा (डेटा स्थानिक राहतो)';

  @override
  String get appLockTitle => 'MyMoney लॉक आहे';

  @override
  String get appLockSubtitle =>
      'पुढे जाण्यासाठी Face ID, Touch ID, फिंगरप्रिंट किंवा पासकी वापरा.';

  @override
  String get appLockVerifying => 'पडताळणी सुरू आहे…';

  @override
  String get appLockUnlockWithPin => 'PIN ने अनलॉक करा';

  @override
  String get appLockUnlockBiometrics => 'बायोमेट्रिक्स / पासकी ने अनलॉक करा';

  @override
  String get appLockUsePin => 'बॅकअप PIN वापरा';

  @override
  String get appLockSignInPassword => 'पासवर्डने साइन इन करा';

  @override
  String get cashLabel => 'रोख';

  @override
  String get cardLabel => 'कार्ड';

  @override
  String get upiLabel => 'UPI';

  @override
  String get incomeLabel => 'उत्पन्न';

  @override
  String get expenseLabel => 'खर्च';

  @override
  String get monthlyIncome => 'मासिक उत्पन्न';

  @override
  String get monthlyExpense => 'मासिक खर्च';

  @override
  String get netSavings => 'निव्वळ बचत';

  @override
  String get recentTransactions => 'अलीकडील व्यवहार';

  @override
  String get seeAll => 'सर्व पहा';

  @override
  String get noTransactionsYet => 'अद्याप कोणतेही व्यवहार नाहीत';

  @override
  String get searchHint => 'व्यवहार, श्रेणी शोधा…';

  @override
  String get filterAll => 'सर्व';

  @override
  String get filterIncome => 'उत्पन्न';

  @override
  String get filterExpense => 'खर्च';

  @override
  String get filterTransfer => 'ट्रान्सफर';

  @override
  String get spendingBreakdown => 'खर्चाचे विश्लेषण';

  @override
  String get incomeVsExpense => 'उत्पन्न विरुद्ध खर्च';

  @override
  String get monthlyTrend => 'मासिक कल';

  @override
  String get totalLent => 'एकूण दिलेले';

  @override
  String get totalBorrowed => 'एकूण घेतलेले';

  @override
  String get indicatorsLabel => 'इंडिकेटर्स';

  @override
  String get settingsTitle => 'सेटिंग्ज';

  @override
  String get goodDayGreeting => 'शुभ दिवस! 👋';

  @override
  String get financialOverviewSubtitle => 'हे आहे तुमचे आर्थिक अवलोकन.';

  @override
  String get totalBalanceUpper => 'एकूण शिल्लक';

  @override
  String get quickAddTitle => 'जलद जोडा';

  @override
  String get manageQuickAdd => 'जलद जोडा व्यवस्थापित करा';

  @override
  String get monthlyExpensesTitle => 'मासिक खर्च';

  @override
  String get monthlySavingsTitle => 'मासिक बचत';

  @override
  String get monthlySavingsSubtitle => 'चालू महिन्याचा निव्वळ रोकड प्रवाह';

  @override
  String get overallSavingsTitle => 'एकूण बचत';

  @override
  String get overallSavingsSubtitle => 'आतापर्यंतची एकूण रक्कम';

  @override
  String get investedAmountSeparateTitle => 'गुंतवलेली रक्कम (बचतीपासून वेगळी)';

  @override
  String get investedAmountSeparateSubtitle =>
      'सक्रिय होल्डिंग्जमधील निव्वळ मुद्दल';

  @override
  String get monthlyIncomeVsExpensesTitle => 'मासिक उत्पन्न विरुद्ध खर्च';

  @override
  String get monthlyExpensesInclBuy => 'मासिक खर्च (खरेदीसह)';

  @override
  String get scanBillLabel => 'बिल स्कॅन';

  @override
  String get searchTransactionsLongHint =>
      'शीर्षक, श्रेणी, कार्ड किंवा रकमेनुसार व्यवहार शोधा...';

  @override
  String get noTransactionsFilterEmpty =>
      'सक्रिय फिल्टरशी जुळणारे कोणतेही व्यवहार नाहीत.';

  @override
  String get listViewLabel => 'यादी';

  @override
  String get calendarViewLabel => 'कॅलेंडर';

  @override
  String get analyticsTitle => 'विश्लेषण';

  @override
  String get budgetsTitle => 'बजेट';

  @override
  String get emergencyTitle => 'आपत्कालीन';

  @override
  String get refundsShortTitle => 'परतावा';

  @override
  String get autopayShortTitle => 'ऑटोपे';

  @override
  String get transferBetweenAccountsTooltip => 'खात्यांमध्ये ट्रान्सफर';

  @override
  String get cashflowPortfolioMix => 'रोकड प्रवाह आणि पोर्टफोलिओ मिश्रण';

  @override
  String get investedLabel => 'गुंतवलेले';

  @override
  String get mixLabel => 'मिश्रण';

  @override
  String get budgetCreateMonthlyLimit =>
      'मासिक मर्यादा तयार करा (आपत्कालीन वगळून).';

  @override
  String get myAccountsAndCards => 'माझी खाती व कार्ड्स';

  @override
  String get manageLabel => 'व्यवस्थापित करा';

  @override
  String get searchInvestmentsHint =>
      'गुंतवणूक शोधा (सोने, चांदी, शेअर्स, म्युच्युअल फंड)...';

  @override
  String get totalInvestedUpper => 'एकूण गुंतवणूक';

  @override
  String activeHoldingsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count सक्रिय होल्डिंग्ज',
      one: '1 सक्रिय होल्डिंग',
    );
    return '$_temp0';
  }

  @override
  String get currentMarketValueWaiting =>
      'सध्याचे बाजार मूल्य: समर्थित भावाची प्रतीक्षा';

  @override
  String currentMarketValuePriced(String value) {
    return 'सध्याचे बाजार मूल्य (मूल्यांकित होल्डिंग्ज): $value';
  }

  @override
  String get buyLabel => 'खरेदी करा';

  @override
  String get sellLabel => 'विका';

  @override
  String get myHoldingsTitle => 'माझी होल्डिंग्ज';

  @override
  String assetsCountLabel(int count) {
    return '$count मालमत्ता';
  }

  @override
  String get casHoldingsTitle => 'म्युच्युअल फंड / CAS होल्डिंग्ज';

  @override
  String get importCasLabel => 'CAS आयात करा';

  @override
  String get casSeparateSubtitle => 'रोख + कार्ड + UPI एकूण शिल्लकपासून वेगळे';

  @override
  String get casDescriptionText =>
      'फोलिओ, युनिट्स, NAV, गुंतवलेले विरुद्ध सध्याचे मूल्य आणि स्वयंचलित XIRR स्थानिक पातळीवर काढण्यासाठी CAMS / KFintech CAS PDF आयात करा.';

  @override
  String get viewAll => 'सर्व पहा';

  @override
  String get noTransactionsRecordedHint =>
      'अद्याप कोणताही व्यवहार नोंदवला गेलेला नाही. वरील क्विक अॅक्शनवरून जोडा.';

  @override
  String get savingsGoalTitle => 'बचत ध्येय';

  @override
  String get setOneLabel => 'ध्येय सेट करा';

  @override
  String get savingsGoalEmptyHint =>
      'तुमच्यासाठी महत्त्वाची गोष्ट निवडा आणि तुमच्या गतीने प्रगती ट्रॅक करा.';

  @override
  String get weeklySummaryTitle => 'तुमचा आठवडा, सोप्या सारांशात';

  @override
  String get weeklySummaryEmptyHint =>
      'या आठवड्यात अद्याप कोणताही खर्च नोंदवला गेलेला नाही. उपयुक्त सारांशासाठी नोंदी जोडा.';

  @override
  String get scopeMonthly => 'मासिक';

  @override
  String get scope3M => '3 महिने';

  @override
  String get scope6M => '6 महिने';

  @override
  String get scopeOverall => 'एकूण';

  @override
  String get customizeLabel => 'कस्टमाइझ';

  @override
  String barGraphIncomeVsExpenses(String granularity) {
    return 'बार ग्राफ • $granularity उत्पन्न विरुद्ध खर्च';
  }

  @override
  String get barGraphLegend => 'हिरवा = उत्पन्न • कोरल = खर्च';

  @override
  String get barGraphLegendAvg =>
      'हिरवा = उत्पन्न • कोरल = खर्च • डॅश्ड = सरासरी खर्च';

  @override
  String get emptyBarGraphHint => 'बार ग्राफ पाहण्यासाठी व्यवहार जोडा.';

  @override
  String get lineGraphSavingsTrend => 'लाइन ग्राफ • एकूण बचत कल';

  @override
  String get lineGraphCumulativeSubtitle => 'काळानुसार संचयी निव्वळ बचत प्रगती';

  @override
  String lineGraphPerPeriodSubtitle(String granularity) {
    return 'प्रति $granularity कालावधी निव्वळ रोख प्रवाह';
  }

  @override
  String get cumulativeLabel => 'संचयी';

  @override
  String get perPeriodLabel => 'प्रति कालावधी';

  @override
  String get emptyLineGraphHint => 'लाइन ग्राफ पाहण्यासाठी व्यवहार जोडा.';

  @override
  String pieChartExpenseDistribution(String scope) {
    return 'पाय चार्ट • खर्च वितरण ($scope)';
  }

  @override
  String pieChartOutflowTypes(String scope) {
    return 'पाय चार्ट • खर्चाचे प्रकार ($scope)';
  }

  @override
  String pieChartIncomeSources(String scope) {
    return 'पाय चार्ट • उत्पन्नाचे स्रोत ($scope)';
  }

  @override
  String get pieChartSubtitle =>
      'झूम किंवा वाटा व सरासरी पाहण्यासाठी स्लाइसवर पिंच/स्क्रॉल/टॅप करा';

  @override
  String get categoriesTab => 'श्रेणी';

  @override
  String get channelsTab => 'माध्यमे';

  @override
  String get noIncomePeriod => 'या कालावधीत कोणतेही उत्पन्न नोंदवलेले नाही.';

  @override
  String get noExpensesPeriod => 'या कालावधीत कोणताही खर्च नोंदवलेला नाही.';

  @override
  String get goldPurityComparisonTitle =>
      'सोने शुद्धता तुलना (100 वर अनुक्रमित)';

  @override
  String get candlesLabel => 'कँडल्स';

  @override
  String get lineLabel => 'लाइन';

  @override
  String get zoomOutTooltip => 'झूम आउट';

  @override
  String get zoomInTooltip => 'झूम इन';

  @override
  String get resetZoomTooltip => 'झूम रीसेट करण्यासाठी टॅप करा (1.0x)';

  @override
  String get defaultZoomTooltip => 'डीफॉल्ट झूम (1.0x)';

  @override
  String get quickLogTitle => 'क्विक लॉग';

  @override
  String get quickLogSubtitle => 'तात्काळ जतन करा — लॉगिनची गरज नाही';

  @override
  String get quickLogAmountHint => 'रक्कम टाका';

  @override
  String get quickLogInvalidAmount => 'कृपया योग्य रक्कम प्रविष्ट करा.';

  @override
  String get quickLogNoteHint => 'टीप किंवा श्रेणी (पर्यायी)';

  @override
  String get quickLogSaved => 'स्थानिकरीत्या जतन झाले! आपोआप सिंक होईल.';

  @override
  String get investedCapitalTitle => 'गुंतवलेले भांडवल (स्वतंत्र पोर्टफोलिओ)';

  @override
  String get openPortfolioHint => 'पोर्टफोलिओ उघडा →';

  @override
  String get splashTagline => 'पैसा, स्पष्ट आणि सोपा';

  @override
  String get splashHeadline => 'प्रत्येक रुपयाचा\nअचूक हिशोब ठेवा.';

  @override
  String get splashBody =>
      'प्रत्येक रुपया ट्रॅक करा, चांगले नियोजन करा आणि तुमच्या पैशांवर पूर्ण नियंत्रण ठेवा — एका शांत, स्पष्ट ठिकाणी.';

  @override
  String get splashFeature1 => 'आज तुम्ही किती खर्च केला हे जाणून घ्या';

  @override
  String get splashFeature2 => 'महत्त्वाच्या गोष्टींसाठी जागा तयार करा';

  @override
  String get splashGetStarted => 'सुरू करा';

  @override
  String get splashPreparing => 'तुमची जागा तयार होत आहे';

  @override
  String get splashSignInPrompt => 'आधीच खाते आहे? साइन इन करा';

  @override
  String get emergencySpendingTitle => 'आपत्कालीन खर्च';

  @override
  String get emergencySpendingSubtitle =>
      'कारणासह तातडीचा खर्च — नियमित बजेटपासून पूर्णपणे वेगळा.';

  @override
  String get addEmergencyBtn => 'आपत्काल जोडा';

  @override
  String get noEmergencyPayments => 'अद्याप कोणतेही आपत्कालीन पेमेंट नाही.';

  @override
  String get noEmergencyPaymentsHint =>
      'अनिवार्य कारणासह तातडीचे पेमेंट नोंदवण्यासाठी आपत्काल जोडा वापरा.';

  @override
  String get trashTitle => 'ट्रॅश';

  @override
  String get automaticDeletionTitle => 'स्वयंचलित हटवणे';

  @override
  String get automaticDeletionHint =>
      'निवडलेल्या कालावधीनंतर हटवलेले आयटम कायमचे काढले जातात.';

  @override
  String get restoreLabel => 'पुनर्संचयित करा';

  @override
  String get deletePermanentlyLabel => 'कायमचे हटवा';

  @override
  String get restoreSelectedLabel => 'निवडलेले पुनर्संचयित करा';

  @override
  String get deleteSelectedPermanentlyLabel => 'निवडलेले कायमचे हटवा';

  @override
  String get cancelSelectionLabel => 'निवड रद्द करा';

  @override
  String get selectLabel => 'निवडा';

  @override
  String get applyLabel => 'लागू करा';

  @override
  String get resetAllLabel => 'सर्व रीसेट करा';

  @override
  String get filterTransactionsTitle => 'व्यवहार फिल्टर करा';

  @override
  String get transactionTypeLabel => 'व्यवहार प्रकार';

  @override
  String get cardAccountLabel => 'कार्ड / खाते';

  @override
  String get allAccountsCards => 'सर्व खाती आणि कार्ड्स';

  @override
  String get paymentModeLabel => 'पेमेंट माध्यम';

  @override
  String get amountFilterLabel => 'रक्कम फिल्टर';

  @override
  String get anyLabel => 'कोणतेही';

  @override
  String get categoryLabel => 'श्रेणी';

  @override
  String get allCategoriesLabel => 'सर्व श्रेणी';

  @override
  String get dateRangeLabel => 'तारीख श्रेणी';

  @override
  String get clearDatesLabel => 'तारखा साफ करा';

  @override
  String get minExceedsMaxError =>
      'किमान रक्कम कमाल रकमेपेक्षा जास्त असू शकत नाही.';

  @override
  String get couldNotLoadTransactions => 'व्यवहार लोड करता आले नाहीत.';

  @override
  String get planYourSpendingTitle => 'तुमच्या खर्चाचे नियोजन करा';

  @override
  String get planYourSpendingSubtitle =>
      'एकूण आणि श्रेणी मर्यादा ट्रॅक करा. आपत्कालीन पेमेंट यात समाविष्ट नाहीत.';

  @override
  String get addBudgetBtn => 'बजेट जोडा';

  @override
  String get noBudgetsYet => 'अद्याप कोणतेही बजेट तयार केलेले नाही';

  @override
  String get noBudgetsYetHint =>
      'तुमची पहिली खर्च मर्यादा सेट करण्यासाठी बजेट जोडा वर टॅप करा.';

  @override
  String get budgetLabel => 'बजेट';

  @override
  String get budgetAnalyticsTitle => 'बजेट विश्लेषण';

  @override
  String get totalEligibleSpending => 'एकूण पात्र खर्च';

  @override
  String get categoryWiseSpending => 'श्रेणी-निहाय खर्च';

  @override
  String get noEligibleSpendingPeriod =>
      'या कालावधीत कोणताही पात्र खर्च नोंदवलेला नाही.';

  @override
  String get overallBudgetLabel => 'एकूण बजेट';

  @override
  String get customizeVisualAnalytics => 'व्हिज्युअल विश्लेषण कस्टमाइझ करा';

  @override
  String get timeGranularityLabel => 'वेळ कालावधी (बार आणि लाइन)';

  @override
  String get histogramBracketsLabel => 'हिस्टोग्राम गट';

  @override
  String get visibleChartsLabel => 'दिसणारे चार्ट्स';

  @override
  String get chartBarLabel => 'बार ग्राफ • उत्पन्न विरुद्ध खर्च';

  @override
  String get chartLineLabel => 'लाइन ग्राफ • बचत कल';

  @override
  String get chartPieLabel => 'पाय चार्ट • खर्च वितरण';

  @override
  String get chartHistogramLabel => 'हिस्टोग्राम • खर्च रक्कम वितरण';

  @override
  String get chartWeekdayLabel => 'आठवड्यातील दिवसांचा खर्च नमुना';

  @override
  String get donutStyleLabel => 'डोनट शैली (बंद = भरलेला पाय)';

  @override
  String get showDashedAvgLabel => 'डॅश्ड सरासरी रेषा दाखवा';

  @override
  String get areaShadingLabel => 'बचत रेषेखाली शेडिंग';

  @override
  String get includeInvBuyLabel => 'गुंतवणूक खरेदी खर्च समाविष्ट करा';

  @override
  String get includeEmergencyLabel => 'आपत्कालीन खर्च समाविष्ट करा';

  @override
  String get visualAnalyticsTitle => 'व्हिज्युअल विश्लेषण';

  @override
  String get accountTitle => 'खाते';

  @override
  String get noActiveAccountSignedIn => 'कोणतेही सक्रिय खाते साइन इन नाही.';

  @override
  String get editProfileLabel => 'प्रोफाइल संपादित करा';

  @override
  String get personalProfileUpper => 'वैयक्तिक प्रोफाइल';

  @override
  String get authenticatorAppLabel => 'ऑथेंटिकेटर अॅप';

  @override
  String get appLockPasskeyLabel => 'अॅप लॉक / पासकी';

  @override
  String get changePasswordLabel => 'पासवर्ड बदला';

  @override
  String get changePasswordSubtitle =>
      'सध्याचा पासवर्ड सत्यापित करा आणि नवीन निवडा';

  @override
  String get switchAccountUpper => 'साइन-इन खाते बदला';

  @override
  String get activeLabel => 'सक्रिय';

  @override
  String get cloudSyncTitle => 'क्लाउड सिंक';

  @override
  String get autoSyncWhenOnline => 'ऑनलाइन असताना ऑटो-सिंक';

  @override
  String get syncProfileSettingsLabel => 'प्रोफाइल सेटिंग्ज सिंक करा';

  @override
  String get syncProfileSettingsSubtitle =>
      'साइन-इन डिव्हाइसेसवर प्राधान्ये शेअर करा';

  @override
  String get settingsFeaturesUpper => 'सेटिंग्ज · वैशिष्ट्ये';

  @override
  String get financeNewsFeedLabel => 'वित्त बातम्या फीड';

  @override
  String get financeNewsFeedSubtitle =>
      'भारतीय वित्त बातम्या आणि सुरक्षा अलर्ट दाखवा';

  @override
  String get syncWidgetDataNow => 'विजेट डेटा आता सिंक करा';

  @override
  String get syncSnapshotNow => 'स्नॅपशॉट आता सिंक करा';

  @override
  String get autoSyncWidgetsTitle => 'विजेट ऑटो-सिंक';

  @override
  String get autoSyncWidgetsSubtitle =>
      'व्यवहार, बजेट किंवा दर अपडेट होताच स्नॅपशॉट आपोआप पाठवा.';

  @override
  String get lastSyncedLabel => 'शेवटचे सिंक';

  @override
  String get marketWatchSymbolsTitle => 'मार्केट वॉच विजेट चिन्हे';

  @override
  String get marketWatchSymbolsSubtitle =>
      'लाइव्ह मार्केट रेट्स विजेटवर दाखवण्यासाठी 4 पर्यंत कॅश्ड दर निवडा.';

  @override
  String get quickActionDeepLinksTitle => 'क्विक-अॅक्शन डीप लिंक्स';

  @override
  String get quickActionDeepLinksSubtitle =>
      'विजेट स्क्रीन कशी उघडतात हे पाहण्यासाठी कोणत्याही शॉर्टकटवर टॅप करा.';

  @override
  String get customizeAppearanceTitle => 'देखावा कस्टमाइझ करा';

  @override
  String get customizeMarketChart => 'मार्केट चार्ट कस्टमाइझ करा';

  @override
  String get visibleZoomWindowBars => 'दृश्य झूम विंडो (बार)';

  @override
  String get showVolumeBars => 'व्हॉल्यूम हिस्टोग्राम बार दाखवा';

  @override
  String get showGridlinesGuides => 'ग्रिडलाइन आणि वेळ मार्गदर्शक दाखवा';

  @override
  String get hollowBullishCandles => 'पोकळ बुलिश कँडल्स';

  @override
  String get floatingOhlcvHud => 'फ्लोटिंग OHLCV क्रॉसहेअर HUD';

  @override
  String get dashedAvgBaseline => 'डॅश्ड सरासरी किंमत रेषा (लाइन)';

  @override
  String get gradientAreaShading => 'ग्रेडिएंट एरिया शेडिंग (लाइन)';

  @override
  String get tradingIndicatorsTitle => 'ट्रेडिंग निर्देशक';

  @override
  String get priceOverlaysLabel => 'किंमत ओव्हरले';

  @override
  String get momentumOscillatorsLabel => 'मोमेंटम ऑसिलेटर';

  @override
  String get clearAllLabel => 'सर्व साफ करा';

  @override
  String get marketChartsLiveCandles => 'मार्केट चार्ट आणि लाइव्ह कँडल्स';

  @override
  String get visibleGraphsSeries => 'दिसणारे ग्राफ आणि मालिका';

  @override
  String get addEtfLabel => 'ETF जोडा';

  @override
  String get selectStockLabel => 'स्टॉक निवडा';

  @override
  String get addStockLabel => 'शेअर जोडा';

  @override
  String get range1Day => '1 दिवस';

  @override
  String get range30Days => '30 दिवस';

  @override
  String get range90Days => '90 दिवस';

  @override
  String get range6Months => '6 महिने';

  @override
  String get range1Year => '1 वर्ष';

  @override
  String get rangeAllHistory => 'सर्व इतिहास';

  @override
  String get customWatchlistEmpty => 'तुमची कस्टम शेअर वॉचलिस्ट रिकामी आहे.';

  @override
  String get addFirstStock => 'तुमचा पहिला शेअर जोडा';

  @override
  String get dailyBenchmarkNotice =>
      'दैनिक बेंचमार्क फीड दैनिक दर प्रकाशित करते (इंट्राडे O/H/L नाही).';

  @override
  String get monthlyAverageLabel => 'मासिक सरासरी';

  @override
  String get noMonthlyAveragesRange =>
      'या कालावधीसाठी कोणतीही मासिक सरासरी उपलब्ध नाही.';

  @override
  String get notEnoughPriceRecords =>
      'बदल मोजण्यासाठी पुरेसे किंमत रेकॉर्ड नाहीत.';

  @override
  String get weeklyAverageLabel => 'साप्ताहिक सरासरी';

  @override
  String get noWeeklyAverages => 'कोणतीही साप्ताहिक सरासरी उपलब्ध नाही.';

  @override
  String get priceDistributionHistogram => 'किंमत वितरण (हिस्टोग्राम)';

  @override
  String get copperSyncingLabel => 'तांबे: सिंक होत आहे…';

  @override
  String get notEnoughAlignedHistory => 'तुलनेसाठी पुरेसा संरेखित इतिहास नाही.';

  @override
  String get notEnoughAlignedGoldPurity =>
      'पुरेसा संरेखित सोने शुद्धता डेटा नाही.';

  @override
  String get chooseVisibleGraphsTooltip => 'दिसणारे ग्राफ आणि मालिका निवडा';

  @override
  String get refreshChartDataTooltip => 'चार्ट डेटा रिफ्रेश करा';

  @override
  String get removeSelectedStockTooltip => 'निवडलेला शेअर काढा';

  @override
  String get chooseReportSections => 'अहवाल विभाग निवडा';

  @override
  String get chooseReportSectionsHint =>
      'स्क्रीनवर दाखवण्यासाठी आणि PDF निर्यातीत समाविष्ट करण्यासाठी चार्ट्स व तक्ते निवडा.';

  @override
  String get viewAnalysisLabel => 'विश्लेषण पहा';

  @override
  String get customizeChartsPdfReport => 'चार्ट्स आणि PDF अहवाल कस्टमाइझ करा';

  @override
  String get timePeriodGrouping => 'वेळ कालावधी गट';

  @override
  String get topMerchantsLimit => 'शीर्ष मर्चंट्स मर्यादा';

  @override
  String get donutRingStyleLabel => 'डोनट रिंग शैली (बंद = पूर्ण पाय)';

  @override
  String get showAxisGridlinesLabel => 'अक्ष ग्रिडलाइन आणि रुपये स्केल दाखवा';

  @override
  String get showAvgBenchmarkLine => 'सरासरी बेंचमार्क रेषा दाखवा';

  @override
  String get includeExecutiveInsights =>
      'कार्यकारी अंतर्दृष्टी बॉक्स समाविष्ट करा';

  @override
  String get includeWeekdayChart =>
      'आठवड्यातील दिवसांचा खर्च चार्ट समाविष्ट करा';

  @override
  String get includeTop10Largest => 'शीर्ष 10 सर्वात मोठे व्यवहार समाविष्ट करा';

  @override
  String get exportDetailedPdfReport => 'सविस्तर PDF अहवाल निर्यात करा';

  @override
  String get openPrintPdf => 'PDF उघडा / प्रिंट करा';

  @override
  String get savePdfFile => 'PDF फाईल जतन करा';

  @override
  String get statementAnalysisStandalone => 'स्टेटमेंट विश्लेषण';

  @override
  String get exportAsPdf => 'PDF म्हणून निर्यात करा';

  @override
  String get readOnlyDbUntouched => 'केवळ वाचा • DB अबाधित';

  @override
  String get noTransactionsToPlot => 'प्लॉट करण्यासाठी कोणताही व्यवहार नाही.';

  @override
  String get noDataToPlot => 'प्लॉट करण्यासाठी कोणताही डेटा नाही.';

  @override
  String get noDebitCategories => 'कोणतीही डेबिट श्रेणी नाही.';

  @override
  String get noDataAvailable => 'कोणताही डेटा उपलब्ध नाही.';

  @override
  String get noMerchantRows => 'कोणतीही मर्चंट ओळ उपलब्ध नाही.';

  @override
  String get merchantCol => 'मर्चंट';

  @override
  String get typeCol => 'प्रकार';

  @override
  String get txnsCol => 'व्यवहार';

  @override
  String get totalCol => 'एकूण';

  @override
  String get dateCol => 'तारीख';

  @override
  String get titleCol => 'शीर्षक';

  @override
  String get amountCol => 'रक्कम';

  @override
  String get customizeChartsBinsTooltip => 'चार्ट्स आणि बिन कस्टमाइझ करा';

  @override
  String get chooseReportSectionsTooltip => 'अहवाल विभाग निवडा';

  @override
  String get enterValidPositiveAmount => 'कृपया वैध धन रक्कम प्रविष्ट करा.';

  @override
  String get chooseDifferentAccounts =>
      'ट्रान्सफरसाठी दोन वेगळी खाती किंवा कार्ड्स निवडा.';

  @override
  String get transferHandlerUnavailable => 'खाते ट्रान्सफर हँडलर उपलब्ध नाही.';

  @override
  String get enterDescriptionError => 'कृपया वर्णन प्रविष्ट करा.';

  @override
  String get enterEmergencyReasonError =>
      'कृपया अनिवार्य आपत्कालीन कारण प्रविष्ट करा.';

  @override
  String get emergencyHandlerUnavailable => 'आपत्कालीन हँडलर उपलब्ध नाही.';

  @override
  String get createTwoAccountsTransfer =>
      'ट्रान्सफर नोंदवण्यासाठी किमान दोन खाती किंवा कार्ड्स तयार करा.';

  @override
  String get removeBillTooltip => 'बिल काढा';

  @override
  String get savedLabel => 'जतन केले';

  @override
  String get emergencyRequiredFieldsError =>
      'वर्णन, वैध रक्कम आणि आपत्कालीन कारण प्रविष्ट करा.';

  @override
  String get reviewLabel => 'पुनरावलोकन';

  @override
  String get enterValidTransferAmount => 'वैध ट्रान्सफर रक्कम प्रविष्ट करा.';

  @override
  String get selectDifferentAccountsError =>
      'ट्रान्सफरसाठी दोन वेगळी खाती निवडा.';

  @override
  String get closeAddTransactionTooltip => 'व्यवहार जोडणे बंद करा';

  @override
  String get fromAccountCard => 'खाते / कार्डपासून';

  @override
  String get swapAccountsTooltip => 'खाती बदला';

  @override
  String get toAccountCard => 'खाते / कार्डमध्ये';

  @override
  String get amountInrLabel => 'रक्कम (₹)';

  @override
  String get noteOptionalLabel => 'टीप (पर्यायी)';

  @override
  String get transferNoteHint => 'उदा. ATM काढणे, UPI टॉप-अप, कार्ड पेमेंट';

  @override
  String get descriptionLabel => 'वर्णन';

  @override
  String get txDescriptionHint => 'उदा. दुपारचे जेवण, पगार, प्रवास';

  @override
  String get accountCardLabel => 'खाते / कार्ड';

  @override
  String get paymentChannelLabel => 'पेमेंट माध्यम';

  @override
  String get emergencyReasonRequired => 'आपत्कालीन कारण (अनिवार्य)';

  @override
  String get emergencyReasonHint =>
      'उदा. वैद्यकीय तपासणी (नियमित बजेटपासून वेगळे)';

  @override
  String get paymentDescriptionLabel => 'पेमेंट वर्णन';

  @override
  String get hospitalBillHint => 'उदा. रुग्णालयाचे बिल';

  @override
  String get paymentMethodLabel => 'पेमेंट पद्धत';

  @override
  String get whyEmergencyRequired => 'हा आपत्काल का आहे? (अनिवार्य)';

  @override
  String get enterBriefReasonHint => 'थोडक्यात कारण टाका';

  @override
  String get fromLabel => 'पासून';

  @override
  String get toLabel => 'पर्यंत';

  @override
  String get referenceInterestRateTitle => 'संदर्भ व्याज दर (% वार्षिक)';

  @override
  String get saveRateLabel => 'दर जतन करा';

  @override
  String get refundReceivedQuestion => 'परतावा मिळाला का?';

  @override
  String get refundReceivedHint =>
      'प्रत्यक्ष परतावा तारीख आणि रक्कम टाकण्यासाठी चालू करा';

  @override
  String get alsoRecordRefundAccount => 'प्रत्यक्ष परतावा खात्यातही नोंदवा';

  @override
  String get alsoRecordRefundHint =>
      'पर्यायी: खाते शिल्लक अपडेट करण्यासाठी उत्पन्न नोंद जोडतो';

  @override
  String get refundTrackerTitle => 'परतावा ट्रॅकर';

  @override
  String get refundTrackerSubtitle =>
      'अडकलेले परतावे, ठेवलेले दिवस, संधी व्याज आणि फरक ट्रॅक करा.';

  @override
  String get addRefundLabel => 'परतावा जोडा';

  @override
  String get fetchPublicRateLabel => 'सार्वजनिक दर आणा';

  @override
  String get editRateLabel => 'दर संपादित करा';

  @override
  String get noRefundEntriesYet => 'अद्याप कोणत्याही परतावा नोंदी नाहीत';

  @override
  String get duplicateBadge => 'डुप्लिकेट';

  @override
  String get overdueBadge => 'मुदत संपलेले';

  @override
  String get markReceivedLabel => 'प्राप्त चिन्हांकित करा';

  @override
  String get annualInterestRateLabel => 'वार्षिक व्याज दर (%)';

  @override
  String get sourceMerchantBankLabel => 'स्रोत / मर्चंट / बँक';

  @override
  String get refundSourceHint => 'उदा. IRCTC, Amazon, HDFC UPI डबल डेबिट';

  @override
  String get reasonLabel => 'कारण';

  @override
  String get refundReasonHint =>
      'उदा. सर्व्हर टाइमआउटवर दुहेरी कपात / ऑर्डर रद्द';

  @override
  String get interestRatePaLabel => 'व्याज दर (% वार्षिक)';

  @override
  String get dateMoneyBlockedLabel => 'पैसे कापले / अडकल्याची तारीख';

  @override
  String get dateReceivedLabel => 'प्राप्तीची तारीख';

  @override
  String get creditToAccountCard => 'खाते / कार्डमध्ये जमा करा';

  @override
  String get notesReferenceIdOptional => 'टीपा / संदर्भ आयडी (पर्यायी)';

  @override
  String get savedDeviceCloudUnavailable =>
      'या डिव्हाइसवर जतन झाले; क्लाउड सेटिंग्ज सिंक उपलब्ध नाही.';

  @override
  String get couldNotUpdateNewsSettings =>
      'वित्त बातम्या सेटिंग्ज अपडेट होऊ शकल्या नाहीत.';

  @override
  String get cloudProfileSyncUnavailable =>
      'क्लाउड प्रोफाइल सेटिंग्ज आता सिंक होऊ शकल्या नाहीत.';

  @override
  String get couldNotUpdateProfileSync =>
      'प्रोफाइल सिंक सेटिंग्ज अपडेट होऊ शकल्या नाहीत.';

  @override
  String get couldNotUpdateAutoSync =>
      'ऑटो-सिंक सेटिंग्ज अपडेट होऊ शकल्या नाहीत.';

  @override
  String get helpLegalUpper => 'मदत आणि कायदेशीर';

  @override
  String get feedbackFeatureRequests => 'अभिप्राय आणि वैशिष्ट्य विनंत्या';

  @override
  String get feedbackFeatureRequestsSubtitle => 'डेव्हलपरला खाजगी संदेश पाठवा';

  @override
  String get termsRiskDisclosure => 'अटी आणि जोखीम प्रकटीकरण';

  @override
  String get termsRiskDisclosureSubtitle =>
      'बीटा सूचना, जोखीम आणि वापराच्या अटी';

  @override
  String get addAnotherAccount => 'आणखी एक खाते जोडा';

  @override
  String get addAnotherAccountSubtitle =>
      'विद्यमान खाते जोडा किंवा नवीन स्वतंत्र प्रोफाइल तयार करा';

  @override
  String get logOutLabel => 'लॉग आउट';

  @override
  String get logOutSubtitle =>
      'डिस्कवरील खाते व्हॉल्ट सुरक्षित ठेवून साइन आउट करा';

  @override
  String get deleteAccountLabel => 'खाते हटवा';

  @override
  String get deleteAccountSubtitle =>
      'हे प्रोफाइल, क्रेडेंशियल आणि व्हॉल्ट फोल्डर कायमचे हटवा';

  @override
  String get couldNotDeleteAccount =>
      'हे खाते हटवता आले नाही. कृपया पुन्हा प्रयत्न करा.';

  @override
  String get fullNameLabel => 'पूर्ण नाव';

  @override
  String get ageLabel => 'वय';

  @override
  String get occupationLabel => 'व्यवसाय';

  @override
  String get emailIdLabel => 'ईमेल आयडी';

  @override
  String get goalNotesOptional => 'ध्येय / टीपा (पर्यायी)';

  @override
  String get calcPositiveAmountFirst => 'प्रथम धन रक्कम मोजा.';

  @override
  String get labelCalculationTitle => 'गणनेला लेबल द्या';

  @override
  String get smartCalculatorLabel => 'स्मार्ट कॅल्क्युलेटर';

  @override
  String get useInTransactionLabel => 'व्यवहारात वापरा';

  @override
  String get liveCurrencyExchanger => 'लाइव्ह चलन परिवर्तक';

  @override
  String get favoriteCurrenciesLabel => 'आवडती चलने';

  @override
  String get addGstLabel => 'GST जोडा';

  @override
  String get removeGstLabel => 'GST काढा';

  @override
  String get unitConverterLabel => 'एकक परिवर्तक';

  @override
  String get clearLabel => 'साफ करा';

  @override
  String get optionalLabelHint => 'पर्यायी लेबल (उदा., हॉस्टेल भाडे)';

  @override
  String get calculatorModeTooltip => 'कॅल्क्युलेटर मोड';

  @override
  String get refreshRatesTooltip => 'दर रिफ्रेश करा';

  @override
  String get swapCurrenciesTooltip => 'चलने बदला';

  @override
  String get unitLabel => 'एकक';

  @override
  String get customGstPercent => 'कस्टम GST %';

  @override
  String get addOrEditLabelTooltip => 'लेबल जोडा किंवा संपादित करा';

  @override
  String get sidebarExpandTooltip => 'साइडबार विस्तृत करा';

  @override
  String get sidebarSmartWealthSuite => 'स्मार्ट वेल्थ सुइट';

  @override
  String get sidebarSearchTooltip => 'MyMoney मध्ये कुठेही शोधा';

  @override
  String get sidebarSearchHint => 'अॅपमध्ये शोधा...';

  @override
  String get sidebarClearSearchTooltip => 'शोध साफ करा';

  @override
  String get sidebarTabColorsTooltip => 'टॅबचे रंग आणि निवड';

  @override
  String get sidebarTabColorsStudioTooltip => 'टॅब रंग स्टुडिओ आणि निवड';

  @override
  String get sidebarTabColorsReady => 'MyMoney • टॅबचे रंग तयार';

  @override
  String get sidebarAddTransactionTooltip => 'व्यवहार जोडा';

  @override
  String get sidebarTransferFundsTooltip => 'रक्कम हस्तांतरित करा';

  @override
  String get sidebarRecordEmergencyTooltip => 'आपत्कालीन खर्च नोंदवा';

  @override
  String get sidebarImportStatementTooltip =>
      'स्टेटमेंट आयात करा (PDF / Excel / CSV)';

  @override
  String get sidebarNoLocalMatches => 'स्थानिक जुळणी नाही';

  @override
  String get sidebarFullSearch => 'पूर्ण शोध';

  @override
  String sidebarResultsCount(int count) {
    return 'निकाल ($count)';
  }

  @override
  String get sidebarExpand => 'विस्तृत करा';

  @override
  String get sidebarMenu => 'मेनू';

  @override
  String get sidebarWorkspaceTools => 'कार्यक्षेत्र साधने';

  @override
  String get sidebarBudgetPlanner => 'अर्थसंकल्प नियोजक';

  @override
  String get sidebarRefundsInterest => 'परतावा आणि व्याज';

  @override
  String get sidebarAutopayReminders => 'ऑटोपे स्मरणपत्रे';

  @override
  String get sidebarLiveMarkets => 'थेट बाजार';

  @override
  String get sidebarGstBills => 'GST आणि बिले';

  @override
  String get sidebarTrashRecovery => 'कचरा पेटी आणि पुनर्प्राप्ती';

  @override
  String get sidebarWorkspaceAccordion => 'कार्यक्षेत्र विभाग';

  @override
  String get calculatorModeCalculator => 'कॅल्क्युलेटर';

  @override
  String get calculatorModeCurrency => 'चलन';

  @override
  String get calculatorModeEmi => 'EMI';

  @override
  String get calculatorModeSip => 'SIP';

  @override
  String get calculatorModeGst => 'GST';

  @override
  String get calculatorModeSplit => 'बिल वाटा';

  @override
  String get calculatorModeUnits => 'एकके';

  @override
  String get calculatorModeHistory => 'इतिहास';

  @override
  String get loanCalculatorLabel => 'कर्ज कॅल्क्युलेटर';

  @override
  String get calcInvalidExpression => 'अवैध अभिव्यक्ती';

  @override
  String get calcErrorEmptyExpression => 'अभिव्यक्ती रिकामी आहे';

  @override
  String get calcErrorUnexpectedSyntax => 'अनपेक्षित सिंटॅक्स';

  @override
  String get calcErrorMathError => 'गणितातील त्रुटी';

  @override
  String get calcErrorInvalidNumber => 'अवैध संख्या';

  @override
  String calcErrorUnknownToken(String token) {
    return 'अज्ञात टोकन: $token';
  }

  @override
  String calcErrorUnsupportedSymbol(String symbol) {
    return 'असमर्थित चिन्ह: $symbol';
  }

  @override
  String get calcErrorDivisionByZero => 'शून्याने भागाकार करता येत नाही';

  @override
  String get calcErrorIncompleteExpression => 'अपूर्ण अभिव्यक्ती';

  @override
  String get calcErrorMissingBracket => 'बंद कंस नाही';

  @override
  String calcErrorUnexpectedToken(String token) {
    return 'अनपेक्षित टोकन: $token';
  }

  @override
  String get calcErrorUndefined => 'अपरिभाषित';

  @override
  String get calcErrorInvalidDomain => 'अवैध डोमेन';

  @override
  String calcErrorUnknownFunction(String name) {
    return 'अज्ञात फंक्शन: $name';
  }

  @override
  String get calcErrorFactorialWholeNumber =>
      'फॅक्टोरियलसाठी पूर्ण संख्या आवश्यक';

  @override
  String get calcErrorOverflow => 'मर्यादेपेक्षा जास्त';

  @override
  String calcCopiedToClipboard(String amount) {
    return '$amount क्लिपबोर्डवर कॉपी केले.';
  }

  @override
  String get calcScientificMode => 'वैज्ञानिक';

  @override
  String get calcBasicMode => 'मूलभूत';

  @override
  String calcAmountCurrency(String currency) {
    return 'रक्कम ($currency)';
  }

  @override
  String get calcRatesUnavailable =>
      'दर उपलब्ध नाहीत (इंटरनेट किंवा कॅश केलेला आधार तपासा).';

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
    return 'शेवटचे अपडेट: $date · $source';
  }

  @override
  String get calcOfflineCache => 'ऑफलाइन कॅश';

  @override
  String get calcLiveViaFrankfurter => 'Frankfurter द्वारे थेट';

  @override
  String calcConvertedTitle(String amount, String currency) {
    return '$amount $currency मध्ये रूपांतरित';
  }

  @override
  String get calcDailyPayment => 'दैनिक भरणा';

  @override
  String get calcWeeklyPayment => 'साप्ताहिक भरणा';

  @override
  String get calcMonthlyEmi => 'मासिक EMI';

  @override
  String get calcYearlyPayment => 'वार्षिक भरणा';

  @override
  String get calcEmiLoanCalculator => 'EMI / कर्ज कॅल्क्युलेटर';

  @override
  String calcLoanPrincipal(String currency) {
    return 'कर्जाची मूळ रक्कम ($currency)';
  }

  @override
  String get calcAnnualInterestRate => 'वार्षिक व्याजदर (%)';

  @override
  String calcTenure(String unit) {
    return 'कालावधी ($unit)';
  }

  @override
  String get calcTotalInterest => 'एकूण व्याज';

  @override
  String get calcTotalPayment => 'एकूण भरणा';

  @override
  String calcUseInTransaction(String label) {
    return 'व्यवहारात $label वापरा';
  }

  @override
  String calcLoanTitle(String label) {
    return 'कर्ज $label';
  }

  @override
  String get calcSipCompoundCalculator => 'SIP / चक्रवाढ कॅल्क्युलेटर';

  @override
  String calcMonthlyInvestment(String currency) {
    return 'मासिक गुंतवणूक ($currency)';
  }

  @override
  String get calcExpectedAnnualReturn => 'अपेक्षित वार्षिक परतावा (%)';

  @override
  String calcTimePeriod(String unit) {
    return 'कालावधी ($unit)';
  }

  @override
  String get calcTotalInvested => 'एकूण गुंतवले';

  @override
  String get calcEstimatedReturns => 'अंदाजित परतावा';

  @override
  String get calcEstimatedValue => 'अंदाजित मूल्य';

  @override
  String get calcUseMonthlySipInTransaction => 'व्यवहारात मासिक SIP वापरा';

  @override
  String get calcMonthlySipTitle => 'मासिक SIP';

  @override
  String get calcGstStackedDiscount => 'GST आणि क्रमिक सवलत';

  @override
  String get calcGstRateExamples => 'उदा., 0.25, 2.5, 3, 7.5';

  @override
  String calcDiscountNumber(int count) {
    return 'सवलत $count (%)';
  }

  @override
  String get calcTaxableValue => 'करपात्र मूल्य';

  @override
  String calcGstAtRate(String rate) {
    return 'GST ($rate%)';
  }

  @override
  String get calcFinalTotal => 'अंतिम एकूण';

  @override
  String get calcUseTotalInTransaction => 'व्यवहारात एकूण रक्कम वापरा';

  @override
  String get calcPurchaseIncludingGst => 'खरेदी (GST सहित)';

  @override
  String get calcSplitBillTip => 'बिल आणि टिप वाटा';

  @override
  String get calcPeopleLabel => 'लोक: ';

  @override
  String get calcNoTip => 'टिप नाही';

  @override
  String calcTipPercent(int percent) {
    return '+$percent% टिप';
  }

  @override
  String calcTotalBill(String currency) {
    return 'एकूण बिल ($currency)';
  }

  @override
  String get calcTipAmount => 'टिपची रक्कम';

  @override
  String get calcGrandTotal => 'एकूण बेरीज';

  @override
  String get calcPerPerson => 'प्रति व्यक्ती';

  @override
  String get calcAddMyShare => 'माझा हिस्सा जोडा';

  @override
  String get calcSplitBillShareTitle => 'बिलातील माझा हिस्सा';

  @override
  String get calcValueLabel => 'मूल्य';

  @override
  String get calcHistoryEmptyState =>
      'तुमची जतन केलेली गणिते येथे दिसतील. नोंद जतन करण्यासाठी कॅल्क्युलेटर टॅबमध्ये = दाबा; हवे असल्यास लेबल जोडा.';

  @override
  String calcHistoryTapeCount(int count) {
    return 'गणित इतिहास ($count)';
  }

  @override
  String get calcUnitCategoryLength => 'लांबी';

  @override
  String get calcUnitCategoryWeight => 'वजन';

  @override
  String get calcUnitCategoryArea => 'क्षेत्रफळ';

  @override
  String get calcUnitCategoryData => 'डेटा';

  @override
  String get calcUnitCategoryTime => 'वेळ';

  @override
  String get calcUnitCategoryTemperature => 'तापमान';

  @override
  String get durationDays => 'दिवस';

  @override
  String get durationWeeks => 'आठवडे';

  @override
  String get durationMonths => 'महिने';

  @override
  String get durationYears => 'वर्षे';

  @override
  String get calcUnitMillimeter => 'मिलीमीटर';

  @override
  String get calcUnitCentimeter => 'सेंटीमीटर';

  @override
  String get calcUnitMeter => 'मीटर';

  @override
  String get calcUnitKilometer => 'किलोमीटर';

  @override
  String get calcUnitInch => 'इंच';

  @override
  String get calcUnitFoot => 'फूट';

  @override
  String get calcUnitYard => 'यार्ड';

  @override
  String get calcUnitMile => 'मैल';

  @override
  String get calcUnitMilligram => 'मिलीग्रॅम';

  @override
  String get calcUnitGram => 'ग्रॅम';

  @override
  String get calcUnitKilogram => 'किलोग्रॅम';

  @override
  String get calcUnitMetricTon => 'मेट्रिक टन';

  @override
  String get calcUnitOunce => 'औंस';

  @override
  String get calcUnitPound => 'पाउंड';

  @override
  String get calcUnitSquareMeter => 'चौरस मीटर';

  @override
  String get calcUnitSquareFoot => 'चौरस फूट';

  @override
  String get calcUnitSquareKm => 'चौरस किमी';

  @override
  String get calcUnitAcre => 'एकर';

  @override
  String get calcUnitHectare => 'हेक्टर';

  @override
  String get calcUnitByte => 'बाइट';

  @override
  String get calcUnitKilobyte => 'किलोबाइट';

  @override
  String get calcUnitMegabyte => 'मेगाबाइट';

  @override
  String get calcUnitGigabyte => 'गीगाबाइट';

  @override
  String get calcUnitTerabyte => 'टेराबाइट';

  @override
  String get calcUnitSecond => 'सेकंद';

  @override
  String get calcUnitMinute => 'मिनिट';

  @override
  String get calcUnitHour => 'तास';

  @override
  String get calcUnitCelsius => 'सेल्सिअस';

  @override
  String get calcUnitFahrenheit => 'फॅरेनहाइट';

  @override
  String get calcUnitKelvin => 'केल्विन';

  @override
  String get accountAddTitle => 'आणखी खाते जोडा';

  @override
  String get accountAddDescription =>
      'सध्याचे सत्र किंवा डेटा न गमावता तुमच्या वैयक्तिक आर्थिक प्रोफाइलमध्ये स्विच करा.';

  @override
  String get accountAddExistingTitle => 'विद्यमान खाते जोडा';

  @override
  String get accountAddExistingDescription =>
      'दुसऱ्या प्रोफाइलमध्ये साइन इन करा आणि हे सत्र सुरू ठेवा';

  @override
  String get accountCreateNewTitle => 'नवीन खाते तयार करा';

  @override
  String get accountCreateNewDescription =>
      'खाजगी डेटा आणि ईमेल पडताळणीसह नवीन प्रोफाइल तयार करा';

  @override
  String accountLogoutQuestion(String username) {
    return '@$username मधून लॉग आउट करायचे?';
  }

  @override
  String get accountLogoutDescription =>
      'तुमच्या आर्थिक नोंदी, गुंतवणूक, शिल्लक आणि सानुकूल थीम तुमच्या वैयक्तिक खाते फोल्डरमध्ये सुरक्षित राहतील. पुन्हा साइन इन करून जिथे थांबले होते तिथून सुरू करा.';

  @override
  String accountSwitchTo(String username) {
    return '@$username वर स्विच करा';
  }

  @override
  String accountUnlockTitle(String username) {
    return '@$username अनलॉक करा';
  }

  @override
  String get accountUnlockDescription =>
      'सुरक्षितपणे स्विच करण्यासाठी या खात्याचा पासवर्ड टाका.';

  @override
  String get accountPasswordLabel => 'पासवर्ड';

  @override
  String get accountShowPassword => 'पासवर्ड दाखवा';

  @override
  String get accountHidePassword => 'पासवर्ड लपवा';

  @override
  String accountSwitchFailed(String error) {
    return 'खाती स्विच करता आली नाहीत: $error';
  }

  @override
  String get accountUnlocking => 'अनलॉक होत आहे...';

  @override
  String get accountUnlockButton => 'खाते अनलॉक करा';

  @override
  String accountDeleteQuestion(String username) {
    return '@$username हटवायचे?';
  }

  @override
  String get accountDeleteDescription =>
      'यामुळे फक्त हे वापरकर्ता प्रोफाइल, जतन केलेली प्राधान्ये आणि खाते व्हॉल्ट फोल्डर कायमचे हटेल. या डिव्हाइसवरील इतर खात्यांवर परिणाम होणार नाही. ही कृती पूर्ववत करता येणार नाही.';

  @override
  String accountDeleteConfirmationHint(String username) {
    return 'DELETE किंवा $username टाइप करा';
  }

  @override
  String get accountReenterPassword => 'तुमचा पासवर्ड पुन्हा टाका';

  @override
  String get accountDeletePermanently => 'कायमचे हटवा';

  @override
  String get noExactMatchesMyMoney =>
      'MyMoney मध्ये कोणतेही अचूक परिणाम नाहीत.';

  @override
  String get globalSearchHint => 'व्यवहार, शेअर्स, बजेट, परतावे, थीम शोधा...';

  @override
  String get clearSearchTooltip => 'शोध साफ करा';

  @override
  String get iLentLabel => 'मी उसने दिले';

  @override
  String get iBorrowedLabel => 'मी उसने घेतले';

  @override
  String get noInterestLabel => 'व्याजाशिवाय';

  @override
  String get simpleInterestLabel => 'सरळ व्याज';

  @override
  String get compoundInterestAnnual => 'चक्रवाढ व्याज (वार्षिक)';

  @override
  String get remindBeforeDueDate => 'देय तारखेपूर्वी आठवण करा:';

  @override
  String get recordLabel => 'नोंदवा';

  @override
  String get newIouLabel => 'नवीन उसने नोंद';

  @override
  String get noLentBorrowedYet => 'अद्याप कोणत्याही उसने नोंदी नाहीत';

  @override
  String get repayLabel => 'परतफेड करा';

  @override
  String get loanAmortizationTitle => 'स्थानिक कर्ज परतफेड कॅल्क्युलेटर';

  @override
  String get paymentCol => 'पेमेंट';

  @override
  String get principalCol => 'मुद्दल';

  @override
  String get interestCol => 'व्याज';

  @override
  String get balanceCol => 'शिल्लक';

  @override
  String get personCounterpartyLabel => 'व्यक्ती / प्रतिपक्ष';

  @override
  String get personNameHint => 'उदा. राहुल शर्मा';

  @override
  String get principalAmountInr => 'मुद्दल रक्कम (₹)';

  @override
  String get interestTypeOptional => 'व्याज प्रकार (पर्यायी)';

  @override
  String get clearDueDateTooltip => 'देय तारीख काढा';

  @override
  String get customReminderDaysLabel => 'देय तारखेपूर्वी किती दिवस आधी आठवण';

  @override
  String get notesOptionalLabel => 'टीपा (पर्यायी)';

  @override
  String get repaymentAmountInr => 'परतफेड रक्कम (₹)';

  @override
  String get deleteEntryTooltip => 'नोंद हटवा';

  @override
  String get loanPrincipalInr => 'कर्ज मुद्दल (₹)';

  @override
  String get annualRatePercent => 'वार्षिक दर (%)';

  @override
  String get widgetStyleSavedSynced => 'विजेट शैली जतन आणि सिंक झाली.';

  @override
  String get galleryImageSelected =>
      'गॅलरी प्रतिमा निवडली. या सत्रासाठी पूर्वावलोकन अपडेट झाले.';

  @override
  String get couldNotOpenGallery => 'फोटो गॅलरी उघडता आली नाही.';

  @override
  String get keepOneMarketSymbol => 'किमान 1 बाजार चिन्ह निवडलेले ठेवा.';

  @override
  String get maxFourMarketSymbols => 'विजेट कमाल 4 बाजार चिन्हे दाखवतात.';

  @override
  String get widgetsRefreshedLatest => 'विजेट नवीनतम डेटासह रिफ्रेश झाले.';

  @override
  String get addToIosHomeScreen => 'iOS होम स्क्रीनवर जोडा';

  @override
  String get iosPinRestrictionNotice =>
      'Apple अॅप्सना विजेट आपोआप पिन करण्यास प्रतिबंध करते. या 3 सोप्या पायऱ्या फॉलो करा:';

  @override
  String get quickBalanceWidgetName => 'त्वरित शिल्लक (रोख + कार्ड + UPI)';

  @override
  String get monthlySummaryWidgetName => 'मासिक सारांश';

  @override
  String get liveMarketRatesWidgetName => 'लाइव्ह बाजार दर';

  @override
  String get customizeAppearanceDesc =>
      'रंग, पार्श्वभूमी शैली आणि होम-स्क्रीन विजेटवर काय दिसेल ते निवडा.';

  @override
  String get colorThemeLabel => 'रंग थीम';

  @override
  String get visualBackgroundLabel => 'व्हिज्युअल पार्श्वभूमी';

  @override
  String get galleryPhotoLabel => 'गॅलरी फोटो';

  @override
  String get hideBalanceByDefault => 'डीफॉल्टनुसार शिल्लक लपवा';

  @override
  String get hideBalanceByDefaultHint =>
      'दाखवण्यासाठी किंवा लपवण्यासाठी विजेटवरील डोळा चिन्ह टॅप करा';

  @override
  String get showMonthlySummaryLabel => 'मासिक सारांश दाखवा';

  @override
  String get showQuickActionButtons => 'क्विक अॅक्शन बटणे दाखवा';

  @override
  String get liveWidgetPreviewTitle => 'MyMoney लाइव्ह विजेट पूर्वावलोकन';

  @override
  String get totalBalanceBreakdownLabel => 'एकूण शिल्लक (रोख + कार्ड + UPI)';

  @override
  String get includedAcrossPlatforms => 'सर्व प्लॅटफॉर्मवर समाविष्ट';

  @override
  String get widgetTypeLabel => 'विजेट प्रकार';

  @override
  String chartCacheReadError(String error) {
    return 'जतन केलेला चार्ट डेटा वाचता आला नाही: $error';
  }

  @override
  String marketTickerAlreadyTracked(String ticker) {
    return '$ticker आधीच तुमच्या यादीत आहे.';
  }

  @override
  String marketAddInstrumentError(String instrument, String error) {
    return '$instrument जोडता आले नाही: $error';
  }

  @override
  String get marketProviderServerError =>
      'डेटा प्रदात्याने HTTP 500 दिला. जतन केलेला डेटा दाखवत आहोत; नंतर रिफ्रेश करा.';

  @override
  String get marketProviderUnavailable =>
      'डेटा प्रदाता तात्पुरता उपलब्ध नाही. जतन केलेला डेटा दाखवत आहोत; पुन्हा प्रयत्न करा.';

  @override
  String marketProviderRefreshError(String error) {
    return 'प्रदाता रिफ्रेश करता आला नाही. उपलब्ध जतन केलेला डेटा दाखवत आहोत. $error';
  }

  @override
  String get marketAllInRange => 'संपूर्ण कालावधी';

  @override
  String marketLastBars(int count) {
    return 'शेवटचे $count';
  }

  @override
  String refundPreviewDaysBlocked(int count) {
    return 'संधी खर्चाचे थेट पूर्वावलोकन ($count दिवस अडकले)';
  }

  @override
  String refundPreviewInterestAndExpected(String interest, String expected) {
    return 'अंदाजे बँक व्याज: $interest • अपेक्षित एकूण: $expected';
  }

  @override
  String refundDeleteError(String error) {
    return 'परतावा नोंद हटवता आली नाही: $error';
  }

  @override
  String refundRestoreError(String error) {
    return 'परतावा नोंद पुनर्संचयित करता आली नाही: $error';
  }

  @override
  String refundFilterAllCount(int count) {
    return 'सर्व ($count)';
  }

  @override
  String refundFilterDuplicatesCount(int count) {
    return 'डुप्लिकेट ($count)';
  }

  @override
  String refundFilterPendingCount(int count) {
    return 'प्रलंबित ($count)';
  }

  @override
  String refundFilterReceivedCount(int count) {
    return 'मिळालेले ($count)';
  }

  @override
  String refundFilterOverdueCount(int count) {
    return 'मुदत संपलेले ($count)';
  }

  @override
  String refundUndoDeleted(String source) {
    return '\"$source\" हटवले';
  }

  @override
  String statementHistogramBins(int count) {
    return '$count गट';
  }

  @override
  String statementTopMerchants(int count) {
    return 'शीर्ष $count';
  }

  @override
  String statementPdfOpened(String name) {
    return 'सिस्टम PDF व्ह्यूअरमध्ये $name उघडले';
  }

  @override
  String statementPdfSaved(String location) {
    return 'PDF अहवाल जतन केला: $location';
  }

  @override
  String statementPdfExportError(String error) {
    return 'PDF निर्यात करता आला नाही: $error';
  }

  @override
  String transactionSaveError(String error) {
    return 'व्यवहार जतन करता आला नाही: $error';
  }

  @override
  String transferSaveError(String error) {
    return 'हस्तांतरण जतन करता आले नाही: $error';
  }

  @override
  String emergencyPaymentSaveError(String error) {
    return 'आपत्कालीन पेमेंट जतन करता आले नाही: $error';
  }

  @override
  String transferCompleteError(String error) {
    return 'हस्तांतरण पूर्ण करता आले नाही: $error';
  }

  @override
  String emergencyConfirmDetails(String action, String amount, String reason) {
    return 'आपत्कालीन पेमेंट म्हणून ₹$amount $action?\n\nकारण: $reason';
  }

  @override
  String get investmentNoActiveAccount =>
      'कोणतेही सक्रिय पैसे खाते आढळले नाही.';

  @override
  String get investmentCouldNotLoad => 'गुंतवणूक डेटा लोड करता आला नाही.';

  @override
  String get clearInvestmentSearchTooltip => 'गुंतवणूक शोध साफ करा';

  @override
  String get portfolioCostValueTitle => 'पोर्टफोलिओ खर्च विरुद्ध मूल्य';

  @override
  String get portfolioCostValueSubtitle =>
      'प्रत्येक मालमत्तेचा गुंतवलेला खर्च आणि नवीनतम मूल्य तुलना करा • झूम करता येते';

  @override
  String get moveToTrashTooltip => 'ट्रॅशमध्ये हलवा';

  @override
  String get assetTypeLabel => 'मालमत्तेचा प्रकार';

  @override
  String get goldPurityLabel => 'सोन्याची शुद्धता';

  @override
  String get selectHoldingLabel => 'होल्डिंग निवडा';

  @override
  String get schemeOrFundNameLabel => 'योजना / म्युच्युअल फंडाचे नाव';

  @override
  String get assetNameLabel => 'मालमत्तेचे नाव';

  @override
  String get stockSymbolLabel => 'शेअर चिन्ह (Groww थेट व ऐतिहासिक)';

  @override
  String get mfSchemeCodeLabel => 'AMFI योजना कोड (पर्यायी)';

  @override
  String get etfTickerSymbolLabel => 'ETF / टिकर चिन्ह (पर्यायी)';

  @override
  String get optionalSymbolLabel => 'चिन्ह (पर्यायी)';

  @override
  String get quantityUnitLabel => 'प्रमाणाचे एकक';

  @override
  String get gramUnit => 'ग्रॅम';

  @override
  String get kilogramUnit => 'किलोग्रॅम';

  @override
  String get shareUnit => 'शेअर';

  @override
  String get genericUnit => 'एकक';

  @override
  String get amountInvestedLabel => 'गुंतवलेली रक्कम (₹)';

  @override
  String get quantityLabel => 'प्रमाण';

  @override
  String get validRateError => 'वैध दर टाका';

  @override
  String get moneyAccountLabel => 'पैसे खाते';

  @override
  String get transactionDateLabel => 'व्यवहाराची तारीख';

  @override
  String get confirmSaleLabel => 'विक्रीची पुष्टी करा';

  @override
  String get confirmPurchaseLabel => 'खरेदीची पुष्टी करा';

  @override
  String get investmentRefreshMarketPrices => 'जतन केलेले बाजार दर रिफ्रेश करा';

  @override
  String get investmentRefreshSuccess => 'बाजार दर यशस्वीरित्या रिफ्रेश झाले.';

  @override
  String get investmentRefreshFallback =>
      'आत्ता रिफ्रेश करता आले नाही. मागील जतन केलेले बाजार दर दाखवत आहोत.';

  @override
  String get autopayScreenTitle => 'ऑटो-डेबिट अलर्ट्स';

  @override
  String get autopayScreenSubtitle =>
      'ऑटोपे तारखा ट्रॅक करा आणि प्रत्येक डेबिटपूर्वी शिल्लक राखण्याच्या आठवणी मिळवा.';

  @override
  String get autopayAddButton => 'ऑटोपे जोडा';

  @override
  String get autopayEmptyTitle => 'कोणतेही ऑटो-डेबिट आदेश नाहीत';

  @override
  String get autopayEmptyHint =>
      'सबस्क्रिप्शन, SIP, EMI किंवा कार्ड ऑटोपे जोडा आणि 1 दिवस, 2 दिवस किंवा कस्टम दिवस आधीचे अलर्ट निवडा.';

  @override
  String get autopayRetry => 'पुन्हा प्रयत्न करा';

  @override
  String get feedbackNoExactMatches => 'MyMoney मध्ये अचूक जुळणी नाही.';

  @override
  String refundLoadError(String error) {
    return 'परतावा नोंदी लोड करता आल्या नाहीत: $error';
  }

  @override
  String marketStocksSubtitle(String symbol) {
    return 'Groww लाईव्ह स्टॉक्स (NSE/BSE) • $symbol';
  }

  @override
  String marketEtfsSubtitle(String symbol) {
    return 'Groww लाईव्ह ETF • $symbol • ₹/एकक';
  }

  @override
  String marketCopperSubtitle(String source) {
    return '$source + Frankfurter USD/INR • ₹/kg';
  }

  @override
  String get marketDefaultSubtitle =>
      'TrackLivePrice + Dharun IBJA दैनंदिन बेंचमार्क • ₹/ग्रॅम';

  @override
  String get searchHomeTitle => 'होम आढावा';

  @override
  String get searchHomeSubtitle =>
      'एकूण शिल्लक, मासिक उत्पन्न/खर्च आणि झटपट कृती';

  @override
  String get searchTransactionsTitle => 'व्यवहार आणि फिल्टर्स';

  @override
  String get searchTransactionsSubtitle =>
      'सर्व नोंदी शोधा; रक्कम, कार्ड, श्रेणी किंवा तारखेनुसार फिल्टर करा';

  @override
  String get searchAnalysisTitle => 'विश्लेषण आणि अंतर्दृष्टी';

  @override
  String get searchAnalysisSubtitle =>
      'बार, रेषा, पाय, हिस्टोग्राम चार्ट आणि कार्ड/खाते तपशील';

  @override
  String get searchBudgetsTitle => 'बजेट';

  @override
  String get searchBudgetsSubtitle => 'खर्च मर्यादा आणि मासिक बजेट ट्रॅकिंग';

  @override
  String get searchEmergencyTitle => 'आपत्कालीन पेमेंट्स';

  @override
  String get searchEmergencySubtitle => 'नियमित बजेटमधून वगळलेले तातडीचे खर्च';

  @override
  String get searchRefundsTitle => 'परतावा ट्रॅकर';

  @override
  String get searchRefundsSubtitle =>
      'अडकलेले परतावे, ठेवलेले दिवस, बँक व्याज आणि कमतरतेची गणना';

  @override
  String get searchAutopayTitle => 'ऑटो-डेबिट अलर्ट (ऑटोपे)';

  @override
  String get searchAutopaySubtitle => 'आवर्ती आदेश आणि किमान शिल्लक स्मरणपत्रे';

  @override
  String get searchPortfolioTitle => 'गुंतवणूक पोर्टफोलिओ';

  @override
  String get searchPortfolioSubtitle =>
      'होल्डिंग्स, सोने, चांदी, शेअर्स, म्युच्युअल फंड आणि खरेदी/विक्री';

  @override
  String get searchMarketsTitle => 'मार्केट वॉच आणि लाईव्ह चार्ट्स';

  @override
  String get searchMarketsSubtitle =>
      'लाईव्ह सोने, चांदी, तांबे, स्क्रॅप, ETF आणि Groww स्टॉक कँडल्स';

  @override
  String get searchBullionTitle => 'सोने आणि चांदीचे लाईव्ह दर';

  @override
  String get searchBullionSubtitle =>
      'मार्केट वॉच • भारतीय बुलियन आणि ऐतिहासिक आलेख';

  @override
  String get searchCopperTitle => 'भौतिक तांबे आणि स्क्रॅप';

  @override
  String get searchCopperSubtitle =>
      'मार्केट वॉच • LME/INR तांबे आणि स्क्रॅपचे दर';

  @override
  String get searchEtfsTitle => 'ETF आणि कस्टम स्टॉक्स (Groww)';

  @override
  String get searchEtfsSubtitle =>
      'मार्केट वॉच • NIFTYBEES, GOLDBEES, TCS, RELIANCE आणि लाईव्ह शोध';

  @override
  String get searchAccountsTitle => 'कार्ड आणि खाते व्यवस्थापक';

  @override
  String get searchAccountsSubtitle =>
      'नाव दिलेली रोख, कार्ड आणि बँक/UPI खाती जोडा किंवा नाव बदला';

  @override
  String get searchStatementTitle => 'बँक स्टेटमेंट आयात आणि PDF विश्लेषण';

  @override
  String get searchStatementSubtitle =>
      'CSV, Excel (.xlsx) आणि PDF स्टेटमेंट स्मार्ट-सॉर्ट करा';

  @override
  String get searchSmsTitle => 'SMS आणि सूचना ऑटो-डिटेक्ट';

  @override
  String get searchSmsSubtitle =>
      'Android SMS/UPI अॅप लिसनर्स आणि ऑटो-फीड अलर्ट कॉन्फिगर करा';

  @override
  String get searchCardOffersTitle => 'कार्ड ऑफर्स आणि पॉइंट्स ऑप्टिमायझर';

  @override
  String get searchCardOffersSubtitle =>
      'सवलती, लाउंज प्रवेश, शुल्क माफी आणि रिवॉर्ड रिडेम्प्शन';

  @override
  String get searchStudentOffersTitle => 'विद्यार्थी ऑफर्स आणि सवलती';

  @override
  String get searchStudentOffersSubtitle =>
      'मोफत सॉफ्टवेअर, AI टूल्स, क्लाउड आणि विद्यार्थ्यांसाठी निवडक डील्स';

  @override
  String get searchThemesTitle => 'टॅब रंग स्टुडिओ आणि थीम्स';

  @override
  String get searchThemesSubtitle =>
      'प्रत्येक टॅबसाठी संपूर्ण रंग पॅलेट आणि HSV कलर पिकर';

  @override
  String get statementSelectChartsDescription =>
      'स्क्रीनवर दाखवण्यासाठी आणि PDF मध्ये समाविष्ट करण्यासाठी चार्ट व सारांश तक्ते निवडा.';

  @override
  String get statementClearAll => 'सर्व साफ करा';

  @override
  String get statementSelectAll => 'सर्व निवडा';

  @override
  String get statementPeriodGrouping => 'कालावधीचे गट';

  @override
  String get statementHistogramBrackets => 'हिस्टोग्राम कंस';

  @override
  String get statementTopMerchantsLimit => 'शीर्ष मर्चंट मर्यादा';

  @override
  String get statementNoPeriodBars => 'कालावधीसाठी बार डेटा उपलब्ध नाही.';

  @override
  String get statementNoCashflow => 'कॅशफ्लो ट्रॅजेक्टरी उपलब्ध नाही.';

  @override
  String get statementNoExpenseCategories =>
      'स्टेटमेंटमध्ये खर्चाच्या श्रेणी आढळल्या नाहीत.';

  @override
  String get statementNoHistogramBins => 'कोणतेही बिन उपलब्ध नाहीत.';

  @override
  String get statementExecutiveInsightsTitle => 'कार्यकारी आर्थिक अंतर्दृष्टी';

  @override
  String get statementExecutiveInsightsSubtitle =>
      'या फाइलमधून आपोआप मोजलेले महत्त्वाचे कॅशफ्लो, मर्चंट आणि खर्चाचे नमुने';

  @override
  String get statementWeekdayPatternTitle =>
      'आठवड्याच्या दिवसांतील खर्चाचा नमुना';

  @override
  String get statementWeekdayPatternSubtitle =>
      'आठवड्याचे दिवस विरुद्ध सप्ताहांत खर्च वितरण (सोम–रवि) • झूम करता येते';

  @override
  String statementBracketTooltip(String value) {
    return '₹$value गट';
  }

  @override
  String statementLargestTransactionsTitle(int count) {
    return 'शीर्ष $count सर्वात मोठे व्यवहार';
  }

  @override
  String get statementLargestTransactionsSubtitle =>
      'स्टेटमेंटमधील सर्वात मोठे एकरकमी उत्पन्न आणि खर्च';

  @override
  String get statementTopMerchantsTitle => 'शीर्ष मर्चंट आणि प्राप्तकर्ते';

  @override
  String statementTopMerchantsSubtitle(int count) {
    return 'एकूण रकमेप्रमाणे क्रमवारीतील शीर्ष मर्चंट आणि प्राप्तकर्ते ($count दाखवले)';
  }

  @override
  String get statementSectionIncomeExpenseTitle =>
      'उत्पन्न विरुद्ध खर्च बार चार्ट';

  @override
  String get statementSectionIncomeExpenseSubtitle =>
      'सानुकूल दिवस, आठवडे किंवा महिन्यांमधील क्रेडिट आणि डेबिटची तुलना करा';

  @override
  String get statementSectionCashflowTitle =>
      'संचयी निव्वळ कॅशफ्लो / बचत रेषा आलेख';

  @override
  String get statementSectionCashflowSubtitle =>
      'चालू निव्वळ कॅशफ्लो, उच्च/नीच आणि बचतीचा कल';

  @override
  String get statementSectionCategoryTitle =>
      'श्रेणीनुसार खर्च डोनट / पाय चार्ट';

  @override
  String get statementSectionCategorySubtitle =>
      'मर्चंट श्रेणीनुसार गटबद्ध खर्चाचा वाटा';

  @override
  String get statementSectionHistogramTitle =>
      'व्यवहार रक्कम वितरण हिस्टोग्राम';

  @override
  String get statementSectionHistogramSubtitle =>
      'कॉन्फिगर करण्यायोग्य रुपयांच्या पट्ट्यांमधील वारंवारता वितरण';

  @override
  String get statementSectionMerchantsTitle =>
      'शीर्ष मर्चंट / व्यवहार सारांश तक्ता';

  @override
  String get statementSectionMerchantsSubtitle =>
      'क्रमवारीतील मर्चंट, मोठे व्यवहार आणि कॅशफ्लो अंतर्दृष्टी';

  @override
  String statementInsightTopCategory(
    String category,
    String percent,
    int count,
  ) {
    return 'सर्वाधिक खर्चाची श्रेणी: $category ($count व्यवहारांमधील खर्चाचा $percent%).';
  }

  @override
  String statementInsightHighestPayee(
    String merchant,
    int count,
    String amount,
  ) {
    return 'सर्वाधिक खर्चाचा प्राप्तकर्ता: $merchant ($count वेळा, एकूण ₹$amount).';
  }

  @override
  String statementInsightPeakOutflow(String period, String amount) {
    return 'सर्वाधिक खर्चाचा कालावधी: $period (₹$amount खर्च).';
  }

  @override
  String statementInsightWeekdayWeekend(
    String weekday,
    String weekend,
    String percent,
  ) {
    return 'आठवड्यातील दिवस विरुद्ध सप्ताहांत खर्च: कामकाजाच्या दिवशी ₹$weekday, सप्ताहांत ₹$weekend ($percent%).';
  }

  @override
  String statementInsightCoverage(String ratio, int days) {
    return 'कॅशफ्लो कव्हरेज गुणोत्तर: $days दिवसांत खर्चाच्या तुलनेत $ratio पट उत्पन्न.';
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
    return 'कालावधी: $start – $end • $transactions व्यवहार ($incomeCount क्रेडिट, $expenseCount डेबिट) • $fileType';
  }

  @override
  String get statementTotalIncome => 'एकूण उत्पन्न';

  @override
  String get statementTotalExpense => 'एकूण खर्च';

  @override
  String get statementNetCashflow => 'निव्वळ कॅशफ्लो';

  @override
  String get statementSavingsRate => 'बचत दर';

  @override
  String get statementAverageDailySpend => 'सरासरी दैनिक खर्च';

  @override
  String get statementMedianAverageDebit => 'मध्यक / सरासरी डेबिट';

  @override
  String get statementIncomeExpenseChartHint =>
      'झूम करण्यासाठी पिंच, स्क्रोल व्हील किंवा + / − वापरा; अचूक तपशीलासाठी बारवर टॅप किंवा होव्हर करा';

  @override
  String statementCashflowPeakLow(String peak, String low) {
    return 'उच्चांक $peak • नीचांक $low';
  }

  @override
  String statementHistogramDistribution(int count) {
    return 'व्यवहार आकार वितरणाचे $count गट • झूम करता येते';
  }

  @override
  String get statementExportReady =>
      'तुमचा सानुकूल स्वतंत्र कार्यकारी अहवाल (KPI ग्रिड, अंतर्दृष्टी, Y-अक्ष वेक्टर आलेख आणि मर्चंट तक्ते) तयार आहे:';

  @override
  String get statementSaveDialogTitle => 'स्टेटमेंट विश्लेषण अहवाल जतन करा';

  @override
  String get statementIncomeLegend => 'उत्पन्न';

  @override
  String get statementExpenseLegend => 'खर्च';

  @override
  String get statementOutflowLegend => 'बहिर्वाह';

  @override
  String get statementMarginLabel => 'मार्जिन';

  @override
  String get statementCumulativeLabel => 'संचयी';

  @override
  String statementCategoryChartSummary(String total, int count) {
    return 'स्लाइस झूम/स्क्रोल/टॅप करा • $count श्रेणींमधील एकूण खर्च $total';
  }

  @override
  String statementCategorySelectionSummary(
    String category,
    String amount,
    String percent,
    int count,
    String average,
  ) {
    return '$category: $amount ($percent% • $count व्यवहार • सरासरी $average)';
  }

  @override
  String get statementAllLabel => 'सर्व';

  @override
  String autopayLoadError(String error) {
    return 'ऑटो-डेबिट आदेश लोड करता आले नाहीत: $error';
  }

  @override
  String get autopayFormAddTitle => 'ऑटो-डेबिट आदेश जोडा';

  @override
  String get autopayFormEditTitle => 'ऑटो-डेबिट आदेश संपादित करा';

  @override
  String get autopayFormHint =>
      'आवर्ती डेबिटपूर्वी आठवण मिळवा, जेणेकरून लिंक केलेल्या कार्ड किंवा खात्यात पुरेशी शिल्लक राहील.';

  @override
  String get autopayServiceName => 'सेवा / आदेशाचे नाव';

  @override
  String get autopayServiceNameHint =>
      'उदा. Netflix, SIP, Home WiFi, Credit Bill';

  @override
  String autopayAmountCurrency(String currency) {
    return 'रक्कम ($currency)';
  }

  @override
  String get autopayBillingCycle => 'बिलिंग चक्र';

  @override
  String get autopayWeekly => 'साप्ताहिक';

  @override
  String get autopayMonthly => 'मासिक';

  @override
  String get autopayQuarterly => 'त्रैमासिक';

  @override
  String get autopayYearly => 'वार्षिक';

  @override
  String get autopayNextDebitDate => 'पुढील ऑटो-डेबिट तारीख';

  @override
  String get autopayLinkedAccountCard => 'लिंक केलेले खाते / कार्ड';

  @override
  String get autopayPaymentMode => 'पेमेंटचा प्रकार';

  @override
  String get autopayCardMethod => 'कार्ड';

  @override
  String get autopayCashMethod => 'रोख';

  @override
  String get autopayRemindBefore => 'ऑटो-डेबिटपूर्वी आठवण द्या';

  @override
  String get autopayOneDayBefore => '1 दिवस आधी';

  @override
  String get autopayTwoDaysBefore => '2 दिवस आधी';

  @override
  String get autopayCustomDays => 'सानुकूल दिवस';

  @override
  String get autopayCustomLeadTime => 'अलर्ट किती दिवस आधी (दिवस)';

  @override
  String get autopayCustomDaysHint => 'उदा. 3, 5, 7';

  @override
  String get autopayMandateValidation =>
      'आदेशाचे नाव आणि सकारात्मक रक्कम टाका.';

  @override
  String get autopayDaysValidation => 'अलर्ट 0 ते 60 दिवस आधी असणे आवश्यक आहे.';

  @override
  String get autopaySaveAlert => 'ऑटो-डेबिट अलर्ट जतन करा';

  @override
  String get autopayUpdateMandate => 'आदेश अपडेट करा';

  @override
  String autopayDeleteError(String error) {
    return 'ऑटो-डेबिट हटवता आले नाही: $error';
  }

  @override
  String autopayUndoDeleted(String name) {
    return '\"$name\" हटवले';
  }

  @override
  String get autopayActiveMandates => 'सक्रिय आदेश';

  @override
  String get autopayScheduledTotal => 'नियोजित एकूण';

  @override
  String get autopayDueAlertWindow => 'अलर्ट कालावधीत देय';

  @override
  String get autopayMinimumBalanceReminders => 'किमान शिल्लक राखण्याच्या आठवणी';

  @override
  String get autopayDueToday => 'आज देय';

  @override
  String get autopayDueTomorrow => 'उद्या देय';

  @override
  String get autopayPaused => 'थांबवलेले';

  @override
  String autopayInDays(int days) {
    return '$days दिवसांत';
  }

  @override
  String autopayOverdueDays(int days) {
    return '$days दिवस उशीर';
  }

  @override
  String autopayAlertDaysBefore(int days) {
    return 'अलर्ट: $days दिवस आधी';
  }

  @override
  String get autopayAlertDaysBeforeSingular => 'अलर्ट: 1 दिवस आधी';

  @override
  String autopayNextDebitSummary(String cycle, String date) {
    return '$cycle • पुढील डेबिट $date';
  }

  @override
  String autopayAccountBalance(String name, String type, String balance) {
    return '$name ($type • शिल्लक $balance)';
  }

  @override
  String get autopayActive => 'सक्रिय';

  @override
  String get autopayNextCycle => 'पुढील चक्र';

  @override
  String get autopayEdit => 'संपादित करा';

  @override
  String get autopayDelete => 'हटवा';

  @override
  String get autopayToday => 'आज';

  @override
  String get autopayTomorrow => 'उद्या';

  @override
  String autopayInDaysLower(int days) {
    return '$days दिवसांत';
  }

  @override
  String autopayAlertReminder(
    String name,
    String amount,
    String when,
    String required,
    String account,
  ) {
    return '• $name ($amount) चे डेबिट $when होईल — $account मध्ये किमान $required ठेवा.';
  }

  @override
  String autopayShortBalanceWarning(String balance, String shortfall) {
    return ' सध्याची शिल्लक $balance आहे; $shortfall कमी!';
  }

  @override
  String get autopayAddTooltip => 'ऑटोपे जोडा';

  @override
  String get statementCreditType => 'क्रेडिट';

  @override
  String get statementDebitType => 'डेबिट';

  @override
  String get statementSpendLabel => 'खर्च';

  @override
  String get statementDebitsLabel => 'डेबिट्स';

  @override
  String get statementTransactionsLabel => 'व्यवहार';

  @override
  String get feedbackBugReport => 'त्रुटी अहवाल';

  @override
  String get feedbackFeatureRequest => 'नवीन सुविधेची विनंती';

  @override
  String get feedbackUiUxSuggestion => 'UI/UX सूचना';

  @override
  String get feedbackGeneralFeedback => 'सामान्य अभिप्राय';

  @override
  String get feedbackSyncCategory => 'सिंक';

  @override
  String get feedbackBalanceCategory => 'शिल्लक';

  @override
  String get feedbackTransactionsCategory => 'व्यवहार';

  @override
  String get feedbackInvestmentsCategory => 'गुंतवणूक';

  @override
  String get feedbackBillsCategory => 'बिले';

  @override
  String get feedbackAccountCategory => 'खाते';

  @override
  String get feedbackOtherCategory => 'इतर';

  @override
  String get feedbackTitle => 'अभिप्राय आणि सुविधा विनंत्या';

  @override
  String get feedbackHelpSupport => 'मदत आणि सहाय्य';

  @override
  String get feedbackTab => 'अभिप्राय';

  @override
  String get feedbackHeading => 'MyMoney अधिक चांगले करण्यात मदत करा';

  @override
  String get feedbackPrivacyHint =>
      'तुमचा अभिप्राय फक्त विकास पथकासाठी आहे आणि सुरक्षितपणे जतन केला जातो.';

  @override
  String get feedbackTypeLabel => 'अभिप्रायाचा प्रकार';

  @override
  String get feedbackOptionalRating => 'ऐच्छिक रेटिंग';

  @override
  String get feedbackOneStar => '1 स्टार';

  @override
  String feedbackStarCount(int count) {
    return '$count स्टार';
  }

  @override
  String get feedbackClear => 'पुसून टाका';

  @override
  String get feedbackTitleLabel => 'शीर्षक';

  @override
  String get feedbackShortTitleValidation => 'लहान आणि स्पष्ट शीर्षक टाका.';

  @override
  String get feedbackDetailsLabel => 'तपशील';

  @override
  String get feedbackDetailsValidation => 'कृपया किमान 10 अक्षरे लिहा.';

  @override
  String get feedbackAllowEmail => 'ईमेलद्वारे पुढील संपर्कास परवानगी द्या';

  @override
  String get feedbackEmailIncludedHint =>
      'तुमचा ईमेल या अभिप्रायासोबत खाजगीरीत्या जोडला जाईल.';

  @override
  String get feedbackEmailExcludedHint =>
      'तुमच्या प्रोफाइलचा ईमेल समाविष्ट केला जाणार नाही.';

  @override
  String get feedbackContactEmail => 'संपर्क ईमेल';

  @override
  String get feedbackEmailValidation => 'वैध ईमेल पत्ता टाका.';

  @override
  String get feedbackEmailPromptValidation =>
      'वैध संपर्क ईमेल टाका किंवा ईमेलद्वारे संपर्क बंद करा.';

  @override
  String get feedbackSubmitting => 'सबमिट करत आहे…';

  @override
  String get feedbackSubmitButton => 'अभिप्राय सबमिट करा';

  @override
  String get feedbackThankYouSnack => 'धन्यवाद—तुमचा अभिप्राय सबमिट झाला.';

  @override
  String feedbackMaxIssuePoints(int count) {
    return 'प्रत्येक तिकिटात जास्तीत जास्त $count समस्या मुद्दे जोडता येतात.';
  }

  @override
  String feedbackImageTooLarge(String size) {
    return '$size किंवा त्यापेक्षा लहान प्रतिमा निवडा.';
  }

  @override
  String get feedbackImageReadError => 'निवडलेली प्रतिमा वाचता आली नाही.';

  @override
  String get feedbackImagePickerError => 'प्रतिमा निवडकर्ता उघडता आला नाही.';

  @override
  String get feedbackNeedHelpHeading => 'MyMoney मध्ये मदत हवी आहे?';

  @override
  String feedbackSupportIntro(String email) {
    return 'तुमची समस्या थोडक्यात मुद्द्यांमध्ये लिहा. तिकीट सुरक्षितपणे जतन करून $email कडे पाठवले जाईल.';
  }

  @override
  String get feedbackIssueCategory => 'समस्येची श्रेणी';

  @override
  String get feedbackShortSubject => 'संक्षिप्त विषय';

  @override
  String get feedbackSubjectHint => 'उदा., UPI हस्तांतरणानंतर शिल्लक जुळत नाही';

  @override
  String get feedbackSubjectValidation =>
      'संक्षिप्त विषय टाका (किमान 3 अक्षरे).';

  @override
  String get feedbackIssueDetails => 'समस्येचा तपशील (मुद्द्यांमध्ये)';

  @override
  String get feedbackAddPoint => 'आणखी एक मुद्दा जोडा';

  @override
  String get feedbackFirstBulletHint =>
      'काय घडले किंवा तुम्हाला काय अपेक्षित होते ते सांगा…';

  @override
  String get feedbackNextBulletHint =>
      'आणखी तपशील किंवा समस्या पुन्हा दाखवण्याची पायरी जोडा…';

  @override
  String get feedbackIssuePointValidation =>
      'किमान एक समस्या तपशीलाचा मुद्दा जोडा.';

  @override
  String get feedbackRemovePoint => 'मुद्दा काढा';

  @override
  String get feedbackNoSecretDiagnostics =>
      'डायग्नोस्टिक्स आपोआप जोडले (गुपित माहिती नाही)';

  @override
  String get feedbackLocalProfile => 'स्थानिक प्रोफाइल';

  @override
  String feedbackAccountVersionPlatform(
    String account,
    String version,
    String platform,
  ) {
    return 'खाते: $account • आवृत्ती: $version • प्लॅटफॉर्म: $platform';
  }

  @override
  String get feedbackSendingTicket => 'तिकीट पाठवत आहे…';

  @override
  String get feedbackSendSupportQuery => 'मदत व सहाय्य विनंती पाठवा';

  @override
  String feedbackAttachScreenshot(String size) {
    return 'ऐच्छिक स्क्रीनशॉट जोडा (कमाल $size)';
  }

  @override
  String get feedbackRemoveImage => 'प्रतिमा काढा';

  @override
  String get feedbackSupportRequestLogged => 'सहाय्य विनंती नोंदवली';

  @override
  String feedbackReferenceId(String reference) {
    return 'संदर्भ: $reference';
  }

  @override
  String get feedbackOpenEmailApp => 'ईमेल अॅप उघडा';

  @override
  String get feedbackCopyQuery => 'विनंती कॉपी करा';

  @override
  String get feedbackDone => 'पूर्ण';

  @override
  String get feedbackConfirmationThankYou =>
      'MyMoney सुधारण्यात मदत केल्याबद्दल धन्यवाद.';

  @override
  String get feedbackConfirmationSent =>
      'तुमचा अभिप्राय विकास पथकाकडे सुरक्षितपणे पाठवला आहे.';

  @override
  String feedbackSupportReady(String reference) {
    return 'सहाय्य विनंती $reference तयार आहे.';
  }

  @override
  String feedbackEmailAppUnavailable(String email) {
    return 'ईमेल अॅप उघडता आले नाही. विनंती कॉपी करा किंवा $email वर ईमेल करा.';
  }

  @override
  String feedbackEmailDirect(String email) {
    return 'ईमेल अॅप उघडता आले नाही. थेट $email वर ईमेल करा.';
  }

  @override
  String get feedbackCopiedToClipboard =>
      'सहाय्य तपशील क्लिपबोर्डवर कॉपी केले.';

  @override
  String feedbackSupportEmailSent(String reference, String email) {
    return 'सहाय्य तिकीट $reference जतन करून $email वर ईमेल केले.';
  }

  @override
  String feedbackSupportSaved(String reference, String email) {
    return 'सहाय्य तिकीट $reference जतन केले. अधिक मदतीसाठी $email वर संपर्क करा.';
  }

  @override
  String feedbackSupportNeedsEmail(String reference, String email) {
    return 'तिकीट $reference तुमच्या ईमेल अॅपद्वारे $email वर पाठवण्यासाठी तयार आहे.';
  }

  @override
  String get statementImportNoRead => 'निवडलेली फाइल वाचता आली नाही.';

  @override
  String get statementNoTransactions => 'कोणतेही व्यवहार आढळले नाहीत';

  @override
  String statementNoValidRows(String fileName) {
    return '$fileName मध्ये वैध तारीख आणि रक्कम असलेल्या ओळी आढळल्या नाहीत.';
  }

  @override
  String get statementWebScannedPdfTitle =>
      'स्कॅन केलेली PDF OCR उपलब्ध होऊ शकले नाही';

  @override
  String get statementWebScannedPdfHint =>
      'ही PDF स्कॅन केलेली किंवा फक्त इमेज असलेली दिसते (निवडण्यायोग्य मजकूर आढळला नाही), आणि ब्राउझर OCR आत्ता व्यवहार वाचू शकले नाही (हे ऑफलाइन, ब्लॉक किंवा कमी कॉन्ट्रास्टमुळे असू शकते). कृपया तुमच्या बँक किंवा UPI अ‍ॅपमधून टेक्स्ट-सिलेक्टेबल PDF, .xlsx, .xls किंवा .csv स्टेटमेंट डाउनलोड करा, किंवा ही स्कॅन केलेली PDF MyMoney डेस्कटॉप/मोबाईल अ‍ॅपमध्ये आयात करा.';

  @override
  String get statementImportFileTooLarge =>
      'स्टेटमेंट फाइल 20 MB किंवा त्यापेक्षा लहान असावी.';

  @override
  String get statementImportError =>
      'स्टेटमेंट आयात करता आले नाही. फाइल समर्थित PDF, Excel किंवा CSV स्टेटमेंट आहे का ते तपासून पुन्हा प्रयत्न करा.';

  @override
  String get statementChooseMode => 'स्टेटमेंट मोड निवडा';

  @override
  String statementImportStats(int count, String income, String expense) {
    return '$count व्यवहार पार्स केले • जमा +₹$income • खर्च −₹$expense';
  }

  @override
  String get statementAutoFeedMode => 'ऑटो फीड';

  @override
  String get statementAutoFeedModeDescription =>
      'श्रेणी स्मार्ट-सॉर्ट करा, डुप्लिकेट तपासा, रोख / कार्ड / UPI निवडा आणि थेट MyMoney मध्ये आयात करा.';

  @override
  String get statementAnalyseMode => 'विश्लेषण';

  @override
  String get statementAnalyseModeDescription =>
      'स्मार्ट-सॉर्ट केलेल्या श्रेणी तपासा, चार्ट तयार करा आणि शिल्लक न बदलता PDF निर्यात करा.';

  @override
  String get statementDoNothingMode => 'काहीही करू नका';

  @override
  String get statementDoNothingModeDescription =>
      'व्यवहार आयात किंवा विश्लेषण न करता ही फाइल बंद करा.';

  @override
  String get statementReviewSmartCategories => 'स्मार्ट श्रेणी तपासा';

  @override
  String statementAutoSortedCount(int count) {
    return '$count ऑटो-सॉर्ट केले';
  }

  @override
  String statementOtherCount(int count) {
    return '$count इतर';
  }

  @override
  String get statementShowOnlyOther => 'फक्त \'इतर\' दाखवा';

  @override
  String get statementAllCategoriesAssigned =>
      'प्रत्येक व्यवहाराला विशिष्ट श्रेणी आहे!';

  @override
  String statementTransactionsReadyForAnalysis(int count) {
    return '$count व्यवहार विश्लेषणासाठी तयार';
  }

  @override
  String get statementContinueAnalyse => 'विश्लेषण सुरू ठेवा';

  @override
  String get statementReviewImport => 'स्टेटमेंट आयात तपासा';

  @override
  String get statementDefaultAccount => 'डीफॉल्ट खाते:';

  @override
  String statementParsedCount(int count) {
    return '$count पार्स केले';
  }

  @override
  String statementReviewOtherCount(int count) {
    return '\'इतर\' तपासा ($count)';
  }

  @override
  String statementNewCount(int count) {
    return '$count नवीन';
  }

  @override
  String statementFlaggedDuplicatesCount(int count) {
    return '$count डुप्लिकेट चिन्हांकित';
  }

  @override
  String statementReplaceCount(int count) {
    return '$count बदला';
  }

  @override
  String statementSkippedCount(int count) {
    return '$count वगळले';
  }

  @override
  String get statementSkipAllDuplicates => 'सर्व डुप्लिकेट वगळा';

  @override
  String get statementReplaceAllDuplicates => 'सर्व डुप्लिकेट बदला';

  @override
  String statementPossibleDuplicate(
    String match,
    String title,
    String date,
    String amount,
  ) {
    return 'संभाव्य डुप्लिकेट ($match): \"$title\" तारीख $date रोजी (₹$amount)';
  }

  @override
  String get statementExactDateMatch => 'अचूक तारीख';

  @override
  String get statementOneDayMatch => '±1 दिवस जुळणी';

  @override
  String get statementSkip => 'वगळा';

  @override
  String get statementImportAnyway => 'तरीही आयात करा';

  @override
  String get statementReplaceExisting => 'विद्यमान बदला';

  @override
  String statementSelectedToApply(int count) {
    return 'लागू करण्यासाठी $count निवडले';
  }

  @override
  String statementNetBalanceEffect(String amount) {
    return 'निव्वळ शिल्लक परिणाम: $amount';
  }

  @override
  String statementImportButton(int count) {
    return 'आयात ($count)';
  }

  @override
  String statementImportedSummary(int inserted, int replaced) {
    return '$inserted नवीन व्यवहार आयात केले आणि $replaced डुप्लिकेट बदलले.';
  }

  @override
  String statementImportRolledBack(String error) {
    return 'आयात अयशस्वी झाले आणि बदल मागे घेतले: $error';
  }

  @override
  String get statementEditTransactionTitle => 'व्यवहाराचे शीर्षक संपादित करा';

  @override
  String get statementTitleMerchant => 'शीर्षक / मर्चंट';

  @override
  String get statementCategoryFood => 'खाद्यपदार्थ';

  @override
  String get statementCategoryGroceries => 'किराणा';

  @override
  String get statementCategoryTravel => 'प्रवास';

  @override
  String get statementCategoryFuel => 'इंधन';

  @override
  String get statementCategoryShopping => 'खरेदी';

  @override
  String get statementCategoryBills => 'बिले';

  @override
  String get statementCategorySubscriptions => 'सबस्क्रिप्शन्स';

  @override
  String get statementCategoryEntertainment => 'मनोरंजन';

  @override
  String get statementCategoryHealth => 'आरोग्य';

  @override
  String get statementCategoryEducation => 'शिक्षण';

  @override
  String get statementCategoryInvestment => 'गुंतवणूक';

  @override
  String get statementCategorySalary => 'पगार';

  @override
  String get statementCategoryRefund => 'परतावा';

  @override
  String get statementCategoryWork => 'काम';

  @override
  String get statementCategoryTransfer => 'हस्तांतरण';

  @override
  String get statementCategoryPersonal => 'वैयक्तिक';

  @override
  String get statementCategoryOther => 'इतर';

  @override
  String get statementOk => 'ठीक आहे';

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
    return ' • व्हॉल्यूम $volume';
  }

  @override
  String get marketUnitGram => 'ग्रॅम';

  @override
  String get marketUnitKilogram => 'कि.ग्रॅ.';

  @override
  String get marketUnitShare => 'शेअर';

  @override
  String get marketUnit => 'एकक';

  @override
  String get marketNoCopperSource => 'तांब्याचा बेंचमार्क स्रोत उपलब्ध नाही';

  @override
  String get marketCustomize => 'सानुकूलित करा';

  @override
  String marketLastCandles(int count) {
    return 'शेवटचे $count';
  }

  @override
  String get marketIndicators => 'इंडिकेटर्स';

  @override
  String marketIndicatorsCount(int count) {
    return 'इंडिकेटर्स ($count)';
  }

  @override
  String get marketAssetGold => 'सोने (IBJA)';

  @override
  String get marketAssetSilver => 'चांदी (IBJA)';

  @override
  String get marketAssetCopper => 'भौतिक तांबे (LME)';

  @override
  String get marketAssetEtfs => 'ETF (Groww लाईव्ह)';

  @override
  String get marketAssetStocks => 'कस्टम स्टॉक्स (Groww लाईव्ह)';

  @override
  String get marketLoadingHistorical =>
      'मोफत डेटा स्रोतांमधून ऐतिहासिक दर लोड होत आहेत…';

  @override
  String marketNoSavedHistory(String asset) {
    return 'या कालावधीसाठी $asset चा जतन केलेला इतिहास उपलब्ध नाही.';
  }

  @override
  String marketFeedUnavailable(String error) {
    return 'फीड उपलब्ध नाही आणि कोणत्याही जतन केलेल्या नोंदी आढळल्या नाहीत. $error';
  }

  @override
  String get marketNotEnoughGoldPurity =>
      'सोन्याच्या शुद्धतेचा पुरेसा संरेखित डेटा उपलब्ध नाही.';

  @override
  String marketPurityIndex(int index) {
    return 'शुद्धता निर्देशांक ($index)';
  }

  @override
  String marketDatedPriceHistory(int count) {
    return 'तारखेनुसार दर इतिहास ($count नोंदी)';
  }

  @override
  String investmentSearchRates(String query) {
    return 'Market Watch मध्ये \"$query\" दर आणि आलेख शोधा';
  }

  @override
  String investmentMatchingHoldings(int matching, int total) {
    return '$total पैकी $matching जुळणारे';
  }

  @override
  String get investmentPortfolioEmpty => 'तुमचा पोर्टफोलिओ रिकामा आहे';

  @override
  String get investmentNoMatchingHoldings => 'जुळणारी होल्डिंग नाही';

  @override
  String get investmentAddFirst =>
      'खरेदी बटण वापरून तुमची पहिली गुंतवणूक जोडा.';

  @override
  String get investmentTryAnotherSearch =>
      'दुसरा शोध शब्द वापरा किंवा Market Watch तपासा.';

  @override
  String get investmentActivityTitle => 'गुंतवणूक क्रियाकलाप';

  @override
  String investmentEntriesCount(int count) {
    return '$count नोंदी';
  }

  @override
  String investmentMatchingCount(int count) {
    return '$count जुळणारे';
  }

  @override
  String get investmentNoActivity => 'अद्याप गुंतवणूक क्रियाकलाप नाही';

  @override
  String get investmentNoMatchingActivity => 'जुळणारा गुंतवणूक क्रियाकलाप नाही';

  @override
  String get investmentPurchasesAndSales =>
      'तुमच्या खरेदी आणि विक्री येथे दिसतील.';

  @override
  String get investmentClearOrAdjustSearch => 'शोध पुसा किंवा शोध शब्द बदला.';

  @override
  String get investmentValuationDisclaimer =>
      'समर्थित मालमत्तांचे सध्याचे मूल्य आणि अवास्तविक नफा/तोटा नवीनतम जतन केलेल्या विक्री दरावर आधारित आहे. मूल्ये सूचक आहेत आणि दराच्या ताजेपणावर अवलंबून आहेत; दर स्रोत जोडेपर्यंत असमर्थित मालमत्तांचे मूल्य दिसणार नाही.';

  @override
  String get investmentMarketCardTitle =>
      'तुमच्या गुंतवलेल्या मालमत्ता • बाजार दर';

  @override
  String get investmentMarketCardDescription =>
      'फक्त सक्रिय होल्डिंगमधील मालमत्तांचे दर दाखवले जातात. भारतातील सूचक दर प्रति ग्रॅम आहेत आणि शहरानुसार बदलत नाहीत.';

  @override
  String get investmentFreshQuote => 'नवीन दर';

  @override
  String get investmentDelayedQuote => 'विलंबित दर';

  @override
  String get investmentSavedStaleQuote => 'जतन केलेला दर • जुना';

  @override
  String get investmentPriceUnavailable => 'दर उपलब्ध नाही';

  @override
  String investmentBuyUnit(String unit) {
    return 'खरेदी / $unit';
  }

  @override
  String investmentSellUnit(String unit) {
    return 'विक्री / $unit';
  }

  @override
  String investmentSourceUpdated(String source, String date) {
    return 'स्रोत: $source • अपडेट: $date';
  }

  @override
  String get investmentNoSavedQuote =>
      'अद्याप बाजार दर जतन केलेला नाही. नवीनतम उपलब्ध दर पाहण्यासाठी Market Watch उघडा.';

  @override
  String get investmentPortfolioSubtitle =>
      'होल्डिंग्स, म्युच्युअल फंड / CAS आणि XIRR (एकूण शिल्लकीपासून वेगळे).';

  @override
  String get investmentMarketWatchSubtitle =>
      'सध्याचे दर आणि 24 तासांतील बदल — साधे कोट्स.';

  @override
  String get investmentAnalyticalGraphsSubtitle =>
      'ऐतिहासिक दर आलेख, ट्रेंड ग्राफ आणि तुलनात्मक दृश्ये.';

  @override
  String get investmentGoldAssetType => 'सोने';

  @override
  String get investmentSilverAssetType => 'चांदी';

  @override
  String get investmentBuyLabel => 'खरेदी';

  @override
  String get investmentSellLabel => 'विक्री';

  @override
  String get investmentCurrentLabel => 'सध्याचे';

  @override
  String get investmentInvestedLabel => 'गुंतवलेले';

  @override
  String get investmentUnvaluedLabel => 'मूल्यांकन नाही';

  @override
  String get investmentGainLossLabel => 'नफा / तोटा';

  @override
  String investmentUndoDeleted(String asset) {
    return '\"$asset\" हटवले';
  }

  @override
  String get investmentStocksAssetType => 'स्टॉक्स';

  @override
  String get investmentMutualFundsAssetType => 'म्युच्युअल फंड';

  @override
  String get investmentOtherAssetType => 'इतर';

  @override
  String get investmentBuyFormTitle => 'गुंतवणूक खरेदी करा';

  @override
  String get investmentSellFormTitle => 'गुंतवणूक विक्री करा';

  @override
  String get investmentStockNameHint => 'उदा. Reliance Industries, Tata Motors';

  @override
  String get investmentFundNameHint =>
      'उदा. Parag Parikh Flexi Cap, SBI Nifty 50';

  @override
  String get investmentOtherNameHint =>
      'उदा. NIFTYBEES ETF, Fixed Deposit, PPF';

  @override
  String get investmentMetalNameHint => 'उदा. 24K सोने, शुद्ध चांदी';

  @override
  String get investmentFundCodeHint => 'उदा. 122639 किंवा वर फंडचे नाव शोधा';

  @override
  String get investmentSymbolHint => 'उदा. RELIANCE, NIFTYBEES';

  @override
  String get investmentEnterAssetName => 'मालमत्तेचे नाव टाका';

  @override
  String get investmentFetchRate => 'दर मिळवा';

  @override
  String investmentAmfiSchemeCode(String code) {
    return 'AMFI योजना कोड: $code';
  }

  @override
  String investmentAvailableQuantity(String quantity, String unit) {
    return 'उपलब्ध: $quantity $unit';
  }

  @override
  String get investmentEnterTotalInvested => 'एकूण गुंतवलेली ₹ रक्कम थेट टाका';

  @override
  String get investmentAmountBasedEntry =>
      'रक्कम-आधारित नोंद: एकूण गुंतवलेली ₹ रक्कम टाका. दर डीफॉल्टने ₹1 आहे.';

  @override
  String get investmentValidInvestedAmount => 'वैध गुंतवणूक रक्कम टाका';

  @override
  String get investmentValidQuantity => 'वैध प्रमाण टाका';

  @override
  String get investmentSilverBenchmark =>
      'चांदीचा बेंचमार्क: 999 शुद्धता (प्रति ग्रॅम).';

  @override
  String get investmentAmountUnit => 'रक्कम (₹ गुंतवणूक)';

  @override
  String investmentSavedSideQuote(String side, String date, String source) {
    return 'जतन केलेला $side दर • $date • $source.';
  }

  @override
  String investmentLiveSideQuoteNoDate(String side, String source) {
    return 'लाईव्ह $side दर • $source.';
  }

  @override
  String investmentLiveSideQuote(
    String side,
    String date,
    String source,
    String status,
  ) {
    return 'लाईव्ह $side दर • $date • $source • $status.';
  }

  @override
  String investmentMarketClosedRate(
    String requested,
    String purity,
    String date,
    String source,
  ) {
    return '$requested रोजी बाजार बंद होता; नवीनतम प्रकाशित IBJA $purity दर ($date • $source) वापरत आहोत.';
  }

  @override
  String investmentAutoFetchedBenchmark(
    String purity,
    String date,
    String source,
  ) {
    return 'IBJA $purity दर आपोआप मिळवला • $date • $source.';
  }

  @override
  String investmentNoIbjaNearby(String date) {
    return '$date जवळ IBJA दर प्रकाशित झाला नाही. प्रत्यक्ष व्यवहाराचा दर स्वतः टाका.';
  }

  @override
  String investmentRateLookupUnavailable(String error) {
    return 'दर आपोआप मिळवता आला नाही. व्यवहाराचा दर स्वतः टाका. ($error)';
  }

  @override
  String investmentFetchingHistoricalRate(String side, String date) {
    return '$date साठी $side दर मिळवत आहे…';
  }

  @override
  String investmentFetchingGrowwRate(String symbol, String date) {
    return '$date रोजी \"$symbol\" चा Groww दर मिळवत आहे…';
  }

  @override
  String investmentNoStockCloseNearby(String date, String symbol) {
    return '$date जवळ \"$symbol\" चा बंद दर सापडला नाही. दर स्वतः टाका.';
  }

  @override
  String get investmentEnterStockOrName =>
      'तारखेनुसार दर मिळवण्यासाठी स्टॉक चिन्ह किंवा नाव (उदा. RELIANCE, TCS, Tata Motors) टाका.';

  @override
  String investmentMarketClosedStockRate(
    String requested,
    String date,
    String source,
  ) {
    return '$requested रोजी बाजार बंद होता; नवीनतम ट्रेडिंग बंद दर ($date • $source) वापरत आहोत.';
  }

  @override
  String investmentAutoFetchedStockRate(
    String symbol,
    String date,
    String source,
  ) {
    return '$symbol चा दर आपोआप मिळवला • $date • $source.';
  }

  @override
  String investmentStockFetchError(String symbol, String error) {
    return '\"$symbol\" चा स्टॉक दर मिळवता आला नाही: $error';
  }

  @override
  String investmentFetchingAmfiNav(String fund, String date) {
    return '$date रोजी \"$fund\" चा AMFI NAV मिळवत आहे…';
  }

  @override
  String investmentNoNavNearby(String date, String fund) {
    return '$date जवळ \"$fund\" चा NAV सापडला नाही. NAV टाका किंवा एकक Amt. निवडा.';
  }

  @override
  String get investmentSearchMutualFundOrCode =>
      'तारखेनुसार NAV मिळवण्यासाठी म्युच्युअल फंड योजना नाव किंवा AMFI कोड शोधा.';

  @override
  String investmentMarketClosedNav(
    String requested,
    String date,
    String source,
  ) {
    return '$requested रोजी NAV प्रकाशित झाला नाही; नवीनतम NAV ($date • $source) वापरत आहोत.';
  }

  @override
  String investmentAutoFetchedNav(String date, String source) {
    return 'AMFI NAV आपोआप मिळवला • $date • $source.';
  }

  @override
  String investmentFundNavError(String error) {
    return 'म्युच्युअल फंड NAV मिळवता आला नाही: $error';
  }

  @override
  String searchAccountBalance(String currency, String balance) {
    return 'खात्यातील शिल्लक: $currency$balance';
  }

  @override
  String searchHoldingDetails(
    String assetType,
    String quantity,
    String currency,
    String amount,
  ) {
    return 'होल्डिंग ($assetType) • प्रमाण $quantity • गुंतवणूक $currency$amount';
  }

  @override
  String marketCopperFetchError(String error) {
    return 'कॉपर LME: $error';
  }

  @override
  String marketHistogramFrequencyCount(int count) {
    return '$count बार';
  }

  @override
  String marketRemovedStockWatchlist(String symbol) {
    return 'वॉचलिस्टमधून $symbol काढले';
  }

  @override
  String get transactionSaveTransaction => 'व्यवहार जतन करा';

  @override
  String get transactionSaving => 'जतन करत आहे…';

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
  String get transactionBankType => 'बँक';

  @override
  String get statementNoTransactionsSelected =>
      'आयात करण्यासाठी कोणताही व्यवहार निवडलेला नाही.';

  @override
  String get transactionChooseDifferentAccounts =>
      'हस्तांतरणासाठी दोन वेगवेगळी खाती किंवा कार्ड निवडा.';

  @override
  String get transactionAddTitle => 'व्यवहार जोडा';

  @override
  String get transactionScanBill => 'बिल स्कॅन करा';

  @override
  String get transactionExpenseMode => 'खर्च';

  @override
  String get transactionIncomeMode => 'उत्पन्न';

  @override
  String get transactionTransferMode => 'हस्तांतरण';

  @override
  String get transactionEmergencyMode => 'आपत्कालीन';

  @override
  String get transactionTransferDisclaimer =>
      'रोख, कार्ड आणि बँक/UPI खात्यांमध्ये पैसे हलवा; एकूण शिल्लक, उत्पन्न किंवा खर्चावर परिणाम होणार नाही.';

  @override
  String get transactionTwoAccountsRequired =>
      'हस्तांतरण नोंदवण्यासाठी किमान दोन खाती किंवा कार्ड तयार करा.';

  @override
  String get emergencyConfirmPayment => 'आपत्कालीन पेमेंटची पुष्टी करा';

  @override
  String get emergencyConfirmUpdate => 'आपत्कालीन बदलाची पुष्टी करा';

  @override
  String get emergencyUpdateAction => 'अपडेट करा';

  @override
  String get emergencyConfirmAndSave => 'पुष्टी करा आणि जतन करा';

  @override
  String get emergencyConfirmAndUpdate => 'पुष्टी करा आणि अपडेट करा';

  @override
  String get emergencySaveAction => 'आपत्कालीन पेमेंट जतन करा';

  @override
  String get emergencySavingStatus => 'जतन करत आहे…';

  @override
  String get emergencyUpdatingStatus => 'अपडेट करत आहे…';

  @override
  String get emergencyAddTitle => 'आपत्कालीन पेमेंट जोडा';

  @override
  String get emergencyEditTitle => 'आपत्कालीन पेमेंट संपादित करा';

  @override
  String get emergencyDescription =>
      'निवडलेल्या खात्यातून रक्कम वजा होईल, कारण आवश्यक आहे आणि सामान्य बजेट खर्चात धरली जाणार नाही.';

  @override
  String get emergencyValidation => 'वर्णन, वैध रक्कम आणि आपत्कालीन कारण टाका.';

  @override
  String get transferBetweenAccountsTitle => 'खात्यांमध्ये हस्तांतरण';

  @override
  String get transferDescription =>
      'रोख, कार्ड आणि बँक/UPI खात्यांमध्ये पैसे हलवा; एकूण शिल्लक बदलणार नाही किंवा खर्च वाढणार नाही.';

  @override
  String get transferNoteHintExample => 'उदा. ATM मधून पैसे काढणे, UPI टॉप-अप';

  @override
  String get transferInProgress => 'हस्तांतरण सुरू आहे...';

  @override
  String get transferConfirm => 'हस्तांतरणाची पुष्टी करा';

  @override
  String refundUpdatedRate(String rate, String source) {
    return 'संदर्भ दर अपडेट झाला: $rate% वार्षिक ($source)';
  }

  @override
  String refundUsingRateFallback(String rate, String source) {
    return 'सार्वजनिक स्रोत उपलब्ध नाहीत; $rate% वार्षिक ($source) वापरत आहोत';
  }

  @override
  String refundExpectedAmountCurrency(String currency) {
    return 'अपेक्षित परतावा ($currency)';
  }

  @override
  String refundActualReceivedCurrency(String currency) {
    return 'प्रत्यक्ष मिळालेले ($currency)';
  }

  @override
  String refundAccountOption(String name, String type) {
    return '$name ($type)';
  }

  @override
  String refundEtaDate(String date) {
    return 'अंदाजित तारीख: $date';
  }

  @override
  String refundDefaultEtaDays(int days) {
    return 'डीफॉल्ट अंदाज: $days दिवस';
  }

  @override
  String refundOverdueCount(int count) {
    return '$count मुदत संपलेले';
  }

  @override
  String refundNoDuplicatesMonth(String month) {
    return '$month मध्ये कोणतीही डुप्लिकेट कपात नोंदलेली नाही. समान UTR असलेले PhonePe/GPay आणि बँक SMS अलर्ट आपोआप एकत्र होतात; प्रत्यक्ष दुहेरी कपात येथे दिसेल.';
  }

  @override
  String get refundDuplicateEvents => 'डुप्लिकेट घटना';

  @override
  String refundExtraChargeCount(int count) {
    return '$count अतिरिक्त शुल्क';
  }

  @override
  String get refundExtraDeducted => 'अतिरिक्त कपात';

  @override
  String get refundThisMonth => 'या महिन्यात';

  @override
  String get refundRefundReceived => 'परतावा मिळाला';

  @override
  String refundSettledCount(int count) {
    return '$count निकाली काढले';
  }

  @override
  String get refundPendingRefund => 'प्रलंबित परतावा';

  @override
  String refundPendingCountEta(int count, String eta) {
    return '$count प्रलंबित • $eta';
  }

  @override
  String refundReferenceRate(String rate) {
    return 'संदर्भ व्याज दर: $rate% वार्षिक';
  }

  @override
  String refundDefaultBenchmarkAsOf(String date) {
    return 'सूचक डीफॉल्ट दर (6.00% वार्षिक, बदलता येतो) • तारीख $date';
  }

  @override
  String refundSourceAsOf(String source, String date) {
    return '$source • तारीख $date';
  }

  @override
  String refundStatusExpectedBy(String date, int days) {
    return '$date पर्यंत अपेक्षित ($days दिवस उशीर)';
  }

  @override
  String refundExpectedEta(String date) {
    return 'अपेक्षित वेळ: $date';
  }

  @override
  String refundUtr(String reference) {
    return 'UTR: $reference';
  }

  @override
  String refundDaysBlocked(int days) {
    return '$days दिवस';
  }

  @override
  String refundInterestAtRate(String rate) {
    return 'अंदाजे व्याज ($rate%)';
  }

  @override
  String get refundRateExplanation =>
      'पैसे अडवले असताना संधीवरील व्याजाचा अंदाज घेण्यासाठीच वापरले जाते. फक्त माहितीसाठी.';

  @override
  String get refundReceivedStatus => 'मिळाले';

  @override
  String get refundPendingStatus => 'प्रलंबित';

  @override
  String get refundRecoveredDuplicate => 'डुप्लिकेट शुल्क परत मिळाले';

  @override
  String get refundNoEntriesTitle => 'अद्याप परताव्याच्या नोंदी नाहीत';

  @override
  String get refundNoEntriesDescription =>
      'अडकलेले दिवस आणि व्याज परिणाम ट्रॅक करण्यासाठी बँकेची दुहेरी कपात, रद्द ऑनलाइन ऑर्डर किंवा विलंबित सेटलमेंट नोंदवा.';

  @override
  String get refundDaysBlockedLabel => 'अडकलेले दिवस';

  @override
  String get refundBlockedDateLabel => 'अडकण्याची तारीख';

  @override
  String get refundExpectedRefundLabel => 'अपेक्षित परतावा';

  @override
  String get refundFinalExpectedLabel => 'अंतिम अपेक्षित रक्कम';

  @override
  String get refundReceivedDateLabel => 'मिळाल्याची तारीख';

  @override
  String get refundActualReceivedLabel => 'प्रत्यक्ष मिळालेले';

  @override
  String get refundDifferenceLabel => 'फरक';

  @override
  String refundRateBasis(String source) {
    return 'दराचा आधार: $source';
  }

  @override
  String refundNote(String note) {
    return 'टीप: $note';
  }

  @override
  String get marketChartsLiveCandlesTitle => 'मार्केट चार्ट आणि लाईव्ह कँडल्स';

  @override
  String get marketVisibleGraphSeries => 'दिसणारे आलेख आणि मालिका';

  @override
  String get marketLiveBadge => 'लाईव्ह';

  @override
  String get marketDailyBenchmarkHint =>
      'दैनिक बेंचमार्क फीड रोजचा सेटलमेंट दर देतो (इंट्राडे O/H/L नाही).';

  @override
  String get marketOpenGoldLiveCandles => '1D लाईव्ह कँडल्स उघडा (GOLDBEES.NS)';

  @override
  String get marketOpenSilverLiveCandles =>
      '1D लाईव्ह कँडल्स उघडा (SILVERBEES.NS)';

  @override
  String get marketOhlLabel => 'O / H';

  @override
  String get marketLcLabel => 'L / C';

  @override
  String get marketPriceLabel => 'दर';

  @override
  String get refundTotalExpected => 'एकूण अपेक्षित परतावा';

  @override
  String get refundTotalTimeBlocked => 'एकूण अडकलेले दिवस';

  @override
  String get refundTotalReceived => 'एकूण मिळालेला परतावा';

  @override
  String get refundTotalEstimatedInterest => 'एकूण अंदाजे व्याज';

  @override
  String get refundNetDifference => 'निव्वळ फरक';

  @override
  String refundPendingSettled(int pending, int received) {
    return '$pending प्रलंबित • $received निकाली';
  }

  @override
  String refundAcrossTrackerEntries(int count) {
    return '$count ट्रॅकर नोंदींमध्ये';
  }

  @override
  String get refundInformationalUnlessLogged =>
      'नोंदवल्याशिवाय फक्त माहितीसाठी';

  @override
  String get refundInstitutionOpportunityCost => 'संस्थेचा संधी खर्च';

  @override
  String get refundActualVsExpectedInterest =>
      'प्रत्यक्ष विरुद्ध अपेक्षित + व्याज';

  @override
  String get authCloseAccountForm => 'खाते फॉर्म बंद करा';

  @override
  String get authCreateAnotherAccount => 'आणखी एक खाते तयार करा';

  @override
  String get authAddExistingAccount => 'विद्यमान खाते जोडा';

  @override
  String get widgetThemeEmerald => 'एमराल्ड';

  @override
  String get widgetThemeMidnight => 'मिडनाइट';

  @override
  String get widgetThemeMinimalWhite => 'मिनिमल व्हाइट';

  @override
  String get widgetThemeAmber => 'अंबर';

  @override
  String get widgetThemeOcean => 'ओशन';

  @override
  String get widgetPresetEmeraldAurora => 'एमराल्ड ऑरोरा';

  @override
  String get widgetPresetSunsetMesh => 'सनसेट मेश';

  @override
  String get widgetPresetMinimalSlate => 'मिनिमल स्लेट';

  @override
  String get widgetPresetNightHorizon => 'नाइट होरायझन';

  @override
  String couldNotRefreshWidgets(String error) {
    return 'विजेट रिफ्रेश करता आले नाहीत: $error';
  }

  @override
  String get widgetDirectPinUnsupported =>
      'तुमचा लाँचर थेट विजेट पिन करण्यास समर्थन देत नाही. होम स्क्रीनवर दीर्घकाळ दाबा आणि विजेट्समध्ये MyMoney निवडा.';

  @override
  String get confirmWidgetPinPrompt =>
      'तुमच्या Android होम स्क्रीनवरील विजेट पिन करण्याच्या सूचनेची पुष्टी करा.';

  @override
  String get couldNotOpenWidgetPinPrompt =>
      'विजेट पिन करण्याची सूचना उघडता आली नाही. लाँचरच्या विजेट पिकरमधून MyMoney जोडा.';

  @override
  String widgetPinFailed(String error) {
    return 'विजेट पिन करता आले नाही: $error';
  }

  @override
  String get iosWidgetGuideStepOne =>
      'iOS होम स्क्रीनवरील रिकाम्या जागेवर आयकॉन्स हलवेपर्यंत दीर्घकाळ दाबा.';

  @override
  String get iosWidgetGuideStepTwo =>
      'Edit (किंवा वरच्या डावीकडील +) वर टॅप करा, नंतर Add Widget निवडा.';

  @override
  String get iosWidgetGuideStepThree =>
      'MyMoney शोधा, हवा तो विजेट आकार निवडा आणि Add Widget वर टॅप करा.';

  @override
  String get macWidgetGuideTitle => 'macOS मेनू बार आणि विजेट्स';

  @override
  String get macWidgetGuideStepOne =>
      'तत्काळ शिल्लक आणि क्विक-अॅक्शनसाठी macOS मेनू बारमधील MyMoney M आयकॉन शोधा.';

  @override
  String get macWidgetGuideStepTwo =>
      'डेस्कटॉप विजेट्स पिन करण्यासाठी डेस्कटॉपवर राइट-क्लिक करा, Edit Widgets निवडा आणि MyMoney शोधा.';

  @override
  String get windowsWidgetGuideTitle => 'Windows ट्रे क्विक अॅक्सेस';

  @override
  String get windowsWidgetGuideStepOne =>
      'Windows System Tray मध्ये (घड्याळाजवळ) MyMoney M आयकॉन शोधा.';

  @override
  String get windowsWidgetGuideStepTwo =>
      'खर्च, उत्पन्न, मार्केट किंवा कॅल्क्युलेटर उघडण्यासाठी ट्रे आयकॉनवर राइट-क्लिक करा.';

  @override
  String get pinWidgetToHomeScreen => 'होम स्क्रीनवर विजेट पिन करा';

  @override
  String get quickAccessDesktopWidgets => 'क्विक अॅक्सेस आणि डेस्कटॉप विजेट्स';

  @override
  String get androidWidgetCardDescription =>
      'MyMoney विजेट निवडा आणि ते थेट Android होम स्क्रीनवर पिन करा.';

  @override
  String get iosWidgetCardDescription =>
      'iOS होम स्क्रीनवर MyMoney विजेट ठेवण्यासाठी आणि डेटा लगेच सिंक करण्यासाठी 3 पायऱ्या अनुसरा.';

  @override
  String get desktopWidgetCardDescription =>
      'मेनू बार किंवा System Tray मधून MyMoney शिल्लक आणि क्विक-अॅक्शन सहज वापरा.';

  @override
  String get addToHomeScreen => 'होम स्क्रीनवर जोडा';

  @override
  String get showSetupGuide => 'सेटअप मार्गदर्शक दाखवा';

  @override
  String get widgetNotSyncedYet => 'अद्याप सिंक झालेले नाही';

  @override
  String get showBalanceLabel => 'शिल्लक दाखवा';

  @override
  String get hideBalanceLabel => 'शिल्लक लपवा';

  @override
  String widgetSyncedAt(String date, String time) {
    return '$date रोजी $time वाजता';
  }

  @override
  String get syncingLabel => 'सिंक होत आहे…';

  @override
  String get refreshLabel => 'रिफ्रेश';

  @override
  String get transferLabel => 'ट्रान्सफर';

  @override
  String get marketsLabel => 'मार्केट्स';

  @override
  String get analyticsLabel => 'विश्लेषण';

  @override
  String get calculatorLabel => 'कॅल्क्युलेटर';

  @override
  String get savingsLabel => 'बचत';

  @override
  String get expenseAbbreviation => '− खर्च';

  @override
  String get incomeAbbreviation => '+ उत्पन्न';

  @override
  String get calculatorAbbreviation => 'गणना';

  @override
  String get widgetPlatformAvailability =>
      '• Android: 4 होम स्क्रीन विजेट्स (क्विक बॅलन्स, मासिक सारांश, मार्केट दर, अलीकडील व्यवहार).\n• iOS आणि macOS: होम स्क्रीन व डेस्कटॉप विजेट्स नवीनतम शिल्लक आणि थीमसह आपोआप सिंक होतात.\n• Windows: शिल्लक, उत्पन्न/खर्च जोडणे, मार्केट्स आणि कॅल्क्युलेटरसाठी System Tray क्विक-अॅक्सेस मेनू.';

  @override
  String get settingsSavedCloudSyncUnavailable =>
      'या डिव्हाइसवर जतन केले; क्लाउड सेटिंग्ज सिंक सध्या उपलब्ध नाही.';

  @override
  String get notSetLabel => 'सेट केलेले नाही';

  @override
  String get phoneVerified => 'फोनची पडताळणी झाली';

  @override
  String get verifyPhone => 'फोनची पडताळणी करा';

  @override
  String get linkPhone => 'फोन लिंक करा';

  @override
  String get emailVerified => 'ईमेलची पडताळणी झाली';

  @override
  String get verifyEmail => 'ईमेलची पडताळणी करा';

  @override
  String get dateOfBirthLabel => 'जन्मतारीख';

  @override
  String accountAgeYears(int age) {
    String _temp0 = intl.Intl.pluralLogic(
      age,
      locale: localeName,
      other: '$age वर्षे',
      one: '$age वर्ष',
    );
    return '$_temp0';
  }

  @override
  String get phoneNumberOptional => 'फोन नंबर (पर्यायी)';

  @override
  String get notLinkedLabel => 'लिंक केलेले नाही';

  @override
  String get checkingSecuritySettings => 'सुरक्षा सेटिंग्ज तपासत आहे…';

  @override
  String get optionalTwoFactorAuthentication => 'पर्यायी द्वि-घटक प्रमाणीकरण';

  @override
  String get authenticatorAppEnabledDescription =>
      'सुरू · तुमचे ऑथेंटिकेटर अॅप हे खाते सुरक्षित ठेवते';

  @override
  String get appLockEnabledDescription =>
      'अॅप उघडताना आणि पुन्हा सुरू करताना बायोमेट्रिक किंवा डिव्हाइस लॉकने सुरक्षित';

  @override
  String get appLockEnableDescription =>
      'फिंगरप्रिंट, Face ID, Touch ID किंवा डिव्हाइस लॉक आवश्यक करा';

  @override
  String get appLockSupportedDescription =>
      'स्क्रीन लॉक असलेल्या Android आणि macOS डिव्हाइसवर समर्थित';

  @override
  String get cloudSyncDisabledByAdminDescription =>
      'अॅडमिनने Cloud Sync बंद केले आहे. तुमचा डेटा या डिव्हाइसवर जतन राहतो.';

  @override
  String get cloudSyncLocalStandby =>
      'या डिव्हाइसवर स्थानिकरीत्या जतन · क्लाउड सिंक सज्ज';

  @override
  String get verifyEmailForCloudSync =>
      'macOS, Android आणि Web वर सिंक करण्यासाठी वरील ईमेलची पडताळणी करा';

  @override
  String cloudChangesReadyToSync(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count बदल डिव्हाइसेसवर सिंकसाठी सज्ज',
      one: '$count बदल डिव्हाइसेसवर सिंकसाठी सज्ज',
    );
    return '$_temp0';
  }

  @override
  String get cloudSyncReadyAcrossDevices =>
      'macOS, Android आणि Web वर सिंकसाठी सज्ज';

  @override
  String get cloudSyncComplete => 'क्लाउड सिंक पूर्ण झाले';

  @override
  String get disabledByAdminLabel => 'अॅडमिनने बंद केले';

  @override
  String get syncNowLabel => 'आता सिंक करा';

  @override
  String get ageAutoCalculatedFromDob => 'जन्मतारखेवरून आपोआप मोजले';

  @override
  String get setDateOfBirth => 'जन्मतारीख सेट करा';

  @override
  String phoneNumberWithCountry(String countryCode) {
    return 'फोन नंबर (पर्यायी, $countryCode)';
  }

  @override
  String couldNotSaveProfile(String error) {
    return 'प्रोफाइल जतन करता आले नाही: $error';
  }

  @override
  String marketDateAtTime(String date, String time) {
    return '$date, $time वाजता';
  }

  @override
  String get marketYahooCopperSource => 'Yahoo Finance HG=F कॉपर फ्युचर्स';

  @override
  String get marketWestmetallCopperSource => 'Westmetall LME कॉपर कॅश';

  @override
  String get indicatorSmaDescription => '20-कालावधी साधी मूव्हिंग अॅव्हरेज';

  @override
  String get indicatorEmaFastDescription =>
      '9-कालावधी एक्स्पोनेन्शियल मूव्हिंग अॅव्हरेज (जलद कल)';

  @override
  String get indicatorEmaMediumDescription =>
      '20-कालावधी एक्स्पोनेन्शियल मूव्हिंग अॅव्हरेज (मध्यम कल)';

  @override
  String get indicatorBollingerDescription =>
      'बॉलिंजर बँड्स (20 SMA ± 2σ अस्थिरता मर्यादा)';

  @override
  String get indicatorVwapDescription => 'व्हॉल्यूम-वेटेड सरासरी किंमत';

  @override
  String get indicatorRsiDescription =>
      'रिलेटिव्ह स्ट्रेंथ इंडेक्स (14) मोमेंटम ऑसिलेटर';

  @override
  String get indicatorMacdDescription =>
      'मूव्हिंग अॅव्हरेज कन्व्हर्जन्स डायव्हर्जन्स (12, 26, 9)';

  @override
  String get marketLowLabel => 'किमान';

  @override
  String get marketHighLabel => 'कमाल';

  @override
  String get marketAverageLabel => 'सरासरी';

  @override
  String get marketChangeLabel => 'बदल';

  @override
  String get marketRecordsLabel => 'नोंदी';

  @override
  String get marketAverageChartHint =>
      'हिरवा ≥ सरासरी • लाल < सरासरी • झूमसाठी पिंच किंवा व्हील करा';

  @override
  String get marketIntradayMovementTitle =>
      'इंट्राडे / टप्प्यांतील टक्केवारी बदल';

  @override
  String get marketDailyMovementTitle => 'दैनिक टक्केवारी बदल';

  @override
  String marketMovementSummary(String average, String best, String worst) {
    return 'सरासरी $average • सर्वोत्तम $best • सर्वात कमी $worst';
  }

  @override
  String get marketMoveLabel => 'बदल';

  @override
  String marketOverallWeeklyAverage(String value) {
    return 'एकूण साप्ताहिक सरासरी ₹$value';
  }

  @override
  String marketHistogramRecordCount(int count) {
    return 'किंमत पट्ट्यांमधील एकूण $count नोंदी';
  }

  @override
  String marketBandLabel(int index) {
    return 'पट्टा $index';
  }

  @override
  String get marketFrequencyLabel => 'वारंवारता';

  @override
  String get marketStockComparisonTitle =>
      'शेअर विरुद्ध सोने/चांदी/तांबे कामगिरी (100 वर निर्देशित)';

  @override
  String get marketAssetComparisonTitle =>
      'सोने विरुद्ध चांदी विरुद्ध तांबे कामगिरी (100 वर निर्देशित)';

  @override
  String marketCopperSource(String source) {
    return 'तांब्याचा स्रोत: $source';
  }

  @override
  String marketAlignedPoint(int index) {
    return 'संरेखित बिंदू $index';
  }

  @override
  String marketGoldPurityLabel(String purity) {
    return 'सोने $purity';
  }

  @override
  String get marketCopperLmeLabel => 'कॉपर LME';

  @override
  String marketStockSymbolLabel(String symbol) {
    return 'शेअर $symbol';
  }

  @override
  String get authWelcomeHeroTitle => 'MyMoney मध्ये आपले स्वागत आहे';

  @override
  String get authWelcomeHeroDescription =>
      'प्रत्येक रुपयाचा हिशेब ठेवा, चांगले नियोजन करा आणि पैशांवर नियंत्रण ठेवा — सर्व काही एका सोप्या, स्पष्ट ठिकाणी.';

  @override
  String get authCashCardUpi => 'रोख + कार्ड + UPI';

  @override
  String get authKeyLockTwoFactor => 'की-लॉक 2FA';

  @override
  String get authPerUserVaults => 'प्रत्येक वापरकर्त्यासाठी स्वतंत्र व्हॉल्ट';

  @override
  String get authGetStarted => 'सुरू करा';

  @override
  String get authChooseHowToEnter => 'पुढे जाण्याचा मार्ग निवडा';

  @override
  String get authChooseHowToEnterDescription =>
      'जिथे थांबला होता तिथून पुढे जाण्यासाठी साइन इन करा किंवा स्वतंत्र एन्क्रिप्टेड प्रोफाइल तयार करा.';

  @override
  String authUnlockRememberedAccount(String username) {
    return 'पासवर्डने @$username अनलॉक करा';
  }

  @override
  String get authSwitchAccountAnotherUser =>
      'खाते बदला / दुसऱ्या वापरकर्त्याने साइन इन करा';

  @override
  String get authLoginExistingAccount => 'विद्यमान खात्यात लॉग इन करा';

  @override
  String get authCreateNewAccount => 'नवीन खाते तयार करा';

  @override
  String get authLocalProfilesDevice => 'या डिव्हाइसवरील स्थानिक प्रोफाइल';

  @override
  String authLastSignedIn(String name) {
    return 'शेवटचे साइन इन · $name';
  }

  @override
  String authPasswordRequiredOnLaunch(String username) {
    return '@$username · उघडताना पासवर्ड आवश्यक';
  }

  @override
  String get authMoneyMadeClear => 'पैशांचा स्पष्ट हिशेब';

  @override
  String get authWelcomeBack => 'पुन्हा\nस्वागत आहे!';

  @override
  String get authWelcomeBackDescription =>
      'पुन्हा साइन इन करून तुमचे पैसे कसे वापरले जात आहेत ते पाहा.';

  @override
  String get authYourMoneyYourWay => 'तुमचे पैसे, तुमची पद्धत';

  @override
  String get authWelcomeRegister => 'स्वागत आहे!';

  @override
  String get authWelcomeRegisterDescription =>
      'सध्याच्या खर्चापासून सुरुवात करा. प्रत्येक नोंदीतून पैशांचे स्पष्ट चित्र तयार करा.';

  @override
  String get authBackToWelcome => 'स्वागत पृष्ठावर परत जा';

  @override
  String get authWelcome => 'स्वागत';

  @override
  String get authMemberAccess => 'सदस्य प्रवेश';

  @override
  String get authSignIn => 'साइन इन';

  @override
  String get authUsernameOrEmail => 'वापरकर्तानाव किंवा ईमेल';

  @override
  String get authPassword => 'पासवर्ड';

  @override
  String get authSigningIn => 'साइन इन होत आहे…';

  @override
  String get authTryOtherWays => 'इतर मार्ग वापरून पाहा';

  @override
  String get authForgotPassword => 'पासवर्ड विसरलात?';

  @override
  String get authLoginUsingPasskey => 'पासकीने लॉग इन करा';

  @override
  String get authDontHaveAccount => 'खाते नाही?';

  @override
  String get authSignUp => 'साइन अप';

  @override
  String get authNewMembership => 'नवीन सदस्यत्व';

  @override
  String get authCreateAccount => 'खाते तयार करा';

  @override
  String get authUsername => 'वापरकर्तानाव';

  @override
  String get authAgeCalculatedFromDob => 'जन्मतारखेवरून वय आपोआप मोजले जाईल';

  @override
  String get authDateOfBirth => 'जन्मतारीख';

  @override
  String get authTapToSelectDateOfBirth => 'जन्मतारीख निवडण्यासाठी टॅप करा';

  @override
  String get authConfirmPassword => 'पासवर्डची पुष्टी करा';

  @override
  String get authGoalNotesOptional => 'आर्थिक ध्येय / नोंद (ऐच्छिक)';

  @override
  String get authTermsAgreementIntro => 'मी वाचले आहे आणि सहमत आहे: ';

  @override
  String get authTermsAndConditions => 'अटी व शर्ती';

  @override
  String get authCreatingAccount => 'खाते तयार होत आहे…';

  @override
  String get authAlreadyHaveAccount => 'आधीपासून खाते आहे?';

  @override
  String get authShowPassword => 'पासवर्ड दाखवा';

  @override
  String get authHidePassword => 'पासवर्ड लपवा';

  @override
  String get authEmailVerificationRequired =>
      'पुढे जाण्यासाठी ईमेलची पडताळणी आवश्यक आहे.';

  @override
  String get authAcceptTermsError => 'कृपया अटी व शर्ती वाचून स्वीकारा.';

  @override
  String get authPasswordsDoNotMatch => 'पासवर्ड जुळत नाहीत.';

  @override
  String get authValidDateOfBirthError => 'कृपया योग्य जन्मतारीख नोंदवा.';

  @override
  String authSignInFailure(String error) {
    return 'साइन इन अयशस्वी: $error';
  }

  @override
  String authPasskeySignInFailure(String error) {
    return 'पासकी साइन इन अयशस्वी: $error';
  }

  @override
  String authAccountCreationFailure(String error) {
    return 'खाते तयार करता आले नाही: $error';
  }

  @override
  String get householdCreateGroupDialogTitle => 'कुटुंब / गट तयार करा';

  @override
  String get householdCreate => 'तयार करा';

  @override
  String get householdGroupNameLabel => 'गटाचे नाव';

  @override
  String get householdGroupNameHint => 'उदा. घराचे बजेट, गोवा सहल';

  @override
  String get householdMembersLabel => 'सदस्य (स्वल्पविरामाने वेगळे करा)';

  @override
  String get householdMonthlyBudgetLabel => 'मासिक बजेट (₹, ऐच्छिक)';

  @override
  String householdAddExpenseTitle(String name) {
    return 'खर्च जोडा • $name';
  }

  @override
  String get householdExpenseDescriptionLabel => 'तपशील';

  @override
  String get householdExpenseDescriptionHint => 'उदा. किराणा, वीज';

  @override
  String get householdPaidByLabel => 'पैसे कोणी दिले';

  @override
  String get householdSplitEquallyLabel => 'यांच्यात समान वाटा:';

  @override
  String get householdNewGroup => 'नवीन गट';

  @override
  String get householdSyncNotice =>
      'गटातील खर्च अमर्यादित आणि विनामूल्य • साइन इन केल्यावर सुरक्षितपणे सिंक होतात.';

  @override
  String get householdEmptyTitle => 'अद्याप कोणताही गट नाही';

  @override
  String get householdEmptyMessage =>
      'बिले वाटून घेण्यासाठी आणि हिशेब सहज चुकता करण्यासाठी सामायिक कौटुंबिक बजेट किंवा सहलीचा गट तयार करा.';

  @override
  String householdGroupExpenseCount(int count) {
    return '$count खर्च';
  }

  @override
  String householdSpentOf(String spent, String budget) {
    return '$budget पैकी $spent खर्च';
  }

  @override
  String get householdSettleUpBalances => 'हिशेब चुकता करण्याची शिल्लक';

  @override
  String householdSettlementOwes(String from, String to) {
    return '$from यांना $to यांचे देणे आहे';
  }

  @override
  String get smartRuleAddDialogTitle => 'सानुकूल नियम जोडा';

  @override
  String get smartRuleMatchPatternLabel =>
      'जुळणारा पॅटर्न (उदा. SWIGGY* किंवा ^UBER)';

  @override
  String get smartRuleMatchTypeLabel => 'जुळण्याचा प्रकार';

  @override
  String get smartRuleContains => 'यात समाविष्ट आहे';

  @override
  String get smartRuleStartsWith => 'याने सुरू होते (उपसर्ग)';

  @override
  String get smartRuleRegularExpression => 'रेग्युलर एक्स्प्रेशन (Regex)';

  @override
  String get smartRuleTargetCategoryLabel => 'लक्ष्य श्रेणी';

  @override
  String get smartRuleTagsLabel => 'टॅग (स्वल्पविरामाने वेगळे करा, ऐच्छिक)';

  @override
  String get smartRuleSave => 'नियम जतन करा';

  @override
  String get smartRuleNoChanges =>
      'सर्व व्यवहार आधीच स्वच्छ आणि वर्गीकृत आहेत!';

  @override
  String smartRulePreviewUpdates(int count) {
    return '$count स्मार्ट बदलांचे पूर्वावलोकन';
  }

  @override
  String get smartRuleApplyAll => 'सर्व लागू करा';

  @override
  String smartRuleUpdatedTransactions(int count) {
    return '$count व्यवहार अद्ययावत केले.';
  }

  @override
  String get smartRuleUndo => 'पूर्ववत करा';

  @override
  String get smartRuleRevertedChanges => 'बॅचमधील बदल पूर्ववत केले.';

  @override
  String get smartRuleAddButton => 'नियम जोडा';

  @override
  String get smartRuleLivePayeeTitle =>
      'थेट पैसे घेणाऱ्याची स्वच्छता व AI तपासक';

  @override
  String get smartRuleTestRawTextLabel => 'कच्चा UPI / बँक मजकूर तपासा';

  @override
  String smartRuleCleanedPayee(String payee) {
    return 'स्वच्छ केलेला पैसे घेणारा: $payee';
  }

  @override
  String smartRuleSuggestedCategory(String category) {
    return 'सुचवलेली श्रेणी: $category';
  }

  @override
  String smartRuleTagsSummary(String tags) {
    return 'टॅग: $tags';
  }

  @override
  String smartRuleReasonSummary(String reason) {
    return 'कारण: $reason';
  }

  @override
  String get smartRuleAnalyzePastTransactions =>
      'मागील व्यवहारांचे विश्लेषण करा व पुन्हा वर्गीकृत करा';

  @override
  String smartRuleCustomRulesCount(int count) {
    return 'सानुकूल नियम ($count)';
  }

  @override
  String get smartRuleEmptyHint =>
      'अद्याप सानुकूल नियम नाहीत. उदाहरण: पॅटर्न \"SWIGGY*\" → श्रेणी \"Food\".';

  @override
  String smartRuleMatchTypeSummary(String type) {
    return 'जुळण्याचा प्रकार: $type';
  }

  @override
  String get suggestionsScreenTitle => 'सूचना';

  @override
  String get suggestionsReadTermsAndRiskDisclosure =>
      'अटी व जोखीम प्रकटीकरण वाचा';

  @override
  String get suggestionsIntro =>
      'या खात्यात जतन केलेल्या नोंदींवर आधारित कल्पना.';

  @override
  String get suggestionsSaveMore => 'अधिक बचत करा';

  @override
  String get suggestionsGrowMoney => 'संपत्ती वाढवा';

  @override
  String get suggestionsForYou => 'तुमच्यासाठी (तुमच्या डेटावर आधारित)';

  @override
  String get suggestionsEducationOnly =>
      'तुमच्या नोंदवलेल्या डेटावर आधारित शैक्षणिक माहिती — परवानाधारक आर्थिक सल्ला नाही.';

  @override
  String get suggestionsMonthSoFar => 'या महिन्याची आतापर्यंतची स्थिती';

  @override
  String suggestionsMonthSummary(String income, String spending) {
    return 'नोंदवलेले उत्पन्न $income · नोंदवलेला खर्च $spending.';
  }

  @override
  String get suggestionsAddIncomeForRate =>
      'वैयक्तिक बचत दर मोजण्यासाठी उत्पन्नाच्या नोंदी जोडा.';

  @override
  String suggestionsRecordedSavingsRate(String rate) {
    return 'नोंदवलेला बचत दर: $rate% (उत्पन्नातून नोंदवलेला खर्च वजा करून).';
  }

  @override
  String get suggestionsSavingsRateUncapped =>
      'प्रमाण 0% ते 100% दाखवले आहे; नोंदवलेल्या दरावर कमाल मर्यादा नाही.';

  @override
  String get suggestionsSavingsRateLabel => 'नोंदवलेला बचत दर';

  @override
  String get suggestionsNoCategoryTitle => 'श्रेणीविषयक माहिती येथे दिसेल';

  @override
  String get suggestionsNoCategoryBody =>
      'श्रेणीनुसार कल्पना मिळवण्यासाठी या महिन्यात आपत्कालीन नसलेले काही खर्च नोंदवा.';

  @override
  String suggestionsReviewCategoryTitle(String category) {
    return '$category तपासा';
  }

  @override
  String suggestionsCategoryCut(String spent, int percent, String cut) {
    return 'या महिन्यात $spent नोंदवले. तुम्हाला योग्य वाटल्यास, $percent% कपात सुमारे $cut होईल—हा साधा अंदाज आहे, बचतीची हमी नाही.';
  }

  @override
  String get suggestionsWhatIf => 'असे झाल्यास:';

  @override
  String get suggestionsMarkDone => 'पूर्ण म्हणून चिन्हांकित करा';

  @override
  String get suggestionsDismiss => 'काढून टाका';

  @override
  String get suggestionsReviewCategoryAction => 'श्रेणी तपासा';

  @override
  String get suggestionsSetSafeLimitTitle => 'खर्चाची सुरक्षित मर्यादा ठरवा';

  @override
  String get suggestionsBudgetBufferTitle => 'बजेटमधील शिल्लक';

  @override
  String get suggestionsCreateBudgetBody =>
      'या महिन्याच्या खर्चाची तुम्ही निवडलेल्या मर्यादेशी तुलना करण्यासाठी बजेट तयार करा.';

  @override
  String suggestionsBudgetRemainingBody(
    String name,
    String remaining,
    String amount,
  ) {
    return '$name मध्ये $amount पैकी $remaining शिल्लक आहे. ऐच्छिक खर्च करण्यापूर्वी नियोजन तपासा.';
  }

  @override
  String get suggestionsOpenBudget => 'बजेट प्लॅनर उघडा';

  @override
  String get suggestionsMindfulHabitTitle => 'जाणीवपूर्वक खर्चाची सवय लावा';

  @override
  String get suggestionsNoRegularExpenses =>
      'या महिन्यासाठी अद्याप नियमित खर्च नोंदवलेला नाही. खरेदी करताना नोंदवा आणि कमी खर्चाच्या दिवसाचे लक्ष्य ठेवा.';

  @override
  String suggestionsSpendingDays(int days) {
    return 'या महिन्यात $days दिवशी नियमित खर्च नोंदवला. कमी खर्चाचा एक दिवस ठरवा आणि खरेदी करताना नोंद करा.';
  }

  @override
  String get suggestionsSpendingDaysFootnote =>
      'यात फक्त नोंदवलेल्या खर्चाच्या दिवसांची गणना आहे; नोंद नसलेला दिवस म्हणजे खर्च झाला नाही याचा पुरावा नाही.';

  @override
  String get suggestionsReviewTransactions => 'व्यवहार तपासा';

  @override
  String get suggestionsUpcomingDebitsTitle => 'आगामी आवर्ती डेबिट';

  @override
  String get suggestionsNoUpcomingDebits =>
      'पुढील 30 दिवसांसाठी सक्रिय ऑटोपे डेबिट नोंदवलेले नाही. तुमची आवर्ती बिले अद्ययावत असल्याची खात्री करा.';

  @override
  String suggestionsUpcomingDebitCount(int count, String total) {
    return 'जतन केलेल्या सूचनांनुसार पुढील 30 दिवसांत $count सक्रिय डेबिट देय आहेत; एकूण $total.';
  }

  @override
  String get suggestionsReviewAutopay => 'ऑटोपे तपासा';

  @override
  String get suggestionsEmergencyBufferTitle => 'आपत्कालीन राखीव रकमेचा संदर्भ';

  @override
  String suggestionsEmergencyBufferBody(String reference) {
    return 'या महिन्याचा नोंदवलेला खर्च तिप्पट म्हणजे $reference. याला नियोजनाचा संदर्भ समजा—वैयक्तिक लक्ष्य नाही—आणि गरजेनुसार बदल करा.';
  }

  @override
  String suggestionsCurrentLedgerBalance(String balance) {
    return 'खातावहीतील सध्याची शिल्लक: $balance. ती आधीच बिले किंवा देणी भरण्यासाठी आवश्यक असू शकते.';
  }

  @override
  String get suggestionsAddBalances =>
      'खातावहीतील सध्याची शिल्लक पाहण्यासाठी खात्याची शिल्लक जोडा किंवा तपासा.';

  @override
  String get suggestionsPlanBufferAction =>
      'बजेट प्लॅनरमध्ये राखीव रकमेचे नियोजन करा';

  @override
  String get suggestionsSurplusReferenceTitle =>
      'शिल्लकीचा संदर्भ, गुंतवणुकीसाठी उपलब्ध रक्कम नाही';

  @override
  String suggestionsSurplusReferenceBody(String balance, String surplus) {
    return 'खातावहीतील सध्याची शिल्लक: $balance. मासिक शिल्लकीचा साधा संदर्भ $surplus आहे (सकारात्मक मासिक निव्वळ रक्कम आणि खात्यातील शिल्लक यांपैकी कमी). आधी जवळची बिले आणि आपत्कालीन राखीव रक्कम बाजूला ठेवा.';
  }

  @override
  String get suggestionsSurplusFootnote =>
      'या गणनेत तुमची उद्दिष्टे, कर्जे, अवलंबित व्यक्ती, करस्थिती किंवा जोखीम क्षमता विचारात घेतलेली नाही.';

  @override
  String get suggestionsPortfolioTitle => 'MyMoney मध्ये नोंदवलेला पोर्टफोलिओ';

  @override
  String get suggestionsNoActiveHoldings =>
      'अद्याप सक्रिय होल्डिंग नोंदवलेले नाही.';

  @override
  String suggestionsHoldingsRecorded(int count, String cost) {
    return '$count होल्डिंगची नोंदवलेली खरेदी किंमत $cost आहे. हा खर्चाचा आधार आहे, थेट मूल्यांकन नाही.';
  }

  @override
  String get suggestionsPortfolioFootnote =>
      'या सूचनांमध्ये थेट बाजार मूल्यांकन किंवा परताव्याचा अंदाज वापरलेला नाही.';

  @override
  String get suggestionsLearnAssetCategories =>
      'मालमत्तेच्या विविध प्रकारांबद्दल जाणून घ्या';

  @override
  String get suggestionsHowItWorks => 'हे कसे कार्य करते';

  @override
  String get suggestionsTypicalRiskReturn => 'सामान्य जोखीम व परतावा स्वरूप';

  @override
  String get suggestionsLiquidityLockIn => 'रोखता व लॉक-इन';

  @override
  String get suggestionsTaxCostIndia => 'कर व खर्चाचा आढावा (भारत)';

  @override
  String get suggestionsBestSuitedHorizon => 'योग्य कालावधी';

  @override
  String get suggestionsInvestmentChecklist =>
      'गुंतवणुकीपूर्वीची महत्त्वाची तपासणीसूची';

  @override
  String get suggestionsProductDisclaimer =>
      'फक्त शैक्षणिक माहिती. उत्पादनाच्या अटी, कर आणि जोखीम बदलू शकतात; परताव्याची हमी नाही.';

  @override
  String get suggestionsRefreshingHistory => 'बाजाराचा इतिहास रिफ्रेश होत आहे';

  @override
  String get suggestionsStoredHistory => 'जतन केलेला बाजार इतिहास';

  @override
  String get suggestionsCheckingSavedPrices =>
      'उपलब्ध ऐतिहासिक स्रोत आणि जतन केलेल्या सोने-चांदीच्या नोंदी तपासत आहे…';

  @override
  String get suggestionsReadingSavedPrices =>
      'जतन केलेला सोने-चांदीचा किंमत इतिहास वाचत आहे…';

  @override
  String get suggestionsHistoryReadErrorTitle =>
      'बाजाराचा इतिहास वाचता आला नाही';

  @override
  String get suggestionsHistoryReadErrorBody =>
      'जतन केलेला इतिहास लोड करता आला नाही. रिफ्रेश करा; जतन केलेल्या किमती बदललेल्या नाहीत.';

  @override
  String get suggestionsRefreshHistoricalPrices => 'ऐतिहासिक किमती रिफ्रेश करा';

  @override
  String get suggestionsNoSavedHistoryTitle =>
      'सोने/चांदीचा इतिहास अद्याप जतन केलेला नाही';

  @override
  String get suggestionsNoSavedHistoryBody =>
      'दैनिक मालिका उपलब्ध होईपर्यंत ऐतिहासिक निकष दाखवला जाणार नाही. समर्थित स्रोत आणि जतन केलेल्या नोंदी तपासण्यासाठी रिफ्रेश करा.';

  @override
  String get suggestionsRefreshing => 'रिफ्रेश होत आहे…';

  @override
  String get suggestionsStoredPriceChanges => 'जतन केलेले ऐतिहासिक किंमत बदल';

  @override
  String suggestionsHistoricalTrend(
    String asset,
    String change,
    String start,
    String end,
  ) {
    return '$asset: $start ते $end दरम्यान $change%';
  }

  @override
  String suggestionsSource(String source) {
    return 'स्रोत: $source';
  }

  @override
  String get suggestionsStoredOnlyDisclaimer =>
      'फक्त जतन केलेल्या ऐतिहासिक निरीक्षणांवरून गणना केली आहे. मागील किंमत बदल हे अंदाज, अपेक्षित परतावा किंवा शिफारस नाहीत.';

  @override
  String get suggestionsHistoricalPricesUnavailable =>
      'ऐतिहासिक किमती अद्याप उपलब्ध नाहीत. कनेक्शन तपासा; जतन केलेल्या नोंदी बदलणार नाहीत.';

  @override
  String suggestionsHistoricalPricesChecked(int count) {
    return 'ऐतिहासिक किमती तपासल्या. $count जतन केलेल्या मालिका दाखवत आहे.';
  }

  @override
  String get suggestionsRefreshError =>
      'ऐतिहासिक किमती रिफ्रेश करता आल्या नाहीत. कृपया पुन्हा प्रयत्न करा.';

  @override
  String get suggestionsSavingsRatePending =>
      'उत्पन्न नोंदवल्यानंतर बचत दर दिसेल.';

  @override
  String get suggestionsBudgetProgressUnavailable =>
      'या बजेट रकमेसाठी प्रगतीची तुलना उपलब्ध नाही.';

  @override
  String suggestionsBudgetProgress(String spent, String amount) {
    return 'बजेट $amount पैकी $spent खर्च नोंदवला';
  }

  @override
  String get suggestionsLedgerBufferDisclaimer =>
      'खातावहीतील शिल्लकीची तुलना फक्त संदर्भाशी केली आहे; बिले आणि देणी वजा केलेली नाहीत.';

  @override
  String get suggestionsRiskDisclaimer =>
      'गुंतवणुकीत बाजारातील जोखीम असते. MyMoney मधील सर्व सूचना केवळ माहिती व शिक्षणासाठी आहेत—त्या आर्थिक सल्ला नाहीत किंवा परताव्याची हमी देत नाहीत. गुंतवणुकीपूर्वी स्वतः संशोधन करा किंवा SEBI-नोंदणीकृत / पात्र आर्थिक सल्लागाराचा सल्ला घ्या.';

  @override
  String personalizedMonthlySurplus(String surplus, String rate) {
    return 'तुमची नोंदवलेली मासिक शिल्लक ₹$surplus आहे (नोंदवलेल्या उत्पन्नाच्या $rate%). आधी तिचा योग्य भाग आपत्कालीन निधीत ठेवण्याचा विचार करा; जवळची बिले आणि राखीव रकमेची गरज भागल्यानंतरच छोटा, परवडणारा SIP किंवा RD विचारात घ्या.';
  }

  @override
  String get personalizedIncomeAtLimit =>
      'तुमचा नोंदवलेला खर्च सध्या मासिक उत्पन्नाइतका किंवा त्याहून अधिक आहे. नियमित गुंतवणूक सुरू करण्यापूर्वी सर्वात मोठ्या बदलता येणाऱ्या खर्चाचा आढावा घ्या.';

  @override
  String get personalizedAddIncome =>
      'नोंदवलेल्या डेटावरून मासिक बचत दर आणि शिल्लकीचा अंदाज घेण्यासाठी उत्पन्न नोंदवा.';

  @override
  String personalizedTopCategory(String category, String share, String cap) {
    return '$category ही तुमची सर्वाधिक खर्चाची नोंदवलेली श्रेणी आहे—वर्गीकृत खर्चाच्या $share%. सुमारे ₹$cap ची मासिक मर्यादा (सध्याच्या नोंदीपेक्षा जवळपास 10% कमी) तपासण्यासाठी उपयुक्त ठरू शकते.';
  }

  @override
  String personalizedEmergencyBuffer(String months, String low, String high) {
    return 'खातावहीतील शिल्लक या महिन्याच्या नोंदवलेल्या खर्चाच्या सुमारे $months महिन्यांइतकी आहे; 3–6 महिन्यांच्या आपत्कालीन निधीचा संदर्भ ₹$low–₹$high आहे. कोणतीही शिल्लक उपलब्ध मानण्यापूर्वी बिले आणि देणी तपासा.';
  }

  @override
  String get personalizedNoExpenseHistory =>
      'एका महिन्याच्या खर्चाच्या नोंदी झाल्यावर MyMoney खातावहीतील शिल्लकीची तुलना 3–6 महिन्यांच्या आपत्कालीन निधीच्या संदर्भाशी करू शकते.';

  @override
  String get personalizedNoInvestedCapital =>
      'अद्याप गुंतवलेली भांडवलरक्कम नोंदवलेली नाही. नवशिक्यांसाठी तपासणीसूची: खाते व उत्पादन शुल्क समजून घ्या, पैशांची गरज कधी भासेल ते ठरवा, जोखीम व रोखता तपासा आणि बजेट परवानगी देईल तेव्हाच सुरुवात करा.';

  @override
  String personalizedConcentratedPortfolio(String asset) {
    return 'नोंदवलेली खरेदी किंमत $asset मध्ये केंद्रित आहे. विविध मालमत्ता प्रकारांतील वैविध्य जोखीम कशी बदलू शकते ते जाणून घ्या; MyMoney लक्ष्य वाटप ठरवत नाही किंवा परताव्याचा अंदाज देत नाही.';
  }

  @override
  String personalizedPortfolioMix(int count) {
    return 'तुमची नोंदवलेली खरेदी किंमत $count मालमत्ता प्रकारांत आहे. हे मिश्रण तुमचा कालावधी, रोखतेची गरज आणि नुकसान सहन करण्याच्या क्षमतेशी जुळते का ते तपासा.';
  }

  @override
  String personalizedAgeContext(int age) {
    return 'तुमच्या प्रोफाइलमध्ये वय $age वर्षे नोंदवले आहे. परिस्थिती बदलल्यास कालावधी, जवळच्या गरजा आणि जोखीम सहन करण्याची क्षमता पुन्हा तपासा; फक्त वयावरून योग्य गुंतवणूक ठरत नाही.';
  }

  @override
  String get deselectAllLabel => 'सर्व निवड रद्द करा';

  @override
  String get trashRestoreAllLabel => 'सर्व पुनर्संचयित करा';

  @override
  String get trashTransactionsTab => 'व्यवहार';

  @override
  String get trashAccountsTab => 'खाती';

  @override
  String get trashInvestmentsTab => 'गुंतवणूक';

  @override
  String get trashTransactionRestored =>
      'व्यवहार पुनर्संचयित केला. तो पाहण्यासाठी व्यवहार विभागात जा.';

  @override
  String trashRestoreTransactionFailed(String error) {
    return 'व्यवहार पुनर्संचयित करता आला नाही: $error';
  }

  @override
  String get trashDeleteTransactionConfirmTitle => 'व्यवहार कायमचा हटवायचा?';

  @override
  String trashDeleteTransactionConfirmMessage(String title) {
    return '\"$title\" कायमचा हटवला जाईल. ही कृती पूर्ववत करता येणार नाही.';
  }

  @override
  String get trashTransactionDeleted => 'व्यवहार कायमचा हटवला.';

  @override
  String trashDeleteTransactionFailed(String error) {
    return 'व्यवहार हटवता आला नाही: $error';
  }

  @override
  String trashRestoreTransactionsConfirmTitle(int count) {
    return '$count व्यवहार पुनर्संचयित करायचे?';
  }

  @override
  String get trashRestoreTransactionsConfirmMessage =>
      'निवडलेले सर्व व्यवहार तुमच्या इतिहासात आणि खात्यांच्या शिल्लकेत परत जोडले जातील.';

  @override
  String trashTransactionsRestored(int count) {
    return '$count व्यवहार पुनर्संचयित केले.';
  }

  @override
  String trashRestoreSelectedFailed(String error) {
    return 'निवडलेले व्यवहार पुनर्संचयित करता आले नाहीत: $error';
  }

  @override
  String trashDeleteTransactionsConfirmTitle(int count) {
    return '$count व्यवहार कायमचे हटवायचे?';
  }

  @override
  String get trashDeleteTransactionsConfirmMessage =>
      'ही कृती पूर्ववत करता येणार नाही. निवडलेले व्यवहार कायमचे मिटवले जातील.';

  @override
  String trashTransactionsDeleted(int count) {
    return '$count व्यवहार कायमचे हटवले.';
  }

  @override
  String trashDeleteSelectedFailed(String error) {
    return 'निवडलेले व्यवहार कायमचे हटवता आले नाहीत: $error';
  }

  @override
  String get trashAccountRestored => 'खाते पुनर्संचयित केले.';

  @override
  String trashRestoreAccountFailed(String error) {
    return 'खाते पुनर्संचयित करता आले नाही: $error';
  }

  @override
  String get trashDeleteAccountConfirmTitle => 'खाते कायमचे हटवायचे?';

  @override
  String trashDeleteAccountConfirmMessage(String name) {
    return '\"$name\" ला व्यवहार किंवा हस्तांतरणाचा इतिहास नसल्यासच ते हटवता येईल.';
  }

  @override
  String get trashAccountDeleted => 'खाते कायमचे हटवले.';

  @override
  String trashAccountProtected(String error) {
    return 'खाते सुरक्षित आहे: $error';
  }

  @override
  String get trashInvestmentRestored => 'गुंतवणुकीची नोंद पुनर्संचयित केली.';

  @override
  String trashRestoreInvestmentFailed(String error) {
    return 'गुंतवणुकीची नोंद पुनर्संचयित करता आली नाही: $error';
  }

  @override
  String get trashDeleteInvestmentConfirmTitle =>
      'गुंतवणुकीची नोंद कायमची हटवायची?';

  @override
  String trashDeleteInvestmentConfirmMessage(String type, String asset) {
    return '$type • $asset कायमचे हटवले जाईल. ही कृती पूर्ववत करता येणार नाही.';
  }

  @override
  String get trashInvestmentDeleted => 'गुंतवणुकीची नोंद कायमची हटवली.';

  @override
  String trashDeleteInvestmentFailed(String error) {
    return 'गुंतवणुकीची नोंद कायमची हटवता आली नाही: $error';
  }

  @override
  String trashRestoreInvestmentsConfirmTitle(int count) {
    return '$count गुंतवणुका पुनर्संचयित करायच्या?';
  }

  @override
  String get trashRestoreInvestmentsConfirmMessage =>
      'निवडलेल्या गुंतवणूक नोंदी पुनर्संचयित केल्या जातील.';

  @override
  String trashInvestmentsRestored(int count) {
    return '$count गुंतवणूक नोंदी पुनर्संचयित केल्या.';
  }

  @override
  String trashInvestmentsRestorePartial(
    int restored,
    int failed,
    String error,
  ) {
    return '$restored पुनर्संचयित; $failed पुनर्संचयित करता आल्या नाहीत. $error';
  }

  @override
  String trashDeleteInvestmentsConfirmTitle(int count) {
    return '$count गुंतवणुका कायमच्या हटवायच्या?';
  }

  @override
  String get trashDeleteInvestmentsConfirmMessage =>
      'ही कृती पूर्ववत करता येणार नाही.';

  @override
  String trashInvestmentsDeleted(int count) {
    return '$count गुंतवणूक नोंदी कायमच्या हटवल्या.';
  }

  @override
  String trashInvestmentsDeletePartial(int deleted, int failed, String error) {
    return '$deleted हटवल्या; $failed हटवता आल्या नाहीत. $error';
  }

  @override
  String get trashExpiresSoon => 'लवकरच कालबाह्य';

  @override
  String trashTimeRemainingDaysHours(int days, int hours) {
    return '$days दिवस $hours तास शिल्लक';
  }

  @override
  String trashTimeRemainingHoursMinutes(int hours, int minutes) {
    return '$hours तास $minutes मिनिटे शिल्लक';
  }

  @override
  String get trashNoInvestments => 'हटवलेल्या गुंतवणूक नोंदी नाहीत';

  @override
  String trashSelectedCount(int count) {
    return '$count निवडले';
  }

  @override
  String trashDeletedAt(String date) {
    return 'हटवले: $date';
  }

  @override
  String get trashCalculatingExpiry => 'कालबाह्यता मोजत आहे…';

  @override
  String trashRetentionUpdated(int days) {
    return 'ट्रॅशमधील ठेवण्याचा कालावधी $days दिवस केला.';
  }

  @override
  String trashRetentionUpdateFailed(String error) {
    return 'ठेवण्याचा कालावधी अद्ययावत करता आला नाही: $error';
  }

  @override
  String trashDaysLabel(int days) {
    return '$days दिवस';
  }

  @override
  String get trashNoTransactions => 'हटवलेले व्यवहार नाहीत';

  @override
  String get trashNoAccounts => 'हटवलेली खाती नाहीत';

  @override
  String get trashRefreshTooltip => 'रिफ्रेश करा';

  @override
  String get trashDeletedItemsHint =>
      'निवडलेल्या कालावधीनंतर हटवलेल्या नोंदी कायमच्या काढल्या जातील.';

  @override
  String budgetDeleteFailed(String error) {
    return 'बजेट हटवता आले नाही: $error';
  }

  @override
  String budgetLoadFailed(String error) {
    return 'बजेट लोड करता आले नाहीत: $error';
  }

  @override
  String get budgetDescription =>
      'एकूण आणि श्रेणी मर्यादा ट्रॅक करा. आपत्कालीन पेमेंट वगळले जातात.';

  @override
  String get budgetEmptyHint =>
      'तुमची पहिली खर्च मर्यादा ठरवण्यासाठी बजेट जोडा वर टॅप करा.';

  @override
  String budgetDeletedUndoMessage(String name) {
    return '\"$name\" हटवले';
  }

  @override
  String get budgetRefreshTooltip => 'रिफ्रेश करा';

  @override
  String budgetLookbackDescription(int months) {
    return 'मागील $months महिन्यांतील फक्त बजेट-पात्र खर्च';
  }

  @override
  String get budgetSixMonthsLabel => '6 महिने';

  @override
  String get budgetOneYearLabel => '1 वर्ष';

  @override
  String get budgetTotalEligibleSpending => 'एकूण पात्र खर्च';

  @override
  String get budgetMonthlySpendingTrend => 'मासिक खर्चाचा कल';

  @override
  String get budgetChartZoomHint =>
      'महिन्यांमध्ये झूम करण्यासाठी पिंच करा, व्हील फिरवा किंवा + / − वापरा';

  @override
  String get budgetSpentLabel => 'खर्च';

  @override
  String get budgetCategoryWiseSpending => 'श्रेणीनुसार खर्च';

  @override
  String budgetTopCategories(int count) {
    return 'या कालावधीतील शीर्ष $count श्रेणी';
  }

  @override
  String get budgetNoEligibleSpending => 'या कालावधीत पात्र खर्चाची नोंद नाही.';

  @override
  String get budgetAnalyticsExclusionNote =>
      'आपत्कालीन व्यवहार, उत्पन्न आणि हटवलेले व्यवहार वगळले आहेत. या दृश्यामुळे तुमचे विद्यमान बजेट अलर्ट बदलत नाहीत.';

  @override
  String get budgetExceededWarning => 'बजेट मर्यादा ओलांडली';

  @override
  String get budgetUsedWarning => 'या बजेटपैकी 80% पेक्षा जास्त वापरले आहे';

  @override
  String get budgetEditLabel => 'संपादित करा';

  @override
  String get budgetDeleteLabel => 'हटवा';

  @override
  String budgetSpentAmount(String amount) {
    return 'खर्च  $amount';
  }

  @override
  String budgetLimitAmount(String amount) {
    return 'मर्यादा  $amount';
  }

  @override
  String budgetRemainingAmount(String amount) {
    return '$amount शिल्लक';
  }

  @override
  String budgetOverLimitAmount(String amount) {
    return 'मर्यादेपेक्षा $amount जास्त';
  }

  @override
  String get budgetCreateTitle => 'बजेट तयार करा';

  @override
  String get budgetEditTitle => 'बजेट संपादित करा';

  @override
  String get budgetNameOptional => 'बजेटचे नाव (ऐच्छिक)';

  @override
  String get budgetNameExample => 'उदा. मासिक खर्च';

  @override
  String get budgetAmountLabel => 'बजेट रक्कम';

  @override
  String get budgetAmountValidation => 'शून्यापेक्षा जास्त रक्कम भरा';

  @override
  String get budgetTypeLabel => 'बजेटचा प्रकार';

  @override
  String get budgetOverallType => 'एकूण बजेट';

  @override
  String budgetCategoryOption(String category) {
    return '$category श्रेणी';
  }

  @override
  String budgetCategoryDefaultName(String category) {
    return '$category बजेट';
  }

  @override
  String get budgetPeriodLabel => 'बजेट कालावधी';

  @override
  String budgetStartDate(String date) {
    return 'सुरुवात: $date';
  }

  @override
  String budgetEndDate(String date) {
    return 'समाप्ती: $date';
  }

  @override
  String get budgetEmergencyExcludedNote =>
      'बजेटच्या गणनेतून आपत्कालीन व्यवहार आपोआप वगळले जातात.';

  @override
  String get budgetSaveLabel => 'बजेट जतन करा';

  @override
  String budgetSaveFailed(String error) {
    return 'बजेट जतन करता आले नाही: $error';
  }

  @override
  String get budgetPeriodWeekly => 'साप्ताहिक';

  @override
  String get budgetPeriodMonthly => 'मासिक';

  @override
  String get budgetPeriodYearly => 'वार्षिक';

  @override
  String get budgetPeriodCustom => 'सानुकूल';

  @override
  String get budgetCategoryFood => 'अन्न';

  @override
  String get budgetCategoryTravel => 'प्रवास';

  @override
  String get budgetCategoryPersonal => 'वैयक्तिक';

  @override
  String get budgetCategoryWork => 'काम';

  @override
  String get budgetCategoryBills => 'बिले';

  @override
  String get budgetCategoryShopping => 'खरेदी';

  @override
  String get budgetCategoryHealth => 'आरोग्य';

  @override
  String get budgetCategoryEducation => 'शिक्षण';

  @override
  String get budgetCategoryOther => 'इतर';

  @override
  String get transactionViewRefunds => 'पहा';

  @override
  String transactionTrackedDuplicateRefund(String amount) {
    return '$amount चा डुप्लिकेट परतावा ट्रॅक करत आहोत (अंदाजे 7 दिवस).';
  }

  @override
  String transactionMarkedRefunded(String source, String amount) {
    return '$source परतावा ($amount) मिळाला असे चिन्हांकित केले.';
  }

  @override
  String transactionPendingDuplicateRefundArrived(String amount) {
    return '$amount चा प्रलंबित डुप्लिकेट परतावा मिळालेला दिसतो. मिळाला असे चिन्हांकित करायचे?';
  }

  @override
  String get transactionMarkRefunded => 'परतावा मिळाला असे चिन्हांकित करा';

  @override
  String get transactionDismiss => 'दुर्लक्ष करा';

  @override
  String transactionPossibleDuplicateTwice(String amount) {
    return 'संभाव्य दुहेरी शुल्क: $amount दोनदा वजा झाले. अतिरिक्त शुल्काचा प्रलंबित परतावा म्हणून मागोवा घ्यायचा?';
  }

  @override
  String transactionPossibleDuplicateMultiple(String amount) {
    return 'संभाव्य दुहेरी शुल्क: $amount अनेकदा वजा झाले. अतिरिक्त शुल्काचा प्रलंबित परतावा म्हणून मागोवा घ्यायचा?';
  }

  @override
  String transactionDuplicateMerchantReason(String merchant, String reason) {
    return '$merchant · $reason';
  }

  @override
  String get transactionChargedTwiceTrackRefund =>
      'दोनदा शुल्क (परतावा ट्रॅक करा)';

  @override
  String get transactionTrackRefund => 'परतावा ट्रॅक करा';

  @override
  String get transactionSamePaymentMerge => 'तेच पेमेंट (एकत्र करा)';

  @override
  String get transactionAllAccountsCards => 'सर्व खाती आणि कार्ड्स';

  @override
  String get transactionAnyAmount => 'काहीही';

  @override
  String get transactionMinAmount => 'किमान रक्कम';

  @override
  String get transactionMaxAmount => 'कमाल रक्कम';

  @override
  String get transactionAllCategories => 'सर्व श्रेणी';

  @override
  String get transactionFromDate => 'या तारखेपासून';

  @override
  String get transactionToDate => 'या तारखेपर्यंत';

  @override
  String get transactionMinExceedsMax =>
      'किमान रक्कम कमाल रकमेपेक्षा जास्त असू शकत नाही.';

  @override
  String transactionSelectedCount(int count) {
    return '$count निवडले';
  }

  @override
  String get transactionMoveSelectedToTrash => 'निवडलेले ट्रॅशमध्ये हलवा';

  @override
  String get transactionImportStatementTooltip =>
      'बँक स्टेटमेंट आयात करा (PDF, Excel, CSV)';

  @override
  String get transactionFilterTooltip => 'व्यवहार फिल्टर करा';

  @override
  String transactionFilterActiveTooltip(int count) {
    return 'व्यवहार फिल्टर करा ($count सक्रिय)';
  }

  @override
  String get transactionClearSearchTooltip => 'व्यवहार शोध साफ करा';

  @override
  String transactionEntriesCount(int count) {
    return '$count नोंदी';
  }

  @override
  String get transactionClearFilters => 'फिल्टर साफ करा';

  @override
  String transactionAmountPrefix(String amount) {
    return 'रक्कम: $amount';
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
    return '₹$amount पेक्षा कमी';
  }

  @override
  String transactionAboveAmount(String amount) {
    return '₹$amount पेक्षा जास्त';
  }

  @override
  String get transactionAmount500To2000 => '₹500 – ₹2,000';

  @override
  String get transactionFilterEmergency => 'आपत्कालीन';

  @override
  String get transactionFilterInvestment => 'गुंतवणूक';

  @override
  String get transactionMonthJan => 'जाने.';

  @override
  String get transactionMonthFeb => 'फेब्रु.';

  @override
  String get transactionMonthMar => 'मार्च';

  @override
  String get transactionMonthApr => 'एप्रि.';

  @override
  String get transactionMonthMay => 'मे';

  @override
  String get transactionMonthJun => 'जून';

  @override
  String get transactionMonthJul => 'जुलै';

  @override
  String get transactionMonthAug => 'ऑग.';

  @override
  String get transactionMonthSep => 'सप्टें.';

  @override
  String get transactionMonthOct => 'ऑक्टो.';

  @override
  String get transactionMonthNov => 'नोव्हें.';

  @override
  String get transactionMonthDec => 'डिसें.';

  @override
  String get trashInvestmentTypeBuy => 'खरेदी';

  @override
  String get trashInvestmentTypeSell => 'विक्री';

  @override
  String get themePresetSaveDialogTitle => 'कस्टम प्रीसेट जतन करा';

  @override
  String get themePresetNameLabel => 'प्रीसेटचे नाव';

  @override
  String get themePresetNameHint => 'उदा., माझा एमराल्ड';

  @override
  String get themeAppearanceStudioTitle => 'रूप आणि टॅब रंग स्टुडिओ';

  @override
  String get themeDisplayModeLabel => 'डिस्प्ले मोड';

  @override
  String get themeModeSystem => 'सिस्टम';

  @override
  String get themeModeLight => 'फिकट';

  @override
  String get themeModeDark => 'गडद';

  @override
  String get themeAdvancedTitle => 'प्रगत';

  @override
  String get themeAdvancedDescription =>
      'लेआउट, नेव्हिगेशन, प्रत्येक टॅबसाठी रंग आणि कस्टम नियंत्रणे';

  @override
  String get themeDashboardLayoutPresetLabel => 'डॅशबोर्ड लेआउट प्रीसेट';

  @override
  String get themeSidebarNavigationStyleLabel => 'साइडबार नेव्हिगेशन शैली';

  @override
  String get themeCustomizeTabScopeLabel =>
      'प्रत्येक टॅब किंवा सर्व टॅब सानुकूलित करा';

  @override
  String get themeAllTabsGlobalLabel => 'सर्व टॅब (जागतिक)';

  @override
  String get themeGlobalPreviewLabel => 'जागतिक पूर्वदृश्य';

  @override
  String themeTabPreviewLabel(String tab) {
    return '$tab टॅबचे पूर्वदृश्य';
  }

  @override
  String get themePreviewContrastDescription =>
      'पृष्ठभाग, कार्ड आणि चार्टचा थेट कॉन्ट्रास्ट';

  @override
  String get themeColorPalettesLabel => 'रंग पॅलेट';

  @override
  String get themeSaveCurrentPalettePreset =>
      'सध्याचे रंग प्रीसेट म्हणून जतन करा';

  @override
  String get themeCustomColorPickerAllTabs => 'कस्टम रंग निवडकर्ता (सर्व टॅब)';

  @override
  String themeCustomColorPickerTab(String tab) {
    return 'कस्टम रंग निवडकर्ता ($tab टॅब)';
  }

  @override
  String get themeColorPickerHelp =>
      'HSV स्पेक्ट्रम आणि हेक्स रंग निवडण्यासाठी कोणतीही भूमिका टॅप करा.';

  @override
  String themeColorRoleLabel(String role) {
    return '$role रंग';
  }

  @override
  String themeColorValueDescription(String description, String value) {
    return '$description • $value';
  }

  @override
  String get themeAccentColorRole => 'अॅक्सेंट';

  @override
  String get themeAccentColorDescription => 'बटणे, हायलाइट आणि सक्रिय बॅज';

  @override
  String get themeBackgroundColorRole => 'पार्श्वभूमी';

  @override
  String get themeBackgroundColorDescription => 'पृष्ठाचा कॅनव्हास';

  @override
  String get themeCardColorRole => 'कार्ड';

  @override
  String get themeCardColorDescription => 'कंटेनर, टाइल आणि साइडबार';

  @override
  String get themeChartColorRole => 'चार्ट';

  @override
  String get themeChartColorDescription => 'आलेख आणि दुय्यम अॅक्सेंट';

  @override
  String themeResetTabToGlobalPalette(String tab) {
    return '$tab टॅब जागतिक पॅलेटवर रीसेट करा';
  }

  @override
  String get themePresetEmeraldGreen => 'पाचू हिरवा';

  @override
  String get themePresetCoralDarkGlass => 'कोरल डार्क ग्लास';

  @override
  String get themePresetRoseLatte => 'रोज लॅटे';

  @override
  String get themePresetOceanTeal => 'ओशन टील';

  @override
  String get themePresetMidnight => 'मिडनाइट';

  @override
  String get themePresetSoftWarmGlass => 'सॉफ्ट वॉर्म ग्लास';

  @override
  String get themeLayoutCleanBentoLabel => 'सुंदर बेंटो';

  @override
  String get themeLayoutCleanBentoSubtitle =>
      'मोकळे ग्रिड, आकडेवारी टाइल आणि खर्च डोनट';

  @override
  String get themeLayoutPortalGlassLabel => 'पोर्टल ग्लास';

  @override
  String get themeLayoutPortalGlassSubtitle =>
      'मुख्य KPI, प्रगती रिंग आणि वाढते बार';

  @override
  String get themeLayoutAnalyticsSuiteLabel => 'विश्लेषण संच';

  @override
  String get themeLayoutAnalyticsSuiteSubtitle =>
      'मल्टी-सीरीज क्षेत्र, गेज आणि स्टॅक्ड बार';

  @override
  String get themeLayoutSplitSummaryLabel => 'विभाजित सारांश पॅनेल';

  @override
  String get themeLayoutSplitSummarySubtitle =>
      'मुख्य कॅनव्हास आणि उजवीकडे स्थिर शिल्लक व बजेट पॅनेल';

  @override
  String get themeSidebarCollapsibleFlyOutLabel =>
      'आकुंचन होणारा ग्लास फ्लाय-आउट';

  @override
  String get themeSidebarCollapsibleFlyOutSubtitle =>
      'विस्तारणारा मेनू, बॅज आणि होव्हर सबमेनू';

  @override
  String get themeSidebarFloatingPillAccordionLabel => 'फ्लोटिंग पिल अकॉर्डियन';

  @override
  String get themeSidebarFloatingPillAccordionSubtitle =>
      'फ्लोटिंग ग्लास रेल, सरकणारा हायलाइट आणि इनलाइन ड्रॉपडाउन';

  @override
  String themeColorPickerTitle(String component) {
    return '$component रंग निवडा';
  }

  @override
  String get themeColorPickerHexLabel => 'हेक्स कोड';

  @override
  String get themeColorPickerSample => 'नमुना Aa';

  @override
  String get themeColorPickerQuickPalette => 'जलद रंग पॅलेट';

  @override
  String get themeColorPickerApply => 'रंग लागू करा';

  @override
  String get themeSwitchDashboardLayoutTooltip => 'डॅशबोर्ड लेआउट आणि रंग बदला';

  @override
  String get txDetectorIgnoredMessage =>
      'दुर्लक्षित: हा वैध डेबिट/क्रेडिट संदेश नाही, अॅप चॅनेल बंद आहे किंवा तो डुप्लिकेट आहे.';

  @override
  String get txDetectorTitle => 'SMS आणि सूचना ऑटो-डिटेक्ट';

  @override
  String get txDetectorDesktopNotice =>
      'लाइव्ह SMS BroadcastReceiver आणि NotificationListenerService Android वर नेटिव्ह पद्धतीने चालतात. खाली अॅप नियम कॉन्फिगर करा आणि 3-पर्याय शोध प्रक्रिया तपासा.';

  @override
  String get txDetectorEnableTitle => 'ऑटो-डिटेक्शन सुरू करा';

  @override
  String get txDetectorEnableSubtitle =>
      'पात्र बँक SMS आणि पेमेंट सूचना आपोआप शोधा';

  @override
  String get txDetectorSmsPermissionTitle => 'Android SMS परवानगी';

  @override
  String get txDetectorSmsPermissionGranted =>
      'परवानगी मिळाली — बँक डेबिट/क्रेडिट SMS ऐकत आहे';

  @override
  String get txDetectorSmsPermissionPrompt =>
      'RECEIVE_SMS / READ_SMS परवानगी देण्यासाठी टॅप करा';

  @override
  String get txDetectorAvailableOnAndroid => 'Android बिल्डवर उपलब्ध';

  @override
  String get txDetectorGrantButton => 'परवानगी द्या';

  @override
  String get txDetectorNotificationAccessTitle => 'पेमेंट अॅप सूचना प्रवेश';

  @override
  String get txDetectorNotificationAccessEnabled =>
      'Android सूचना प्रवेशामध्ये सक्षम';

  @override
  String get txDetectorNotificationAccessPrompt =>
      'Android सूचना प्रवेशामध्ये MyMoney सक्षम करा';

  @override
  String get txDetectorSettingsButton => 'सेटिंग्ज';

  @override
  String get txDetectorAppChannelControls => 'प्रत्येक अॅप आणि चॅनेल नियंत्रणे';

  @override
  String get txDetectorTestPrompt => 'शोध पॉपअप तपासा';

  @override
  String get txDetectorSourceAppSmsLabel => 'सोर्स अॅप / SMS';

  @override
  String get txDetectorBankSms => 'बँक SMS';

  @override
  String get txDetectorSampleBodyLabel => 'नमुना SMS / सूचना संदेश';

  @override
  String get txDetectorParsePromptButton =>
      'पार्स करा आणि 3-पर्याय पॉपअप दाखवा';

  @override
  String txDetectorRecentHistory(int count) {
    return 'अलीकडील शोध इतिहास ($count)';
  }

  @override
  String get txDetectorNoHistory =>
      'अद्याप कोणतेही SMS किंवा सूचना अलर्ट नोंदलेले नाहीत.';

  @override
  String txDetectorHistoryStatus(String status) {
    return 'स्थिती: $status';
  }

  @override
  String get txDetectorStatusPending => 'प्रलंबित';

  @override
  String get txDetectorStatusAutoFed => 'आपोआप जोडले';

  @override
  String get txDetectorStatusEditedSaved => 'संपादनानंतर जतन केले';

  @override
  String get txDetectorStatusIgnored => 'दुर्लक्षित';

  @override
  String get txDetectorStatusMerged => 'एकत्र केले';

  @override
  String get analysisOverallIncomeVsExpenses => 'एकूण उत्पन्न विरुद्ध खर्च';

  @override
  String get analysisOverallIncome => 'एकूण उत्पन्न';

  @override
  String get analysisOverallExpensesInclBuy => 'एकूण खर्च (खरेदीसह)';

  @override
  String get analysisCardsAccountsBreakdown => 'कार्ड आणि खात्यांचा तपशील';

  @override
  String get analysisCardsAccountsSubtitle =>
      'कार्ड/खात्यानुसार शिल्लक, उत्पन्न, खर्च आणि ट्रान्सफर (ट्रान्सफरमुळे एकूण शिल्लक बदलत नाही).';

  @override
  String analysisIncomeAmount(String value) {
    return 'उत्पन्न: $value';
  }

  @override
  String analysisSpentAmount(String value) {
    return 'खर्च: $value';
  }

  @override
  String analysisTransferOutAmount(String value) {
    return 'बाहेर ट्रान्सफर: $value';
  }

  @override
  String get analysisNoExpenseCategories =>
      'अजून खर्चाच्या श्रेणी नाहीत. तपशील पाहण्यासाठी व्यवहार जोडा.';

  @override
  String get analysisNoAccountActivity =>
      'कार्ड किंवा खात्याची कोणतीही हालचाल नोंदलेली नाही.';

  @override
  String get analysisCategoryBreakdown => 'श्रेणीनुसार तपशील';

  @override
  String chartHistogramTitle(String scope) {
    return 'हिस्टोग्राम • खर्चाच्या रकमेचे वितरण ($scope)';
  }

  @override
  String chartHistogramSubtitle(int count) {
    return 'व्यवहाराच्या रकमेचे $count गटांमध्ये अचूक संख्येसह वितरण';
  }

  @override
  String get chartHistogramEmpty => 'हिस्टोग्रामसाठी खर्चाचे व्यवहार नाहीत.';

  @override
  String chartWeekdayTitle(String scope) {
    return 'आठवड्याच्या दिवसांचा नमुना • दिवसानुसार खर्च ($scope)';
  }

  @override
  String get chartWeekdaySubtitle =>
      'सोमवार–शुक्रवार विरुद्ध सप्ताहांत (शनिवार–रविवार), सक्रिय दिवसांतील खर्चाची तीव्रता';

  @override
  String get chartInteractiveLabel => 'परस्परसंवादी चार्ट';

  @override
  String chartTitleLabel(String title) {
    return '$title चार्ट';
  }

  @override
  String chartBandLabel(int index) {
    return 'गट $index';
  }

  @override
  String get chartRangeLabel => 'श्रेणी';

  @override
  String get chartTransactionsLabel => 'व्यवहार';

  @override
  String chartDebitCount(int count) {
    return '$count डेबिट';
  }

  @override
  String get chartSpendLabel => 'खर्च';

  @override
  String get chartCountLabel => 'संख्या';

  @override
  String chartDataPointCount(int count) {
    return '$count डेटा बिंदू';
  }

  @override
  String chartSelectedDataPoint(int index, int total) {
    return 'डेटा बिंदू $index / $total';
  }

  @override
  String get chartPointNavigationHint =>
      'चार्ट तपासण्यासाठी मागील आणि पुढील डेटा बिंदूची प्रवेशयोग्य कृती वापरा.';

  @override
  String get chartSelectPreviousPoint => 'मागील डेटा बिंदू निवडा';

  @override
  String get chartSelectNextPoint => 'पुढील डेटा बिंदू निवडा';

  @override
  String get marketWatchSubtitleLocalized =>
      'भारतीय सोने आणि चांदी • सूचक व्यवहारयोग्य दर';

  @override
  String get marketSearchChartsHint =>
      'स्टॉक, ETF, सोने, चांदी किंवा तांब्याचे ग्राफ शोधा...';

  @override
  String get marketSearchRatesHint =>
      'स्टॉक, ETF, सोने, चांदी किंवा तांब्याचे थेट दर शोधा...';

  @override
  String get marketClearSearch => 'शोध साफ करा';

  @override
  String marketViewGraph(String asset) {
    return '$asset • ग्राफ पहा';
  }

  @override
  String marketLoadChart(String symbol) {
    return '\"$symbol\" चार्ट लोड करा';
  }

  @override
  String get marketRefreshPrices => 'दर रीफ्रेश करा';

  @override
  String get marketAutoRefresh => 'स्वयंचलित रीफ्रेश';

  @override
  String get marketRefreshAutomatic => 'स्वयंचलित (6 तास)';

  @override
  String marketRefreshEveryHours(int hours) {
    return 'दर $hours तासांनी';
  }

  @override
  String get marketCheckingLatestPrices => 'नवीनतम दर तपासत आहे…';

  @override
  String get marketManualRefreshAvailable => 'मॅन्युअल रीफ्रेश उपलब्ध आहे';

  @override
  String marketNextManualRefresh(int seconds) {
    return 'पुढील मॅन्युअल रीफ्रेश $seconds सेकंदांत';
  }

  @override
  String get marketLastUpdatedUnavailable => 'शेवटचे अपडेट: अद्याप उपलब्ध नाही';

  @override
  String marketLastUpdated(String date) {
    return 'शेवटचे अपडेट: $date';
  }

  @override
  String marketNextAutomaticCheck(String date) {
    return 'पुढील स्वयंचलित तपासणी: $date';
  }

  @override
  String get marketSourceDisclaimer =>
      'स्रोत: OroPocket सार्वजनिक किंमत फीड. दर INR प्रति ग्रॅम असून खरेदी दरांवर GST पूर्वीचे आहेत. हे प्रकाशित व्यवहारयोग्य दर आहेत; शहरानुसार किरकोळ दर किंवा जागतिक स्पॉट बेंचमार्क नाहीत. स्रोत उपलब्ध नसला तरी जतन केलेल्या किंमती दिसतील.';

  @override
  String get marketSavedQuote => 'जतन केलेला दर';

  @override
  String get marketNoSavedQuote => 'जतन केलेला दर नाही';

  @override
  String get marketStaleQuote => 'कालबाह्य दर';

  @override
  String get marketNoSavedQuoteYet => 'अद्याप दर जतन केलेला नाही';

  @override
  String marketLastSavedPrice(String date) {
    return 'शेवटचा जतन केलेला दर: $date';
  }

  @override
  String get marketPhysicalCopperTitle => 'भौतिक तांबे — LME कॅथोड बेंचमार्क';

  @override
  String get marketCopperGradeSourceLine =>
      'ग्रेड-A तांबे कॅश • सूचक INR/kg • Westmetall LME + Frankfurter FX';

  @override
  String get marketRefreshCopperBenchmark => 'तांबे बेंचमार्क रीफ्रेश करा';

  @override
  String marketLmePublicationDate(String date) {
    return 'LME प्रकाशन तारीख: $date';
  }

  @override
  String get marketCopperBenchmarkDisclaimer =>
      'जागतिक LME कॅश-सेटलमेंट बेंचमार्कचे Frankfurter USD/INR वापरून रूपांतर केले आहे. हा स्थानिक तांबे स्क्रॅप दरांपेक्षा वेगळा आहे; भारत प्रीमियम, GST आणि वाहतूक समाविष्ट नाही.';

  @override
  String get marketDailyBenchmarkHistory => 'दैनिक बेंचमार्क इतिहास';

  @override
  String marketSavedRecords(int count) {
    return '$count नोंदी जतन केल्या';
  }

  @override
  String get marketCopperHistoryEmpty =>
      'अद्याप इतिहास नाही. पहिली नोंद जतन करण्यासाठी रीफ्रेश करा.';

  @override
  String get marketCopperNoSavedBenchmark => 'अद्याप बेंचमार्क जतन केलेला नाही';

  @override
  String marketCopperBenchmarkUpdated(int count, String date) {
    return '$count दैनिक नोंदी अपडेट केल्या. नवीनतम LME तारीख: $date';
  }

  @override
  String get marketCopperBenchmarkUnavailable =>
      'स्रोत तात्पुरता अनुपलब्ध; शेवटची जतन केलेली किंमत आणि तारीख कायम ठेवली आहे.';

  @override
  String get marketCopperBenchmarkLoadError =>
      'जतन केलेला तांबे बेंचमार्क लोड करता आला नाही.';

  @override
  String get marketCopperRefreshError =>
      'तांबे बेंचमार्क रीफ्रेश करता आला नाही.';

  @override
  String get marketScrapTitle => 'तांबे आणि स्क्रॅप बाजार';

  @override
  String get marketReloadSavedRates => 'जतन केलेले दर पुन्हा लोड करा';

  @override
  String get marketSelectCity => 'शहर निवडा';

  @override
  String get marketSelectMarketCity => 'बाजाराचे शहर निवडा';

  @override
  String get marketSearchIndianCity => 'भारतीय शहर शोधा';

  @override
  String marketUpdatedMaterialRates(int count) {
    return '$count सामग्रीचे दर अपडेट केले; स्थानिक दर आणि भारतव्यापी स्टेनलेस बेंचमार्क स्रोतासह दाखवले आहेत.';
  }

  @override
  String get marketNoSupportedMetalQuotes =>
      'स्रोताने समर्थित धातूंचे दर दिले नाहीत.';

  @override
  String get marketSourceUnavailableSavedQuotes =>
      'बाजार स्रोत तात्पुरता अनुपलब्ध; शेवटचे जतन केलेले दर दाखवले आहेत.';

  @override
  String get marketCopperScrap => 'तांबे स्क्रॅप';

  @override
  String get marketIronScrap => 'लोखंड स्क्रॅप';

  @override
  String get marketSteelScrap => 'स्टील स्क्रॅप';

  @override
  String get marketIronSteelScrap => 'लोखंड / स्टील स्क्रॅप';

  @override
  String get marketAluminiumScrap => 'ॲल्युमिनियम स्क्रॅप';

  @override
  String get marketBrassScrap => 'पितळ स्क्रॅप';

  @override
  String get marketZincScrap => 'जस्त स्क्रॅप';

  @override
  String get marketLeadScrap => 'शिसे स्क्रॅप';

  @override
  String get marketNickelScrap => 'निकेल स्क्रॅप';

  @override
  String get marketStainlessSteelScrap => 'स्टेनलेस स्टील स्क्रॅप';

  @override
  String get marketFresh => 'ताजा';

  @override
  String get marketDelayed => 'विलंबित';

  @override
  String get marketStale => 'जुना';

  @override
  String marketFreshnessWithDate(String status, String date) {
    return '$status • $date';
  }

  @override
  String get marketNoVerifiedQuoteSaved =>
      'कोणताही सत्यापित दर जतन केलेला नाही';

  @override
  String get marketNoQuote => 'दर नाही';

  @override
  String marketRatePerUnit(String unit) {
    return 'दर / $unit';
  }

  @override
  String marketSourcePrefix(String source) {
    return 'स्रोत: $source';
  }

  @override
  String get marketNationalRecyclingSource =>
      'National Recycling (प्रकाशित रिसायकलर खरेदी दर)';

  @override
  String marketPublishedRange(String low, String high) {
    return 'प्रकाशित श्रेणी: ₹$low–₹$high / kg';
  }

  @override
  String get marketIronSteelRateDisclaimer =>
      'दाखवलेला दर सूचक मध्य दर आहे. अंतिम दर ग्रेड, प्रमाण आणि तपासणीवर अवलंबून असतो.';

  @override
  String get marketStainlessBenchmarkDisclaimer =>
      'भारतव्यापी सूचक बेंचमार्क; शहर-विशिष्ट रिसायकलर ऑफर नाही.';

  @override
  String get marketMoreScrapCategoriesHistory =>
      'अधिक स्क्रॅप श्रेणी आणि इतिहास';

  @override
  String get marketScrapCategoriesSubtitle =>
      'पितळ, ॲल्युमिनियम, जस्त, शिसे, निकेल, लोखंड/स्टील आणि जतन केलेला इतिहास';

  @override
  String get marketScrapRates => 'स्क्रॅप दर';

  @override
  String get marketScrapRatesSubtitle =>
      'श्रेणी आणि ग्रेडनुसार रिसायकलर दर • INR/kg';

  @override
  String get marketSavedHistory => 'जतन केलेला इतिहास';

  @override
  String get marketUnknownDate => 'अज्ञात तारीख';

  @override
  String get marketUnknownSource => 'अज्ञात स्रोत';

  @override
  String get marketNoScrapQuoteDisclaimer =>
      'या सेवा क्षेत्रासाठी कोणताही सत्यापित तांबे/स्क्रॅप दर जतन केलेला नाही. फक्त प्रकाशित स्रोत दर दाखवले जातात; असमर्थित किंमतींचा अंदाज लावला जात नाही.';

  @override
  String get marketNoSavedScrapRate =>
      'या सेवा क्षेत्रासाठी कोणताही सत्यापित दर जतन केलेला नाही.';

  @override
  String get marketNoHistoryYet =>
      'अद्याप जतन केलेला किंमत इतिहास उपलब्ध नाही.';

  @override
  String get marketCopperNoQuote =>
      'तांबे/स्क्रॅपची किंमत अद्याप जतन केलेली नाही.';

  @override
  String get marketSourceUpdated =>
      'स्रोत: National Recycling (प्रकाशित रिसायकलर खरेदी दर)';

  @override
  String get syncStatusSyncing => 'सिंक सुरू आहे…';

  @override
  String get syncStatusSynced => 'सिंक झाले';

  @override
  String get syncStatusOfflineQueued => 'ऑफलाइन — रांगेत';

  @override
  String get syncStatusPaused => 'सिंक थांबले आहे';

  @override
  String marketCopperSourceDetails(
    String source,
    String cash,
    String threeMonth,
    String fx,
    String date,
  ) {
    return '$source; कॅश $cash USD/t$threeMonth; USD/INR $fx; FX तारीख $date. हा केवळ सूचक बेंचमार्क आहे; भारत प्रीमियम, GST आणि वाहतूक समाविष्ट नाही.';
  }

  @override
  String get marketHistoricalAnalysis => 'ऐतिहासिक बाजार विश्लेषण';

  @override
  String get marketHistoricalAnalysisSubtitle =>
      'चार्ट, तुलना आणि किंमत इतिहास';

  @override
  String get marketSearchGoldSubtitle => 'भारतीय बुलियनचा थेट दर आणि चार्ट';

  @override
  String get marketSearchSilverSubtitle => 'भारतीय चांदीचा थेट दर आणि चार्ट';

  @override
  String get marketSearchPhysicalCopper => 'भौतिक तांबे';

  @override
  String get marketSearchPhysicalCopperSubtitle =>
      'LME/INR तांबे बेंचमार्क आणि चार्ट';

  @override
  String get marketSearchEtfSubtitle => 'Groww ETF चा थेट दर आणि कँडल चार्ट';

  @override
  String analysisInvestmentCategory(String category) {
    return 'गुंतवणूक • $category';
  }

  @override
  String analysisTransferInAmount(String value) {
    return 'आत ट्रान्सफर: $value';
  }

  @override
  String get syncErrorAuthentication =>
      'सिंक थांबले आहे: सुरक्षितपणे पुन्हा जोडण्यासाठी साइन आउट करून पुन्हा साइन इन करा.';

  @override
  String get syncErrorRateLimit =>
      'सिंक थांबले आहे: खूप विनंत्या झाल्या. कृपया थोड्या वेळाने पुन्हा प्रयत्न करा.';

  @override
  String get syncErrorGeneric =>
      'सिंक थांबले आहे: या डिव्हाइसवरील तुमचा डेटा सुरक्षित आहे. थोड्या वेळाने पुन्हा प्रयत्न करा.';

  @override
  String get lendingLoadError =>
      'उधारीच्या नोंदी लोड करता आल्या नाहीत. कृपया पुन्हा प्रयत्न करा.';

  @override
  String get calendarTitle => 'दिनदर्शिका';

  @override
  String get calendarDescription =>
      'रोख प्रवाह आणि गुंतवणुकीची हालचाल पाहण्यासाठी कोणत्याही तारखेला टॅप करा.';

  @override
  String get calendarToday => 'आज';

  @override
  String get calendarPreviousMonth => 'मागील महिना';

  @override
  String get calendarNextMonth => 'पुढील महिना';

  @override
  String get calendarMonthSummary => 'महिन्याचा सारांश';

  @override
  String get calendarIncome => 'उत्पन्न';

  @override
  String get calendarExpenses => 'खर्च';

  @override
  String get calendarInvestmentBuy => 'गुंतवणूक खरेदी';

  @override
  String get calendarInvestmentSell => 'गुंतवणूक विक्री';

  @override
  String get calendarNetMovement => 'निव्वळ हालचाल';

  @override
  String get calendarOneTransaction => '1 व्यवहार';

  @override
  String calendarTransactionCount(int count) {
    return '$count व्यवहार';
  }

  @override
  String get calendarNoTransactions => 'या तारखेला कोणतेही व्यवहार नाहीत.';

  @override
  String get termsVersion => 'आवृत्ती 2.0 · लागू 29 डिसेंबर 2026';

  @override
  String get termsScreenTitle => 'नियम व अटी';

  @override
  String get termsIntro =>
      'MyMoney वापरण्यापूर्वी कृपया हे नियम व अटी काळजीपूर्वक वाचा. अ‍ॅप इन्स्टॉल करून, खाते तयार करून किंवा कोणत्याही वैशिष्ट्याचा वापर करून तुम्ही या अटींशी सहमत होता.';

  @override
  String get termsSection1Title => '1. सेवेचे स्वरूप व गैर-नियामक स्थिती';

  @override
  String get termsSection1Body =>
      'MyMoney हे वैयक्तिक वित्त ट्रॅकिंग, बजेटिंग आणि माहितीपूर्ण साधन आहे. हे बँक, NBFC, पेमेंट अ‍ॅग्रीगेटर, SEBI-नोंदणीकृत गुंतवणूक सल्लागार, ब्रोकर किंवा कर/कायदेशीर प्राधिकरण नाही.';

  @override
  String get termsSection2Title =>
      '2. कोणताही आर्थिक, गुंतवणूक, कर किंवा कायदेशीर सल्ला नाही';

  @override
  String get termsSection2Body =>
      'MyMoney मधील कोणतीही माहिती, सूचना, चार्ट, कॅल्क्युलेटर किंवा AI उत्तरे हा व्यावसायिक सल्ला नाही. कोणताही निर्णय घेण्यापूर्वी पात्र सल्लागाराचा सल्ला घ्या.';

  @override
  String get termsSection3Title =>
      '3. बाजार डेटा, कमोडिटी बेंचमार्क व बाह्य स्रोत';

  @override
  String get termsSection3Body =>
      'बाजार दर, चार्ट आणि कमोडिटी बेंचमार्क मोफत/सार्वजनिक तृतीय-पक्ष स्रोतांमधून घेतले जातात. त्यामध्ये विलंब, खंड किंवा त्रुटी असू शकतात.';

  @override
  String get termsSection4Title =>
      '4. स्टेटमेंट/CAS आयात, OCR स्कॅन व AI सहाय्यक';

  @override
  String get termsSection4Body =>
      'बँक स्टेटमेंट पार्सिंग (PDF/CSV), CAS आयात, OCR बिल स्कॅन, SMS ऑटो-डिटेक्ट आणि AI उत्तरे ही स्वयंचलित साधने आहेत. सर्व नोंदींची अधिकृत स्टेटमेंटशी पडताळणी करा.';

  @override
  String get termsSection5Title =>
      '5. RBI पेमेंट-संरक्षण व व्याज/नुकसानभरपाई अंदाजक';

  @override
  String get termsSection5Body =>
      'अयशस्वी पेमेंट वेळापत्रक आणि व्याज/भरपाई अंदाज केवळ माहितीसाठी आहेत. कृपया अधिकृत RBI परिपत्रके व बँक तक्रार चॅनेलद्वारे पडताळणी करा.';

  @override
  String get termsSection6Title =>
      '6. लोकल-फर्स्ट स्टोरेज (mymoney.db), क्लाउड सिंक व बॅकअप';

  @override
  String get termsSection6Body =>
      'MyMoney स्थानिक SQLite डेटाबेस (mymoney.db) वर चालते. ऐच्छिक क्लाउड सिंक तृतीय-पक्ष सेवेवर अवलंबून आहे. महत्त्वाच्या नोंदींचा स्वतंत्र बॅकअप ठेवा.';

  @override
  String get termsSection7Title =>
      '7. डिव्हाइस सुरक्षा, पासवर्ड व तृतीय-पक्ष सेवा';

  @override
  String get termsSection7Body =>
      'तुमचे डिव्हाइस, अ‍ॅप लॉक, पासवर्ड आणि बॅकअप सुरक्षित ठेवण्याची जबाबदारी तुमची आहे. बाह्य सेवांच्या उपलब्धतेवर MyMoney चे नियंत्रण नाही.';

  @override
  String get permissionNotificationsTitle => 'सूचना';

  @override
  String get permissionNotificationsRationale =>
      'बजेट मर्यादा, ऑटोपे डेबिट आणि उधारीच्या देय तारखांची वेळेवर सूचना मिळवा.';

  @override
  String get permissionSmsTitle => 'SMS / सूचना लिसनर';

  @override
  String get permissionSmsRationale =>
      'Android वरील UPI आणि बँक व्यवहारांच्या सूचना आपोआप ओळखा, जेणेकरून खर्चाची नोंद राहून जाणार नाही. प्रक्रिया पूर्णपणे डिव्हाइसवर होते.';

  @override
  String get permissionOverlayTitle => 'इतर ॲप्सवर दाखवा';

  @override
  String get permissionOverlayRationale =>
      'Android वर पेमेंट पूर्ण झाल्यानंतर लगेच झटपट नोंद करण्याचा हलका संकेत दाखवा.';

  @override
  String get permissionCameraTitle => 'कॅमेरा (बिल स्कॅन OCR)';

  @override
  String get permissionCameraRationale =>
      'कागदी पावत्या आणि चलने स्कॅन करून व्यापारी, एकूण रक्कम आणि तपशील मिळवा.';

  @override
  String get permissionLocationTitle => 'स्थान (प्रादेशिक डीफॉल्ट)';

  @override
  String get permissionLocationRationale =>
      'फक्त तुमची पसंतीची प्रादेशिक भाषा (इंग्रजी, हिंदी, मराठी) आणि डीफॉल्ट चलन सुचवण्यासाठी वापरले जाते. कधीही शेअर केले जात नाही.';

  @override
  String permissionStepProgress(int step, int total) {
    return 'टप्पा $step / $total';
  }

  @override
  String get permissionDontAskAgain => 'पुन्हा विचारू नका';

  @override
  String get permissionNotNow => 'आत्ता नको';

  @override
  String get permissionAllow => 'परवानगी द्या';

  @override
  String get newsBackTooltip => 'मागे';

  @override
  String get newsRefreshingTooltip => 'बातम्या रीफ्रेश होत आहेत';

  @override
  String get newsRefreshTooltip => 'बातम्या रीफ्रेश करा';

  @override
  String get newsFeedEnabledDescription =>
      'सायबर फसवणूक सूचना, घोटाळे, दैनंदिन वित्त आणि RBI अपडेट्स';

  @override
  String get newsFeedDisabledDescription =>
      'बंद · पार्श्वभूमीत बातम्या आणल्या जात नाहीत';

  @override
  String get newsFeedTurnedOff => 'वित्त बातम्या बंद आहेत';

  @override
  String get newsFeedTurnedOffDescription =>
      'संक्षिप्त भारतीय वित्त बातम्या पाहण्यासाठी हे कधीही सुरू करा.';

  @override
  String get newsTurnOnFeed => 'वित्त बातम्या सुरू करा';

  @override
  String get newsUnavailable =>
      'बातम्या तात्पुरत्या उपलब्ध नाहीत. कनेक्शन तपासून पुन्हा प्रयत्न करा.';

  @override
  String get newsRefreshShowingSaved =>
      'रीफ्रेश करता आले नाही. शेवटच्या जतन केलेल्या बातम्या दाखवत आहोत.';

  @override
  String get newsCouldNotOpenArticle => 'हा लेख उघडता आला नाही.';

  @override
  String get newsJustNow => 'आत्ताच';

  @override
  String newsMinutesAgo(int count) {
    return '$count मिनिटांपूर्वी';
  }

  @override
  String newsHoursAgo(int count) {
    return '$count तासांपूर्वी';
  }

  @override
  String newsDaysAgo(int count) {
    return '$count दिवसांपूर्वी';
  }

  @override
  String newsMonthsAgo(int count) {
    return '$count महिन्यांपूर्वी';
  }

  @override
  String get newsCategoryAll => 'सर्व';

  @override
  String get newsCategoryScamAlerts => 'फसवणूक सूचना';

  @override
  String get newsCategoryCyberCrime => 'सायबर गुन्हे';

  @override
  String get newsCategoryFinance => 'वित्त';

  @override
  String get newsCategoryRbiPolicy => 'RBI आणि धोरण';

  @override
  String get newsBadgeScamAlert => 'फसवणूक सूचना';

  @override
  String get newsBadgeCyber => 'सायबर';

  @override
  String newsUpdatedAt(String time) {
    return 'अपडेट: $time';
  }

  @override
  String get newsLoadingHeadlines => 'नवीनतम बातम्या लोड होत आहेत…';

  @override
  String get newsNoSavedHeadlines =>
      'अद्याप बातम्या जतन केलेल्या नाहीत. ऑनलाइन असताना रीफ्रेश करा.';

  @override
  String get newsNoCategoryHeadlines => 'या श्रेणीत अद्याप बातम्या नाहीत.';

  @override
  String get newsDisclaimer =>
      'बातमीच्या लिंक प्रकाशकाची साइट उघडतात. मथळे केवळ माहितीसाठी आहेत; गुंतवणूक सल्ला नाही.';

  @override
  String coinsWalletTooltip(int count) {
    return 'MyMoney कॉइन्स वॉलेट ($count कॉइन)';
  }

  @override
  String coinsWalletEarnDescription(int count) {
    return 'प्रत्येक वेगळे बिल स्कॅन केल्यावर +$count कॉइन मिळवा';
  }

  @override
  String get coinsWalletBalanceLabel => 'सध्याची शिल्लक';

  @override
  String coinsWalletBalance(int count) {
    return '$count कॉइन';
  }

  @override
  String coinsWalletRewardRate(int count) {
    return '+$count / बिल';
  }

  @override
  String get coinsWalletFutureRewardsNotice =>
      'रिवॉर्ड आणि रिडेम्प्शन पुढील अपडेट्समध्ये येतील — बिले स्कॅन करून कॉइन्स गोळा करत राहा!';

  @override
  String get coinsWalletHistoryTitle => 'कॉइन इतिहास';

  @override
  String coinsWalletNoCoinsYet(int count) {
    return 'अद्याप कॉइन्स नाहीत. पहिले +$count कॉइन मिळवण्यासाठी बिल स्कॅन करा!';
  }

  @override
  String get assistantClearChat => 'चॅट साफ करा';

  @override
  String get assistantInformationalNotice =>
      'ही माहिती केवळ मार्गदर्शनासाठी आहे—तुमच्या नोंदी पुन्हा तपासा. संक्षिप्त वित्त सारांश आणि तुमचा प्रश्न फक्त सर्व्हर सहाय्यक कॉन्फिगर असल्यास पाठवला जातो; अन्यथा उत्तरे स्थानिक विश्लेषक देतो.';

  @override
  String get assistantInputHint => 'तुमच्या जतन केलेल्या वित्ताबद्दल विचारा…';

  @override
  String get assistantSendMessage => 'संदेश पाठवा';

  @override
  String get assistantTermsAndRisk => 'अटी आणि जोखीम प्रकटीकरण';

  @override
  String get assistantWelcomeTitle => 'मी तुम्हाला कशी मदत करू?';

  @override
  String get assistantWelcomeDescription =>
      'तुमचे अलीकडील खर्च, मासिक एकूण, बजेट, शिल्लक किंवा पोर्टफोलिओ याबद्दल विचारा.';

  @override
  String get assistantLiveStatus => 'लाइव्ह AI';

  @override
  String get assistantLocalStatus => 'स्थानिक विश्लेषक';

  @override
  String get assistantLiveConnected => 'लाइव्ह AI शी जोडले आहे';

  @override
  String assistantLiveConnectedModel(String model) {
    return 'लाइव्ह AI शी जोडले आहे ($model)';
  }

  @override
  String get assistantLocalAnalyzerTooltip =>
      'डिव्हाइसवरील स्थानिक विश्लेषक वापरत आहे';

  @override
  String get assistantCopyReply => 'उत्तर कॉपी करा';

  @override
  String get assistantReplyCopied => 'उत्तर कॉपी केले';

  @override
  String get assistantPromptSpending => 'माझ्या खर्चाचे विश्लेषण करा';

  @override
  String get assistantPromptMonthlyBreakdown => 'माझा मासिक तपशील दाखवा';

  @override
  String get assistantPromptSavingsRate => 'माझा बचत दर तपासा';

  @override
  String get assistantPromptBudgetComparison =>
      'बजेट आणि प्रत्यक्ष खर्चाची तुलना करा';

  @override
  String get assistantPromptEmergencyRunway =>
      'आणीबाणीची बचत किती काळ पुरेल ते सांगा';

  @override
  String get assistantPromptUpcomingAutopays => 'आगामी ऑटोपे तपासा';

  @override
  String get assistantPromptRefunds => 'परतावे तपासा';

  @override
  String get assistantPromptMetalPrices => 'सोने, चांदी आणि तांब्याचे दर';

  @override
  String get assistantPromptSaveMore => 'मी अधिक बचत कशी करू?';

  @override
  String get assistantPromptPlanAmount => 'माझ्या ₹10 लाखांचे नियोजन करा';

  @override
  String get assistantThinking => 'विचार करत आहे';

  @override
  String get cardOffersHeading => 'कार्ड ऑफर्स आणि पॉइंट्स ऑप्टिमायझर';

  @override
  String get cardOffersDescription =>
      'सवलती, लाउंज सुविधा, शुल्कमाफी आणि रिवॉर्ड पॉइंट्ससाठी सर्वोत्तम रिडेम्प्शन पर्याय तपासा.';

  @override
  String get cardOffersCardLabel => 'तुमच्याकडे कोणते कार्ड आहे?';

  @override
  String get cardOffersCardHint => 'उदा. HDFC Regalia Gold, SBI Cashback';

  @override
  String get cardOffersPointsLabel => 'सध्याचे रिवॉर्ड पॉइंट्स (पर्यायी)';

  @override
  String get cardOffersPointsHint => 'उदा. 12500';

  @override
  String get cardOffersLookupLoading => 'लाइव्ह लाभ तपासत आहे…';

  @override
  String get cardOffersLookup => 'ऑफर्स आणि सर्वोत्तम रिडेम्प्शन शोधा';

  @override
  String get cardOffersSavedCards => 'तुमची जतन केलेली कार्डे';

  @override
  String get cardOffersDisclaimer =>
      'ऑफर्स आणि रिडेम्प्शन नियम बदलू शकतात — व्यवहारापूर्वी कार्ड देणाऱ्या बँकेकडून खात्री करा.';

  @override
  String get cardOffersWebGrounded => 'वेब स्रोतांवर आधारित';

  @override
  String get cardOffersLiveAi => 'लाइव्ह AI';

  @override
  String get cardOffersOfflineGuide => 'ऑफलाइन मार्गदर्शक';

  @override
  String get cardOffersHowToAvail => 'लाभ कसा घ्यावा';

  @override
  String get cardOffersSources => 'स्रोत';

  @override
  String get cardOffersInvalidCard => 'कार्डचे वैध नाव भरा.';

  @override
  String get studentOffersOpenSource => 'studentoffers.co उघडा';

  @override
  String get studentOffersHeading => 'निवडक विद्यार्थी सवलती';

  @override
  String studentOffersResultCount(int shown, int total) {
    return '$shown पैकी $total';
  }

  @override
  String studentOffersSnapshotNotice(String date) {
    return 'studentoffers.co वरील ऑफलाइन स्नॅपशॉट ($date). .edu / कॉलेज ईमेलने पात्रता तपासा.';
  }

  @override
  String get studentOffersSearchHint =>
      'GitHub, Notion, AI साधने, क्लाउड शोधा…';

  @override
  String get studentOffersClearSearch => 'शोध साफ करा';

  @override
  String studentOffersNoMatches(String query) {
    return '“$query” शी जुळणाऱ्या ऑफर्स नाहीत.';
  }

  @override
  String get studentOffersAllCategory => 'सर्व';

  @override
  String get studentOffersCategoryAi => 'AI आणि मशीन लर्निंग';

  @override
  String get studentOffersCategoryDeveloperTools => 'डेव्हलपर साधने';

  @override
  String get studentOffersCategoryDesign => 'डिझाइन आणि सर्जनशीलता';

  @override
  String get studentOffersCategoryEducation => 'शिक्षण आणि अध्ययन';

  @override
  String get studentOffersCategoryMedia => 'माध्यमे आणि मनोरंजन';

  @override
  String get studentOffersCategoryProductivity => 'उत्पादकता';

  @override
  String get studentOffersCategoryScience => 'विज्ञान आणि संशोधन';

  @override
  String get studentOffersCategorySecurity => 'सुरक्षा आणि गोपनीयता';

  @override
  String get studentOffersCategoryShopping => 'खरेदी आणि जीवनशैली';

  @override
  String get studentOffersCategoryMemberships => 'विद्यार्थी सदस्यत्वे';

  @override
  String get studentOffersCategoryTravel => 'प्रवास आणि वित्त';

  @override
  String get studentOffersGlobal => 'जागतिक';

  @override
  String get studentOffersLimitedCountries => 'निवडक देशांमध्ये';

  @override
  String get studentOffersLimitedUniversities => 'निवडक विद्यापीठांमध्ये';

  @override
  String get studentOffersGithubPack => 'GitHub पॅक';

  @override
  String get studentOffersHowToAvail => 'लाभ कसा घ्यावा';

  @override
  String get studentOffersEligibilityTitle => '1. पात्रतेच्या अटी';

  @override
  String get studentOffersStepsTitle => '2. लाभ मिळवण्याच्या पायऱ्या';

  @override
  String get studentOffersOfficialLink => 'अधिकृत ऑफर लिंक उघडा';

  @override
  String get studentOffersOpenOffer => 'ऑफर उघडा';

  @override
  String get studentOffersEligibilityGithub =>
      'GitHub Education वर वैध शाळा/कॉलेज ईमेल, विद्यार्थी ओळखपत्र किंवा प्रवेशपत्राद्वारे पडताळलेला 13 वर्षांवरील सक्रिय विद्यार्थी.';

  @override
  String get studentOffersEligibilityJio =>
      'भारतात पात्र प्रीपेड/पोस्टपेड योजनेवरील पात्र Jio 5G ग्राहक (बॅनर पात्रता MyJio ॲपमध्ये तपासा).';

  @override
  String get studentOffersEligibilityInternshala =>
      'सक्रिय Internshala खाते आणि वैध कॉलेज ओळखपत्र/विद्यार्थी ईमेल असलेला पडताळलेला भारतीय कॉलेज विद्यार्थी.';

  @override
  String get studentOffersEligibilityIndia =>
      'भारताचा रहिवासी किंवा मान्यताप्राप्त भारतीय विद्यापीठ/कॉलेजमधील विद्यार्थी. कॉलेज ओळखपत्र किंवा .edu/.ac.in ईमेल तयार ठेवा.';

  @override
  String get studentOffersEligibilitySheerId =>
      'कॉलेजचे नाव, ईमेल किंवा प्रवेशपुरावा वापरून SheerID द्वारे पडताळलेला नोंदणीकृत विद्यार्थी.';

  @override
  String studentOffersEligibilityLocation(String location) {
    return '$location येथे राहणारे पात्र विद्यार्थी, ज्यांच्याकडे वैध शाळा/विद्यापीठ ईमेल किंवा विद्यार्थी ओळखपत्र आहे.';
  }

  @override
  String get studentOffersEligibilityGeneral =>
      'वैध .edu/संस्थात्मक ईमेल किंवा मान्य विद्यार्थी पडताळणी (कॉलेज ओळखपत्र/प्रवेशपत्र) असलेला नोंदणीकृत विद्यार्थी.';

  @override
  String get studentOffersGithubStep =>
      'GitHub Education मध्ये साइन इन करून तुमचा GitHub Student Developer Pack सक्रिय असल्याची खात्री करा.';

  @override
  String studentOffersOpenLinkStep(String name) {
    return '$name चे विद्यार्थी ऑफर पेज उघडण्यासाठी खालील “अधिकृत ऑफर लिंक उघडा” वर टॅप करा.';
  }

  @override
  String studentOffersJioStep(String name) {
    return 'MyJio ॲपमध्ये तुमच्या Jio क्रमांकाने लॉग इन करा आणि $name चा लाभ बॅनर शोधा.';
  }

  @override
  String get studentOffersCreateAccountStep =>
      'तुमच्या संस्थात्मक (.edu/कॉलेज) ईमेलने खाते तयार करा किंवा साइन इन करा.';

  @override
  String studentOffersGithubUnlockStep(String name, String benefit) {
    return '$name वर तुमचे GitHub खाते अधिकृत करून हा लाभ आपोआप मिळवा: $benefit.';
  }

  @override
  String get studentOffersVerifyStep =>
      'विचारल्यास विद्यार्थी पडताळणी पूर्ण करा (ईमेल OTP, SheerID किंवा विद्यार्थी ओळखपत्र अपलोड).';

  @override
  String get studentOffersConfirmBenefitStep =>
      'पेमेंट पद्धत जोडण्यापूर्वी बिलिंग/खाते पेजवर सवलत किंवा क्रेडिट दिसत असल्याची खात्री करा.';

  @override
  String get studentOffersRenewalTip =>
      'नूतनीकरण आणि ऑटोपेचे नियम तपासा: प्रचार कालावधी संपण्यापूर्वी कॅलेंडर स्मरणपत्र ठेवा, जेणेकरून पूर्ण किंमत आपोआप आकारली जाणार नाही.';

  @override
  String studentOffersRegionTip(String location) {
    return 'हा लाभ काही प्रदेशांपुरता मर्यादित आहे ($location). दुसऱ्या देशातून किंवा VPN द्वारे पाहिल्यास उपलब्धता आणि किंमत बदलू शकते.';
  }

  @override
  String get studentOffersGeneralTip =>
      'कॉलेज डोमेन आपोआप ओळखले नाही तर विद्यार्थी ओळखपत्राची PDF/फोटो जवळ ठेवा. सूचना न देता ऑफर्स बदलू शकतात.';

  @override
  String cardOffersSavedCardPoints(String name, int points) {
    return '$name • $points पॉइंट्स';
  }

  @override
  String get cardOffersEligibilityTitle => '1. पात्रता आणि मर्यादा';

  @override
  String get cardOffersRedemptionSteps => '2. रिडेम्प्शनच्या पायऱ्या';

  @override
  String get cardOffersSearchOfficialBankPage => 'बँकेचे अधिकृत ऑफर पेज शोधा';

  @override
  String cardOffersOpenOfficialSource(String title) {
    return 'अधिकृत लिंक उघडा ($title)';
  }

  @override
  String get importBankStatementTitle => 'बँक स्टेटमेंट आयात करा';

  @override
  String get importBankStatementDescription =>
      '.pdf, .xlsx, .xls किंवा .csv बँक / UPI स्टेटमेंट निवडा.';

  @override
  String get importUploaded => 'अपलोड झाले';

  @override
  String get importDefaultStatementFilename => 'स्टेटमेंट';

  @override
  String get importReleaseOrTap => 'अपलोड करण्यासाठी सोडा किंवा टॅप करा';

  @override
  String get importDropOrBrowse =>
      'फाइल सोडा किंवा ब्राउझ करण्यासाठी टॅप करा (.pdf, .xlsx, .csv)';

  @override
  String get importCancel => 'रद्द करा';

  @override
  String get safeKeepingTitle => 'सुरक्षित ठेव';

  @override
  String get safeKeepingSubtitle =>
      'फक्त सुरक्षित ठेवण्यासाठी कुणाला दिलेले किंवा कुणाकडून घेतलेले पैसे; खर्च आणि कर्जापासून वेगळे.';

  @override
  String get safeKeepingSaved => 'सुरक्षित ठेव नोंद जतन केली.';

  @override
  String get safeKeepingDeleted => 'नोंद कचरापेटीत हलवली.';

  @override
  String get safeKeepingUndo => 'पूर्ववत करा';

  @override
  String get safeKeepingHistoryTitle => 'इतिहास';

  @override
  String get safeKeepingGivenOpenBalance =>
      'ठेवण्यासाठी दिले · परत मिळाले नाही';

  @override
  String get safeKeepingTakenOpenBalance => 'ठेवण्यासाठी घेतले · परत दिले नाही';

  @override
  String get safeKeepingNoEntries => 'अद्याप सुरक्षित ठेव नोंदी नाहीत.';

  @override
  String get safeKeepingAddEntry => 'नोंद जोडा';

  @override
  String get safeKeepingType => 'दिशा';

  @override
  String get safeKeepingGiven => 'ठेवण्यासाठी दिले';

  @override
  String get safeKeepingTaken => 'ठेवण्यासाठी घेतले';

  @override
  String get safeKeepingPerson => 'व्यक्ती';

  @override
  String get safeKeepingNameRequired => 'व्यक्तीचे नाव भरा.';

  @override
  String get safeKeepingAmount => 'रक्कम';

  @override
  String get safeKeepingAmountInvalid => 'शून्यापेक्षा जास्त रक्कम भरा.';

  @override
  String get safeKeepingNotes => 'टीप (ऐच्छिक)';

  @override
  String get safeKeepingSave => 'नोंद जतन करा';

  @override
  String get safeKeepingReturned => 'परत केले';

  @override
  String get safeKeepingOpen => 'अजून ठेवलेले';

  @override
  String get safeKeepingActions => 'नोंदीचे पर्याय';

  @override
  String get safeKeepingMarkReturned => 'परत केले असे चिन्हांकित करा';

  @override
  String get safeKeepingDelete => 'हटवा';

  @override
  String get gstToolsTitle => 'GST आणि बिले';

  @override
  String get gstToolsSubtitle =>
      'GSTIN रचना तपासा, करदाता नियम समजून घ्या, बिले स्कॅन करा आणि कॉइन्स पाहा.';

  @override
  String get gstCheckerTitle => 'GST करदाता जागरूकता';

  @override
  String get gstinInputLabel => 'GSTIN (15 अक्षरे)';

  @override
  String get gstinValidateButton => 'GSTIN तपासा';

  @override
  String get gstinIssueLength => 'GSTIN मध्ये नेमकी 15 अक्षरे असावीत.';

  @override
  String get gstinIssueFormat =>
      'GSTIN ची अक्षररचना आवश्यक नमुन्याशी जुळत नाही.';

  @override
  String get gstinIssueState => 'GSTIN चा राज्य कोड ओळखता आला नाही.';

  @override
  String get gstinIssuePan => 'GSTIN मधील PAN भाग अवैध आहे.';

  @override
  String get gstinIssueEntity => 'GSTIN चा घटक कोड अवैध आहे.';

  @override
  String get gstinIssueMarker => 'GSTIN चे नोंदणी चिन्ह अवैध आहे.';

  @override
  String get gstinIssueCheckDigit => 'GSTIN चा तपासणी अंक जुळत नाही.';

  @override
  String get gstinFormatValid => 'रचना आणि तपासणी अंक वैध आहेत';

  @override
  String gstinStateCodeDetails(String code, String state) {
    return 'राज्य कोड $code: $state. ही केवळ रचनेची तपासणी आहे—नोंदणीची स्थिती प्रमाणित होत नाही.';
  }

  @override
  String get gstinNoRegistrationLookup =>
      'रचना वैध असली तरी GST नोंदणी सक्रिय असल्याची खात्री होत नाही.';

  @override
  String get gstTaxpayerTypeLabel =>
      'करदाता प्रकार (GST प्रमाणपत्रावरून खात्री करा)';

  @override
  String get gstTypeUnknown => 'प्रमाणपत्रावरून निवडा';

  @override
  String get gstTypeRegular => 'नियमित';

  @override
  String get gstTypeComposition => 'कंपोझिशन';

  @override
  String get gstTypeOther => 'इतर / आकस्मिक / सूट';

  @override
  String get gstTypeUnknownGuidance =>
      'GST प्रमाणपत्रावर दिलेला नोंदणी प्रकार निवडा. इंटरनेट नसल्यास किंवा शंका असल्यास अधिकृत पोर्टलवर तपासा; केवळ GSTIN रचनेवरून स्थिती ठरवू नका.';

  @override
  String get gstTypeRegularGuidance =>
      'नियमित करदाते साधारणपणे करपात्र पुरवठ्यावर GST आकारतात आणि कर चलन देतात; सूट, मर्यादा व इतर अटी लागू होतात. रिव्हर्स चार्ज (RCM) मध्ये कराची जबाबदारी प्राप्तकर्त्यावर येऊ शकते.';

  @override
  String get gstTypeCompositionGuidance =>
      'पात्र कंपोझिशन करदाते योजनेनुसार लेव्ही भरतात; साधारणपणे GST वेगळा आकारू शकत नाहीत, बिल ऑफ सप्लाय देतात आणि इनपुट टॅक्स क्रेडिट घेऊ शकत नाहीत. सध्याच्या नियमांतील पात्रता व अपवाद तपासा.';

  @override
  String get gstTypeOtherGuidance =>
      'आकस्मिक करपात्र व्यक्तींना नोंदणी व कर भरणे आवश्यक असू शकते; सूटप्राप्त पुरवठा आणि इतर प्रकारांचे नियम वेगळे असतात. RCM मध्ये प्राप्तकर्ता जबाबदार असू शकतो—“इतर” म्हणजे नेहमी सूट किंवा शून्य कर नव्हे.';

  @override
  String get gstManualSelectionTitle => 'ऑफलाइन किंवा स्वतः तपासा';

  @override
  String get gstTaxCollectionTitle => 'कर आकारणी आणि दस्तऐवज मार्गदर्शन';

  @override
  String get gstOnlineLookupTitle => 'अधिकृत स्थिती तपासणी';

  @override
  String get gstOnlineLookupBody =>
      'अधिकृत शोधासाठी इंटरनेट किंवा CAPTCHA लागू शकतो. उपलब्ध नसल्यास GST प्रमाणपत्र तपासून वर योग्य करदाता प्रकार निवडा.';

  @override
  String get gstOpenOfficialSearch => 'अधिकृत करदाता शोध उघडा';

  @override
  String get gstReferencesTitle => 'अधिकृत संदर्भ आणि नियम';

  @override
  String get gstReferenceSearchTitle => 'GST पोर्टल: करदाता शोध';

  @override
  String get gstReferenceSearchBody =>
      'अधिकृत GST पोर्टलवरील सार्वजनिक नोंदणी तपशील पाहा; उपलब्धता आणि CAPTCHA बदलू शकतात.';

  @override
  String get gstReferenceRulesTitle => 'CBIC: GST कायदे, नियम आणि अधिसूचना';

  @override
  String get gstReferenceRulesBody =>
      'कर चलन, बिल ऑफ सप्लाय, कंपोझिशन, सूट आणि रिव्हर्स चार्जचे नियम अद्ययावत CBIC माहितीतून तपासा.';

  @override
  String get gstReferenceUpdatesTitle => 'GST पोर्टल: बातम्या आणि अद्यतने';

  @override
  String get gstReferenceUpdatesBody =>
      'बदलांसाठी अधिकृत घोषणा पाहा; हे ॲप थेट करदाता स्थिती मिळवत किंवा प्रमाणित करत नाही.';

  @override
  String get gstDisclaimer =>
      'केवळ जागरूकतेसाठी—हा कायदेशीर किंवा कर सल्ला नाही. GST उपचार नोंदणी स्थिती, पुरवठा, ठिकाण, मर्यादा, सूट आणि सध्याच्या नियमांवर अवलंबून असतो; पात्र तज्ज्ञ किंवा संबंधित प्राधिकरणाचा सल्ला घ्या.';

  @override
  String get gstScanBillAction => 'बिल स्कॅन करा';

  @override
  String get gstOpenCoinsAction => 'कॉइन वॉलेट';

  @override
  String get gstLinkUnavailable => 'संदर्भ लिंक उघडता आली नाही.';

  @override
  String get billScanChooseSource => 'बिल जोडण्याचा मार्ग निवडा';

  @override
  String get billScanCamera => 'फोटो काढा';

  @override
  String get billScanGallery => 'फोटोमधून निवडा';

  @override
  String get billScanFiles => 'पावतीचा फोटो किंवा PDF निवडा';

  @override
  String get billScanGstinLabel => 'GSTIN (ऐच्छिक)';

  @override
  String get billScanInvoiceNumberLabel => 'इनव्हॉइस / बिल क्रमांक (ऐच्छिक)';

  @override
  String get coinsWalletDuplicateBillTag => 'डुप्लिकेट बिल';

  @override
  String get coinsWalletZeroCoins => '0 कॉइन्स';

  @override
  String get editProfilePhotoLabel => 'फोटो बदला';

  @override
  String get changeProfilePhoto => 'प्रोफाइल फोटो निवडा';

  @override
  String get removeProfilePhoto => 'फोटो काढा';

  @override
  String get profilePhotoUpdated => 'प्रोफाइल फोटो अपडेट झाला.';

  @override
  String get profilePhotoRemoved => 'प्रोफाइल फोटो काढला.';

  @override
  String get profilePhotoTooLarge => 'कृपया 2 MB पेक्षा लहान फोटो निवडा.';

  @override
  String get profilePhotoPickFailed => 'निवडलेला फोटो लोड करता आला नाही.';

  @override
  String indicatorWarmingUp(int count) {
    return 'डेटा तयार होत आहे ($count बार)';
  }

  @override
  String indicatorNeedBars(int requiredCount) {
    return 'किमान $requiredCount बार आवश्यक';
  }

  @override
  String get safeKeepingUpdated => 'ठेव नोंद अपडेट झाली.';

  @override
  String get safeKeepingEditEntry => 'नोंद संपादित करा';

  @override
  String get safeKeepingReopenEntry => 'खुली म्हणून चिन्हांकित करा';

  @override
  String get dateLabel => 'तारीख';

  @override
  String get deleteLabel => 'हटवा';

  @override
  String get principalAmountShort => 'मुद्दल';

  @override
  String get interestRateShort => 'व्याजदर';

  @override
  String get finalAmountShort => 'अंतिम रक्कम';

  @override
  String get zeroPercentSafekeeping => '0% (ठेव)';

  @override
  String get zeroPercentNoInterest => '0% (व्याज नाही)';

  @override
  String get lendingAddEntryTitle => 'उधार देणे / घेणे जोडा';

  @override
  String get lendingEditEntryTitle => 'उधार नोंद संपादित करा';

  @override
  String get startDateLabel => 'सुरुवातीची तारीख';

  @override
  String get optionalDueDateLabel => 'ऐच्छिक देय तारीख';

  @override
  String get dueDateShortLabel => 'देय';

  @override
  String get remindBeforeDueDateLabel => 'देय तारखेपूर्वी आठवण करून द्या:';

  @override
  String lendingReminderDaysChip(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days दिवस',
      one: '1 दिवस',
    );
    return '$_temp0';
  }

  @override
  String get simpleShort => 'सरळ';

  @override
  String get compoundShort => 'चक्रवाढ';

  @override
  String get lentShort => 'दिलेले';

  @override
  String get borrowedShort => 'घेतलेले';

  @override
  String get borrowedLoansShort => 'घेतलेले / कर्जे';

  @override
  String get settledLabel => 'निकाली काढलेले';

  @override
  String lendingRemindBeforeDays(int days) {
    return '$days दिवस आधी आठवण';
  }

  @override
  String get reopenLabel => 'पुन्हा उघडा';

  @override
  String get markSettledLabel => 'पूर्ण झाले चिन्हांकित करा';

  @override
  String get individualsTitle => 'वैयक्तिक खाती';

  @override
  String get individualsSubtitle =>
      'उधार, कर्ज आणि ठेव यामधील प्रति-व्यक्ती निव्वळ शिल्लक';

  @override
  String get individualsSearchHint => 'व्यक्तीच्या नावाने शोधा...';

  @override
  String get individualsEmptyTitle => 'अद्याप वैयक्तिक शिल्लक नाही';

  @override
  String get individualsEmptySubtitle =>
      'प्रत्येक व्यक्तीचा निव्वळ हिशेब पाहण्यासाठी उधार किंवा ठेव नोंदी जोडा.';

  @override
  String individualsEntrySummary(int lendingCount, int safekeepingCount) {
    return '$lendingCount उधार · $safekeepingCount ठेव';
  }

  @override
  String get toReceiveLabel => 'येणे बाकी';

  @override
  String get toPayLabel => 'देणे बाकी';

  @override
  String get netPositionLabel => 'निव्वळ स्थिती';

  @override
  String get obligationsCommitmentsTitle => 'उधार, कर्जे आणि ठेव';

  @override
  String get householdEditGroupDialogTitle => 'गट संपादित करा';

  @override
  String get householdGroupCreated => 'गट तयार झाला.';

  @override
  String get householdGroupUpdated => 'गट अपडेट झाला.';

  @override
  String get householdDeleteGroupTitle => 'गट हटवा';

  @override
  String householdDeleteGroupConfirm(String name) {
    return '\"$name\" आणि त्यातील सर्व विभाजन शिल्लक हटवायची का? आपण लगेच पूर्ववत करू शकता.';
  }

  @override
  String householdGroupDeleted(String name) {
    return '\"$name\" हटवले.';
  }

  @override
  String get gstConstitutionIndividual => 'वैयक्तिक / प्रोप्रायटरशिप';

  @override
  String get gstConstitutionCompany => 'कंपनी (प्रा. लि. / पब्लिक लि.)';

  @override
  String get gstConstitutionHuf => 'हिंदू अविभक्त कुटुंब (HUF)';

  @override
  String get gstConstitutionPartnership => 'भागीदारी संस्था / LLP';

  @override
  String get gstConstitutionAop => 'व्यक्तींचा संघ (AOP)';

  @override
  String get gstConstitutionTrust => 'ट्रस्ट';

  @override
  String get gstConstitutionBoi => 'व्यक्तींची संस्था (BOI)';

  @override
  String get gstConstitutionLocalAuthority => 'स्थानिक प्राधिकरण';

  @override
  String get gstConstitutionArtificialJuridical => 'कृत्रिम कायदेशीर व्यक्ती';

  @override
  String get gstConstitutionGovernment => 'सरकारी विभाग / PSU';

  @override
  String get gstConstitutionOther => 'इतर नोंदणीकृत संस्था';

  @override
  String get gstAutoDerivedTitle => 'स्वयंचलित करदाता वर्गीकरण आणि नियम';

  @override
  String get gstAutoDerivedDefaultBody =>
      'राज्य कार्यक्षेत्र, एम्बेडेड PAN, व्यवसाय प्रकार आणि नोंदणी क्रमांक स्वयंचलित मिळवण्यासाठी वर 15-अंकी GSTIN प्रविष्ट करा. नियमित विरुद्ध कंपोझिशन योजना स्थिती अधिकृत GSTN नोंदणीवर असते (बिलाच्या शीर्षकावरून तपासा: Tax Invoice = नियमित; Bill of Supply = कंपोझिशन).';

  @override
  String gstAutoDerivedValidBody(String pan, int regCount, String stateName) {
    return 'GSTIN वरून स्वयंचलित प्राप्त: PAN $pan · $stateName मधील नोंदणी #$regCount. टीप: GSTIN रचना व्यवसाय प्रकार व राज्य दर्शवते; थेट योजना (नियमित/कंपोझिशन) व सक्रिय स्थिती GSTN किंवा विक्रेत्याच्या बिलावरून तपासा.';
  }

  @override
  String get gstFieldGstin => 'GSTIN';

  @override
  String get gstFieldLegalName => 'कायदेशीर नाव';

  @override
  String get gstFieldTradeName => 'व्यावसायिक नाव';

  @override
  String get gstFieldRegistrationDate => 'नोंदणी / प्रभावी तारीख';

  @override
  String get gstFieldConstitution => 'व्यवसायाची रचना';

  @override
  String get gstFieldGstinStatus => 'GSTIN स्थिती';

  @override
  String get gstFieldTaxpayerType => 'करदाता प्रकार';

  @override
  String get gstFieldJurisdictionState => 'कार्यक्षेत्र / राज्य';

  @override
  String get gstFieldPrincipalPlace => 'मुख्य व्यवसाय ठिकाण';

  @override
  String get gstFieldAadhaarKyc => 'आधार / ई-KYC स्थिती';

  @override
  String get gstFieldCoreActivity => 'मुख्य उपक्रम';

  @override
  String get gstFieldPanAndRegCount => 'PAN आणि नोंदणी क्र.';

  @override
  String get gstPendingInput => 'वर 15-अंकी GSTIN प्रविष्ट करा';

  @override
  String get gstPendingValidGstin => 'वैध GSTIN ची प्रतीक्षा';

  @override
  String get gstLivePortalRequiredNote =>
      'अधिकृत GSTN तपासणी आवश्यक (CAPTCHA संरक्षित)';

  @override
  String get gstStatusNotChecked => 'अद्याप तपासले नाही';

  @override
  String get gstStatusChecksumValid =>
      'स्वरुप व Mod-36 चेकसम वैध (थेट स्थिती GSTN वर तपासा)';

  @override
  String get gstTaxpayerAutoClassificationValue =>
      'नियमित / कंपोझिशन (Tax Invoice विरुद्ध Bill of Supply किंवा GSTN वर तपासा)';

  @override
  String get gstTaxpayerDefaultClassificationValue =>
      'नियमित / कंपोझिशन / तात्पुरता / SEZ (GSTN किंवा बिलावरून तपासा)';

  @override
  String gstPrincipalPlaceDerived(String stateName) {
    return 'राज्य: $stateName (संपूर्ण पत्ता अधिकृत GSTN वर)';
  }

  @override
  String get gstTrySampleLabel => 'नमुना तपासा';

  @override
  String get gstSummaryTableTitle => 'GST करदाता सारांश तक्ता';

  @override
  String get gstInAppDocsTitle => 'ॲप-मधील GST संदर्भ मार्गदर्शक';

  @override
  String get gstDocAnatomyTitle => '15-अंकी GSTIN रचना आणि चेकसम';

  @override
  String get gstDocAnatomySubtitle =>
      'राज्य कोड, PAN संस्था अक्षर, नोंदणी क्रम आणि Mod-36 तपासणी अंक समजून घ्या.';

  @override
  String get gstDocAnatomySec1Heading => '15-अंकी GSTIN कसा तयार होतो';

  @override
  String get gstDocAnatomySec1Body =>
      '• अंक 1–2: राज्य/केंद्रशासित प्रदेश कोड (उदा. 27 = महाराष्ट्र, 29 = कर्नाटक, 07 = दिल्ली).\n• अक्षरे 3–12: व्यवसाय किंवा मालकाचा 10-अंकी PAN.\n• अक्षर 13: त्या राज्यातील नोंदणी क्रमांक (1–9, नंतर A–Z).\n• अक्षर 14: डीफॉल्ट \'Z\'.\n• अक्षर 15: पहिल्या 14 अक्षरांवरून मोजलेला Mod-36 चेकसम.';

  @override
  String get gstDocAnatomySec2Heading =>
      'PAN च्या चौथ्या अक्षरावरून व्यवसाय प्रकार';

  @override
  String get gstDocAnatomySec2Body =>
      'P = वैयक्तिक/प्रोप्रायटर · C = कंपनी · F = भागीदारी/LLP · H = HUF · A = AOP · T = ट्रस्ट · B = BOI · L = स्थानिक प्राधिकरण · G = सरकार · J = कृत्रिम कायदेशीर व्यक्ती.';

  @override
  String get gstDocSchemesTitle => 'नियमित विरुद्ध कंपोझिशन करदाता नियम';

  @override
  String get gstDocSchemesSubtitle =>
      'Tax Invoice विरुद्ध Bill of Supply, इनपुट टॅक्स क्रेडिट आणि कर आकारणी नियमांची तुलना.';

  @override
  String get gstDocInvoiceChecklistTitle => 'ग्राहक बिल आणि कर पडताळणी यादी';

  @override
  String get gstDocInvoiceChecklistSubtitle =>
      'CGST + SGST विरुद्ध IGST, इनव्हॉइस क्रमांक आणि कंपोझिशन बिलिंग चुका ओळखा.';

  @override
  String get gstDocChecklistSec1Heading =>
      'वैध नियमित GST Tax Invoice मध्ये काय असावे';

  @override
  String get gstDocChecklistSec1Body =>
      '• शीर्षकावर स्पष्टपणे \'Tax Invoice\' लिहिलेले असावे.\n• विक्रेत्याचा 15-अंकी GSTIN, कायदेशीर/व्यावसायिक नाव आणि क्रमिक इनव्हॉइस क्रमांक.\n• करपात्र रक्कम आणि CGST + SGST (राज्यांतर्गत) किंवा IGST (आंतर-राज्य) विभाजन.\n• लागू असल्यास HSN (वस्तू) किंवा SAC (सेवा) कोड.';

  @override
  String get gstDocChecklistSec2Heading => 'कंपोझिशन डीलर धोक्याचे संकेत';

  @override
  String get gstDocChecklistSec2Body =>
      '• कंपोझिशन करदात्यांनी \'Tax Invoice\' नाही तर \'Bill of Supply\' देणे बंधनकारक आहे.\n• बिलावर \'Composition taxable person, not eligible to collect tax on supplies\' असा उल्लेख असावा.\n• ते बिलावर वेगळा GST टक्का आकारू शकत नाहीत.';

  @override
  String get gstOptionalPortalNote =>
      'ऐच्छिक बाह्य तपासणी: केवळ जेव्हा आपल्याला अधिकृत CAPTCHA-संरक्षित GST पोर्टलवरून थेट GSTN तपशील (कायदेशीर नाव, व्यावसायिक नाव, नोंदणी तारीख, सक्रिय स्थिती, पत्ता, ई-KYC, मुख्य उपक्रम) हवा असेल तेव्हाच आवश्यक.';

  @override
  String get gstScanBillHeadline => 'GSTIN आपोआप भरण्यासाठी बिल स्कॅन करा';

  @override
  String get gstScanBillPrimaryHint =>
      'पावती किंवा PDF मधून 15-अक्षरी GSTIN ओळखा आणि लगेच GST तपासणी चालवा.';

  @override
  String get gstTradeNameInputLabel => 'व्यापार / विक्रेत्याचे नाव (ऐच्छिक)';

  @override
  String get gstTradeNameInputHint =>
      'स्कॅन केलेल्या बिलातून भरले जाते किंवा स्वतः लिहा';

  @override
  String gstScannedBillSummary(String merchant, String gstin) {
    return 'स्कॅन केलेले बिल: $merchant · GSTIN $gstin';
  }

  @override
  String gstScannedBillNoGstin(String merchant) {
    return 'बिल स्कॅन झाले ($merchant), पण वैध 15-अक्षरी GSTIN सापडले नाही. तपासण्यासाठी खाली प्रविष्ट करा.';
  }

  @override
  String get gstFieldInvoiceNumber => 'चलन / बिल क्रमांक';

  @override
  String gstFromScannedBillTag(String value) {
    return '$value (स्कॅन केलेल्या बिलातून)';
  }

  @override
  String gstUserEnteredTag(String value) {
    return '$value (आपण प्रविष्ट केलेले)';
  }

  @override
  String get overviewLoadError => 'तुमचा आर्थिक डेटा लोड करता आला नाही.';

  @override
  String lendingLogRepaymentTitle(String name) {
    return 'परतफेड नोंदवा • $name';
  }

  @override
  String lendingRemainingBalanceLabel(String amount) {
    return 'शिल्लक रक्कम: $amount';
  }

  @override
  String get billAttachedTitle => 'जोडलेले बिल';

  @override
  String get billClosePreviewTooltip => 'पूर्वावलोकन बंद करा';

  @override
  String billPdfSavedSize(String size) {
    return 'PDF बिल सुरक्षितपणे जतन केले ($size KB).';
  }

  @override
  String get billPdfAttached => 'या व्यवहाराशी PDF बिल जोडलेले आहे.';

  @override
  String get billImageUnavailable => 'बिल प्रतिमा पूर्वावलोकन उपलब्ध नाही.';

  @override
  String get billEnterMerchantOrTitle =>
      'कृपया व्यापारी किंवा शीर्षक प्रविष्ट करा.';

  @override
  String get billEnterValidTotal => 'वैध एकूण रक्कम (₹) प्रविष्ट करा.';

  @override
  String billSaveFailed(String error) {
    return 'बिल जतन करता आले नाही: $error';
  }

  @override
  String get exportAnalysisReport => 'विश्लेषण अहवाल';

  @override
  String get exportCompleteExport => 'संपूर्ण निर्यात';

  @override
  String get exportDateRange => 'तारीख श्रेणी';

  @override
  String get exportChangeLabel => 'बदला';

  @override
  String exportFailedError(String error) {
    return 'निर्यात अयशस्वी: $error';
  }

  @override
  String get splitAddLine => 'ओळ जोडा';

  @override
  String get splitSaveSplits => 'विभाजन जतन करा';

  @override
  String get casPasswordTitle => 'CAS PDF पासवर्ड (ऐच्छिक)';

  @override
  String get casPasswordLabel =>
      'एनक्रिप्ट केलेले असल्यास PDF पासवर्ड प्रविष्ट करा';

  @override
  String get casSkipLabel => 'वगळा';

  @override
  String get refundModeStandardLabel => 'सामान्य';

  @override
  String get refundModeRbiLabel => 'RBI संरक्षण';

  @override
  String get refundModeSettingsTitle => 'परतावा ट्रॅकिंग मोड';

  @override
  String get refundModeSettingsSubtitle =>
      'सामान्य ट्रॅकिंग आणि RBI संरक्षण (T+1/T+5 मुदत व ₹100/दिवस अंदाज) दरम्यान बदला';

  @override
  String get refundModeStandardSubtitle =>
      'सामान्य परतावा ट्रॅकिंग कार्यप्रवाह';

  @override
  String get refundModeRbiSubtitle =>
      'स्वयंचलित मुदत व विलंब भरपाई (RBI/DPSS/2026-27/484)';

  @override
  String get rbiTxTypeLabel => 'व्यवहाराचा प्रकार (RBI मुदत)';

  @override
  String get rbiTxTypeNone => 'नमूद नाही (RBI मुदत वगळा)';

  @override
  String get rbiTxTypeUpiP2p => 'UPI P2P ट्रान्सफर (T+1)';

  @override
  String get rbiTxTypeImps => 'IMPS ट्रान्सफर (T+1)';

  @override
  String get rbiTxTypeCardToCard => 'कार्ड-टू-कार्ड ट्रान्सफर (T+1)';

  @override
  String get rbiTxTypeUpiMerchant => 'UPI मर्चंट पेमेंट (T+5)';

  @override
  String get rbiTxTypeAtmCash => 'ATM रोख काढणे (T+5)';

  @override
  String get rbiTxTypeCardPosEcom => 'कार्ड PoS / ई-कॉमर्स (T+5)';

  @override
  String get rbiGroupT1 => 'T + 1 कॅलेंडर दिवसाची मुदत';

  @override
  String get rbiGroupT5 => 'T + 5 कॅलेंडर दिवसांची मुदत';

  @override
  String get rbiDueDateLabel => 'RBI देय तारीख';

  @override
  String rbiDeadlineDaysLabel(int days) {
    return 'T+$days मुदत';
  }

  @override
  String get rbiStatusWithinDeadline => 'मुदतीत';

  @override
  String get rbiStatusOverdue => 'विलंबित / थकीत';

  @override
  String get rbiStatusRefundedOnTime => 'परतावा मिळाला • वेळेवर';

  @override
  String rbiStatusRefundedLate(int days) {
    return 'परतावा मिळाला • $days दिवस उशिरा';
  }

  @override
  String get rbiDueToday => 'आज देय';

  @override
  String get rbiDueTomorrow => 'उद्या देय';

  @override
  String rbiDaysLeft(int days) {
    return '$days दिवस बाकी';
  }

  @override
  String rbiDaysOverdueCount(int days) {
    return '$days दिवस थकीत';
  }

  @override
  String get rbiEstCompensationLabel => 'अंदाजित RBI भरपाई';

  @override
  String rbiEstCompensationValue(String amount, int days) {
    return '$amount ($days दिवस × ₹100)';
  }

  @override
  String rbiDisclaimerNote(int days) {
    return 'RBI निर्देश 2026 अंतर्गत अंदाजित (T+$days नंतर ₹100/दिवस). प्रत्यक्ष जमा रक्कम बँकेची पात्रता व देशांतर्गत व्यवहार नियमांवर अवलंबून असते.';
  }

  @override
  String get rbiSummaryTitle => 'RBI संरक्षण आढावा';

  @override
  String get rbiSummarySubtitle =>
      'RBI/DPSS/2026-27/484 • 24 डिसेंबर 2026 पासून लागू';

  @override
  String get rbiSummaryTotalComp => 'अंदाजित भरपाई';

  @override
  String get rbiSummaryOverdue => 'थकीत प्रकरणे';

  @override
  String get rbiSummaryWithinDeadline => 'मुदतीत';

  @override
  String get rbiSummaryLateSettled => 'उशिरा निपटारा';

  @override
  String get rbiUntaggedHint =>
      'T+1 / T+5 मुदत ट्रॅकिंगसाठी व्यवहाराचा प्रकार निवडण्याकरिता नोंद संपादित करा.';

  @override
  String rbiUntaggedCount(int count) {
    return '$count व्यवहाराचा प्रकार नसलेल्या';
  }

  @override
  String get userManualTitle => 'वापरकर्ता पुस्तिका';

  @override
  String get userManualSubtitle =>
      'MyMoney च्या प्रत्येक वैशिष्ट्याचे सविस्तर टप्प्याटप्प्याने मार्गदर्शन';

  @override
  String get userManualSearchHint => 'विषय, नियम, सूत्रे किंवा टिपा शोधा...';

  @override
  String get userManualClearSearch => 'शोध साफ करा';

  @override
  String get userManualExpandAll => 'सर्व उघडा';

  @override
  String get userManualCollapseAll => 'सर्व बंद करा';

  @override
  String get userManualNoMatches => 'तुमच्या शोधाशी कोणताही विभाग जुळत नाही.';

  @override
  String get userManualClearFilters => 'शोध व फिल्टर साफ करा';

  @override
  String get userManualFooter =>
      'MyMoney वापरकर्ता पुस्तिका • लोकल-फर्स्ट वैयक्तिक वित्त मार्गदर्शक';

  @override
  String get exportReportTypeLabel => 'अहवाल प्रकार';

  @override
  String get exportReportRegularTitle => 'नियमित अहवाल';

  @override
  String get exportReportRegularSubtitle =>
      'निवडता येणाऱ्या विभागांसह विद्यमान MyMoney निर्यात';

  @override
  String get exportReportCaTitle => 'CA अहवाल';

  @override
  String get exportReportCaSubtitle =>
      'चार्टर्ड अकाउंटंट पुनरावलोकनासाठी अनुसूची, ट्रान्सफर जुळणी व ऑडिट चेकलिस्ट';

  @override
  String get exportFormatLabel => 'निर्यात स्वरूप';

  @override
  String get exportFormatTxt => 'मजकूर (.txt)';

  @override
  String get exportSaveDestinationNote =>
      'फाइल कुठे सेव्ह करायची हे तुम्ही सिस्टम सेव्ह डायलॉगमध्ये निवडाल.';

  @override
  String get exportCaDisclaimerShort =>
      'टीप: हा अहवाल CA पुनरावलोकनासाठी लेजर डेटा व्यवस्थित करतो; औपचारिक ऑडिट, कर विवरणपत्र किंवा CA/SEBI प्रमाणनाचा पर्याय नाही.';

  @override
  String get exportCaSchedulesTitle => 'समाविष्ट CA अनुसूची';

  @override
  String get exportCaSchedulesList =>
      'कार्यकारी सारांश • रोख/कार्ड/UPI शिल्लक • वर्गीकृत लेजर • ट्रान्सफर जुळणी • GSTIN व बिल स्कॅन • परतावा व RBI स्थिती • उसने, सुरक्षित रक्कम व ऑटोपे • ऑडिट चेकलिस्ट';

  @override
  String get themeLiquidGlassTitle => 'लिक्विड ग्लास / अर्धपारदर्शक';

  @override
  String get themeLiquidGlassSubtitle =>
      'सौम्य फ्रॉस्टेड ब्लर, नाजूक कडा आणि स्पष्ट कॉन्ट्रास्ट (स्मूथ फॉलबॅकसह)';

  @override
  String get authSignInWithPasskey => 'पासकीने साइन इन करा';

  @override
  String get updateAvailableTitle => 'नवीन अपडेट उपलब्ध आहे';

  @override
  String updateAvailableMessage(String latestVersion, String currentVersion) {
    return 'MyMoney ची नवीन आवृत्ती ($latestVersion) उपलब्ध आहे. तुम्ही सध्या $currentVersion वापरत आहात. तुम्हाला आत्ता अपडेट करायचे आहे का?';
  }

  @override
  String updateBannerSubtitle(String latestVersion) {
    return 'आवृत्ती $latestVersion GitHub Releases वर तयार आहे.';
  }

  @override
  String get updateNow => 'आत्ता अपडेट करा';

  @override
  String get updateLater => 'नंतर';

  @override
  String get updateDontShowAgain => 'पुन्हा दाखवू नका';

  @override
  String get termsQuickJumpLabel => 'विभागावर जा';

  @override
  String get termsAcceptanceFooter =>
      'MyMoney चा वापर सुरू ठेवून तुम्ही पुष्टी करता की तुम्ही हे नियम व अटी वाचल्या व समजल्या आहेत आणि MyMoney हे वैयक्तिक ट्रॅकिंग साधन आहे, नियामक वित्तीय संस्था नाही.';

  @override
  String get termsSection8Title => '8. स्वीकारार्ह वापर व प्रतिबंधित गैरवापर';

  @override
  String get termsSection8Body =>
      'अ‍ॅपचा वापर फक्त कायदेशीर वैयक्तिक किंवा अधिकृत घरगुती नोंदींसाठी करा. रिव्हर्स इंजिनिअरिंग, अनधिकृत डेटा अपलोड किंवा सुरक्षा बायपास निषिद्ध आहे.';

  @override
  String get termsSection9Title => '9. बौद्धिक संपदा व परवाना';

  @override
  String get termsSection9Body =>
      'MyMoney ब्रँड, लोगो, डिझाइन आणि कोड बौद्धिक संपदा कायद्यांद्वारे संरक्षित आहेत. तुम्ही नोंदवलेला डेटा तुमचाच राहतो.';

  @override
  String get termsSection10Title => '10. अस्वीकरण व दायित्वाची मर्यादा';

  @override
  String get termsSection10Body =>
      'MyMoney \'जसे आहे तसे\' दिले जाते. लागू कायद्याच्या कमाल मर्यादेपर्यंत MyMoney आणि त्याचे डेव्हलपर्स कोणत्याही आर्थिक किंवा डेटा हानीसाठी जबाबदार राहणार नाहीत.';

  @override
  String get termsSection11Title => '11. नुकसानभरपाई, निलंबन व समाप्ती';

  @override
  String get termsSection11Body =>
      'गैरवापर किंवा अटींच्या उल्लंघनामुळे उद्भवलेल्या दाव्यांबाबत तुम्ही MyMoney ला नुकसानभरपाई देण्यास सहमत आहात. तुम्ही कधीही वापर थांबवून डेटा हटवू शकता.';

  @override
  String get termsSection12Title =>
      '12. लागू कायदा, कार्यक्षेत्र (भारत) आणि अद्यतने';

  @override
  String get termsSection12Body =>
      'हे नियम भारताच्या कायद्यांनुसार लागू आहेत आणि कोणतेही वाद भारतातील सक्षम न्यायालयांच्या अखत्यारीत येतील. या अटी वेळोवेळी अद्यतनित केल्या जाऊ शकतात.';

  @override
  String get fontScaleTitle => 'फॉन्ट आकार';

  @override
  String get fontScaleSubtitle =>
      'संपूर्ण अ‍ॅपमधील मजकुराचा आकार तुमच्या सोयीनुसार बदला.';

  @override
  String get fontScaleCompact => 'लहान';

  @override
  String get fontScaleNormal => 'डिफॉल्ट';

  @override
  String get fontScaleLarge => 'मोठा';

  @override
  String get fontScaleExtraLarge => 'अतिरिक्त मोठा';

  @override
  String get fontScalePreviewText =>
      'नमुना शिल्लक: ₹48,250 · रोख + कार्ड + UPI';

  @override
  String get launcherViewToggleTitle => 'लाँचर व्ह्यू';

  @override
  String get launcherViewToggleSubtitle =>
      'डीफॉल्ट होम व्ह्यू: स्वच्छ श्रेणी टाइल्स आणि झटपट शोध (नॉर्मल व्ह्यूसाठी बंद करा).';

  @override
  String get launcherViewTitle => 'लाँचर व्ह्यू';

  @override
  String get launcherViewSubtitle =>
      'कोणत्याही MyMoney वैशिष्ट्याकडे, टूलकडे किंवा सेटिंगकडे थेट जा.';

  @override
  String get launcherSwitchToNormalView => 'नॉर्मल व्ह्यू';

  @override
  String get launcherSearchHint =>
      'वैशिष्ट्ये, टूल्स, रिपोर्ट्स, सेटिंग्ज शोधा…';

  @override
  String get launcherNoResults => 'जुळणारी वैशिष्ट्ये आढळली नाहीत.';

  @override
  String get launcherCategoryAll => 'सर्व';

  @override
  String get launcherCategoryCore => 'मुख्य व लेजर';

  @override
  String get launcherCategoryPlanning => 'नियोजन व विश्लेषण';

  @override
  String get launcherCategoryInvestments => 'गुंतवणूक व बाजार';

  @override
  String get launcherCategoryImportExport => 'आयात';

  @override
  String get launcherCategoryUtilities => 'उपयुक्तता व सिंक';

  @override
  String get launcherCategorySettings => 'सेटिंग्ज व मदत';

  @override
  String get launcherItemOverviewSub => 'डॅशबोर्ड सारांश आणि शिल्लक';

  @override
  String get launcherItemTransactionsSub => 'पूर्ण लेजर व फिल्टर्स';

  @override
  String get launcherItemAnalysisSub => 'चार्ट आणि खर्च विश्लेषण';

  @override
  String get launcherItemInvestmentsSub => 'होल्डिंग्ज, खरेदी आणि विक्री';

  @override
  String get launcherItemNewsSub => 'बाजार बातम्या';

  @override
  String get launcherItemThemeSub => 'डार्क मोड, फॉन्ट आकार व ग्लास';

  @override
  String get launcherItemMoreSub => 'पूर्ण मेनू, मॅन्युअल व प्रोफाईल';

  @override
  String get launcherItemTermsSub => 'कायदेशीर अटी आणि अस्वीकरण';

  @override
  String get widgetQuickExpenseLabel => 'त्वरित खर्च';

  @override
  String get widgetQuickIncomeLabel => 'त्वरित उत्पन्न';

  @override
  String get widgetQuickTransferLabel => 'त्वरित ट्रान्सफर';

  @override
  String get widgetQuickCalculatorLabel => 'कॅल्क्युलेटर';

  @override
  String get widgetBudgetStatusLabel => 'बजेट स्थिती';

  @override
  String get studentOffersGroupTravel => 'प्रवास व रेल्वे';

  @override
  String get studentOffersGroupTech => 'टेक व डेव्हलपर';

  @override
  String get studentOffersGroupProductivity => 'प्रोडक्टिव्हिटी व लर्निंग';

  @override
  String get studentOffersGroupLifestyle => 'लाइफस्टाइल व शॉपिंग';

  @override
  String get studentOffersGroupFoodEntertainment => 'फूड व मनोरंजन';

  @override
  String get studentOffersVerifyAll => 'सर्व पडताळणी';

  @override
  String get studentOffersVerifyIdCard => 'कॉलेज ID कार्ड';

  @override
  String get studentOffersVerifyEmail => 'विद्यार्थी / .edu ईमेल';

  @override
  String get studentOffersVerifyBoth => 'ID कार्ड + ईमेल';

  @override
  String get studentOffersVerifyBadgeBoth => 'दोन्ही (ID + ईमेल)';

  @override
  String get studentOffersVerifyReminder =>
      'बुकिंग किंवा खरेदी करण्यापूर्वी नेहमी सध्याच्या अटी, पात्रता, वय/मार्ग मर्यादा आणि अधिकृत पोर्टलचे नियम तपासून घ्या.';

  @override
  String get statementProgressTitle => 'स्टेटमेंटचे विश्लेषण सुरू आहे';

  @override
  String get statementProgressStageReading => 'स्टेटमेंट फाइल वाचली जात आहे...';

  @override
  String get statementProgressStageCheckingText =>
      'निवडण्यायोग्य PDF मजकूर तपासला जात आहे...';

  @override
  String statementProgressStageRunningOcr(int current, int total) {
    return 'पृष्ठ $current / $total वर OCR सुरू आहे...';
  }

  @override
  String get statementProgressStageRunningOcrGeneric =>
      'स्कॅन केलेल्या पृष्ठांवर OCR सुरू आहे...';

  @override
  String get statementProgressStageParsing => 'व्यवहार पार्स केले जात आहेत...';

  @override
  String get statementProgressStagePreview =>
      'पूर्वावलोकन आणि CA अहवाल तयार होत आहे...';

  @override
  String statementProgressPagesRemaining(
    int current,
    int total,
    int remaining,
  ) {
    return 'पृष्ठ $current / $total पूर्ण • $remaining शिल्लक';
  }

  @override
  String statementProgressLinesFound(int count) {
    return '$count ओळी वाचल्या';
  }

  @override
  String statementProgressTxFound(int count) {
    return '$count व्यवहार आढळले';
  }

  @override
  String get statementProgressTip1 =>
      'सर्व काही तुमच्या डिव्हाइसवर स्थानिक पातळीवर चालते — तुमचे स्टेटमेंट बाहेर पाठवले जात नाही.';

  @override
  String get statementProgressTip2 =>
      'स्कॅन केलेल्या PDF ला थोडा वेळ लागतो कारण प्रत्येक पृष्ठ अचूक रकमेसाठी वाचले जाते.';

  @override
  String get statementProgressTip3 =>
      'शिल्लक बदलण्यापूर्वी तुम्ही डुप्लिकेट तपासू शकता आणि श्रेण्या बदलू शकता.';

  @override
  String get statementProgressCancelling => 'सुरक्षितपणे रद्द केले जात आहे...';

  @override
  String get statementImportCancelled => 'स्टेटमेंट आयात रद्द करण्यात आली.';

  @override
  String get statementProgressStatusWarming => 'लोकल स्कॅनर सुरू होत आहे...';

  @override
  String get statementProgressStatusScanning =>
      'तारखा, तपशील आणि रकमांसाठी पृष्ठे तपासली जात आहेत...';

  @override
  String get statementProgressStatusStitching =>
      'बहु-ओळी आणि पान बदलावरील व्यवहार जोडले जात आहेत...';

  @override
  String get statementProgressStatusFinishing =>
      'एकूण रकमेची पडताळणी आणि श्रेणी क्रमवारी सुरू आहे...';
}
